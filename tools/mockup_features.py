"""The scenes of the *Features* page of the Settings window (M23, docs/specs/SPEC-03-threat-monitor-ui.md section 8), which
tools/mockup_scenes.py adds: one on/off switch for each function, in seven cards. Drawn before it is built (M23.1): the
labels that exist are those of Locales/, the new ones are in TEXT below until M23.3 writes their keys; then the scenes read
them from Locales/ like the others. Colours from UI/Theme.lua.
"""
import mockup_lib as lib
from mockup_lib import T, button, card, esc, note, row, seg, switch

# The texts M23.3 adds to Locales/ (English, Italian). {0}: what the game would put there.
TEXT = {
    "PAGE_FEATURES": ("Features", "Funzioni"),
    "FEATURES_INTRO": ("Turn off what you do not want: it stops reading, showing and writing. Nothing you saved is deleted.",
                       "Spegni quello che non vuoi: smette di leggere, mostrare e scrivere. Nulla di ciò che hai salvato si cancella."),
    "FEATURES_PROFILE": ("Kept in the active profile ({0}): alerts, Coach and advice, other mobs, heatmap. The others are the same for every role.",
                         "Nel profilo attivo ({0}): avvisi, Coach e consigli, altri mob, heatmap. Le altre valgono per ogni ruolo."),
    "FEATURES_ALL": ("Turn on all but the optional", "Accendi tutte tranne le facoltative"),
    "FEATURES_ALL_CONFIRM": ("Click again to turn them on", "Clicca ancora per accenderle"),
    "FEATURES_ALL_NOTE": ("The optional ones stay as you left them. The message other players read is only ever turned on by you.",
                          "Le facoltative restano come le hai lasciate. Il messaggio che leggono gli altri lo accendi solo tu."),
    "FEATURE_OPTIONAL": ("Optional · {0}", "Facoltativa · {0}"),
    "FEATURES_MONITOR": ("Monitor and alerts", "Monitor e avvisi"),
    "FEATURES_COACH": ("Coach and advice", "Coach e consigli"),
    "FEATURES_RECORDING": ("Recording and analysis", "Registrazione e analisi"),
    "FEATURES_MOBS": ("Other mobs", "Altri mob"),
    "FEATURES_PLATES": ("Nameplates (Plateswarden)", "Targhe (Plateswarden)"),
    "FEATURES_VIGIL": ("Comforts (Vigilwarden)", "Comodità (Vigilwarden)"),
    "WHY_OFF_VERSION": ("Not available in this version.", "Non disponibile in questa versione."),
    "WHY_OFF_MODULE": ("{0} is not loaded.", "{0} non è caricato."),
    "WHY_OFF_FIRST": ("Turn on first: {0}.", "Prima accendi: {0}."),
    "WHY_OFF_FEATURE": ("Off in the Features page: {0}.", "Spenta nella pagina Funzioni: {0}."),
    # the twelve functions that had no switch
    "FEATURE_MONITOR": ("Threat Monitor window", "Finestra del Monitor"),
    "FEATURE_SIGNALS": ("Role signals", "Segnali di ruolo"),
    "FEATURE_COACHPET": ("Pet signals", "Segnali del famiglio"),
    "FEATURE_COACHFLEE": ("Signal: may flee", "Segnale: potrebbe fuggire"),
    "FEATURE_REPORTS": ("Reports tab", "Scheda Report"),
    "FEATURE_AGGROLOST": ("Aggro lost cards", "Card Aggro perso"),
    "FEATURE_TIMELINE": ("Timeline", "Cronologia"),
    "FEATURE_REPLAY": ("Threat Replay", "Replay della threat"),
    "FEATURE_ANALYTICS": ("Analytics", "Analytics"),
    "FEATURE_EXPORT": ("Export", "Esportazione"),
    "FEATURE_TIMETOPULL": ("Time to pull", "Tempo al pull"),
    "FEATURE_PLATETHREAT": ("Your threat on the nameplates", "La tua threat sulle targhe"),
}

