"""The scenes of the two functions of M24 (tools/mockup_scenes.py adds them): Vigilwarden's alert of a ground pool and
its group in the Vigilwarden card, and the card of the crowd control announcement
(docs/specs/SPEC-12-cc-announcement-and-pool-alert.md).

Both are built (M24.3, M24.4, M24.6): their texts are those of Locales/, the message is put together from the same keys as
Data/ControlNotice.lua, the window of the alert takes its sizes from the module's UI/PoolAlert.lua and its chevrons and
school icons are the cells of Media/icons.tga. Colours from UI/Theme.lua. Invented data (ADR 0013).
"""
import re

import mockup_lib as lib
from mockup_lib import T, button, card, esc, note, row, seg, switch


# ---- the settings cards --------------------------------------------------------------------------------------------------

def message(kind=None, health=None, left=None):
    """ControlNotice.Compose with the keys of the language of the scene."""
    text = T("CC_SAY_KIND", T("CC_KIND_" + kind)) if kind else T("CC_SAY")
    if health:
        text = T("CC_SAY_SEP", text, T("CC_SAY_HEALTH", health))
    if left:
        text = T("CC_SAY_SEP", text, T("CC_SAY_TIME", left))
    return text


def announce_card(say=False, blocked=False):
    warn = ("margin-top:8px;color:var(--warn);display:flex;gap:6px;align-items:flex-start")
    inner = (row(T("SET_ANNOUNCE_ENABLED"), switch(True)) + note(T("SET_ANNOUNCE_NOTE"))
             + row(T("SET_ANNOUNCE_CHANNEL"), seg([T("SET_ANNOUNCE_GROUP"), T("SET_ANNOUNCE_SAY")], 1 if say else 0))
             + note(T("SET_ANNOUNCE_SAY_NOTE"))
             + f'<div class="body" style="margin-top:12px;color:var(--text-1)">'
               f'{esc(T("SET_ANNOUNCE_PLAIN", message()))}</div>'
             + note(T("SET_ANNOUNCE_FULL", message("STUN", 62, 4))) + note(T("SET_ANNOUNCE_HIDDEN"))
             + note(T("SET_ANNOUNCE_SILENT"), "margin-top:12px"))
    if blocked:
        inner += f'<div class="note" style="{warn}">{sheet_icon("stale", 12)}<span>{esc(T("SET_ANNOUNCE_BLOCKED"))}</span></div>'
    return card(T("SET_ANNOUNCE"), inner)


def settings_announce(theme):
    import mockup_scenes as scenes
    reset = card(T("SET_RESET"), f'<div class="body">{esc(T("SET_RESET_TEXT_ALERTS"))}</div>'
                 + button(T("SET_RESET_BUTTON"), "wide"))
    return (scenes.page(theme, 0, [announce_card(), reset], scenes.LEFT)
            + scenes.page(theme, 0, [announce_card(say=True, blocked=True), reset], scenes.RIGHT))


def pool_group(on, moving=False):
    off = "" if on else "opacity:.45;"
    buttons = (f'<div style="display:flex;gap:8px;margin-top:12px;{off}">'
               + button(T("VIGIL_POOL_LOCK") if moving else T("VIGIL_POOL_MOVE"))
               + button(T("VIGIL_POOL_RESET")) + "</div>")
    size = row(T("PLATES_SIZE"), f'<span style="{off}">'
               + seg([T("PLATES_SIZE_SMALL"), T("PLATES_SIZE_MEDIUM"), T("PLATES_SIZE_LARGE")], 1) + "</span>")
    return (row(T("VIGIL_POOL"), switch(on)) + note(T("VIGIL_POOL_NOTE")) + size + buttons
            + note(T("VIGIL_POOL_MOVE_NOTE"), "margin-top:6px"))


def vigil_card(on, moving=False):
    """The end of the Vigilwarden card: the group before this one (M22.4), then the pool alert."""
    places = row(T("VIGIL_GROUP_PLACE"), '<span style="opacity:.45">'
                 + seg([T("VIGIL_GROUP_PLACE_BAR"), T("VIGIL_GROUP_PLACE_BELOW"), T("VIGIL_GROUP_PLACE_CORNER")], 0) + "</span>")
    inner = (row(T("VIGIL_GROUP"), switch(False)) + note(T("VIGIL_GROUP_NOTE")) + row(T("VIGIL_GROUP_DPS"), switch(False))
             + places + pool_group(on, moving))
    return card(T("VIGIL_TITLE"), inner)


