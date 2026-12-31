"""The scenes of the What's new popup (tools/mockup_scenes.py adds them) and the measure of its contrast
(docs/specs/SPEC-13-whats-new-popup.md, M25).

Drawn from what the addon ships (M25.5): the versions and their pieces are `Data/Releases.lua` of the popup's folder, every word is a
text of its `Locales/<language>.lua` (the 25 files, read as tools/check_news.py reads them), the measures are `News.METRICS` and
`News.FONTS` of its `UI/News.lua` (read as tools/check_fonts.py reads them), the colours are those of UI/Theme.lua and the icons are
the cells of Media/icons.tga. The logo is assets/logo-news.webp, the very picture of the texture `logo_news_256.tga` that
tools/make_media.py makes from the addon's logo; the contrast below is measured on the texture. Original art only (ADR 0013).

    python -X utf8 tools/mockup_news.py    the contrast of the text over the logo in the three themes (needs Pillow)
"""
import os
import sys

import check_fonts
import check_news
import mockup_lib as lib
from mockup_lib import esc

SOURCE = os.path.join(lib.ROOT, check_fonts.NEWS_LUA)
TEXTURE = os.path.join(lib.ROOT, check_news.FOLDER, "Media", "logo_news_256.tga")
_data = {}


def data():
    """(the popup's data as tools/check_news.py reads it, News.METRICS of UI/News.lua); read once."""
    if not _data:
        _data["news"] = check_news.load(lib.ROOT)
        with open(SOURCE, encoding="utf-8") as f:
            found = check_fonts.read_news_metrics(f.read())
        if _data["news"].read_problems or found is None:
            raise ValueError(f"the popup's files do not read: {_data['news'].read_problems or SOURCE}")
        _data["metrics"] = found[0]
    return _data["news"], _data["metrics"]


def m():
    return data()[1]


def releases():
    return data()[0].releases


def text(key):
    """A text of the popup in the language of the scene, English where that language has none."""
    files = data()[0].files
    own = files.get(lib.LANG[0], {}).get("strings", {})
    return own[key] if key in own else files["enUS"]["strings"][key]


def piece(release, item, suffix):
    return text(check_news.key_of(release["version"], item["id"], suffix))


# ---- the pieces --------------------------------------------------------------------------------------------------------

def icon(name, size, mirror=False):
    cell = lib.sheet_cell("icons.tga", 16, lib.sheet_names("icons").index(name))
    mask = f"url({cell}) center/contain no-repeat"
    return (f'<span style="display:inline-block;width:{size}px;height:{size}px;flex:none;background:currentColor;'
            f'-webkit-mask:{mask};mask:{mask};transform:scaleX({-1 if mirror else 1})"></span>')


def circle(inner, size, ink="accent-text", back="secondary-container"):
    return (f'<span style="flex:none;width:{size}px;height:{size}px;border-radius:50%;display:grid;place-items:center;'
            f'background:var(--{back});color:var(--{ink});font:600 14px/1 Outfit,sans-serif">{inner}</span>')


def cross():
    return (f'<span style="width:{m()["cross"]}px;height:{m()["cross"]}px;display:grid;place-items:center;color:var(--text-2)">'
            f'{icon("cross", m()["crossIcon"])}</span>')


def foot(pages, at):
    """Dots for the summary and its details (the open one larger and in the accent), then the arrows; one page has only the tick."""
    k = m()
    dots = "".join(f'<span style="width:{k["dotOpen"] if i == at else k["dot"]}px;height:{k["dotOpen"] if i == at else k["dot"]}px;'
                   f'border-radius:50%;background:var(--{"accent-text" if i == at else "text-3"})"></span>' for i in range(pages))
    arrows = circle(icon("chevron", k["crossIcon"], mirror=True), k["footCircle"]) if at else ""
    arrows += (circle(icon("check", k["crossIcon"]), k["footCircle"], "on-accent", "accent") if at == pages - 1
               else circle(icon("chevron", k["crossIcon"]), k["footCircle"]))
    return (f'<div style="margin-top:auto;padding-top:{k["footGap"]}px;display:flex;align-items:center;gap:{k["dotGap"]}px">'
            f'{dots if pages > 1 else ""}<span style="margin-left:auto;display:flex;gap:{k["footGapBetween"]}px">{arrows}</span></div>')