# (id, label key, optional, the line under it in English, in Italian), one card for each group, in the order of the page
GROUPS = [
    ("FEATURES_MONITOR", [
        ("monitor", "FEATURE_MONITOR", False, "The threat list. Without it the alert message and the Coach's strip have no place to show.",
         "L'elenco della threat. Senza, il messaggio degli avvisi e la striscia del Coach non hanno dove mostrarsi."),
        ("minimal", "SET_VIEW_MINIMAL", False, "Tabs, list header and footer step aside during a fight.",
         "Schede, intestazione dell'elenco e piede si fanno da parte durante uno scontro."),
        ("heatRows", "HEATMAP_ROWS", False, "A light tint of its state on each row.", "Una tinta leggera del suo stato su ogni riga."),
        ("heatRaid", "HEATMAP_RAID", True, "a mark over the game's own frames of who is at risk.",
         "un segno sopra i riquadri del gioco di chi è a rischio."),
        ("alerts", "SET_ALERTS_ENABLED", False, "A message, an effect or a sound when the threat gets dangerous.",
         "Un messaggio, un effetto o un suono quando la threat diventa pericolosa."),
    ]),
    ("FEATURES_COACH", [
        ("coach", "SET_COACH", False, "One short advice for your role, with its reason.",
         "Un consiglio breve per il tuo ruolo, con il suo motivo."),
        ("signals", "FEATURE_SIGNALS", False, "Another mob about to change hands, high threat on several, threat drops.",
         "Un altro mob che può cambiare di mano, threat alta su più mob, cali di threat."),
        ("coachPet", "FEATURE_COACHPET", False, "Your pet may have pulled, or a mob is on it.",
         "Il tuo famiglio potrebbe aver attaccato da solo, o un mob è su di lui."),
        ("coachFlee", "FEATURE_COACHFLEE", False, "A humanoid with little health may run for help.",
         "Un umanoide con poca vita potrebbe correre a chiamare aiuto."),
        ("advice", "SET_ADVICE_ENABLED", False, "The Coach names the ability of your class that helps.",
         "Il Coach nomina l'abilità della tua classe che aiuta."),
        ("tactics", "SET_TACTICS_ENABLED", False, "When to interrupt, control or weaken a mob.",
         "Quando interrompere, controllare o indebolire un mob."),
    ]),
    ("SET_ANNOUNCE", [
        ("announce", "SET_ANNOUNCE_ENABLED", True, "it writes in your group's chat, where other players read it.",
         "scrive nella chat del gruppo, dove la leggono gli altri."),
    ]),
    ("FEATURES_RECORDING", [
        ("recording", "SET_RECORDING_ENABLED", False, "Saves each fight on this computer, for the reports.",
         "Salva ogni scontro su questo computer, per i report."),
        ("reports", "FEATURE_REPORTS", False, "The saved fights one by one. Off, they stay saved.",
         "Gli scontri salvati, uno per uno. Se la spegni restano salvati."),
        ("aggroLost", "FEATURE_AGGROLOST", False, "In a report, how and why a mob changed hands.",
         "In un report, come e perché un mob è cambiato di mano."),
        ("timeline", "FEATURE_TIMELINE", False, "The chart of the threat in a fight.", "Il grafico della threat in uno scontro."),
        ("replay", "FEATURE_REPLAY", False, "A fight again, second by second.", "Uno scontro rivisto secondo per secondo."),
        ("analytics", "FEATURE_ANALYTICS", False, "The measures of a fight, and several fights compared.",
         "Le misure di uno scontro, e più scontri a confronto."),
        ("export", "FEATURE_EXPORT", False, "A fight as text or CSV, for you to copy.", "Uno scontro come testo o CSV, da copiare."),
    ]),
    ("FEATURES_MOBS", [
        ("mobs", "SET_FOCUS_ENABLED", False, "The other mobs of the pull, and which one the group is closest to losing.",
         "Gli altri mob del pull, e quale il gruppo rischia di più di perdere."),
        ("mobWindow", "SET_MOBWINDOW", True, "the other mobs in a window of their own, for this character.",
         "gli altri mob in una finestra tutta loro, per questo personaggio."),
        ("timeToPull", "FEATURE_TIMETOPULL", False, "In how long someone may take a mob, if the trend continues.",
         "Tra quanto qualcuno può prendere un mob, se la tendenza continua."),
        ("preAggro", "SET_FOCUS_PREAGGRO", True, "how many enemies stand near before a pull.",
         "quanti nemici ci sono vicino prima di un pull."),
    ]),
    ("FEATURES_PLATES", [
        ("plates", "PLATES_ENABLED", False, "The addon's nameplates in place of the game's.",
         "Le targhe dell'addon al posto di quelle del gioco."),
        ("plateThreat", "FEATURE_PLATETHREAT", False, "The state and the percentage beside each enemy.",
         "Lo stato e la percentuale accanto a ogni nemico."),
        ("plateAdvice", "PLATES_ADVICE", False, "The Coach's short advice on each plate in Warning or Danger.",
         "Il consiglio breve del Coach su ogni targa in Attenzione o Pericolo."),
        ("callIcons", "PLATES_CALL_ICONS", False, "On a mob taken from the tank: the same icon for everyone.",
         "Su un mob preso al tank: la stessa icona per tutti."),
        ("callIconsWindow", "PLATES_CALL_ICONS_WINDOW", False, "The same icons in the list of the other mobs.",
         "Le stesse icone nell'elenco degli altri mob."),
        ("vigilMark", "PLATES_VIGIL_MARK", True, "on the plate of the enemy that seems closest to attacking.",
         "sulla targa del nemico che sembra più vicino ad attaccare."),
    ]),
    ("FEATURES_VIGIL", [
        ("vigil", "VIGIL_ENABLED", False, "The module of all the comforts below.", "Il modulo di tutte le comodità qui sotto."),
        ("explain", "VIGIL_EXPLAIN", False, "The tooltip of a disabled setting says why it is.",
         "Il tooltip di un'impostazione disattivata dice perché lo è."),
        ("cursor", "VIGIL_CURSOR", True, "your percentage beside the pointer, in a fight.",
         "la tua percentuale accanto al puntatore, in uno scontro."),
        ("flash", "VIGIL_FLASH", True, "in the taskbar, never on the screen.", "nella barra delle applicazioni, mai sullo schermo."),
        ("near", "VIGIL_NEAR", True, "out of combat, who may notice you if you go closer (estimated).",
         "fuori dal combattimento, chi può notarti se ti avvicini (stimato)."),
        ("rest", "VIGIL_REST", False, "More careful while you are away or stand still.", "Più prudente mentre sei assente o fermo."),
        ("click", "VIGIL_CLICK", False, "In the list of the near enemies.", "Nell'elenco dei nemici vicini."),
        ("direction", "VIGIL_DIRECTION", True, "an arc on the screen; it is a guess.", "un arco sullo schermo; è un'ipotesi."),
        ("group", "VIGIL_GROUP", True, "on the game's own party and raid frames.", "sui riquadri del gruppo e del raid del gioco."),
        ("pool", "VIGIL_POOL", True, "when hits look like a pool on the ground; it is a guess.",
         "quando i colpi sembrano di una pozza a terra; è un'ipotesi."),
    ]),
]
NOT_AVAILABLE = {"coachFlee", "timeToPull", "preAggro"}     # their developer switches stay off in v0.23.0
NEEDS = {"rest": "near", "click": "near", "direction": "near", "vigilMark": "near"}     # `near` is off in a new installation
LEFT_GROUPS = 4                                             # where the page starts its second column


