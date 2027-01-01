# 0039. Of azeroth-lib only Jobs is taken now

- Status: Accepted; built by [M26](../roadmap/M26-azeroth-lib.md) (*Jobs* is embedded since M26.3; every build is a job since M26.8 and the long chart since M26.9, which removed `Scheduler.Frame`). Applies [ADR 0038](0038-shared-code-comes-from-azeroth-lib-and-the-kit.md) and makes its point 6 precise. M26.4 amends points 1 and 2 of [ADR 0022](0022-heavy-work-outside-the-ticks-is-cut-into-frames.md)
- Date: 2026-12-27

## Context

`azeroth-lib` `v0.5.0` has eight independent LibStub modules: *Bus*, *Comm*, *Timers*, *Safe*, *Client*, *Report*, *Store* and *Jobs*. The owner wants the released addons to adopt it, Threatwarden first. ADR 0038 says that our own code stays until its replacement is ready, and that only what the addon uses is embedded. This ADR says which modules those are.

Every module was compared with the code it would replace, on `main` at `Release: v1.1.1`. Some were tried in a copy outside the repository, with the mock client. A module is taken only when a player or whoever maintains the addon gains something.

Four limits decide most of it, and none of them is raised:

- **Memory after loading**: 5 207 to 5 209 KB now. `Tests/long/test_memory.lua` allows 5 210, so 1 to 3 KB are free. The ceiling of the budget is 5 400.
- **The ticks**: a tick of the monitor takes at most 220 000 Lua instructions and allocates almost nothing (SPEC-01 §5.1).
- **One frame outside the ticks**: at most 1 000 000 instructions (SPEC-08 §8). The 40 plates have their own limits: 440 000 for a second of drawing, and 440 000 to turn them on.
- **Saved data**: a file of the last released version must give the same result.

What each module costs in memory, and what the code it replaces can give back:

| Module | Only loaded | Given back | Result |
|---|---|---|---|
| *Bus* | +19 KB | in the trial nothing in the end: each of the 240 listeners costs more | **+45 KB**, measured |
| *Jobs* | +32 KB | nothing: moving the queue and the timeline added 3 KB | **+35 KB**, measured |
| *Timers* | +26 KB | at most 13 KB, all of `Core/Scheduler.lua` | at least +13 KB |
| *Safe* | +16 KB | almost nothing, the wrappers stay | about +16 KB |
| *Client* | +40 KB | two small functions | about +40 KB |
| *Report* | +67 KB | at most 37 KB, all of `Core/Diagnostics.lua` | at least +30 KB |
| *Store* | +27 KB | about 170 lines of `Core/Config.lua`, by the library's own estimate | not measured |

**No module fits as things are.** Three savings in our own tables were tried, and they give 37 KB with nothing changed for the player:

- the memo of the depths in `Core/Config.lua:887`, used only while the rules are sorted, is emptied after it (20 KB);
- a path of one name is not split into a table in `Core/Compat.lua:39` (8 KB). It is also less work: turning on 40 plates goes from 438 100 to 418 700 instructions;
- the names of the plates and the words of the reasons, written again in up to five files of `Data/`, are one table each (about 7 KB).

With them *Jobs* fits: **5 205 KB**. *Bus* does not fit beside it (5 250 KB).

## Decision

| Module | Taken | Reason in one line |
|---|---|---|
| *Jobs* | **yes, for the long builds** | a large report is ready in fewer frames, one limit covers all the work of a frame, and it fits after the savings |
| *Bus* | **not at `v0.5.0`** | 45 KB for no gain a player can see, and one frame over its limit |
| *Timers* | no | it asks the client for a new timer at every pass of a tick; the delays gain too little |
| *Safe* | no | `Core/Compat.lua` already does it, and does more; nothing would go away |
| *Client* | no | the addon saves no player and no guild; two small functions would be replaced by 40 KB |
| *Report* | no | our report has more in it, its privacy is tested, and all of our file weighs less than the module |
| *Store* | no | our loader already has the same guarantees; the library's own ADR 0010 says so |
| *Comm* | no | no network ([ADR 0001](0001-local-only-addon-no-network.md)) |

So the adoption makes sense here for **one module of eight**. The other seven would cost memory that the addon does not have, for nothing a player or a maintainer would miss.

