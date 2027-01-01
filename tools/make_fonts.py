"""Provides the fonts of AzerothThreatwarden/Media/Fonts/ (M1.6 and M19.2, docs/specs/ui-style.md section 0, ADR 0029).

Adapted from Azeroth Accord (tools/make_fonts.py, itself adapted from Finland Dragon Credit Points), same owner,
GPL-3.0 (ADR 0012). Changes: the Noto Sans and Noto Sans JP cuts of M19.2 (SPEC-08 §11.2, LOC-06).

The Latin fonts (`latin`):
  * Outfit (Regular, Medium, SemiBold) and JetBrains Mono (Regular, Medium): static instances cut from the variable
    fonts of the google/fonts repository and reduced to the Latin subset the addon needs, each with the OFL.txt of its
    family. Neither family declares a Reserved Font Name, so a modified (subset) file may keep the name.
  * Orbitron Bold: the file of the original author (theleagueof/orbitron), shipped WHOLE AND UNMODIFIED, because its
    OFL.txt declares the Reserved Font Name "Orbitron" (a modified version could not use it).
  These files are the exact output of FDCP's tool: this script COPIES them byte for byte from the sibling repository
  (../finland-dragon-credit-points, read only), or from Azeroth Accord's copy (../azeroth-accord/AzerothAccord/Media/
  Fonts) when FDCP is not there, so it needs no network and running it twice changes nothing.

The fonts of the other scripts (`noto`, `jp`), cut here with fontTools from the variable fonts of google/fonts at a
pinned commit (downloaded once into a cache folder outside the repository and checked against their SHA-256):
  * Noto Sans (Regular 400, Medium 500, SemiBold 600, width 100): the WHOLE Basic Latin, Latin-1, Latin Extended-A and
    -B, combining marks, Greek, Cyrillic and Latin Extended Additional (Vietnamese) blocks, plus the punctuation,
    currency and arrows the interface uses, so that the names the game gives in these scripts are drawn too (ADR 0029
    point 2). Noto Sans has no arrows: the four the interface writes (U+2190-2193) are taken from Outfit of the same
    weight (OFL too, same units per em), so that an English or Italian interface on a Russian client still draws them.
    Budget: NOTO_BUDGET bytes for the three files (SPEC-09 Q116).
  * Noto Sans JP (Regular 400, SemiBold 600): ASCII, Latin-1, the kana blocks, CJK punctuation and full-width forms,
    plus every character of Locales/jaJP.lua (the kanji of the translation, M19.6): run again whenever that file
    changes; tools/check_fonts.py fails when the file holds a character the cut lacks. Budget: JP_BUDGET bytes.
  Neither OFL declares a Reserved Font Name for "Noto" (Noto Sans JP's names "Source", the font it derives from, which
  the cut never uses), so a cut file may keep its name. No hinting (the game's renderer does not need it) and only the
  layout features that place marks, kern and pick the local forms.

The fonts for the names of Korean and Chinese players (`kr`, `sc`, ADR 0035): Noto Sans KR and Noto Sans SC, Regular
  only, COPIED byte for byte from Azeroth Accord's Media/Fonts (../azeroth-accord, read only, same owner, ADR 0012), where
  tools/make_script_fonts.py cut them from the variable fonts of google/fonts at commit 968634d (weight 400, hinting off):
  Noto Sans KR keeps Latin, Cyrillic, the Jamo and every Hangul syllable (U+AC00-D7A3); Noto Sans SC keeps Latin, Greek,
  Cyrillic, the kana of the Chinese font, the 6763 hanzi of GB 2312 and CJK punctuation. A copy whose SHA-256 differs
  from the recorded one is refused. Budget: KR_BUDGET and SC_BUDGET bytes (the owner's decision of 2026-12-20).

Usage: python -I -X utf8 tools/make_fonts.py [--only latin|noto|jp|cjk] [--cache FOLDER] [--source FOLDER]
  --source: a Media/Fonts folder with the Latin files, or with the Korean and Chinese ones for `cjk` (instead of the
  sibling repositories).
"""
import argparse
import hashlib
import io
import os
import sys
import tempfile
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "AzerothThreatwarden", "Media", "Fonts")
LOCALES = os.path.join(ROOT, "AzerothThreatwarden", "Locales")
SIBLINGS = os.path.dirname(ROOT)
SOURCES = [os.path.join(SIBLINGS, "finland-dragon-credit-points", "FinlandDragonCreditPoints", "Media", "Fonts"),
           os.path.join(SIBLINGS, "azeroth-accord", "AzerothAccord", "Media", "Fonts")]
