"""Installs the addon and its modules in the AddOns folder of the game, to try them: the install-addon of azeroth-kit,
with the one rule of this addon on top (M28.2).

Run python -I -X utf8 tools/kit.py fetch first. Usage:

  python -I -X utf8 tools/install_addon.py [--addons <folder>]

The kit's tool (AzerothThreatwarden/Libs/AzerothKit/tools/install_addon.py, never edited) copies each folder of `folders`
in kit.toml, as the package holds them: what the `ignore:` of .pkgmeta and of each external names stays out, and so do the
files whose name begins with a dot and the Markdown files. The folder is `addons` of [paths] in tools/local.ini
(git-ignored, see tools/local.example.ini) or --addons; a working copy without a tools/local.ini takes the one of the main
copy. Everything is copied before anything is replaced, and the saved settings stay.

Ours: the kit is fetched and nothing loads it (ADR 0044), so it stays out here too, as in the package (KIT_HELD of
tools/check_package.py). The kit's tool never leaves out an external by an `ignore:` line.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))   # isolated mode (-I) leaves it out
import check_package  # noqa: E402  (KIT_HELD)
import kit_bridge  # noqa: E402


def load():
    """The kit's install_addon, with the kit itself left out of what it copies."""
    tool = kit_bridge.load("install_addon")
    stays_out = tool.what_stays_out
    held = f"{check_package.ADDON}/{check_package.KIT_HELD}"

    def with_the_kit_held(root):
        out = stays_out(root)
        return lambda path: path == held or out(path)

    tool.what_stays_out = with_the_kit_held
    return tool


def main(argv=None):
    try:
        tool = load()
    except kit_bridge.Missing as e:
        print(e)
        return 1
    code = tool.main(sys.argv[1:] if argv is None else argv)
    if code == 0:
        print("The modules can be unticked in the AddOns list; the game remembers it.")
    return code


if __name__ == "__main__":
    sys.exit(main())
