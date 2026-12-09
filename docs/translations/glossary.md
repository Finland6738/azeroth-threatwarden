# Glossary of the interface translations

The words every translation of `AzerothThreatwarden/Locales/` writes the same way in every key
([SPEC-08 §11.3](../specs/SPEC-08-quality-probe-release.md#113-come-si-traduce), [SPEC-09 Q122](../specs/SPEC-09-risks-open-questions.md),
[ADR 0029](../adr/0029-each-interface-language-draws-with-a-font-that-covers-its-script.md)). Each translation step of
[M19](../roadmap/M19-translations.md) adds the column of its languages; a native speaker who corrects a file corrects
this page too. How to write a translation: the wiki page
[Translating](https://github.com/Finland6738/azeroth-threatwarden/wiki/Translating).

## Names that stay in English

In every language, as in Italian: they are names, and the manual (English only,
[ADR 0028](../adr/0028-the-wiki-is-in-english-only.md)) uses them as titles, so a player finds a page with the word on
screen.

| Name | What it is |
|---|---|
| *Azeroth Threatwarden*, *Threatwarden* | the addon (`ADDON_TITLE`, `WINDOW_TITLE`, `WINDOW_TITLE_COMPACT`) |
| *Plateswarden* | its nameplates module |
| *Nebula*, *Aurora*, *Warden* | the three themes (`THEME_*`) |
| *Coach* | the advice of the addon |
| *Dungeon Focus* | the list of the mobs of a pull |
| *Threat Timeline* | the chart of a fight |
| *Threat Replay* | the replay of a recorded fight |

## One word per language

Each of these is **one** word in a language, the same in every key that uses it. *Threat* and *aggro* are written as
the players of that language say them (often in English, as in Italian); the roles as the game client of that language
writes them.

| Term | Keys | English | Italian |
|---|---|---|---|
| threat | `TIP_THREAT`, `SORT_*`, `COACH_*`… | threat | threat |
| aggro | `TIP_AGGRO`, `TIP_YOU_AGGRO`, `COACH_SHORT_AGGRO`… | aggro | aggro |
| tank | `ROLE_TANK`, `MARK_TANK` | Tank | Tank |
| healer | `ROLE_HEALER`, `MARK_HEALER` | Healer, Heal | Guaritore, Cura |
| damage dealer | `ROLE_DAMAGER`, `MARK_DPS` | Damage, DPS | Danni, DPS |

### The reliability categories ([ADR 0003](../adr/0003-data-reliability-categories.md))

| Category | Key | English | Italian |
|---|---|---|---|
| detected | `CAT_DETECTED` | detected | rilevato |
| calculated | `CAT_CALCULATED` | calculated | calcolato |
| estimated | `CAT_ESTIMATED` | estimated | stimato |
| predicted | `CAT_PREDICTED` | predicted | previsto |
| hypothesis | `CAT_HYPOTHESIS` | hypothesis | ipotesi |
| unknown | `CAT_UNKNOWN` | unknown | sconosciuto |

### The states of the threat

Written in capitals in the file (the addon never changes the case of a translated text, SPEC-08 LOC-09); they must fit
the state badge (the tests measure them).

| State | Key | English | Italian |
|---|---|---|---|
| safe | `STATE_SAFE` | SAFE | SICURO |
| warning | `STATE_WARNING` | WARNING | ATTENZIONE |
| danger | `STATE_DANGER` | DANGER | PERICOLO |
| unknown | `STATE_UNKNOWN` | UNKNOWN | SCONOSCIUTO |

### The call icons ([SPEC-10 §16.9](../specs/SPEC-10-nameplates.md))

One short word each (at most 60 points on a plate, a Chinese, Japanese or Korean character counting as two Latin
ones), none sounding like another of the list, none the word of one of the game's raid target markers (star, circle,
diamond, triangle, moon, square, cross, skull) or of a classification icon (dragon, eye, crown) in that language.

| Icon | Key | English | Italian |
|---|---|---|---|
| flame | `CALL_ICON_FLAME` | Flame | Fiamma |
| wave | `CALL_ICON_WAVE` | Wave | Onda |
| leaf | `CALL_ICON_LEAF` | Leaf | Foglia |
| bolt | `CALL_ICON_BOLT` | Bolt | Fulmine |
| bell | `CALL_ICON_BELL` | Bell | Campana |
| key | `CALL_ICON_KEY` | Key | Chiave |
| feather | `CALL_ICON_FEATHER` | Feather | Piuma |
| hammer | `CALL_ICON_HAMMER` | Hammer | Martello |
| tower | `CALL_ICON_TOWER` | Tower | Torre |
| horn | `CALL_ICON_HORN` | Horn | Corno |
| rose | `CALL_ICON_ROSE` | Rose | Rosa |
| snow | `CALL_ICON_SNOW` | Snow | Neve |

## The marks of a file

| Key | What it holds |
|---|---|
| `LANGUAGE_NAME` | the language's name in that language (*Deutsch*) |
| `LANGUAGE_NAME_EN` | its name in English (*German*), shown where the game has no font for its letters |
| `LANGUAGE_REVIEW` | `"machine"` for a file written by an AI, `"reviewed"` after a native speaker's review (`"source"`: English only) |
| `LANGUAGE_MACHINE_NOTE` | *Machine-translated, needs review by a native speaker.*, in that language |
