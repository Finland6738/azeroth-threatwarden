# M13 — Pre-aggro and proximity (feasibility first)

**Goal:** check whether anything before a pull can be shown without inventing data, and build only that: at most a
count of **hostile nameplates not yet in combat**, worded *may* and labelled **hypothesis**. Never positions,
distances, an aggro radius or a patrol path ([ADR 0003](../adr/0003-data-reliability-categories.md)). The owner's idea
**C** of 2026-11-27, the last milestone, planned on 2026-11-29
([issue 88](https://github.com/Finland6738/azeroth-threatwarden/issues/88), [SPEC-09 Q39](../specs/SPEC-09-risks-open-questions.md)).

**Exit criterion:** either a documented **not feasible** (M13.1, the milestone closes there, the issue closes as not
planned and nothing is released), or a hint that counts only what the game says (hostile, attackable, not in combat,
on a nameplate), labelled hypothesis, with every unknown shown as unknown; released as `v0.13.0` after `v0.12.0`.

*State (2026-11-29): planned. Nothing is built yet.*

> **Feasibility first** (owner's decision of 2026-11-29). There is no threat before combat, and an addon does not get
> enemy positions or aggro radii. What the API dump lists: `NAME_PLATE_UNIT_ADDED` and `_REMOVED`,
> `C_NamePlate.GetNamePlates`, `UnitCanAttack`, `UnitAffectingCombat`, `UnitReaction`, `UnitIsTapDenied`,
> `UnitClassification`, `C_Secrets.ShouldUnitIdentityBeSecret`; also `UnitPosition` and `UnitDistanceSquared`, which
> are not expected to answer for enemies and are **never used** for this (even an answer would not give the aggro
> radius). Whether nameplate units answer out of combat, and whether their combat flag is secret, is not in the probe
> yet: M13.1 adds a probe question (**P13**). If the dump or the probe says nothing is readable, M13 stops at M13.1 or
> at M13.R with *not feasible*.
>
> **Before `v1.0.0` since 2026-12-01** ([SPEC-09 Q55](../specs/SPEC-09-risks-open-questions.md); [ADR 0014](../adr/0014-one-version-per-milestone-and-feature-switches.md) update). Built behind
> the switch `preaggro`, **off** on `main`; M13.R turns it on and tags `v0.13.0` only after `v0.12.0` exists and only
> if P13 shows the hint can be read. The hint needs the game's enemy nameplates, which the addon never turns on
> (as M7, SPEC-07 §1.2).

| Step | Model | Effort |
|---|---|---|
| M13.1 Feasibility check against the API dump and the probe | Opus | high |
| M13.2 Probe check P13: nameplate units out of combat | Opus | high |
| M13.3 Hostile nameplates not in combat (`Data/PreAggro.lua`) | Opus | high |
| M13.4 The pre-aggro hint, its setting and manual | Sonnet | medium |
| M13.5 In-game checklist M13 | Sonnet | low |
| M13.R Release preparation `v0.13.0` (waits for `v0.12.0` and P13) | Sonnet | medium |

**Switch.** `preaggro` (new in M13.3) stays **off** until M13.R. Off, nothing reads a nameplate out of combat, no
event is registered and nothing is written. If M13.1 ends with *not feasible*, steps M13.2–M13.R are not done: each box
gets a *Not done: not feasible (M13.1)* note, and the switch is never created.

### M13.1 — Feasibility check against the API dump and the probe
- Branch: `step/m13-1-feasibility`
- Spec: SPEC-00 §3–§4; SPEC-07 §1.2–§1.5; SPEC-08 §1 (P3, P5, P9, P11); SPEC-01 §8.3; SPEC-09 R4, R13; ADR 0001, 0003,
  0004, 0019; the API dump (consulted, never copied)
- Scope: a new SPEC-07 §9 *Pre-aggro (M13)*: a **feasibility table** for every part of idea C (body pull, patrol,
  a mob about to join, hostile nameplates not in combat), each with the API or event it would need, its presence and
  signature in the dump, its secret checks, the probe question, the category and the verdict (*buildable as
  hypothesis*, *waits for P13*, *not feasible: would invent data*); for what is buildable: the rules PA-01… (a count of
  hostile, attackable, not-in-combat units on nameplates, *may*, hypothesis, never a name list that suggests a path,
  never a distance; only in a group or an instance out of combat; nothing in combat, where the Dungeon Focus takes
  over), the probe question **P13** written into SPEC-08 §1 (nameplate units out of combat: `UnitCanAttack`,
  `UnitAffectingCombat`, `UnitReaction` answers and their secrecy, in the open world, a dungeon and a raid); the
  switch, events, budget, tests per step and what waits for the game. **If nothing is buildable**: the *not feasible*
  verdict with its reasons in SPEC-07 §9, SPEC-09, the issue closed as *not planned*, M13.2–M13.R marked not done, the
  roadmap and READMEs updated.
- Done when:
  - [ ] Every part of idea C has a verdict with its reason and its source; nothing planned shows a position, a
    distance or a radius; either P13 is written and M13.2–M13.4 are detailed, or the milestone is closed as not
    feasible; `check_docs.py` passes.
- Real client: none (specification).

### M13.2 — Probe check P13: nameplate units out of combat
- Branch: `step/m13-2-probe-p13`
- Depends on: M13.1 (only if it plans P13)
- Spec: SPEC-08 §1 (P13), PRB-01–PRB-06; `docs/spike/README.md`
- Scope: P13 in the probe addon `tools/probe/AzTw_Probe/` (in `Checks_Units.lua` or a file of its own: on
  `NAME_PLATE_UNIT_ADDED` out of combat, the answers of the calls of SPEC-08 §1 and their secrecy, scrubbed as the other
  checks, never a name or a GUID in the export), its stub in the registry, `tools/check_probe.py`, the probe guide and
  the results template `docs/spike/` (P13 row).
- Done when:
  - [ ] The probe offers P13 offline (mock client) with the context stamp and the export as P1–P12; the probe stays
    never distributed and touches nothing of the addon.
- Tests: the probe's own checks (`tools/check_probe.py`) and its mock run.
- Real client: P13 itself, run by the owner with the probe.

### M13.3 — Hostile nameplates not in combat
- Branch: `step/m13-3-preaggro-model`
- Depends on: M13.2
- Spec: SPEC-07 §9; SPEC-01 §8.3; ADR 0003, 0019
- Scope: the `preaggro` switch (off) in `Core/Features.lua` and `test_features.lua`; in `Core/Compat.lua` the calls of
  SPEC-07 §9 with their dump entries and capability (`preAggro`), secret answers as *not available*; behind the switch
  `Data/PreAggro.lua` (no frames): from `NAME_PLATE_UNIT_ADDED` and `_REMOVED` out of combat, in a group or an instance,
  the count of hostile, attackable, not-in-combat nameplate units, with a reason when it cannot count (nameplates off,
  secret, no answer), `PRE_AGGRO_UPDATED` on the Bus (counts only); stops at `COMBAT_STARTED`; the *Pre-aggro* section
  of `/atw debug`; the mock client's nameplate units out of combat.
- Done when:
  - [ ] Every answer of the mock (attackable or not, in combat or not, secret, missing, nameplates off) gives the count
    or the reason of SPEC-07 §9; nothing is read in combat or solo outside an instance; the count is never a guess; with
    the switch off nothing is registered.
- Tests: `test_pre_aggro.lua`; additions to `test_compat.lua`, `test_api_boundary.lua`, `test_features.lua`,
  `test_diagnostics.lua`, `test_mock_game.lua`.
- Real client: P13; the cost with many nameplates in a city or a raid (P10).

### M13.4 — The pre-aggro hint, its setting and manual
- Branch: `step/m13-4-preaggro-hint`
- Depends on: M13.3
- Spec: SPEC-07 §9; ui-style; SPEC-04 §2.4 (WR-02)
- Scope: behind the switch: the hint in the compact window out of combat (one line: *N hostile nearby may join*, the
  hypothesis word, the reason when unknown), its setting (off by default unless SPEC-07 §9 proposes otherwise) in the
  *Dungeon Focus* card; the locale keys; the wiki *Dungeon Focus* and *Limits and Compatibility* pages with what can
  never be known before a pull (both languages); previews.
- Done when:
  - [ ] The hint shows only the count and its category, *may* and *probably* where it interprets, never a distance;
    it disappears at `COMBAT_STARTED`; the words pass the wording test; with the switch off nothing is shown.
- Tests: additions to `test_window.lua` (or `test_focus_list.lua`), `test_settings.lua`, `test_coach_wording.lua`,
  `test_ui_texts.lua`.
- Real client: the hint before real pulls: does the count match the mobs that then join?

### M13.5 — In-game checklist M13
- Branch: `step/m13-5-checklist`
- Depends on: M13.4
- Spec: SPEC-08 §4
- Scope: `docs/checklists/M13.md` (switch on in the installed copy while it is off, backup; with P13 of the probe;
  every *Real client* line of M13.2–M13.4; a table linking each line to its section); the checklists index.
- Done when:
  - [ ] `M13.md` covers every *Real client* line of M13.2–M13.4.
- Real client: the checklist is for the owner to run.

### M13.R — Release preparation `v0.13.0`
- Branch: `chore/release-v0.13.0`
- Depends on: M13.5, **the tag `v0.12.0`** and **the answer of P13** (until both exist the coordinator skips this step)
- Spec: SPEC-08 §6; ADR 0014 (update of 2026-11-29); `docs/RELEASING.md`
- Scope: if P13 says the hint can be read: the `preaggro` switch on, `SHIPPED_ON`; the M13 entries of the changelog
  promoted to `0.13.0`; READMEs, wiki and CurseForge draft status; the dry run (with `--long`), then the tag `v0.13.0`
  (standing approval) and its GitHub Release; CurseForge only if set up (Q6). If P13 says it cannot: the code is
  removed or stays off, *not feasible* is documented as in M13.1, and no tag is made.
- Done when:
  - [ ] Either the switch is on and the tag `v0.13.0` and its GitHub Release exist after green checks and dry run, or
    the milestone is closed as not feasible with the reasons written.
