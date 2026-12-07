# M17 — Tactical advice

**Goal:** beyond threat, the Coach suggests what the character can do when a mob is on it or is casting: a **control**
ability it knows (stun, root, slow, crowd control), an **interrupt** or a **silence** when a mob it can see is casting,
a **debuff** that lowers an enemy's damage or removes its buffs, and where to stand only as far as the game lets an addon know. The owner's request of 2026-12-02
([SPEC-09 Q60–Q62](../specs/SPEC-09-risks-open-questions.md)).

**Exit criterion:** every advice names only an ability the character knows, says *you can* and never *this will*, and
shows what is not known (whether the cast can be interrupted, whether the mob is immune) as not known; what cannot be
read (patrol paths, the distance to an enemy) is documented as *not feasible* and never shown.

*State (2026-12-07): M17.1 done (the specification, SPEC-04 §10; probe question P16 in SPEC-08 §1); M17.2 done (P16
in the probe, not run in the game); M17.3 done (tools and cast watch); M17.4 done (the Coach's rules X1–X4). All behind the
`tactics` switch; M17.R done (`v0.17.0`, `tactics` on, before the answer of P16).*

> **Scope.** With this milestone the addon moves from a threat coach to a **tactical coach**: SPEC-00 says so from
> M17.1. By the owner's answers of 2026-12-02: the Coach says *Interrupt* on the plate of a mob that is casting when
> the character knows an interrupt or a silence ([Q61](../specs/SPEC-09-risks-open-questions.md), SPEC-00 D57), with
> a setting of its own; *debuff* means lowering the damage an enemy does or removing its buffs
> ([Q62](../specs/SPEC-09-risks-open-questions.md), SPEC-00 D56): two more kinds of the ability table, *weaken* and
> *strip*.
>
> **What the dump says.** A unit's cast is readable on a nameplate unit, but *not interruptible* may be secret. There
> are no enemy positions, no paths and no aggro radius: *watch the patrol* is at most the *new hostile mob in sight*
> of a nameplate that appears (M13), as a hypothesis. The distance to a **group member** may be readable
> (`UnitInRange`, `UnitDistanceSquared`): probe question P16 decides whether *move to the tank* can be more than a
> general sentence. An enemy's buffs and debuffs are auras, which may be secret (`C_Secrets.ShouldAurasBeSecret`):
> P16 also asks whether they can be read, and without them the Coach never says that a buff is there.

| Step | Model | Effort |
|---|---|---|
| M17.1 Specification and feasibility of tactical advice | Opus | high |
| M17.2 Probe check P16: casts and ranges | Opus | high |
| M17.3 Control and interrupt tools, and the cast watch | Opus | medium |
| M17.4 The Coach's tactical rules | Sonnet | high |
| M17.5 Settings, the manual and the per-class check list | Sonnet | medium |
| M17.6 In-game checklist M17 | Sonnet | low |
| M17.R Release preparation `v0.17.0` | Sonnet | medium |

**Switch.** `tactics` (new in M17.3), only with `classadvice`; **off** until M17.R, **on** from `v0.17.0`. Off, the Coach is that of
`v0.16.0`.

### M17.1 — Specification and feasibility of tactical advice
- Branch: `step/m17-1-spec`
- Spec: SPEC-04 §9; SPEC-07 §9; SPEC-10; SPEC-00 §1, §3; SPEC-08 §1; ADR 0003; SPEC-09 Q60–Q62
- Scope: SPEC-04 §10 *Tactical advice (M17)*: a **feasibility table** for each of the owner's ideas (lower or stop the
  damage, move to the tank, move away, watch the patrol, crowd control, slow, root, stun, interrupt, silence, debuff)
  with the call or event it needs, its dump entry, its secrecy, the probe question, the category and the verdict
  (*buildable*, *buildable as a hypothesis*, *waits for P16*, *not feasible: would invent data*); the new kinds of the
  ability table (control, interrupt, silence, *weaken*, *strip*) and the rules TA-01… (when a mob is on a non-tank: a known control tool,
  worded as a possibility because immunity is not readable; when a followed mob casts: a known interrupt, with
  *interruptible not known* when the game hides it; never an advice on a mob the player cannot see; one advice at a
  time, below every threat advice of the same urgency); probe question **P16** (cast answers and their secrecy on
  nameplate units; `UnitInRange` and `UnitDistanceSquared` on group members in a dungeon and a raid; whether the
  auras of an enemy can be read); the update of
  SPEC-00 §1 and §3 (the tactical coach); settings; tests per step.
