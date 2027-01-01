"""HTML building blocks of tools/make_mockups.py: the design previews of the Azeroth Threatwarden interface.

Pure string helpers: no browser; the only files read are the addon's own. The colours are read from
AzerothThreatwarden/UI/Theme.lua and every interface text from AzerothThreatwarden/Locales/, so a preview never
disagrees with the addon; the pieces (title bar, tabs, cards, switches, segmented, slider, copy box) draw what the
widget kit draws, with the sizes of docs/specs/ui-style.md.

Adapted from Azeroth Accord (tools/mockup_lib.py, itself from Finland Dragon Credit Points), same owner, GPL-3.0
(ADR 0012). Original art only (ADR 0013): CSS shapes and inline SVG; the pictures are the addon's logo and the NEBULA
logos of assets/; the fonts are the ones the addon ships (SIL OFL 1.1); nothing is loaded from the network; no game art.
"""
import base64
import os
import re
import struct
import zlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ADDON = os.path.join(ROOT, "AzerothThreatwarden")
ASSETS = "{ASSETS}"   # replaced by the URL of assets/ when a page is rendered
FONTS = "{FONTS}"     # replaced by the URL of AzerothThreatwarden/Media/Fonts/

LANG = ["enUS"]
_cache = {}


def _read(*parts):
    with open(os.path.join(ADDON, *parts), encoding="utf-8") as f:
        return f.read()


_LINE = re.compile(r'^\s*([A-Z][A-Z0-9_]*)\s*=\s*"((?:[^"\\]|\\.)*)"\s*,', re.M)


def strings(lang):
    if lang not in _cache:
        text = _read("Locales", lang + ".lua") + _read("..", "AzerothThreatwarden_Reports", "Locales", lang + ".lua")
        _cache[lang] = {k: v.replace('\\"', '"').replace("\\n", "\n").replace("\\\\", "\\") for k, v in _LINE.findall(text)}
    return _cache[lang]


def set_lang(lang):
    LANG[0] = lang


def T(key, *args):
    """The interface text of `key` in the current language, formatted like Lua's string.format."""
    text = strings(LANG[0])[key]
    return text % args if args else text


def esc(s):
    return str(s).replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")


# ---- the themes: the tokens of UI/Theme.lua ---------------------------------------------------------------------------

def palette(name):
    """{state token: CSS colour} of Theme.STATE_PALETTES[name] of UI/Theme.lua."""
    source = _read("UI", "Theme.lua").split("Theme.STATE_PALETTES = {", 1)[1]
    block = re.search(r"^\t%s = \{[^\n]*\n(.*?)^\t\}," % name, source, re.M | re.S).group(1)
    return dict(re.findall(r'\["([\w-]+)"\]\s*=\s*hex\("(#[0-9A-Fa-f]{6})"\)', block))


def plate_colours():
    """The plate colours of UI/Theme.lua (the shared ones and the standard palette), keyed without `plate-`."""
    source = _read("UI", "Theme.lua")
    shared = source.split("local PLATE_SHARED = {", 1)[1].split("local function plates", 1)[0]
    standard = source.split("Theme.PLATE_PALETTES = {", 1)[1].split("standard = plates({", 1)[1].split("}),", 1)[0]
    pattern = r'\["plate-([\w-]+)"\]\s*=\s*(?:hex\("(#[0-9A-Fa-f]{6})"\)|rgba\(([\d.,\s]+)\))'
    out = {}
    for name, colour, rgba in re.findall(pattern, shared + standard):
        out[{"cast-locked": "locked"}.get(name, name)] = colour or "rgba(%s)" % rgba.replace(" ", "")
    return out


def call_colours(name="standard"):
    """{glossary id: CSS colour} of the call icons in the palette `name` of UI/Theme.lua."""
    source = _read("UI", "Theme.lua")
    shared = source.split("local CALL_SHARED = {", 1)[1].split("local function calls", 1)[0]
    own = re.search(r"^\t%s = calls\(\{(.*?)\}\)," % name, source.split("Theme.CALL_PALETTES = {", 1)[1], re.M | re.S)
    pattern = r'\["call-(\w+)"\]\s*=\s*hex\("(#[0-9A-Fa-f]{6})"\)'
    out = dict(re.findall(pattern, shared))
    out.update(re.findall(pattern, own.group(1)))
    return out


