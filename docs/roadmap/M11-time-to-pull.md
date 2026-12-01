# M11 — Time-to-Pull per mob

**Goal:** in the Dungeon Focus, a column per mob with the seconds until the closest unit **may** overtake whoever
holds it, with the net threat per second in the tooltip where the raw values are readable. The owner's idea **A** of
2026-11-27, planned on 2026-11-29
([issue 86](https://github.com/Finland6738/azeroth-threatwarden/issues/86), [SPEC-09 Q39, Q41](../specs/SPEC-09-risks-open-questions.md)).

**Exit criterion:** in a dungeon pull with readable values, each mob shows a time-to-pull only when its trend has
enough samples and at least medium confidence, *state only* mobs show their state without a time, and unreadable mobs
stay *Unknown* with the reason; the mobs tick stays within its budget; released as `v0.11.0`, with the column still off (SPEC-09 Q55).

*State (2026-12-01): specified (M11.1, SPEC-07 §8); the mob window (M11.1b) and the Settings window (M11.1c) are
built; the data side (M11.2) and the column with its tooltip and bar phrases (M11.3) are built behind the switch, off:
nothing of the time is shown yet. Its cost is measured offline (M11.4); the checklist (M11.5) is written, not run. Released as `v0.11.0` with the switch off (M11.R); the notes below about
`v1.3.0` and `v1.0.0` are the plan it replaced.*

> **After `v1.0.0`** (owner's decision of 2026-11-29, [ADR 0014](../adr/0014-one-version-per-milestone-and-feature-switches.md)
> update). Built now behind the switch `timetopull`, **off** on `main`; M11.R turns it on and tags `v1.3.0` only after
> `v1.0.0` exists.
>
> **Before the probe** (decision D7, as M7). A time per mob needs **readable values on each mob** (probe P5, P6) and
> not secret (P3). M11 is designed for every outcome: **values** → the column; **state only** → the state, no time;
> **nothing readable** → *Unknown* with the reason (MT-01). The scaled percentage already puts the pull at 100 %, so
> no separate 110 % / 130 % thresholds; the raw percentage goes in the tooltip.
>
> **A rule changes.** Today there is no trend or prediction on the other mobs (SPEC-07 **MT-07**,
> [ADR 0019](../adr/0019-other-mobs-are-read-by-a-separate-budgeted-rotation-and-only-shown.md)): they are read in a
> slow rotation with few samples. M11.1 decides how many readings and how much time a prediction needs per mob, and
> how the rotation reads the mobs nearest to the pull more often, within the budget of Q26; ADR 0019 gets a dated update
> (proposed answer in [SPEC-09 Q41](../specs/SPEC-09-risks-open-questions.md)).

| Step | Model | Effort |
|---|---|---|
| M11.1 Specification of Time-to-Pull per mob | Opus | high |
| M11.1b Separate mob window (owner's request of 2026-12-01) | Sonnet | high |
| M11.1c Gear icon and a proportional Settings window (owner's request of 2026-12-01) | Sonnet | high |
| M11.2 Per-mob trend, time-to-pull and net TPS | Opus | medium |
| M11.3 The *Pull in* column and its tooltip | Sonnet | medium |
| M11.4 Budget, outcomes and long pulls | Sonnet | high |
| M11.5 In-game checklist M11 | Sonnet | low |
| M11.R Release preparation `v0.11.0` | Sonnet | medium |

**Switch.** `timetopull` (new in M11.2) stays **off** until M11.R. Off, the mobs tick, its rotation and the Dungeon
Focus are as in `v0.10.0` (MT-07 holds), and no sample is kept per mob. The monitored mob keeps its own trend and time
(SPEC-03 §2.5) whatever the switch says.

### M11.1 — Specification of Time-to-Pull per mob
- Branch: `step/m11-1-spec`
- Spec: SPEC-07 §1.1, §1.5–§1.8, §2.2–§2.3; SPEC-03 §2.5; SPEC-04 §2.4 (WR-01); SPEC-01 §5.1; SPEC-02 §1 (`rawThreat`,
  `rawPercent`); SPEC-09 R4, R13, Q26, Q36, Q41; ADR 0003, 0019, 0022
- Scope: a new SPEC-07 §8 *Time-to-Pull per mob (M11)*: the rules TP-01… (a time only as *predicted*, *may* and
  *about*, rounded up, shown only up to 10 s, never with low confidence; *estimated* net TPS only from raw threat
  values that are readable and not secret); the samples per mob (a small ring per mob and unit, created once, no
  allocation in the tick; reset on a change of holder, a gap, a forgotten mob); the minimum readings and time for a
  trend, and the confidence, against the rotation's real spacing; how the rotation favours mobs near the pull without
  passing `READ_BUDGET`; the three outcomes per mob; the column (*Pull in*), its sort (does a time change the order of
  Q27? proposed: no, only a tie-break), the tooltip (time, trend, confidence, raw %, net TPS, the age); what the pull
  bar says; the update of MT-07 and ADR 0019; the switch, events, debug section, demo, tests per step and what waits
  for the game; SPEC-09 Q41 detailed; the steps below detailed.
- Done when:
  - [x] SPEC-07 §8 says, for every outcome, reach and rotation, when a time is shown, with which category and
    confidence, and when it is not and why; the cost is bounded against SPEC-01 §5.1; `check_docs.py` passes.
  - *Done (2026-11-30)*: SPEC-07 §8 (TP-01–TP-08): two followed units per mob (not the holder, not a designated tank)
    read on every read of the mob inside `UNITS_PER_MOB`, a ring of 16 samples each made with the slot, reset on a gap
    over `max(2 · I, 1 s)`, a new holder, the unit or the mob leaving, combat start and end; the monitor's regression
    with mob rules (5 s window, at least 5 readings over 2 s, medium confidence, at most 10 s, rounded up, *may* and
    *about*), checked against the real spacing (party every 1 s, raid every 1.5 s: a time only for mobs read at least
    once a second); *hot* mobs read on every tick after the marked and DANGER ones within half of `READ_BUDGET`, no
    extra read; the net threat per second estimated from readable, non-secret raw threat only (scale P2); the three
    outcomes (time, *state only* without a time, *Unknown* with the reason); the *Pull in* column, a tie-break after
    the margin in whole points, the tooltip, the pull bar's phrases (1) and (1b); the monitored mob with the monitor's
    time; the cost bound (+8 % on the mobs tick, still 5 % under the monitor); switch, debug lines, demo, tests per
    step, what waits for the game. MT-07 and ADR 0019 updated (dated), SPEC-09 Q41 detailed, R16, Q27 note; SPEC-00
    D39–D41; SPEC-01 the `timetopull` switch and §5.1; ui-style §3.7.
- Real client: none (specification).

### M11.1b — Separate mob window
- Branch: `step/m11-1b-mob-window`
- Depends on: M11.1 (an extra step, **owner's request of 2026-12-01**: "two threat meter windows, one with the players'
  bars and one with the mobs' bars, but by default only one, the players' one", with a way to open it from the first
  window). Not behind `timetopull`.
- Spec: SPEC-07 §2.10; SPEC-03 §4.2, §4.9; SPEC-02 §3.14; SPEC-09 Q50
- Scope: the setting *Mob window* (`char.ui.mobs.window`, off) in the *Dungeon Focus* card; `UI/MobWindow.lua`, a
  window of its own for the list of `UI/FocusList.lua` (position, size, *Auto height* of its own; the lock, scale, theme,
  palette, marks and *Rows at most* of the Monitor window; Esc; zero-clutter); the *Mobs* button in the compact title
  bar; the pull bar and `/atw focus` open that window; the new keys with no new schema; locale keys, preview
  `focus-window`, wiki.
- Done when:
  - [x] With the setting off the list, the pull bar and `/atw focus` are as in `v0.10.0` (the *Mobs* button is the only
    addition on screen); with it on, the players' list and the mobs are on screen together, the rows, order and pinning
    click are the same code, and the window opens and closes in combat with an empty taint log; `check_docs.py` and the
    tests pass, long tests included.
  - *Done (2026-12-01)*: built as scoped. No new switch in `Core/Features.lua` (`multitarget` is on, the setting is
    off); proposed answers in SPEC-09 Q50. The other previews of the compact window do not draw the *Mobs* button yet.
- Real client: the two windows with real fonts and in both languages; Esc with both open; the place beside the Monitor
  window on other screen sizes and scales; combat without blocked actions or taint.

### M11.1c — Gear icon and a proportional Settings window
- Branch: `step/m11-1c-settings-window`
- Depends on: M11.1b (an extra step, **owner's request of 2026-12-01**: "add a gear icon to reach the settings directly
  from the addon's window, and it must open a settings window that is proportionate, using the available space"). Not
  behind `timetopull`.
- Spec: SPEC-03 §4.2–§4.4, §4.10, §5, §5.1; SPEC-02 §3.15; SPEC-01 §3; ui-style §3.10; SPEC-09 Q51
- Scope: the gear button in the title bar of the Monitor window (both layouts) and of the mob window;
  `UI/SettingsWindow.lua`, a window of its own for Settings and Info, sized from the screen, its place and size per
  character, the lock and scale shared, Esc, `/atw reset`; the cards in one or two columns with rows that stack where
  they are narrow; the Settings tab removed (the gear, the commands and the minimap menu open the window); the new keys
  with no new schema; locale keys, previews, wiki.
- Done when:
  - [x] The gear opens Settings beside the Monitor window, which stays as it is; the window is a share of the screen
    within its limits, centred the first time and always on screen, and a place or size set by hand wins until
    `/atw reset`; every card fits its column at the narrowest widths in both languages; it opens and closes in combat
    with an empty taint log; `check_docs.py` and the tests pass, long tests included.
  - *Done (2026-12-01)*: built as scoped. The share is 55 % × 70 %, between 480 × 420 and 1092 × 1000, two columns
    from 692 pt of content; the icon is the addon's own `gear`. With the extra button the compact title bar gives up
    its name more often (at the default width already with *Live*), then its logo. Proposed answers in SPEC-09 Q51.
- Real client: the window with real fonts in both languages and at other screen sizes and UI scales; the menus over it;
  Esc with the other windows open; the title bar at 220–300 pt; combat without blocked actions or taint.

### M11.2 — Per-mob trend, time-to-pull and net TPS
- Branch: `step/m11-2-model`
- Depends on: M11.1
- Spec: SPEC-07 §8.1–§8.7, §8.10–§8.12; ADR 0019 (update of 2026-11-30)
- Scope: the `timetopull` switch (off, needs `multitarget`) in `Core/Features.lua` and `test_features.lua`; in
  `Data/ThreatCalc.lua` `ThreatCalc.MOB` (`window` 5, `minSamples` 5, `minSpan` 2, `size` 16) and optional rules for
  `Fit` and `Trend` (without them the monitor's: no change to the monitor), the sums of the raw difference `d`; in
  `Data/MobTracker.lua` behind the switch: `FOLLOW` (2; 1 since M11.4) followed units in the fixed group of a read, `FOLLOW` rings
  per slot made in `slotOf` and for the monitored mob (fed from the monitor's records at most every 0.5 s), the pushes
  and every reset of §8.2, the *hot* pass after the marked and DANGER ones within `HOT_SHARE` (0.5) of
  `READ_BUDGET`, `HOT_AHEAD` (20 s); in `Data/MobRisk.lua` the fields `pullIn`, `pullReason`, `pullUnit`,
  `pullTrend`, `pullConfidence`, `pullSamples`, `pullSpan`, `pullAt`, `netTps`, `netConfidence`, `netSamples`,
  `netReason`, `hot` (§8.3, §8.6), `NET_SCALE` (1, probe P2), the tie-break of the order (§8.8); the monitored mob's
  time from `ThreatModel` (`overtakeIn`); the *Time-to-pull* line of the *Mobs* section of `/atw debug` (keys and
  counts only, MT-05).
- Done when:
  - [x] Scripted pulls give the times of SPEC-07 §8 to the second, only with at least 5 readings over 2 s and medium
    or high confidence; a secret, *state only*, stale or holder-less mob never has a time; net TPS appears only from
    readable raw values; a party and a 40-unit raid with 8 and 12 slots read their other mobs at the intervals of the
    table of §8.3, never over `READ_BUDGET`; the tick allocates nothing; with the switch off the tracker reads exactly
    as in `v0.10.0`, tick for tick.
  - *Done (2026-12-01)*: built as scoped, behind `timetopull` (off). The off case is checked against a checksum of
    every read, tick by tick, taken from the v0.10.0 code before the change (a party and a 40-unit raid). The table's
    party has 6 units (five players and a pet). A secret raw value with a readable scaled % is still a *state only*
    read (Compat unchanged, the monitor shares it): no time instead of a time without net TPS, until the probe (SPEC-09
    Q41). `MobTracker.Slots()` and `MonitorRings()` are read-only accessors for tests and debug.
- Tests: additions to `test_multi_mob.lua`, `test_mob_risk.lua`, `test_threat_calc.lua`, `test_features.lua`,
  `test_diagnostics.lua`.
- Real client: whether other mobs answer with values in a dungeon (P5, P6) and how often (the real spacing of reads).

### M11.3 — The *Pull in* column and its tooltip
- Branch: `step/m11-3-column`
- Depends on: M11.2
- Spec: SPEC-07 §2.1–§2.3, §8.7–§8.9, §8.11; ui-style §3.7
- Scope: behind the switch: the *Pull in* column in `UI/FocusList.lua`, **in both places of the list** (the Monitor tab
  and the mob window of M11.1b, with their different widths; 34 pt left of the percentage, `~4 s` with the
  `predict` icon, `—` in `text-3` with the reason in the tooltip, nothing on an UNKNOWN row, never `0`; the middle
  gives up the holder's name, then the closest), its tooltip in the five lines of §8.8 with the category word for each;
  the pull bar's phrase (1) with ` · ~4 s` and the new phrase (1b) *A mob may change hands in about 4 s*, and the bar
  tooltip's *Nearest pull* line; the order's tie-break in `Focus:Order`; the marks of M8.4 in every mode; the demo's
  times (§8.11); the locale keys `FOCUS_PULL_*`, `FOCUS_NET*`, `FOCUS_BAR_PULL_IN` in `enUS` and `itIT`; the wiki
  *Dungeon Focus* page (both languages) with what the column needs from the game; previews `focus-list-pull` (three
  themes, both languages).
- Done when:
  - [x] The column follows SPEC-07 §8.7–§8.9 in every outcome and mark mode; the words pass the wording test (*may*,
    *about*, no *will*); the time and the percentage fit at the minimum width in both languages; with the switch off
    the list and the bar are as in `v0.10.0`.
  - *Done (2026-12-01)*: built as scoped, behind `timetopull` (off). The mob keeps its name width and the room comes
    from the middle of the row, so at the default width the name of the closest leaves the row (it stays in the
    tooltip); at the minimum width the predict icon leaves too, never the time or the percentage (offline, with the
    mock's fixed character width). "The list and the bar as in v0.10.0" means plus M11.1b and M11.1c. Previews
    `focus-list-pull`; details in SPEC-07 §8.8 and proposed answers in SPEC-09 Q41.
- Tests: additions to `test_focus_list.lua`, `test_coach_wording.lua` (the new keys), `test_ui_texts.lua`,
  `test_marks.lua`.
- Real client: the column with real fonts in both languages; whether the time is useful in a real pull.

### M11.4 — Budget, outcomes and long pulls
- Branch: `step/m11-4-budget`
- Depends on: M11.3
- Spec: SPEC-07 §8.10; SPEC-08 §8; SPEC-01 §5.1
- Scope: long tests with 8 and 12 mobs, mixed outcomes per mob (values, *state only*, secret, stale), pins and
  unpins, holders changing, mobs forgotten and coming back, a `/reload` in combat; the mobs tick measured with the
  switch on against the same tick off and against the monitor tick (the bound of §8.10); the numbers in SPEC-01 §5.1;
  if a measure passes the bound, `FOLLOW` 1 or a smaller `HOT_SHARE` (never the monitor's budget).
- Done when:
  - [x] Every long test passes with the switch on; the mobs tick with the column costs at most 8 % more than with the
    switch off and stays at least 5 % under the monitor's tick on average (SPEC-07 §8.10); no frame passes 1 000 000
    instructions; the memory does not grow past the rings made at the warm-up.
  - *Done (2026-12-01)*: with `FOLLOW` 2 the bound failed (+13–17 %, +8.0–10.1 % after removing repeated work), so
    **`FOLLOW` is 1** (SPEC-09 Q52; `HOT_SHARE` unchanged): +5.7–7.6 % with the pull bar or the list, 7.5–20 % under
    the monitor in the plain pull. Two limits are narrower than the sentence above: the 5 % under the monitor holds in
    the plain long pull only (in the mixed one it fails with the switch off too, since M7: the monitor is often on a mob
    without values), and a tick with a row's tooltip under the mouse reaches +8.5 %. The switch is on in the new long
    tests (8 and 12 mobs), the monitor budget and the memory test; it stays off in `Core/Features.lua`. Checked once with
    the switch forced on in a local copy: every long test passes with it (the multi-mob tests ask for their off runs
    themselves; the thirty minutes of M7.4, run with it on, stay 16.4 % and 9.6 % under the monitor). A pre-existing
    error of the Dungeon Focus (released pinned mob, since M7.3) found by these tests is fixed. Numbers in SPEC-01 §5.1.
- Tests: additions to `Tests/long/test_multi_mob_long.lua`, `test_monitor_budget.lua`, `test_memory.lua`.
- Real client: FPS and the tick times of `/atw debug` in a dungeon pull with the column on (P10).

### M11.5 — In-game checklist M11
- Branch: `step/m11-5-checklist`
- Depends on: M11.4
- Spec: SPEC-08 §4
- Scope: `docs/checklists/M11.md` (switch on in the installed copy while it is off, backup; with checks P2, P3, P5
  and P6 of the probe; a dungeon pull with a damage dealer rising on a mob not monitored; every *Real client* line of
  M11.2–M11.4 and SPEC-07 §8.13; a table linking each line to its section); the checklists index.
- Done when:
  - [x] `M11.md` covers every *Real client* line of M11.2–M11.4.
  - *Done (2026-12-01)*: [`docs/checklists/M11.md`](../checklists/M11.md), **not run**: the switch on in the installed
    copy with a backup, P2, P3, P5 and P6, the pull with a damage dealer rising on a mob not monitored, the cost (P10),
    `FOLLOW` 1 (Q52), the mob window and the Settings window (M11.1b, M11.1c), SPEC-07 §8.13 and a table linking each
    line to its section; the checklists index.
- Real client: the checklist is for the owner to run.

### M11.R — Release preparation `v0.11.0`
- Branch: `chore/release-v0.11.0`
- Depends on: M11.5 (the owner's decisions of 2026-12-01 replaced the wait for `v1.0.0` and the number `v1.3.0`,
  [SPEC-09 Q55](../specs/SPEC-09-risks-open-questions.md))
- Spec: SPEC-08 §6; ADR 0014 (update of 2026-12-01); `docs/RELEASING.md`
- Scope: the `timetopull` switch **off**; the changelog of M11.1b, M11.1c, M11.5 and the fix promoted to `0.11.0`;
  READMEs, wiki and CurseForge draft status; the numbering of M12 and M13; the dry run, then the tag `v0.11.0` and its
  GitHub Release; CurseForge only if set up (Q6).
- Done when:
  - [x] The owner's answer is recorded (column off); changelog promoted, status updated; the checks are green (quick and
    long); then the dry run, the tag `v0.11.0` and its GitHub Release.
  - *Done (2026-12-01)*: prepared as scoped; the dry run was green and
    [`v0.11.0`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v0.11.0) is published (tag on `af7a18d`);
    CurseForge skipped by the workflow (not set up, Q6). Not verified in the game.
