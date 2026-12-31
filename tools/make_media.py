"""Generates the textures of AzerothThreatwarden/Media/ (M1.6, docs/specs/ui-style.md sections 1, 3 and 5).

Adapted from Azeroth Accord (tools/make_media.py, itself adapted from Finland Dragon Credit Points), same owner,
GPL-3.0 (ADR 0012).

Every shape is WHITE with an alpha channel: the addon tints it with the colour of a theme token (SetVertexColor), so no
file belongs to a theme. All files are 32-bit uncompressed TGA with power-of-two sizes.

  rr_fill_4/8/12/18 64x64    filled rounded rectangle, 9-slice (margin = radius; 4 is the threat bar's)
  rr_ring_4/8/12/18 64x64    1 px ring of the same shape, 9-slice
  shadow            128x128  blurred rounded rectangle for the soft shadow under windows and cards, 9-slice
  glow_s, glow_l    128x128  blurred rounded rectangle for the neon glow (ADD blend), 9-slice
  pill              64x32    pill (half-circle ends), 9-slice on the left and right
  circle            64x64    filled circle
  blob_radial       128x128  radial fall-off for soft spots
  dash              8x8      4 px on, 4 px off: tiled horizontally for the dashed outline of an unknown threat bar
  icons             256x256  16 px cells (ICON_NAMES): chevron, check, cross, ..., the five state icons (different
                             shapes, ui-style 3.4 and 4.2), lock and unlock, tank, trends, predict, stale, ...; all drawn here
                             with Pillow shapes (no third-party artwork; docs/third-party.md; the dragon's head
                             is ported from Azeroth Accord, same owner, ADR 0012)
  call_icons        128x128  32 px cells, 4 per row (CALL_ICON_NAMES): the twelve call icons of the glossary (M18.3,
                             SPEC-10 §16.9), bold silhouettes drawn from code; flame, wave, leaf, bolt, bell, key,
                             feather, hammer, tower, horn, rose, snow
  direction         256x64   the two arcs of an enemy behind the camera (M22.3, SPEC-11 §11.4), one per 128x64 cell:
                             behind-careful a thin open arc, behind-may a thick one with a full dot under it; each arc
                             fills the top 40 rows of its cell (the frame shows it 160x40). Our own drawing
  logo_256, logo_64          the addon logo drawn for small sizes, from assets/logo-icon.jpg, cut to the square around the
                             shield so that it reads at 18-64 px (assets/logo-source.webp is the logo of the pages)
  nebula_dark_256, nebula_light_256
                             the NEBULA guild logos for the credits (assets/nebula-logo-dark.png / -light.png, used with
                             the guild's permission): 256 wide, aspect ratio kept by padding with transparency

  assets/logo-news.webp      not a texture: the logo without its dark backdrop, the picture behind the What's new popup
                             (news_logo, docs/specs/SPEC-13-whats-new-popup.md section 8). The previews draw it
  AzerothThreatwarden_News/Media/logo_news_256.tga
                             the same picture, 256x256, the texture of the popup's folder (M25.5): it is not in the addon's
                             Media/, the folder that loads on demand carries its own

Usage: python -I -X utf8 tools/make_media.py   (needs Pillow; rewrites the files; the committed result is what ships)
       python -I -X utf8 tools/make_media.py --news-logo   (only assets/logo-news.webp and the popup's texture)
The list of files and their slice margins is mirrored in AzerothThreatwarden/UI/Assets.lua, which
tools/check_addon.py compares with the folder.
"""
import math
import os
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "AzerothThreatwarden", "Media")
NEWS_OUT = os.path.join(ROOT, "AzerothThreatwarden_News", "Media")   # the folder loaded on demand has its own (ADR 0036)
SS = 4   # supersampling
# The square of assets/logo-icon.jpg (left, top, right, bottom) that the logo textures show: the picture without its empty
# margin, wide enough that a round mask cuts nothing that matters.
LOGO_CROP = (84, 60, 968, 944)
# The logo behind the What's new popup (SPEC-13 section 8): its size, the outline of the shield in points of the 1024 px
# source (what is inside it stays whole, the dark wood too), the light a pixel needs to start to show and to show whole
# outside it (smoke, runes and sparks), and the part of the radius after which the picture fades to nothing.
NEWS_LOGO_SIZE = 256
NEWS_SHIELD = [(224, 306), (512, 182), (801, 306), (790, 520), (752, 655), (680, 765), (512, 893), (350, 765),
               (275, 655), (235, 520)]
NEWS_LIGHT = (62, 132)
NEWS_FADE = 0.72


def white(mask):
    img = Image.new("RGBA", mask.size, (255, 255, 255, 0))
    img.putalpha(mask)
    return img


def rounded(size, radius, inset=0.0, ring=0.0):
    w, h = size
    big = Image.new("L", (w * SS, h * SS), 0)
    d = ImageDraw.Draw(big)
    box = [inset * SS, inset * SS, (w - inset) * SS - 1, (h - inset) * SS - 1]
    d.rounded_rectangle(box, radius=radius * SS, fill=255)
    if ring:
        inner = Image.new("L", big.size, 0)
        di = ImageDraw.Draw(inner)
        k = ring * SS
        di.rounded_rectangle([box[0] + k, box[1] + k, box[2] - k, box[3] - k], radius=max(0, (radius - ring)) * SS, fill=255)
        big = ImageChops.subtract(big, inner)
    return big.resize(size, Image.LANCZOS)


def blurred(size, radius, inset, blur):
    mask = rounded(size, radius, inset)
    return mask.filter(ImageFilter.GaussianBlur(blur))


def circle(size):
    big = Image.new("L", (size * SS, size * SS), 0)
    ImageDraw.Draw(big).ellipse([0, 0, size * SS - 1, size * SS - 1], fill=255)
    return big.resize((size, size), Image.LANCZOS)


def radial(size):
    img = Image.new("L", (size, size), 0)
    c = (size - 1) / 2
    px = img.load()
    for y in range(size):
        for x in range(size):
            d = (((x - c) ** 2 + (y - c) ** 2) ** 0.5) / c
            v = max(0.0, 1.0 - d)
            px[x, y] = int(255 * v * v * (3 - 2 * v))   # smoothstep
    return img


