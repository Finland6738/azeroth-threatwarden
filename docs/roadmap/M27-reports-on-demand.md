# M27 — The reports loaded only when they are opened

**Goal:** the reports, the replay, the timeline, the analytics and the export leave the memory of the login
([ADR 0043](../adr/0043-the-reports-are-a-folder-loaded-when-they-are-opened.md)), to make room for the kit.

**Exit criterion:** about 900 KB less after loading, with the limit of `Tests/long/test_memory.lua` lowered to the new number; the same
reports, replays, exports and saved data as `v1.3.0`.

| Step | What it does | Memory after loading |
|---|---|---|
| M27.1 The door | the core asks the files of the reports for nothing, except through one door | as before |
| M27.2 The folder | the twelve files move to `AzerothThreatwarden_Reports` | 4 312 KB, measured (5 221 before) |
| M27.3 What is left | the calculations of `Data/Report.lua` only a view uses, and the texts if they are worth it | to measure |
| M27.4 The checklist | what to try in the game, and the manual | |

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

### M27.3 — What is left
- Branch: `step/m27-3-reports-rest`
- Depends on: M27.2
- Done when:
  - [ ] What only a view uses is in the folder, or the step says why it stays.

### M27.4 — The checklist
- Branch: `step/m27-4-reports-checklist`
- Depends on: M27.3
- Done when:
  - [ ] Every *Real client* line of M27 is in `docs/checklists/`.
