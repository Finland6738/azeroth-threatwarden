"""The scenes of the design previews (tools/make_mockups.py): the overview, the threat monitor, the Dungeon Focus, the
alerts and the Coach (with class-aware and tactical advice), the reports, the replay, Analytics and the export, the
Plateswarden plates and the call icons, the Settings cards and the Info page, in English and Italian and in the themes.
The layout follows the files of UI/ and of the Plateswarden add-on; every text comes from the addon's locale files.

Adapted from Azeroth Accord (tools/mockup_scenes.py), same owner, GPL-3.0 (ADR 0012). The made-up values are the state
of the controls (the defaults of Core/Config.lua) and an invented group, pull and dungeon: no player, realm, guild, mob or
number comes from a real game. The icons of the game's abilities are plain stand-ins drawn here, never the game's art.
"""
import os
import re

import mockup_lib as lib
from mockup_lib import T, button, card, esc, note, row, seg, select, switch, window

THEMES = ["nebula", "aurora", "warden"]
# The default thresholds (Core/Config.lua MONITOR_DEFAULTS, SPEC-09 Q7, decided by the owner on 2026-11-26).
WARNING, DANGER = 82, 91
THEME_NAMES = {"nebula": "Nebula", "aurora": "Aurora", "warden": "Warden"}
# The invented group (ADR 0013): WoW Forever characters are Name-Surname-Realm, shown whole as the game gives them (SPEC-09
# Q111); the realm does not exist. The player is "You" in the window; ME is the player's own name where it is written out.
REALM = "Duskmere"
BRAM, KOR, SELA, LIO = (f"{n}-{REALM}" for n in ("Bram-Ironhew", "Kor-Ashwind", "Sela-Brightwater", "Lio-Fenwick"))
ME = f"Maelis-Thornfield-{REALM}"
# The invented mobs of the Dungeon Focus pull (the demo's own names are only in the demo scenes).
MOB_LOOSE, MOB_CLOSE, MOB_NO_TANK = "Ashfang Raider", "Ridgeback Prowler", "Dustplain Strider"
MOB_SECRET, MOB_GONE = "Murkfen Lurker", "Hollowbark Sentinel"
# The version on the Info page: the latest release of CHANGELOG.md.
VERSION = re.search(r"^## \[(\d+\.\d+\.\d+)\]", open(os.path.join(lib.ROOT, "CHANGELOG.md"), encoding="utf-8").read(),
                    re.M).group(1)
# where the two wide windows of a scene stand, and how far the second one is scrolled
LEFT, RIGHT, TOP = 24, 616, 100


# ---- the threat monitor (UI/ThreatList.lua). Invented data: the mob and the players do not exist. ----------------------

ICONS = {
    "state-safe": '<path d="M12 2 21 6v7c0 5-4 8-9 9-5-1-9-4-9-9V6z" fill="currentColor" stroke="none"/><path d="M8 12l3 3 5-6" stroke="var(--state-safe)"/>',
    "state-warning": '<path d="M12 2 23 21H1z" fill="currentColor" stroke="none"/><path d="M12 9v5M12 17.5v.01" stroke="var(--state-warning)"/>',
    "state-danger": '<path d="M7.5 2h9L22 7.5v9L16.5 22h-9L2 16.5v-9z" fill="currentColor" stroke="none"/><path d="M9 7v7M15 7v7M9 17.5v.01M15 17.5v.01" stroke="var(--state-danger)"/>',
    "state-unknown": '<circle cx="12" cy="12" r="10"/><path d="M9 9a3 3 0 1 1 4 3c-1 .5-1 1-1 2M12 17.5v.01"/>',
    "tank": '<path d="M12 2 21 5v8c0 4-4 7-9 9-5-2-9-5-9-9V5z"/><path d="M12 6l5 2v5c0 2-2 4-5 5z" fill="currentColor" stroke="none"/>',
    "role-tank": '<path d="M12 2 21 5v8c0 4-4 7-9 9-5-2-9-5-9-9V5z" fill="currentColor" stroke="none"/>',
    "role-healer": '<path d="M9 3h6v6h6v6h-6v6H9v-6H3V9h6z" fill="currentColor" stroke="none"/>',
    "role-dps": '<path d="M6 18 20 4M4 12l8 8M4 20l3-3" stroke-width="3"/>',
    "trend-up": '<path d="M3 19l7-7 4 3 6-8M14 6h6v6"/>',
    "trend-flat": '<path d="M3 12h17M15 7l5 5-5 5"/>',
    "predict": '<path d="M2 12h.01M8 12h.01"/><path d="M14 6l8 6-8 6z" fill="currentColor" stroke="none"/>',
    "check": '<path d="M4 12l5 5L20 6"/>', "minus": '<path d="M5 12h14"/>',
    "clock": '<circle cx="12" cy="12" r="10"/><path d="M12 6v6l4 3"/>',
    "mute": '<path d="M6 9a6 6 0 0 1 12 0c0 6 2 7 2 8H4c0-1 2-2 2-8zM10 21h4"/><path d="M3 3l18 18"/>',
    "pull": '<circle cx="5" cy="15" r="4" fill="currentColor" stroke="none"/><circle cx="12" cy="9" r="4.6" fill="currentColor" stroke="none"/><circle cx="19" cy="15" r="4" fill="currentColor" stroke="none"/>',
    "chevron": '<path d="M9 4l8 8-8 8"/>', "arrow_down": '<path d="M12 4v16M5 13l7 7 7-7"/>',
    "eye": '<path d="M1.5 12S5.5 5 12 5s10.5 7 10.5 7-4 7-10.5 7S1.5 12 1.5 12z"/><circle cx="12" cy="12" r="3.2" fill="currentColor"/>',
    "coach": '<path d="M4 4h16a2 2 0 0 1 2 2v9a2 2 0 0 1-2 2h-9l-6 5v-5H4a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2z"/><circle cx="12" cy="10.5" r="2" fill="currentColor"/>',
}
CLASS = {"warrior": "#C69B6D", "mage": "#3FC7EB", "priest": "#FFFFFF", "rogue": "#FFF468"}
STATE_KEY = {"safe": "STATE_SAFE", "warning": "STATE_WARNING", "danger": "STATE_DANGER", "unknown": "STATE_UNKNOWN"}


def icon(name, size=10):
    return lib._svg(ICONS[name], size)


def badge(state, large=False):
    return (f'<span class="badge{" large" if large else ""}" style="background:var(--state-{state})">'
            f'{icon("state-" + state)}{esc(T(STATE_KEY[state]))}</span>')


def mon_head(title, kind=None, state=None, tank=None, margin=None, holder=True, call=None):
    lead = call_mark(call) if call is not None else ""   # the call icon of the monitored mob (M18.5)
    mob = f'<div class="mob">{lead}{esc(title)}' + (f'<small>{esc(kind)}</small>' if kind else "") + "</div>"
    out = mob + (badge(state, True) if state else "")
    if tank:
        mark = f'<span style="color:var(--text-2);display:grid">{icon("tank")}</span>' if holder else ""
        out += f'<div class="tankline">{mark}{esc(tank)}</div>'
    if margin:
        out += f'<div class="margin">{esc(T("MON_MARGIN", margin))}</div>'
    return f'<div class="mhead">{out}</div>'


def mon_row(theme, name, cls, role, state, percent=None, holder=False, me=False, trend=None, eta=None,
            state_only=False, heat=0):
    # on the light theme the name is text-1 and the class colour is the mark before the role icon
    light = theme == "aurora"
    ink = "var(--text-1)" if light else CLASS[cls]
    mark = f'<span class="mark" style="background:{CLASS[cls]}"></span>' if light else ""
    track = 26 if lib.LANG[0] == "itIT" else 38
    if state_only:
        bar = f'<span class="barbox" style="width:{track + 48}px;justify-content:flex-end"><span class="num" style="color:var(--text-2)">{esc(T("MON_DASH"))}</span></span>'
    else:
        ticks = f'<u style="left:{WARNING}%"></u><u style="left:{DANGER}%"></u>'
        fill = f'<i style="width:{min(percent, 100)}%;background:var(--state-{state})"></i>'
        pred = icon("predict") if eta else ""
        bar = (f'<span class="barbox"><span class="tr" style="width:{track}px">{fill}{ticks}</span>'
               f'<span class="pred">{pred}</span><span class="num">{percent} %</span></span>')
    cell = esc(T("MON_TIME", eta)) if eta else (icon("trend-" + trend) if trend else "")
    width = 82 if lib.LANG[0] == "itIT" else 66
    # the heat of the row (M8.3, SPEC-07 §3.2): the state token at the alpha of its step, under the content
    style = (f' style="background:color-mix(in srgb, var(--state-{state}) {round(heat * 100)}%, transparent)"'
             if heat else "")
    return (f'<div class="mrow{" self" if me else ""}"{style}><span class="stripe" style="background:var(--state-{state})"></span>'
            f'{mark}<span class="cell">{icon("role-" + role)}</span>'
            f'<span class="cell" style="color:var(--text-2)">{icon("tank") if holder else ""}</span>'
            f'<span class="name" style="color:{ink}">{esc(name)}</span>{bar}<span class="trend">{cell}</span>'
            f'<span class="badgebox" style="width:{width}px">{badge(state)}</span></div>')


def mon_list(rows):
    head = (f'<div class="mlisthead"><span>{esc(T("MON_SORT", T("SORT_RELATIVE")))}</span>'
            f'<span>{icon("minus")}{esc(T("MON_PIN_OFF"))}</span></div>')
    return head + "".join(rows)


# Where the last monitor window of a scene stands (mon_window, minimal_window): its top and its height on the stage, so a
# tooltip drawn after it lines up with it. The scenes give a tooltip's top as if the window stood at y = 110.
PLACED = {"top": 110, "height": 400, "right": 660}


class Marked(str):
    """A line of a tooltip with the token the addon draws it with (UI/Widgets/Tooltip.lua, content.tokens)."""
    token = None


def marked(text, token):
    line = Marked(text)
    line.token = token
    return line


def tip_note(text):
    """A secondary line: `text-2`."""
    return marked(text, "text-2")


def tip_kind(text, state):
    """The line of a threat state: its icon in `ok`, `warn` or `err`."""
    return marked(text, {"safe": "ok", "warning": "warn", "danger": "err"}[state])


KIND_ICON = {"ok": "state-safe", "warn": "state-warning", "err": "state-danger"}


def tip_lines(lines):
    """The lines as UI/Widgets/Tooltip.lua draws them: the first of several is the title; one alone is never secondary."""
    if len(lines) == 1:
        return f"<div>{esc(lines[0])}</div>"
    out = f"<b>{esc(lines[0])}</b>"
    for line in lines[1:]:
        token = getattr(line, "token", None)
        if token in KIND_ICON:
            shape = icon(KIND_ICON[token], 21).replace(f"var(--{KIND_ICON[token]})", "var(--surface-3)")
            out += f'<div class="kind"><i style="color:var(--{token})">{shape}</i><span>{esc(line)}</span></div>'
        else:
            out += f'<div class="{"aside" if token else "line"}">{esc(line)}</div>'
    return out


