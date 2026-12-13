"""The scenes of Vigilwarden's proximity (tools/mockup_scenes.py adds them): the panel of the mobs near their estimated
aggro radius and the mark on a nameplate, planned in M21.1 (docs/specs/SPEC-11-vigilwarden.md §6-§10, SPEC-10 §17); the
arc of an enemy behind the camera and the bands on the group frames, planned in M22.1 (§11, §12).

Nothing of it is built yet, so the words, the colours and the shapes below are the specification's, not the addon's
files. M21.4-M21.7, M22.3 and M22.4 move them to Locales/, UI/Theme.lua and tools/make_media.py; the scenes then read them from there and
the tables WORDS, NEAR and SHAPES go away. Invented mobs and numbers, original shapes (ADR 0013).
"""
import mockup_lib as lib
from mockup_lib import T, esc

# SPEC-11 §6.6, §7-§10: key -> (enUS, itIT)
WORDS = {
    "VIGIL_PANEL_TITLE": ("Aggro proximity", "Vicinanza all'aggro"),
    "VIGIL_STATE_FAR": ("Far", "Lontano"),
    "VIGIL_STATE_CAREFUL": ("Careful", "Prudenza"),
    "VIGIL_STATE_MAY": ("May pull", "Potrebbe attaccare"),
    "VIGIL_ROW_RADIUS": ("aggro ~%s, estimated", "aggro ~%s, stimato"),
    "VIGIL_BAND_UNKNOWN": ("distance unknown", "distanza sconosciuta"),
    "VIGIL_MORE": ("+%d more", "+%d altri"),
    "VIGIL_EMPTY": ("No enemy with a nameplate seems near (estimated). Enemies without a nameplate are not seen.",
                    "Nessun nemico con una targa sembra vicino (stimato). I nemici senza targa non si vedono."),
    "VIGIL_GUARD": ("Rest guard", "Guardia del riposo"),
    "VIGIL_GHOST_MAY": ("An enemy may reach this spot (estimated).",
                        "Un nemico potrebbe raggiungere questo punto (stimato)."),
    "VIGIL_TIP_BAND": ("Distance: %s (detected)", "Distanza: %s (rilevata)"),
    "VIGIL_TIP_SOURCE": ("From %d answers of the game: abilities %d, items %d, interactions %d",
                         "Da %d risposte del gioco: abilità %d, oggetti %d, interazioni %d"),
    "VIGIL_TIP_RADIUS": ("Aggro radius: ~%s (estimated)", "Raggio di aggro: ~%s (stimato)"),
    "VIGIL_TIP_FORMULA": ("20 + enemy level %d - your level %d, from 5 to 45; your correction %s",
                          "20 + livello del nemico %d - il tuo %d, da 5 a 45; la tua correzione %s"),
    "VIGIL_TIP_INSIDE": ("The band reaches into the estimated radius.", "La fascia arriva dentro il raggio stimato."),
    "VIGIL_TIP_LIMIT": ("Only enemies with a nameplate are seen. This is not a guarantee.",
                        "Si vedono solo i nemici con una targa. Non è una garanzia."),
    "VIGIL_TIP_CLICK": ("Click to target", "Clicca per prenderlo come bersaglio"),
    "UNIT_DISTANCE": ("yd", "m"),
    # SPEC-11 §11.4, §12.4
    "VIGIL_BEHIND": ("Behind the camera", "Dietro la telecamera"),
    "VIGIL_BEHIND_STATE": ("%s, hypothesis", "%s, ipotesi"),
    "VIGIL_GROUP_UNKNOWN": ("?", "?"),
}
# SPEC-11 §6.5: the tokens of the `standard` palette, (dark themes, Aurora)
NEAR = {
    "near-careful": ("#C7A6FF", "#6B35C9"), "near-may": ("#FF7CC4", "#B0106F"), "near-ghost": ("#8FD3FF", "#0B6290"),
    "diff-grey": ("#A3A3A3", "#5C6670"), "diff-green": ("#55C96B", "#1B7537"), "diff-yellow": ("#F2D64B", "#766000"),
    "diff-orange": ("#FF9340", "#A04400"), "diff-red": ("#FF7068", "#B9222A"),
}
SHAPES = {   # 24 x 24: a ring with a small dot; a ring half full; a full disc with a chevron cut out
    "near-far": '<circle cx="12" cy="12" r="9" fill="none" stroke="currentColor" stroke-width="2.4"/>'
                '<circle cx="12" cy="12" r="2.6" fill="currentColor"/>',
    "near-careful": '<circle cx="12" cy="12" r="9" fill="none" stroke="currentColor" stroke-width="2.8"/>'
                    '<path d="M3 12a9 9 0 0 0 18 0z" fill="currentColor"/>',
    "near-may": '<path fill-rule="evenodd" d="M12 1.5a10.5 10.5 0 1 1 0 21 10.5 10.5 0 0 1 0-21zM6.2 9.4v4.4L12 19.2l5.8-5.4'
                'V9.4L12 14.8z" fill="currentColor"/>',
    "near-unknown": '<circle cx="12" cy="12" r="9" fill="none" stroke="currentColor" stroke-width="2" stroke-dasharray="4 3"/>'
                    '<path d="M9.4 9.6a2.6 2.6 0 1 1 3.6 2.5c-.8.4-1 .9-1 1.7M12 16.6v.02" fill="none" '
                    'stroke="currentColor" stroke-width="2" stroke-linecap="round"/>',
}
WIDTH, HEADER, ROW, GAP, PAD = 300, 22, 32, 2, 8       # SPEC-11 §6.5, points


