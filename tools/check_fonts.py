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

And for the What's new popup (M25.4, SPEC-13 §5.2, ui-style §3.16) the 25 files of AzerothThreatwarden_News/Locales/: every
character of every text has a font (the roles text, medium and semibold: the window has no title in the display face), and,
in every language drawn with a font of the addon, every text is wrapped with the fonts' own advance widths in the room the
window gives it (a title one line in the summary and two in the detail, a line one in English and two in another language, *what
it is* three lines, a step two) and the height of each page stays within the 600 points the window grows to. The window's measures
(its width, the rooms of each text, the line heights, the fixed parts of the two pages) are read from `News.METRICS` and
`News.FONTS` of AzerothThreatwarden_News/UI/News.lua (M25.5), the very numbers it is drawn with.

And the legend (M18.15) the 25 files of AzerothThreatwarden_Legend/Locales/: every character of every text has a font (the
text roles of its page).

It also checks the tables themselves: every script of SCRIPT_OF has its row in SCRIPT_FONTS, every role there names a
font of UI/Assets.lua or "game".

And the fonts of the NAMES (ADR 0035): Core/TextScript.lua sends each code point of a text to the font of one script, and
this check reads its table of ranges and measures that every letter sent to a font is in that font (Outfit for "latin",
Noto Sans for "noto", Noto Sans JP for kana, Noto Sans KR for Hangul, Noto Sans SC for Han and for the CJK punctuation),
that no letter Outfit or Noto Sans has is left out, and says in a note how many Han characters the helper sends to Noto
Sans SC that the font lacks (the 6763 hanzi of GB 2312 are all there; a rarer one stays a box). `--ranges` prints the
table again from the fonts, to paste into Core/TextScript.lua.

Reads the fonts with fontTools (pinned in CI). Without fontTools the check is skipped with a warning, except in CI
(the environment variable CI), where it is a problem. Called by tools/check_docs.py and Tests/new_locale.py, with a
self-test on made-up character maps.

Usage: python -X utf8 tools/check_fonts.py [--ranges]
"""
import os
import re
import sys
import unicodedata

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import check_addon  # noqa: E402  (the one parser of the locale files)
import check_news  # noqa: E402  (the data of the What's new popup)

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


def coverage(code, strings, script, fallback, fonts, assets, cmaps, only=None):
    """The problems of one language. `cmaps`: {font file: set of code points}. `only`: the roles to check (the news window
    draws no title in the display face and writes nothing in mono)."""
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
        # ADR 0035: Korean and simplified Chinese have a file of the addon after the game's font, which a client of
        # another alphabet uses first: it must draw every character of the language
        for role in only or ROLES:
            files = [assets.get(c) for c in roles[role] if c != "game"]
            if files and files[0] in cmaps:
                missing = {c for c in chars if ord(c) not in cmaps[files[0]]}
                if missing:
                    problems.append(f"{code}: {files[0]} ({role}) lacks {shown(missing)}")
        return problems
    for role in only or ROLES:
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


# --- the fonts of the names (ADR 0035) --------------------------------------------------------------------------------

TEXT_SCRIPT_LUA = os.path.join("AzerothThreatwarden", "Core", "TextScript.lua")
# the roles a name can be written in, and the row of Theme.SCRIPT_FONTS that draws each class of the table
NAME_ROLES = ("text", "textMedium", "textSemiBold")
KANA = set(range(0x3041, 0x3097)) | set(range(0x3099, 0x3100)) | set(range(0x31F0, 0x3200))
HANGUL = set(range(0x1100, 0x1200)) | set(range(0x3131, 0x318F)) | set(range(0xAC00, 0xD7A4))
CJK_PUNCTUATION = set(range(0x3000, 0x3040)) | set(range(0xFF01, 0xFF61))
HAN = (set(range(0x3400, 0x4DC0)) | set(range(0x4E00, 0xA000)) | set(range(0xF900, 0xFB00))
       | set(range(0x20000, 0x2FA20)))


def gb2312():
    """The hanzi of GB 2312 (6763) and its other characters."""
    found = set()
    for high in range(0xA1, 0xF8):
        for low in range(0xA1, 0xFF):
            try:
                found.add(ord(bytes([high, low]).decode("gb2312")))
            except UnicodeDecodeError:
                pass
    return found


PACK_CLASS = {"l": "latin", "n": "noto", "k": "kana", "g": "hangul", "h": "han", "c": "cjk"}


def read_ranges(text):
    """[(first, last, class)] of Core/TextScript.lua's packed string (7 bytes a range, written as decimal escapes)."""
    m = re.search(r'TextScript\.PACKED = "((?:\\\d{3}|[a-z])*)"', lua_code(text))
    if not m:
        return []
    data = [int(n) if n else ord(c) for n, c in re.findall(r"\\(\d{3})|([a-z])", m.group(1))]
    out = []
    for i in range(0, len(data) - len(data) % 7, 7):
        b = data[i:i + 7]
        out.append((b[0] << 16 | b[1] << 8 | b[2], b[3] << 16 | b[4] << 8 | b[5], PACK_CLASS.get(chr(b[6]), "?")))
    return out


