"""A new language is one file and one TOC line (SPEC-08 LOC-01, LOC-02): in a temporary copy of the project, adds a
partial Locales/deDE.lua and, since M19.2, a partial Locales/ruRU.lua of another script (Cyrillic, drawn with the
addon's Noto Sans, SPEC-08 §11.2) with their TOC lines, runs tools/check_addon.py and tools/check_fonts.py (LOC-07) on
it and then, with the copy's own run_tests.py, Tests/copy/partial_locale.lua and the tests that read the languages.
Called by Tests/run_tests.py.
"""
import os
import shutil
import sys

import parallel

# Two partial files written by translators ("reviewed", SPEC-08 LOC-08): one Latin, one Cyrillic.
PARTIAL_LOCALES = {
    "deDE": {
        "LANGUAGE_NAME": "Deutsch",
        "LANGUAGE_NAME_EN": "German",
        "LANGUAGE_REVIEW": "reviewed",
        "COMING_SOON": "Dieser Teil kommt bald.",
        "STATE_DANGER": "GEFAHR",
        "TAB_SETTINGS": "Optionen",
    },
    "ruRU": {
        "LANGUAGE_NAME": "Русский",
        "LANGUAGE_NAME_EN": "Russian",
        "LANGUAGE_REVIEW": "reviewed",
        "COMING_SOON": "Эта часть скоро появится.",
        "STATE_DANGER": "ОПАСНО",
    },
}
SUITES = ("test_partial_locale", "test_locales", "test_language", "test_config", "test_settings", "test_ui_texts",
          "test_coach_wording")


def build(root, copy, addon):
    for folder in (addon, addon + "_Plateswarden", addon + "_Vigilwarden", addon + "_News", addon + "_Legend", addon + "_Reports",
                   "Tests", "tools"):   # with the modules
        shutil.copytree(os.path.join(root, folder), os.path.join(copy, folder),
                        ignore=shutil.ignore_patterns("__pycache__"))
    for name in (".pkgmeta", "kit.toml"):   # what tools/check_addon.py reads, with the kit in the addon's Libs
        shutil.copy(os.path.join(root, name), os.path.join(copy, name))
    os.makedirs(os.path.join(copy, "docs"))
    shutil.copy(os.path.join(root, "docs", "third-party.md"), os.path.join(copy, "docs"))
    shutil.copy(os.path.join(copy, "Tests", "copy", "partial_locale.lua"),
                os.path.join(copy, "Tests", "test_partial_locale.lua"))
    toc = os.path.join(copy, addon, addon + ".toc")
    with open(toc, encoding="utf-8", newline="") as f:
        text = f.read()
    anchor = "Locales\\itIT.lua\n"
    assert anchor in text, "the TOC no longer lists Locales\\itIT.lua"
    for code, strings in PARTIAL_LOCALES.items():
        lines = "".join(f'\t{key} = "{value}",\n' for key, value in strings.items())
        with open(os.path.join(copy, addon, "Locales", code + ".lua"), "w", encoding="utf-8", newline="\n") as f:
            f.write(f'local _, ns = ...\n\nns.Locale.Register("{code}", {{\n' + lines + "})\n")
        if f"{code}.lua" not in text:   # once a real file ships, the partial one takes its place
            text = text.replace(anchor, anchor + "Locales\\" + code + ".lua\n")
    with open(toc, "w", encoding="utf-8", newline="") as f:
        f.write(text)


def units(root, addon, api_dump, folder):
    """Builds the copy in `folder` and returns the commands to run on it: they only read it, so they can run together."""
    copy = os.path.join(folder, "new-language")
    os.makedirs(copy)
    build(root, copy, addon)
    env = dict(os.environ, AZTW_IN_COPY="1", AZTW_API_DUMP=api_dump, AZTW_LONG="0", PYTHONIOENCODING="utf-8",
               PYTHONDONTWRITEBYTECODE="1", AZTW_WATCH_PARENT="1")
    commands = [("tools/check_addon.py", [os.path.join(copy, "tools", "check_addon.py")]),
                ("tools/check_fonts.py", [os.path.join(copy, "tools", "check_fonts.py")])]
    commands += [(s, [os.path.join(copy, "Tests", "run_tests.py"), s, "--jobs", "1"]) for s in SUITES]
    return [parallel.Unit(label, [sys.executable, "-X", "utf8"] + command, cwd=copy, env=env,
                          cost=100 if label in SUITES else 1) for label, command in commands]


def problems(result):
    """What is wrong with the result of one of the commands (nothing: the new language needed nothing else)."""
    label = result.unit.name
    if result.problem or result.code != 0:
        tail = result.output.strip().splitlines()
        failures = [line for line in tail if "FAIL" in line or ".lua:" in line]
        return [f"{label} failed in the copy{': ' + result.problem if result.problem else ''}:\n    "
                + "\n    ".join((failures or tail)[-20:])]
    if label == "tools/check_addon.py" and "Locales/deDE.lua:" not in result.output:
        return ["check_addon.py gave no missing-keys warning for the partial deDE"]
    return []
