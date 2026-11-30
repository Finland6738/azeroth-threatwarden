# M9 — Zero-clutter

**Goal:** smart defaults so the window shows only what helps now: it appears by itself in combat, the parts the
current role or group does not need stay hidden or collapsed, and a minimal combat view keeps the mob, the rows and the
Coach strip. The owner's idea **E** of 2026-11-27, planned on 2026-11-29
([issue 84](https://github.com/Finland6738/azeroth-threatwarden/issues/84), [SPEC-09 Q39](../specs/SPEC-09-risks-open-questions.md)).

**Exit criterion:** in a party, a raid and solo, the window opens and closes by itself with combat as the player chose,
nothing the role or group does not need takes room, and every hidden part comes back with one click; released as
`v1.1.0` after `v1.0.0`.

*Released early as `v0.9.0` with the switch on ([SPEC-09 Q47](../specs/SPEC-09-risks-open-questions.md)); the
notes below about `v1.1.0` and the switch off are the plan it replaced.*

*State (2026-11-30): specified (M9.1, SPEC-03 §7); the rules, the settings and account schema 9 (M9.2) and the show
rule, the minimal combat view and the `eye` button (M9.3) and the *Combat view* card, `/atw view` and the manual
(M9.4) are built behind the switch; the [in-game checklist](../checklists/M9.md) is written (M9.5), not run.*

> **After `v1.0.0`** (owner's decision of 2026-11-29, [ADR 0014](../adr/0014-one-version-per-milestone-and-feature-switches.md)
> update). M9 is built now, step by step, behind its own switch `zeroclutter` in `Core/Features.lua`, **off** on `main`:
> with the switch off the addon behaves exactly as `v1.0.0`. M9.R turns it on and tags `v1.1.0` only after the tag
> `v1.0.0` exists; until then the coordinator skips M9.R and goes on with M10.1.
>
> **Before the probe** (decision D7, as M2–M8). The automatic choices read the assigned role (P9), the group and combat;
> with `NONE` or a secret role nothing changes on screen (as the profiles, SPEC-07 §4.3).

| Step | Model | Effort |
|---|---|---|
| M9.1 Specification of zero-clutter | Opus | high |
| M9.2 Clutter rules, settings and the next account schema | Opus | high |
| M9.3 Minimal combat view and the hidden parts | Sonnet | medium |
| M9.4 *Combat view* card, role presets, command and manual | Sonnet | medium |
| M9.5 In-game checklist M9 | Sonnet | low |
| M9.R Release preparation `v0.9.0` | Sonnet | medium |

**Switch.** `zeroclutter` (new in M9.2) stays **off** until M9.R. Off, the window opens, closes and lays out as in
`v1.0.0`, no new game event is registered and nothing is written but the schema; tests that need it off set it to
`false` in `M.features`, and `test_features.lua` keeps it off in the shipped code until `v1.1.0`. The parts already on
(`monitor`, `multitarget`, `profiles`, the window comfort of M8.4b) do not change with the switch off.

### M9.1 — Specification of zero-clutter
- Branch: `step/m9-1-spec`
- Spec: SPEC-03 §4.2, §4.5, §4.7, §5.1; SPEC-04 §3.1; SPEC-07 §2.3, §4; SPEC-02 §3.11–§3.12; ui-style; SPEC-09 Q13,
  Q28, Q32–Q34, Q39; ADR 0003, 0014, 0015, 0020
- Scope: a new SPEC-03 §7 *Zero-clutter (M9)*: the rules ZC-01… for when the window shows itself (a new value of
  `settings.monitor.show`, *In combat only*, next to `auto`, `always`, `manual`, and its delay), the **minimal combat
  view** (the *Compact in combat* of §4.2: no tabs, no footer in combat; header, rows, Coach strip; the title bar kept
  for moving and closing), which parts hide or collapse for which role and group (the Dungeon Focus and the pull bar
  solo or with the reach *target only*, the Coach strip for whom, the footer), how a hidden part comes back (one click,
  a tooltip with the reason), what never hides (the state badge, UNKNOWN and its reason, an alert); the keys and their
  defaults, which ones go into the role profiles (`Config.PROFILE_KEYS`) and the presets; upgrades never overwrite what
  the player chose (the lesson of Q32: a migration adds only new keys); the switch, events, card, command, debug
  section, demo, tests per step and what waits for the game; SPEC-02 the next account schema (**9** if no other step
  took it); SPEC-00 §5 and D-entries; SPEC-09 new Q for the defaults; the steps below detailed.
- Done when:
  - [x] SPEC-03 §7 says, for every key, role answer, group and combat state, what the player sees and how each hidden
    part comes back; nothing reliable (state, UNKNOWN, reason, alert) can be hidden by a rule; the defaults are a
    proposed answer in SPEC-09; `check_docs.py` passes.
  - *Done (2026-11-29)*: SPEC-03 §7 (ZC-01–ZC-09; `combat` and `monitor.hideDelay`; the minimal view; the pull bar out
    solo, with reach `target`/`none` and for healers and damage dealers in a raid, back for a danger to the player; the
    Coach strip without room solo until its first message; parts only come back during a fight; the `eye` button;
    `/atw view`); SPEC-02 §3.13 account schema **9** (a no-op migration, `view.focus` and `view.strip` in the profiles
    with `auto` presets); SPEC-00 D32–D34; SPEC-01 `zeroclutter` and `CLUTTER_CHANGED`; ui-style §3.9; SPEC-09 Q43.
- Real client: none (specification).

### M9.2 — Clutter rules, settings and the next account schema
- Branch: `step/m9-2-clutter-rules`
- Depends on: M9.1
- Spec: SPEC-03 §7; SPEC-02 (the new account schema); ADR 0005, 0020
- Scope: the `zeroclutter` switch (off) in `Core/Features.lua` and `test_features.lua`; `Core/Config.lua` the new
  account schema **whole** (the keys of SPEC-03 §7, their rules, the new `show` value, the profile keys and presets,
  the migration adding only the new keys); behind the switch `Data/Clutter.lua` (no frames): from `COMBAT_STARTED`,
  `COMBAT_ENDED`, `GROUP_CHANGED`, `PROFILE_CHANGED`, `MOBS_UPDATED` (the reach) and the role, which parts are visible,
  collapsed or hidden and why, emitted as `CLUTTER_CHANGED` on the Bus; the *Clutter* section of `/atw debug`.
- Done when:
  - [x] Upgrading from schema 8 changes nothing on screen and keeps every saved choice; every role, group, reach and
    combat answer of SPEC-03 §7 gives the parts it lists; `NONE` or a secret role changes nothing; with the switch off
    nothing is registered and `Clutter` answers "everything visible".
  - *Done (2026-11-29)*: `zeroclutter` (off); account schema 9 whole in `Core/Config.lua` (`combat`, `hideDelay`,
    `view.*`, 18 profile keys, an empty step 9); `Data/Clutter.lua` with `State`, `Minimal`, `Hidden`, `Reveal`,
    `Return`, `Explain` and the *Clutter* debug section; a sixth return cause `rule` and the reach known at
    `COMBAT_STARTED` (SPEC-03 §7.8, Q44); the Monitor card leaves `combat` to M9.4 and `Window.ShowMode` counts it as
    `auto` until M9.3. Tests: `test_clutter.lua` and additions to `test_config`, `test_profiles`, `test_features`,
    `test_diagnostics`, `test_api_boundary`.
- Tests: `test_clutter.lua`; additions to `test_config.lua` (the new schema and its migration), `test_features.lua`,
  `test_diagnostics.lua`, `test_profiles.lua`, `test_api_boundary.lua`.
- Real client: the role answer in a finder group, a hand-made group and a raid (P9); `GROUP_ROSTER_UPDATE` when
  joining and leaving.

### M9.3 — Minimal combat view and the hidden parts
- Branch: `step/m9-3-combat-view`
- Depends on: M9.2
- Spec: SPEC-03 §4.2, §4.7, §7; ui-style
- Scope: behind the switch: in `UI/Window.lua` the *In combat only* show rule and the minimal combat view (tabs and
  footer out in combat, back at `COMBAT_ENDED`; the top edge fixed; the auto height of M8.4b following the parts
  shown); the list header and the footer out in combat (the footer back while it warns); `UI/FocusList.lua` the pull bar and
  list out, or back for a danger to the player, as `CLUTTER_CHANGED` says (no collapsed line: SPEC-03 §7.4); `UI/CoachStrip.lua` without room (`waiting`) where the rules say, opened by its first message; the `eye` button in
  the title bar brings every part back until the end of the fight; previews of the minimal view (three themes, both languages).
- Done when:
  - [x] The window opens and closes with combat as the setting says, never during a demo, never taking keys in
    combat; the minimal view keeps the state badge, UNKNOWN and its reason visible; a hidden part comes back with one
    click and its tooltip says why it was hidden; the window does not jump when parts hide or show; the budget tests
    pass; with the switch off the window is as in `v1.0.0`.
  - *Done (2026-11-30)*: behind `zeroclutter`: `UI/Window.lua` (`combat` and `monitor.hideDelay`, the tabs out, the
    `eye` button and its tooltip, the pill's quality line, the height of the parts shown), `UI/ThreatList.lua` (list
    header and footer out, the footer back when it warns), `FocusList.Placed` and `/atw focus`, `CoachStrip.Placed` and
    `Claim`; SPEC-03 §7.8, SPEC-09 Q45; previews `monitor-minimal` and `monitor-minimal-solo`; tests in `test_window`,
    `test_comfort`, `test_focus_list`, `test_coach_strip` and `Tests/long/test_monitor_budget`. The wiki comes with the
    card (M9.4): nothing is visible with the switch off.
- Tests: additions to `test_window.lua`, `test_comfort.lua`, `test_focus_list.lua`, `test_coach_strip.lua`,
  `Tests/long/test_monitor_budget.lua`; a test that no frame is shown or hidden by the rules in combat lockdown where
  the game forbids it (the window is not protected: the mock's taint log stays empty).
- Real client: the minimal view in combat in a party and a raid, at several scales; opening and closing with combat in
  a battleground; the game's taint log.

### M9.4 — *Combat view* card, role presets, command and manual
- Branch: `step/m9-4-combat-view-card`
- Depends on: M9.3
- Spec: SPEC-03 §7; SPEC-07 §4.2
- Scope: behind the switch: the *Combat view* card in `UI/Settings.lua` (show rule, minimal view, the parts per role),
  saved into the active profile where SPEC-03 §7 says; the presets of `tank`, `healer`, `damager` (`auto` for all, SPEC-03 §7.6); `/atw view` in `Core/Commands.lua`; the locale keys in `enUS` and `itIT`; the wiki *Settings*, *Interface Tour*,
  *Threat Monitor* and *Commands* pages and a section *Zero-clutter* (both languages); previews of the card.
- Done when:
  - [x] Every option of the card changes what M9.3 shows, at once out of combat and at the next combat in combat; the
    presets give the defaults of SPEC-03 §7; the texts fit at the minimum size in both languages; the manual explains
    how to bring every part back.
  - *Done (2026-11-30)*: behind `zeroclutter`: the *Combat view* card in `UI/Settings.lua` (it takes *When the window
    shows* from the Monitor card), `/atw view` in `Core/Commands.lua`, the texts in `enUS` and `itIT`; the presets were
    already `auto` since M9.2; SPEC-03 §7.8 *Realizzato in M9.4*; wiki *Settings*, *Interface Tour*, *Threat Monitor*
    (*Zero-clutter*) and *Commands*; preview `settings-combat-view`; tests in `test_settings`, `test_commands`,
    `test_profiles`, `test_ui_texts`.
- Tests: additions to `test_settings.lua`, `test_commands.lua`, `test_ui_texts.lua`, `test_profiles.lua`.
- Real client: the card's texts with the real fonts in both languages.

### M9.5 — In-game checklist M9
- Branch: `step/m9-5-checklist`
- Depends on: M9.4
- Spec: SPEC-08 §4
- Scope: `docs/checklists/M9.md` (the switch on in the installed copy while it is off, backup; every *Real client* line
  of M9.2–M9.4 in a section; the defaults of SPEC-09; a table linking each line to its section); the checklists index.
- Done when:
  - [x] `M9.md` covers every *Real client* line of M9.2–M9.4.
  - *Done (2026-11-30)*: [docs/checklists/M9.md](../checklists/M9.md): backup, the update from schema 8 with the switch
    off, the switch turned on in the installed copy, a section per *Real client* line, the defaults of Q43–Q45 and the
    table linking each line to its section; checklists index. Not run in the game.
- Real client: the checklist is for the owner to run.

### M9.R — Release preparation `v0.9.0`
- Branch: `chore/release-v0.9.0`
- Depends on: M9.5 (the owner's decision of 2026-11-30 replaced the wait for `v1.0.0` and the number `v1.1.0`,
  [SPEC-09 Q47](../specs/SPEC-09-risks-open-questions.md))
- Spec: SPEC-08 §6; ADR 0014 (update of 2026-11-30); `docs/RELEASING.md`
- Scope: the `zeroclutter` switch on, `SHIPPED_ON` in `test_features.lua`; the M9 entries of the changelog promoted to
  `0.9.0`; READMEs, wiki and CurseForge draft status; the Release workflow dry run (with `--long`), then the tag
  `v0.9.0` and its GitHub Release; CurseForge only if the owner has set it up (Q6).
- Done when:
  - [x] The switch is on; changelog promoted, status updated; the checks are green (quick and long).
  - *Done (2026-11-30)*: release preparation shipped, dry run green, tag `v0.9.0` on `940cf7d` and its
    [GitHub Release](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v0.9.0) published. Not verified in
    the game; CurseForge is not set up in the repository.
