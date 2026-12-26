"""The runner must fail when a test file fails, does not load, or its process ends without a word (ADR 0010).

Called by Tests/run_tests.py as one test. Runs it for real, as a process, on small test files written in a temporary
folder (AZTW_TEST_FILES), and looks at the exit code and at what it says.
"""
import os

import parallel

GOOD = 'it("passes", function() eq(1, 1) end)\n'
FILES = {
    "test_good.lua": GOOD,
    "test_also_good.lua": GOOD,
    "test_wrong.lua": 'it("is wrong", function() eq(1, 2) end)\n',
    "test_broken.lua": 'error("broken on purpose")\n',
    # The harness's own globals (not the game's) have the real `os`: the process ends in the middle, with code 0.
    "test_silent.lua": 'it("leaves", function() getfenv(T.instructions).os.exit(0) end)\n',
}
# name: (test files, jobs, exit code, what the output must say)
CASES = {
    "all good": (("test_good.lua", "test_also_good.lua"), 2, 0, ("2 tests in 2 files: 2 passed, 0 failed.",)),
    "a failed test": (("test_good.lua", "test_wrong.lua"), 2, 1,
                      ("test_wrong.lua\n  FAIL  is wrong", "2 tests in 2 files: 1 passed, 1 failed.")),
    "a file that does not load": (("test_good.lua", "test_broken.lua"), 2, 1,
                                  ("test_broken.lua\n  FAIL  (could not load the file)", "broken on purpose",
                                   "2 tests in 2 files: 1 passed, 1 failed.")),
    "a process that ends in silence": (("test_good.lua", "test_silent.lua"), 2, 1,
                                       ("FAIL  (test_silent.lua: the process ended with code 0 without a result)",
                                        "2 tests in 2 files: 1 passed, 1 failed.")),
}


def units(root, addon, api_dump, folder):
    made = []
    for number, (name, (files, jobs, _, _)) in enumerate(CASES.items()):
        tests = os.path.join(folder, f"runner-{number}")
        os.makedirs(tests)
        for file in files:
            with open(os.path.join(tests, file), "w", encoding="utf-8", newline="\n") as f:
                f.write(FILES[file])
        env = dict(os.environ, AZTW_TEST_FILES=tests, AZTW_API_DUMP=api_dump, AZTW_LONG="0",
                   AZTW_WATCH_PARENT="1")
        command = parallel.python_command(os.path.join(root, "Tests", "run_tests.py"), "--jobs", str(jobs))
        made.append(parallel.Unit(name, command, env=env, cost=2))
    return made


def problems(result):
    _, _, code, expected = CASES[result.unit.name]
    found = [f"{result.unit.name}: {result.problem}"] if result.problem else []
    if result.code != code:
        found.append(f"{result.unit.name}: exit code {result.code}, expected {code}")
    found += [f"{result.unit.name}: the output does not say {text!r}" for text in expected if text not in result.output]
    if found:
        found += ["    " + line for line in result.output.splitlines()[-20:]]
    return found
