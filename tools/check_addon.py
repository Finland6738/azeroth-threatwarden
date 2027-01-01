"""Offline checks of the addon folder: TOC fields, listed files, embeds.xml (Libs only when fetched), the locale tables,
colours and media.

Adapted from Azeroth Accord (tools/check_addon.py), same owner, GPL-3.0 (ADR 0012).

  * TOC: Interface 16001, the required fields (SPEC-01, ADR 0011), every listed file exists, every Lua file of the addon
    is loaded, the Addon Compartment functions named by the TOC are defined.
  * embeds.xml loads only libraries pinned in .pkgmeta (their files are checked once tools/fetch_libs.py fetched them).
  * Locales (ADR 0009, SPEC-08 §7): every file of Locales/ registers the table of its own language, one `KEY = "text"`
    per line, with its LANGUAGE_NAME, and loads before Core/Init.lua; itIT has every key of enUS, another language may
    lack some (counted as a warning: they show in English); no translation has an unknown key, other placeholders than
    English (kind and order) or an empty string, and no string holds a colour or texture code; every L["KEY"] or L.KEY
    used in the code exists in enUS. M19.2 (SPEC-08 LOC-08): every file says who wrote it (LANGUAGE_REVIEW: "source" for
    enUS only, "machine" for a file written by an AI, "reviewed") and its English name (LANGUAGE_NAME_EN, ASCII); a
    "machine" file has every key of enUS.
  * No colour outside UI/Theme.lua (a line that must write one says `theme-ok`).
  * Media: every media path used exists, every file of Media/ is described in docs/third-party.md and (but the font
    licences) listed in UI/Assets.lua, every font folder has its licence text, and once the logo texture exists the TOC
    shows it as IconTexture. The fonts of other scripts stay within their budgets (SPEC-09 Q116, M19.2): Noto Sans and
    Noto Sans JP, each family in all, the budgets of tools/make_fonts.py.
  * Modules (ADR 0026): each folder of MODULES next to the addon has its TOC (the same Interface, the required fields,
    ## Dependencies on the addon, the addon's logo, no SavedVariables), lists every Lua file it has and only files that
    exist, starts with Module.lua (the join), and has no Libs/, Locales/ or Media/ of its own: its strings, textures and
    fonts are the addon's, so its locale keys and media paths are checked against the addon's, and its colours too. The folder
    of ON_DEMAND (ADR 0036) and those of LEGEND (M18.15) and REPORTS (M27.2) are loaded by the addon and not at the login: they alone have
    ## LoadOnDemand: 1 and may have Locales/ and Media/ of their own; ON_DEMAND says its newest news in ## X-News-Latest (a
    version or none).

Usage: python -I -X utf8 tools/check_addon.py (also called by tools/check_docs.py, with a self-test on made-up addons)
"""
import os
import re
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import fetch_libs  # noqa: E402  (the one parser of the externals block)
import make_fonts  # noqa: E402  (the budgets of the fonts, SPEC-09 Q116)

NAME = "AzerothThreatwarden"
INTERFACE = "16001"
REQUIRED_TOC_KEYS = ("Title", "Notes", "Notes-itIT", "Author", "Version", "X-Credits")
EXACT_TOC = {
    "SavedVariables": NAME + "DB",
    "SavedVariablesPerCharacter": NAME + "CharDB",
    "AddonCompartmentFunc": NAME + "_OnAddonCompartmentClick",
    "AddonCompartmentFuncOnEnter": NAME + "_OnAddonCompartmentEnter",
    "AddonCompartmentFuncOnLeave": NAME + "_OnAddonCompartmentLeave",
    "X-License": "GPL-3.0",
}
COMPARTMENT_KEYS = ("AddonCompartmentFunc", "AddonCompartmentFuncOnEnter", "AddonCompartmentFuncOnLeave")
ICON = "Interface\\AddOns\\" + NAME + "\\Media\\logo_64"
BASE_LOCALE = "enUS"
COMPLETE_LOCALES = ("itIT",)   # translations that must have every key (SPEC-08 LOC-02); a "machine" file too (LOC-08)
REVIEWS = ("source", "machine", "reviewed")   # the values of LANGUAGE_REVIEW (SPEC-08 LOC-08)
# the font families of other scripts and their budget in bytes, all their .ttf files together (SPEC-09 Q116)
FONT_BUDGETS = {"NotoSans": make_fonts.NOTO_BUDGET, "NotoSansJP": make_fonts.JP_BUDGET,
                "NotoSansKR": make_fonts.KR_BUDGET, "NotoSansSC": make_fonts.SC_BUDGET}
ON_DEMAND = NAME + "_News"   # the folder the addon loads by itself when there is news to show (ADR 0036)
LEGEND = NAME + "_Legend"     # the in-game legend, loaded when its page is opened (M18.15); it has no news of its own
REPORTS = NAME + "_Reports"   # the reports, the replay and the charts, loaded when one is opened (M27.2, ADR 0043)
LOADED_ON_DEMAND = (ON_DEMAND, LEGEND, REPORTS)
MODULES = (NAME + "_Plateswarden", NAME + "_Vigilwarden", ON_DEMAND, LEGEND, REPORTS)   # folders next to the addon (ADR 0026, 0031, 0036)
MODULE_REQUIRED_TOC_KEYS = ("Title", "Notes", "Notes-itIT", "Author", "Version")
MODULE_EXACT_TOC = {"Dependencies": NAME, "IconTexture": ICON, "X-License": "GPL-3.0"}
MODULE_FORBIDDEN_TOC = ("SavedVariables", "SavedVariablesPerCharacter")
MODULE_FORBIDDEN_FOLDERS = ("Libs", "Locales", "Media")
ON_DEMAND_FORBIDDEN_FOLDERS = ("Libs",)   # its texts and its logo are its own (ADR 0036)
MODULE_FIRST = "Module.lua"


def _path(base, rel):
    return os.path.join(base, *re.split(r"[\\/]", rel.strip()))


def _read(path):
    with open(path, encoding="utf-8") as f:
        return f.read()


