"""Offline tests of Azeroth Threatwarden: the addon runs in Lua 5.1 (through lupa) on a mock WoW client.

Adapted from Azeroth Accord (Tests/run_tests.py), same owner, GPL-3.0 (ADR 0012).

Usage: python -X utf8 Tests/run_tests.py [filter] [-v] [--long] [--real-widths] [--jobs N]
  filter   run only the tests whose "file > group > test" name contains this text (case-insensitive)
  -v       print a traceback under every failure
  --real-widths  the mock measures a text with the advance widths of the addon's own fonts (Tests/mock/21_font_metrics.lua)
           instead of the kit's half of the height a character (also AZTW_REAL_WIDTHS=1); the widths of the game's fonts are
           not known offline
  --long   also run the long scenarios of Tests/long/ (the same as the environment variable AZTW_LONG=1); they
           run only by hand, no workflow does it (ADR 0010)
  --jobs N how many test files run at the same time, each in a process of its own (Tests/parallel.py); the default leaves
           one core free. --jobs 1 runs them all one after the other in this process, in one Lua state
Exit code: 0 all tests passed, 1 a test failed, a worker process ended without its result, or no test ran, 2 the harness
could not start (lupa or libraries missing, bad TOC, unknown option), 130 interrupted.

What it does (ADR 0010): reads AzerothThreatwarden.toc, follows every embeds.xml / Include / Script, builds the mock
client of azeroth-kit (Libs/AzerothKit/Mock) with this addon's domains on top (Tests/mock/*.lua), then the files of the addon in TOC order exactly like the client (each file gets the addon
name and one private table), restores the SavedVariables and fires ADDON_LOADED; then each module of MODULES the same
way (its own TOC, name and private table, then its ADDON_LOADED; ADR 0026, a test can leave one out with Mock.addons), but
those with ## LoadOnDemand: 1, which wait for C_AddOns.LoadAddOn as in the client (ADR 0036, Tests/mock/41_addons.lua);
then PLAYER_LOGIN / PLAYER_ENTERING_WORLD, and runs every Tests/test_*.lua, each test on a freshly built client.
With more than one job this process first loads every test file to count its tests, then gives each file to a new process with a
new Lua state, the files with the most tests first (almost all the time of a test is building its client): what a file measures
cannot depend on the others, and a process that does not answer for exactly the counted tests is a failure. The output is printed in
the order of the files, whole. A filter that matches one file runs it here. The Ace3, LibDataBroker and LibDBIcon libraries
are the real ones from AzerothThreatwarden/Libs/ (tools/fetch_libs.py downloads them and azeroth-kit; this script runs
it when they are missing). Last, Tests/new_locale.py checks in a temporary copy that a new language is one file and one TOC line
(filter "new language" to run only that), and Tests/check_runner.py that this runner fails when it must (filter "test runner").
"""
import json
import os
import re
import subprocess
import sys
import tempfile
import time
import xml.etree.ElementTree as ET

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)   # isolated mode (-I) leaves it out
import parallel
ROOT = os.path.dirname(HERE)
ADDON_NAME = "AzerothThreatwarden"
ADDON_DIR = os.path.join(ROOT, ADDON_NAME)
# The modules of the project (ADR 0026): addons in their own folder next to the core, loaded after it.
MODULES = ["AzerothThreatwarden_Plateswarden", "AzerothThreatwarden_Vigilwarden", "AzerothThreatwarden_News",
           "AzerothThreatwarden_Legend", "AzerothThreatwarden_Reports"]
LUPA_PINNED = "2.8"
# The mock client of azeroth-kit (ADR 0044, M28.3): fetched with the libraries, read only.
KIT_MOCK = os.path.join(ADDON_DIR, "Libs", "AzerothKit", "Mock")
# The Forever API dump is optional: with it the mock rejects event names the client does not have (ADR 0002).
API_DUMP = os.environ.get("AZTW_API_DUMP") or os.path.join(os.path.dirname(ROOT), "WoW-Addons", "docs", "api.json")


def die(message, code=2):
    sys.stderr.write(message + "\n")
    sys.exit(code)


try:
    from lupa import lua51
    import lupa
except ImportError:
    die(f"lupa is required: python -m pip install --user lupa=={LUPA_PINNED}")


def rel(path):
    return os.path.relpath(path, ROOT).replace(os.sep, "/")


def split_path(value):
    return re.split(r"[\\/]", value.strip())


def read_toc(path):
    """Returns ({field: value}, [file lines in order])."""
    fields, files = {}, []
    with open(path, encoding="utf-8-sig") as f:
        for raw in f.read().splitlines():
            line = raw.strip()
            m = re.match(r"^##\s*([^:]+?)\s*:\s*(.*)$", line)
            if m:
                fields[m.group(1)] = m.group(2)
            elif line and not line.startswith("#"):
                files.append(re.sub(r"\s*\[[^\]]*\]\s*$", "", line))   # [AllowLoadGameMode ...] and similar
    return fields, files


