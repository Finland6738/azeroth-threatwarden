"""The scenes of the What's new popup (tools/mockup_scenes.py adds them) and the measure of its contrast
(docs/specs/SPEC-13-whats-new-popup.md, M25).

Proposed, not built: the sizes are those of ui-style.md 3.16 and the words of the news are the drafts of this file, about
the real changes of CHANGELOG.md. From M25.3 and M25.4 the words come from the locale files of the popup's own folder and
the sizes from its window. The icons are the cells of Media/icons.tga, the logo is assets/logo-news.webp (made by
tools/make_media.py from the addon's logo), the colours are those of UI/Theme.lua. Original art only (ADR 0013).

    python -X utf8 tools/mockup_news.py    the contrast of the text over the logo in the three themes (needs Pillow)
"""
import sys

import mockup_lib as lib
from mockup_lib import T, esc

# ui-style.md 3.16: the card, the logo behind the text and its opacity (the highest that keeps 4.5:1 in every theme).
WIDTH, MIN_HEIGHT, PAD, LOGO, OPACITY = 560, 520, 24, 560, 0.18
SMALLEST = 0.75                                 # the smallest scale of the popup, whatever the scale of the windows
NAME = "AZEROTH THREATWARDEN"                   # a name: the same in every language
TITLE_MAX, LINE_MAX, WHAT_MAX, STEP_MAX = (34, 48), (60, 90), (140, 210), (64, 96)   # characters: English, translations

