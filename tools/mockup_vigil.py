"""The scenes of Vigilwarden's proximity (tools/mockup_scenes.py adds them): the panel of the mobs near their estimated
aggro radius and the mark on a nameplate, planned in M21.1 (docs/specs/SPEC-11-vigilwarden.md §6-§10, SPEC-10 §17); the
arc of an enemy behind the camera and the bands on the group frames, planned in M22.1 (§11, §12).

The panel (M21.5), the plate mark (M21.6, with the panel's shapes and colours), the rest guard and the line of a ghost
(M21.7), the click on a row (M21.8), the arc behind the camera (M22.3) and the labels of the group frames (M22.4) are
built: their words come from Locales/, their colours from UI/Theme.lua, their shapes from the sheets of Media/
(tools/make_media.py) and the label's sizes from the module's UI/GroupRange.lua, so the scenes never disagree with the
addon. Invented mobs and numbers, original shapes (ADR 0013).
"""
import re

import mockup_lib as lib
from mockup_lib import T, esc

def near_colours():
    """{token: (dark, light)} of Theme.NEAR_PALETTES.standard of UI/Theme.lua, in the order of Theme.NEAR_TOKENS."""
    source = lib._read("UI", "Theme.lua")
    tokens = re.findall(r'"([\w-]+)"', re.search(r"^Theme\.NEAR_TOKENS = \{(.*?)\}", source, re.M | re.S).group(1))
    block = source.split("Theme.NEAR_PALETTES = {", 1)[1].split("standard = {", 1)[1].split("redgreen = {", 1)[0]
    rows = {kind: re.findall(r'"(#[0-9A-Fa-f]{6})"', values)
            for kind, values in re.findall(r"(dark|light) = near\(\{(.*?)\}\)", block, re.S)}
    return {token: (rows["dark"][i], rows["light"][i]) for i, token in enumerate(tokens)}


WIDTH, HEADER, ROW, GAP, PAD = 300, 22, 32, 2, 8       # SPEC-11 §6.5, points


def colour(token, theme):
    near = near_colours()
    if token in near:
        return near[token][1 if theme == "aurora" else 0]
    return f"var(--{token})"


def near_icon(name, size, ink, extra=""):
    """A state shape: the very pixels of the icon sheet, tinted."""
    cell = lib.sheet_cell("icons.tga", 16, lib.sheet_names("icons").index(name))
    mask = f"url({cell}) center/contain no-repeat"
    return (f'<div style="width:{size}px;height:{size}px;flex:none;background:{ink};-webkit-mask:{mask};mask:{mask};'
            f'{extra}"></div>')


STATES = {"far": ("near-far", "VIGIL_STATE_FAR", "text-2"), "careful": ("near-careful", "VIGIL_STATE_CAREFUL", "near-careful"),
          "may": ("near-may", "VIGIL_STATE_MAY", "near-may"), "unknown": ("near-unknown", None, "text-3")}


def yards(text):
    return f'{text} {T("UNIT_DISTANCE")}'


def line(text, style):
    return f'<div style="font:400 11px/15px Outfit,sans-serif;{style}">{text}</div>'


def row(theme, name, level, difficulty, state, band, radius, hover=False):
    icon, word, token = STATES[state]
    ink = colour(token, theme)
    word = T(word) if word else T("REPORT_UNKNOWN")
    second = (f'<span style="color:var(--text-1)">{esc(yards(band))}</span>' if band
              else f'<span style="color:var(--text-3)">{esc(T("VIGIL_BAND_UNKNOWN"))}</span>')
    second += f'<span style="color:var(--text-3)"> · {esc(T("VIGIL_ROW_RADIUS", yards(radius)))}</span>'
    return (f'<div style="position:relative;height:{ROW}px;margin-top:{GAP}px;border-radius:4px;'
            f'background:var(--surface-{2 if hover else 1})">'
            f'<div style="position:absolute;left:8px;top:4px">{near_icon(icon, 12, ink)}</div>'
            f'<div style="position:absolute;left:26px;right:8px;top:2px;display:flex;align-items:baseline;'
            f'font:500 11px/16px Outfit,sans-serif;white-space:nowrap">'
            f'<span style="overflow:hidden;text-overflow:ellipsis;color:{colour(difficulty, theme)}">{esc(name)}</span>'
            f'<span style="margin-left:4px;color:var(--text-2);font-weight:400">{esc(level)}</span>'
            f'<span style="margin-left:auto;padding-left:8px;color:{ink}">{esc(word)}</span></div>'
            f'<div style="position:absolute;left:26px;right:8px;top:16px">{line(second, "white-space:nowrap")}</div></div>')


