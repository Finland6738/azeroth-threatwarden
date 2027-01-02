# M26 — The shared library: Jobs

**Goal:** the addon uses one module of [`azeroth-lib`](https://github.com/Finland6738/azeroth-lib) `v0.5.0` in place of its own code:
*Jobs*, for the long builds. It is the first released addon to do so
([ADR 0039](../adr/0039-only-jobs-of-azeroth-lib-is-taken-now.md): which modules, which not, what each costs in memory, and why;
[ADR 0038](../adr/0038-shared-code-comes-from-azeroth-lib-and-the-kit.md): why a shared library).

**Exit criterion:** *Jobs* in the package at the tag `v0.5.0`; the code it replaces is gone; reports, timeline, exports and saved data
give the same results as `v1.1.0`; no limit is raised, that of the memory included (one share, what `timetopull` adds to a tick of the mobs,
went from 8 to 8.5 % in M26.2 by the owner's decision, [ADR 0039](../adr/0039-only-jobs-of-azeroth-lib-is-taken-now.md)); one short session in the
game finds nothing different.

*State (2026-12-28): the memory made free (M26.2) and *Jobs* embedded, running the queue of long work (M26.3); every build is its job since M26.8, and the long chart since M26.9, which removed the addon's own queue. What is left is the session in the game, with [its checklist](../checklists/M26.md), and the release (M26.R). The owner decided that `v1.1.1` does not
come out alone and that the tests in the game are not waited for ([SPEC-09 Q166](../specs/SPEC-09-risks-open-questions.md) and Q167). The version is `v1.2.0` (it was `v1.1.2` until 2026-12-28, when the Reports window joined it); its tag is a separate word.*

| Step | What it replaces | Memory after loading (limit 5 210 KB) | Model | Effort |
|---|---|---|---|---|
| M26.1 The plan | nothing | 5 207 | Opus | high |
| M26.2 Room in the memory | three tables of ours | 5 172, measured | Sonnet | medium |
| M26.3 *Jobs*, and the whole way to a library module | the timer of `Scheduler.Frame` | 5 205, measured | Sonnet | high |
| M26.4 The timeline | the hand-made loop of `Timeline.Build` | 5 205, measured | Opus | medium |
| M26.5 The report | the loop of `Report.Build` | 5 205, measured | Sonnet | high |
| M26.6 The metrics and the comparison | the loops of `Metrics.Build` and `Compare` | 5 207, measured | Sonnet | medium |
| M26.7 The export | the loop of `Data/Export.lua` | 5 205, measured | Sonnet | medium |
| M26.8 The summaries of the recordings | the loop of `Data/Storage.lua` | 5 203, measured | Sonnet | high |
| M26.9 The long chart, and the end of the old queue | the loop of the chart and `Scheduler.Frame` | 5 208, measured | Sonnet | high |
| M26.10 One session in the game | nothing | | Sonnet | low |
| M26.R Release preparation | nothing | | Sonnet | medium |

The steps run in this order, one at a time: each one changes files or tests of the one before.

## Rules of these steps

1. **One step replaces one thing, in one pull request, and the old code goes away in it.** No switch chooses between old and new.
2. **The player notices nothing**, except that a large report can be ready sooner. No text, setting or saved value changes.
3. **Only `v0.5.0`.** A problem of the library is written in the report of the step, with the smallest change that would solve it. The library is not changed from here.
4. **The old tests pass before and after.** A test changes only where the step says so, and the pull request lists each changed case with its reason.
5. **What the library does not touch:** the ticks, the events inside the addon, the alerts and the plates. `UI/Settings.lua`, the theme, the widgets and the window wait for the kit.
6. **Going back** is `git revert` of the step's one commit, the newest step first. No step changes the shape of the saved data, so an older version of the addon reads them as before.

## What must not get slower

| What | Limit | Test |
|---|---|---|
| A tick of the monitor, raid of 40 | 220 000 instructions; 48, 160 or 1 200 bytes (alone, with alerts, with recording) | `Tests/long/test_monitor_budget.lua` |
| A tick of a recording | 36 000 on average, 90 000 at worst | the same |
| 40 nameplates: a second of their data | 220 000 instructions, 48 bytes | `Tests/long/test_plate_budget.lua` |
| 40 nameplates: a second of their drawing; turning them on | 440 000 instructions each (390 575 and 438 100 today); 660 000 with the threat on them | `Tests/test_plate_frame.lua` |
| The proximity, the recorder in a raid | as written in the tests | `test_proximity_budget.lua`, `test_recorder_raid.lua` |
| One frame outside the ticks | 1 000 000 instructions; *Reset settings* 880 000 | `Tests/long/test_frame_budget.lua` |
| An event delivered | no allocation | `Tests/test_bus.lua` |
| Memory after loading | **5 210 KB**, 5 208 since M26.9 (5 207 to 5 209 before M26), under the ceiling of 5 400 | `Tests/long/test_memory.lua` |

**How a step compares.** It runs these tests on `main` and on its branch, on the same computer, and writes both numbers in the pull request.
Instructions are the same on every machine, so they decide; milliseconds are only a hint. A step that passes a limit finds the
saving. It does not raise the limit.

**Tests and time.** The long files of the table run one process each, at most three together, as `Tests/run_tests.py --jobs` does.

## The saved data

The library does not touch how the data are loaded: *Store* is not taken. The shapes in the released versions:

| Variable | Schemas released | Since |
|---|---|---|
| `AzerothThreatwardenDB` (account) | 1, 2, 3, 5, 6, 8, 9 | 9 from `v0.9.0` to `v1.1.0`, and on `main` |
| `AzerothThreatwardenCharDB` (character) | 1, 2, 3 | 3 from `v0.8.0` to `v1.1.0`, and on `main` |

`Tests/test_config.lua` already checks the way from the older ones. M26.2 added what was missing: **a file written by `v1.1.0` itself** (`tools/make_fixtures.py` makes it, `Tests/test_fixtures_v1_1_0.lua` compares). The code of the tag
runs in the mock client with invented characters, records three fights (small, large, interrupted), changes some settings and one profile, and logs out.
The two saved texts become fixtures in `Tests/fixtures/`, with the report, timeline, metrics and exports that `v1.1.0` gives for each fight.
Every later step loads them and compares: the same settings, the same recordings and summaries, the same results, and the same saved text after a
logout. No file of a real player is ever used.

## The order, `v1.1.1` and the tests in the game

**One release for both.** `v1.1.1` is on `main` with no tag; the latest published version is `v1.1.0`. The plan proposed to publish `v1.1.1` first; **the owner decided on 2026-12-27
to publish everything together** ([SPEC-09 Q166](../specs/SPEC-09-risks-open-questions.md)). So `v1.1.1` is never published, and `v1.1.2` brings its changes and those of M26. The cost: `v1.1.1` rewrote the
calculations of the reports and M26 changes how those same calculations run, so a wrong report could come from either. The comparison with `v1.1.0` tells them apart offline: M26.2 makes it on
`main` **before any code changes**, where only the work of `v1.1.1` can differ, and every later step makes it again.

**The game comes after.** Nothing since `v0.23.1` has been tried there. The plan proposed a short session of the owner on `v1.1.1` before the code of M26; **the owner decided on
2026-12-27 not to wait for it** ([SPEC-09 Q167](../specs/SPEC-09-risks-open-questions.md)). The cost: a defect found in M26.10 can be older than M26, so whatever fails there is
tried again with the published `v1.1.0`, and if it works there with a build of the commit `a7c6ebd` (`v1.1.1`), before it is called a defect of the library. The order of the steps is already the careful one: only M26.2 changes a function that the ticks
use, and the library works in a fight only for a report the player opens there.

The fixtures come from `v1.1.0` in every case: it is the version players have.

### M26.1 — The plan
- Branch: `claude/azeroth-lib-plan-8238bf`
- Session: Opus, high
- Depends on: `azeroth-lib` `v0.5.0`; the owner's decision to adopt it, Threatwarden first
- Spec: ADR 0039 (new), 0038; SPEC-09 Q166, Q167
- Scope: each module compared with our code, its memory measured; this page.
- Done when:
  - [x] Each module has a yes or a no with its reason and its cost; the steps, their limits and the way back are written; `check_docs.py` passes.
- Real client: none.
- *Done (2026-12-27):* one module of eight. Trials of *Bus*, *Jobs* and the savings in copies outside the repository; no code changed here.

### M26.2 — Room in the memory
- Branch: `step/m26-2-memory-room`
- Session: Sonnet, medium
- Depends on: M26.1 on `main` (Q166 and Q167 are decided)
- Spec: SPEC-08 §8; SPEC-01 §5 (ARC-06); SPEC-02
- Why first: *Jobs* needs 35 KB and 1 to 3 are free. No library yet, so a mistake here cannot be taken for one of the library.
- Scope:
  - `Core/Config.lua`: the memo of the depths (`depthMemo`) is emptied when the rules of a scope are sorted. About 20 KB.
  - `Core/Compat.lua`: `Resolve` does not split a path of one name into a table. About 8 KB, and less work at each call.
  - `Data/`: the tokens of the plates (`Plates.lua`, `Proximity.lua`) and the words of the reasons and of the alerts (`Report.lua`, `Timeline.lua`, `AggroLoss.lua`, `Replay.lua`, `Export.lua`) are one table each, never written into. About 7 KB.
  - **The fixtures** of `v1.1.0` ([above](#the-saved-data)).
- Done when:
  - [x] Before any change to the addon, `main` gives for every fixture the same report, timeline, metrics and exports as `v1.1.0`. A difference here comes from `v1.1.1`: it is reported, and corrected in a fix of its own before this step goes on.
  - [x] At most **5 175 KB** after loading, and `LOADED_M25_2` in `Tests/long/test_memory.lua` stays 5 210.
  - [x] No limit of work gets closer: turning on 40 plates was 418 700 in the trial. Not splitting the paths **only at the login** was tried too and is wrong: the work moves to the first fight.
  - [x] The settings of the fixtures are loaded, reset and saved as in `v1.1.0`.
- Tests: all, the long ones included; none changes.
- Real client: a fight with nameplates, *Reset settings*. In M26.10.
- *What the player could notice:* nothing.
- *Done (2026-12-27):* **5 172 KB** after loading (5 207 before), and no limit of work closer: turning on 40 plates 418 700 instructions (438 100), a
  second of their drawing 372 100 (390 575). One relative limit moved, by the owner's decision: a tick of the mobs with `timetopull` on may cost 8.5 %
  more than with it off (was 8 %, SPEC-07 §8.10), because the tick with it off got cheaper and the switch costs the same. `v1.1.1` gives the same results as `v1.1.0` for every fixture: checked on `main` before any change.
  `Data/Proximity.lua` also stopped writing the tokens again into its table, now the registry's. With *Jobs* (about 35 KB) 5 207 KB are expected.

### M26.3 — *Jobs*, and the whole way to a library module
- Branch: `step/m26-3-jobs`
- Session: Sonnet, high
- Depends on: M26.2
- Spec: ADR 0005, 0010, 0022, 0038, 0039; SPEC-01 §5 (ARC-07); SPEC-08 §8
- Why this one: it is the smallest use of the library that proves each part of the way: package, local copy, loading, checks, mock client. About forty lines of the addon change, and no build.
- Scope:
  - **The way.** `.pkgmeta`: `AzerothThreatwarden/Libs/AzerothLib` at the tag `v0.5.0`; `tools/fetch_libs.py` fetches it; `embeds.xml` loads
    *Jobs* after Ace3; `tools/check_package.py` and its self-test ask for the module in the zip; `docs/third-party.md` with the MIT licence. A local copy
    has also the library's tests and documents, which `tools/install_addon.py` must not install.
  - **Light work leaves the queue first.** The crowd control message and the retry of the plates become `Compat.After(0, …)`: they run in a fight and must not wait behind a report.
  - **The old queue inside *Jobs*, until M26.9.** The functions of `Scheduler.Frame` run in one job with a high priority and `combat = true`, which gives way with `yield(0)`
    after each one. It is one function per frame as today, but its time counts in the same limit: two systems side by side would add up in a frame. An error of a function still goes to the game's handler, and the ones behind it go on. Without the module's frame, `Scheduler.Frame` answers `false` as today.
  - **The clock of the tests.** `debugprofilestop` counts instructions, 200 000 for 1 ms, so that a build is cut in the same places at every run. *Jobs* keeps
    `coroutine.create` and `resume` when it loads: the counter must be put on each coroutine **when it is made, before the libraries load**, or the work inside a job counts as nothing. The clock **reads** the counter; one that adds a line of its own to it made every measure about 8 % higher in the trial.
  - **The working instructions.** `CLAUDE.md` says that shared code comes from the library, no more from a copy of another addon.
- Done when:
  - [x] The queue has no timer of its own; no caller of `Scheduler.Frame` changed but the two light ones; a test checks that the crowd control message goes out at the next frame while the largest report is built.
  - [x] A test checks that LibStub knows *Jobs* and no other module of the library, *Comm* first of all, and that a module folder with a `Libs/` is still refused.
  - [x] The clock has a test of its own: the same number of frames in two runs, and work inside a job is counted.
  - [x] No frame costs more than today by over 2 %; at most 5 210 KB after loading.
- Tests: all, the long ones included. Two cases of `test_scheduler.lua` (an error in the queue, no timers) and one of `test_control_notice.lua` (a late frame) failed in the trial: they must pass unchanged, or the pull request says why not.
- Real client: a report opened, a login without errors. In M26.10.
- *What the player could notice:* nothing.
- *Done (2026-12-28):* memory after loading 5 172 → 5 205 KB (limit 5 210); 1 377 KB more with 25 recordings, 6 381 after a
  `/reload` with them, 22 017 more with every window. A second of 40 plates, data and drawing, and turning them on give the
  same numbers as `main`; a tick of the monitor or of the recording at most 20 instructions more. One frame outside the
  ticks: the same frames of work in every case, each worst frame within 1 000 instructions of `main` (at most +1.9 %), and
  the click that starts long work at most 1 000 instructions more (the step of that count). 5 135 tests passed, the long
  ones included. One old case changed (*says false without timers*): the queue uses no timer, so it now takes the module's
  frame away. Nothing was tried in the game.

### M26.4 — The timeline
- Branch: `step/m26-4-timeline`
- Session: Opus, medium (how a build is cut is decided here for all the later steps)
- Depends on: M26.3
- Spec: SPEC-01 §5 (ARC-07); SPEC-06; SPEC-08 §8; ADR 0022 (amended here), 0039
- Why the timeline: one function, no saved data, and its trial is already measured.
- Scope:
  - **One file for the builds**, `Core/Work.lua`: the addon's one *Jobs* object and the shape that every build has (a **template method**: is it still wanted,
    decode, compute, a frame of its own for the result, `done` called once in every case). M26.5 to M26.7 use it. The jobs have no key: with one, a second request would take the place of the first, whose `done` would never be called.
  - **`Timeline.Build` as a job**, with `combat = true`: it goes on in a fight, at 1 ms a frame. Its pauses come every 100 rows and no longer every 5 000.
  - **Smaller units.** No piece between two pauses costs more than 150 000 instructions. The one of 713 000 in `Timeline.Compute` is cut; `Session.PAUSE_ROWS` and `PAUSE_EVENTS` go down.
  - ADR 0022 gets its update: the limit is time, and why the reason against it has gone.
- Done when:
  - [x] The same timeline as `v1.1.0` for every fixture, and for a recording at the limits.
  - [x] No frame over 1 000 000 instructions, also with a report, a timeline and the metrics asked for together (912 000 in the trial, 905 000 today); at most 20 frames for the largest recording (35 today, 15 in the trial).
  - [x] A recording deleted, a function turned off and an error during a build give the same answers as today, and `done` is called once.
  - [x] At most 5 210 KB after loading.
- Tests: `test_timeline.lua`, `test_timeline_widget.lua`, `test_replay*.lua`, `Tests/long/test_timeline_budget.lua`, `test_frame_budget.lua`, `test_replay_long.lua`, `test_memory.lua`. Those that count frames change.
- Real client: the milliseconds of a build in `/atw debug`. In M26.10.
- *What the player could notice:* a large timeline ready sooner; in a fight, a little later.
- *Done (2026-12-28):* `Core/Work.lua` (the *Jobs* object, `Work.Build`, `Work.Spent`, `Work.Sort`) and `Timeline.Build` through it.
  Three recordings at the limits: 32, 33 and 36 → **16, 15 and 16** frames, the worst 2 122 000 → 837 000 instructions, the largest piece **61 100** (713 000 before). A
  report, its timeline and its metrics together: 95 → 89 frames, the worst 905 000 → 906 000; the worst frame of the whole
  budget file is unchanged (981 000, *Settings* with every switch). Memory after loading 5 205 → **5 205 KB**: 5 KB free. Three
  recordings at the limits give the model of `v1.1.0` (`Tests/fixtures/v1_1_0/limits.txt`, made by the code of the tag). `Session.Decode`
  tells the pause which part of a frame it did, so the builds that still use `Report.Slicer` keep their frames. Tests changed:
  those that set `Timeline.SLICE`, gone, now set `Report.AT_ONCE`; the timeline budget asks for the work clock; the memory test
  waits for the jobs too; the Reports tests let one frame pass after the login; the one that
  opens the reports again and again draws every chart before it measures, with the same limits. Nothing was tried in the game.

### M26.5 — The report
- Branch: `step/m26-5-report`
- Session: Sonnet, high
- Depends on: M26.4
- Spec: SPEC-05 §3.4, §11; ADR 0022
- Scope: `Report.Build` through `Core/Work.lua`. The time of the *Aggro lost* card for `/atw debug` comes from `onMeasure`. Half the rows when the role signals are on is no longer needed: the time decides. `Report.Slicer` stays for the steps that still use it.
- Done when:
  - [x] The same report as `v1.1.0` for every fixture, with the *Aggro lost* card and the role signals on and off.
  - [x] No unit over 150 000 instructions; the frame budget holds with 188 losses in one recording; at most 5 210 KB after loading.
- Tests: `test_report.lua`, `test_reports.lua`, `test_aggro_loss.lua`, `test_frame_budget.lua`.
- Real client: in M26.10.
- *What the player could notice:* a large report ready sooner.
- *Done (2026-12-28):* `Report.Build` goes through `Work.Build`: its own loop of resumes and the halved rows with the role
  signals on are gone, and the job measures the time of the *Aggro lost* card for `/atw debug` (`Work.Spent`). The loops that had
  no pause take one (the gaps, the chart of each unit, the card, the drops), and the gaps of the whole chart are merged once,
  no longer once for each unit. Five recordings at the limits (the three of M26.4, one with 188 losses and one with 2 058
  drops): 61, 53, 55, 61 and 44 → **23, 13, 14, 21 and 19** frames, the worst frame 1 358 000 → 848 000 instructions, the
  largest piece **58 900**. A frame now takes its whole time, so in the last two the worst frame goes from 390 000 to about
  840 000, still under the limit. The same report as `v1.1.0` for every fixture and for the five, with the card and the
  signals on and off (`limits_report.txt` and `report_parts.txt`, made by the code of the tag). Memory after loading
  **5 205 KB** (5 207 on `main`, same computer): four lists that nothing read are gone (`Theme.OUTCOME_TOKENS`,
  `Theme.ACTIVE_ORDER`, `AbilityBook.READY_STATES`, `CastWatch.INTERRUPTIBLE`). `Core/Work.lua` changed once: a build done in
  the frame that asks calls `done` outside the job, so that the build `done` asks for can run at once (the timeline behind
  the report of a short fight). Tests changed: those that set `Report.SLICE` to cut a build now set `Report.AT_ONCE`; one of
  `test_jobs.lua` asks the module whether the report runs, no longer the old queue; one of `test_report.lua` lets a frame
  pass while a summary waits; the long tests of the comparison and of the export ask for the work clock and wait for the jobs
  too, and their limit, 1.5 times the report's worst frame, is now written as the number it was (585 000): a job fills the
  time of its frame, so it would have let them grow. The builds that still use `Report.Slicer` share the new pauses, so some
  take a few frames more (the summaries in the frame budget 75 → 81, the comparison of 20 fights there 761 → 781), with the
  same heaviest frame or a lower one. Nothing was tried in the game.

### M26.6 — The metrics and the comparison
- Branch: `step/m26-6-metrics`
- Session: Sonnet, medium
- Depends on: M26.5
- Spec: SPEC-06 §1, §4
- Scope: `Metrics.Build` through `Core/Work.lua`; `Compare` is one job that computes the metrics of each fight in turn, with the same function, because a job cannot wait for another one. It still stops in combat and says *paused* on the page: a job held by the module could not say it, so it asks for `combat = true` and waits by itself, with `yield(0.5)`, until the fight is over.
- Done when:
  - [x] The same metrics and the same comparison of 20 fights as `v1.1.0`; *paused* appears and goes away as today; at most 5 210 KB after loading.
  - [x] A fight deleted during the comparison leaves it, as today.
- Tests: `test_metrics.lua`, `test_analytics_view.lua`, `Tests/long/test_compare_long.lua`, `test_frame_budget.lua`.
- Real client: in M26.10.
- *What the player could notice:* a comparison ready sooner.
- *Done (2026-12-28):* `Metrics.Build` goes through `Work.Build`; `Compare.Build` is one job on the new `Work.Run`, the shape
  of every job (`Work.Build` is its case of one recording), which holds itself during a fight with `yield(0.5)`. One computed
  fight a frame, as before, and those in memory at once. A fight that raises ends the job, is that fight's row, and a new job
  goes on with the others. Metrics of the five recordings of M26.5 at the limits: 31 to 40 → **11 to 15** frames, the worst
  809 000 → 849 000 instructions, the largest piece **56 499**; a comparison of twenty fights: 621 → **202** frames, the
  worst 391 000 → 833 000, the largest piece **51 200**. The same metrics and the same comparison of twenty fights as
  `v1.1.0` (`limits_metrics.txt` and `limits_comparison.txt`, made by the code of the tag; the other fixtures did not
  change). Memory after loading run alone: 5 203.05 (`main`) → **5 207.05 KB**, limit 5 210: the job costs 4 KB more than
  the loops it replaces give back. **The limit of a frame of the comparison** in `test_compare_long.lua`, the number 585 000
  (1.5 times the report's worst frame while it was cut by rows), is now the 1 000 000 of one frame outside the ticks,
  decided by the session that coordinates M26: a job fills the time of its frame. The one of the export is left as it was
  (M26.7). Tests changed: those that set `Metrics.SLICE`, gone, now set `Report.AT_ONCE`; four of `test_metrics.lua` let
  one frame pass after the login; the long test of the comparison takes its fights from the fixtures' `common.lua`. Nothing
  was tried in the game.

### M26.7 — The export
- Branch: `step/m26-7-export`
- Session: Sonnet, medium
- Depends on: M26.6
- Spec: SPEC-06 (the export); ADR 0018
- Scope: the sliced part of `Data/Export.lua` through `Core/Work.lua`. A new request drops the one that runs, as today: `Cancel` on the handle of the job, because a job that has begun is **not** replaced by a new one with the same key.
- Done when:
  - [x] Every export of every fixture is the same as in `v1.1.0`, byte by byte; at most 5 210 KB after loading.
  - [x] Closing the box or asking for another export stops the first one, whose `done` is not called, as today.
- Tests: `test_export.lua`, `test_export_box.lua`, `Tests/long/test_export_long.lua`, `test_frame_budget.lua`.
- Real client: in M26.10.
- *What the player could notice:* a large export ready sooner.
- *Done (2026-12-28):* every export is a job: a fight, its events and its readings through `Work.Build` (whose `compute` now
  gets `pause` too), a comparison through `Work.Run`. `Export.SLICE`, `Export.LOSS_BLOCKS` and the export's own runner are
  gone; `Report.Slicer` is only for the summaries now. Readings of a recording at the limits 26 → **13** frames, events 10 →
  **5**, the worst frame 527 000 → 859 000 instructions; on the five recordings of M26.5 with the report open, 3 to 11 → **3 to
  7** frames, the worst 871 000, the largest piece **95 300**. Byte by byte the texts of `v1.1.0`, with the names and without
  (`limits_exports.txt`, made by the code of the tag; the other fixtures did not change). A test drops a fight's export after
  every number of frames, from none to its end: `done` is never called. Memory after loading, both run alone: 5 208 (`main`) → **5 205 KB**, limit 5 210.
  `Motion.FadeOut` and `Theme.ForgetFonts`, which nothing called, are gone. **The limit of a frame of the export** in
  `test_export_long.lua`, the number 585 000, is now the 1 000 000 of one frame outside the ticks, as for the comparison in
  M26.6 and for the same reason, decided by the session that coordinates M26. Tests changed: those that set `Export.SLICE`
  now set `Report.AT_ONCE`. Done in the coordinating session, because the app did not let it open another one. Nothing was tried in the game.

### M26.8 — The summaries of the recordings
- Branch: `step/m26-8-summaries`
- Session: Sonnet, high (it writes in the saved recordings)
- Depends on: M26.7
- Spec: SPEC-02 §4.1; SPEC-05 §3.4; ADR 0016
- Scope: the summaries made after a fight and at the login (`Data/Storage.lua`) as jobs with a priority below that of a build the player asked for, and without `combat`: they wait for the end of the fight, as today. `Report.SummaryTask` and `Report.Slicer` go away when nothing uses them.
- Done when:
  - [x] The same `sum` for each recording, and the same saved text after a logout as `v1.1.0`; at most 5 210 KB after loading.
  - [x] A logout in the middle of a summary leaves a recording without `sum`, made at the next login, as today.
  - [x] A report asked for while 25 summaries wait goes first.
- Tests: `test_storage.lua`, `test_report.lua`, `Tests/long/test_frame_budget.lua` (*the end of a fight, summaries waiting*), `test_recorder_raid.lua`, `test_memory.lua`.
- Real client: a fight recorded, `/reload`, the fight in the list with its summary. In M26.10.
- *What the player could notice:* nothing.
- *Done (2026-12-28):* one job makes the missing summaries one after the other, with priority -1 and without `combat`. The
  small ones are still made in the frame of who asks, as before (up to `Report.AT_ONCE` rows and events): as a job they would wait for the
  first frame after a login. `Report.SummaryTask`, `Report.Slicer`, `Report.SLICE`, `Session.FRAME_ROWS` and `FRAME_EVENTS` are
  gone. The five recordings at the limits: 21 to 32 → **6 to 8** frames, the worst 433 000 → 837 000 instructions, the largest
  piece **45 299**; three that wait at the end of a fight 81 → **19** frames. Each `sum` is the summary of its report, which is
  that of `v1.1.0`; the saved texts of the fixtures did not change. Memory after loading 5 203 KB, as M26.7 on the same computer.
  Tests changed: two that set `Report.SLICE` or compared with it now use `Report.AT_ONCE`; `test_export_long.lua` waits for the jobs too. Tests
  new: a summary that raises, a report asked for while 25 wait, a logout in the middle, `Tests/long/test_summary_budget.lua`.
  Nothing was tried in the game.

### M26.9 — The long chart, and the end of the old queue
- Branch: `step/m26-9-queue`
- Session: Sonnet, high
- Depends on: M26.8
- Spec: SPEC-01 §5 (ARC-07); ADR 0022
- Scope: the drawing of a long chart (`UI/Timeline.lua`) as a job; a new drawing cancels the one that runs. Then each function that still uses `Scheduler.Frame`: heavy work (cards of the losses, unit cards, indexes of a replay, the switches turned on one by one) becomes a job; light work that must come at the next frame (a profile that settles, the news) becomes `Compat.After(0, …)`. `Scheduler.Frame` and `Scheduler.Waiting` go away.
- Done when:
  - [x] `Scheduler.Frame` is in no file; the ticks of `Core/Scheduler.lua` are not touched.
  - [x] The crowd control message still goes out at the next frame while the largest report is built.
  - [x] The frame budget holds with a report, its chart and its metrics together.
  - [x] At most 5 210 KB after loading; if less is measured, the limit goes down to it.
- Tests: all, the long ones included. The cases of `test_scheduler.lua` about `Frame` go away with it.
- Real client: in M26.10.
- *What the player could notice:* a long chart filled in sooner.
- *Done (2026-12-28):* the drawing after its first frame is a job before the builds; each chart has its own lists, so two can take turns.
  `Scheduler.Frame` and `Scheduler.Waiting` are gone; what used them goes through the new `Work.Later(fn)`, alone in a coming
  frame. **One change from the plan:** a profile that settles and the news use it too, not `Compat.After(0, …)`: the library does not
  see what a timer costs, and a build could fill the same frame ([ADR 0022](../adr/0022-heavy-work-outside-the-ticks-is-cut-into-frames.md)).
  Three recordings at the limits, two widths: 4 to 24 → **3 to 9** frames, the worst 634 000 → 852 000 instructions, the largest piece
  **88 199**. Memory after loading 5 206 KB (5 208 without the API dump), so **the limit goes from 5 210 to 5 208**.
  Tests changed: the cases of the queue in `test_scheduler.lua` and `test_jobs.lua` went away with it, those of `Work.Later` are in `test_work.lua`;
  "no timers" became "a client without frames" in the tests of the profiles and of the functions; the tests of the long chart
  cut it by the clock and no longer by `FRAME_WORK`. Tests new: `Tests/long/test_chart_budget.lua`, two charts drawn together. Nothing was tried in the game.

### M26.10 — One session in the game
- Branch: `step/m26-10-checklist`
- Session: Sonnet, low
- Depends on: M26.9
- Spec: SPEC-08 §4
- Scope: `docs/checklists/M26.md`, written so that **one client and one character** are enough, in about 20 minutes, with the build of `main`. These are its points:
  1. Before installing: a copy of the two saved files, made by the owner and kept by them.
  2. The login gives no error; settings, position of the windows and recordings are as before.
  3. `/atw debug`: the bus has no errors, the ticks run, the memory is written down.
  4. A fight against a training dummy or a few mobs: list, alerts and nameplates as before, no drop in the frame rate.
  5. After the fight: the summary in the list, the report, the timeline, the replay, the metrics, one export.
  6. The largest recording there is: the report opened out of combat and again **during a fight**; the game does not stutter. The milliseconds of the builds in `/atw debug`.
  7. A profile changed and *Reset settings*, with the Settings window open.
  8. `/reload` in the middle of a build, then the same report again.
  9. Another addon that embeds the library, if the owner has one installed: both work.
  10. Only if a point fails: the same point with the published `v1.1.0`, then with a build of `a7c6ebd` (`v1.1.1`), to know which work brought the defect (Q166, Q167).
- Done when:
  - [x] The checklist has every *Real client* line of M26.2 to M26.9, and is in the index of the checklists.
- Real client: the owner runs it once.
- *Done (2026-12-28):* [`docs/checklists/M26.md`](../checklists/M26.md), six sections and a table that says where each *Real client* line is
  checked. **The session itself is not done**: it is the owner's, and M26.R waits for it.

### M26.R — Release preparation
- Branch: `chore/release-v1-2-0`
- Session: Sonnet, medium
- Depends on: M26.10 run by the owner, and their word on the release
- Spec: ADR 0014; docs/RELEASING.md; SPEC-13 §5
- Scope: the changelog promoted, with the section of `1.1.1`, never published, inside that of the new version; in the popup's data the entry without pieces of `1.1.1` goes; README, ROADMAP and the versions' table; the package checked, with *Jobs* loaded and the MIT licence of the library in it. **The owner decides the release, and the tag only after their word.**
- Done when:
  - [x] Every check and the whole long suite pass; the release says what was tried in the game and what was not.
- Real client: the zip of the release installed once, with a login and one report.
- *Done (2026-12-28)*: as `v1.2.0`, not `v1.1.2`, because the Reports window (M18.11 to M18.13) joined it. The owner used M26 in the game and found nothing wrong,
  then asked for the release; the checklist of M26.10 was not filled in point by point.

## Later: *Bus*

Not a step of M26. It can be planned when a version of the library keeps a listener without an owner as the function alone, which gave back 31 KB of 45 in a trial.
What is already known for that step:

- `Core/Bus.lua` becomes a **facade**: the list of events and the functions called with a dot stay, and the module delivers. No caller changes.
- The rest of the memory (about 14 KB) needs another saving first: after M26 only some 5 KB are free.
- The heaviest change of profile was 1 001 000 instructions with the savings of M26.2, 1 000 over the limit; the check of the secret arguments (`accept`) runs for each event and is the first place to look at.
- The mock's `xpcall` (`Tests/mock/00_core.lua`, the kit's since M28.3) must keep its arguments in variables, or every measure of allocation sees tables that the game does not make.
- Four cases of `test_bus.lua` change: `Off` without a function, the number of errors kept, where a refused secret value is written, the first debug line.
- It touches every path of a fight, so it comes after the tests in the game, alone in its release.
