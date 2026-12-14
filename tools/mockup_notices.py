"""The scenes of the two functions planned in M24.1 (tools/mockup_scenes.py adds them): Vigilwarden's alert of a ground pool
and its group in the Vigilwarden card, and the card of the crowd control announcement
(docs/specs/SPEC-12-cc-announcement-and-pool-alert.md).

Planned, not built: the new words are in WORDS below, as the specification writes them, until M24.3-M24.6 put them in
Locales/; the colours come from UI/Theme.lua already. Original shapes, invented data (ADR 0013).
"""
import mockup_lib as lib
from mockup_lib import T, button, card, esc, note, row, seg, switch

# key: (enUS, itIT), from SPEC-12 §1.4, §1.8, §2.4, §2.6
WORDS = {
    "SET_ANNOUNCE": ("Crowd control announcement", "Annuncio dei CC"),
    "SET_ANNOUNCE_ENABLED": ("Tell my group when I am crowd controlled", "Avvisa il gruppo quando subisco un CC"),
    "SET_ANNOUNCE_NOTE": ("One chat message for each crowd control you suffer. It is the only thing the addon ever writes "
                          "where others can read it.",
                          "Un messaggio in chat per ogni CC che subisci: stordimento, paura, radice e simili. È l'unica "
                          "cosa che l'addon scrive dove altri possono leggerla."),
    "SET_ANNOUNCE_CHANNEL": ("Channel", "Canale"),
    "SET_ANNOUNCE_GROUP": ("Party or raid", "Gruppo o raid"),
    "SET_ANNOUNCE_SAY": ("Say", "Dire"),
    "SET_ANNOUNCE_SAY_NOTE": ("Say works only inside instances. Elsewhere the message goes to your party or raid.",
                              "Dire funziona solo nelle istanze. Altrove il messaggio va al gruppo o al raid."),
    "SET_ANNOUNCE_PLAIN": ('The message: "%s"', 'Il messaggio: "%s"'),
    "SET_ANNOUNCE_FULL": ('When the game lets the addon read more: "%s"', 'Quando il gioco lascia leggere di più: "%s"'),
    "SET_ANNOUNCE_HIDDEN": ("WoW Forever normally hides the type, the time and your health from addons.",
                            "Di solito WoW Forever nasconde agli addon il tipo, il tempo e la tua vita."),
    "SET_ANNOUNCE_SILENT": ("Silent when you are alone or dead, in battlegrounds and while the game closes the chat to "
                            "addons, as in boss fights. Nothing is sent later.",
                            "Tace da soli, da morti, nei campi di battaglia e quando il gioco chiude la chat agli addon, "
                            "come con i boss. Nulla parte dopo."),
    "SET_ANNOUNCE_BLOCKED": ("The game blocked the message: the announcement is off until you type /reload.",
                             "Il gioco ha bloccato il messaggio: l'annuncio è spento finché non scrivi /reload."),
    "CC_PLAIN": ("I am crowd controlled", "Sono sotto CC"),
    "CC_FULL": ("I am crowd controlled: stunned, health 62%, 4 s left",
                "Sono sotto CC: stordito, vita 62%, ancora 4 s"),
    "VIGIL_POOL": ("Alert: damage under your feet", "Avviso: danni sotto i piedi"),
    "VIGIL_POOL_NOTE": ("When hits of the same magic school follow one another closely. It is a guess: the game does not "
                        "say where a hit comes from, so a poison or a mob's spells can raise it too. No alert is not a "
                        "guarantee.",
                        "Quando colpi della stessa scuola di magia si seguono da vicino. È un'ipotesi: il gioco non dice "
                        "da dove viene un colpo, quindi anche un veleno o gli incantesimi di un mob possono farlo "
                        "comparire. Nessun avviso non è una garanzia."),
    "VIGIL_POOL_MOVE": ("Move the window", "Sposta la finestra"),
    "VIGIL_POOL_LOCK": ("Lock here", "Blocca qui"),
    "VIGIL_POOL_RESET": ("Starting position", "Posizione iniziale"),
    "VIGIL_POOL_MOVE_NOTE": ("Drag it or use the arrow keys; Enter or Esc locks it. Only out of combat.",
                             "Trascinala o usa le frecce della tastiera; Invio o Esc la bloccano. Solo fuori dal "
                             "combattimento."),
    "POOL_MOVE": ("MOVE!", "SPOSTATI!"),
    "POOL_WHY": ("You may be standing in a pool", "Forse hai una pozza sotto i piedi"),
    "POOL_HITS": ("%s · %s hits in a row", "%s · %s colpi di fila"),
    "POOL_OVER": ("Hits stopped", "Colpi finiti"),
    "POOL_OVER_WHY": ("No new hit for 2 seconds", "Nessun nuovo colpo da 2 secondi"),
    "POOL_HANDLE": ("Drag me where you want", "Trascinami dove vuoi"),
    "SCHOOL_FIRE": ("Fire", "Fuoco"),
    "SCHOOL_FROST": ("Frost", "Gelo"),
    "SCHOOL_SHADOW": ("Shadow", "Ombra"),
}


