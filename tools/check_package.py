"""Offline check of what the release package contains (ADR 0011, docs/RELEASING.md). No network, no secrets.

Adapted from Azeroth Accord (tools/check_package.py), same owner, GPL-3.0 (ADR 0012).

Two modes:

  python -I -X utf8 tools/check_package.py
      Reads .pkgmeta and the files git tracks, and works out what the BigWigs packager would put in the zip: the
      packager copies only tracked files, skips every dotfile and dot-folder, skips what `ignore:` matches (a shell
      pattern against the path from the repository root, `*` crossing folders), adds the `externals:` and moves the
      addon folder to the top of the package (`move-folders:`). It then checks the result (see check_contents).
      Add --list to print the files.

  python -I -X utf8 tools/check_package.py --zip .release/AzerothThreatwarden-v0.1.0.zip [--tag v0.1.0] [--list]
      Checks a zip the packager really built, with the same rules plus: the version in the TOC was filled in (and is
      the tag), and every file the TOC and embeds.xml load is inside.

The package has four folders since v0.24.0 (ADR 0026, 0031, 0036): the addon AzerothThreatwarden/ and its modules
AzerothThreatwarden_Plateswarden/ (the drawn plates), AzerothThreatwarden_Vigilwarden/ (awareness around the fight) and
AzerothThreatwarden_News/ (the What's new popup, loaded on demand), each of which the player can untick in the AddOns
list; the modules ship in every package, also while their switches are off (they then do nothing). A module of HELD is in
the repository but must not ship: the check fails if a package has it. HELD is empty since v0.24.0 (M25.R moved the News
folder to MODULES, and in .pkgmeta from `ignore` to `move-folders`); the next module to be held back goes there again. The
self-test proves the rule with a made-up module.

Rules: the GPL-3.0 LICENSE ships; Tests/, docs/, tools/ (with the probe), assets/, .github, Markdown files and other
development files do not; no packaged Lua file can run as a development build (the `--@debug@` block of
Core/Config.lua, from M1.5, is commented out by the packager, so Config.DEV is false in a release); every Lua file in
the addon is loaded by the TOC; the texture the TOC names as IconTexture ships. Each module ships with its TOC (the
same version as the addon's, filled in by the packager), every file its TOC loads and nothing it does not load, and no
development file.

The shared library (ADR 0039): embeds.xml loads Jobs, the one module taken of azeroth-lib, and a built zip holds it with the
library's MIT licence and without what the library's own .pkgmeta leaves out. left_out_of_library gives
tools/install_addon.py the same rule for a copy of the fetched library.

The kit (ADR 0044): while nothing loads it, its 13 MB must stay out of the package. KIT_HELD says so, the `ignore:` of
.pkgmeta does it, and the check fails when the kit would ship or when a TOC or embeds.xml loads it.

Also called by tools/check_docs.py (with a self-test of the rules on small made-up packages).
"""
import argparse
import fnmatch
import io
import os
import re
import subprocess
import sys
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import fetch_libs  # noqa: E402  (the one parser of the externals block)

PKGMETA = os.path.join(ROOT, ".pkgmeta")

# Media the package must carry: every texture, font and font licence of Media/ (docs/third-party.md).
REQUIRED_MEDIA = ["Media/" + n + ".tga" for n in (
    "blob_radial", "circle", "dash", "glow_l", "glow_s", "icons", "logo_256",
    "logo_64", "nebula_dark_256", "nebula_light_256", "pill", "rr_fill_12", "rr_fill_18", "rr_fill_4",
    "rr_fill_8", "rr_ring_12", "rr_ring_18", "rr_ring_4", "rr_ring_8", "shadow")]
REQUIRED_MEDIA += ["Media/Fonts/" + n for n in (
    "JetBrainsMono-Medium.ttf", "JetBrainsMono-OFL.txt", "JetBrainsMono-Regular.ttf",
    "Orbitron-Bold.ttf", "Orbitron-OFL.txt", "Outfit-Medium.ttf",
    "Outfit-OFL.txt", "Outfit-Regular.ttf", "Outfit-SemiBold.ttf", "NotoSansKR-OFL.txt", "NotoSansKR-Regular.ttf",
    "NotoSansSC-OFL.txt", "NotoSansSC-Regular.ttf")]
LICENSE_FIRST_LINE = "GNU GENERAL PUBLIC LICENSE"
ADDON = "AzerothThreatwarden"
MODULES = ["AzerothThreatwarden_Plateswarden", "AzerothThreatwarden_Vigilwarden",
           "AzerothThreatwarden_News", "AzerothThreatwarden_Legend",
           "AzerothThreatwarden_Reports"]   # folders next to the addon (ADR 0026, 0031, 0036, 0043)
HELD = []   # modules of the repository held back from the package (SPEC-09 Q126); none since v0.24.0 (M25.R, Q162)
# Media a module must carry, relative to its folder (the News window's texture, M25.5, docs/third-party.md).
MODULE_MEDIA = {"AzerothThreatwarden_News": ["Media/logo_news_256.tga"]}