def read_toc(text):
    meta, files = {}, []
    for line in text.splitlines():
        m = re.match(r"^##\s*([\w-]+)\s*:\s*(.*)$", line)
        if m:
            meta[m.group(1)] = m.group(2).strip()
        elif line.strip() and not line.startswith("#"):
            files.append(line.strip())
    return meta, files


class Addon:
    """The paths of one repository (the real one, or a made-up one in the self-test)."""

    def __init__(self, root):
        self.root = root
        self.dir = os.path.join(root, NAME)
        self.toc = os.path.join(self.dir, NAME + ".toc")

    def rel(self, path):
        return os.path.relpath(path, self.root).replace(os.sep, "/")

    def lua_files(self, folder=None):
        """Every Lua file of the addon (or of the module `folder`) except the libraries."""
        top = folder or self.dir
        for folder, subfolders, names in os.walk(top):
            if folder == top and "Libs" in subfolders:
                subfolders.remove("Libs")
            subfolders.sort()
            for name in sorted(names):
                if name.endswith(".lua"):
                    yield os.path.join(folder, name)

    def module_dirs(self):
        return [os.path.join(self.root, name) for name in MODULES]

    def all_lua_files(self):
        """The addon's Lua files, then each module's that exists."""
        yield from self.lua_files()
        for folder in self.module_dirs():
            if os.path.isdir(folder):
                yield from self.lua_files(folder)


# --- TOC and embeds ------------------------------------------------------------------------------------------------

def check_embeds(addon, embeds, externals, loaded, problems):
    base = os.path.dirname(embeds)
    for kind, rel in re.findall(r'<(Script|Include)\s+file="([^"]+)"', _read(embeds)):
        target = os.path.normpath(_path(base, rel))
        inside = os.path.relpath(target, addon.dir).replace(os.sep, "/")
        loaded.add(inside)
        if inside.startswith("Libs/"):
            pinned = any((NAME + "/" + inside).startswith(e + "/") for e in externals)
            if not pinned:
                problems.append(f"{addon.rel(embeds)}: {rel} is not under an external pinned in .pkgmeta")
            if not os.path.isdir(os.path.join(addon.dir, "Libs")):
                continue   # libraries are fetched, not committed
        if not os.path.isfile(target):
            problems.append(f"{addon.rel(embeds)}: missing {rel}")
        elif kind == "Include" and rel.lower().endswith(".xml"):
            check_embeds(addon, target, externals, loaded, problems)


def check_toc(addon, problems):
    if not os.path.isfile(addon.toc):
        problems.append(f"{NAME}/{NAME}.toc is missing")
        return None
    meta, files = read_toc(_read(addon.toc))
    if meta.get("Interface") != INTERFACE:
        problems.append(f"TOC Interface is {meta.get('Interface')!r}, expected {INTERFACE}")
    for key in REQUIRED_TOC_KEYS:
        if not meta.get(key):
            problems.append(f"TOC is missing ## {key}")
    for key, value in EXACT_TOC.items():
        if meta.get(key) != value:
            problems.append(f"TOC ## {key} is {meta.get(key)!r}, expected {value!r}")
    if not files:
        problems.append("TOC lists no files")
    pkgmeta = os.path.join(addon.root, ".pkgmeta")
    externals = fetch_libs.parse_externals(_read(pkgmeta)) if os.path.isfile(pkgmeta) else {}
    loaded = set()
    for rel in files:
        target = _path(addon.dir, rel)
        loaded.add(rel.replace("\\", "/"))
        if not os.path.isfile(target):
            problems.append(f"TOC lists a missing file: {rel}")
        elif rel.lower().endswith(".xml"):
            check_embeds(addon, target, externals, loaded, problems)
    code = []
    for path in addon.lua_files():
        inside = os.path.relpath(path, addon.dir).replace(os.sep, "/")
        if inside not in loaded:
            problems.append(f"{NAME}/{inside} is not listed in the TOC")
        code.append(_read(path))
    code = "\n".join(code)
    for key in COMPARTMENT_KEYS:
        function = meta.get(key)
        if function and not re.search(r"^function\s+" + re.escape(function) + r"\s*\(", code, re.M):
            problems.append(f"TOC ## {key} names {function}, which no file defines")
    return meta


# --- locales -------------------------------------------------------------------------------------------------------

# Register("xxXX", { the marks }, function() return { the rest } end) (SPEC-08 LOC-11), or one plain table
REGISTER = re.compile(r'^ns\.Locale\.Register\(\s*"(\w+)"\s*,\s*\{[ \t]*\n(.*?)^\}'
                      r'(?:,\s*function\s*\(\)\s*return\s*\{[ \t]*\n(.*?)^\}\s*end)?\)', re.M | re.S)
# Add("xxXX", function() return { the strings } end): a file of the folder of the reports (M27.4, ADR 0043)
ADD = re.compile(r'^ns\.Locale\.Add\(\s*"(\w+)"\s*,\s*function\s*\(\)\s*return\s*\{[ \t]*\n(.*?)^\}\s*end\)', re.M | re.S)
LOCALE_LINE = re.compile(r'^\s*([A-Z][A-Z0-9_]*)\s*=\s*"((?:[^"\\]|\\.)*)"\s*,?\s*(?:--.*)?$')
ESCAPE = re.compile(r"\\(\d{1,3}|.)")
PLACEHOLDER = re.compile(r"%(?:%|[-+ #0]*\d*(?:\.\d+)?[cdiouxXeEfgGqs])")
GAME_CODE = re.compile(r"\|[cCrRtT]")
KEY_USE = re.compile(r'(?<![\w.])(?:ns\.)?L(?:\[\s*"(\w+)"\s*\]|\.([A-Z][A-Z0-9_]*)\b)')


def unescape(text):
    """The text of a Lua string literal, as far as the checks need it (\\n, \\", \\124 and the like)."""
    def one(m):
        e = m.group(1)
        if e.isdigit():
            return chr(int(e))
        return {"n": "\n", "t": "\t"}.get(e, e)
    return ESCAPE.sub(one, text)