def class_map(outfit, noto):
    """{code point above 127: class} as the helper must have it, from the character maps of the fonts."""
    classes = {}
    for c in noto - outfit:
        if c > 0x7F:
            classes[c] = "noto"
    for c in outfit:
        if c > 0x7F:
            classes[c] = "latin"
    for chars, name in ((KANA, "kana"), (HANGUL, "hangul"), (CJK_PUNCTUATION, "cjk"), (HAN, "han")):
        for c in chars:
            classes[c] = name
    return classes


def expected_ranges(classes):
    rows = []
    for c in sorted(classes):
        if rows and rows[-1][1] == c - 1 and rows[-1][2] == classes[c]:
            rows[-1] = (rows[-1][0], c, classes[c])
        else:
            rows.append((c, c, classes[c]))
    return rows


def lua_ranges(rows):
    """The ranges as Core/TextScript.lua writes them: a comment with them written out, four to a line, and the packed
    string (7 bytes a range, decimal escapes, a letter for the class)."""
    def hexa(n):
        return f"{n:04X}" if n <= 0xFFFF else f"{n:05X}"
    letter = {v: k for k, v in PACK_CLASS.items()}
    cells = [f"{hexa(a)}-{hexa(b)} {c}" for a, b, c in rows]
    lines = ["-- " + "   ".join(cells[i:i + 4]) for i in range(0, len(cells), 4)]
    packed = "".join("".join("\\%03d" % x for x in (a >> 16, a >> 8 & 255, a & 255, b >> 16, b >> 8 & 255, b & 255))
                     + letter[c] for a, b, c in rows)
    return "\n".join(lines) + '\nTextScript.PACKED = "' + packed + '"'


def row_maps(fonts, assets, cmaps, row):
    """The character maps of the files that draw `row` in the roles of a name (the first file of the addon of each)."""
    out = []
    for role in NAME_ROLES:
        files = [assets.get(c) for c in (fonts.get(row) or {}).get(role, []) if c != "game"]
        if files and files[0] in cmaps:
            out.append((files[0], cmaps[files[0]]))
    return out


