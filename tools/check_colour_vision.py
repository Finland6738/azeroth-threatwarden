"""Colour-vision check of the colours that carry a meaning (docs/specs/ui-style.md 4.4). No network, standard library only.

The setting *Colours* (Settings, Appearance) has three palettes: `standard`, `redgreen` (deuteranopia, protanopia) and
`blueyellow` (tritanopia). This tool reads every group of them from AzerothThreatwarden/UI/Theme.lua, simulates the
deficiency with the matrices of Machado, Oliveira and Fernandes (2009, severity 1, in linear RGB) and checks that the
colours of a group stay apart: the smallest CIEDE2000 difference between two of them, with normal vision and with each
deficiency the palette is for, reaches the group's minimum (MIN_DE). The colour of what is on (`control-active`) is held
far from the state SAFE and from `ok` in the same way.

The WCAG contrast of the same colours is the one of Tests/test_theme.lua.

  python -I -X utf8 tools/check_colour_vision.py        prints every group's smallest difference; exit 1 on a problem

Also called by tools/check_docs.py. Adapted from Azeroth Accord (tools/check_colour_vision.py, be42a07a), same owner,
GPL-3.0 (ADR 0012). Changes: the groups and the minimums of this addon, and the last row of the tritanopia matrix, which
there has -0.691367 and 1.687316 in place of 0.691367 and 0.303900.
"""
import math
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
THEME = os.path.join(ROOT, "AzerothThreatwarden", "UI", "Theme.lua")

# Machado, Oliveira, Fernandes 2009, severity 1.0, applied to linear RGB. Each row adds up to 1: a grey stays grey.
MACHADO = {
    "protan": ((0.152286, 1.052583, -0.204868), (0.114503, 0.786281, 0.099216), (-0.003882, -0.048116, 1.051998)),
    "deutan": ((0.367322, 0.860646, -0.227968), (0.280085, 0.672501, 0.047413), (-0.011820, 0.042940, 0.968881)),
    "tritan": ((1.255528, -0.076749, -0.178779), (-0.078411, 0.930809, 0.147602), (0.004733, 0.691367, 0.303900)),
}
PALETTES = ("standard", "redgreen", "blueyellow")
PALETTE_SIMS = {"standard": (), "redgreen": ("protan", "deutan"), "blueyellow": ("tritan",)}
THEMES = ("nebula", "aurora", "warden")

# The smallest CIEDE2000 difference a group must keep. 10 reads as clearly different and is the rule. A group has 7 only
# where the colour always has an icon or a word beside it, for the reason written here.
MIN_DE = {
    # `ok`, `warn`, `err`: they colour sentences, and free to take any lightness they can be far apart
    "outcomes": 10.0,
    # SAFE, WARNING, DANGER: the same fill on dark and on light themes holds them to one lightness (ui-style 4.2, ST-04),
    # so a deficiency leaves them one axis only; always with their icon and their word (ST-02)
    "states": 7.0,
    # the health of a plate by reaction: the tapped and the unknown are both greys, and the unknown is dashed too
    "plates": 7.0,
    # the four looks of a cast bar (M18.9): always with their symbol; and its yellow against the health of a neutral mob
    "casts": 7.0,
    "cast/neutral": 7.0,
    # Vigilwarden's estimates: always their sign and their word (SPEC-11 6.5)
    "near": 7.0,
    # the difficulty of a name: 4.5:1 on a light surface holds five texts to a narrow band of lightness; the level is
    # always written beside the name
    "difficulty": 7.0,
    # twelve call icons: no twelve colours stay apart for a dichromat, so the minimum is for normal vision only; each has
    # a shape of its own, and its name in "words only" (SPEC-10 16.9)
    "calls": 10.0,
    # `control-active` against SAFE and against `ok`
    "active": 10.0,
}
NORMAL_ONLY = {"calls"}
# Named exceptions, with the value they must keep: the player chooses the teal, its default is the accent, and a switch
# says its state with the place of its thumb, a segment with its fill. The owner chose Aurora's teal on the mockups of
# 2026-12-14, knowing it is near that theme's `ok` (ADR 0032). It is checked against SAFE like the others.
ACTIVE_OK_EXCEPTIONS = {("aurora", "standard"): 9.0, ("aurora", "blueyellow"): 2.5}