# --- icons: 16 px cells drawn at 8x ---------------------------------------------------------------------------------
CELL, ICON_SS = 16, 8
ICON_NAMES = ["chevron", "check", "cross", "dashed", "skull", "shield", "heal", "sword", "star", "gear", "arrow_up",
              "arrow_down", "lock", "eye", "dot", "plus",
              # M7-1: the rest of the sheet, one row of 16 each (mirrored in UI/Assets.lua)
              "info", "warn", "search", "filter", "copy", "trash", "edit", "calendar", "clock", "user", "users", "crown",
              "coin", "refresh", "download", "upload",
              "bell", "flag", "minus", "gem", "bag", "book", "link", "arrow_left",
              # Threatwarden (M1.6, docs/specs/ui-style.md 3.4)
              "state-safe", "state-warning", "state-danger", "state-unknown", "unlock", "tank", "trend-up",
              "trend-down", "trend-flat", "predict", "stale",
              # Threatwarden (M2.5, SPEC-03 §2.6): the assigned role of a row (the `tank` icon is who holds the mob)
              "role-tank", "role-healer", "role-dps",
              # Threatwarden (M3.4, SPEC-04 §3.1): the Coach's tip and the muted alerts
              "coach", "mute",
              # Threatwarden (M5.5, SPEC-05 §5.5): the controls of the replay
              "play", "pause", "step-back", "step-forward", "skip-back", "skip-forward",
              # Threatwarden (M7.3, SPEC-07 §2.3-§2.4): the pull bar of the Dungeon Focus and the pinned mob
              "pull", "pin",
              # Threatwarden (M14.5, SPEC-10 §6): the raid boss of a Plateswarden plate
              "dragon",
              # Threatwarden (M21.5, SPEC-11 §6.5): the state of a row of Vigilwarden's proximity panel, a family of circles
              # unlike the four state icons of the threat
              "near-far", "near-careful", "near-may", "near-unknown",
              # Threatwarden (M24.6, SPEC-12 §2.4): the schools of the pool alert: a sun, a flame, a leaf, a snowflake, a
              # crescent, a four-point spark and, for several schools at once, a circle cut into wedges
              "school-holy", "school-fire", "school-nature", "school-frost", "school-shadow", "school-arcane",
              "school-mixed",
              # Threatwarden (M18.9, SPEC-10 §7.1): the symbols of a Plateswarden cast bar beside the lock: it can be
              # interrupted, every tool for it is on cooldown, not known
              "hand", "stopwatch", "question", "state-ward"]

# The dragon's head in profile, facing right, on a grid of 24: ported from Azeroth Accord (tools/make_icons.py, the own
# glyph "dragon" of OWN_GLYPHS, "it stands for raids", owner, 2026-11-30), same owner, GPL-3.0 (ADR 0012). "shape" is
# the silhouette, "holes" are cut out of it. Drawn here filled, scaled to the 16 px grid of the sheet.
DRAGON_SHAPE = [(3.0, 21.5), (4.6, 16.2), (3.2, 13.8), (5.6, 13.2), (4.4, 10.2), (7.0, 10.0), (2.4, 3.2), (8.2, 6.2),
                (9.0, 2.0), (11.6, 6.4), (14.4, 6.6), (17.2, 8.6), (21.6, 10.0), (22.2, 12.2), (20.2, 13.2),
                (19.0, 12.4), (18.0, 13.8), (16.8, 12.6), (14.2, 13.2), (16.6, 15.6), (20.6, 15.2), (19.0, 17.8),
                (14.6, 18.2), (11.8, 17.4), (11.0, 21.5)]
DRAGON_HOLES = [[(11.2, 9.0), (14.4, 9.4), (12.4, 10.8)]]


