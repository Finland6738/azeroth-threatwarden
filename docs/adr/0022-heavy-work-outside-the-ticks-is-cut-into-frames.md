# 0022. Heavy work outside the ticks is cut into frames, one slice per frame

- Status: Accepted (M8.6, before the M0 probe; to verify in the game: P10). Points 1 and 2 amended by M26.4: the limit
  becomes time, one build after the other ([update](#update-2026-12-28-m264-the-limit-is-time))
- Date: 2026-11-29

## Context

SPEC-01 ARC-07 asks for heavy analysis out of combat or split over frames, and SPEC-08 §8 gives the final performance
pass a number: at most 1 000 000 Lua VM instructions in one frame outside the ticks, in the offline measure. The
recordings had grown the work behind a click far past it. The offline counter of the tests did not see it: it did not
count the work done inside coroutines, which is where the report, the timeline, the metrics and the export were already
cut into slices. Counted properly, a click on a recording at the limits cost about 12 million instructions in one frame
(the decoding was never cut), the close of such a recording about 8 million (its summary), a comparison and a replay as
much, a drawing of the chart about 5 million, and a burst of threat events about 2 million.

Several pieces of work can run at the same time: a summary after a fight, a report, the chart of its timeline, the
metrics, a comparison. Each cut to fit a frame on its own still adds up when two of them take the same frame.

## Decision

1. **One queue of slices.** `Scheduler.Frame(fn)` runs one waiting function per frame, in the order asked. Every long
   job goes on through it: builds, summaries, exports, comparisons, the drawing of a long chart, the indexes of a
   replay. Two jobs going on together take turns; none of them adds up with another in a frame.
2. **Everything that grows with a recording can pause.** The decoding and the deep check pause between blocks of rows
   and events; the builders yield every few thousand rows or events (`Report.Slicer`); the chart yields after a number
   of regions; the summary of a large recording is made a slice at a time and waits while the player fights.
3. **Small stays immediate.** A recording of at most `Report.AT_ONCE` rows and events is built in the frame that asks
   for it, as before, and a chart of at most `Timeline.SPREAD` is drawn at once. A larger one does nothing heavy in the
   caller's frame and ends in a frame of its own, free for what shows the result.
4. **What is drawn, once.** A selection in the Reports tab draws the report once; the unit cards of a raid are made
   ahead, a few a frame; a batch of settings (*Reset settings*) repaints the theme and the report once, at its last
   change (`Config.more`); an opened replay keeps its indexes with its model.
5. **Events have a bounded cost.** Past 8 one-unit reads in 100 ms, the threat events ask one full scan instead
   (SPEC-09 Q36).
6. **Measured.** `Tests/long/test_frame_budget.lua` does every action on recordings of every size and fails on a frame
   over the budget; the instruction counter of the tests counts coroutines.

## Alternatives considered

- **A budget per job, each on its own timer.** What the code did for the builders: simpler, but two jobs in one frame
  add up, and the sum depends on what the player happens to do.
- **A time budget per frame (`debugprofilestop`).** It would adapt to the machine, but nothing could be tested offline
  and a yield could fall anywhere; counting rows and regions gives the same cuts everywhere.
- **Decoding only what a view needs.** Less work in total, but another format of reading for every view, for a gain
  nobody can measure before the probe.
- **Keeping the largest recordings smaller.** The limits of a session are the owner's (SPEC-09 Q8).

## Consequences

- Positive: no click, close or opening can take more than a bounded part of a frame, whatever the size of the
  recording; the cost is checked by a test on every size.
- Negative: a long recording appears after a moment (*Building report…*, then the chart filling in): offline about 70
  frames for a report at the limits, about 1 s at 60 frames per second, and a comparison of 20 such fights several
  seconds. Two things asked at once finish later than one. What a frame of these slices takes in the game is P10's to
  say; the constants (`Report.SLICE`, `Session.PAUSE_ROWS`, `Timeline.FRAME_WORK`…) are the places to change.

## Update (2026-11-30, M10.2)

The *Aggro lost* model runs inside the report's own slices (`Report.Slicer`): one `step` per event of its pass, per
loss and per row or state it looks at, with binary searches instead of passes over the whole session for each loss.
`Tests/long/test_frame_budget.lua` builds every report with it on, and a recording at the limit of 30 000 rows with an
aggro loss every 2 s (188 losses): the worst frame is about 870 000 instructions, inside the budget.

## Update (2026-12-14, M24.2)

*Reset settings* grows with every setting added, so its frame has a limit of its own, **880 000** instructions
(`RESET` in `Tests/long/test_frame_budget.lua`, the click of the button included), below the 1 000 000 of every other
frame. It was met without cutting the work into frames: a repaint of the theme looks each colour up once, the Settings
page is drawn once, and the Reports page, for the recording settings, redraws only the use of the store (decision 4 above
said *the theme and the report once*). Deferring the Settings page had broken two checks: a function waiting in
`Scheduler.Frame` takes a turn and delays the one behind it, here the unit cards made ahead for the next report, which
the click then had to make itself.

## Update (2026-12-28, M26.4): the limit is time

*Jobs* of `azeroth-lib` ([ADR 0039](0039-only-jobs-of-azeroth-lib-is-taken-now.md)) gives long work a limit in milliseconds
for each frame: 4, or 1 in a fight, shared by every job of every addon that uses it. This is the time budget refused above,
for a reason that is gone: *nothing could be tested offline*. The tests now have a clock that counts instructions
([ADR 0010](0010-offline-tests-with-lupa-and-a-mock-client.md), `M.WorkClock()`, 200 000 for 1 ms), so a build is cut in the
same places at every run. That a cut can fall anywhere is checked too: a test cuts a build at every pause and compares.

Points 1 and 2 change, for the builds that have become jobs; **the timeline is the first**, the report the second (M26.5,
below), the metrics and the comparison the third (M26.6, below), the export the fourth (M26.7, below), the summaries the fifth
(M26.8, below), the long chart the last (M26.9, below):

1. **One set of jobs in place of the queue of slices.** `Core/Work.lua` holds the addon's one *Jobs* object and the shape of
   every build: is it still wanted, decode, compute, a frame of its own for the result, `done` called once in every case.
   What costs a large part of a frame and is not cut goes through `Work.Later` (M26.9): a job too, so everything shares the
   limit and nothing adds up.
2. **Small units in place of slices.** A build looks at the clock every 100 rows or events (500 while it decodes), and no
   piece between two looks costs over **150 000** instructions, on recordings at the limits that are read, unknown, broken
   at every tick, or of one unit alone. A frame is then the limit and one piece at most, 950 000 instructions offline.
   `table.sort` cannot give way, so a list of over 800 entries goes through `Work.Sort`.

Points 3 to 6 stay. For point 3 the result waits for a frame in which the addon did no other long work, because what shows it
(a chart, a report) can fill a frame alone.

Measured on three recordings at the limits: 15 or 16 frames in place of 32 to 36, the worst 837 000 instructions (2 122 000
before, on the one of one unit alone). A report, its timeline and its
metrics together: 89 frames in place of 95, the worst 906 000 (905 000). In a fight a build takes longer than before: 1 ms
is less than the old slice. What 4 ms are worth in the game is not measured yet (M26.10).

## Update (2026-12-28, M26.5): the report is a job

`Report.Build` goes through `Core/Work.lua`. The rows of a frame are no longer a number (`Report.SLICE` stays for the
summaries), and they are no longer halved with the role signals on: the time decides. Two things had to change under it.
The report's own pass joins the intervals of each unit, and *Aggro lost* looks at every period, band, gap and watched
period for each loss: both now call `step`, so no piece goes unnoticed. The gaps that every unit shares are joined once
and no longer once for each unit.

Measured on the recordings at the limits (raid, broken at every tick, one unit alone, 188 losses, 2 058 drops): 13 to 23
frames in place of 44 to 61, the worst 848 000 instructions (1 358 000 before, over the budget of this ADR, on the one
broken at every tick), the largest piece 58 900. The report is the same as `v1.1.0`, with the card and the role signals
on and off.

## Update (2026-12-28, M26.6): the metrics and the comparison are jobs

`Metrics.Build` goes through `Core/Work.lua`. A comparison is **one** job of its own, because a job cannot wait for another
one: it computes the metrics of each fight in turn with `Metrics.Compute`, one computed fight a frame. So the shape every
job has is now `Work.Run` (the work, when the job holds itself, why it no longer matters, `done`), and `Work.Build` is the
case of one recording. The comparison holds itself during a fight, and asks again every half second: it stops in the
middle of a recording too, no longer only between two. A fight that raises ends the job, is that fight's row, and a new
job goes on with the others. A frame of the comparison may cost what any frame outside the ticks may (1 000 000); the
number it had while it was cut by rows (1.5 times the worst frame of a report) is no measure for a job.

Measured: the metrics of the five recordings at the limits of M26.5, 11 to 15 frames in place of 31 to 40, the largest
piece 56 499; a comparison of twenty fights at the row limit, 202 frames in place of 621, the worst 833 000 (391 000),
the largest piece 51 200. The same results as `v1.1.0` for both.

## Update (2026-12-28, M26.7): the export is a job

Every export goes through `Core/Work.lua`: a fight, its events and its readings through `Work.Build`, on the recording's
decoding that the report has already made; a comparison through `Work.Run`, on the result it is given. A fight still asks
for the report and the metrics first, each a job of its module. The rows and the *Aggro lost* blocks of a frame are no
longer numbers (`Export.SLICE`, `Export.LOSS_BLOCKS`): a row is a `step`, a block is a look at the clock. A new export, or
the box that closes, cancels the job that runs, and its `done` is not called. A frame of the export may cost what any
frame outside the ticks may (1 000 000), as for the comparison and for the same reason.

Measured on the five recordings at the limits: 3 to 7 frames for each export with the report open, in place of 3 to 11,
the worst 871 000 instructions (699 000), the largest piece 95 300, the join of the text included; a recording not decoded
yet, 13 frames in place of 26 for its readings and 5 in place of 10 for its events. Every text is byte by byte that of
`v1.1.0`, with the names and without.

## Update (2026-12-28, M26.8): the summaries are a job

The summaries of the list of recordings are one job, that makes those that are missing one after the other. Its priority is
below every build the player asked for, and it does not ask for `combat`: the library holds it during a fight, where the
module had to stop and start its slices by itself. The small ones stay as they were, up to `Report.AT_ONCE` rows and events
in the frame of who asks (the close, the load, the end of a fight): a job does nothing before the first frame of the
client, and a recording closed just before a logout would lose its summary until the next login. A recording that raises or
is deleted meanwhile ends the job, and a new one goes on with the others. `Report.SummaryTask`, `Report.Slicer`,
`Report.SLICE` and the parts of a frame that the decoding told its pause are gone with the last build that used them.

Measured on the five recordings at the limits: 6 to 8 frames in place of 21 to 32, the worst 837 000 instructions (433 000),
the largest piece 45 299. Three of them that wait at the end of a fight: 19 frames in place of 81.

## Update (2026-12-28, M26.9): the long chart is a job, and the old queue is gone

What the frame that asks does is as before: the size, the pointer's area, the cursor, the selection and the legend. The rest
is a job before the builds, and a new drawing cancels the one that runs. It looks at the clock once every 100 regions or
steps of a loop, `Timeline.View` included. Looking at every column was tried and is worse: the library gives way when the
clock says the same time 50 times in a frame, so frames ended almost empty. The lists that a drawing fills are now each
chart's own, because two charts can take turns.

`Scheduler.Frame` is gone. Its callers cost a large part of a frame and are not cut (a page drawn again up to 932 000
instructions, a profile, the switches one by one, the cards made ahead, the indexes of a replay): they use `Work.Later(fn)`,
a job before the builds that waits for a frame where the addon did no other long work. The plan of M26 wanted a plain timer
(`Compat.After(0, …)`) for a profile that settles and for the news. It is not used: the library does not see what a timer
costs, so a build could fill the same frame. The two messages of a fight keep their timer (M26.3).

Measured on three recordings at the limits, in a window of 700 pixels and in one of 1 800: 3 to 9 frames in place of 4 to 24,
the worst 852 000 instructions (634 000), the largest piece 88 199. The regions are the same wherever the drawing is cut.