def panel(theme, x, y, scale, body, guard=False):
    right = (f'<span style="color:var(--accent-text);margin-right:8px">{esc(T("VIGIL_GUARD"))}</span>') if guard else ""
    return (f'<div style="position:absolute;left:{x}px;top:{y}px;width:{WIDTH}px;transform:scale({scale});'
            f'transform-origin:0 0;box-sizing:border-box;padding:0 {PAD}px {PAD}px;background:var(--bg);'
            f'border:1px solid var(--border);border-radius:8px;box-shadow:0 8px 28px rgba(0,0,0,.35)">'
            f'<div style="height:{HEADER}px;display:flex;align-items:center;font:500 11px/1 Outfit,sans-serif;'
            f'color:var(--text-2)">{esc(T("VIGIL_PANEL_TITLE"))}<span style="margin-left:auto;font-weight:400">{right}'
            f'<span style="color:var(--text-3)">{esc(T("CAT_ESTIMATED"))}</span></span></div>{body}</div>')


def vigil_panel(theme):
    """Left: the panel with its five rows and the mobs left out. Right: the tooltip of the row under the pointer, the rest
    guard, the line of a ghost with the stealth note under an empty panel."""
    rows = "".join([
        row(theme, "Ashfang Raider", "22", "diff-yellow", "may", "11–20", "20", hover=True),
        row(theme, "Gloomtide Warden", "23+", "diff-yellow", "may", "21–25", "21"),
        row(theme, "Ridgeback Prowler", "25", "diff-orange", "careful", "26–30", "23"),
        row(theme, "Dustplain Strider", "17", "diff-green", "far", "21–25", "15"),
        row(theme, "Murkfen Lurker", "??", "diff-purple", "unknown", None, "45"),
    ])
    more = line(esc(T("VIGIL_MORE", 2)), "color:var(--text-3);margin-top:3px")
    note = lambda text, ink="var(--text-2)": line(esc(text), f"color:{ink};margin-top:2px")
    ghost = (f'<div style="display:flex;gap:6px;align-items:center;margin-top:2px">'
             f'{near_icon("near-may", 12, colour("near-ghost", theme))}'
             f'{line(esc(T("VIGIL_GHOST_MAY")), "font-weight:500;color:" + colour("near-ghost", theme))}</div>')
    import mockup_scenes as scenes
    lines = ["Ashfang Raider, 22", T("VIGIL_TIP_BAND", yards("11–20")), scenes.tip_note(T("VIGIL_TIP_SOURCE", 4, 1, 2, 1)),
             T("VIGIL_TIP_RADIUS", yards("20")), scenes.tip_note(T("VIGIL_TIP_FORMULA", 22, 22, "0")), T("VIGIL_TIP_INSIDE"),
             scenes.tip_note(T("VIGIL_TIP_LIMIT")), scenes.tip_note(T("VIGIL_TIP_CLICK"))]
    tip = f'<div class="tip" style="left:700px;top:24px;width:460px">{scenes.tip_lines(lines)}</div>'
    return (panel(theme, 50, 110, 2.0, rows + more) + tip
            + panel(theme, 700, 404, 1.3, row(theme, "Ridgeback Prowler", "20", "diff-yellow", "may", "21–25", "18"), guard=True)
            + panel(theme, 700, 498, 1.3, ghost)
            + panel(theme, 700, 594, 1.3, note(T("VIGIL_EMPTY")) + note(T("VIGIL_STEALTH"))))


def plate_mark(theme, x, y, z, state, words=False):
    """The mark in its slot (SPEC-10 §17, UI/NearMark.lua): a disc of 16 with its centre at x 132, y 5 from the top left
    corner of the health bar and the shape, 12 x 12, in it; *Words only*, the state's word from x 126."""
    icon, word, token = STATES[state]
    ink = near_colours()[token][0]              # a plate stands on the game world: the dark values in every theme
    if words:
        return (f'<div style="position:absolute;left:{x + 126 * z}px;top:{y - 1 * z}px;color:{ink};white-space:nowrap;'
                f'font:500 {9 * z}px/{12 * z}px Outfit,sans-serif;text-shadow:0 0 {2 * z}px #0A0F14,0 0 {2 * z}px #0A0F14,'
                f'0 0 {2 * z}px #0A0F14">{esc(T(word))}</div>')
    return (f'<div style="position:absolute;left:{x + 124 * z}px;top:{y - 3 * z}px;width:{16 * z}px;height:{16 * z}px;'
            f'border-radius:50%;background:rgba(10,15,20,.92);display:grid;place-items:center">'
            f'{near_icon(icon, round(12 * z), ink)}</div>')


