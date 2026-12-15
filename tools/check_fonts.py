"""The font coverage check of the interface languages (SPEC-08 §11.3 LOC-07, ADR 0029, M19.2).

For every file of AzerothThreatwarden/Locales/ and every font role (text, medium, semibold, display, mono, mono medium),
every character of its strings must be in the character map of the font that UI/Theme.lua gives that role in the
language's script (Theme.SCRIPT_OF, Theme.SCRIPT_FONTS), among the addon's own files (UI/Assets.lua):

  * the first candidate of the role that is a file of the addon is checked (a later one, like the game's Cyrillic font
    after Noto Sans, is only a fallback);
  * the display role (Orbitron, the window titles) is checked on the LETTERS of the whole file and on every character of
    the titles (DISPLAY_KEYS): a Latin language with a letter Orbitron lacks must be in Theme.DISPLAY_FALLBACK (its
    titles are then drawn in Outfit SemiBold and checked there), and a language in that list must need it: the check
    decides the list (ADR 0029 point 2);
  * a script drawn with the game's font (hans, hant, hangul: nothing of the addon to read) is checked against the
    script only: every character must be in the Unicode blocks of that script, ASCII, Latin-1 or the punctuation, and
    the check says so;
  * the union of SPEC-09 Q119: a Latin language on a client of another script is drawn with that script's fonts (an
    English interface on a Russian client uses Noto Sans), so every Latin file is also checked with the row of every
    client script that has a font of the addon (CLIENT_LOCALES: the languages GetLocale() can answer).

And for the pool alert's window (UI/PoolAlert.lua of Vigilwarden, SPEC-12 §2.4) it measures, with the fonts' own
advance widths, that in every language drawn with a font of the addon the word *MOVE!* fits between the chevrons in its
smallest size, *Hits stopped* in its own and the line under them in two lines.

It also checks the tables themselves: every script of SCRIPT_OF has its row in SCRIPT_FONTS, every role there names a
font of UI/Assets.lua or "game".

Reads the fonts with fontTools (pinned in CI). Without fontTools the check is skipped with a warning, except in CI
(the environment variable CI), where it is a problem. Called by tools/check_docs.py and Tests/new_locale.py, with a
self-test on made-up character maps.

Usage: python -X utf8 tools/check_fonts.py
"""
import os
import re
import sys
import unicodedata

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import check_addon  # noqa: E402  (the one parser of the locale files)

NAME = check_addon.NAME
ROLES = ("text", "textMedium", "textSemiBold", "display", "mono", "monoMedium")   # the order of roles() in Theme.lua
# The strings drawn in the display face (Widgets.TitleBar, the About card and the game's Settings panel).
DISPLAY_KEYS = ("ADDON_TITLE", "WINDOW_TITLE", "WINDOW_TITLE_COMPACT", "WINDOW_TITLE_MOBS", "REPLAY_TITLE")
# The client languages (WowLocale of C_LFGList in the dump, SPEC-08 §11.1).
CLIENT_LOCALES = ("enUS", "koKR", "frFR", "deDE", "zhCN", "zhTW", "esES", "esMX", "ruRU", "ptBR", "itIT")
COMMON = [(0x0020, 0x007E), (0x00A0, 0x00FF), (0x2000, 0x206F), (0x2190, 0x21FF), (0x3000, 0x303F),
          (0xFF00, 0xFFEF)]
GAME_SCRIPT_BLOCKS = {
    "hans": COMMON + [(0x3400, 0x4DBF), (0x4E00, 0x9FFF), (0xF900, 0xFAFF)],
    "hant": COMMON + [(0x3400, 0x4DBF), (0x4E00, 0x9FFF), (0xF900, 0xFAFF)],
    "hangul": COMMON + [(0x1100, 0x11FF), (0x3130, 0x318F), (0xAC00, 0xD7A3)],
}


# --- reading the tables of the addon ----------------------------------------------------------------------------------

def block(text, start):
    """The text of the Lua table that opens after `start` (balanced braces), "" when it is not there."""
    at = text.find(start)
    if at < 0:
        return ""
    at = text.index("{", at)
    depth = 0
    for i in range(at, len(text)):
        depth += {"{": 1, "}": -1}.get(text[i], 0)
        if depth == 0:
            return text[at + 1:i]
    return ""


def lua_code(text):
    return "\n".join(line.split("--", 1)[0] for line in text.splitlines())


ROLES_CALL = re.compile(r"roles\(([^()]*)\)")


