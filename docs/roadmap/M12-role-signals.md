# M12 — Adaptive class and role signals

**Goal:** signals that adapt to the player's role, built only from what the addon reads: the tank warned about
damage dealers approaching fast on any mob, the healer about threat spread over several mobs, and a *threat drop seen
in the samples* labelled **hypothesis**. Class or ability events (a resisted taunt, a resisted threat drop, threat
redirection) are checked for feasibility and stay out unless the game and the owner allow them. The owner's idea **B**
of 2026-11-27, planned on 2026-11-29
([issue 87](https://github.com/Finland6738/azeroth-threatwarden/issues/87), [SPEC-09 Q39, Q42](../specs/SPEC-09-risks-open-questions.md)).

**Exit criterion:** each role gets only its signals, each signal says on which data it rests and with which category,
a hypothesis is worded *probably* and never as a cause or an alert, and no class or ability is named beyond the
owner's *lower ranks*; released as `v1.4.0` after `v1.3.0`.

*State (2026-11-29): planned. Nothing is built yet.*

> **After `v1.0.0`** (owner's decision of 2026-11-29, [ADR 0014](../adr/0014-one-version-per-milestone-and-feature-switches.md)
> update). Built now behind the switch `rolesignals`, **off** on `main`; M12.R turns it on and tags `v1.4.0` only after
> `v1.3.0` exists.
>
> **What exists and what cannot be read.** The tank's *fast-approaching damage dealer* is Coach T4 (SPEC-04 §2.2); a
> melee / ranged split is not needed (the scaled percentage puts the pull at 100 %); the thresholds are configurable
> (82 / 91, Q7). A resisted taunt, a resisted threat drop, threat redirection or a specific ability's threat drop need
> the **combat log**: `CombatLogGetCurrentEventInfo` is absent from the Forever API dump; `C_CombatLogSecure` and
> `C_CombatLogInternal` are, by their names, for the game's own interface, and `C_CombatLog.IsCombatLogRestricted`
> hints at a restriction (probe P7, [SPEC-09 R3](../specs/SPEC-09-risks-open-questions.md)).
> `UNIT_SPELLCAST_SUCCEEDED` gives a spell ID for group units (P7), but recognising abilities would name them, which
> COA-04 and the owner's answer to Q11 forbid except for the generic *lower ranks*. M12 does not cross that line on
> its own ([SPEC-09 Q42](../specs/SPEC-09-risks-open-questions.md)); the role profiles (M8.2) choose which signals a
> role sees.

| Step | Model | Effort |
|---|---|---|
| M12.1 Specification and feasibility of role signals | Opus | high |
| M12.2 Threat drop seen in the samples, signal keys and the next account schema | Opus | high |
| M12.3 Role-adaptive signals in the Coach | Sonnet | high |
| M12.4 *Signals* card, presets and manual | Sonnet | medium |
| M12.5 In-game checklist M12 | Sonnet | low |
| M12.R Release preparation `v1.4.0` (waits for `v1.3.0`) | Sonnet | medium |

**Switch.** `rolesignals` (new in M12.2) stays **off** until M12.R. Off, the Coach, the alerts and the reports are as
in `v1.3.0`; no drop is computed and no new key is written but the schema.

### M12.1 — Specification and feasibility of role signals
- Branch: `step/m12-1-spec`
- Spec: SPEC-04 §2 (every rule), §2.4 (WR-01–WR-07), §2.5, §7; SPEC-03 §2.5; SPEC-07 §1, §4, §8 (M11); SPEC-05 §1.4,
  §3.2; SPEC-08 §1 (P6, P7); SPEC-00 §3 (no class advice, no combat log replacement); SPEC-09 R3, R9, Q11, Q42; ADR
  0003, 0004, 0020; the API dump (consulted, never copied)
- Scope: a new SPEC-04 §8 *Role signals (M12)*: a **feasibility table** for every signal of idea B (fast-approaching
  damage dealer on the monitored mob and on other mobs, healer threat on several mobs, threat drop seen in the samples,
  resisted taunt, resisted threat drop, threat redirection, specific abilities), each with the API or event it would
  need, its presence in the dump, the probe question, the category and the verdict (*built*, *built as hypothesis*,
  *waits for P7 and the owner*, *not feasible*); the **threat drop** (a fall of the scaled percentage, or of the raw
  threat where readable, between readings close in time, with no gap, no change of holder or mob; thresholds and
  minimum spacing; worded *probably*, Coach strip and report only, never an alert, WR-02); the role signals per role
  and how the profiles carry them; the wording test's new rules; what changes in the report (a drop is a calculated
  fact, its reading a hypothesis); the switch, keys, tests per step and what waits for the game; SPEC-09 Q42 detailed;
  the steps below detailed.
- Done when:
  - [ ] Every signal of idea B has a verdict with its reason and its source in the dump or the probe; nothing that
    needs the combat log or names an ability is planned for building; the drop's rule leaves no gap or holder change
    counted as a drop; `check_docs.py` passes.
- Real client: none (specification).

### M12.2 — Threat drop seen in the samples, signal keys and the next account schema
- Branch: `step/m12-2-threat-drop`
- Depends on: M12.1
- Spec: SPEC-04 §8; SPEC-02 (the new account schema); ADR 0003, 0005, 0020
- Scope: the `rolesignals` switch (off) in `Core/Features.lua` and `test_features.lua`; `Core/Config.lua` the next
  account schema **whole** (the signal keys of SPEC-04 §8, in `Config.PROFILE_KEYS` and the presets, a migration adding
  only new keys); behind the switch `Data/ThreatDrop.lua` (no frames, no allocation in the tick): drops of the player's
  row and, for the tank, of the others, from the monitor's own readings (`Data/ThreatCalc.lua` rings), with the
  `THREAT_DROP` Bus event (keys only, never names); in the report the drops as calculated facts from the recorded
  rows, through `Report.Walk` hooks; the *Signals* section of `/atw debug`.
- Done when:
  - [ ] Scripted fights give the drops of SPEC-04 §8 and nothing at a gap, a stale reading, a holder or mob change,
    *state only* or a secret value; upgrading from the previous schema keeps every saved choice; with the switch off
    nothing is computed or registered.
- Tests: `test_threat_drop.lua`; additions to `test_config.lua`, `test_report.lua`, `test_features.lua`,
  `test_diagnostics.lua`, `test_profiles.lua`, `test_api_boundary.lua`.
- Real client: whether a real threat drop shows in the readings at 5 Hz, and how often a reading gap looks like one
  (P6, P10).

### M12.3 — Role-adaptive signals in the Coach
- Branch: `step/m12-3-coach-signals`
- Depends on: M12.2
- Spec: SPEC-04 §2.2–§2.5, §8
- Scope: behind the switch: the new rules in `Data/CoachRules.lua` and `Data/Coach.lua` (the tank's approaching
  damage dealer on another mob from M11's times, when `timetopull` is on; the healer's threat on several mobs from the
  Dungeon Focus rows; the drop as a hypothesis tip with its reason and *probably*), their priorities and cooldowns
  among T1–T7 and D1–D5, the role from the profile and the assigned role; the `H` events of the recorder keep working
  with the new rule ids; the locale keys; the wording test extended (no cause, no ability, *probably* for every
  hypothesis, no alert of category hypothesis).
- Done when:
  - [ ] Each role sees only its signals; a hypothesis never takes the place of a fact of higher priority and never
    raises an alert; every new text passes the wording test in both languages; with `timetopull` off the other-mob
    signal never fires; with the switch off the Coach is as in `v1.3.0`.
- Tests: additions to `test_coach.lua`, `test_coach_wording.lua`, `test_coach_strip.lua`, `test_alerts.lua`,
  `test_recorder.lua`; `Tests/long/test_alerts_raid.lua` with the signals on.
- Real client: the signals in a real party for each role; whether they help or distract (the owner's judgement).

### M12.4 — *Signals* card, presets and manual
- Branch: `step/m12-4-signals-card`
- Depends on: M12.3
- Spec: SPEC-04 §8; SPEC-07 §4.2
- Scope: behind the switch: the *Signals* card in `UI/Settings.lua` (each signal on or off, saved into the active
  profile), the presets of `tank`, `healer`, `damager`; the report's drop lines in `UI/Reports.lua`; the wiki *Alerts
  and Coach*, *Settings* and *Combat Reports* pages and a section *Role signals* with what cannot be detected and why
  (both languages); previews of the card and of a hypothesis tip.
- Done when:
  - [ ] Every option changes what M12.3 shows; the manual lists every signal of idea B with its verdict; the texts fit
    at the minimum size in both languages.
- Tests: additions to `test_settings.lua`, `test_reports.lua`, `test_ui_texts.lua`, `test_profiles.lua`.
- Real client: the card's texts with the real fonts in both languages.

### M12.5 — In-game checklist M12
- Branch: `step/m12-5-checklist`
- Depends on: M12.4
- Spec: SPEC-08 §4
- Scope: `docs/checklists/M12.md` (switch on in the installed copy while it is off, backup; with check P7 of the probe;
  every *Real client* line of M12.2–M12.4; a table linking each line to its section); the checklists index.
- Done when:
  - [ ] `M12.md` covers every *Real client* line of M12.2–M12.4.
- Real client: the checklist is for the owner to run.

### M12.R — Release preparation `v1.4.0`
- Branch: `chore/release-v1.4.0`
- Depends on: M12.5 **and the tag `v1.3.0`** (until it exists the coordinator skips this step)
- Spec: SPEC-08 §6; ADR 0014 (update of 2026-11-29); `docs/RELEASING.md`
- Scope: the `rolesignals` switch on, `SHIPPED_ON`; the M12 entries of the changelog promoted to `1.4.0`; READMEs, wiki
  and CurseForge draft status; the dry run (with `--long`), then the tag `v1.4.0` (standing approval) and its GitHub
  Release; CurseForge only if set up (Q6).
- Done when:
  - [ ] The switch is on; changelog promoted, status updated; the checks are green (quick and long); the dry run is
    green, and the tag `v1.4.0` and its GitHub Release exist.