def W(key, *args):
    """A planned text in the language of the scene (lib.set_lang), as T() for the ones already in Locales/."""
    text = WORDS[key][1 if T("CAT_HYPOTHESIS") == "ipotesi" else 0]
    return text % args if args else text


# ---- the settings cards --------------------------------------------------------------------------------------------------

def announce_card(say=False, blocked=False):
    warn = ("margin-top:8px;color:var(--warn);display:flex;gap:6px;align-items:flex-start")
    inner = (row(W("SET_ANNOUNCE_ENABLED"), switch(True)) + note(W("SET_ANNOUNCE_NOTE"))
             + row(W("SET_ANNOUNCE_CHANNEL"), seg([W("SET_ANNOUNCE_GROUP"), W("SET_ANNOUNCE_SAY")], 1 if say else 0))
             + note(W("SET_ANNOUNCE_SAY_NOTE"))
             + f'<div class="body" style="margin-top:12px;color:var(--text-1)">'
               f'{esc(W("SET_ANNOUNCE_PLAIN", W("CC_PLAIN")))}</div>'
             + note(W("SET_ANNOUNCE_FULL", W("CC_FULL"))) + note(W("SET_ANNOUNCE_HIDDEN"))
             + note(W("SET_ANNOUNCE_SILENT"), "margin-top:12px"))
    if blocked:
        inner += f'<div class="note" style="{warn}">{sheet_icon("stale", 12)}<span>{esc(W("SET_ANNOUNCE_BLOCKED"))}</span></div>'
    return card(W("SET_ANNOUNCE"), inner)


def settings_announce(theme):
    import mockup_scenes as scenes
    reset = card(T("SET_RESET"), f'<div class="body">{esc(T("SET_RESET_TEXT_ALERTS"))}</div>'
                 + button(T("SET_RESET_BUTTON"), "wide"))
    return (scenes.page(theme, 0, [announce_card(), reset], scenes.LEFT)
            + scenes.page(theme, 0, [announce_card(say=True, blocked=True), reset], scenes.RIGHT))


def pool_group(on, moving=False):
    off = "" if on else "opacity:.45;"
    buttons = (f'<div style="display:flex;gap:8px;margin-top:12px;{off}">'
               + button(W("VIGIL_POOL_LOCK") if moving else W("VIGIL_POOL_MOVE"))
               + button(W("VIGIL_POOL_RESET")) + "</div>")
    size = row(T("PLATES_SIZE"), f'<span style="{off}">'
               + seg([T("PLATES_SIZE_SMALL"), T("PLATES_SIZE_MEDIUM"), T("PLATES_SIZE_LARGE")], 1) + "</span>")
    return (row(W("VIGIL_POOL"), switch(on)) + note(W("VIGIL_POOL_NOTE")) + size + buttons
            + note(W("VIGIL_POOL_MOVE_NOTE"), "margin-top:6px"))