1. **Room first.** The three savings come in a step of their own, before the library.
2. **Jobs.** The builds of the report, the timeline, the metrics, the comparison, the export, the summaries and the long chart run as jobs. `Scheduler.Frame`, the queue of one function per frame, goes away at the end. The one chat message about a crowd control and the retry of the plates must not wait behind a report, so they become a plain timer of the next frame.
3. **What runs in combat is not touched by the library**: the ticks and `Core/Scheduler.lua` that drives them, the events, the alerts, the plates. A regression in a fight cannot come from it.
4. **The libraries live in the main folder only**, in `AzerothThreatwarden/Libs/AzerothLib`, loaded by `embeds.xml` after Ace3. Plateswarden, Vigilwarden and the news folder load after it and use the core's objects through the private table they already receive. They embed nothing, and `tools/check_addon.py` goes on refusing a `Libs/` in them. The news folder is loaded on demand, when everything is already there.
5. **Only the module we use is loaded.** The packager can only take a whole repository, so the files of the other seven, *Comm* included, are in the zip (the eight together are 172 KB of Lua) and never run. This makes point 6 of ADR 0038 precise: *Comm* is **never loaded**, and a test checks that LibStub does not know it.
6. **No limit is raised**, of memory, work or allocation.
   *M26.2 (2026-12-27):* one share changed, by the owner's decision. A tick of the mobs with `timetopull` on may cost 8.5 % more than
   with it off, was 8 % (SPEC-07 §8.10): the savings made both cheaper by the same amount, so the same extra cost became 8.1 %.

## What was found, module by module

### Bus