LATIN_FILES = ["Outfit-Regular.ttf", "Outfit-Medium.ttf", "Outfit-SemiBold.ttf", "Outfit-OFL.txt",
               "JetBrainsMono-Regular.ttf", "JetBrainsMono-Medium.ttf", "JetBrainsMono-OFL.txt",
               "Orbitron-Bold.ttf", "Orbitron-OFL.txt"]

# The budgets of SPEC-09 Q116, in bytes (tools/check_addon.py reads them from here).
NOTO_BUDGET = 600 * 1024
JP_BUDGET = 800 * 1024
# ADR 0035 (2026-12-20): the two fonts of the names of Korean and Chinese players, about 2.4 MB and 2.2 MB
KR_BUDGET = 2500 * 1024
SC_BUDGET = 2300 * 1024

GOOGLE_FONTS = "https://raw.githubusercontent.com/google/fonts/"
# name -> (url, sha256)
DOWNLOADS = {
    "NotoSans[wdth,wght].ttf": (
        GOOGLE_FONTS + "8b0a1d0f5983c89bc2b93f1b5fb55f9e252744b5/ofl/notosans/NotoSans%5Bwdth,wght%5D.ttf",
        "bfb7bb691513f12e734dc346c03a03f784912432d7e3fa8e56efcf906fe86b3d"),
    "NotoSans-OFL.txt": (
        GOOGLE_FONTS + "8b0a1d0f5983c89bc2b93f1b5fb55f9e252744b5/ofl/notosans/OFL.txt",
        "cee9892f9f0cc8fe882c9e9537ee6a89621d86ee7ceaf70b02e2b2b1c25c061a"),
    "NotoSansJP[wght].ttf": (
        GOOGLE_FONTS + "66a36c8c94b1a5d992ee4e7f392fccfe4945767c/ofl/notosansjp/NotoSansJP%5Bwght%5D.ttf",
        "c2f3b4d463500a2ddcd3849cded1fceeb9fd6d1c32e6cbecd568453ba50fc68f"),
    "NotoSansJP-OFL.txt": (
        GOOGLE_FONTS + "66a36c8c94b1a5d992ee4e7f392fccfe4945767c/ofl/notosansjp/OFL.txt",
        "1c05c68c34f9708415aada51f17e1b0092d2cea709bf4a94cd38114f9e73d7d9"),
}

# The files copied from Azeroth Accord, with the SHA-256 of what was taken (its commit c86ee690, the cut of 2026-12-12)
CJK_FILES = {
    "NotoSansKR-Regular.ttf": "3b06c89f3451177ba4d377c38adc4e4de7ad24574b20ccdb9c7fbcd6675ef666",
    "NotoSansSC-Regular.ttf": "2bbcd81b406408711eed16d9c26bf2e9442e2c64cdb0b8ffdf65b05ef5892eac",
    "NotoSansKR-OFL.txt": "1c05c68c34f9708415aada51f17e1b0092d2cea709bf4a94cd38114f9e73d7d9",
    "NotoSansSC-OFL.txt": "1c05c68c34f9708415aada51f17e1b0092d2cea709bf4a94cd38114f9e73d7d9",
}

# Unicode blocks, (first, last) inclusive.
# general punctuation, currency, arrows, mathematical operators (the minus sign)
PUNCTUATION = [(0x2000, 0x206F), (0x20A0, 0x20CF), (0x2190, 0x21FF), (0x2200, 0x22FF)]
ARROWS = range(0x2190, 0x2194)   # taken from Outfit where the cut has none (Noto Sans)
NOTO_BLOCKS = [(0x0020, 0x007E), (0x00A0, 0x00FF), (0x0100, 0x017F), (0x0180, 0x024F), (0x0300, 0x036F),
               (0x0370, 0x03FF), (0x0400, 0x04FF), (0x0500, 0x052F), (0x1E00, 0x1EFF)] + PUNCTUATION
JP_BLOCKS = [(0x0020, 0x007E), (0x00A0, 0x00FF), (0x3000, 0x303F), (0x3040, 0x309F), (0x30A0, 0x30FF),
             (0x31F0, 0x31FF), (0xFF01, 0xFF60)] + PUNCTUATION