def vigil_mark(theme):
    """Left, three plates out of combat: only the worst has the mark; right, the two states, *Words only* and, large, the
    slot among the places of the threat parts, which are there only in combat."""
    import mockup_scenes as scenes
    z = 2.0
    left = [("Ashfang Raider", "22", None), ("Ridgeback Prowler", "25", None), ("Dustplain Strider", "17", None)]
    out = []
    for i, (name, level, icon) in enumerate(left):
        out.append(scenes.plate(90, 130 + i * 200, z, name, level, "hostile", icon=icon, health=1.0))
    out.append(plate_mark(theme, 90, 130, z, "may"))
    out += [scenes.plate(500, 130, z, "Gloomtide Warden", "23", "hostile", icon="star", health=1.0),
            plate_mark(theme, 500, 130, z, "careful"),
            scenes.plate(500, 330, z, "Ashfang Raider", "22", "hostile", health=1.0),
            plate_mark(theme, 500, 330, z, "may", words=True),
            scenes.plate(620, 570, 2.4, "Gloomtide Warden", "23", "hostile", icon="star", target=True, slots=True, health=1.0),
            plate_mark(theme, 620, 570, 2.4, "may")]
    return "".join(out)


def halo(z, ink):
    """The four copies in `bg` one point around the text, as on the nameplates."""
    return "text-shadow:" + ",".join(f"{x * z}px {y * z}px 0 {ink}" for x, y in ((-1, 0), (1, 0), (0, -1), (0, 1)))


def behind_arc(state, z, ink):
    """The very pixels of the addon's sheet (Media/direction.tga), 128 x 40 texels shown 160 x 40 points, tinted."""
    cell = lib.sheet_cell("direction.tga", 128, lib.sheet_names("behind").index(state), tall=40)
    mask = f"url({cell}) 0 0/100% 100% no-repeat"
    return (f'<div style="width:{160 * z}px;height:{40 * z}px;flex:none;background:{ink};-webkit-mask:{mask};'
            f'mask:{mask}"></div>')


def behind_hint(cx, y, z, state, words=False):
    """The hint of UI/BehindHint.lua of Vigilwarden at its sizes times `z`: the arc of 160 x 40 centred on `cx`, its top
    at `y`, and its two lines, 2 under it. It stands on the game world: the dark values in every theme."""
    _, word, token = STATES[state]
    ink = near_colours()[token][0]
    dark = lib.themes()["nebula"]
    arc = "" if words else behind_arc(state, z, ink)
    shadow = halo(z, dark["bg"])
    return (f'<div style="position:absolute;left:{cx - 160 * z}px;top:{y}px;width:{320 * z}px;'
            f'display:flex;flex-direction:column;align-items:center;text-align:center;white-space:nowrap">{arc}'
            f'<div style="margin-top:{0 if words else 2 * z}px;font:500 {11 * z}px/{16 * z}px Outfit,sans-serif;'
            f'color:{dark["text-1"]};{shadow}">{esc(T("VIGIL_BEHIND"))}</div>'
            f'<div style="font:400 {11 * z}px/{14 * z}px Outfit,sans-serif;color:{ink};{shadow}">'
            f'{esc(T("VIGIL_BEHIND_STATE", T(word)))}</div></div>')


def vigil_behind(theme):
    """Left, an invented view: two camps ahead, the player in the middle and the arc below. Right, the two shapes and *Words
    only*. The game world is a plain dark field in every theme (no game art)."""
    import mockup_scenes as scenes
    z = 1.5
    box = "position:absolute;background:linear-gradient(#1B2530,#10161D);border:1px solid var(--border);border-radius:12px;"
    out = [f'<div style="{box}left:40px;top:40px;width:700px;height:640px"></div>']
    out += [scenes.plate(120, 130, z, "Ashfang Raider", "22", "hostile", health=1.0),
            scenes.plate(470, 170, z, "Ridgeback Prowler", "25", "hostile", health=1.0)]
    out.append('<div style="position:absolute;left:374px;top:300px;width:32px;height:32px;border-radius:50%;'
               'background:#8FA3B5"></div><div style="position:absolute;left:362px;top:336px;width:56px;height:76px;'
               'border-radius:20px 20px 8px 8px;background:#8FA3B5"></div>')
    out.append(behind_hint(390, 470, 1.6, "may"))
    out.append(f'<div style="{box}left:780px;top:40px;width:380px;height:640px"></div>')
    out += [behind_hint(970, 80, 1.6, "careful"), behind_hint(970, 300, 1.6, "may"),
            behind_hint(970, 550, 1.6, "may", words=True)]
    return "".join(out)