def parse_roles(args):
    lists = re.findall(r"\{([^{}]*)\}", args)
    return {role: re.findall(r'"([\w-]+)"', lst) for role, lst in zip(ROLES, lists)} if len(lists) == 6 else None


def read_theme(text):
    """(script_of, display_fallback, script_fonts) of UI/Theme.lua."""
    code = lua_code(text)
    script_of = dict(re.findall(r'(\w+)\s*=\s*"([\w-]+)"', block(code, "Theme.SCRIPT_OF =")))
    fallback = set(re.findall(r'(\w+)\s*=\s*true', block(code, "Theme.DISPLAY_FALLBACK =")))
    shared = {m.group(1): parse_roles(m.group(2)) for m in re.finditer(r"local (\w+) = roles\(([^()]*)\)", code)}
    fonts = {}
    body = block(code, "Theme.SCRIPT_FONTS =")
    for m in re.finditer(r'(?:\["([\w-]+)"\]|(\w+))\s*=\s*(roles\(([^()]*)\)|\w+)', body):
        script = m.group(1) or m.group(2)
        fonts[script] = parse_roles(m.group(4)) if m.group(4) is not None else shared.get(m.group(3))
    return script_of, fallback, fonts


def read_assets(text):
    """{asset key: file name} of the fonts of UI/Assets.lua."""
    return dict(re.findall(r'(\w+)\s*=\s*\{\s*path\s*=\s*"[^"]*Fonts\\\\([^"\\]+\.ttf)"', block(text, "Assets.fonts =")))


# --- the rules ----------------------------------------------------------------------------------------------------------

def in_blocks(char, blocks):
    return any(first <= ord(char) <= last for first, last in blocks)


def shown(chars):
    return " ".join(f"{c} U+{ord(c):04X}" for c in sorted(chars)[:12]) + (" ..." if len(chars) > 12 else "")


def coverage(code, strings, script, fallback, fonts, assets, cmaps):
    """The problems of one language. `cmaps`: {font file: set of code points}."""
    problems = []
    chars = {c for text in strings.values() for c in text if c != "\n"}
    letters = {c for c in chars if unicodedata.category(c).startswith("L")}
    titles = {c for key in DISPLAY_KEYS for c in strings.get(key, "")}
    roles = fonts.get(script)
    if roles is None:
        return [f"{code}: the script {script!r} has no row in Theme.SCRIPT_FONTS"]
    if script in GAME_SCRIPT_BLOCKS:
        outside = {c for c in chars if not in_blocks(c, GAME_SCRIPT_BLOCKS[script])}
        if outside:
            problems.append(f"{code}: characters outside the {script} script, which the game's font may lack: "
                            + shown(outside))
        return problems
    for role in ROLES:
        candidates = [c for c in roles[role] if c != "game"]
        if not candidates:
            continue
        need = chars
        if role == "display":
            need = letters | titles
            if script == "latin":
                lacks = {c for c in need if ord(c) not in cmaps.get(assets.get(candidates[0]), set())}
                if lacks and code not in fallback:
                    problems.append(f"{code}: Orbitron lacks {shown(lacks)}: add it to Theme.DISPLAY_FALLBACK "
                                    "(titles in Outfit SemiBold)")
                elif not lacks and code in fallback:
                    problems.append(f"{code}: in Theme.DISPLAY_FALLBACK but Orbitron has every letter: remove it")
                if code in fallback:
                    candidates = roles["textSemiBold"]
        font = assets.get(candidates[0])
        if font is None:
            problems.append(f"{code}: the role {role} of {script} names {candidates[0]!r}, not a font of UI/Assets.lua")
            continue
        missing = {c for c in need if ord(c) not in cmaps.get(font, set())}
        if missing:
            problems.append(f"{code}: {font} ({role}) lacks {shown(missing)}")
    return problems


def tables_problems(script_of, fonts, assets):
    problems = []
    for code, script in sorted(script_of.items()):
        if script not in fonts:
            problems.append(f"Theme.SCRIPT_OF: {code} is {script!r}, which Theme.SCRIPT_FONTS has no row for")
    if "latin" not in fonts:
        problems.append("Theme.SCRIPT_FONTS has no latin row")
    for script, roles in sorted(fonts.items()):
        if roles is None:
            problems.append(f"Theme.SCRIPT_FONTS: the row {script} could not be read (roles() with six lists)")
            continue
        for role in ROLES:
            if not roles.get(role):
                problems.append(f"Theme.SCRIPT_FONTS: {script} has no candidate for {role}")
            for candidate in roles.get(role, []):
                if candidate != "game" and candidate not in assets:
                    problems.append(f"Theme.SCRIPT_FONTS: {script} {role} names {candidate!r}, not a font of "
                                    "UI/Assets.lua")
    return problems


