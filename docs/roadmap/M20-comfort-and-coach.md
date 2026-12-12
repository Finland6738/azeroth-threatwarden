# M20 — Comfort and Coach (Vigilwarden, the module)

**Goal:** two new Coach signals in the core, and the new companion module **Vigilwarden** with its first comforts:
disabled settings that say why, your threat near the cursor, and the game icon flashing on critical alerts. From the
review of GoodRange and Reach of 2026-12-10 (ideas only, no code copied) and the owner's decisions on issues
[#209](https://github.com/Finland6738/azeroth-threatwarden/issues/209),
[#210](https://github.com/Finland6738/azeroth-threatwarden/issues/210),
[#211](https://github.com/Finland6738/azeroth-threatwarden/issues/211),
[#214](https://github.com/Finland6738/azeroth-threatwarden/issues/214) and
[#216](https://github.com/Finland6738/azeroth-threatwarden/issues/216)
([ADR 0031](../adr/0031-distance-bands-to-enemies-and-the-vigilwarden-module.md); SPEC-00 D66–D67;
[SPEC-11](../specs/SPEC-11-vigilwarden.md) §3–§5; [SPEC-04 §11](../specs/SPEC-04-alerts-coach.md#11-segnali-nuovi-del-coach-m20)).

**Exit criterion:** Vigilwarden loads as its own addon next to the core and Plateswarden, can be unticked in the AddOns
list, and while it is loaded every disabled control in Settings says why, the threat label follows the cursor only in
combat, and the game icon flashes only on the chosen critical alerts; the Coach says *may flee* and the pet's lines only
from readable data, worded as possibilities where they are hypotheses.

*State (2026-12-12): specified (M20.1); the Coach's signals (M20.2), the module (M20.3) and its three comforts
(M20.4–M20.6) built, switched off; the in-game checklist written (M20.7), not run.*

> **After `v1.0.0`** (owner's decision of 2026-12-10). These features come after `v1.0.0`: every step is built behind
> its switch, **off** on `main`; the in-game checklist and M20.R wait until after `v1.0.0`, and M20.R waits for the
> owner's word. Proposed version **`v1.1.0`** ([SPEC-09 Q126](../specs/SPEC-09-risks-open-questions.md)). The
> Vigilwarden folder stays out of the release package until `v1.0.0` is out (Q126).
>
> **The owner's split** (2026-12-10): #210 and #211 are the core's (the Coach); #209, #214 and #216 are Vigilwarden's,
> **entirely** (the flash too). With Vigilwarden unticked, no setting of the core or of Plateswarden explains why it is
> disabled (#216).

| Step | Model | Effort |
|---|---|---|
| M20.1 Specification of the module, the comforts and the Coach signals | Opus | high |
| M20.2 The Coach: *may flee* and the pet's signals | Sonnet | high |
| M20.3 Vigilwarden as its own addon | Opus | high |
| M20.4 Disabled settings explain why | Sonnet | medium |
| M20.5 Your threat near the cursor | Sonnet | medium |
| M20.6 The game icon flashes on critical alerts | Sonnet | medium |
| M20.7 In-game checklist M20 | Sonnet | low |
| M20.R Release preparation `v1.1.0` (after `v1.0.0`) | Sonnet | medium |

**Switches** ([SPEC-11 §13.1](../specs/SPEC-11-vigilwarden.md#131-interruttori)): `coachflee` and `coachpet` (M20.2),
`vigilwarden` (M20.3), `explain` (M20.4), `cursorthreat` (M20.5), `alertflash` (M20.6); all **off** until M20.R. Off,
the Coach is that of `v1.0.0`, the core refuses the module's join, and nothing of SPEC-11 §3–§5 exists.

### M20.1 — Specification of the module, the comforts and the Coach signals
- Branch: `step/m20-1-spec`
- Session: Opus, high
- Depends on: the plan of 2026-12-10 (this file, SPEC-11, ADR 0031)
- Spec: SPEC-11 §0–§5, §13; SPEC-04 §11; SPEC-01 §3, §8; SPEC-02 §3; ADR 0026, 0031; SPEC-09 Q126, Q127, Q136,
  Q139–Q141; the API dump (consulted, never copied)
- Scope: close the sections marked **[da completare in M20.1]**: the module's interface version and what the core
  gives it, the card and `/atw vw`, the settings `settings.vigil.*` with their defaults (no new schema), the Bus events,
  the exact words of Y1–Y3 and the priorities against every Coach rule, the reason keys `WHY_*` of every control that
  can be disabled (a list from `UI/Settings.lua`), the cursor label's layout in points; SPEC-01 (modules, switches, API
  rows: `FlashClientIcon`, `GetCursorPosition`, `UnitCreatureType` by number, `PET_ATTACK_START`); SPEC-02 (the keys);
  tests per step.
- Done when:
  - [x] No section of SPEC-11 §3–§5 or SPEC-04 §11 is marked *to complete*; every value shown has its category and its
    *unknown* form; every new API has its dump entry; `check_docs.py` passes.
- Real client: none (specification).
- *Done (2026-12-12)*: SPEC-11 §3–§5 (the module's interface version 1, the card, `/atw vw`, the 29 + 5 controls with
  their `WHY_OFF_*` reasons, the label in points, the flash; rules EX, CT, FL; the table of values shown in §3.8), SPEC-04
  §11 (Y1–Y3 with their words, priorities 18, 17 and 50 in the full table, when the Coach speaks alone or without a
  target, wording rules WR-19–WR-21), SPEC-01 (modules, `COACH_SIGN_CHANGED`, the six switches, API rows
  `ui.FlashClientIcon`, `unit.HealthBelow`, `secret.HealthMax`, `pet.ActionInfo`, the events), SPEC-02 §3.21 (no new
  schema) and the tests per step. `GetCursorPosition` and `UnitCreatureType` were already in `Compat`. New questions
  **Q145** (Y2 only with the pet on aggressive: an order to a pet cannot be seen, so the usual pet pull would trigger it
  every time) and **Q146** (explanations on by default; the lines the core already shows stay). Specification only.

### M20.2 — The Coach: *may flee* and the pet's signals
- Branch: `step/m20-2-coach-signals`
- Session: Sonnet, high
- Depends on: M20.1
- Spec: SPEC-04 §11 (Y1–Y3, YC-01–YC-06, WR-19–WR-21); SPEC-04 §9–§10 (the control tools); SPEC-10 §15.7 (one advice
  per plate); SPEC-09 Q139, Q140, Q145; issues #210, #211
- Scope: the switches `coachflee` and `coachpet` (off); Y1 (a humanoid by creature-type **number**, only with
  `Abilities.CREATURE` from P16, readable health under 25 %, once per mob and fight, with a known control tool when
  `tactics` is on), Y2 (the pet, on aggressive, entered combat with no player action in the 3 s before, a hypothesis), Y3
  (the pet holds a mob and no tank does, not repeating the `pet` alert); `Data/CoachSigns.lua`; the pet unit and its
  events in the mock client; locale keys in every shipped language.
- Done when:
  - [x] Each rule fires only from readable data; a secret type, health or comparison gives no line; the wording says
    *may* where it is a hypothesis and has no number; with the switches off the Coach is unchanged.
- Tests: `test_coach_signs.lua`; additions to `test_coach.lua`, `test_coach_wording.lua`, `test_plate_advice.lua`,
  `test_features.lua`, `test_mock_game.lua` and the others of SPEC-04 §11.8.
- Real client: a humanoid fleeing in a dungeon; a hunter's or warlock's pet on aggressive mode pulling on its own; a
  mob on the pet with and without a tank.
- *Done (2026-12-12)*: `Data/CoachSigns.lua` (the facts of Y1–Y3, the 8 s of YC-05, the pet's pull of YC-06, the events only
  out of combat), the rules Y1–Y3 and the lists of §11.4 in `Data/CoachRules.lua`, the reduced contexts of §11.3 in
  `Data/Coach.lua`, Y1 and Y3 per plate (also SAFE) in `Data/PlateThreat.lua`, `Compat.Unit.HealthBelow` and
  `Compat.Pet.Mode`, the switches `coachflee` and `coachpet`, the codes `M`, `N`, `O`, nine keys in the 25 languages, the
  pet and the health in the mock client. Two small choices the specification leaves open: a mob is read every
  0.5 s × (the mobs remembered ÷ 8, rounded up) so that none waits for the first eight, and Y2's `COACH_SIGN_CHANGED`
  comes on the next frame so that the recorder has opened its session; with no monitored mob the tracker's tick
  (`MOBS_UPDATED`) has the Coach look again. Not verified in the game: the words of `GetPetActionInfo`, the order of
  `UNIT_FLAGS` and the player's combat, the health of enemies in a dungeon.

### M20.3 — Vigilwarden as its own addon
- Branch: `step/m20-3-vigil-module`
- Session: Opus, high
- Depends on: M20.1
- Spec: SPEC-11 §3 (VW-01, VW-02, VW-08); ADR 0026, 0031; SPEC-09 Q126, Q127
- Scope: the switch `vigilwarden` (off); the folder `AzerothThreatwarden_Vigilwarden/` (TOC with the core's Interface
  and version, `## Dependencies: AzerothThreatwarden`, the logo, no SavedVariables; `Module.lua`), the join through
  `AzerothThreatwarden:JoinModule` with `Vigil.MODULE_API` and `ns.MODULES`; the card *Vigilwarden* (loaded, not
  loaded and how to enable it, other version; none with the switch off) and `/atw vw` (*This arrives in a later
  version* with the switch off); the *Vigilwarden* section of
  `/atw debug`; `tools/check_package.py`, `tools/install_addon.py`, `tools/check_addon.py`, `.pkgmeta` and the test
  harness learn the third folder (left out of the release zip until `v1.0.0` is out, Q126); README install steps and
  the wiki page *Vigilwarden*.
- Done when:
  - [x] The module joins once, refuses another version, does nothing with the switch off, and the core works the same
    with the module missing; no new global; the package check knows three folders.
- Tests: `test_vigil_module.lua`; additions to `test_features.lua`, `test_settings.lua`, `test_commands.lua`,
  `test_diagnostics.lua`, `test_init.lua`; the tools' own checks.
- Real client: the module's line in the AddOns list, unticking and ticking it with `/reload`.
- *Done (2026-12-12)*: the folder `AzerothThreatwarden_Vigilwarden/` (TOC, `Module.lua`, `UI/Vigil.lua`, the view that starts
  and stops the parts), `Data/Vigil.lua` in the core (version 1, `Module()`, `On()`, the list `PARTS`, the debug section),
  `ns.MODULE_SWITCH` in `JoinModule`, the switch `vigilwarden` (off), the card, `/atw vw`, every key of `settings.vigil`
  (no new schema), 12 locale keys in the 25 languages, three folders in the tools and the test harness, `HELD` in
  `tools/check_package.py`. No part of the module yet: the card says so, and `/atw vw status` has no line of a part.
  Small additions to the specification: `Vigil.PARTS`, `Available()`, `PartWanted()`, `PartOn()` and the view's `AddPart`,
  which M20.4–M20.6 use; the key `VIGIL_TITLE`. Not verified in the game: the module's line in the AddOns list.

### M20.4 — Disabled settings explain why
- Branch: `step/m20-4-settings-why`
- Session: Sonnet, medium
- Depends on: M20.3
- Spec: SPEC-11 §3.6; issue #216 (the owner: with the module unticked, no explanation, for core and Plateswarden
  settings too)
- Scope: the switch `explain` (off); the core's hook `Settings.OnDisabledHover`; in Vigilwarden the table *control →
  reason* and the tooltip line (the reason and what enables it); the keys `WHY_OFF_*` in every shipped language.
- Done when:
  - [x] Every control that can be disabled, in every card of the core, Plateswarden and Vigilwarden, has a reason in
    every language; without the module or with the switch off no line is added.
- Tests: `test_settings_why.lua` (walks every control with a disabling condition); `test_ui_texts.lua`.
- Real client: hovering disabled controls in the Settings window, in two languages.
- *Done (2026-12-12)*: the switch `explain` (off), the part `explain` in `Vigil.PARTS`, `Settings.Disables` /
  `OnDisabledHover` / `IsOff` in `UI/Settings.lua`, the module's `UI/SettingsWhy.lua` (the table control → reasons), the
  card's switch and note, `WHY_OFF_*` (with those of M20.5 and M20.6) and `VIGIL_EXPLAIN*` in the 25 languages. The
  controls are **30**, not the 29 first counted. M20.5 and M20.6 register their controls with `Settings.Disables` and add
  their lines to the table (`WHY_OFF_CURSOR`, `WHY_OFF_CLIENT` are already translated). Not verified in the game: the
  tooltips, above all on a disabled slider.

### M20.5 — Your threat near the cursor
- Branch: `step/m20-5-cursor-threat`
- Session: Sonnet, medium
- Depends on: M20.3
- Spec: SPEC-11 §4; SPEC-03 (the threat list's forms); SPEC-07 §1 (the read budget); SPEC-09 Q136; issue #214
- Scope: the switch `cursorthreat` (off); `Compat` for `GetCursorPosition`; in Vigilwarden the label that follows the
  pointer only in combat over a hostile `mouseover` that has the player on its threat list, with the threat list's
  form and category (percentage, *state only*, *Unknown* with the reason), at most one read of its own every 0.2 s,
  and none while the monitor, the tracker or the plate has a fresh one (SPEC-11 CT-04); settings: on/off, offset X/Y,
  font size, opacity; the wiki.
- Done when:
  - [x] The label never shows out of combat, never shows a number the threat list would not show, and costs nothing
    while hidden.
- Tests: `test_cursor_threat.lua`; additions to `test_settings.lua`, `test_config.lua`.
- Real client: the label over mobs in a dungeon pull, with UI scale changes.
- *Done (2026-12-12)*: the switch `cursorthreat` (off), `Data/MouseThreat.lua` (the four sources, at most one own read
  every 0.2 s, `Listen` for `UPDATE_MOUSEOVER_UNIT`), the module's `UI/CursorThreat.lua` (the label, the tick
  `vigil.cursor` only with an enemy under the pointer), the group in the *Vigilwarden* card (on/off and four sliders,
  their reasons in `SettingsWhy.lua`, 34 controls), 7 texts in the 25 languages. Two choices beyond the specification:
  a tank that holds the mob costs a second call (the lead, as the plates do) inside the same 0.2 s, since without it the
  label would say *Unknown*; and the game event is registered by the core module, not by the view (a `UI/` file calls
  no game API). `test_settings.lua` and `test_config.lua` needed no change: the keys and ranges came with M20.3. Not
  verified in the game: the event when the pointer leaves a mob, the label over a real pull and with another UI scale.

### M20.6 — The game icon flashes on critical alerts
- Branch: `step/m20-6-alert-flash`
- Session: Sonnet, medium
- Depends on: M20.3
- Spec: SPEC-11 §5; SPEC-04 §1 (alert types); SPEC-09 Q141; issue #209 (first part)
- Scope: the switch `alertflash` (off); `Compat` for `FlashClientIcon`; in Vigilwarden the setting *Flash the game
  icon on critical alerts* (off), listening to `ALERT_RAISED` for `aggro`, `lost` and `danger` on the player, at most
  one flash every 10 s; the wiki.
- Done when:
  - [x] Only the chosen alerts flash, never more often than the cooldown; nothing flashes on screen.
- Tests: `test_alert_flash.lua` with a fake clock.
- Real client: the taskbar icon flashing with the game in the background (Windows).
- *Done (2026-12-12)*: the switch `alertflash` (off), `Compat.FlashClient` (API `ui.FlashClientIcon`, checked against the
  dump), the module's `UI/AlertFlash.lua` (listens to `ALERT_RAISED` only while the part is on; `briefly = false`, one
  flash every 10 s at most), the switch in the *Vigilwarden* card with its reasons (35 controls), 2 texts in the 25
  languages. A failed or missing call does not start the cooldown. Not verified in the game: whether the icon flashes at
  all, what `briefly = false` does, and that nothing happens with the game in front.

### M20.7 — In-game checklist M20
- Branch: `step/m20-7-checklist`
- Session: Sonnet, low
- Depends on: M20.6
- Spec: SPEC-08 §4
- Scope: `docs/checklists/M20.md` (every *Real client* line of M20.2–M20.6; questions Q126, Q127, Q136, Q139–Q141,
  Q145, Q146) and the checklists index.
- Done when:
  - [x] `M20.md` covers every *Real client* line of M20.2–M20.6.
- Real client: the checklist is for the owner to run, after `v1.0.0`.
- *Done (2026-12-12)*: [docs/checklists/M20.md](../checklists/M20.md) and its row in the index. Documentation only.
  Nothing in it has been run. *May flee* needs the creature-type number of *humanoid* from probe check P16, written by
  hand in the installed `Data/Abilities.lua` for the test.

### M20.R — Release preparation `v1.1.0`
- Branch: `chore/release-v1.1.0`
- Session: Sonnet, medium
- Depends on: M20.7, the tag `v1.0.0` and the owner's word
- Spec: SPEC-08 §6; ADR 0014; `docs/RELEASING.md`; SPEC-09 Q126
- Scope: the M20 switches on (those the owner chooses), `SHIPPED_ON`; the Vigilwarden folder in the release package;
  changelog promoted to `1.1.0`; READMEs, wiki and the CurseForge draft; the dry run (with `--long`), then the tag
  `v1.1.0` and its GitHub Release, on the owner's word.
- Done when:
  - [ ] The switches are on, the package has three folders, the checks and the dry run are green, and the tag
    `v1.1.0` and its GitHub Release exist.
