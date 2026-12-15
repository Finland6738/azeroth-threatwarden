# Project decisions (ADRs)

The architecture and method decisions of Azeroth Threatwarden, one per file, in the [MADR](https://adr.github.io/madr/)
format in English: **context**, **decision**, **alternatives considered**, **consequences**.

They record *why* the project is built a certain way. A decision that changes is not rewritten: a new ADR supersedes
it, and the old one moves to the "superseded" status (a small change may be added as a dated update section). The
detailed design is in the [specification](../specs/README.md) (Italian); how the code is laid out is in
[ARCHITECTURE.md](../ARCHITECTURE.md).

## By theme

| Theme | Decisions |
|---|---|
| **Product principles**: what the addon promises players | [0001](0001-local-only-addon-no-network.md) local only · [0033](0033-one-chat-message-for-each-crowd-control-if-the-player-asks.md) the one chat message · [0003](0003-data-reliability-categories.md) reliability categories · [0013](0013-design-previews-original-art-invented-data.md) honest design previews · [0027](0027-call-icons-are-chosen-from-the-mobs-identity-never-sent.md) call icons never sent · [0031](0031-distance-bands-to-enemies-and-the-vigilwarden-module.md) distance bands to enemies |
| **The game client**: target, APIs, secret values, protected frames | [0002](0002-wow-forever-target-and-api-dump.md) WoW Forever and the API dump · [0004](0004-threat-from-the-unit-threat-api-sampled-in-combat.md) the threat API · [0019](0019-other-mobs-are-read-by-a-separate-budgeted-rotation-and-only-shown.md) other mobs · [0021](0021-raid-frames-are-only-overlaid-never-touched.md) raid frames · [0024](0024-secret-values-may-be-handed-to-display-widgets-unread.md) secret values on widgets |
| **Data and features**: recordings, views, profiles | [0005](0005-embedded-ace3-savedvariables-and-schema-versions.md) saved data and schemas · [0016](0016-recordings-are-the-monitors-readings-in-compact-columns.md) recordings · [0017](0017-timeline-and-replay-are-views-over-the-recorded-session.md) timeline and replay · [0018](0018-analytics-and-export-are-computed-in-memory-and-leave-only-through-a-copy-box.md) analytics and export · [0020](0020-role-profiles-are-copies-of-chosen-settings-applied-onto-the-live-settings.md) role profiles · [0022](0022-heavy-work-outside-the-ticks-is-cut-into-frames.md) heavy work in slices · [0034](0034-the-players-feature-switches-reuse-each-functions-own-key.md) the player's feature switches |
| **Nameplates**: Plateswarden | [0023](0023-own-enemy-nameplates-replace-the-games.md) own nameplates · [0025](0025-nameplate-techniques-are-learned-from-other-addons-and-rewritten.md) techniques rewritten · [0026](0026-plateswarden-is-a-module-addon-the-player-can-untick.md) a module addon |
| **Vigilwarden**: the companion module of the pre-aggro comforts | [0031](0031-distance-bands-to-enemies-and-the-vigilwarden-module.md) distance bands and the module |
| **Look and languages** | [0009](0009-interface-and-documentation-languages.md) languages · [0028](0028-the-wiki-is-in-english-only.md) English-only wiki · [0030](0030-the-readme-is-in-english-only.md) English-only README · [0029](0029-each-interface-language-draws-with-a-font-that-covers-its-script.md) a font per script · [0015](0015-interface-follows-the-ecosystem-style.md) ecosystem style · [0032](0032-the-colour-of-what-is-on-is-the-players-choice.md) the colour of what is on |
| **Process**: tests, git, releases, documentation | [0006](0006-git-flow-and-automated-shipping.md) git flow and shipping · [0007](0007-github-wiki-generated-from-docs-wiki.md) generated wiki · [0008](0008-automatic-rules-ci-docs-rule-wiki-sync.md) CI and docs rule · [0010](0010-offline-tests-with-lupa-and-a-mock-client.md) offline tests · [0012](0012-reuse-accord-and-unspoken-foundations.md) reused foundations · [0014](0014-one-version-per-milestone-and-feature-switches.md) versions and switches · [0011](0011-license-gpl-3.md) licence |

## Index

| No. | Decision | Status |
|---|---|---|
| [0001](0001-local-only-addon-no-network.md) | A local-only addon: no network, no addon messages, data stays on the computer | accepted (updated 2026-12-14: one exception to *nothing in chat*, the crowd control announcement, off by default, ADR 0033) |
| [0002](0002-wow-forever-target-and-api-dump.md) | Target WoW Forever (Interface 16001) and use the API dump as a reference | accepted (threat APIs to verify in M0) |
| [0003](0003-data-reliability-categories.md) | Every value shown has a reliability category; unknown is shown, never invented | accepted (updated 2026-12-02: the Coach may name an ability the character knows; notes amended by 0031: distance bands to enemies) |
| [0004](0004-threat-from-the-unit-threat-api-sampled-in-combat.md) | Threat is read from the unit threat API, on events and by bounded sampling during combat | accepted (to verify in M0) |
| [0005](0005-embedded-ace3-savedvariables-and-schema-versions.md) | Embedded Ace3, SavedVariables and schema versions | accepted (updated in M1.1: the embedded libraries; in M4.1: the recordings; in M9.2: a new enum value is a new schema; in M12.2: new keys alone are not) |
| [0006](0006-git-flow-and-automated-shipping.md) | Git flow and automated shipping of milestone steps | accepted |
| [0007](0007-github-wiki-generated-from-docs-wiki.md) | The GitHub wiki: a user manual generated from `docs/wiki/` | accepted |
| [0008](0008-automatic-rules-ci-docs-rule-wiki-sync.md) | Automatic rules: CI, a docs rule and the wiki sync | accepted |
| [0009](0009-interface-and-documentation-languages.md) | A multilingual interface (English by default, Italian); documentation languages | accepted (updated in M1.1: own language tables instead of AceLocale; point 4 amended by 0028: the wiki is in English only; points 1 and 2 amended by 0029: a font per script, machine translations marked; point 4 amended again by 0030: the README is in English only) |
| [0010](0010-offline-tests-with-lupa-and-a-mock-client.md) | Offline tests with lupa and a mock client; long tests apart | accepted |
| [0011](0011-license-gpl-3.md) | Licence: GNU GPL v3.0 for code and documentation | accepted |
| [0012](0012-reuse-accord-and-unspoken-foundations.md) | Reuse the foundations of Azeroth Accord and Azeroth Unspoken | accepted |
| [0013](0013-design-previews-original-art-invented-data.md) | Design previews: original art, invented data, drawn from the addon's texts | accepted |
| [0014](0014-one-version-per-milestone-and-feature-switches.md) | One version per milestone, feature switches for unfinished parts; `v1.0.0` after the last milestone | accepted (seventeen dated updates, 2026-11-29 to 2026-12-14, record the release plan of M9–M24; the latest: M20–M23 come out as `v0.21.0`–`v0.23.0`, the in-game checks run on `v0.23.0`, and `v1.0.0` is planned after them; `v0.21.0` and `v0.22.0` are released) |
| [0015](0015-interface-follows-the-ecosystem-style.md) | The interface follows the ecosystem style of FDCP and Accord, with a Warden theme from the logo | accepted |
| [0016](0016-recordings-are-the-monitors-readings-in-compact-columns.md) | Recordings are the monitor's own readings, kept as compact columns in the account variable | accepted (to verify in M0: P7, P10, P12) |
| [0017](0017-timeline-and-replay-are-views-over-the-recorded-session.md) | Timeline and replay are views over the recorded session, drawn from bounded pools in a window of their own | accepted (to verify in the game: line regions, cost, keyboard) |
| [0018](0018-analytics-and-export-are-computed-in-memory-and-leave-only-through-a-copy-box.md) | Analytics and export are computed in memory from the sessions, and leave the game only through a copy box | accepted (to verify in the game: the copy box with large texts; updated in M10.2: the *Aggro lost* model) |
| [0019](0019-other-mobs-are-read-by-a-separate-budgeted-rotation-and-only-shown.md) | Other mobs are read by a separate, budgeted rotation and only shown; the monitor keeps one mob | accepted (conditional go before the M0 probe; to verify in M0: P5, P6, P9, P10; updated in M11.1: a trend and a time to pull per mob behind `timetopull`, built in M11.2; M11.4: one followed unit per mob; updated in M15.1: one read of the player per other nameplate, behind `platethreat`) |
| [0020](0020-role-profiles-are-copies-of-chosen-settings-applied-onto-the-live-settings.md) | Role profiles are copies of chosen settings, applied onto the live settings | accepted (to verify in M0: P9, the assigned role; updated in M9.2: the two keys of zero-clutter; in M12.2: the three keys of the role signals; in M23.2: four keys of the player's switches, applied in one batch) |
| [0021](0021-raid-frames-are-only-overlaid-never-touched.md) | The game's raid frames are only overlaid, never touched | accepted (updated 2026-12-13, M22.1: a second overlay, the group bands, under the same rules; to verify in the game: no taint, no blocked action) |
| [0022](0022-heavy-work-outside-the-ticks-is-cut-into-frames.md) | Heavy work outside the ticks is cut into frames, one slice per frame | accepted (to verify in the game: P10; updated in M10.2: the *Aggro lost* model in the report's slices) |
| [0023](0023-own-enemy-nameplates-replace-the-games.md) | Threatwarden draws its own enemy nameplates in place of the game's | accepted (owner's decision of 2026-12-02; to verify in the game: P14, no taint, no blocked action; updated in M14.1: the frame hidden with its alpha and a guard, the registry shared with the pre-aggro count, Q68) |
| [0024](0024-secret-values-may-be-handed-to-display-widgets-unread.md) | A secret value may be handed to a display widget, never read | accepted (owner's decision of 2026-12-02; to verify in the game: P14; updated in M14.1: the list of uses in M14, two secret yes-or-no answers handed to the game's colour choice, Q70) |
| [0025](0025-nameplate-techniques-are-learned-from-other-addons-and-rewritten.md) | Nameplate techniques are learned from ThreatPlates and Plater, and the code is rewritten | accepted (owner's decision of 2026-12-02) |
| [0026](0026-plateswarden-is-a-module-addon-the-player-can-untick.md) | Plateswarden is a module addon that the player can untick | accepted (owner's decision of 2026-12-03; folder name and title to confirm, Q76; to verify in the game: the AddOns list, untick and tick with `/reload`) |
| [0027](0027-call-icons-are-chosen-from-the-mobs-identity-never-sent.md) | Call icons are chosen from the mob's identity, never sent | accepted (owner's decision of 2026-12-06, written in M18.1; to verify in the game: P17, two players in the same pull) |
| [0028](0028-the-wiki-is-in-english-only.md) | The wiki is in English only (amends ADR 0009, point 4) | accepted (owner's decision of 2026-12-08) |
| [0029](0029-each-interface-language-draws-with-a-font-that-covers-its-script.md) | Each interface language draws with a font that covers its script (amends ADR 0009, points 1 and 2) | accepted (owner's decision of 2026-12-09, written in M19.1; to verify in the game: P18) |
| [0030](0030-the-readme-is-in-english-only.md) | The README is in English only (amends ADR 0009, point 4, and ADR 0028) | accepted (owner's decision of 2026-12-09) |
| [0031](0031-distance-bands-to-enemies-and-the-vigilwarden-module.md) | Distance bands to enemies from the game's range answers, and the Vigilwarden module (amends ADR 0003's notes; supersedes the *no enemy distance* rules as far as bands go) | accepted (owner's decision of 2026-12-10, written in the plan of M20–M22; folder name and title to confirm, Q127; updated 2026-12-12, M21.1: no item or interaction question in combat about any unit, Q148; updated 2026-12-13, M22.1: the screen position of a nameplate cannot be measured, only *behind the camera* is left, Q149; updated 2026-12-13, M22.2: the band of a group member may come from its position, never that of an enemy, Q134; updated 2026-12-13: released before `v1.0.0`, as `v0.21.0` and `v0.22.0`, Q151; to verify in the game: P19, P20) |
| [0032](0032-the-colour-of-what-is-on-is-the-players-choice.md) | The colour of what is on is the player's choice: the theme's (default) or a teal | accepted (owner's decision of 2026-12-14; not verified in the game) |
| [0033](0033-one-chat-message-for-each-crowd-control-if-the-player-asks.md) | One chat message for each crowd control, if the player asks for it (amends ADR 0001, point 3) | accepted (owner's decision of 2026-12-14, written in M24.1; to verify in the game: the event, the channels, when the chat is closed to addons) |
| [0034](0034-the-players-feature-switches-reuse-each-functions-own-key.md) | The player's feature switches reuse each function's own key, and turn on nothing optional | accepted (written in M23.1, the data built in M23.2; three points asked to the owner, SPEC-09 Q157–Q159; not verified in the game) |

## Writing a new ADR

Copy the shape of the latest file: the number is the next free one, the title says the decision in a sentence, and the
status and date come first. Add it to both tables above in the same pull request; `tools/check_docs.py` fails when a
file of this folder is missing from the index.
