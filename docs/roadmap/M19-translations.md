# M19 — Interface translations

**Goal:** the interface in every feasible language of the owner's list of 28: English, Chinese, Spanish, Portuguese,
Russian, Japanese, German, French, Italian, Korean, Polish, Turkish, Vietnamese, Thai, Indonesian, Ukrainian, Dutch,
Czech, Romanian, Hungarian, Greek, Swedish, Finnish, Norwegian, Danish, Hebrew, Arabic, Hindi. The owner's decision of
2026-12-09 (SPEC-00 D65). Only the interface strings (`Locales/`, about 1,380 keys): the manual stays in English only
([ADR 0028](../adr/0028-the-wiki-is-in-english-only.md)). The translations are made by an AI and say so.

**Exit criterion:** 22 new languages in 23 files (two for Chinese), each complete, marked *machine-translated, needs
review by a native speaker* in its file and in the *Language* card; every shipped language is drawn with a font that
covers its letters (checked offline); names the game gives in the client's script are never empty boxes; Thai, Hebrew,
Arabic and Hindi are documented as excluded with the reason; English stays the default, and `auto` picks the client's
language when a translation exists.

*State (2026-12-09): M19.1 done (the specification, SPEC-08 §11; probe question P18 in SPEC-08 §1; ADR 0029; SPEC-09
Q113–Q123); M19.2 done (the locale infrastructure, the fonts per script, the checks); M19.3 done (P18 in the probe, not
run in the game); M19.4–M19.9 done (the translations and a preview sheet per language); M19.10 done (the in-game checklist, not run); M19.R done (`v0.19.0`).*

> **Decided by the owner (2026-12-09).** Translate the interface into "all possible" of the 28 languages above; the
> wiki stays in English only.
>
> **Proposed, waiting for the owner** ([SPEC-09 Q113–Q123](../specs/SPEC-09-risks-open-questions.md)): `auto` picks a
> machine translation too (Q113); `itIT` is marked reviewed (Q114); one neutral Spanish file with `esMX` as an alias,
> Brazilian Portuguese with `ptPT` as an alias, two Chinese files, addon codes such as `plPL` and `nbNO` (Q115); a font
> budget of 600 KB for Noto Sans and 800 KB for the Japanese cut (Q116); Chinese and Korean not selectable where the
> game's font does not load (Q117); Thai, Hebrew, Arabic and Hindi excluded (Q118); the font follows the client's
> script too, so game names are readable (Q119); no `GetOSLocale` for `auto` (Q120); placeholders in the English order
> (Q121); brand and feature names kept in English (Q122); `v0.19.0`, then `v1.0.0` after M19 (Q123).
>
> **What the dump says** (`../WoW-Addons/docs/api.json`, interface 16001, build 70170; consulted on 2026-12-09, never
> copied, [ADR 0002](../adr/0002-wow-forever-target-and-api-dump.md)). `GetLocale()` returns a `cstring`;
> `C_LFGList`'s `WowLocale` lists the eleven client languages (enUS, koKR, frFR, deDE, zhCN, zhTW, esES, esMX, ruRU,
> ptBR, itIT); `GetAvailableLocales` and `GetOSLocale` exist; `CreateFontFamily` takes members with an `alphabet` of
> type `FontAlphabet` (whose values the dump does not give), and `GetFontObjectForAlphabet` exists. Which font files a
> client has, whether a font family picks a member per letter, and whether the text engine orders or joins letters,
> the dump cannot say: probe question **P18**.
>
> **What the fonts cover** (fontTools on `Media/Fonts/`, 2026-12-09). Outfit and JetBrains Mono: every Latin language
> of the list except Romanian (`ș ț`) and Vietnamese; no Greek, Cyrillic, CJK, Thai, Hebrew, Arabic or Devanagari.
> Orbitron (the window titles) also lacks Polish, Czech, Romanian, Hungarian and Turkish letters, `ø` and `« »`.

## Feasibility in short