def name_problems(rows, fonts, assets, cmaps, notes=None):
    """The problems of the table of Core/TextScript.lua against the fonts that draw its classes."""
    problems = []
    families = {"latin": row_maps(fonts, assets, cmaps, "latin"), "noto": row_maps(fonts, assets, cmaps, "noto"),
                "kana": row_maps(fonts, assets, cmaps, "japanese"), "hangul": row_maps(fonts, assets, cmaps, "hangul"),
                "han": row_maps(fonts, assets, cmaps, "hans")}
    for name, maps in families.items():
        if not maps:
            return [f"Core/TextScript.lua: the row of the class {name} has no font of the addon in Theme.SCRIPT_FONTS"]
    ascii_ = set(range(0x20, 0x7F))
    for name, maps in families.items():
        for file, cmap in maps:
            lacks = ascii_ - cmap
            if lacks:
                problems.append(f"{file} lacks ASCII {shown({chr(c) for c in lacks})}: a plain name could not be drawn")
    sent = {}
    for first, last, name in rows:
        for c in range(first, last + 1):
            sent[c] = name
    gb = gb2312()
    for name, maps in families.items():
        if name == "han":
            continue
        chars = {c for c, n in sent.items() if n == name}
        for file, cmap in maps:
            lacks = chars - cmap
            if lacks:
                problems.append(f"Core/TextScript.lua sends {len(lacks)} {name} characters to {file}, which lacks "
                                + shown({chr(c) for c in lacks}))
    cjk = {c for c, n in sent.items() if n == "cjk"}
    for name in ("kana", "hangul", "han"):
        for file, cmap in families[name]:
            lacks = cjk - cmap
            if lacks:
                problems.append(f"{file} lacks the CJK punctuation {shown({chr(c) for c in lacks})}")
    for file, cmap in families["han"]:
        lacks = {c for c in gb if c > 0x7F and c not in cmap and 0x4E00 <= c <= 0x9FFF}
        if lacks:
            problems.append(f"{file} lacks {len(lacks)} hanzi of GB 2312: {shown({chr(c) for c in lacks})}")
        han = {c for c, n in sent.items() if n == "han" and c <= 0xFFFF}
        note = (f"names: {file} draws {len(han & cmap)} of the {len(han)} Han characters (U+3400-9FFF, U+F900-FAFF) "
                "Core/TextScript.lua sends to it; a rarer or traditional hanzi, and the extensions, stay boxes")
        if notes is not None and note not in notes:
            notes.append(note)
    # nothing the fonts draw may be left out of the table
    outfit = set.intersection(*[m for _, m in families["latin"]])
    noto = set.intersection(*[m for _, m in families["noto"]])
    expected = expected_ranges(class_map(outfit, noto))
    if expected != list(rows):
        problems.append("Core/TextScript.lua: the table of ranges is not the one the fonts give (a font changed or a "
                        "range was edited): `python -X utf8 tools/check_fonts.py --ranges` prints it again")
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


# --- the What's new popup's window (SPEC-13 §5.2, ui-style §3.16) -----------------------------------------------------------

NEWS_LUA = "AzerothThreatwarden_News/UI/News.lua"
NEWS_ROLES = ("text", "textMedium", "textSemiBold")   # the faces of the window: no display face, no mono
# What the window's fonts are: a text's own font object, from UI/Theme.lua (H1, H2, Body) or News.FONTS (the five of M25.5).
NEWS_FONT_OF = {"T": "H1", "L": "NewsLine", "H": "NewsHead", "W": "NewsText", "S": "NewsText"}


def read_news_metrics(text):
    """{name: number} of News.METRICS and {font id: (role, size)} of News.FONTS in UI/News.lua of the popup's folder: the very
    numbers the window is drawn with, so that what is measured here is what is drawn (M25.5)."""
    block = re.search(r"News\.METRICS = \{(.*?)\n\}", text, re.S)
    fonts = re.search(r"News\.FONTS = \{(.*?)\n\}", text, re.S)
    if not block or not fonts:
        return None
    metrics = {k: float(v) if "." in v else int(v) for k, v in re.findall(r"(\w+) = ([\d.]+)", block.group(1))}
    return metrics, {k: (r, int(n)) for k, r, n in re.findall(r'(\w+) = \{ "(\w+)", (\d+) \}', fonts.group(1))}


def news_layout(metrics, fonts, theme_fonts):
    """The window's room for each text, from its measures: {kind: (role, size, room in points, line height)}, the lines each
    may take, and the words of the window as (key, role, size, room)."""
    m = metrics
    inner = m["width"] - 2 * m["pad"]
    room_piece = inner - m["pieceCircle"] - m["pieceGap"] - m["arrow"] - m["arrowGap"]
    rooms = {"T": room_piece, "L": room_piece, "H": inner - m["headCircle"] - m["headMargin"], "W": inner,
             "S": inner - m["stepCircle"] - m["stepGap"]}
    heights = {"T": m["lineT"], "L": m["lineL"], "H": m["lineH"], "W": m["lineW"], "S": m["lineS"]}
    known = {**theme_fonts, **fonts}
    texts = {kind: (*known[NEWS_FONT_OF[kind]], rooms[kind], heights[kind]) for kind in NEWS_FONT_OF}
    words = (("NEWS_TITLE", *known["NewsTitle"], inner - m["cross"]),
             # a link and a button have room to spare in the window: these are the stricter limits of the design
             ("NEWS_SUMMARY", *known["H2"], 200), ("NEWS_SKIPPED", *known["Body"], 330), ("NEWS_OTHERS", *known["Body"], 330),
             ("NEWS_OPEN", *known["H2"], inner - 2 * m["buttonPad"]))
    return texts, words