- Done when:
  - [x] Every idea has a verdict with its reason and its source; nothing planned shows a position, a distance to an
    enemy or a path; P16 is written; `check_docs.py` passes.
- Real client: none (specification).
- *Done (2026-12-06)*: SPEC-04 §10 (feasibility TF1–TF14 against the dump: lower or stop the damage already built;
  interrupt, silence, stun, incapacitate, root, slow and weaken buildable with known abilities; *move to the tank* a
  general sentence, the tank's range waits for P16; strip waits for P16 (enemy auras); move away and the patrol in
  combat not feasible; immunity, effect, enemy positions and distances never); kinds `control` (forms `stun`, `incap`,
  `root`, `slow`), `interrupt`, `silence`, `weaken`, `strip`; rows R14–R48 from Wowhead Classic; rules X1–X4 and
  TA-01–TA-15, WR-16–WR-18; the four constants P16 decides; settings `settings.tactics.*` without a new schema (SPEC-02
  §3.20); tests per step. P16 in SPEC-08 §1; SPEC-00 §1, §3, §5 and D58–D60; SPEC-01 (module, Bus event, switch, API
  rows, capability); SPEC-10 §4.1 and §15.7; Q61, Q62, R21 updated; new Q91–Q98.

### M17.2 — Probe check P16: casts and ranges
- Branch: `step/m17-2-probe-p16`
- Depends on: M17.1
- Spec: SPEC-08 §1 (P16), PRB-01–PRB-06
- Scope: P16 in the probe addon, its stub, `tools/check_probe.py`, the guide and the results template.
- Done when:
  - [x] The probe offers P16 offline with the context stamp and the export as the other checks.
