# M22 — Vigilwarden: direction and group (feasibility first)

**Goal:** check whether two more hints can be shown without inventing data, and build only what can: an **indicator of
the side** from which hostile mobs *may* come, from where their nameplates sit on the screen (a **hypothesis**), and
the **distance band** of group members on their frames. The owner's idea of 2026-12-10 in a comment on
[#207](https://github.com/Finland6738/azeroth-threatwarden/issues/207), and issue
[#217](https://github.com/Finland6738/azeroth-threatwarden/issues/217) (kept by the owner, low priority)
([ADR 0031](../adr/0031-distance-bands-to-enemies-and-the-vigilwarden-module.md); SPEC-00 D66–D67;
[SPEC-11](../specs/SPEC-11-vigilwarden.md) §11–§12).

**Exit criterion:** either a documented **not feasible** for a part (it closes with no code), or a hint that uses only
what the game answers: the direction labelled *hypothesis*, relative to the camera, where no arc never means *safe*;
the group distance as a band, never a number from `UnitPosition`.

*State (2026-12-10): planned. Nothing built.*

> **Feasibility first.** The addon cannot read enemy positions. The only candidate source for a direction is the
> screen position of a mob's **nameplate** (`C_NamePlate.GetNamePlateForUnit`, `GetCenter`), which follows the camera
> and not the character, and exists only for mobs with a nameplate; `C_NamePlateManager.IsNamePlateUnitBehindCamera`
> may say *behind the camera*. Whether these can be read on enemy plates in WoW Forever is the probe question **P20**,
> which also asks whether range questions answer on group members in an instance (for #217). The owner's visual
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
  - [ ] Each part has a verdict with its reason and source; nothing planned reads a position or shows an exact
    distance; `check_docs.py` passes.
- Real client: none (specification).

### M22.2 — Probe check P20: nameplates on screen and ranges on friends
- Branch: `step/m22-2-probe-p20`
- Session: Opus, high
- Depends on: M22.1, M21.2
- Spec: SPEC-08 §1 (P20), PRB-01–PRB-06
- Scope: P20 in the probe addon (the parts *screen* and *group*, the notes, the proposed verdict per part), its stub,
  `tools/check_probe.py` (no frame written, no coordinate saved), the guide and the P20 rows of the release checklist.
- Done when:
  - [ ] The probe offers P20 offline with the context stamp and the export, keeps only sectors and kinds, and stays
    never distributed.
- Tests: the probe's own checks and its mock run (readable, forbidden and erroring plate frames; behind the camera
  readable and missing; friends' answers in and out of combat).
- Real client: P20 itself, run by the owner after `v1.0.0`.

### M22.3 — The direction indicator
- Branch: `step/m22-3-direction`
- Session: Sonnet, high
- Depends on: M22.1, M21.4 (and P20's verdict for the release)
- Spec: SPEC-11 §11; SPEC-09 Q133
- Scope: the switch `direction` (off); `Compat` for the plate frame's position and `IsNamePlateUnitBehindCamera`; in
  the core the sectors of the mobs in *Careful* or *May pull* (pure, from the proximity data, at the proximity step,
  out of combat only); in Vigilwarden the arcs around the screen centre (two shapes, a *behind* arc only with a
  readable answer), the tooltip and card text (*hypothesis*, *only mobs with a nameplate*, *no arc does not mean
  safe*); the arc texture made by `tools/make_media.py` with its origin; settings (off) and locale keys; the wiki;
  previews.
- Done when:
  - [ ] Sectors follow the fake plate positions; no arc is drawn in combat or for a mob without a band; the arc
    *behind* never appears without a readable answer; nothing calls the direction *safe*.
- Tests: `test_direction.lua`; additions to `test_assets.lua`, `test_settings.lua`, `test_ui_texts.lua`.
- Real client: P20; the arcs while turning the camera near a camp.

### M22.4 — The distance of group members (low priority)
- Branch: `step/m22-4-group-distance`
- Session: Sonnet, high
- Depends on: M22.1, M21.3 (and P20's verdict for the release)
- Spec: SPEC-11 §12; ADR 0021; SPEC-04 TF2, §10.9; SPEC-09 Q134
- Scope: the switch `groupdistance` (off); the friendly questions of `Data/RangeBands.lua` (helpful spells, items,
  interaction, `UnitInRange`), also in combat for group members; in Vigilwarden a small label overlaid on the game's
  party and raid frames (never touched), for healers and tanks by default, off by default; settings and locale keys;
  the wiki. If M22.1 or P20 says *not feasible* in instances, the step stops at the open world or closes.
- Done when:
  - [ ] Each member's label is a band or *Unknown*, never a number from `UnitPosition`; the game's frames are only
    overlaid.
- Tests: `test_group_distance.lua`; additions to `test_range_bands.lua`, `test_heatmap.lua` (the overlay pattern).
- Real client: P20; the labels in a dungeon and a raid, as a healer.

### M22.5 — In-game checklist M22
- Branch: `step/m22-5-checklist`
- Session: Sonnet, low
- Depends on: M22.4
- Spec: SPEC-08 §4
- Scope: `docs/checklists/M22.md` (P20; every *Real client* line of M22.3–M22.4; questions Q133, Q134) and the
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