def card(body):
    k = m()
    logo = (f'<div style="position:absolute;left:50%;top:50%;width:{k["logo"]}px;height:{k["logo"]}px;'
            f'margin:-{k["logo"] // 2}px 0 0 -{k["logo"] // 2}px;background:url({lib.ASSETS}/logo-news.webp) center/cover;'
            f'opacity:{k["opacity"]}"></div>')
    return (f'<div style="position:relative;overflow:hidden;width:{k["width"]}px;min-height:{k["minHeight"]}px;max-height:{k["maxHeight"]}px;'
            f'display:flex;border-radius:12px;background:var(--surface-1);border:1px solid var(--border);'
            f'box-shadow:inset 0 1px 0 var(--highlight),0 24px 60px -20px rgba(0,0,0,.7)">'
            f'{logo}<div style="position:relative;flex:1;min-width:0;padding:{k["pad"]}px;display:flex;flex-direction:column">'
            f'{body}</div></div>')


def summary(release=0, word="skipped", items=None):
    """The summary of releases()[release]; `word`: "skipped" or "others" before the other versions of this opening, None for none.
    A version without pieces is never offered (Data/Offer.lua), so it is not among them. `items`: draw only those pieces."""
    k, rel = m(), releases()[release]
    items = rel["items"] if items is None else items
    rows = ""
    for item in items:
        arrow = (f'<span style="color:var(--accent-text);display:grid;margin-left:{k["arrowGap"]}px">{icon("chevron", k["arrow"])}</span>'
                 if item["steps"] else f'<span style="width:{k["arrow"] + k["arrowGap"]}px;flex:none"></span>')
        rows += (f'<div style="display:flex;align-items:center;gap:{k["pieceGap"]}px;padding:{k["piecePad"]}px 0;'
                 f'border-bottom:1px solid var(--border)">{circle(icon(item["icon"], 20), k["pieceCircle"])}'
                 f'<div style="flex:1;min-width:0"><div style="font:600 16px/{k["lineT"]}px Outfit,sans-serif;color:var(--text-1)">'
                 f'{esc(piece(rel, item, "T"))}</div>'
                 f'<div style="font:400 14px/{k["lineL"]}px Outfit,sans-serif;color:var(--text-2);margin-top:{k["textGap"]}px">'
                 f'{esc(piece(rel, item, "L"))}</div></div>{arrow}</div>')
    more = ""
    others = [r["version"] for i, r in enumerate(releases()) if i != release and r["items"]]
    if word and others:
        links = " · ".join(f'<span style="color:var(--accent-text)">{version}</span>' for version in others)
        more = (f'<div style="font:400 13px/{k["others"]}px Outfit,sans-serif;color:var(--text-2);margin-top:{k["othersGap"]}px">'
                f'{esc(text("NEWS_" + word.upper()))} {links}</div>')
    head = (f'<div style="display:flex;justify-content:space-between;align-items:flex-start"><div>'
            f'<div style="font:600 12px/{k["eyebrow"]}px Outfit,sans-serif;color:var(--accent-text)">{esc(lib.T("ADDON_TITLE").upper())}'
            f' · {rel["version"]}</div>'
            f'<div style="font:600 28px/{k["title"]}px Outfit,sans-serif;color:var(--text-1)">{esc(text("NEWS_TITLE"))}</div></div>'
            f'{cross()}</div>')
    pages = 1 + sum(1 for item in items if item["steps"])
    return card(head + f'<div style="margin-top:{k["headGap"]}px">{rows}</div>' + more + foot(pages, 0))


