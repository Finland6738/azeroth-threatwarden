# M29 — The refactor

**Goal:** the files and the functions that are too long to change safely become smaller, and the player notices nothing.

**Group 1 is finished** (M29.2 to M29.4, 2027-01-02, the owner's yes of Q174), not tried in the game; group 2 was opened by the owner on 2027-01-02, with round 2 of M28 (Q176), and is not started; group 3 waits. Group 2 goes along with round 2 of the
[kit](M28-the-kit.md#round-2), group 3 after the owner's test in the game.

**Exit criterion:** every step below is done or dropped with its reason written here; same public names, same saved data, same results; no limit of work or
memory raised by this milestone.

## What was measured

On 2027-01-01, on `main` after M28.1. Texts and libraries are not counted.

- 120 Lua files, 60 115 lines: 40 921 in the core, 12 335 in the folder of the reports, the rest in the other four.
- 24 files pass 800 lines. The longest: `Core/Compat.lua` 3 169, `UI/Settings.lua` 2 253, `UI/ThreatList.lua` 1 714, `Data/MobTracker.lua` 1 642, `UI/Timeline.lua` of the
  reports 1 580, `Core/Config.lua` 1 447, `UI/Reports.lua` 1 385, `UI/Window.lua` 1 371, `Data/PlateThreat.lua` 1 362.
- 27 functions pass 80 lines. Seven are in code that M28 deletes; eleven are in the steps below; nine stay as they are ([why](#refused)).
- `Compat` is named by 84 other files and `Config` by 60. Of the 301 commits on `main`, 51 touched Settings, 48 Compat, 45 Config.
- **Memory: 4 230 KB after loading, the limit is 4 233. Three are free.**

What decided the plan: the three files changed most often are also among the longest, and splitting two of them costs memory that is not there. So the
first step makes room.

## The memory

Measured by splitting copies of the two files outside the repository, without changing a line of their functions. Each split loaded and gave the same public names.

| Trial | KB after loading |
|---|---|
| Compat in 6, 8 or 11 files | 2.9, 3.7 or 4.6 more |
| Config in 2, 3 or 4 files | 0.0, 1.0 or 1.7 more |
| One more small function, about 8 lines | 0.7 more |
| The 28 one-line readers of a unit made by a few shared functions (M29.2) | **4.1 less** |

- So group 1 was to end at about 4 231 KB: 4.1 less, then 3.7 and 1.0 more. Measured: 3.36 less, then 4.04 and 1.03 more.
  Without M29.2 it would not fit.
- The helpers shared by the parts of a file pass through one private table, which the last part removes. Kept, it costs 1 to 4 KB more.
- After the kit about 70 KB are free, and frames drawn at the login are not counted in them. Group 2 may not use them: a step in the core ends at or below the
  limit it finds. The split of the Settings is the one at risk: 1 to 3 KB more, an estimate, to be paid by the duplicates it removes.
- The folder of the reports costs nothing at the login.
- **How a step measures it:** `Tests/long/test_memory.lua` before and after, both numbers in the pull request. Over the limit, the step finds room or stops.

## Patterns

**Already here** (each one read in the code): *observer*, `Core/Bus.lua`; *adapter*, `Core/Compat.lua` over the game's API; *template method*, the long
builds of `Core/Work.lua`; *registry*, `Settings.AddPage`; *lazy loading behind one door*, `Data/ReportsDoor.lua`; *rules as data*, `Data/CoachRules.lua` and the value rules of
`Core/Config.lua`; *frozen copy*, `Data/LastFight.lua`; *reuse of objects*, the slots of the plates; *methods in a table
copied on the frame*, `ThreatList` and three others.

**Added, each for one problem:**

| Pattern | The problem it solves | Step |
|---|---|---|
| Functions made by a function | 28 readers of a unit that differ only by the name of the API and weigh 4 KB | M29.2 |
| Facade | two files read by 84 and 60 others: they are split, and no reader changes | M29.3, M29.4 |
| Registry of the cards | the Settings keep two hand-written lists, one to build the cards and one to refresh them, and the second finds out whether a card exists from one of its fields | M29.5 |
| Methods in a table, as `ThreatList` does | `Reports.Build` holds about fifteen functions inside itself, in 433 lines | M29.8 |

**Considered and refused:** classes and inheritance, a layer between data and views, injected dependencies, a state machine for the threat states, undo commands, a shared "units in
turn" for the two readers of threat. Each would add code or calls in a tick and remove none.

## The steps

Every step is one pull request that can be reverted alone. **For all of them:**

- *Same results:* the old file and the new one run beside each other in the mock client on the same input (fixtures, generated fights, the cases of the existing tests) and
  are compared: values, calls, order of the events, regions drawn. The comparison stays out of the repository, as in M18.10.
- *Saved data:* not touched. `Tests/test_fixtures_v1_1_0.lua` passes unchanged where saved data are read.
- *Tests:* only the files named. A file that reads the source of another is the only one that may change, and only for the path.
- *The player could notice:* nothing. *Real client:* open what the step touched once, with the next session in the game.

| Step | Files | Size | When |
|---|---|---|---|
| [x] M29.1 | this plan | documents | done with this pull request |
| [x] M29.2 Room in Compat | `Core/Compat.lua` | small | group 1 |
| [x] M29.3 Compat in 8 files | `Core/Compat.lua`, `Core/Compat/` | large, moved code | after M29.2 |
| [x] M29.4 Config in 3 files | `Core/Config.lua`, `Core/Config/` | medium, moved code | after M29.2, **before M28.4** |
| [ ] M29.5 The cards of the Settings | `UI/Settings.lua`, `UI/Settings/` | large | after M28.4, before M28.5 |
| [ ] M29.6 The threat list | `UI/ThreatList.lua`, `UI/ThreatList/` | medium | just after M28.5 |
| [ ] M29.7 The window | `UI/Window.lua` | medium, or dropped | just after M28.7 |
| [ ] M29.8 The pages of the reports | `UI/Reports.lua`, `UI/Analytics.lua` | medium | just after M28.9 |
| [ ] M29.9 The timeline | `UI/Timeline.lua` of the reports | medium | after M28.5 |
| [ ] M29.10 The Vigilwarden panel | `UI/VigilPanel.lua` | small | after the test in the game |
| [ ] M29.11 The call icons | `Data/CallIcons.lua` | small | after the test in the game |
| [ ] M29.12 One read of a mob | `Data/MobTracker.lua` | small | after the test in the game |

## Group 1: independent of the kit

### M29.2 — Room in Compat
- Branch: `step/m29-2-compat-readers`. Session: Sonnet, medium. Depends on: the owner's yes (Q174). Spec: ARC-02.
- Scope: the one-line readers of `Compat.Unit`, `OwnUnit` and `CountUnit` are made by a few local functions that take the name of the API.
- Done when:
  - [x] The same names exist, and each gives the same answer for a plain, a secret, a missing and a failing API.
  - [x] One call does no more instructions than before (80 in the trial, both ways) and allocates nothing.
  - [x] The memory after loading is at least 3.5 KB lower. The limit stays 4 233 until M29.4, which needs the room. (3.36 KB, accepted by the owner.)
- Tests: `test_compat.lua`, `test_api_boundary.lua`, `test_memory_room.lua`, `long/test_memory.lua`, `long/test_monitor_budget.lua`.
- *Done* (2027-01-02): 28 readers made by six factories; old and new agree on 28 756 cases (answers and calls of the API), 1 008 names,
  80 instructions a call both ways, nothing allocated. Memory after loading **4 230.71 -> 4 227.35 KB, 3.36 less where 3.5 was asked**: the owner accepted it
  the same day. Writing the two-unit readers out again does not help (0.04 KB more at best). With the trial's 3.7 KB of M29.3 and 1.0 of M29.4 group 1 would end
  near 4 232 KB, under the limit of 4 233 by about 1.

### M29.3 — Compat in files by topic
- Branch: `step/m29-3-compat-files`. Session: Opus, medium. Depends on: M29.2. Spec: ARC-02, and **ADR 0045, written in this step**: "only `Core/Compat.lua` names a game API" becomes "only
  `Core/Compat.lua` and `Core/Compat/`".
- Scope: code is moved, not rewritten.

| File, in load order | What it holds |
|---|---|
| `Core/Compat.lua` | the five answers, secret values, the safe call, the shared helpers |
| `Core/Compat/Catalogue.lua` | the catalogue of the APIs, the probe, the capabilities, their report |
| `Core/Compat/Client.lua` | client, interface, time |
| `Core/Compat/Units.lua` | units, group and the game's raid frames |
| `Core/Compat/Spells.lua` | spells |
| `Core/Compat/Plates.lua` | nameplates |
| `Core/Compat/Player.lua` | the player's own facts, unit events, control, chat |
| `Core/Compat/Range.lua` | range, threat, protected actions; removes the private table |

- All eight load where Compat loads today: after the Bus and before the locales, which ask it the language of the client.
- The catalogue keeps its `since` and `probe` comments: `test_compat.lua` reads them from the text of the file.
- Done when:
  - [x] `ns.Compat` has the same names and types (1 008 in the trial), nothing else is left on `ns`, and no other file of the addon changes but the TOC.
  - [x] No file of Compat passes 700 lines; a call does the same instructions.
  - [x] `test_api_boundary.lua` still fails when a game API is named anywhere else, and its list of allowed files is these eight, by name.
  - [x] The package holds the new files, and `CLAUDE.md`, SPEC-01, SPEC-08 and `docs/ARCHITECTURE.md` say the new rule.
- Tests: `test_compat.lua`, `test_api_boundary.lua`, `test_memory_room.lua`, `test_init.lua`, `test_language.lua`, `long/test_memory.lua`, `long/test_monitor_budget.lua`, `long/test_plate_budget.lua`.
- *Done* (2027-01-02, [ADR 0045](../adr/0045-compat-is-a-folder-of-files-and-stays-the-only-door.md)): eight files, 165 to 534 lines. The plan kept raid frames and nameplates together, which
  made 738 lines: the raid frames went beside the group. Old and new agree on 35 620 calls (answers and calls of the game, for plain, mixed, secret, failing and missing APIs), 1 008 names, the same instructions a call but one more in
  `Compat.CapabilityLines` (`/atw debug`), which asks the public table for the counters of a file loaded later. Memory after loading **4 226.72 -> 4 230.76 KB, 4.04 more**, limit 4 233 untouched:
  **2.24 KB are left for M29.4** (1.15 where the tests do not find the API dump: 4 231.85 KB). Measured too: seven files 3.0 to 3.3 more, six files 3.0. Not tried in the game.

### M29.4 — Config in files by topic
- Branch: `step/m29-4-config-files`. Session: Opus, high (saved data). Depends on: M29.2. Spec: [ADR 0005](../adr/0005-embedded-ace3-savedvariables-and-schema-versions.md).
- Scope: `Core/Config.lua` keeps the values, the defaults, the helpers, get, set and reset, and `Config.DEV` with its markers, which `tools/check_package.py` looks for there;
  `Core/Config/Rules.lua` takes the rule of each value; `Core/Config/Load.lua` the problems found, the cleaning, the migrations and the loading.
- **Why before M28.4:** that step converts the settings of the player in the rules and the migrations. It would work in two short files, with nothing else in them. If round 2 opens
  first, this step waits until M28.4 is on `main`.
- Done when:
  - [x] `ns.Config` has the same names and types (1 713 in the trial); schemas stay 9 for the account and 3 for the character.
  - [x] Old and new load every fixture, a broken file, a newer one and an empty one to the same bytes.
  - [x] The memory after loading is within 4 233 KB with M29.3 in, and the limit goes down if there is room. (There is not enough: it stays.)
- Tests: `test_config.lua`, `test_fixtures_v1_1_0.lua`, `test_reset_cost.lua`, `test_features_keys.lua`, `test_init.lua` (the order of the files), `long/test_memory.lua`, `long/test_frame_budget.lua`.
- *Done* (2027-01-02): three files, `Core/Config.lua` 834 lines, `Core/Config/Rules.lua` 244, `Core/Config/Load.lua` 398. Memory after loading **4 229.56 -> 4 230.59 KB**, and
  4 230.93 -> **4 231.96** where the tests do not find the API dump: 1.03 more. It fits because the second part of M18.17, on `main` just before, gave back about 1 KB; without it three files passed the limit by 0.16 KB
  and two would have been made. Two files give 0.26 KB less. The limit stays 4 233: **1.04 KB are free** in the worse case, and a limit of 4 232 would leave nothing.
  The check of a value and the sorted list of the paths stay in `Core/Config.lua`, because *set* and *Reset settings* use them too.
  Old and new agree on 584 loads (what the code of each of the 29 tags saves, as new and with changed settings, schemas 1 to 9, the fixtures, broken, newer, empty and randomly damaged data, a failed and a missing
  migration) and on 42 630 calls: same bytes, problems, answers, events and instructions (57 for a get, 15 514 for a *Reset settings*), same names and types, nothing left on `ns`. Not tried in the game.
- **Group 1 ends here:** `Compat` in eight files and `Config` in three, nobody else changed but the TOC, no limit raised.

## Group 2: with the kit

Where each file stands in round 2, and the place that writes nothing twice. **No step of M28 changes.**

| File | Steps of M28 that touch it | The split |
|---|---|---|
| Settings | M28.4 (theme, settings), M28.5, **M28.6**, **M28.8** | after M28.4, before M28.5: most of what M28 changes here comes after, and is then changed in one place for each topic |
| ThreatList | M28.4, M28.5, a little M28.7 | just after M28.5 |
| Window | M28.4, M28.5, **M28.7** (title bar, buttons, grip) | just after M28.7: before, the pieces it deletes would be moved for nothing |
| Reports, Analytics | M28.4, M28.5, M28.8, **M28.9** | just after M28.9, which deletes the table and replaces the charts |
| Timeline | M28.4, M28.5 | after M28.5; the chart stays ours |

Each split is a pull request of its own, never inside one of M28: a fault then says whether the kit or the split brought it.

### M29.5 — The cards of the Settings
- Branch: `step/m29-5-settings-cards`. Session: Opus, medium. Depends on: M28.4. Spec: [SPEC-03](../specs/SPEC-03-threat-monitor-ui.md).
- Scope: a card says once its place, when it exists, how it is built and how it is refreshed, beside `Settings.AddPage`, which pages already use. The cards go to four files: look and window,
  monitor and plates, Vigilwarden, Coach and recording; `tools/check_news.py`, which reads the names of the cards from `UI/Settings.lua`, reads them too. The button that asks "click again" is written three times (copy a profile, reset a profile, reset everything) and becomes one.
- Done when:
  - [ ] The same cards, in the same order, with the same texts and the same values, for each combination of switches and folders that the tests have.
  - [ ] No card is named in a list besides its own registration; no file passes 800 lines.
  - [ ] Opening the page and *Reset settings* stay inside their limits; the memory does not pass the limit M28.4 left.
- Tests: `test_settings.lua`, `test_settings_why.lua`, `test_settings_window.lua`, `test_announce_card.lua`, `test_reset_cost.lua`, `long/test_frame_budget.lua`, `long/test_memory.lua`.

### M29.6 — The threat list
- Branch: `step/m29-6-threat-list`. Session: Sonnet, high. Depends on: M28.5. Spec: [SPEC-03](../specs/SPEC-03-threat-monitor-ui.md).
- Scope: the heatmap and the words (tooltip, menu, sorting labels) go to two files; `Build` becomes one builder for the header, one for the list, one for the foot; `drawHeader` one
  function for each of its parts. `fillRow` stays whole: it runs for each row at each redraw.
- Done when:
  - [ ] A raid of 40, a dungeon and a demo fight give the same regions, texts and colours at each redraw.
  - [ ] A redraw allocates nothing new, and the tick of the monitor does at most 0.5 % more instructions, inside the limit it has.
- Tests: `test_threat_list.lua`, `test_heatmap.lua`, `test_holder_badge.lua`, `test_marks.lua`, `long/test_monitor_budget.lua`, `long/test_memory.lua`.

### M29.7 — The window
- Branch: `step/m29-7-window`. Session: Sonnet, medium. Depends on: M28.7. Spec: [SPEC-03](../specs/SPEC-03-threat-monitor-ui.md).
- Scope: read again after M28.7. If the file still passes 900 lines, when the window opens and closes by itself and the effect of an alert go to their own file. **Otherwise this step is dropped.**
- Done when:
  - [ ] The window opens, closes, moves and grows at the same moments in the cases of its tests, in combat too.
- Tests: `test_window.lua`, `test_clutter.lua`, `test_escape.lua`, `long/test_memory.lua`.

### M29.8 — The pages of the reports
- Branch: `step/m29-8-report-pages`. Session: Sonnet, high. Depends on: M28.9. Spec: [SPEC-05](../specs/SPEC-05-recording-report-replay.md), [SPEC-06](../specs/SPEC-06-analytics-export.md).
- Scope: the functions inside `Reports.Build` and `Analytics.Build` become methods in a table, and `Build` only builds.
- Done when:
  - [ ] The same page for each fixture: list, details, losses, charts, an empty list, a report still in preparation.
  - [ ] Both `Build` are under 120 lines; the memory after the login does not move.
- Tests: `test_reports.lua`, `test_reports_window.lua`, `test_analytics_view.lua`, `test_reports_door.lua`, `long/test_frame_budget.lua`.

### M29.9 — The timeline
- Branch: `step/m29-9-timeline`. Session: Sonnet, high. Depends on: M28.5. Spec: [SPEC-05](../specs/SPEC-05-recording-report-replay.md).
- Scope: what the chart says (plan, tooltip, summary) in one file, drawing and pointer in the other. In `drawChart` the loop that draws the bands, written three times, becomes one;
  `Timeline.Info` gets one function for each kind of line.
- Done when:
  - [ ] Each fixture gives the same regions in the same order, and the same tooltip at each point tried.
  - [ ] The drawing is still cut in frames at the same places, inside its limits.
- Tests: `test_timeline.lua`, `test_timeline_widget.lua`, `test_replay_window.lua`, `long/test_frame_budget.lua`.

## Group 3: after the owner's test in the game

These run in a fight. If the owner's test finds a fault, it must be looked for in the code that was tested, not in a new one. **None of them may change:** the work of
a tick beyond the limits it has, a tick that allocates nothing, the results, the order of the events.

### M29.10 — The Vigilwarden panel
- Branch: `step/m29-10-vigil-panel`. Session: Sonnet, medium. Depends on: the test in the game. Spec: [SPEC-11](../specs/SPEC-11-vigilwarden.md).
- Scope: `Panel.Redraw` (110 lines) writes three times "this line goes here, move it only if it moved": it becomes one function.
- Done when:
  - [ ] Same regions, places and heights in every case of the tests; a redraw where nothing moved moves nothing.
- Tests: `test_vigil_panel.lua`, `long/test_proximity_budget.lua`.

### M29.11 — The call icons
- Branch: `step/m29-11-call-icons`. Session: Opus, medium. Depends on: the test in the game. Spec: [SPEC-10](../specs/SPEC-10-nameplates.md) §16.
- Scope: in `CallIcons.Update` (112 lines) the judgement of one plate becomes a function of its own. The other parts stay in place.
- Done when:
  - [ ] Same icons, reasons, counters and events on generated fights of 40 plates, with and without a tank, with secret values.
  - [ ] No allocation, and at most 40 calls more in a pass.
- Tests: `test_call_icons.lua`, `test_call_icon_view.lua`, `long/test_plate_budget.lua`.

### M29.12 — One read of a mob
- Branch: `step/m29-12-read-mob`. Session: Opus, high. Depends on: the test in the game. Spec: [SPEC-07](../specs/SPEC-07-multi-target-heatmap-profiles.md) §1.
- Scope: "this unit is read every time" is written twice, in `readMob` and in `costOf`, which counts what a read will cost: if one changed alone, the limit of reads would be wrong. It
  becomes one function. `readMob` (108 lines) is divided into the reading of the units and the judgement of what was read.
- Done when:
  - [ ] Same reads, in the same order and number, and the same entries on generated fights with 1 to 40 units.
  - [ ] No allocation, and the long test of the mobs stays inside its limits.
- Tests: `test_multi_mob.lua`, `test_mob_risk.lua`, `long/test_multi_mob_long.lua`, `long/test_monitor_budget.lua`.

## Refused

| What | Why it stays |
|---|---|
| `Theme`, `Motion`, `Assets`, `Widgets/Core`, `Controls`, `ThinBar`, `Tooltip`, `Escape`, `ReportsTable`, the charts of `Analytics` | M28 deletes them: the work would be thrown away |
| `ThreatDrop.Update` (92 lines) | written in one piece on purpose: it runs for each row at each reading, and its comment says so |
| `scanBody` of `ThreatScanner` (81) | three clear parts on the busiest path; a split would hand five values back and forth |
| `ThreatState.Update` (100) | reads from top to bottom in order, each part with its comment; the parts share who holds the mob and whether it is a tank |
| `fillRow`, `drawSeries` (92, 88) | one thing each, repeated for every row or point |
| `Widgets.ThreatBar`, the builders of `ReplayWindow`, `Legend`, `PlateParts` (84 to 152) | they create regions one after the other, once: long and simple |
| `MobTracker`, `PlateThreat` in more files | their functions share the same state, held in locals for speed: a split would pass through a table in every tick |
| The Settings in a folder loaded when opened | the owner decided it: they stay (Q169) |
| Shared code sent to `azeroth-lib` or the kit | nothing found here that another addon needs today |