# The shared library (ADR 0039, docs/third-party.md): only Jobs is loaded; its MIT licence travels with it.
LIBRARY = "Libs/AzerothLib/"
LIBRARY_LOADED = LIBRARY + "AzerothLib-Jobs-1.0/AzerothLib-Jobs-1.0.xml"
LIBRARY_FILES = [LIBRARY + "LICENSE", LIBRARY_LOADED, LIBRARY + "AzerothLib-Jobs-1.0/AzerothLib-Jobs-1.0.lua"]
KIT_HELD = "Libs/AzerothKit"   # fetched but neither loaded nor shipped (ADR 0044). Round 2: remove it, its uses and the `ignore` entry
LIBRARY_LEFT_OUT = {"Examples", "Tests", "assets", "docs", "tools"}   # the `ignore:` of its own .pkgmeta

# Never in a package, whatever .pkgmeta says (matched on the path inside the package, folder by folder).
FORBIDDEN_DIRS = {"Tests", "docs", "tools", "probe", "assets", ".github", ".git", ".idea", ".vscode", ".claude", "__pycache__"}
FORBIDDEN_FILES = {".pkgmeta", ".gitignore", ".gitattributes", ".luarc.json", "local.ini"}
FORBIDDEN_SUFFIXES = (".md", ".pyc", ".ini", ".toml")


# --- .pkgmeta -----------------------------------------------------------------------------------------------------

def parse_pkgmeta(text):
    """{'package-as': str, 'move-folders': {src: dest}, 'ignore': [patterns], 'externals': {path: (url, tag)}}.
    A deliberately small YAML subset. As in the packager, a comment at the end of an `ignore` line is part of the value."""
    meta = {"package-as": None, "move-folders": {}, "ignore": [], "externals": fetch_libs.parse_externals(text)}
    phase = None
    for raw in text.splitlines():
        line = raw.split("#", 1)[0].rstrip()
        if not line.strip():
            continue
        if not line.startswith(" "):
            key, _, value = line.partition(":")
            phase = key.strip()
            if phase == "package-as":
                meta["package-as"] = value.strip()
            continue
        item = line.strip()
        if phase == "ignore" and item.startswith("- "):
            meta["ignore"].append(raw.strip()[2:].strip().strip('"').strip("'"))
        elif phase == "move-folders" and ":" in item:
            src, _, dest = item.partition(":")
            meta["move-folders"][src.strip()] = dest.strip()
    return meta


def ignored(path, patterns):
    """The packager's match_pattern: a bash glob against the repository-relative path, where * crosses folders.
    An ignore entry that names a folder ignores everything under it; one that does not exist as a file matches a file
    or a folder of that name."""
    for pattern in patterns:
        if fnmatch.fnmatchcase(path, pattern) or fnmatch.fnmatchcase(path, pattern + "/*"):
            return True
    return False


def left_out_of_library(root, patterns):
    """An `ignore` for shutil.copytree of the fetched library at `root`: what the packager leaves out of it, the `ignore:`
    of the library's own .pkgmeta (`patterns`) and its dot files, so that an install holds what a release does."""
    def ignore(folder, names):
        rel = os.path.relpath(folder, root).replace(os.sep, "/")
        prefix = "" if rel == "." else rel + "/"
        return {name for name in names if name.startswith(".") or ignored(prefix + name, patterns)}
    return ignore


def tracked_files():
    out = subprocess.run(["git", "ls-files"], cwd=ROOT, capture_output=True, text=True, check=True).stdout
    return [f for f in out.splitlines() if f and os.path.isfile(os.path.join(ROOT, f))]


# --- debug block (the packager's lua_filter) ----------------------------------------------------------------------

DEBUG_OPEN, DEBUG_CLOSE = "--@debug@", "--@end-debug@"


def packager_debug_filter(text):
    """What the packager does to a Lua file: `--@debug@` becomes `--[==[@debug@` and `--@end-debug@` becomes
    `--@end-debug@]==]`, which comments the block out."""
    return text.replace(DEBUG_OPEN, "--[==[@debug@").replace(DEBUG_CLOSE, DEBUG_CLOSE + "]==]")


def active_code(text):
    """The Lua text without long comments (--[==[ ... ]==]) and line comments (strings are not parsed; the check only
    looks for a DEV assignment)."""
    text = re.sub(r"--\[(=*)\[.*?\]\1\]", "", text, flags=re.S)
    return "\n".join(line.split("--", 1)[0] for line in text.splitlines())


DEV_TRUE = re.compile(r"\bDEV\s*=\s*true\b")