def draw_icon(name):
    s = CELL * ICON_SS
    img = Image.new("L", (s, s), 0)
    d = ImageDraw.Draw(img)
    u = ICON_SS
    w = int(1.6 * u)
    def pt(x, y):
        return (x * u, y * u)
    if name == "chevron":
        d.line([pt(6, 3), pt(11, 8), pt(6, 13)], fill=255, width=w, joint="curve")
    elif name == "check":
        d.line([pt(3, 8.5), pt(6.5, 12), pt(13, 4.5)], fill=255, width=w, joint="curve")
    elif name == "cross":
        d.line([pt(3.5, 3.5), pt(12.5, 12.5)], fill=255, width=w)
        d.line([pt(12.5, 3.5), pt(3.5, 12.5)], fill=255, width=w)
    elif name == "dashed":
        for k in range(8):
            d.arc([pt(2, 2), pt(14, 14)], start=k * 45, end=k * 45 + 24, fill=255, width=w)
    elif name == "skull":
        d.ellipse([pt(3, 2), pt(13, 11.5)], fill=255)
        d.rectangle([pt(5.5, 9), pt(10.5, 14)], fill=255)
        d.ellipse([pt(4.8, 6), pt(7.2, 8.6)], fill=0)
        d.ellipse([pt(8.8, 6), pt(11.2, 8.6)], fill=0)
        for x in (7, 9):
            d.line([pt(x, 11.5), pt(x, 14)], fill=0, width=int(0.7 * u))
    elif name == "shield":
        d.polygon([pt(8, 1.5), pt(13.5, 3.5), pt(13, 9), pt(8, 14.5), pt(3, 9), pt(2.5, 3.5)], fill=255)
    elif name == "heal":
        d.rectangle([pt(6.2, 2), pt(9.8, 14)], fill=255)
        d.rectangle([pt(2, 6.2), pt(14, 9.8)], fill=255)
    elif name == "sword":
        d.line([pt(3, 13), pt(12.5, 3.5)], fill=255, width=int(2.0 * u))
        d.line([pt(4.5, 8), pt(8, 11.5)], fill=255, width=w)
        d.polygon([pt(12, 2), pt(14.5, 1.5), pt(14, 4)], fill=255)
    elif name == "star":
        pts = []
        for k in range(10):
            r = 7 if k % 2 == 0 else 3
            a = -math.pi / 2 + k * math.pi / 5
            pts.append(pt(8 + r * math.cos(a), 8.3 + r * math.sin(a)))
        d.polygon(pts, fill=255)
    elif name == "gear":
        d.ellipse([pt(3.5, 3.5), pt(12.5, 12.5)], fill=255)
        for k in range(8):
            a = k * math.pi / 4
            cx, cy = 8 + 5.6 * math.cos(a), 8 + 5.6 * math.sin(a)
            d.ellipse([pt(cx - 1.3, cy - 1.3), pt(cx + 1.3, cy + 1.3)], fill=255)
        d.ellipse([pt(6, 6), pt(10, 10)], fill=0)
    elif name == "arrow_up":
        d.line([pt(8, 13), pt(8, 3.5)], fill=255, width=w)
        d.line([pt(4, 7), pt(8, 3), pt(12, 7)], fill=255, width=w, joint="curve")
    elif name == "arrow_down":
        d.line([pt(8, 3), pt(8, 12.5)], fill=255, width=w)
        d.line([pt(4, 9), pt(8, 13), pt(12, 9)], fill=255, width=w, joint="curve")
    elif name == "lock":
        d.rounded_rectangle([pt(3.5, 7), pt(12.5, 14)], radius=u, fill=255)
        d.arc([pt(5, 2), pt(11, 10)], start=180, end=360, fill=255, width=w)
        d.line([pt(5, 6), pt(5, 8)], fill=255, width=w)
        d.line([pt(11, 6), pt(11, 8)], fill=255, width=w)
    elif name == "eye":
        d.ellipse([pt(1.5, 4), pt(14.5, 12)], fill=255)
        d.ellipse([pt(5.5, 5), pt(10.5, 11)], fill=0)
        d.ellipse([pt(6.8, 6.3), pt(9.2, 8.7)], fill=255)
    elif name == "dot":
        d.ellipse([pt(5, 5), pt(11, 11)], fill=255)
    elif name == "plus":
        d.line([pt(8, 3), pt(8, 13)], fill=255, width=w)
        d.line([pt(3, 8), pt(13, 8)], fill=255, width=w)
    elif name == "info":
        d.ellipse([pt(2, 2), pt(14, 14)], outline=255, width=w)
        d.line([pt(8, 7), pt(8, 11.5)], fill=255, width=w)
        d.ellipse([pt(7.1, 4.1), pt(8.9, 5.9)], fill=255)
    elif name == "warn":
        d.polygon([pt(8, 1.8), pt(14.5, 13.5), pt(1.5, 13.5)], fill=255)
        d.line([pt(8, 6), pt(8, 9.6)], fill=0, width=int(1.5 * u))
        d.ellipse([pt(7.2, 10.6), pt(8.8, 12.2)], fill=0)
    elif name == "search":
        d.ellipse([pt(2, 2), pt(10.5, 10.5)], outline=255, width=w)
        d.line([pt(9.6, 9.6), pt(14, 14)], fill=255, width=int(1.9 * u))
    elif name == "filter":
        d.polygon([pt(2, 3), pt(14, 3), pt(9.6, 8.4), pt(9.6, 13.5), pt(6.4, 12), pt(6.4, 8.4)], fill=255)
    elif name == "copy":
        d.rounded_rectangle([pt(5.5, 2), pt(13.5, 10.5)], radius=u, outline=255, width=w)
        d.rounded_rectangle([pt(2.5, 5), pt(10.5, 14)], radius=u, fill=0)
        d.rounded_rectangle([pt(2.5, 5), pt(10.5, 14)], radius=u, outline=255, width=w)
    elif name == "trash":
        d.line([pt(2.5, 4), pt(13.5, 4)], fill=255, width=w)
        d.line([pt(6, 4), pt(6, 2.4), pt(10, 2.4), pt(10, 4)], fill=255, width=w, joint="curve")
        d.polygon([pt(3.8, 5.2), pt(12.2, 5.2), pt(11.4, 14), pt(4.6, 14)], fill=255)
        for x in (6.6, 9.4):
            d.line([pt(x, 7), pt(x, 12)], fill=0, width=int(0.8 * u))
    elif name == "edit":
        d.polygon([pt(2.5, 13.5), pt(3.2, 10), pt(11, 2.2), pt(13.8, 5), pt(6, 12.8)], fill=255)
        d.line([pt(9.6, 3.8), pt(12.2, 6.4)], fill=0, width=int(0.8 * u))
    elif name == "calendar":
        d.rounded_rectangle([pt(2, 3.5), pt(14, 14)], radius=int(1.4 * u), outline=255, width=w)
        d.line([pt(2, 7), pt(14, 7)], fill=255, width=w)
        d.line([pt(5, 1.8), pt(5, 4.6)], fill=255, width=w)
        d.line([pt(11, 1.8), pt(11, 4.6)], fill=255, width=w)
    elif name == "clock":
        d.ellipse([pt(2, 2), pt(14, 14)], outline=255, width=w)
        d.line([pt(8, 4.5), pt(8, 8), pt(10.8, 9.6)], fill=255, width=w, joint="curve")
    elif name == "user":
        d.ellipse([pt(5, 2), pt(11, 8)], fill=255)
        d.pieslice([pt(2.5, 9), pt(13.5, 20)], start=180, end=360, fill=255)
    elif name == "users":
        d.ellipse([pt(2.8, 3), pt(7.8, 8)], fill=255)
        d.pieslice([pt(1.2, 9), pt(9.4, 17.2)], start=180, end=360, fill=255)
        d.ellipse([pt(9, 3.6), pt(13.4, 8)], fill=255)
        d.pieslice([pt(8.6, 9.4), pt(15.4, 16.2)], start=180, end=360, fill=255)
    elif name == "crown":
        d.polygon([pt(1.8, 12.5), pt(1.8, 4.6), pt(5.4, 8.2), pt(8, 3), pt(10.6, 8.2), pt(14.2, 4.6), pt(14.2, 12.5)], fill=255)
    elif name == "coin":
        d.ellipse([pt(1.8, 1.8), pt(14.2, 14.2)], outline=255, width=w)
        d.line([pt(8, 4.8), pt(8, 11.2)], fill=255, width=w)
        d.line([pt(5.6, 8), pt(10.4, 8)], fill=255, width=w)
    elif name == "refresh":
        d.arc([pt(2.6, 2.6), pt(13.4, 13.4)], start=40, end=320, fill=255, width=w)
        d.polygon([pt(13.6, 2.2), pt(13.6, 7.4), pt(8.6, 6.2)], fill=255)
    elif name == "download":
        d.line([pt(8, 2.5), pt(8, 10.5)], fill=255, width=w)
        d.line([pt(4.6, 7.4), pt(8, 10.8), pt(11.4, 7.4)], fill=255, width=w, joint="curve")
        d.line([pt(3, 13.5), pt(13, 13.5)], fill=255, width=w)
    elif name == "upload":
        d.line([pt(8, 11), pt(8, 3)], fill=255, width=w)
        d.line([pt(4.6, 6.2), pt(8, 2.8), pt(11.4, 6.2)], fill=255, width=w, joint="curve")
        d.line([pt(3, 13.5), pt(13, 13.5)], fill=255, width=w)
    elif name == "bell":
        d.pieslice([pt(3.4, 2), pt(12.6, 12)], start=180, end=360, fill=255)
        d.polygon([pt(3.4, 7), pt(12.6, 7), pt(14, 12), pt(2, 12)], fill=255)
        d.ellipse([pt(6.4, 12), pt(9.6, 14.8)], fill=255)
    elif name == "flag":
        d.line([pt(3.8, 1.8), pt(3.8, 14.5)], fill=255, width=w)
        d.polygon([pt(4, 2.5), pt(13.5, 2.5), pt(11, 6.2), pt(13.5, 9.8), pt(4, 9.8)], fill=255)
    elif name == "minus":
        d.line([pt(3, 8), pt(13, 8)], fill=255, width=w)
    elif name == "gem":
        d.polygon([pt(1.8, 6), pt(4.8, 2.4), pt(11.2, 2.4), pt(14.2, 6), pt(8, 14)], fill=255)
        d.line([pt(1.8, 6), pt(14.2, 6)], fill=0, width=int(0.7 * u))
    elif name == "bag":
        d.rounded_rectangle([pt(3, 6), pt(13, 14.2)], radius=int(1.6 * u), fill=255)
        d.arc([pt(5.2, 1.8), pt(10.8, 9.6)], start=180, end=360, fill=255, width=w)
    elif name == "book":
        d.rounded_rectangle([pt(2.4, 2.8), pt(13.6, 13.2)], radius=int(1.2 * u), outline=255, width=w)
        d.line([pt(8, 3), pt(8, 13)], fill=255, width=w)
    elif name == "link":
        d.rounded_rectangle([pt(1.6, 5.8), pt(9, 10.2)], radius=int(2.2 * u), outline=255, width=w)
        d.rounded_rectangle([pt(7, 5.8), pt(14.4, 10.2)], radius=int(2.2 * u), outline=255, width=w)
    elif name == "arrow_left":
        d.line([pt(13, 8), pt(3.5, 8)], fill=255, width=w)
        d.line([pt(7.5, 4), pt(3.5, 8), pt(7.5, 12)], fill=255, width=w, joint="curve")
    elif name == "state-safe":     # a shield with a tick
        d.polygon([pt(8, 0.8), pt(14.6, 3.2), pt(14, 9.4), pt(8, 15.4), pt(2, 9.4), pt(1.4, 3.2)], fill=255)
        d.line([pt(4.8, 7.8), pt(7.1, 10.2), pt(11.4, 5.4)], fill=0, width=int(1.9 * u), joint="curve")
    elif name == "state-warning":  # a triangle with one exclamation mark
        d.polygon([pt(8, 0.8), pt(15.6, 14.6), pt(0.4, 14.6)], fill=255)
        d.line([pt(8, 5.4), pt(8, 9.8)], fill=0, width=int(2.0 * u))
        d.ellipse([pt(6.9, 11.1), pt(9.1, 13.3)], fill=0)
    elif name == "state-danger":   # an octagon with two exclamation marks
        d.polygon([pt(4.9, 0.6), pt(11.1, 0.6), pt(15.4, 4.9), pt(15.4, 11.1), pt(11.1, 15.4), pt(4.9, 15.4),
                   pt(0.6, 11.1), pt(0.6, 4.9)], fill=255)
        for x in (5.6, 10.4):
            d.line([pt(x, 3.6), pt(x, 9.2)], fill=0, width=int(2.0 * u))
            d.ellipse([pt(x - 1.1, 10.6), pt(x + 1.1, 12.8)], fill=0)
    elif name == "state-ward":     # a horseshoe magnet: the mob is held to the tank (M18.14)
        d.pieslice([pt(1.6, 1.0), pt(14.4, 13.8)], start=180, end=360, fill=255)
        d.rectangle([pt(1.6, 7.4), pt(14.4, 15.2)], fill=255)
        d.ellipse([pt(5.8, 5.2), pt(10.2, 9.6)], fill=0)
        d.rectangle([pt(5.8, 7.4), pt(10.2, 16)], fill=0)
        d.rectangle([pt(0, 10.8), pt(16, 12.2)], fill=0)
    elif name == "state-unknown":  # a hollow circle with a question mark (the other three states are solid)
        d.ellipse([pt(0.6, 0.6), pt(15.4, 15.4)], outline=255, width=int(1.5 * u))
        d.arc([pt(5.1, 3.4), pt(10.9, 8.8)], start=180, end=60, fill=255, width=int(1.8 * u))
        d.line([pt(9.5, 8.0), pt(8, 9.2), pt(8, 10.2)], fill=255, width=int(1.8 * u), joint="curve")
        d.ellipse([pt(7.0, 11.0), pt(9.0, 13.0)], fill=255)
    elif name == "unlock":
        d.rounded_rectangle([pt(3.5, 7), pt(12.5, 14)], radius=u, fill=255)
        d.arc([pt(8.6, 1.6), pt(14.6, 9.6)], start=180, end=360, fill=255, width=w)
        d.line([pt(9.4, 5.6), pt(9.4, 7.5)], fill=255, width=w)
    elif name == "tank":           # a shield split in the middle, with a rim
        d.polygon([pt(8, 1.2), pt(14, 3.4), pt(13.4, 9.4), pt(8, 15), pt(2.6, 9.4), pt(2, 3.4)], outline=255, width=w)
        d.polygon([pt(8, 3.6), pt(11.8, 5), pt(11.4, 8.8), pt(8, 12.4)], fill=255)
    elif name == "trend-up":
        d.line([pt(2, 12.5), pt(6.5, 8), pt(8.8, 10.2), pt(13.2, 4.6)], fill=255, width=w, joint="curve")
        d.line([pt(9, 3.8), pt(13.8, 3.8), pt(13.8, 8.6)], fill=255, width=w, joint="curve")
    elif name == "trend-down":
        d.line([pt(2, 3.5), pt(6.5, 8), pt(8.8, 5.8), pt(13.2, 11.4)], fill=255, width=w, joint="curve")
        d.line([pt(9, 12.2), pt(13.8, 12.2), pt(13.8, 7.4)], fill=255, width=w, joint="curve")
    elif name == "trend-flat":
        d.line([pt(2, 8), pt(13, 8)], fill=255, width=w)
        d.line([pt(9.5, 4.5), pt(13.5, 8), pt(9.5, 11.5)], fill=255, width=w, joint="curve")
    elif name == "predict":        # two dots, then a head: where it is going
        d.ellipse([pt(1.2, 6.8), pt(3.6, 9.2)], fill=255)
        d.ellipse([pt(5.2, 6.8), pt(7.6, 9.2)], fill=255)
        d.polygon([pt(9.2, 3.6), pt(15, 8), pt(9.2, 12.4)], fill=255)
    elif name == "stale":          # a clock with a broken rim
        for k in range(6):
            d.arc([pt(1.6, 1.6), pt(14.4, 14.4)], start=k * 60 + 8, end=k * 60 + 44, fill=255, width=w)
        d.line([pt(8, 4.5), pt(8, 8), pt(10.8, 9.6)], fill=255, width=w, joint="curve")
    elif name == "role-tank":      # a plain solid shield (`tank`, split, is who holds the mob)
        d.polygon([pt(8, 1.4), pt(14, 3.6), pt(13.4, 9.4), pt(8, 14.8), pt(2.6, 9.4), pt(2, 3.6)], fill=255)
    elif name == "role-healer":    # a cross
        d.rectangle([pt(6, 1.8), pt(10, 14.2)], fill=255)
        d.rectangle([pt(1.8, 6), pt(14.2, 10)], fill=255)
    elif name == "coach":          # a speech bubble with a dot
        d.rounded_rectangle([pt(1.6, 2.2), pt(14.4, 11.6)], radius=int(2.6 * u), outline=255, width=w)
        d.polygon([pt(4.2, 11), pt(8.2, 11), pt(3.4, 15)], fill=255)
        d.ellipse([pt(6.4, 5.3), pt(9.6, 8.5)], fill=255)
    elif name == "mute":           # a bell struck through
        d.pieslice([pt(3.4, 2), pt(12.6, 12)], start=180, end=360, fill=255)
        d.polygon([pt(3.4, 7), pt(12.6, 7), pt(14, 12), pt(2, 12)], fill=255)
        d.ellipse([pt(6.4, 12), pt(9.6, 14.8)], fill=255)
        d.line([pt(2.4, 1.6), pt(14, 14)], fill=0, width=int(3.4 * u))
        d.line([pt(1.6, 2.4), pt(13.2, 14.8)], fill=255, width=w)
    elif name == "play":           # a filled triangle
        d.polygon([pt(4, 2.4), pt(13.8, 8), pt(4, 13.6)], fill=255)
    elif name == "pause":          # two bars
        d.rectangle([pt(3.8, 2.8), pt(6.6, 13.2)], fill=255)
        d.rectangle([pt(9.4, 2.8), pt(12.2, 13.2)], fill=255)
    elif name in ("step-back", "step-forward"):     # an open arrowhead: one recorded moment
        points = [(10.6, 3), (5, 8), (10.6, 13)]
        if name == "step-forward":
            points = [(16 - x, y) for x, y in points]
        d.line([pt(*p) for p in points], fill=255, width=int(2.4 * u), joint="curve")
    elif name in ("skip-back", "skip-forward"):     # a bar and a filled triangle: the start or the end
        bar, tri = (2.8, 5.2), [(13.4, 2.8), (6.2, 8), (13.4, 13.2)]
        if name == "skip-forward":
            bar, tri = (10.8, 13.2), [(16 - x, y) for x, y in tri]
        d.rectangle([pt(bar[0], 2.8), pt(bar[1], 13.2)], fill=255)
        d.polygon([pt(*p) for p in tri], fill=255)
    elif name == "pull":           # three mob heads side by side
        for x, y, r in ((3.6, 9.6, 2.9), (8, 6.4, 3.4), (12.4, 9.6, 2.9)):
            d.ellipse([pt(x - r, y - r), pt(x + r, y + r)], fill=255)
            for dx in (-1.0, 1.0):
                d.ellipse([pt(x + dx - 0.6, y - 0.9), pt(x + dx + 0.6, y + 0.3)], fill=0)
    elif name == "pin":            # a drawing pin
        d.polygon([pt(5, 2), pt(11, 2), pt(10, 6.6), pt(12.6, 9.4), pt(3.4, 9.4), pt(6, 6.6)], fill=255)
        d.line([pt(8, 9.4), pt(8, 14.6)], fill=255, width=w)
    elif name == "dragon":         # a dragon's head in profile (from Azeroth Accord, see DRAGON_SHAPE)
        d.polygon([pt(x * 16 / 24, y * 16 / 24) for x, y in DRAGON_SHAPE], fill=255)
        for hole in DRAGON_HOLES:
            d.polygon([pt(x * 16 / 24, y * 16 / 24) for x, y in hole], fill=0)
    elif name == "near-far":       # a ring with a small dot
        d.ellipse([pt(2, 2), pt(14, 14)], outline=255, width=int(1.7 * u))
        d.ellipse([pt(6.2, 6.2), pt(9.8, 9.8)], fill=255)
    elif name == "near-careful":   # a ring half full
        d.ellipse([pt(2, 2), pt(14, 14)], outline=255, width=int(1.9 * u))
        d.pieslice([pt(2, 2), pt(14, 14)], start=0, end=180, fill=255)
    elif name == "near-may":       # a full disc with a chevron cut out
        d.ellipse([pt(1, 1), pt(15, 15)], fill=255)
        d.polygon([pt(4.1, 6.3), pt(4.1, 9.2), pt(8, 12.8), pt(11.9, 9.2), pt(11.9, 6.3), pt(8, 9.9)], fill=0)
    elif name == "near-unknown":   # a dashed ring with a question mark
        for k in range(8):
            d.arc([pt(1.2, 1.2), pt(14.8, 14.8)], start=k * 45 + 4, end=k * 45 + 33, fill=255, width=int(1.4 * u))
        d.arc([pt(5.6, 4.2), pt(10.4, 8.8)], start=180, end=60, fill=255, width=int(1.6 * u))
        d.line([pt(9.2, 8.2), pt(8, 9.1), pt(8, 10)], fill=255, width=int(1.6 * u), joint="curve")
        d.ellipse([pt(7.1, 10.8), pt(8.9, 12.6)], fill=255)
    elif name == "school-holy":    # a sun: a disc and eight rays
        d.ellipse([pt(5, 5), pt(11, 11)], fill=255)
        for k in range(8):
            a = k * math.pi / 4
            d.line([pt(8 + 4.8 * math.cos(a), 8 + 4.8 * math.sin(a)), pt(8 + 7.2 * math.cos(a), 8 + 7.2 * math.sin(a))],
                   fill=255, width=int(1.5 * u))
    elif name == "school-fire":    # a flame with a tongue to one side and a smaller one cut out of it
        outer = bezier((8.6, 1), (8.4, 5), (13.6, 6.5), (13.2, 10.6)) + bezier((13.2, 10.6), (12.8, 16.4), (3.4, 16.4), (2.8, 10.6))
        outer += bezier((2.8, 10.6), (2.4, 7.6), (4.2, 5.6), (5.4, 4.6)) + bezier((5.4, 4.6), (5.4, 6.6), (6, 7.6), (7, 8))
        outer += bezier((7, 8), (6.4, 5.4), (6.8, 3), (8.6, 1))
        d.polygon([pt(*p) for p in outer], fill=255)
        inner = bezier((8.4, 8.6), (9.8, 10.4), (11, 11), (10.4, 12.8)) + bezier((10.4, 12.8), (9.4, 15), (5.6, 14.6), (5.8, 12.2))
        inner += bezier((5.8, 12.2), (6, 10.8), (8.2, 10.8), (8.4, 8.6))
        d.polygon([pt(*p) for p in inner], fill=0)
    elif name == "school-nature":  # a leaf, its point up to the right, with the midrib cut out and a stalk
        leaf = bezier((14.2, 1.8), (14.6, 9), (11, 13.6), (4, 12)) + bezier((4, 12), (2.4, 5), (7, 1.4), (14.2, 1.8))
        d.polygon([pt(*p) for p in leaf], fill=255)
        d.line([pt(12, 4), pt(5.4, 10.6)], fill=0, width=int(1.0 * u))
        d.line([pt(4.6, 11.4), pt(2, 14.2)], fill=255, width=int(1.6 * u))
    elif name == "school-frost":   # a snowflake: three axes, each arm with a small fork
        for k in range(6):
            a = -math.pi / 2 + k * math.pi / 3
            tip = (8 + 7 * math.cos(a), 8 + 7 * math.sin(a))
            d.line([pt(8, 8), pt(*tip)], fill=255, width=int(1.3 * u))
            fork = (8 + 4.2 * math.cos(a), 8 + 4.2 * math.sin(a))
            for side in (-1, 1):
                b = a + side * math.radians(48)
                d.line([pt(*fork), pt(fork[0] + 2.4 * math.cos(b), fork[1] + 2.4 * math.sin(b))], fill=255,
                       width=int(1.1 * u))
    elif name == "school-shadow":  # a crescent: a disc with another cut out of it
        d.ellipse([pt(1.8, 1.8), pt(14.2, 14.2)], fill=255)
        d.ellipse([pt(6.2, -0.4), pt(17.0, 10.4)], fill=0)
    elif name == "school-arcane":  # a four-point spark and a small one beside it
        def spark(cx, cy, r, waist):
            pts = []
            for k in range(8):
                radius = r if k % 2 == 0 else waist
                a = -math.pi / 2 + k * math.pi / 4
                pts.append(pt(cx + radius * math.cos(a), cy + radius * math.sin(a)))
            d.polygon(pts, fill=255)
        spark(6.8, 8.8, 6.8, 1.9)
        spark(12.6, 3.4, 3.2, 0.9)
    elif name == "school-mixed":   # a circle cut into three wedges
        for k in range(3):
            d.pieslice([pt(1.6, 1.6), pt(14.4, 14.4)], start=k * 120 - 90 + 9, end=k * 120 - 90 + 111, fill=255)
        d.ellipse([pt(6.4, 6.4), pt(9.6, 9.6)], fill=0)
    elif name == "hand":           # an open hand: the palm, four fingers and the thumb
        d.rounded_rectangle([pt(4, 7.8), pt(12.8, 15)], radius=int(2.6 * u), fill=255)
        for x0, y0, x1, y1, f in ((4.9, 3.8, 5.0, 10, 1.7), (7.4, 1.6, 7.4, 10, 1.7), (9.9, 2.2, 9.8, 10, 1.7),
                                  (12.4, 4.6, 12.0, 11, 1.6), (1.6, 8.2, 5.4, 12.8, 1.9)):
            d.line([pt(x0, y0), pt(x1, y1)], fill=255, width=int(f * u))
            for x, y in ((x0, y0), (x1, y1)):
                d.ellipse([pt(x - f / 2, y - f / 2), pt(x + f / 2, y + f / 2)], fill=255)
    elif name == "stopwatch":      # a ring with a crown and a side button, unlike the clock
        d.ellipse([pt(2.2, 3.4), pt(13.8, 15)], outline=255, width=int(1.8 * u))
        d.rectangle([pt(6, 0.6), pt(10, 2.3)], fill=255)
        d.rectangle([pt(7.2, 1.8), pt(8.8, 4.2)], fill=255)
        d.line([pt(12.2, 3), pt(13.9, 4.7)], fill=255, width=int(1.7 * u))
        d.line([pt(8, 9.4), pt(8, 6.2)], fill=255, width=int(1.8 * u))
        d.ellipse([pt(6.9, 8.1), pt(9.1, 10.3)], fill=255)
    elif name == "question":       # a plain question mark: the ring of state-unknown does not read at 12 points
        d.arc([pt(3.6, 1.2), pt(12.4, 9.6)], start=180, end=62, fill=255, width=int(2.4 * u))
        d.line([pt(9.9, 8.2), pt(8, 9.6), pt(8, 11.2)], fill=255, width=int(2.4 * u), joint="curve")
        d.ellipse([pt(6.6, 12.4), pt(9.4, 15.2)], fill=255)
    elif name == "role-dps":       # a sword, point up to the right
        d.line([pt(4.2, 11.8), pt(13.4, 2.6)], fill=255, width=int(2.2 * u))
        d.line([pt(3, 7.8), pt(8.2, 13)], fill=255, width=w)
        d.line([pt(2.4, 13.6), pt(4.8, 11.2)], fill=255, width=w)
    return img.resize((CELL, CELL), Image.LANCZOS)