# --- the pool alert's window (SPEC-12 §2.4) -----------------------------------------------------------------------------

POOL_LUA = os.path.join("AzerothThreatwarden_Vigilwarden", "UI", "PoolAlert.lua")
# (the key, the role of its font, the font object of Theme.fontSpecs, lines): the word's smallest size, the calm word's
# first, the line under them
POOL_TEXTS = (("POOL_MOVE", "textSemiBold", "PoolWord24", 1), ("POOL_OVER", "textSemiBold", "PoolCalm", 1),
              ("POOL_WHY", "text", "PoolWhy", 2), ("POOL_OVER_WHY", "text", "PoolWhy", 2))
WRAP = 0.9   # a text on two lines breaks between words: this much of the two lines is counted on


def read_pool(lua, theme):
    """({key: the room in points}, {font object: size}) of the window, from its source and Theme.lua's."""
    numbers = dict(re.findall(r"Pool\.(WORD_ROOM)\s*=\s*(\d+)", lua))
    m = re.search(r"Pool\.WIDTH, Pool\.PAD_X, Pool\.PAD_Y\s*=\s*(\d+),\s*(\d+),", lua)
    sizes = {name: int(size) for name, size in re.findall(r'(Pool\w+)\s*=\s*\{\s*"\w+",\s*(\d+)\s*\}', theme)}
    if not numbers or not m:
        return None, sizes
    word, inner = int(numbers["WORD_ROOM"]), int(m.group(1)) - 2 * int(m.group(2))
    return {"POOL_MOVE": word, "POOL_OVER": word, "POOL_WHY": inner, "POOL_OVER_WHY": inner}, sizes


def text_width(text, size, metrics):
    """The width in points of `text`; `metrics`: (character map, {glyph: advance}, units per em). A missing character
    counts as a whole em."""
    cmap, advances, em = metrics
    return sum(advances[cmap[ord(c)]] if ord(c) in cmap else em for c in text) * size / em


def pool_fit(code, strings, script, fonts, assets, metrics, rooms, sizes):
    """The texts of the window that do not fit, in one language drawn with a font of the addon."""
    problems = []
    roles = fonts.get(script)
    if roles is None or script in GAME_SCRIPT_BLOCKS:
        return problems
    for key, role, spec, lines in POOL_TEXTS:
        candidates = [c for c in roles[role] if c != "game"]
        font = assets.get(candidates[0]) if candidates else None
        if key not in strings or font not in metrics or spec not in sizes:
            continue
        wide = text_width(strings[key], sizes[spec], metrics[font])
        most = rooms[key] * (lines if lines == 1 else lines * WRAP)
        if wide > most:
            problems.append(f"{code}: {key} is {wide:.0f} points wide at size {sizes[spec]} ({font}), the pool window "
                            f"has {most:.0f}")
    return problems


# --- the run --------------------------------------------------------------------------------------------------------------