def table_strings(addon, path, body, problems):
    """{key: text} of the lines of a table of texts: one KEY = "text" each, no key twice, no empty text, no game code."""
    strings = {}
    for line in body.splitlines():
        if not line.strip() or line.strip().startswith("--"):
            continue
        entry = LOCALE_LINE.match(line)
        if not entry:
            problems.append(f"{addon.rel(path)}: a line that is not one KEY = \"text\": {line.strip()[:60]}")
        elif entry.group(1) in strings:
            problems.append(f"{addon.rel(path)}: {entry.group(1)} is defined twice")
        else:
            strings[entry.group(1)] = unescape(entry.group(2))
    for key, text in strings.items():
        if not text.strip():
            problems.append(f"{addon.rel(path)}: {key} is an empty string")
        if GAME_CODE.search(text):
            problems.append(f"{addon.rel(path)}: {key} holds a colour or texture code (colours are UI/Theme.lua's)")
    return strings


def reports_strings(addon, code, problems):
    """{key: text} of the texts the folder of the reports adds to a language of the core (ADR 0043); none without the file."""
    path = os.path.join(addon.root, REPORTS, "Locales", code + ".lua")
    if not os.path.isfile(path):
        return {}
    m = ADD.search(_read(path))
    if not m:
        problems.append(f"{addon.rel(path)}: no ns.Locale.Add(\"{code}\", function() return {{ ... }} end)")
        return {}
    if m.group(1) != code:
        problems.append(f"{addon.rel(path)}: adds to {m.group(1)!r}, the file name says {code!r}")
    return table_strings(addon, path, m.group(2), problems)


def locale_strings(addon, path, problems):
    """{key: text} of one file of Locales/, None when it has no table."""
    code = os.path.splitext(os.path.basename(path))[0]
    m = REGISTER.search(_read(path))
    if not m:
        problems.append(f"{addon.rel(path)}: no ns.Locale.Register(\"{code}\", {{ ... }}) table")
        return None
    if m.group(1) != code:
        problems.append(f"{addon.rel(path)}: registers {m.group(1)!r}, the file name says {code!r}")
    strings = table_strings(addon, path, m.group(2) + (m.group(3) or ""), problems)
    if "LANGUAGE_NAME" not in strings:
        problems.append(f"{addon.rel(path)}: LANGUAGE_NAME (the language's name in that language) is missing")
    english_name = strings.get("LANGUAGE_NAME_EN")
    if english_name is None:
        problems.append(f"{addon.rel(path)}: LANGUAGE_NAME_EN (the language's name in English) is missing")
    elif not english_name.isascii():
        problems.append(f"{addon.rel(path)}: LANGUAGE_NAME_EN must be the English name, in ASCII letters")
    review = strings.get("LANGUAGE_REVIEW")
    if review not in REVIEWS:
        problems.append(f"{addon.rel(path)}: LANGUAGE_REVIEW is {review!r}, expected one of {', '.join(REVIEWS)} "
                        "(SPEC-08 LOC-08)")
    elif (review == "source") != (code == BASE_LOCALE):
        problems.append(f"{addon.rel(path)}: LANGUAGE_REVIEW \"source\" belongs to {BASE_LOCALE} only")
    return strings


def placeholders_differ(english, text):
    wanted = PLACEHOLDER.findall(english)
    if PLACEHOLDER.findall(text) != wanted:
        return True
    # a format string: a lone % (a half-typed placeholder) would break it
    return bool(wanted) and PLACEHOLDER.sub("", text).count("%") > PLACEHOLDER.sub("", english).count("%")


def on_demand_keys(addon):
    """The keys of the English file of the folder loaded on demand (its own table of texts, SPEC-13 §5.1); none without it."""
    path = os.path.join(addon.root, ON_DEMAND, "Locales", BASE_LOCALE + ".lua")
    if not os.path.isfile(path):
        return set()
    return {m.group(1) for m in (LOCALE_LINE.match(line) for line in _read(path).splitlines()) if m}


