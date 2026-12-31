"""The contact sheet of each shipped interface language (M19.9, SPEC-08 §11.3, LOC-10): the compact Monitor window, the
Settings window with the *Language* card, a Dungeon Focus list and two plates, drawn with the font SPEC-08 §11.2 gives
that language (read from UI/Theme.lua). Chinese and Korean use the game's own font, which is not in the repository: a
system font stands in and the sheet says so.

`--cuts` of tools/make_mockups.py runs CUT_SCRIPT in the page and lists every text that does not fit its place.
"""
import re

import mockup_lib as lib
import mockup_scenes as scenes
from mockup_lib import T, card, esc

PREFIX = "language-"

# the system fonts standing in for the game's font, by script: (regular, bold) local names, then other systems'
STAND_INS = {
    "hans": (("Microsoft YaHei", "Noto Sans CJK SC"), ("Microsoft YaHei Bold", "Noto Sans CJK SC Bold")),
    "hant": (("Microsoft JhengHei", "Noto Sans CJK TC"), ("Microsoft JhengHei Bold", "Noto Sans CJK TC Bold")),
    "hangul": (("Malgun Gothic", "Noto Sans CJK KR"), ("Malgun Gothic Bold", "Noto Sans CJK KR Bold")),
}
FILES = {
    "noto": ("NotoSans-Regular.ttf", "NotoSans-Medium.ttf", "NotoSans-SemiBold.ttf"),
    "japanese": ("NotoSansJP-Regular.ttf", "NotoSansJP-Regular.ttf", "NotoSansJP-SemiBold.ttf"),
}
SCRIPT_NAMES = {"latin": "Outfit, JetBrains Mono, Orbitron", "noto": "Noto Sans", "japanese": "Noto Sans JP"}


def _theme_lua():
    return lib._read("UI", "Theme.lua")


def script_of(lang):
    block = re.search(r"^Theme\.SCRIPT_OF = \{(.*?)^\}", _theme_lua(), re.M | re.S).group(1)
    return dict(re.findall(r'(\w+) = "([\w-]+)"', block)).get(lang, "latin")


def titles_in_outfit(lang):
    block = re.search(r"^Theme\.DISPLAY_FALLBACK = \{(.*?)\}", _theme_lua(), re.M).group(1)
    return lang in re.findall(r"(\w+) = true", block)


def family(script):
    """The key of FILES or STAND_INS that draws `script`; "latin" for the addon's own Latin fonts."""
    if script in ("latin-ro", "vietnamese", "greek", "cyrillic"):
        return "noto"
    return script


def shipped():
    """The languages of the TOC, English first (the files of AzerothThreatwarden.toc)."""
    codes = re.findall(r"^Locales\\(\w+)\.lua", lib._read("AzerothThreatwarden.toc"), re.M)
    return codes


def _face(name, weight, src):
    return f"@font-face {{ font-family: '{name}'; font-weight: {weight}; src: {src}; }}\n"


def _url(file):
    return f"url('{lib.FONTS}/{file}') format('truetype')"


def _sources(kind):
    """{weight: src} of a family key."""
    if kind in FILES:
        return {w: _url(f) for w, f in zip((400, 500, 600), FILES[kind])}
    regular, bold = STAND_INS[kind]
    local = lambda names: ", ".join(f"local('{n}')" for n in names)  # noqa: E731
    return {400: local(regular), 500: local(regular), 600: local(bold)}


def faces(lang):
    """CSS after the theme's: the font families of a sheet in `lang`, and one family per script for the rows of the
    Language list (`AZ-<key>`)."""
    out = []
    kind = family(script_of(lang))
    if kind != "latin":
        # the page's three families answer with the files of the language's script
        sources = _sources(kind)
        for weight, src in sources.items():
            out.append(_face("Outfit", weight, src))
        out.append(_face("JetBrains Mono", 400, sources[400]))
        out.append(_face("JetBrains Mono", 500, sources[500]))
        out.append(_face("Orbitron", 700, sources[600]))
    elif titles_in_outfit(lang):
        out.append(_face("Orbitron", 700, _url("Outfit-SemiBold.ttf")))
    for other in list(FILES) + list(STAND_INS):
        out.append(_face("AZ-" + other, 400, _sources(other)[400]))
    out.append(_face("AZ-latin", 400, _url("Outfit-Regular.ttf")))
    return "".join(out)


def font_label(lang):
    kind = family(script_of(lang))
    if kind in STAND_INS:
        return f"stand-in font ({STAND_INS[kind][0][0]}): the game's own font is not in the repository"
    return SCRIPT_NAMES[kind] + (", titles in Outfit SemiBold" if titles_in_outfit(lang) else "")


def strip(lang):
    """The bottom strip of a sheet, in English whatever the language."""
    return ("DESIGN PREVIEW",
            f"{lang}, font: {font_label(lang)}. Invented players, mobs and numbers; not a screenshot, nothing has run "
            "in WoW Forever yet")


# ---- the pieces --------------------------------------------------------------------------------------------------------

# The rows of the Language list (UI/Settings.lua, 8 rows of 24 pt, scrolled so the chosen language is in view).
LIST_ROWS = 8