def run(root, notes=None):
    """The problems of the addon under `root` (fontTools needed); what is only worth saying goes into `notes`."""
    from fontTools.ttLib import TTFont
    addon = check_addon.Addon(root)
    read = check_addon._read
    script_of, fallback, fonts = read_theme(read(os.path.join(addon.dir, "UI", "Theme.lua")))
    assets = read_assets(read(os.path.join(addon.dir, "UI", "Assets.lua")))
    problems = tables_problems(script_of, fonts, assets)
    cmaps = {}
    for file in sorted(set(assets.values())):
        path = os.path.join(addon.dir, "Media", "Fonts", file)
        if os.path.isfile(path):
            cmaps[file] = set(TTFont(path, lazy=True).getBestCmap())
        else:
            problems.append(f"Media/Fonts/{file} is missing")
    folder = os.path.join(addon.dir, "Locales")
    rooms, sizes, metrics = None, {}, {}
    pool = os.path.join(root, POOL_LUA)
    if os.path.isfile(pool):
        rooms, sizes = read_pool(read(pool), read(os.path.join(addon.dir, "UI", "Theme.lua")))
        if rooms is None:
            problems.append(f"{POOL_LUA}: Pool.WORD_ROOM or Pool.WIDTH could not be read")
        for file in sorted(set(assets.values())):
            if file in cmaps:
                font = TTFont(os.path.join(addon.dir, "Media", "Fonts", file), lazy=True)
                advances = {glyph: width for glyph, (width, _) in font["hmtx"].metrics.items()}
                metrics[file] = (font.getBestCmap(), advances, font["head"].unitsPerEm)
    clients = sorted({script_of[c] for c in CLIENT_LOCALES if c in script_of and script_of[c] not in GAME_SCRIPT_BLOCKS})
    for name in sorted(f for f in os.listdir(folder) if f.endswith(".lua")):
        code = name[:-4]
        strings = check_addon.locale_strings(addon, os.path.join(folder, name), []) or {}
        script = script_of.get(code, "latin")
        problems.extend(f"Locales/{name}: {p}" for p in coverage(code, strings, script, fallback, fonts, assets, cmaps))
        if rooms:
            for own in [script] + (clients if script == "latin" else []):
                problems.extend(f"Locales/{name}: {p}"
                                for p in pool_fit(code, strings, own, fonts, assets, metrics, rooms, sizes))
        if script == "latin":
            for client in clients:
                problems.extend(f"Locales/{name} on a {client} client: {p}"
                                for p in coverage(code, strings, client, fallback, fonts, assets, cmaps))
        if notes is not None and script in GAME_SCRIPT_BLOCKS:
            notes.append(f"Locales/{name}: drawn with the game's font, checked against the {script} script only")
    for code in sorted(fallback - {n[:-4] for n in os.listdir(folder)}):
        problems.append(f"Theme.DISPLAY_FALLBACK names {code}, which has no file in Locales/")
    return problems