def check_locales(addon, problems, warnings):
    folder = os.path.join(addon.dir, "Locales")
    names = sorted(f for f in os.listdir(folder) if f.endswith(".lua")) if os.path.isdir(folder) else []
    for required in [BASE_LOCALE] + list(COMPLETE_LOCALES):
        if required + ".lua" not in names:
            problems.append(f"{NAME}/Locales/{required}.lua is missing (ADR 0009)")
    if BASE_LOCALE + ".lua" not in names:
        return
    files = read_toc(_read(addon.toc))[1]
    listed = [f.replace("\\", "/") for f in files]
    if "Core/Init.lua" in listed:
        for name in names:
            rel = "Locales/" + name
            if rel in listed and listed.index(rel) > listed.index("Core/Init.lua"):
                problems.append(f"TOC: {rel} must be listed before Core\\Init.lua, with the other languages")
    base = locale_strings(addon, os.path.join(folder, BASE_LOCALE + ".lua"), problems) or {}
    reports = reports_strings(addon, BASE_LOCALE, problems)
    for key in sorted(base.keys() & reports.keys()):
        problems.append(f"{key} is in the core's Locales/ and in {REPORTS}/Locales/: one of the two only (ADR 0043)")
    own_folder = os.path.join(addon.root, REPORTS, "Locales")
    for name in sorted(os.listdir(own_folder)) if os.path.isdir(own_folder) else []:
        if name not in names:
            problems.append(f"{REPORTS}/Locales/{name}: the core has no language {name[:-4]}")
    for name in names:
        if name == BASE_LOCALE + ".lua":
            continue
        strings = locale_strings(addon, os.path.join(folder, name), problems)
        if strings is None:
            continue
        own = reports_strings(addon, name[:-4], problems)
        for key in sorted(own.keys() - reports.keys()):
            problems.append(f"{REPORTS}/Locales/{name}: {key} is not a key of its enUS.lua")
        for key in sorted(own.keys() & reports.keys()):
            if placeholders_differ(reports[key], own[key]):
                problems.append(f"{REPORTS}/Locales/{name}: {key} has other placeholders than English "
                                f"({' '.join(PLACEHOLDER.findall(reports[key])) or 'none'}, in this order)")
        if strings.get("LANGUAGE_REVIEW") == "machine" or name[:-4] in COMPLETE_LOCALES:
            for key in sorted(reports.keys() - own.keys()):
                problems.append(f"{REPORTS}/Locales/{name}: {key} is missing (this language is complete, SPEC-08 LOC-08)")
        elif reports.keys() - own.keys():
            warnings.append(f"{REPORTS}/Locales/{name}: {len(reports.keys() - own.keys())} of {len(reports)} keys missing "
                            "(they show in English)")
        for key in sorted(strings.keys() - base.keys()):
            problems.append(f"Locales/{name}: {key} is not an English key (typo?)")
        for key in sorted(strings.keys() & base.keys()):
            if placeholders_differ(base[key], strings[key]):
                problems.append(f"Locales/{name}: {key} has other placeholders than English "
                                f"({' '.join(PLACEHOLDER.findall(base[key])) or 'none'}, in this order)")
        missing = sorted(base.keys() - strings.keys())
        if strings.get("LANGUAGE_REVIEW") == "machine":
            for key in missing:
                problems.append(f"Locales/{name}: {key} is missing (a machine translation is complete, SPEC-08 LOC-08)")
        elif os.path.splitext(name)[0] in COMPLETE_LOCALES:
            for key in missing:
                problems.append(f"Locales/{name}: {key} is missing (ADR 0009)")
        elif missing:
            warnings.append(f"Locales/{name}: {len(missing)} of {len(base)} keys missing (they show in English)")
    news_keys = on_demand_keys(addon)
    on_demand = os.path.join(addon.root, ON_DEMAND) + os.sep
    of_reports = os.path.join(addon.root, REPORTS) + os.sep
    for path in addon.all_lua_files():
        if os.path.dirname(path) in (folder, own_folder):
            continue
        code = "\n".join(line.split("--", 1)[0] for line in _read(path).splitlines())
        used = {a or b for a, b in KEY_USE.findall(code)} | set(re.findall(r'labelKey\s*=\s*"(\w+)"', code))
        # the folder loaded on demand has texts of its own (M25.4): its `L` answers with its own table, then the core's
        known = base.keys() | news_keys if path.startswith(on_demand) else base.keys()
        if path.startswith(of_reports):
            known = base.keys() | reports.keys()   # its texts join the core's when it is loaded (Locale.Add, ADR 0043)
        else:
            used |= set(re.findall(r'"([A-Z][A-Z0-9_]*)"', code)) & reports.keys()   # a key kept in a table, too
        for key in sorted(used - known):
            problems.append(f"{addon.rel(path)}: L[\"{key}\"] has no string in Locales/{BASE_LOCALE}.lua"
                            + (f" or in {ON_DEMAND}/Locales/{BASE_LOCALE}.lua" if path.startswith(on_demand) else "")
                            + (f": only the folder {REPORTS} can say it" if key in reports else ""))


# --- colours -------------------------------------------------------------------------------------------------------

# Colours written as values: a hex colour, a |c escape, or numbers given to a colour setter or to a GameTooltip line.
# Only the code part of a line is read (not the comment).
HARD_COLOURS = (
    (re.compile(r"#[0-9A-Fa-f]{6}\b"), "a hex colour"),
    (re.compile(r"\|c[0-9A-Fa-f]{8}"), "a |c colour escape"),
    (re.compile(r"\b(?:SetColorTexture|SetVertexColor|SetTextColor|SetShadowColor|SetGradient|CreateColor)\s*\(\s*-?\.?[0-9]"),
     "a colour given as numbers"),
    (re.compile(r"\bAdd(?:Double)?Line\s*\(.*,\s*-?\.?[0-9][0-9.]*\s*,\s*-?\.?[0-9][0-9.]*\s*,\s*-?\.?[0-9]"),
     "a tooltip line coloured with numbers"),
)


def check_colours(addon, problems):
    theme = os.path.join(addon.dir, "UI", "Theme.lua")
    for path in addon.all_lua_files():
        if path == theme:
            continue
        for number, line in enumerate(_read(path).splitlines(), 1):
            if "theme-ok" in line:
                continue
            code = line.split("--", 1)[0]
            for pattern, what in HARD_COLOURS:
                if pattern.search(code):
                    problems.append(f"{addon.rel(path)}:{number}: {what} outside UI/Theme.lua "
                                    "(use a theme token, or mark the line theme-ok)")


# --- media ---------------------------------------------------------------------------------------------------------

MEDIA_PATH = re.compile(r"(?:([A-Za-z0-9_]+)[\\/]+)?Media[\\/]+([A-Za-z0-9_.\\/-]+?)(?=[\"'\s]|$)", re.M)


def media_files(folder):
    media = os.path.join(folder, "Media")
    return sorted(os.path.relpath(os.path.join(where, name), media).replace(os.sep, "/")
                  for where, _, names in os.walk(media) for name in names)


