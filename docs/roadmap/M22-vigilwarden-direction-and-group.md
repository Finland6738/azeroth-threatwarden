# M22 — Vigilwarden: direction and group (feasibility first)

**Goal:** check whether two more hints can be shown without inventing data, and build only what can: an **indicator of
the side** from which hostile mobs *may* come (a **hypothesis**; after M22.1 only *behind the camera*), and the
**distance band** of group members on their frames. The owner's idea of 2026-12-10 in a comment on
[#207](https://github.com/Finland6738/azeroth-threatwarden/issues/207), and issue
[#217](https://github.com/Finland6738/azeroth-threatwarden/issues/217) (kept by the owner, low priority)
([ADR 0031](../adr/0031-distance-bands-to-enemies-and-the-vigilwarden-module.md); SPEC-00 D66–D67;
[SPEC-11](../specs/SPEC-11-vigilwarden.md) §11–§12).

**Exit criterion:** either a documented **not feasible** for a part (it closes with no code), or a hint that uses only
what the game answers: the direction labelled *hypothesis*, relative to the camera, where no arc never means *safe*;
the group distance as a band, never a number from `UnitPosition`.

*State (2026-12-13): feasibility done (M22.1). Nothing built.*

| Part | Verdict of M22.1 |
|---|---|
| Direction: left, right, ahead | **not feasible**: the game does not let addons measure where a nameplate sits on the screen |
| Direction: behind the camera | buildable as a **hypothesis** (M22.3), switched on only with P20 |
| Group distance, out of combat | buildable as a band (M22.4), waits for P20 |
| Group distance, in combat | helpful spells only: a wide band for healers, nothing for characters without one; waits for P20 |

> **Feasibility first.** The addon cannot read enemy positions. The only candidate source for a side was the screen
> position of a mob's **nameplate**, and the game has refused that measure to addons since 2019 (SPEC-11 §11.1). What is
> left is one answer of the game, `C_NamePlateManager.IsNamePlateUnitBehindCamera`. Whether it answers on enemy plates in
> WoW Forever is the probe question **P20**, which also asks whether range questions answer on group members in an
> instance (for #217). The owner's visual
> proposals (gold arcs, red and green) are kept locally, not in the repository; the review notes are in
> [SPEC-09 Q133](../specs/SPEC-09-risks-open-questions.md).
>
> **After `v1.0.0`.** Built behind switches, **off** on `main`; P20 written offline in M22.2 and run after `v1.0.0`;
> M22.R only with the answer of P20 and the owner's word. Proposed version **`v1.3.0`**, after `v1.2.0` (Q126).

| Step | Model | Effort |
|---|---|---|
| M22.1 Feasibility of the direction indicator and the group distance | Opus | high |
| M22.2 Probe check P20: nameplates on screen and ranges on friends | Opus | high |
| M22.3 The direction indicator | Sonnet | high |
| M22.4 The distance of group members (low priority) | Sonnet | high |
| M22.5 In-game checklist M22 | Sonnet | low |
| M22.R Release preparation `v1.3.0` (waits for `v1.2.0` and P20) | Sonnet | medium |

**Switches** ([SPEC-11 §13.1](../specs/SPEC-11-vigilwarden.md#131-interruttori)): `direction` (M22.3) and
`groupdistance` (M22.4), **off** until M22.R. If M22.1 or P20 ends a part with *not feasible*, its steps get a *Not
done: not feasible* note and its switch is never created.

### M22.1 — Feasibility of the direction indicator and the group distance
- Branch: `step/m22-1-feasibility`
- Session: Opus, high
- Depends on: M21.1
- Spec: SPEC-11 §11, §12; SPEC-08 P20; SPEC-10 §5 (the game's plate frame); ADR 0003, 0013, 0021, 0023, 0031;
  SPEC-09 Q133, Q134; the API dump (consulted, never copied)
- Scope: a feasibility table for each part (the call it needs, its dump entry, whether reading a plate frame's
  position touches anything protected or forbidden, the probe question, the category, the verdict: *buildable as a
  hypothesis*, *waits for P20*, *not feasible*); for the direction: the sectors relative to the screen centre, the
  *behind* arc only with `IsNamePlateUnitBehindCamera`, the two levels by shape, the art (one greyscale arc of our
  own, rotated and tinted from `UI/Theme.lua`, its origin written as ADR 0013 asks), the words that say *no arc does
  not mean safe*; for #217: bands only (Q134), an overlay on the game's party and raid frames (ADR 0021), who sees it by
  default; close the sections marked **[da completare in M22.1]**; mockups.
- Done when:
  - [x] Each part has a verdict with its reason and source; nothing planned reads a position or shows an exact
    distance; `check_docs.py` passes.
- Real client: none (specification).
- *Done (2026-12-13):* SPEC-11 §11–§12 with a feasibility table each, P20 rewritten (SPEC-08), settings (SPEC-02 §3.23),
  previews `vigil-behind` and `vigil-group`. Left, right and ahead are **not feasible**; *behind the camera* and the group
  bands are buildable and wait for P20. New questions for the owner: Q149 (one side only) and Q150 (the group in combat).

### M22.2 — Probe check P20: nameplates on screen and ranges on friends
- Branch: `step/m22-2-probe-p20`
- Session: Opus, high
- Depends on: M22.1, M21.2
- Spec: SPEC-08 §1 (P20), PRB-01–PRB-06
- Scope: P20 in the probe addon (the parts *behind*, *group* and *frames*, questions a–h of SPEC-08 P20, the combat trial
  on friends copied from P19, the notes, the proposed verdict per part), its stub, `tools/check_probe.py` (no frame
  written, **no plate measured**), the guide and the P20 rows of the release checklist.
- Done when:
  - [ ] The probe offers P20 offline with the context stamp and the export, keeps only kinds, counts and yes or no, and
    stays never distributed.
- Tests: the probe's own checks and its mock run (plate frames restricted, not restricted, forbidden and erroring;
  behind the camera readable, secret and missing, with the off-screen option on and off; friends' answers in and out of
  combat; the group frames, compact and classic).
- Real client: P20 itself, run by the owner after `v1.0.0`.

### M22.3 — The direction indicator
- Branch: `step/m22-3-direction`
- Session: Sonnet, high
- Depends on: M22.1, M21.4 (and P20's verdict for the release)
- Spec: SPEC-11 §11, §13; SPEC-02 §3.23; SPEC-09 Q133, Q149
- ***Not done: not feasible*** (M22.1, 2026-12-13): the arcs *left*, *right* and *ahead*. The game refuses addons the
  screen position of a nameplate, and no other source says the side (SPEC-11 §11.1). They close here with no code; only
  a P20 answer that plates are **not** restricted would reopen them, with a new specification step.
- Scope (what is left): the switch `direction` (off); `Compat.Plates.BehindCamera` and `Compat.Plates.Offscreen`; in the
  core `Data/Direction.lua` (pure: the worst state among the proximity rows behind the camera, at 5 Hz, out of combat
  only); in Vigilwarden `UI/BehindHint.lua`, one arc below the screen centre (two shapes), its words (*behind the
  camera*, *hypothesis*), two lines of the row's tooltip and the card's note (*no arc is not a guarantee*); the sheet
  `direction.tga` made by `tools/make_media.py` with its origin; two settings (off) and locale keys; the wiki; the
  previews from the real files.
- Done when:
  - [ ] The arc shows the worst state among the mobs the fake client says are behind; none is drawn in combat, for a mob
    without a band or without a readable answer; nothing measures a plate; nothing says *behind you* or *safe*.
- Tests: `test_direction.lua` and the additions of SPEC-11 §13.4.
- Real client: P20; the arc while turning the camera near a camp, with the game's off-screen nameplates on and off.

### M22.4 — The distance of group members (low priority)
- Branch: `step/m22-4-group-distance`
- Session: Sonnet, high
- Depends on: M22.1, M21.3 (and P20's verdict for the release)
- Spec: SPEC-11 §12, §13; SPEC-02 §3.23; ADR 0021; SPEC-09 Q134, Q150
- Scope: the switch `groupdistance` (off); the friendly questions of `Data/RangeBands.lua` (helpful spells, items,
  interaction; in combat the spells only, never `UnitInRange`, whose answer is secret); `Data/GroupRange.lua` (pure, 2 Hz);
  `Compat.RaidFrames.Collect` with the classic party frames on request; in Vigilwarden `UI/GroupRange.lua`, a small label
  overlaid on the game's party and raid frames (never touched), for healers and tanks, off by default; two settings and
  locale keys; the wiki. If P20 says *not feasible* in instances, M22.R stops it at the open world or closes it.
- Done when:
  - [ ] Each member's label is a band or *?*, never a number from `UnitPosition`; in combat no item or interaction
    question reaches the game; the game's frames are only overlaid; the heatmap does not change.
- Tests: `test_group_distance.lua` and the additions of SPEC-11 §13.4 (`test_range_bands.lua`, `test_heatmap.lua`).
- Real client: P20; the labels in a dungeon and a raid, as a healer.

### M22.5 — In-game checklist M22
- Branch: `step/m22-5-checklist`
- Session: Sonnet, low
- Depends on: M22.4
- Spec: SPEC-08 §4
- Scope: `docs/checklists/M22.md` (P20; every *Real client* line of M22.3–M22.4; questions Q133, Q134, Q149, Q150) and the
  checklists index.
- Done when:
  - [ ] `M22.md` covers every *Real client* line of M22.2–M22.4.
- Real client: the checklist is for the owner to run, after `v1.0.0`.

### M22.R — Release preparation `v1.3.0`
- Branch: `chore/release-v1.3.0`
- Session: Sonnet, medium
- Depends on: M22.5, the tag `v1.2.0`, **the answer of P20** and the owner's word
- Spec: SPEC-08 §6, P20; ADR 0014; `docs/RELEASING.md`
- Scope: each part's switch on only with its P20 verdict *supported* (or *partially* for that part) and the owner's
  word; changelog promoted to `1.3.0`; READMEs, wiki and the CurseForge draft; the dry run (with `--long`), then the tag
  `v1.3.0` and its GitHub Release. With both parts *not feasible*, no release: the milestone closes and the issues are
  closed as *not planned*.
- Done when:
  - [ ] The switches match the answers of P20, and either the tag `v1.3.0` and its GitHub Release exist or the
    milestone is closed as not feasible.
