"""Generates the animated tour of the interface, docs/specs/mockups/tour.gif: the design previews of the main views one
after the other, each under a title bar with its name and the place in the tour. Hard cuts: a cross-fade makes every
frame different and the file several times heavier.

Built only from the previews tools/make_mockups.py writes (no browser), with Pillow and the fonts the addon ships. Every
frame keeps the preview's own strip: *Design preview, not a screenshot* (ADR 0013). A GIF, because it plays everywhere
(GitHub, CurseForge); docs/curseforge/ gets the same file.

Usage:
    python -X utf8 tools/make_animation.py      after tools/make_mockups.py, before or after tools/make_curseforge.py

tools/check_docs.py calls check(): every view of the tour has its preview, and the two GIFs exist.
"""
import os
import shutil
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
PREVIEWS = os.path.join(ROOT, "docs", "specs", "mockups", "previews")
OUT = os.path.join(ROOT, "docs", "specs", "mockups", "tour.gif")
COPY = os.path.join(ROOT, "docs", "curseforge", "09-tour.gif")
FONTS = os.path.join(ROOT, "AzerothThreatwarden", "Media", "Fonts")

SCALE = 0.8          # 1200 x 754 previews drawn at 960 x 603
BAR = 40             # the title bar above each preview
HOLD = 2600          # ms a view stays

# (preview, title in the bar)
TOUR = [
    ("overview-nebula", "Azeroth Threatwarden at a glance"),
    ("monitor-values-nebula", "Threat monitor: every value with its category"),
    ("alert-danger-nebula", "An aggro warning in the Coach strip"),
    ("coach-tactic-warden", "Tactical advice with the ability you know"),
    ("plates-tactics-nebula", "Plateswarden: advice on every nameplate"),
    ("call-view-nebula", "Call icons for the mobs taken from the tank"),
    ("focus-window-nebula", "Dungeon Focus: the whole pull at a glance"),
    ("report-aggro-lost-nebula", "Why did we lose aggro?"),
    ("replay-values-nebula", "Replay the fight"),
    ("analytics-compare-aurora", "Compare fights against the same enemy"),
    ("monitor-values-warden", "Three themes, two colour-blind palettes, two languages"),
]
INK, DIM, BACK, ACCENT = (236, 232, 245), (150, 142, 170), (14, 10, 22), (255, 138, 76)


def font(name, size):
    from PIL import ImageFont
    return ImageFont.truetype(os.path.join(FONTS, name), size)


def frame(name, title, index):
    from PIL import Image, ImageDraw
    shot = Image.open(os.path.join(PREVIEWS, name + ".webp")).convert("RGB")
    w, h = round(shot.width * SCALE), round(shot.height * SCALE)
    out = Image.new("RGB", (w, h + BAR), BACK)
    out.paste(shot.resize((w, h), Image.LANCZOS), (0, BAR))
    draw = ImageDraw.Draw(out)
    draw.text((16, BAR // 2), title, font=font("Outfit-SemiBold.ttf", 18), fill=INK, anchor="lm")
    # the place in the tour: a dot per view, the current one in the accent
    for i in range(len(TOUR)):
        x = w - 16 - (len(TOUR) - 1 - i) * 14
        r = 4 if i == index else 3
        draw.ellipse((x - r, BAR // 2 - r, x + r, BAR // 2 + r), fill=ACCENT if i == index else DIM)
    return out


def check(problems):
    """Called by tools/check_docs.py (no Pillow needed)."""
    for name, _ in TOUR:
        if not os.path.isfile(os.path.join(PREVIEWS, name + ".webp")):
            problems.append(f"tools/make_animation.py: the tour shows {name}, which has no preview")
    for path in (OUT, COPY):
        if not os.path.isfile(path) or os.path.getsize(path) == 0:
            problems.append(f"{os.path.relpath(path, ROOT).replace(os.sep, '/')} is missing: run tools/make_animation.py")


def main():
    from PIL import Image
    frames = [frame(name, title, i) for i, (name, title) in enumerate(TOUR)]
    palette = [f.quantize(colors=256, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE) for f in frames]
    palette[0].save(OUT, save_all=True, append_images=palette[1:], duration=HOLD, loop=0, optimize=True, disposal=1)
    shutil.copyfile(OUT, COPY)
    print(f"tour.gif  {len(frames)} frames, {os.path.getsize(OUT) // 1024} KB")


if __name__ == "__main__":
    sys.exit(main())
