"""Generates the CurseForge gallery of Azeroth Threatwarden into docs/curseforge/: the project avatar, a wide header for
the top of the description and the feature images, with their index (README.md there: which file goes where, with
which title and caption).

Every picture of the interface is a design preview (ADR 0013), drawn by the scenes of tools/mockup_scenes.py from the
addon's own layout, colours and texts, with invented data and original art only; each one says it is not a screenshot,
in a strip across its bottom, and its caption says so too. Only the avatar, the addon's own logo, carries no strip: it
shows no interface. CurseForge takes PNG and JPEG, not WebP: the avatar is a PNG, the rest are JPEG (quality 90, full
colour resolution, so the small text stays sharp) to keep the files light.

Usage:
    python -X utf8 tools/make_curseforge.py            all the files and the index
    python -X utf8 tools/make_curseforge.py --index    only the index (no browser needed)

Needs what tools/make_mockups.py needs (headless Chrome or Edge, Pillow). tools/check_docs.py calls check(), which needs
neither: every image of the list exists and the index is current. Uploading to CurseForge is the owner's job.
"""
import os
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
ROOT = os.path.dirname(HERE)
OUT = os.path.join(ROOT, "docs", "curseforge")

FEATURE = (1920, 1080)    # 16:9, the size CurseForge shows a gallery image at its largest
HEADER = (1600, 400)      # a wide picture for the top of the description
AVATAR = 400              # the project avatar: square, 400 x 400 at least
SCALE = 1.25              # a 1200 x 720 scene drawn at 1500 x 900
HERO_SCALE = 1.44         # the overview, drawn above the strip without a heading
STRIP_TEXT = ("Design preview, not a screenshot: drawn from the addon's own layout, colours and texts, with invented data. "
              "Nothing has run in WoW Forever yet.")
CAPTION_TAIL = " Design preview, not a screenshot."

# (file, scene of tools/mockup_scenes.py, title on the image and on CurseForge, caption)
GALLERY = [
    ("01-overview.jpg", "overview-nebula", "Know your threat before you pull aggro",
     "The Monitor window of a pull with the Dungeon Focus and the Coach, beside three Plateswarden nameplates."),
    ("02-threat-monitor.jpg", "monitor-values-nebula", "A threat monitor that says what it knows",
     "Tank, percentage, margin, trend and a state for everyone on your target; every value is tagged detected, "
     "calculated, estimated or predicted."),
    ("03-coach-tactics.jpg", "coach-tactic-warden", "A Coach that suggests what you can do",
     "A mob is casting and your character knows an interrupt: the ability, its cooldown, and why the advice is shown."),
    ("04-nameplates.jpg", "plates-tactics-nebula", "Advice on every nameplate",
     "Plateswarden draws your threat and one short advice on each enemy nameplate, with the ability that goes with it."),
    ("05-call-icons.jpg", "call-view-nebula", "Call icons for loose mobs",
     "A mob taken from the tank gets an icon and a name to call it by, the same for everyone with the addon, with no "
     "message between players."),
    ("06-dungeon-focus.jpg", "focus-window-nebula", "The whole pull at a glance",
     "The Dungeon Focus lists the mobs your group risks losing, in a window of their own beside the monitor."),
    ("07-aggro-lost.jpg", "report-aggro-lost-nebula", "Why did we lose aggro?",
     "After a fight, a card for each time a non-tank took the enemy, with what was recorded and a link to the replay."),
    ("08-combat-replay.jpg", "replay-values-nebula", "Replay the fight",
     "A chart of the recorded fight with its events: play, pause, seek and step; gaps and estimates look different."),
]
HEADER_FILE, AVATAR_FILE = "00-header.jpg", "00-avatar.png"
# the animated tour, made by tools/make_animation.py from the previews (listed here so that the index and check know it)
TOUR_FILE, TOUR_TITLE = "09-tour.gif", "A tour of the interface"
TOUR_CAPTION = ("Eleven views one after the other: the monitor, an aggro warning, tactical advice, the nameplates, the "
                "call icons, the Dungeon Focus, the report, the replay, Analytics and the themes.")


def scenes():
    from mockup_scenes import SCENES
    return {s[0]: s for s in SCENES}