def local_name(element):
    return element.tag.rsplit("}", 1)[-1]


def exact_case(path):
    """True when every component of `path` below the repository root has exactly the case on disk (the client is
    case-insensitive and CI is not: a TOC line that works on Windows must still work on Linux)."""
    current = ROOT
    for part in os.path.relpath(path, ROOT).split(os.sep):
        if part not in os.listdir(current):
            return False
        current = os.path.join(current, part)
    return True


def expand(files, base, plan, missing):
    """Appends {path, name | code} entries for every Lua file, following XML files in document order."""
    for entry in files:
        path = os.path.normpath(os.path.join(base, *split_path(entry)))
        if not os.path.isfile(path) or not exact_case(path):
            missing.append(path)
            continue
        if path.lower().endswith(".xml"):
            expand_xml(path, plan, missing)
        else:
            plan.append({"path": path, "name": rel(path)})


def expand_xml(path, plan, missing):
    base = os.path.dirname(path)
    try:
        tree = ET.parse(path)
    except ET.ParseError as e:
        die(f"{rel(path)}: not valid XML ({e})")
    for element in tree.getroot().iter():
        kind = local_name(element)
        target = element.get("file")
        if kind in ("Script", "Include") and target:
            expand([target], base, plan, missing)
        elif kind == "Script" and (element.text or "").strip():
            plan.append({"code": element.text, "name": rel(path) + " (inline script)"})


def build_plan(name=ADDON_NAME):
    folder = os.path.join(ROOT, name)
    toc = os.path.join(folder, name + ".toc")
    if not os.path.isfile(toc):
        die(f"{rel(toc)} is missing")
    fields, files = read_toc(toc)
    plan, missing = [], []
    expand(files, folder, plan, missing)
    return fields, plan, missing


def load_events():
    """Names of the events of the Forever client, or None when the API dump is not available."""
    if not os.path.isfile(API_DUMP):
        return None
    with open(API_DUMP, encoding="utf-8") as f:
        dump = json.load(f)
    names = set()
    for system in dump.get("systems", []):
        for event in system.get("events", []):
            names.add(event.get("literalName") or event.get("name"))
    return sorted(n for n in names if n) or None


def lua_files(folder, label, pattern=r"^.*\.lua$"):
    """[{path, name}] for the Lua files of a folder, sorted by name; empty when the folder does not exist."""
    if not os.path.isdir(folder):
        return []
    return [{"path": os.path.join(folder, n), "name": label + n}
            for n in sorted(os.listdir(folder)) if re.match(pattern, n) and n.endswith(".lua")]


def b(text):
    return text.encode("utf-8")


def prepare(flt, verbose, long_runs, real_widths):
    """Everything a Lua state needs to run the tests, as plain data: a worker gets it on its standard input."""
    fields, plan, missing = build_plan()
    kit_missing = not os.path.isfile(os.path.join(KIT_MOCK, "client.lua"))
    if kit_missing or missing and any("Libs" in split_path(rel(m)) for m in missing):
        print("Libraries are missing: running tools/fetch_libs.py")
        sys.stdout.flush()
        result = subprocess.run([sys.executable, "-I", "-X", "utf8", os.path.join(ROOT, "tools", "fetch_libs.py")])
        if result.returncode != 0:
            die("Could not fetch the libraries. Run: python -I -X utf8 tools/fetch_libs.py")
        fields, plan, missing = build_plan()
        if not os.path.isfile(os.path.join(KIT_MOCK, "client.lua")):
            die(f"{rel(KIT_MOCK)} is missing. Run: python -I -X utf8 tools/kit.py fetch")
    modules = []
    for name in MODULES:
        module_fields, module_plan, module_missing = build_plan(name)
        missing += module_missing
        if module_fields.get("Dependencies", "").strip() != ADDON_NAME:
            die(f"{name}/{name}.toc: ## Dependencies must be {ADDON_NAME}")
        modules.append({"name": name, "plan": module_plan, "fields": module_fields})
    if missing:
        die("Files listed by the TOC or embeds.xml are missing:\n  " + "\n  ".join(rel(m) for m in missing))
    return {
        "fields": fields,
        "plan": plan,
        "modules": modules,
        "mock_files": lua_files(os.path.join(HERE, "mock"), "Tests/mock/"),
        "events": load_events(),
        "filter": flt,
        "verbose": verbose,
        "long": long_runs,
        "real_widths": real_widths,
    }


def find_tests(long_runs):
    # AZTW_TEST_FILES: another folder of test files, for Tests/check_runner.py.
    folder = os.environ.get("AZTW_TEST_FILES")
    files = lua_files(folder or HERE, "", r"^test_")
    if not files:
        die("No Tests/test_*.lua files found")
    if long_runs and not folder:
        files += lua_files(os.path.join(HERE, "long"), "long/", r"^test_")
    return files