def load_news(root=ROOT):
    """The window's layout read from the folder's UI/News.lua (None when it is not there) and the Theme's font table."""
    path = os.path.join(root, NEWS_LUA)
    if not os.path.isfile(path):
        return None
    found = read_news_metrics(check_addon._read(path))
    if found is None:
        return None
    theme = check_addon._read(os.path.join(root, NAME, "UI", "Theme.lua"))
    specs = {k: (r, int(n)) for k, r, n in re.findall(r'(\w+) = \{ "(\w+)", (\d+) \}', theme.split("Theme.fontSpecs = {", 1)[1].split("\n}", 1)[0])}
    texts, words = news_layout(found[0], found[1], specs)
    return {"metrics": found[0], "texts": texts, "words": words}


NEWS = load_news()   # run() reads it again for the repository it is given


def news_heights(layout, version, item_lines):
    """(summary height, [(id, detail height)]) of one version from the lines each text takes: the same sum the window makes in
    UI/News.lua (layoutSummary, layoutDetail). `item_lines`: [{id, steps, open, T, L, H, W, S: [lines of each step]}]."""
    m = layout["metrics"]
    summary = m["pad"] + m["eyebrow"] + m["title"] + m["headGap"] + m["footGap"] + m["footCircle"] + m["pad"]
    details = []
    for item in item_lines:
        block = item["T"] * m["lineT"] + m["textGap"] + item["L"] * m["lineL"]
        summary += 2 * m["piecePad"] + max(m["pieceCircle"], block) + 1
        if item["steps"]:
            high = m["pad"] + m["backRow"] + m["headMargin"] + max(m["headCircle"], item["H"] * m["lineH"]) + m["headMargin"]
            high += item["W"] * m["lineW"] + m["whatGap"] + m["footGap"] + m["footCircle"] + m["pad"]
            for lines in item["S"]:
                high += 2 * m["stepPad"] + max(m["stepCircle"], lines * m["lineS"]) + 1
            if item["open"]:
                high += m["buttonGap"] + m["buttonHeight"]
            details.append((item["id"], high))
    return summary, details


def wrap_lines(text, size, metrics, room):
    """How many lines a text takes in `room` points, breaking between words (a word wider than the room is broken)."""
    space = text_width(" ", size, metrics)
    lines, used = 1, None
    for word in text.split(" "):
        wide = text_width(word, size, metrics)
        if used is None:
            used = wide
        elif used + space + wide <= room:
            used += space + wide
        else:
            lines, used = lines + 1, wide
        while used > room:
            lines, used = lines + 1, used - room
    return lines


