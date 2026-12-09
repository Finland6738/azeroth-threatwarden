# 0009. A multilingual interface (English by default, Italian); documentation languages

- Status: Accepted
- Date: 2026-11-25 (the owner's request; the approach of Azeroth Accord, ADR 0015 there)

## Context

The owner speaks Italian and plays with an Italian guild; the addon is published for every WoW Forever player. The
owner asked for a real multilingual design, with English as the default and Italian from the start.

## Decision

1. Every visible string is an AceLocale key. `Locales/enUS.lua` is the base and the fallback; `Locales/itIT.lua` ships
   from the first release (`v0.1.0`). Another language is **one more file** in `Locales/` and one line in the TOC, with
   no code change; a translator guide comes in M8.
2. The language follows the game client (`GetLocale()`); locales without a file fall back to English. A setting
   *Language: Automatic / English / Italiano* can force one (proposed in
   [SPEC-09 Q5](../specs/SPEC-09-risks-open-questions.md), applied as proposed until the owner decides).
3. `Tests/test_locales.lua` (from M1.3) fails when a key exists in one table only, a string is empty, placeholders differ
   in kind or order, a key used in the code is missing in English, or a string is identical in both languages without
   being on the short list of intended ones.
4. **Documentation**: README, ADRs, CONTRIBUTING, CHANGELOG, code, comments, commits, issues and pull requests in
   English; `README.it.md` was the Italian front page (removed: the README is in English only, [ADR 0030](0030-the-readme-is-in-english-only.md)); the specification in `docs/specs/` is in **Italian**, with code
   names, APIs and interface texts in English; ~~**the user manual is bilingual**: every `docs/wiki/<Page>.md` has an
   Italian twin `<Page>-it.md` with the same images, and `tools/check_docs.py` checks it.~~ *Amended by
   [ADR 0028](0028-the-wiki-is-in-english-only.md) (2026-12-08): the user manual is in English only.*
5. The `/atw debug` report is not translated: it is pasted into English bug reports. Names the game gives (mobs,
   zones, spells) are never translated by the addon.

## Consequences

- Positive: usable in Italian from the first release; other languages are cheap to add.
- Negative: two READMEs, two wiki pages per topic and two locale files to keep in step (checked by tools).

## Update (2026-11-25, M1.1)

Point 2 (a setting that forces the language) cannot be built on AceLocale: AceLocale registers only the table of the
client's language, and the only way to change that choice is the global `GAME_LOCALE`, which would change the language
of every Ace addon of the player. So the language tables are the addon's own: each file in `Locales/` registers its
strings with `ns.Locale.Register(code, strings)` whatever the client's language, and at `ADDON_LOADED`, once the saved
data is read, `Core/Locale.lua` picks the active one from `account.settings.language` (`auto` follows `GetLocale()`,
`enUS` and `itIT` force it); `ns.L` answers in that language with English as the fallback. A change in Settings takes
effect after `/reload`, and Settings offers *Reload now*. Point 1 reads "every visible string is a key of
`Locales/enUS.lua`"; points 3–5 are unchanged ([SPEC-01 §10](../specs/SPEC-01-platform-architecture.md#10-lingue-corelocalelua)).
AceLocale is not embedded ([ADR 0005](0005-embedded-ace3-savedvariables-and-schema-versions.md), update).

## Update (2026-11-29, M8.5)

Point 1 is now literal: another language is one file in `Locales/` (with `LANGUAGE_NAME`, its name in itself) and one
TOC line. The list of languages a player can choose is derived from the registered tables, so no code changes. A
language other than Italian may be partial (missing keys show in English; `tools/check_addon.py` warns with their
number); `enUS` stays the base and `itIT` stays complete. Point 3 applies in full to `itIT`; for other languages the
missing and identical-to-English checks do not apply. The translator guide is the wiki page
[Translating](../wiki/Translating.md) ([SPEC-08 §7](../specs/SPEC-08-quality-probe-release.md#7-traduzioni-e-controlli-delle-lingue-m85)).

## Update (2026-12-09): the wiki is in English only

Point 4 is amended by [ADR 0028](0028-the-wiki-is-in-english-only.md), owner's decision of 2026-12-08: the user manual
in `docs/wiki/` is in English only, and `tools/check_docs.py` fails if an Italian page `<Page>-it.md` comes back. The
interface in English and Italian, `README.it.md` and the Italian specification are unchanged.

## Update (2026-12-09, M19.1): every feasible language, a font per script

The owner asked for the interface in every feasible language of a list of 28 (milestone
[M19](../roadmap/M19-translations.md)). [ADR 0029](0029-each-interface-language-draws-with-a-font-that-covers-its-script.md)
amends point 1: a language of a script other than Latin adds one row to the font table of `UI/Theme.lua` besides its
file and TOC line, and a file written by an AI says so (`LANGUAGE_REVIEW = "machine"`) and is complete. Point 2 is
unchanged: English by default, `auto` follows `GetLocale()` when a translation exists; a language the game has no
client for is chosen in the *Language* card. Thai, Hebrew, Arabic and Hindi are not offered (no shaping in the game's
text engine, probe P18). The wiki stays in English only.