The full table, with the game's and the addon's fonts per language, is
[SPEC-08 §11.1](../specs/SPEC-08-quality-probe-release.md#111-fattibilità-per-lingua) (Italian). *[P18]* marks what only
the game can confirm (a hypothesis until then).

| Verdict | Languages | Font |
|---|---|---|
| **Ship** | German `deDE`, French `frFR`, Spanish `esES` (`esMX`), Portuguese `ptBR` (`ptPT`), Polish `plPL`, Czech `csCZ`, Hungarian `huHU`, Turkish `trTR`, Indonesian `idID`, Dutch `nlNL`, Swedish `svSE`, Danish `daDK`, Norwegian `nbNO`, Finnish `fiFI` | the addon's fonts; titles in Outfit SemiBold where Orbitron lacks a letter |
| **Ship with a font** | Russian `ruRU`, Ukrainian `ukUA`, Greek `elGR`, Vietnamese `viVN`, Romanian `roRO` | a bundled Noto Sans (Latin, Greek, Cyrillic, Vietnamese) |
| **Ship with a font** | Japanese `jaJP` | a bundled Noto Sans JP cut to the file's characters |
| **Ship with a font** | Chinese `zhCN` and `zhTW`, Korean `koKR` | the game's own font for that alphabet; not selectable where it does not load *[P18]* |
| **Excluded** | Thai, Hebrew, Arabic, Hindi | the game's text engine does no right-to-left ordering, no Arabic joining, no Indic shaping and no Thai line breaking *[P18]*; pre-reversed strings break on wrapped lines |

Only German, French, Spanish, Portuguese, Russian, Korean, Chinese (and the existing English and Italian) can be picked
by `GetLocale()`; every other language is chosen in the *Language* card.

| Step | Model | Effort |
|---|---|---|
| M19.1 Specification and feasibility of the translations | Opus | high |
| M19.2 Locale infrastructure and fonts | Opus | high |
| M19.3 Probe check P18: languages and fonts of the client | Opus | high |
| M19.4 Translations: German, French, Spanish, Portuguese | Opus | medium |
| M19.5 Translations: Russian, Ukrainian, Greek, Vietnamese, Indonesian | Opus | medium |
| M19.6 Translations: Chinese (simplified and traditional), Korean, Japanese | Opus | high |
| M19.7 Translations: Polish, Czech, Romanian, Hungarian, Turkish | Opus | medium |
| M19.8 Translations: Dutch, Swedish, Danish, Norwegian, Finnish | Opus | medium |
| M19.9 Design previews per language and the width review | Sonnet | medium |
| M19.10 In-game checklist M19 | Sonnet | low |
| M19.R Release preparation `v0.19.0` | Sonnet | medium |

The translation steps are Opus because the wording carries the Coach's rules (no promise, no blame, no class or
ability named) into each language; the East Asian step is *high* because it also cuts the Japanese font and checks the
widths of wide characters.

**Switch.** None ([ADR 0029](../adr/0029-each-interface-language-draws-with-a-font-that-covers-its-script.md) point
6): a language is data, each translation step lands **complete** files (the check refuses a `machine` file with a
missing key), and English and Italian on a Latin client are unchanged. A language that a release carries before M19.R
is complete and labelled, so nothing half-done is shown.

**Size of a translation step.** About 1,380 strings per language, at most five languages per step. A step that cannot
finish every language ships the complete ones and leaves the rest to a follow-up step with the same scope: a language
never lands partial.

### M19.1 — Specification and feasibility of the translations
- Branch: `step/m19-0-plan`
- Session: Opus, high
- Depends on: `v0.18.0`, the wiki in English only (ADR 0028)
- Spec: ADR 0009, 0028; SPEC-08 §7; SPEC-01 §10; SPEC-03 (the *Language* card); `UI/Theme.lua`; SPEC-00 D65
- Scope: SPEC-08 §11 *Lingue dell'interfaccia (M19)*: the **feasibility table** per language (code, `GetLocale()` or
  the card only, script, the addon's fonts measured with fontTools, the game's fonts, direction and shaping, verdict
  and why); the **font strategy** (a font per script, ADR 0029); the **translation workflow** (the *machine* mark, the
  glossary, placeholders and word order, the narrow places, the tests, the release note); probe question **P18** in
  SPEC-08 §1; SPEC-09 R24 and Q113–Q123; SPEC-00 §5 and D65; SPEC-01 §10; this file and the roadmap rows.
