# 0010. Offline tests with lupa and a mock client; long tests apart

- Status: Accepted
- Date: 2026-11-25 (the approach of Azeroth Accord, ADR 0016 there)

## Context

The addon runs only inside WoW Forever, which cannot start in continuous integration, and the owner cannot test in the
client for every step. Most of the logic (threat model, states, rules, recorder, storage, metrics, replay) does not
depend on graphics.

## Decision

1. **Runner** `Tests/run_tests.py` with `lupa.lua51` (pinned `lupa==2.8`, Lua 5.1 like the client): it loads the real
   embedded libraries and the addon files in TOC order, each with the addon name and a private namespace table.
2. **Mock client** in `Tests/mock/`, one area per file (frames and events, a controllable clock and timers, units and
   groups, the threat API with scripted fights, **secret values** and `nil` answers, combat state), each file citing
   the dump entries it imitates.
3. **`/reload` simulation** that serializes and restores the SavedVariables declared in the TOC.
4. **Fight scripts** in `Tests/lib/`: a small language for scripted pulls (who does what threat, when the tank dies,
   when a mob disappears or changes GUID), so states, alerts and recordings are tested against known answers.
5. **Long tests** (`Tests/run_tests.py --long`, workflow `Long tests`): a 40-player raid with many mobs for hours,
   storage near its limit, reloads in combat; CI runs only the quick tests.
6. Every step adds tests for what it builds; no change without tests. The harness starts as a copy of Azeroth Accord's
   ([ADR 0012](0012-reuse-accord-and-unspoken-foundations.md)).

## Consequences

- Positive: fast tests in CI; the logic is proven on scripted fights with known answers.
- Negative: a green test shows that the code agrees with our assumptions about the client, not that the client agrees:
  the M0 probe and the in-game check of each milestone stay necessary.

## Update (2026-12-26): one process for each test file, several at a time

The suite had grown to about 5 000 tests, each on a client built from nothing (about 0.3 s of processor), on one core: with no
workflow that runs them ([ADR 0006](0006-git-flow-and-automated-shipping.md)) every publication waits for it on the owner's
computer. Now:

1. `Tests/run_tests.py` runs the test files on several cores, `--jobs N`, by default all but one. Every file gets a **new process and
   a new Lua state**, not a worker that already ran other files: what a file measures (memory, allocations, instructions) cannot depend on the
   number of jobs or on who ran before. A new process costs about 0.3 s, one test. `--jobs 1` is the run of before, every
   file in one Lua state; so is a filter that leaves one file, with that file alone.
2. **Silence is never a pass.** The runner loads every file first and counts its tests; a process that crashes, is killed, says nothing for an
   hour or answers for another number of tests is a failure that names the file. `Tests/check_runner.py`, a test of the suite,
   runs the runner on a failing, a broken and a silent file.
3. The processes run below normal priority, so that a game stays playable; on a computer that is already full they therefore wait for the others.
   None outlives the run: Ctrl+C stops them, and each ends by itself when its parent is gone.
4. The part that knows nothing about this addon is `Tests/parallel.py`, for the shared kit when it exists.

Measured on the owner's 4-core computer with no other suite running: **16 minutes instead of 41** for the short suite (3 jobs against 1), with the
same 5 013 names, results and output lines. The measures of 57 of the 61 tests that take one are the same to the byte; the other four are in
[SPEC-08 §8](../specs/SPEC-08-quality-probe-release.md).

One test did depend on what ran before it: the memory after loading measured 5 227 KB when its client was the first of the Lua state and 5 206 after any
other, also with the runner of before. The difference is two lists of the harness, not of the addon; the harness now never measures the first
client of a state (`H.boot`), and `Tests/test_memory_order.lua` checks it.

Rejected: threads (the Lua states would share one process and one crash), workers that run many files (the measures would depend on the
distribution), `ship_step.py` skipping tests (the owner's decision, not made). No limit of a test changed.

## Update (2026-12-26): no workflow runs the tests

The workflows *CI* and *Long tests* are removed ([ADR 0006](0006-git-flow-and-automated-shipping.md)). The quick tests run on the maintainer's
computer at every publication (`tools/ship_step.py`); the long ones of point 5 only when somebody starts them with `--long`.

## Update (2026-12-28, M26.3): coroutines are counted, and a work clock

A library may keep `coroutine.create` and `coroutine.resume` for itself when it loads (*Jobs* of `azeroth-lib` does,
[ADR 0039](0039-only-jobs-of-azeroth-lib-is-taken-now.md)), so that the count of `T.instructions` would miss the work
inside its jobs. Now the harness gives every coroutine of the game its hook **when it is made**, before the libraries
load, and `T.instructions` sets that of the ones made before it too.

A test can also ask for the **work clock** (`before_boot(function(M) M.WorkClock() end)`): `debugprofilestop` then adds the
work done to the time of the mock, **200 000 Lua instructions for 1 ms** (as `T.instructions` counts them: its hook's own,
4 in 100, among them), so that a job is cut by its work and in the same places at every run. The clock only reads the count. It is not the default, because other tests read the clock as the
game's time; the tests that measure the frames of long work ask for it. `Tests/test_jobs.lua` tests both.

*2026-12-31*: the quick tests no longer run at every publication: `tools/ship_step.py` runs them only when the owner says
yes ([ADR 0006](0006-git-flow-and-automated-shipping.md)).

## Update (2027-01-02, M28.3): the mock client is the kit's, with our domains on top

The common part of the mock client (the Lua of the client, secrets, clock, timers, frames, textures, fonts, controls, animations,
input) is the one of `azeroth-kit` ([ADR 0038](0038-shared-code-comes-from-azeroth-lib-and-the-kit.md),
[ADR 0044](0044-the-kit-enters-fetched-not-loaded-and-not-shipped.md)): the harness builds it from the fetched copy, which is never
edited here, and our copies of it are deleted. `Tests/mock/` keeps what only this addon needs (threat, units, nameplates, ranges,
spells, tactics, raid frames, pets, combat, taint and secure frames) and, in `00_kit.lua`, `05_threat_secrets.lua`,
`20_widgets.lua` and `40_player.lua`, the places where our tests ask for something else than the kit gives; each says why.

1. The runner stays ours. The kit's runs only `Tests/test_*.lua` and `.py` on its own client in a strict environment: it does not load
   this addon by its TOC, and has no `Tests/long/`, `--long` or `--real-widths`.
2. The addon runs in the plain globals of Lua, where a missing name is nil as in the game. The tables of the client made by the kit and
   its widgets stay strict: a method the client has and the mock does not is an error, not nil.
3. A test asks a widget through its getters, through `Mock.Look(widget)` or through the helpers of `20_widgets.lua`, not by reading
   fields of the mock.
4. The instructions that run in the mock client are not counted, by `T.instructions` and by the work clock: in the game a method of a
   widget is C code and runs no Lua instruction. A budget speaks of the addon and its libraries, and measures the same on either mock.
   With the mock out of the count, each instruction limit was lowered to keep the room it had while the mock was counted.

Where the two clients differ, and what is asked of the kit, is in [M28](../roadmap/M28-the-kit.md).