def write(text):
    sys.stdout.write(text)
    sys.stdout.flush()


def new_harness(setup, test_files):
    """A new Lua 5.1 state with Tests/lib/harness.lua, ready to run `test_files`."""
    # encoding=None: Lua strings are bytes, so accented text passes through untouched.
    lua = lua51.LuaRuntime(encoding=None, unpack_returned_tuples=True, register_eval=False, register_builtins=False)

    def read_file(path):
        with open(path.decode("utf-8"), "rb") as f:
            return f.read()

    def log(text):
        write(text.decode("utf-8", "replace"))

    def file_table(files):
        return lua.table_from([lua.table_from({b"path": b(f["path"]), b"name": b(f["name"])}) for f in files])

    def plan_table(entries):
        return lua.table_from([lua.table_from({(b"code" if "code" in p else b"path"): b(p.get("code") or p["path"]),
                                               b"name": b(p["name"])}) for p in entries])

    def field_table(fields):
        return lua.table_from({b(k): b(v) for k, v in fields.items()})

    fields, events = setup["fields"], setup["events"]
    saved_vars = [v.strip() for key in ("SavedVariables", "SavedVariablesPerCharacter")
                  for v in fields.get(key, "").split(",") if v.strip()]
    cfg = lua.table_from({
        b"addonName": b(ADDON_NAME),
        b"root": b(ROOT),
        b"kitMock": b(KIT_MOCK),
        b"assertPath": b(os.path.join(HERE, "lib", "assert.lua")),
        b"fightPath": b(os.path.join(HERE, "lib", "fight.lua")),
        b"raidPath": b(os.path.join(HERE, "lib", "raid.lua")),
        b"csvPath": b(os.path.join(HERE, "lib", "csv.lua")),
        b"tocFields": field_table(fields),
        b"savedVars": lua.table_from([b(v) for v in saved_vars]),
        b"plan": plan_table(setup["plan"]),
        b"modules": lua.table_from([lua.table_from({b"name": b(m["name"]), b"plan": plan_table(m["plan"]),
                                                    b"onDemand": m["fields"].get("LoadOnDemand") == "1",
                                                    b"tocFields": field_table(m["fields"])})
                                    for m in setup["modules"]]),
        b"mockFiles": file_table(setup["mock_files"]),
        b"testFiles": file_table(test_files),
        b"events": lua.table_from({b(e): True for e in events}) if events else None,
        b"filter": b(setup["filter"]),
        b"verbose": setup["verbose"],
        b"long": setup["long"],
        b"realWidths": setup["real_widths"],
        b"readfile": read_file,
        b"log": log,
    })

    compile_chunk = lua.eval(b"function(src, name) local c, e = loadstring(src, name); if not c then error(e) end; return c end")
    chunk = compile_chunk(read_file(b(os.path.join(HERE, "lib", "harness.lua"))), b"@Tests/lib/harness.lua")
    return chunk(cfg)


class Totals:
    def __init__(self):
        self.passed = self.failed = self.files = 0
        self.seconds = {}

    def add(self, name, passed, failed, seconds):
        if passed + failed:
            self.passed, self.failed, self.files = self.passed + passed, self.failed + failed, self.files + 1
            self.seconds[name] = self.seconds.get(name, 0) + seconds


def run_here(setup, test_files, totals):
    """The test files one after the other in this process, in one Lua state."""
    H = new_harness(setup, test_files)
    for index, file in enumerate(test_files, 1):
        started = time.monotonic()
        passed, failed = H.runFile(index)
        totals.add(file["name"], passed, failed, time.monotonic() - started)


def worker():
    """The process of one test file (Tests/parallel.py starts it)."""
    job = parallel.read_payload()
    parallel.watch_parent()
    totals = Totals()
    run_here(job["setup"], [job["file"]], totals)
    parallel.report({"name": job["file"]["name"], "passed": totals.passed, "failed": totals.failed})


def count_tests(setup, test_files):
    """[(file, how many of its tests match the filter, None when it does not load)], without the files that have none."""
    H = new_harness(setup, test_files)
    counts = [(file, H.countTests(index)) for index, file in enumerate(test_files, 1)]
    return [(file, count) for file, count in counts if count != 0]


def file_units(setup, counted):
    # The scenarios of Tests/long/ take minutes a test, a file that does not load is told at once.
    return [parallel.Unit(file["name"], parallel.python_command(os.path.abspath(__file__), "--worker"),
                          payload={"setup": setup, "file": file}, reports=True, expected=count,
                          cost=(count or 0) + (1e6 if file["name"].startswith("long/") else 0))
            for file, count in counted]