def settings_pool(theme):
    import mockup_scenes as scenes
    reset = card(T("SET_RESET"), f'<div class="body">{esc(T("SET_RESET_TEXT_ALERTS"))}</div>'
                 + button(T("SET_RESET_BUTTON"), "wide"))
    return (scenes.page(theme, 0, [vigil_card(False), reset], scenes.LEFT)
            + scenes.page(theme, 0, [vigil_card(True, moving=True), reset], scenes.RIGHT))


# ---- the window of the pool alert ----------------------------------------------------------------------------------------

def sheet_icon(name, size, mirror=False, alpha=1):
    """An icon of the addon's sheet in the colour of the text around it."""
    cell = lib.sheet_cell("icons.tga", 16, lib.sheet_names("icons").index(name))
    mask = f"url({cell}) center/contain no-repeat"
    return (f'<span style="display:inline-block;width:{size}px;height:{size}px;flex:none;background:currentColor;'
            f'-webkit-mask:{mask};mask:{mask};opacity:{alpha};transform:scaleX({-1 if mirror else 1})"></span>')


def pool_sizes():
    """The sizes of UI/PoolAlert.lua of the module: {name: number}."""
    source = lib._read("..", "AzerothThreatwarden_Vigilwarden", "UI", "PoolAlert.lua")
    sizes = dict(zip(("width", "pad_x", "pad_y"), map(int, re.search(
        r"^Pool\.WIDTH, Pool\.PAD_X, Pool\.PAD_Y = (\d+), (\d+), (\d+)", source, re.M).groups())))
    sizes.update(zip(("chevron", "step", "chevrons"), map(int, re.search(
        r"^Pool\.CHEVRON, Pool\.CHEVRON_STEP, Pool\.CHEVRONS = (\d+), (\d+), (\d+)", source, re.M).groups())))
    sizes["dim"] = float(re.search(r"^Pool\.DIM = ([\d.]+)", source, re.M).group(1))
    sizes["border"] = int(re.search(r"^Pool\.BORDER = (\d+)", source, re.M).group(1))
    return sizes


def chevrons(left, z, lit, ink):
    """One side: the slots of CHEVRON_STEP points, each texture centred in its slot; `lit` counted from the word."""
    s = pool_sizes()
    slots = []
    for i in range(s["chevrons"]):
        inner = (s["chevrons"] - 1 - i) if left else i     # 0 is the slot next to the word
        alpha = 1 if inner < lit else s["dim"]
        slots.append(f'<span style="display:flex;justify-content:center;width:{s["step"] * z}px">'
                     f'{sheet_icon("chevron", s["chevron"] * z, mirror=left, alpha=alpha)}</span>')
    return f'<span style="display:flex;flex:none;color:{ink}">{"".join(slots)}</span>'


def pool_window(x, y, z, hits, school="fire", lit=3, over=False, unlocked=False, words=False):
    """The window of SPEC-12 §2.4 at its sizes times `z`, its top left corner at x, y."""
    s = pool_sizes()
    ink = "var(--text-2)" if over else "var(--warn)"
    edge = "var(--text-3)" if over else "var(--warn)"
    lit = 0 if over else lit
    side = lambda left: "" if words else chevrons(left, z, lit, ink)
    size = 22 if over else 34
    word = (f'<span style="flex:1;text-align:center;font:600 {size * z}px/{39 * z}px Outfit,sans-serif;'
            f'color:{ink};white-space:nowrap">{esc(T("POOL_OVER" if over else "POOL_MOVE"))}</span>')
    bars = "".join(f'<span style="flex:1;height:{6 * z}px;border-radius:{2 * z}px;'
                   f'{"background:" + edge if i < hits else f"box-shadow:inset 0 0 0 {z}px var(--outline)"}"></span>'
                   for i in range(6))
    count = T("POOL_HITS", T("SCHOOL_" + school.upper()), "6+" if hits > 6 else str(hits))
    icon = "" if words else sheet_icon("school-" + school, 14 * z)
    foot = (f'<div style="display:flex;justify-content:space-between;gap:{10 * z}px;'
            f'font:400 {13 * z}px/{16 * z}px Outfit,sans-serif;color:var(--text-2)">'
            f'<span style="display:flex;align-items:flex-start;gap:{4 * z}px">{icon}<span>{esc(count)}</span></span>'
            f'<span style="flex:none">{esc(T("CAT_HYPOTHESIS"))}</span></div>')
    frame = ""
    if unlocked:
        frame = (f'<div style="position:absolute;inset:{-9 * z}px;border:{2 * z}px dashed var(--accent)"></div>'
                 f'<div style="position:absolute;left:50%;bottom:calc(100% + {9 * z}px);transform:translateX(-50%);'
                 f'white-space:nowrap;background:var(--accent);color:var(--on-accent);border-radius:{8 * z}px;'
                 f'padding:0 {10 * z}px;font:500 {13 * z}px/{24 * z}px Outfit,sans-serif">{esc(T("POOL_HANDLE"))}</div>')
    pad_x, pad_y, border = s["pad_x"] - s["border"], s["pad_y"] - s["border"], s["border"]
    return (f'<div style="position:absolute;left:{x}px;top:{y}px;width:{s["width"] * z}px;box-sizing:border-box;'
            f'padding:{pad_y * z}px {pad_x * z}px {(s["pad_y"] - border) * z}px;background:var(--bg);'
            f'border:{border * z}px solid {edge};border-radius:{12 * z}px">{frame}'
            f'<div style="display:flex;align-items:center;height:{39 * z}px">{side(True)}{word}{side(False)}</div>'
            f'<div style="text-align:center;font:400 {16 * z}px/{22 * z}px Outfit,sans-serif;color:var(--text-1);'
            f'margin:{2 * z}px 0 {8 * z}px">{esc(T("POOL_OVER_WHY" if over else "POOL_WHY"))}</div>'
            f'<div style="display:flex;gap:{4 * z}px;margin-bottom:{7 * z}px">{bars}</div>{foot}</div>')