def label_sizes():
    """The sizes and the alpha of UI/GroupRange.lua of the module: {name: number}."""
    source = lib._read("..", "AzerothThreatwarden_Vigilwarden", "UI", "GroupRange.lua")
    heights = re.search(r"^Labels\.HEIGHT, Labels\.PAD, Labels\.INSET = (\d+), (\d+), (\d+)", source, re.M).groups()
    sizes = dict(zip(("height", "pad", "inset"), map(int, heights)))
    sizes["alpha"] = float(re.search(r"^Labels\.ALPHA = ([\d.]+)", source, re.M).group(1))
    for key, name in (("bar_pad", "BAR_PAD"), ("strip", "STRIP"), ("drop", "CORNER_DROP")):
        sizes[key] = int(re.search(rf"^Labels\.{name} = (\d+)", source, re.M).group(1))
    return sizes


def band_text(band):
    """The words of RangeBands.Text for a band (lo, hi): lo == 0 is below, hi None is above."""
    lo, hi = band
    unit = T("UNIT_DISTANCE")
    if hi is None:
        return T("RANGE_ABOVE", lo, unit)
    if lo == 0:
        return T("RANGE_BELOW", hi, unit)
    return T("RANGE_BETWEEN", lo + 1 if lo + 1 < hi else lo, hi, unit)


