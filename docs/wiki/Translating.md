# Translating

Azeroth Threatwarden speaks English, Italian, German, French, Spanish, Portuguese, Russian, Ukrainian, Greek,
Vietnamese, Indonesian, Chinese (simplified and traditional), Korean, Japanese, Polish, Czech, Romanian, Hungarian,
Turkish, Dutch, Swedish, Danish, Norwegian (bokmål) and Finnish. **A new language is one file and one line**: no code to change. It
may be **partial**: whatever it lacks shows in English. This page is about the texts of the addon; this manual is in English
only.

> **Not verified in the game yet.** Adding a language this way is checked offline only.

**German, French, Spanish and Portuguese (M19.4), Russian, Ukrainian, Greek, Vietnamese and Indonesian (M19.5),
Chinese, Korean and Japanese (M19.6), Polish, Czech, Romanian, Hungarian and Turkish (M19.7), Dutch, Swedish, Danish,
Norwegian and Finnish (M19.8) are machine-translated.** These translations are made by an AI: each file and the *Language* card
say *machine-translated, needs review by a native speaker*, and a correction from a native speaker is the most useful
pull request you can send. Thai, Hebrew, Arabic and Hindi are not planned: the game draws text left to right without
joining or reordering letters, so they would come out reversed or broken. Words that stay the same in every language
(*Coach*, *Dungeon Focus*, the theme names…) are in the
[glossary](https://github.com/Finland6738/azeroth-threatwarden/blob/main/docs/translations/glossary.md).

## What a language looks like

Every shipped language has a **design preview**: the Monitor window, the *Language* card, the Dungeon Focus and two
plates, drawn from the addon's layout, texts and fonts with invented data. This one is German; the others are in the
[previews folder](https://github.com/Finland6738/azeroth-threatwarden/blob/main/docs/specs/mockups/previews/README.md#languages).
It is not a screenshot: nothing has run in the game yet.

![Design preview of the interface in German: the Monitor window, the Language card, the Dungeon Focus rows and two plates](../specs/mockups/previews/language-deDE.webp)

## Where the texts are

In `AzerothThreatwarden/Locales/`: one file for each language, named after the game's language code (`deDE`, `frFR`,
`esES`, `ptBR`…). `enUS.lua` is the base; every other file translates its keys.

A file has two parts: a small table with the four marks of the language (`LANGUAGE_NAME`, `LANGUAGE_NAME_EN`,
`LANGUAGE_REVIEW`, `LANGUAGE_MACHINE_NOTE`), then `}, function() return {` and every other text, closed by `} end)`.
The *Language* card reads the marks of every language; the rest is built only for English and the language on screen,
so a language nobody chose costs no memory. Changing language therefore takes effect after a reload: the card says so
and offers **Reload now**. A file of your own may also be one plain table, as in `ns.Locale.Register("deDE", { ... })`:
the addon reads both forms.

## The What's new texts

The window that tells the player what changed after an update has its own folder, `AzerothThreatwarden_News/`, loaded by the
addon only when there is something to show. Its texts are in `AzerothThreatwarden_News/Locales/`: the same 25 language codes, one
file each, with `News.Register("deDE", { LANGUAGE_REVIEW = "machine" }, function() return { ... } end)` in place of the core's
`ns.Locale.Register`. The file has no name of the language (the card reads the core's), and its texts are short: a title of at most
34 characters in English and 48 in another language, a line of 60 and 90, *what it is* of 140 and 210 and a step of 64 and 96 (a
Chinese, Japanese or Korean letter counts two). The names of the pages and options inside a text are copied from the core's file of
your language. `python -I -X utf8 tools/check_news.py` and `tools/check_fonts.py` check them like the rest. A correction is welcome
in a pull request, which then sets `LANGUAGE_REVIEW` to `"reviewed"`.

## The legend's texts

The [[Legend|Settings#legend]] page has its own folder too, `AzerothThreatwarden_Legend/`, with one file for each of the 25
languages in its `Locales/`, and `Legend.Register("deDE", { LANGUAGE_REVIEW = "machine" }, function() return { ... } end)`.
A `%d` or `%s` stays where the sentence needs it (a percent sign in such a sentence is written `%%`). The names of pages,
functions and states are copied from the core's file of your language. A missing text shows in English. A new language adds
`<code>.lua` there and its line in `AzerothThreatwarden_Legend/AzerothThreatwarden_Legend.toc`; the tests fail while a
language of the addon has no such file.

## The texts of the reports

The sentences only the reports, the replay, the charts and the export say are in `AzerothThreatwarden_Reports/Locales/`, loaded when you open one
of them. Each file is `ns.Locale.Add("deDE", function() return { ... } end)`, with no marks: the name of the language and who wrote it are in the
core's file. A key is in one of the two folders, never in both. A missing text shows in English.

## Adding a language

1. Copy `enUS.lua` to `<code>.lua`, for example `deDE.lua`.
2. In the first line of the table, write your code: `ns.Locale.Register("deDE", {`. Keep the line
   `}, function() return {` after the four marks, and `} end)` at the end.
3. Set `LANGUAGE_NAME` to the name of your language **in your language** (`"Deutsch"`): the *Language* card shows it.
   Set `LANGUAGE_NAME_EN` to its name in English (`"German"`): the card shows it where the game has no font for your
   letters. Set `LANGUAGE_REVIEW` to `"reviewed"` (a person who speaks the language wrote or read the file).
4. Translate the texts between the quotes. Keep the keys on the left as they are, one `KEY = "text",` per line.
   **Delete the lines you do not translate**: they show in English and keep following it when it changes.
5. In `AzerothThreatwarden/AzerothThreatwarden.toc`, add `Locales\deDE.lua` right after the other lines of
   `Locales\`.
6. For the What's new window, also copy `AzerothThreatwarden_News/Locales/enUS.lua` to `<code>.lua`, translate it the same way
   and list it in `AzerothThreatwarden_News/AzerothThreatwarden_News.toc`. `tools/check_news.py` (part of `tools/check_docs.py`)
   fails while a language of the addon has no such file, so a new language is two files and two TOC lines.
7. For the reports, do the same with `AzerothThreatwarden_Reports/Locales/enUS.lua` and `AzerothThreatwarden_Reports/AzerothThreatwarden_Reports.toc`.
   You may leave it for later: without it the reports are in English.

Optionally, add `## Notes-deDE: …` to the same file: the description in the game's list of addons.

## Who wrote it: the review mark

`LANGUAGE_REVIEW` says who wrote a file: `"source"` for English only, `"machine"` for a file written by an AI,
`"reviewed"` for one written or read through by a native speaker. A `"machine"` file must have **every** key (the
checks refuse a missing one), and the *Language* card shows its *machine-translated* note (`LANGUAGE_MACHINE_NOTE`,
written in that language). If you have read a machine file through and corrected it, change its mark to `"reviewed"`
in your pull request. A file of your own may stay partial.

## Alphabets and fonts

Each language has a **script**, and the addon draws it with a font that has its letters:

| Script | Languages | Font |
|---|---|---|
| Latin | English, Italian, German, French, Spanish, Portuguese, Polish, Czech, Hungarian, Turkish, Indonesian, Dutch, Swedish, Danish, Norwegian, Finnish | the addon's own fonts; the window titles in Outfit SemiBold where Orbitron lacks a letter |
| Latin (Romanian), Vietnamese, Greek, Cyrillic | Romanian, Vietnamese, Greek, Russian, Ukrainian | Noto Sans, shipped with the addon |
| Japanese | Japanese | Noto Sans JP, shipped with the addon and cut to the characters of `jaJP.lua` |
| Chinese, Korean | Chinese (simplified and traditional), Korean | the game's own font on a client of that language; Noto Sans SC (simplified Chinese) and Noto Sans KR (Korean), shipped with the addon, on any other client; traditional Chinese keeps the game's font alone and is not selectable where the game does not load it |

A Latin language needs nothing more than its file. A language of another script also has one row in the table of
`AzerothThreatwarden/UI/Theme.lua` (`Theme.SCRIPT_OF`), already there for the languages above. Names the game gives
(mobs, players) come in the language of the game client: an English interface on a Russian, Chinese or Korean client
is drawn with that client's script, so those names are readable. The **name** of a player, pet or mob, wherever the
addon shows it, is drawn with the font of **its own** script, whatever the language of the interface or of the client:
a Korean or Russian name in the bars of an English interface on an English client is readable too.

Write Vietnamese in precomposed letters, Romanian with `ș ț` (comma below, never `ş ţ`), and every capital letter in
the file itself: the addon never changes the case of a translated text (the Turkish `i` would go wrong: write
*GÜVENLİ*, not *GÜVENLI*). Write quotes as `"`: the addon's Latin font has no `„`. Polish, Czech, Hungarian,
Turkish, Danish and Norwegian (`ø`) have letters the title font (Orbitron) lacks, so their window titles are drawn in
Outfit SemiBold;
`tools/check_fonts.py` says when a language needs this (`Theme.DISPLAY_FALLBACK`).

Chinese and Korean are drawn with the game's font, so their files hold only Han characters or hangul, CJK punctuation,
full-width forms and the Latin letters of English (no `−` minus: write `-`; no Han character in Korean); the offline
check (`tools/check_fonts.py`) names any other. Japanese is drawn with a Noto Sans JP cut to the characters of
`jaJP.lua`: after changing that file, run `python tools/make_fonts.py --only jp` (it downloads the full font once) and
send the two new font files too; the check fails while a character is missing from the cut.

## Rules for the texts

- **Placeholders** (`%s`, `%d`, `%.1f`, `%%`) are filled with names and numbers. Keep the same ones, **in the same
  order** as in English, and write a percent sign as the English line does. If your grammar needs another order,
  rephrase the sentence.
- **No colour or picture codes** (`|c`, `|r`, `|T`), **no empty text**, no space at either end, and only keys that
  exist in English.
- **Tone**: clear, short, with a light fantasy voice, not too technical. Say only what the addon knows: a prediction
  stays *may* and *about*, never *will*; an unknown value is unknown.
- **The Coach and the alerts** (keys starting with `COACH_` and `ALERT_`): never name a class, an ability, a spell, an
  item or a stance, never give a cause, never blame anyone, never ask to write to others. The one advice about spells
  is the generic *lower ranks*, without a number; a tank is never told to stop or ease off. The Coach's messages should
  stay short (about 60 characters).
- **Words of the game**: write them as the game does in your language. *Threat* and *Aggro* may stay in English if
  your players say them so. The names of the addon and of its features stay in English (see the glossary).
- **Placeholders with a position** (`%2$s`) are not used: rephrase the sentence instead.
- **Short places**: the state words, the three tabs of the small window (*Monitor*, *Reports*, *Settings*), the
  small marks (keys starting with `MARK_`), the words of the nameplates (the state badge, the reason, the call icon
  names, the short advice `COACH_SHORT_*`, at most 24 characters) and the *Pull in* cell of the Dungeon Focus must stay
  short; the tests say which one does not fit. A Chinese, Japanese or Korean character counts as two Latin ones.

## Checking your file

With Python, from the folder of the repository:

```
python -I -X utf8 tools/check_addon.py
python -m pip install --user lupa==2.8 fonttools==4.68.0
python -X utf8 tools/check_fonts.py
python -X utf8 Tests/run_tests.py test_locales
python -X utf8 Tests/run_tests.py test_ui_texts
python -X utf8 Tests/run_tests.py test_coach_wording
```

`check_addon.py` refuses unknown keys, wrong placeholders, colour codes, empty texts, a missing `LANGUAGE_NAME`,
`LANGUAGE_NAME_EN` or `LANGUAGE_REVIEW`, a `"machine"` file with a missing key and a wrong place in the TOC; the
missing keys of a file of your own are only counted, as a warning. `check_fonts.py` refuses a letter the font of your
script does not have. The tests check that the short words fit and
the rules of the Coach that a program can check (English class and ability names, numbers). The rest is read by a
person: if your language has its own class and ability names, say so in the pull request so they join the test's list.

Whoever has the repository can also draw the previews again after a change (headless Chrome or Edge and Pillow):
`python -X utf8 tools/make_mockups.py language-` writes the sheets and `python -X utf8 tools/make_mockups.py --cuts`
lists the texts that do not fit. A new language of the TOC gets its sheet by itself.

## Trying it in the game

Copy the addon folder into `Interface/AddOns` and start the game (a new file needs a restart; later changes need only
`/reload`). A client in your language uses it by itself; otherwise choose it in **Settings → Language** and press
**Reload now**. Walk through the window, the settings and a [[demo|Threat-Monitor#demo-mode]] fight, and look for text
that is cut.

**Limit:** the addon has not been tried in the game with alphabets other than Latin: the fonts per script are checked
offline only. With **Font → Game font** a Cyrillic, Chinese or Korean language uses the game's font for its letters,
and Greek, Vietnamese, Romanian and Japanese keep the addon's (the game has none for them). Say in the pull request
what you saw.

## Sending it

Open a pull request on [GitHub](https://github.com/Finland6738/azeroth-threatwarden) with your file and the TOC line.
Sign off your commits (`git commit -s`, the Developer Certificate of Origin); your work is released under the
[GNU GPL v3.0](https://github.com/Finland6738/azeroth-threatwarden/blob/main/LICENSE). Put **no personal data** in the
files or the pull request. See [CONTRIBUTING](https://github.com/Finland6738/azeroth-threatwarden/blob/main/CONTRIBUTING.md).