- Tests: the probe's own checks and its mock run.
- Real client: P16 itself, run by the owner in a dungeon.
- *Done (offline, 2026-12-07): `Checks_Tactics.lua` (in the TOC, probe version 17.2.0) with P16 as SPEC-08 §1 writes
  it, its own copy of the rows R14–R48 (codes, kinds and 107 identifiers). Read only, in five parts: the eight cast
  events from the login, with `UnitCastingInfo`/`UnitChannelInfo` (the kind of the answer and of `notInterruptible`)
  at each start and (not) interruptible event of a plate that is not friendly; with `/atwp watch on`, every 2 s in a
  group, `UnitInRange` of each member (the tank apart) and of `UnitDistanceSquared` only the kind (the value goes to
  `kindOnly()` and is dropped); in a fight, at most 8 a second, the helpful auras of the enemy plates (slots, field
  names and kinds, the values of the type fields) and the own weaken debuffs; `UnitCreatureType` once per plate,
  `IsIndoors`/`IsOutdoors` with each stamp; at `/atwp run P16` the rows (exists, name, known, usable). Notes `tank far`
  (with the tank's `UnitInRange` at that moment) and `lock same|differs`. Proposes the verdict of SPEC-08 P16 and, in
  the export, the four constants of SPEC-04 §10.9. P16 stub in the registry, P1's census at 108 APIs,
  `tools/check_probe.py` fails on a call that casts, targets, writes, creates a frame or asks a position, an
  interaction distance or a speed, and on the variable `distance` anywhere but its declaration, `kindOnly(distance)`
  and `distance = nil` inside the distance section. Guide, P16 rows of the release checklist. Smoke-tested against
  the throwaway mock client (casts with `notInterruptible` readable, secret everywhere or only in a dungeon; ranges
  readable and secret, the tank far; auras readable and secret, a warrior's own debuff; creature types and
  indoors/outdoors secret; missing APIs; 20 plates under the 8-a-second budget; no cast in a dungeon; a mage and a
  secret class; no distance, aura name, mob or player name saved). Not run in the game.*

### M17.3 — Control and interrupt tools, and the cast watch
- Branch: `step/m17-3-tactic-tools`
- Depends on: M17.1, M16.3, M14.6
- Spec: SPEC-04 §10; SPEC-01 §8
- Scope: the `tactics` switch (off); the new kinds in `Data/Abilities.lua` and `Data/AbilityBook.lua`;
  `Data/CastWatch.lua` (no frames): from `PLATE_CAST_STARTED` and `PLATE_CAST_ENDED` the mobs that are casting now and
  whether the cast can be interrupted (*yes*, *no*, *not known*); the range to a group member only if SPEC-04 §10 says
  it is read; the enemy auras and creature types behind the constants of SPEC-04 §10.9 (off until P16); the debug section; the mock client's casts.
- Done when:
  - [x] A secret or missing answer is *not known*, never *yes*; with the switch off nothing is registered.
- Tests: `test_cast_watch.lua`; additions to `test_abilities.lua`, `test_ability_book.lua`, `test_compat.lua`,
  `test_features.lua`.
- Real client: P16; the watch on real casts.
- *Done (offline, 2026-12-07): the switch `tactics` (off; `Features.Tactics()` only with `classadvice`); rows R14–R48
  in `Abilities.TACTIC_ROWS` with `form`, `creatures`, `outdoors`, `removes`, `Abilities.CREATURE` empty; the book takes
  them only with the switch and `settings.tactics.enabled`, `AbilityBook.For(kind, form)` and `AbilityBook.Fits` (TA-09,
  TA-10). `Data/CastWatch.lua`, a consumer of the plate registry with its own cast events
  (`Plates.WantCasts(on, "tactics")`; Plateswarden draws a bar only while it wants casts itself): per enemy plate the
  cast, its serial and *interruptible* yes/no/unknown (2 readings per cast at most, 0 bytes after the warm-up),
  `TACTIC_CHANGED(unit)`, the capability `tactics`; auras (field `dispelName` assumed until P16), creature type and
  the tank's range behind `CastWatch.AURAS`, `Abilities.CREATURE` and `CastWatch.TANK_RANGE` (all off), IsOutdoors at
  the start and at zone changes; the *Tactics* section of /atw debug. Compat: `Plates.Interruptible`, `Unit.InRange`,
  `Unit.CreatureType`, `Player.Outdoors`, `Aura.*` (97 APIs). Mock `Tests/mock/59_tactics.lua`. Not run in the game.*

### M17.4 — The Coach's tactical rules
- Branch: `step/m17-4-coach-tactics`
- Depends on: M17.3, M16.4
- Spec: SPEC-04 §10; ADR 0003
- Scope: the rules of SPEC-04 §10 in `Data/CoachRules.lua`, their short forms for the plate and their sentences for
  the strip in `enUS` and `itIT`, with the icon and the game's cooldown as in M16.4; the wording test. On the plates
  the rules X1–X4 join the **per-plate judgment of M15.7** (SPEC-00 D61): each mob's plate weighs its own tactical rule
  against its own threat rule with the priorities of SPEC-04 §10.5; the strip keeps one tip.
- Done when:
  - [x] No rule fires on data that is not known; a threat advice of the same urgency always wins; no sentence
    promises an effect.
- Tests: additions to `test_coach.lua`, `test_coach_wording.lua`, `test_coach_strip.lua`, `test_plate_advice.lua`.
- Real client: each rule in a dungeon, per role.
- *Done (offline, 2026-12-07): rules X1–X4 in `Data/CoachRules.lua` in their place of the order of priority (X2 never
  for a tank), reading the facts of one visible, followed mob (`c.tac`, filled by `PlateThreat.TacticOf`) and asking for a
  known tool (`Coach.HasTool` = `Coach.PlateTool`, once a second); on the plates each mob's own tactical rule is weighed
  against its own threat rule (`JudgePlate`, `tacOnly` for a plate without Warning or Danger), also at `TACTIC_CHANGED`;
  the strip keeps one tip, about the first mob (target, monitored, highest state, token order) on which a rule holds;
  `tip.interruptible`, `tip.serial`, `Coach.TacticNotes` (tooltip: interruptible or not known, "whether it can be
  affected is not known", D1's *towards the tank* and, only with `TANK_RANGE`, *out of range*); D1 also tries a
  `control` tool after the tools of threat; keys, short forms, tool sentences, kind and form names in `enUS` and `itIT`;
  WR-16–WR-18 in `test_coach_wording.lua`. The rules work only where the plates read the threat
  ([SPEC-09 Q105](../specs/SPEC-09-risks-open-questions.md), proposed answer applied). All off with the `tactics`
  switch. Not run in the game.*

### M17.5 — Settings, the manual and the per-class check list
- Branch: `step/m17-5-tactics-card`
- Depends on: M17.4
- Spec: SPEC-04 §10; SPEC-03 §5
- Scope: the tactical switches in the *Advice* card (per kind, with the role profiles), the keys with their
  migration; the wiki pages *Threat Coach* and *Limits and Compatibility* in both languages, with what is not feasible
  and why; the new rows of `docs/checklists/abilities.md`.
- Done when:
  - [x] Every setting acts at once and survives `/reload`; the per-class list covers the new kinds.
- Tests: additions to `test_settings.lua`, `test_config.lua`, `test_profiles.lua`, `test_ui_texts.lua`.
- Real client: the card in both languages; the per-class list.

- *Done (offline, 2026-12-07): `Config.TACTICS_DEFAULTS` and the six keys `settings.tactics.*` (also in
  `PROFILE_KEYS`, group `tactics`, in the three presets and every saved profile), no new schema; the *Tactical advice*
  group of the *Advice* card (only with the `tactics` switch; its switch and five rules, inactive with the Coach, the
  advice or the group off; the *needs enemy buffs* line until `CastWatch.AURAS`), locale keys `SET_TACTICS_*` in `enUS`
  and `itIT`. Manual: *Tactical advice* in *Alerts and Coach*, *Limits and Compatibility* and *Settings*
  (both languages); `docs/checklists/abilities.md` lists R14–R48 and its test now covers them. No new Q. Not run in the
  game.*

### M17.6 — In-game checklist M17
- Branch: `step/m17-6-checklist`
- Depends on: M17.5
- Spec: SPEC-08 §4
- Scope: `docs/checklists/M17.md` (P16; every *Real client* line of M17.3–M17.5); the checklists index.
- Done when:
  - [x] `M17.md` covers every *Real client* line of M17.3–M17.5.
- Real client: the checklist is for the owner to run.
- *Done (2026-12-07): [M17.md](../checklists/M17.md) (switch off, probe P16, the cast watch, rules X1–X4 per role, icon
  and cooldown, the card in both languages, the per-class list, the choices Q91–Q98 and Q105) and the checklists index.
  Not run in the game.*

### M17.R — Release preparation `v0.17.0`
- Branch: `chore/release-v0.17.0`
- Depends on: M17.6, the tag `v0.16.0` and **the answer of P16**
- Spec: SPEC-08 §6; ADR 0014; `docs/RELEASING.md`
- Scope: the `tactics` switch on, `SHIPPED_ON`; changelog promoted to `0.17.0`; READMEs, wiki and CurseForge draft
  status; the dry run (with `--long`), then the tag `v0.17.0` and its GitHub Release, on the owner's word.
- Done when:
  - [x] The switch is on, the checks and the dry run are green, and the tag `v0.17.0` and its GitHub Release exist.
- *Done (2026-12-07)*: on the owner's word ("fai la release v0.17.0"), `tactics` on before the answer of P16 (SPEC-09
  Q106), changelog promoted, manual updated; the tag follows the merge of this change. Not verified in the game.