- Done when:
  - [x] Every language of the list has a verdict with its reason and its source; every claim the game must confirm is
    marked P18; the font strategy is an ADR; `check_docs.py` passes.
- Real client: none (specification).
- *Done (2026-12-09)*: SPEC-08 §11 (the table: 14 languages ship with the addon's fonts, 8 with a font for their
  script, Thai, Hebrew, Arabic and Hindi excluded; rules LOC-05–LOC-10), P18 in SPEC-08 §1, ADR 0029 (amends ADR 0009
  points 1 and 2), SPEC-09 R24 and Q113–Q123, SPEC-00 §5 and D65, SPEC-01 §10. No code changes; no switch.

### M19.2 — Locale infrastructure and fonts
- Branch: `step/m19-2-locale-fonts`
- Session: Opus, high
- Depends on: M19.1
- Spec: SPEC-08 §11.2–§11.4 (LOC-05–LOC-10); SPEC-01 §10; ADR 0029; SPEC-09 Q113–Q122
- Scope:
  - `Core/Locale.lua`: the aliases `esMX` → `esES` and `ptPT` → `ptBR` (Q115); `LANGUAGE_REVIEW` read per language
    (`source`, `machine`, `reviewed`); `itIT` marked as Q114 proposes; `auto` as Q113 and Q120 propose.
  - `UI/Theme.lua`: the script of each language and the client's (Q119), the candidate fonts per script and role, the
    first that loads; the display role falling back to Outfit SemiBold where Orbitron lacks a letter;
    `Compat.GameFontPath` extended to the game's fonts per alphabet (Compat rows checked against the dump).
  - `tools/make_fonts.py`: Noto Sans (Regular, Medium, SemiBold; Latin, Latin Extended, Vietnamese, Greek, Cyrillic)
    and the Noto Sans JP cut from `Locales/jaJP.lua` (run again by M19.6), with their OFL files; `docs/third-party.md`.
  - The checks: `tools/check_addon.py` refuses an incomplete `machine` file and a font over its budget (Q116); a font
    coverage check with fontTools (LOC-07), with `fonttools` pinned in CI next to `lupa`.
  - The mock client measures wide characters as two (LOC-10); `test_ui_texts.lua` covers the plates' texts and the
    Dungeon Focus rows.
  - The *Language* card becomes a list: each language in its own name and font, the *machine* note
    (`LANGUAGE_MACHINE_NOTE`, in `enUS` and `itIT`), a language whose font does not load shown but not selectable with
    its reason (Q117).
  - `docs/translations/glossary.md` (Q122: the kept names, threat, aggro, roles, the reliability categories, the
    states, the call icons), and the wiki page *Translating* (the scripts, the *machine* mark, the excluded languages).
  - `Tests/new_locale.py` also tries a language of another script.
- Done when:
  - [x] English and Italian look and behave as before on a Latin client (the existing tests pass unchanged); a test
    language of each script gets its fonts; an English interface on a mock Russian, Korean or Chinese client gets the
    font of that script; a `machine` file with a missing key fails `check_addon.py`; the coverage check fails on a
    letter a font lacks; the card lists, marks and refuses as written.
- Tests: `test_locales.lua`, `test_language.lua`, `test_theme.lua`, `test_ui_texts.lua`, `test_settings.lua`,
  `test_compat.lua`, the font coverage check.