# (file, source, weight, style name, the Outfit file the arrows come from)
NOTO_CUTS = [("NotoSans-Regular.ttf", "NotoSans[wdth,wght].ttf", 400, "Regular", "Outfit-Regular.ttf"),
             ("NotoSans-Medium.ttf", "NotoSans[wdth,wght].ttf", 500, "Medium", "Outfit-Medium.ttf"),
             ("NotoSans-SemiBold.ttf", "NotoSans[wdth,wght].ttf", 600, "SemiBold", "Outfit-SemiBold.ttf")]
JP_CUTS = [("NotoSansJP-Regular.ttf", "NotoSansJP[wght].ttf", 400, "Regular", None),
           ("NotoSansJP-SemiBold.ttf", "NotoSansJP[wght].ttf", 600, "SemiBold", None)]
FAMILY = {"NotoSans[wdth,wght].ttf": "Noto Sans", "NotoSansJP[wght].ttf": "Noto Sans JP"}
LAYOUT_FEATURES = ["kern", "liga", "ccmp", "locl", "mark", "mkmk", "palt"]


def write_if_changed(name, data):
    dest = os.path.join(OUT, name)
    old = None
    if os.path.isfile(dest):
        with open(dest, "rb") as f:
            old = f.read()
    if old != data:
        with open(dest, "wb") as f:
            f.write(data)
    print(f"{name}: {len(data)} bytes" + ("" if old != data else " (unchanged)"))


def copy_latin(source):
    print("source: " + os.path.relpath(source, SIBLINGS).replace(os.sep, "/"))
    for name in LATIN_FILES:
        src = os.path.join(source, name)
        if not os.path.isfile(src):
            print(f"missing source file: {src}")
            return 1
        with open(src, "rb") as f:
            write_if_changed(name, f.read())
    return 0


def copy_cjk(source):
    """Noto Sans KR and SC from Azeroth Accord's folder, checked against the recorded SHA-256."""
    print("source: " + os.path.relpath(source, SIBLINGS).replace(os.sep, "/"))
    total = {"NotoSansKR": 0, "NotoSansSC": 0}
    for name, digest in CJK_FILES.items():
        src = os.path.join(source, name)
        if not os.path.isfile(src):
            print(f"missing source file: {src}")
            return 1
        with open(src, "rb") as f:
            data = f.read()
        if hashlib.sha256(data).hexdigest() != digest:
            print(f"{name}: SHA-256 differs from the recorded one, the file was not copied")
            return 1
        write_if_changed(name, data)
        if name.endswith(".ttf"):
            total[name.split("-")[0]] = len(data)
    status = 0
    for family, budget in (("NotoSansKR", KR_BUDGET), ("NotoSansSC", SC_BUDGET)):
        print(f"{family}: {total[family]} bytes, budget {budget}")
        if total[family] > budget:
            print("over the budget of ADR 0035: the decision goes back to the owner")
            status = 1
    return status


def fetch(cache, name):
    """The bytes of a pinned download, from the cache or the network; refused when the SHA-256 differs."""
    url, digest = DOWNLOADS[name]
    path = os.path.join(cache, name)
    if not os.path.isfile(path):
        os.makedirs(cache, exist_ok=True)
        print(f"downloading {name}")
        with urllib.request.urlopen(url, timeout=120) as r:   # a pinned commit of google/fonts
            data = r.read()
        with open(path, "wb") as f:
            f.write(data)
    with open(path, "rb") as f:
        data = f.read()
    if hashlib.sha256(data).hexdigest() != digest:
        os.remove(path)
        raise SystemExit(f"{name}: SHA-256 differs from the pinned one, the download was removed")
    return data


def jp_characters():
    """The code points of Locales/jaJP.lua's strings (none until M19.6 writes the file)."""
    path = os.path.join(LOCALES, "jaJP.lua")
    if not os.path.isfile(path):
        return set()
    sys.path.insert(0, os.path.join(ROOT, "tools"))
    import check_addon
    addon = check_addon.Addon(ROOT)
    strings = {**(check_addon.locale_strings(addon, path, []) or {}), **check_addon.reports_strings(addon, "jaJP", [])}
    return {ord(c) for c in "".join(strings.values()) if c != "\n"}