def check_media(addon, meta, problems):
    media = os.path.join(addon.dir, "Media")
    files = media_files(addon.dir)
    have = {os.path.splitext(f)[0] for f in files}
    # the folder loaded on demand carries a texture of its own (ADR 0036): a path of that folder is looked for there
    own_dir = os.path.join(addon.root, ON_DEMAND)
    own_files = media_files(own_dir) if os.path.isdir(os.path.join(own_dir, "Media")) else []
    own_have = {os.path.splitext(f)[0] for f in own_files}
    for path in [addon.toc] + list(addon.all_lua_files()):   # a module's TOC icon must be the addon's (check_modules)
        if not os.path.isfile(path):
            continue
        for m in MEDIA_PATH.finditer(_read(path)):
            rel = os.path.splitext(re.sub(r"[\\/]+", "/", m.group(2)).strip("/"))[0]
            if rel and rel not in (own_have if m.group(1) == ON_DEMAND else have):
                problems.append(f"{addon.rel(path)} uses Media/{rel} but the file is missing"
                                + (f" in {ON_DEMAND}" if m.group(1) == ON_DEMAND else ""))
    assets = os.path.join(addon.dir, "UI", "Assets.lua")
    table = _read(assets) if os.path.isfile(assets) else ""
    for rel in files:
        # as Lua writes the path: two backslashes between the folders, the closing quote after the name
        written = "Media" + "".join("\\\\" + part for part in rel.split("/")) + '"'
        if not rel.endswith("-OFL.txt") and written not in table:
            problems.append(f"Media/{rel} is not listed in UI/Assets.lua (the one table of textures and fonts)")
    # the folder's own files are listed in its own Lua, with the folder's name in the path
    own_code = "".join(_read(path) for path in addon.lua_files(own_dir)) if own_files else ""
    for rel in own_files:
        written = ON_DEMAND + "\\\\Media" + "".join("\\\\" + part for part in rel.split("/")) + '"'
        if written not in own_code:
            problems.append(f"{ON_DEMAND}/Media/{rel} is not named in the folder's own Lua (the path with the folder's name)")
    third = os.path.join(addon.root, "docs", "third-party.md")
    if not os.path.isfile(third):
        problems.append("docs/third-party.md is missing")
    text = _read(third) if os.path.isfile(third) else ""
    for rel in files:
        if os.path.basename(rel) not in text:
            problems.append(f"Media/{rel} is not described in docs/third-party.md (its source and licence)")
    for rel in own_files:
        if os.path.basename(rel) not in text:
            problems.append(f"{ON_DEMAND}/Media/{rel} is not described in docs/third-party.md (its source and licence)")
    families = {os.path.basename(f).split("-")[0] for f in files if f.startswith("Fonts/") and f.endswith(".ttf")}
    for family in sorted(families):
        if f"Fonts/{family}-OFL.txt" not in files:
            problems.append(f"Media/Fonts/{family}-OFL.txt (the licence) is missing")
    for family, budget in FONT_BUDGETS.items():
        size = sum(os.path.getsize(os.path.join(media, f)) for f in files
                   if f.startswith(f"Fonts/{family}-") and f.endswith(".ttf"))
        if size > budget:
            problems.append(f"Media/Fonts/{family}-*.ttf: {size} bytes, over the budget of {budget} (SPEC-09 Q116)")
    if "logo_64" in have and meta.get("IconTexture") != ICON:
        problems.append(f"TOC ## IconTexture must be the addon's logo ({ICON}): Media/logo_64 exists")


# --- modules (ADR 0026) ---------------------------------------------------------------------------------------------

def check_modules(addon, meta, problems):
    for folder in addon.module_dirs():
        name = os.path.basename(folder)
        toc = os.path.join(folder, name + ".toc")
        if not os.path.isfile(toc):
            problems.append(f"{name}/{name}.toc is missing (the module of ADR 0026)")
            continue
        mmeta, files = read_toc(_read(toc))
        if mmeta.get("Interface") != meta.get("Interface"):
            problems.append(f"{name}: TOC Interface is {mmeta.get('Interface')!r}, the addon's is {meta.get('Interface')!r}")
        for key in MODULE_REQUIRED_TOC_KEYS:
            if not mmeta.get(key):
                problems.append(f"{name}: TOC is missing ## {key}")
        for key, value in MODULE_EXACT_TOC.items():
            if mmeta.get(key) != value:
                problems.append(f"{name}: TOC ## {key} is {mmeta.get(key)!r}, expected {value!r}")
        if mmeta.get("Version") and mmeta.get("Version") != meta.get("Version"):
            problems.append(f"{name}: TOC ## Version is {mmeta.get('Version')!r}, the addon's is {meta.get('Version')!r}")
        for key in MODULE_FORBIDDEN_TOC:
            if key in mmeta:
                problems.append(f"{name}: TOC has ## {key}: a module keeps its data in the addon's saved variables")
        latest = mmeta.get("X-News-Latest")
        if name in LOADED_ON_DEMAND:
            if mmeta.get("LoadOnDemand") != "1":
                problems.append(f"{name}: TOC ## LoadOnDemand is {mmeta.get('LoadOnDemand')!r}, expected '1': the game would load it at the login")
        elif "LoadOnDemand" in mmeta:
            problems.append(f"{name}: TOC has ## LoadOnDemand: only {', '.join(LOADED_ON_DEMAND)} are loaded on demand")
        if name == ON_DEMAND:
            if not re.fullmatch(r"none|\d+\.\d+\.\d+", latest or ""):
                problems.append(f"{name}: TOC ## X-News-Latest is {latest!r}: a version without the v, or none")
        elif latest is not None:
            problems.append(f"{name}: TOC has ## X-News-Latest: only {ON_DEMAND} has news")
        for sub in ON_DEMAND_FORBIDDEN_FOLDERS if name in LOADED_ON_DEMAND else MODULE_FORBIDDEN_FOLDERS:
            if os.path.isdir(os.path.join(folder, sub)):
                problems.append(f"{name}/{sub}/: a module uses the addon's libraries, strings and media")
        listed = [f.replace("\\", "/") for f in files]
        if not listed or listed[0] != MODULE_FIRST:
            problems.append(f"{name}: the TOC must list {MODULE_FIRST} first (the join, ADR 0026)")
        for rel in listed:
            if not os.path.isfile(_path(folder, rel)):
                problems.append(f"{name}: TOC lists a missing file: {rel}")
            elif not rel.endswith(".lua"):
                problems.append(f"{name}: TOC lists {rel}: a module loads only Lua files")
        for path in addon.lua_files(folder):
            inside = os.path.relpath(path, folder).replace(os.sep, "/")
            if inside not in listed:
                problems.append(f"{name}/{inside} is not listed in the TOC")
        first = os.path.join(folder, MODULE_FIRST)
        if os.path.isfile(first) and "JoinModule(" not in _read(first):
            problems.append(f"{name}/{MODULE_FIRST} does not join the addon (JoinModule)")


def run(root, warnings=None):
    """The problems of the addon under `root`; what is only worth saying goes into the list `warnings`."""
    problems = []
    addon = Addon(root)
    meta = check_toc(addon, problems)
    if meta is None:
        return problems
    check_locales(addon, problems, [] if warnings is None else warnings)
    check_colours(addon, problems)
    check_media(addon, meta, problems)
    check_modules(addon, meta, problems)
    return problems