class Check:
    """A test of the project that is not a Lua file: commands of its own, one name, one result."""

    def __init__(self, name, module, units):
        self.name, self.module, self.units, self.problems, self.seconds = name, module, units, [], 0

    def take(self, result, totals):
        self.problems += self.module.problems(result)
        self.seconds += result.seconds
        if result.unit is self.units[-1]:
            write(("  FAIL  " if self.problems else "  ok    ") + self.name + "\n"
                  + "".join(f"          {problem}\n" for problem in self.problems))
            totals.add(self.name.split(" > ")[0], int(not self.problems), int(bool(self.problems)), self.seconds)


def find_checks(flt, folder):
    if os.environ.get("AZTW_IN_COPY") or os.environ.get("AZTW_TEST_FILES"):
        return []
    import check_runner
    import new_locale
    checks = []
    for name, module in (("new language > a partial deDE file in a temporary copy of the addon", new_locale),
                         ("test runner > a failed, broken or silent test file fails the run and is named", check_runner)):
        if flt.lower() in name:
            checks.append(Check(name, module, module.units(ROOT, ADDON_NAME, API_DUMP, folder)))
    return checks


def run_all(setup, test_files, jobs, totals, folder):
    counted = count_tests(setup, test_files) if jobs > 1 else []
    units = file_units(setup, counted) if len(counted) > 1 else []

    def show_file(result):
        write(result.output)
        if result.problem:
            write(("" if result.output else result.unit.name + "\n")
                  + f"  FAIL  ({result.unit.name}: {result.problem})\n")
            totals.add(result.unit.name, 0, 1, result.seconds)
        else:
            totals.add(result.unit.name, result.data["passed"], result.data["failed"], result.seconds)

    if not units:
        run_here(setup, test_files if jobs == 1 else [file for file, _ in counted], totals)
    checks = find_checks(setup["filter"], folder)
    owner = {id(unit): check for check in checks for unit in check.units}
    no_match = not units and not totals.files

    def deliver(result):
        check = owner.get(id(result.unit))
        if check:
            check.take(result, totals)
        else:
            show_file(result)

    if no_match:
        write(f"No test matches '{setup['filter']}'.\n" if setup["filter"] else "No tests found.\n")
    parallel.run(units + [unit for check in checks for unit in check.units], jobs, deliver)


def main(argv):
    if argv == ["--worker"]:
        return worker()
    if os.environ.get("AZTW_WATCH_PARENT"):   # started by a check of another run: it must not outlive it
        parallel.watch_parent()
    flt, verbose, long_runs = "", False, os.environ.get("AZTW_LONG") == "1"
    real_widths = os.environ.get("AZTW_REAL_WIDTHS") == "1"
    jobs, arguments = parallel.default_jobs(), iter(argv)
    for arg in arguments:
        if arg == "-v":
            verbose = True
        elif arg == "--real-widths":
            real_widths = True
        elif arg == "--long":
            long_runs = True
        elif arg == "--jobs" or arg.startswith("--jobs="):
            value = arg[7:] if "=" in arg else next(arguments, "")
            if not re.match(r"^[1-9][0-9]*$", value):
                die("--jobs needs a number, 1 or more")
            jobs = int(value)
        elif arg.startswith("-"):
            die(f"unknown option {arg}")
        else:
            flt = arg
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    if lupa.__version__ != LUPA_PINNED:
        print(f"note: lupa {lupa.__version__} is installed, the project pins {LUPA_PINNED}")

    setup = prepare(flt, verbose, long_runs, real_widths)
    test_files = find_tests(long_runs)
    modules = setup["modules"]
    plan_size = len(setup["plan"]) + sum(len(m["plan"]) for m in modules)
    print(f"Azeroth Threatwarden offline tests: {plan_size} addon and library files ({len(modules)} module"
          f"{'' if len(modules) == 1 else 's'}), {len(setup['mock_files'])} mock files"
          + (", long scenarios included" if long_runs else "")
          + ("" if setup["events"] else ", API dump not found (event names are not validated)")
          + (f", {jobs} jobs" if jobs > 1 else ""))
    sys.stdout.flush()
    totals = Totals()
    try:
        # A process killed a moment ago may still hold a file of the folder on Windows.
        with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as folder:
            run_all(setup, test_files, jobs, totals, folder)
    except KeyboardInterrupt:
        die("\nInterrupted: the test processes were stopped.", 130)
    if len(totals.seconds) > 1:
        slowest = sorted(totals.seconds.items(), key=lambda item: -item[1])[:5]
        print("\nSlowest: " + ", ".join(f"{name} {seconds:.0f} s" for name, seconds in slowest))
    print(f"\n{totals.passed + totals.failed} tests in {totals.files} files: {totals.passed} passed, {totals.failed} failed.")
    return 1 if totals.failed or totals.passed == 0 else 0   # running nothing is not a pass


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
