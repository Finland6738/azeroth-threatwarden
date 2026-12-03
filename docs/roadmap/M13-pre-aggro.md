# M13 — Pre-aggro and proximity (feasibility first)

**Goal:** check whether anything before a pull can be shown without inventing data, and build only that: at most a
count of **hostile nameplates not yet in combat**, worded *may* and labelled **hypothesis**. Never positions,
distances, an aggro radius or a patrol path ([ADR 0003](../adr/0003-data-reliability-categories.md)). The owner's idea
**C** of 2026-11-27, the last milestone, planned on 2026-11-29
([issue 88](https://github.com/Finland6738/azeroth-threatwarden/issues/88), [SPEC-09 Q39](../specs/SPEC-09-risks-open-questions.md)).

**Exit criterion:** either a documented **not feasible** (M13.1, the milestone closes there, the issue closes as not
planned and nothing is released), or a hint that counts only what the game says (hostile, attackable, not in combat,
on a nameplate), labelled hypothesis, with every unknown shown as unknown; released as `v0.13.0` after `v0.12.0`.

*State (2026-12-02): M13.1 done: the feasibility check says one part of idea C can be built as a hypothesis (the count
of hostile nameplates not in combat), released only if the probe question P13 says it can be read; body pulls, patrols
and a mob about to join are not feasible ([SPEC-07 §9](../specs/SPEC-07-multi-target-heatmap-profiles.md#9-pre-aggro-m13)).
Nothing of the code is built yet.*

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

*Released (2026-12-03): in `v0.14.0` with the switch off ([SPEC-09 Q79](../specs/SPEC-09-risks-open-questions.md)).*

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
  - [x] Every part of idea C has a verdict with its reason and its source; nothing planned shows a position, a
    distance or a radius; either P13 is written and M13.2–M13.4 are detailed, or the milestone is closed as not
    feasible; `check_docs.py` passes.
- Real client: none (specification).
- *Done (2026-12-02)*: [SPEC-07 §9](../specs/SPEC-07-multi-target-heatmap-profiles.md#9-pre-aggro-m13) with the
  dump facts (§9.1) and the feasibility table (§9.2): **C1** body pull and **C2** patrol *not feasible: would invent
  data* (no aggro radius, path or direction is readable; enemy distances and positions are never used); **C3** a mob
  about to join *not feasible* as a prediction of which or when, covered out of combat only by the count; **C4**
  hostile nameplates not in combat *buildable as a hypothesis, waits for P13*. Rules PA-01–PA-10, the count and its
  seven questions (§9.4), when it reads (§9.5), the line, texts and setting (§9.6), cost and constants (§9.7), switch,
  Compat, events and diagnostics (§9.8), files and tests per step (§9.9), what waits for the game (§9.10); probe question
  **P13** in [SPEC-08 §1](../specs/SPEC-08-quality-probe-release.md#p13--targhe-nemiche-fuori-dal-combattimento); the key
  `settings.mobs.preAggro` in SPEC-02 §3.17 (no new schema); decisions D45–D46; R18 updated; new questions
  [SPEC-09 Q57–Q59](../specs/SPEC-09-risks-open-questions.md) (the line, reading the enemy-nameplate CVar, movement).
  No code changed.

### M13.2 — Probe check P13: nameplate units out of combat
- Branch: `step/m13-2-probe-p13`
- Depends on: M13.1 (only if it plans P13)
- Spec: SPEC-08 §1 (P13), PRB-01–PRB-06; `docs/spike/README.md`
- Scope: P13 exactly as [SPEC-08 §1](../specs/SPEC-08-quality-probe-release.md#p13--targhe-nemiche-fuori-dal-combattimento)
  writes it, in the probe addon `tools/probe/AzTw_Probe/` (in `Checks_Units.lua` or a file of its own, e.g.
  `Checks_PreAggro.lua`, listed in the TOC): `NAME_PLATE_UNIT_ADDED`/`_REMOVED` and `UNIT_FLAGS` registered; for every
  nameplate seen while the player is out of combat, at the event and then once a second, the kind of answer of the nine
  calls (`UnitExists`, `UnitIsPlayer`, `UnitPlayerControlled`, `UnitCanAttack`, `UnitReaction`, `UnitIsDead`,
  `UnitIsTapDenied`, `UnitAffectingCombat`, `UnitClassification`), the reaction number only when not secret; what the
  count of SPEC-07 §9.4 would be (counted, excluded per reason, unknown); at `PLAYER_REGEN_DISABLED` which counted plates
  enter combat within 5 s and whether `UNIT_FLAGS` came first; `GetCVarBool("nameplateShowEnemies")` (read only) and
  `CVAR_UPDATE`; **on the side**, for Q59, the kind of answer of `GetUnitSpeed` and whether `currentSpeed` > 0, never the
  value; never `UnitPosition`, `UnitDistanceSquared` or `CheckInteractDistance`. Scrubbed as the other checks (mobs as
  `<mob n>` with the GUID type and creature id, never a name, a GUID, a position or a distance in the export). Its stub
  in the registry, the census of P1 (the new APIs), `tools/check_probe.py`, the probe guide `docs/spike/README.md` (the
  P13 row, the contexts with nameplates on and off) and the results template (P13 row).
- Done when:
  - [x] The probe offers P13 offline (mock client) with the context stamp and the export as P1–P12; P13 never calls
    the APIs of PA-03 nor any `SetCVar`; the probe stays never distributed and touches nothing of the addon.
- Tests: the probe's own checks (`tools/check_probe.py`) and its mock run.
- Real client: P13 itself, run by the owner with the probe.
- *Done (offline, 2026-12-02): `Checks_PreAggro.lua` (in the TOC, probe version 13.2.0) with P13 as SPEC-08 §1 writes
  it: the nameplate events counted per context from the login; with `/atwp watch on` and out of combat, each plate read
  when it appears, at `UNIT_FLAGS` and once a second (the nine answers by kind, the reaction number only when readable,
  the outcome of the SPEC-07 §9.4 count, the speed only as answered / above zero); the counted plates followed for 5 s
  at a pull; the enemy nameplates setting read only, every second and after `CVAR_UPDATE`; `/atwp run P13` sweeps the 40
  tokens and proposes the verdict (how, in SPEC-08 below the P13 table). P13 stub in the registry, P1's census at 64
  APIs, `tools/check_probe.py` now fails on a CVar writer anywhere in the probe and on a position or distance API in
  P13; the guide and the P13 row of the release checklist. Smoke-tested against the throwaway mock client (readable,
  secret in the dungeon, secret reaction in part, no CVar, secret speed, no event, watch off, secret payloads; no
  secret, name or GUID saved or exported, no forbidden API called). Not run in the game.*

### M13.3 — Hostile nameplates not in combat
- Branch: `step/m13-3-preaggro-model`
- Depends on: M13.2 and **M14.3** (owner's decision of 2026-12-02, [SPEC-09 Q64](../specs/SPEC-09-risks-open-questions.md):
  the count reads the nameplate units from the registry `Data/Plates.lua` of [M14.3](M14-nameplates.md) instead of
  registering the nameplate events itself; until M14.3 is on `main` the coordinator skips this step)
- Spec: SPEC-07 §9; SPEC-01 §8.3; ADR 0003, 0019
- Scope: the `preaggro` switch (off) in `Core/Features.lua` (with its comment line) and `test_features.lua`; in
  `Core/Compat.lua` (SPEC-07 §9.8) `Unit.Reaction`, `Unit.IsPlayer`, `Unit.PlayerControlled`, `Unit.IsTapDenied` and
  `EnemyPlatesShown` (read only, Q58) with their rows in the API table (dump entries, probe P13) and the capability
  `preAggro` (SPEC-01 §8.2 and §8.4 updated), secret answers as *not available*; behind the switch `Data/PreAggro.lua`
  (no frames, no `OnUpdate`): the shown plates from the registry of M14.3 as its consumer `preaggro`
  (`Plates.Want`, `PLATE_ADDED`/`_REMOVED`/`_CHANGED`, the sweep at activation; no nameplate event of its own, SPEC-07
  §9.8 as updated in M14.1), the seven questions of SPEC-07 §9.4 in their order, `count`/`unknown`/`plates`/`reason`, events that only
  mark, the timer at `RATE` (2 Hz) for marked plates and the full pass every `FULL` (1 s), active only out of combat and
  in a group or an instance (§9.5), `PRE_AGGRO_UPDATED(count, unknown, reason)` on the Bus only when it changes; stops at
  `COMBAT_STARTED`; the key `settings.mobs.preAggro` read (it is created in M13.4: until then the module treats a missing
  key as off); the *Pre-aggro* section of `/atw debug` (§9.8); the mock client's nameplate units out of combat; the cost
  measured against the monitor tick (§9.7).
- Done when:
  - [x] Every answer of the mock (hostile, neutral, friendly, player, pet, dead, tapped, in combat, secret, `nil`,
    error, missing API, nameplates off) gives the count or the reason of SPEC-07 §9.4; nothing is read in combat or solo
    outside an instance; the count is never a guess; `Data/PreAggro.lua` names none of the APIs of PA-03 and no
    `SetCVar`; with the switch off nothing is registered; the limit of §9.7 holds.
- Tests: `test_pre_aggro.lua`; additions to `test_compat.lua`, `test_api_boundary.lua`, `test_features.lua`,
  `test_diagnostics.lua`, `test_mock_game.lua`.
- Real client: P13; the cost with many nameplates in a city or a raid (P10).
- *Done (offline, 2026-12-03)*: `Data/PreAggro.lua` behind the switch `preaggro` (off), consumer `preaggro` of the
  plate registry of M14.3 (works without the Plateswarden module, no nameplate event of its own): the seven questions in
  their order through the new `Compat.CountUnit` (the registry's tokens, strict answers: a `nil` is no answer, never
  false, as P13 counts it), `count`/`unknown`/`plates`/`reason`, the marks at `PLATE_*`, the tick at 2 Hz and the full
  pass every second, active only out of combat in a group or an instance, `PRE_AGGRO_UPDATED` only on change, the
  capability `preAggro`, the *Pre-aggro* section of `/atw debug`. The existing Compat questions and
  `EnemyPlatesShown` of M14 are reused (no new API row). Measured: a full pass of 40 plates 106 900 instructions and
  0 bytes (limit 220 000 and 48, `FULL` stays 1 s); with Plateswarden on too, one second of 40 plates 429 300.

### M13.4 — The pre-aggro hint, its setting and manual
- Branch: `step/m13-4-preaggro-hint`
- Depends on: M13.3
- Spec: SPEC-07 §9; ui-style; SPEC-04 §2.4 (WR-02)
- Scope: behind the switch: the line of SPEC-07 §9.6 in the compact window out of combat, in the place of the pull bar
  (one line with the count, *may join a pull* and the word *hypothesis*; *at least* with unreadable plates; *not a
  guarantee* at zero; *Enemy nameplates are off*; *Unknown* with the reason), its tooltip (what it counts, what can never
  be known before a pull, zero is not safe, the game's nameplate key); the key `settings.mobs.preAggro` (off, in
  `Config.MOBS_DEFAULTS`, `Config.PROFILE_KEYS` and false in the three presets, no new schema, SPEC-02 §3.17) and its
  checkbox in the *Dungeon Focus* card; the locale keys `PREAGGRO_*` in `enUS` and `itIT`; the wiki *Dungeon Focus* and
  *Limits and Compatibility* pages (both languages) with the line and what can never be known before a pull; previews
  (ADR 0013). The text says "nearby" nowhere (it would suggest a distance): the line counts plates.
- Done when:
  - [x] The line shows only the count and its category, *may*, never a distance, a name or a mark on a plate; it
    disappears at `COMBAT_STARTED` and is absent solo in the open world and with *In combat only* while the window is
    closed; the words pass the wording test; with the switch or the setting off nothing is shown.
- Tests: additions to `test_window.lua` (or `test_focus_list.lua`), `test_settings.lua`, `test_config.lua` (the new
  key from the saved data of the schema in force, idempotent), `test_profiles.lua`, `test_coach_wording.lua`,
  `test_ui_texts.lua`.
- Real client: the hint before real pulls: does the count match the mobs that then join?
- *Done (offline, 2026-12-03)*: `UI/PreAggroLine.lua` places the 20 pt line of SPEC-07 §9.6 under the header of the
  Monitor tab out of combat (every state, the tooltip, a short form in a narrow window, Q78), built only with the
  switch `preaggro` (still off); `settings.mobs.preAggro` (off, in the profiles and the three presets, no new schema)
  and its checkbox in the *Dungeon Focus* card; the `PREAGGRO_*` keys in both languages; the wiki pages and the
  previews `focus-preaggro`. Tests in `test_pre_aggro_line.lua` and `test_config.lua`. Not seen in the game.

### M13.5 — In-game checklist M13
- Branch: `step/m13-5-checklist`
- Depends on: M13.4
- Spec: SPEC-08 §4
- Scope: `docs/checklists/M13.md` (switch on in the installed copy while it is off, backup; with P13 of the probe;
  every *Real client* line of M13.2–M13.4, including SPEC-07 §9.10: before real dungeon pulls, does the count match
  the mobs that then join, how many counted never join (another room, behind a wall), does the line vanish at the pull,
  with nameplates on and off; the cost in a city or a raid (P10); a table linking each line to its section); the
  checklists index.
- Done when:
  - [x] `M13.md` covers every *Real client* line of M13.2–M13.4.
- Real client: the checklist is for the owner to run.
- *Done (2026-12-03)*: [`docs/checklists/M13.md`](../checklists/M13.md) with its row in the checklists index; its table
  links every *Real client* line, SPEC-07 §9.10, the Plateswarden module (ADR 0026) and Q78 to a section. Not run.

### M13.R — Release preparation `v0.13.0`
- Branch: `chore/release-v0.13.0`
- Depends on: M13.5, **the tag `v0.12.0`** and **the answer of P13** (until both exist the coordinator skips this step)
- Spec: SPEC-08 §6; ADR 0014 (update of 2026-11-29); `docs/RELEASING.md`
- Scope: if P13 says the hint can be read: the `preaggro` switch on, `SHIPPED_ON`; the M13 entries of the changelog
  promoted to `0.13.0`; READMEs, wiki and CurseForge draft status; the dry run (with `--long`), then the tag `v0.13.0`
  (standing approval) and its GitHub Release; CurseForge only if set up (Q6). If P13 says it cannot: the code is
  removed or stays off, *not feasible* is documented as in M13.1, and no tag is made.
- Done when:
  - [x] Either the switch is on and the tag `v0.13.0` and its GitHub Release exist after green checks and dry run, or
    the milestone is closed as not feasible with the reasons written.
- *Done (2026-12-03):* released inside **`v0.14.0`** (one release for M13 and M14, no `v0.13.0`; SPEC-09 Q79, ADR 0014
  update) with the `preaggro` switch **off**: no `SHIPPED_ON` change. Turning it on waits for the answer of P13 and the
  [M13 checklist](../checklists/M13.md), in a later version.