def italian():
    return lib.T("PAGE_SETTINGS") == "Impostazioni"


def X(key, *args):
    """A text of this file, or of Locales/ when the key is there."""
    if key not in TEXT:
        return T(key)
    text = TEXT[key][1 if italian() else 0]
    for i, arg in enumerate(args):
        text = text.replace("{%d}" % i, arg)
    return text


def label(feature):
    return X(next(f[1] for _, features in GROUPS for f in features if f[0] == feature))


def reason(feature, off, unloaded):
    """Why the switch of `feature` cannot be used, or None: the order of SPEC-03 section 8.6."""
    if feature in NOT_AVAILABLE:
        return X("WHY_OFF_VERSION")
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
    feature, key, optional, english, italian_text = f
    why = reason(feature, off, unloaded)
    # a choice waits under the function it needs; what is not in this version shows as off
    on = not optional and feature not in off and feature not in NOT_AVAILABLE
    control = switch(on)
    if focus == feature:     # the ring of the control the keyboard is on (M23.3b)
        control = (f'<span style="display:inline-flex;border-radius:16px;box-shadow:0 0 0 2px var(--bg),0 0 0 4px '
                   f'var(--text-1)">{control}</span>')
    line = why or (X("FEATURE_OPTIONAL", italian_text if italian() else english) if optional
                   else (italian_text if italian() else english))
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


def unavailable(theme):
    import mockup_scenes as scenes
    return (narrow(theme, [group_card(1, off={"coach"}), group_card(4)], scenes.LEFT)
            + narrow(theme, [group_card(5, unloaded={"FEATURES_PLATES"}), group_card(6)], scenes.RIGHT))


THEMES = ["nebula", "aurora", "warden"]
FEATURE_KINDS = [
    ("settings-features", before_after, THEMES,
     "The Features page of Settings (M23, to be built): left, Settings as it is in v0.22.0; right, the new page with one "
     "switch for each function",
     "La pagina Funzioni delle Impostazioni (M23, da costruire): a sinistra le Impostazioni come sono nella v0.22.0; a "
     "destra la pagina nuova, con un interruttore per ogni funzione"),
    ("settings-features-top", lambda theme: whole(theme, 0), THEMES,
     "The whole Features page (M23, to be built), in two columns, 1 of 3: a new installation, where the optional ones are off",
     "Tutta la pagina Funzioni (M23, da costruire), in due colonne, 1 di 3: un'installazione nuova, con le facoltative spente"),
    ("settings-features-middle", lambda theme: whole(theme, 500, "tactics"), THEMES,
     "The whole Features page (M23, to be built), 2 of 3: the ring on Tactical advice is where the keyboard is",
     "Tutta la pagina Funzioni (M23, da costruire), 2 di 3: l'anello su Consigli tattici è dove si trova la tastiera"),
    ("settings-features-end", lambda theme: whole(theme, None), THEMES,
     "The whole Features page (M23, to be built), 3 of 3",
     "Tutta la pagina Funzioni (M23, da costruire), 3 di 3"),
    ("settings-features-off", unavailable, THEMES,
     "The Features page (M23, to be built), switches that cannot be used say why: left, the Coach turned off and what is not "
     "in this version; right, Plateswarden not loaded",
     "La pagina Funzioni (M23, da costruire): un interruttore che non si può usare dice perché. A sinistra il Coach spento e "
     "ciò che non è in questa versione; a destra Plateswarden non caricato"),
]