# --- the call icons of M18 (SPEC-10 §16.9): 32 px cells of their own sheet --------------------------------------------
# The glossary, in its order: the same ids, in the same order, as CallIcons.ORDER (Data/CallIcons.lua) and
# Assets.callIcons (UI/Assets.lua); Tests/test_assets.lua compares the three. Original silhouettes drawn here from
# code, on a grid of 32 units, 4 per row; nothing is copied from the game or from another addon, and none is the shape
# of a raid target marker or of a classification icon of the plates (the preview `call-icons` shows them side by side).
# They are bold on purpose: a plate shows them at 14 points and the Dungeon Focus at 12.
CALL_CELL, CALL_SS, CALL_PER_ROW, CALL_SHEET = 32, 8, 4, 128
CALL_ICON_NAMES = ["flame", "wave", "leaf", "bolt", "bell", "key", "feather", "hammer", "tower", "horn", "rose", "snow"]


def bezier(*points, steps=24):
    """The points of a Bezier curve of any degree (de Casteljau), the two ends included."""
    out = []
    for i in range(steps + 1):
        t = i / steps
        level = list(points)
        while len(level) > 1:
            level = [((1 - t) * a[0] + t * b[0], (1 - t) * a[1] + t * b[1]) for a, b in zip(level, level[1:])]
        out.append(level[0])
    return out