def detail(at, release=0):
    """The page of the `at`-th piece with a detail (from 1) of releases()[release]."""
    k, rel = m(), releases()[release]
    with_detail = [item for item in rel["items"] if item["steps"]]
    item = with_detail[at - 1]
    back = (f'<div style="display:flex;align-items:center;gap:6px;height:{k["backRow"]}px;font:600 14px/1 Outfit,sans-serif;'
            f'color:var(--accent-text)">{icon("arrow_left", k["crossIcon"])}{esc(text("NEWS_SUMMARY"))}</div>')
    head = f'<div style="display:flex;justify-content:space-between;align-items:center">{back}{cross()}</div>'
    title = (f'<div style="display:flex;align-items:center;gap:{k["headMargin"]}px;margin:{k["headMargin"]}px 0">'
             f'{circle(icon(item["icon"], 24), k["headCircle"])}'
             f'<div style="flex:1;font:600 21px/{k["lineH"]}px Outfit,sans-serif;color:var(--text-1)">{esc(piece(rel, item, "T"))}</div></div>')
    rows = "".join(f'<div style="display:flex;align-items:center;gap:{k["stepGap"]}px;padding:{k["stepPad"]}px 0;'
                   f'border-bottom:1px solid var(--border)">{circle(str(n), k["stepCircle"])}'
                   f'<div style="flex:1;font:400 15px/{k["lineS"]}px Outfit,sans-serif;color:var(--text-1)">{esc(piece(rel, item, str(n)))}</div></div>'
                   for n in range(1, item["steps"] + 1))
    button = ""
    if item["open"]:
        button = (f'<div><span style="display:inline-block;margin-top:{k["buttonGap"]}px;padding:0 {k["buttonPad"]}px;'
                  f'height:{k["buttonHeight"]}px;line-height:{k["buttonHeight"]}px;border-radius:{k["buttonHeight"] // 2}px;'
                  f'background:var(--accent);color:var(--on-accent);font:600 14px/{k["buttonHeight"]}px Outfit,sans-serif">'
                  f'{esc(text("NEWS_OPEN"))}</span></div>')
    return card(head + title + f'<div style="font:400 15px/{k["lineW"]}px Outfit,sans-serif;color:var(--text-2);margin-bottom:{k["whatGap"]}px">'
                f'{esc(piece(rel, item, "W"))}</div>' + rows + button + foot(1 + len(with_detail), at))


# ---- the stages --------------------------------------------------------------------------------------------------------

def middle(html, scale=1.0):
    """In the middle of the screen, with no veil: the game behind stays visible and clickable."""
    return f'<div style="position:absolute;inset:0;display:grid;place-items:center"><div style="zoom:{scale}">{html}</div></div>'


def two(left, right, scale=1.0):
    gap = 24 / scale
    return middle(f'<div style="display:flex;gap:{gap}px;align-items:center">{left}{right}</div>', scale)


def last_detail(release):
    return sum(1 for item in releases()[release]["items"] if item["steps"])


def plain_items(release):
    return [item for item in releases()[release]["items"] if not item["steps"]]


def plainest():
    """A summary with no detail: the pieces without one of the version that has most of them (no kept version is all plain)."""
    release = max(range(len(releases())), key=lambda i: len(plain_items(i)))
    return summary(release, "others", plain_items(release))


def longest(release, kind):
    """The longest text of `kind` ("summary" or "detail", in the language of the scene) among the pieces of `release`: its index."""
    def size(item):
        keys = ["T", "L"] if kind == "summary" else ["T", "W"] + [str(n) for n in range(1, item["steps"] + 1)]
        return sum(len(piece(releases()[release], item, key)) for key in keys)
    items = [item for item in releases()[release]["items"] if kind == "summary" or item["steps"]]
    return max(range(len(items)), key=lambda i: size(items[i]))


THEMES = ["nebula", "aurora", "warden"]
BUILT, COSTRUITA = "drawn from the folder's own data, not a screenshot", "dai dati della cartella, non uno screenshot"
def full():
    """The kept version with the most pieces that have a detail, the newest of them (1.3.0, with two)."""
    return max(range(len(releases())), key=last_detail)


def newest():
    """The newest version that has pieces (1.3.0): the one an opening shows first."""
    return next(i for i, r in enumerate(releases()) if r["items"])


def older():
    """An older version than the newest one, with pieces, and with a detail if one has it (1.2.0)."""
    return max((i for i, r in enumerate(releases()) if r["items"] and i > newest()), key=last_detail)


NEWS_KINDS = [
    ("news-summary", lambda theme: middle(summary(full(), "others")), THEMES,
     f"What's new after an update: the pieces of a version, an arrow where there is a detail, the dots and the arrow of the foot ({BUILT})",
     f"Le novità dopo un aggiornamento: i pezzi di una versione, una freccia dove c'è un dettaglio, i punti e la freccia del piede ({COSTRUITA})"),
    ("news-detail", lambda theme: middle(detail(last_detail(full()), full())), THEMES,
     f"The detail of a piece: what it is, three steps, the button that opens its setting ({BUILT})",
     f"Il dettaglio di un pezzo: che cos'è, tre passi, il pulsante che apre la sua impostazione ({COSTRUITA})"),
    ("news-plain", lambda theme: middle(plainest()), ["nebula"],
     f"A summary with no details, the plain pieces of one version: no arrows in the rows, no dots, one tick to finish ({BUILT})",
     f"Un riepilogo senza dettagli, i pezzi senza dettaglio di una versione: nessuna freccia nelle righe, nessun punto, una spunta per finire ({COSTRUITA})"),
    ("news-skipped", lambda theme: two(summary(newest(), "skipped"), summary(older(), "others")), ["nebula"],
     f"Skipped versions: left, the newest with the line of the others; right, an older one after a click on it ({BUILT})",
     f"Versioni saltate: a sinistra la più nuova con la riga delle altre; a destra una più vecchia dopo un clic ({COSTRUITA})"),
    ("news-smallest", lambda theme: two(summary(full(), "others"), detail(1, full()), m()["minScale"]), ["nebula"],
     f"The smallest scale of the popup, 75 %: no text under 9 points ({BUILT})",
     f"La scala più piccola del popup, 75 %: nessun testo sotto i 9 punti ({COSTRUITA})"),
]