- Real client: the fonts per script (P18); the card's list with names in several scripts.
- *Done (2026-12-09)*: `Core/Locale.lua` (aliases, `Review`, `Text`, `Usable`), the script table of `UI/Theme.lua`
  with the union of Q119 and `Compat.GameFontPath` per alphabet (row `ui.GameFonts`, P18), Noto Sans (493 KB) and Noto
  Sans JP (229 KB, kana only until M19.6) cut by `tools/make_fonts.py` (the arrows from Outfit), `check_addon.py`
  (review mark, complete `machine` files, font budgets), `tools/check_fonts.py` (LOC-07, `fonttools` pinned in CI),
  the mock's wide characters and LOC-10 in `test_ui_texts.lua`, the *Language* card as a list, the glossary, the wiki
  page *Translating*, `new_locale.py` with a Cyrillic language. The existing tests changed only where they counted the
  assets and fonts, listed the API table or clicked the old language pills. Not verified in the game.

### M19.3 — Probe check P18: languages and fonts of the client
- Branch: `step/m19-3-probe-p18`
- Session: Opus, high
- Depends on: M19.2 (the bundled fonts the samples use)
- Spec: SPEC-08 §1 (P18), PRB-01–PRB-06
- Scope: P18 in the probe addon (read only, nothing sent, no game setting written), its stub, `tools/check_probe.py`,
  the guide and the results template: the locale part, the game's font files that load and `Enum.FontAlphabet`, the
  font family with a mixed line, the samples window with the owner's notes, positional `string.format`.
- Done when:
  - [x] The probe offers P18 offline with the context stamp and the export as the other checks; the export holds no
    name of a player, mob or realm.
- Tests: the probe's own checks and its mock run.
- Real client: P18 itself, run by the owner (on `v0.23.0`, by the owner's decision of 2026-12-13).
- *Done (offline, 2026-12-09)*: `Checks_Languages.lua` (in the TOC, probe version 19.3.0) with P18 as SPEC-08 §1
  writes it, read only and sending nothing. `/atwp run P18` reads the client's languages (`GetLocale`,
  `GetAvailableLocales` both ways, `GetOSLocale` and `C_Intl.GetCurrentLocale` only as form and code), the four
  interface font globals (file names only), `Enum.FontAlphabet`, which of 17 game font files and of the 11 fonts of the
  installed addon load (`SetFont` on a hidden font string of the probe), the file `GameFontNormal` uses per alphabet,
  a font family of the probe (Outfit and Noto Sans) with its mixed line measured against its two parts, the 13 sample
  rows (width; Thai and Japanese also in a 90-pixel box, lines) and positional `string.format`; each client language
  keeps its own record. `/atwp show P18` opens the samples window and `/atwp note P18 <row>
  ok|boxes|reversed|apart|wrap` writes the owner's look; the verdict follows the table of SPEC-08 P18 and stays `todo`
  until the addon's fonts load. `tools/check_probe.py` fails if P18 names a call that casts, targets, sends or gives a
  name, or writes a font object of the game. P18 stub in the registry; P1's census grows to 115 APIs. Guide and the
  P18 row of the release checklist. Smoke-tested against a throwaway mock client (English, Korean, no addon, secret
  answers, a *boxes* note). Not run in the game.

### M19.4 — Translations: German, French, Spanish, Portuguese
- Branch: `step/m19-4-translations-western`
- Session: Opus, medium
- Depends on: M19.2
- Spec: SPEC-08 §11.3; the glossary; the wiki page *Translating*
- Scope: `Locales/deDE.lua`, `frFR.lua`, `esES.lua` (neutral Spanish, also for `esMX`), `ptBR.lua` (also for `ptPT`),
  complete and marked `machine`, with their TOC lines and `## Notes-<code>` in both TOCs; their column of the glossary;
  the class and ability names of these clients in `test_coach_wording.lua`.
- Done when:
  - [x] Each file has every key, passes `check_addon.py`, the coverage check and the locale, width and Coach tests; the
    card shows each language with its *machine* note.