def vigil_pool(theme):
    """Left, an invented view: the player in a pool and the window above. Right, the end, the window unlocked and *Words
    only*. The game world is a plain dark field in every theme (no game art)."""
    box = "position:absolute;background:linear-gradient(#1B2530,#10161D);border:1px solid var(--border);border-radius:12px;"
    out = [f'<div style="{box}left:40px;top:30px;width:640px;height:660px;overflow:hidden">'
           '<svg width="640" height="660" style="position:absolute;inset:0">'
           '<ellipse cx="320" cy="572" rx="190" ry="44" fill="#DC5F00" opacity=".45"/>'
           '<circle cx="320" cy="424" r="22" fill="#8FA3B5"/>'
           '<rect x="284" y="452" width="72" height="108" rx="26" fill="#8FA3B5"/></svg></div>']
    out.append(pool_window(88, 96, 1.7, 3))
    out.append(f'<div style="{box}left:710px;top:30px;width:450px;height:660px"></div>')
    z = 1.15
    out += [pool_window(751, 56, z, 5, over=True),
            pool_window(751, 296, z, 4, "frost", unlocked=True),
            pool_window(751, 500, z, 7, "shadow", words=True)]
    return "".join(out)


THEMES = ["nebula", "aurora", "warden"]
NOTICE_KINDS = [
    ("settings-announce", settings_announce, THEMES,
     "The card of the crowd control announcement (M24.4; off until you turn it on): one chat message for each crowd "
     "control the player suffers, the message as others will read it and when it is silent; right, with Say chosen and the "
     "line of a message the game blocked",
     "La card dell'annuncio del controllo (M24.4; spento finché non lo accendi): un messaggio in chat per ogni "
     "controllo subìto, il messaggio come lo leggeranno gli altri e quando tace; a destra con Dire scelto e la riga di un "
     "messaggio bloccato dal gioco"),
    ("settings-pool", settings_pool, THEMES,
     "The end of the Vigilwarden card with the ground pool alert (M24.6): left, off, as it "
     "starts; right, on, with its window unlocked to be moved",
     "La fine della card Vigilwarden con l'allarme pozza (M24.6): a sinistra "
     "spento, come all'inizio; a destra acceso, con la sua finestra sbloccata per spostarla"),
    ("vigil-pool", vigil_pool, THEMES,
     "The alert of a ground pool (M24.6; off until you turn it on): hits of the same school close "
     "together, always a hypothesis; the chevrons point outwards because no direction is known; right, the end of the "
     "hits, the window unlocked to be moved, and Words only",
     "L'allarme pozza (M24.6; spento finché non lo accendi): colpi della stessa "
     "scuola uno vicino all'altro, sempre un'ipotesi; le frecce puntano in fuori perché nessuna direzione è nota; a "
     "destra la fine dei colpi, la finestra sbloccata per spostarla, e Solo parole"),
]