def hex2rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))


def lin(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def gam(c):
    c = max(0.0, min(1.0, c))
    return c * 12.92 if c <= 0.0031308 else 1.055 * c ** (1 / 2.4) - 0.055


def simulate(c, kind):
    if kind is None:
        return c
    m, v = MACHADO[kind], [lin(x) for x in c]
    return tuple(gam(sum(m[i][j] * v[j] for j in range(3))) for i in range(3))


def lab(c):
    r, g, b = (lin(v) for v in c)
    x = (0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.95047
    y = 0.2126 * r + 0.7152 * g + 0.0722 * b
    z = (0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.08883

    def f(t):
        return t ** (1 / 3) if t > 216 / 24389 else (24389 / 27 * t + 16) / 116
    fx, fy, fz = f(x), f(y), f(z)
    return 116 * fy - 16, 500 * (fx - fy), 200 * (fy - fz)


def de2000(c1, c2):
    """CIEDE2000 (Sharma, Wu, Dalal 2005) between two sRGB colours."""
    L1, a1, b1 = lab(c1)
    L2, a2, b2 = lab(c2)
    cb = (math.hypot(a1, b1) + math.hypot(a2, b2)) / 2
    g = 0.5 * (1 - math.sqrt(cb ** 7 / (cb ** 7 + 25 ** 7)))
    a1p, a2p = (1 + g) * a1, (1 + g) * a2
    c1p, c2p = math.hypot(a1p, b1), math.hypot(a2p, b2)
    h1p = math.degrees(math.atan2(b1, a1p)) % 360
    h2p = math.degrees(math.atan2(b2, a2p)) % 360
    dlp, dcp = L2 - L1, c2p - c1p
    if c1p * c2p == 0:
        dhp = 0.0
    elif abs(h2p - h1p) <= 180:
        dhp = h2p - h1p
    elif h2p - h1p > 180:
        dhp = h2p - h1p - 360
    else:
        dhp = h2p - h1p + 360
    dHp = 2 * math.sqrt(c1p * c2p) * math.sin(math.radians(dhp / 2))
    lbp, cbp = (L1 + L2) / 2, (c1p + c2p) / 2
    if c1p * c2p == 0:
        hbp = h1p + h2p
    elif abs(h1p - h2p) <= 180:
        hbp = (h1p + h2p) / 2
    elif h1p + h2p < 360:
        hbp = (h1p + h2p + 360) / 2
    else:
        hbp = (h1p + h2p - 360) / 2
    t = (1 - 0.17 * math.cos(math.radians(hbp - 30)) + 0.24 * math.cos(math.radians(2 * hbp))
         + 0.32 * math.cos(math.radians(3 * hbp + 6)) - 0.20 * math.cos(math.radians(4 * hbp - 63)))
    dth = 30 * math.exp(-(((hbp - 275) / 25) ** 2))
    rc = 2 * math.sqrt(cbp ** 7 / (cbp ** 7 + 25 ** 7))
    sl = 1 + 0.015 * (lbp - 50) ** 2 / math.sqrt(20 + (lbp - 50) ** 2)
    sc = 1 + 0.045 * cbp
    sh = 1 + 0.015 * cbp * t
    rt = -math.sin(math.radians(2 * dth)) * rc
    return math.sqrt((dlp / sl) ** 2 + (dcp / sc) ** 2 + (dHp / sh) ** 2 + rt * (dcp / sc) * (dHp / sh))


def seen_apart(a, b, palette):
    """The smallest difference between two colours, with normal vision and with each deficiency of `palette`."""
    return min(de2000(simulate(a, kind), simulate(b, kind)) for kind in (None,) + PALETTE_SIMS[palette])


def min_de(colours, sims):
    """(difference, name, name): the two nearest of {name: colour}, with normal vision and each deficiency of `sims`."""
    worst, names = (math.inf, "", ""), sorted(colours)
    for kind in (None,) + tuple(sims):
        seen = {n: simulate(colours[n], kind) for n in names}
        for i, a in enumerate(names):
            for b in names[i + 1:]:
                worst = min(worst, (de2000(seen[a], seen[b]), a, b))
    return worst


TOKEN = re.compile(r'(?:\["([\w-]+)"\]|\b(\w+))\s*=\s*hex\("(#[0-9A-Fa-f]{6})"\)')


def _tokens(text):
    return {quoted or bare: hex2rgb(colour) for quoted, bare, colour in TOKEN.findall(text)}


def _table(source, name):
    """The body of the top-level table `name` of Theme.lua."""
    m = re.search(r"^(?:local )?%s = \{(.*?)^\}" % re.escape(name), source, re.M | re.S)
    if not m:
        raise ValueError(f"{name} not found in Theme.lua")
    return m.group(1)


def _entry(body, key):
    """The text of the entry `key` of a table's body, up to the next entry at the same depth."""
    m = re.search(r"^\t%s = (.*?)(?=^\t\w+ = |\Z)" % key, body, re.M | re.S)
    if not m:
        raise ValueError(f"{key} not found in Theme.lua")
    return m.group(1)


def read_theme(source):
    """{palette: {"states", "plates", "casts", "cast/neutral", "calls": {token: colour}, theme: {"outcomes", "near", "difficulty", "active"}}}."""
    themes = {t: _tokens(_entry(_table(source, "Theme.themes"), t)) for t in THEMES}
    dark = {t: "dark = true" in _entry(_table(source, "Theme.themes"), t) for t in THEMES}
    near_tokens = re.findall(r'"([\w-]+)"', re.search(r"^Theme\.NEAR_TOKENS = \{(.*?)\}", source, re.M | re.S).group(1))
    plate_shared, call_shared = _tokens(_table(source, "PLATE_SHARED")), _tokens(_table(source, "CALL_SHARED"))
    out = {}
    for palette in PALETTES:
        states = _tokens(_entry(_table(source, "Theme.STATE_PALETTES"), palette))
        plates = {**plate_shared, **_tokens(_entry(_table(source, "Theme.PLATE_PALETTES"), palette))}
        calls = {**call_shared, **_tokens(_entry(_table(source, "Theme.CALL_PALETTES"), palette))}
        # the cast bar is another bar; its locked colour is the grey of the tapped on purpose, with a padlock
        casts = {n: plates[n] for n in ("plate-cast", "plate-cast-cooling", "plate-cast-locked", "plate-cast-unknown")}
        pair = {n: plates[n] for n in ("plate-cast-cooling", "plate-neutral")}
        plates = {n: c for n, c in plates.items() if n in ("plate-hostile", "plate-neutral", "plate-tapped", "plate-unknown")}
        block = {"states": {n: states["state-" + n] for n in ("safe", "ward", "warning", "danger")}, "plates": plates,
                 "casts": casts, "cast/neutral": pair, "calls": calls}
        near = _entry(_table(source, "Theme.NEAR_PALETTES"), palette)
        for theme in THEMES:
            values = re.search(r"%s = near\(\{(.*?)\}\)" % ("dark" if dark[theme] else "light"), near, re.S).group(1)
            named = dict(zip(near_tokens, (hex2rgb(c) for c in re.findall(r"#[0-9A-Fa-f]{6}", values))))
            if palette == "standard":
                outcomes = {n: themes[theme][n] for n in ("ok", "warn", "err")}
            else:
                line = _entry(_table(source, "Theme.OUTCOME_PALETTES"), palette)
                values = re.search(r"%s = outcomes\((.*?)\)" % theme, line).group(1)
                outcomes = dict(zip(("ok", "warn", "err"), (hex2rgb(c) for c in re.findall(r"#[0-9A-Fa-f]{6}", values))))
            block[theme] = {"outcomes": outcomes,
                            "near": {n: c for n, c in named.items() if n.startswith("near-")},
                            "difficulty": {n: c for n, c in named.items() if n.startswith("diff-")},
                            "active": themes[theme]["control-active"]}
        out[palette] = block
    return out


def results(colours):
    """[(palette, theme or "", group, difference, the two names, minimum)] of every group."""
    rows = []
    for palette in PALETTES:
        block, sims = colours[palette], PALETTE_SIMS[palette]
        for group in ("states", "plates", "casts", "cast/neutral", "calls"):
            de, a, b = min_de(block[group], () if group in NORMAL_ONLY else sims)
            rows.append((palette, "", group, de, f"{a} / {b}", MIN_DE[group]))
        for theme in THEMES:
            own = block[theme]
            for group in ("outcomes", "near", "difficulty"):
                de, a, b = min_de(own[group], sims)
                rows.append((palette, theme, group, de, f"{a} / {b}", MIN_DE[group]))
            rows.append((palette, theme, "active", seen_apart(own["active"], block["states"]["safe"], palette),
                         "control-active / state-safe", MIN_DE["active"]))
            rows.append((palette, theme, "active", seen_apart(own["active"], own["outcomes"]["ok"], palette),
                         "control-active / ok", ACTIVE_OK_EXCEPTIONS.get((theme, palette), MIN_DE["active"])))
    return rows


def self_test(problems):
    """The formula and the simulation against what is known of them."""
    white, black, red, green = (1, 1, 1), (0, 0, 0), (1, 0, 0), (0, 0.5, 0)
    if abs(de2000(white, black) - 100) > 0.05:
        problems.append("colour vision: white and black are not 100 apart")
    for kind, matrix in MACHADO.items():
        if any(abs(sum(row) - 1) > 0.001 for row in matrix):
            problems.append(f"colour vision: the rows of the {kind} matrix do not add up to 1")
    seen = {k: de2000(simulate(red, k), simulate(green, k)) for k in (None, "deutan", "tritan")}
    if not seen[None] > 40 or not seen["deutan"] < seen["tritan"]:
        problems.append("colour vision: red and green are not nearer for a deuteranope than for a tritanope")
    # a tritanope takes blue for green; the wrong last row of the matrix (see the top) kept them apart
    blue, teal = (0.2, 0.4, 0.8), (0.0, 0.55, 0.5)
    if not de2000(simulate(blue, "tritan"), simulate(teal, "tritan")) < de2000(blue, teal):
        problems.append("colour vision: blue and teal are not nearer for a tritanope")


def check(problems):
    """Adds a line to `problems` for every group that is not far enough apart (tools/check_docs.py)."""
    try:
        with open(THEME, encoding="utf-8") as f:
            rows = results(read_theme(f.read()))
    except (OSError, ValueError, KeyError, AttributeError) as e:
        problems.append(f"colour vision: {e!r}")
        return
    for palette, theme, group, de, names, minimum in rows:
        if de < minimum:
            problems.append(f"colour vision: {palette} {theme or 'every theme'} {group}: {names} only {de:.1f} apart"
                            f" (minimum {minimum})")
    self_test(problems)


def main():
    with open(THEME, encoding="utf-8") as f:
        rows = results(read_theme(f.read()))
    for palette, theme, group, de, names, minimum in rows:
        print(f"{palette:10} {theme or '-':6} {group:10} {de:5.1f} (min {minimum:4.1f})  {names}")
    problems = []
    check(problems)
    for p in problems:
        print(p)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