- *Done* (2026-12-09): `deDE`, `frFR`, `esES`, `ptBR` complete (1382 keys each) and `machine`; TOC lines and
  `## Notes-deDE`, `-frFR`, `-esES`, `-esMX`, `-ptBR` in both TOCs; their columns of the glossary (Portuguese
  *INDEFINIDO* for the unknown state, which *DESCONHECIDO* does not fit; call icon words chosen so that none sounds
  like another). `test_locales.lua`: the four are complete, their intended identical keys, the game's marker words of
  each language, and a call icon word may have non-ASCII letters (*Schlüssel*) and is measured against the glossary's
  60 points instead of 8 bytes; `test_coach_wording.lua`: their class and ability names. No `DISPLAY_FALLBACK` needed
  (no title has a letter Orbitron lacks). Not verified in the game.
- Tests: `test_locales.lua`, `test_ui_texts.lua`, `test_coach_wording.lua` (no new test file).
- Real client: the four languages on their own clients (the client picks them).

### M19.5 — Translations: Russian, Ukrainian, Greek, Vietnamese, Indonesian
- Branch: `step/m19-5-translations-noto`
- Session: Opus, medium
- Depends on: M19.2
- Spec: as M19.4
- Scope: `ruRU.lua`, `ukUA.lua`, `elGR.lua`, `viVN.lua`, `idID.lua`, as M19.4; the first four use the bundled Noto
  Sans; Vietnamese written in precomposed letters (NFC).
- Done when:
  - [x] As M19.4; the coverage check proves every letter is in Noto Sans.
- *Done* (2026-12-09): `ruRU`, `ukUA`, `elGR`, `viVN` (NFC), `idID` complete (1382 keys each) and `machine`; TOC lines
  and `## Notes-<code>` in both TOCs; their columns of the glossary (Indonesian *TAK JELAS* for the unknown state;
  call icon words changed where the plain one sounds like another: *Кувалда*, *Горн*, *Φωτιά*, *Σάλπιγγα*, *Kèn*,
  *Martil*). `check_fonts.py` finds every letter in Noto Sans (and the Indonesian ones in the Latin fonts).
  `test_locales.lua`: the five are complete, their intended identical keys, the plain marker words of each language,
  and a call icon word may begin with a Cyrillic or Greek capital (the check lowers both alphabets);
  `test_coach_wording.lua`: the Russian client's class and ability names, matched as whole words in Cyrillic too;
  `test_theme.lua`: the English interface on a Russian client is now chosen, since *Automatic* picks Russian there.
  The thousands separator is a point (`check_addon.py` reads a no-break space as empty). The five files have the
  form of the fix *Load only the chosen language* (SPEC-08 LOC-11, SPEC-09 Q124: four marks, then a builder): with
  eleven languages 4 374 KB after loading (5 949 before that fix), budget 5 400 unchanged. Not verified in the game.
- Tests: as M19.4.
- Real client: Russian on a Russian client and on another; Greek and Vietnamese with the bundled font.