def news_fit(code, strings, releases, script, fonts, assets, metrics, layout=None):
    """The texts of the popup that do not fit its window, in one language drawn with a font of the addon."""
    problems = []
    layout = layout or NEWS
    roles = fonts.get(script)
    if roles is None or script in GAME_SCRIPT_BLOCKS or layout is None:
        return problems
    m, texts = layout["metrics"], layout["texts"]
    # the lines a text may take: a title one line in the summary and two in the detail, a line one in English and two
    # elsewhere, what it is three lines, a step two (SPEC-13 §5.2)
    most_lines = {"T": 1, "H": 2, "W": 3, "S": 2}

    def metric(role):
        candidates = [c for c in roles[role] if c != "game"]
        font = assets.get(candidates[0]) if candidates else None
        return (font, metrics.get(font)) if font in metrics else (font, None)

    def lines(kind, key, limit=None):
        role, size, room, _ = texts[kind]
        font, found = metric(role)
        if found is None or key not in strings:
            return 1
        count = wrap_lines(strings[key], size, found, room)
        most = limit or most_lines[kind]
        if count > most:
            problems.append(f"{code}: {key} takes {count} lines of {room} points at size {size} ({font}), the window has {most}")
        return count

    for key, role, size, room in layout["words"]:
        font, found = metric(role)
        if found is not None and key in strings and text_width(strings[key], size, found) > room:
            problems.append(f"{code}: {key} is {text_width(strings[key], size, found):.0f} points wide at size {size} "
                            f"({font}), the window has {room}")
    for release in releases:
        version = release["version"]
        item_lines = []
        for item in release["items"]:
            name = lambda suffix: check_news.key_of(version, item["id"], suffix)  # noqa: E731
            entry = {"id": item["id"], "steps": item["steps"], "open": item.get("open"), "T": lines("T", name("T")),
                     "L": lines("L", name("L"), 1 if code == "enUS" else 2), "H": 0, "W": 0, "S": []}
            if item["steps"]:
                entry["H"], entry["W"] = lines("H", name("T")), lines("W", name("W"))
                entry["S"] = [lines("S", name(str(n))) for n in range(1, item["steps"] + 1)]
            item_lines.append(entry)
        summary, details = news_heights(layout, version, item_lines)
        if len(releases) > 1:   # the line of the other versions
            summary += m["othersGap"] + m["others"]
        if summary > m["maxHeight"]:
            problems.append(f"{code}: the summary of {version} is {summary} points high, the window grows to {m['maxHeight']}")
        for item_id, high in details:
            if high > m["maxHeight"]:
                problems.append(f"{code}: the detail {item_id} of {version} is {high} points high, the window grows to "
                                f"{m['maxHeight']}")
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
    news = check_news.load(root)
    problems.extend(f"{check_news.FOLDER}: {p}" for p in news.read_problems)
    if os.path.isfile(pool):
        rooms, sizes = read_pool(read(pool), read(os.path.join(addon.dir, "UI", "Theme.lua")))
        if rooms is None:
            problems.append(f"{POOL_LUA}: Pool.WORD_ROOM or Pool.WIDTH could not be read")
    if rooms or news.files:
        for file in sorted(set(assets.values())):
            if file in cmaps:
                font = TTFont(os.path.join(addon.dir, "Media", "Fonts", file), lazy=True)
                advances = {glyph: width for glyph, (width, _) in font["hmtx"].metrics.items()}
                metrics[file] = (font.getBestCmap(), advances, font["head"].unitsPerEm)
    names = os.path.join(root, TEXT_SCRIPT_LUA)
    if os.path.isfile(names):
        rows = read_ranges(read(names))
        if not rows:
            problems.append(f"{TEXT_SCRIPT_LUA}: the table of ranges could not be read")
        else:
            problems.extend(name_problems(rows, fonts, assets, cmaps, notes))
    clients = sorted({script_of[c] for c in CLIENT_LOCALES if c in script_of and script_of[c] not in GAME_SCRIPT_BLOCKS})
    for name in sorted(f for f in os.listdir(folder) if f.endswith(".lua")):
        code = name[:-4]
        strings = check_addon.locale_strings(addon, os.path.join(folder, name), []) or {}
        strings.update(check_addon.reports_strings(addon, code, []))   # the texts of the reports join them (ADR 0043)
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
            ours = [c for c in fonts.get(script, {}).get("text", []) if c != "game"]
            notes.append(f"Locales/{name}: drawn with the game's font on a client of that alphabet, checked against "
                         f"the {script} script" + (f" and, on any other client, against {assets.get(ours[0])}" if ours
                                                   else " only"))
    for code in sorted(fallback - {n[:-4] for n in os.listdir(folder)}):
        problems.append(f"Theme.DISPLAY_FALLBACK names {code}, which has no file in Locales/")
    # the texts of the What's new popup: the same fonts, the roles of its window, and the room it gives each text
    layout = load_news(root)
    if news.files and layout is None:
        problems.append(f"{NEWS_LUA}: News.METRICS or News.FONTS could not be read")
    for code, file in sorted(news.files.items()):
        strings = file["strings"]
        script = script_of.get(code, "latin")
        where = f"{check_news.FOLDER}/Locales/{code}.lua"
        problems.extend(f"{where}: {p}" for p in coverage(code, strings, script, fallback, fonts, assets, cmaps, NEWS_ROLES))
        for own in [script] + (clients if script == "latin" else []):
            problems.extend(f"{where}: {p}" for p in news_fit(code, strings, news.releases, own, fonts, assets, metrics,
                                                                 layout))
        if script == "latin":
            for client in clients:
                problems.extend(f"{where} on a {client} client: {p}"
                                for p in coverage(code, strings, client, fallback, fonts, assets, cmaps, NEWS_ROLES))
    # the texts of the legend (M18.15): the same fonts, the text roles of its page
    legend = os.path.join(root, check_addon.LEGEND, "Locales")
    for name in sorted(f for f in os.listdir(legend) if f.endswith(".lua")) if os.path.isdir(legend) else []:
        code = name[:-4]
        lines = map(check_addon.LOCALE_LINE.match, read(os.path.join(legend, name)).splitlines())
        strings = {m.group(1): check_addon.unescape(m.group(2)) for m in lines if m}
        script = script_of.get(code, "latin")
        where = f"{check_addon.LEGEND}/Locales/{name}"
        problems.extend(f"{where}: {p}" for p in coverage(code, strings, script, fallback, fonts, assets, cmaps, NEWS_ROLES))
        if script == "latin":
            for client in clients:
                problems.extend(f"{where} on a {client} client: {p}"
                                for p in coverage(code, strings, client, fallback, fonts, assets, cmaps, NEWS_ROLES))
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
    self_test_names(problems)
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

    self_test_news(problems, fonts, assets, metrics, bad)

    for label, (found, expect) in bad.items():
        if not any(expect in p for p in found):
            problems.append(f"tools/check_fonts.py: {label} was not caught (got {found})")