def entries():
    """The longest language of the interface, in a font of its own (its scenes follow mockup_languages): the summary of the
    version whose pieces are longest and the detail of the longest piece, in Greek."""
    def build():
        rel = max(range(len(releases())), key=lambda r: sum(len(piece(releases()[r], i, k)) for i in releases()[r]["items"] for k in "TL"))
        with_detail = max((r for r in range(len(releases())) if last_detail(r)), key=lambda r: sum(
            len(piece(releases()[r], i, "T")) + len(piece(releases()[r], i, "W")) for i in releases()[r]["items"] if i["steps"]))
        at = longest(with_detail, "detail") + 1
        return two(summary(rel, "others"), detail(at, with_detail))
    return [("news-longest", f"The longest language, Greek: the summary with the longest pieces and the longest detail; "
                             f"a long line wraps and the card keeps its height ({BUILT})", build, "elGR", "nebula")]


# ---- the checks --------------------------------------------------------------------------------------------------------

def _luminance(rgb):
    parts = [v / 255 / 12.92 if v / 255 <= 0.03928 else ((v / 255 + 0.055) / 1.055) ** 2.4 for v in rgb]
    return 0.2126 * parts[0] + 0.7152 * parts[1] + 0.0722 * parts[2]


def _ratio(a, b):
    low, high = sorted((_luminance(a), _luminance(b)))
    return (high + 0.05) / (low + 0.05)


def _rgb(text_):
    return tuple(int(text_[i:i + 2], 16) for i in (1, 3, 5))


def contrast(opacity=None):
    """{theme: {token: (on the plain card, the worst over every pixel of the logo)}}: the pixels are those of the texture that
    ships (`logo_news_256.tga`), blended over `surface-1` with their own alpha times `opacity`, as the game does."""
    from PIL import Image
    opacity = m()["opacity"] if opacity is None else opacity
    data_ = Image.open(TEXTURE).convert("RGBA").tobytes()
    pixels = {tuple(data_[i:i + 4]) for i in range(0, len(data_), 4)}
    out = {}
    for theme, tokens in lib.themes().items():
        card_ = _rgb(tokens["surface-1"])
        under = {tuple(round(p[k] * p[3] / 255 * opacity + card_[k] * (1 - p[3] / 255 * opacity)) for k in range(3)) for p in pixels}
        out[theme] = {token: (_ratio(_rgb(tokens[token]), card_), min(_ratio(_rgb(tokens[token]), u) for u in under))
                      for token in ("text-1", "text-2", "accent-text", "text-3")}
        out[theme]["accent-text on secondary-container"] = (_ratio(_rgb(tokens["accent-text"]), _rgb(tokens["secondary-container"])),) * 2
        out[theme]["on-accent on accent"] = (_ratio(_rgb(tokens["on-accent"]), _rgb(tokens["accent"])),) * 2
    return out


def same_picture():
    """Whether assets/logo-news.webp (what the previews draw) is the picture of the texture that ships."""
    from PIL import Image
    webp = Image.open(os.path.join(lib.ROOT, "assets", "logo-news.webp")).convert("RGBA")
    return webp.tobytes() == Image.open(TEXTURE).convert("RGBA").tobytes()


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    print("the previews draw the shipped picture:", same_picture())
    for value in (0.18, 0.19, 0.20, 0.22):
        print(f"opacity {value:.2f}")
        for theme, tokens in contrast(value).items():
            print(f"  {theme:7}" + "  ".join(f"{token} {plain:.2f} -> {worst:.2f}" for token, (plain, worst) in tokens.items()))