WORDS = {
    "enUS": {"title": "What's new", "back": "Summary", "skipped": "Skipped releases:", "others": "Other releases:",
             "open": "Open the setting"},
    "itIT": {"title": "Novità", "back": "Riepilogo", "skipped": "Versioni saltate:", "others": "Altre versioni:",
             "open": "Apri l'impostazione"},
    "elGR": {"title": "Τι νέο υπάρχει", "back": "Σύνοψη", "skipped": "Εκδόσεις που παρέλειψες:", "others": "Άλλες εκδόσεις:",
             "open": "Άνοιγμα της ρύθμισης"},
}
# Newest first, as Data/Releases.lua of the popup's folder: (icon, {language: (title, line)}, {language: (what it is, steps)}).
RELEASES = [
    ("0.23.1", [
        ("shield", {"enUS": ("Threat on the nameplates", "The badge now updates for the whole fight."),
                    "itIT": ("La threat sulle targhe", "Il distintivo si aggiorna per tutto il combattimento."),
                    "elGR": ("Η απειλή στις πινακίδες εχθρών",
                             "Το σήμα ενημερώνεται πλέον σε όλη τη διάρκεια της μάχης.")},
         {"enUS": ("The badge beside an enemy says how close you are to pulling that mob. It could stay missing or stop "
                   "changing.", ["Fight as usual: the badge comes within half a second.",
                                 "Read its word: Safe, Warning or Danger."]),
          "itIT": ("Il distintivo accanto a un nemico dice quanto sei vicino a strappare quel mob. Poteva mancare o "
                   "restare fermo.", ["Combatti come sempre: il distintivo arriva entro mezzo secondo.",
                                      "Leggi la parola: Sicuro, Attenzione o Pericolo."]),
          "elGR": ("Το σήμα δίπλα σε έναν εχθρό λέει πόσο κοντά είσαι στο να τον τραβήξεις πάνω σου. Μπορούσε να λείπει ή "
                   "να μένει ακίνητο.", ["Πολέμησε όπως πάντα: το σήμα έρχεται μέσα σε μισό δευτερόλεπτο.",
                                         "Διάβασε τη λέξη: Ασφαλές, Προσοχή ή Κίνδυνος."])}),
        ("school-fire", {"enUS": ("The \"MOVE!\" alert moves", "Put it where you like, in a fight too."),
                         "itIT": ("L'avviso «SPOSTATI!» si sposta", "Mettilo dove vuoi, anche in combattimento."),
                         "elGR": ("Η προειδοποίηση «ΦΥΓΕ!» μετακινείται",
                                  "Βάλε την όπου θέλεις, ακόμη και κατά τη διάρκεια της μάχης.")},
         {"enUS": ("It comes when hits look like those of a pool on the ground: a hypothesis, off until you turn it on. Now "
                   "it goes away by itself.", ["Hold Shift while the alert is on the screen.", "Drag it with the left button.",
                                               "Release: the place is saved for this character."]),
          "itIT": ("Compare quando i colpi sembrano quelli di una pozza: è un'ipotesi, spenta finché non la accendi. Ora "
                   "sparisce da solo.", ["Tieni premuto Maiusc quando l'avviso è visibile.", "Trascinalo con il tasto sinistro.",
                                         "Rilascia: la posizione resta salvata per il personaggio."]),
          "elGR": ("Εμφανίζεται όταν τα χτυπήματα μοιάζουν με λιμνούλα στο έδαφος: μια υπόθεση, ανενεργή μέχρι να την "
                   "ενεργοποιήσεις. Τώρα φεύγει μόνη της.",
                   ["Κράτα πατημένο το Shift όσο η προειδοποίηση είναι στην οθόνη.", "Σύρε την με το αριστερό πλήκτρο του ποντικιού.",
                    "Άφησέ την: η θέση αποθηκεύεται για αυτόν τον χαρακτήρα."])}),
        ("user", {"enUS": ("Names in other alphabets", "Korean, Chinese, Cyrillic: readable after a game restart."),
                  "itIT": ("Nomi in altri alfabeti", "Coreano, cinese, cirillico: si leggono riavviando il gioco."),
                  "elGR": ("Ονόματα σε άλλα αλφάβητα",
                           "Κορεατικά, κινεζικά, κυριλλικά: διαβάζονται μετά την επανεκκίνηση του παιχνιδιού.")}, None),
        ("gear", {"enUS": ("Smaller switches", "Compact and fully round."),
                  "itIT": ("Interruttori più piccoli", "Compatti e completamente tondi."),
                  "elGR": ("Μικρότεροι διακόπτες", "Συμπαγείς και εντελώς στρογγυλοί.")}, None),
    ]),
    ("0.23.0", [
        ("filter", {"enUS": ("A switch for every feature", "39 switches on one page of the Settings."),
                    "itIT": ("Un interruttore per ogni funzione", "39 interruttori in una pagina delle Impostazioni.")},
         {"enUS": ("", []), "itIT": ("", [])}),
        ("bell", {"enUS": ("Tell the group you are controlled", "One message per crowd control. Off until you ask."),
                  "itIT": ("Avvisa il gruppo se subisci un CC", "Un messaggio per ogni controllo. Spento finché non vuoi.")},
         {"enUS": ("", []), "itIT": ("", [])}),
        ("school-fire", {"enUS": ("Damage under your feet", "An alert, as a hypothesis. Off until you ask."),
                         "itIT": ("Danni sotto i piedi", "Un avviso, come ipotesi. Spento finché non vuoi.")},
         {"enUS": ("", []), "itIT": ("", [])}),
    ]),
    ("0.22.0", [
        ("eye", {"enUS": ("An enemy behind the camera", "An optional arc at the bottom of the screen."),
                 "itIT": ("Un nemico dietro la telecamera", "Un arco facoltativo in basso sullo schermo.")}, None),
        ("users", {"enUS": ("How far your group is", "Optional labels on the game's group frames."),
                   "itIT": ("Quanto è lontano il gruppo", "Etichette facoltative sui riquadri del gioco.")}, None),
        ("star", {"enUS": ("The colour of what is on", "The theme's colour or teal, in Appearance."),
                  "itIT": ("Il colore di ciò che è acceso", "Quello del tema o verde-acqua, in Aspetto.")}, None),
    ]),
]


def words():
    return WORDS[lib.LANG[0]]


