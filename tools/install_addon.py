"""Adapted from Azeroth Accord (tools/install_addon.py), same owner, GPL-3.0 (ADR 0012).

Copies the addon (AzerothThreatwarden/, including the fetched Libs) and its modules (AzerothThreatwarden_Plateswarden/,
the drawn plates, ADR 0026, and AzerothThreatwarden_Vigilwarden/, the comforts, ADR 0031) into the WoW AddOns folder, as
folders next to each other like the release zip (Vigilwarden is in it from v0.21.0), and AzerothThreatwarden_News/ (the What's
new popup, which the addon loads by itself, ADR 0036; in the zip from v0.24.0). Of the shared library (Libs/AzerothLib,
ADR 0039) it copies only what a release holds: not its tests, documents and tools. What the `ignore:` of .pkgmeta keeps out of the
release stays out here too: today the kit (Libs/AzerothKit, ADR 0044).

The folder is read from tools/local.ini (git-ignored); see tools/local.example.ini.
Run tools/fetch_libs.py first. Usage: python -I -X utf8 tools/install_addon.py
"""
import configparser
import os
import shutil
import sys

TOOLS = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, TOOLS)   # isolated mode (-I) leaves it out
import check_package  # noqa: E402  (its reader of .pkgmeta and the rule for the shared library)

ROOT = os.path.dirname(TOOLS)
SOURCE = os.path.join(ROOT, "AzerothThreatwarden")
INI = os.path.join(TOOLS, "local.ini")
NAME = "AzerothThreatwarden"
FOLDERS = [NAME, NAME + "_Plateswarden", NAME + "_Vigilwarden", NAME + "_News",
           NAME + "_Legend", NAME + "_Reports"]   # the addon, its modules (ADR 0026, 0031, 0036, 0043, M18.15)


def main():
    if not os.path.isfile(INI):
        print("tools/local.ini is missing: copy tools/local.example.ini to tools/local.ini and set [paths] addons "
              "to your AddOns folder.")
        return 1
    cfg = configparser.ConfigParser(interpolation=None)
    cfg.read(INI, encoding="utf-8-sig")   # utf-8-sig: Windows editors may add a byte order mark
    addons = cfg.get("paths", "addons", fallback="").strip().strip('"')
    if not addons or "<" in addons:
        print("tools/local.ini has no real [paths] addons value (still the placeholder?).")
        return 1
    if not os.path.isdir(addons):
        print(f"The AddOns folder does not exist: {addons}")
        return 1
    if not os.path.isfile(os.path.join(SOURCE, "Libs", "Ace3", "LibStub", "LibStub.lua")):
        print("The libraries are missing: run python -I -X utf8 tools/fetch_libs.py first.")
        return 1
    library = os.path.join(SOURCE, "Libs", "AzerothLib")
    rules = os.path.join(library, ".pkgmeta")
    if not os.path.isfile(rules):
        print("The shared library is missing: run python -I -X utf8 tools/fetch_libs.py first.")
        return 1
    with open(rules, encoding="utf-8") as f:
        patterns = check_package.parse_pkgmeta(f.read())["ignore"]
    with open(check_package.PKGMETA, encoding="utf-8") as f:
        of_addon = check_package.left_out_of_library(ROOT, check_package.parse_pkgmeta(f.read())["ignore"])
    common = shutil.ignore_patterns(".fetched", "*.md", "tests", ".git*")
    of_library = check_package.left_out_of_library(library, patterns)

    def ignore(folder, names):
        inside = folder == library or folder.startswith(library + os.sep)
        return common(folder, names) | of_addon(folder, names) | (of_library(folder, names) if inside else set())

    for name in FOLDERS:
        target = os.path.join(addons, name)
        if os.path.isdir(target):
            shutil.rmtree(target)
        shutil.copytree(os.path.join(ROOT, name), target, ignore=ignore)
        print(f"Installed {name} into {target}.")
    print("In game: /reload, then check the AddOns list (the modules can be unticked there; the game remembers it).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