def W(key, *args):
    text = WORDS[key][1 if lib.LANG[0] == "itIT" else 0]
    return text % args if args else text


def colour(token, theme):
    if token in NEAR:
        return NEAR[token][1 if theme == "aurora" else 0]
    return f"var(--{token})"


def near_icon(name, size, ink, extra=""):
    return (f'<svg width="{size}" height="{size}" viewBox="0 0 24 24" style="display:block;flex:none;color:{ink};{extra}">'
            f'{SHAPES[name]}</svg>')


STATES = {"far": ("near-far", "VIGIL_STATE_FAR", "text-2"), "careful": ("near-careful", "VIGIL_STATE_CAREFUL", "near-careful"),
          "may": ("near-may", "VIGIL_STATE_MAY", "near-may"), "unknown": ("near-unknown", None, "text-3")}


def yards(text):
    return f'{text} {W("UNIT_DISTANCE")}'


def line(text, style):
    return f'<div style="font:400 11px/15px Outfit,sans-serif;{style}">{text}</div>'


def row(theme, name, level, difficulty, state, band, radius, hover=False):
    icon, word, token = STATES[state]
    ink = colour(token, theme)
    word = W(word) if word else T("REPORT_UNKNOWN")
    second = (f'<span style="color:var(--text-1)">{esc(yards(band))}</span>' if band
              else f'<span style="color:var(--text-3)">{esc(W("VIGIL_BAND_UNKNOWN"))}</span>')
    second += f'<span style="color:var(--text-3)"> · {esc(W("VIGIL_ROW_RADIUS", yards(radius)))}</span>'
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
    right = (f'<span style="color:var(--accent-text)">{esc(W("VIGIL_GUARD"))}</span><span style="color:var(--text-3)"> · '
             f'</span>') if guard else ""
    return (f'<div style="position:absolute;left:{x}px;top:{y}px;width:{WIDTH}px;transform:scale({scale});'
            f'transform-origin:0 0;box-sizing:border-box;padding:0 {PAD}px {PAD}px;background:var(--bg);'
            f'border:1px solid var(--border);border-radius:8px;box-shadow:0 8px 28px rgba(0,0,0,.35)">'
            f'<div style="height:{HEADER}px;display:flex;align-items:center;font:500 11px/1 Outfit,sans-serif;'
            f'color:var(--text-2)">{esc(W("VIGIL_PANEL_TITLE"))}<span style="margin-left:auto;font-weight:400">{right}'
            f'<span style="color:var(--text-3)">{esc(T("CAT_ESTIMATED"))}</span></span></div>{body}</div>')