# --- self-test -----------------------------------------------------------------------------------------------------

MODULE = MODULES[0]


def _good_files():
    toc = "\n".join(
        [f"## Interface: {INTERFACE}"] + [f"## {k}: x" for k in REQUIRED_TOC_KEYS] +
        [f"## {k}: {v}" for k, v in EXACT_TOC.items()] +
        ["", "embeds.xml", "Locales\\enUS.lua", "Locales\\itIT.lua", "Core\\Init.lua", ""])
    functions = "".join(f"function {EXACT_TOC[k]}() end\n" for k in COMPARTMENT_KEYS)
    locale = ('local _, ns = ...\nns.Locale.Register("%s", {\n\tLANGUAGE_NAME = "x",\n\tLANGUAGE_NAME_EN = "X",\n'
              '\tLANGUAGE_REVIEW = "%s",\n'
              '\tHELLO = "%s",   -- a greeting\n\tCOUNT = "%%d of %%s (100%%%%)",\n})\n')
    return {
        ".pkgmeta": f"externals:\n  {NAME}/Libs/Lib:\n    url: https://github.com/a/b\n    tag: v1\n",
        "docs/third-party.md": "# Third party\n",
        f"{NAME}/{NAME}.toc": toc,
        f"{NAME}/embeds.xml": '<Ui><Script file="Libs\\Lib\\Lib.lua"/></Ui>\n',
        f"{NAME}/Locales/enUS.lua": locale % ("enUS", "source", "Hello"),
        f"{NAME}/Locales/itIT.lua": locale % ("itIT", "reviewed", "Ciao"),
        f"{NAME}/Core/Init.lua": 'local _, ns = ...\nlocal L = ns.L\nprint(L["HELLO"], L.HELLO)\n' + functions,
        **{f"{name}/{rel}": text for name in MODULES for rel, text in {
            f"{name}.toc": "\n".join(
                [f"## Interface: {INTERFACE}"] + [f"## {k}: x" for k in MODULE_REQUIRED_TOC_KEYS] +
                [f"## {k}: {v}" for k, v in MODULE_EXACT_TOC.items()] +
                (["## LoadOnDemand: 1"] if name in LOADED_ON_DEMAND else []) +
                (["## X-News-Latest: none"] if name == ON_DEMAND else []) +
                ["", "Module.lua", "UI\\View.lua", ""]),
            "Module.lua": "local _, mod = ...\nmod.ns = AzerothThreatwarden:JoinModule('x', 1)\n",
            "UI/View.lua": 'local _, mod = ...\nlocal L = mod.ns.L\nprint(L["HELLO"])\n'}.items()},
    }


def _run_files(files, warnings=None):
    with tempfile.TemporaryDirectory() as root:
        for name, text in files.items():
            path = _path(root, name)
            os.makedirs(os.path.dirname(path), exist_ok=True)
            with open(path, "w", encoding="utf-8", newline="\n") as f:
                f.write(text)
        return run(root, warnings)