def tip(lines, top, left=None):
    """The addon's tooltip (UI/Widgets/Tooltip.lua: a `surface-3` panel with a `border` ring, 12 points of padding, here
    at 1.5), beside the window and kept inside the stage."""
    left = PLACED["right"] + 40 if left is None else left
    words = sum(max(1, -(-len(line) // 40)) for line in lines)          # about 40 characters a line at 18 px
    height = 38 + 25 * words + 6 * len(lines) + 3
    top = PLACED["top"] + (top - 110)
    top = max(24, min(top, 720 - height - 24))
    return f'<div class="tip" style="left:{left}px;top:{top}px">{tip_lines(lines)}</div>'


def place(height, scale=2.0, x=60, alone=False):
    """The top-left corner of a monitor window `height` points high at `scale`: centred on the stage's height, and on
    its width when it stands `alone` (no tooltip beside it)."""
    width = 300 * scale
    if alone:
        x = round((1200 - width) / 2)
    y = max(24, round((720 - height * scale) / 2))
    PLACED.update(top=y, height=height * scale, right=x + width)
    return x, y


# The footer with *Last fight* at its end (M8.4b, UI/ThreatList.lua View:LayoutLast): the words where both fit, else the
# icon. The mono font of the text is 6 px a character; the view is 284 px wide and the button keeps 12 px from the end.
def mon_foot(footer, warn):
    words = T("LAST_FIGHT")
    room = 284 - 12 - (len(words) * 6 + 8) - 6
    last = esc(words) if len(footer) * 6 <= room else icon("clock")
    # a footer that warns has the icon `stale` before its words (ui-style 4.4); the demo's words need none
    stale = _masked(lib.sheet_cell("icons.tga", 16, lib.sheet_names("icons").index("stale")), 10, "var(--warn)")
    mark = f'<span class="mwarn">{stale}</span>' if warn and footer != T("MON_DEMO") else ""
    return (f'<div class="mfoot{" warn" if warn else ""}">{mark}<span class="mtext">{esc(footer)}</span>'
            f'<span class="mlast">{last}</span></div>')


# *Auto height* (M8.4b, SPEC-03 §4.7): title and tabs 52, margins 6, header 34 (12 more with its notice), the strip,
# the pull bar, the list header (its room goes to the open list of the pull), three rows at least and the footer 16.
def mon_height(body):
    rows = body.count('class="mrow')
    focus = body.count('class="frow')
    height = 52 + 6 + 34 + 16 + 20 * max(3, rows + focus)
    height += 18 if 'class="strip"' in body else 0
    height += 20 if 'class="pull"' in body else 0
    height += 0 if focus else 14
    height += 12 if 'class="mnotice"' in body else 0
    return height


def mon_window(theme, module, body, footer="", warn=False, alone=False, scale=2.0, x=60):
    # the compact bar gives up its title before the state loses its word (UI/Window.lua)
    hidden = lib.title_hidden(T(lib.MODULE[module][0]))
    height = mon_height(body)
    x, y = place(height, scale, x, alone)
    html = lib.window(theme, "monitor", f'<div class="mon">{body}{mon_foot(footer, warn)}</div>', x, y, scale, module,
                      hidden)
    return html.replace("transform-origin:0 0", f"transform-origin:0 0;height:{height}px", 1)


def quality(valid):
    return T("MON_QUALITY", 0.2, valid)


def category(value, key):
    return T("TIP_TAGGED", value, T(key))


# ---- the Coach strip (UI/CoachStrip.lua, SPEC-04 §3.1) --------------------------------------------------------------

# The ability of a tip (M16.4, M17.4): the game draws the ability's own icon with its cooldown. Its art is the game's, so
# here it is a plain stand-in: a rounded square in a colour of the kind with a simple original glyph, never a copy.
TOOL_GLYPHS = {
    "interrupt": ("#5B3A1E", '<path d="M13.5 2 5 13.5h6L9.5 22 19 9.5h-6.2z" fill="#F4D58A"/>'),
    "control": ("#2E2A5C", '<circle cx="12" cy="12" r="7.5" fill="none" stroke="#C9B8FF" stroke-width="2.4" '
                'stroke-dasharray="11 4"/><circle cx="12" cy="12" r="2.6" fill="#C9B8FF"/>'),
    "weaken": ("#4A2230", '<path d="M12 3 20 6v6c0 4.5-3.4 7.7-8 9-4.6-1.3-8-4.5-8-9V6z" fill="#E7A0A8"/>'
               '<path d="M12 8v8M8.5 12.5 12 16l3.5-3.5" stroke="#4A2230" stroke-width="2.2" fill="none" '
               'stroke-linecap="round" stroke-linejoin="round"/>'),
    "taunt": ("#5C2418", '<path d="M12 2.5 14.2 8l5.8-.8-3.6 4.6L20 16.5l-5.7-1.2L12 21l-2.3-5.7L4 16.5l3.6-4.7L4 7.2 9.8 8z" '
              'fill="#F7B36B"/><path d="M12 8.5v4.5M12 15.6v.1" stroke="#5C2418" stroke-width="2.4" stroke-linecap="round"/>'),
}


def tool_icon(kind, size, cooldown=0.0):
    """The stand-in of an ability's icon, `cooldown` the share of the game's cooldown still to run (the swipe)."""
    back, glyph = TOOL_GLYPHS[kind]
    swipe = (f'<span style="position:absolute;inset:0;border-radius:inherit;background:conic-gradient(rgba(0,0,0,.62) '
             f'{cooldown * 360:.0f}deg, transparent 0)"></span>') if cooldown else ""
    return (f'<span style="position:relative;display:inline-block;flex:none;width:{size}px;height:{size}px;'
            f'border-radius:{max(2, size // 7)}px;background:radial-gradient(circle at 35% 30%, {back}, #0B0B10 120%);'
            f'box-shadow:inset 0 0 0 1px rgba(255,255,255,.18),0 0 0 1px rgba(0,0,0,.6);overflow:hidden">'
            f'<svg viewBox="0 0 24 24" width="{size}" height="{size}" style="display:block">{glyph}</svg>{swipe}</span>')


def strip(text, alert=None, pill=None, predicted=False, tool=None):
    """The Coach strip; `tool` (kind, name, cooldown): the tip's ability, its 14 pt icon and its name in `text-2` before
    the pill (UI/CoachStrip.lua PlaceTool)."""
    token = f"var(--state-{alert})" if alert else "var(--accent)"
    lead = badge(alert) if alert else f'<span class="coachicon">{icon("coach", 12)}</span>'
    extra = f'<span class="pred">{icon("predict")}</span>' if predicted else ""
    if tool:
        kind, name, cooldown = tool
        extra += (f'{tool_icon(kind, 14, cooldown)}<span style="color:var(--text-2);white-space:nowrap;max-width:110px;'
                  f'overflow:hidden;text-overflow:ellipsis">{esc(name)}</span>')
    extra += f'<span class="pill">{esc(T(pill))}</span>' if pill else ""
    return (f'<div class="strip"><span class="stripe" style="background:{token}"></span>{lead}'
            f'<span class="text">{esc(text)}</span>{extra}</div>')


def coach_dps(theme):
    rows = [mon_row(theme, BRAM, "warrior", "tank", "danger", 100, holder=True),
            mon_row(theme, T("UNIT_YOU"), "mage", "dps", "warning", 84, me=True, eta=4),
            mon_row(theme, KOR, "rogue", "dps", "safe", 49, trend="up"),
            mon_row(theme, SELA, "priest", "healer", "safe", 12, trend="flat")]
    body = (mon_head("Gorrak", T("MON_CLASS_BOSS"), "warning", T("MON_TANK", BRAM), "+16")
            + strip(T("COACH_RISING"), pill="CONF_PILL_MEDIUM", predicted=True) + mon_list(rows))
    lines = [T("COACH_RISING"), T("STRIP_WHY", T("COACH_WHY_TREND", DANGER, 4, T("CONF_MEDIUM"))),
             tip_note(T("STRIP_BASIS", T("CAT_PREDICTED"), T("CONF_MEDIUM"))), tip_note(T("STRIP_ADVICE")),
             tip_note(T("STRIP_SINCE", 1))]
    return mon_window(theme, "live", body, quality(100)) + tip(lines, 190)


def coach_tank(theme):
    rows = [mon_row(theme, T("UNIT_YOU"), "warrior", "tank", "safe", 100, holder=True, me=True),
            mon_row(theme, KOR, "rogue", "dps", "safe", 71, eta=6),
            mon_row(theme, SELA, "priest", "healer", "safe", 15, trend="flat")]
    body = (mon_head("Gorrak", T("MON_CLASS_BOSS"), "safe", T("MON_TANK", T("UNIT_YOU")), "+29")
            + strip(T("COACH_TANK_OVERTAKE", KOR, 6), pill="CONF_PILL_HIGH", predicted=True) + mon_list(rows))
    lines = [T("COACH_TANK_OVERTAKE", KOR, 6), T("STRIP_WHY", T("COACH_WHY_TREND_OTHER", 4.8, T("CONF_HIGH"))),
             tip_note(T("STRIP_BASIS", T("CAT_PREDICTED"), T("CONF_HIGH"))), tip_note(T("STRIP_ADVICE")),
             tip_note(T("STRIP_SINCE", 2))]
    return mon_window(theme, "live", body, quality(100)) + tip(lines, 190)


def coach_unknown(theme):
    body = (mon_head("Gorrak", T("MON_CLASS_BOSS"), "unknown", T("MON_TANK_UNKNOWN"), holder=False)
            + strip(T("COACH_INSUFFICIENT"))
            + f'<div class="mmsg">{esc(T("MON_UNAVAILABLE"))}<small>{esc(T("WHY_SECRET"))}</small></div>')
    lines = [T("COACH_INSUFFICIENT"), T("STRIP_WHY", T("WHY_SECRET")), tip_note(T("STRIP_ADVICE")),
             tip_note(T("STRIP_SINCE", 3))]
    return mon_window(theme, "unavailable", body, quality(0), True) + tip(lines, 190)


def coach_hypothesis(theme):
    """A role signal of M12 (SPEC-04 §8.5): the player's own drop in the form scaled, a hypothesis: the strip has neither
    the prediction mark nor a confidence pill, and the tooltip says the basis is a hypothesis and the cause is not known."""
    rows = [mon_row(theme, BRAM, "warrior", "tank", "danger", 100, holder=True),
            mon_row(theme, KOR, "rogue", "dps", "safe", 52, trend="flat"),
            mon_row(theme, T("UNIT_YOU"), "mage", "dps", "safe", 41, me=True),
            mon_row(theme, SELA, "priest", "healer", "safe", 12, trend="flat")]
    body = (mon_head("Gorrak", T("MON_CLASS_BOSS"), "safe", T("MON_TANK", BRAM), "+48")
            + strip(T("COACH_DROP", 90, 41)) + mon_list(rows))
    lines = [T("COACH_DROP", 90, 41), T("STRIP_WHY", T("COACH_WHY_DROP", 49, 0.5)),
             tip_note(T("STRIP_BASIS_ONLY", T("CAT_HYPOTHESIS"))), tip_note(T("STRIP_ADVICE")),
             tip_note(T("STRIP_SINCE", 2))]
    return mon_window(theme, "live", body, quality(100)) + tip(lines, 190)


def coach_tool(theme):
    """Class-aware advice (M16.4): a warrior tank has lost the mob to a damage dealer; the strip names the game's ability
    the character knows, its icon with the cooldown, and the tooltip ends with the tool's lines."""
    rows = [mon_row(theme, KOR, "rogue", "dps", "danger", 100, holder=True),
            mon_row(theme, T("UNIT_YOU"), "warrior", "tank", "danger", 96, me=True, trend="flat"),
            mon_row(theme, LIO, "mage", "dps", "safe", 41, trend="up"),
            mon_row(theme, SELA, "priest", "healer", "safe", 22, trend="flat")]
    body = (mon_head("Gorrak", T("MON_CLASS_BOSS"), "danger", T("MON_TANK", KOR), "-4")
            + strip(T("COACH_TANK_LOST", KOR), pill="CONF_PILL_HIGH", tool=("taunt", "Taunt", 0)) + mon_list(rows))
    lines = [T("COACH_TANK_LOST", KOR), T("STRIP_WHY", T("COACH_WHY_HOLDER", KOR)),
             tip_note(T("STRIP_BASIS", T("CAT_DETECTED"), T("CONF_HIGH"))), tip_note(T("STRIP_ADVICE")),
             tip_note(T("STRIP_SINCE", 0)), T("COACH_TOOL_TAUNT", "Taunt"),
             tip_note(T("COACH_TOOL_BASIS", T("COACH_TOOL_KIND_TAUNT"), T("CAT_DETECTED"))), T("COACH_TOOL_READY"),
             tip_note(T("COACH_TOOL_NOT_KNOWN"))]
    return mon_window(theme, "live", body, quality(100)) + tip(lines, 150)


def coach_tactic(theme):
    """Tactical advice (M17.4, rule X1): a mob of the pull is casting and the warrior knows an interrupt; the cooldown of
    the game sweeps the icon. The tooltip says whether the cast can be interrupted and that immunity is not known."""
    rows = [mon_row(theme, BRAM, "warrior", "tank", "safe", 100, holder=True),
            mon_row(theme, T("UNIT_YOU"), "warrior", "dps", "safe", 63, me=True, trend="up"),
            mon_row(theme, KOR, "rogue", "dps", "safe", 52, trend="flat"),
            mon_row(theme, SELA, "priest", "healer", "safe", 18, trend="flat")]
    body = (mon_head("Gorrak", T("MON_CLASS_BOSS"), "safe", T("MON_TANK", BRAM), "+37")
            + strip(T("COACH_TACTIC_INTERRUPT"), tool=("interrupt", "Pummel", 0)) + mon_list(rows))
    lines = [T("COACH_TACTIC_INTERRUPT"), T("STRIP_WHY", T("COACH_WHY_CASTING")), tip_note(T("STRIP_ADVICE")),
             tip_note(T("STRIP_SINCE", 0)), T("COACH_TACTIC_INTERRUPTIBLE"), T("COACH_TACTIC_IMMUNE_UNKNOWN"),
             T("COACH_TOOL_INTERRUPT", "Pummel"),
             tip_note(T("COACH_TOOL_BASIS", T("COACH_TOOL_KIND_INTERRUPT"), T("CAT_DETECTED"))), T("COACH_TOOL_READY"),
             tip_note(T("COACH_TOOL_NOT_KNOWN"))]
    return mon_window(theme, "live", body, quality(100)) + tip(lines, 150)


def alert_danger(theme):
    rows = [mon_row(theme, BRAM, "warrior", "tank", "danger", 100, holder=True),
            mon_row(theme, T("UNIT_YOU"), "mage", "dps", "danger", 97, me=True, trend="up"),
            mon_row(theme, KOR, "rogue", "dps", "safe", 49, trend="up"),
            mon_row(theme, SELA, "priest", "healer", "safe", 12, trend="flat")]
    body = (mon_head("Gorrak", T("MON_CLASS_BOSS"), "danger", T("MON_TANK", BRAM), "+3")
            + strip(T("ALERT_DANGER", 97), alert="danger") + mon_list(rows))
    lines = [T("ALERT_DANGER", 97), T("STRIP_WHY", T("ALERT_WHY_P_DANGER", DANGER)),
             tip_note(T("STRIP_BASIS", T("CAT_DETECTED"), T("CONF_HIGH"))), tip_note(T("STRIP_ALERT")),
             tip_note(T("STRIP_SINCE", 0))]
    window_html = mon_window(theme, "live", body, quality(100)).replace('<div class="win compact',
                                                                       '<div class="win flash compact', 1)
    return window_html + tip(lines, 190)


def alert_muted(theme):
    rows = [mon_row(theme, BRAM, "warrior", "tank", "danger", 100, holder=True),
            mon_row(theme, T("UNIT_YOU"), "mage", "dps", "warning", 84, me=True, trend="up"),
            mon_row(theme, KOR, "rogue", "dps", "safe", 49, trend="up"),
            mon_row(theme, SELA, "priest", "healer", "safe", 12, trend="flat")]
    note_strip = (f'<div class="strip"><span class="text" style="color:var(--text-2)">{esc(T("STRIP_MUTED"))}</span>'
                  f'<span class="pred">{icon("mute")}</span></div>')
    body = (mon_head("Gorrak", T("MON_CLASS_BOSS"), "warning", T("MON_TANK", BRAM), "+16")
            + note_strip + mon_list(rows))
    return mon_window(theme, "live", body, quality(100)) + tip([tip_note(T("STRIP_TIP_MUTED"))], 190)


def monitor_values(theme):
    rows = [mon_row(theme, BRAM, "warrior", "tank", "danger", 100, holder=True),
            mon_row(theme, KOR, "rogue", "dps", "danger", 97, trend="up"),
            mon_row(theme, T("UNIT_YOU"), "mage", "dps", "warning", 84, me=True, eta=2),
            mon_row(theme, SELA, "priest", "healer", "safe", 12, trend="flat")]
    body = (mon_head("Gorrak", T("MON_CLASS_BOSS"), "warning", T("MON_TANK", BRAM), "+16")
            + mon_list(rows))
    lines = [T("UNIT_YOU"), tip_kind(T("TIP_STATE", T("STATE_WARNING"), T("CAT_CALCULATED")), "warning"),
             T("TIP_SCALED", category("84 %", "CAT_DETECTED")), T("TIP_MARGIN", category("+16", "CAT_CALCULATED")),
             T("TIP_TREND", category(T("TIP_TREND_VALUE", 6.2, T("CONF_MEDIUM"), 9), "CAT_ESTIMATED")),
             T("TIP_PREDICTION", category(T("TIP_PREDICTED_AGGRO", 2), "CAT_PREDICTED")), tip_note(T("TIP_READ", 0.2)),
             tip_note(T("TIP_MODE", T("MODULE_LIVE")))]
    return mon_window(theme, "live", body, quality(100)) + tip(lines, 170)


def monitor_tank(theme):
    rows = [mon_row(theme, T("UNIT_YOU"), "warrior", "tank", "safe", 100, holder=True, me=True),
            mon_row(theme, KOR, "rogue", "dps", "safe", 70, trend="up"),
            mon_row(theme, SELA, "priest", "healer", "safe", 15, trend="flat")]
    body = mon_head("Gorrak", T("MON_CLASS_BOSS"), "safe", T("MON_TANK", T("UNIT_YOU")), "+30") + mon_list(rows)
    return mon_window(theme, "live", body, quality(100), alone=True)


def monitor_state(theme):
    rows = [mon_row(theme, BRAM, "warrior", "tank", "safe", holder=True, state_only=True),
            mon_row(theme, KOR, "rogue", "dps", "warning", state_only=True),
            mon_row(theme, T("UNIT_YOU"), "mage", "dps", "safe", me=True, state_only=True),
            mon_row(theme, SELA, "priest", "healer", "safe", state_only=True)]
    body = (mon_head("Gorrak", T("MON_CLASS_BOSS"), "safe", T("MON_TANK", BRAM), T("MON_DASH"))
            + mon_list(rows))
    lines = [KOR, tip_kind(T("TIP_STATE", T("STATE_WARNING"), T("CAT_DETECTED")), "warning"), tip_note(T("TIP_STATE_ONLY")),
             tip_note(T("TIP_GAME_STATE")), T("TIP_SCALED", T("WHY_STATE_ONLY")), tip_note(T("TIP_MODE", T("MODULE_STATE")))]
    return mon_window(theme, "state", body, T("MON_QUALITY_STATE", 0.2, 100)) + tip(lines, 220)


def monitor_unknown(theme):
    body = (mon_head("Gorrak", T("MON_CLASS_BOSS"), "unknown", T("MON_TANK_UNKNOWN"), holder=False)
            + f'<div class="mmsg">{esc(T("MON_UNAVAILABLE"))}<small>{esc(T("WHY_SECRET"))}</small></div>')
    lines = ["Gorrak", T("TIP_STATE_UNKNOWN", T("STATE_UNKNOWN")), T("WHY_SECRET"), T("MON_TANK_UNKNOWN"),
             T("WHY_TANK_UNKNOWN")]
    return mon_window(theme, "unavailable", body, quality(0), True) + tip(lines, 190)


def monitor_no_target(theme):
    body = (mon_head(T("MON_NO_TARGET"))
            + f'<div class="mmsg">{esc(T("MON_NO_TARGET_HINT"))}</div>')
    return mon_window(theme, "idle", body, alone=True)


def monitor_demo(theme):
    rows = [mon_row(theme, "Brannok", "warrior", "tank", "safe", 100, holder=True),
            mon_row(theme, T("UNIT_YOU"), "mage", "dps", "warning", 78, me=True, eta=4),
            mon_row(theme, KOR, "rogue", "dps", "safe", 49, trend="up"),
            mon_row(theme, SELA, "priest", "healer", "safe", 12, trend="flat")]
    body = (mon_head(T("DEMO_MOB"), T("MON_CLASS_ELITE"), "warning", T("MON_TANK", "Brannok"), "+22")
            + mon_list(rows))
    lines = ["Brannok", tip_note(T("MON_DEMO_TIP")), tip_kind(T("TIP_STATE", T("STATE_SAFE"), T("CAT_CALCULATED")), "safe"),
             T("TIP_HOLDS")]
    return mon_window(theme, "demo", body, T("MON_DEMO"), True) + tip(lines, 170)


# The heat of the monitor rows (M8.3, SPEC-07 §3.2, ui-style §3.8): steps 4 to 1 (.18, .14, .10, .06; nothing on SAFE
# below 50 % nor on UNKNOWN); the badge keeps its icon and word.
def monitor_heat(theme):
    rows = [mon_row(theme, BRAM, "warrior", "tank", "danger", 100, holder=True, heat=0.18),
            mon_row(theme, KOR, "rogue", "dps", "danger", 97, trend="up", heat=0.18),
            mon_row(theme, T("UNIT_YOU"), "mage", "dps", "warning", 88, me=True, trend="up", heat=0.14),
            mon_row(theme, LIO, "priest", "dps", "warning", 83, trend="flat", heat=0.10),
            mon_row(theme, SELA, "priest", "healer", "safe", 61, trend="flat", heat=0.06)]
    body = (mon_head("Gorrak", T("MON_CLASS_BOSS"), "warning", T("MON_TANK", BRAM), "+12")
            + mon_list(rows))
    return mon_window(theme, "live", body, quality(100), alone=True)


# The colour-blind palettes (M8.4, ui-style §4.4): the monitor with the values of the preview `monitor-values`.
def monitor_redgreen(theme):
    return lib.painted("redgreen", monitor_values(theme), theme)


def monitor_blueyellow(theme):
    return lib.painted("blueyellow", monitor_values(theme), theme)


# Zero-clutter (M9.3, SPEC-03 §7.3-§7.5): the minimal combat view has no tabs, no list header and no footer, and the eye
# button stands left of the lock. Title 28, margins 6, header 34, the pull bar, the strip and the rows (three at least).
def minimal_window(theme, body):
    rows = body.count('class="mrow')
    height = 28 + 6 + 34 + 20 * max(3, rows)
    height += 18 if 'class="strip"' in body else 0
    height += 20 if 'class="pull"' in body else 0
    height = max(140, height)
    hidden = lib.title_hidden(T(lib.MODULE["live"][0]), True)   # with the eye button there is less room
    x, y = place(height)
    html = lib.window(theme, "monitor", f'<div class="mon" style="top:32px">{body}</div>', x, y, 2.0, "live",
                      hidden, eye=icon("eye", 16))
    start = html.index('<div class="tabs">')
    html = html[:start] + html[html.index("</div>", start) + len("</div>"):]
    html = html.replace(lib.GRIP, "")       # drawn only under the pointer while the footer is out
    return html.replace("transform-origin:0 0", f"transform-origin:0 0;height:{height}px", 1)


def monitor_minimal(theme):
    rows = [mon_row(theme, BRAM, "warrior", "tank", "safe", 100, holder=True),
            mon_row(theme, T("UNIT_YOU"), "mage", "dps", "warning", 84, me=True, eta=4),
            mon_row(theme, KOR, "rogue", "dps", "safe", 49, trend="up"),
            mon_row(theme, SELA, "priest", "healer", "unknown", state_only=True)]
    body = (mon_head("Gorrak", T("MON_CLASS_BOSS"), "warning", T("MON_TANK", BRAM), "+16")
            + pull_bar(4, "safe", T("FOCUS_ALL_SAFE")) + strip(T("COACH_RISING"), pill="CONF_PILL_MEDIUM", predicted=True)
            + "".join(rows))
    lines = [SELA, T("TIP_STATE_UNKNOWN", T("STATE_UNKNOWN")), T("WHY_SECRET"), tip_note(T("TIP_MODE", T("MODULE_LIVE")))]
    return minimal_window(theme, body) + tip(lines, 190)


def monitor_minimal_solo(theme):
    rows = [mon_row(theme, T("UNIT_YOU"), "warrior", "tank", "safe", 100, holder=True, me=True)]
    body = mon_head("Gorrak", T("MON_CLASS_ELITE"), "safe", T("MON_TANK", T("UNIT_YOU")), T("MON_DASH")) + "".join(rows)
    lines = [T("CLUTTER_TIP_TITLE"), T("CLUTTER_TIP_MINIMAL"), T("CLUTTER_TIP_SOLO"), T("CLUTTER_TIP_STRIP"),
             tip_note(T("CLUTTER_TIP_CLICK")), tip_note(T("CLUTTER_TIP_SETTINGS"))]
    return minimal_window(theme, body) + tip(lines, 110)


def pager(on):
    return f'<div class="pager">{seg([T("PAGE_SETTINGS"), T("PAGE_ABOUT")], on)}</div>'


# The Settings window at its narrowest columns (one column of cards), here 560 x 520.
def page(theme, selected, cards, x, scroll=0):
    body = (f'<div class="page">{pager(selected)}<div class="scroll"><div class="column" style="margin-top:-{scroll}px">'
            f'{"".join(cards)}</div></div></div>')
    return lib.settings_window(theme, body, x, TOP)


# The Settings window in two columns, at its size on a 1365 x 768 screen (55 % x 70 %: 751 x 538).
def columns_window(theme, left, right, x, y, scale):
    body = (f'<div class="page">{pager(0)}<div class="scroll"><div class="cols"><div class="column">{"".join(left)}</div>'
            f'<div class="column">{"".join(right)}</div></div></div></div>')
    return lib.settings_window(theme, body, x, y, 751, 538, scale)


def settings_cards(theme, narrow=False):
    appearance = card(T("SET_APPEARANCE"),
                      theme_rows(theme, 0)
                      + row(T("SET_EFFECTS"), switch(True)) + note(T("SET_EFFECTS_NOTE"))
                      + row(T("SET_ANIMATIONS"), switch(True))
                      + row(T("SET_FONT"), seg([T("SET_FONT_ADDON"), T("SET_FONT_GAME")], 0))
                      + note(T("SET_FONT_NOTE")))
    language = card(T("SET_LANGUAGE"),
                    seg([T("LANGUAGE_AUTO"), "English", "Italiano"], 0, "margin-top:12px")   # each file's LANGUAGE_NAME
                    + note(T("SET_LANGUAGE_NOTE"), "margin-top:8px") + button(T("SET_RELOAD"), "primary off"))
    window_card = card(T("SET_WINDOW"),
                       row(T("SET_LOCK"), switch(False))
                       + row(T("SET_SCALE"), lib.slider((100 - 50) / 150, T("SET_PERCENT", 100)), narrow)
                       + row(T("SET_AUTO_HEIGHT"), switch(True)) + note(T("SET_AUTO_HEIGHT_NOTE"))
                       + row(T("SET_MAX_ROWS"), lib.slider((10 - 3) / 22, "10"), narrow) + note(T("SET_MAX_ROWS_NOTE"))
                       + row(T("SET_MINIMAP"), switch(True)) + button(T("SET_RESET_WINDOW")))
    reset = card(T("SET_RESET"), f'<div class="body">{esc(T("SET_RESET_TEXT"))}</div>'
                 + button(T("SET_RESET_BUTTON"), "wide"))
    return [appearance, language, window_card, reset]


def theme_rows(theme, active):
    """Theme and *Active controls* (`active`: 0 the theme's colour, 1 teal)."""
    return (row(T("SET_THEME"), seg([T("THEME_NEBULA"), T("THEME_AURORA"), T("THEME_WARDEN")], THEMES.index(theme)))
            + row(T("SET_ACTIVE"), seg([T("ACTIVE_THEME"), T("ACTIVE_TEAL")], active)) + note(T("SET_ACTIVE_NOTE")))


# The Appearance card with the accessibility switch on (UI/Settings.lua, M8.4): Colours with the preview of the four
# badges and Marks, under the theme. `chosen` is the palette in use (0 standard, 1 red-green).
def appearance_card(theme, chosen):
    badges = "".join(f'<span style="display:inline-flex">{badge(state, True)}</span>'.replace("badge large", "badge")
                     for state in ("safe", "warning", "danger", "unknown"))
    return card(T("SET_APPEARANCE"),
                theme_rows(theme, 0)
                + f'<div class="label">{esc(T("SET_COLOURS"))}</div>'
                + seg([T("PALETTE_STANDARD"), T("PALETTE_REDGREEN"), T("PALETTE_BLUEYELLOW")], chosen,
                      "margin-top:8px")
                + f'<div style="display:flex;gap:6px;margin-top:8px">{badges}</div>'
                + note(T("SET_COLOURS_NOTE"), "margin-top:4px")
                + f'<div class="label">{esc(T("SET_MARKS"))}</div>'
                + seg([T("MARK_MODE_BOTH"), T("MARK_MODE_TEXT"), T("MARK_MODE_ICONS")], 0, "margin-top:8px")
                + note(T("SET_MARKS_NOTE"), "margin-top:4px")
                + row(T("SET_EFFECTS"), switch(True)) + note(T("SET_EFFECTS_NOTE"))
                + row(T("SET_ANIMATIONS"), switch(True)))


def settings_appearance(theme):
    left = page(theme, 0, [appearance_card(theme, 0)], LEFT)
    right = page(theme, 0, [appearance_card(theme, 1)], RIGHT)
    return left + lib.painted("redgreen", right, theme)


# The colour of what is on (ADR 0032): the same two cards with *Theme colour*, the default, and with *Teal*. Every kind of
# control that shows it: a switch, the chosen segment and a slider.
def settings_active_colour(theme):
    def cards(chosen):
        return [card(T("SET_APPEARANCE"), theme_rows(theme, chosen) + row(T("SET_EFFECTS"), switch(True))
                     + note(T("SET_EFFECTS_NOTE")) + row(T("SET_ANIMATIONS"), switch(False))),
                card(T("SET_MONITOR"), row(T("SET_WARNING"), lib.slider((WARNING - 50) / 45, T("SET_PERCENT", WARNING)))
                     + row(T("SET_SORT"), select(T("SORT_RELATIVE"))) + row(T("SET_PIN_SELF"), switch(False))
                     + row(T("SET_FOLLOW"), switch(True)) + button(T("SET_DEMO_START"), "mid"))]
    return (page(theme, 0, cards(0), LEFT)
            + f'<div style="{lib.active("teal")}">{page(theme, 0, cards(1), RIGHT)}</div>')


# The Monitor card of Settings (M2.6, with the `monitor` switch on) and the Reset card below it.
def monitor_card():
    def slide(label, low, high, value, text, first=False):
        return row(T(label), lib.slider((value - low) / (high - low), text))

    inner = (slide("SET_WARNING", 50, 95, WARNING, T("SET_PERCENT", WARNING))
             + slide("SET_DANGER", 60, 100, DANGER, T("SET_PERCENT", DANGER)) + note(T("SET_THRESHOLDS_NOTE", 5))
             + slide("SET_RATE", 2, 10, 5, T("SET_HERTZ", 5)) + note(T("SET_RATE_NOTE"))
             + slide("SET_MAX_UNITS", 5, 40, 40, "40") + note(T("SET_MAX_UNITS_NOTE"))
             + f'<div class="row"><b>{esc(T("SET_SHOW"))}</b></div>'
             + seg([T("SHOW_AUTO"), T("SHOW_ALWAYS"), T("SHOW_MANUAL")], 0, "margin-top:4px")
             + note(T("SET_SHOW_NOTE", 10), "margin-top:8px")
             + row(T("SET_SORT"), select(T("SORT_RELATIVE"))) + row(T("SET_PIN_SELF"), switch(False))
             + row(T("SET_FOLLOW"), switch(True)) + note(T("SET_FOLLOW_NOTE"))
             + note(T("SET_DEMO_NOTE"), "margin-top:12px;color:var(--text-2)")
             + button(T("SET_DEMO_START"), "mid", "margin-top:8px"))
    return card(T("SET_MONITOR"), inner)


def settings_monitor(theme):
    reset = card(T("SET_RESET"), f'<div class="body">{esc(T("SET_RESET_TEXT_MONITOR"))}</div>'
                 + button(T("SET_RESET_BUTTON"), "wide"))
    cards = [monitor_card(), reset]
    return page(theme, 0, cards, LEFT) + page(theme, 0, cards, RIGHT, 330)


# The Alerts card of Settings (M3.5, with the `alerts` and `coach` switches on), with the note of the game's own threat
# warning, and the Reset card below it.
def alerts_card():
    inner = (row(T("SET_ALERTS_ENABLED"), switch(True)) + row(T("SET_ALERTS_WINDOW"), switch(True))
             + row(T("SET_ALERTS_VISUAL"), switch(True)) + row(T("SET_ALERTS_SOUND"), switch(False))
             + note(T("SET_ALERTS_SOUND_NOTE"))
             + row(T("SET_ALERTS_COOLDOWN"), lib.slider((8 - 3) / 27, T("SET_SECONDS", 8)))
             + note(T("SET_ALERTS_COOLDOWN_NOTE"))
             + f'<div class="row"><b>{esc(T("SET_ALERTS_OTHERS"))}</b></div>'
             + seg([T("SET_OTHERS_TANK"), T("SET_OTHERS_ALWAYS"), T("SET_OTHERS_NEVER")], 0, "margin-top:4px")
             + row(T("SET_ALERTS_PET"), switch(True))
             + note(T("SET_ALERTS_THRESHOLDS", WARNING, DANGER), "margin-top:12px;color:var(--text-2)")
             + button(T("SET_ALERTS_TO_MONITOR"), "wide", "margin-top:8px")
             + note(T("SET_ALERTS_NATIVE"), "margin-top:12px;color:var(--warn)")
             + row(T("SET_COACH"), switch(True)))
    return card(T("SET_ALERTS"), inner)


def settings_alerts(theme):
    reset = card(T("SET_RESET"), f'<div class="body">{esc(T("SET_RESET_TEXT_ALERTS"))}</div>'
                 + button(T("SET_RESET_BUTTON"), "wide"))
    cards = [alerts_card(), reset]
    return page(theme, 0, cards, LEFT) + page(theme, 0, cards, RIGHT, 330)


# The Signals card of Settings (M12.4, with the `rolesignals` switch on): the three switches with the role each serves, the
# note about what cannot be detected, and the line that says what a signal needs (left: the Dungeon Focus and
# Time-to-Pull are on; right: Time-to-Pull is off, so another mob cannot change hands).
def signals_card(pull):
    inner = (row(T("SET_SIGNALS_OTHERMOB"), switch(True))
             + ("" if pull else note(T("SET_SIGNALS_NEEDS_PULL")))
             + row(T("SET_SIGNALS_SPREAD"), switch(True))
             + row(T("SET_SIGNALS_DROP"), switch(True))
             + note(T("SET_SIGNALS_NOTE"), "margin-top:12px"))
    return card(T("SET_SIGNALS"), inner)


def settings_signals(theme):
    reset = card(T("SET_RESET"), f'<div class="body">{esc(T("SET_RESET_TEXT_ALERTS"))}</div>'
                 + button(T("SET_RESET_BUTTON"), "wide"))
    return page(theme, 0, [signals_card(True), reset], LEFT) + page(theme, 0, [signals_card(False), reset], RIGHT)


# The Advice card of Settings (M16.5, with the `classadvice` switch on): class-aware advice, one switch per kind of tool
# with the role that sees it, the note and what the ability book knows (left: two tools; right: none).
def advice_card(known):
    """The Advice card (UI/Settings.lua buildAdvice): with the `tactics` switch on (v0.17.0) the *Tactical advice* group
    follows, one switch per rule (Core/Config.lua TACTICS_DEFAULTS, all on); the note about enemy buffs shows while the
    game's answer is not known (P16)."""
    inner = (row(T("SET_ADVICE_ENABLED"), switch(True))
             + "".join(row(T("SET_ADVICE_" + k), switch(True)) for k in ("DROP", "LOWER", "TAUNT", "PROTECT"))
             + note(T("SET_ADVICE_NOTE"), "margin-top:12px")
             + f'<h2 style="margin-top:12px">{esc(T("SET_TACTICS"))}</h2>'
             + row(T("SET_TACTICS_ENABLED"), switch(True))
             + "".join(row(T("SET_TACTICS_" + k), switch(True))
                       for k in ("INTERRUPT", "CONTROL", "WEAKEN", "STRIP", "TOTANK"))
             + note(T("SET_TACTICS_NEEDS_AURAS"))
             + note(T("SET_TACTICS_NOTE"), "margin-top:8px") + note(T("SET_TACTICS_PLATES"))
             + note(T("SET_ADVICE_KNOWN", 2) if known else T("SET_ADVICE_NONE"), "margin-top:8px;color:var(--text-2)"))
    return card(T("SET_ADVICE"), inner)


def settings_advice(theme):
    reset = card(T("SET_RESET"), f'<div class="body">{esc(T("SET_RESET_TEXT_ALERTS"))}</div>'
                 + button(T("SET_RESET_BUTTON"), "wide"))
    return page(theme, 0, [advice_card(True), reset], LEFT) + page(theme, 0, [advice_card(False), reset], RIGHT, 250)


# The Combat view card of Settings (M9.4, with the `zeroclutter` switch on), for a player alone: the top of the card and
# the page scrolled to what the Smart rules do now.
def combat_view_card():
    def smart(name, off=""):
        return row(T(name), seg([T("VIEW_PART_AUTO"), T("VIEW_PART_ALWAYS")], 0, off))

    now = T("VIEW_NOW", T("VIEW_NOW_SOLO"), T("VIEW_NOW_NO_BAR"), T("VIEW_NOW_STRIP_QUIET"))
    inner = (row(T("SET_VIEW_SHOW"), select(T("SHOW_COMBAT"))) + note(T("SET_VIEW_SHOW_NOTE_COMBAT"))
             + row(T("SET_VIEW_DELAY"), lib.slider(10 / 60, T("SET_SECONDS", 10)))
             + row(T("SET_VIEW_MINIMAL"), switch(True)) + note(T("SET_VIEW_MINIMAL_NOTE"))
             + smart("SET_VIEW_FOCUS") + smart("SET_VIEW_STRIP")
             + note(now, "margin-top:12px;color:var(--text-2)")
             + note(T("SET_VIEW_PROFILE_NOTE"), "margin-top:8px"))
    return card(T("SET_VIEW"), inner)


def settings_combat_view(theme):
    reset = card(T("SET_RESET"), f'<div class="body">{esc(T("SET_RESET_TEXT_PROFILES"))}</div>'
                 + button(T("SET_RESET_BUTTON"), "wide"))
    cards = [combat_view_card(), reset]
    return page(theme, 0, cards, LEFT) + page(theme, 0, cards, RIGHT, 170)


# The Plateswarden card of Settings (M14.7, behind the `plates` switch). Left: the card with the module loaded and the
# enemy nameplates of the game off; right: the module unticked in the AddOns list.
def glossary():
    """The glossary of the call icons in the card (UI/Settings.lua glossary): 14 pt icons in their colours, the names in
    `Small`, in as many columns of the widest name as the card has room for (480 points here)."""
    ids = lib.sheet_names("callIcons")
    colours = lib.call_colours("standard")
    names = [T("CALL_ICON_" + i.upper()) for i in ids]
    cell = 14 + 6 + max(len(n) for n in names) * 6.2 + 12
    columns = max(1, int((480 + 12) // cell))
    items = "".join(f'<span style="display:flex;align-items:center;gap:6px;height:18px;font:400 11px/1 Outfit,sans-serif">'
                    f'{_call_icon(i, 14, colours[name])}{esc(names[i])}</span>' for i, name in enumerate(ids))
    return (f'<div style="display:grid;grid-template-columns:repeat({columns},{cell - 12:.0f}px);column-gap:12px;'
            f'margin-top:4px">{items}</div>')


def plates_card(why=None):
    """The Plateswarden card (UI/Settings.lua buildPlates) with the defaults of Core/Config.lua PLATES_DEFAULTS and the
    `platethreat`, `callicons` and proximity switches on, Vigilwarden loaded; the enemy nameplates of the game off, so the key's line is the warning.
    `why`: the locale key of the reason under the glossary when there is no call icon."""
    inner = (row(T("PLATES_ENABLED"), switch(True)) + row(T("PLATES_CAST"), switch(True))
             + row(T("PLATES_SCALE"), lib.slider((100 - 50) / 150, T("SET_PERCENT", 100)))
             + row(T("PLATES_LEVEL"), switch(True))
             + row(T("PLATES_RISK_COLOUR"), switch(False)) + note(T("PLATES_RISK_COLOUR_NOTE"))
             + row(T("PLATES_COMPACT"), switch(False)) + note(T("PLATES_COMPACT_NOTE"))
             + row(T("PLATES_ADVICE"), switch(True)) + note(T("PLATES_ADVICE_NOTE"))
             + row(T("PLATES_CALL_ICONS"), switch(True)) + note(T("PLATES_CALL_ICONS_NOTE"))
             + row(T("PLATES_CALL_ICONS_WINDOW"), switch(True)) + note(T("PLATES_CALL_ICONS_WINDOW_NOTE"))
             + f'<div class="body" style="margin-top:12px;color:var(--text-1);font-weight:500">'
               f'{esc(T("PLATES_CALL_GLOSSARY"))}</div>' + glossary()
             + note(T("PLATES_CALL_GLOSSARY_NOTE"), "margin-top:4px")
             + (note(T(why), "margin-top:4px;color:var(--warn)") if why else "")
             + row(T("PLATES_VIGIL_MARK"), switch(False)) + note(T("PLATES_VIGIL_MARK_NOTE"))
             + note(T("PLATES_OFF_NOTE"), "margin-top:12px;color:var(--warn)")
             + note(T("PLATES_LIMITS"), "margin-top:8px"))
    return card(T("PLATES_TITLE"), inner)


def settings_plates(theme):
    missing = card(T("PLATES_TITLE"), '<div class="body" style="margin-top:8px">%s</div>'
                   % esc(T("CMD_PW_MISSING", "Azeroth Threatwarden: Plateswarden")))
    return page(theme, 0, [plates_card()], LEFT) + page(theme, 0, [missing], RIGHT)


# The call icons in the Plateswarden card (M18.6): the page scrolled to the two switches and the glossary; right, the
# reason shown under it while there is no known tank.
def settings_call_icons(theme):
    return (page(theme, 0, [plates_card()], LEFT, 250)
            + page(theme, 0, [plates_card("PLATES_CALL_WHY_NO_TANK")], RIGHT, 250))


# ---- the Reports tab (UI/Reports.lua). Invented data: the places, the players and the fights do not exist. -----------

def cat(kind, label=None):
    return f'<span class="cat {kind}">{esc(label or T("CAT_" + kind.upper()))}</span>'


def report_date(day, hour):
    pattern = T("REPORTS_DATE_FORMAT")
    return (pattern.replace("{Y}", "2026").replace("{m}", "11").replace("{d}", day).replace("{H}", hour[:2])
            .replace("{M}", hour[3:]))


# the icons of the four actions of a row (UI/ReportsTable.lua)
ROW_ICONS = {
    "book": '<path d="M4 5c3-1 5-1 8 1 3-2 5-2 8-1v14c-3-1-5-1-8 1-3-2-5-2-8-1zM12 6v14"/>',
    "play": '<path d="M7 4l13 8-13 8z" fill="currentColor" stroke="none"/>',
    "upload": '<path d="M12 16V4M7 9l5-5 5 5M4 17v3h16v-3"/>',
    "trash": '<path d="M4 7h16M9 7V4h6v3M6 7l1 13h10l1-13M10 11v5M14 11v5"/>',
}
# (day, hour, place, enemy, length, state, aggro, readable, badges); "" state: unknown
RECORDINGS = [
    ("26", "21:14", "Gloomhold", "Gorrak", "1:42", "warning", "1", "96", ()),
    ("26", "21:09", "Gloomhold", "Gloom whelp", "0:31", "safe", "0", "100", (("REPORTS_BADGE_CONTINUES", "detected"),)),
    ("26", "21:05", "Gloomhold", None, "0:18", "unknown", None, "0", (("REPORTS_BADGE_INTERRUPTED", "warn"),)),
    ("25", "22:40", "Frostpeak", "Old Skarn", "6:03", "danger", "3", "88", (("REPORTS_BADGE_LIMIT", "warn"),)),
    ("25", "22:31", "Frostpeak", None, "1:12", "safe", "0", "74", ()),
    ("24", "20:02", "Gloomhold", "Gorrak", "4:20", "warning", "1", "91", ()),
]


def table_columns(width):
    """The columns of a table `width` wide (UI/ReportsTable.lua): place and enemy join the first one under 640, the
    readable share goes under 460."""
    narrow, no_valid = width < 640, width < 460
    cols = [("when", "REPORTS_COL_WHEN", "1fr" if narrow else "150px")]
    if not narrow:
        cols += [("place", "REPORTS_COL_PLACE", "1fr"), ("enemy", "REPORTS_COL_ENEMY", "1fr")]
    cols += [("length", "ANALYTICS_COL_LENGTH", "36px" if narrow else "56px"),
             ("worst", "REPORTS_COL_WORST", "90px" if narrow else "108px"),
             ("aggro", "AGGROLOST_HEADING", "28px" if narrow else "90px")]
    if not no_valid:
        cols.append(("valid", "ANALYTICS_COL_READABLE", "64px"))
    return narrow, cols


def report_table(width, count=6, foot=True):
    narrow, cols = table_columns(width - 14)
    grid = " ".join(c[2] for c in cols) + " 140px"
    cell = 'style="white-space:nowrap;overflow:hidden;text-overflow:ellipsis"'
    line = f"display:grid;grid-template-columns:{grid};column-gap:8px;align-items:center;padding-left:6px"
    head = "".join(f'<span {cell}>{esc(T(key))}{" ▾" if name == "when" else ""}</span>' for name, key, _ in cols)
    head += f'<span style="text-align:right">{esc(T("REPORTS_COL_ACTIONS")) if not narrow else ""}</span>'
    out = [f'<div style="{line};height:32px;background:var(--surface-1);color:var(--text-2);margin-right:14px">{head}</div>']
    for day, hour, place, mob, length, state, aggro, valid, badges in RECORDINGS[:count]:
        date = report_date(day, hour).split(" ")[0]
        enemy = mob or T("REPORTS_HIDDEN")
        pills = "".join(f" {cat(kind, T(key))}" for key, kind in badges)
        parts = []
        for name, _, _ in cols:
            if name == "when":
                top = f"{hour} · {enemy}" if narrow else hour
                low = f"{date} · {place}" if narrow else date
                parts.append(f'<span {cell}><span style="display:block">{esc(top)}{pills if not narrow else ""}</span>'
                             f'<span style="display:block;color:var(--text-2)">{esc(low)}</span></span>')
            elif name == "place":
                parts.append(f"<span {cell}>{esc(place)}</span>")
            elif name == "enemy":
                parts.append(f'<span {cell} class="enemy"><span style="color:var(--text-2)">{esc(enemy)}</span></span>')
            elif name == "worst":
                if state == "unknown":
                    parts.append('<span><span class="badge" style="background:var(--surface-3);color:var(--text-2);'
                                 f'box-shadow:inset 0 0 0 1px var(--outline);font-size:12px;height:18px">{icon("state-unknown")}'
                                 f'{esc(T("STATE_UNKNOWN"))}</span></span>')
                else:
                    parts.append(f'<span><span class="badge" style="background:var(--state-{state});font-size:12px;'
                                 f'height:18px">{icon("state-" + state)}{esc(T(STATE_KEY[state]))}</span></span>')
            else:
                value = {"length": length, "aggro": aggro or "–",
                         "valid": T("REPORTS_NONE") if valid == "0" else T("ANALYTICS_PCT_WHOLE", int(valid))}[name]
                dim = ";color:var(--text-3)" if name == "aggro" and aggro is None else ""
                parts.append(f'<span style="font-family:\'JetBrains Mono\',monospace;white-space:nowrap{dim}">{esc(value)}</span>')
        icons = "".join(
            f'<span style="width:32px;height:32px;display:grid;place-items:center;margin-left:{8 if k == "trash" else 2}px">'
            f'{lib._svg(ROW_ICONS[k], 16)}</span>' for k in ("book", "play", "upload", "trash"))
        parts.append(f'<span style="display:flex;justify-content:flex-end">{icons}</span>')
        out.append(f'<div style="{line};height:44px;margin:0 14px 2px 0;border-bottom:1px solid var(--border-subtle)">'
                   + "".join(parts) + "</div>")
    if foot:
        out.append(f'<div style="color:var(--text-2);padding:4px 6px">{esc(T("REPORTS_SHOWN", 1, count, 12))}</div>')
        out.append('<div style="position:absolute;right:0;top:32px;width:10px;height:200px;border-radius:5px;'
                   'background:var(--surface-3)"><div style="width:10px;height:56px;border-radius:5px;'
                   'background:var(--outline)"></div></div>')
    return f'<div style="position:relative;font:400 12px/16px \'Outfit\',sans-serif">{"".join(out)}</div>'


def usage_line():
    text = T("REPORTS_USAGE", T("REPORTS_COUNT", 12), T("REPORTS_KB", 640), T("REPORTS_MB_WHOLE", 2))
    return f'<div class="usage">{esc(text)}{cat("estimated")}</div>'


def metric(key, kind, value, off=False):
    return (f'<div class="metric"><div class="head2"><span>{esc(T(key))}</span>{cat(kind)}</div>'
            f'<div class="val{" off" if off else ""}">{esc(value)}</div></div>')


def report_head(mob, headline=None):
    extra = f'<div class="body" style="color:var(--warn)">{esc(headline)}</div>' if headline else ""
    return card(None, f'<h2>{esc(mob)}</h2><div class="note">{esc(report_date("26", "21:14"))} · Gloomhold</div>{extra}'
                f'<div class="buttons">{button(T("REPORTS_DELETE"))}</div>')


def back_bar():
    """*All recordings*: the way from a report to the table, at its place."""
    return f'<div style="margin-top:6px">{button(T("REPORTS_BACK"), "", "margin-top:0")}</div>'


def report_page(theme, cards, x, scroll, module):
    body = (f'<div class="page">{usage_line()}{delete_all_button()}{back_bar()}'
            f'<div style="position:absolute;left:0;right:14px;top:66px;bottom:0;overflow:hidden">'
            f'<div class="column" style="margin-top:-{scroll}px">{"".join(cards)}</div></div></div>')
    return window(theme, "reports", body, x, TOP, module=module)


# the button style `danger` of UI/Widgets/Core.lua
DELETES = "background:var(--surface-1);border-color:var(--err);color:var(--err);"


def delete_all_button():
    return button(T("DELETE_ALL"), "", DELETES + "position:absolute;right:0;top:0;margin-top:0")


def delete_dialog(title, confirm):
    """UI/DeleteBox.lua: the veil over the window and the question, *Cancel* before the button that deletes."""
    note = T("DELETE_NOTE", T("REPORTS_KB", 640))
    return ('<div style="position:absolute;inset:0;background:color-mix(in srgb,var(--bg) 70%,transparent)">'
            '<div style="position:absolute;left:80px;top:160px;width:400px;height:176px;box-sizing:border-box;padding:20px;'
            'background:var(--surface-1);border:1px solid var(--border);border-radius:12px">'
            f'<h2 style="margin:0 0 8px">{esc(title)}</h2><div class="note">{esc(note)}</div>'
            '<div style="position:absolute;right:20px;bottom:20px;display:flex;gap:16px">'
            f'{button(T("DELETE_CANCEL"), "ghost")}{button(confirm, "", DELETES)}</div></div></div>')


def reports_delete(theme):
    page = f'<div class="page">{usage_line()}{delete_all_button()}<div style="margin-top:18px">{report_table(520, 5)}</div></div>'
    all_of_them = delete_dialog(T("DELETE_TITLE_ALL", 12), T("DELETE_CONFIRM_ALL", 12))
    one = delete_dialog(T("DELETE_TITLE_ONE", report_date("26", "21:14"), "1:42"), T("DELETE_CONFIRM_ONE"))
    return (window(theme, "reports", page + all_of_them, LEFT, TOP, module="idle")
            + window(theme, "reports", page + one, RIGHT, TOP, module="idle"))


def reports_list(theme):
    body = f'<div class="page">{usage_line()}{delete_all_button()}<div style="margin-top:18px">{report_table(920)}</div></div>'
    wide = window(theme, "reports", body, 120, TOP, module="idle")
    return wide.replace("transform-origin:0 0\">", "transform-origin:0 0;width:960px;height:560px\">", 1)


def reports_narrow(theme):
    body = f'<div class="page">{usage_line()}{delete_all_button()}<div style="margin-top:18px">{report_table(440, 5)}</div></div>'
    empty = (f'<div class="page"><div class="empty2"><h2>{esc(T("REPORTS_EMPTY"))}</h2>'
             f'<p>{esc(T("REPORTS_EMPTY_GROUP"))}</p></div></div>')
    narrow = window(theme, "reports", body, LEFT, TOP, module="idle")
    narrow = narrow.replace("transform-origin:0 0\">", "transform-origin:0 0;width:480px\">", 1)
    return narrow + window(theme, "reports", empty, RIGHT, TOP, module="idle")


def members_card(kind, na):
    """*Members*: one table, each value with the letter of its category; what nobody has is gathered below."""
    heads = ["EXPORT_COL_WARNING", "EXPORT_COL_DANGER", "EXPORT_COL_MAX", "EXPORT_COL_TAKEN", "EXPORT_COL_READABLE"]
    letter = {"detected": "ANALYTICS_MARK_DETECTED", "calculated": "ANALYTICS_MARK_CALCULATED",
              "estimated": "ANALYTICS_MARK_ESTIMATED"}

    def value(text, category):
        color = {"detected": "cat detected", "calculated": "", "estimated": "cat estimated"}[category]
        mark = esc(T(letter[category]))
        return f'<div style="white-space:nowrap">{esc(text)} <span style="color:var(--text-3)">{mark}</span></div>'

    if kind == "unknown":
        heads = [heads[4]]
        rows = [(T("UNIT_YOU"), T("ROLE_DAMAGER"), [[value(T("ANALYTICS_PCT_WHOLE", 0), "calculated")]]),
                (BRAM, T("ROLE_TANK"), [[value(T("ANALYTICS_PCT_WHOLE", 0), "calculated")]])]
    else:
        at_least = lambda t: T("REPORT_AT_LEAST", t)
        secs = lambda x: T("REPORT_SECONDS", x)
        peak = [value("96%", "detected")] if kind == "values" else [value("–", "detected")]
        rows = [(T("UNIT_YOU"), T("ROLE_DAMAGER"),
                 [[value(at_least("2"), "estimated"), value(secs(12.0), "estimated")], [value("0", "estimated")], peak,
                  [value("1", "detected")], [value(T("ANALYTICS_PCT_WHOLE", 96), "calculated")]]),
                (BRAM, T("ROLE_TANK"),
                 [[value("1", "estimated"), value(secs(4.0), "estimated")], [value("0", "estimated")], peak,
                  [value("0", "detected")], [value(T("ANALYTICS_PCT_WHOLE", 100), "calculated")]])]
    grid = "110px " + " ".join(["1fr"] * len(heads))
    line = f"display:grid;grid-template-columns:{grid};column-gap:6px;padding:4px 0;border-top:1px solid var(--border-subtle)"
    out = [f'<div style="{line};border-top:0;color:var(--text-2)"><span></span>'
           + "".join(f"<span>{esc(T(h))}</span>" for h in heads) + "</div>"]
    for name, role, cells in rows:
        out.append(f'<div style="{line}"><span><b style="display:block">{esc(name)}</b>'
                   f'<span style="color:var(--text-3)">{esc(role)}</span></span>'
                   + "".join("<span>" + "".join(c) + "</span>" for c in cells) + "</div>")
    if kind == "unknown":
        names = ", ".join(T(k) for k in ("REPORT_METRIC_WARNING_CROSS", "REPORT_METRIC_DANGER_CROSS", "REPORT_METRIC_MAX"))
        out.append(f'<div style="color:var(--text-3);margin-top:8px">'
                   f'{esc(T("REPORT_UNAVAILABLE", names))} · {esc(T("REPORT_WHY_SECRET"))}</div>')
    out.append(f'<div style="color:var(--text-3);margin-top:6px">{esc(T("ANALYTICS_LEGEND"))}</div>')
    return card(T("REPORT_MEMBERS"), '<div style="font:400 12px/16px \'Outfit\',sans-serif;margin-top:8px">'
                + "".join(out) + "</div>")


def report_scene(theme, kind):
    na = T("REPORT_NA")
    quality = {"values": (96, 0, 4), "state": (0, 93, 7), "unknown": (0, 0, 100)}[kind]
    fight = [metric("REPORT_METRIC_DURATION", "detected", "1:42 · " + T("REPORT_IN_COMBAT", "1:38"))]
    if kind == "unknown":
        fight += [metric("REPORT_METRIC_TANKS", "unknown", T("REPORT_NA_TANKS"), True),
                  metric("REPORT_METRIC_AGGRO_LOSSES", "unknown", na, True),
                  metric("REPORT_METRIC_QUALITY", "calculated", T("REPORT_QUALITY", *quality)),
                  metric("REPORT_METRIC_DEATHS", "detected", T("REPORT_NO_DEATH"))]
    else:
        held = T("REPORT_DESIGNATED", T("REPORT_HELD", BRAM, T("REPORT_SECONDS", 84.0)))
        loss = T("REPORT_AGGRO_FROM", "1:02", KOR, BRAM)
        if kind == "values":
            loss = T("REPORT_WITH_POINTS", loss, T("REPORT_POINTS", 24))
        fight += [metric("REPORT_METRIC_TANKS", "detected", held),
                  metric("REPORT_METRIC_AGGRO_LOSSES", "detected", loss),
                  metric("REPORT_METRIC_QUALITY", "calculated", T("REPORT_QUALITY", *quality))]
    cards = [report_head("Gorrak · " + T("MON_CLASS_BOSS")), card(T("REPORTS_SECTION_FIGHT"), "".join(fight))]
    cards.append(members_card(kind, na))
    scroll = 300 if kind == "unknown" else 360
    return report_page(theme, cards, LEFT, 0, "idle") + report_page(theme, cards, RIGHT, scroll, "idle")


def report_values(theme):
    return report_scene(theme, "values")


def report_state(theme):
    return report_scene(theme, "state")


def report_unknown(theme):
    return report_scene(theme, "unknown")


# ---- the Aggro lost cards (UI/Reports.lua, Data/AggroLoss.lua, SPEC-05 §11.11, M10.3). Invented data. ---------------

def aggro_values(kind):
    """The rows of the card of the invented loss at 2:30: (key, label, category, value)."""
    who, tank, taker = names()
    time = lambda x: clock(x)
    secs = lambda x: T("REPORT_SECONDS", x)
    pct = lambda x: T("TIMELINE_PERCENT", x)
    na = T("AGGROLOST_PAIR", T("REPORT_NA"), T("REPLAY_WHY_STATE_ONLY"))
    holder = T("AGGROLOST_TANK", tank)
    from_state = T("AGGROLOST_STATE_FROM", T("TIMELINE_STATE_WARNING"), time(146.5))
    states = T("AGGROLOST_STATES", taker, from_state + ", " + T("AGGROLOST_STATE_FROM", T("TIMELINE_STATE_DANGER"),
                                                                    time(148.5)))
    rows = [("after", T("AGGROLOST_ROW_AFTER"), "calculated",
             T("AGGROLOST_AFTER_BACK", taker, secs(6.0), holder))]
    if kind == "values":
        rows += [
            ("peak", T("AGGROLOST_ROW_PEAK"), "detected", T("AGGROLOST_PEAK", pct(96.4), time(149.5), secs(0.5))),
            ("readings", T("AGGROLOST_ROW_READINGS", taker), "detected",
             T("AGGROLOST_READINGS", pct(71.0), time(145.0), pct(96.4), time(149.5))),
            ("change", T("AGGROLOST_ROW_CHANGE"), "calculated", T("AGGROLOST_CHANGE", 25.4, secs(4.5))),
            ("margin", T("AGGROLOST_ROW_MARGIN"), "calculated", T("AGGROLOST_MARGIN", 29.0, 3.6)),
            ("trend", T("AGGROLOST_ROW_TREND"), "estimated", T("AGGROLOST_TREND", 5.6, T("CONF_HIGH"), 10))]
    else:
        rows += [(key, T(label) if key != "readings" else T(label, taker), "unknown", na) for key, label in (
            ("peak", "AGGROLOST_ROW_PEAK"), ("readings", "AGGROLOST_ROW_READINGS"),
            ("change", "AGGROLOST_ROW_CHANGE"), ("margin", "AGGROLOST_ROW_MARGIN"),
            ("trend", "AGGROLOST_ROW_TREND"))]
        states = T("AGGROLOST_STATES", taker, T("AGGROLOST_STATE_FROM", T("TIMELINE_STATE_WARNING"), time(147.0)))
    base = "calculated" if kind == "values" else "detected"
    others = T("TIP_TAGGED", who, T("AGGROLOST_STATE_PCT", T("TIMELINE_STATE_WARNING"), pct(84.2))
               if kind == "values" else T("TIMELINE_STATE_WARNING"))
    alert = T("AGGROLOST_ALERT", T("REPORT_ALERT_DANGER"), taker, time(148.5))
    alert = T("AGGROLOST_RECORDED", alert, T("CAT_CALCULATED" if kind == "values" else "CAT_DETECTED"),
              T("CONF_MEDIUM"))
    missing = (T("REPLAY_MISSING_NONE") if kind == "values"
               else T("REPLAY_MISSING_STATE", time(145.0), time(150.0)))
    rows += [("states", T("AGGROLOST_ROW_STATES"), base, states),
             ("holder", T("AGGROLOST_ROW_HOLDER"), "detected", T("AGGROLOST_HELD_SINCE", holder, time(66.0))),
             ("others", T("AGGROLOST_ROW_OTHERS"), base, others),
             ("events", T("AGGROLOST_ROW_EVENTS"), "detected", alert + "\n" + T("AGGROLOST_NO_DEATHS")),
             ("missing", T("AGGROLOST_ROW_MISSING"), "detected" if kind == "values" else "unknown", missing)]
    return rows


def aggro_row(label, kind, value):
    off = " off" if kind == "unknown" else ""
    return (f'<div class="metric"><div class="head2"><span>{esc(label)}</span>{cat(kind)}</div>'
            f'<div class="val{off}" style="white-space:pre-line">{esc(value)}</div></div>')


def aggro_card(kind, at="2:30.0", start="2:25.0"):
    who, tank, taker = names()
    rows = aggro_values(kind)
    head = (f'<h2>{esc(T("AGGROLOST_TITLE_PULL", at, "Gorrak", 1))}</h2><div class="body" style="color:var(--text-1);'
            f'margin-top:8px">{esc(T("AGGROLOST_FROM", taker, T("AGGROLOST_TANK", tank)))}</div>')
    head += aggro_row(*rows[0][1:])
    if kind == "state":
        head += f'<div class="body" style="color:var(--warn);margin-top:8px">{esc(T("AGGROLOST_NOTE_STATE"))}</div>'
    open_ = (f'<div class="buttons"><span class="btn" style="display:inline-flex;gap:8px;align-items:center">'
             f'{ricon("play", 10)}{esc(T("AGGROLOST_OPEN"))}</span></div>')
    window_ = f'<div class="note" style="margin-top:10px">{esc(T("AGGROLOST_WINDOW", T("REPORT_SECONDS", 5.0), start, at))}</div>'
    body = head + open_ + window_ + "".join(aggro_row(*r[1:]) for r in rows[1:])
    body += f'<div class="body" style="color:var(--text-1);margin-top:12px">{esc(T("AGGROLOST_CAUSE"))}</div>'
    if kind == "values":
        body += f'<div class="note" style="margin-top:4px">{esc(T("AGGROLOST_RELATIVE", taker, tank))}</div>'
    return card(None, body)


def aggro_page(theme, cards, x, bottom=False):
    """The report's pane with `cards`: from the top, or (bottom) scrolled to the end."""
    where = "bottom:0" if bottom else "top:0"
    body = (f'<div class="page">{usage_line()}{delete_all_button()}{back_bar()}'
            f'<div style="position:absolute;left:0;right:14px;top:66px;bottom:0;overflow:hidden">'
            f'<div class="column" style="position:absolute;left:0;right:0;{where}">{"".join(cards)}</div></div></div>')
    return window(theme, "reports", body, x, TOP, module="idle")


def report_aggro_lost(theme):
    more = card(None, f'<div class="buttons" style="margin-top:0">{button(T("AGGROLOST_MORE_ONE"), "ghost")}</div>')
    cards = [aggro_card("values"), aggro_card("values", "2:52.0", "2:47.0"),
             aggro_card("values", "3:18.0", "3:13.0"), more]
    return aggro_page(theme, cards[:1], LEFT) + aggro_page(theme, cards[2:], RIGHT, True)


def report_aggro_lost_state(theme):
    cards = [aggro_card("state")]
    return aggro_page(theme, cards, LEFT) + aggro_page(theme, cards, RIGHT, True)


# ---- the timeline card and the replay window (UI/Timeline.lua, UI/ReplayWindow.lua). Invented data. -----------------

REPLAY_ICONS = {
    "skip-back": '<path d="M5 5h3v14H5z" fill="currentColor" stroke="none"/><path d="M20 4 9 12l11 8z" fill="currentColor" stroke="none"/>',
    "skip-forward": '<path d="M16 5h3v14h-3z" fill="currentColor" stroke="none"/><path d="M4 4l11 8-11 8z" fill="currentColor" stroke="none"/>',
    "step-back": '<path d="M15 5 8 12l7 7" stroke-width="3.4"/>', "step-forward": '<path d="M9 5l7 7-7 7" stroke-width="3.4"/>',
    "play": '<path d="M6 4l15 8-15 8z" fill="currentColor" stroke="none"/>',
    "flag": '<path d="M5 22V3M5 4h13l-3 4 3 4H5"/>', "skull": '<path d="M12 3a8 8 0 0 0-5 14v3h10v-3a8 8 0 0 0-5-14z"/><path d="M9 11h.01M15 11h.01" stroke-width="3.5"/>',
    "bell": '<path d="M6 9a6 6 0 0 1 12 0c0 6 2 7 2 8H4c0-1 2-2 2-8zM10 21h4"/>',
    "warn": '<path d="M12 3 22 20H2z"/><path d="M12 10v4M12 17v.01"/>', "dot": '<circle cx="12" cy="12" r="5" fill="currentColor" stroke="none"/>',
}
SERIES = ("series-1", "series-3", "series-2")
SPAN = 220.0   # seconds of the invented fight


def ricon(name, size=10, token=None):
    colour = f' style="color:var(--{token});display:grid"' if token else ' style="display:grid"'
    return f'<span{colour}>{lib._svg(REPLAY_ICONS.get(name) or ICONS[name], size)}</span>'


def clock(seconds, tenths=True):
    m, s = int(seconds // 60), seconds % 60
    return f"{m}:{s:04.1f}" if tenths else f"{m}:{int(s):02d}"


def names():
    return (T("UNIT_YOU"), BRAM, KOR)


def chart(kind, width, height, cursor=None, selection=None, legend=True, lanes=True, view=None, loss=False):
    """The widget of the timeline as an SVG: legend, chart or note, lanes, event track and time axis. `view` (a, b)
    in seconds: zoomed on the window of an event."""
    left, right = 30, width - 6
    va, vb = view or (0.0, SPAN)
    x = lambda t: left + (right - left) * (min(max(t, va), vb) - va) / (vb - va)
    out, y = [], 0
    who = names()
    show_chart = kind == "values"
    if legend and show_chart:
        lx = left
        for name, token, peak in zip(who, SERIES, ("94.0 %", "100.0 %", "88.5 %")):
            out.append(f'<rect x="{lx}" y="7" width="12" height="2" fill="var(--{token})"/>'
                       f'<text x="{lx + 17}" y="12" class="lg">{esc(name)}</text>'
                       f'<text x="{lx + 17 + len(name) * 6.5 + 8}" y="12" class="mn">{peak}</text>')
            lx += 17 + len(name) * 6.5 + 70
        y = 20
    lanes_h = (12 + 3 * 8) if lanes else 12
    if kind == "unknown":
        lanes_h = 0
    chart_h = height - y - lanes_h - 2 - 16 - 14 if show_chart else 44
    bottom = y + chart_h
    py = lambda p: bottom - chart_h * min(p, 110) / 110
    if show_chart:
        for p, label in ((0, "0"), (50, "50"), (100, "100")):
            out.append(f'<line x1="{left}" x2="{right}" y1="{py(p):.1f}" y2="{py(p):.1f}" stroke="var(--border-'
                       f'{"strong" if p == 100 else "subtle"})"/><text x="{left - 5}" y="{py(p) + 4:.1f}" class="ax" '
                       f'text-anchor="end">{label}</text>')
        for p, token in ((WARNING, "state-warning"), (DANGER, "state-danger")):
            out.append(f'<line x1="{left}" x2="{right}" y1="{py(p):.1f}" y2="{py(p):.1f}" stroke="var(--{token})" '
                       f'opacity=".8"/>')
            # labels only where they do not run into each other
            if p == DANGER or py(WARNING) - py(DANGER) >= 12:
                out.append(f'<text x="{right - 2}" y="{py(p) - 3:.1f}" class="ax" text-anchor="end">{p}</text>')
        # a gap: hatched band with its reason, never crossed by a line (zoomed: a pause of the recording)
        gap_a, gap_b = (132, 133.4) if view else (96, 118)
        gx, gw = x(gap_a), x(gap_b) - x(gap_a)
        if not loss:
            out.append(f'<rect x="{gx:.1f}" y="{y}" width="{gw:.1f}" height="{chart_h}" fill="url(#hatch)"/>'
                   f'<text x="{gx + gw / 2:.1f}" y="{y + 14}" class="gap" text-anchor="middle">'
                   f'{esc(T("TIMELINE_GAP_TICK", T("REPORT_SECONDS", 1.4)) if view else T("TIMELINE_WHY_SECRET"))}</text>')

        def line(points, token, width_=1.6, dash=False):
            path = " ".join(f"{x(t):.1f},{py(p):.1f}" for t, p in points)
            extra = ' stroke-dasharray="4 3"' if dash else ""
            out.append(f'<polyline points="{path}" fill="none" stroke="var(--{token})" stroke-width="{width_}"{extra}/>')

        if loss:                   # the 5 s before an aggro loss and after: Kor takes the enemy from Bram at 150 s
            line([(145, 100), (147.5, 100), (149.5, 100)], "series-3")
            line([(150, 91), (152, 86), (155, 80)], "series-3")
            line([(145, 71), (145.5, 73), (146, 76), (146.5, 82), (147, 83), (147.5, 86), (148, 89), (148.5, 92),
                  (149, 93), (149.5, 96.4)], "series-2", 2)
            line([(150, 100), (152.5, 100), (155, 100)], "series-2", 2)
            line([(145, 44), (147, 52), (150, 58), (152, 61), (155, 66)], "series-1", 2)
        elif view:
            line([(129, 100), (130.5, 100), (132, 100)], "series-3")
            line([(133.4, 100), (136, 100), (139, 100)], "series-3")
            line([(129, 76), (129.5, 78), (130, 81), (130.5, 82), (131, 85), (131.5, 87), (132, 88)], "series-1", 2)
            line([(133.4, 92), (134, 94), (135, 86), (136, 79)], "series-1", 2)
            line([(136, 79), (137.5, 70)], "series-1", 2, True)
            line([(137.5, 70), (138, 66), (139, 61)], "series-1", 2)
            line([(131.5, 58), (132, 59)], "series-2")
            line([(133.4, 62), (135, 66), (137, 72), (139, 78)], "series-2")
        else:
            line([(0, 100), (30, 100), (60, 100), (92, 100)], "series-3")
            line([(120, 100), (150, 100), (190, 100), (220, 100)], "series-3")
            line([(2, 18), (10, 34), (18, 41), (26, 55), (34, 58), (42, 69), (50, 66), (58, 74), (66, 79), (74, 84),
                  (82, 82), (92, 86)], "series-1", 2)
            line([(120, 70), (128, 78), (136, 94), (146, 76), (156, 61)], "series-1", 2)
            line([(156, 61), (166, 64)], "series-1", 2, True)
            line([(166, 64), (176, 57), (188, 66), (198, 72), (208, 70), (220, 75)], "series-1", 2)
            line([(2, 8), (14, 22), (28, 30), (40, 29), (54, 47), (68, 52), (80, 63), (92, 61)], "series-2")
            line([(120, 44), (134, 55), (150, 88), (162, 70), (180, 73), (200, 60), (220, 66)], "series-2")
        top = bottom + 2
    else:
        text = T("TIMELINE_OUTCOME_STATE") if kind == "state" else T("TIMELINE_OUTCOME_NONE", T("TIMELINE_WHY_SECRET"))
        out.append(f'<foreignObject x="{left}" y="{y}" width="{right - left}" height="40"><div '
                   f'xmlns="http://www.w3.org/1999/xhtml" class="onote">{esc(text)}</div></foreignObject>')
        top = bottom + 2
    # lanes: who holds the enemy, then the states
    if lanes_h:
        holder = [(0, 150, "series-3"), (150, 156, "series-2"), (156, 220, "series-3")]
        for a, b, token in (h for h in holder if h[1] > va and h[0] < vb):
            out.append(f'<rect x="{x(a):.1f}" y="{top}" width="{x(b) - x(a):.1f}" height="10" fill="var(--{token})"/>')
        top += 12
        rows = [[(0, 66, "safe"), (66, 96, "warning"), (96, 120, "unknown"), (120, 134, "safe"),
                 (134, 142, "danger"), (142, 220, "safe")],
                [(0, 220, "safe")],
                [(0, 78, "safe"), (96, 120, "unknown"), (78, 96, "safe"), (120, 148, "safe"), (148, 160, "warning"),
                 (160, 220, "safe")]]
        for lane in rows if lanes else []:
            for a, b, state in (p for p in lane if p[1] > va and p[0] < vb):
                fill = "url(#hatch)" if state == "unknown" else f"var(--state-{state})"
                out.append(f'<rect x="{x(a):.1f}" y="{top}" width="{x(b) - x(a):.1f}" height="6" fill="{fill}"/>')
            top += 8
    events = [(0, "flag", "text-2"), (66, "state-warning", "state-warning"), (72.4, "bell", "state-warning"),
              (134, "state-danger", "state-danger"), (150, "warn", "state-danger"), (156, "tank", "text-2"),
              (178, "skull", "text-1")]
    if kind == "unknown":
        events = [(0, "flag", "text-2"), (96, "warn", "text-2"), (178, "skull", "text-1")]
    for t, name, token in (e for e in events if va <= e[0] <= vb):
        out.append(f'<g transform="translate({x(t) - 5:.1f},{top + 3})" style="color:var(--{token})">'
                   f'{lib._svg(REPLAY_ICONS.get(name) or ICONS[name], 10)}</g>')
    axis = top + 16
    for t in (range(int(va) + 1, int(vb) + 1, 2) if view else range(0, 221, 30)):
        anchor = "start" if t == 0 else "middle"
        out.append(f'<rect x="{x(t):.1f}" y="{axis}" width="1" height="3" fill="var(--border-strong)"/>'
                   f'<text x="{x(t):.1f}" y="{axis + 13}" class="ax" text-anchor="{anchor}">{clock(t, False)}</text>')
    if selection:
        a, b = selection
        out.append(f'<rect x="{x(a):.1f}" y="{y}" width="{x(b) - x(a):.1f}" height="{axis - y}" fill="var(--accent)" '
                   f'opacity=".15"/>')
    if cursor is not None:
        out.append(f'<rect x="{x(cursor):.1f}" y="{y}" width="1.5" height="{axis - y}" fill="var(--accent)"/>')
    total = axis + 15
    hatch = ('<defs><pattern id="hatch" width="8" height="8" patternUnits="userSpaceOnUse"><rect width="8" height="8" '
             'fill="var(--surface-2)"/><rect width="4" height="8" fill="var(--state-unknown)" opacity=".5"/></pattern></defs>')
    return f'<svg class="tl" width="{width}" height="{total}" viewBox="0 0 {width} {total}">{hatch}{"".join(out)}</svg>'


def report_timeline(theme):
    head = report_head("Gorrak · " + T("MON_CLASS_BOSS"))
    timeline = (f'<div class="card"><h2>{esc(T("TIMELINE_TITLE"))}</h2><div style="margin-top:8px">'
                f'{chart("values", 478, 140, legend=False, lanes=False)}</div>'
                f'<div class="note" style="margin-top:6px">{esc(T("TIMELINE_CARD_HINT"))}</div></div>')
    buttons = f'<div class="buttons">{button(T("REPORTS_DELETE"))}{button(T("REPORTS_REPLAY"), "primary")}</div>'
    head = head.replace(f'<div class="buttons">{button(T("REPORTS_DELETE"))}</div>', buttons)
    fight = card(T("REPORTS_SECTION_FIGHT"), metric("REPORT_METRIC_DURATION", "detected",
                                                    "3:40 · " + T("REPORT_IN_COMBAT", "3:36")))
    cards = [head, timeline, fight]
    return report_page(theme, cards, LEFT, 0, "idle") + report_page(theme, cards, RIGHT, 150, "idle")


def event_row(time, icon_name, token, text, kind="detected", state=""):
    return (f'<div class="erow{" " + state if state else ""}"><em>{time}</em>{ricon(icon_name, 10, token)}'
            f'<span>{esc(text)}</span>{cat(kind)}</div>')


def event_rows(kind, focus=None):
    who = names()
    warning = T("TIMELINE_WITH", T("TIMELINE_STATE", who[0], T("TIMELINE_STATE_WARNING")),
                T("TIMELINE_THRESHOLDS", WARNING, DANGER))
    game = T("TIMELINE_WITH", T("TIMELINE_STATE", who[0], T("TIMELINE_STATE_WARNING")), T("TIMELINE_GAME_STATE"))
    rows = [("0:00.0", "flag", "text-2", T("TIMELINE_COMBAT_STARTED"), "detected")]
    if kind == "values":
        rows += [("1:06.0", "state-warning", "state-warning", warning, "calculated"),
                 ("1:12.4", "bell", "state-warning", T("TIMELINE_ALERT", T("REPORT_ALERT_WARNING")), "calculated"),
                 ("2:14.0", "state-danger", "state-danger",
                  T("TIMELINE_STATE", who[0], T("TIMELINE_STATE_DANGER")), "calculated"),
                 ("2:30.0", "warn", "state-danger", T("TIMELINE_TOOK_FROM", KOR, BRAM), "detected"),
                 ("2:36.0", "tank", "text-2", T("TIMELINE_HOLDS", BRAM), "detected"),
                 ("2:58.0", "skull", "text-1", T("TIMELINE_DIED", KOR), "detected")]
    elif kind == "state":
        rows += [("1:06.0", "state-warning", "state-warning", game, "detected"),
                 ("2:30.0", "warn", "state-danger", T("TIMELINE_TOOK_FROM", KOR, BRAM), "detected"),
                 ("2:58.0", "skull", "text-1", T("TIMELINE_DIED", KOR), "detected")]
    else:
        rows += [("1:36.0", "warn", "text-2", T("TIMELINE_MODE_NONE", T("TIMELINE_WHY_SECRET")), "unknown"),
                 ("2:58.0", "skull", "text-1", T("TIMELINE_DIED", KOR), "detected")]
    return "".join(event_row(*r, state=("focus" if focus == i else "")) for i, r in enumerate(rows[:6]))


def dline(text, tone="", style=""):
    return f'<div class="dline {tone}" style="{style}">{esc(text)}</div>'


def unit_row(name, state, reading, token=None, tone=""):
    dash = f'<i style="background:var(--{token})"></i>' if token else "<i></i>"
    return (f'<div class="unit"><div class="top">{dash}<b>{esc(name)}</b>{badge(state)}</div>'
            f'<div class="reading {tone}">{esc(reading)}</div></div>')


def moment(kind, time):
    who = names()
    mob = "Gorrak"
    mode = {"values": "REPLAY_MODE_VALUES", "state": "REPLAY_MODE_STATE"}.get(kind)
    mode = T(mode) if mode else T("REPLAY_MODE_NONE", T("TIMELINE_WHY_SECRET"))
    out = [f'<div class="dline head">{esc(T("REPLAY_AT", time))}</div>',
           dline(" · ".join((mob, mode, T("REPLAY_COMBAT"))), "off" if kind == "unknown" else "")]
    if kind != "unknown":
        out.append(dline(T("REPLAY_HOLDS_TANK", BRAM)))
    if kind == "values":
        out += [unit_row(who[0], "warning", "84.2 %", "series-1"),
                unit_row(BRAM, "safe", "100.0 %", "series-3"),
                unit_row(KOR, "safe", T("REPLAY_ESTIMATE", "61.0 %", 1.8), "series-2", "warn")]
    elif kind == "state":
        out += [unit_row(who[0], "warning", T("REPLAY_SITUATION_1")),
                unit_row(BRAM, "safe", T("REPLAY_SITUATION_3")),
                unit_row(KOR, "safe", T("REPLAY_SITUATION_0"))]
    return "".join(out)


def replay_window(theme, kind, focus=False):
    cursor = {"values": 72.4, "state": 72.4, "unknown": 120.0}[kind]
    focused = None
    selection = view = None
    if focus:                      # a focused event of a long fight: its window is selected and in view
        cursor, focused, selection = 134.0, 3, (129, 139)
        view = selection
    head = (f'<div class="bar">{lib.logo()}<span><span class="name">{esc(T("REPLAY_TITLE"))}</span>'
            f'<span class="state">{esc(report_date("26", "21:14"))} · Gloomhold · Gorrak · 3:40</span></span>'
            f'<span class="icons"><span>{lib.icon_cross()}</span></span></div>')
    heights = {"values": 236, "state": 150, "unknown": 90}
    graph = chart(kind, 796, heights[kind], cursor=cursor, selection=selection, view=view)
    buttons = ['skip-back', ('step-back', 'step-back'), 'step-back', 'play', 'step-forward',
               ('step-forward', 'step-forward'), 'skip-forward']
    controls = "".join(
        f'<span class="ctl">{"".join(ricon(n, 10) for n in b) if isinstance(b, tuple) else ricon(b, 14)}</span>'
        for b in buttons)
    speed = seg([T("REPLAY_SPEED_ITEM", s) for s in (1, 2, 4, 8)], 0)
    zoom = (f'<span class="zoombtns">{button(T("REPLAY_ZOOM_SELECTION"), "" if focus else "off")}'
            f'{button(T("REPLAY_WHOLE"), "" if focus else "off")}</span>')
    controls = (f'<div class="controls">{controls}{speed}<span class="mono time">{clock(cursor)} / 3:40</span>{zoom}</div>')
    tabs = seg([T("REPLAY_FILTER_KEY"), T("REPLAY_FILTER_ALERTS"), T("REPLAY_FILTER_ALL")], 0)
    events = (f'<div class="panel"><div class="ph">{"" if len(T("REPLAY_FILTER_ALERTS")) > 14 else "<h2>" + esc(T("REPLAY_EVENTS")) + "</h2>"}'
              f'{tabs}</div>{event_rows(kind, focused)}</div>')
    if focus:
        who = names()
        detail = (f'<div class="dline head">{esc(T("REPLAY_SELECTED_EVENT"))}</div>'
                  + dline(T("TIMELINE_STATE", who[0], T("TIMELINE_STATE_DANGER")))
                  + dline(T("REPLAY_EVENT_READINGS", who[0], 14, "76.0 %", "61.0 %", "94.0 %"))
                  + f'<div class="dline head">{esc(T("REPLAY_MISSING_TITLE"))}</div>'
                  + dline(T("REPLAY_MISSING_UNIT", KOR, "2:09.0", "2:11.5", T("TIMELINE_WHY_SECRET")), "off")
                  + dline(T("REPLAY_MISSING_TICK", "2:12.0", "2:13.4"), "off") + moment("values", clock(cursor)))
    else:
        detail = moment(kind, clock(cursor))
    body = (f'<div class="rbody">{graph}{controls}<div class="panels">{events}<div class="panel detail">{detail}</div>'
            f'</div></div>')
    return (f'<div class="win replay {theme}" style="left:48px;top:9px;transform:scale(1.35);transform-origin:0 0">'
            f'{head}{body}{lib.GRIP}</div>')


def replay_values(theme):
    return replay_window(theme, "values")


def replay_state(theme):
    return replay_window(theme, "state")


def replay_unknown(theme):
    return replay_window(theme, "unknown")


def replay_event(theme):
    return replay_window(theme, "values", focus=True)


def replay_aggro_lost(theme):
    """The replay landed on an aggro loss: the cursor at the start of the window, the event focused and its lines."""
    who, tank, taker = names()
    head = (f'<div class="bar">{lib.logo()}<span><span class="name">{esc(T("REPLAY_TITLE"))}</span>'
            f'<span class="state">{esc(report_date("26", "21:14"))} · Gloomhold · Gorrak · 3:40</span></span>'
            f'<span class="icons"><span>{lib.icon_cross()}</span></span></div>')
    graph = chart("values", 796, 236, cursor=145.0, selection=(145, 155), view=(145, 155), loss=True)
    buttons = ['skip-back', ('step-back', 'step-back'), 'step-back', 'play', 'step-forward',
               ('step-forward', 'step-forward'), 'skip-forward']
    controls = "".join(
        f'<span class="ctl">{"".join(ricon(n, 10) for n in b) if isinstance(b, tuple) else ricon(b, 14)}</span>'
        for b in buttons)
    speed = seg([T("REPLAY_SPEED_ITEM", s) for s in (1, 2, 4, 8)], 0)
    zoom = (f'<span class="zoombtns">{button(T("REPLAY_ZOOM_SELECTION"), "")}{button(T("REPLAY_WHOLE"), "")}</span>')
    controls = f'<div class="controls">{controls}{speed}<span class="mono time">{clock(145.0)} / 3:40</span>{zoom}</div>'
    tabs = seg([T("REPLAY_FILTER_KEY"), T("REPLAY_FILTER_ALERTS"), T("REPLAY_FILTER_ALL")], 0)
    title = "" if len(T("REPLAY_FILTER_ALERTS")) > 14 else "<h2>" + esc(T("REPLAY_EVENTS")) + "</h2>"
    events = f'<div class="panel"><div class="ph">{title}{tabs}</div>{event_rows("values", 4)}</div>'
    detail = (f'<div class="dline head">{esc(T("REPLAY_SELECTED_EVENT"))}</div>'
              + dline(T("TIMELINE_TOOK_FROM", taker, tank)) + dline(T("REPLAY_AT", clock(150.0)))
              + f'<div class="dline head">{esc(T("AGGROLOST_HEADING"))}</div>'
              + dline(T("AGGROLOST_FROM", taker, T("AGGROLOST_TANK", tank)))
              + dline(T("AGGROLOST_WINDOW", T("REPORT_SECONDS", 5.0), clock(145.0), clock(150.0))))
    for key, label, kind, value in aggro_values("values")[:6]:
        tone = "warn" if kind == "estimated" else ""
        detail += dline(T("TIMELINE_STATE", label, T("TIP_TAGGED", value, T("CAT_" + kind.upper()))), tone)
    body = (f'<div class="rbody">{graph}{controls}<div class="panels">{events}<div class="panel detail">{detail}</div>'
            f'</div></div>')
    return (f'<div class="win replay {theme}" style="left:48px;top:9px;transform:scale(1.35);transform-origin:0 0">'
            f'{head}{body}{lib.GRIP}</div>')


# The Recording card of Settings (M4.5, with the `recording` switch on) and the Reset card below it.
def recording_card():
    def slide(label, fraction, value):
        return row(T(label), lib.slider(fraction, value))

    usage = T("SET_RECORDING_USAGE", T("REPORTS_USAGE", T("REPORTS_COUNT", 12), T("REPORTS_KB", 640),
                                       T("REPORTS_MB_WHOLE", 2)))
    inner = (row(T("SET_RECORDING_ENABLED"), switch(True))
             + f'<div class="row"><b>{esc(T("SET_RECORDING_WHEN"))}</b></div>'
             + seg([T("SET_WHEN_GROUP"), T("SET_WHEN_INSTANCE"), T("SET_WHEN_ALWAYS")], 0, "margin-top:4px")
             + slide("SET_RECORDING_RATE", (2 - 1) / 4, T("SET_HERTZ", 2)) + note(T("SET_RECORDING_RATE_NOTE"))
             + slide("SET_RECORDING_SESSIONS", (25 - 5) / 95, "25")
             + slide("SET_RECORDING_SIZE", (2048 - 512) / 7680, T("REPORTS_MB_WHOLE", 2))
             + note(T("SET_RECORDING_LIMITS_NOTE")) + row(T("SET_RECORDING_NOTICE"), switch(True))
             + note(T("SET_RECORDING_NOTICE_NOTE")) + note(usage, "margin-top:12px;color:var(--text-2)")
             + button(T("SET_RECORDING_DELETE"), "wide", "margin-top:12px;width:300px")
             + note(T("SET_RECORDING_NAMES"), "margin-top:12px"))
    return card(T("SET_RECORDING"), inner)


def settings_recording(theme):
    reset = card(T("SET_RESET"), f'<div class="body">{esc(T("SET_RESET_TEXT_RECORDING"))}</div>'
                 + button(T("SET_RESET_BUTTON"), "wide"))
    cards = [recording_card(), reset]
    return page(theme, 0, cards, LEFT) + page(theme, 0, cards, RIGHT, 300)


def about_cards(theme, news=""):
    """`news`: "" (the What's new button of M25.6, in the page since v0.24.0), the key of the sentence under it when the news
    cannot be opened (SPEC-13 section 6.3) or None (the page without the button: the developer's switch `news` off)."""
    def picture(src, cls, title, title_class, line, line_class):
        return (f'<div class="head"><img class="{cls}" src="{lib.ASSETS}/{src}" alt=""><div class="texts">'
                f'<div class="{title_class}">{esc(title)}</div><div class="{line_class}">{esc(line)}</div></div></div>')

    addon = card(None, picture("logo-source.webp", "", T("ADDON_TITLE"), "title", T("TOOLTIP_VERSION", VERSION), "mono")
                 + (f'<div style="margin-top:12px">{button(T("WHATS_NEW"), "")}</div>' if news is not None else "")
                 + (note(T(news, "Azeroth Threatwarden: News"), "margin-top:6px;color:var(--warn)") if news else "")
                 + f'<div class="body" style="margin-top:12px">{esc(T("ABOUT_PURPOSE"))}</div>'
                 + f'<div class="body" style="margin-top:6px">{esc(T("ABOUT_PURPOSE2"))}</div>')
    nebula = "nebula-logo-light.png" if theme == "aurora" else "nebula-logo-dark.png"
    credits = card(T("ABOUT_CREDITS"), '<div style="margin-top:12px">'
                   + picture(nebula, "square", T("ABOUT_CREDITS_LINE", "Finland", "NEBULA"), "",
                             T("ABOUT_PERMISSION", "NEBULA"), "note") + "</div>")
    links = card(T("ABOUT_LINKS"), note(T("ABOUT_LINKS_HINT"), "margin-top:4px")
                 + f'<div class="label">{esc(T("ABOUT_LINK_REPO"))}</div>'
                 + '<div class="url">https://github.com/Finland6738/azeroth-threatwarden</div>'
                 + f'<div class="label">{esc(T("ABOUT_LINK_KOFI"))}</div>'
                 + '<div class="url">https://ko-fi.com/finland6738</div>')
    legal = card(T("ABOUT_LEGAL"), f'<div class="body">{esc(T("ABOUT_LICENSE", "GPL-3.0"))}</div>'
                 + f'<div class="body" style="margin-top:6px">{esc(T("ABOUT_THIRD"))}</div>'
                 + note(T("ABOUT_DISCLAIMER"), "margin-top:12px"))
    return [addon, credits, links, legal]


# The window at its size on a common screen: two columns of cards, read down the first and then down the second.
def settings(theme):
    appearance, language, window_card, reset = settings_cards(theme, True)
    return columns_window(theme, [appearance, language], [window_card, reset], 130, 14, 1.25)


# The gear of the Monitor window's title bar and, beside it, the Settings window it opened (M11.1c).
def window_settings_gear(theme):
    rows = [mon_row(theme, BRAM, "warrior", "tank", "safe", 100, holder=True),
            mon_row(theme, KOR, "rogue", "dps", "safe", 71, trend="up"),
            mon_row(theme, T("UNIT_YOU"), "mage", "dps", "safe", 30, me=True, trend="flat")]
    body = mon_head("Gorrak", T("MON_CLASS_BOSS"), "safe", T("MON_TANK", BRAM), "+29") + mon_list(rows)
    monitor_html = lib.window(theme, "monitor", f'<div class="mon">{body}{mon_foot(quality(100), False)}</div>', 24, 110,
                              1.6, "live", lib.title_hidden(T(lib.MODULE["live"][0])))
    monitor_html = monitor_html.replace("transform-origin:0 0", f"transform-origin:0 0;height:{mon_height(body)}px", 1)
    # under the gear: 241 points from the window's left edge
    tooltip = f'<div class="tip small" style="left:340px;top:150px">{tip_lines([T("WINDOW_SETTINGS_CLOSE")])}</div>'
    appearance, language, window_card, reset = settings_cards(theme, True)
    return monitor_html + columns_window(theme, [appearance, language], [window_card, reset], 536, 110, 0.86) + tooltip


def about(theme):
    cards = about_cards(theme)
    return page(theme, 1, cards, LEFT) + page(theme, 1, cards, RIGHT, 316)


# Info with the What's new button (M25.6, SPEC-13 section 6.4, in the page since v0.24.0): left, the button
# under the version; right, the sentence under it when the folder is unticked in the AddOns list.
def about_news(theme):
    return (page(theme, 1, about_cards(theme, ""), LEFT)
            + page(theme, 1, about_cards(theme, "NEWS_WHY_DISABLED"), RIGHT))


# ---- the Dungeon Focus (UI/FocusList.lua, SPEC-07 §2.3). Invented mobs. -----------------------------------------------

def pull_bar(count, state=None, word="", open_=False, text3=False):
    lead = badge(state) if state else ""
    ink = "var(--text-3)" if text3 else "var(--text-1)"
    return (f'<div class="pull">{icon("pull", 12)}<span class="count">{esc(T("FOCUS_PULL", count))}</span>{lead}'
            f'<span class="word" style="color:{ink}">{esc(word)}</span>{icon("arrow_down" if open_ else "chevron")}</div>')


# The call icon before a mob's name in the window (M18.5, SPEC-10 §16.8): 12 points, its glossary colour.
def call_mark(index, size=12):
    name = lib.sheet_names("callIcons")[index]
    return (f'<span style="display:inline-block;align-self:center;margin-right:2px;vertical-align:-2px">'
            f'{_call_icon(index, size, lib.call_colours("standard")[name])}</span>')


def focus_row(name, state, holder=None, tank=True, closest=None, percent=None, margin=None, why=None, me=False,
              kind=None, pull=None, call=None):
    width = 82 if lib.LANG[0] == "itIT" else 66
    unknown = state == "unknown"
    sub = f' <small>{esc(kind)}</small>' if kind else ""
    out = (f'<span class="stripe" style="background:var(--state-{state})"></span>'
           f'<span class="badgebox" style="width:{width}px;justify-content:flex-start">{badge(state)}</span>'
           f'<span class="fname"{" style=\'color:var(--text-3)\'" if unknown else ""}>'
           f'{call_mark(call) if call is not None else ""}{esc(name)}{sub}</span>')
    if unknown:
        out += f'<span class="fwhy">{esc(why)}</span><span class="fpct" style="color:var(--text-3)">{esc(T("FOCUS_UNKNOWN_MARK"))}</span>'
    else:
        mark = (f'<span style="color:var(--{"text-2" if tank else "state-warning"});display:grid">'
                f'{icon("tank" if tank else "state-warning")}</span>') if holder is not None else '<span style="width:10px"></span>'
        column = ""
        if pull is not None:   # the *Pull in* column (SPEC-07 §8.8): seconds with the predict icon, or the dash; at
            holder, closest = None if holder is None else "", ""   # this width it takes the room of the two names
            mark_pull = icon("predict", 8) if pull else ""
            ink = "var(--text-2)" if pull else "var(--text-3)"
            column = (f'<span class="fpredict">{mark_pull}</span><span class="fpull" style="color:{ink}">'
                      f'{esc(T("MON_TIME", pull) if pull else T("MON_DASH"))}</span>')
        out += (f'{mark}<span class="fholder">{esc(holder or "")}</span><span class="fclose">{esc(T("MON_DASH") if closest is None else closest)}</span>'
                f'{column}<span class="fpct">{esc(f"{percent} %" if percent is not None else T("MON_DASH"))}</span>'
                f'<span class="fmargin">{esc(f"+{margin}" if margin is not None else T("MON_DASH"))}</span>')
    cls = "frow" + (" self" if me else "") + (" unknown" if unknown else "") + (" timed" if pull is not None else "")
    return f'<div class="{cls}">{out}</div>'


def focus_head():
    return mon_head("Gorrak", T("MON_CLASS_BOSS"), "safe", T("MON_TANK", BRAM), "+29")


def focus_bar(theme):
    rows = [mon_row(theme, BRAM, "warrior", "tank", "safe", 100, holder=True),
            mon_row(theme, KOR, "rogue", "dps", "safe", 71, trend="up"),
            mon_row(theme, T("UNIT_YOU"), "mage", "dps", "safe", 30, me=True, trend="flat"),
            mon_row(theme, SELA, "priest", "healer", "safe", 8, trend="flat")]
    body = focus_head() + pull_bar(6, "danger", T("FOCUS_BADGE_AGGRO", KOR)) + mon_list(rows)
    lines = [T("FOCUS_PULL", 6), MOB_LOOSE, T("FOCUS_WHY_AGGRO"), tip_note(T("FOCUS_BAR_OPEN"))]
    return mon_window(theme, "live", body, quality(100)) + tip(lines, 200)


def focus_list(theme):
    rows = [focus_row(MOB_LOOSE, "danger", KOR, False, BRAM, 64, 36),
            focus_row(MOB_CLOSE, "danger", BRAM, True, T("UNIT_YOU"), 94, 6),
            focus_row(MOB_NO_TANK, "warning", None, True, SELA, 55, 45),
            focus_row("Gorrak", "safe", BRAM, True, KOR, 71, 29, me=True),
            focus_row(MOB_SECRET, "unknown", why=T("FOCUS_SHORT_SECRET")),
            focus_row(MOB_GONE, "unknown", why=T("FOCUS_SHORT_NO_TOKEN"))]
    body = focus_head() + pull_bar(6, "danger", T("FOCUS_BADGE_AGGRO", KOR), open_=True) + "".join(rows)
    foot = T("FOCUS_FOOTER", T("FOCUS_REACH_ALL"), 6, 8, 0.4)
    lines = [MOB_CLOSE, tip_kind(T("TIP_STATE", T("STATE_DANGER"), T("CAT_CALCULATED")), "danger"), T("FOCUS_WHY_CLOSE"),
             T("FOCUS_TIP_HOLDER", category(BRAM, "CAT_DETECTED")),
             T("FOCUS_TIP_CLOSEST", category(T("UNIT_YOU") + ", 94 %", "CAT_DETECTED")),
             T("FOCUS_TIP_MARGIN", category("+6", "CAT_CALCULATED")), tip_note(T("TIP_READ", 0.2)),
             tip_note(T("FOCUS_TIP_SOURCE", T("FOCUS_SOURCE_GROUP"))), tip_note(T("TIP_MODE", T("MODULE_LIVE"))),
             tip_note(T("FOCUS_CLICK_PIN"))]
    return mon_window(theme, "live", body, foot) + tip(lines, 190)   # the window is as high as the mobs of the pull


# The same list with the time to pull (behind the `timetopull` switch): the demo's invented times, the tooltip of the
# mob about to be pulled with its five lines.
def focus_list_pull(theme):
    rows = [focus_row(MOB_LOOSE, "danger", KOR, False, BRAM, 64, 36, pull=0),
            focus_row(MOB_CLOSE, "danger", BRAM, True, T("UNIT_YOU"), 94, 6, pull=3),
            focus_row(MOB_NO_TANK, "warning", None, True, SELA, 55, 45, pull=0),
            focus_row("Gorrak", "safe", BRAM, True, KOR, 71, 29, me=True, pull=0),
            focus_row(MOB_SECRET, "unknown", why=T("FOCUS_SHORT_SECRET")),
            focus_row(MOB_GONE, "unknown", why=T("FOCUS_SHORT_NO_TOKEN"))]
    body = focus_head() + pull_bar(6, "danger", T("FOCUS_BADGE_AGGRO", KOR), open_=True) + "".join(rows)
    foot = T("FOCUS_FOOTER", T("FOCUS_REACH_ALL"), 6, 8, 0.4)
    lines = [MOB_CLOSE, tip_kind(T("TIP_STATE", T("STATE_DANGER"), T("CAT_CALCULATED")), "danger"), T("FOCUS_WHY_CLOSE"),
             T("FOCUS_PULL_TIME", 3, T("CONF_MEDIUM")), T("FOCUS_PULL_MAY_YOU", 3),
             T("FOCUS_PULL_TREND", 2.1, T("CONF_MEDIUM"), 6, 5), T("FOCUS_PULL_RAW", 122),
             T("FOCUS_NET", "+240", T("CONF_MEDIUM")), tip_note(T("TIP_READ", 0.2)), tip_note(T("FOCUS_CLICK_PIN"))]
    return mon_window(theme, "live", body, foot) + tip(lines, 150)


# The Monitor window and the mob window side by side (UI/MobWindow.lua, SPEC-07 §2.10): the players keep their list and
# the pull bar; the second window has the title bar, the rows of the Dungeon Focus and the footer, 28 + 6 + rows + 16.
def focus_window(theme):
    rows = [mon_row(theme, BRAM, "warrior", "tank", "safe", 100, holder=True),
            mon_row(theme, KOR, "rogue", "dps", "safe", 71, trend="up"),
            mon_row(theme, T("UNIT_YOU"), "mage", "dps", "safe", 30, me=True, trend="flat"),
            mon_row(theme, SELA, "priest", "healer", "safe", 8, trend="flat")]
    body = focus_head() + pull_bar(6, "danger", T("FOCUS_BADGE_AGGRO", KOR)) + mon_list(rows)
    main = lib.window(theme, "monitor", f'<div class="mon">{body}{mon_foot(quality(100), False)}</div>', 40, 110, 1.8,
                      "live", lib.title_hidden(T(lib.MODULE["live"][0])), mobs=icon("pull", 14))
    main = main.replace("transform-origin:0 0", f"transform-origin:0 0;height:{mon_height(body)}px", 1)
    mobs = [focus_row(MOB_LOOSE, "danger", KOR, False, BRAM, 64, 36),
            focus_row(MOB_CLOSE, "danger", BRAM, True, T("UNIT_YOU"), 94, 6),
            focus_row(MOB_NO_TANK, "warning", None, True, SELA, 55, 45),
            focus_row("Gorrak", "safe", BRAM, True, KOR, 71, 29, me=True),
            focus_row(MOB_SECRET, "unknown", why=T("FOCUS_SHORT_SECRET")),
            focus_row(MOB_GONE, "unknown", why=T("FOCUS_SHORT_NO_TOKEN"))]
    foot = T("FOCUS_FOOTER", T("FOCUS_REACH_ALL"), 6, 8, 0.4)
    bar = (f'<div class="bar">{lib.logo()}<span class="name">{esc(T("WINDOW_TITLE_MOBS"))}</span>'
           f'<span class="icons" style="margin-left:auto"><span>{lib.icon_gear(12)}</span><span>{lib.icon_unlock(12)}</span>'
           f'<span>{lib.icon_cross(12)}</span></span></div>')
    second = (f'<div class="win compact {theme}" style="left:620px;top:110px;transform:scale(1.8);transform-origin:0 0;'
              f'height:{50 + 20 * len(mobs)}px">{bar}<div class="mon" style="top:32px">{"".join(mobs)}'
              f'<div class="mfoot"><span class="mtext">{esc(foot)}</span></div></div>{lib.GRIP}</div>')
    return main + second


# The pre-aggro line out of combat (UI/PreAggroLine.lua, SPEC-07 §9.6; behind the `preaggro` switch): in the place of
# the pull bar, the short form of a narrow window, the tooltip with the full sentence.
def focus_preaggro(theme):
    line = (f'<div class="pull"><span class="word" style="color:var(--text-2);margin-left:4px">'
            f'{esc(T("PREAGGRO_SHORT", 3))}</span><span style="margin-right:4px">· {esc(T("CAT_HYPOTHESIS"))}</span></div>')
    rows = [mon_row(theme, BRAM, "warrior", "tank", "safe", 100, holder=True),
            mon_row(theme, KOR, "rogue", "dps", "safe", 71),
            mon_row(theme, T("UNIT_YOU"), "mage", "dps", "safe", 30, me=True),
            mon_row(theme, SELA, "priest", "healer", "safe", 8)]
    body = focus_head() + line + mon_list(rows)
    lines = [T("PREAGGRO_COUNT", 3) + " · " + T("CAT_HYPOTHESIS"), T("PREAGGRO_TIP_COUNTS"), T("PREAGGRO_TIP_CATEGORY"),
             T("PREAGGRO_TIP_NEVER"), T("PREAGGRO_TIP_ZERO"), tip_note(T("PREAGGRO_TIP_PLATES")),
             tip_note(T("PLATES_KEY_NOTE"))]
    return mon_window(theme, "live", body, quality(100)) + tip(lines, 200)


FOCUS_KINDS = [
    ("focus-preaggro", focus_preaggro, THEMES,
     "The line before a pull: how many hostile nameplates are not in combat, a hypothesis (behind a switch that is off)",
     "La riga prima di un pull: quante targhe ostili non sono in combattimento, un'ipotesi (dietro un interruttore spento)"),
    ("focus-bar", focus_bar, THEMES, "The pull bar of the Dungeon Focus: the count and the mob most at risk",
     "La barra del pull del Dungeon Focus: il numero e il mob più a rischio"),
    ("focus-list", focus_list, THEMES,
     "The list of the Dungeon Focus: by risk, the monitored mob ringed, unknown mobs with their reason",
     "L'elenco del Dungeon Focus: per rischio, il mob monitorato con l'anello, i mob sconosciuti con il motivo"),
    ("focus-list-pull", focus_list_pull, THEMES,
     "The list of the Dungeon Focus with the Pull in column and the tooltip of a mob about to change hands (behind a switch that is off)",
     "L'elenco del Dungeon Focus con la colonna Pull tra e il tooltip di un mob che sta per cambiare mani (dietro un interruttore spento)"),
    ("focus-window", focus_window, THEMES,
     "The mob window beside the Monitor window: the players' threat and the mobs together, the Mobs button lit",
     "La finestra dei mob accanto a quella del Monitor: la threat dei giocatori e i mob insieme, il pulsante Mob acceso"),
]

COACH_KINDS = [
    ("coach-dps", coach_dps, ["nebula", "warden"],
     "The Coach strip of a damage dealer: a predicted rise with its confidence",
     "La striscia del Coach per un DPS: un aumento previsto con la sua affidabilità"),
    ("coach-tank", coach_tank, ["nebula", "warden"],
     "The Coach strip of a tank: the second may overtake, with the margin",
     "La striscia del Coach per un tank: il secondo potrebbe superarti, con il margine"),
    ("coach-unknown", coach_unknown, ["nebula", "warden"], "Not enough data for advice, and why",
     "Dati insufficienti per un consiglio, e perché"),
    ("coach-hypothesis", coach_hypothesis, ["nebula", "warden"],
     "A role signal shown as a hypothesis: the player's drop, no prediction mark, no confidence, \"basis: hypothesis\"",
     "Un segnale di ruolo mostrato come ipotesi: il calo del giocatore, senza segno di previsione né affidabilità, «base: ipotesi»"),
    ("coach-tool", coach_tool, ["nebula", "warden"],
     "Class-aware advice: a tank has lost the mob, and the Coach names the ability the character knows, with its cooldown "
     "(the game's icon drawn as a plain stand-in) (v0.16.0)",
     "Consigli per classe: un tank ha perso il mob e il Coach nomina l'abilità che il personaggio conosce, con il suo "
     "cooldown (l'icona del gioco disegnata come semplice segnaposto) (v0.16.0)"),
    ("coach-tactic", coach_tactic, THEMES,
     "Tactical advice: a mob is casting and you know an interrupt; the tooltip says it can be interrupted, and that "
     "immunity is never known (v0.17.0)",
     "Consigli tattici: un mob sta lanciando e conosci un'interruzione; il tooltip dice che si può interrompere, e che "
     "l'immunità non è mai nota (v0.17.0)"),
    ("alert-danger", alert_danger, ["nebula", "warden"],
     "An alert in the strip, with the border in the colour of its state",
     "Un avviso nella striscia, con il bordo nel colore del suo stato"),
    ("alert-muted", alert_muted, ["nebula", "warden"], "Alerts muted until the end of the fight",
     "Avvisi silenziati fino alla fine del combattimento"),
]

MONITOR_KINDS = [
    ("monitor-values", monitor_values, THEMES,
     "The monitor with threat values: a damage dealer in WARNING with a prediction, one in DANGER",
     "Il monitor con i valori di threat: un DPS in ATTENZIONE con la previsione, uno in PERICOLO"),
    ("monitor-tank", monitor_tank, ["nebula", "warden"], "The tank's view, with the margin over the second",
     "La vista del tank, con il margine sul secondo"),
    ("monitor-state", monitor_state, ["nebula", "warden"],
     "State only: the client hides the values, the monitor shows the game's state",
     "Solo stato: il client nasconde i valori, il monitor mostra lo stato del gioco"),
    ("monitor-unknown", monitor_unknown, ["nebula", "warden"], "Nothing readable: threat data unavailable",
     "Nulla di leggibile: dati di threat non disponibili"),
    ("monitor-no-target", monitor_no_target, ["nebula", "warden"], "No target", "Nessun bersaglio"),
    ("monitor-demo", monitor_demo, ["nebula", "warden"], "Demo mode: an invented fight, said to be one",
     "Modalità demo: uno scontro inventato, dichiarato tale"),
    ("monitor-minimal", monitor_minimal, THEMES,
     "The minimal combat view in a party: no tabs, list header or footer; a damage dealer in WARNING and an unknown row (v0.9.0)",
     "La vista minima in combattimento in un gruppo: niente schede, intestazione o piede; un DPS in ATTENZIONE e una riga sconosciuta (v0.9.0)"),
    ("monitor-minimal-solo", monitor_minimal_solo, THEMES,
     "Alone in combat: the Coach strip has no room and the eye button says what is hidden and why (v0.9.0)",
     "Da soli in combattimento: la striscia del Coach non ha posto e il pulsante con l'occhio dice cosa è nascosto e perché (v0.9.0)"),
    ("monitor-heat", monitor_heat, THEMES,
     "The heatmap of the rows: a tint of each state, stronger near the next one; none on a low SAFE (v0.8.0)",
     "La heatmap delle righe: una tinta di ogni stato, più forte vicino al successivo; niente su un SAFE basso (v0.8.0)"),
    ("monitor-redgreen", monitor_redgreen, THEMES,
     "The monitor with the red-green friendly palette (v0.8.0)",
     "Il monitor con la tavolozza per rosso-verde (v0.8.0)"),
    ("monitor-blueyellow", monitor_blueyellow, THEMES,
     "The monitor with the blue-yellow friendly palette (v0.8.0)",
     "Il monitor con la tavolozza per blu-giallo (v0.8.0)"),
    ("settings-appearance", settings_appearance, THEMES,
     "The Appearance card with Colours and Marks: the standard palette and the red-green friendly one (v0.8.0)",
     "La card Aspetto con Colori e Segni: la tavolozza standard e quella per rosso-verde (v0.8.0)"),
    ("settings-active-colour", settings_active_colour, THEMES,
     "The colour of what is on: the theme's (the default) and teal (v0.22.0)",
     "Il colore di ciò che è acceso: quello del tema (predefinito) e verde acqua (v0.22.0)"),
    ("settings-monitor", settings_monitor, ["nebula", "warden"],
     "Settings: the Monitor card, its top and the page scrolled down",
     "Impostazioni: la card Monitor, la parte alta e la pagina scorsa in basso"),
    ("settings-combat-view", settings_combat_view, ["nebula", "warden"],
     "Settings: the Combat view card, its top and the page scrolled down (v0.9.0)",
     "Impostazioni: la card Vista in combattimento, la parte alta e la pagina scorsa in basso (v0.9.0)"),
    ("settings-signals", settings_signals, ["nebula", "warden"],
     "Settings: the Signals card (role signals), with and without Time-to-Pull",
     "Impostazioni: la card Segnali (segnali di ruolo), con e senza il Time-to-Pull"),
    ("settings-advice", settings_advice, ["nebula", "warden"],
     "Settings: the Advice card with Tactical advice: one switch per kind of tool and per rule; two tools known, and none",
     "Impostazioni: la card Consigli con i Consigli tattici: un interruttore per tipo di strumento e per regola; due strumenti noti, e nessuno"),
    ("settings-plates", settings_plates, ["nebula", "warden"],
     "Settings: the Plateswarden card with the call icons and their glossary, and the same card with the module not enabled",
     "Impostazioni: la card Plateswarden con le icone di chiamata e il loro glossario, e la stessa card con il modulo non abilitato"),
    ("settings-call-icons", settings_call_icons, ["nebula", "warden"],
     "Settings: the call icons in the Plateswarden card, with their glossary; right, the reason shown when there is no tank",
     "Impostazioni: le icone di chiamata nella card Plateswarden, con il glossario; a destra il motivo quando non c'è un tank"),
    ("settings-alerts", settings_alerts, ["nebula", "warden"],
     "Settings: the Alerts card with the note of the game's own threat warning",
     "Impostazioni: la card Avvisi con la nota dell'avviso della threat del gioco"),
]

REPORT_KINDS = [
    ("reports-narrow", reports_narrow, ["nebula", "warden"],
     "The Reports window at its smallest: place and enemy in the first column, and the empty list with its reason",
     "La finestra Reports alla misura minima: luogo e nemico nella prima colonna, e l'elenco vuoto col suo perché"),
    ("reports-list", reports_list, ["nebula", "warden"],
     "The Reports window: the list of recordings with Delete all, and the empty list with its reason",
     "La finestra Report: l'elenco delle registrazioni con Elimina tutte, e l'elenco vuoto con il motivo"),
    ("reports-delete", reports_delete, ["nebula", "warden"],
     "Deleting: the question for every recording, and the question for one fight",
     "La cancellazione: la domanda per tutte le registrazioni e quella per un solo scontro"),
    ("report-values", report_values, THEMES,
     "A report with threat values, each metric with its category",
     "Un report con i valori di threat, ogni metrica con la sua categoria"),
    ("report-state", report_state, ["nebula", "warden"],
     "A report when only the state is readable: no percentages", "Un report quando si legge solo lo stato: niente percentuali"),
    ("report-unknown", report_unknown, ["nebula", "warden"], "A report when nothing was readable, and why",
     "Un report quando nulla era leggibile, e perché"),
    ("report-aggro-lost", report_aggro_lost, THEMES,
     "The Aggro lost cards of a report: the first open one and, at the end of the page, the closed ones",
     "Le card Aggro perso di un report: la prima aperta e, in fondo alla pagina, quelle chiuse"),
    ("report-aggro-lost-state", report_aggro_lost_state, THEMES,
     "An Aggro lost card when only the state is readable: who and when, no percentages",
     "Una card Aggro perso quando si legge solo lo stato: chi e quando, nessuna percentuale"),
    ("settings-recording", settings_recording, ["nebula", "warden"],
     "Settings: the Recording card, its top and the page scrolled down",
     "Impostazioni: la card Registrazione, la parte alta e la pagina scorsa in basso"),
]

REPLAY_KINDS = [
    ("replay-values", replay_values, THEMES,
     "The replay of a fight with threat values: the chart, the controls, the events and the detail at the cursor",
     "Il replay di uno scontro con i valori di threat: grafico, comandi, eventi e dettaglio al cursore"),
    ("replay-state", replay_state, ["nebula"],
     "The replay when only the state is readable: lanes and states, no percentages",
     "Il replay quando si legge solo lo stato: corsie e stati, niente percentuali"),
    ("replay-unknown", replay_unknown, ["nebula"], "The replay when nothing was readable, and why",
     "Il replay quando nulla era leggibile, e perché"),
    ("replay-event", replay_event, ["nebula"],
     "A selected event: the window of 5 s around it and its missing data",
     "Un evento selezionato: la finestra di 5 s intorno e i dati mancanti"),
    ("replay-aggro-lost", replay_aggro_lost, THEMES,
     "The replay opened on an aggro loss: the cursor at the start of the 5 s before and the lines of the loss",
     "Il replay aperto su una perdita dell'aggro: il cursore all'inizio dei 5 s prima e le righe della perdita"),
    ("report-timeline", report_timeline, ["nebula"],
     "The report with the Timeline card and the Replay button",
     "Il report con la card Timeline e il pulsante Replay"),
]

# ---- Analytics (UI/Analytics.lua, M6.4). Invented data: the places, the players and the fights do not exist. --------

def analytics_head(on, places=0):
    selector = seg([T("ANALYTICS_PAGE_RECORDINGS"), T("ANALYTICS_PAGE")], on)
    if on:
        groups = T("ANALYTICS_PLACES_COUNT", places) if places else T("ANALYTICS_ENEMIES_COUNT", 3)
        text = T("ANALYTICS_HEADER", T("REPORTS_COUNT", 12), groups)
        side = f'<span style="color:var(--text-1);font-weight:500">{esc(text)}</span>'
    else:
        text = T("REPORTS_USAGE", T("REPORTS_COUNT", 12), T("REPORTS_KB", 640), T("REPORTS_MB_WHOLE", 2))
        side = f'<span style="color:var(--text-1);font-weight:500">{esc(text)}</span>{cat("estimated")}'
    return (f'<div style="display:flex;flex-wrap:wrap;gap:4px 12px;align-items:center;margin-bottom:8px">{selector}'
            f'<span style="display:flex;gap:8px;align-items:center">{side}</span></div>')


MONO = "font:500 11px/13px 'JetBrains Mono',monospace"


def enemy_row(name, group, numbers, on=False):
    back = "background:var(--secondary-container);box-shadow:inset 2px 0 0 var(--accent);" if on else ""
    right = f'<span style="color:var(--text-2);font-size:11px">{esc(group)}</span>' if group else ""
    low = f'<div style="{MONO};color:var(--text-2);white-space:nowrap;overflow:hidden">{esc(numbers)}</div>'
    return (f'<div style="height:32px;padding:1px 8px;{back}"><div style="display:flex;justify-content:space-between">'
            f'<span>{esc(name)}</span>{right}</div>{low}</div>')


def enemies_card(selected):
    def numbers(count, combat, day, hour, low, high):
        return " · ".join([T("ANALYTICS_FIGHTS", count), T("ANALYTICS_IN_COMBAT", combat), report_date(day, hour),
                           T("ANALYTICS_READABLE_RANGE", low, high)])
    rows = (enemy_row(T("ANALYTICS_ENEMY_CLASS", "Gorrak", T("MON_CLASS_ELITE")), T("ANALYTICS_GROUP_PARTY"),
                      numbers(5, "8:12", "26", "21:14", 62, 100), selected)
            + enemy_row("Old Skarn", T("ANALYTICS_GROUP_RAID"), numbers(3, "17:40", "25", "22:40", 88, 97))
            + enemy_row(T("ANALYTICS_UNKNOWN_ENEMIES"), "", T("ANALYTICS_FIGHTS", 2)))
    return card(T("ANALYTICS_ENEMIES"), f'<div style="margin-top:8px">{rows}</div>')


def mark(kind):
    colour = "var(--warn)" if kind == "ESTIMATED" else "var(--text-2)"
    return f'<span style="color:{colour};font-size:11px;margin-right:3px">{esc(T("ANALYTICS_MARK_" + kind))}</span>'


def table_cell(value, kind):
    if kind is None:
        return f'<span style="color:var(--text-3)">{esc(value)}</span>'
    colour = "var(--warn)" if kind == "ESTIMATED" else "var(--text-1)"
    return f'{mark(kind)}<span style="color:{colour}">{esc(value)}</span>'


def compare_table(columns):
    keys = ["DATE", "LENGTH", "READABLE", "CROSSINGS", "DANGER", "HOLDERS", "UNSTABLE", "RISK", "HIGHEST",
            "CLOSEST"][:columns]
    c, d, e = "CALCULATED", "DETECTED", "ESTIMATED"
    na, nc = T("REPORT_INSUFFICIENT"), T("ANALYTICS_NOT_COMPARABLE")

    def pct(v):
        return T("TIMELINE_PERCENT", v)

    rows = [
        (T("ANALYTICS_ALL_FIGHTS"), [("1:42", c), (T("ANALYTICS_PCT_WHOLE", 94), c), ("3 / 1", c), ("0:06", c),
                                     ("2", c), ("1 · 0:08", c), ("1.4", c), (pct(88.0), c), (pct(96.4), c)]),
        (report_date("26", "21:14"), [("1:42", d), (T("ANALYTICS_PCT_WHOLE", 98), c), ("4 / 1", c), ("0:06", c),
                                      ("2", d), ("1 · 0:08", c), ("1.8", c), (pct(91.0), d), (pct(96.4), d)]),
        (report_date("26", "20:51"), [(T("REPORT_AT_LEAST", "2:31"), e), (T("ANALYTICS_PCT_WHOLE", 38), c), (na, None),
                                      (na, None), (na, None), (na, None), (na, None), (na, None), (na, None)]),
        (report_date("25", "23:02"), [("1:30", d), (T("ANALYTICS_PCT_WHOLE", 91), c), (nc, None), (nc, None),
                                      ("1", d), (nc, None), (nc, None), (pct(84.2), d), (pct(90.1), d)]),
    ]
    head = "".join(f'<th style="text-align:{"left" if i == 0 else "right"};padding:0 4px;white-space:nowrap">'
                   f'{esc(T("ANALYTICS_COL_" + k))}</th>' for i, k in enumerate(keys))
    body = ""
    for i, (date, cells) in enumerate(rows):
        back = "background:var(--surface-2);" if i == 0 else ""
        tds = "".join(f'<td style="text-align:right;padding:0 4px;white-space:nowrap">{table_cell(v, k)}</td>'
                      for v, k in cells[:columns - 1])
        body += (f'<tr style="{back}height:22px"><td style="padding:0 4px;white-space:nowrap">{esc(date)}</td>'
                 f'{tds}</tr>')
    return (f'<table style="width:100%;border-collapse:collapse;margin-top:10px;{MONO}">'
            f'<tr style="height:22px;color:var(--text-3);font:600 11px/1 \'Outfit\',sans-serif">{head}</tr>{body}</table>')


def compare_card(columns):
    filters = "".join(
        f'<span style="display:inline-flex;gap:6px;align-items:center;margin-right:16px">'
        f'<span class="sw on" style="zoom:.7"></span><span style="font-size:11px;color:var(--text-2)">{esc(t)}</span></span>'
        for t in (T("ANALYTICS_FILTER_GROUP"), T("ANALYTICS_FILTER_DIFF"),
                  T("ANALYTICS_FILTER_ROLE_NAMED", T("ROLE_DAMAGER"))))
    context = " · ".join([T("ANALYTICS_FIGHTS", 3), T("ANALYTICS_CONTEXT_MEDIAN", "1:42"),
                          T("ANALYTICS_READABLE_RANGE", 38, 98)])
    inner = (f'<div style="margin-top:8px">{filters}</div><div class="body">{esc(context)}</div>'
             f'<div class="note" style="color:var(--warn);margin-top:6px">{esc(T("ANALYTICS_EXCLUDED_ONE"))}</div>'
             + compare_table(columns) + note(T("ANALYTICS_LEGEND"), "margin-top:6px"))
    return card(T("ANALYTICS_COMPARE_OF", "Gorrak"), inner)


def analytics_window(theme, cards, x, style="", module="idle", scroll=0):
    body = (f'<div class="page">{analytics_head(1)}<div class="column" style="margin-top:-{scroll}px">'
            f'{"".join(cards)}</div></div>')
    html = window(theme, "reports", body, x, TOP, module=module)
    return html.replace('style="left:', f'style="{style}left:', 1)


def analytics_places(theme):
    def place(name, count, combat, states):
        numbers = (T("ANALYTICS_FIGHTS", count) if count > 1 else T("ANALYTICS_FIGHTS_ONE")) + " · " + T("ANALYTICS_IN_COMBAT", combat)
        worst = " · ".join(T("REPORTS_TIP_LINE", T(key), str(n)) for key, n in states)
        return (f'<div style="height:56px;padding:2px 8px"><div style="font-size:13px">{esc(name)}</div>'
                f'<div style="font-size:12px;color:var(--text-2)">{esc(numbers)}</div>'
                f'<div style="font-size:12px;color:var(--text-2)">{esc(worst)}</div></div>')

    rows = (place("Blackrock Depths", 7, "21:40", [("STATE_DANGER", 2), ("STATE_WARNING", 3), ("STATE_SAFE", 2)])
            + place("The Deadmines", 4, "9:12", [("STATE_WARNING", 1), ("STATE_SAFE", 3)])
            + place(T("REPORTS_ZONE_UNKNOWN"), 1, "0:48", [("STATE_UNKNOWN", 1)]))
    inner = (f'<div style="margin-top:6px;font-size:12px;color:var(--text-2)">{esc(T("ANALYTICS_PLACES_NOTE"))}</div>'
             f'<div style="margin-top:8px">{rows}</div>')
    body = (f'<div class="page">{analytics_head(1, 3)}<div class="column">'
            f'{card(T("ANALYTICS_BY_PLACE"), inner)}</div></div>')
    return window(theme, "reports", body, LEFT, TOP, module="idle")


def analytics_overview(theme):
    choose = card(T("ANALYTICS_COMPARE"), f'<div class="body" style="font-weight:500">{esc(T("ANALYTICS_CHOOSE"))}</div>')
    return (analytics_window(theme, [enemies_card(False), choose], LEFT)
            + analytics_window(theme, [compare_card(4)], RIGHT))


def analytics_compare(theme):
    return analytics_window(theme, [enemies_card(True), compare_card(9)], LEFT, "width:1152px;height:600px;")


def report_analytics(theme):
    def line(key, kind, value, off=False):
        return metric(key, kind, value, off)

    first = (line("ANALYTICS_METRIC_VALID", "calculated",
                  T("REPORT_QUALITY", 82, 0, 18) + " · " + T("ANALYTICS_COVERAGE", 96))
             + line("ANALYTICS_METRIC_CROSSINGS", "calculated",
                    T("ANALYTICS_CROSSINGS", "7", "2") + " · " + T("REPORT_BASIS_THRESHOLDS", WARNING, DANGER))
             + line("ANALYTICS_METRIC_STATE_TIME", "calculated", T("ANALYTICS_STATE_TIME", "0:24", "0:06"))
             + line("ANALYTICS_METRIC_HOLDERS", "detected", T("ANALYTICS_HOLDERS", "3", 1, 1, 1))
             + line("ANALYTICS_METRIC_AGGRO_TAKEN", "detected", "1"))
    intervals = "".join(
        f'<div style="color:var(--accent-text);font-size:11px;margin:3px 0 0 0">{esc(T("ANALYTICS_INTERVAL", a, b, n))}</div>'
        for a, b, n in (("0:12", "0:19", 3), ("0:51", "0:58", 4)))
    second = (line("ANALYTICS_METRIC_UNSTABLE", "calculated", T("ANALYTICS_UNSTABLE", "2", "0:14"))
              + intervals + note(T("ANALYTICS_REPLAY_HINT"))
              + line("ANALYTICS_METRIC_RISK", "unknown",
                     T("REPORT_INSUFFICIENT") + " · " + T("ANALYTICS_WHY_SHORT_KNOWN"), True)
              + line("ANALYTICS_METRIC_CLOSEST", "detected", T("ANALYTICS_CLOSEST", KOR, T("TIMELINE_PERCENT", 96.4),
                                                               "1:12"))
              + f'<div style="color:var(--accent-text);font-size:11px;margin-top:10px">'
                f'{esc(T("ANALYTICS_COMPARE_WITH", 4, "Gorrak"))}</div>')
    cards = [report_head("Gorrak · " + T("MON_CLASS_BOSS")), card(T("ANALYTICS_PAGE"), first + second)]

    def shot(x, scroll):
        body = (f'<div class="page">{analytics_head(0)}<div style="position:absolute;left:0;right:0;top:44px;bottom:0;'
                f'overflow:hidden"><div class="column" style="margin-top:-{scroll}px">{"".join(cards)}</div></div></div>')
        return window(theme, "reports", body, x, TOP, module="idle")

    return shot(LEFT, 90) + shot(RIGHT, 390)


def export_box(theme):
    """UI/ExportBox.lua (M6.5): the box of 640 x 460 on a fight's text, with the names warning."""
    def cat_word(key):
        return T("CAT_" + key)

    def entry(key, category, value):
        return T("TIP_TAGGED", T(key), cat_word(category)) + ": " + value

    title = T("EXPORT_TITLE_TEXT", "Gorrak", report_date("26", "21:14"), "Gloomhold")
    lines = ["```", title,
             entry("REPORT_METRIC_DURATION", "DETECTED", "1:42 · " + T("REPORT_IN_COMBAT", "1:40")),
             entry("REPORT_METRIC_QUALITY", "CALCULATED", T("REPORT_QUALITY", 98, 0, 2)),
             T("ANALYTICS_PAGE"),
             entry("ANALYTICS_METRIC_CROSSINGS", "CALCULATED", T("ANALYTICS_CROSSINGS", "4", "1")),
             "  " + T("REPORT_BASIS_THRESHOLDS", WARNING, DANGER),
             entry("ANALYTICS_METRIC_STATE_TIME", "CALCULATED", T("ANALYTICS_STATE_TIME", "0:24", "0:06")),
             T("ANALYTICS_METRIC_RISK") + ": " + T("REPORT_INSUFFICIENT") + " · " + T("ANALYTICS_WHY_SHORT_KNOWN")]
    d, c = T("ANALYTICS_MARK_DETECTED"), T("ANALYTICS_MARK_CALCULATED")
    table = [[T("EXPORT_COL_UNIT"), T("EXPORT_COL_WARNING"), T("EXPORT_COL_DANGER"), T("EXPORT_COL_MAX"),
              T("EXPORT_COL_READABLE")],
             [ME, f"2 {c}", f"1 {c}", T("TIMELINE_PERCENT", 91.0) + f" {d}", T("ANALYTICS_PCT_WHOLE", 98) + f" {c}"],
             [BRAM, f"0 {c}", f"0 {c}", T("TIMELINE_PERCENT", 100.0) + f" {d}", T("ANALYTICS_PCT_WHOLE", 98) + f" {c}"],
             [KOR, f"2 {c}", f"0 {c}", T("TIMELINE_PERCENT", 96.4) + f" {d}", T("ANALYTICS_PCT_WHOLE", 91) + f" {c}"]]
    widths = [max(len(r[i]) for r in table) for i in range(len(table[0]))]
    lines += ["  ".join(v.ljust(widths[i]) for i, v in enumerate(r)).rstrip() for r in table]
    lines += [T("EXPORT_LEGEND_MARKS"), "```"]
    text = "".join(f'<div style="white-space:pre-wrap">{esc(line)}</div>' for line in lines)
    warn = ('<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="var(--state-warning)" stroke-width="2.4" '
            'stroke-linecap="round" stroke-linejoin="round"><path d="M12 3 22 20H2z"/><path d="M12 10v4M12 17v.01"/></svg>')
    selectors = (seg([T("EXPORT_CONTENT_FIGHT"), T("EXPORT_CONTENT_EVENTS"), T("EXPORT_CONTENT_READINGS")], 0)
                 + seg([T("EXPORT_FORMAT_TEXT"), T("EXPORT_FORMAT_CSV")], 0, "margin-left:auto"))
    at = "position:absolute;left:{}px;top:{}px;"
    box = (f'<div style="position:absolute;left:280px;top:130px;width:640px;height:460px;background:var(--surface-1);'
           f'border:1px solid var(--border);border-radius:12px;box-shadow:0 24px 60px -20px rgba(0,0,0,.7)">'
           f'<div style="{at.format(20, 18)}font:600 20px/24px Outfit,sans-serif">'
           f'{esc(T("EXPORT_TITLE", T("EXPORT_CONTENT_FIGHT"), "Gorrak"))}</div>'
           f'<div style="position:absolute;left:16px;right:16px;top:48px;display:flex">{selectors}</div>'
           f'<div style="{at.format(20, 90)}display:flex;gap:8px;align-items:center;font-size:11px;color:var(--text-2)">'
           f'<span class="sw" style="zoom:.7"></span>{esc(T("EXPORT_REPLACE"))}</div>'
           f'<div style="{at.format(20, 116)}display:flex;gap:6px;align-items:center;font-size:11px;color:var(--text-2)">'
           f'{warn}{esc(T("EXPORT_WARNING"))}</div>'
           f'<div style="position:absolute;left:16px;right:16px;top:138px;bottom:78px;padding:8px;border-radius:8px;'
           f'background:var(--surface-2);border:1px solid var(--outline);overflow:hidden;{MONO}">{text}</div>'
           f'<div style="position:absolute;left:20px;bottom:56px;{MONO};color:var(--text-3)">'
           f'{esc(T("EXPORT_SIZE", T("REPORTS_KB", 3)))}</div>'
           f'<div style="position:absolute;left:20px;bottom:22px;right:150px;font-size:11px;color:var(--text-2)">'
           f'{esc(T("EXPORT_HINT"))}</div>'
           f'<span class="btn primary" style="position:absolute;right:16px;bottom:14px;width:120px;margin:0">'
           f'{esc(T("EXPORT_CLOSE"))}</span></div>')
    return box


ANALYTICS_KINDS = [
    ("analytics-overview", analytics_overview, ["nebula"],
     "The Analytics page: the enemies, and a comparison in a narrow window with the last columns left out",
     "La pagina Analytics: i nemici, e un confronto in una finestra stretta con le ultime colonne fuori"),
    ("analytics-places", analytics_places, ["nebula"],
     "The Analytics page when the game hid every enemy name: the fights grouped by place",
     "La pagina Analytics quando il gioco ha nascosto i nomi dei nemici: gli scontri per luogo"),
    ("analytics-compare", analytics_compare, THEMES,
     "A comparison of fights: the All fights row, Insufficient data and Not comparable",
     "Un confronto di scontri: la riga Tutti gli scontri, Dati insufficienti e Non confrontabile"),
    ("report-analytics", report_analytics, ["nebula"],
     "The report's Analytics card, with the unstable intervals and the link to the comparison",
     "La card Analytics del report, con gli intervalli instabili e il collegamento al confronto"),
    ("export-box", export_box, ["nebula"],
     "The export box: a fight as text, already selected, under the warning about names",
     "La casella dell'esportazione: uno scontro come testo, già selezionato, sotto l'avviso dei nomi"),
]


# ---- Plateswarden: the addon's own enemy nameplates (SPEC-10 §7–§8, behind the `plates` switch) ----------------------
# The colours are those of UI/Theme.lua (the standard palette of Theme.PLATE_PALETTES and the shared ones). The mobs and
# spells are invented. The dragon is the glyph of Azeroth Accord (tools/make_icons.py, same owner, GPL-3.0, ADR 0012);
# the other icons are drawn here.

PLATE = lib.plate_colours()
_DRAGON = [(3.0, 21.5), (4.6, 16.2), (3.2, 13.8), (5.6, 13.2), (4.4, 10.2), (7.0, 10.0), (2.4, 3.2), (8.2, 6.2),
           (9.0, 2.0), (11.6, 6.4), (14.4, 6.6), (17.2, 8.6), (21.6, 10.0), (22.2, 12.2), (20.2, 13.2), (19.0, 12.4),
           (18.0, 13.8), (16.8, 12.6), (14.2, 13.2), (16.6, 15.6), (20.6, 15.2), (19.0, 17.8), (14.6, 18.2),
           (11.8, 17.4), (11.0, 21.5)]
# The four looks of a cast (M18.9, §7.1): the fill, and the cell of the icon sheet in the square at the right.
CAST_LOOKS = {"ready": (PLATE["cast"], "hand"), "cooling": (PLATE["cast-cooling"], "stopwatch"),
              "locked": (PLATE["locked"], "lock"), "unknown": (PLATE["cast-unknown"], "question")}
PLATE_ICONS = {
    "dragon": '<polygon points="{}" fill="currentColor"/><polygon points="11.2,9 14.4,9.4 12.4,10.8" fill="{}"/>'.format(
        " ".join(f"{x},{y}" for x, y in _DRAGON), PLATE["disc"]),
    "skull": '<path d="M12 2.5a8.5 8.5 0 0 0-8.5 8.5c0 3 1.4 5 3.2 6.1V21h10.6v-3.9c1.8-1.1 3.2-3.1 3.2-6.1A8.5 8.5 0 0 0 '
             '12 2.5z" fill="currentColor"/><circle cx="8.6" cy="11.4" r="2.2" fill="{0}"/><circle cx="15.4" cy="11.4" '
             'r="2.2" fill="{0}"/><path d="M10 17.2h1.2v3.8H10zM12.8 17.2H14v3.8h-1.2z" fill="{0}"/>'.format(PLATE["disc"]),
    "star": '<polygon points="12,2 14.9,8.6 22,9.3 16.6,14 18.2,21 12,17.3 5.8,21 7.4,14 2,9.3 9.1,8.6" fill="currentColor"/>',
    "eye": '<path d="M1.5 12S5.5 5 12 5s10.5 7 10.5 7-4 7-10.5 7S1.5 12 1.5 12z" fill="currentColor"/>'
           '<circle cx="12" cy="12" r="3.4" fill="{}"/>'.format(PLATE["disc"]),
    "crown": '<path d="M3 17.5 2 7l5.5 4.5L12 4l4.5 7.5L22 7l-1 10.5z" fill="currentColor"/><rect x="3" y="18.8" width="18" '
             'height="2.4" rx="1" fill="currentColor"/>',
    "spell": '<circle cx="12" cy="12" r="9" fill="#3B2A55"/><path d="M12 5l2 5 5 .5-4 3.5 1.5 5L12 16l-4.5 3 1.5-5-4-3.5 5-.5z" '
             'fill="#F2D27A"/>',
}
HALO = ("text-shadow:-1px 0 0 var(--bg),1px 0 0 var(--bg),0 -1px 0 var(--bg),0 1px 0 var(--bg),"
        "-1px -1px 0 var(--bg),1px 1px 0 var(--bg),1px -1px 0 var(--bg),-1px 1px 0 var(--bg)")


def plate_icon(name, size, colour):
    return (f'<svg width="{size}" height="{size}" viewBox="0 0 24 24" style="display:block;color:{colour}">'
            f'{PLATE_ICONS[name]}</svg>')


def plate(x, y, z, name, level=None, colour="hostile", icon=None, marker=False, target=False, cast=None,
          health=0.7, slots=False, dashed=False, threat=None, risk=None, call=None, words=False, hair=False,
          level_ink=None):
    """One plate at SPEC-10 §7.1 sizes times `z`; (x, y) is the top left corner of the health bar. `call` is the glossary
    index of its call icon (M18.5, §16.8), in the advice's place or above it; `words` writes its name instead. `hair`: the
    lines of one point are one pixel at least (Parts.Rescale, §7.1), which matters under z = 1."""
    h = max(1, 1 / z) if hair else 1   # one point of the design, or one pixel of the image when that is more
    fill, back, disc, unknown = PLATE[colour], PLATE["back"], PLATE["disc"], PLATE["unknown"]
    if risk:   # *Colour health by threat risk*: the badge's state colour, bar and icon alike
        fill = f"var(--state-{risk})"
    def box(px, py, w, h, extra=""):
        return f'position:absolute;left:{px * z:.1f}px;top:{py * z:.1f}px;width:{w * z:.1f}px;height:{h * z:.1f}px;{extra}'
    parts = []
    if slots:   # the places of M15, drawn dashed only in the layout preview
        line = "border:1px dashed var(--text-3);border-radius:4px;"
        parts += [f'<div style="{box(-103, -2, 92, 14, line)}"></div>', f'<div style="{box(122, -2, 72, 14, line)}"></div>',
                  f'<div style="{box(-10, -27, 140, 12, line)}"></div>']
    # the health bar: the back, then the fill one point inside it, or the unknown form
    if health is None:
        hatch = f"repeating-linear-gradient(135deg,transparent 0 {3 * z}px,{unknown}55 {3 * z}px {4 * z}px)"
        parts.append(f'<div style="{box(0, 0, 120, 10, f"background:{hatch},{back};border-radius:{2 * z}px;")}">'
                     f'<div style="position:absolute;inset:0;display:grid;place-items:center;color:var(--text-3);'
                     f'font:600 {9 * z}px/1 Outfit,sans-serif">?</div></div>')
    else:
        edge = f"outline:{z:.0f}px dashed {fill};outline-offset:{z:.0f}px;" if dashed else ""
        parts.append(f'<div style="{box(0, 0, 120, 10, f"background:{back};border-radius:{2 * z}px;{edge}")}">'
                     f'<div style="{box(h, h, (120 - 2 * h) * health, 10 - 2 * h, f"background:{fill};border-radius:{1.5 * z}px;")}"></div></div>')
    if icon:
        ring = (f"background:{disc};border-radius:50%;box-shadow:0 0 0 {max(1, z * .5):.1f}px var(--border-strong);"
                "display:grid;place-items:center;")
        parts.append(f'<div style="{box(-9, -4, 18, 18, ring)}">{plate_icon(icon, round(12 * z), fill)}</div>')
    # the name line, centred on the bar: marker, name, level
    mark = (f'<span style="display:inline-block;width:{10 * z}px;height:{10 * z}px;margin-right:{3 * z}px;'
            f'background:#B455E0;transform:rotate(45deg) scale(.75);border-radius:{1.5 * z}px;'
            f'box-shadow:0 0 0 {z * .6:.1f}px #2A0F38"></span>') if marker else ""
    named = f'<span style="color:var(--text-1);{HALO}">{esc(name)}</span>'
    lvl = (f'<span style="margin-left:{3 * z}px;color:{level_ink or "var(--text-2)"};font:400 {9 * z}px/1 Outfit,sans-serif;{HALO}">'
           f'{esc(level)}</span>') if level is not None else ""
    parts.append(f'<div style="{box(-20, -14, 160, 12)}display:flex;justify-content:center;align-items:center;'
                 f'white-space:nowrap;font:500 {10 * z}px/1 Outfit,sans-serif">{mark}{named}{lvl}</div>')
    if target:
        parts.append(f'<div style="{box(0, 10 + h, 120, 2 * h, "background:var(--accent);border-radius:1px;")}"></div>')
    if cast:   # (spell, how far, look): M18.9, the colour and the symbol of CAST_LOOKS
        spell, done, look = cast
        tint, cell = CAST_LOOKS[look]
        sheet = lib.sheet_cell("icons.tga", 16, lib.sheet_names("icons").index(cell))
        symbol = (f'<div style="{box(105, 0, 15, 15, f"background:{tint};display:grid;place-items:center;")}">'
                  f'{_masked(sheet, round(12 * z), PLATE["disc"])}</div>')
        parts.append(f'<div style="{box(0, 14, 120, 15, f"background:{back};")}">'
                     f'<div style="{box(15, h, (90 - h) * done, 15 - 2 * h, f"background:{tint};")}"></div>'
                     f'<div style="{box(0, 0, 15, 15, "display:grid;place-items:center;")}">{plate_icon("spell", round(15 * z), "")}</div>'
                     f'<div style="{box(17, 0, 86, 15)}display:grid;place-items:center;color:var(--text-1);'
                     f'font:400 {9 * z}px/1 Outfit,sans-serif;{HALO}">{esc(spell)}</div>{symbol}</div>')
    if threat:
        parts.append(plate_threat(box, z, **threat))
    if call is not None:
        parts.append(plate_call(box, z, call, bool(threat and threat.get("advice")), words))
    return f'<div style="position:absolute;left:{x}px;top:{y}px">{"".join(parts)}</div>'


def plate_call(box, z, index, raised, words):
    name = lib.sheet_names("callIcons")[index]
    colour = lib.call_colours("standard")[name]
    top = -43 if raised else -29
    if words:
        body = (f'<span style="color:{colour};font:500 {10 * z}px/1 Outfit,sans-serif;white-space:nowrap;{HALO}">'
                f'{esc(T("CALL_ICON_" + name.upper()))}</span>')
    else:
        body = _call_icon(index, round(14 * z), colour, halo=True)
    return f'<div style="{box(30, top, 60, 14)}display:flex;justify-content:center;align-items:center">{body}</div>'


def plate_threat(box, z, state, mark=False, number=None, why=None, arrow=False, predict=False, seconds=None,
                 compact=False, advice=None):
    """The threat of M15.3 on a plate (SPEC-10 §15.3-§15.5): the list's pill left of the disc, the cells at the right."""
    pill = (f'<span class="badge" style="background:var(--state-{state});width:14px;padding:0;'
            f'justify-content:center">{icon("state-" + state)}</span>') if compact else badge(state)
    out = [f'<div style="{box(-103, -2, 92, 14)}display:flex;justify-content:flex-end;align-items:center">'
           f'<span style="display:block;transform:scale({z});transform-origin:right center">{pill}</span></div>']
    ink = (lambda text, colour: f'<span style="color:var({colour});font:400 {9 * z}px/1 Outfit,sans-serif;'
                                f'white-space:nowrap;{HALO}">{esc(text)}</span>')
    def cell(px, width, body):
        return f'<div style="{box(px, -2, width, 14)}display:flex;align-items:center">{body}</div>'
    def glyph(name, size):
        return f'<div style="color:var(--text-2);filter:drop-shadow(0 0 {z}px var(--bg))">{icon(name, round(size * z))}</div>'
    if why:
        out.append(cell(122, 72, ink("? " + why, "--text-3")))
    if mark:
        out.append(cell(122, 10, glyph("tank", 10)))
    if number:
        out.append(cell(134, 28, ink(number, "--text-1")))
    if arrow:
        out.append(cell(164, 10, glyph("trend-up", 10)))
    if predict:
        out.append(cell(175 if arrow else 164, 8, glyph("predict", 8)))
    if seconds:
        out.append(cell(173, 21, ink(T("MON_TIME", seconds), "--text-2")))
    if advice:   # the Coach's short form above the name (M15.5): True is the mark alone, else the locale key, or
        # (key, (kind, name, cooldown)): the tool after the words, 4 pt, its 10 pt icon, 2 pt, its name (M16.4, M17.4)
        tool = None
        if isinstance(advice, tuple):
            advice, tool = advice
        words = "" if advice is True else (f'<span style="margin-left:{2 * z}px;color:var(--state-{state});'
                                           f'font:500 {10 * z}px/1 Outfit,sans-serif;{HALO}">{esc(T(advice))}</span>')
        if tool:
            kind, name, cooldown = tool
            words += (f'<span style="margin-left:{4 * z}px;display:inline-flex">{tool_icon(kind, round(10 * z), cooldown)}'
                      f'</span><span style="margin-left:{2 * z}px;color:var(--text-1);font:500 {9 * z}px/1 Outfit,'
                      f'sans-serif;{HALO}">{esc(name)}</span>')
        out.append(f'<div style="{box(-10, -27, 140, 12)}display:flex;justify-content:center;align-items:center;'
                   f'white-space:nowrap"><span style="color:var(--state-{state});filter:drop-shadow(0 0 {z}px var(--bg))">'
                   f'{icon("coach", round(10 * z))}</span>{words}</div>')
    return "".join(out)


def _plates_italian():
    return lib.LANG[0] == "itIT"


def plates_kinds(theme):
    """Hostile, neutral and tapped mobs; an elite as the target; a rare and a rare elite with a marker; a dungeon boss
    casting and a raid boss casting what cannot be interrupted."""
    z, xs, ys = 2.0, (120, 480, 840), (120, 330, 540)
    ember, ward = ("Frusta di brace", "Sigillo cinereo") if _plates_italian() else ("Ember Lash", "Cinder Seal")
    return "".join([
        plate(xs[0], ys[0], z, "Ashfang Raider", "21", "hostile", health=.82),
        plate(xs[1], ys[0], z, "Dustplain Strider", "19", "neutral", health=1.0),
        plate(xs[2], ys[0], z, "Ridgeback Prowler", "20", "tapped", health=.55),
        plate(xs[0], ys[1], z, "Gloomtide Warden", "61", "hostile", icon="star", target=True, health=.64),
        plate(xs[1], ys[1], z, "Silvermane", "34", "hostile", icon="eye", health=.9),
        plate(xs[2], ys[1], z, "Vexhollow the Old", "58", "neutral", icon="crown", marker=True, health=.71),
        plate(xs[0], ys[2], z, "Gorrak", "??", "hostile", icon="skull", cast=(ember, .45, "ready"), health=.38),
        plate(xs[1], ys[2], z, "Vaelith the Ashen", "??", "hostile", icon="dragon", cast=(ward, .7, "locked"), health=.93),
        plate(xs[2], ys[2], z, "Ashfang Raider", "22", "hostile", cast=(ember, .2, "cooling"), health=.47),
    ])


def plates_cast(theme):
    """M18.9: the four looks of a cast, by whether it can be interrupted and whether a tool of the character is ready."""
    z, xs, ys = 2.6, (150, 690), (240, 460)
    ember, ward = ("Frusta di brace", "Sigillo cinereo") if _plates_italian() else ("Ember Lash", "Cinder Seal")
    return "".join([
        plate(xs[0], ys[0], z, "Ashfang Raider", "22", "hostile", cast=(ember, .55, "ready"), health=.82),
        plate(xs[1], ys[0], z, "Dustplain Strider", "21", "neutral", cast=(ember, .7, "cooling"), health=.64),
        plate(xs[0], ys[1], z, "Gorrak", "??", "hostile", icon="skull", cast=(ward, .4, "locked"), health=.9),
        plate(xs[1], ys[1], z, "Ridgeback Prowler", "22", "hostile", cast=(ward, .6, "unknown"), health=.47),
    ])


def plates_unknown(theme):
    """Left: one plate drawn large, with the dashed places of M15 (badge, percentage, advice). Right: the unknown forms:
    a reaction not known, a health with no answer, a secret classification and level, a name with no answer."""
    return "".join([
        plate(300, 220, 2.4, "Gloomtide Warden", "61", "hostile", icon="star", target=True, slots=True, health=.64),
        plate(820, 120, 2.0, "Murkfen Lurker", "27", "unknown", dashed=True, health=.6),
        plate(820, 290, 2.0, "Murkfen Lurker", "27", "hostile", health=None),
        plate(820, 460, 2.0, "Hollowbark Sentinel", None, "hostile", health=.75),
        plate(820, 610, 2.0, T("REPORT_UNKNOWN"), "27", "hostile", icon="star", health=.5),
    ])


def plates_threat(theme):
    """The player's threat on the plates (M15.3, behind a switch): the list's pill, the holder mark, the percentage or the
    tank's margin, the change, state only and unknown. Invented mobs and numbers."""
    z, xs, ys = 2.0, (260, 800), (110, 260, 410, 560)
    def mob(i, name, **threat):
        return plate(xs[i % 2], ys[i // 2], z, name, "22", "hostile", health=.8 - .06 * i, threat=threat)
    return "".join([
        mob(0, "Ashfang Raider", state="safe", number="62 %", arrow=True),
        mob(1, "Dustplain Strider", state="warning", number="84 %", predict=True, seconds=4),
        mob(2, "Gloomtide Warden", state="danger", mark=True, number="100 %"),
        mob(3, "Ridgeback Prowler", state="safe", mark=True, number="+38"),
        mob(4, "Murkfen Lurker", state="warning", number="78 %", arrow=True, predict=True),
        mob(5, "Hollowbark Sentinel", state="danger", mark=True, number="-4"),
        mob(6, "Silvermane", state="safe"),
        mob(7, "Vexhollow the Old", state="unknown", why=T("PLATE_WHY_SECRET")),
    ])


def plates_threat_options(theme):
    """M15.4: left, *Colour health by threat risk*; right, the *Compact badge* (the bars in the reaction colour)."""
    z, ys = 2.0, (120, 290, 460, 610)
    rows = (("Ashfang Raider", "safe", "62 %"), ("Dustplain Strider", "warning", "84 %"),
            ("Gloomtide Warden", "danger", "100 %"), ("Silvermane", "unknown", None))
    out = []
    for y, (name, state, number) in zip(ys, rows):
        why = None if number else T("PLATE_WHY_SECRET")
        out.append(plate(260, y, z, name, "22", "hostile", icon="star", health=.7, risk=state,
                         threat=dict(state=state, number=number, why=why)))
        out.append(plate(800, y, z, name, "22", "hostile", icon="star", health=.7,
                         threat=dict(state=state, number=number, why=why, compact=True)))
    return "".join(out)


def plates_advice(theme):
    """M15.7, two pulls: left, a damage dealer's: every mob in Warning or Danger shows its own short advice above its
    name, at the same time, and a safe mob none; right, a tank's: *Take it back* on the mob a non-tank holds, *Margin
    shrinking* and *Margin very small* on the mobs it holds with a small margin, a safe one with none."""
    z, ys = 2.0, (110, 260, 410, 560)
    left = (("Gloomtide Warden", "warning", "86 %", "COACH_SHORT_WARNING", False),
            ("Ashfang Raider", "danger", "95 %", "COACH_SHORT_DANGER", False),
            ("Silvermane", "safe", "41 %", None, False),
            ("Murkfen Lurker", "warning", "83 %", "COACH_SHORT_WARNING", False))
    right = (("Dustplain Strider", "danger", "40 %", "COACH_SHORT_TANK_LOST", False),
             ("Ridgeback Prowler", "warning", "+12", "COACH_SHORT_TANK_WARNING", True),
             ("Hollowbark Sentinel", "danger", "+6", "COACH_SHORT_TANK_DANGER", True),
             ("Vexhollow the Old", "safe", "+47", None, True))
    out = []
    for x, rows in ((260, left), (800, right)):
        for i, (name, state, number, advice, holds) in enumerate(rows):
            out.append(plate(x, ys[i], z, name, "22", "hostile", health=.8 - .1 * i, target=i == 0,
                             threat=dict(state=state, number=number, mark=holds, advice=advice)))
    return "".join(out)


def plates_tactics(theme):
    """M17.4, one advice per plate with the ability that goes with it: left a warrior's pull: *Interrupt* on a mob that is
    casting, *Control it* on a mob that is on the healer, *Weaken it* on an elite the tank holds, none on a mob with
    nothing to do; right a rogue's: the same mobs, but a rogue knows no ability that weakens, so the elite gets none."""
    z, ys = 2.0, (120, 280, 440, 600)
    ember = "Frusta di brace" if _plates_italian() else "Ember Lash"
    left = (("Ashfang Raider", "safe", "34 %", ("COACH_SHORT_INTERRUPT", ("interrupt", "Pummel", 0)), (ember, .55, "ready")),
            ("Dustplain Strider", "warning", "86 %", ("COACH_SHORT_CONTROL", ("control", "Intimidating Shout", .35)), None),
            ("Gloomtide Warden", "safe", "41 %", ("COACH_SHORT_WEAKEN", ("weaken", "Demoralizing Shout", 0)), None),
            ("Ridgeback Prowler", "safe", "22 %", None, None))
    right = (("Ashfang Raider", "safe", "29 %", ("COACH_SHORT_INTERRUPT", ("interrupt", "Kick", 0)), (ember, .55, "ready")),
             ("Dustplain Strider", "warning", "84 %", ("COACH_SHORT_CONTROL", ("control", "Gouge", 0)), None),
             ("Gloomtide Warden", "safe", "38 %", None, None),
             ("Ridgeback Prowler", "safe", "19 %", None, None))
    out = []
    for x, rows in ((250, left), (790, right)):
        for i, (name, state, number, advice, cast) in enumerate(rows):
            out.append(plate(x, ys[i], z, name, "22", "hostile", icon="star" if i == 2 else None, cast=cast,
                             health=.85 - .12 * i, threat=dict(state=state, number=number, advice=advice)))
    return "".join(out)


# ---- the call icons (M18.3, SPEC-10 §16.9): the glossary beside the raid markers and the classification icons ---------
# The call icons and the classification icons are the cells of the addon's own sheets (the very pixels it ships). The
# eight raid target markers are the game's art: here they are only plain shapes drawn for the comparison, in the colours
# a player knows them by, never a copy of the game's texture.

_RAID_STAND_INS = [
    ("#F4D63C", '<polygon points="12,2 14.9,8.6 22,9.3 16.6,14 18.2,21 12,17.3 5.8,21 7.4,14 2,9.3 9.1,8.6"/>'),
    ("#F08A24", '<circle cx="12" cy="12" r="9"/>'),
    ("#B455E0", '<polygon points="12,2 21,12 12,22 3,12"/>'),
    ("#43C645", '<polygon points="12,3 22,20 2,20"/>'),
    ("#C8D6E8", '<path d="M15 2.5a9.8 9.8 0 1 0 6.5 15.7A8.2 8.2 0 0 1 15 2.5z"/>'),
    ("#2F9BF0", '<rect x="4" y="4" width="16" height="16" rx="1.5"/>'),
    ("#E5392F", '<path d="M3 6.5 6.5 3 12 8.5 17.5 3 21 6.5 15.5 12l5.5 5.5-3.5 3.5-5.5-5.5L6.5 21 3 17.5 8.5 12z"/>'),
    ("#F1F1F1", '<path d="M12 2.5a8.5 8.5 0 0 0-8.5 8.5c0 3 1.4 5 3.2 6.1V21h10.6v-3.9c1.8-1.1 3.2-3.1 3.2-6.1A8.5 8.5 0 '
                '0 0 12 2.5zM8.6 9.2a2.2 2.2 0 1 1 0 4.4 2.2 2.2 0 0 1 0-4.4zm6.8 0a2.2 2.2 0 1 1 0 4.4 2.2 2.2 0 0 1 '
                '0-4.4z" fill-rule="evenodd"/>'),
]
_CLASSIFICATIONS = ["star", "eye", "crown", "skull", "dragon"]


def _masked(uri, size, colour, extra=""):
    return (f'<i style="display:block;flex:none;width:{size}px;height:{size}px;background:{colour};{extra}'
            f'-webkit-mask:url({uri}) 0 0/100% 100% no-repeat;mask:url({uri}) 0 0/100% 100% no-repeat"></i>')


def _call_icon(index, size, colour, halo=False):
    uri = lib.sheet_cell("call_icons.tga", 32, index)
    if not halo:
        return _masked(uri, size, colour)
    copies = "".join(f'<span style="position:absolute;left:{dx}px;top:{dy}px">{_masked(uri, size, "var(--bg)")}</span>'
                     for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)))
    return (f'<span style="position:relative;display:block;width:{size}px;height:{size}px">{copies}'
            f'<span style="position:relative;display:block">{_masked(uri, size, colour)}</span></span>')


def call_icons(theme):
    it = _plates_italian()
    colours = lib.call_colours("standard")
    ids = lib.sheet_names("callIcons")
    labels = (("The glossary of the call icons", "At the plate's size, 14 points", "In the Dungeon Focus, 16 pixels",
               "The other palettes", "Raid target markers of the game (plain stand-ins, not its art)",
               "Classification icons of the plates") if not it else
              ("Il glossario delle icone di chiamata", "Alla grandezza della targa, 14 punti",
               "Nel Dungeon Focus, 16 pixel", "Le altre tavolozze",
               "Marker del raid del gioco (forme semplici di confronto, non la sua arte)",
               "Icone di classificazione delle targhe"))

    def label(i, top, ink="var(--text-2)"):
        return (f'<div style="position:absolute;left:36px;top:{top}px;font:600 13px/1 Outfit,sans-serif;'
                f'color:{ink}">{esc(labels[i])}</div>')

    def band(top, height, background="var(--bg)"):
        return (f'<div style="position:absolute;left:24px;top:{top}px;width:1152px;height:{height}px;border-radius:12px;'
                f'background:{background};border:1px solid var(--border-subtle)"></div>')

    def at(x, top, body, width=90):
        return (f'<div style="position:absolute;left:{x}px;top:{top}px;width:{width}px;display:flex;'
                f'justify-content:center;align-items:center;gap:8px">{body}</div>')

    out = [band(18, 176, "var(--surface-1)"), label(0, 32)]
    for i, name in enumerate(ids):
        x = 36 + i * 94
        out.append(at(x, 64, _call_icon(i, 64, colours[name])))
        out.append(at(x, 140, f'<b style="font:600 14px/1 Outfit,sans-serif">{esc(T("CALL_ICON_" + name.upper()))}</b>'))
        out.append(at(x, 164, f'<span style="font:400 11px/1 JetBrains Mono,monospace;color:var(--text-3)">{i + 1}</span>'))
    dark = "#C3C9D1"   # a label on the dark back of a plate, in every theme
    out += [band(206, 92, PLATE["back"]), label(1, 218, dark)]
    out += [band(310, 78, "var(--bg)"), label(2, 322)]
    for i, name in enumerate(ids):
        x = 36 + i * 94
        # the plate: the icon on its own, then with its halo in its own row (dashed, SPEC-10 §16.8) above the health bar
        out.append(at(x, 246, _call_icon(i, 14, colours[name]) + '<span style="outline:1px dashed #C3C9D1;'
                      'outline-offset:2px">' + _call_icon(i, 14, colours[name], halo=True) + "</span>"))
        out.append(at(x, 270, f'<span style="display:block;width:60px;height:8px;border-radius:2px;'
                              f'background:{PLATE["hostile"]}"></span>'))
        # the row of the Dungeon Focus: the icon before the mob's name
        out.append(at(x, 354, _call_icon(i, 16, colours[name]) + f'<span style="font:500 11px/1 Outfit,sans-serif">'
                      f'{esc(T("CALL_ICON_" + name.upper()))}</span>'))
    out += [band(400, 96), label(3, 412)]
    for row, palette_name in enumerate(("redgreen", "blueyellow")):
        other = lib.call_colours(palette_name)
        out.append(f'<div style="position:absolute;left:36px;top:{440 + row * 28}px;font:400 11px/16px JetBrains Mono,'
                   f'monospace;color:var(--text-3)">{palette_name}</div>')
        for i, name in enumerate(ids):
            out.append(at(130 + i * 86, 440 + row * 28, _call_icon(i, 16, other[name]), 40))
    out += [band(508, 100, PLATE["back"]), label(4, 520, dark)]   # the markers float over the game world
    for i, (colour, shape) in enumerate(_RAID_STAND_INS):
        svg = lambda size: (f'<svg width="{size}" height="{size}" viewBox="0 0 24 24" fill="{colour}" '
                            f'style="display:block">{shape}</svg>')
        out.append(at(36 + i * 140, 550, svg(40) + svg(16) + svg(14), 120))
    out += [band(620, 90), label(5, 632)]
    sheet = lib.sheet_names("icons")
    for i, name in enumerate(_CLASSIFICATIONS):
        uri = lib.sheet_cell("icons.tga", 16, sheet.index(name))
        out.append(at(36 + i * 140, 658, _masked(uri, 32, PLATE["hostile"]) + _masked(uri, 16, PLATE["hostile"])
                      + _masked(uri, 12, PLATE["hostile"]), 120))
    return "".join(out)


def call_view(theme):
    """M18.5, a damage dealer's pull with three loose mobs: left, the Monitor tab with the Dungeon Focus open, each loose
    mob with its icon before its name and the monitored one in the header; right, their plates: the same icons, above the
    advice or in its place, none on the mob the tank holds, and one plate with *Words only*."""
    ids = lib.sheet_names("callIcons")
    wave, leaf, tower = ids.index("wave"), ids.index("leaf"), ids.index("tower")
    names = ("Ashfang Raider", "Dustplain Strider", "Ridgeback Prowler", "Gloomtide Warden")
    rows = [focus_row(names[0], "danger", T("UNIT_YOU"), False, BRAM, 74, 26, call=wave, me=True),
            focus_row(names[1], "danger", KOR, False, BRAM, 81, 19, call=leaf),
            focus_row(names[2], "danger", SELA, False, BRAM, 66, 34, call=tower),
            focus_row(names[3], "safe", BRAM, True, KOR, 58, 42)]
    head = mon_head(names[0], None, "danger", T("MON_TANK", T("UNIT_YOU")), call=wave)
    body = head + pull_bar(4, "danger", T("FOCUS_BADGE_AGGRO", KOR), open_=True) + "".join(rows)
    window = mon_window(theme, "live", body, T("FOCUS_FOOTER", T("FOCUS_REACH_ALL"), 4, 8, 0.4))
    z, x = 1.7, 880
    plates = "".join([
        plate(x, 130, z, names[0], "22", "hostile", health=.7, target=True, call=wave,
              threat=dict(state="danger", number="100 %", mark=True, advice="COACH_SHORT_DANGER")),
        plate(x, 265, z, names[1], "22", "hostile", health=.55, call=leaf,
              threat=dict(state="safe", number="18 %")),
        plate(x, 400, z, names[2], "21", "hostile", health=.9, call=tower, words=True,
              threat=dict(state="safe", number="12 %")),
        plate(x, 535, z, names[3], "23", "hostile", icon="star", health=.4,
              threat=dict(state="safe", number="31 %")),
    ])
    return window + plates


# ---- the overview: the hero of the README and of the CurseForge page ------------------------------------------------------

def hero_monitor(theme, x, y, scale):
    """The Monitor window of the overview: a damage dealer's pull, the Dungeon Focus bar, the Coach and four rows."""
    rows = [mon_row(theme, BRAM, "warrior", "tank", "danger", 100, holder=True),
            mon_row(theme, KOR, "rogue", "dps", "danger", 97, trend="up"),
            mon_row(theme, T("UNIT_YOU"), "mage", "dps", "warning", 84, me=True, eta=2),
            mon_row(theme, SELA, "priest", "healer", "safe", 12, trend="flat")]
    body = (mon_head("Gorrak", T("MON_CLASS_BOSS"), "warning", T("MON_TANK", BRAM), "+16")
            + pull_bar(4, "danger", T("FOCUS_BADGE_AGGRO", KOR))
            + strip(T("COACH_RISING"), pill="CONF_PILL_MEDIUM", predicted=True) + mon_list(rows))
    height = mon_height(body)
    html = lib.window(theme, "monitor", f'<div class="mon">{body}{mon_foot(quality(100), False)}</div>', x, y, scale,
                      "live", lib.title_hidden(T(lib.MODULE["live"][0])))
    return html.replace("transform-origin:0 0", f"transform-origin:0 0;height:{height}px", 1)


def hero_plates(x, ys, z):
    """Three plates of the same pull: a call icon on the mob a damage dealer took, a predicted rise, and a cast the mage
    can interrupt."""
    ids = lib.sheet_names("callIcons")
    return "".join([
        plate(x, ys[0], z, "Ashfang Raider", "22", "hostile", health=.62, call=ids.index("wave"),
              threat=dict(state="danger", number="95 %", arrow=True, advice="COACH_SHORT_DANGER")),
        plate(x, ys[1], z, "Dustplain Strider", "21", "hostile", health=.8, target=True,
              threat=dict(state="warning", number="84 %", predict=True, seconds=3, advice="COACH_SHORT_WARNING")),
        plate(x, ys[2], z, "Ridgeback Prowler", "22", "hostile", icon="star", health=.9,
              cast=("Frusta di brace" if _plates_italian() else "Ember Lash", .5, "ready"),
              threat=dict(state="safe", number="41 %",
                          advice=("COACH_SHORT_INTERRUPT", ("interrupt", "Counterspell", 0)))),
    ])


def hero_title(x, y, size=1.0, chips=True):
    """The addon's name and purpose (Locales/), with the parts of the addon as chips: the titles of its cards and pages."""
    parts = [T("SET_MONITOR"), T("SET_ALERTS"), T("SET_ADVICE"), T("SET_FOCUS"), T("PLATES_TITLE"), T("TAB_REPORTS"),
             T("TIMELINE_TITLE"), T("ANALYTICS_PAGE")]
    chip = ("display:inline-block;height:{h}px;padding:0 {p}px;border-radius:{h}px;border:1px solid var(--border);"
            "background:color-mix(in srgb, var(--surface-1) 80%, transparent);color:var(--text-2);"
            "font:500 {f}px/{h}px Outfit,sans-serif;white-space:nowrap")
    style = chip.format(h=round(26 * size), p=round(11 * size), f=round(13 * size))
    row_ = ("" if not chips else
            f'<div style="display:flex;flex-wrap:wrap;gap:{round(8 * size)}px;margin-top:{round(20 * size)}px">'
            + "".join(f'<span style="{style}">{esc(t)}</span>' for t in parts) + "</div>")
    return (f'<div style="position:absolute;left:{x}px;top:{y}px;width:{round(500 * size)}px">'
            f'<div style="display:flex;align-items:center;gap:{round(18 * size)}px">'
            f'<img src="{lib.ASSETS}/logo-source.webp" alt="" style="width:{round(72 * size)}px;height:{round(72 * size)}px;'
            f'flex:none;border-radius:50%;box-shadow:0 0 36px color-mix(in srgb, var(--neon) 45%, transparent)">'
            f'<div style="font:700 {round(30 * size)}px/1.15 Orbitron,sans-serif;color:var(--text-1);'
            f'text-shadow:0 0 18px color-mix(in srgb, var(--neon) 55%, transparent)">{esc(T("ADDON_TITLE"))}</div></div>'
            f'<div style="margin-top:{round(18 * size)}px;font:500 {round(19 * size)}px/1.4 Outfit,sans-serif;'
            f'color:var(--text-1)">{esc(T("ABOUT_PURPOSE"))}</div>'
            f'<div style="margin-top:{round(6 * size)}px;font:400 {round(15 * size)}px/1.4 Outfit,sans-serif;'
            f'color:var(--text-2)">{esc(T("ABOUT_PURPOSE2"))}</div>{row_}</div>')


def overview(theme):
    """The hero: the name and purpose of the addon, the Monitor window of a pull and, beside it, three of its plates."""
    return (hero_title(64, 44) + hero_monitor(theme, 64, 322, 1.3)
            + hero_plates(800, (140, 320, 500), 1.9))


def plates_level(theme):
    """The level number coloured by difficulty, as WoW has it (SPEC-11 §6.3, SPEC-10 §7.1; fix `level-colours`): a player of
    level 60 and plates of -20, -5, 0, +3, +5, +7 levels and ??, each with the difference beside it."""
    import mockup_vigil as vigil
    z = 2.0
    ladder = [("Dustplain Strider", 40, "diff-grey"), ("Ridgeback Prowler", 55, "diff-green"), ("Ashfang Raider", 60, "diff-yellow"),
              ("Gloomtide Warden", 63, "diff-orange"), ("Silvermane", 65, "diff-red"), ("Vexhollow the Old", 67, "diff-purple"),
              ("Gorrak", "??", "diff-purple")]
    out = []
    for i, (name, level, token) in enumerate(ladder):
        x, y = (150 if i < 4 else 650), 110 + (i % 4) * 150
        gap = "??" if level == "??" else f"{level - 60:+d}" if level != 60 else "0"
        out.append(plate(x, y, z, name, str(level), "hostile", health=.7 - .05 * i, level_ink=vigil.colour(token, theme)))
        out.append(f'<div style="position:absolute;left:{x + 250}px;top:{y - 12}px;color:var(--text-2);'
                   f'font:500 22px/1 Outfit,sans-serif">{esc(gap)}</div>')
    return "".join(out)


def plates_scale(theme):
    """The same plate at 50, 100 and 200 % (SPEC-10 §10, `plates.scale`): everything on it grows together, and the lines of one
    point stay a pixel wide at 50 %. Drawn at two image pixels a point at 100 %."""
    base = 1.6
    rows = ((0.5, 150), (1.0, 300), (2.0, 520))
    out = []
    for scale, y in rows:
        z = base * scale
        out.append(f'<div style="position:absolute;left:36px;top:{y - 10}px;color:var(--text-1);'
                   f'font:600 22px/1 Outfit,sans-serif">{esc(T("SET_PERCENT", round(scale * 100)))}</div>')
        out.append(plate(430, y, z, "Gorrak", "??", "hostile", icon="skull", target=True, health=.62, hair=True,
                         cast=(("Frusta di brace" if _plates_italian() else "Ember Lash"), .45, "ready"),
                         threat={"state": "warning", "advice": True}))
    return "".join(out)


PLATE_KINDS = [
    ("plates-level", plates_level, THEMES,
     "Plateswarden: the level number in the colour of its difficulty, as in WoW, for a player of level 60: grey and green below, "
     "yellow like you, orange +3 and +4, red +5 and +6, purple from +7 and for ??; the difference is written beside each plate",
     "Plateswarden: il numero del livello nel colore della sua difficoltà, come in WoW, per un giocatore di livello 60: grigio e "
     "verde sotto, giallo come te, arancio +3 e +4, rosso +5 e +6, viola da +7 e per ??; la differenza è scritta accanto a ogni targa"),
    ("plates-scale", plates_scale, THEMES,
     "Plateswarden: the same plate at 50, 100 and 200 % (the scale slider of the card): the bar, the badge and the disc, the texts, "
     "the cast bar and the advice grow together, and the thin lines stay one pixel wide at 50 %; the game's own plate and its "
     "click area do not change",
     "Plateswarden: la stessa targa al 50, 100 e 200 % (la barra della scala nella card): la barra, il badge e il dischetto, i "
     "testi, la barra di cast e il consiglio crescono insieme, e le linee sottili restano di un pixel al 50 %; la targa del "
     "gioco e la sua area del clic non cambiano"),
    ("call-view", call_view, THEMES,
     "The call icons on screen: three loose mobs: left, the Dungeon Focus and the monitor's header; "
     "right, the plates with the same icons, above the advice or in its place, one with Words only; the mob the tank holds "
     "has none",
     "Le icone di chiamata sullo schermo: tre mob sciolti: a sinistra il Dungeon Focus e "
     "l'intestazione del monitor; a destra le targhe con le stesse icone, sopra il consiglio o al suo posto, una con "
     "Solo parole; il mob che il tank tiene non ne ha"),
    ("call-icons", call_icons, THEMES,
     "The call icons: the twelve icons and their names; at the plate's size and in "
     "the Dungeon Focus; the colour-blind palettes; beside them, for comparison, the eight raid target markers of the "
     "game and the classification icons of the plates",
     "Le icone di chiamata: le dodici icone e i loro nomi; alla "
     "grandezza della targa e nel Dungeon Focus; le tavolozze per il daltonismo; accanto, per confronto, gli otto marker "
     "del raid del gioco e le icone di classificazione delle targhe"),
    ("plates-tactics", plates_tactics, THEMES,
     "Plateswarden: tactical advice on each plate with the ability that goes with it (icons drawn as plain stand-ins): "
     "left a warrior's pull (Interrupt, Control it, Weaken it), right a rogue's, who knows nothing that weakens (v0.17.0)",
     "Plateswarden: consigli tattici su ogni targa con l'abilità adatta (icone disegnate come semplici segnaposto): a "
     "sinistra il pull di un guerriero (Interrompi, Controllalo, Indeboliscilo), a destra quello di un ladro, che non "
     "conosce nulla che indebolisca (v0.17.0)"),
    ("plates-advice", plates_advice, THEMES,
     "Plateswarden: one short advice per plate, above each name in Warning or Danger, at the same time: "
     "left a damage dealer's pull, right a tank's; a safe mob has none",
     "Plateswarden: un consiglio breve per targa, sopra ogni nome in Attenzione o Pericolo, "
     "nello stesso momento: a sinistra il pull di un DPS, a destra quello di un tank; un mob sicuro non ne ha"),
    ("plates-threat-options", plates_threat_options, THEMES,
     "Plateswarden: left, health coloured by threat risk; right, the compact badge",
     "Plateswarden: a sinistra la vita nel colore del rischio; a destra il badge compatto"),
    ("plates-threat", plates_threat, THEMES,
     "Plateswarden: your threat on each plate: the threat list's badge; the holder mark, the percentage "
     "or the tank's margin, an arrow or the predicted time; state only; unknown with its reason",
     "Plateswarden: la tua threat su ogni targa: il badge della lista della threat; il segno di "
     "chi tiene il mob, la percentuale o il margine del tank, una freccia o il tempo previsto; solo stato; sconosciuto "
     "con il suo motivo"),
    ("plates-kinds", plates_kinds, THEMES,
     "Plateswarden: hostile red, neutral yellow, tapped grey; the classification icon on its disc "
     "(star elite, eye rare, crown rare elite, skull boss, dragon raid boss); the target's line; a marker; cast bars: one "
     "you can interrupt, one that cannot be interrupted, one while your interrupt is on cooldown",
     "Plateswarden: ostile rossa, neutrale gialla, già di altri grigia; l'icona di classificazione "
     "sul dischetto (stella élite, occhio raro, corona raro élite, teschio boss, drago boss di raid); la linea del "
     "bersaglio; un marker; barre di cast: una che puoi interrompere, una non interrompibile, una con l'interruzione in recupero"),
    ("plates-cast", plates_cast, THEMES,
     "Plateswarden: can you interrupt it? Blue with an open hand: yes; yellow with a stopwatch: yes, but every interrupt, "
     "silence or stun you know is on cooldown; grey with a lock: no; violet with a question mark: the game does not say",
     "Plateswarden: puoi interromperlo? Azzurra con la mano aperta: sì; gialla con il cronometro: sì, ma ogni interruzione, "
     "silenzio o stordimento che conosci è in recupero; grigia con il lucchetto: no; viola con il punto di domanda: il gioco non "
     "lo dice"),
    ("plates-unknown", plates_unknown, THEMES,
     "Plateswarden: the places M15 fills, dashed (state badge, percentage and change, advice); the unknown "
     "forms: reaction not known, health with no answer, no icon and no level when secret, a name with no answer",
     "Plateswarden: i posti che riempie M15, tratteggiati (badge di stato, percentuale e variazione, "
     "consiglio); le forme non note: reazione non nota, vita senza risposta, nessuna icona né livello se segreti, un "
     "nome senza risposta"),
]


KINDS = [
    ("overview", overview,
     "Azeroth Threatwarden at a glance: the Monitor window of a pull with the Dungeon Focus and the Coach, and three of "
     "its Plateswarden plates (a call icon, a predicted rise, a cast to interrupt)",
     "Azeroth Threatwarden in breve: la finestra del Monitor di un pull con il Dungeon Focus e il Coach, e tre delle sue "
     "targhe Plateswarden (un'icona di chiamata, un aumento previsto, un cast da interrompere)"),
    ("settings", settings, "The Settings window on a common screen: the cards in two columns",
     "La finestra Impostazioni su uno schermo comune: le card in due colonne"),
    ("window-settings-gear", window_settings_gear,
     "The gear in the title bar and the Settings window it opens beside the Monitor window",
     "L'ingranaggio nella barra del titolo e la finestra Impostazioni che apre accanto al Monitor"),
    ("about", about, "Info and credits, with the What's new button under the version: the top of the page and the page scrolled down",
     "Info e crediti, con il pulsante Novità sotto la versione: la parte alta della pagina e la pagina scorsa in basso"),
    ("about-news", about_news, "Info with the What's new button under the version (M25.6, in the page since v0.24.0): at the left the button, at the right the sentence when the folder is unticked in the AddOns list",
     "Info con il pulsante Novità sotto la versione (M25.6, nella pagina dalla v0.24.0): a sinistra il pulsante, a destra la frase quando la cartella ha la spunta tolta nella lista AddOns"),
]

# (name, caption, function building the stage, language, theme)
import mockup_vigil  # noqa: E402 - Vigilwarden's planned parts (M21.1); it draws plates of this file
import mockup_notices  # noqa: E402 - the crowd control announcement and the pool alert (M24)
import mockup_features  # noqa: E402 - the Features page of Settings (M23)
import mockup_news  # noqa: E402 - the What's new popup (M25, proposed)
SCENES = []
for _lang in ("enUS", "itIT"):
    for _kind, _fn, _en, _it in KINDS:
        for _theme in THEMES:
            _name = f"{_kind}-{_theme}" + ("-it" if _lang == "itIT" else "")
            _caption = f"{_en if _lang == 'enUS' else _it} ({THEME_NAMES[_theme]})"
            SCENES.append((_name, _caption, (lambda f=_fn, t=_theme: f(t)), _lang, _theme))
    for _kind, _fn, _themes, _en, _it in MONITOR_KINDS + FOCUS_KINDS + COACH_KINDS + REPORT_KINDS + REPLAY_KINDS + ANALYTICS_KINDS + PLATE_KINDS + mockup_vigil.VIGIL_KINDS + mockup_notices.NOTICE_KINDS + mockup_features.FEATURE_KINDS + mockup_news.NEWS_KINDS:
        for _theme in _themes:
            _name = f"{_kind}-{_theme}" + ("-it" if _lang == "itIT" else "")
            _caption = f"{_en if _lang == 'enUS' else _it} ({THEME_NAMES[_theme]})"
            SCENES.append((_name, _caption, (lambda f=_fn, t=_theme: f(t)), _lang, _theme))
SCENES += mockup_news.entries()

# the contact sheet of each shipped language (M19.9, tools/mockup_languages.py): last, it builds on the scenes above
import mockup_languages  # noqa: E402
SCENES += mockup_languages.entries()
