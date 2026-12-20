"""Generates the design previews of the interface into docs/specs/mockups/previews/ (one WebP per scene) and their
index (README.md there).

Adapted from Azeroth Accord (tools/make_mockups.py, itself from Azeroth Guild Finder and Finland Dragon Credit
Points), same owner, GPL-3.0 (ADR 0012); its annotated spec pages and comparison sheet are not needed here. Every image
is drawn from the addon's own layout, colours (UI/Theme.lua) and texts (Locales/), with original art only (ADR 0013).
Nothing has been run in the real WoW client yet, so each image carries a "Design preview" strip at the bottom.

Usage:
    python -X utf8 tools/make_mockups.py              all images
    python -X utf8 tools/make_mockups.py settings     only the images whose name contains the text
    python -X utf8 tools/make_mockups.py --index      only rewrite previews/README.md (no browser needed)
    python -X utf8 tools/make_mockups.py --html DIR   write the pages into DIR (to look at them in a browser)
    python -X utf8 tools/make_mockups.py --cuts       list the texts of the language sheets that do not fit (browser)

Needs headless Chrome or Edge (the CHROME environment variable overrides the search) and Pillow. tools/check_docs.py
calls check(), which needs neither: every scene builds from the addon's files, has its image and is in the index.
"""
import html as html_module
import os
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
ROOT = os.path.dirname(HERE)
OUT = os.path.join(ROOT, "docs", "specs", "mockups", "previews")
W, H, STRIP = 1200, 720, 34

STRIPS = {
    "enUS": ("DESIGN PREVIEW", "Design preview, not a screenshot: nothing has run in WoW Forever yet"),
    "itIT": ("ANTEPRIMA DI PROGETTO",
             "Anteprima di progetto, non è uno screenshot: nulla è ancora stato provato in WoW Forever"),
}


def scene_parts(scene):
    """The style of a scene's theme and its block: the stage and the strip, W x (H + STRIP)."""
    import mockup_lib as lib
    name, caption, build, lang, theme = scene
    sheet = lang not in STRIPS or name.startswith("language-")   # a language with a font and a strip of its own
    if sheet:
        import mockup_languages
        label, text = mockup_languages.strip(lang)
    else:
        label, text = STRIPS[lang]
    lib.set_lang(lang)
    try:
        body, style = build(), lib.css(theme) + (mockup_languages.faces(lang) if sheet else "")
    finally:
        lib.set_lang("enUS")
    return style, (f'<div class="stage" lang="{lang[:2]}">{body}</div>'
                   f'<div class="dp" title="{lib.esc(caption)}"><b>{label}</b><span class="r">{text}</span></div>')


def render_scene(scene):
    """The HTML of one scene, with {ASSETS} and {FONTS} still to be replaced."""
    style, block = scene_parts(scene)
    return (f'<!doctype html><html lang="{scene[3][:2]}"><head><meta charset="utf-8"><title>{scene[0]}</title>'
            f'<style>{style}</style></head><body>{block}</body></html>')


BATCH = 16   # scenes of one style drawn by one browser, one under the other (16 x 754 points stay under 16384)


def render_batch(scenes):
    """One page with the blocks of `scenes`, all of the same style (theme and fonts), one under the other."""
    parts = [scene_parts(scene) for scene in scenes]
    return (f'<!doctype html><html><head><meta charset="utf-8"><title>batch</title><style>{parts[0][0]}</style></head>'
            f'<body>{"".join(block for _, block in parts)}</body></html>')


def fill(html):
    def url(*parts):
        return pathlib.Path(ROOT, *parts).as_uri()
    return html.replace("{ASSETS}", url("assets")).replace("{FONTS}", url("AzerothThreatwarden", "Media", "Fonts"))


def find_browser():
    pf, pf86 = os.environ.get("ProgramFiles", ""), os.environ.get("ProgramFiles(x86)", "")
    candidates = [os.environ.get("CHROME", "")]
    for base in (pf, pf86):
        candidates += [os.path.join(base, "Google", "Chrome", "Application", "chrome.exe"),
                       os.path.join(base, "Microsoft", "Edge", "Application", "msedge.exe")]
    candidates += ["/usr/bin/google-chrome", "/usr/bin/chromium", "/usr/bin/chromium-browser",
                   "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"]
    for path in candidates:
        if path and os.path.isfile(path):
            return path
    for name in ("google-chrome", "chromium", "chrome", "msedge"):
        if shutil.which(name):
            return shutil.which(name)
    sys.exit("No Chrome or Edge found: set the CHROME environment variable to its path.")


