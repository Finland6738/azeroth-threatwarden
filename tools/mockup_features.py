"""The scenes of the *Features* page of the Settings window (M23, docs/specs/SPEC-03-threat-monitor-ui.md section 8), which
tools/mockup_scenes.py adds: one on/off switch for each function, in seven cards. Drawn first before the page was built
(M23.1, with its own copy of the texts), since M23.3 from the keys of Locales/ like the other scenes. Colours from
UI/Theme.lua.
"""
import mockup_lib as lib
from mockup_lib import T, button, card, esc, note, row, seg, switch

# (id, label key, optional), one card for each group, in the order of the page; the line under a row is FEATURE_<ID>_NOTE
GROUPS = [
    ("FEATURES_MONITOR", [
        ("monitor", "FEATURE_MONITOR", False),
        ("minimal", "SET_VIEW_MINIMAL", False),
        ("heatRows", "HEATMAP_ROWS", False),
        ("heatRaid", "HEATMAP_RAID", True),
        ("alerts", "SET_ALERTS_ENABLED", False),
    ]),
    ("FEATURES_COACH", [
        ("coach", "SET_COACH", False),
        ("signals", "FEATURE_SIGNALS", False),
        ("coachPet", "FEATURE_COACHPET", False),
        ("coachFlee", "FEATURE_COACHFLEE", False),
        ("advice", "SET_ADVICE_ENABLED", False),
        ("tactics", "SET_TACTICS_ENABLED", False),
    ]),
    ("SET_ANNOUNCE", [
        ("announce", "SET_ANNOUNCE_ENABLED", True),
    ]),
    ("FEATURES_RECORDING", [
        ("recording", "SET_RECORDING_ENABLED", False),
        ("reports", "FEATURE_REPORTS", False),
        ("aggroLost", "FEATURE_AGGROLOST", False),
        ("timeline", "FEATURE_TIMELINE", False),
        ("replay", "FEATURE_REPLAY", False),
        ("analytics", "FEATURE_ANALYTICS", False),
        ("export", "FEATURE_EXPORT", False),
    ]),
    ("FEATURES_MOBS", [
        ("mobs", "SET_FOCUS_ENABLED", False),
        ("mobWindow", "SET_MOBWINDOW", True),
        ("timeToPull", "FEATURE_TIMETOPULL", False),
        ("preAggro", "SET_FOCUS_PREAGGRO", True),
    ]),
    ("FEATURES_PLATES", [
        ("plates", "PLATES_ENABLED", False),
        ("plateThreat", "FEATURE_PLATETHREAT", False),
        ("plateAdvice", "PLATES_ADVICE", False),
        ("callIcons", "PLATES_CALL_ICONS", False),
        ("callIconsWindow", "PLATES_CALL_ICONS_WINDOW", False),
        ("vigilMark", "PLATES_VIGIL_MARK", True),
    ]),
    ("FEATURES_VIGIL", [
        ("vigil", "VIGIL_ENABLED", False),
        ("explain", "VIGIL_EXPLAIN", False),
        ("cursor", "VIGIL_CURSOR", True),
        ("flash", "VIGIL_FLASH", True),
        ("near", "VIGIL_NEAR", True),
        ("rest", "VIGIL_REST", False),
        ("click", "VIGIL_CLICK", False),
        ("direction", "VIGIL_DIRECTION", True),
        ("group", "VIGIL_GROUP", True),
        ("pool", "VIGIL_POOL", True),
    ]),
]
ADDON = ("FEATURES_ADDON", [("news", "FEATURE_NEWS", False)])   # the fortieth row, a card of its own at the end (M25.6)
NOT_AVAILABLE = {"coachFlee", "timeToPull", "preAggro"}     # their developer switches stay off in v0.23.0
NEEDS = {"rest": "near", "click": "near", "direction": "near", "vigilMark": "near"}     # `near` is off in a new installation
LEFT_GROUPS = 4                                             # where the page starts its second column


def italian():
    return lib.T("PAGE_SETTINGS") == "Impostazioni"


def X(key, *args):
    """A text of Locales/ (the page's own keys included), in the language of the scene."""
    return T(key, *args)


def label(feature):
    return X(next(f[1] for _, features in GROUPS for f in features if f[0] == feature))