def group_frame(x, y, w, h, name, health, band, z=2.0, place="bar"):
    """A plain stand-in for a group frame of the game (a shape of ours, no game art, with a power bar along its bottom) with
    the label of SPEC-11 §12.4 in `place`: over the power bar (text alone, white, black outline), below the frame or inside
    its top right corner (the dark label)."""
    s = label_sizes()
    text = band_text(band) if band else T("VIGIL_GROUP_UNKNOWN")
    ink = "var(--text-1)" if band else "var(--text-3)"
    frame = (f'<div style="position:absolute;inset:2px auto {s["strip"] * z + 2:.0f}px 2px;'
             f'width:{(w * z - 6) * health:.0f}px;background:#4B6B58"></div>'
             f'<div style="position:absolute;left:{5 * z}px;top:{3 * z}px;right:{4 * z}px;color:#F2F5F7;overflow:hidden;'
             f'text-overflow:ellipsis;white-space:nowrap;font:500 {10 * z}px/{13 * z}px Outfit,sans-serif">{esc(name)}</div>'
             f'<div style="position:absolute;left:{z}px;right:{z}px;bottom:{z}px;height:{s["strip"] * z}px;background:#3A5578"></div>')
    box = (f'height:{s["height"] * z}px;padding:0 {s["pad"] * z}px;box-sizing:border-box;border-radius:{4 * z}px;'
           f'background:color-mix(in srgb,var(--bg) {round(s["alpha"] * 100)}%,transparent);'
           f'color:{ink};white-space:nowrap;font:400 {11 * z}px/{s["height"] * z}px Outfit,sans-serif')
    outline = ",".join(f"{dx * z * .5:.1f}px {dy * z * .5:.1f}px 0 #000" for dx, dy in
                       ((-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (1, 1), (1, -1), (-1, 1)))
    if place == "bar":
        label = (f'<div style="position:absolute;right:{s["bar_pad"] * z}px;bottom:{z}px;height:{s["strip"] * z}px;'
                 f'color:#fff;text-shadow:{outline};white-space:nowrap;'
                 f'font:400 {11 * z}px/{s["strip"] * z}px Outfit,sans-serif">{esc(text)}</div>')
    elif place == "below":
        label = f'<div style="position:absolute;right:{s["inset"] * z}px;top:{h * z}px;{box}">{esc(text)}</div>'
    else:
        label = f'<div style="position:absolute;right:{s["inset"] * z}px;top:{s["drop"] * z}px;{box}">{esc(text)}</div>'
    return (f'<div style="position:absolute;left:{x}px;top:{y}px;width:{w * z}px;height:{h * z}px">'
            f'<div style="position:absolute;inset:0;background:#20262D;border:1px solid #3B4650;box-sizing:border-box">'
            f'{frame}</div>{label}</div>')


def vigil_group(theme):
    """The same four party frames three times, one for each *Position* of SPEC-11 §12.4: over the power bar (the default),
    below the frame, top right. The frames stand apart, as the raid-style party frames do not: with none under it, a label
    *below* keeps its place."""
    names = [("Bram-Ironhew-Duskmere", 0.9), ("Sela-Brightwater-Duskmere", 1.0), ("Corin-Ashdown-Duskmere", 0.75),
             ("Mirel-Thornfield-Duskmere", 1.0)]
    bands = [(5, 10), (15, 20), (30, 35), None]
    out = []
    for x, place in ((40, "bar"), (420, "below"), (800, "corner")):
        out.append(f'<div style="position:absolute;left:{x}px;top:26px;width:360px;color:var(--text-1);'
                   f'font:600 22px/1 Outfit,sans-serif">{esc(T("VIGIL_GROUP_PLACE_" + place.upper()))}</div>')
        # the game's world behind the frames, a plain stand-in: the dark label of *below* and *corner* is seen on it
        out.append(f'<div style="position:absolute;left:{x - 12}px;top:62px;width:384px;height:628px;border-radius:12px;'
                   f'background:#59656F;opacity:.55"></div>')
        for i, ((name, health), band) in enumerate(zip(names, bands)):
            out.append(group_frame(x, 76 + i * 148, 180, 58, name, health, band, place=place))
    return "".join(out)


VIGIL_KINDS = [
    ("vigil-panel", vigil_panel, ["nebula", "aurora", "warden"],
     "Vigilwarden, the panel of the enemies near their estimated aggro radius (off until you turn it on) out of combat, each with "
     "the distance band, the estimate and the state; right, the tooltip of a row, the rest guard, the line of a ghost and the "
     "empty panel with the stealth note",
     "Vigilwarden, il pannello dei nemici vicini al loro raggio di aggro stimato (spento finché non lo accendi) fuori dal combattimento, "
     "ognuno con la fascia di distanza, la stima e lo stato; a destra il tooltip di una riga, la guardia del riposo, la riga "
     "del fantasma e il pannello vuoto con la nota della furtività"),
    ("vigil-mark", vigil_mark, ["nebula", "aurora", "warden"],
     "The mark of the nearest aggro risk on a nameplate (off until you turn it on): out of combat, on one plate only, the mob "
     "with the worst state; right, the two shapes, Words only, and the mark's slot among the dashed places of the threat "
     "parts, which appear only in combat",
     "Il segno del rischio di aggro più vicino su una targa (spento finché non lo accendi): fuori dal combattimento, su una sola targa, "
     "il mob con lo stato peggiore; a destra le due forme, Solo parole, e lo spazio del segno fra i posti tratteggiati "
     "delle parti della threat, che compaiono solo in combattimento"),
    ("vigil-behind", vigil_behind, ["nebula", "aurora", "warden"],
     "The hint of an enemy behind the camera (off until you turn it on): out of combat, when a mob near "
     "its estimated aggro radius is behind the camera (a hypothesis); right, the thin arc of Careful, the thick arc with a "
     "dot of May pull, and Words only",
     "L'avviso di un nemico dietro la telecamera (spento finché non lo accendi): fuori dal "
     "combattimento, quando un mob vicino al suo raggio di aggro stimato è dietro la telecamera (un'ipotesi); a destra "
     "l'arco sottile di Prudenza, l'arco spesso con il punto di Potrebbe attaccare, e Solo parole"),
    ("vigil-group", vigil_group, ["nebula", "aurora", "warden"],
     "The distance band of group members (off until you turn it on), on plain stand-ins for the "
     "game's group frames, in the three places of the Position setting: over the power bar (the default), below the "
     "frame and top right; ? when the game gives no answer",
     "La fascia di distanza dei membri del gruppo (spenta finché non la accendi), su semplici "
     "segnaposto dei riquadri del gioco, nei tre posti dell'impostazione Posizione: sulla barra dell'energia (il "
     "predefinito), sotto il riquadro e in alto a destra; ? quando il gioco non risponde"),
]
