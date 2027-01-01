# M27 — The reports loaded only when they are opened

**Goal:** the reports, the replay, the timeline, the analytics and the export leave the memory of the login
([ADR 0043](../adr/0043-the-reports-are-a-folder-loaded-when-they-are-opened.md)), to make room for the kit.

**Exit criterion:** at least 900 KB less after loading, with the limit of `Tests/long/test_memory.lua` lowered to the new number; the same
reports, replays, exports and saved data as `v1.3.0`.

| Step | What it does | Memory after loading |
|---|---|---|
| M27.1 The door | the core asks the files of the reports for nothing, except through one door | as before |
| M27.2 The folder | the twelve files move to `AzerothThreatwarden_Reports` | 4 312 KB, measured (5 221 before) |
| M27.3 The rest of the code | the build and the words of a report, and its threat drops | 4 279 KB, measured |
| M27.4 The texts | the sentences only the reports say, in the folder, in the 25 languages | 4 230 KB, measured |
| M27.5 The checklist | what to try in the game, and the manual | as before |

## Rules of these steps

1. What the player sees and the saved data do not change, except a short wait at the first opening.
2. The old tests pass before and after. A test changes only where a file or an order did.
3. The limit of the memory goes down with the measure and not up.
4. No release and no full suite: the suite runs once, with the code finished.

### M27.1 — The door
- Branch: `step/m27-1-reports-door`
- Spec: ADR 0043
- Scope: `Data/ReportsDoor.lua` opens the replay and keeps the two sections of `/atw debug`; `UI/ReportWords.lua` holds the sizes, the dates and the reasons the
  Settings and the menu say; the speeds of the replay are in `Core/Config.lua`; the place of the replay window is converted to a new scale by the core.
- Done when:
  - [x] No file of the core needs the twelve files at the login, and only the door and the Reports window open them.
  - [x] Everything opens as before.
- Real client: nothing new.
- *Done (2027-01-01)*: as above.

### M27.2 — The folder
- Branch: `step/m27-2-reports-folder`
- Depends on: M27.1
- Done when:
  - [x] The folder is in the package, its checks and the installer; the core loads it at the first opening.
  - [x] Unticked, missing or of another version: a sentence, and the recording goes on.
  - [x] The limit of the memory is the new number.
- Real client: the first opening, out of a fight and in one.
- *Done (2027-01-01)*: 4 312 KB after loading, 909 less; the limit goes from 5 225 to 4 315. The sentence is printed in the player's own chat,
  as for a function that is off. The tests of the reports ask for the folder with `Mock.reports`; the others run without it.

### M27.3 — The rest of the code
- Branch: `step/m27-3-reports-rest`
- Depends on: M27.2
- Done when:
  - [x] What only a view uses is in the folder, or the step says why it stays.
- *Done (2027-01-01)*: `Data/ReportBuild.lua` and `Data/ReportDrops.lua` in the folder; 4 279 KB, 33 less, limit 4 282. `Report.Compute`, `Walk` and the
  cells stay in the core: they make the summary kept with each recording, which the list and the end-of-fight notice read.
  584 of the 1 668 texts are said only by the reports: worth it, in a step of their own because they touch 25 files.

### M27.4 — The texts
- Branch: `step/m27-4-reports-texts`
- Depends on: M27.3
- Done when:
  - [x] The sentences only the reports say are loaded with the folder, in the 25 languages, with the same checks as before.
- *Done (2027-01-01)*: 586 of the 1 668 texts are in `AzerothThreatwarden_Reports/Locales/`, word for word; `Locale.Add` joins them to the core's when
  the folder is loaded, so the code asks `L` as before. 4 230 KB in English, 49 less, limit 4 233; Italian 77 less, Russian 84, Japanese 78. Reading the
  25 files adds about 25 ms to the first opening out of the game, where the code takes about 31. `tools/check_addon.py` refuses a key that is in both places, or
  one of these keys named outside the folder: it would show its own name until a report is opened.

### M27.5 — The checklist
- Branch: `step/m27-5-reports-checklist`
- Depends on: M27.4
- Done when:
  - [x] Every *Real client* line of M27 is in `docs/checklists/`.
- *Done (2027-01-01)*: [`docs/checklists/M27.md`](../checklists/M27.md), four sections, about 15 minutes with one character. **Not run.**

## What is left before the kit

These are orders of size: the numbers of the kit come from its own mock client, ours from `Tests/long/test_memory.lua`, and they were not measured together.

| | KB |
|---|---|
| The addon after M27 | 4 230, measured |
| Our theme, windows and widgets that the kit would replace | at most 425 less, from the weight of each file |
| The core of the kit | about 1 200 more |
| Its windows, messages and navigation | at most 533 more |
| **With all of these** | **about 5 540, over the ceiling of 5 400** |
| The settings in a folder of their own, if the owner wants it | about 300 less, from the weight of each file: about 5 240 |

With only the core of the kit: about 5 005. The charts of the kit (about 870) would have to go with the folder of the reports. Nothing of this is started:
the kit has its first tag since 2027-01-01 and is not loaded yet ([M28](M28-the-kit.md)), and the settings and the ceiling are the owner's ([SPEC-09 Q169](../specs/SPEC-09-risks-open-questions.md)).