def self_test(problems):
    """The rules must accept good languages and refuse each kind of bad one (made-up character maps)."""
    ascii_ = set(range(0x20, 0x7F))
    latin = ascii_ | set(range(0xA0, 0x180))
    cmaps = {"Outfit.ttf": latin, "Orbitron.ttf": ascii_ | set(range(0xC0, 0x100)),
             "Noto.ttf": latin | set(range(0x400, 0x500)), "Mono.ttf": latin}
    assets = {"text": "Outfit.ttf", "textMedium": "Outfit.ttf", "textSemiBold": "Outfit.ttf", "display": "Orbitron.ttf",
              "mono": "Mono.ttf", "monoMedium": "Mono.ttf", "noto": "Noto.ttf"}
    theme = """
Theme.SCRIPT_OF = { ruRU = "cyrillic", koKR = "hangul" }
Theme.DISPLAY_FALLBACK = { plPL = true }
local function roles(a, b, c, d, e, f) end
local NOTO = roles({ "noto" }, { "noto" }, { "noto" }, { "noto" }, { "noto" }, { "noto" })
local GAME = roles({ "game" }, { "game" }, { "game" }, { "game" }, { "game" }, { "game" })
Theme.SCRIPT_FONTS = {
	latin = roles({ "text" }, { "textMedium" }, { "textSemiBold" }, { "display" }, { "mono" }, { "monoMedium" }),
	cyrillic = roles({ "noto", "game" }, { "noto" }, { "noto" }, { "noto" }, { "noto" }, { "noto" }), ["latin-ro"] = NOTO,
	hangul = GAME,
}
"""
    script_of, fallback, fonts = read_theme(theme)
    if script_of != {"ruRU": "cyrillic", "koKR": "hangul"} or fallback != {"plPL"} or \
            sorted(fonts) != ["cyrillic", "hangul", "latin", "latin-ro"] or fonts["latin-ro"]["display"] != ["noto"]:
        problems.append(f"tools/check_fonts.py: Theme.lua was read as {script_of} {fallback} {fonts}")
        return
    if tables_problems(script_of, fonts, assets):
        problems.append(f"tools/check_fonts.py: good tables refused: {tables_problems(script_of, fonts, assets)}")
    if read_assets('Assets.fonts = {\n\tnoto = { path = "Interface\\\\AddOns\\\\X\\\\Media\\\\Fonts\\\\Noto.ttf", '
                   'fallback = "STANDARD" },\n}') != {"noto": "Noto.ttf"}:
        problems.append("tools/check_fonts.py: UI/Assets.lua's fonts were misread")

    def check(code, strings, script="latin"):
        return coverage(code, strings, script, fallback, fonts, assets, cmaps)

    good = {
        "enUS": ({"WINDOW_TITLE": "THREAT", "HELLO": "Hello"}, "latin"),
        "deDE": ({"WINDOW_TITLE": "BEDROHUNG", "HELLO": "Grüße"}, "latin"),
        "plPL": ({"WINDOW_TITLE": "ZAGROŻENIE", "HELLO": "Cześć"}, "latin"),
        "ruRU": ({"WINDOW_TITLE": "УГРОЗА", "HELLO": "Привет"}, "cyrillic"),
        "koKR": ({"WINDOW_TITLE": "위협", "HELLO": "안녕 (1)"}, "hangul"),
    }
    for code, (strings, script) in good.items():
        found = check(code, strings, script)
        if found:
            problems.append(f"tools/check_fonts.py: the good {code} was refused: {found}")
    bad = {
        "a Cyrillic letter in a Latin file": (check("enUS", {"HELLO": "Hellо"}), "Outfit.ttf (text) lacks о U+043E"),
        "a letter Orbitron lacks, outside the fallback list": (check("csCZ", {"HELLO": "Čau"}), "DISPLAY_FALLBACK"),
        "a title Orbitron cannot draw": (check("frFR", {"WINDOW_TITLE": "«X»"}), "DISPLAY_FALLBACK"),
        "a fallback that is not needed": (check("plPL", {"HELLO": "Hello"}), "remove it"),
        "a letter Noto lacks": (check("ruRU", {"HELLO": "Ω"}, "cyrillic"), "Noto.ttf (text) lacks Ω"),
        "a Han character in a Korean file": (check("koKR", {"HELLO": "漢"}, "hangul"), "outside the hangul script"),
        "a script without its row": (check("elGR", {"HELLO": "x"}, "greek"), "no row in Theme.SCRIPT_FONTS"),
        "a code of an unknown script": (tables_problems({"elGR": "greek"}, fonts, assets), "no row for"),
        "a candidate that is not a font": (tables_problems({}, {**fonts, "x": {**fonts["latin"], "mono": ["gone"]}},
                                                           assets), "'gone', not a font"),
    }
    rooms, sizes = read_pool("Pool.WIDTH, Pool.PAD_X, Pool.PAD_Y = 100, 10, 8\nPool.WORD_ROOM = 50\n",
                             'PoolWord24 = { "textSemiBold", 24 }, PoolCalm = { "textSemiBold", 22 }, '
                             'PoolWhy = { "text", 16 }')
    if rooms != {"POOL_MOVE": 50, "POOL_OVER": 50, "POOL_WHY": 80, "POOL_OVER_WHY": 80}:
        problems.append(f"tools/check_fonts.py: the pool window was misread: {rooms} {sizes}")
        return
    made = ({ord(c): c for c in "abcdefgh "}, {c: 500 for c in "abcdefgh "}, 1000)
    metrics = {"Outfit.ttf": made}
    fits = {"POOL_MOVE": "abcd", "POOL_OVER": "abcd", "POOL_WHY": "abcdefgh abcdefg"}
    if pool_fit("enUS", fits, "latin", fonts, assets, metrics, rooms, sizes):
        problems.append("tools/check_fonts.py: a pool window's texts that fit were refused")
    bad["a word wider than its room"] = (pool_fit("enUS", {"POOL_MOVE": "abcde"}, "latin", fonts, assets, metrics, rooms,
                                                  sizes), "POOL_MOVE is 60 points")
    bad["a line that needs a third row"] = (pool_fit("enUS", {"POOL_WHY": "abcdefgh " * 3}, "latin", fonts, assets,
                                                     metrics, rooms, sizes), "POOL_WHY is")

    for label, (found, expect) in bad.items():
        if not any(expect in p for p in found):
            problems.append(f"tools/check_fonts.py: {label} was not caught (got {found})")


def check(problems, notes=None):
    try:
        import fontTools  # noqa: F401
    except ImportError:
        if os.environ.get("CI"):
            problems.append("tools/check_fonts.py: fontTools is not installed (pip install fonttools, pinned in CI)")
        else:
            print("warning: fonts: fontTools is not installed here, the coverage check of the languages was skipped")
        self_test(problems)
        return
    own = [] if notes is None else notes
    problems.extend(f"fonts: {p}" for p in run(ROOT, own))
    if notes is None:
        for note in own:
            print(f"note: fonts: {note}")
    self_test(problems)


def main():
    problems = []
    check(problems)
    for p in problems:
        print(p)
    print(f"Font check: {len(problems)} problem(s).")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