### M19.6 — Translations: Chinese (simplified and traditional), Korean, Japanese
- Branch: `step/m19-6-translations-east-asian`
- Session: Opus, high
- Depends on: M19.2
- Spec: as M19.4; SPEC-08 §11.2 (the game's font, the Japanese cut); Q115–Q117
- Scope: `zhCN.lua`, `zhTW.lua` (traditional characters and Taiwan's terms, not a conversion), `koKR.lua`, `jaJP.lua`,
  as M19.4; the Noto Sans JP cut regenerated from `jaJP.lua` within its budget; the widths of wide characters in every
  narrow place.
- Done when:
  - [x] As M19.4; the Japanese cut covers every character of `jaJP.lua` and stays within 800 KB; every narrow text
    fits with wide characters counted double.
- *Done* (2026-12-09): `zhCN`, `zhTW` (traditional characters and the terms of Taiwan: *視窗*, *設定*, *資料*, *名條*,
  *門檻*, written on their own), `koKR` and `jaJP` complete (1382 keys each) and `machine`, in the form of the fix *Load
  only the chosen language*; TOC lines and `## Notes-<code>` in both TOCs; their columns of the glossary (a third
  table per section). Chinese and Korean hold only the characters the game's font is checked for (`check_fonts.py`):
  the minus of `MARK_DOWN` is `-`, no Han character in Korean. The Noto Sans JP cut regenerated from `jaJP.lua`: 440 KB
  in two files (budget 800). `test_locales.lua`: the four are complete, their intended identical keys, the marker words
  of the Chinese and Korean clients and the plain Japanese ones, and a call icon word of Han, kana or hangul is two
  characters at least, measured in characters; `test_coach_wording.lua`: the class and ability names of the Chinese
  (both) and Korean clients, found anywhere in a text (no spaces between words); `test_init.lua`: the four files.
  Every narrow place fits with wide characters counted double. With fifteen languages 4 375 KB after loading (budget
  5 400 unchanged). Not verified in the game.
- Tests: as M19.4.
- Real client: Chinese and Korean on their own clients and on an English one (P18); Japanese on any client.

### M19.7 — Translations: Polish, Czech, Romanian, Hungarian, Turkish
- Branch: `step/m19-7-translations-central`
- Session: Opus, medium
- Depends on: M19.2
- Spec: as M19.4
- Scope: `plPL.lua`, `csCZ.lua`, `roRO.lua` (with `ș ț`, never `ş ţ`, drawn with Noto Sans), `huHU.lua`, `trTR.lua`
  (capitals written in the file: `İ`, `I`), as M19.4.
- Done when:
  - [x] As M19.4; the titles fall back to Outfit SemiBold where Orbitron lacks a letter.
- *Done* (2026-12-09): `plPL`, `csCZ`, `roRO` (`ș ț`, Noto Sans), `huHU` and `trTR` (capitals written, `İ`) complete
  (1382 keys each) and `machine`, in the lazy form; TOC lines and `## Notes-<code>` in both TOCs; their columns of the
  glossary (a fourth table per section). `Theme.DISPLAY_FALLBACK` names Polish, Czech, Hungarian and Turkish, as
  `check_fonts.py` asks (their titles in Outfit SemiBold); quotes are `"`, since Outfit has no `„`. `test_locales.lua`:
  the five are complete, their intended identical keys, the plain words of the markers' shapes (no client), and the
  small letters of Latin-1 and Latin Extended-A for a call icon word with an accented capital (*Śnieg*, *Şimşek*);
  `test_theme.lua`: Polish is now in the fallback list itself; `test_init.lua`: the five files. No class or ability
  names to add to `test_coach_wording.lua`: none of the five has a client. Narrow places: Hungarian *Jelentés* for the
  compact tab, `~%d s` for the *Pull in* cell in Hungarian and Turkish. With twenty languages 4 382 KB after loading
  (budget 5 400 unchanged). Not verified in the game.

### M19.8 — Translations: Dutch, Swedish, Danish, Norwegian, Finnish
- Branch: `step/m19-8-translations-north`
- Session: Opus, medium
- Depends on: M19.2
- Spec: as M19.4
- Scope: `nlNL.lua`, `svSE.lua`, `daDK.lua`, `nbNO.lua` (bokmål), `fiFI.lua` (long compound words: the narrow places
  first), as M19.4.
- Done when:
  - [x] As M19.4.
- *Done* (2026-12-09): `nlNL`, `svSE`, `daDK`, `nbNO` (bokmål) and `fiFI` complete (1382 keys each) and `machine`, in
  the lazy form; TOC lines and `## Notes-<code>` in both TOCs; their columns of the glossary (a fifth table per
  section). `Theme.DISPLAY_FALLBACK` adds Danish and Norwegian, as `check_fonts.py` asks (Orbitron has no `ø`).
  `test_locales.lua`: the five are complete, their intended identical keys, the plain words of the markers' shapes (no
  client); `test_init.lua`: the five files. No class or ability names to add to `test_coach_wording.lua`: none of the
  five has a client. Narrow places: the compact tabs (*Rapport*, *Alternativ*, *Opsætning*, *Oppsett*, *Seuranta*),
  *Ingen enh.* / *Geen eenh.* / *Ei yksikk.* at the right of a plate, the Dutch state *LET OP*, short Finnish words in
  the Combat view card. With twenty-five languages 4 385 KB after loading (budget 5 400 unchanged). Not verified in the
  game.
- Tests: as M19.4.
- Real client: the five languages chosen in the card on an English client.

### M19.9 — Design previews per language and the width review
- Branch: `step/m19-9-previews`
- Session: Sonnet, medium
- Depends on: M19.4–M19.8
- Spec: ADR 0013; SPEC-08 §11.3 (LOC-10); ui-style
- Scope: `tools/make_mockups.py` draws the compact window, the Settings window with the *Language* card, a plate and
  a Dungeon Focus row in each language, with the font §11.2 gives it (Chinese and Korean with a stand-in font, labelled,
  since the game's font is not in the repository); a contact sheet per language in `docs/specs/mockups/previews/`; any
  text cut in a preview becomes a shorter string in its file (no layout change without a reason); the wiki page
  *Translating* shows one sheet.
- Done when:
  - [x] Every shipped language has its sheet; no text is cut; the previews say they are previews with invented data.
- *Done* (2026-12-10): 25 sheets (`language-<code>.webp`, `tools/mockup_languages.py`), `make_mockups.py --cuts` finds
  nothing cut; one string shortened (`idID` `UNIT_YOU`); the Coach strip is not on the sheets (it cuts long lines by
  design, English too: SPEC-09 Q125).
- Tests: the mockup tool's own checks; `test_ui_texts.lua` for any shortened string.
- Real client: none (previews).

### M19.10 — In-game checklist M19
- Branch: `step/m19-10-checklist`
- Session: Sonnet, low
- Depends on: M19.9
- Spec: SPEC-08 §4
- Scope: `docs/checklists/M19.md` (P18; each language once in the window, Settings, a plate and the Dungeon Focus;
  `auto` on each client the owner can install; game names on a Russian, Korean or Chinese client with an English
  interface; questions Q113–Q123) and the checklists index.
- Done when:
  - [x] `M19.md` covers every *Real client* line of M19.2–M19.9.
- Real client: the checklist is for the owner to run, on `v0.23.0` (owner's decision of 2026-12-13).
- *Done* (2026-12-10): `docs/checklists/M19.md`: P18, the card, the 25 languages in the window, Settings, a plate and the
  Dungeon Focus, *Automatic* and the game's names per client, the memory of the lazy loading, Q113–Q123 and Q125, and
  the table of every *Real client* line. Added to the checklists index. Not run.

### M19.R — Release preparation `v0.19.0`
- Branch: `chore/release-v0.19.0`
- Session: Sonnet, medium
- Depends on: M19.10, the tag `v0.18.0` and the owner's word
- Spec: SPEC-08 §6, §11.4; ADR 0014; `docs/RELEASING.md`
- Scope: changelog promoted to `0.19.0` with the release note of §11.4 (the languages, machine-translated and waiting
  for native review, how to correct them, the four excluded languages and why, nothing verified in the game); READMEs,
  wiki and the CurseForge draft (its list of languages); the dry run (with `--long`), then the tag `v0.19.0` and its
  GitHub Release, on the owner's word.
- Done when:
  - [x] The checks and the dry run are green, and the tag `v0.19.0` and its GitHub Release exist.
- *Done* (2026-12-10): on the owner's word («not yet release v0.19.0»: `v0.19.0` now, `v1.0.0` not yet), changelog
  promoted with the release note of §11.4, README, wiki and CurseForge draft updated; no switch changed
  (`timetopull` and `preaggro` stay off). The tag follows the merge of this change. Nothing is verified in the game.