def to_webp(png, webp, index=0):
    """The browser's PNG (block `index` of a batch) becomes a lossy WebP (quality 80): flat panels and text stay sharp
    at a few tens of KB."""
    from PIL import Image
    top = index * (H + STRIP)
    Image.open(png).convert("RGB").crop((0, top, W, top + H + STRIP)).save(webp, "WEBP", quality=80, method=6)


GROUPS = [("Overview", "overview-"), ("The threat monitor", "monitor-"), ("Dungeon Focus", "focus-"), ("Alerts and Coach", ("coach-", "alert-")),
          ("Reports", ("reports-", "report-values-", "report-state-", "report-unknown-", "report-aggro-")),
          ("Timeline and replay", ("replay-", "report-timeline-")), ("Analytics and export", ("analytics-", "report-analytics-", "export-")), ("Plateswarden", "plates-"), ("Call icons", "call-"), ("Vigilwarden", "vigil-"), ("The window", "window-"), ("Settings", "settings-"), ("Info and credits", "about-"), ("What's new popup", "news-"), ("Languages", "language-")]


def index_text(scenes):
    lines = ["# Interface previews", "",
             "An overview, the threat monitor, the Dungeon Focus, the alerts and the Coach (with class-aware and tactical advice), the reports, the timeline and the replay, Analytics and the export, the Plateswarden nameplates, the call icons, the parts of Vigilwarden, the window, the Settings page "
             "and the Info page of Azeroth Threatwarden, the What's new popup (proposed), in English and Italian, and one contact sheet for each interface language "
             "(players and mobs are invented).", "",
             "> **Design previews, not screenshots.** Drawn from the addon's layout, colours (`UI/Theme.lua`) and texts "
             "(`Locales/`), with original art only (CSS shapes, the addon's logo and icon sheets, the NEBULA logos "
             "and the fonts the addon ships). Nothing has been run in WoW Forever yet, so the real window may differ in small details "
             "(fonts, textures, exact spacing). Every image says so in its bottom strip.", "",
             "Written by `python -X utf8 tools/make_mockups.py`: do not edit this file.", ""]
    for title, prefix in GROUPS:
        lines += [f"## {title}", "", "| Preview | What it shows |", "|---|---|"]
        for name, caption, _, _, _ in scenes:
            if name.startswith(prefix):
                lines.append(f"| [![{caption}]({name}.webp)]({name}.webp) | **{name}**<br>{caption} |")
        lines.append("")
    return "\n".join(lines)


def check(problems):
    """Called by tools/check_docs.py (no browser, no Pillow)."""
    try:
        from mockup_scenes import SCENES
        names = [s[0] for s in SCENES]
        import mockup_languages
        for code in mockup_languages.shipped():
            if mockup_languages.PREFIX + code not in names:
                problems.append(f"tools/make_mockups.py: {code} has no language sheet")
        if len(names) != len(set(names)):
            problems.append("tools/make_mockups.py: two scenes have the same name")
        for scene in SCENES:
            if len(render_scene(scene)) < 2000:
                problems.append(f"tools/make_mockups.py: the scene {scene[0]} is almost empty")
            image = os.path.join(OUT, scene[0] + ".webp")
            if not os.path.isfile(image) or os.path.getsize(image) == 0:
                problems.append(f"docs/specs/mockups/previews/{scene[0]}.webp is missing: run tools/make_mockups.py")
        known = {name + ".webp" for name in names} | {"README.md"}
        for f in sorted(os.listdir(OUT)) if os.path.isdir(OUT) else []:
            if f not in known:
                problems.append(f"docs/specs/mockups/previews/{f} is not made by tools/make_mockups.py: delete it")
        readme = os.path.join(OUT, "README.md")
        text = ""
        if os.path.isfile(readme):
            with open(readme, encoding="utf-8", newline="") as f:
                text = f.read()
        if text != index_text(SCENES):
            problems.append("docs/specs/mockups/previews/README.md is out of date: "
                            "run python -X utf8 tools/make_mockups.py --index")
    except Exception as e:  # noqa: BLE001 - a broken generator is a problem to report, not a crash
        problems.append(f"tools/make_mockups.py: the scenes do not build: {type(e).__name__}: {e}")