# ---- the pieces --------------------------------------------------------------------------------------------------------

def icon(name, size, mirror=False):
    cell = lib.sheet_cell("icons.tga", 16, lib.sheet_names("icons").index(name))
    mask = f"url({cell}) center/contain no-repeat"
    return (f'<span style="display:inline-block;width:{size}px;height:{size}px;flex:none;background:currentColor;'
            f'-webkit-mask:{mask};mask:{mask};transform:scaleX({-1 if mirror else 1})"></span>')


def circle(inner, size, ink="accent-text", back="secondary-container"):
    return (f'<span style="flex:none;width:{size}px;height:{size}px;border-radius:50%;display:grid;place-items:center;'
            f'background:var(--{back});color:var(--{ink});font:600 14px/1 Outfit,sans-serif">{inner}</span>')


def line(inner, pad=12):
    return (f'<div style="display:flex;align-items:center;gap:14px;padding:{pad}px 0;'
            f'border-bottom:1px solid var(--border)">{inner}</div>')


def cross():
    return f'<span style="width:28px;height:28px;display:grid;place-items:center;color:var(--text-2)">{icon("cross", 16)}</span>'


def foot(pages, at):
    """Dots for the summary and its details (the open one larger and in the accent), then the arrows; one page has only the tick."""
    dots = "".join(f'<span style="width:{10 if i == at else 8}px;height:{10 if i == at else 8}px;border-radius:50%;'
                   f'background:var(--{"accent-text" if i == at else "text-3"})"></span>' for i in range(pages))
    arrows = circle(icon("chevron", 16, mirror=True), 38) if at else ""
    arrows += (circle(icon("check", 16), 38, "on-accent", "accent") if at == pages - 1 else circle(icon("chevron", 16), 38))
    return (f'<div style="margin-top:auto;padding-top:16px;display:flex;align-items:center;gap:8px">{dots if pages > 1 else ""}'
            f'<span style="margin-left:auto;display:flex;gap:10px">{arrows}</span></div>')


def card(body):
    logo = (f'<div style="position:absolute;left:50%;top:50%;width:{LOGO}px;height:{LOGO}px;margin:-{LOGO // 2}px 0 0 -{LOGO // 2}px;'
            f'background:url({lib.ASSETS}/logo-news.webp) center/cover;opacity:{OPACITY}"></div>')
    return (f'<div style="position:relative;overflow:hidden;width:{WIDTH}px;min-height:{MIN_HEIGHT}px;display:flex;border-radius:12px;'
            f'background:var(--surface-1);border:1px solid var(--border);box-shadow:inset 0 1px 0 var(--highlight),0 24px 60px -20px rgba(0,0,0,.7)">'
            f'{logo}<div style="position:relative;flex:1;min-width:0;padding:{PAD}px;display:flex;flex-direction:column">{body}</div></div>')


def summary(release=0, others="skipped"):
    """The summary of a release; `others`: the word before the other releases of this opening ("skipped", "others", None)."""
    version, items = RELEASES[release]
    lang, w = lib.LANG[0], words()
    rows = ""
    for name, text, detail in items:
        title, words_ = text[lang]
        arrow = f'<span style="color:var(--accent-text);display:grid">{icon("chevron", 16)}</span>' if detail else ""
        rows += line(circle(icon(name, 20), 42)
                     + f'<div style="flex:1;min-width:0"><div style="font:600 16px/1.25 Outfit,sans-serif;color:var(--text-1)">{esc(title)}</div>'
                     + f'<div style="font:400 14px/1.35 Outfit,sans-serif;color:var(--text-2);margin-top:1px">{esc(words_)}</div></div>'
                     + arrow)
    more = ""
    if others:
        links = " · ".join(f'<span style="color:var(--accent-text)">{v}</span>' for i, (v, _) in enumerate(RELEASES) if i != release)
        more = f'<div style="font:400 13px/1.3 Outfit,sans-serif;color:var(--text-2);margin-top:14px">{esc(w[others])} {links}</div>'
    head = (f'<div style="display:flex;justify-content:space-between;align-items:flex-start"><div>'
            f'<div style="font:600 12px/1.2 Outfit,sans-serif;letter-spacing:.06em;color:var(--accent-text)">{NAME} · {version}</div>'
            f'<div style="font:600 28px/1.25 Outfit,sans-serif;color:var(--text-1)">{esc(w["title"])}</div></div>{cross()}</div>')
    pages = 1 + sum(1 for item in items if item[2])
    return card(head + f'<div style="margin-top:8px">{rows}</div>' + more + foot(pages, 0))