def language_card(lang):
    codes = ["auto", "enUS"] + sorted(c for c in shipped() if c != "enUS")
    at = codes.index(lang)
    first = max(0, min(at - 3, len(codes) - LIST_ROWS))
    rows = []
    for code in codes[first:first + LIST_ROWS]:
        name = T("LANGUAGE_AUTO") if code == "auto" else lib.strings(code)["LANGUAGE_NAME"]
        font = "" if code == "auto" else f"font-family:'AZ-{family(script_of(code))}';"
        on = "background:var(--secondary-container);color:var(--on-secondary-container)" if code == lang else "color:var(--text-2)"
        rows.append(f'<div style="height:24px;display:flex;align-items:center;padding:0 8px;border-radius:6px;{on};{font}">'
                    f'{esc(name)}</div>')
    listing = (f'<div style="margin-top:12px;padding:4px;border-radius:8px;background:var(--surface-2);'
               f'border:1px solid var(--outline)">{"".join(rows)}</div>')
    machine = ""
    if lib.strings(lang).get("LANGUAGE_REVIEW") == "machine":
        machine = lib.note(T("LANGUAGE_MACHINE_NOTE"), "margin-top:8px;color:var(--warn)")
    return card(T("SET_LANGUAGE"), listing + machine + lib.note(T("SET_LANGUAGE_NOTE"), "margin-top:8px")
                + lib.button(T("SET_RELOAD"), "primary off"))


def settings(lang, theme):
    reset = scenes.settings_cards(theme)[3]
    return scenes.columns_window(theme, [language_card(lang)], [reset], 572, 24, 0.8)


def monitor(theme):
    rows = [scenes.mon_row(theme, scenes.BRAM, "warrior", "tank", "safe", 100, holder=True),
            scenes.mon_row(theme, scenes.KOR, "rogue", "dps", "danger", 97, trend="up"),
            scenes.mon_row(theme, T("UNIT_YOU"), "mage", "dps", "warning", 84, me=True, eta=2),
            scenes.mon_row(theme, scenes.SELA, "priest", "healer", "safe", 12, trend="flat")]
    body = (scenes.mon_head("Gorrak", T("MON_CLASS_BOSS"), "warning", T("MON_TANK", scenes.BRAM), "+16")
            + scenes.pull_bar(4, "danger", T("FOCUS_BADGE_AGGRO", scenes.KOR)) + scenes.mon_list(rows))
    return scenes.mon_window(theme, "live", body, scenes.quality(100), scale=1.5, x=24).replace(
        _top(body), "top:24px", 1)


def _top(body):
    """The `top:` that mon_window gave the window of `body` at scale 1.5, to be replaced by the sheet's own."""
    return f"top:{max(24, round((720 - scenes.mon_height(body) * 1.5) / 2))}px"


def focus(theme):
    """The mob window of the Dungeon Focus: four of its rows and its footer."""
    rows = [scenes.focus_row(scenes.MOB_LOOSE, "danger", scenes.KOR, False, scenes.BRAM, 64, 36),
            scenes.focus_row(scenes.MOB_CLOSE, "danger", scenes.BRAM, True, T("UNIT_YOU"), 94, 6),
            scenes.focus_row(scenes.MOB_NO_TANK, "warning", None, True, scenes.SELA, 55, 45),
            scenes.focus_row(scenes.MOB_SECRET, "unknown", why=T("FOCUS_SHORT_SECRET"))]
    foot = T("FOCUS_FOOTER", T("FOCUS_REACH_ALL"), 4, 6, 0.4)
    bar = (f'<div class="bar">{lib.logo()}<span class="name">{esc(T("WINDOW_TITLE_MOBS"))}</span>'
           f'<span class="icons" style="margin-left:auto"><span>{lib.icon_gear(12)}</span><span>{lib.icon_unlock(12)}</span>'
           f'<span>{lib.icon_cross(12)}</span></span></div>')
    return (f'<div class="win compact {theme}" style="left:24px;top:424px;transform:scale(1.5);transform-origin:0 0;'
            f'height:{50 + 20 * len(rows)}px">{bar}<div class="mon" style="top:32px">{"".join(rows)}'
            f'<div class="mfoot"><span class="mtext">{esc(foot)}</span></div></div>{lib.GRIP}</div>')


def plates():
    return (scenes.plate(776, 540, 1.5, "Ashfang Raider", "22", "hostile", health=.62,
                         threat=dict(state="danger", number="95 %", arrow=True, advice="COACH_SHORT_DANGER"))
            + scenes.plate(776, 660, 1.5, "Vexhollow the Old", "??", "hostile", health=.8,
                           threat=dict(state="unknown", why=T("PLATE_WHY_SECRET"))))


def sheet(lang, theme="nebula"):
    return monitor(theme) + settings(lang, theme) + focus(theme) + plates() + COLUMNS_SCRIPT