def sheet_cell(file, cell, index, tall=None):
    """The cell `index` (from 0) of an icon sheet of Media/ as a PNG data URI: the very pixels the addon ships. `tall`:
    the rows of the cell to take, for a sheet whose cells are not square (default: as many as `cell`).
    Only the standard library: the sheets are uncompressed 32-bit TGA files (tools/make_media.py)."""
    tall = tall or cell
    key = ("cell", file, index, tall)
    if key not in _cache:
        with open(os.path.join(ADDON, "Media", file), "rb") as f:
            data = f.read()
        width, height = struct.unpack_from("<HH", data, 12)
        start, top_down = 18 + data[0], data[17] & 32
        per = width // cell
        x0, y0 = (index % per) * cell, (index // per) * cell
        rows = b""
        for y in range(y0, y0 + tall):
            at = start + ((y if top_down else height - 1 - y) * width + x0) * 4
            line = data[at:at + cell * 4]   # BGRA, white with an alpha
            rows += b"\0" + b"".join(line[i + 2:i + 3] + line[i + 1:i + 2] + line[i:i + 1] + line[i + 3:i + 4]
                                     for i in range(0, len(line), 4))

        def chunk(kind, body):
            return struct.pack(">I", len(body)) + kind + body + struct.pack(">I", zlib.crc32(kind + body))

        png = (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", cell, tall, 8, 6, 0, 0, 0))
               + chunk(b"IDAT", zlib.compress(rows, 9)) + chunk(b"IEND", b""))
        _cache[key] = "data:image/png;base64," + base64.b64encode(png).decode("ascii")
    return _cache[key]


def sheet_names(table):
    """The names of a list of UI/Assets.lua (`icons` or `callIcons`), in the order of the sheet's cells."""
    block = re.search(r"^Assets\.%s = \{(.*?)\}" % table, _read("UI", "Assets.lua"), re.M | re.S).group(1)
    return re.findall(r'"([\w-]+)"', block)


def outcomes(name, theme):
    """{"ok", "warn", "err": CSS colour} of `theme` in the palette `name` (Theme.OUTCOME_PALETTES of UI/Theme.lua)."""
    source = _read("UI", "Theme.lua").split("Theme.OUTCOME_PALETTES = {", 1)[1]
    block = re.search(r"^\t%s = \{\n(.*?)^\t\}," % name, source, re.M | re.S).group(1)
    values = re.search(r"%s = outcomes\((.*?)\)" % theme, block).group(1)
    return dict(zip(("ok", "warn", "err"), re.findall(r"#[0-9A-Fa-f]{6}", values)))


def painted(name, html, theme):
    """`html` with the colours of the palette `name`: the states, and `ok`, `warn`, `err` of `theme`."""
    style = "".join(f"--{token}:{colour};" for token, colour in {**palette(name), **outcomes(name, theme)}.items())
    return f'<div style="{style}">{html}</div>'


def active(choice):
    """The CSS of the roles of what is on (Theme.ACTIVE_COLOURS of UI/Theme.lua) for `choice`: theme or teal."""
    source = _read("UI", "Theme.lua").split("Theme.ACTIVE_COLOURS = {", 1)[1]
    block = re.search(r"^\t%s = \{(.*?)\}," % choice, source, re.M | re.S).group(1)
    return "".join(f"--{quoted or bare}:var(--{token});"
                   for quoted, bare, token in re.findall(r'(?:\["([\w-]+)"\]|\b(\w+))\s*=\s*"([\w-]+)"', block))


def themes():
    """{theme id: {token: CSS colour}} read from Theme.themes of UI/Theme.lua."""
    if "themes" in _cache:
        return _cache["themes"]
    source = _read("UI", "Theme.lua")
    out = {}
    for theme in ("nebula", "aurora", "warden"):
        block = re.search(r"^\t%s = \{(.*?)^\t\}," % theme, source, re.M | re.S).group(1)
        tokens = {}
        pattern = r'(?:\["([\w-]+)"\]|\b(\w+))\s*=\s*(?:hex\("(#[0-9A-Fa-f]{6})"\)|rgba\(([\d.,\s]+)\))'
        for quoted, bare, colour, rgba in re.findall(pattern, block):
            tokens[quoted or bare] = colour or "rgba(%s)" % rgba.replace(" ", "")
        out[theme] = tokens
    # the light theme builds its borders from its ink: lightBorders(r, g, b) with the alphas of that function
    ink = re.search(r"lightBorders\((\d+), (\d+), (\d+)\)\n", source.split("Theme.themes = {", 1)[1])
    alphas = re.search(r"function lightBorders\(r, g, b\) return rgba\(r, g, b, ([\d.]+)\), rgba\(r, g, b, ([\d.]+)\), "
                       r"rgba\(r, g, b, ([\d.]+)\)", source).groups()
    for token, alpha in zip(("border-subtle", "border", "border-strong"), alphas):
        out["aurora"][token] = "rgba(%s,%s,%s,%s)" % (*ink.groups(), alpha)
    # the four state colours and their ink, the same in every theme (the standard palette of Theme.STATE_PALETTES)
    for token, colour in palette("standard").items():
        for theme in out:
            out[theme][token] = colour
    _cache["themes"] = out
    return out


# the drawing behind the window (an original gradient, the game world is not imitated)
# the glows are the theme's own accent and neon (UI/Theme.lua), mixed into the backdrop
_GLOWS = ("radial-gradient(ellipse 55% 60% at 88% 92%, color-mix(in srgb, var(--accent) {a}%, transparent), transparent 70%), "
          "radial-gradient(ellipse 50% 55% at 8% 0%, color-mix(in srgb, var(--neon) {n}%, transparent), transparent 70%), ")
STAGE = {
    "nebula": _GLOWS.format(a=10, n=14) + "radial-gradient(circle at 30% 20%, #1A1030, #05030A 70%)",
    "aurora": _GLOWS.format(a=12, n=10) + "radial-gradient(circle at 30% 20%, #E3ECF3, #B9C6D1)",
    "warden": _GLOWS.format(a=10, n=14) + "radial-gradient(circle at 30% 20%, #0B3036, #020C0E 70%)",
}


def css(theme):
    faces = "".join(
        f"@font-face {{ font-family: '{family}'; font-weight: {weight}; src: url('{FONTS}/{file}') format('truetype'); }}\n"
        for family, weight, file in [
            ("Outfit", 400, "Outfit-Regular.ttf"), ("Outfit", 500, "Outfit-Medium.ttf"),
            ("Outfit", 600, "Outfit-SemiBold.ttf"), ("JetBrains Mono", 400, "JetBrainsMono-Regular.ttf"),
            ("JetBrains Mono", 500, "JetBrainsMono-Medium.ttf"), ("Orbitron", 700, "Orbitron-Bold.ttf")])
    tokens = "".join(f"--{name}: {value}; " for name, value in themes()[theme].items())
    return faces + ":root { " + tokens + active("theme") + f"--stage: {STAGE[theme]}; }}\n" + RULES


RULES = """
* { box-sizing: border-box; margin: 0; padding: 0; }
html, body { width: 1200px; }
body { font: 400 13px/1.35 'Outfit', 'Segoe UI', sans-serif; color: var(--text-1); background: #000; }
.stage { position: relative; width: 1200px; height: 720px; overflow: hidden; background: var(--stage); }
.dp { width: 1200px; height: 34px; display: flex; align-items: center; gap: 14px; padding: 0 16px; background: #000; color: #bbb; font: 12px/1 'Segoe UI', sans-serif; white-space: nowrap; }
.dp b { color: #fff; letter-spacing: .12em; }
.dp .r { margin-left: auto; color: #999; }
.win { position: absolute; border: 1px solid var(--border); overflow: hidden; box-shadow: inset 0 1px 0 var(--highlight), 0 24px 60px -20px rgba(0,0,0,.7); }
.win.wide { width: 560px; height: 520px; border-radius: 12px; background: var(--bg); }
.win.compact { width: 300px; height: 220px; border-radius: 8px; background: var(--surface-1); }
.bar { position: relative; height: 52px; background: var(--surface-1); display: flex; align-items: center; border-radius: 12px 12px 0 0; }
.bar::after { content: ""; position: absolute; left: 12px; right: 12px; bottom: 0; height: 1px; background: var(--border-subtle); }
.bar img { width: 24px; height: 24px; border-radius: 50%; margin: 0 12px 0 20px; box-shadow: 0 0 22px color-mix(in srgb, var(--neon) 55%, transparent); }
.bar .name { font: 700 20px/1 'Orbitron', sans-serif; text-shadow: 0 0 10px color-mix(in srgb, var(--neon) 60%, transparent); white-space: nowrap; }
.win.aurora .bar .name { text-shadow: none; }
.bar .state { display: flex; align-items: center; gap: 4px; margin-top: 4px; font: 400 11px/1 'JetBrains Mono', monospace; color: var(--text-3); }
.bar .icons { margin-left: auto; display: flex; gap: 6px; padding-right: 14px; }
.bar .icons span { width: 28px; height: 28px; display: grid; place-items: center; color: var(--text-2); }
.compact .bar { height: 28px; border-radius: 8px 8px 0 0; }
.compact .bar::after { left: 8px; right: 8px; }
.compact .bar img { width: 18px; height: 18px; margin: 0 6px 0 8px; box-shadow: none; }
.compact .bar .name { font-size: 12px; text-shadow: none; }
.compact .bar .state { margin: 0 0 0 auto; height: 18px; padding: 0 5px; border-radius: 8px; background: color-mix(in srgb, var(--text-3) 16%, transparent); font: 600 10px/1 'Outfit', sans-serif; }
.compact .bar .icons { margin-left: 6px; gap: 4px; padding-right: 6px; }
.compact .bar .icons span { width: 18px; height: 18px; }
.tabs { height: 36px; display: flex; gap: 4px; border-bottom: 1px solid var(--border-subtle); }
.tabs span { display: grid; place-items: center; padding: 0 16px; font: 500 14px/1 'Outfit', sans-serif; color: var(--text-3); position: relative; }
.tabs span.on { color: var(--text-1); }
.tabs span.on::after { content: ""; position: absolute; left: 4px; right: 4px; bottom: -1px; height: 2px; background: var(--accent); }
.compact .tabs { height: 24px; }
.settings .page { top: 62px; }
.bar .sub { display: block; margin-top: 4px; font: 400 11px/1 'JetBrains Mono', monospace; color: var(--text-3); }
.cols { display: flex; gap: 12px; align-items: flex-start; }
.cols .column { flex: 1; min-width: 0; }
.row.stack { flex-direction: column; align-items: flex-start; gap: 4px; height: auto; }
.tip.small { width: auto; padding: 12px; border-radius: 8px; font-size: 14px; line-height: 1.2; white-space: nowrap; }
.compact .tabs span { padding: 0 8px; font-size: 11px; }
.empty { position: absolute; left: 12px; right: 12px; top: 52px; bottom: 0; display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 8px; text-align: center; }
.empty img { width: 32px; height: 32px; border-radius: 50%; opacity: .35; }
.empty p { font: 500 13px/1.35 'Outfit', sans-serif; color: var(--text-2); }
.grip { position: absolute; right: 3px; bottom: 3px; width: 14px; height: 14px; color: var(--text-3); }
.page { position: absolute; left: 20px; right: 20px; top: 98px; bottom: 20px; overflow: hidden; }
.pager { position: absolute; left: 0; top: 0; }
.scroll { position: absolute; left: 0; right: 0; top: 44px; bottom: 0; overflow: hidden; }
.column { display: flex; flex-direction: column; gap: 12px; }
.card { background: var(--surface-1); border: 1px solid var(--border-subtle); border-radius: 18px; padding: 20px; box-shadow: inset 0 1px 0 var(--highlight); display: flex; flex-direction: column; align-items: stretch; }
.card h2 { font: 600 14px/17px 'Outfit', sans-serif; }
.row { display: flex; align-items: center; justify-content: space-between; gap: 12px; height: 32px; margin-top: 8px; }
.row b { font-weight: 500; }
.note { font: 400 11px/14px 'Outfit', sans-serif; color: var(--text-3); margin-top: 2px; }
.body { color: var(--text-2); margin-top: 8px; }
.sw { width: 44px; height: 26px; border-radius: 13px; background: var(--surface-3); border: 1px solid var(--outline); position: relative; flex: none; }
.sw::after { content: ""; position: absolute; top: 3px; left: 3px; width: 18px; height: 18px; border-radius: 50%; background: var(--text-2); }
.sw.on { background: var(--active); border-color: var(--active); }
.sw.on::after { left: 21px; background: var(--on-active); }
.seg { display: inline-flex; align-self: flex-start; gap: 2px; height: 32px; padding: 3px; border-radius: 12px; background: var(--surface-2); border: 1px solid var(--outline); flex: none; }
.seg span { display: grid; place-items: center; height: 24px; padding: 0 12px; border-radius: 10px; font: 500 13px/1 'Outfit', sans-serif; color: var(--text-3); white-space: nowrap; }
.seg span.on { background: var(--segment); color: var(--on-segment); box-shadow: inset 0 1px 0 var(--highlight), 0 1px 2px rgba(0,0,0,.3); }
.slider { display: flex; align-items: center; gap: 8px; }
.track { position: relative; width: 180px; height: 4px; border-radius: 2px; background: var(--outline); }
.track i { position: absolute; left: 0; top: 0; bottom: 0; border-radius: 2px; background: linear-gradient(90deg, var(--active), var(--active-end)); }
.track u { position: absolute; top: -6px; width: 16px; height: 16px; margin-left: -8px; border-radius: 50%; background: var(--text-1); box-shadow: 0 1px 3px rgba(0,0,0,.5); }
.slider em { width: 48px; text-align: right; font: normal 400 13px/1 'JetBrains Mono', monospace; }
.btn { display: inline-grid; place-items: center; align-self: flex-start; height: 32px; padding: 0 16px; margin-top: 12px; border-radius: 8px; background: var(--surface-3); border: 1px solid var(--outline); font: 500 13px/1 'Outfit', sans-serif; }
.btn.primary { border: 0; background: linear-gradient(90deg, var(--accent), var(--accent-2)); color: var(--on-accent); }
.btn.off { opacity: .45; }
.btn.wide { width: 240px; }
.btn.mid { width: 200px; }
.select { display: inline-flex; justify-content: space-between; align-items: center; width: 200px; height: 28px; padding: 0 8px 0 10px; border-radius: 8px; background: var(--surface-2); border: 1px solid var(--outline); font: 400 13px/1 'Outfit', sans-serif; flex: none; }
.select svg { color: var(--text-3); }
.head { display: flex; gap: 16px; align-items: flex-start; }
.head img { width: 64px; height: 64px; border-radius: 50%; flex: none; }
.head img.square { border-radius: 0; object-fit: contain; }
.head .texts { padding-top: 4px; display: flex; flex-direction: column; gap: 6px; }
.title { font: 700 12px/15px 'Orbitron', sans-serif; color: var(--accent-text); }
.mono { font: 400 11px/14px 'JetBrains Mono', monospace; color: var(--text-3); }
.url { height: 28px; margin-top: 4px; display: flex; align-items: center; padding: 0 10px; border-radius: 8px; background: var(--surface-2); border: 1px solid var(--outline); white-space: nowrap; overflow: hidden; }
.label { font: 400 11px/14px 'Outfit', sans-serif; color: var(--text-2); margin-top: 12px; }
.mon { position: absolute; left: 8px; right: 8px; top: 56px; bottom: 2px; font: 500 11px/14px 'Outfit', sans-serif; }
.mhead { position: relative; height: 34px; }
.mhead.tall { height: 46px; }
.mhead .mob { position: absolute; left: 0; top: 1px; display: flex; gap: 4px; align-items: baseline; font: 500 13px/16px 'Outfit', sans-serif; }
.mhead .mob small { font: 400 11px/14px 'Outfit', sans-serif; color: var(--text-3); }
.mhead .tankline { position: absolute; left: 0; top: 20px; display: flex; gap: 4px; align-items: center; color: var(--text-2); }
.mhead .margin { position: absolute; right: 0; top: 20px; font: 500 11px/14px 'JetBrains Mono', monospace; color: var(--text-2); }
.badge { display: inline-flex; align-items: center; gap: 3px; height: 14px; padding: 0 7px 0 5px; border-radius: 8px; color: var(--on-state); font: 600 9px/1 'Outfit', sans-serif; white-space: nowrap; }
.badge.large { position: absolute; right: 0; top: 0; height: 18px; }
.strip { position: relative; display: flex; align-items: center; gap: 4px; height: 18px; padding: 0 4px 0 8px; background: var(--surface-2); border-radius: 4px; overflow: hidden; }
.strip .stripe { position: absolute; left: 0; top: 0; bottom: 0; width: 3px; }
.strip .coachicon { display: grid; color: var(--accent-text); }
.strip .text { flex: 1; min-width: 0; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
.strip .pred { display: grid; color: var(--text-2); }
.strip .pill { height: 14px; padding: 0 5px; border-radius: 8px; background: var(--surface-3); color: var(--text-2); font: 600 9px/14px 'Outfit', sans-serif; }
.win.flash { border: 1px solid var(--state-danger); }
.mlisthead { height: 14px; display: flex; justify-content: space-between; align-items: center; font: 600 10px/1 'Outfit', sans-serif; color: var(--text-3); }
.mlisthead span { display: flex; gap: 3px; align-items: center; padding: 0 2px; }
.mrow { position: relative; display: flex; align-items: center; height: 20px; padding-left: 8px; }
.mrow.self { box-shadow: inset 0 0 0 1px var(--accent); border-radius: 4px; }
.mrow .stripe { position: absolute; left: 0; top: 0; bottom: 0; width: 3px; }
.mrow .mark { position: absolute; left: 4px; top: 5px; width: 2px; height: 10px; }
.mrow .cell { width: 12px; flex: none; display: grid; place-items: center start; color: var(--text-3); }
.mrow .name { flex: 1; min-width: 0; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
.mrow .barbox { display: flex; align-items: center; gap: 2px; flex: none; margin-left: 4px; }
.mrow .tr { position: relative; height: 10px; border-radius: 4px; background: var(--surface-3); }
.mrow .tr i { position: absolute; left: 0; top: 0; bottom: 0; border-radius: 4px; }
.mrow .tr u { position: absolute; top: 0; bottom: 0; width: 1px; background: var(--border-strong); }
.mrow .tr.unknown { background: var(--surface-3); border: 1px dashed var(--state-unknown); }
.mrow .pred { width: 10px; display: grid; place-items: center; color: var(--text-2); }
.mrow .num { width: 36px; text-align: right; font: 500 11px/14px 'JetBrains Mono', monospace; }
.mrow .trend { width: 28px; margin-left: 2px; display: grid; place-items: center; white-space: nowrap; letter-spacing: -.04em; font: 500 10px/14px 'JetBrains Mono', monospace; color: var(--text-2); }
.mrow .badgebox { margin-left: 2px; margin-right: 2px; flex: none; display: flex; justify-content: flex-end; }
.mmsg { position: absolute; left: 4px; right: 4px; top: 48px; bottom: 16px; display: flex; flex-direction: column; justify-content: center; align-items: center; gap: 4px; text-align: center; font: 500 13px/1.35 'Outfit', sans-serif; color: var(--text-2); }
.mmsg small { font: 400 11px/14px 'Outfit', sans-serif; color: var(--text-3); }
.mfoot { position: absolute; left: 0; right: 12px; bottom: 0; height: 16px; display: flex; gap: 6px; font: 400 10px/16px 'JetBrains Mono', monospace; color: var(--text-3); white-space: nowrap; }
.mfoot .mtext { flex: 1; min-width: 0; overflow: hidden; text-overflow: ellipsis; }
.mlast { flex: none; display: flex; align-items: center; justify-content: center; height: 14px; margin-top: 1px; min-width: 16px; padding: 0 4px; color: var(--accent-text); font: 600 10px/14px 'Outfit', sans-serif; }
.mfoot.warn { color: var(--warn); }
.mfoot .mwarn { display: grid; place-items: center; margin-right: -3px; }
.pull { display: flex; align-items: center; gap: 4px; height: 20px; padding: 0 4px; background: var(--surface-2); border-radius: 4px; color: var(--text-2); font: 400 11px/14px 'Outfit', sans-serif; white-space: nowrap; }
.pull .word { flex: 1; min-width: 0; margin-left: 2px; overflow: hidden; text-overflow: ellipsis; }
.frow { position: relative; display: flex; align-items: center; gap: 4px; height: 20px; padding-left: 6px; white-space: nowrap; }
.frow.self { box-shadow: inset 0 0 0 1px var(--accent); border-radius: 4px; }
.frow.unknown { border-top: 1px dashed var(--state-unknown); border-bottom: 1px dashed var(--state-unknown); }
.frow .stripe { position: absolute; left: 0; top: 0; bottom: 0; width: 3px; }
.frow .badgebox { display: flex; flex: none; }
.frow .fname { flex: 1.3; min-width: 0; overflow: hidden; text-overflow: ellipsis; }
.frow .fname small { font: 400 10px/14px 'Outfit', sans-serif; color: var(--text-3); }
.frow .fholder, .frow .fclose { flex: .8; min-width: 0; overflow: hidden; text-overflow: ellipsis; color: var(--text-2); }
.frow .fwhy { flex: 2; min-width: 0; overflow: hidden; text-overflow: ellipsis; color: var(--text-3); }
.frow .fpct { width: 36px; flex: none; text-align: right; font: 500 11px/14px 'JetBrains Mono', monospace; }
.frow .fpredict { width: 8px; flex: none; display: grid; color: var(--text-2); }
.frow .fpull { width: 34px; flex: none; text-align: right; font: 500 11px/14px 'JetBrains Mono', monospace; }
.frow.timed .fname { flex: 3; }
.frow.timed .fholder { flex: none; width: 0; }
.frow.timed .fclose { flex: none; width: 0; }
.frow .fmargin { width: 28px; flex: none; text-align: right; font: 500 11px/14px 'JetBrains Mono', monospace; color: var(--text-3); margin-right: 4px; }
.usage { display: flex; align-items: center; gap: 8px; height: 20px; font: 500 13px/16px 'Outfit', sans-serif; }
.cat { display: inline-block; height: 16px; padding: 0 6px; border-radius: 8px; color: var(--text-2); background: color-mix(in srgb, var(--text-2) 16%, transparent); font: 600 9px/16px 'Outfit', sans-serif; white-space: nowrap; }
.cat.estimated, .cat.warn { color: var(--warn); background: color-mix(in srgb, var(--warn) 16%, transparent); }
.cat.unknown { color: var(--text-3); background: color-mix(in srgb, var(--text-3) 16%, transparent); }
.cat.live { color: var(--accent-text); background: color-mix(in srgb, var(--accent-text) 16%, transparent); }
.rrow { position: relative; height: 44px; margin-bottom: 2px; padding: 5px 8px 0; }
.rrow.on { background: var(--secondary-container); box-shadow: inset 2px 0 0 var(--accent); }
.rrow.on .cat { color: var(--on-secondary-container); }
.rrow .line { display: flex; justify-content: space-between; align-items: center; gap: 8px; height: 18px; }
.rrow .line b { font-weight: 500; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
.rrow .line em { font: normal 400 13px/1 'JetBrains Mono', monospace; }
.rrow .line.low { color: var(--text-2); font-size: 11px; margin-top: 2px; }
.rrow .right { display: flex; gap: 4px; align-items: center; }
.metric { margin-top: 10px; }
.metric .head2 { display: flex; justify-content: space-between; align-items: center; height: 16px; font-weight: 500; }
.metric .val { color: var(--text-2); margin-top: 3px; white-space: pre-line; }
.metric .val.off { color: var(--text-3); }
.buttons { display: flex; gap: 8px; }
.empty2 { text-align: center; margin-top: 70px; }
.empty2 h2 { font: 600 14px/17px 'Outfit', sans-serif; }
.empty2 p { color: var(--text-2); margin-top: 8px; }
.win.replay { width: 820px; height: 520px; border-radius: 12px; background: var(--bg); }
.win.replay .bar .state { margin-top: 3px; }
.rbody { position: absolute; left: 12px; right: 12px; top: 60px; bottom: 12px; display: flex; flex-direction: column; gap: 8px; }
.tl { display: block; flex: none; }
.tl text { font: 400 11px 'JetBrains Mono', monospace; fill: var(--text-3); }
.tl text.lg { font: 400 11px 'Outfit', sans-serif; fill: var(--text-1); }
.tl text.gap { font: 400 11px 'Outfit', sans-serif; fill: var(--text-2); }
.onote { font: 400 11px/15px 'Outfit', sans-serif; color: var(--text-2); text-align: center; }
.controls { display: flex; align-items: center; gap: 4px; height: 28px; flex: none; }
.controls .ctl { width: 28px; height: 28px; display: flex; align-items: center; justify-content: center; border-radius: 8px; background: var(--surface-3); border: 1px solid var(--outline); flex: none; }
.controls .ctl > span + span { margin-left: -2px; }
.controls .seg { margin-left: 8px; align-self: center; }
.controls .seg span { padding: 0 10px; min-width: 40px; }
.controls .time { margin-left: 8px; color: var(--text-1); white-space: nowrap; }
.zoombtns { margin-left: auto; display: flex; gap: 6px; }
.zoombtns .btn { margin-top: 0; height: 28px; padding: 0 9px; white-space: nowrap; font-size: 11px; }
.panels { flex: 1; min-height: 0; display: flex; gap: 8px; }
.panel { flex: 1; min-width: 0; background: var(--surface-1); border: 1px solid var(--border-subtle); border-radius: 8px; padding: 4px; overflow: hidden; }
.panel.detail { padding: 8px 10px; }
.ph { display: flex; justify-content: space-between; align-items: center; height: 32px; padding: 0 4px; }
.ph h2 { font: 600 14px/17px 'Outfit', sans-serif; padding-left: 4px; }
.ph .seg { height: 28px; align-self: center; margin-left: auto; }
.ph .seg span { height: 20px; font-size: 11px; padding: 0 9px; }
.erow { display: flex; align-items: center; gap: 6px; height: 20px; padding: 0 4px 0 6px; font-size: 11px; }
.erow em { width: 40px; font: normal 400 11px/1 'JetBrains Mono', monospace; color: var(--text-3); flex: none; }
.erow > span:not(.cat):not([style]) { flex: 1; min-width: 0; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
.erow.focus { background: var(--secondary-container); box-shadow: inset 2px 0 0 var(--accent); }
.erow.focus em, .erow.focus .cat, .erow.focus > [style] { color: var(--on-secondary-container) !important; }
.dline { font-size: 11px; line-height: 14px; color: var(--text-2); margin-top: 3px; }
.dline.head { font-weight: 500; font-size: 13px; line-height: 16px; color: var(--text-1); margin-top: 6px; }
.dline.head:first-child { margin-top: 0; }
.dline.off { color: var(--text-3); }
.unit { margin-top: 5px; }
.unit .top { display: flex; align-items: center; gap: 6px; height: 15px; }
.unit .top i { width: 12px; height: 2px; flex: none; }
.unit .top b { flex: 1; font-weight: 500; font-size: 12px; }
.unit .reading { margin-left: 18px; font: 400 11px/14px 'JetBrains Mono', monospace; color: var(--text-1); }
.unit .reading.warn { color: var(--warn); }
.tip { position: absolute; width: 440px; padding: 18px; border: 1px solid var(--border); border-radius: 12px; background: var(--surface-3); color: var(--text-1); font: 400 18px/1.35 'Outfit', sans-serif; box-shadow: 0 20px 40px -16px rgba(0,0,0,.6); }
.tip b { display: block; font-weight: 500; margin-bottom: 9px; }
.tip div + div { margin-top: 6px; }
.tip .aside { color: var(--text-2); }
.tip .kind { display: grid; grid-template-columns: 21px 1fr; column-gap: 9px; }
.tip .kind i { display: grid; margin-top: 2px; }
"""


# ---- icons (original SVG, the shapes of the addon's icon sheet) -------------------------------------------------------

def _svg(paths, size):
    return (f'<svg width="{size}" height="{size}" viewBox="0 0 24 24" fill="none" stroke="currentColor" '
            f'stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round">{paths}</svg>')


def icon_cross(size=16):
    return _svg('<path d="M18 6 6 18M6 6l12 12"/>', size)


def icon_unlock(size=16):
    return _svg('<rect x="5" y="11" width="14" height="10" rx="2"/><path d="M8 11V7a4 4 0 0 1 7.5-2"/>', size)


def icon_minus(size=10):
    return _svg('<path d="M5 12h14"/>', size)


def icon_pull(size=14):
    return (f'<svg width="{size}" height="{size}" viewBox="0 0 24 24" fill="currentColor">'
            '<circle cx="5" cy="15" r="4"/><circle cx="12" cy="9" r="4.6"/><circle cx="19" cy="15" r="4"/></svg>')


def icon_gear(size=16):
    return _svg('<circle cx="12" cy="12" r="3.2"/><circle cx="12" cy="12" r="7"/>'
                '<path d="M12 2v3M12 19v3M2 12h3M19 12h3M4.9 4.9 7 7M17 17l2.1 2.1M19.1 4.9 17 7M7 17l-2.1 2.1"/>',
                size)


GRIP = ('<svg class="grip" viewBox="0 0 14 14" fill="none" stroke="currentColor" stroke-width="1.5" '
        'stroke-linecap="round" stroke-dasharray="2.5 3"><path d="M13 2 2 13M13 8 8 13"/></svg>')


# ---- pieces -----------------------------------------------------------------------------------------------------------

def logo(cls=""):
    return f'<img class="{cls}" src="{ASSETS}/logo-source.webp" alt="">'


def seg(options, on, extra=""):
    items = "".join(f'<span class="{"on" if i == on else ""}">{esc(o)}</span>' for i, o in enumerate(options))
    return f'<span class="seg" style="{extra}">{items}</span>'


def switch(on=True):
    return f'<span class="sw{" on" if on else ""}"></span>'


def row(label, control, stacked=False):
    """A line of a card; `stacked`: the control under its label, as in a narrow column (UI/Settings.lua)."""
    return f'<div class="row{" stack" if stacked else ""}"><b>{esc(label)}</b>{control}</div>'


def note(text, style=""):
    return f'<div class="note" style="{style}">{esc(text)}</div>'


def button(text, kind="", style=""):
    return f'<span class="btn {kind}" style="{style}">{esc(text)}</span>'


def slider(fraction, value):
    return (f'<span class="slider"><span class="track"><i style="width:{fraction * 100:.0f}%"></i>'
            f'<u style="left:{fraction * 100:.0f}%"></u></span><em>{esc(value)}</em></span>')


def select(value):
    return f'<span class="select">{esc(value)}{_svg(CHEVRON, 14)}</span>'


CHEVRON = '<path d="M6 9l6 6 6-6"/>'


def card(title, inner):
    heading = f"<h2>{esc(title)}</h2>" if title else ""
    return f'<div class="card">{heading}{inner}</div>'


# the pill of the module state (UI/Window.lua, Window.STATES): the icon, the word's key and the colour token
MODULE = {"off": ("MODULE_OFF", "text-3"), "idle": ("MODULE_IDLE", "text-3"), "live": ("MODULE_LIVE", "ok"),
          "state": ("MODULE_STATE", "warn"), "unavailable": ("MODULE_UNAVAILABLE", "err"),
          "demo": ("MODULE_DEMO", "warn")}
MODULE_ICONS = {
    "off": '<path d="M5 12h14"/>', "idle": '<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/>',
    "live": '<path d="M4 12l5 5L20 6"/>', "state": '<path d="M12 3 22 20H2z"/><path d="M12 10v4M12 17v.01"/>',
    "unavailable": '<path d="M18 6 6 18M6 6l12 12"/>',
    "demo": '<path d="M2 12h.01M8 12h.01"/><path d="M14 6l8 6-8 6z" fill="currentColor" stroke="none"/>',
}


def title_hidden(word, eye=False):
    """Does the compact bar give up its title at the default width (UI/Window.lua, LayoutTitle)? The title is about
    121 pt wide, the pill 24 pt and about 4.7 pt a letter."""
    return 121 + 8 + 24 + 4.7 * len(word) > 170 - (22 if eye else 0)


def window(theme, tab, body, x, y, scale=1.0, module="off", title_hidden=False, eye="", mobs=""):
    """The Monitor window (`tab` "monitor"), or the Reports window (`tab` "reports"); `x`, `y` its top-left corner on the
    stage."""
    if tab == "reports":
        return reports_window(theme, body, x, y, scale)
    compact = tab == "monitor"
    layout = "compact" if compact else "wide"
    key, token = MODULE[module]
    tone = (f' style="color:var(--{token});background:color-mix(in srgb,var(--{token}) 16%,transparent)"'
            if compact and module != "off" else (f' style="color:var(--{token})"' if module != "off" else ""))
    state = f'<span class="state"{tone}>{_svg(MODULE_ICONS[module], 10)}{esc(T(key))}</span>'
    # `eye`: the svg of the eye button (M9.3), left of the lock while a part is out
    button = f'<span style="color:var(--text-2)">{eye}</span>' if eye else ""
    # `mobs`: the svg of the *Mobs* button (M11.1b), between the eye and the gear, lit with the mob window shown; without
    # one the compact bar has the button unlit while the monitor works
    if mobs:
        button += f'<span style="color:var(--accent-text)">{mobs}</span>'
    elif compact and module != "off":
        button += f'<span style="color:var(--text-2)">{icon_pull(14)}</span>'
    size = 12 if compact else 16
    icons = (f'<span class="icons">{button}<span>{icon_gear(size)}</span><span>{icon_unlock(size)}</span>'
             f'<span>{icon_cross(size)}</span></span>')
    if compact:
        name = "" if title_hidden else f'<span class="name">{esc(T("WINDOW_TITLE_COMPACT"))}</span>'
        title = f'{name}{state}'
    else:
        title = f'<span><span class="name">{esc(T("WINDOW_TITLE"))}</span>{state}</span>'
    tabs = "".join(f'<span class="{"on" if t == tab else ""}">{esc(T("TAB_" + t.upper()))}</span>'
                   for t in ("monitor", "reports"))
    return (f'<div class="win {layout} {theme}" style="left:{x}px;top:{y}px;transform:scale({scale});transform-origin:0 0">'
            f'<div class="bar">{logo()}{title}{icons}</div><div class="tabs">{tabs}</div>{body}{GRIP}</div>')


def reports_window(theme, body, x, y, scale=1.0):
    """The Reports window (UI/ReportsWindow.lua, M18.11): the wide title bar with the gear, the lock and the close button,
    and the view; no tabs."""
    icons = f'<span class="icons"><span>{icon_gear(16)}</span><span>{icon_unlock(16)}</span><span>{icon_cross(16)}</span></span>'
    title = (f'<span><span class="name">{esc(T("WINDOW_TITLE"))}</span>'
             f'<span class="sub">{esc(T("TAB_REPORTS"))}</span></span>')
    return (f'<div class="win wide settings reports {theme}" style="left:{x}px;top:{y}px;transform:scale({scale});'
            f'transform-origin:0 0"><div class="bar">{logo()}{title}{icons}</div>{body}{GRIP}</div>')


def settings_window(theme, body, x, y, width=560, height=520, scale=1.0):
    """The Settings window (UI/SettingsWindow.lua, M11.1c): the wide title bar with the lock and the close button, and
    the page."""
    icons = f'<span class="icons"><span>{icon_unlock(16)}</span><span>{icon_cross(16)}</span></span>'
    title = (f'<span><span class="name">{esc(T("WINDOW_TITLE"))}</span>'
             f'<span class="sub">{esc(T("TAB_SETTINGS"))}</span></span>')
    return (f'<div class="win wide settings {theme}" style="left:{x}px;top:{y}px;width:{width}px;height:{height}px;'
            f'transform:scale({scale});transform-origin:0 0"><div class="bar">{logo()}{title}{icons}</div>{body}{GRIP}</div>')

