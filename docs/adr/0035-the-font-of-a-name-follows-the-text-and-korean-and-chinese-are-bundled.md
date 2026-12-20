# 0035. The font of a name follows the text, and Korean and Chinese are bundled

- Status: Accepted (owner's decision of 2026-12-20; amends point 2, the `hans`/`hant`/`hangul` row, and the Alternatives
  of [ADR 0029](0029-each-interface-language-draws-with-a-font-that-covers-its-script.md); not verified in the game)
- Date: 2026-12-20

## Context

The first game test of `v0.23.0` showed the names of players who write in other alphabets as rectangles in the
Monitor's bars. The cause: `UI/ThreatList.lua` writes a name with the font object `Row` (Outfit Medium, Latin only), and
`UI/Theme.lua` chooses the font by the **language** of the interface and of the client
([ADR 0029](0029-each-interface-language-draws-with-a-font-that-covers-its-script.md) point 3,
[SPEC-09 Q119](../specs/SPEC-09-risks-open-questions.md)), never by the **text**. A name is not in the language of the
interface or of the client: any player can have any name.

Measured with fontTools on 2026-12-20: Outfit lacks Greek, Cyrillic, kana, Han, Hangul, the Vietnamese letters, the
Romanian `ș ț` and part of Latin Extended; the bundled Noto Sans has Greek, Cyrillic, Vietnamese and the whole of
Latin Extended; Noto Sans JP has the kana and few kanji. ADR 0029 had rejected bundling Chinese and Korean fonts (10–20
MB whole). Azeroth Accord found, in its real client, that the game's own fonts do not draw Korean and Chinese on a Latin
client (its issue #605, its ADR 0045), and cut Noto Sans KR and SC to the characters players use, about 4.8 MB for the
two.

## Decision

1. **The font of a name follows the text.** `Core/TextScript.lua` reads the UTF-8 code points of a readable string and
   answers the script whose font draws it: `latin` (what Outfit draws), `noto` (a letter only Noto Sans has: the rest of
   Latin Extended, Romanian, Vietnamese, Greek, Cyrillic), `kana`, `hangul`, `han`, or `kanahan`. `UI/Theme.lua`
   turns it into a font object of that script at the **role and size of the font the text was made with**
   (`Theme.NameFont`, `Theme.TextFont`, `Theme.SetNameText`); a plain ASCII text keeps the font object of the
   interface, which every font draws, and a row reused for an ordinary name goes back to it. The helper is the one place
   that knows the rule; every place of the addon that writes the name of a player, pet or mob, or a text with one in it,
   calls it (the list is in the pull request).
2. **Korean and simplified Chinese are bundled.** Noto Sans KR and Noto Sans SC, Regular only, SIL OFL 1.1, copied byte
   for byte from Azeroth Accord (`tools/make_fonts.py --only cjk`, which refuses a file whose SHA-256 is not the
   recorded one): 2,498,932 and 2,273,628 bytes, about 4.8 MB in the addon and about 2.4 MB in the download. They
   draw Hangul (every syllable), the 6763 hanzi of GB 2312, the kana of the Chinese font, Cyrillic of the Russian
   alphabet and ASCII. Budgets: 2500 KB and 2300 KB (`tools/check_addon.py`).
3. **Where the game's font is trusted.** On a client of its own alphabet (Korean, Chinese) the game's font comes first,
   as before: it draws what the game gives, traditional characters included. On any other client the game's file may
   load and still draw boxes, so the bundled one comes first and the game's font after it. This also makes the Korean
   and the simplified Chinese interface usable on a Latin client ([SPEC-09 Q117](../specs/SPEC-09-risks-open-questions.md)):
   the row of `SCRIPT_FONTS` is `{ "game", "notoKR" }` or `{ "game", "notoSC" }`, and the setting *Font: game* follows
   the same rule. Traditional Chinese keeps the game's font alone for the interface; for a name on a Taiwanese client
   the game's font is used, elsewhere the Chinese file draws the characters it has.
4. **A text that mixes a name and a sentence uses one font that draws both.** A WoW font is one file: there is no
   fallback to another file inside a text. The script is chosen in this order: Hangul, kana with Han, kana, Han, noto,
   latin. Mixes that cannot be drawn whole: Hangul with Greek, with Vietnamese or with the Ukrainian letters
   `ґ є і ї`; Han with Vietnamese; kana with Cyrillic, Greek or Vietnamese; kana with Han (Noto Sans SC draws the kanji
   and most kana but not the long-sound mark `ー` and the iteration marks; Noto Sans JP the kana and few kanji: SC wins,
   JP when the interface is Japanese); anything with Arabic, Hebrew, Thai or an emoji, which no font of the addon has and
   which stay boxes. The Latin letters Outfit has and a Korean or Chinese font lacks (`ł`, `ő`…) are boxes next to those
   scripts.
5. **A font that does not load** (an update without a restart of the game) falls back to the next candidate and at last
   to the game's font, with no error: the behaviour of before. The game reads a new font file only at start: the player
   restarts the game once. **How the addon knows that a file loads** (found in the game on 2026-12-20, v0.23.0): the
   `SetFont` of a font object made with `CreateFont` answers **nothing** in the client (`SimpleFontAPI` in the dump),
   while that of a FontString answers `success`. The code tested the answer of the object, so every file counted as
   failed and all 25 font objects of the interface used the game's font (`/atw debug`: *font objects: 25, using the
   game's font: 25*), whatever the setting; this also made `Theme.ScriptUsable` answer *no font* for every language but
   the Latin ones. A file is now tried on a FontString that is never shown, once per file until the next setup (an
   answer of `true` or `false` is the client's); if the client gives no boolean the file is set on that FontString and read
   back with `GetFont` (the same path: loaded); if that tells nothing either the file is trusted, because the addon's own
   files are in the package and the game's are the ones it names. Only then is the font object set, and its own answer is
   ignored. The setting *Font: game* is unchanged: the game's font first. Consequence, to say in the release notes: **the
   whole interface changes in the game from the game's font to the designed Outfit, JetBrains Mono and Orbitron**; the
   widths change with the face (the layouts that measure their text follow it; the fixed rooms were checked with the
   fonts' real advance widths, see SPEC-08 LOC-14).
6. **Cost.** ASCII costs one `string.find`; any other text is decoded once and its answer kept in a cache of 256 texts,
   emptied whole when full; nothing is allocated after the warm-up. A secret value is never inspected and never changes
   the font. A malformed UTF-8 text never raises an error.
7. **Checked offline.** `tools/check_fonts.py` reads the table of ranges of `Core/TextScript.lua` and fails when a
   letter sent to a font is not in it, when a letter that Outfit or Noto Sans has is left out of the table, and when the
   table is not the one the fonts give; it says how many Han characters the Chinese font lacks.

## What is covered, and what is not

- Covered: every name in Latin, Polish and the other Latin Extended alphabets, Romanian, Vietnamese, Greek, Cyrillic,
  Japanese kana, Korean Hangul and the 6763 hanzi of GB 2312, in the Monitor's rows, header and tank line, the Dungeon
  Focus, the tooltips, the reports, the timeline, the replay, the analytics, the coach strip, the export box and the
  Vigilwarden panel.
- Not covered: **rare or traditional Han characters** that are not in GB 2312 (a rarer hanzi, a traditional form, the
  extension blocks) stay boxes on a client whose game font does not draw them; **kanji** outside the 6763 are boxes in a
  kana name; **Arabic, Hebrew, Thai, Hindi** and emoji (ADR 0029 point 4); the mixes of point 4; the **nameplates** of
  Plateswarden (`UI/PlateParts.lua` writes the plate's name with the font `PlateName`, which is Outfit), the game's own
  chat, tooltips and windows.

## Alternatives considered

- **One font for the whole text by language.** What ADR 0029 does; it cannot draw a Korean player's name in an English
  interface on a Latin client.
- **A `CreateFontFamily` per alphabet.** The family may pick a member per letter; its behaviour on Forever is not
  known (probe P18) and Accord's real client did not draw Korean and Chinese on a Latin client. Left for later.
- **The whole CJK block instead of GB 2312** (about 5 MB more, 3 MB in the download). Not asked for.
- **Noto Sans JP for kanji too.** Its cut has only the kanji of the Japanese translation.

## Consequences

- Positive: the names of Russian, Greek, Vietnamese, Romanian, Japanese, Korean and Chinese players are readable on every
  client, in every window of the addon; Korean and simplified Chinese can be chosen as the interface on a Latin client.
- Negative: the addon grows by about 4.8 MB (about 2.4 MB in the download); a name in Korean or Chinese is drawn in one
  weight; the player restarts the game once after the update; a few rare characters stay boxes.