def self_test_news(problems, fonts, assets, metrics, bad):
    """The What's new window: texts that fit are accepted, one that needs another line or a taller window is refused. Every
    letter is half an em wide, a word of abcd is four of them."""
    def words(n):
        return " ".join(["abcd"] * n)

    def release(count=1, steps=2):
        return [{"version": "0.1.0", "items": [{"id": f"P{i}", "steps": steps} for i in range(count)]}]

    def strings(title, line, what, step, word="abcd", count=1, steps=2):
        out = {key: word for key, *_ in NEWS["words"]}
        for i in range(count):
            for suffix, text in (("T", title), ("L", line), ("W", what)):
                out[check_news.key_of("0.1.0", f"P{i}", suffix)] = text
            for n in range(1, steps + 1):
                out[check_news.key_of("0.1.0", f"P{i}", str(n))] = step
        return out

    def fit(code, texts, rel):
        return news_fit(code, texts, rel, "latin", fonts, assets, metrics)

    ok = strings(words(10), words(12), words(30), words(20))
    if fit("enUS", ok, release()) or fit("deDE", ok, release()):
        problems.append(f"tools/check_fonts.py: texts that fit the news window were refused: {fit('enUS', ok, release())}")
    if fit("deDE", strings(words(10), words(25), words(30), words(20)), release()) == []:
        problems.append("tools/check_fonts.py: a line of three lines in the news window was not caught")
    bad["a news title of two lines"] = (fit("deDE", strings(words(11), "a", "a", "a"), release()), "N0_1_0_P0_T takes 2 lines")
    bad["a news line of two lines in English"] = (fit("enUS", strings("a", words(13), "a", "a"), release()), "_L takes 2 lines")
    bad["a news line of three lines"] = (fit("deDE", strings("a", words(25), "a", "a"), release()), "_L takes 3 lines")
    bad["what it is in four lines"] = (fit("deDE", strings("a", "a", words(45), "a"), release()), "_W takes 4 lines")
    bad["a news step in three lines"] = (fit("deDE", strings("a", "a", "a", words(30)), release()), "_1 takes 3 lines")
    bad["a news word wider than its room"] = (fit("enUS", strings("a", "a", "a", "a", word="abcd" * 9), release()),
                                                "NEWS_TITLE is")
    bad["a summary taller than the window"] = (fit("enUS", strings("a", "a", "a", "a", count=7), release(7)), "the summary of 0.1.0")
    low = {**NEWS, "metrics": {**NEWS["metrics"], "maxHeight": 300}}   # a detail of one line each (344 points) is higher than that
    bad["a detail taller than the window"] = (news_fit("deDE", strings("a", "a", "a", "a"), release(), "latin", fonts, assets,
                                                       metrics, low), "the detail P0 of 0.1.0")