def self_test(problems):
    """The rules must accept a good addon and refuse each kind of bad one."""
    good = _good_files()
    found = _run_files(good)
    if found:
        problems.append(f"tools/check_addon.py: the good test addon was refused: {found}")
        return
    table = "local x = 'Interface' .. " + '"Media\\\\Fonts\\\\Foo-Bar.ttf"\n'
    listed = {**good, f"{NAME}/UI/Assets.lua": table, f"{NAME}/Media/Fonts/Foo-Bar.ttf": "",
              f"{NAME}/Media/Fonts/Foo-OFL.txt": "", "docs/third-party.md": "Foo-Bar.ttf Foo-OFL.txt",
              f"{NAME}/{NAME}.toc": good[f"{NAME}/{NAME}.toc"] + "UI\\Assets.lua\n"}
    found = _run_files(listed)
    if found:
        problems.append(f"tools/check_addon.py: listed media were refused: {found}")
    toc, init, it = f"{NAME}/{NAME}.toc", f"{NAME}/Core/Init.lua", f"{NAME}/Locales/itIT.lua"
    mtoc, ntoc = f"{MODULE}/{MODULE}.toc", f"{ON_DEMAND}/{ON_DEMAND}.toc"

    def change(name, old, new):
        assert old in good[name], (name, old)
        return {**good, name: good[name].replace(old, new)}

    # a new language is one file and one TOC line, and may be partial: accepted, with a warning that counts
    de = f"{NAME}/Locales/deDE.lua"
    partial = {**change(toc, "Locales\\itIT.lua", "Locales\\itIT.lua\nLocales\\deDE.lua"),
               de: 'local _, ns = ...\nns.Locale.Register("deDE", {\n\tLANGUAGE_NAME = "Deutsch",\n'
                   '\tLANGUAGE_NAME_EN = "German",\n\tLANGUAGE_REVIEW = "reviewed",\n})\n'}
    warnings = []
    found = _run_files(partial, warnings)
    if found or warnings != ["Locales/deDE.lua: 2 of 5 keys missing (they show in English)"]:
        problems.append(f"tools/check_addon.py: a partial language gave {found} and the warnings {warnings}")
    english = f"{NAME}/Locales/enUS.lua"
    machine = {**partial, de: partial[de].replace('"reviewed"', '"machine"')}
    noto = f"{NAME}/Media/Fonts/NotoSans-Regular.ttf"
    fonts = {**listed, f"{NAME}/UI/Assets.lua": table + "local y = 'Interface' .. " + '"Media\\\\Fonts\\\\NotoSans-Regular.ttf"\n',
             noto: "x" * (FONT_BUDGETS["NotoSans"] + 1), f"{NAME}/Media/Fonts/NotoSans-OFL.txt": "",
             "docs/third-party.md": "Foo-Bar.ttf Foo-OFL.txt NotoSans-Regular.ttf NotoSans-OFL.txt"}
    found = _run_files({**fonts, noto: "x"})
    if found:
        problems.append(f"tools/check_addon.py: a font within its budget was refused: {found}")

    # the folder loaded on demand has a table of texts of its own, which its `L` answers from
    own = {**change(ntoc, "UI\\View.lua", "UI\\View.lua\nLocales\\enUS.lua"),
           f"{ON_DEMAND}/Locales/enUS.lua": 'local _, News = ...\nNews.Register("enUS", {\n}, function() return {\n\tNEWS_TITLE = "x",\n} end)\n',
           f"{ON_DEMAND}/UI/View.lua": 'local _, mod = ...\nlocal L = mod.ns.L\nprint(L["HELLO"], L["NEWS_TITLE"])\n'}
    found = _run_files(own)
    if found:
        problems.append(f"tools/check_addon.py: a news key of the folder's own table was refused: {found}")

    # ... and a texture of its own, named in its own Lua with the folder's name in the path and described in third-party.md
    view = f"{ON_DEMAND}/UI/View.lua"
    picture = {**own, f"{ON_DEMAND}/Media/pic.tga": "", "docs/third-party.md": "pic.tga",
               view: own[view] + 'local path = "Interface\\\\AddOns\\\\' + ON_DEMAND + '\\\\Media\\\\pic.tga"\n'}
    found = _run_files(picture)
    if found:
        problems.append(f"tools/check_addon.py: a texture of the news folder's own was refused: {found}")

    # the texts of the folder of the reports join the core's: only that folder may say them
    rtoc, rview, rde = f"{REPORTS}/{REPORTS}.toc", f"{REPORTS}/UI/View.lua", f"{REPORTS}/Locales/itIT.lua"
    add = 'local ns = select(2, ...).ns\nns.Locale.Add("%s", function() return {\n\tREPLAY = "%s",\n} end)\n'
    reports = {**change(rtoc, "UI\\View.lua", "Locales\\enUS.lua\nLocales\\itIT.lua\nUI\\View.lua"),
               f"{REPORTS}/Locales/enUS.lua": add % ("enUS", "Replay %d"), rde: add % ("itIT", "Rivedi %d"),
               rview: 'local _, mod = ...\nlocal L = mod.ns.L\nprint(L["HELLO"], L["REPLAY"])\n'}
    found = _run_files(reports)
    if found:
        problems.append(f"tools/check_addon.py: a key of the reports' own texts was refused: {found}")

    cases = {
        "a key of the reports said by the core": ({**reports, init: good[init] + 'print(L["REPLAY"])\n'}, "only the folder " + REPORTS),
        "a key of the reports kept in a table of the core": ({**reports, init: good[init] + 'local t = { "REPLAY" }\n'},
                                                             "only the folder " + REPORTS),
        "a key in the core and in the reports": ({**reports, f"{REPORTS}/Locales/enUS.lua": add.replace("REPLAY", "HELLO") % ("enUS", "x"),
                                                  rde: add.replace("REPLAY", "HELLO") % ("itIT", "x")}, "one of the two only"),
        "a text of the reports without its Italian": ({**reports, rde: add.replace("REPLAY", "OTHER") % ("itIT", "x")}, "REPLAY is missing"),
        "other placeholders in the reports": ({**reports, rde: add % ("itIT", "Rivedi %s")}, "REPLAY has other placeholders"),
        "a text of the reports for another language": ({**reports, rde: add % ("frFR", "Rejouer %d")}, "adds to 'frFR'"),
        "a news texture that is not there": ({**picture, f"{ON_DEMAND}/Media/pic.tga": None}, "file is missing in " + ON_DEMAND),
        "a news texture nobody names": ({**picture, view: own[view]}, "is not named in the folder's own Lua"),
        "a news texture without its source": ({**picture, "docs/third-party.md": ""}, "is not described in docs/third-party.md"),
        "a news key that nobody has": ({**own, f"{ON_DEMAND}/UI/View.lua": own[f"{ON_DEMAND}/UI/View.lua"].replace("NEWS_TITLE", "NEWS_GONE")},
                                       'L["NEWS_GONE"]'),
        "a news key used by another module": ({**own, f"{MODULE}/UI/View.lua": 'local _, mod = ...\nlocal L = mod.ns.L\nprint(L["NEWS_TITLE"])\n'},
                                              'L["NEWS_TITLE"]'),
        "a wrong Interface": (change(toc, INTERFACE, "11500"), "Interface"),
        "a wrong SavedVariables": (change(toc, NAME + "CharDB", "OtherDB"), "SavedVariablesPerCharacter"),
        "a missing file": (change(toc, "Core\\Init.lua", "Core\\Init.lua\nCore\\Gone.lua"), "missing file"),
        "an unlisted file": ({**good, f"{NAME}/Core/Extra.lua": ""}, "not listed in the TOC"),
        "an undefined Compartment function": (change(init, "function " + NAME + "_OnAddonCompartmentLeave", "local function x"),
                                              "no file defines"),
        "an unpinned library": (change(f"{NAME}/embeds.xml", "Libs\\Lib\\", "Libs\\Other\\"), "not under an external"),
        "a fetched Libs folder without the file": ({**good, f"{NAME}/Libs/Lib/Readme.txt": ""}, "missing Libs"),
        "a key without English": (change(init, 'L["HELLO"]', 'L["NOPE"]'), 'L["NOPE"]'),
        "a missing Italian key": (change(it, "HELLO", "OTHER"), "HELLO is missing"),
        "an unknown key": (change(it, "HELLO", "OTHER"), "OTHER is not an English key"),
        "swapped placeholders": (change(it, "%d of %s", "%s of %d"), "COUNT has other placeholders"),
        "a lost placeholder": (change(it, "%d of %s", "%d of"), "COUNT has other placeholders"),
        "another precision": (change(it, "%d of %s", "%.1f of %s"), "COUNT has other placeholders"),
        "a lost percent sign": (change(it, "(100%%)", "(100)"), "COUNT has other placeholders"),
        "a lone percent sign": (change(it, "(100%%)", "(100%%) %"), "COUNT has other placeholders"),
        "a colour code in a string": (change(it, "Ciao", "|cffff0000Ciao|r"), "colour or texture code"),
        "a texture code in a string": (change(it, "Ciao", "\\124Tx:0\\124t"), "colour or texture code"),
        "a colour code in English": (change(english, "Hello", "Hello|r"), "colour or texture code"),
        "an empty string": (change(it, "Ciao", " "), "HELLO is an empty string"),
        "a language without its name": (change(it, "LANGUAGE_NAME =", "HELLO_TOO ="), "LANGUAGE_NAME"),
        "a language without its English name": (change(it, "LANGUAGE_NAME_EN", "HELLO_EN"), "LANGUAGE_NAME_EN"),
        "an English name in another script": (change(it, '"X"', '"Ξ"'), "ASCII"),
        "a language without its review mark": (change(it, "LANGUAGE_REVIEW", "HELLO_REVIEW"), "LANGUAGE_REVIEW is None"),
        "a wrong review mark": (change(it, '"reviewed"', '"done"'), "LANGUAGE_REVIEW is 'done'"),
        "a translation marked as the source": (change(it, '"reviewed"', '"source"'), "belongs to enUS only"),
        "English not marked as the source": (change(english, '"source"', '"reviewed"'), "belongs to enUS only"),
        "an incomplete machine translation": (machine, "a machine translation is complete"),
        "a font over its budget": (fonts, "over the budget"),
        "a language listed too late": (change(toc, "Locales\\itIT.lua\nCore\\Init.lua",
                                              "Core\\Init.lua\nLocales\\itIT.lua"), "before Core"),
        "an unreadable locale line": (change(it, '\tHELLO = "Ciao",', '\tHELLO = "Ci" .. "ao",'), "not one KEY"),
        "a wrong locale code": (change(it, '"itIT"', '"frFR"'), "file name says"),
        "a colour escape": (change(init, "print(", 'print("|cff00ff00", '), "colour escape"),
        "missing media": (change(init, "print(", 'print("Media\\\\gone", '), "file is missing"),
        "undescribed media": ({**good, f"{NAME}/Media/dot.tga": ""}, "not described"),
        "media outside the table": ({**good, f"{NAME}/Media/dot.tga": "", "docs/third-party.md": "dot.tga"},
                                    "not listed in UI/Assets.lua"),
        "a font without its licence": ({**good, f"{NAME}/Media/Fonts/Foo-Bar.ttf": "", "docs/third-party.md": "Foo-Bar.ttf"},
                                       "Foo-OFL.txt"),
        "a module without its TOC": ({k: v for k, v in good.items() if not k.endswith(MODULE + ".toc")},
                                     "is missing (the module"),
        "the last module without its folder": ({k: v for k, v in good.items() if not k.startswith(MODULES[-1] + "/")},
                                               MODULES[-1] + ".toc is missing"),
        "a module without the dependency": (change(mtoc, "## Dependencies: " + NAME, "## Dependencies: Other"),
                                            "Dependencies"),
        "a module with saved data": (change(mtoc, "## Interface", "## SavedVariables: X\n## Interface"),
                                     "SavedVariables"),
        "a module of another Interface": (change(mtoc, INTERFACE, "11500"), "the addon's is"),
        "a module without Module.lua first": (change(mtoc, "Module.lua\nUI\\View.lua", "UI\\View.lua\nModule.lua"),
                                              "Module.lua first"),
        "a module file not listed": ({**good, f"{MODULE}/UI/Extra.lua": ""}, "not listed in the TOC"),
        "a module file missing": (change(mtoc, "UI\\View.lua", "UI\\View.lua\nUI\\Gone.lua"), "missing file"),
        "a module with its own strings": ({**good, f"{MODULE}/Locales/enUS.lua": ""}, "Locales/"),
        "a news folder loaded at the login": (change(ntoc, "## LoadOnDemand: 1\n", ""), "## LoadOnDemand is None"),
        "a news folder that does not say its latest": (change(ntoc, "## X-News-Latest: none\n", ""), "X-News-Latest is None"),
        "a news folder whose latest is a tag": (change(ntoc, "Latest: none", "Latest: v0.24.0"), "without the v"),
        "a news folder with libraries": ({**good, f"{ON_DEMAND}/Libs/a.lua": ""}, "Libs/"),
        "a module with libraries": ({**good, f"{MODULE}/Libs/a.lua": ""}, "Libs/: a module uses the addon's libraries"),
        "a module loaded on demand": (change(mtoc, "## Interface", "## LoadOnDemand: 1\n## Interface"), "only " + ON_DEMAND),
        "a legend folder loaded at the login": (change(f"{LEGEND}/{LEGEND}.toc", "## LoadOnDemand: 1\n", ""), "## LoadOnDemand is None"),
        "a reports folder loaded at the login": (change(f"{REPORTS}/{REPORTS}.toc", "## LoadOnDemand: 1\n", ""), "## LoadOnDemand is None"),
        "a legend folder with news": (change(f"{LEGEND}/{LEGEND}.toc", "## Interface", "## X-News-Latest: none\n## Interface"), "has news"),
        "a module that does not join": (change(f"{MODULE}/Module.lua", "JoinModule(", "Join("), "does not join"),
        "a module key without English": (change(f"{MODULE}/UI/View.lua", 'L["HELLO"]', 'L["NOPE"]'), 'L["NOPE"]'),
        "a module colour": (change(f"{MODULE}/UI/View.lua", "print(", 'print("|cff00ff00", '), "colour escape"),
        "a module's missing media": (change(f"{MODULE}/UI/View.lua", "print(", 'print("Media\\\\gone", '),
                                     "file is missing"),
        "a logo without IconTexture": ({**good, f"{NAME}/Media/logo_64.tga": "",
                                        "docs/third-party.md": "logo_64.tga"}, "IconTexture"),
    }
    for label, (files, expect) in cases.items():
        files = {name: text for name, text in files.items() if text is not None}   # None: the file is taken away
        found = _run_files(files)
        if not any(expect in p for p in found):
            problems.append(f"tools/check_addon.py: {label} was not caught (got {found})")


def check(problems):
    warnings = []
    problems.extend(f"addon: {p}" for p in run(ROOT, warnings))
    for w in warnings:
        print(f"warning: addon: {w}")
    self_test(problems)


def main():
    problems = []
    check(problems)
    for p in problems:
        print(p)
    print(f"Addon check: {len(problems)} problem(s).")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
