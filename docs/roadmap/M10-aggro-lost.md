# M10 — "Why did we lose aggro?"

**Goal:** after a fight, one *Aggro lost* card for each time a non-tank took the mob: who peaked and when, how the
margin closed in the seconds before, what was not readable, and a link that opens the timeline and the replay at that
moment. The cause stays *not known*. The owner's idea **D** of 2026-11-27, planned on 2026-11-29
([issue 85](https://github.com/Finland6738/azeroth-threatwarden/issues/85), [SPEC-09 Q39](../specs/SPEC-09-risks-open-questions.md)).

**Exit criterion:** every aggro loss of a recorded fight has its card with only recorded or calculated facts, the gaps
named, and a link that lands the replay on the moment; released early as `v0.10.0` ([SPEC-09 Q49](../specs/SPEC-09-risks-open-questions.md)).

*Released as `v0.10.0` with the switch on; the notes below about `v1.2.0` and the switch off are the plan it replaced.
The [checklist](../checklists/M10.md) is not run yet.*

> **After `v1.0.0`** (owner's decision of 2026-11-29, [ADR 0014](../adr/0014-one-version-per-milestone-and-feature-switches.md)
> update). Built now behind the switch `aggrolost`, **off** on `main`; M10.R turns it on and tags `v1.2.0` only after
> `v1.0.0` exists (M9 came out early as `v0.9.0`).
>
> **What the data allows.** The card reads only the recorded session (ADR 0016–0018): the events `A` (who took the mob
> from whom), the rows of every unit with their codes and percentages, the gaps. The **cause** of a loss (a resisted or
> missed taunt, a threat drop, a pull of a new mob) needs the combat log, which an addon cannot read on Forever
> (`CombatLogGetCurrentEventInfo` is absent from the API dump, [SPEC-09 R3](../specs/SPEC-09-risks-open-questions.md)):
> the card always says *The cause is not known* (COA-05, D9, D15). The **tank's own trend** is not in the recordings:
> they keep the scaled percentage, relative to whoever holds the mob, so a rising percentage of the taker can mean the
> taker rose or the tank fell. The card shows the **margin** closing; M10.1 decides whether to record the tank's raw
> threat (a new column and session schema) or to leave it out (proposed: leave it out; M10.1 records the choice in SPEC-09).

| Step | Model | Effort |
|---|---|---|
| M10.1 Specification of the *Aggro lost* card | Opus | high |
| M10.2 The model of an aggro loss (`Data/AggroLoss.lua`) | Opus | medium |
| M10.3 The card in the report and the link to the replay | Sonnet | medium |
| M10.4 Aggro losses in Analytics and the export | Sonnet | medium |
| M10.5 In-game checklist M10 | Sonnet | low |
| M10.R Release preparation `v0.10.0` | Sonnet | medium |

**Switch.** `aggrolost` (new in M10.2) stays **off** until M10.R. Off, the report, the timeline, the replay, Analytics
and the export are as in `v0.9.0`; nothing new is computed or written. No new saved key is planned (the card is
computed in memory like the report, D17); if M10.1 decides otherwise, the schema goes up in M10.2 with a migration.

### M10.1 — Specification of the *Aggro lost* card
- Branch: `step/m10-1-spec`
- Spec: SPEC-05 §1.4, §3.1–§3.4, §4.5, §5.2–§5.4; SPEC-06 §1, §4; SPEC-02 §4; SPEC-04 §2.4; SPEC-09 R3, R9, Q20, Q22, Q39;
  ADR 0003, 0016, 0017, 0018
- Scope: a new SPEC-05 §11 *Aggro lost (M10)*: the rules AL-01… (only recorded and calculated facts, every value with
  its category, *The cause is not known* always, no blame, WR-01–WR-05); which losses get a card (events `A` with a
  non-tank, the first one of a fight, a loss to a pet, a loss after a `/reload`); the **window before** the loss (3–5 s,
  proposed **5 s**, a constant), the **peak** (highest recorded percentage of the taker in the window, *highest
  recorded* as in §3.2), the **margin** (the taker's percentage at the start and end of the window, the points per
  second, *estimated*, with the confidence rules of SPEC-03 §2.5), the other units above the Warning threshold, the
  alerts and Coach tips recorded in the window, the gaps and unknown time in the window (*Not available* with the
  reason, never a guess), the three outcomes (values; *state only*: who and when, the game states, no numbers; nothing
  readable: *Not available*); the tank's raw threat (decide: not recorded, proposed, or a new column); the link (opens
  the replay at the window's start with the loss selected); card, timeline marker, export lines; the switch, tests per
  step and what waits for the game; SPEC-09 new Q for the window and the card's limits; the steps below detailed.
- Done when:
  - [x] SPEC-05 §11 says, for every kind of loss and every outcome, what the card shows and with which category, what
    it never says, and how the link lands; `check_docs.py` passes.
  - *Done (2026-11-30)*: SPEC-05 §11 (AL-01–AL-07; one card per loss of the report: `from`, `first`, `reload`, a pet;
    the 5 s window cut at combat start, target change and the previous `A` of the mob; the peak of the rows that say the
    unit was not holding; start, end, margin and trend on the run of readings after the last gap, with the monitor's
    regression and confidence; the other units above Warning, alerts, tips, deaths, what came after; the gaps; the
    outcomes `values`, `state`, `none`, `mixed`, samples stopped; *The cause is not known.* always); the tank's raw
    threat **not recorded** (no column, no schema); the link `REPLAY_REQUESTED(id, t, lossT, lossU)` landing at the
    window's start with the loss focused, also in combat with Play off; the export rows with a `loss` column and the
    median peak in the comparison; SPEC-00 D35–D38; SPEC-01 the `aggrolost` switch; SPEC-09 Q46 and R9.
- Real client: none (specification).

### M10.2 — The model of an aggro loss
- Branch: `step/m10-2-model`
- Depends on: M10.1
- Spec: SPEC-05 §11; ADR 0018, 0022
- Scope: the `aggrolost` switch (off) in `Core/Features.lua` and `test_features.lua`; `Data/AggroLoss.lua` (no
  frames): from a session and its report walk (`Report.Walk` hooks, no second decoding), one entry per loss with the
  window, peak, margin and trend with its confidence, the units above Warning, the recorded alerts and tips, the gaps
  and their reasons; cut into frames like the report (ADR 0022, `Scheduler.Frame`), cached with the report
  (`report.aggroLost`, SPEC-05 §11.10); the regression of `Data/ThreatCalc.lua` and the segment rule of
  `Data/Timeline.lua` exposed, not copied (the monitor and the timeline unchanged); the constants of Q46 in one place.
- Done when:
  - [x] Every scripted fight gives the entries of SPEC-05 §11 to the tenth of a second; a gap in the window gives
    *Not available* with its reason, never a number; *state only* and nothing-readable sessions give their forms; a
    session at the limits stays within 1 000 000 instructions per frame; with the switch off nothing is computed.
  - *Done (2026-11-30)*: `Data/AggroLoss.lua` (no frames) with `AggroLoss.Hooks()` and `AggroLoss.Compute(s, d,
    report, step, acc)`, called by `Report.Build` with the switch on on the same decoding and walk
    (`Report.Compute(s, d, step, hooks)` now also returns its accumulator; the report is unchanged); one entry per loss
    with kind, pet, window and cut, outcome, the cells of §11.10 each with its category, the gaps of the window and the
    cause Not available; `ThreatCalc.Fit`/`TrendOf` and `Timeline.AddBreaks`/`SortBreaks`/`Segment`/`Between` exposed
    (monitor and timeline unchanged); the switch `aggrolost` (off). The words, the debug line and the card are M10.3's
    (SPEC-05 §11.10 *Precisazioni di M10.2*). Tests: `test_aggro_loss.lua` (37), additions to `test_report.lua`,
    `test_features.lua`, `test_diagnostics.lua`, `test_init.lua`; `Tests/long/test_frame_budget.lua` with the switch on
    and a recording at the limits with 188 losses (worst frame about 870 000 instructions).
- Tests: `test_aggro_loss.lua`; additions to `test_report.lua`, `test_features.lua`, `Tests/long/test_frame_budget.lua`;
  `Tests/long/` a session at the limits with many losses.
- Real client: none beyond the recordings themselves (the events `A` in a party, P6).

### M10.3 — The card in the report and the link to the replay
- Branch: `step/m10-3-card`
- Depends on: M10.2
- Spec: SPEC-05 §3.6, §4.5, §5.5, §11; ui-style
- Scope: behind the switch: the *Aggro lost* cards in `UI/Reports.lua` (one per loss, in time order, collapsed beyond
  three with *and N more*, at most 20), the category word on every value, *The cause is not known*; the link emits
  `REPLAY_REQUESTED(id, t, lossT, lossU)` and `UI/ReplayWindow.lua` lands at the window's start with the loss focused
  (`Replay.Focus(i, cursor)`), the taker and the old holder among the series (SPEC-05 §11.11; SPEC-01 §3.3 updated);
  the marker of the loss on the timeline gets the card in its tooltip and the replay's event detail its lines; the
  locale keys; the wiki *Combat Reports* and *Threat Replay* pages and a section *Why did we lose aggro?* (both
  languages); previews `report-aggro-lost`, `report-aggro-lost-state`, `replay-aggro-lost` (three themes, both
  languages).
- Done when:
  - [x] Each loss of a recorded fight has its card with only the facts of SPEC-05 §11; the link lands the replay on
    the moment, also in combat, where playback stays off (Q18); the words pass the wording test (no cause, no blame, *may* for the trend);
    the texts fit at the minimum size in both languages; with the switch off the report is as in `v0.9.0`.
  - *Done (2026-11-30)*: the words of a card in `Data/AggroLoss.lua` (`AGGROLOST_*`, one place for the card, the
    marker's tooltip and the replay's detail); the cards in `UI/Reports.lua` (three open, the others at a click, made a
    few a frame, at most 20; the note for none and for events stopped); *Open in replay* emits
    `REPLAY_REQUESTED(id, t, lossT, lossU)`; the replay lands (`Replay.Focus(i, cursor)`, `Replay.Include`) and builds
    the report of its session for the marker's tooltip and the event detail; `/atw debug` line; previews in the three
    themes and both languages; wiki pages in both languages (SPEC-05 §11.11 *Precisazioni di M10.3*).
- Tests: additions to `test_reports.lua`, `test_replay_window.lua`,
  `test_timeline_widget.lua`, `test_coach_wording.lua` (the card's keys), `test_ui_texts.lua`.
- Real client: the card and the link with a real recording; the replay opening at the right place.

### M10.4 — Aggro losses in Analytics and the export
- Branch: `step/m10-4-analytics-export`
- Depends on: M10.3
- Spec: SPEC-06 §1, §2, §4; SPEC-05 §11
- Scope: behind the switch: the loss entries in the text and CSV export of *This fight* (fixed English CSV header with
  the category of each value, a `loss` column at the end and the `loss_*` metrics of SPEC-05 §11.12, `loss_cause` as
  *Not available* with `no-combat-log`, the names replaced when the player asks, Q15); in the comparison, the count of
  losses (already `taken_by_non_tank`) and the median peak (`loss_peak_median_pct`), only where SPEC-06 §2 allows a
  comparison (no ranking of people, D19); the wiki *Threat Analytics* page (both languages).
- Done when:
  - [x] The export carries every entry with its category and nothing else; the anonymous names cover the card; the
    comparison never ranks people; with the switch off the export is byte for byte as in `v0.9.0`.
  - *Done (2026-11-30)*: `Data/Export.lua` (the `loss` column and the `loss_*` rows, the text section, in slices),
    `Data/Metrics.lua` (the `lossPeak` cell), `Data/Compare.lua` (`LOSS_PEAK`, `Compare.Measures()`), the tooltip in
    `UI/Analytics.lua`, locale keys, wiki in both languages (SPEC-05 §11.12 *Precisazioni di M10.4*, SPEC-09 Q48). A
    loss takes about 3 KB of CSV: past about 85 losses (40 units) the 256 KB limit cuts whole rows (EXP-07). Tests: additions to
    `test_export.lua`, `test_metrics.lua`, `test_compare.lua`, `Tests/long/test_frame_budget.lua`.
- Tests: additions to `test_export.lua`, `test_compare.lua`, `test_metrics.lua`.
- Real client: the copy box with a long export of losses (R12).

### M10.5 — In-game checklist M10
- Branch: `step/m10-5-checklist`
- Depends on: M10.4
- Spec: SPEC-08 §4
- Scope: `docs/checklists/M10.md` (switch on in the installed copy while it is off, backup; a party fight with a loss
  provoked on purpose; every *Real client* line of M10.2–M10.4; a table linking each line to its section); the
  checklists index.
- Done when:
  - [x] `M10.md` covers every *Real client* line of M10.2–M10.4.
  - *Done (2026-11-30)*: [`M10.md`](../checklists/M10.md) (back-up, switching `aggrolost` on in the installed copy, a
    party fight with losses provoked on purpose, the cards, the replay link, other contexts, sizes and Italian, the long
    export, switching off, Q46 and Q48, a table linking each *Real client* line to its section) and the checklists
    index. Not run in the game.
- Real client: the checklist is for the owner to run.

### M10.R — Release preparation `v0.10.0`
- Branch: `chore/release-v0.10.0`
- Depends on: M10.5 (the owner's decision of 2026-11-30 replaced the wait for `v1.0.0` and the number `v1.2.0`,
  [SPEC-09 Q49](../specs/SPEC-09-risks-open-questions.md))
- Spec: SPEC-08 §6; ADR 0014 (update of 2026-11-30); `docs/RELEASING.md`
- Scope: the `aggrolost` switch on, `SHIPPED_ON`; the M10 entries of the changelog promoted to `0.10.0`; READMEs, wiki
  and CurseForge draft status; the dry run (with `--long`), then the tag `v0.10.0` and its GitHub Release; CurseForge
  only if set up (Q6).
- Done when:
  - [x] The switch is on; changelog promoted, status updated; the checks are green (quick and long).
  - *Done (2026-12-01)*: release preparation shipped, dry run green, tag `v0.10.0` on `e68006a` and its
    [GitHub Release](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v0.10.0) published. Not verified in the game; CurseForge is not set up in the repository.
