# 0029. Each interface language draws with a font that covers its script

- Status: Accepted (owner's decision of 2026-12-09 to translate the interface into every feasible language, written in
  M19.1; amends point 1 and point 2 of [ADR 0009](0009-interface-and-documentation-languages.md) for the interface;
  to verify in the game: probe P18; **amended by [ADR 0035](0035-the-font-of-a-name-follows-the-text-and-korean-and-chinese-are-bundled.md)
  on 2026-12-20**: the font of a name follows the text, and Noto Sans KR and SC are bundled, which replaces the game's
  font for `hans` and `hangul` in point 2 and the rejection of Chinese and Korean in the alternatives)
- Date: 2026-12-09

## Context

On 2026-12-09 the owner asked for the interface in "all possible" of 28 languages: English, Chinese, Spanish,
Portuguese, Russian, Japanese, German, French, Italian, Korean, Polish, Turkish, Vietnamese, Thai, Indonesian,
Ukrainian, Dutch, Czech, Romanian, Hungarian, Greek, Swedish, Finnish, Norwegian, Danish, Hebrew, Arabic and Hindi.
The interface has `enUS` and `itIT` today ([ADR 0009](0009-interface-and-documentation-languages.md)); the manual stays
in English only ([ADR 0028](0028-the-wiki-is-in-english-only.md)).

Three facts limit what can ship:

1. **The addon's fonts are Latin only.** Measured with fontTools on 2026-12-09: Outfit (text) and JetBrains Mono
   (numbers) cover German, French, Spanish, Portuguese, Italian, Dutch, Swedish, Danish, Norwegian, Finnish, Polish,
   Czech, Hungarian, Turkish and Indonesian; they lack the Romanian `ș ț` (U+0219, U+021B), most Vietnamese letters, and
   all of Greek, Cyrillic, kana, Han, Hangul, Thai, Hebrew, Arabic and Devanagari. Orbitron (the display face of the
   window titles) also lacks the letters of Polish, Czech, Romanian, Hungarian and Turkish, `ø` and `« »`.
2. **The game's fonts depend on the client.** `GetLocale()` answers one of the eleven client languages the dump lists
   (`WowLocale` of `C_LFGList`: enUS, koKR, frFR, deDE, zhCN, zhTW, esES, esMX, ruRU, ptBR, itIT; enGB and ptPT are
   aliases). A client draws its own language; whether a client of another language has the Cyrillic, Chinese or Korean
   font files, and whether `CreateFontFamily` (in the dump, with members per `FontAlphabet`) picks a font per letter, the
   dump cannot say: probe question **P18**.
3. **The game's text engine is assumed to do no shaping.** Hebrew and Arabic need right-to-left ordering (bidi) and
   Arabic needs its letters joined; Hindi (Devanagari) needs its letters reordered and combined; Thai needs its marks
   placed and has no spaces between words. Nothing in the dump offers any of it. This is a hypothesis for P18, but no
   language can be planned on the opposite hope.

## Decision

1. **A font per script, chosen in one table of `UI/Theme.lua`.** Each language belongs to a script (`latin` by default;
   `latin-ro`, `vietnamese`, `greek`, `cyrillic`, `japanese`, `hans`, `hant`, `hangul` otherwise). For each font role
   of `Theme.fontSpecs` (text, medium, semibold, display, mono) the table gives an ordered list of candidate files; the
   first one that loads (`SetFont` answers true) and that the offline coverage check accepts wins. A Latin language
   needs no row: point 1 of ADR 0009 (*one file and one TOC line*) still holds for it; a language of another script
   adds one row to the table.