def vigil_panel(theme):
    """Left: the panel with its five rows and the mobs left out. Right: the tooltip of the row under the pointer, the rest
    guard, the line of a ghost and the empty panel."""
    rows = "".join([
        row(theme, "Ashfang Raider", "22", "diff-yellow", "may", "11–20", "20", hover=True),
        row(theme, "Gloomtide Warden", "23+", "diff-yellow", "may", "21–25", "21"),
        row(theme, "Ridgeback Prowler", "25", "diff-orange", "careful", "26–30", "23"),
        row(theme, "Dustplain Strider", "17", "diff-green", "far", "21–25", "15"),
        row(theme, "Murkfen Lurker", "22", "diff-yellow", "unknown", None, "20"),
    ])
    more = line(esc(W("VIGIL_MORE", 2)), "color:var(--text-3);margin-top:3px")
    note = lambda text, ink="var(--text-2)": line(esc(text), f"color:{ink};margin-top:2px")
    ghost = (f'<div style="display:flex;gap:6px;align-items:center;margin-top:2px">'
             f'{near_icon("near-may", 12, colour("near-ghost", theme))}'
             f'{line(esc(W("VIGIL_GHOST_MAY")), "font-weight:500;color:" + colour("near-ghost", theme))}</div>')
    lines = ["Ashfang Raider, 22", W("VIGIL_TIP_BAND", yards("11–20")), W("VIGIL_TIP_SOURCE", 4, 1, 2, 1),
             W("VIGIL_TIP_RADIUS", yards("20")), W("VIGIL_TIP_FORMULA", 22, 22, "0"), W("VIGIL_TIP_INSIDE"),
             W("VIGIL_TIP_LIMIT"), W("VIGIL_TIP_CLICK")]
    tip = (f'<div class="tip" style="left:700px;top:24px;width:460px;max-width:none"><b>{esc(lines[0])}</b>'
           + "".join(f"<div>{esc(text)}</div>" for text in lines[1:]) + "</div>")
    return (panel(theme, 50, 110, 2.0, rows + more) + tip
            + panel(theme, 700, 404, 1.3, row(theme, "Ridgeback Prowler", "20", "diff-yellow", "may", "21–25", "18"), guard=True)
            + panel(theme, 700, 498, 1.3, ghost)
            + panel(theme, 700, 594, 1.3, note(W("VIGIL_EMPTY"))))


def plate_mark(theme, x, y, z, state, words=False):
    """The mark in its slot (SPEC-10 §17): 12 x 12 at x 126, y -1 from the top left corner of the health bar, on a disc of
    16; *Words only*, the state's word."""
    icon, word, token = STATES[state]
    ink = NEAR[token][0]                        # a plate stands on the game world: the dark values in every theme
    if words:
        return (f'<div style="position:absolute;left:{x + 126 * z}px;top:{y - 1 * z}px;color:{ink};white-space:nowrap;'
                f'font:500 {9 * z}px/{12 * z}px Outfit,sans-serif;text-shadow:0 0 {2 * z}px #0A0F14,0 0 {2 * z}px #0A0F14,'
                f'0 0 {2 * z}px #0A0F14">{esc(W(word))}</div>')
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


BEHIND = {   # 128 x 40, SPEC-11 §11.4: a thin open arc; a thick one with a full dot under it
    "careful": '<path d="M6 6Q64 44 122 6" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"/>',
    "may": '<path d="M6 5Q64 39 122 5" fill="none" stroke="currentColor" stroke-width="6" stroke-linecap="round"/>'
           '<circle cx="64" cy="34" r="4.5" fill="currentColor"/>',
}
HALO = "text-shadow:0 0 2px #0A0F14,0 0 2px #0A0F14,0 0 4px #0A0F14"


def behind_hint(cx, y, z, state, words=False):
    """The hint at SPEC-11 §11.4 sizes times `z`: the arc of 160 x 40 centred on `cx`, its top at `y`, and its two lines.
    It stands on the game world: the dark values in every theme."""
    _, word, token = STATES[state]
    ink = NEAR[token][0]
    arc = "" if words else (f'<svg width="{160 * z}" height="{40 * z}" viewBox="0 0 128 40" preserveAspectRatio="none" '
                            f'style="display:block;color:{ink}">{BEHIND[state]}</svg>')
    return (f'<div style="position:absolute;left:{cx - 160 * z}px;top:{y}px;width:{320 * z}px;display:flex;'
            f'flex-direction:column;align-items:center;text-align:center;white-space:nowrap">{arc}'
            f'<div style="margin-top:{2 * z}px;font:500 {12 * z}px/{16 * z}px Outfit,sans-serif;color:#E6EDF3;{HALO}">'
            f'{esc(W("VIGIL_BEHIND"))}</div>'
            f'<div style="font:400 {11 * z}px/{14 * z}px Outfit,sans-serif;color:{ink};{HALO}">'
            f'{esc(W("VIGIL_BEHIND_STATE", W(word)))}</div></div>')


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