def check_dev_code(files, problems, filtered):
    """files: {package path: text of a .lua file}. filtered: True when the packager already ran (a zip)."""
    for path, text in sorted(files.items()):
        if filtered:
            if DEBUG_OPEN in text:
                problems.append(f"{path}: still has an unprocessed {DEBUG_OPEN} marker")
            body = text
        else:
            if text.count(DEBUG_OPEN) != text.count(DEBUG_CLOSE):
                problems.append(f"{path}: {DEBUG_OPEN} and {DEBUG_CLOSE} do not pair up")
            body = packager_debug_filter(text)
        if DEV_TRUE.search(active_code(body)):
            problems.append(f"{path}: sets DEV = true outside a {DEBUG_OPEN} block, so a release would be a development build")


def check_config_block(config_text, problems):
    """Core/Config.lua is the one place that turns development mode on, and only between the debug markers."""
    if "Config.DEV = false" not in config_text:
        problems.append("Core/Config.lua: no 'Config.DEV = false' default")
    m = re.search(re.escape(DEBUG_OPEN) + r"(.*?)" + re.escape(DEBUG_CLOSE), config_text, re.S)
    if not m or not DEV_TRUE.search(m.group(1)):
        problems.append(f"Core/Config.lua: 'Config.DEV = true' must sit between {DEBUG_OPEN} and {DEBUG_CLOSE}")


# --- the common rules ---------------------------------------------------------------------------------------------

def check_held(folders, problems):
    """folders: every folder name of the package, at any depth. A module of HELD must not be one of them."""
    for name in HELD:
        if name in folders:
            problems.append(f"{name}/ would ship: it is held back until its release (HELD, SPEC-09 Q126, Q162): keep it in "
                            "`ignore` of .pkgmeta")


def forbidden_reason(path):
    """Why a path inside the package (below the addon folder) must not be there, or None."""
    parts = path.split("/")
    for part in parts[:-1]:
        if part in FORBIDDEN_DIRS:
            return f"development folder {part}/"
    name = parts[-1]
    if path == "CHANGELOG.md":
        return None   # the packager writes this file itself, from the git history; shipping it is wanted
    if name in FORBIDDEN_FILES or name.endswith(FORBIDDEN_SUFFIXES):
        return "development or documentation file"
    return None


def toc_info(toc_text):
    meta, listed = {}, []
    for line in toc_text.splitlines():
        m = re.match(r"^##\s*([\w-]+)\s*:\s*(.*)$", line)
        if m:
            meta[m.group(1)] = m.group(2).strip()
        elif line.strip() and not line.startswith("#"):
            listed.append(line.strip().replace("\\", "/"))
    return meta, listed


def check_contents(files, texts, problems, zip_mode, tag=None):
    """files: set of paths relative to the addon folder (AzerothThreatwarden/ in the zip). texts: {path: str} for the
    text files that are checked (TOC, LICENSE, .lua, embeds.xml)."""
    toc_name = "AzerothThreatwarden.toc"
    if toc_name not in files:
        problems.append(f"{toc_name} is not in the package")
        return
    for path in sorted(files):
        if path.startswith("Libs/"):
            continue   # the libraries come as their authors made them, minus what .pkgmeta ignores
        why = forbidden_reason(path)
        if why:
            problems.append(f"{path} would ship: {why}")

    # Licences.
    if "LICENSE" not in files:
        problems.append("LICENSE (the GPL-3.0 text) does not ship: do not ignore it in .pkgmeta")
    elif LICENSE_FIRST_LINE not in texts.get("LICENSE", LICENSE_FIRST_LINE):
        problems.append("LICENSE is not the GPL text")

    # Textures, fonts and the licence of every font (SIL OFL 1.1 asks for its text to travel with the font).
    for rel in REQUIRED_MEDIA:
        if rel not in files:
            problems.append(f"{rel} is not in the package (textures, fonts and font licences must ship; do not ignore Media/ in .pkgmeta)")

    # The TOC and what it loads.
    meta, listed = toc_info(texts.get(toc_name, ""))
    icon = meta.get("IconTexture", "").replace("\\", "/")
    prefix = "Interface/AddOns/AzerothThreatwarden/"
    if icon.startswith(prefix):
        rel = icon[len(prefix):]
        if not any(os.path.splitext(f)[0] == os.path.splitext(rel)[0] for f in files):
            problems.append(f"the TOC icon {rel} is not in the package")
    version = meta.get("Version", "")
    if zip_mode:
        if not version or "@" in version:
            problems.append(f"the TOC version is {version!r}: the packager did not fill it in")
        elif tag and version != tag:
            problems.append(f"the TOC version is {version!r} but the tag is {tag!r}")
    elif version != "@project-version@":
        problems.append(f"the TOC version is {version!r}: it must stay '## Version: @project-version@'")
    project_id = meta.get("X-Curse-Project-ID")
    if project_id is not None and not project_id.isdigit():
        problems.append(f"## X-Curse-Project-ID is {project_id!r}: it must be the number of the CurseForge project")
    for rel in listed:
        if rel not in files:
            problems.append(f"the TOC loads {rel} but it is not in the package")
    loaded = set(listed)
    for rel in listed:
        if rel.lower().endswith(".xml") and rel in texts:
            base = os.path.dirname(rel)
            for _kind, inc in re.findall(r'<(Script|Include)\s+file="([^"]+)"', texts[rel]):
                target = os.path.normpath(os.path.join(base, inc.replace("\\", "/"))).replace("\\", "/")
                loaded.add(target)
                if target not in files and (zip_mode or not target.startswith("Libs/")):   # sources: Libs/ is fetched
                    problems.append(f"{rel} loads {inc} but it is not in the package")
    if LIBRARY_LOADED not in loaded:
        problems.append(f"embeds.xml does not load {LIBRARY_LOADED} (ADR 0039)")
    if any(rel.startswith(KIT_HELD + "/") for rel in loaded):
        problems.append(f"the game would load {KIT_HELD}, which is held back from the package (KIT_HELD, ADR 0044)")
    if any(rel.startswith(KIT_HELD + "/") for rel in files):
        problems.append(f"{KIT_HELD} would ship while nothing loads it: keep it in `ignore` of .pkgmeta (KIT_HELD, ADR 0044)")
    if zip_mode:
        for rel in LIBRARY_FILES:
            if rel not in files:
                problems.append(f"{rel} is not in the package (the shared library's Jobs and its licence must ship)")
        for path in sorted(files):
            if path.startswith(LIBRARY) and path[len(LIBRARY):].split("/")[0] in LIBRARY_LEFT_OUT:
                problems.append(f"{path} would ship: a development file of the shared library")
    for path in sorted(files):
        if path.endswith(".lua") and not path.startswith("Libs/") and path not in loaded:
            problems.append(f"{path} ships but nothing loads it (not in the TOC)")
    if zip_mode and not any(f.startswith("Libs/Ace3/") for f in files):
        problems.append("Libs/Ace3 is not in the package: the externals of .pkgmeta were not embedded")

    # Development code.
    lua = {p: t for p, t in texts.items() if p.endswith(".lua") and not p.startswith("Libs/")}
    check_dev_code(lua, problems, filtered=zip_mode)
    if not zip_mode and "Core/Config.lua" in texts:
        check_config_block(texts["Core/Config.lua"], problems)