- **Would replace** the delivery half of `AzerothThreatwarden/Core/Bus.lua:111-216`. A *facade* would keep the list of events and the functions called with a dot, so about 58 `Emit` and 238 `On` in the four folders would stay as they are.
- **Memory:** +45 KB in the trial. The module keeps a table of about 130 bytes for each listener; ours keeps the function alone.
- **Work:** 0.2 % more in a tick of the monitor (raid of 40, 5 readings a second), no allocation. But the heaviest change of profile goes from 956 000 to 1 006 000 instructions, and turning on 40 plates from 438 100 to 443 500: both over their limits. With our savings the second fits (424 000) and the first is still over (1 001 000).
- **Differs:** a refused secret argument leaves nothing in `Bus.errors`; `Off(event)` without a function removes nothing; `MAX_ERRORS` is not a field; the first debug line has other words.
- **Tests:** the mock's `xpcall` makes a table and a function at each call, so the budgets saw 2.3 to 6.2 KB per tick that the client does not make. It must keep the arguments in variables first.
- **Looked at again** when a version of the library keeps a listener without an owner as the function alone: a trial of that gave back 31 KB. It is the easiest module to take after that, and the step is described in [M26](../roadmap/M26-azeroth-lib.md#later-bus).

### Jobs

- **Replaces** six coroutines driven by hand, with the same loop written each time: `Data/Report.lua:672-735`, `Data/Timeline.lua:716-759`, `Data/Metrics.lua:533-577`, `Data/Export.lua:1031-1047`, `Data/Storage.lua:374-444`, `UI/Timeline.lua:1397-1417`, with `Data/Compare.lua:380` and the queue in `Core/Scheduler.lua:138-168`.
- **Measured with a trial of the timeline** at the limits of a recording (30 000 rows), with a test clock where 200 000 instructions are 1 ms: **15 frames instead of 35**, and about 1 % more work in total. The worst frame was 1 186 000 instructions, because one piece of 713 000, after the recording is decoded, has no pause inside. It must be cut.
- **Limits with the savings:** memory 5 205 KB; the heaviest change of profile 952 000 instructions (956 000 today); a second of 40 plates 372 100 (390 575 today).
- **In between:** while some builds are jobs and others still use the old queue, the queue runs as one job. In the trial a report with its timeline and metrics, a comparison of 20 fights, the exports and the close of a fight then stayed at 913 000 instructions a frame or less (905 000 today).
- **Differs:** the limit is time (4 ms for each frame, 1 ms in combat), shared by every addon that uses the module, and no longer a number of rows. A build started in combat goes on more slowly; without `combat = true` it waits for the end of the fight.
- **In the addon (M26.3, 2026-12-28):** 5 205 KB after loading (5 172 after M26.2), so 5 KB are free. The queue of
  `Scheduler.Frame` runs in one job: the frames of work are the same as before, the worst of each within 1 000 instructions.
- **The timeline (M26.4, 2026-12-28):** the shape of every build is in `Core/Work.lua`. 15 or 16 frames instead of 32 to 36 for
  recordings at the limits, no piece over 62 000 instructions, and still 5 205 KB after loading.
- **The report (M26.5, 2026-12-28):** 13 to 23 frames instead of 44 to 61 for recordings at the limits, no piece over
  59 000 instructions, and 5 205 KB after loading.
- **Risk:** what 4 ms are worth in the game has never been measured. ADR 0022 refused a time limit because offline tests could not repeat it. A clock that counts instructions removes that reason.

### Timers

- **Would replace** the ticks of `Core/Scheduler.lua:57-133` and about 30 single delays (`Compat.After`), about ten of which carry a number by hand to know whether they are still wanted (for example `UI/CoachStrip.lua:501`, `UI/Settings.lua:613`, `UI/Reports.lua:634`).
- **Measured:** a repetition of the module is a chain of single timers: 301 timers asked to the client for 300 passes, where our ticker is one object for the whole fight. This breaks ARC-06, *a tick allocates nothing*, on ticks of up to 10 times a second.
- For the delays alone it would remove some thirty lines and add 26 KB.
- **Looked at again** if the module gains a repetition on one client object: then the ticks and the delays could move together.

### Safe

- **Would replace** `Core/Compat.lua:39-130` (`Resolve`, `IsSecret`, `Readable`, `Call`). About 22 files use them, and the file has 99 guarded calls written by hand, most with an answer of their own.
- `Safe.IsSecret` is as fast as ours (69 instructions against 87), so the hot paths are not the reason. Compat also knows the state *restricted*, which the module does not have, and it asks `issecrettable`, which the module leaves out on purpose. The wrappers would stay, over another function.

### Client

- **Would replace** `Compat.PlayerNames` and `RealmNames` (`Core/Compat.lua:781-800`). They only give the names that the report must hide. There is no key of a character or of a guild to make the same everywhere.

### Report

- **Would replace** the list of errors, the cleaning and the hiding of names in `Core/Diagnostics.lua:62-300`. The sections, the counters of blocked actions and the window would stay ours.
- The report a player copies would change its words, and `CleanError` runs also during ticks, where it is tested for allocation. The module weighs 67 KB and all of our file 37 KB, so it can never pay for itself.

### Store

- **Would replace** `Core/Config.lua:778-1186`. Our loader already migrates on a copy, keeps damaged tables aside and does not write over the data of a newer version. The saved data are what a player cannot get back: moving them for no gain is only risk.
- **Looked at again** when account schema 10 is needed.

## Alternatives considered

- **All seven modules.** 5 432 KB after loading, over even the ceiling.
- **A higher memory limit.** It was the first proposal of this plan. The limit is there so that the addon does not grow a little at each step, and it is not raised.
- **Bus first, as the smallest module.** It does not fit, and it touches every path of a fight.
- **Reports, replay and export in a folder loaded on demand**, like the news. It would free hundreds of KB, but it changes how the addon is made and does not belong to this work.
- **Jobs under `Scheduler.Frame`, with no change in the builds.** One function per frame would remain, so nothing would be gained. It is only the way between the steps.
- **Nothing at all.** Possible: the three savings are good without the library too. *Jobs* is worth it because large reports come sooner and because no work of a frame depends any more on a number of rows chosen offline.

## Consequences

- Positive: a shared part is proved in a released addon; large reports come sooner; the same loop written six times becomes one; the plates cost a little less.
- Negative: after M26 the memory has again only some 5 KB free, and each step must stay inside them; the tests need a clock that counts instructions.
- Six modules, *Bus* included, get **no proof in a released addon** from Threatwarden, and neither does *Comm*. The next addon that takes them is their first.
- The newest copy of a module embedded by any addon is the one that runs, so a later release of another addon can change ours. The tag fixes only what we ship.
- Not verified in the game: nothing of this has run there with Threatwarden.

## Update (2027-01-01): `v0.7.1`, and the limit of the memory goes up

The owner's rule in azeroth-lib: every release of the library goes into every addon that embeds it. Between `v0.5.0` and `v0.7.1` *Jobs*
gained a limit for one addon and groups of jobs, which Threatwarden does not use, and it no longer looks at the waiting jobs in the
frames where none may run, such as those of a fight. Still only *Jobs* is loaded.

It weighs 11 KB more: 5 221 KB after loading, 5 210 before. That is over the limit of 5 218, so the owner was asked, and chose to **raise
the limit** of `Tests/long/test_memory.lua` to **5 225** rather than free memory first or stay at `v0.5.0`. This changes point 6 for this
one limit only; the ceiling of 5 400 and the limits of work and allocation are the same.

The same day the tag went to `v1.0.0`, the final version: its modules are the same files as in `v0.7.1`, so memory and limits do not change.