def page(lib, theme, size, body, extra_css=""):
    w, h = size
    return (f'<!doctype html><html lang="en"><head><meta charset="utf-8"><title>CurseForge</title><style>{lib.css(theme)}'
            f'html, body {{ width: {w}px; height: {h}px; overflow: hidden; }}'
            f'body {{ position: relative; background: var(--stage); }}'
            f'.cfstrip {{ position: absolute; left: 0; right: 0; bottom: 0; height: 40px; display: flex; align-items: center;'
            f' gap: 16px; padding: 0 28px; background: rgba(0,0,0,.82); color: #bbb; font: 14px/1 "Segoe UI", sans-serif; }}'
            f'.cfstrip b {{ color: #fff; letter-spacing: .14em; }}{extra_css}</style></head><body>{body}</body></html>')


def strip():
    return f'<div class="cfstrip"><b>DESIGN PREVIEW</b><span>{STRIP_TEXT}</span></div>'


def feature_html(scene, title, caption):
    import mockup_lib as lib
    name, _, build, lang, theme = scene
    lib.set_lang(lang)
    try:
        stage = build()
    finally:
        lib.set_lang("enUS")
    w, h = FEATURE
    left = round((w - 1200 * SCALE) / 2)
    head = (f'<div style="position:absolute;left:{left}px;right:{left}px;top:34px;display:flex;align-items:flex-start;'
            f'gap:24px"><img src="{lib.ASSETS}/logo-source.webp" alt="" style="width:60px;height:60px;border-radius:50%;'
            f'flex:none;box-shadow:0 0 28px color-mix(in srgb, var(--neon) 45%, transparent)"><div style="flex:1">'
            f'<div style="font:600 38px/1.1 Outfit,sans-serif;color:var(--text-1)">{lib.esc(title)}</div>'
            f'<div style="margin-top:8px;font:400 20px/1.35 Outfit,sans-serif;color:var(--text-2)">{lib.esc(caption)}</div>'
            f'</div><div style="flex:none;font:700 15px/1 Orbitron,sans-serif;color:var(--text-2);padding-top:8px">'
            f'{lib.esc(lib.T("ADDON_TITLE"))}</div></div>')
    scale, top = SCALE, h - 40 - 900 - 18
    if name.startswith("overview"):   # the overview has the name and purpose in it: no heading, drawn larger
        head, scale, top = "", HERO_SCALE, 0
        left = round((w - 1200 * scale) / 2)
    body = (head + f'<div class="stage" style="position:absolute;left:{left}px;top:{top}px;background:none;'
            f'transform:scale({scale});transform-origin:0 0;overflow:visible">{stage}</div>' + strip())
    return page(lib, theme, FEATURE, body)


def header_html():
    import mockup_lib as lib
    import mockup_scenes as ms
    lib.set_lang("enUS")
    w, h = HEADER
    body = (ms.hero_title(64, 70, 0.95) + ms.hero_monitor("nebula", 640, 22, 1.08)
            + ms.hero_plates(1290, (86, 206, 326), 1.25)
            + '<div style="position:absolute;right:16px;bottom:10px;font:600 11px/1 \'Segoe UI\',sans-serif;'
              'letter-spacing:.14em;color:rgba(255,255,255,.7)">DESIGN PREVIEW · NOT A SCREENSHOT</div>')
    return page(lib, "nebula", HEADER, body)


def index_text():
    lines = ["# CurseForge gallery", "",
             "Images for the CurseForge project page of Azeroth Threatwarden, made by `python -X utf8 tools/make_curseforge.py` "
             "from the design previews of [`docs/specs/mockups/`](../specs/mockups/README.md): do not edit this file.", "",
             "> **Design previews, not screenshots** ([ADR 0013](../adr/0013-design-previews-original-art-invented-data.md)). "
             "They are drawn from the addon's own layout, colours and texts, with invented players, realms and mobs and "
             "original art only; nothing has run in WoW Forever yet. Every image of the interface says so in its bottom "
             "strip, and every caption below ends with *Design preview, not a screenshot.* Keep that sentence when you "
             "paste the captions. Replace an image with a real screenshot (names hidden) once the in-game checks have "
             "been made.", "",
             "Upload them by hand in the project's settings on CurseForge; the order of the files is the order of the "
             "gallery. See [the CurseForge page draft](../curseforge.md#images).", "",
             "| File | Where on CurseForge | Size | Title | Caption |", "|---|---|---|---|---|",
             f"| [{AVATAR_FILE}]({AVATAR_FILE}) | Project avatar (logo) | {AVATAR} × {AVATAR} PNG | — | — |",
             f"| [{HEADER_FILE}]({HEADER_FILE}) | Top of the description (an image in the text) | {HEADER[0]} × {HEADER[1]} JPEG | "
             f"Azeroth Threatwarden | Threat monitor, Coach and combat replay for WoW Forever.{CAPTION_TAIL} |"]
    for file, _, title, caption in GALLERY:
        lines.append(f"| [{file}]({file}) | Images (gallery) | {FEATURE[0]} × {FEATURE[1]} JPEG | {title} | "
                     f"{caption}{CAPTION_TAIL} |")
    lines.append(f"| [{TOUR_FILE}]({TOUR_FILE}) | Images (gallery), or in the description | 960 × 643 GIF, animated | "
                 f"{TOUR_TITLE} | {TOUR_CAPTION}{CAPTION_TAIL} |")
    lines.append("")
    return "\n".join(lines)