def self_test_names(problems):
    """The rules of the names' table must accept a good one and refuse each kind of bad one (made-up fonts)."""
    ascii_ = set(range(0x20, 0x7F))
    outfit = ascii_ | {0xE9, 0x141}
    noto = outfit | {0x219, 0x416}
    cmaps = {"Outfit.ttf": outfit, "Noto.ttf": noto, "JP.ttf": ascii_ | {0x30AB} | CJK_PUNCTUATION,
             "KR.ttf": ascii_ | {0xAC00} | CJK_PUNCTUATION, "SC.ttf": ascii_ | {0x4E2D} | CJK_PUNCTUATION}
    assets = {"text": "Outfit.ttf", "textMedium": "Outfit.ttf", "textSemiBold": "Outfit.ttf", "noto": "Noto.ttf",
              "notoJP": "JP.ttf", "notoKR": "KR.ttf", "notoSC": "SC.ttf"}

    def row(c):
        return {r: [c] for r in ROLES}
    fonts = {"latin": row("text"), "noto": row("noto"), "japanese": row("notoJP"), "hangul": row("notoKR"),
             "hans": row("notoSC")}
    # the table as the checker makes it, from the fonts, with the three classes made of blocks cut to the made-up fonts
    sent = {0xE9: "latin", 0x141: "latin", 0x219: "noto", 0x416: "noto", 0x30AB: "kana", 0xAC00: "hangul",
            0x4E2D: "han"}
    for c in CJK_PUNCTUATION:
        sent[c] = "cjk"
    good = expected_ranges(sent)
    # the checker compares with the whole blocks of kana, Hangul and Han, which the made-up fonts do not have: it only
    # has to find the same problems as for a real table, so the made-up one is checked for the font rules alone
    found = [p for p in name_problems(good, fonts, assets, cmaps) if "lacks" in p and "table of ranges" not in p]
    expect = [p for p in found if "sends" in p or "ASCII" in p]
    if expect:
        problems.append(f"tools/check_fonts.py: a good names' table was refused: {expect}")
    bad = {
        "a Latin letter Outfit lacks": ({**sent, 0x142: "latin"}, "sends 1 latin characters to Outfit.ttf"),
        "a Cyrillic letter Noto lacks": ({**sent, 0x417: "noto"}, "sends 1 noto characters to Noto.ttf"),
        "a kana the Japanese font lacks": ({**sent, 0x30AC: "kana"}, "sends 1 kana characters to JP.ttf"),
        "a syllable the Korean font lacks": ({**sent, 0xAC01: "hangul"}, "sends 1 hangul characters to KR.ttf"),
    }
    for label, (table, expect) in bad.items():
        if not any(expect in p for p in name_problems(expected_ranges(table), fonts, assets, cmaps)):
            problems.append(f"tools/check_fonts.py: {label} was not caught")
    if not any("table of ranges" in p for p in name_problems(expected_ranges({**sent, 0x218: "latin"}), fonts, assets,
                                                              {**cmaps, "Outfit.ttf": outfit | {0x218}})):
        problems.append("tools/check_fonts.py: a table that is not the one the fonts give was not caught")
    if read_ranges('TextScript.PACKED = "\\000\\000\\160\\000\\000\\172l\\000\\000\\173\\000\\000\\173n"') != [
            (0xA0, 0xAC, "latin"), (0xAD, 0xAD, "noto")]:
        problems.append("tools/check_fonts.py: the table of Core/TextScript.lua was misread")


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


def print_ranges():
    """The table of Core/TextScript.lua made from the fonts (--ranges)."""
    from fontTools.ttLib import TTFont
    addon = check_addon.Addon(ROOT)
    read = check_addon._read
    _, _, fonts = read_theme(read(os.path.join(addon.dir, "UI", "Theme.lua")))
    assets = read_assets(read(os.path.join(addon.dir, "UI", "Assets.lua")))
    cmaps = {file: set(TTFont(os.path.join(addon.dir, "Media", "Fonts", file), lazy=True).getBestCmap())
             for file in set(assets.values())}
    outfit = set.intersection(*[m for _, m in row_maps(fonts, assets, cmaps, "latin")])
    noto = set.intersection(*[m for _, m in row_maps(fonts, assets, cmaps, "noto")])
    print(lua_ranges(expected_ranges(class_map(outfit, noto))))


def main():
    if "--ranges" in sys.argv[1:]:
        try:
            import fontTools  # noqa: F401
        except ImportError:
            print("fontTools is not installed (pip install fonttools)")
            return 1
        print_ranges()
        return 0
    problems = []
    check(problems)
    for p in problems:
        print(p)
    print(f"Font check: {len(problems)} problem(s).")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
