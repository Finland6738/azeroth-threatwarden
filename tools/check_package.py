"""Offline check of what the release package contains (ADR 0011, docs/RELEASING.md): the check of azeroth-kit, then the
rules only this addon has (M28.2). No network, no secrets.

Adapted from Azeroth Accord (tools/check_package.py), same owner, GPL-3.0 (ADR 0012).

  python -I -X utf8 tools/check_package.py
      What the BigWigs packager would put in the zip, worked out from .pkgmeta, the files git tracks and what was fetched.
      Add --list to print the files.
  python -I -X utf8 tools/check_package.py --zip .release/AzerothThreatwarden-v0.1.0.zip [--tag v0.1.0] [--list]
      A zip the packager really built, with the same rules plus: the version in the TOC was filled in (and is the tag).
      It is also compared with what was worked out, so run it on the same commit.

It needs the fetched libraries and the kit: python -I -X utf8 tools/kit.py fetch.

The kit's check_package (AzerothThreatwarden/Libs/AzerothKit/tools/check_package.py, never edited) reads .pkgmeta as the
packager does and says: every game file of the shipped folders of kit.toml, of the libraries and their licences is there,
nothing else is at the top, each TOC is where the game sees it and what it loads is inside, each font has its licence, no
test, tool or document ships, and no line of .pkgmeta ends with a comment. Its one exception here is [allow.package] of
kit.toml: the kit itself, which is fetched and held back.

The rules only this addon has, on the same files:

The package has the addon AzerothThreatwarden/ and its modules AzerothThreatwarden_Plateswarden/ (the drawn plates),
AzerothThreatwarden_Vigilwarden/ (awareness around the fight), AzerothThreatwarden_News/ (the What's new popup, loaded on
demand, ADR 0036), AzerothThreatwarden_Legend/ and AzerothThreatwarden_Reports/, each of which the player can untick in
the AddOns list; the modules ship in every package, also while their switches are off. A module of HELD is in the
repository but must not ship: the check fails if a package has it. HELD is empty since v0.24.0 (M25.R); the next module
to be held back goes there again. The self-test proves the rule with a made-up module.

The GPL-3.0 LICENSE ships; Tests/, docs/, tools/ (with the probe), assets/, .github and other development files do not;
the textures, fonts and font licences of Media/ are there; no packaged Lua file can run as a development build (the
`--@debug@` block of Core/Config.lua is commented out by the packager, so Config.DEV is false in a release); every Lua
file is loaded by its TOC; the texture the TOC names as IconTexture ships. Each module has the same version as the addon,
filled in by the packager.

The shared library (ADR 0039): embeds.xml loads Jobs, the one module taken of azeroth-lib, and the package holds it with
the library's MIT licence and without its development files.

The kit (ADR 0044): while nothing loads it, its 13 MB must stay out of the package. KIT_HELD says so, the `ignore:` of
.pkgmeta does it, and the check fails when the kit would ship or when a TOC or embeds.xml loads it.

Also called by tools/check_docs.py (with a self-test of the rules on small made-up packages).
"""
import argparse
import os
import re
import sys
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import fetch_libs  # noqa: E402  (the one parser of the externals block)
import kit_bridge  # noqa: E402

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


# --- a package, as worked out or as made ------------------------------------------------------------------------------

def check_package_files(files, read, zip_mode, tag=None):
    """files: the paths of the package, from its top. read(path): the text of one. Returns the problems."""
    problems = []
    check_held({part for path in files for part in path.split("/")[:-1]}, problems)
    tops = {path.split("/", 1)[0] for path in files}
    expected = {ADDON, *MODULES}
    if tops != expected:
        problems.append(f"the package must have the top folders {sorted(expected)} (the addon and its modules), "
                        f"it has: {sorted(tops)}")

    def folder(name, wanted):
        inside = {path[len(name) + 1:] for path in files if path.startswith(name + "/")}
        return inside, {rel: read(f"{name}/{rel}") for rel in inside if rel in wanted or rel.endswith((".lua", ".xml"))}

    names, texts = folder(ADDON, ("LICENSE", ADDON + ".toc"))
    if names:
        check_contents(names, texts, problems, zip_mode, tag=tag)
    version = toc_info(texts.get(ADDON + ".toc", ""))[0].get("Version")
    for name in MODULES:
        names, texts = folder(name, (name + ".toc",))
        if not names:
            problems.append(f"the module {name}/ would not ship: add it to move-folders in .pkgmeta")
            continue
        check_module(name, names, {k: v for k, v in texts.items() if not k.endswith(".xml")}, problems, zip_mode, version)
    return problems


def externals():
    with open(PKGMETA, encoding="utf-8") as f:
        return fetch_libs.parse_externals(f.read())


def check_source():
    """(problems, files) of the package as .pkgmeta describes it."""
    try:
        kit_check = kit_bridge.load("check_package")
        sources = kit_check.Sources(ROOT)
    except kit_bridge.Missing as e:
        return [str(e)], []
    except (kit_check.repo.ToolError, kit_check.kit.KitError) as e:
        return [str(e)], []
    files = set(sources.shipped)
    problems = kit_check.problems_of(sources, files, sources.read)
    problems += check_package_files(files, sources.read, zip_mode=False)
    if f"{ADDON}/{KIT_HELD}" not in externals():
        problems.append(f".pkgmeta: {ADDON}/{KIT_HELD} is not one of the externals")
    return problems, sorted(files)


def check_zip(path, tag=None):
    """(problems, files) of a package the packager made: its zip, or the folder that holds its folders."""
    kit_check = kit_bridge.load("check_package")
    problems, _ = kit_check.check_made(ROOT, path)
    files, read = kit_check.made_package(path)
    problems += check_package_files(files, read, zip_mode=True, tag=tag)
    return problems, sorted(files)


# --- self-test (called by check_docs.py) --------------------------------------------------------------------------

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
        return check_package_files(set(files), files.__getitem__, zip_mode=True, tag=tag)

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
        try:
            problems, files = check_zip(args.zip, args.tag)
        except (kit_bridge.Missing, OSError, zipfile.BadZipFile) as e:
            problems, files = [str(e)], []
        except Exception as e:   # the kit's ToolError or KitError: its message, no stack
            if type(e).__name__ not in ("ToolError", "KitError"):
                raise
            problems, files = [str(e)], []
        what = os.path.basename(args.zip)
    else:
        problems, files = check_source()
        self_test(problems)
        what = "the package as .pkgmeta describes it"
    if args.list:
        print(f"#### Package contents: {what}\n```")
        for name in files:
            print(name)
        for path, (url, tag) in externals().items():
            out = " (fetched, left out of the package)" if path.endswith(KIT_HELD) else ""
            print(f"(external) {path} <- {url} @ {tag}{out}")
        if args.zip and os.path.isfile(args.zip):
            with zipfile.ZipFile(args.zip) as archive:
                print(f"{len(files)} files, {sum(i.file_size for i in archive.infolist()):,} bytes unpacked")
        print("```")
    for p in problems:
        print(p)
    print(f"Package check of {what}: {len(problems)} problem(s).")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
