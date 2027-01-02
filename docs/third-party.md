# Third-party material and licences

> Adapted from Azeroth Accord (docs/third-party.md), same owner, GPL-3.0
> ([ADR 0012](adr/0012-reuse-accord-and-unspoken-foundations.md)).

The addon is GPL-3.0 ([LICENSE](../LICENSE), [ADR 0011](adr/0011-license-gpl-3.md)). This page records where every
library, font and picture that ships in the package comes from and under which licence, and what the documentation
images and the development tools are made with. It is the single place to update when one is added:
`tools/check_addon.py` fails when a file of `AzerothThreatwarden/Media/` is not named here or a font folder has no
licence text.

| Section | What it covers | Shipped in the package |
|---|---|---|
| [Libraries](#libraries-azeroththreatwardenlibs-fetched-never-committed) | Ace3, LibDataBroker, LibDBIcon, azeroth-lib | yes |
| [Fonts](#fonts-azeroththreatwardenmediafonts) | Outfit, JetBrains Mono, Orbitron; Noto Sans, Noto Sans JP, Noto Sans KR and Noto Sans SC for the languages and names of other scripts | yes |
| [Textures and icons](#textures-and-icons-azeroththreatwardenmedia) | drawn from code for this addon | yes |
| [Logos](#logos-azeroththreatwardenmedia) | the addon's logo, the NEBULA logos | yes |
| [Facts taken from other projects](#facts-taken-from-other-projects) | the range of some items and of the interactions (from M21.2), how a nameplate can be targeted (M21.8) | as numbers and a finding, with their source |
| [Game art](#game-art) | none copied | — |
| [Documentation images](#documentation-images) | design previews, CurseForge gallery, animated tour | no |
| [Development tools](#development-tools) | what builds, tests and packages the addon | no |

## Libraries (`AzerothThreatwarden/Libs/`, fetched, never committed)

Each library is a whole repository at a tag, pinned in [`.pkgmeta`](../.pkgmeta): `tools/kit.py fetch` downloads it for
development and CI, the BigWigs packager embeds it in a release. The licence is the library's own; its licence file or
header travels inside its folder. [SPEC-01 §4](specs/SPEC-01-platform-architecture.md#4-librerie) says which parts the
addon loads (`AzerothThreatwarden/embeds.xml`), [ADR 0039](adr/0039-only-jobs-of-azeroth-lib-is-taken-now.md) says which part of
azeroth-lib and why.

| Library | Pinned tag | Source | Loaded | Licence, as the library states it |
|---|---|---|---|---|
| **Ace3** | `Release-r1403` | <https://github.com/WoWUIDev/Ace3> | LibStub, CallbackHandler-1.0, AceAddon-3.0, AceEvent-3.0, AceConsole-3.0 | BSD-style, `Libs/Ace3/LICENSE.txt` (no standalone redistribution of Ace3) |
| **LibDataBroker-1.1** | `v1.1.4` | <https://github.com/tekkub/libdatabroker-1-1> | `LibDataBroker-1.1.lua` | the repository carries no licence file; it is distributed by its author for embedding in addons |
| **LibDBIcon-1.0** | `v8.0.4` | <https://github.com/wowace-clone/LibDBIcon-1.0> | `LibDBIcon-1.0/lib.xml` | `X-License: GPLv2 or later` in `LibDBIcon-1.0.toc` |
| **azeroth-lib** | `v1.0.0` | <https://github.com/Finland6738/azeroth-lib> | `AzerothLib-Jobs-1.0` only | MIT, Copyright (c) 2026 Finland6738, `Libs/AzerothLib/LICENSE` |

The folders come whole, so the package also holds parts of these repositories that the addon does not load (other Ace3
libraries, the copies of LibStub, CallbackHandler and LibDataBroker inside LibDBIcon, the other seven modules of
azeroth-lib, which are never loaded). azeroth-lib's own `.pkgmeta` keeps its tests, documents and tools out of the
package, and `tools/install_addon.py` leaves the same files out of a local copy.

**[azeroth-kit](https://github.com/Finland6738/azeroth-kit)** (`v1.2.0`, GPL-3.0, same owner) is fetched into the same folder for development and is **not in the
package**: nothing loads it yet ([ADR 0044](adr/0044-the-kit-enters-fetched-not-loaded-and-not-shipped.md)). When it ships, its fonts and icons and their licences are added to this page.

## Fonts (`AzerothThreatwarden/Media/Fonts/`)

All seven families are under the **SIL Open Font License, Version 1.1**; each family's licence text ships next to it.
For the three Latin families [`tools/make_fonts.py`](../tools/make_fonts.py) copies the files byte for byte from the
sibling repository Finland Dragon Credit Points (same owner), or from Azeroth Accord's identical copy when that folder is
not there; the files in this repository were copied from **Finland Dragon Credit Points** (compared byte for byte with
Azeroth Accord's: the same). The two Noto families (M19.2,
[ADR 0029](adr/0029-each-interface-language-draws-with-a-font-that-covers-its-script.md)) are cut by the same tool
with fontTools from the variable fonts of google/fonts at a pinned commit, checked against their SHA-256; their budgets
(SPEC-09 Q116: 600 KB for Noto Sans, 800 KB for Noto Sans JP) are checked by `tools/check_addon.py`. The last two, Noto Sans KR
and Noto Sans SC (ADR 0035, the owner's decision of 2026-12-20), are copied byte for byte from Azeroth Accord's
`Media/Fonts/` (`tools/make_fonts.py --only cjk`, which refuses a file whose SHA-256 is not the recorded one); Accord's
`tools/make_script_fonts.py` cut them from the variable fonts of google/fonts at commit `968634d` (weight 400, no
hinting). Their budgets are 2500 KB and 2300 KB (`tools/make_fonts.py`, checked by `tools/check_addon.py`).

| Files | Family and source | Changes | Licence file |
|---|---|---|---|
| `Outfit-Regular.ttf`, `Outfit-Medium.ttf`, `Outfit-SemiBold.ttf` | Outfit, <https://github.com/google/fonts> (`ofl/outfit`) | static instances cut from the variable font, reduced to a Latin subset (no Reserved Font Name) | `Outfit-OFL.txt` |
| `JetBrainsMono-Regular.ttf`, `JetBrainsMono-Medium.ttf` | JetBrains Mono, <https://github.com/google/fonts> (`ofl/jetbrainsmono`) | static instances cut from the variable font, Latin subset (no Reserved Font Name) | `JetBrainsMono-OFL.txt` |
| `Orbitron-Bold.ttf` | Orbitron, <https://github.com/theleagueof/orbitron> | **whole and unmodified** (Reserved Font Name "Orbitron") | `Orbitron-OFL.txt` |
| `NotoSans-Regular.ttf`, `NotoSans-Medium.ttf`, `NotoSans-SemiBold.ttf` | Noto Sans, <https://github.com/google/fonts> (`ofl/notosans`, commit `8b0a1d0`), from the Noto Project (notofonts/latin-greek-cyrillic) | static instances (weight 400, 500, 600; width 100) cut from the variable font, reduced to the whole Latin, Latin Extended, Vietnamese, Greek and Cyrillic blocks and the punctuation, currency and arrows; no hinting (no Reserved Font Name) | `NotoSans-OFL.txt` |
| `NotoSansJP-Regular.ttf`, `NotoSansJP-SemiBold.ttf` | Noto Sans JP, <https://github.com/google/fonts> (`ofl/notosansjp`, commit `66a36c8`) | static instances (400, 600) cut from the variable font to ASCII, Latin-1, the kana, CJK punctuation, full-width forms and the characters of `Locales/jaJP.lua` (since M19.6: about 440 KB for the two); no hinting. Its licence reserves the name "Source" (of Source Han Sans, which it derives from), which the cut never uses | `NotoSansJP-OFL.txt` |
| `NotoSansKR-Regular.ttf` (2.4 MB) | Noto Sans KR, <https://github.com/google/fonts> (`ofl/notosanskr`, commit `968634d`), via Azeroth Accord | one static instance (weight 400) cut from the variable font to ASCII, Latin-1 and part of Latin Extended, Cyrillic of the Russian alphabet, the Jamo, every Hangul syllable (U+AC00-D7A3) and CJK punctuation; no hinting. The licence reserves the name "Source", which the cut never uses | `NotoSansKR-OFL.txt` |
| `NotoSansSC-Regular.ttf` (2.2 MB) | Noto Sans SC, <https://github.com/google/fonts> (`ofl/notosanssc`, commit `968634d`), via Azeroth Accord | one static instance (weight 400) cut to ASCII, Latin-1, Greek and Cyrillic of the Russian alphabet, the kana of the Chinese font, the 6763 hanzi of GB 2312 and CJK punctuation; no hinting. Same reserved name | `NotoSansSC-OFL.txt` |

## Textures and icons (`AzerothThreatwarden/Media/`)

Generated by [`tools/make_media.py`](../tools/make_media.py) (adapted from Azeroth Accord), white with an alpha channel
and tinted by the theme. They are drawn with Pillow shapes for this addon, so they carry no third-party artwork and are
covered by the GPL-3.0.

| Files | What they are |
|---|---|
| `rr_fill_4.tga`, `rr_fill_8.tga`, `rr_fill_12.tga`, `rr_fill_18.tga` | filled rounded rectangles (9-slice) |
| `rr_ring_4.tga`, `rr_ring_8.tga`, `rr_ring_12.tga`, `rr_ring_18.tga` | 1 px rings of the same shapes |
| `shadow.tga`, `glow_s.tga`, `glow_l.tga` | blurred shapes for shadows and glows |
| `pill.tga`, `circle.tga`, `blob_radial.tga`, `dash.tga` | pill, circle, radial spot, dash for dashed outlines |
| `icons.tga` | the icon sheet (16 px cells), including the five state icons (the magnet of *Ward* among them, drawn from code for this addon), lock and unlock, tank, trends, predict and stale, and the classification icons of the plates, the seven school icons of the pool alert (M24.6: a sun, a flame, a leaf, a snowflake, a crescent, a four-point spark and a circle cut into wedges, drawn from code for this addon, no game icon copied or traced). The `dragon` (a dragon's head in profile) is ported from Azeroth Accord (`tools/make_icons.py`, its own glyph `dragon`), same owner, GPL-3.0 ([ADR 0012](adr/0012-reuse-accord-and-unspoken-foundations.md)) |
| `call_icons.tga` | the sheet of the twelve call icons (32 px cells): flame, wave, leaf, bolt, bell, key, feather, hammer, tower, horn, rose, snow. Drawn from code for this addon (`draw_call_icon`): no game icon, raid target marker or other addon's picture is copied or traced |
| `direction.tga` | the two arcs of an enemy behind the camera (128 × 64 cells: a thin open arc, a thick one with a dot). Drawn from code for this addon (`draw_behind`), after the owner's idea of arcs: none of the owner's pictures, no game art and no other addon's is copied or traced |

## Logos (`AzerothThreatwarden/Media/`)

| Files | Source | Rights |
|---|---|---|
| `logo_256.tga`, `logo_64.tga` (cut to the square around the shield) | `assets/logo-icon.jpg`, the addon's logo drawn for small sizes, **supplied by the repository owner** | the owner's picture, shipped as the addon's logo |
| `nebula_dark_256.tga`, `nebula_light_256.tga` | `assets/nebula-logo-dark.png`, `assets/nebula-logo-light.png`, the logos of the Italian guild NEBULA | **used with the guild's permission** for the credits; not covered by the GPL-3.0 grant for any other use |

### The What's new popup's logo (`AzerothThreatwarden_News/Media/`)

| Files | Source | Rights |
|---|---|---|
| `logo_news_256.tga` (256 × 256, shown at 18 % behind the text of the popup) | `assets/logo-icon.jpg`, the same picture as `logo_256.tga`, **supplied by the repository owner**, with its dark backdrop taken away through the alpha channel and a round edge that fades out (`news_logo` of `tools/make_media.py`) | the owner's picture, shipped as the addon's logo; no other source is mixed in |

The folder that holds it is loaded on demand ([ADR 0036](adr/0036-the-whats-new-popup-is-a-folder-loaded-on-demand.md)); it carries
this one texture of its own and uses the fonts and shapes of the addon.

The `assets/` folder holds the source pictures only and is never part of the package.

## Facts taken from other projects

| What | Source | Licence, as the source states it | Where |
|---|---|---|---|
| the range in yards of the items and interactions that the distance bands ask about ([SPEC-11 §2.3](specs/SPEC-11-vigilwarden.md#23-la-tabella-degli-oggetti-e-delle-interazioni); for group members [§12.3](specs/SPEC-11-vigilwarden.md#123-i-dati)) | LibRangeCheck-3.0, <https://github.com/WeakAuras/LibRangeCheck-3.0> (minor version 39, read on 2026-12-12) | MIT License, Copyright (c) 2023 The WoWUIDev Community (its `LICENSE` file) | `tools/probe/AzTw_Probe/Checks_Ranges.lua` (M21.2) and `Checks_Group.lua` (M22.2; the probe, never distributed); `AzerothThreatwarden/Data/RangeBands.lua` (M21.3; for group members M22.4) |

| that WoW Forever ignores a nameplate targeted from an addon, so that a click has to target by name ([SPEC-11 §10](specs/SPEC-11-vigilwarden.md#10-clic-sulla-riga-per-prendere-il-bersaglio-213-m218)); not checked by us in the game | Reach 1.0.0, a comment of its code (read on 2026-12-13) | MIT License | `AzerothThreatwarden/Core/Compat.lua` (`Compat.Secure`, M21.8) |

From LibRangeCheck only numbers are taken (item identifiers, ranges, interaction indices); no code of the library is copied and the library
is not embedded; from Reach only the finding, its code is not copied. Each file that holds the table names the source and the licence in its header.

## Game art

No Blizzard artwork is copied into the repository. Game textures and fonts are referenced by name at run time only,
never shipped as files.

## Documentation images

The design previews ([`docs/specs/mockups/`](specs/mockups/README.md)), the CurseForge gallery
([`docs/curseforge/`](curseforge/README.md)) and the animated tour are made by `tools/make_mockups.py`,
`tools/make_curseforge.py` and `tools/make_animation.py` from the addon's own layout, theme colours and texts, the fonts
above, the addon's icon sheets and the logos of [`assets/`](../assets/) (the NEBULA logos with the guild's permission).
They contain no game artwork, and every player, realm and mob in them is invented
([ADR 0013](adr/0013-design-previews-original-art-invented-data.md)). They are covered by the GPL-3.0 like the rest of
the documentation, except the NEBULA logos as said above.

## Development tools

Used to build, test and package the addon; none of them is part of the package, and each keeps its own licence.

| Tool | Used for |
|---|---|
| [lupa](https://github.com/scoder/lupa) (pinned `2.8`) | running the addon's Lua 5.1 code in the offline tests ([ADR 0010](adr/0010-offline-tests-with-lupa-and-a-mock-client.md)) |
| [BigWigs packager](https://github.com/BigWigsMods/packager) | building the release zip in the *Release* workflow ([Releasing](RELEASING.md)) |
| [Pillow](https://python-pillow.org/) | the textures of `tools/make_media.py` and the documentation images |
| [fontTools](https://github.com/fonttools/fonttools) (pinned `4.68.0` in CI) | cutting the Noto fonts (`tools/make_fonts.py`) and the offline check that every letter of a language is in its font (`tools/check_fonts.py`, SPEC-08 LOC-07) |
| Headless Chrome or Edge | rendering the design previews (`tools/make_mockups.py`) |