2. **The candidates, by script:**
   - `latin`: the addon's fonts as today; the display role falls back to Outfit SemiBold for a language whose letters
     Orbitron lacks (Polish, Czech, Hungarian, Turkish, Danish, Norwegian, French `« »`), decided by the offline check.
   - `latin-ro`, `vietnamese`, `greek`, `cyrillic`: a **bundled Noto Sans** (OFL, no Reserved Font Name: a cut file
     may keep the name), static Regular, Medium and SemiBold cut by `tools/make_fonts.py` to the **whole** Latin,
     Latin Extended, Vietnamese, Greek and Cyrillic blocks, so names the game gives in those scripts are drawn too.
     Budget: at most 600 KB for the three files ([SPEC-09 Q116](../specs/SPEC-09-risks-open-questions.md)).
   - `japanese`: a **bundled Noto Sans JP** cut to the kana blocks, ASCII and the characters of `Locales/jaJP.lua`
     (a few hundred kanji), Regular and SemiBold, regenerated whenever the file changes; a check fails if `jaJP.lua`
     has a character the cut lacks. Budget: at most 800 KB (Q116). No WoW client is Japanese, so the game's fonts
     cannot be relied on, and the Chinese fonts would draw the kanji in their Chinese forms.
   - `hans`, `hant`, `hangul`: **the game's own font** for that alphabet (`STANDARD_TEXT_FONT` on a Chinese or Korean
     client; on another client the files P18 finds). A whole CJK font is 10–20 MB and a cut one would still miss the
     mob and player names of that client, so none is bundled in M19. Where no candidate loads, the language is listed
     but cannot be chosen, with the reason ([SPEC-09 Q117](../specs/SPEC-09-risks-open-questions.md)).
3. **The font also covers the client's script.** Names the game gives (mobs, players, zones) come in the client's
   language, whatever the interface language. The script of a text is the union of the interface language's script
   and the client's: an English interface on a Russian client draws with the Cyrillic candidates, on a Korean client
   with the Korean game font, so a name is never a row of empty boxes
   ([SPEC-09 Q119](../specs/SPEC-09-risks-open-questions.md)). If P18 shows that a font family picks a member per
   letter, M19 may keep Outfit for Latin letters in a family; until then the union rule applies.
4. **Excluded, with the reason written in SPEC-08 §11:** Hebrew and Arabic (no bidi, no Arabic joining), Hindi (no
   Indic shaping) and Thai (marks not placed, no line breaks between words). Pre-shaped strings stored in visual order
   were considered and rejected: the engine wraps lines itself, so a wrapped right-to-left text comes out with its
   lines in the wrong order, and names and numbers put into a sentence at run time would need bidi in Lua. They come
   back only if P18 shows the engine shapes them ([SPEC-09 Q118](../specs/SPEC-09-risks-open-questions.md)).
5. **Machine translations say so.** Every file written by an AI has `LANGUAGE_REVIEW = "machine"` and a header comment;
   the *Language* card says *Machine-translated, needs review by a native speaker* in that language. A native
   speaker's review changes the value to `"reviewed"` in a pull request. A `machine` file must be **complete** (every
   key of `enUS`), so no half-translated language lands; a translator's own file may still be partial (ADR 0009, update
   of 2026-11-29).
6. **No feature switch.** A language is data, not a feature: each translation step lands complete files, English and
   Italian on a Latin client are unchanged, and the font table only acts where the script needs it. Point 2 of ADR 0009
   stands: the interface is English by default and `auto` follows `GetLocale()` when a translation exists, a machine
   one included ([SPEC-09 Q113](../specs/SPEC-09-risks-open-questions.md)); a language without a client (Polish,
   Japanese…) is chosen in the *Language* card.

## Alternatives considered

- **Always fall back to the game's font for a non-Latin language.** No size cost, but on a client of another language
  the files may not exist (P18), Greek and Vietnamese have no client at all, and the look of the addon is lost even
  where it is not needed. Kept only for Chinese and Korean, where bundling is too large.
- **Bundle Noto for every script, CJK included.** Certain coverage, but a full CJK font would multiply the addon's
  size (about 4 MB today) several times, and a cut one would not draw the names of that client. Rejected for Chinese
  and Korean; accepted, cut, for Japanese.
- **A per-locale override for each language.** The same mechanism with more rows: languages of one script share
  fonts, so the table is per script.
- **A feature switch per language.** A complete file has nothing unfinished to hide; a switch would only delay the
  languages and add a release step per language.

## Consequences

- Positive: 22 more languages in 23 files (two for Chinese) can ship; names in another script stop showing as boxes on
  Russian, Chinese and Korean clients; the coverage of every shipped font is checked offline, so a missing letter is a
  failing check, not a report from a player.
- Negative: up to about 1.4 MB of bundled fonts; Chinese and Korean depend on the game's files (P18); Thai, Hebrew,
  Arabic and Hindi are not offered; 22 machine translations wait for native readers; `fonttools` joins `lupa` in CI.