def find_cuts(chrome, only):
    """Lists the texts of the language sheets that do not fit their place (mockup_languages.CUT_SCRIPT, in the browser)."""
    import json
    import mockup_languages
    from mockup_scenes import SCENES
    found = 0
    with tempfile.TemporaryDirectory(prefix="aztw-cuts-", ignore_cleanup_errors=True) as tmp:
        for scene in SCENES:
            if not (scene[0].startswith(mockup_languages.PREFIX) and only in scene[0]):
                continue
            source = os.path.join(tmp, scene[0] + ".html")
            with open(source, "w", encoding="utf-8", newline="") as f:
                f.write(fill(render_scene(scene)).replace("</body>", mockup_languages.CUT_SCRIPT + "</body>"))
            dom = subprocess.run([chrome, "--headless=new", "--disable-gpu", "--allow-file-access-from-files",
                                  f"--user-data-dir={os.path.join(tmp, 'profile')}", f"--window-size={W},{H + STRIP}",
                                  "--virtual-time-budget=3000", "--dump-dom", pathlib.Path(source).as_uri()],
                                 capture_output=True, check=True, timeout=180).stdout.decode("utf-8", "replace")
            match = re.search(r'data-cuts="([^"]*)"', dom)
            cuts = json.loads(html_module.unescape(match.group(1))) if match else ["the check did not run"]
            found += len(cuts)
            for cut in cuts:
                print(f"{scene[0]}  {cut}", flush=True)
    print(f"{found} texts that do not fit")
    return found


def screenshot(chrome, html, folder, name, height=H + STRIP):
    source = os.path.join(folder, name + ".html")
    with open(source, "w", encoding="utf-8", newline="\n") as f:
        f.write(html)
    png = os.path.join(folder, name + ".png")
    for attempt in (1, 2, 3):
        # a busy machine can leave a headless browser hanging: it is stopped and tried again with a fresh profile
        profile = os.path.join(folder, "profile-%d" % attempt)
        try:
            subprocess.run([chrome, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
                            "--allow-file-access-from-files", f"--user-data-dir={profile}",
                            f"--window-size={W},{height}", "--virtual-time-budget=3000", f"--screenshot={png}",
                            pathlib.Path(source).as_uri()],
                           stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=True, timeout=180)
            return png
        except subprocess.TimeoutExpired:
            if attempt == 3:
                raise
    return png


def main():
    from mockup_scenes import SCENES
    args = sys.argv[1:]
    if "--cuts" in args:
        sys.stdout.reconfigure(encoding="utf-8")
        only = next((a for a in args if a != "--cuts"), "")
        sys.exit(1 if find_cuts(find_browser(), only) else 0)
    os.makedirs(OUT, exist_ok=True)
    if "--html" in args:
        folder = args[args.index("--html") + 1]
        os.makedirs(folder, exist_ok=True)
        for scene in SCENES:
            with open(os.path.join(folder, scene[0] + ".html"), "w", encoding="utf-8", newline="\n") as f:
                f.write(fill(render_scene(scene)))
        print(f"{len(SCENES)} pages written to {folder}")
        return
    if "--index" not in args:
        only = args[0] if args else ""
        chrome = find_browser()
        # starting a browser is the slow part: the scenes of a style are drawn BATCH at a time and cut apart
        chosen = [scene for scene in SCENES if only in scene[0]]
        styles = {}
        for scene in chosen:
            styles.setdefault(scene_parts(scene)[0], []).append(scene)
        batches = [same[i:i + BATCH] for same in styles.values() for i in range(0, len(same), BATCH)]
        with tempfile.TemporaryDirectory(prefix="aztw-mockups-", ignore_cleanup_errors=True) as tmp:
            for number, batch in enumerate(batches):
                png = screenshot(chrome, fill(render_batch(batch)), tmp, f"batch-{number}", len(batch) * (H + STRIP))
                for index, scene in enumerate(batch):
                    webp = os.path.join(OUT, scene[0] + ".webp")
                    to_webp(png, webp, index)
                    print(f"{scene[0]}.webp  {os.path.getsize(webp) // 1024} KB", flush=True)
    with open(os.path.join(OUT, "README.md"), "w", encoding="utf-8", newline="\n") as f:
        f.write(index_text(SCENES))
    print(f"{len(SCENES)} scenes, index written to docs/specs/mockups/previews/README.md")


if __name__ == "__main__":
    main()