def check_module(name, files, texts, problems, zip_mode, version=None):
    """One module folder: files and texts relative to it. `version`: the addon's TOC version (they must agree)."""
    toc_name = name + ".toc"
    if toc_name not in files:
        problems.append(f"{name}/{toc_name} is not in the package")
        return
    for path in sorted(files):
        why = forbidden_reason(path)
        if why:
            problems.append(f"{name}/{path} would ship: {why}")
    for rel in MODULE_MEDIA.get(name, []):
        if rel not in files:
            problems.append(f"{name}/{rel} is not in the package (the module's texture must ship; do not ignore Media/ in .pkgmeta)")
    meta, listed = toc_info(texts.get(toc_name, ""))
    module_version = meta.get("Version", "")
    if zip_mode:
        if not module_version or "@" in module_version:
            problems.append(f"{name}: the TOC version is {module_version!r}: the packager did not fill it in")
    elif module_version != "@project-version@":
        problems.append(f"{name}: the TOC version is {module_version!r}: it must stay '## Version: @project-version@'")
    if version is not None and module_version != version:
        problems.append(f"{name}: the TOC version is {module_version!r}, the addon's is {version!r}")
    for rel in listed:
        if rel not in files:
            problems.append(f"{name}: the TOC loads {rel} but it is not in the package")
    for path in sorted(files):
        if path.endswith(".lua") and path not in listed:
            problems.append(f"{name}/{path} ships but nothing loads it (not in its TOC)")
    lua = {p: t for p, t in texts.items() if p.endswith(".lua")}
    check_dev_code(lua, problems, filtered=zip_mode)


# --- source mode --------------------------------------------------------------------------------------------------

def simulate(meta, tracked):
    """Paths relative to the addon folder that the packager would ship, and the externals it would add."""
    package = meta["package-as"]
    moves = meta["move-folders"]
    shipped = {}
    for path in tracked:
        if any(part.startswith(".") for part in path.split("/")):
            continue   # dotfiles and dot-folders are pruned
        if ignored(path, meta["ignore"]):
            continue
        shipped[path] = path
    # The repository root is the package, then each move-folders entry merges into its destination.
    result = {}
    for path in shipped:
        inside = package + "/" + path
        for src, dest in moves.items():
            prefix = src + "/"   # move-folders paths start at the release folder, where the package folder sits
            if inside.startswith(prefix):
                inside = dest + "/" + inside[len(prefix):]
                break
        result[inside] = path
    return package, result


def shipped_externals(meta):
    """The folders of the externals that ship, as paths in the package. The packager matches `ignore:` against the files of an
    external too, by their path before move-folders."""
    result = []
    for path in meta["externals"]:
        if ignored(path, meta["ignore"]):
            continue
        inside = meta["package-as"] + "/" + path
        for src, dest in meta["move-folders"].items():
            if inside.startswith(src + "/"):
                inside = dest + "/" + inside[len(src) + 1:]
                break
        result.append(inside)
    return result