def draw_call_icon(name):
    s = CALL_CELL * CALL_SS
    img = Image.new("L", (s, s), 0)
    d = ImageDraw.Draw(img)
    u = CALL_SS

    def pt(x, y):
        return (x * u, y * u)

    def shape(points, fill=255):
        d.polygon([pt(x, y) for x, y in points], fill=fill)

    def disc(x, y, r, fill=255):
        d.ellipse([pt(x - r, y - r), pt(x + r, y + r)], fill=fill)

    def stroke(points, width, fill=255):   # a line with round joints and ends
        d.line([pt(x, y) for x, y in points], fill=fill, width=int(width * u), joint="curve")
        for x, y in (points[0], points[-1]):
            disc(x, y, width / 2, fill)

    if name == "flame":        # a flame leaning right, with a small second tongue and a drop-shaped hollow
        shape(bezier((18, 1.5), (19, 9), (28, 12), (27, 20.5)) + bezier((27, 20.5), (26, 27), (21.5, 30.5), (16, 30.5))
              + bezier((16, 30.5), (10, 30.5), (5, 27), (5, 20.5)) + bezier((5, 20.5), (5, 15), (8, 12.5), (7.5, 7.5))
              + bezier((7.5, 7.5), (11.5, 9.5), (12.5, 13), (12.5, 15.5)) + bezier((12.5, 15.5), (17, 12), (15, 6), (18, 1.5)))
        shape(bezier((16.5, 17.5), (18, 21), (21, 22), (20.5, 25)) + bezier((20.5, 25), (20, 29), (12, 29), (11.5, 25))
              + bezier((11.5, 25), (11.5, 22), (15.5, 21), (16.5, 17.5)), fill=0)
    elif name == "wave":       # two thick waves, one over the other
        for top in (9.5, 22.0):
            stroke(bezier((3.5, top + 2), (8, top - 6), (12, top - 6), (16, top))
                   + bezier((16, top), (20, top + 6), (24, top + 6), (28.5, top - 2)), 5.4)
    elif name == "leaf":       # a broad leaf, its point up to the left: a slit midrib, two veins and a curved stalk
        shape(bezier((2.5, 2.5), (22, 1), (32, 12), (24, 24)) + bezier((24, 24), (12, 32), (1, 22), (2.5, 2.5)))
        stroke([(8, 8), (23, 23)], 2.2, fill=0)
        stroke([(15, 15), (15.5, 7.5)], 2.2, fill=0)
        stroke([(15, 15), (7.5, 15.5)], 2.2, fill=0)
        stroke(bezier((22.5, 22.5), (25, 25), (26.5, 27), (29, 29)), 3.2)
    elif name == "bolt":       # a lightning bolt
        shape([(17.5, 1.5), (29, 1.5), (20.5, 12), (27.5, 12), (7, 30.5), (13, 17.5), (5, 17.5)])
    elif name == "bell":       # a hanging bell with its loop on top and its clapper under it
        d.arc([pt(12, 1), pt(20, 9)], start=0, end=360, fill=255, width=int(2.8 * u))
        shape(bezier((16, 6.5), (27, 7), (22.5, 18), (30, 22.5)) + [(30, 25), (2, 25), (2, 22.5)]
              + bezier((2, 22.5), (9.5, 18), (5, 7), (16, 6.5)))
        disc(16, 27.8, 3.3)
    elif name == "key":        # a ring at the top left, the shaft down to the right and two teeth
        disc(9.5, 9.5, 8)
        disc(9.5, 9.5, 3.4, fill=0)
        stroke([(14, 14), (27.5, 27.5)], 4.6)
        stroke([(20.5, 20.5), (16, 25)], 4.2)
        stroke([(26.5, 26.5), (22.5, 29.5)], 4.2)
    elif name == "feather":    # a long plume up to the right, two notches in its vane and the bare quill below
        shape(bezier((30.5, 1.5), (18, 1), (5, 11), (7.5, 22)) + bezier((7.5, 22), (9, 24), (10, 24.5), (11, 25))
              + bezier((11, 25), (23, 27), (31, 14), (30.5, 1.5)))
        shape([(5.5, 11.5), (17.5, 15.5), (6.5, 17.5)], fill=0)
        shape([(30, 17.5), (19, 15), (27, 24)], fill=0)
        stroke([(25, 7), (10, 22)], 1.8, fill=0)
        stroke([(11, 21), (3, 29.5)], 3.0)
    elif name == "hammer":     # a heavy head across the top right, the handle down to the left
        shape([(13.5, 7.5), (20.5, 0.8), (31.2, 11.5), (24.5, 18.5)])
        stroke([(19, 13), (4.5, 27.5)], 5.0)
    elif name == "tower":      # a narrow turret: three square merlons, a wider top and a door
        for x in (6, 13.5, 21):
            d.rectangle([pt(x, 1.5), pt(x + 5, 8)], fill=255)
        d.rectangle([pt(6, 7), pt(26, 12)], fill=255)
        shape([(9, 12), (23, 12), (24.5, 30.5), (7.5, 30.5)])
        d.rounded_rectangle([pt(13, 20), pt(19, 34)], radius=3 * u, fill=0)
    elif name == "horn":       # a curved horn: a thin mouthpiece on the left and a wide open mouth up to the right
        def mouth(across, deep, fill=255):   # an ellipse tilted by 45 degrees, centred on the end of the tube
            c = math.sqrt(0.5)
            shape([(23.5 + c * (across * math.cos(t) + deep * math.sin(t)),
                    12 + c * (across * math.cos(t) - deep * math.sin(t)))
                   for t in (i * math.pi / 24 for i in range(48))], fill=fill)
        shape(bezier((2, 8), (0, 26), (18, 37), (30, 18.5)) + bezier((17, 5.5), (16, 17), (8, 18), (7, 7.5)))
        stroke([(2.5, 7), (7, 6.5)], 3.6)
        stroke(bezier((6, 22), (9, 20), (11, 18), (12.5, 14)), 2.0, fill=0)
        mouth(11.2, 6.2, fill=0)
        mouth(9.6, 4.6)
        mouth(6.4, 1.9, fill=0)
    elif name == "rose":       # a heraldic rose: five round petals about a heart
        petals = [(16 + 8.2 * math.cos(math.radians(a)), 16.8 + 8.2 * math.sin(math.radians(a)))
                  for a in range(-90, 270, 72)]
        for x, y in petals:
            disc(x, y, 6.8)
        for a in range(-54, 306, 72):
            stroke([(16 + 5 * math.cos(math.radians(a)), 16.8 + 5 * math.sin(math.radians(a))),
                    (16 + 15 * math.cos(math.radians(a)), 16.8 + 15 * math.sin(math.radians(a)))], 1.8, fill=0)
        disc(16, 16.8, 5.6, fill=0)
        disc(16, 16.8, 2.9)
    elif name == "snow":       # a flake of six arms, each with two barbs
        for k in range(6):
            a = math.radians(-90 + 60 * k)
            along = lambda r, a=a: (16 + r * math.cos(a), 16 + r * math.sin(a))
            stroke([(16, 16), along(13.8)], 2.8)
            for side in (-1, 1):
                x, y = along(8)
                b = a + side * math.radians(50)
                stroke([(x, y), (x + 4.6 * math.cos(b), y + 4.6 * math.sin(b))], 2.4)
    # one empty pixel all around the cell, so that no neighbour bleeds into a scaled icon
    cell = Image.new("L", (CALL_CELL, CALL_CELL), 0)
    cell.paste(img.resize((CALL_CELL - 2, CALL_CELL - 2), Image.LANCZOS), (1, 1))
    return cell