def detail(at, release=0):
    """The page of the `at`-th piece with a detail (from 1)."""
    lang, w = lib.LANG[0], words()
    with_detail = [item for item in RELEASES[release][1] if item[2]]
    name, text, more = with_detail[at - 1]
    what, steps = more[lang]
    back = (f'<div style="display:flex;align-items:center;gap:6px;height:28px;font:600 14px/1 Outfit,sans-serif;color:var(--accent-text)">'
            f'{icon("arrow_left", 16)}{esc(w["back"])}</div>')
    head = f'<div style="display:flex;justify-content:space-between;align-items:center">{back}{cross()}</div>'
    title = (f'<div style="display:flex;align-items:center;gap:14px;margin:14px 0">{circle(icon(name, 24), 50)}'
             f'<div style="flex:1;font:600 21px/1.2 Outfit,sans-serif;color:var(--text-1)">{esc(text[lang][0])}</div></div>')
    rows = "".join(line(circle(str(i), 30) + f'<div style="flex:1;font:400 15px/1.35 Outfit,sans-serif;color:var(--text-1)">{esc(s)}</div>')
                   for i, s in enumerate(steps, 1))
    button = (f'<div><span style="display:inline-block;margin-top:16px;padding:9px 18px;border-radius:18px;background:var(--accent);'
              f'color:var(--on-accent);font:600 14px/1.25 Outfit,sans-serif">{esc(w["open"])}</span></div>')
    return card(head + title + f'<div style="font:400 15px/1.4 Outfit,sans-serif;color:var(--text-2);margin-bottom:6px">{esc(what)}</div>'
                + rows + button + foot(1 + len(with_detail), at))


# ---- the stages --------------------------------------------------------------------------------------------------------

def middle(html, scale=1.0):
    """In the middle of the screen, with no veil: the game behind stays visible and clickable."""
    return f'<div style="position:absolute;inset:0;display:grid;place-items:center"><div style="zoom:{scale}">{html}</div></div>'


def two(left, right, scale=1.0):
    gap = 24 / scale
    return middle(f'<div style="display:flex;gap:{gap}px;align-items:center">{left}{right}</div>', scale)


THEMES = ["nebula", "aurora", "warden"]
PROPOSED, PROPOSTA = "proposed, not built", "proposta, non costruita"
NEWS_KINDS = [
    ("news-summary", lambda theme: middle(summary()), THEMES,
     f"What's new after an update: four pieces, an arrow where there is a detail, the skipped releases ({PROPOSED})",
     f"Le novità dopo un aggiornamento: quattro pezzi, una freccia dove c'è un dettaglio, le versioni saltate ({PROPOSTA})"),
    ("news-detail", lambda theme: middle(detail(2)), THEMES,
     f"The detail of a piece: what it is, three steps, the button that opens its setting ({PROPOSED})",
     f"Il dettaglio di un pezzo: che cos'è, tre passi, il pulsante che apre la sua impostazione ({PROPOSTA})"),
    ("news-plain", lambda theme: middle(summary(2, "others")), ["nebula"],
     f"A release with no details: no arrows in the rows, no dots, one tick to finish ({PROPOSED})",
     f"Una versione senza dettagli: nessuna freccia nelle righe, nessun punto, una spunta per finire ({PROPOSTA})"),
    ("news-skipped", lambda theme: two(summary(), summary(1, "others")), ["nebula"],
     f"Skipped releases: left, the newest with the line of the others; right, 0.23.0 after a click on it ({PROPOSED})",
     f"Versioni saltate: a sinistra la più nuova con la riga delle altre; a destra la 0.23.0 dopo un clic ({PROPOSTA})"),
    ("news-smallest", lambda theme: two(summary(), detail(2), SMALLEST), ["nebula"],
     f"The smallest scale of the popup, 75 %: no text under 9 points ({PROPOSED})",
     f"La scala più piccola del popup, 75 %: nessun testo sotto i 9 punti ({PROPOSTA})"),
]


