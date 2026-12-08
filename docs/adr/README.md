# Project decisions (ADRs)

The architecture and method decisions of Azeroth Threatwarden, one per file, in the [MADR](https://adr.github.io/madr/)
format in English: **context**, **decision**, **alternatives considered**, **consequences**.

They record *why* the project is built a certain way. A decision that changes is not rewritten: a new ADR supersedes
it, and the old one moves to the "superseded" status (a small change may be added as a dated update section). The
detailed design is in the [specification](../specs/README.md) (Italian).

## Index

| No. | Decision | Status |
|---|---|---|
| [0001](0001-local-only-addon-no-network.md) | A local-only addon: no network, no addon messages, data stays on the computer | accepted |
| [0002](0002-wow-forever-target-and-api-dump.md) | Target WoW Forever (Interface 16001) and use the API dump as a reference | accepted (threat APIs to verify in M0) |
| [0003](0003-data-reliability-categories.md) | Every value shown has a reliability category; unknown is shown, never invented | accepted (updated 2026-12-02: the Coach may name an ability the character knows) |
| [0004](0004-threat-from-the-unit-threat-api-sampled-in-combat.md) | Threat is read from the unit threat API, on events and by bounded sampling during combat | accepted (to verify in M0) |
| [0005](0005-embedded-ace3-savedvariables-and-schema-versions.md) | Embedded Ace3, SavedVariables and schema versions | accepted (updated in M1.1: the embedded libraries; in M4.1: the recordings; in M9.2: a new enum value is a new schema; in M12.2: new keys alone are not) |
| [0006](0006-git-flow-and-automated-shipping.md) | Git flow and automated shipping of milestone steps | accepted |
| [0007](0007-github-wiki-generated-from-docs-wiki.md) | The GitHub wiki: a user manual generated from `docs/wiki/` | accepted |
| [0008](0008-automatic-rules-ci-docs-rule-wiki-sync.md) | Automatic rules: CI, a docs rule and the wiki sync | accepted |
| [0009](0009-interface-and-documentation-languages.md) | A multilingual interface (English by default, Italian); documentation languages | accepted (updated in M1.1: own language tables instead of AceLocale) |
| [0010](0010-offline-tests-with-lupa-and-a-mock-client.md) | Offline tests with lupa and a mock client; long tests apart | accepted |
| [0011](0011-license-gpl-3.md) | Licence: GNU GPL v3.0 for code and documentation | accepted |
| [0012](0012-reuse-accord-and-unspoken-foundations.md) | Reuse the foundations of Azeroth Accord and Azeroth Unspoken | accepted |
| [0013](0013-design-previews-original-art-invented-data.md) | Design previews: original art, invented data, drawn from the addon's texts | accepted |
| [0014](0014-one-version-per-milestone-and-feature-switches.md) | One version per milestone, feature switches for unfinished parts; `v1.0.0` after the last milestone | accepted (updated 2026-11-29: M9–M13 behind switches, released as `v1.N.0` after `v1.0.0`; updated 2026-11-30: M9 released early as `v0.9.0`, M10 as `v0.10.0`; updated 2026-12-01: `v1.0.0` after every milestone, `v0.N.0` until then, `v0.11.0` with `timetopull` off; updated 2026-12-02: M14–M17 as `v0.14.0`–`v0.17.0`, `v1.0.0` after M17; updated 2026-12-03: one release `v0.14.0` for M13 and M14, no `v0.13.0`, both switches off; updated 2026-12-04: `v0.15.0` turns `plates` and `platethreat` on; updated 2026-12-06: `v0.16.0` turns `classadvice` on; updated 2026-12-07: `v0.17.0` turns `tactics` on; updated 2026-12-08: `v0.18.0` turns `callicons` on; M15.7 without a switch, M18 behind `callicons` as `v0.18.0`, `v1.0.0` after M18) |
| [0015](0015-interface-follows-the-ecosystem-style.md) | The interface follows the ecosystem style of FDCP and Accord, with a Warden theme from the logo | accepted |
| [0016](0016-recordings-are-the-monitors-readings-in-compact-columns.md) | Recordings are the monitor's own readings, kept as compact columns in the account variable | accepted (to verify in M0: P7, P10, P12) |
| [0017](0017-timeline-and-replay-are-views-over-the-recorded-session.md) | Timeline and replay are views over the recorded session, drawn from bounded pools in a window of their own | accepted (to verify in the game: line regions, cost, keyboard) |
| [0018](0018-analytics-and-export-are-computed-in-memory-and-leave-only-through-a-copy-box.md) | Analytics and export are computed in memory from the sessions, and leave the game only through a copy box | accepted (to verify in the game: the copy box with large texts; updated in M10.2: the *Aggro lost* model) |
| [0019](0019-other-mobs-are-read-by-a-separate-budgeted-rotation-and-only-shown.md) | Other mobs are read by a separate, budgeted rotation and only shown; the monitor keeps one mob | accepted (conditional go before the M0 probe; to verify in M0: P5, P6, P9, P10; updated in M11.1: a trend and a time to pull per mob behind `timetopull`, built in M11.2; M11.4: one followed unit per mob; updated in M15.1: one read of the player per other nameplate, behind `platethreat`) |
| [0020](0020-role-profiles-are-copies-of-chosen-settings-applied-onto-the-live-settings.md) | Role profiles are copies of chosen settings, applied onto the live settings | accepted (to verify in M0: P9, the assigned role; updated in M9.2: the two keys of zero-clutter; in M12.2: the three keys of the role signals) |
| [0021](0021-raid-frames-are-only-overlaid-never-touched.md) | The game's raid frames are only overlaid, never touched | accepted (to verify in the game: no taint, no blocked action) |
| [0022](0022-heavy-work-outside-the-ticks-is-cut-into-frames.md) | Heavy work outside the ticks is cut into frames, one slice per frame | accepted (to verify in the game: P10; updated in M10.2: the *Aggro lost* model in the report's slices) |
| [0023](0023-own-enemy-nameplates-replace-the-games.md) | Threatwarden draws its own enemy nameplates in place of the game's | accepted (owner's decision of 2026-12-02; to verify in the game: P14, no taint, no blocked action; updated in M14.1: the frame hidden with its alpha and a guard, the registry shared with the pre-aggro count, Q68) |
| [0024](0024-secret-values-may-be-handed-to-display-widgets-unread.md) | A secret value may be handed to a display widget, never read | accepted (owner's decision of 2026-12-02; to verify in the game: P14; updated in M14.1: the list of uses in M14, two secret yes-or-no answers handed to the game's colour choice, Q70) |
| [0025](0025-nameplate-techniques-are-learned-from-other-addons-and-rewritten.md) | Nameplate techniques are learned from ThreatPlates and Plater, and the code is rewritten | accepted (owner's decision of 2026-12-02) |
| [0026](0026-plateswarden-is-a-module-addon-the-player-can-untick.md) | Plateswarden is a module addon that the player can untick | accepted (owner's decision of 2026-12-03; folder name and title to confirm, Q76; to verify in the game: the AddOns list, untick and tick with `/reload`) |
| [0027](0027-call-icons-are-chosen-from-the-mobs-identity-never-sent.md) | Call icons are chosen from the mob's identity, never sent | accepted (owner's decision of 2026-12-06, written in M18.1; to verify in the game: P17, two players in the same pull) |