def call_sheet():
    sheet = Image.new("L", (CALL_SHEET, CALL_SHEET), 0)
    for i, name in enumerate(CALL_ICON_NAMES):
        sheet.paste(draw_call_icon(name), ((i % CALL_PER_ROW) * CALL_CELL, (i // CALL_PER_ROW) * CALL_CELL))
    return sheet


# --- the arcs behind the camera (M22.3, SPEC-11 §11.4): two 128x64 cells, the arc in the top 40 rows of each --------------
# The geometry of the approved preview (tools/mockup_vigil.py before M22.3): a quadratic Bezier from (6, y0) to (122, y0)
# pulled down to (64, pull), stroked with round ends; *may* also has a dot under its middle. The two states differ by
# shape, never only by colour. Our own drawing from code: nothing copied from the game, another addon or a picture.
BEHIND_NAMES = ["behind-careful", "behind-may"]
BEHIND_CELL_W, BEHIND_CELL_H, BEHIND_ARC_H, BEHIND_SS = 128, 64, 40, 8
BEHIND = {"behind-careful": {"ends": 6, "pull": 44, "width": 2, "dot": None},
          "behind-may": {"ends": 5, "pull": 39, "width": 6, "dot": (64, 34, 4.5)}}


def draw_behind(name):
    spec, s = BEHIND[name], BEHIND_SS
    img = Image.new("L", (BEHIND_CELL_W * s, BEHIND_CELL_H * s), 0)
    d = ImageDraw.Draw(img)
    points = [(x * s, y * s) for x, y in bezier((6, spec["ends"]), (64, spec["pull"]), (122, spec["ends"]), steps=96)]
    half = spec["width"] * s / 2
    for x, y in points:         # round ends and no notches between the segments
        d.ellipse([x - half, y - half, x + half, y + half], fill=255)
    d.line(points, fill=255, width=int(spec["width"] * s), joint="curve")
    if spec["dot"]:
        x, y, r = spec["dot"]
        d.ellipse([(x - r) * s, (y - r) * s, (x + r) * s, (y + r) * s], fill=255)
    return img.resize((BEHIND_CELL_W, BEHIND_CELL_H), Image.LANCZOS)


def behind_sheet():
    sheet = Image.new("L", (BEHIND_CELL_W * len(BEHIND_NAMES), BEHIND_CELL_H), 0)
    for i, name in enumerate(BEHIND_NAMES):
        sheet.paste(draw_behind(name), (i * BEHIND_CELL_W, 0))
    return sheet


def dash(size=8):
    img = Image.new("L", (size, size), 0)
    ImageDraw.Draw(img).rectangle([0, 0, size // 2 - 1, size - 1], fill=255)
    return img


def save(img, name):
    path = os.path.join(OUT, name + ".tga")
    img.save(path, compression=None)   # uncompressed 32-bit
    return path


def fit_width(img, width):
    """Scales to `width`, keeps the aspect ratio and pads with transparency up to the next power of two in height."""
    img = img.convert("RGBA")
    h = max(1, round(img.height * width / img.width))
    img = img.resize((width, h), Image.LANCZOS)
    tall = 1
    while tall < h:
        tall *= 2
    out = Image.new("RGBA", (width, tall), (0, 0, 0, 0))
    out.paste(img, (0, (tall - h) // 2))
    return out


def news_logo(size=NEWS_LOGO_SIZE):
    """The addon's logo with its dark backdrop removed through the alpha channel: the shield whole, the smoke, the runes
    and the sparks by their own light, and a round edge that fades out. An RGBA picture in its own colours."""
    img = Image.open(os.path.join(ROOT, "assets", "logo-icon.jpg")).convert("RGB")
    red, green, blue = img.split()
    light = ImageChops.lighter(ImageChops.lighter(red, green), blue).filter(ImageFilter.GaussianBlur(1.5))
    low, high = NEWS_LIGHT
    alpha = light.point([round(max(0, min(1, (v - low) / (high - low))) * 255) for v in range(256)])
    shield = Image.new("L", img.size, 0)
    ImageDraw.Draw(shield).polygon(NEWS_SHIELD, fill=255)
    img.putalpha(ImageChops.lighter(alpha, shield.filter(ImageFilter.GaussianBlur(5))))
    img = img.resize((size, size), Image.LANCZOS)
    fade, centre = Image.new("L", img.size, 0), (size - 1) / 2
    edge = fade.load()
    for y in range(size):
        for x in range(size):
            far = math.hypot(x - centre, y - centre) / (size / 2)
            edge[x, y] = round(255 * max(0, min(1, (1 - far) / (1 - NEWS_FADE))))
    img.putalpha(ImageChops.multiply(img.getchannel("A"), fade))
    return img


def save_news_logo():
    """assets/logo-news.webp (what the previews draw) and the texture of the popup's folder: the same picture."""
    path = os.path.join(ROOT, "assets", "logo-news.webp")
    logo = news_logo()
    logo.save(path, "WEBP", lossless=True, exact=True, method=6)
    os.makedirs(NEWS_OUT, exist_ok=True)
    texture = os.path.join(NEWS_OUT, "logo_news_256.tga")
    logo.save(texture, compression=None)   # uncompressed 32-bit, like the others
    return path, texture


def main():
    if "--news-logo" in sys.argv[1:]:
        for path in save_news_logo():
            print(os.path.relpath(path, ROOT))
        return 0
    os.makedirs(OUT, exist_ok=True)
    made = []
    for r in (4, 8, 12, 18):
        made.append(save(white(rounded((64, 64), r)), f"rr_fill_{r}"))
        made.append(save(white(rounded((64, 64), r, ring=1.0)), f"rr_ring_{r}"))
    made.append(save(white(blurred((128, 128), 18, 40, 9)), "shadow"))
    made.append(save(white(blurred((128, 128), 14, 46, 5)), "glow_s"))
    made.append(save(white(blurred((128, 128), 20, 34, 12)), "glow_l"))
    made.append(save(white(rounded((64, 32), 16)), "pill"))
    made.append(save(white(circle(64)), "circle"))
    made.append(save(white(radial(128)), "blob_radial"))
    made.append(save(white(dash()), "dash"))
    sheet = Image.new("L", (256, 256), 0)
    for i, name in enumerate(ICON_NAMES):
        sheet.paste(draw_icon(name), ((i % 16) * CELL, (i // 16) * CELL))
    made.append(save(white(sheet), "icons"))
    made.append(save(white(call_sheet()), "call_icons"))
    made.append(save(white(behind_sheet()), "direction"))
    logo = Image.open(os.path.join(ROOT, "assets", "logo-icon.jpg")).convert("RGBA")
    made.append(save(logo.crop(LOGO_CROP).resize((256, 256), Image.LANCZOS), "logo_256"))
    made.append(save(logo.crop(LOGO_CROP).resize((64, 64), Image.LANCZOS), "logo_64"))
    for theme in ("dark", "light"):
        made.append(save(fit_width(Image.open(os.path.join(ROOT, "assets", f"nebula-logo-{theme}.png")), 256),
                         f"nebula_{theme}_256"))
    made.extend(save_news_logo())
    total = 0
    for p in made:
        n = os.path.getsize(p)
        total += n
        print(f"{os.path.relpath(p, ROOT)}: {n} bytes")
    print(f"total {total} bytes")
    return 0


if __name__ == "__main__":
    sys.exit(main())
