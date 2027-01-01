# 0005. Embedded Ace3, SavedVariables and schema versions

- Status: Accepted
- Date: 2026-11-25 (same as Azeroth Accord, ADR 0011 there)

## Context

The addon needs events, timers, a slash command, localization, configuration and saved recordings whose shape will
change over the milestones.

## Decision

1. Ace3 (AceAddon, AceEvent, AceTimer, AceConsole, AceLocale, AceDB, AceConfig), LibDataBroker and LibDBIcon are
   **embedded**, pinned by tag in `.pkgmeta` and never committed: `tools/fetch_libs.py` downloads them for development
   and CI. AceComm is not embedded ([ADR 0001](0001-local-only-addon-no-network.md)).
2. `AzerothThreatwardenDB` (account-wide: settings, profiles, recordings) and `AzerothThreatwardenCharDB` (per
   character: window position and state).
3. Every saved table has a `schema` number; one migration function per version runs at `ADDON_LOADED`; unknown future
   versions are kept untouched and the addon runs read-only on them; a damaged table is set aside (kept under a
   `corrupt` key) instead of blocking the addon.
4. Recordings have limits the player can change (number of sessions, size): the oldest are removed first.

## Consequences

- Positive: proven libraries, safe upgrades, recordings that cannot grow without end.
- Negative: a few hundred KB of libraries in the package.

## Update (2026-11-25, M1.1)

The architecture specification ([SPEC-01 §4](../specs/SPEC-01-platform-architecture.md#4-librerie)) narrows point 1 to
what the addon uses, as Azeroth Accord does: **LibStub, CallbackHandler, AceAddon, AceEvent, AceConsole, LibDataBroker
and LibDBIcon** are embedded. Not embedded: **AceDB** (`Core/Config.lua` manages the two variables directly, because
the schema, read-only and `corrupt` rules of point 3 need the raw tables), **AceTimer** (the client's timers go through
Compat and the Scheduler), **AceConfig** (Settings is a page in the ecosystem style, [ADR 0015](0015-interface-follows-the-ecosystem-style.md))
and **AceLocale** (its language choice is global, see the update of [ADR 0009](0009-interface-and-documentation-languages.md)).
Points 2–4 are unchanged; the keys, defaults and rules of schema 1 are in
[SPEC-02 §3](../specs/SPEC-02-data-model-storage.md#3-savedvariables).

## Update (2026-11-26, M4.1)

Points 2 and 4 are kept for the recordings of M4: they stay in `AzerothThreatwardenDB.sessions` (account schema 4),
stored as compact columns, each session checked on its own and set aside under `corrupt` when damaged; the limits are
settings with the proposed defaults of SPEC-09 Q8 ([ADR 0016](0016-recordings-are-the-monitors-readings-in-compact-columns.md)).

## Update (2026-11-29, M9.2)

Point 3 also covers a **new value** of an enumeration, not only a new key: account schema 9 adds `combat` (*In combat
only*) to `settings.monitor.show`. A version that knows schema 8 would find the value outside its enumeration and write
its default over it; with a new schema number it works read-only instead and never touches the player's choice. The
migration itself changes no value (the defaults add the new keys, in the settings and in every saved profile), so an
upgrade changes nothing on screen ([SPEC-02 §3.13](../specs/SPEC-02-data-model-storage.md#313-schema-9-dellaccount-lo-zero-clutter-m9),
Italian; the lesson of SPEC-09 Q32).

## Update (2026-12-01, M12.2)

Point 3 does **not** need a new schema for new keys alone, with no new enumeration value: the three keys of the role
signals (`settings.signals.*`, booleans) and their copies in the profiles came with the account still at schema 9, as
`char.ui.mobs` (M11.1b) and `char.ui.settings` (M11.1c) did for the character. The defaults add them, the rules check
them, an older version leaves them as they are (SPEC-02 §3.4, point 7) and keeps writing the rest; a test loads the
data of schemas 9 and 8 and finds every saved choice unchanged
([SPEC-02 §3.16](../specs/SPEC-02-data-model-storage.md#316-le-chiavi-dei-segnali-di-ruolo-m12), Italian).

## Update (2026-12-28, M26.3): the shared library

One module of `azeroth-lib` (`v0.5.0` at first, `v1.0.0` since 2027-01-01; MIT) is embedded as Ace3 is: pinned in `.pkgmeta`, fetched by `tools/fetch_libs.py`,
never committed, in the main folder only ([ADR 0038](0038-shared-code-comes-from-azeroth-lib-and-the-kit.md),
[ADR 0039](0039-only-jobs-of-azeroth-lib-is-taken-now.md)). Saved data are not touched.

Since M28.1 `tools/fetch_libs.py` hands the download to `tools/kit.py fetch`, the one fetcher ([ADR 0044](0044-the-kit-enters-fetched-not-loaded-and-not-shipped.md)).

