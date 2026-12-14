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
the group distance as a band, never a number: in the open world the positions of **group members** (`UnitPosition`) may
choose the band (owner's decision of 2026-12-13, [SPEC-09 Q134](../specs/SPEC-09-risks-open-questions.md)); the position of an enemy is never asked.

*State (2026-12-14): feasibility (M22.1), the probe check P20 (M22.2), the hint behind the camera (M22.3) and the group
distance (M22.4) done; the checklist written (M22.5), not run. Released as `v0.22.0` (M22.R, 2026-12-14), with both
parts on.*

| Part | Verdict of M22.1 |
|---|---|
| Direction: left, right, ahead | **not feasible**: the game does not let addons measure where a nameplate sits on the screen |
| Direction: behind the camera | buildable as a **hypothesis** (M22.3); P20 confirms it on `v0.23.0` |
| Group distance, out of combat | buildable as a band (M22.4); P20 confirms it on `v0.23.0` |
| Group distance, in combat | inside an instance helpful spells only: a wide band for healers, nothing for characters without one; in the open world also the members' positions (owner, 2026-12-13); P20 confirms it |

> **Feasibility first.** The addon cannot read enemy positions. The only candidate source for a side was the screen
> position of a mob's **nameplate**, and the game has refused that measure to addons since 2019 (SPEC-11 §11.1). What is
> left is one answer of the game, `C_NamePlateManager.IsNamePlateUnitBehindCamera`. Whether it answers on enemy plates in
> WoW Forever is the probe question **P20**, which also asks whether range questions answer on group members in an
> instance (for #217). The owner's visual
> proposals (gold arcs, red and green) are kept locally, not in the repository; the review notes are in
> [SPEC-09 Q133](../specs/SPEC-09-risks-open-questions.md).
>
> **Version (owner's decision of 2026-12-13,** [SPEC-09 Q126](../specs/SPEC-09-risks-open-questions.md)**).** Built
> behind switches, **off** on `main`; M22 comes out as **`v0.22.0`**, prepared in M22.R with the owner's go-ahead. P20 is
> written offline in M22.2 and run on `v0.23.0`, so the release does not wait for it; which switches M22.R turns on is
> [SPEC-09 Q151](../specs/SPEC-09-risks-open-questions.md). This replaces *after `v1.0.0`*, `v1.3.0`.

| Step | Model | Effort |
|---|---|---|
| M22.1 Feasibility of the direction indicator and the group distance | Opus | high |
| M22.2 Probe check P20: nameplates on screen and ranges on friends | Opus | high |
| M22.3 The direction indicator | Sonnet | high |
| M22.4 The distance of group members (low priority) | Sonnet | high |
| M22.5 In-game checklist M22 | Sonnet | low |
| M22.R Release preparation `v0.22.0` | Sonnet | medium |

**Switches** ([SPEC-11 §13.1](../specs/SPEC-11-vigilwarden.md#131-interruttori)): `direction` (M22.3) and
`groupdistance` (M22.4), **off** until M22.R. If M22.1 ends a part with *not feasible*, its steps get a *Not done:
not feasible* note and its switch is never created. If P20 later does (on `v0.23.0`), a fix switches the part off before
`v1.0.0`.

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
- Scope: the owner's decision of 2026-12-13 on the positions of group members in the specification and the API boundary
  test (added to the step that day); P20 in the probe addon (the parts *behind*, *group* and *frames*, questions a–h of
  SPEC-08 P20, plus i–k on `UnitPosition` for group members, the combat trial
  on friends copied from P19, the notes, the proposed verdict per part), its stub, `tools/check_probe.py` (no frame
  written, **no plate measured**), the guide and the P20 rows of the release checklist.
- Done when:
  - [x] The probe offers P20 offline with the context stamp and the export, keeps only kinds, counts and yes or no, and
    stays never distributed.
- Tests: the probe's own checks and its mock run (plate frames restricted, not restricted, forbidden and erroring;
  behind the camera readable, secret and missing, with the off-screen option on and off; friends' answers in and out of
  combat; the group frames, compact and classic).
- Real client: P20 itself, run by the owner on `v0.23.0`.
- *Done (offline, 2026-12-14)*: the owner's decision is in Q134, Q150, SPEC-11 §12 (row 5, GD-01–GD-03, §12.3 with
  `Compat.Range.Member`), ADR 0031 and the API boundary test, which refuses `UnitPosition` for anybody but a group member
  and proves it with 15 broken samples. `Checks_Group.lua` (in the TOC, probe version 22.2.0) with the parts as SPEC-08 P20
  writes them, questions i–k, three verdicts (*behind*, *group*, *position*), `/atwp run P20 [behind|target|frames|combat]`
  (the first two are new: chat lines that help the owner's notes), the notes `behind`, `group` and `popup`.
  `tools/check_probe.py` refuses any measure of a plate, a position of somebody else and a coordinate kept, with 37 broken
  copies of the file; P19 and P20 no longer ask during each other's trial. Guide and release checklist §3. Run against a
  throwaway mock client (every case listed above). Not run in the game.

### M22.3 — The direction indicator
- Branch: `step/m22-3-direction`
- Session: Sonnet, high
- Depends on: M22.1, M21.4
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
  - [x] The arc shows the worst state among the mobs the fake client says are behind; none is drawn in combat, for a mob
    without a band or without a readable answer; nothing measures a plate; nothing says *behind you* or *safe*.
- Tests: `test_direction.lua` and the additions of SPEC-11 §13.4.
- Real client: P20; the arc while turning the camera near a camp, with the game's off-screen nameplates on and off.
- *Done (offline, 2026-12-14)*: the switch `direction` (off), `Compat.Plates.BehindCamera` and `Offscreen`,
  `Data/Direction.lua` (5 steps a second, at most 12 questions, two equal steps before the arc goes or gets milder),
  `UI/BehindHint.lua` with `Media/direction.tga`, the two tooltip lines, the card's switch, note and height, ten keys in
  the 25 languages, the previews from the real files. Vigilwarden's interface is 3. One key beyond SPEC-11 §11.4
  (`VIGIL_DIRECTION_OFFSCREEN_UNKNOWN`, the option that cannot be read). One step with 12 questions costs 4 800
  instructions of 10 000. *Reset settings* was made cheaper (the rules' paths are sorted once, at load): 988 000 before,
  976 000 with the two new settings, of 1 000 000. Not run in the game.

### M22.4 — The distance of group members (low priority)
- Branch: `step/m22-4-group-distance`
- Session: Sonnet, high
- Depends on: M22.1, M21.3
- Spec: SPEC-11 §12, §13; SPEC-02 §3.23; ADR 0021; SPEC-09 Q134, Q150
- Scope: the switch `groupdistance` (off); `Compat.Range.Member`, the only function that names `UnitPosition`: the band of a
  **group member** in the open world, in the same instance, every value tested for secrecy, never any other unit (owner's
  decision of 2026-12-13, SPEC-11 §12.3), asked first; the friendly questions of `Data/RangeBands.lua` (helpful spells, items,
  interaction; in combat the spells only, never `UnitInRange`, whose answer is secret); `Data/GroupRange.lua` (pure, 2 Hz);
  `Compat.RaidFrames.Collect` with the classic party frames on request; in Vigilwarden `UI/GroupRange.lua`, a small label
  overlaid on the game's party and raid frames (never touched), for healers and tanks, off by default; two settings and
  locale keys; the wiki. If P20 (run on `v0.23.0`) says *not feasible* in instances, the owner chooses before `v1.0.0`
  between the open world only and closing the part.
- Done when:
  - [x] Each member's label is a band or *?*, never a number; `UnitPosition` reaches the game only for group members in the
    open world and no coordinate or distance leaves `Compat`; in combat no item or interaction question reaches the game; the game's frames are only overlaid; the heatmap does not change.
- Tests: `test_group_distance.lua` and the additions of SPEC-11 §13.4 (`test_range_bands.lua`, `test_heatmap.lua`).
- Real client: P20; the labels in a dungeon and a raid, as a healer.
- *Done (offline, 2026-12-14)*: the switch `groupdistance` (off), `Compat.Range.Member` (group members only, open world,
  every value tested), `Compat.Unit.Connected`, `RaidFrames.Collect(out, members)` with the classic party frames, the
  friendly questions of `Data/RangeBands.lua`, `Data/GroupRange.lua` (2 steps a second, 8 members a step),
  `UI/GroupRange.lua` with the labels, the card's switches, two settings and eight keys in the 25 languages, the previews
  from the real files. Nothing raised; measured in SPEC-11 §13.3. Not run in the game.

### M22.5 — In-game checklist M22
- Branch: `step/m22-5-checklist`
- Session: Sonnet, low
- Depends on: M22.4
- Spec: SPEC-08 §4
- Scope: `docs/checklists/M22.md` (P20; every *Real client* line of M22.3–M22.4; questions Q133, Q134, Q149, Q150) and the
  checklists index.
- Done when:
  - [x] `M22.md` covers every *Real client* line of M22.2–M22.4.
- Real client: the checklist is for the owner to run, on `v0.23.0`.
- *Done (2026-12-14)*: [docs/checklists/M22.md](../checklists/M22.md) and its row in the index; it also covers the themes
  and colour vision change (ADR 0032), which had no checklist. Documentation only. Nothing in it has been run. P20 comes
  first.

### M22.R — Release preparation `v0.22.0`
- Branch: `chore/release-v0.22.0`
- Session: Sonnet, medium
- Depends on: M22.5 and the tag `v0.21.0`. No other word: the owner gave the go-ahead on 2026-12-13
- Spec: SPEC-08 §6; SPEC-11 §13.1; ADR 0014; `docs/RELEASING.md`; SPEC-09 Q126, Q151
- Scope: the switches as [SPEC-09 Q151](../specs/SPEC-09-risks-open-questions.md) says (its proposed answer until the owner decides otherwise: `direction` and
  `groupdistance` on), with `SHIPPED_ON`; changelog promoted to `0.22.0`, saying what is not verified in the game;
  READMEs, wiki and the CurseForge draft; the dry run (with `--long`), then the tag `v0.22.0` and its GitHub Release.
- Done when:
  - [x] The switches match Q151, the release notes say what is not verified in the game, the checks and the dry run are
    green, and the tag `v0.22.0` and its GitHub Release exist.
- *Done* (2026-12-14): `direction` and `groupdistance` are on (both options stay off in the settings), no budget was
  raised, the version is promoted and the texts say what was never tried in the game. The dry run, the tag and the
  GitHub Release follow this pull request on `main`.