def check_source():
    problems = []
    with open(PKGMETA, encoding="utf-8") as f:
        meta = parse_pkgmeta(f.read())
    if not meta["package-as"]:
        problems.append(".pkgmeta: no package-as")
        return problems, {}
    package, result = simulate(meta, tracked_files())
    check_held({part for inside in result for part in inside.split("/")[:-1]}, problems)
    prefix = package + "/"
    files, texts, origin = set(), {}, {}
    modules = {name: (set(), {}) for name in MODULES}
    for inside, path in result.items():
        top = inside.split("/", 1)[0]
        if top in modules:
            rel = inside[len(top) + 1:]
            modules[top][0].add(rel)
            if rel.endswith((".lua", ".toc")):
                with open(os.path.join(ROOT, *path.split("/")), encoding="utf-8", newline="") as f:
                    modules[top][1][rel] = f.read()
            continue
        if not inside.startswith(prefix):
            problems.append(f"{path} would ship outside the folders {package}/ and its modules: {inside}")
            continue
        rel = inside[len(prefix):]
        files.add(rel)
        origin[rel] = path
        if rel in ("LICENSE", "AzerothThreatwarden.toc", "Core/Config.lua") or rel.endswith((".lua", ".xml")):
            with open(os.path.join(ROOT, *path.split("/")), encoding="utf-8", newline="") as f:
                texts[rel] = f.read()
    for name, (module_files, module_texts) in modules.items():
        if not module_files:
            problems.append(f"the module {name}/ would not ship: add it to move-folders in .pkgmeta")
            continue
        check_module(name, module_files, module_texts, problems, zip_mode=False)
        files.update(f"../{name}/{rel}" for rel in module_files)   # for --list only
    # Externals are fetched into Libs/ by the packager (tools/kit.py fetch puts them in the same place for development).
    files.update(dest[len(prefix):] + "/" for dest in shipped_externals(meta) if dest.startswith(prefix))
    files_for_rules = {f for f in files if (not f.endswith("/") or f == KIT_HELD + "/") and not f.startswith("../")}
    check_contents(files_for_rules, texts, problems, zip_mode=False)
    left = [path for path in meta["externals"] if ignored(path, meta["ignore"])]
    return problems, {"files": sorted(files), "externals": meta["externals"], "left_out": left}


# --- zip mode -----------------------------------------------------------------------------------------------------

def read_zip(zf):
    """(problems, files, texts, modules) of a package zip: files and texts of the addon folder, relative to it, and
    {module: (files, texts)} for each module folder; problems for any other top folder or a missing one."""
    problems = []
    names = [n for n in zf.namelist() if not n.endswith("/")]
    tops = {n.split("/", 1)[0] for n in names}
    check_held({part for n in names for part in n.split("/")[:-1]}, problems)
    expected = {ADDON, *MODULES}
    if tops != expected:
        problems.append(f"the zip must have the top folders {sorted(expected)} (the addon and its modules), "
                        f"it has: {sorted(tops)}")
    if ADDON not in tops:
        return problems, set(), {}, {}
    files, texts = set(), {}
    modules = {name: (set(), {}) for name in MODULES if name in tops}
    for n in names:
        top, _, rel = n.partition("/")
        if top in modules:
            modules[top][0].add(rel)
            if rel.endswith((".lua", ".toc")):
                modules[top][1][rel] = zf.read(n).decode("utf-8", errors="replace")
        elif top == ADDON:
            files.add(rel)
            if rel in ("LICENSE", "AzerothThreatwarden.toc") or rel.endswith((".lua", ".xml")):
                texts[rel] = zf.read(n).decode("utf-8", errors="replace")
    return problems, files, texts, modules


def check_zip(path, tag=None):
    with zipfile.ZipFile(path) as zf:
        problems, files, texts, modules = read_zip(zf)
        check_zip_contents(files, texts, modules, problems, tag)
        total = sum(i.file_size for i in zf.infolist())
    listed = sorted(files) + sorted(f"../{m}/{f}" for m, (fs, _) in modules.items() for f in fs)
    return problems, {"files": listed, "bytes": total}


def check_zip_contents(files, texts, modules, problems, tag=None):
    if files:
        check_contents(files, texts, problems, zip_mode=True, tag=tag)
    version = toc_info(texts.get("AzerothThreatwarden.toc", ""))[0].get("Version")
    for name, (module_files, module_texts) in modules.items():
        check_module(name, module_files, module_texts, problems, zip_mode=True, version=version)


# --- self-test (called by check_docs.py) --------------------------------------------------------------------------

def _zip(files):
    buf = io.BytesIO()
    with zipfile.ZipFile(buf, "w") as zf:
        for name, text in files.items():
            zf.writestr(name, text)
    buf.seek(0)
    return zipfile.ZipFile(buf)