def name_font(font, family, style):
    """Plain names: family "Noto Sans" (or "... Medium" for a weight that is not Regular), style Regular."""
    name = font["name"]
    keep = {0, 3, 5, 7, 8, 9, 11, 12, 13, 14}
    name.names = [n for n in name.names if n.nameID in keep]
    legacy = family if style == "Regular" else f"{family} {style}"
    ps = family.replace(" ", "") + "-" + style
    for nid, text in ((1, legacy), (2, "Regular"), (3, f"{ps};cut by Azeroth Threatwarden"), (4, f"{family} {style}"),
                      (6, ps), (16, family), (17, style)):
        name.setName(text, nid, 3, 1, 0x409)


def borrow(font, donor_file, codepoints):
    """Copies the simple glyphs of `codepoints` that `font` lacks from the font file `donor_file` (same units per em)."""
    import copy
    from fontTools.ttLib import TTFont
    donor = TTFont(os.path.join(OUT, donor_file))
    if donor["head"].unitsPerEm != font["head"].unitsPerEm:
        raise SystemExit(f"{donor_file}: other units per em, its glyphs cannot be copied as they are")
    have, theirs = font.getBestCmap(), donor.getBestCmap()
    order = list(font.getGlyphOrder())
    for cp in codepoints:
        if cp in have or cp not in theirs:
            continue
        glyph = copy.deepcopy(donor["glyf"][theirs[cp]])
        if glyph.isComposite():
            continue
        name = f"uni{cp:04X}"
        order.append(name)
        font.setGlyphOrder(order)
        font["glyf"].glyphOrder = order
        font["glyf"].glyphs[name] = glyph
        font["hmtx"].metrics[name] = donor["hmtx"].metrics[theirs[cp]]
        for table in font["cmap"].tables:
            if table.isUnicode():
                table.cmap[cp] = name


def cut(cache, out_name, source, weight, style, donor, unicodes):
    from fontTools import subset
    from fontTools.ttLib import TTFont
    from fontTools.varLib import instancer
    font = TTFont(io.BytesIO(fetch(cache, source)))
    created, modified = font["head"].created, font["head"].modified
    options = subset.Options()
    options.hinting = False
    options.layout_features = LAYOUT_FEATURES
    options.name_IDs = ["*"]
    options.notdef_outline = True
    sub = subset.Subsetter(options)
    sub.populate(unicodes=sorted(unicodes))
    sub.subset(font)
    axes = {"wght": weight}
    if "wdth" in [a.axisTag for a in font["fvar"].axes]:
        axes["wdth"] = 100
    font = instancer.instantiateVariableFont(font, axes)
    if donor:
        borrow(font, donor, ARROWS)
    name_font(font, FAMILY[source], style)
    font["head"].created, font["head"].modified = created, modified
    font.recalcTimestamp = False
    buf = io.BytesIO()
    font.save(buf)
    return buf.getvalue()


def make_set(cache, cuts, blocks, licence, budget, extra=()):
    unicodes = {c for first, last in blocks for c in range(first, last + 1)} | set(extra)
    total = 0
    for out_name, source, weight, style, donor in cuts:
        data = cut(cache, out_name, source, weight, style, donor, unicodes)
        write_if_changed(out_name, data)
        total += len(data)
    write_if_changed(licence[0], fetch(cache, licence[1]))
    print(f"total {total} bytes, budget {budget}")
    if total > budget:
        print("over the budget of SPEC-09 Q116: the decision goes back to the owner")
        return 1
    return 0


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--only", choices=("latin", "noto", "jp", "cjk"))
    parser.add_argument("--cache", default=os.path.join(tempfile.gettempdir(), "aztw-font-sources"))
    parser.add_argument("--source", help="a Media/Fonts folder with the Latin files")
    args = parser.parse_args()
    os.makedirs(OUT, exist_ok=True)
    status = 0
    if args.only in (None, "latin"):
        source = args.source or next((s for s in SOURCES if os.path.isdir(s)), SOURCES[0])
        status |= copy_latin(source)
    if args.only in (None, "cjk"):
        status |= copy_cjk(args.source or next((s for s in SOURCES if os.path.isdir(s)), SOURCES[0]))
    if args.only in (None, "noto"):
        status |= make_set(args.cache, NOTO_CUTS, NOTO_BLOCKS, ("NotoSans-OFL.txt", "NotoSans-OFL.txt"), NOTO_BUDGET)
    if args.only in (None, "jp"):
        status |= make_set(args.cache, JP_CUTS, JP_BLOCKS, ("NotoSansJP-OFL.txt", "NotoSansJP-OFL.txt"), JP_BUDGET,
                           jp_characters())
    return status


if __name__ == "__main__":
    sys.exit(main())
