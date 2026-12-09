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
writes them. German, French, Spanish and Portuguese came with M19.4: machine-translated, waiting for a native speaker.

| Term | Keys | English | Italian | German | French | Spanish | Portuguese |
|---|---|---|---|---|---|---|---|
| threat | `TIP_THREAT`, `SORT_*`, `COACH_*`… | threat | threat | Bedrohung | menace | amenaza | ameaça |
| aggro | `TIP_AGGRO`, `TIP_YOU_AGGRO`, `COACH_SHORT_AGGRO`… | aggro | aggro | Aggro | aggro | aggro | aggro |
| tank | `ROLE_TANK`, `MARK_TANK` | Tank | Tank | Tank | Tank | Tanque | Tanque |
| healer | `ROLE_HEALER`, `MARK_HEALER` | Healer, Heal | Guaritore, Cura | Heiler | Soigneur, Soin | Sanador | Curandeiro, Cura |
| damage dealer | `ROLE_DAMAGER`, `MARK_DPS` | Damage, DPS | Danni, DPS | Schaden, DPS | Dégâts, DPS | Daño, DPS | Dano, DPS |

The register: German *du*, French *tu*, Spanish *tú* (one neutral file, also for `esMX`), Brazilian Portuguese *você*
(also for `ptPT`).

### The reliability categories ([ADR 0003](../adr/0003-data-reliability-categories.md))

| Category | Key | English | Italian | German | French | Spanish | Portuguese |
|---|---|---|---|---|---|---|---|
| detected | `CAT_DETECTED` | detected | rilevato | erkannt | détecté | detectado | detectado |
| calculated | `CAT_CALCULATED` | calculated | calcolato | berechnet | calculé | calculado | calculado |
| estimated | `CAT_ESTIMATED` | estimated | stimato | geschätzt | estimé | estimado | estimado |
| predicted | `CAT_PREDICTED` | predicted | previsto | vorhergesagt | prédit | previsto | previsto |
| hypothesis | `CAT_HYPOTHESIS` | hypothesis | ipotesi | Hypothese | hypothèse | hipótesis | hipótese |
| unknown | `CAT_UNKNOWN` | unknown | sconosciuto | unbekannt | inconnu | desconocido | desconhecido |

### The states of the threat

Written in capitals in the file (the addon never changes the case of a translated text, SPEC-08 LOC-09); they must fit
the state badge (the tests measure them). The same words, not in capitals, name the thresholds (*Warning threshold*,
*Danger from 90 %*). In Portuguese the unknown state is *INDEFINIDO*: *DESCONHECIDO* does not fit the badge.

| State | Key | English | Italian | German | French | Spanish | Portuguese |
|---|---|---|---|---|---|---|---|
| safe | `STATE_SAFE` | SAFE | SICURO | SICHER | SÛR | SEGURO | SEGURO |
| warning | `STATE_WARNING` | WARNING | ATTENZIONE | ACHTUNG | ATTENTION | CUIDADO | ATENÇÃO |
| danger | `STATE_DANGER` | DANGER | PERICOLO | GEFAHR | DANGER | PELIGRO | PERIGO |
| unknown | `STATE_UNKNOWN` | UNKNOWN | SCONOSCIUTO | UNBEKANNT | INCONNU | DESCONOCIDO | INDEFINIDO |

### The call icons ([SPEC-10 §16.9](../specs/SPEC-10-nameplates.md))

One short word each (at most 60 points on a plate, a Chinese, Japanese or Korean character counting as two Latin
ones), none sounding like another of the list, none the word of one of the game's raid target markers (star, circle,
diamond, triangle, moon, square, cross, skull) or of a classification icon (dragon, eye, crown) in that language.
Where the plain word would sound like another of the list, a close one takes its place: *Fuego* and *Fogo* (fire) for
the flame, since *Llama* and *Chama* sound like *Llave* and *Chave*; *Laub* (foliage) for the leaf, since *Blatt* sounds
like *Blitz*; *Onda* for the Spanish wave, since *Ola* sounds like *Hoja*.

| Icon | Key | English | Italian | German | French | Spanish | Portuguese |
|---|---|---|---|---|---|---|---|
| flame | `CALL_ICON_FLAME` | Flame | Fiamma | Flamme | Flamme | Fuego | Fogo |
| wave | `CALL_ICON_WAVE` | Wave | Onda | Welle | Vague | Onda | Onda |
| leaf | `CALL_ICON_LEAF` | Leaf | Foglia | Laub | Feuille | Hoja | Folha |
| bolt | `CALL_ICON_BOLT` | Bolt | Fulmine | Blitz | Foudre | Rayo | Raio |
| bell | `CALL_ICON_BELL` | Bell | Campana | Glocke | Cloche | Campana | Sino |
| key | `CALL_ICON_KEY` | Key | Chiave | Schlüssel | Clef | Llave | Chave |
| feather | `CALL_ICON_FEATHER` | Feather | Piuma | Feder | Plume | Pluma | Pena |
| hammer | `CALL_ICON_HAMMER` | Hammer | Martello | Hammer | Marteau | Martillo | Martelo |
| tower | `CALL_ICON_TOWER` | Tower | Torre | Turm | Tour | Torre | Torre |
| horn | `CALL_ICON_HORN` | Horn | Corno | Horn | Corne | Cuerno | Chifre |
| rose | `CALL_ICON_ROSE` | Rose | Rosa | Rose | Rose | Rosa | Rosa |
| snow | `CALL_ICON_SNOW` | Snow | Neve | Schnee | Neige | Nieve | Neve |

## The marks of a file

| Key | What it holds |
|---|---|
| `LANGUAGE_NAME` | the language's name in that language (*Deutsch*) |
| `LANGUAGE_NAME_EN` | its name in English (*German*), shown where the game has no font for its letters |
| `LANGUAGE_REVIEW` | `"machine"` for a file written by an AI, `"reviewed"` after a native speaker's review (`"source"`: English only) |
| `LANGUAGE_MACHINE_NOTE` | *Machine-translated, needs review by a native speaker.*, in that language |