def group_frame(x, y, w, h, name, health, band, z=2.0):
    """A plain stand-in for a group frame of the game (a shape of ours, no game art) with the label of SPEC-11 §12.4: 14
    high, 2 inside the bottom right corner."""
    text, ink = (yards(band), "var(--text-1)") if band else (W("VIGIL_GROUP_UNKNOWN"), "var(--text-3)")
    return (f'<div style="position:absolute;left:{x}px;top:{y}px;width:{w * z}px;height:{h * z}px;background:#20262D;'
            f'border:1px solid #3B4650;box-sizing:border-box">'
            f'<div style="position:absolute;inset:2px auto 2px 2px;width:{(w * z - 6) * health:.0f}px;background:#4B6B58"></div>'
            f'<div style="position:absolute;left:{5 * z}px;top:{3 * z}px;right:{4 * z}px;color:#F2F5F7;overflow:hidden;'
            f'text-overflow:ellipsis;white-space:nowrap;font:500 {10 * z}px/{13 * z}px Outfit,sans-serif">{esc(name)}</div>'
            f'<div style="position:absolute;right:{2 * z}px;bottom:{2 * z}px;height:{14 * z}px;padding:0 {4 * z}px;'
            f'box-sizing:border-box;border-radius:{4 * z}px;background:color-mix(in srgb,var(--bg) 85%,transparent);'
            f'color:{ink};white-space:nowrap;font:400 {11 * z}px/{14 * z}px Outfit,sans-serif">{esc(text)}</div></div>')


def vigil_group(theme):
    """Left, a healer out of combat: fine bands on the party frames. Right, the same group in combat: only the helpful
    spells answer."""
    names = [("Bram-Ironhew-Duskmere", 0.9), ("Sela-Brightwater-Duskmere", 1.0), ("Corin-Ashdown-Duskmere", 0.75),
             ("Mirel-Thornfield-Duskmere", 1.0)]
    calm, fight = ["6–10", "16–20", "31–35", None], ["< 40", "< 40", "> 40", None]
    out = []
    for x, bands in ((150, calm), (680, fight)):
        for i, ((name, health), band) in enumerate(zip(names, bands)):
            out.append(group_frame(x, 70 + i * 146, 180, 58, name, health, band))
    return "".join(out)


VIGIL_KINDS = [
    ("vigil-panel", vigil_panel, ["nebula", "aurora", "warden"],
     "Vigilwarden, planned and not built (words and colours of the specification): the hostile mobs near their estimated "
     "aggro radius out of combat, each with the distance band, the estimate and the state; right, the tooltip of a row, "
     "the rest guard, the line of a ghost and the empty panel",
     "Vigilwarden, progettato e non costruito (parole e colori della specifica): i mob ostili vicini al loro raggio di "
     "aggro stimato fuori dal combattimento, ognuno con la fascia di distanza, la stima e lo stato; a destra il tooltip "
     "di una riga, la guardia del riposo, la riga del fantasma e il pannello vuoto"),
    ("vigil-mark", vigil_mark, ["nebula", "aurora", "warden"],
     "The mark on a nameplate, planned and not built: out of combat, only on the mob with the worst state; right, the two "
     "shapes, Words only, and the mark's slot among the dashed places of the threat parts, which appear only in combat",
     "Il segno sulla targa, progettato e non costruito: fuori dal combattimento, solo sul mob con lo stato peggiore; a "
     "destra le due forme, Solo parole, e lo spazio del segno fra i posti tratteggiati delle parti della threat, che "
     "compaiono solo in combattimento"),
    ("vigil-behind", vigil_behind, ["nebula", "aurora", "warden"],
     "The hint of an enemy behind the camera, planned and not built: out of combat, when a mob near its estimated aggro "
     "radius is behind the camera (a hypothesis); right, the thin arc of Careful, the thick arc with a dot of May pull, and "
     "Words only",
     "L'avviso di un nemico dietro la telecamera, progettato e non costruito: fuori dal combattimento, quando un mob vicino "
     "al suo raggio di aggro stimato è dietro la telecamera (un'ipotesi); a destra l'arco sottile di Prudenza, l'arco spesso "
     "con il punto di Potrebbe attaccare, e Solo parole"),
    ("vigil-group", vigil_group, ["nebula", "aurora", "warden"],
     "The distance band of group members, planned and not built, on plain stand-ins for the game's group frames: left, a "
     "healer out of combat; right, in combat, where only helpful spells can be asked, so the bands are wider; ? when the "
     "game gives no answer",
     "La fascia di distanza dei membri del gruppo, progettata e non costruita, su semplici segnaposto dei riquadri del "
     "gioco: a sinistra un guaritore fuori dal combattimento; a destra in combattimento, dove si possono chiedere solo gli "
     "incantesimi utili e le fasce sono più larghe; ? quando il gioco non risponde"),
]