def vigil_card(on, moving=False):
    """The end of the Vigilwarden card: the group before the new one (built, M22.4), then the pool alert."""
    inner = (row(T("VIGIL_GROUP"), switch(False)) + note(T("VIGIL_GROUP_NOTE")) + row(T("VIGIL_GROUP_DPS"), switch(False))
             + pool_group(on, moving))
    return card(T("VIGIL_TITLE"), inner)


def settings_pool(theme):
    import mockup_scenes as scenes
    reset = card(T("SET_RESET"), f'<div class="body">{esc(T("SET_RESET_TEXT_ALERTS"))}</div>'
                 + button(T("SET_RESET_BUTTON"), "wide"))
    return (scenes.page(theme, 0, [vigil_card(False), reset], scenes.LEFT)
            + scenes.page(theme, 0, [vigil_card(True, moving=True), reset], scenes.RIGHT))


# ---- the window of the pool alert ----------------------------------------------------------------------------------------

def sheet_icon(name, size, turn=0):
    """An icon of the addon's sheet in the colour of the text around it."""
    cell = lib.sheet_cell("icons.tga", 16, lib.sheet_names("icons").index(name))
    mask = f"url({cell}) center/contain no-repeat"
    return (f'<span style="display:inline-block;width:{size}px;height:{size}px;flex:none;background:currentColor;'
            f'-webkit-mask:{mask};mask:{mask};transform:rotate({turn}deg)"></span>')


# simple shapes of ours, until M24.6 draws the seven school icons in icons.tga
SCHOOLS = {
    "fire": '<path d="M12 3c1 4 6 6 6 11a6 6 0 0 1-12 0c0-2 1-3.500 2-4.500.300 1.500 1 2.500 2 3 0-4 .500-7 2-9.500z"/>',
    "frost": '<path d="M12 2v20M3.300 7l17.400 10M20.700 7 3.300 17M9 4l3 3 3-3M9 20l3-3 3 3"/>',
    "shadow": '<path d="M19 14.500A8 8 0 1 1 10 4a6.500 6.500 0 0 0 9 10.500z"/>',
}


def school_icon(name, size):
    return (f'<svg width="{size}" height="{size}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" '
            f'stroke-linecap="round" stroke-linejoin="round" style="flex:none">{SCHOOLS[name]}</svg>')


def chevron(left, z, lit):
    d = "M15 5l-7 7 7 7" if left else "M9 5l7 7-7 7"
    return (f'<svg width="{15 * z}" height="{26 * z}" viewBox="4 3 16 18" fill="none" stroke="currentColor" '
            f'stroke-width="2.600" stroke-linecap="round" stroke-linejoin="round" style="opacity:{1 if lit else .3}">'
            f'<path d="{d}"/></svg>')