def files():
    return [AVATAR_FILE, HEADER_FILE] + [g[0] for g in GALLERY] + [TOUR_FILE]


def check(problems):
    """Called by tools/check_docs.py (no browser, no Pillow)."""
    try:
        known = scenes()
        for file, scene, _, _ in GALLERY:
            if scene not in known:
                problems.append(f"tools/make_curseforge.py: {file} uses the scene {scene}, which does not exist")
        for f in files():
            path = os.path.join(OUT, f)
            if not os.path.isfile(path) or os.path.getsize(path) == 0:
                problems.append(f"docs/curseforge/{f} is missing: run tools/make_curseforge.py")
        allowed = set(files()) | {"README.md"}
        for f in sorted(os.listdir(OUT)) if os.path.isdir(OUT) else []:
            if f not in allowed:
                problems.append(f"docs/curseforge/{f} is not made by tools/make_curseforge.py: delete it")
        readme = os.path.join(OUT, "README.md")
        text = ""
        if os.path.isfile(readme):
            with open(readme, encoding="utf-8", newline="") as f:
                text = f.read()
        if text != index_text():
            problems.append("docs/curseforge/README.md is out of date: run python -X utf8 tools/make_curseforge.py --index")
    except Exception as e:  # noqa: BLE001 - a broken generator is a problem to report, not a crash
        problems.append(f"tools/make_curseforge.py: the gallery does not build: {type(e).__name__}: {e}")


def shoot(chrome, html, folder, name, size):
    import pathlib
    import subprocess
    import make_mockups as mm
    source = os.path.join(folder, name + ".html")
    with open(source, "w", encoding="utf-8", newline="\n") as f:
        f.write(mm.fill(html))
    png = os.path.join(folder, name + ".png")
    subprocess.run([chrome, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
                    "--allow-file-access-from-files", f"--user-data-dir={os.path.join(folder, 'profile')}",
                    f"--window-size={size[0]},{size[1]}", "--virtual-time-budget=3000", f"--screenshot={png}",
                    pathlib.Path(source).as_uri()],
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=True, timeout=120)
    return png


def to_jpeg(png, path, size):
    from PIL import Image
    Image.open(png).convert("RGB").crop((0, 0) + size).save(path, "JPEG", quality=90, subsampling=0, optimize=True,
                                                              progressive=True)


def main():
    os.makedirs(OUT, exist_ok=True)
    if "--index" not in sys.argv[1:]:
        import make_mockups as mm
        from PIL import Image
        chrome = mm.find_browser()
        known = scenes()
        logo = Image.open(os.path.join(ROOT, "assets", "logo-source.webp")).convert("RGB")
        logo.resize((AVATAR, AVATAR), Image.LANCZOS).save(os.path.join(OUT, AVATAR_FILE), "PNG", optimize=True)
        with tempfile.TemporaryDirectory(prefix="aztw-curseforge-", ignore_cleanup_errors=True) as tmp:
            jobs = [(HEADER_FILE, header_html(), HEADER)]
            jobs += [(file, feature_html(known[scene], title, caption), FEATURE) for file, scene, title, caption in GALLERY]
            for file, html, size in jobs:
                to_jpeg(shoot(chrome, html, tmp, file[:-4], size), os.path.join(OUT, file), size)
        for f in files():
            if os.path.isfile(os.path.join(OUT, f)):
                print(f"{f}  {os.path.getsize(os.path.join(OUT, f)) // 1024} KB")
    with open(os.path.join(OUT, "README.md"), "w", encoding="utf-8", newline="\n") as f:
        f.write(index_text())
    print(f"{len(files())} files, index written to docs/curseforge/README.md")


if __name__ == "__main__":
    main()