# The columns of the rows as the addon sizes them: the badge column is the widest badge of the list (UI/ThreatList.lua,
# UI/FocusList.lua), and a row of the Dungeon Focus follows Focus:Columns at the default width (284 pt, no *Pull in*).
COLUMNS_SCRIPT = r"""<script>
document.fonts.ready.then(() => {
  const widest = list => Math.ceil(Math.max(0, ...list.map(e => e.firstElementChild.offsetWidth)));
  for (const mon of document.querySelectorAll('.mon')) {
    const boxes = [...mon.querySelectorAll('.badgebox')], badge = widest(boxes);
    boxes.forEach(b => { b.style.width = badge + 'px'; });
    const name = Math.max(36, Math.floor(Math.max(40, 284 - (badge + 10) - 72) * .4));
    const nameX = badge + 10, percentX = 284 - 70 + 2;
    const middle = Math.max(14, Math.max(40, 284 - nameX - 72) - name - 4);
    const holder = Math.floor((middle - 14) / 2), middleX = nameX + name + 4;
    const whyX = nameX + name + 4, why = Math.max(20, 284 - whyX - 16);
    for (const row of mon.querySelectorAll('.frow')) {
      const put = (e, x, w) => {
        if (e) e.style.cssText += ';position:absolute;left:' + x + 'px;width:' + w + 'px;height:20px;line-height:20px;'
          + 'margin:0';
      };
      const q = sel => row.querySelector(sel);
      put(q('.badgebox'), 6, badge);
      put(q('.fname'), nameX, name);
      if (row.matches('.unknown')) {
        put(q('.fwhy'), whyX, why);
        put(q('.fpct'), 284 - 14, 10);
        continue;
      }
      put(q('.fname').nextElementSibling, middleX + 2, 10);
      put(q('.fholder'), middleX + 14, holder);
      put(q('.fclose'), middleX + 14 + holder + 4, Math.max(0, middle - 14 - holder - 4));
      put(q('.fpct'), percentX, 36);
      put(q('.fmargin'), 284 - 32, 28);
    }
  }
});
</script>"""


# SCENES entries (tools/mockup_scenes.py appends them): the language of the sheet is the scene's language.
def entries():
    out = []
    for code in shipped():
        name = lib.strings(code)["LANGUAGE_NAME_EN"]
        caption = (f"Contact sheet of {name} ({code}): compact window, Settings with the Language card, "
                   "Dungeon Focus rows, two plates; invented data")
        out.append((PREFIX + code, caption, (lambda c=code: sheet(c)), code, "nebula"))
    return out


# ---- the check of cut texts, run in the page (--cuts) ------------------------------------------------------------------

CUT_SCRIPT = r"""<script>
window.addEventListener('load', () => document.fonts.ready.then(() => setTimeout(() => {
  const INVENTED = ['Ironhew', 'Ashwind', 'Brightwater', 'Fenwick', 'Thornfield', 'Gorrak', 'Vexhollow', 'Ashfang', 'Ridgeback', 'Dustplain', 'Murkfen'];
  const cuts = [], stage = document.querySelector('.stage');
  const rect = n => { const r = document.createRange(); r.selectNodeContents(n); return r.getBoundingClientRect(); };
  const walker = document.createTreeWalker(stage, NodeFilter.SHOW_TEXT);
  const leaves = [];
  // the invented names are game data: the addon cuts a long one in its column, whatever the language
  for (let n; (n = walker.nextNode());)
    if (n.textContent.trim() && !n.parentElement.closest('script') && !INVENTED.some(v => n.textContent.includes(v)))
      leaves.push(n);
  for (const n of leaves) {
    const t = rect(n), say = why => cuts.push(why + ': ' + n.textContent.trim());
    if (!t.width) continue;
    for (let e = n.parentElement; e && e !== stage; e = e.parentElement) {
      const s = getComputedStyle(e), r = e.getBoundingClientRect();
      if (s.overflowX !== 'visible' && e.scrollWidth > e.clientWidth + 1 && !e.matches('.scroll, .page, .win')) {
        say('clipped'); break;
      }
      const boxed = e.matches('.win, .card, .seg, .seg span, .badge, .btn, .mrow, .frow, .row, .pull, .strip, .mfoot, .mon')
        || (e.style.width && e.style.position === 'absolute');
      if (boxed && (t.right > r.right + 1 || t.left < r.left - 1)) { say('outside ' + (e.className || 'box')); break; }
    }
  }
  // two texts of one line must not run into each other (the header of the mob, the title bar, the card rows)
  for (const box of stage.querySelectorAll('.mhead, .bar, .row, .frow, .mrow, .pull, .mfoot')) {
    const inside = leaves.filter(n => box.contains(n)).map(n => [n, rect(n)]);
    for (let i = 0; i < inside.length; i++) for (let j = i + 1; j < inside.length; j++) {
      const [a, ra] = inside[i], [b, rb] = inside[j];
      if (Math.min(ra.right, rb.right) - Math.max(ra.left, rb.left) > 1 &&
          Math.min(ra.bottom, rb.bottom) - Math.max(ra.top, rb.top) > 4)
        cuts.push('overlap: ' + a.textContent.trim() + ' / ' + b.textContent.trim());
    }
  }
  document.body.setAttribute('data-cuts', JSON.stringify(cuts));
}, 100)));
</script>"""