def pool_window(x, y, z, hits, school="fire", lit=3, over=False, unlocked=False, words=False):
    """The window of SPEC-12 §2.4 at its sizes times `z`, its top left corner at x, y."""
    ink = "var(--text-2)" if over else "var(--warn)"
    edge = "var(--text-3)" if over else "var(--warn)"
    side = lambda left: "" if words else (
        f'<span style="display:flex;color:{ink}">'
        + "".join(chevron(left, z, (2 - i if left else i) < lit and not over) for i in range(3)) + "</span>")
    size = 22 if over else 34
    word = (f'<span style="flex:1;text-align:center;font:600 {size * z}px/{39 * z}px Outfit,sans-serif;'
            f'letter-spacing:{0 if over else .5 * z}px;color:{ink};white-space:nowrap">'
            f'{esc(W("POOL_OVER" if over else "POOL_MOVE"))}</span>')
    bars = "".join(f'<span style="flex:1;height:{6 * z}px;border-radius:{3 * z}px;'
                   f'{"background:" + edge if i < hits else f"box-shadow:inset 0 0 0 {z}px var(--outline)"}"></span>'
                   for i in range(6))
    count = W("POOL_HITS", W("SCHOOL_" + school.upper()), "6+" if hits >= 6 else hits)
    foot = (f'<div style="display:flex;justify-content:space-between;font:400 {13 * z}px/{17 * z}px Outfit,sans-serif;'
            f'color:var(--text-2);white-space:nowrap"><span style="display:flex;align-items:center;gap:{5 * z}px">'
            f'{"" if words else school_icon(school, 14 * z)}{esc(count)}</span><span>{esc(T("CAT_HYPOTHESIS"))}</span></div>')
    frame = ""
    if unlocked:
        frame = (f'<div style="position:absolute;inset:{-9 * z}px;border:{2 * z}px dashed var(--accent);'
                 f'border-radius:{16 * z}px"></div>'
                 f'<div style="position:absolute;left:50%;top:{-40 * z}px;transform:translateX(-50%);white-space:nowrap;'
                 f'background:var(--accent);color:var(--on-accent);border-radius:{8 * z}px;padding:{4 * z}px {10 * z}px;'
                 f'font:500 {13 * z}px/{16 * z}px Outfit,sans-serif">{esc(W("POOL_HANDLE"))}</div>')
    return (f'<div style="position:absolute;left:{x}px;top:{y}px;width:{320 * z}px;box-sizing:border-box;'
            f'padding:{12 * z}px {14 * z}px;background:var(--bg);border:{2 * z}px solid {edge};border-radius:{12 * z}px">{frame}'
            f'<div style="display:flex;align-items:center">{side(True)}{word}{side(False)}</div>'
            f'<div style="text-align:center;font:400 {16 * z}px/{22 * z}px Outfit,sans-serif;color:var(--text-1);'
            f'margin:{2 * z}px 0 {8 * z}px">{esc(W("POOL_OVER_WHY" if over else "POOL_WHY"))}</div>'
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
            pool_window(751, 500, z, 6, "shadow", words=True)]
    return "".join(out)


THEMES = ["nebula", "aurora", "warden"]
NOTICE_KINDS = [
    ("settings-announce", settings_announce, THEMES,
     "The card of the crowd control announcement (planned, M24; off until you turn it on): one chat message for each crowd "
     "control the player suffers, the message as others will read it and when it is silent; right, with Say chosen and the "
     "line of a message the game blocked",
     "La card dell'annuncio del controllo (progettata, M24; spento finché non lo accendi): un messaggio in chat per ogni "
     "controllo subìto, il messaggio come lo leggeranno gli altri e quando tace; a destra con Dire scelto e la riga di un "
     "messaggio bloccato dal gioco"),
    ("settings-pool", settings_pool, THEMES,
     "The end of the Vigilwarden card with the ground pool alert (planned, M24): left, off, as it starts; right, on, with "
     "its window unlocked to be moved",
     "La fine della card Vigilwarden con l'allarme pozza (progettato, M24): a sinistra spento, come all'inizio; a destra "
     "acceso, con la sua finestra sbloccata per spostarla"),
    ("vigil-pool", vigil_pool, THEMES,
     "The alert of a ground pool (planned, M24; off until you turn it on): hits of the same school close together, always a "
     "hypothesis; the chevrons point outwards because no direction is known; right, the end of the hits, the window unlocked "
     "to be moved, and Words only",
     "L'allarme pozza (progettato, M24; spento finché non lo accendi): colpi della stessa scuola uno vicino all'altro, "
     "sempre un'ipotesi; le frecce puntano in fuori perché nessuna direzione è nota; a destra la fine dei colpi, la finestra "
     "sbloccata per spostarla, e Solo parole"),
]