GOOD = {
    "AzerothThreatwarden/AzerothThreatwarden.toc": "## Version: v1.0.0\nembeds.xml\nCore\\Config.lua\n",
    "AzerothThreatwarden/embeds.xml": '<Ui><Script file="Libs\\Ace3\\x.lua"/>'
                                      '<Include file="' + LIBRARY_LOADED.replace("/", "\\") + '"/></Ui>',
    "AzerothThreatwarden/Libs/Ace3/x.lua": "-- lib\n",
    **{f"AzerothThreatwarden/{rel}": "" for rel in LIBRARY_FILES},
    "AzerothThreatwarden/Core/Config.lua": "Config.DEV = false\n--[==[@debug@\nConfig.DEV = true\n--@end-debug@]==]\n",
    "AzerothThreatwarden/LICENSE": "GNU GENERAL PUBLIC LICENSE\n",
    **{f"AzerothThreatwarden/{rel}": "" for rel in REQUIRED_MEDIA},
    "AzerothThreatwarden_Plateswarden/AzerothThreatwarden_Plateswarden.toc": "## Version: v1.0.0\nModule.lua\n",
    "AzerothThreatwarden_Plateswarden/Module.lua": "-- join\n",
    "AzerothThreatwarden_Vigilwarden/AzerothThreatwarden_Vigilwarden.toc": "## Version: v1.0.0\nModule.lua\n",
    "AzerothThreatwarden_Vigilwarden/Module.lua": "-- join\n",
    "AzerothThreatwarden_News/AzerothThreatwarden_News.toc": "## Version: v1.0.0\nModule.lua\n",
    "AzerothThreatwarden_News/Module.lua": "-- join\n",
    "AzerothThreatwarden_Legend/AzerothThreatwarden_Legend.toc": "## Version: v1.0.0\nModule.lua\n",
    "AzerothThreatwarden_Legend/Module.lua": "-- join\n",
    "AzerothThreatwarden_Reports/AzerothThreatwarden_Reports.toc": "## Version: v1.0.0\nModule.lua\n",
    "AzerothThreatwarden_Reports/Module.lua": "-- join\n",
    **{f"{name}/{rel}": "" for name, rels in MODULE_MEDIA.items() for rel in rels},
}

# The self-test holds this made-up module back, beside the real ones of HELD: the rule is proved also when HELD is empty.
SELF_TEST_HELD = "AzerothThreatwarden_Heldwarden"


def self_test(problems):
    """The rules must accept a good package and refuse each kind of bad one."""
    HELD.append(SELF_TEST_HELD)
    try:
        _self_test(problems)
    finally:
        HELD.remove(SELF_TEST_HELD)