def reason(feature, off, unloaded):
    """Why the switch of `feature` cannot be used, or None: the order of SPEC-03 section 8.6."""
    if feature in NOT_AVAILABLE:
        return X("WHY_OFF_VERSION")
    if feature == "news":
        return None
    group = next(title for title, features in GROUPS if any(f[0] == feature for f in features))
    for title, name in (("FEATURES_PLATES", "PLATES_TITLE"), ("FEATURES_VIGIL", "VIGIL_TITLE")):
        if group == title and title in unloaded:
            return X("WHY_OFF_MODULE", T(name))
    first = {"FEATURES_PLATES": "plates", "FEATURES_VIGIL": "vigil", "FEATURES_COACH": "coach"}.get(group)
    if first in off and feature != first:
        return X("WHY_OFF_FIRST", label(first))
    if feature == "plateAdvice" and "coach" in off:
        return X("WHY_OFF_FIRST", label("coach"))
    if feature in NEEDS:
        return X("WHY_OFF_FIRST", label(NEEDS[feature]))
    return None


def feature_row(f, off=(), unloaded=(), focus=None):
    feature, key, optional = f
    why = reason(feature, off, unloaded)
    # a choice waits under the function it needs; what is not in this version shows as off
    on = not optional and feature not in off and feature not in NOT_AVAILABLE
    control = switch(on)
    if focus == feature:     # the ring of the control the keyboard is on (M23.3b)
        control = (f'<span style="display:inline-flex;border-radius:16px;box-shadow:0 0 0 2px var(--bg),0 0 0 4px '
                   f'var(--text-1)">{control}</span>')
    text = X("FEATURE_%s_NOTE" % feature.upper())
    line = why or (X("FEATURE_OPTIONAL", text) if optional else text)
    return (f'<div style="{"opacity:.45" if why else ""}">{row(X(key), control)}</div>'
            + note(line, "color:var(--text-2)" if why else ""))


def group_card(index, off=(), unloaded=(), focus=None):
    title, features = GROUPS[index]
    inner = "".join(feature_row(f, off, unloaded, focus) for f in features)
    if title in unloaded:
        key = "CMD_PW_MISSING" if title == "FEATURES_PLATES" else "CMD_VW_MISSING"
        name = "Azeroth Threatwarden: " + T("PLATES_TITLE" if title == "FEATURES_PLATES" else "VIGIL_TITLE")
        inner = f'<div class="body">{esc(T(key, name))}</div>' + inner
    return card(X(title), inner)


def addon_card():
    """The last card, only with the developer's switch `news` on (M25.6, SPEC-13 section 4.3)."""
    title, features = ADDON
    return card(X(title), "".join(feature_row(f) for f in features))


def intro_card(profile="ROLE_TANK"):
    return card(X("PAGE_FEATURES"),
                f'<div class="body">{esc(X("FEATURES_INTRO"))}</div>'
                + note(X("FEATURES_PROFILE", T(profile)), "margin-top:4px")
                + button(X("FEATURES_ALL"), "") + note(X("FEATURES_ALL_NOTE"), "margin-top:4px"))


def pager():
    return f'<div class="pager">{seg([T("PAGE_SETTINGS"), X("PAGE_FEATURES"), T("PAGE_ABOUT")], 1)}</div>'


def narrow(theme, cards, x, scroll=0):
    """The page in one column, in the 560 x 520 window of the other Settings previews."""
    import mockup_scenes as scenes
    body = (f'<div class="page">{pager()}<div class="scroll"><div class="column" style="margin-top:-{scroll}px">'
            f'{"".join(cards)}</div></div></div>')
    return lib.settings_window(theme, body, x, scenes.TOP)


def tag(text, x):
    return (f'<div style="position:absolute;left:{x}px;top:62px;width:560px;font:600 18px/1 \'Outfit\',sans-serif;'
            f'color:var(--text-1)">{esc(text)}</div>')


