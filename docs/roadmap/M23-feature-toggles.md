# M23 — The player chooses the features

**Goal:** one place in Settings, the *Features* card, with **one on/off switch per player-facing feature**, old and
new, so the player decides what is active. A feature turned off by the player registers no events, keeps no frames
shown and costs nothing, and comes back without a `/reload` where the game allows it. The owner's request of
2026-12-10 («aggiungere nei settings la possibilità di disattivare con un bottone switch ogni funzionalità in modo che
sia il giocatore a decidere cosa avere attivo e cosa no»), issue
[#223](https://github.com/Finland6738/azeroth-threatwarden/issues/223)
([SPEC-03 §8](../specs/SPEC-03-threat-monitor-ui.md#8-le-funzioni-scelte-dal-giocatore-m23); SPEC-00 D68;
[SPEC-09 Q142–Q144](../specs/SPEC-09-risks-open-questions.md)).

**Exit criterion:** every player-facing feature, from the Monitor to Vigilwarden's parts, has its switch in the
*Features* card; each switch off means no events, no frames and no writes for that feature, checked by a test per
switch; a feature that is not available (a developer switch off, a module not loaded, a feature it needs off) shows its
switch disabled with the reason; the choices are saved per profile and survive `/reload`.

*State (2026-12-14): planned, after [M24](M24-cc-announcement-and-pool-alert.md). Nothing built.*

> **Not the developer switches.** `Core/Features.lua` stays the developer's gate for unfinished work (ADR 0014): a
> feature switched off there is **not available**, and its switch in the card is disabled with the reason (*Not
> available in this version*), as #216 does for every disabled control. The player's switch is a **setting**: it lives
> in the saved settings, it is part of a role profile, and it can only turn off what the developer switch lets exist.
>
> **After M20–M22 and M24.** The owner asked for it *after* the new ideas, so the card covers them too. The two functions
> approved on 2026-12-14, the crowd control announcement and the ground pool alert, are milestone
> [M24](M24-cc-announcement-and-pool-alert.md), built **before** this one, and have their rows in the card. Built behind its own
> switch `featuretoggles`, off until M23.R. By the owner's decision of 2026-12-13
> ([SPEC-09 Q144](../specs/SPEC-09-risks-open-questions.md)) it comes out as **`v0.23.0`**, after `v0.22.0`, with the
> go-ahead already given; the in-game checks and probes of every milestone run on it, and `v1.0.0` is planned after
> them.

| Step | Model | Effort |
|---|---|---|
| M23.1 Specification: the list of features, their keys and what *off* stops | Opus | high |
| M23.2 The switches in the settings, the profiles and the migration | Opus | high |
| M23.3 The *Features* card | Sonnet | medium |
| M23.4 Off means off: the core's features | Sonnet | high |
| M23.5 Off means off: Plateswarden and Vigilwarden | Sonnet | high |
| M23.6 In-game checklist M23 | Sonnet | low |
| M23.R Release preparation `v0.23.0` | Sonnet | medium |

**Switch.** `featuretoggles` (new in M23.2), **off** until M23.R. Off, the settings and the cards are those of
`v0.22.0`; the existing `enabled` keys keep working where they are today.

### M23.1 — Specification: the list of features, their keys and what *off* stops
- Branch: `step/m23-1-spec`
- Session: Opus, high
- Depends on: M20.1, M21.1, M22.1 and M24.7 (the features they add, as built)
- Spec: SPEC-03 §5, §8; SPEC-02 §3; SPEC-07 §4 (profiles); SPEC-11 §3.6 (the reasons); SPEC-12; ADR 0005, 0014, 0020,
  0026, 0031, 0033; SPEC-09 Q142–Q144
- Scope: close SPEC-03 §8: the **list** of player-facing features (one row each: its name and locale key, the key that
  turns it off, its developer switch, the module it needs, the features it depends on, what *off* stops: events,
  frames, timers, reads, writes, and whether it comes back without `/reload`); which features reuse an `enabled` key
  that exists today (`alerts`, `coach`, `mobs`, `advice`, `tactics`, `plates`, `announce`, `vigil.pool`, …) and which get a new key
  `settings.features.<id>`; the dependencies (the replay needs the recording, the plate advice needs Plateswarden,
  Vigilwarden's parts need the module); the new schema of the account and its migration (Q142); the profile keys;
  the card's layout, keyboard order and labels; what happens to a feature's saved data when it is off (kept, Q143);
  SPEC-01 (module and switch), SPEC-02 (keys and schema); tests per step.
- Done when:
  - [ ] Every player-facing feature of M1–M22 and M24 has its row; every row says what *off* stops and whether a `/reload` is
    needed; `check_docs.py` passes.
- Real client: none (specification).

### M23.2 — The switches in the settings, the profiles and the migration
- Branch: `step/m23-2-feature-keys`
- Session: Opus, high
- Depends on: M23.1
- Spec: SPEC-03 §8; SPEC-02 §3; ADR 0005, 0020; SPEC-09 Q142
- Scope: the switch `featuretoggles` (off); `Data/FeatureToggles.lua` (no frames): the list of SPEC-03 §8 as data,
  `FeatureToggles.IsOn(id)` (developer switch, module, dependencies, the player's key), `FeatureToggles.Why(id)` (the
  reason key when not available), `FEATURE_TOGGLED(id, on)` on the Bus; the new keys and the **schema migration** of
  the account (idempotent, from the data of the schema in force), the keys in `Config.PROFILE_KEYS`, the presets and
  every saved profile; the *Features* section of `/atw debug`.
- Done when:
  - [ ] Every feature of the list answers `IsOn` and `Why`; the migration keeps every choice a player made through the
    old keys; a profile applied changes the switches; damaged data falls back to the defaults.
- Tests: `test_feature_toggles.lua`; additions to `test_config.lua` (the migration), `test_profiles.lua`,
  `test_features.lua`, `test_diagnostics.lua`.
- Real client: an existing saved file migrated at the first login.

### M23.3 — The *Features* card
- Branch: `step/m23-3-features-card`
- Session: Sonnet, medium
- Depends on: M23.2, M20.4
- Spec: SPEC-03 §8; SPEC-07 §5 (accessibility); SPEC-11 §3.6
- Scope: the card *Features* in the Settings window: one switch per feature, grouped (monitor and alerts, Coach and
  advice, the crowd control announcement, recording and analysis, multi-target, nameplates, Vigilwarden), each with its label and a one-line
  description; disabled with the reason of `FeatureToggles.Why` (through the hook of M20.4 when Vigilwarden is loaded,
  and as the card's own line otherwise, so the developer's *not available* is always said); reachable by keyboard
  (Tab order, Space to toggle) and labelled for the game's tooltips; a *Turn all on* button; locale keys in all 25
  languages; the wiki page *Settings*; previews.
- Done when:
  - [ ] Every row of SPEC-03 §8 has its switch; a switch acts at once and survives `/reload`; every label exists in
    every shipped language and fits its width.
- Tests: additions to `test_settings.lua`, `test_settings_why.lua`, `test_ui_texts.lua`, `test_locales.lua`.
- Real client: the card in two languages, with the keyboard only.

### M23.4 — Off means off: the core's features
- Branch: `step/m23-4-off-core`
- Session: Sonnet, high
- Depends on: M23.2
- Spec: SPEC-03 §8 (the *off* column); every spec of the features listed
- Scope: each core feature of the list, the crowd control announcement of M24 included, listens to `FEATURE_TOGGLED` (or reads `IsOn` where it already stops for its
  `enabled` key): off, it unregisters its game events, stops its timers, hides its frames and writes nothing; on, it
  comes back as SPEC-03 §8 says (at once, or after a `/reload` where the game requires it, with the card saying so).
- Done when:
  - [ ] For every core feature, a test turns it off and finds no registered event, no shown frame, no timer and no
    write; on again, it works as before.
- Tests: `test_feature_off.lua` (one case per feature, with the mock client's event and write logs).
- Real client: turning features off and on in a fight and between fights; the memory and CPU of a mostly-off addon.

### M23.5 — Off means off: Plateswarden and Vigilwarden
- Branch: `step/m23-5-off-modules`
- Session: Sonnet, high
- Depends on: M23.4
- Spec: SPEC-03 §8; SPEC-10 §4.4 (the plates off without `/reload`); SPEC-11 §13
- Scope: as M23.4 for the modules' features (the plates, their threat, advice and call icons; Vigilwarden's parts, the pool alert of M24 included),
  with the game's plates given back at once when the plates are turned off; a module not loaded shows its switches
  disabled with the reason.
- Done when:
  - [ ] For every module feature, off means no events, no frames and no writes; the game's plates come back at once.
- Tests: additions to `test_feature_off.lua`, `test_plates_module.lua`, `test_vigil_module.lua`.
- Real client: the plates and Vigilwarden's parts turned off and on, in and out of combat.

### M23.6 — In-game checklist M23
- Branch: `step/m23-6-checklist`
- Session: Sonnet, low
- Depends on: M23.5
- Spec: SPEC-08 §4
- Scope: `docs/checklists/M23.md` (every *Real client* line of M23.2–M23.5; questions Q142–Q144) and the checklists
  index. Also `docs/checklists/release.md`: its §4 lists only M1–M8 today and must list **every** checklist, M9–M24 and
  `abilities.md` included, with its title, its notes for older checklists and the schema numbers checked for `v0.23.0`.
- Done when:
  - [ ] `M23.md` covers every *Real client* line of M23.2–M23.5; `release.md` §4 has a row for every file of
    `docs/checklists/`.
- Real client: the checklist is for the owner to run, on `v0.23.0`.

### M23.R — Release preparation `v0.23.0`
- Branch: `chore/release-v0.23.0`
- Session: Sonnet, medium
- Depends on: M23.6, M24.7 and the tag `v0.22.0`. No other word: the owner gave the go-ahead on 2026-12-13
- Spec: SPEC-08 §6; ADR 0014; `docs/RELEASING.md`; SPEC-09 Q144, Q151
- Scope: the switches as [SPEC-09 Q151](../specs/SPEC-09-risks-open-questions.md) says (its proposed answer until the owner decides otherwise:
  `featuretoggles` on, and with it the two switches of M24, `ccannounce` and `poolalert`), with `SHIPPED_ON`; changelog promoted to `0.23.0`, with M23 and M24, saying what is not verified in the game; READMEs, wiki and the
  CurseForge draft; the dry run (with `--long`), then the tag `v0.23.0` and its GitHub Release. This is the version the
  owner runs the in-game checks and probes on.
- Done when:
  - [ ] The switches match Q151, the release notes say what is not verified in the game, the checks and the dry run are
    green, and the tag `v0.23.0` and its GitHub Release exist.