def _self_test(problems):
    def run(files, tag=None):
        with _zip(files) as zf:
            found, names, texts, modules = read_zip(zf)
            check_zip_contents(names, texts, modules, found, tag)
            return found

    def without(suffix):
        return {k: v for k, v in GOOD.items() if not k.endswith(suffix)}

    toc = "AzerothThreatwarden/AzerothThreatwarden.toc"
    mtoc = "AzerothThreatwarden_Plateswarden/AzerothThreatwarden_Plateswarden.toc"
    if run(GOOD, "v1.0.0"):
        problems.append(f"tools/check_package.py: the good test package was refused: {run(GOOD, 'v1.0.0')}")
    cases = {
        "a missing LICENSE": (without("/LICENSE"), "LICENSE"),
        "a Tests folder": ({**GOOD, "AzerothThreatwarden/Tests/a.lua": ""}, "development folder Tests/"),
        "the probe": ({**GOOD, "AzerothThreatwarden/tools/probe/a.lua": ""}, "development folder tools/"),
        "the logo sources": ({**GOOD, "AzerothThreatwarden/assets/logo.webp": ""}, "development folder assets/"),
        "a Markdown file": ({**GOOD, "AzerothThreatwarden/README.md": ""}, "documentation file"),
        "the settings of the kit's tools": ({**GOOD, "AzerothThreatwarden/kit.toml": ""}, "development or documentation file"),
        "an unfilled version": ({**GOOD, toc: GOOD[toc].replace("v1.0.0", "@project-version@")}, "did not fill it in"),
        "development mode left on": ({**GOOD, "AzerothThreatwarden/Core/Config.lua": "Config.DEV = true\n"}, "DEV = true"),
        "a Lua file nothing loads": ({**GOOD, "AzerothThreatwarden/Extra.lua": ""}, "nothing loads it"),
        "a missing icon": ({**without("/Media/logo_64.tga"), toc: GOOD[toc] + "## IconTexture: Interface\\AddOns\\AzerothThreatwarden\\Media\\logo_64\n"},
                           "TOC icon"),
        "a missing font": (without("/Fonts/Outfit-Regular.ttf"), "Outfit-Regular.ttf is not in the package"),
        "no Libs": ({k: v for k, v in GOOD.items() if "/Libs/" not in k}, "Libs"),
        "no Jobs module": (without("/AzerothLib-Jobs-1.0.lua"), "AzerothLib-Jobs-1.0.lua is not in the package"),
        "no licence of the shared library": (without("/AzerothLib/LICENSE"), "AzerothLib/LICENSE is not in the package"),
        "embeds without Jobs": ({**GOOD, "AzerothThreatwarden/embeds.xml": '<Ui><Script file="Libs\\Ace3\\x.lua"/></Ui>'},
                                "does not load Libs/AzerothLib"),
        "the shared library's tests": ({**GOOD, f"AzerothThreatwarden/{LIBRARY}Tests/a.lua": ""},
                                       "development file of the shared library"),
        "the kit": ({**GOOD, f"AzerothThreatwarden/{KIT_HELD}/Kit.xml": ""}, "would ship while nothing loads it"),
        "embeds with the kit": ({**GOOD, "AzerothThreatwarden/embeds.xml": GOOD["AzerothThreatwarden/embeds.xml"].replace(
            "</Ui>", '<Include file="Libs\\AzerothKit\\Kit.xml"/></Ui>')}, "which is held back from the package"),
        "no Plateswarden": ({k: v for k, v in GOOD.items() if "_Plateswarden/" not in k}, "top folders"),
        "no Vigilwarden": ({k: v for k, v in GOOD.items() if "_Vigilwarden/" not in k}, "top folders"),
        "no News": ({k: v for k, v in GOOD.items() if "_News/" not in k}, "top folders"),
        "no Legend": ({k: v for k, v in GOOD.items() if "_Legend/" not in k}, "top folders"),
        "no Reports": ({k: v for k, v in GOOD.items() if "_Reports/" not in k}, "top folders"),
        "News without its texture": (without("/Media/logo_news_256.tga"), "logo_news_256.tga is not in the package"),
        "another top folder": ({**GOOD, "Other/a.lua": ""}, "top folders"),
        "a module held back": ({**GOOD, f"{SELF_TEST_HELD}/{SELF_TEST_HELD}.toc": "## Version: v1.0.0\nModule.lua\n",
                                f"{SELF_TEST_HELD}/Module.lua": "-- join\n"}, "held back until its release"),
        "a module held back, inside the addon": ({**GOOD, f"AzerothThreatwarden/{SELF_TEST_HELD}/Module.lua": ""},
                                                 "held back until its release"),
        **{f"{name}, held back": ({**GOOD, f"{name}/{name}.toc": "## Version: v1.0.0\nModule.lua\n",
                                   f"{name}/Module.lua": "-- join\n"}, f"{name}/ would ship: it is held back")
           for name in HELD if name != SELF_TEST_HELD},
        "a module without its TOC": (without("Plateswarden.toc"), "AzerothThreatwarden_Plateswarden.toc is not"),
        "a module file nothing loads": ({**GOOD, "AzerothThreatwarden_Plateswarden/UI/Extra.lua": ""},
                                        "nothing loads it (not in its TOC)"),
        "a module of another version": ({**GOOD, mtoc: GOOD[mtoc].replace("v1.0.0", "v0.9.0")}, "the addon's is"),
        "a module unfilled version": ({**GOOD, mtoc: GOOD[mtoc].replace("v1.0.0", "@project-version@")},
                                      "did not fill it in"),
        "a module Markdown file": ({**GOOD, "AzerothThreatwarden_Plateswarden/README.md": ""}, "documentation file"),
    }
    for label, (files, expect) in cases.items():
        found = run(files, "v1.0.0")
        if not any(expect in p for p in found):
            problems.append(f"tools/check_package.py: {label} was not caught (got {found})")
    if not any("tag" in p for p in run(GOOD, "v2.0.0")):
        problems.append("tools/check_package.py: a TOC version that differs from the tag was not caught")
    # An installed copy of the library holds what its own .pkgmeta leaves in, and no dot file (tools/install_addon.py).
    patterns = parse_pkgmeta("package-as: AzerothLib\nignore:\n  - Examples\n  - Tests\n  - docs\n  - README.md\n")["ignore"]
    ignore = left_out_of_library("lib", patterns)
    names = ["AzerothLib-Jobs-1.0", "LICENSE", "Examples", "Tests", "docs", "README.md", ".pkgmeta", ".github"]
    left = ignore("lib", names)
    if set(names) - left != {"AzerothLib-Jobs-1.0", "LICENSE"}:
        problems.append(f"tools/check_package.py: an install would keep {sorted(set(names) - left)} of the library")
    if ignore(os.path.join("lib", "AzerothLib-Jobs-1.0"), ["AzerothLib-Jobs-1.0.lua"]):
        problems.append("tools/check_package.py: an install would leave a module file of the library out")
    # What .pkgmeta keeps out, whatever is tracked; the addon moves to the top and the licence ships.
    with open(PKGMETA, encoding="utf-8") as f:
        meta = parse_pkgmeta(f.read())
    tracked = ["LICENSE", "README.md", ".gitignore", "kit.toml", "assets/logo-source.webp", "tools/probe/AzTw_Probe/AzTw_Probe.lua",
               "docs/RELEASING.md", "Tests/run_tests.py", "AzerothThreatwarden/Core/Init.lua",
               "AzerothThreatwarden_Plateswarden/Module.lua", "AzerothThreatwarden_Vigilwarden/Module.lua",
               "AzerothThreatwarden_News/Module.lua", "AzerothThreatwarden_Legend/Module.lua",
               "AzerothThreatwarden_Reports/Module.lua",
               *(f"{name}/Module.lua" for name in HELD if name != SELF_TEST_HELD)]
    _, shipped = simulate(meta, tracked)
    expected = {"AzerothThreatwarden/LICENSE", "AzerothThreatwarden/Core/Init.lua",
                "AzerothThreatwarden_Plateswarden/Module.lua", "AzerothThreatwarden_Vigilwarden/Module.lua",
                "AzerothThreatwarden_News/Module.lua", "AzerothThreatwarden_Legend/Module.lua",
                "AzerothThreatwarden_Reports/Module.lua"}
    if set(shipped) != expected:
        problems.append(f"tools/check_package.py: .pkgmeta would ship {sorted(shipped)}, expected {sorted(expected)}")
    # The kit is pinned and stays out; an entry the packager does not honour (a slash or a comment at its end) is caught.
    kit_path = f"{ADDON}/{KIT_HELD}"
    if kit_path not in meta["externals"]:
        problems.append(f".pkgmeta: {kit_path} is not one of the externals")
    with open(PKGMETA, encoding="utf-8") as f:
        text = f.read()
    for entry, ships in ((kit_path, False), (f'"{kit_path}"', False), (kit_path + "/", True), (kit_path + "  # why", True), ("docs", True)):
        changed = parse_pkgmeta(text.replace(f"  - {kit_path}\n", f"  - {entry}\n"))
        if (kit_path in shipped_externals(changed)) != ships:
            problems.append(f"tools/check_package.py: with the `ignore` entry {entry!r} the kit was read as {'left out' if ships else 'shipped'}")
    # A held module that .pkgmeta does not ignore is caught, moved to the top or not.
    held_file = f"{SELF_TEST_HELD}/Module.lua"
    for moves in ({}, {f"{meta['package-as']}/{SELF_TEST_HELD}": SELF_TEST_HELD}):
        loose = {**meta, "move-folders": {**meta["move-folders"], **moves}}
        probe = []
        _, shipped = simulate(loose, [*tracked, held_file])
        check_held({part for inside in shipped for part in inside.split("/")[:-1]}, probe)
        if len(probe) != 1:
            problems.append(f"tools/check_package.py: a held module out of `ignore` was not caught (moves {moves})")
    # The one parser of the externals refuses an entry without a tag (tools/kit.py, through tools/fetch_libs.py).
    try:
        fetch_libs.parse_externals("externals:\n  A/Libs/B:\n    url: https://github.com/a/b\n")
        problems.append("tools/fetch_libs.py: an external without a tag was accepted")
    except ValueError:
        pass
    # The packager's marker handling, on the real file shape.
    cfg = "Config.DEV = false\n--@debug@\nConfig.DEV = true\n--@end-debug@\nx = 1\n"
    probe = []
    check_dev_code({"Core/Config.lua": cfg}, probe, filtered=False)
    check_config_block(cfg, probe)
    if probe:
        problems.append(f"tools/check_package.py: a correct debug block was refused: {probe}")
    probe = []
    check_dev_code({"Core/Config.lua": "Config.DEV = true\n"}, probe, filtered=False)
    if not probe:
        problems.append("tools/check_package.py: DEV = true outside the debug block was not caught")


def check(problems):
    found, _ = check_source()
    problems.extend(f"package: {p}" for p in found)
    self_test(problems)


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--zip", help="check a zip built by the packager instead of the sources")
    ap.add_argument("--tag", help="with --zip: the version tag the TOC must carry")
    ap.add_argument("--list", action="store_true", help="print the files of the package")
    args = ap.parse_args(argv)
    if args.zip:
        problems, info = check_zip(args.zip, args.tag)
        what = os.path.basename(args.zip)
    else:
        problems, info = check_source()
        self_test(problems)
        what = "the package as .pkgmeta describes it"
    if args.list:
        print(f"#### Package contents: {what}\n```")
        for f in info.get("files", []):
            print(f)
        for path, (url, tag) in info.get("externals", {}).items():
            out = " (fetched, left out of the package)" if path in info["left_out"] else ""
            print(f"(external) {path} <- {url} @ {tag}{out}")
        if "bytes" in info:
            print(f"{len(info['files'])} files, {info['bytes']:,} bytes unpacked")
        print("```")
    for p in problems:
        print(p)
    print(f"Package check of {what}: {len(problems)} problem(s).")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