def entries():
    """The longest language of the interface, in a font of its own (its scenes follow mockup_languages)."""
    return [("news-longest", f"The longest language, Greek (a draft): summary and detail; a long line wraps and the card keeps its height ({PROPOSED})",
             lambda: two(summary(), detail(2)), "elGR", "nebula")]


# ---- the checks --------------------------------------------------------------------------------------------------------

def over_length():
    """The drafts that are longer than their limit."""
    out = []
    for version, items in RELEASES:
        for _, text, more in items:
            for lang in text:
                n = 0 if lang == "enUS" else 1
                parts = [(text[lang][0], TITLE_MAX), (text[lang][1], LINE_MAX)]
                if more and more[lang][0]:
                    parts += [(more[lang][0], WHAT_MAX)] + [(s, STEP_MAX) for s in more[lang][1]]
                out += [f"{version} {lang} {len(s)} > {limit[n]}: {s}" for s, limit in parts if len(s) > limit[n]]
    return out


def _luminance(rgb):
    parts = [v / 255 / 12.92 if v / 255 <= 0.03928 else ((v / 255 + 0.055) / 1.055) ** 2.4 for v in rgb]
    return 0.2126 * parts[0] + 0.7152 * parts[1] + 0.0722 * parts[2]


def _ratio(a, b):
    low, high = sorted((_luminance(a), _luminance(b)))
    return (high + 0.05) / (low + 0.05)


def _rgb(text):
    return tuple(int(text[i:i + 2], 16) for i in (1, 3, 5))


def contrast(opacity=OPACITY):
    """{theme: {token: (on the plain card, the worst over every pixel of the logo)}}: the logo is blended over `surface-1` with
    its own alpha times `opacity`, as the game does."""
    import os
    from PIL import Image
    data = Image.open(os.path.join(lib.ROOT, "assets", "logo-news.webp")).convert("RGBA").tobytes()
    pixels = {tuple(data[i:i + 4]) for i in range(0, len(data), 4)}
    out = {}
    for theme, tokens in lib.themes().items():
        card_ = _rgb(tokens["surface-1"])
        under = {tuple(round(p[k] * p[3] / 255 * opacity + card_[k] * (1 - p[3] / 255 * opacity)) for k in range(3)) for p in pixels}
        out[theme] = {token: (_ratio(_rgb(tokens[token]), card_), min(_ratio(_rgb(tokens[token]), u) for u in under))
                      for token in ("text-1", "text-2", "accent-text", "text-3")}
        out[theme]["accent-text on secondary-container"] = (_ratio(_rgb(tokens["accent-text"]), _rgb(tokens["secondary-container"])),) * 2
        out[theme]["on-accent on accent"] = (_ratio(_rgb(tokens["on-accent"]), _rgb(tokens["accent"])),) * 2
    return out


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    for problem in over_length():
        print("too long:", problem)
    for value in (0.18, 0.19, 0.20, 0.22):
        print(f"opacity {value:.2f}")
        for theme, tokens in contrast(value).items():
            print(f"  {theme:7}" + "  ".join(f"{token} {plain:.2f} -> {worst:.2f}" for token, (plain, worst) in tokens.items()))