def before_after(theme):
    import mockup_scenes as scenes
    old, new = (("Prima (v0.22.0): Impostazioni e Info", "Dopo (v0.23.0): la pagina Funzioni") if italian()
                else ("Before (v0.22.0): Settings and Info", "After (v0.23.0): the Features page"))
    return (tag(old, scenes.LEFT) + tag(new, scenes.RIGHT)
            + scenes.page(theme, 0, [scenes.appearance_card(theme, 0)], scenes.LEFT)
            + narrow(theme, [intro_card(), group_card(0), group_card(1)], scenes.RIGHT))


def whole(theme, scroll, focus=None):
    """The page in two columns, in the widest Settings window (1092 points), scrolled to `scroll` (None: to its end)."""
    place = "position:absolute;left:0;right:0;bottom:8px" if scroll is None else f"margin-top:-{scroll}px"
    cards = [group_card(i, focus=focus) for i in range(len(GROUPS))]
    body = (f'<div class="page">{pager()}<div class="scroll"><div class="column" style="{place}">{intro_card()}'
            f'<div class="cols"><div class="column">{"".join(cards[:LEFT_GROUPS])}</div>'
            f'<div class="column">{"".join(cards[LEFT_GROUPS:])}</div></div></div></div></div>')
    return lib.settings_window(theme, body, 54, 12, 1092, 696)


def whole_addon(theme):
    """The end of the page with the fortieth row: the card *The addon* closes the right column (M25.6)."""
    cards = [group_card(i) for i in range(len(GROUPS))] + [addon_card()]
    body = (f'<div class="page">{pager()}<div class="scroll"><div class="column" style="position:absolute;left:0;right:0;'
            f'bottom:8px">{intro_card()}<div class="cols"><div class="column">{"".join(cards[:LEFT_GROUPS])}</div>'
            f'<div class="column">{"".join(cards[LEFT_GROUPS:])}</div></div></div></div></div>')
    return lib.settings_window(theme, body, 54, 12, 1092, 696)


def unavailable(theme):
    import mockup_scenes as scenes
    return (narrow(theme, [group_card(1, off={"coach"}), group_card(4)], scenes.LEFT)
            + narrow(theme, [group_card(5, unloaded={"FEATURES_PLATES"}), group_card(6)], scenes.RIGHT))


THEMES = ["nebula", "aurora", "warden"]
FEATURE_KINDS = [
    ("settings-features", before_after, THEMES,
     "The Features page of Settings (M23.3): left, Settings as it is in v0.22.0; right, the new page with one "
     "switch for each function",
     "La pagina Funzioni delle Impostazioni (M23.3): a sinistra le Impostazioni come sono nella v0.22.0; a "
     "destra la pagina nuova, con un interruttore per ogni funzione"),
    ("settings-features-top", lambda theme: whole(theme, 0), THEMES,
     "The whole Features page (M23.3), in two columns, 1 of 3: a new installation, where the optional ones are off",
     "Tutta la pagina Funzioni (M23.3), in due colonne, 1 di 3: un'installazione nuova, con le facoltative spente"),
    ("settings-features-middle", lambda theme: whole(theme, 500, "tactics"), THEMES,
     "The whole Features page (M23.3), 2 of 3: the ring on Tactical advice is where the keyboard is",
     "Tutta la pagina Funzioni (M23.3), 2 di 3: l'anello su Consigli tattici è dove si trova la tastiera"),
    ("settings-features-end", lambda theme: whole(theme, None), THEMES,
     "The whole Features page (M23.3), 3 of 3",
     "Tutta la pagina Funzioni (M23.3), 3 di 3"),
    ("settings-features-addon", whole_addon, THEMES,
     "The end of the Features page with the fortieth row (M25.6): the card The addon, with What's new after an update "
     "(only with the developer's switch `news` on, so not in a release yet)",
     "La fine della pagina Funzioni con la quarantesima riga (M25.6): la card L'addon, con Novità dopo un aggiornamento "
     "(solo con l'interruttore dello sviluppatore `news` acceso, quindi non ancora in una versione)"),
    ("settings-features-off", unavailable, THEMES,
     "The Features page (M23.3), switches that cannot be used say why: left, the Coach turned off and what is not "
     "in this version; right, Plateswarden not loaded",
     "La pagina Funzioni (M23.3): un interruttore che non si può usare dice perché. A sinistra il Coach spento e "
     "ciò che non è in questa versione; a destra Plateswarden non caricato"),
]
