# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses [Semantic Versioning](https://semver.org/).

## [Unreleased]

### Changed

- M18.16: **players are shown with name and surname**, in the monitor, on the nameplates, in the reports, the replay and the exports: two
  companions with the same first name no longer look the same. New recordings keep them as `Name-Surname-Forever`; pets and enemies keep
  their names. Recordings made before hold first names only and are read as before
  ([ADR 0042](docs/adr/0042-players-are-name-surname-on-the-screen-and-name-surname-forever-in-the-file.md)). If the game does not give a
  surname, the first name is shown alone. Not tried in the game.
- M18.16: the addon takes about 4 KB less memory after loading.
- The shared library `azeroth-lib` goes from `v0.5.0` to `v1.0.0`; only its module *Jobs* is loaded, as before. In a fight it no longer looks
  at the work that waits for the end of the fight. It takes 11 KB more memory. Not tried in the game.
- M27.2: **the reports, the replay, the charts and the export are loaded only when you open one**, from a sixth folder,
  `AzerothThreatwarden_Reports`: the addon takes about 990 KB less memory after the login (4 230 KB, it was 5 221). The first opening after a
  login or a `/reload` takes a moment longer, about a tenth of a second. Recordings, settings and commands are the same; without the folder the
  fights are still recorded and a sentence says what to do ([ADR 0043](docs/adr/0043-the-reports-are-a-folder-loaded-when-they-are-opened.md)). Not tried in the game.
- M27.1: the addon reaches the reports, the replay and the charts through one door.
- M28.1: the common base of the owner's addons, `azeroth-kit` `v1.0.0`, is in the development tools. The game does not load it and it is not in the package: nothing
  changes for the player ([ADR 0044](docs/adr/0044-the-kit-enters-fetched-not-loaded-and-not-shipped.md)). For developers: `tools/kit.py fetch` is now what downloads the libraries, and it needs Python 3.11 or later.
- M28: the second round of the kit is planned, in nine steps, with the owner's answers to its questions (Q169 to Q173). It is not started and nothing changes for the player.
- M28: `azeroth-kit` goes from `v1.0.0` to `v1.1.0`, still only in the development tools: nothing changes for the player.
- M28: `azeroth-kit` goes from `v1.1.0` to `v1.2.0`, which has the owner's new colours of a level: this addon takes them with M28.4, nothing changes for the player until then.
- M28.3: nothing changes for the player. For developers: the offline tests run on the mock client of `azeroth-kit` (fetch it with `tools/kit.py fetch`; the runner does
  it when it is missing), with the parts of the game this addon needs in `Tests/mock/`; our copies of the common parts are deleted. The instructions of the mock are no longer counted, and every limit of instructions is lower to
  keep the room it had; a count one instruction at a time, which could not fail on the first version of this step, is repaired.
- M29: the refactor is planned, in twelve steps and three groups. It is not started and nothing changes for the player.
- M29.2: the first step of the refactor: the addon takes about 3 KB less memory after loading. Nothing changes for the player. Not tried in the game.
- M29.3: the second step of the refactor: `Core/Compat.lua`, the only door to the game's functions, is now eight files by topic
  ([ADR 0045](docs/adr/0045-compat-is-a-folder-of-files-and-stays-the-only-door.md)). It takes about 4 KB more memory after loading. Nothing changes for the player. Not tried in the game.
- M28.2: the owner opened the second round of the kit and the second group of the refactor. For developers: the checks of the documents, of the
  addon and of the package, the docs rule, the installer, the release notes, the shipping script and the wiki workflow are now those of
  `azeroth-kit`, with this addon's rules added; `tools/check_pr_docs.py` and `tools/sync_wiki.py` are gone, and `tools/check_docs.py` now needs
  the fetched kit and lupa. Nothing changes for the player.
- M29.4: the third step of the refactor, the last of its first group: `Core/Config.lua`, which keeps the saved settings, is now three files by topic. The saved data, their rules and
  their defaults are the same. It takes about 1 KB more memory after loading. Nothing changes for the player. Not tried in the game.

### Fixed

- M18.16: in an export with replaced names two players with the same first name are now two players.
- M18.16: `/atw debug` also takes out the names of other players written as in the recordings.
- The list of the mobs no longer sends the game an empty position for the *Pull in* column when the column goes away: when a fight ends and
  the list shows it, or with *Time to pull* turned off and the window resized. Not tried in the game.
- `/atw debug` no longer says how many textures the game refused: the game does not tell, and the line always said 0.
- M18.17 (issue 339, first part): **the addon's own fonts are used in the game again**. The addon tried each font file in a way the game
  refuses for the files of an addon, so every text was drawn with the game's font and names in other alphabets could be empty boxes. The
  interface now draws with Outfit, JetBrains Mono and Orbitron, so it looks different and its texts have other widths, and each name uses
  the font of its letters. `/atw debug` says which file is really drawn. Not tried in the game.
- M18.17, for developers: a font file is tried on the object that takes it, so a login makes no extra object and `test_init.lua` passes
  again on `main`. Nothing changes for the player.

## [1.3.0] - 2026-12-31

### What you get

**Version 1.3.0: a legend in the game, *Danger* for whoever holds an enemy without being the tank, and a fix for the enemy nameplates.** Your
settings and recordings stay as they are, and no function is turned on or off.

- **A legend in the game**: a page *Legend* of the Settings window, or `/atw legend`, explains every colour, icon and mark of the addon, with
  pictures, and only for what you have switched on.
- **Holding an enemy without being the tank is *Danger***: before, a damage dealer or a healer at 100 % threat read *Safe*. Alone you read
  *Danger* too, tank role or not. A tank needs the tank role, or reads *Danger*.
- **Ward, for the tank**: holding an enemy with a safe margin reads *Ward* (*Guardia*) instead of *Safe*, with a magnet and a colour of its own.
- **The enemy nameplates should no longer turn back into the game's** in a fight (Plateswarden).
- **A clearer logo**, drawn again for small sizes.
- **Predictions and hypotheses are named as such** in the reports and the replay, no longer as *unknown*.

**This version is a new folder longer**: `AzerothThreatwarden_Legend`, beside the other four. Copy all five.

The *What's new* window tells about `1.3.0` (three pieces, the legend and *Ward* with a detail page) and, below, about `1.2.0` and `1.1.0`.

**None of these changes has been tried in the game yet**, only offline with a simulated client. The Italian news texts were read and approved by
the owner on 2026-12-31; those in the other 23 languages besides English are written by an AI.

### Added

- M18.15: **a legend in the game**: a page *Legend* of the Settings window, or `/atw legend`, explains every colour, icon, mark and symbol of the
  addon, with pictures drawn like the addon itself (they follow your theme, palette and *Marks* setting) and only for what you have switched on,
  in 25 languages. It is a fifth folder, `AzerothThreatwarden_Legend`, loaded only when you open the page. Not tried in the game.
- M18.14: **Ward**: a tank that holds an enemy with a safe margin reads *Ward* (*Guardia*) instead of *Safe*, in mauve (pink in the red-green
  palette) with a magnet, in the monitor, the Dungeon Focus, on the plates and beside the cursor. It is *Safe* in another look: alerts, Coach,
  recordings and reports are unchanged by it. Not tried in the game.
- **The news of `1.3.0`** (`AzerothThreatwarden_News`): `Data/Releases.lua` holds 1.3.0, 1.2.0 and 1.1.0 (1.0.0 left, with its texts),
  `## X-News-Latest` is `1.3.0`, and the 25 language files have the thirteen new texts.

### Changed

- M18.14: **who holds an enemy without being a tank reads *Danger***, and so does anyone alone, tank role or not. Your own pet holding it, alone
  or in a group with no tank, stays *Safe*. Pulling alone plays no new alert; the *You have aggro* advice shows only when there is a tank. A tank
  without the tank role reads *Danger*: set the role. Not tried in the game.
- **A clearer logo in the game**: the shield is drawn again for small sizes, with a plain background and less empty margin. You see it on the
  minimap button, in the list of addons, in the title bars, on the *Info* page and, faintly, behind the *What's new* window, where every text
  keeps 4.5:1 or more in the three themes, a little more than before. Not tried in the game.

### Fixed

- **Enemy nameplates no longer turn back into the game's in a fight** (Plateswarden). The game redraws its own plate at every change of a mob's
  state; the addon hid it again at once, but after more than 5 times in 10 seconds it gave that plate back to the game until the plate was taken
  away and shown again, so some mobs, at random, had the game's plate among ours. Now it stays ours. Found in the game's interface code and
  reproduced offline; not tried in the game.
- **A blocked action that has nothing to do with the plates no longer changes them.** Any action of the addon that the game blocked in a fight
  left every enemy that appeared in later fights with the game's plate, until a `/reload`. Now only a blocked change of the plate's transparency
  does, or a blocked action the game does not name. Not tried in the game.
- In the Dungeon Focus, the tooltip of a mob you hold as the tank no longer says *Your state on it: Danger*: it says what the line says (*Ward*,
  *Warning* or *Danger*, by the margin). Not tried in the game.
- **An alert or a tip recorded as *predicted* or *hypothesis* no longer reads *unknown*** (ADR 0003): in the replay's event list its mark says
  *predicted* or *hypothesis*, and so do the tooltips of the replay and of the timeline and the *Aggro lost* card for a hypothesis. Not tried in
  the game.

### Development

- **The full test suite is the owner's choice** ([ADR 0006](docs/adr/0006-git-flow-and-automated-shipping.md)): sessions run the test files their
  change touches and ask once whether to run them all, without waiting: no answer means no. `tools/ship_step.py` takes the answer as `--suite`
  or `--no-suite`.

## [1.2.0] - 2026-12-28

### What you get

**Version 1.2.0: the reports have a window of their own, with every fight in a table.** Your settings and recordings stay as they are, and no
function is turned on or off.

- **The Reports window**: *Reports* no longer takes the Monitor's place. It opens beside it, with its own place and size.
- **A table of your fights**: when and where, the enemy, the length, your worst state, aggro lost and how much was readable. Click a header to sort
  by it. Four icons on each row open the report, start the replay, export or delete.
- **Delete all...** removes every recording after one question, which says how many. A double click deletes nothing.
- **`Esc` closes one window at a time**, the last opened first.
- **Analytics by place**, when the game hides the names of the enemies.
- **Long reports, charts, exports and comparisons** are built with *Jobs*, the first module of the shared library `azeroth-lib`: in the offline tests
  they need fewer frames. Their results are the same.

This version also holds what was prepared as `1.1.1`, which was never published: the calculations of the reports in smaller pieces, with the same results.

The *What's new* window tells about `1.2.0` (three pieces, the reports with a detail page) and, below, about `1.1.0` and `1.0.0`.

**What was tried in the game.** On 2026-12-28 the owner used a build of `main` with *Jobs*, made before the new Reports window, and found
nothing wrong; the [checklist](docs/checklists/M26.md) was not filled in point by point. **The Reports window, the table, `Esc`, *Delete all...* and *By place*
have not been tried in the game**, only offline with a simulated client. The other in-game checks run on this version
([release checklist](docs/checklists/release.md)). The news texts in the 23 languages besides English and Italian are machine-translated;
the Italian ones were read and approved by the owner on 2026-12-28.

### Added

- M18.11: **the reports have a window of their own** ([ADR 0040](docs/adr/0040-the-reports-have-a-window-and-escape-closes-one-at-a-time.md)).
  *Reports* opens it beside the Monitor, which is left as it is. It has its own place and size, kept for each character, and never opens by
  itself. **Delete all...** is at its top. Not tried in the game.
- M18.12: **the recordings are in a table**: when and where each fight was, its enemy, length, your worst state, aggro lost and readable share,
  each sortable by its header, with four icons on every row to open the report, replay, export or delete, a scroll bar and *1–9 of 22*. A narrow
  window folds columns instead of cutting the icons. What cannot be known is shown as unknown. Not tried in the game.
- M18.13: **By place**: when the game hid every enemy name, *Analytics* groups the fights by where they were, with the time in combat and your
  worst states, instead of saying *0 enemies*. Unknown enemies are still never compared. Not tried in the game.

### Changed

- **The news of `1.2.0`** (`AzerothThreatwarden_News`): `Data/Releases.lua` holds 1.2.0, 1.1.0 and 1.0.0 (the entry without pieces of 1.1.1, never
  published, is gone), `## X-News-Latest` is `1.2.0`, and the 25 language files have the ten new texts. The previews of the popup and of the *Info*
  page are redrawn.
- **What deletes recordings is red**: *Delete all...* and the button of the question have the new button style `danger`, as in the approved design.
- M18.11: **`Esc` closes one window of the addon at each press**, the last opened first, after any menu, question or export box. Before, one
  press closed them all. Not tried in the game.
- M18.11: every delete asks the same question, which says how many recordings and about how much space: *Delete recording*, *Delete all...*
  and *Delete all recordings* in Settings. The button that deletes wakes after half a second, so a double click deletes nothing. It replaces the
  second click.
- M18.11: with the Monitor window turned off in the Features page, the window that was open closes and no longer turns into the reports.
- M18.12: a report takes the table's place, with **All recordings** to go back, and its members are one table instead of one card each. No text
  of the Reports window is smaller than 12 pt.
- M26.10: the checklist of the one session in the game that M26 asks for, [`docs/checklists/M26.md`](docs/checklists/M26.md), for the
  owner to run on a build of `main`. It is written and not run.
- **A long chart is filled in sooner** (M26.9, [ADR 0022](docs/adr/0022-heavy-work-outside-the-ticks-is-cut-into-frames.md)): the timeline of a
  long recording, in a report and in the replay, is drawn as a job of *Jobs*, with a limit of time for each frame and no longer a number of
  regions. In the offline tests recordings at the limits take 3 to 9 frames in place of 4 to 24; the heaviest frame goes from 634 000
  instructions to 852 000, under the limit of 1 000 000. The chart is the same. The addon's own queue of long work is gone: everything it did is
  now a job of the library. Not tried in the game.
- **The summary of a long fight is ready sooner** (M26.8, [ADR 0022](docs/adr/0022-heavy-work-outside-the-ticks-is-cut-into-frames.md)): the
  summaries of the list of recordings are made in one job of *Jobs*, behind every report, chart or export you ask for, and none of it during a fight,
  as before. In the offline tests the summary of a recording at the limits takes 6 to 8 frames in place of 21 to 32; the heaviest frame goes from
  433 000 instructions to 837 000, under the limit of 1 000 000. A small recording still has its summary at once. The summaries and the saved
  data are the same as in `1.1.0`. Not tried in the game.
- **A large export is ready sooner** (M26.7, [ADR 0022](docs/adr/0022-heavy-work-outside-the-ticks-is-cut-into-frames.md)): every export is
  written as a job of *Jobs*, with a limit of time for each frame and no longer a number of rows. In the offline tests the readings of a
  recording at the limits take 13 frames in place of 26 and its events 5 in place of 10; the heaviest frame goes from 527 000 instructions to
  859 000, under the limit of 1 000 000. During a fight it can take longer than before, because the limit is smaller there. Every text is byte by
  byte the one of `1.1.0`, also for recordings at the limits, with the names and without. Not tried in the game. Memory after loading: about
  2 KB less.
- **The analytics of a long recording, and a comparison, are ready sooner** (M26.6,
  [ADR 0022](docs/adr/0022-heavy-work-outside-the-ticks-is-cut-into-frames.md)): both are built as jobs of *Jobs*, with a limit of time for each
  frame and no longer a number of rows. In the offline tests the metrics of recordings at the limits take 11 to 15 frames in place of 31 to 40,
  and a comparison of twenty such fights 202 frames in place of 621; its heaviest frame goes from 391 000 instructions to 833 000, under the
  limit of 1 000 000. During a fight the comparison still waits, now also in the middle of one recording, and goes on by itself at most half a
  second after it. The results are the same as in `1.1.0`, also for twenty fights and for recordings at the limits. Not tried in the game.
  Memory after loading: about 4 KB more (5 207 KB run alone, limit 5 210).
- **A long report is ready sooner** (M26.5, [ADR 0022](docs/adr/0022-heavy-work-outside-the-ticks-is-cut-into-frames.md)): the report of a
  recording, with its *Aggro lost* cards and its percentage drops, is built as a job of *Jobs*, with a limit of time for each frame and no longer a
  number of rows. Recordings at the limits take 13 to 23 frames in place of 44 to 61 in the offline tests, and the heaviest frame goes from 1 358 000
  instructions to 848 000. During a fight it takes a little longer than before, because the limit is smaller there. The report itself is the same
  as in `1.1.0`, with the two parts on or off. Not tried in the game. Memory after loading: 5 205 KB (four lists that nothing read are gone).
- **A long timeline is ready sooner** (M26.4, [ADR 0022](docs/adr/0022-heavy-work-outside-the-ticks-is-cut-into-frames.md)): the timeline of a
  recording, in a report and in the replay, is built as a job of *Jobs*, with a limit of time for each frame and no longer a number of rows.
  Recordings at the limits take 15 or 16 frames in place of 32 to 36 in the offline tests, and none of them fills a frame alone any more. During a fight it takes a little longer than before, because the limit
  is smaller there. The timeline itself is the same as in `1.1.0`, also for recordings at the limits. Not tried in the game. Memory after loading:
  5 205 KB, as before.
- **The first module of the shared library is in** (M26.3, [ADR 0039](docs/adr/0039-only-jobs-of-azeroth-lib-is-taken-now.md)): *Jobs* of
  `azeroth-lib` `v0.5.0` (MIT) is in the package, and the queue of long work (reports, timelines, exports, summaries) runs inside one of its jobs,
  under one time limit for each frame that it shares with other addons that use the module. Nothing you can see changes. The message about a
  crowd control and the second try on a nameplate no longer go through that queue: they never wait behind a report. Not tried in the game.
  Memory after loading: 5 205 KB (limit 5 210).
- **Offline tests count the work of every coroutine**, also inside a library's jobs, and can ask for a clock that counts instructions
  (`M.WorkClock()`), so that long work is cut in the same places at every run. The package check asks for *Jobs* and its licence in a release, and
  an install on the developer's computer leaves out what a release leaves out of the library.
- **The addon takes about 35 KB less memory**, to make room for the shared library (M26.2, [ADR 0039](docs/adr/0039-only-jobs-of-azeroth-lib-is-taken-now.md)):
  three of its tables are kept once or not kept at all. Nothing you can see changes; turning 40 nameplates on is a little less work.
- **One test limit is a little higher** (8.5 %, was 8 %): what the time to pull adds to the check of the other enemies, as a share. It
  costs the same as before; the rest got cheaper.
- **Offline tests compare the addon with the data of `1.1.0`**: the saved data written by that version and the reports, timelines,
  Analytics and exports it gave (`Tests/fixtures/`, made by `tools/make_fixtures.py`).
- **The offline tests run on several cores** ([ADR 0010](docs/adr/0010-offline-tests-with-lupa-and-a-mock-client.md)): `Tests/run_tests.py`
  gives each test file a process and a Lua state of its own, by default as many at a time as the cores less one, at a low priority
  (`--jobs N`; `--jobs 1` is the single process of before). The same tests with the same results and no limit changed: 16 minutes instead of 41
  for the short suite on a free 4-core computer; on a busy one the low priority makes it wait. The memory after loading is now the same whatever ran
  before (5 206 KB; it was 5 227 when the test ran first).
  A process that crashes or says nothing fails the run and names its file, which a new test checks. Development only, nothing changes in the
  addon.
- **The calculations of the reports are cut into small functions** (M18.10: `Data/Metrics.lua`, `Report.lua`, `Timeline.lua`, `AggroLoss.lua`,
  `Export.lua`). Nothing changes in the reports, in the timeline, in Analytics or in the exports.

### Fixed

- M18.11: a recording still being made no longer counts towards the limits of the saved recordings, so a fight too short to keep cannot
  cost an old recording. Not tried in the game.

### Removed

- **The check workflows on GitHub** (`ci.yml`, `long-tests.yml`, `docs-check.yml`, `dco.yml`), suspended since 2026-12-13, by the owner's
  decision ([ADR 0006](docs/adr/0006-git-flow-and-automated-shipping.md)). `tools/ship_step.py` no longer waits for them: the local checks,
  the short suite and the docs rule included, are the only gate. Lost with them: nobody checks an outside pull request automatically, and
  the long tests run only by hand. The release and wiki workflows do not change.

### Documentation

- **The plan to take one module of `azeroth-lib`**, *Jobs*, for the long builds (M26,
  [ADR 0039](docs/adr/0039-only-jobs-of-azeroth-lib-is-taken-now.md)): what each module costs in memory, which are not taken and why, and one step for
  each thing replaced. No code changes yet.
- **`1.1.1` is not published on its own** (the owner's decision, [SPEC-09 Q166](docs/specs/SPEC-09-risks-open-questions.md)): its changes come out with
  this version, first planned as `1.1.2`.

## [1.1.0] - 2026-12-26

### What you get

**Version 1.1.0: a cast bar that answers *can it be interrupted?*, and tooltips in the colours of your theme.** No function is turned
on or off by this update, and your settings stay as they are.

- **The cast bar of the nameplates** (Plateswarden) has four looks: **blue with a hand**, the cast can be interrupted; **yellow with a
  stopwatch**, it can, but your ability is not ready; **grey with a lock**, it cannot; **violet with a question mark**, not known.
  The [manual](docs/wiki/Plateswarden.md#can-you-interrupt-it) says when each one shows.
- **The Coach is careful when nobody knows**: *you may be able to interrupt it*, and *Interrupt?* on the plate, instead of a sure *Interrupt*.
- **Every tooltip of the addon** follows the theme you chose, the one of the minimap button too.
- **The report of `/atw debug`** no longer holds the name of your WoW account when an error names one of your saved files.

The *What's new* window tells about `1.1.0` (three pieces, the cast bar with a detail page) and, below, about `1.0.0` and `0.24.0`; the
entry of `0.23.1` left it, as only the three latest versions are kept.

**Not verified in the game.** Nothing since `v0.23.1` has been tried in the real client: not whether the game says that a cast can be
interrupted, nor whether it picks the right look where it hides the answer from addons (in a dungeon), nor the tooltips beside
the minimap button and in the Addon Compartment, nor the popup's new entry. The in-game checks run on this version
([release checklist](docs/checklists/release.md)). The full long suite was not run for it, only the long tests of the memory. The news texts
in the 23 languages besides English and Italian are machine-translated; the Italian ones were read and approved by the owner on 2026-12-26.

### Changed

- **The news of `1.1.0`** (`AzerothThreatwarden_News`): `Data/Releases.lua` holds 1.1.0, 1.0.0 and 0.24.0, `## X-News-Latest` is `1.1.0`, and
  the 25 language files have the ten new texts and no longer those of 0.23.1. The previews of the popup and of the *Info* page (the
  version) and the CurseForge images (the new cast bar) are redrawn, and the CurseForge description is updated.

- **The cast bar of a plate says whether you can interrupt the cast** (M18.9, [SPEC-10 §7.1](docs/specs/SPEC-10-nameplates.md)), with a colour and a
  symbol: blue and an open hand when you can, yellow and a stopwatch when every interrupt, silence or stun you know is on cooldown, grey
  and a lock when nobody can, violet and a question mark when the game does not say. The bar is taller (15 points, it was 10) and so is the symbol
  (12, it was 8). The yellow bar turns blue at once when an ability is back, also during the cast. In dungeons, where the game hides the
  answer from addons, the game itself picks between the looks and the addon never learns which one it shows (Q70, approved by the owner).
- **The Coach no longer says *you can interrupt it* when nobody knows** (M18.9): it says *you may be able to interrupt it*, and the plate
  *Interrupt?*, in all 25 languages. In a dungeon the game shows *Interrupt* on the plate only when the cast can be interrupted. An
  *Interrupt* the addon is not sure of no longer takes the place of a threat advice such as *Ease off* on a plate
  ([SPEC-09 Q165](docs/specs/SPEC-09-risks-open-questions.md), a proposal for the owner). Not verified in the game.
- **Every tooltip of the addon has the colours of the theme** (M18.8, [ui-style §3.17](docs/specs/ui-style.md)), in the form Azeroth Accord uses,
  instead of the inverted box: a panel with a thin edge and a soft shadow, the title in medium weight, the secondary lines (how old a
  reading is, where it was seen, the mode, what a click does) in a lighter ink. A line about *Safe*, *Warning* or *Danger* has the state's icon
  at its left, in its colour, and still writes the word; *Unknown* has none. A change of theme or colour palette shows at once.
- **The minimap button and the Addon Compartment entry show that same tooltip** instead of the game's (M18.8). It stays on the
  screen, and closes when the menu opens, when you drag the button and when the list closes. The game's own tooltip is never touched.
  What an export or a copied report prints has not changed. Opening a report does a little less work, as the tooltips of its rows are
  written only when you point at them. Not verified in the game.
- **The CurseForge description is ready to paste for `1.0.0`** (`docs/curseforge.md`): the structure of the owner's live page (title
  line, Ko-fi badge, footer, two lines marking where the uploaded header and tour stay), with every function that exists today and
  the limits and *not verified in the game* kept true. Documentation only.
- **Decision: shared code comes from azeroth-lib and a kit** (documents only, nothing changes in the addon): [ADR 0038](docs/adr/0038-shared-code-comes-from-azeroth-lib-and-the-kit.md) amends ADR 0012 and 0015, which ruled out a shared library.

### Fixed

- **The error report no longer holds the name of your WoW account** (`Core/Diagnostics.lua`, `/atw debug`): an error that named a file of
  `WTF/Account/<name>/` kept that name when the path was relative or when a folder before it had a space, as *Program Files* has. The name
  becomes `<account>`, and a Windows, Users or home path becomes `<path>` also with spaces or an apostrophe in its folders; the line
  number and the text after the path stay ([SPEC-01 §9](docs/specs/SPEC-01-platform-architecture.md)). The rule of the account is the one of Azeroth
  Prestige. The report never leaves your computer unless you paste it somewhere: look at one you have already posted.
- **Memory after loading: 5 206 KB** of 5 210 (it was 5 210): the rows of `Data/FeatureToggles.lua` without needs share one empty list
  instead of holding up to three each. No visible change.

## [1.0.0] - 2026-12-22

### What you get

**Version 1.0.0: every function of the addon is on.** By the owner's decision of 2026-12-22 ("facciamo subito release v1"), the
three parts that were built but kept switched off until their checks in the game now come on with the rest
([SPEC-09 Q31, Q151](docs/specs/SPEC-09-risks-open-questions.md)). No other change since `0.24.0`.

- **Time to pull** (M11, [SPEC-07 §8](docs/specs/SPEC-07-multi-target-heatmap-profiles.md)): the Dungeon Focus list has a ***Pull in*** column, a
  prediction of when another player may take each mob if the trend continues (up to 10 seconds, never `0`), the pull bar adds
  it to its warning, and the Coach's tip *may take another mob in about 4 s* can show for a tank. On in a new installation; its
  switch is *Time to pull* on the *Features* page.
- **Count hostile nameplates before a pull** (M13, [SPEC-07 §9](docs/specs/SPEC-07-multi-target-heatmap-profiles.md)): out of combat, in a group or
  an instance, a line says how many enemy nameplates are not in combat, a **hypothesis**. It stays **off** until you tick it in the
  Dungeon Focus card; nothing is read until then.
- **The Coach's tip *May flee and bring more enemies*** (M20, [SPEC-04 §11](docs/specs/SPEC-04-alerts-coach.md)): its switch is on and
  *Signal: may flee* can be turned on and off on the *Features* page, but **the tip stays silent**: it needs the number the game uses
  for a *humanoid* creature, which only probe P16 can give, and the addon keeps that constant empty (`Abilities.CREATURE`, its
  proposed value) rather than guess it. While it is empty no enemy health is read for it.

The *What's new* window tells about `1.0.0` (four short pieces, no detail page) and, below, about `0.24.0` and `0.23.1`; the
entry of `0.23.0` left it, as only the three latest versions are kept.

**Not verified in the game.** Nothing of this release has been tried in the real client: not the time to pull (it needs the threat
numbers of mobs other than the target, and the first game tests found most threat secret in a dungeon),
not the count before a pull (probe P13), not the *may flee* tip (probe P16, and the number above), nor the popup's new entry. The
owner runs the in-game checks after this release ([release checklist](docs/checklists/release.md)); the full long suite was not run
before the tag, by the owner's decision, only the long tests these switches touch. The news texts in the 23 languages besides English
and Italian are machine-translated; the Italian ones were read and approved by the owner on 2026-12-22.

### Changed

- **The three last developer switches are on** (`Core/Features.lua`): `timetopull`, `preaggro`, `coachflee`. Every switch of the
  file is now on. The offline suite still starts with these three off unless a test turns them on or asks for the shipped
  switches (`Tests/lib/harness.lua`, as for the nameplates), and the shipped set is checked by `Tests/test_features.lua` and
  `Tests/test_release_defaults.lua`. `/atw debug`, *Features*, says `off: none`; *Features (player)* says `functions: 40, working: 27`
  on a new installation (*Time to pull* and *Signal: may flee* join the 25 of `0.24.0`; *Count hostile nameplates before a pull* is
  optional) and `not available: 0`. `Tests/long/test_memory.lua` measures with `preaggro` and `coachflee` on too.
- **The news of `1.0.0`** (`AzerothThreatwarden_News`): `Data/Releases.lua` holds 1.0.0, 0.24.0 and 0.23.1, `## X-News-Latest` is
  `1.0.0`, and the 25 language files have the eight new texts and no longer those of 0.23.0. The self-test of `tools/check_news.py`
  and the window's tests no longer lean on the shape of the third kept version (they make their own), and the design previews of the
  popup, the *Features* page (nothing *not available in this version* any more) and the *Info* page (the version) are redrawn.

## [0.24.0] - 2026-12-21

### What you get

**The *What's new* window.** After an update, once for each version and account, in a quiet moment (never in combat, in an
instance or over another window), a card with the addon's logo behind the text tells you what changed in the release: a summary of
up to four pieces and, where it helps, a page for each piece like a small guide (what it is, two or three steps, a button that
opens the setting). It is in all 25 languages. A button, ***What's new***, under the version on the *Info* page opens it whenever
you want, and a fortieth switch on the *Features* page, ***What's new after an update*** (in a last card, *The addon*, on in a
new installation), turns the automatic opening off. The first time, it tells about `v0.24.0` and, below, the two releases before it.
The window and its texts are a **fourth folder** of the zip, `AzerothThreatwarden_News`, which the game does not load by itself: the
addon loads it only when there is something to show (or when you click the button), so a login with nothing new leaves nothing
running. Untick it in the game's *AddOns* list if you never want it.

**Where the group distance labels go** (fix `group-distance-place`, [SPEC-11 §12.4](docs/specs/SPEC-11-vigilwarden.md#124-le-etichette)).
The distance band on the game's party and raid frames (the Vigilwarden option, off until you turn it on) now has a ***Position***
setting under its switches: **in the power bar** (the new default: the text alone, white with a black outline, at the right end of
the frame's mana, energy or rage bar, as tall as the bar at most), **below the frame** (the small dark label under its bottom edge;
where another frame lies right under it, that label takes the power bar instead) or **top right** (inside the corner, under the
little mark the heatmap draws on the frames). A change shows at once. Where the addon cannot read the bar (or the frame has none),
the label sits in a fixed strip of 8 points along the bottom of the frame. Before this release the label was a small dark box in the
bottom right corner; the owner's screenshot of raid-style party frames showed that the labels were drawn in the right place.

**A free scale for the nameplates** (fix `plate-scale`, [SPEC-10 §10](docs/specs/SPEC-10-nameplates.md)). The *Size* of the
Plateswarden plates is now a slider from **50 % to 200 %** in steps of 5 % (the same kind as the window's scale), instead of *Small*,
*Medium* and *Large*; those three became 80 %, 100 % and 125 % when you update. Everything the addon draws on a plate grows or shrinks
together, at once and in a fight too, and the thin lines stay one pixel wide at 50 %. The game's own plate and the area you click do not
change: at large scales the drawn plate is bigger than the area that takes the click, and nothing is promised about plates that overlap.

**Mob levels in colour, as in WoW** (fix `level-colours`, [SPEC-11 §6.3](docs/specs/SPEC-11-vigilwarden.md#63-il-margine-e-lo-stato)). The
level number on each Plateswarden plate takes the colour of its difficulty for your level: grey and green below you, yellow within
two levels, orange 3 and 4 above, red 5 and 6, and **purple** from 7 above and for `??` (it was red). The names in the Vigilwarden
panel use the same scale. It works with Vigilwarden unticked, and the numbers recolour when you level up.

**Not verified in the game.** Nothing of the popup has been tried in the real client yet: not the loading of the folder on demand,
the moment it opens, the window and its logo, the button, nor the fonts of the other alphabets. Everything above is checked offline on the simulated client
only, as the rest of the addon; the in-game checklist is [M25](docs/checklists/M25.md). The texts of the news folder in the 23 languages
besides English and Italian are machine-translated; the Italian ones were read and approved by the owner (the pieces added for the group
labels, the plates' scale and the coloured levels on 2026-12-22).

### Added

- **The What's new popup** (M25, [SPEC-13](docs/specs/SPEC-13-whats-new-popup.md),
  [ADR 0036](docs/adr/0036-the-whats-new-popup-is-a-folder-loaded-on-demand.md),
  [#275](https://github.com/Finland6738/azeroth-threatwarden/issues/275)), now **on** (the developer's switch `news` of
  `Core/Features.lua`) and in the package.
  - *What decides* (M25.3): at the login `Data/WhatsNew.lua` asks seven questions, and the first *no* ends it with no frame, event,
    listener or tick left; with something to show it waits for a quiet moment (no fight, instance, film, hidden interface, window of
    the game or of the addon, demo; ten seconds after the login, five minutes at most), then loads the folder and opens it in the next
    frame. The version is remembered for the account (`newsSeen`) only once the window is on the screen; a folder that is unticked,
    missing or of another version is left alone, with the reason in `/atw debug`, *News*. The addon never changes the AddOns list.
  - *The data* (M25.4): `AzerothThreatwarden_News/Data/Releases.lua` holds the three latest versions (0.24.0, 0.23.1, 0.23.0) and
    `Locales/` its 25 files; English is the source, Italian was read and approved by the owner, and the other 23 are machine-translated and wait for a native speaker.
    `tools/check_news.py` (in `tools/check_docs.py`) refuses a version without its entry or its text in any language, a text
    over its length, an unknown icon or destination, and a wrong `## X-News-Latest`; `tools/check_fonts.py` fits every text in the
    window; `tools/release_notes.py --promote` stops for a version with no entry.
  - *The window* (M25.5): the summary, the detail of a piece with its steps and the button of its setting, the dots and arrows, the
    other versions, a card without a dark veil that is dragged aside and closed by the cross, Esc or a fight that starts; it takes no
    key and follows the scale of the windows, never under 75 %. The logo (`Media/logo_news_256.tga`, `tools/make_media.py`) shows
    through at 18 %, and every text keeps at least 4.5:1 over it in the three themes (a test of the shipped file). The folder takes
    171 KB loaded and 425 KB with the window drawn (limit 553 KB, its own).
  - *The button, the switch and the destination* (M25.6): ***What's new*** on *Info* (it says under itself why it could not open: unticked,
    missing, of another version, cannot be loaded, *After combat.*); the fortieth row of the *Features* page; and `View.ShowCard(name)`,
    which opens the *Settings* at any of the twelve cards a piece names (`/atw view` is its first case). Eight keys in the core, in 25
    languages.
  - *The check of a release* (M25.4, M25.7, M25.R): a version cannot be prepared without its entry. The in-game checklist
    ([M25](docs/checklists/M25.md)) says how to see the popup twice (the saved value is per account).

### Changed

- **The group labels have a place of their own** (fix `group-distance-place`): `settings.vigil.group.place` (`bar`, the default, `below`,
  `corner`; account, no new schema) and the control *Position* in 25 languages, dimmed with its reason while the part is off like its
  neighbours. `Compat.RaidFrames.Collect`, asked for the group bands only (`members` true), also reads the power bar of each frame in the
  same pass, out of combat, with the same guards (`rawget` of `powerBar`, or `ManaBar` on a classic party frame, then `IsVisible`,
  `GetRect` and `GetEffectiveScale` under `pcall`): a bar that is missing, hidden, secret, failing or outside its frame is no bar and the
  fixed strip of 8 points, scaled as the frame is, takes its place. It still writes, hooks, anchors and parents nothing of the game's
  ([ADR 0021](docs/adr/0021-raid-frames-are-only-overlaid-never-touched.md), dated note), and the heatmap's call is unchanged in result
  and cost. `/atw debug`, *Group range*, says the place and how many power bars were read and strips used. The outlined white text
  needed the first font object with a flag (`SmallOutline`, `OUTLINE`) and a white that does not follow the theme
  (`Theme.TextWhite`). *Top right* starts 7 points under the frame's top edge so that it never meets the heatmap's mark; a label
  *below* a frame goes back to the power bar where another frame is right under it, or the screen's edge. Not verified in the game: the
  name of the bar's field on Forever's frames (P20), and whether the text can be read.
- **The plates' size is a scale** (fix `plate-scale`): `settings.plates.scale` (0.5 to 2, steps of 0.05, default 1, rounded like the
  window's) replaces `settings.plates.size`. At the load of the account `Config.ConvertPlateSize` turns *small*, *medium* and *large* into
  0.8, 1 and 1.25 in the settings and in any profile that holds a `plates` table, keeps a scale already chosen, sets a wrong word aside in
  `corrupt` and drops `size`; **no new schema**, so that a return to v0.23 only finds the default size ([SPEC-02
  §3.18](docs/specs/SPEC-02-data-model-storage.md)). The lines of one point (the fill's edge, the ring, the unknown reaction's dashes and
  ticks, the target's line) are one pixel wide at least (`Parts.Rescale`, redrawn at a change of the scale or of the display); the
  rest follows the frame's `SetScale`. `/atw debug` says *scale 100 %*. The pool alert keeps its own three sizes and their words.
- **The difficulty has a purple** (fix `level-colours`): `Proximity.Difficulty` gives `purple` from +7 and for `??`, `red` only for +5 and
  +6; the state's steps (green and grey one lower) and the 45-yard radius of `??` do not change. The token `diff-purple` is in the three
  palettes, dark and light, at least 4.6:1 on `bg` and the two surfaces, far from `diff-red` (ΔE at least 16 in every vision the palette is
  for) and from `near-careful`, the other purple (at least 8): `#CC66FF` / `#8B0F9E` (standard, dark themes / Aurora), `#BE6DC7` / `#6F3473`
  (red-green friendly), `#D056F5` / `#591173` (blue-yellow friendly). New `Data/LevelColour.lua` in the core (`ns.LevelColour.Token`): it
  reads the player's level and the game's grey limit once per change (when the plates turn on, `ENTERING_WORLD`,
  `PLAYER_LEVEL_CHANGED`, with the event's new level; listened to only while the plates are on) and says `LEVEL_COLOURS_CHANGED`; the plates' `PlateLevel` text takes its colour with
  the theme's own variant, `text-2` when the player's level is not known (`??` stays purple), and no number for a secret level. No read
  per plate: the 40-plate budgets are as before.
- **The package has four folders** (M25.R): `AzerothThreatwarden_News` joins `AzerothThreatwarden`, `AzerothThreatwarden_Plateswarden`
  and `AzerothThreatwarden_Vigilwarden` in the zip (`move-folders` of `.pkgmeta`; `HELD` of `tools/check_package.py` is empty again).
  The package check requires its texture, `Media/logo_news_256.tga`. Install all four from the **same** zip; the *News* folder is
  left alone when it comes from another version, and the *Info* button says so.
- **The *Features* page has 40 rows in eight cards** (was 39 in seven); `/atw debug` counts 40, 25 working in a new installation, and has a
  *News* section. The note of the new function begins with a capital in every language.
- **More room in the memory** (M25.6, no visible change): the 104 rules of `Core/Config.lua` that were a table each are two shared ones,
  about 18 KB, against about 6 KB for all of the popup's part in the core: **5 206 KB** after loading in the whole long suite (limit of
  `Tests/long/test_memory.lua` 5 210, down from 5 245; the addon's limit stays 5 400 KB). The mock client learned folders loaded on
  demand and the game's windows.
- **The memory after loading is back under its limit** (fix `memory-after-loading`, no visible change): the group label place, the free
  scale and the level colours added about 29 KB, and the whole long suite measured 5 235 KB after loading, over the 5 210 of
  `Tests/long/test_memory.lua`. Vigilwarden's proximity made its 40 rows at the login, one per nameplate token and about 1.4 KB each,
  with the setting off too (its default): 58 KB. A row is now made the first time its plate counts and kept for the next mobs of that
  plate, so nothing is made after the warm-up, as before (`Proximity.stats.made` counts them). No limit was raised.


### Built behind switches (not in this release)
- M11.1: specification of *Time-to-Pull per mob* (SPEC-07 §8, behind the `timetopull`
  switch): in the Dungeon Focus a *Pull in* column with the seconds until the closest unit **may** take each mob
  (`~4 s`, predicted, rounded up, only up to 10 s and never with low confidence), and in its tooltip the trend, the raw
  percentage and the net threat per second, estimated only from raw threat values that are readable and not secret.
  For each mob the two closest units that are not the holder or a designated tank are read on every read of it; a time
  needs at least 5 readings over 2 s in a 5 s window, so the rotation reads the mobs near the pull on every tick,
  within half of its budget and without a single extra read. *State only* mobs show their state without a time,
  unreadable ones stay *Unknown* with the reason; the time changes no state, alert, recording or saved data, and is
  only a tie-break in the order. The rule that other mobs have no trend (MT-07, ADR 0019) holds with the switch off;
  both have a dated update. Proposed answer in SPEC-09 Q41; decisions SPEC-00 D39–D41.
- M11.2: the data side of *Time-to-Pull per mob*, behind the new `timetopull` switch (**off**; nothing is shown yet,
  the *Pull in* column is M11.3). For each mob the tracker follows the two candidates with the highest scaled
  percentage (not the holder, not a designated tank; one since M11.4) and reads them on every read of the mob, each with a ring of 16
  samples made with its slot; a ring restarts on a gap, a new holder, the unit leaving the pair, the slot changing
  hands, the roster and the start or end of a fight. A mob gets a time only with at least 5 readings over 2 s and
  medium or high confidence; a secret, *state only*, stale or holder-less mob never has one, and the net threat per
  second comes only from readable raw values. The *hot* mobs (a followed unit near the pull) are read on every tick
  after the marked and DANGER ones, within half of the read budget, never over it, allocating nothing; the monitored
  mob takes the monitor's own time and feeds its rings from the monitor at most every 0.5 s. With the switch on the
  order compares the margin in whole points and puts a mob with a time first on a tie, and `/atw debug` has a
  *Time-to-pull* line. With the switch off the tracker reads exactly as in v0.10.0, tick for tick (a test compares the
  trace), and the monitor does not change.
- M11.3: the time to pull on screen, behind the same `timetopull` switch (**off**). In the list of the Dungeon Focus,
  in the Monitor tab and in the mob window, a ***Pull in* column** left of the percentage: `~4 s` with the predict icon
  (dimmer with medium confidence), `—` without a time, nothing on an unknown row, never `0`. The room comes from the
  middle of the row: the name of who holds the mob goes first, then the name of the closest, and the time and the
  percentage stay at the minimum width in both languages. A row's tooltip gives the time (*may*, *about*, predicted),
  the trend, the raw percentage, the net threat per second and the age, each with its category, or why one is missing.
  The pull bar adds the time to the riskiest mob (*Close · ~4 s*), says *A mob may change hands in about 4 s* when no
  other mob is in Warning or Danger, and its tooltip the nearest pull. The words-only marks drop the icon, not the
  number; the demo gives invented times. With the switch off the list and the bar are as before. Not verified in game.
- M11.4: the cost of the time to pull, measured offline in long pulls of 8 and 12 mobs (mixed outcomes, stale mobs,
  pins, mobs forgotten and coming back, a `/reload` in combat) against the same pulls with the switch off. Each mob now
  has **one** followed unit instead of two (SPEC-09 Q52): with two the mobs tick cost 8–17 % more than with the switch off, over the 8 % limit;
  with one, and with repeated work removed, 5.7–7.6 % more with the pull bar or the list. A mob of the rotation gets a
  time and a net threat only for its highest candidate. The monitor's tick costs about 1.5 % more and its budget does
  not change; the rings take about 25 KB, made once. Offline numbers on a simulated client: not verified in game.
### Documentation

- M25.1: the specification of **the What's new popup** ([SPEC-13](docs/specs/SPEC-13-whats-new-popup.md), milestone M25,
  [#275](https://github.com/Finland6738/azeroth-threatwarden/issues/275)): after an update, once for each version and account and
  only in a quiet moment, a card with the addon's logo behind the text shows the news of the release, a summary of up to four
  pieces and detail pages where they help, in all 25 languages. The
  window and its texts are a folder that the addon loads only when there is something to show
  ([ADR 0036](docs/adr/0036-the-whats-new-popup-is-a-folder-loaded-on-demand.md)), because it is used for a minute after an update and
  the addon's memory after loading has a limit (5 261 of 5 400 KB in `v0.23.1`). The logo without its dark backdrop
  (`assets/logo-news.webp`, made by `tools/make_media.py`) at 18 % keeps every text at 4.5:1 or more in the three themes, measured by
  `tools/mockup_news.py`. Nineteen design previews (`news-*`); questions Q161–Q164 (Q162 answered by the owner on 2026-12-21: it comes out as `v0.24.0`).
- M25.7: the in-game checklist of M25, [`docs/checklists/M25.md`](docs/checklists/M25.md), for the owner: the build it needs, the 40 rows, two ways to
  see the popup twice, the reasons to wait, what `/atw debug` *News* answers, the look in three themes, Korean and Russian, and Q161–Q164. Nothing is tried in the game.

## [0.23.1] - 2026-12-20

### What you get

A patch release: fixes only, found in the first tests of `v0.23.0` in the game. No new feature, and no switch changed
(`coachflee`, `timetopull` and `preaggro` stay off; `ccannounce` and `poolalert` stay off until the player turns them on).
**In `v0.23.0` nothing periodic ever ran in the game** (the client's ticker was not what the addon expected), so the threat
on the nameplates, the proximity signal and the recordings did not update; that is fixed. The addon's own fonts now load,
so the interface looks different, and names in Korean and Chinese show. The nameplate badge is a round pill and the
disc is over the bars, the pool alert goes away and can be moved, the last fight stays in the windows until the next one,
and raid markers come back on the nameplates. All of it was checked offline on the simulated client and **still has to be
confirmed in the game**.

### Changed

- **A little more room in the memory** (M25.2, no visible change): `since` and `probe` of the API catalogue of
  `Core/Compat.lua` are comments next to each entry instead of table fields (about 21 KB); `Tests/test_compat.lua` reads
  them from the file and fails if an entry loses either.

- **The data of a fight stays in the windows until the next one starts** (owner's request in the first tests of `v0.23.0`,
  [ADR 0037](docs/adr/0037-the-last-fight-is-a-frozen-copy-only-the-windows-read.md)). When the fight ends, or when the
  mob you follow dies and you follow no other, the Monitor, the Dungeon Focus and the *MOBS* window keep the **last valid
  readings**: the mob, who held it, the rows with their percentage, margin, state and order. They say that they are not
  live: muted colours, a *Last fight* tag next to the mob's name, and the footer *Ended 25 s ago · last readings, not
  live* (or *Target died*). No trend, prediction, heat or click on them. Changing or clearing the target after the fight, or
  a change of the group, does not touch them; the next fight starts clean. Before, the rows turned *Unknown* as the
  fight ended and vanished with the target. Alerts, Coach, nameplates and recordings never read the kept data, nothing of it
  is saved, and a fight in which nothing could be read shows the messages of before. Not tried in the game.
- The addon takes about 120 KB less memory after loading: a table that only the recordings need is made by the first one.

### Fixed

- **Raid markers on the nameplates.** A mob marked with the skull, the cross or another raid marker had none on the plate of
  Plateswarden in a dungeon. The game most likely keeps the marker secret from addons, and the addon left a secret marker
  out; it is now handed to the game's own image without being read (ADR 0024, updated). `/atw debug`, *Nameplates*, says how
  many markers are on screen and how the game answered (readable, secret, none, failed), which tells whether that was the
  cause.
- **The state badge is a real pill, and the nameplate's is smaller; the disc at the left of a plate is over every bar**
  (found in the first tests of `v0.23.0`). *(1) The pill:* in the game the badge's rounded corners came out nearly square (its
  `rr_fill_8` 9-slice is cut by the client at 12-18 points of height, as the Settings switches were). It is now drawn
  with `Widgets.PillShape` (two halves of the `circle` texture and a strip of its middle column, anchored to the frame's
  edges and to each other, so they meet exactly at any width, whole or not, and follow it), the helper of the switches,
  shared. Everywhere (threat list, header, focus, Coach strip, reports, replay, raid overlay, Settings preview) only the
  corners change; the sizes are the same. `badge.fill` is now that pill (`:Tint`, `:GetVertexColor`): theme and palette
  changes repaint its three parts through one registration. *(2) On the plates* (the owner's choice *B, smaller*) the
  badge is 12 points high instead of 14 (the `small` form: icon 8 instead of 10, padding 4 and 23 in all instead of 5 and
  25), the word stays at the badge font's 9 points; its right edge is still 11 points left of the bar and centred on it;
  *Compact badge* is now a perfect circle of 12. All the places agree (`Parts.SLOTS.badge`, `PlateBadges`,
  `StateBadge.pad`). *(3) The disc:* the classification disc reaches 4 points under the bar, where the target's line (and
  the cast bar) are, and the line was drawn across it; the disc, its ring and its icon are now over the target's line, the
  dashed contour, the hatch, the health bar and its back and the cast bar with its icon and lock, whatever is shown (the
  line and the contour went to the layer under them, and the frame of the parts is above the cast bar's frames); the texts
  stay over the disc. *Not seen in the game:* the roundness of the pill and the order of the layers were checked on the
  test client, whose frames and slices were kinder than the real ones before; the 9 point word inside 12 points in every
  script is checked for width with the fonts' real advance widths, not for height. Memory: a badge now has three
  textures, so the pill is made when a caller first sets a state (a badge nobody has drawn costs none) and a badge that only
  measures the words (`opts.bare`) has none; the limits are the same.
- **The pool alert no longer stays on the screen, and can be moved when it appears** (found in the first tests of
  `v0.23.0`; the cause of the reported case is not proven). *(1) It always goes:* the window is hidden at a deadline of its
  own (0.6 s) even if the fade's animation never finishes (the interface hidden with Alt-Z, a cinematic), the alert's tick
  runs under `pcall` (an error ends the alert, not the tick), is started again when the Scheduler no longer has it, and a
  check by a timer of its own settles the alert even with no tick at all (on `v0.23.0` the client's ticker never ran, so no
  tick ever ended an alert; that is fixed apart, and this timer no longer depends on it). *(2) Periodic damage:* a poison or curse that hits
  every 2 seconds, or two together, kept the alert up as one long run. Now an alert whose hits never pause goes away after
  **8 seconds** and that school does not raise it again until its hits pause for more than 2.3 seconds; another school still
  can. Proposed answer in SPEC-09 Q160, applied until you decide; one constant, `PoolWatch.LIMIT`. *(3) Moving it:* **hold
  Shift and drag the window with the left button whenever it is on screen, in a fight too**; it takes the mouse only while
  Shift is down, so it never eats a click in play, and it saves the place per character. *(4) The card:* *Move the window*
  is now the first button, in the accent colour, right under the switch; closing the Settings window locks the unlocked
  window and saves it (the sample no longer stays); a fight that starts cannot leave the window locked for good.
  `/atw debug`, *Pool alert*, has a second line (state, time up, longest, alerts cut by the limit, ticks restarted, steps
  failed, last counted hit) and the window's line counts the deadline's hides and the moves with Shift.
- **No periodic reading ever ran in the game.** On WoW Forever the object a timer returns is not a Lua table; the addon asked
  for one and took every timer it started as refused. The threat on the nameplates was read once at the start of a fight and
  then only for the monitored mob, the other mobs were read once, the monitor moved only with the game's events, and no
  fight had a row to record, so every recording was dropped. The addon now keeps a handle of its own, and
  `/atw debug` (*Scheduler*) says when a tick could not start.
- **The addon's fonts were never used in the game.** Every font object of the interface (25 of 25, as `/atw debug` showed
  on `v0.23.0`) used the game's own font, whatever the setting, because the client's `SetFont` of a font object answers
  nothing and the addon took that for a file that does not load. A file is now tried on a FontString, which answers, and
  the font object is set only if it loads. **The whole interface therefore changes in the game from the game's font to
  the designed Outfit, JetBrains Mono and Orbitron** (and the Noto Sans files for Cyrillic, Greek, Vietnamese,
  Romanian and Japanese), and the text widths change with the face: the layouts that measure their text follow it, and the
  fixed rooms were checked offline with the fonts' real advance widths; the look in the game was not seen. The setting
  *Font: game* still gives the game's font. The same test made the *Language* card refuse every language of another alphabet (Russian, Korean, Chinese,
  Greek, Japanese…) as *No game font*: they can be chosen again. The test client now answers `SetFont` as the dump says, which is what hid this.
- Nameplates: the threat badge could be missing for a whole fight on a mob whose plate was on screen before the pull. The
  addon learned that a mob had entered combat only from a game event; when that event does not come, or comes too early,
  the mob was taken as out of combat. The tick of the threat on the plates now asks again for the plates without a badge,
  so it comes within half a second.
- Nameplates: the badge no longer vanishes or turns to *Unknown, stale* for a moment when the monitored mob changes (for a
  healer, each time the tank changes target).
- Coach: the tool of a tactical advice (*Interrupt*...) is chosen at most once a second, as specified; it was chosen again
  at every cast, which the fix above would have made frequent.
- `/atw debug`: the *Nameplates* section says why plates show no threat badge, now and over the last fight, how often the
  combat of a mob had to be corrected, and how many badges were drawn; *Recording* says why fights were dropped (too
  short, no mob monitored, nobody on its list) or not recorded.
- Names written in other alphabets (Cyrillic, Greek, Vietnamese, Romanian, Japanese, Korean, Chinese) showed as empty
  boxes in the bars of the Monitor and elsewhere, because the addon chose a font by the language of the interface and
  of the client and never by the text. The font of a **name** now follows the text
  ([ADR 0035](docs/adr/0035-the-font-of-a-name-follows-the-text-and-korean-and-chinese-are-bundled.md)): ordinary
  names keep Outfit, and any other script is drawn with Noto Sans, Noto Sans JP, **Noto Sans KR** or **Noto Sans SC**
  (new, about 4.8 MB in the addon, 2.4 MB in the download) at the same role and size, in the Monitor's rows, header and
  tank line, the Dungeon Focus, every tooltip, the reports, the timeline, the replay, the analytics, the alerts and tips
  of the coach strip, the export box and the Vigilwarden panel. Korean and simplified Chinese can now also be chosen as
  the interface language on a client that has no font for them. Still boxes: Arabic, Hebrew, Thai and Hindi, the rare
  or traditional Chinese characters outside GB 2312, and letters a font lacks when two scripts mix in one name; the
  names on the plates of Plateswarden keep the Latin font. **Restart the game once after the update**: the game reads
  new font files only when it starts. Not tried in the game.
- The settings switches are now small, fully round pills (34 x 18, 28 x 16 for the small ones) drawn with two end caps and a strip
  instead of a 9-slice, which the client drew with half-round corners; the click area is unchanged (44 x 26).

## [0.23.0] - 2026-12-16

### What you get

- **A *Features* page in Settings**: one on/off switch for each of the 39 functions of the addon. A function you turn
  off draws nothing, runs on no timer and is not listened for, and nothing you saved is deleted. *Turn on all but the
  optional* brings the usual ones back.
- **Two new things, both off until you turn them on:**
  - **the crowd control announcement**: one message in your party or raid chat for each crowd control you suffer
    (*I am crowd controlled*; in *say* inside instances). It is the only text of the addon that other players can read.
    Nothing is posted unless you turn it on; the *Features* page's button never turns it on;
  - **the ground pool alert** (Vigilwarden): a *MOVE!* window when hits of the same magic school follow one another
    closely. It is a **hypothesis**, not a detection, and it makes no sound.
- **Fixes**, listed below: a possible stutter on a change of role profile, events still listened to with a function off,
  an invisible panel left on the screen, and a cheaper *Reset settings*.
- **Not verified in the game.** Nothing of this version has been tried in the real WoW Forever client, nor anything of
  `v0.20.0`, `v0.21.0` and `v0.22.0`: not whether the game tells an addon about a crowd control or a hit's school, nor
  whether the group can read the message, nor the new page. This is the version the in-game checks are run on
  ([docs/checklists/release.md](docs/checklists/release.md)).
- Still switched off: the Coach's *may flee* tip, the *Pull in* time per mob and the pre-aggro count.

### Added

- M24.3: **the crowd control announcement, its data and its chat message**, behind the `ccannounce` switch, on from this version, and **off until you turn it on**. With your own option on, each crowd control the player
  suffers gives **one** message in the party or raid chat (*I am crowd controlled*), or in *say* inside instances; an update
  repeats nothing, and what cannot go out at once is dropped. The type, the health and the time left are added only where the
  game lets them be read, which its documentation says is never today. Silent when alone, dead or a ghost, in battlegrounds
  and arenas, in the demo, while the chat is closed to addons, and whenever the game does not say; at most 4 messages in
  10 s; after a message the game blocks, nothing more until `/reload`. No name, spell, link or control character is ever in
  the text. Two settings, off by default and never in the role profiles (no new schema), twelve keys in the 25 languages
  (machine-translated). One door and one caller, checked by the tests (ADR 0033); the whole suite now fails on any chat call
  a test did not expect. A *CC announcement* section in `/atw debug`, counts and fixed words only. Not verified in game.
- M24.4: **the announcement's card**, *Crowd control announcement*, after *Signals*: the switch and the channel, a plain note that others read it, the message as they will read it (the fixed
  sentence, and the full form presented as what the game normally hides), when it is silent, a line when the game blocked
  a message or has no chat for addons, and the reasons of its disabled controls (with Vigilwarden). Thirteen new keys in the
  25 languages (machine-translated). The texts that said *nothing is posted in chat* or *nothing leaves your computer*
  (About page, TOC notes, README, manual, CurseForge page, architecture) now name the one exception. Not verified in
  game.
- M24.5: **the ground pool alert, its data** (its window and card are M24.6, below), behind the `poolalert` switch, on from this version, and the player's own option (**off** until you turn it on). Hits of the same magic school that follow one
  another closely (the third, each at most 2.3 s after the one before) raise an alert that ends about 2 s after the last
  one. It is a **hypothesis**: the game gives neither what hit the player nor where a pool is, and the amount of a hit is
  secret and is never looked at. Physical hits, heals, dodges, misses, resists and immunities never count; a secret or
  strange value is no hit. Nothing is listened to unless the switch, the option and Vigilwarden are all on, nor in the
  demo; an event costs at most 398 Lua instructions and 0 bytes, and nothing runs without an alert. A *Pool alert*
  section in `/atw debug`, three saved keys (no new schema). No sound, no chat. Not verified in game.
- M24.6: **the ground pool alert's window and its settings**, in Vigilwarden. *MOVE!*
  between three chevrons a side that point outwards, *You may be standing in a pool*, six segments, the school with one
  of seven new icons of its own, the hits in a row and *hypothesis*; *Hits stopped* when they end. It never uses a state
  colour or says *safe*, takes no click while locked, and stands still with the animations off. Out of combat the card
  unlocks it (dashed edge, handle): mouse or arrow keys, three sizes, *Starting position*, `/atw reset`; a fight locks it.
  Twenty-two new keys in the 25 languages (machine-translated), measured with the real fonts by `tools/check_fonts.py`.
  The interface between the core and Vigilwarden is now 4. The design previews are drawn from the addon's files.
  Not verified in game.
- M23.2: **the player's feature switches, their data** (behind the `featuretoggles` switch, on from this version). The 39 functions of SPEC-03 §8.2 as a list (`Data/FeatureToggles.lua`): the key
  that turns each one off, whether it works now, and the first reason when it cannot be used (not in this version, module
  not loaded, not offered by the client, another function to turn on first). Twelve new saved keys, all on, for the
  functions that had none; four of them follow the role profile. No new schema: every choice saved by schemas 7, 8 and 9 is
  the same after two loads. *Turn on all but the optional* turns on one function a frame, never one of the eleven
  optional ones and in no case the crowd control announcement, which has a test of its own. A *Features (player)* section
  in `/atw debug`. Not verified in game.
- M23.3: **the *Features* page of the Settings window**, behind the `featuretoggles` switch, on from this version: one on/off switch
  for each of the 39 functions in seven cards, between *Settings* and *Info*, built the first time it is opened. A
  function with a card of its own is moved by both, since they write the same setting. A switch that cannot be used is
  dimmed and says why in its row (not in this version, a module not loaded, not offered by the game client, another
  function to turn on first), also without Vigilwarden; with it the tooltip says the same. The button *Turn on all but the
  optional* asks twice and turns the functions on one a frame; it leaves the eleven optional ones as they are and never
  turns on the crowd control announcement, which has a test of its own. 69 new texts in the 25 languages (machine-translated, waiting for a native speaker). Opening *Settings* with
  every shipped switch on costs the same as before, the page one frame of its own, and *Reset settings* stays within its
  limit. Not verified in game.
- M23.3b: **the keyboard on the *Features* page**. With the pointer over the window and
  out of combat, Tab and Shift+Tab go from the button through the rows (the left column, then the right), Space or Enter
  uses the one chosen, a 2-point ring of the text colour shows it and the page scrolls to it. Rows that cannot be used are
  reached too, to read why; Space does nothing there. The two-click button works from the keyboard, and its first click is
  taken back when the focus moves away. Every other key, Esc and the movement keys included, goes to the game; nothing is
  heard in a fight (it lets go the moment one starts), with the pointer away, with another page shown or on a client
  without `SetPropagateKeyboardInput`. The keys never turn on the crowd control announcement but on its own row. Idle
  costs nothing; no budget changes. Not verified in game.
- M23.4: **the switches of the *Features* page really turn things off** for the Threat Monitor window, the alerts, the Coach
  (with its signs of role, pet and *may flee*), the crowd control announcement, the recording and the other mobs . A function turned off registers no
  game event, draws nothing, runs no tick and reads and writes nothing of its own, in a fight and out of it; turned on again
  it works at once, with no `/reload`, also in a fight. The *Threat Monitor window* is the window, **not the reading of the
  threat**: with it off the Monitor tab is not there and no rule opens the window, but the recording, the Coach on the plates,
  the sound of the alerts and the mob window go on; `/atw`, the minimap button and the Addon Compartment open the Reports tab,
  or the Features page when the reports are off too; `/atw demo` and `/atw view` say it is off. The roster and the monitored
  mob, which several functions share, stop with the last of them and start again with the first. Nothing you saved is deleted
  by a switch. Not verified in game.
- M23.4b: **the switches of the Reports family on the *Features* page really turn things off**: the Reports tab, the *Aggro lost* card, the timeline, the replay, Analytics and the export.
  The tab, the pages, the cards, the links, the menu entries and the buttons of a function turned off are gone, an open
  replay or export box closes and a comparison or a report being built stops; `/atw reports` and `/atw replay` say which
  function is off, *Notice after a fight* is dimmed with the reason, and with the Threat Monitor window off too `/atw`,
  the minimap button and the Addon Compartment open the Features page. What needs another function goes with it and comes
  back with the saved choice. **No recording is deleted or changed**; a fight recorded while the reports are off gets its
  summary when they are back. Turned on again everything works at once, also in a fight and with a report open, with no
  `/reload`. Not verified in game.
- M23.5: **the switches of Plateswarden and Vigilwarden on the *Features* page really turn things off**, which completes the page: every one of its 39 switches now has a test that turns its
  function off. New: *Your threat on the nameplates* keeps the addon's plates and takes away the badge, the percentage,
  the advice and the call icons, with the five settings of the *Plateswarden* card that draw from them dimmed; the
  tactical advice of the Coach, which reads the casts from those plates, stops with them. The distance questions to the
  game stop when neither the enemies near their aggro radius nor the group distance is on, and the shared readings stop
  when the plates or Vigilwarden were the only thing using them. With everything off, only ten game events stay registered
  and nothing runs on a timer. Not verified in game.

### Fixed

- **A change of role profile could stutter.** With the Settings window open, every setting of the profile drew the page
  again, up to 6,561,000 Lua instructions in one frame in the heaviest offline measure, where the limit is 1,000,000.
  The settings are now written together and the page is drawn once (783,000); a profile waiting for the end of a fight
  is applied in the frame after it. What a profile changes is the same.
- **The addon kept listening to the game with a function turned off.** With *Record fights* off, `UNIT_DIED`,
  `PLAYER_DEAD`, `ENCOUNTER_START`, `ENCOUNTER_END` and `PLAYER_LOGOUT` stayed registered for the whole session; with
  the Threat Coach off and a pet out, six events of its pet rules did. They now stop and come back with the function. A
  fight being recorded when the recording is turned off is closed and kept.
- **A panel could stay on the screen, invisible.** Turning off the enemies near their aggro radius (or Vigilwarden) in
  the middle of a fight made the panel transparent but never hid it. It is now hidden when the fight ends.
- ***Reset settings* does less work in one frame**, with no change to what it does or shows: in the heaviest offline
  measure with the replay open, from 977,000 to 521,000 instructions, and a click on the button in the Settings window
  from 1,191,000 (over the limit) to 700,000 (measured when it was made cheaper, before the settings of this version).

### Documentation

- M24.7: the in-game checklist of M24 ([docs/checklists/M24.md](docs/checklists/M24.md)), for the owner to run on
  `v0.23.0`: first whether the game tells the addon about a crowd control and lets the group read the message, and whether
  it lets it read the kind and school of a hit; then *Reset settings*, the announcement, the pool alert's data, window
  and card, and questions Q154–Q156. No code changed.
- M23.6: the in-game checklist of M23 ([docs/checklists/M23.md](docs/checklists/M23.md)), for the owner to run on
  `v0.23.0`: first whether the *Features* page is usable (it opens, a switch stops and restarts its function, saved data
  is kept), then the page, the keyboard, what every switch stops and questions Q142–Q143 and Q157–Q159. The full release
  check ([docs/checklists/release.md](docs/checklists/release.md)) is brought up to date for `v0.23.0`: every checklist
  M1–M24 and the ability table, a proposed order of the test sessions, three folders in the package, schemas 9 and 3.
  The M24 checklist no longer asks to use a settings card with the keyboard. No code changed.
- M23.1: the specification of **the player's feature switches**
  ([SPEC-03 §8](docs/specs/SPEC-03-threat-monitor-ui.md#8-le-funzioni-scelte-dal-giocatore-m23),
  [ADR 0034](docs/adr/0034-the-players-feature-switches-reuse-each-functions-own-key.md)): a *Features* page in Settings with one
  switch for each of 39 functions, what each one stops when it is off, why a switch cannot be used, and a button that turns
  on everything but the optional ones, never the message other players read. Found on the way, to be fixed by M23.2–M23.5:
  a switch of role profile with Settings open can do more work in one frame than the limit allows (fixed, M23.2), and a few game events
  stay registered with the recording or the Coach off. Thirty design previews with a before and an after; questions
  Q157–Q159. The plan of M23 has two more steps. No code of the addon changed.
- M24.1: **specification of the crowd control announcement and of the ground pool alert** (SPEC-12, milestone M24, built
  before M23 and released with it). The announcement is one chat message to the party or raid for each crowd control the
  player suffers, off by default, the only text the addon may ever write where others read it (ADR 0033, which amends
  ADR 0001). The type, the time left and the health are in it only where the game lets them be read: the client's own
  documentation marks all three as always secret, so the fixed sentence is what to expect today. The pool alert is a movable
  *MOVE!* window of Vigilwarden, raised by three hits of the same magic school close together and always worded as a
  hypothesis, because the game does not say where a hit comes from. Settings (SPEC-02 §3.25, no new schema), two switches,
  costs and tests for M24.2–M24.7, the first of which makes *Reset settings* cheaper before any setting is added; previews
  `vigil-pool`, `settings-announce` and `settings-pool`; new SPEC-09 questions Q154–Q156. M23's list now covers both, and
  M23.R turns their switches on. No addon code changes.

## [0.22.0] - 2026-12-14

### What you get

- **Two new Vigilwarden options, off until you turn them on**, on the *Vigilwarden* card of Settings:
  - **a hint for an enemy behind the camera**, out of combat: an arc below the middle of the screen when an enemy near its
    estimated aggro radius has its nameplate behind the camera. It is a **hypothesis**, it needs the enemies panel on, and
    no arc is not a guarantee;
  - **the distance of group members**: a small label on the game's party and raid frames with a **distance band** (such as
    *11–15 yd*) or *?*, never an exact distance, for healers and tanks (and damage dealers if you wish).
- **You choose the colour of what is on** (*Appearance*, *Active controls*): the theme's colour, as before, or teal.
- **Easier to read:** visible edges on fields, switches and buttons, stronger contrast in Aurora and Warden, and
  colour-blind palettes that also change the colours of messages.
- **Less work for the plates when your pet is out.**
- **Not verified in the game.** Nothing of this version, nor of `v0.20.0` and `v0.21.0` (the Coach's pet tips and all of
  Vigilwarden), has been tried in the real WoW Forever client: not whether the game answers that a nameplate is behind
  the camera, nor the positions and range questions about group members (probe check P20), nor the labels on the game's
  group frames. The in-game checks run on `v0.23.0`.
- Still switched off: the Coach's *may flee* tip, the *Pull in* time per mob and the pre-aggro count.

### Added

- **A hint for enemies behind the camera (M22.3, Vigilwarden; behind the `direction` switch, on from this version).** Out of combat,
  when an enemy the proximity panel marks *Careful* or *May pull* has its nameplate behind the camera, one arc appears
  below the middle of the screen: thin and open for *Careful*, thick with a dot for *May pull*, with *Behind the camera*
  and the state as a **hypothesis**. The tooltip of a row says whether that mob is behind the camera now, and the card says
  that no arc is not a guarantee, with the game's option for nameplates outside the screen when it is off or unknown. It
  works only with the proximity panel on, is off by default, asks nothing in combat and measures no nameplate. A new sheet of
  two arcs (`direction.tga`, our own drawing), two settings, 25 languages. Vigilwarden's interface with the core is now
  version 3. *Reset settings* costs less than before. **Not run in the game**: whether the camera's side answers on enemy
  nameplates is probe question P20.
- **The distance band of group members (M22.4, Vigilwarden; behind the `groupdistance` switch, on from this version).** A small label in
  the bottom right corner of each frame of the game's party and raid (the classic party frames too) says how far that
  member is, as a **band** such as *11–15 yd*, or *?*. It is never a number of yards as an exact distance, and no colour
  judges it. In the open world the band comes from the positions of the group members, and of nobody else; elsewhere from
  the game's own range answers about helpful spells, items and interactions; in combat only the helpful spells are asked,
  so a character without one has no label inside an instance. For healers and tanks, with a switch for damage dealers,
  off by default. The game's frames are only read, out of combat, never touched; a roster change in combat hides every
  label until the fight ends. Two settings, 25 languages. **Not run in the game**: whether the positions and the range
  questions answer about group members is probe question P20.
- **The colour of what is on is your choice.** In Settings, *Appearance*, *Active controls*: the switches, the chosen
  segment, the sliders and the field you are typing in take the **theme's colour** (the default, as before) or a
  **teal**. It applies at once and is saved for the account. In all the 25 languages.
- **Probe check P20, the camera and the group (M22.2;** `tools/probe/AzTw_Probe/Checks_Group.lua`, development only, never
  distributed; the addon is unchanged). With the watch on and at `/atwp run P20` it asks the game whether each enemy
  nameplate is **behind the camera**, apart with the game's option for nameplates outside the screen on and off, and
  whether the plate is a frame addons may not measure (it never measures one); about the members of the group, the range
  of the character's helpful spells, of the 21 items of SPEC-11 §12.3 and of two interactions, `UnitInRange`, and whether
  `UnitPosition` **answers** in the open world, in an instance and in combat. Only kinds, counts and yes or no are kept:
  no coordinate, distance, name or GUID. `/atwp run P20 frames` says which of the game's group frames can be read,
  `/atwp run P20 combat` is the 10-second trial of P19 on the group, `behind` and `target` help the owner's notes. Three
  proposed verdicts: the hint, the group bands, their first source. `tools/check_probe.py` checks these rules and tests
  them by breaking them one by one; P19 and P20 stay silent during each other's trial. Guide, release checklist, SPEC-08
  P20. **Not run in the game**: the owner runs P20 on `v0.23.0`.

- M22.5: the in-game checklist of M22 ([docs/checklists/M22.md](docs/checklists/M22.md)): probe check P20 part by part,
  the arc behind the camera, the group labels in and out of combat, taint, the open questions, and the themes and colour
  vision change. For the owner, on `v0.23.0`; **not run**.

### Changed

- **Colour-blind palettes reach further.** *Red-green friendly* and *Blue-yellow friendly* now also change the colours
  of messages (done, warning, error) in every theme, and in *Red-green friendly* the difficulty colours of names and
  Vigilwarden's *Careful* and *May pull* are further apart: some could not be told from one another. Checked with a
  computer simulation, not by colour-blind players.
- The footer of the Monitor and of the Mobs window no longer warns with its colour alone: old or poor data has an icon
  before the words, or `!` with *Words only*.

### Fixed

- **Contrast.** Fields, switches, menus, selectors and buttons have an edge you can see (it was nearly invisible in every
  theme). In Aurora the messages and their badges are darker, and in Warden the muted text and the error colour are
  lighter: every text reaches 4.5:1 on every surface. The colours and rules shared with Azeroth Accord are up to date.
- The chosen recording in Reports could not be seen in the theme Aurora (white on white). A chosen row now has its own
  colour and a bar at its side, in Reports, in the replay and in Analytics.
- In the theme Aurora the class mark beside a name shows for light classes too (a priest's was white on white).
- **The plates' cost with a pet out.** With the Coach's pet tips, one second with 40 plates and a pet still went over its
  budget of 220,000 instructions on the simulated client (about 232,000). A plate is now judged again only when what it
  shows or a sign of the Coach changes, and asks about the pet at most every half second: 195,800 with a pet, 175,480
  without. What is shown does not change, except that a new *On your pet* can take up to half a second longer to appear.

### Documentation

- **The distance band of a group member may come from its position (owner's decision of 2026-12-13, M22.2).** M22.4 may
  ask `UnitPosition` about **group members only**, in the open world and in the same instance, and use the range answers
  otherwise. What is shown is always a band, never a number, and the position of an enemy is still never asked. Written
  into SPEC-09 Q134 and Q150, SPEC-11 §12, ADR 0031 and M22; the API boundary test enforces it. That step changed no
  addon code.

## [0.21.0] - 2026-12-13

### What you get

- **A third folder, Vigilwarden.** The zip now has `AzerothThreatwarden_Vigilwarden` next to the addon and
  Plateswarden. Extract **all three**; untick *Vigilwarden* in the game's AddOns list, or type `/atw vw off`, if you do
  not want it.
- **Two new Coach tips about your pet:** *A mob is on your pet* and, as a hypothesis, *Your pet may have pulled on its
  own*.
- **A greyed-out setting says why** and what turns it back on (on at first, with Vigilwarden).
- **Off until you turn them on**, on the *Vigilwarden* card of Settings:
  - your threat next to the mouse pointer, over an enemy, in combat;
  - a flash of the game's taskbar icon on critical alerts;
  - **enemies near their aggro radius**, out of combat: a small panel with a **distance band** (such as *21–25 yd*, from
    the game's yes-or-no range answers) and an **estimated** aggro radius for hostile enemies with a nameplate. With it
    come a rest guard while you are away or standing still, one line for a ghost, and a **click on a row to target** that
    enemy by name; a mark on one nameplate has its own switch on the *Plateswarden* card.
- The panel never gives an exact distance or a position, does not see enemies without a nameplate, and never says an
  enemy will not attack. A click goes by name: with several enemies of the same name the game may pick another one.
- **Not verified in the game.** Nothing of this version's new work has been tried in the real WoW Forever client: not the
  click on a row, not whether the game answers range questions on enemy nameplates (probe check P19), not whether the
  estimated radius matches the server. The in-game checks run on `v0.23.0`.
- Still switched off: the Coach's *may flee* tip, the *Pull in* time per mob and the pre-aggro count.

### Added

- M20.2: the Coach's signs **Y1–Y3** (SPEC-04 §11), behind the new switches `coachpet`
  (on from this version) and `coachflee` (**off**: it waits for probe check P16). **Y1** *May flee and bring more enemies*: a followed mob that is a humanoid
  by its creature-type **number** (empty until probe P16, so Y1 never shows before it), not a player, not a boss, alive,
  with readable health under a quarter; a hypothesis with no number and no confidence, once per mob and fight, for 8 s,
  with a known stun, root or slow when `tactics` is on (never an incapacitate). **Y2** *Your pet may have pulled on its
  own*: the pet, on aggressive, entered combat with none of your actions in the 3 s before and your combat followed
  within 5 s; any doubt (you in combat already, also in the same instant, the pet's mode not readable) is silence.
  **Y3** *A mob is on your pet*: a fact, from the threat list or, when the holder is not known, from the mob's target;
  not alone with your own mob, not after the pet's alert, not with `alerts.pet` off. The Coach also asks them in the
  reduced contexts (alone with the mob, no monitored mob), each plate judges Y1 and Y3 on its own mob, also while SAFE;
  recorder codes `M`, `N`, `O`. New `Data/CoachSigns.lua`, `Compat.Unit.HealthBelow` (true, false or nil, never a number),
  `Compat.Pet.Mode`, the pet in the mock client, 9 keys in the 25 languages, `COACH_SIGN_CHANGED`. Not verified in game.
- M20.3: **Vigilwarden** as its own addon, behind the new switch `vigilwarden`
  (on from this version, the first whose zip has its folder) (SPEC-11 §3, SPEC-09 Q126, Q127). The folder `AzerothThreatwarden_Vigilwarden/` joins the core as
  Plateswarden does, with no saved data of its own; a module can now have a switch (`ns.MODULE_SWITCH`), and while it is off
  `JoinModule` refuses the folder: no card, no line of `/atw help`, no debug section, and `/atw vw` answers *This arrives in a
  later version.* With the switch on: the *Vigilwarden* card (on/off, or how to enable the module), `/atw vw`
  (`on`, `off`, `status`) and the *Vigilwarden* section of `/atw debug`. It has no part yet (M20.4–M20.6 add them). The keys
  `settings.vigil.*` are written with their defaults, per account, with no new schema; 12 new texts in the 25 languages.
  `tools/check_addon.py`, `tools/install_addon.py` and the tests know three folders; the package left the new folder out
  until this release. New wiki page *Vigilwarden*. *Reset settings*
  looks only at the rules of the settings, so the new keys do not take its frame over the budget. Not verified in game.
- M20.4: **disabled settings explain why** (SPEC-11 §3.6, #216), behind the new switch `explain`, in Vigilwarden:
  with the pointer on a setting that cannot be changed, its tooltip says why and what turns it back on, one reason at a
  time, the first to fix. The core only registers its 30 controls that can be disabled and asks
  `Settings.OnDisabledHover`; the table of reasons is the module's (`UI/SettingsWhy.lua`), so with the module unticked or
  a switch off no line is added to the settings of the core or of Plateswarden, and the few tooltips the core already had
  stay. An *Explain disabled settings* switch on the *Vigilwarden* card (on by default, SPEC-09 Q146), a count in
  `/atw debug`, 16 new texts in the 25 languages. Not verified in game.
- M20.5: **your threat near the cursor** (SPEC-11 §4, #214), behind the new switch `cursorthreat`, in
  Vigilwarden: in combat only, over an enemy that has you on its threat list, a small label next to the pointer with the
  whole percentage (*detected*), the state alone (*detected, state only*) or *Unknown* with the reason; nothing for a mob
  that does not list you. It takes the reading the monitor, the tracker or a plate already has when it is fresh, else
  reads at most once every 0.2 s (plus the lead when you hold the mob as its tank). The label never takes the mouse, costs
  nothing out of combat, and its offset, size and opacity are on the *Vigilwarden* card (on/off off by default, Q136). New
  `Data/MouseThreat.lua`, 7 new texts in the 25 languages. Not verified in game.
- M20.6: **the game icon flashes on critical alerts** (SPEC-11 §5, #209), behind the new switch `alertflash`, in
  Vigilwarden: with *Flash the game icon on critical alerts* on the *Vigilwarden* card (off by default, Q141), taking the
  aggro, losing the mob as a tank or reaching Danger flashes the game's icon in the taskbar, never the screen. Only for
  alerts about you, never in the demo or while alerts are muted, at most once every 10 s. The setting is inactive when the
  client has no such function or the alerts are off, and Vigilwarden says why. New `Compat.FlashClient`, a count in
  `/atw debug`, 2 new texts in the 25 languages. Not verified in game.
- M20.7: the in-game checklist of M20 ([docs/checklists/M20.md](docs/checklists/M20.md)): the switches in the installed
  copy, the two Coach signals, Vigilwarden in the AddOns list, the explanations, the label near the cursor, the flashing
  icon and the open questions. For the owner, on `v0.23.0`; **not run**.
- M21.3: the **distance band** in the core (SPEC-11 §2, #206, ADR 0031), behind the new switch `rangebands`. `Data/RangeBands.lua` makes a band (*beyond 10, within 20 yd*, detected) only from the game's
  yes-or-no range answers: the harmful spells of the character's book, a table of items from 5 to 45 yd and the two known
  interaction distances of the race, one question per range and at most 12 calls. Only a readable yes or no counts: a
  missing, secret or failing answer is no answer, never *out of range*, and without any the band is *unknown*. Never an
  exact distance, a midpoint or a position. In combat no item or interaction question reaches the game about any unit
  (Q148), and the data of an item are asked for once. New `Compat.Range`, `Compat.Unit.Race`, five API rows, the
  capability `ranges`, `RANGE_BOOK_CHANGED` on the Bus, a *Range bands* section in `/atw debug` without names, 5 texts in
  the 25 languages (the unit is the word of the game's tooltips, never converted) and the range answers in the mock
  client. The ranges come from LibRangeCheck-3.0 (MIT, numbers only). Not verified in game (probe P19).
- M21.4: the **data of the proximity to the aggro radius** (SPEC-11 §6, #207), behind the new switch `proximity` (only with `vigilwarden` and
  `rangebands`). `Data/Proximity.lua` gives a row to
  each hostile mob with a nameplate that is not in combat: its distance band (detected), its **estimated** aggro radius (20
  yd plus the difference of the levels, from 5 to 45, plus the player's correction), the margin from the near end of the
  band, the difficulty and the state *far*, *careful*, *may pull* or *unknown*, one step lower for a low-level mob and one
  higher for an elite or a boss. A plate whose answers cannot be read has no row and is counted; a row not read for 1.5 s is
  *unknown*; until every plate was read once the data say so. Out of combat only, in a group or an instance (or also alone,
  a setting), 5 steps a second with at most 8 plates each: 40 plates take one second. No name or GUID in the rows or in
  `PROXIMITY_UPDATED`. All the settings of M21 exist with their defaults (`settings.vigil.proximity`, `rest`, `click`; no new
  schema). New `Compat.Player.TrivialRange`, a *Proximity* section in `/atw debug`. A band now asks once, not at each
  question, whether the player is in combat. Not verified in game (P19, P10).
- M21.5: the **proximity panel** of Vigilwarden (SPEC-11 §6.5-§6.7, #207), behind the same switch `proximity`, and off by default in
  the settings (Q147). At most five hostile mobs, each with its name in the difficulty colour and level,
  the state as a word and a shape (*Far*, *Careful*, *May pull*, *Unknown*, never *safe*), its distance band (detected, or
  *distance unknown*) and its **estimated** aggro radius; a tooltip with where each value comes from, the formula and the
  offset; *+N more*; an empty line that says mobs without a nameplate are not seen, an *unreadable* line, the note when
  the game's enemy nameplates are off; hidden in combat and, with no row, in a city or an inn. It stands under the Monitor
  window until moved, keeps its rows still under the pointer and stays anchored to the screen only. An optional sound (off)
  when a mob enters *May pull*, at most once every 8 s per mob and 3 s in all, never in `/atw mute`. New on the
  *Vigilwarden* card: *Enemies near their aggro radius*, *Also when alone*, a correction of the estimated radius (-10 to
  +10) and the sound, each greyed out with its reason. New: four state marks, the `near-*` and `diff-*` colours in every
  palette, `char.ui.vigil.pos` (removed by `/atw reset`), `Compat.Player.Resting`, texts in the 25 languages, interface 2
  between the core and the module. *Reset settings* now refreshes the Settings page and Vigilwarden once, at the last of
  its changes. Not verified in game (P19).
- M21.6: the **mark of the nearest aggro risk** on a Plateswarden plate (SPEC-10 §17, SPEC-11 §7, #208), behind the same
  switch `proximity`, off by default in the settings (*Mark the nearest aggro risk*, on the *Plateswarden*
  card, only with Vigilwarden loaded). Out of combat, on one plate at most: the hostile mob with the worst state (*May
  pull*, else *Careful*; the smallest margin among equals), in the place of the threat text, as a shape for each state in
  its dark colours, or its word with *Words only*; no number, no distance, no sound. Between two mobs of the same state
  it passes only after 1 s. It goes at once in combat, for a ghost, with its plate, and when Vigilwarden, its proximity
  or Plateswarden is turned off. New: the Bus message `VIGIL_MARK_CHANGED`, `Proximity.Marked()`,
  `Compat.Player.Ghost`, texts in the 25 languages, interface 3 between the core and Plateswarden (the two folders must
  be of the same version). Plateswarden now redraws once for a batch of settings, at its last change. Not verified in
  game.
- M21.7: the **rest guard** and the **line of a ghost** (SPEC-11 §8, §9, #209, #212), behind the new switches `restguard`
  and `proximity`. With the guard, while you are away from the keyboard or have stood still for 10 s,
  out of combat and, unless you choose it, not in a city or an inn, *Careful* counts as *May pull* (*Far* and *Unknown*
  stay): the panel says *Rest guard*, the mark on a plate follows, the sound (if on) repeats every 5 s, and the game icon
  flashes once if you turned the flash on, with the same 10 s cooldown as the alerts. As a ghost, with *Check the spot as
  a ghost* on (default), the panel is one line, even alone: an enemy may reach this spot, the distance of some cannot be
  read, or no enemy with a nameplate seems near, all *estimated*; the game is not asked whether a mob can be attacked,
  and mobs already fighting or tapped count too (SPEC-09 Q152). Stealthed, one more line says enemies may notice you only
  from closer (*hypothesis*). New: `Proximity.SetGuard`, `Guard`, `Ghost`, `AsGhost`, `Stealthed`, `Flash.Try`,
  `Compat.Player.AFK`, `Moving` and `Stealthed`, the Vigilwarden card's *Rest guard*, *Also in cities and inns* and
  *Check the spot as a ghost* with their reasons, texts in the 25 languages, wiki and previews. Offline: a data step with
  the guard on costs 92 000 of 110 000 instructions and allocates nothing. Not verified in game.
- M21.8: **click a row to target the enemy** (SPEC-11 §10, #213), behind the new switch `clicktarget`: out of
  combat, a left click on a row of Vigilwarden's proximity panel targets that enemy, one click one target, never by itself.
  It goes by the enemy's **name** (`/targetexact`), because the authors of another addon found that this game ignores a
  nameplate targeted from an addon; with several enemies of the same name the game may pick another one, and the tooltip and
  the card say so (SPEC-09 Q153). A name that cannot be read, or that could add a line, an option or a condition to the
  macro, gives a row that cannot be clicked. These are the addon's first protected frames: apart from the panel, which stays
  unprotected, hidden by the game in combat, and never written then. A row whose nameplate goes loses its target at once,
  also when another enemy takes that nameplate. New: `Compat.Secure`, `UI/VigilTarget.lua`, *Click a row to target the enemy*
  on the Vigilwarden card, texts in the 25 languages, wiki and previews; the mock client models protected frames. Not
  verified in game.
- M21.9: the in-game checklist of M21 ([docs/checklists/M21.md](docs/checklists/M21.md)): targeting by name by hand,
  probe check P19, the estimated radius against the real pull, the bands, the panel, combat and the taint log, the mark,
  the ghost, the rest guard and the open questions. For the owner, on `v0.23.0`; **not run**.

### Documentation

- The version order of 2026-12-13: M20 and M21 come out together as `v0.21.0`, M22 as `v0.22.0`, M23 as `v0.23.0`, each
  with the owner's go-ahead already given; the in-game checks and probes run on `v0.23.0`, and `v1.0.0` is planned after
  them. Whether the new functions come out switched on before those checks is the new SPEC-09 Q151, with a proposed
  answer. Roadmap, milestone files, specifications, ADR 0014 and 0031, checklists and guides are updated; no switch,
  release or behaviour changes.
- M21.1: specification of the **distance bands** and of Vigilwarden's **proximity to the aggro radius** (SPEC-11 §2,
  §6–§10): the range questions (abilities, a table of items from 5 to 45 yd and two interactions per race, numbers taken
  from LibRangeCheck-3.0, MIT, credited in `docs/third-party.md`), never an exact distance or a position; which mobs count;
  the **estimated** aggro radius with its formula; *Far*, *Careful*, *May pull* and *Unknown*; the panel in points with its
  words and colours for every palette; the mark on one nameplate, out of combat only (SPEC-10 §17); the rest guard, the line
  of a ghost and the click on a row to target the mob, with the rules of the addon's first protected frames; the settings
  (SPEC-02 §3.22, no new schema), the Bus events, the cost limits measured against today's budgets and the tests of each
  step. Design previews `vigil-panel` and `vigil-mark` in the three themes. New SPEC-09 questions Q147 (what is on by
  default) and Q148 (no item or interaction question in combat about any unit), both accepted by the owner on 2026-12-12. No addon code changes.
- M22.1: **feasibility of the direction indicator and of the group distance** (SPEC-11 §11–§12, one table of verdicts each).
  Arcs for *left*, *right* and *ahead* are **not feasible**: since 2019 the game refuses to let addons measure where a
  nameplate sits on the screen, and the addon does not work around a restriction. What is left of the idea is one yes or no
  of the game, *behind the camera*: a **hypothesis**, out of combat, off by default, with two shapes and no promise when
  there is no arc. The distance of group members is a band only, from helpful abilities, items and interactions, and in
  combat from helpful abilities alone; `UnitInRange` is out, because the client marks its answer as secret. Both wait for
  probe question P20, rewritten with its exact questions and a verdict per part (SPEC-08). Settings (SPEC-02 §3.23, no new
  schema), Bus events, cost limits and tests for M22.2–M22.5; previews `vigil-behind` and `vigil-group`; new SPEC-09
  questions Q149 and Q150. No addon code changes.

### Development

- **The check workflows on GitHub are suspended** by the owner (2026-12-13): *CI*, *Long tests*, *Docs rule* and *DCO*
  are disabled, *Wiki sync* and *Release* stay on. `tools/ship_step.py` sees it and does not wait for them; it now also
  runs the probe, font and package checks and the docs rule on the PC. Enabling the workflows brings the wait back
  (ADR 0006 and ADR 0008, dated updates).
- **The cost of the pet's tips on the plates** (M21.R): with `coachpet` on, one second with 40 plates went over its
  budget of 220,000 instructions on the simulated client. The plates now ask about the pet's mobs only while the player
  has a pet, and judge a plate's pet tip only when it holds; what is shown does not change. No budget was raised.
- **Probe check P19, range answers on enemy nameplates (M21.2;** `tools/probe/AzTw_Probe/Checks_Ranges.lua`,
  development only, never distributed; the addon is unchanged). With the watch on and at `/atwp run P19` it asks the
  game, about every nameplate that is not friendly, the range of the character's harmful spells, of the 17 items of
  SPEC-11 §2.3 and of the interactions 3 and 4, and counts only the **kinds** of the answers: true, false, `nil` (no
  answer, never *out of range*), secret, error, missing; hostile, neutral and players apart, items with and without the
  client's data apart. Item and interaction questions are asked out of combat only, except in the 10-second trial the
  owner starts during a fight (`/atwp run P19 combat`: one question per plate and kind, blocked actions counted per kind
  of unit). `/atwp run P19 interact` says when an interaction answer about the target changes, for the owner's note of
  the yards; as a ghost the readings are kept apart, with what `UnitCanAttack` and `UnitReaction` answer. It never learns
  or saves how far a mob is, casts, uses an item or takes a target: `tools/check_probe.py` checks it, and now tests those
  rules by breaking them one by one. The probe guide, the release checklist, and SPEC-08 P19 corrected (indices 3 and 4,
  the proposed verdict as its own table). **Not run in the game**: the owner runs P19 on `v0.23.0`.

## [0.20.0] - 2026-12-12

### What you get

- **Nothing changes in the game.** This release has no new feature, no new setting and no fix: it behaves as `v0.19.0`.
  It was published by the owner's decision to mark the work of milestone M20, which is **switched off**.
- **Under the hood**, the package carries the code of M20 behind switches that are off (two Coach signals, and the core
  side of the companion module *Vigilwarden*). The module itself is **not** in the zip. The addon writes the default
  values of its settings (`settings.vigil.*`) in your saved data, with no new data format.
- **Not verified in the game**, as every release so far.

### Documentation

- Plan of milestones **M20–M22** for the ideas of issues #206–#217 (the review of GoodRange and Reach), after the
  owner's decisions of 2026-12-10. [ADR 0031](docs/adr/0031-distance-bands-to-enemies-and-the-vigilwarden-module.md):
  a **distance band** to enemies built only from the game's yes-or-no range answers (`11–20 yd`) may be shown, as
  detected; never an exact distance or a position; the aggro radius only as an estimate. It amends the notes of
  ADR 0003 and updates the *no enemy distance* rules (SPEC-07 §9 C1 and PA-03, SPEC-04 §10 TF14 and TA-07, SPEC-00
  D45 and D58). A new companion module addon, **Vigilwarden**, next to Plateswarden. New
  [SPEC-11](docs/specs/SPEC-11-vigilwarden.md) (the band in the core, the module and its features), SPEC-04 §11 (the
  Coach's *may flee* and pet signals), probe questions **P19** (range answers on enemy nameplates) and **P20** (where
  nameplates sit on screen, ranges on group members) in SPEC-08 §1, decisions D66–D67, risk R25 and questions
  Q126–Q141 with proposed answers. Milestones [M20](docs/roadmap/M20-comfort-and-coach.md) *Comfort and Coach*,
  [M21](docs/roadmap/M21-vigilwarden-proximity.md) *Vigilwarden: proximity* and
  [M22](docs/roadmap/M22-vigilwarden-direction-and-group.md) *Vigilwarden: direction and group* (feasibility first),
  proposed as `v1.1.0`–`v1.3.0` after `v1.0.0`. No addon code changes.
- Plan of milestone **M23** *The player chooses the features* ([#223](https://github.com/Finland6738/azeroth-threatwarden/issues/223)), the owner's request of 2026-12-10: a
  *Features* card in Settings with one on/off switch per player-facing feature, old and new, separate from the
  developer switches of `Core/Features.lua`; a feature turned off registers no events and costs nothing; saved per
  profile with a migration. [M23](docs/roadmap/M23-feature-toggles.md), SPEC-03 §8, SPEC-00 D68, SPEC-09 Q142–Q144;
  proposed as `v1.4.0`. No addon code changes.
- M20.1: specification of Vigilwarden, its first comforts and the Coach's new signals.
  [SPEC-11](docs/specs/SPEC-11-vigilwarden.md) §3–§5: how the module joins the core, its card, `/atw vw` and its
  settings (`settings.vigil.*`, no new schema); the reason shown for each of the 29 settings that can be disabled
  today; the label with your threat near the cursor (its forms, sources and layout); the flash of the game icon.
  SPEC-04 §11: *May flee and bring more enemies*, *Your pet may have pulled on its own* and *A mob is on your pet*,
  with their words, their place among every Coach rule and what keeps them quiet. New SPEC-09 questions Q145 (the pet
  line only with the pet on aggressive) and Q146 (explanations on by default). No addon code changes.

## [0.19.0] - 2026-12-10

### What you get

- **The interface in 25 languages.** English and Italian, written by hand, and 23 new files: Deutsch, Français,
  Español, Português, Русский, Українська, Ελληνικά, Tiếng Việt, Bahasa Indonesia, 简体中文, 繁體中文, 한국어, 日本語,
  Polski, Čeština, Română, Magyar, Türkçe, Nederlands, Svenska, Dansk, Norsk bokmål and Suomi. A game client in German,
  French, Spanish, Portuguese, Russian, Chinese or Korean uses its language by itself; any client can choose one in
  **Settings → Language** (it takes effect after a reload).
- **All but English and Italian are machine-translated** (by an AI) and wait for the review of a native speaker: the
  *Language* card says so in each language. **Corrections are welcome**: how to send one is on the
  [Translating](https://github.com/Finland6738/azeroth-threatwarden/wiki/Translating) page of the manual.
- **Four languages are left out**: Thai, Hebrew, Arabic and Hindi. The game draws text left to right without joining
  or reordering letters, so they would come out reversed or broken.
- **Lighter in memory**: only English and the language on screen are loaded, so the other languages cost nothing.
- **The README is in English only.** The manual already was; the Italian interface stays.
- **Not verified in the game**: no language, font or layout has been seen in WoW Forever, and neither probe check P18
  nor the M19 checklist has been run. The previews per language are drawings, not screenshots.

### Changed

- **The README is in English only** ([ADR 0030](docs/adr/0030-the-readme-is-in-english-only.md), the owner's decision
  of 2026-12-09). `README.it.md` is removed together with the language switcher and every rule that required it
  (`CLAUDE.md`, the pull request template, the docs check, the release checklist). The Italian specification and the
  Italian interface stay.

### Fixed

- **Only the chosen language is loaded** ([SPEC-09 Q124](docs/specs/SPEC-09-risks-open-questions.md), the owner's
  decision of 2026-12-09). The addon used to keep every language's texts in memory, about 110–150 KB each, so every
  new translation made it heavier for everyone. Now each language file gives its name and marks for the *Language*
  card, and the rest of its texts is built only for English and the language on screen. Measured offline with six
  languages: 4 371 KB after loading instead of 5 117, and the same however many languages ship. Choosing another
  language still takes effect after a reload, as before: the card says so and offers **Reload now**. The test of a
  40-player raid no longer counts the growth of Lua's own string table as growth of the addon. **Not verified in the
  game**: the memory that `/atw debug` reports, and a change of language followed by a reload.

### Added

- M19.10: the in-game checklist of M19 ([docs/checklists/M19.md](docs/checklists/M19.md)): probe check P18, the card,
  each of the 25 languages once, *Automatic* and the game's names per client, the memory with only the chosen language
  loaded, and the open questions Q113–Q125. Not run.
- **A design preview of every interface language (M19.9).** One contact sheet for each of the 25 languages in
  [`docs/specs/mockups/previews/`](docs/specs/mockups/previews/README.md): the Monitor window, the Settings window with
  the *Language* card, the Dungeon Focus rows and two plates, drawn with that language's own font (Chinese and Korean
  with a stand-in, since the game's font is not in the repository). They are previews with invented data, not
  screenshots, and a browser check (`tools/make_mockups.py --cuts`) finds no cut text in them. Indonesian now calls the
  player *Aku* instead of *Kamu*, which did not fit the Dungeon Focus. **Not verified in the game.**
- **The interface in Dutch, Swedish, Danish, Norwegian and Finnish (M19.8).** Five more languages, complete:
  *Nederlands*, *Svenska*, *Dansk*, *Norsk bokmål* and *Suomi*. No game client speaks them, so they are chosen in
  **Settings → Language**. They use the addon's usual fonts; the window titles of Danish and Norwegian are drawn in
  Outfit SemiBold, since the title font has no `ø`. Finnish words run long, so its narrow places use shorter words
  (*Seuranta*, *Piilotusviive*), and its sentences keep a name the addon fills in without a case ending. Like the
  languages before them they are **machine-translated** (by an AI), say so on the *Language* card in their own
  language, and wait for corrections from native speakers ([Translating](docs/wiki/Translating.md)); the game's list of
  addons describes both folders in these languages too. The fixed words, the call icon names among them, are in the
  [glossary](docs/translations/glossary.md); every narrow place fits, and the Coach's rules hold in each language.
  Memory after loading is about 4 385 KB (budget 5 400). **Not verified in the game**: the five languages chosen in the
  card, the titles in Outfit SemiBold, and whether every text fits on screen.
- **The interface in Polish, Czech, Romanian, Hungarian and Turkish (M19.7).** Five more languages, complete:
  *Polski*, *Čeština*, *Română*, *Magyar* and *Türkçe*. No game client speaks them, so they are chosen in
  **Settings → Language**. Romanian is drawn with the Noto Sans that ships with the addon and written with `ș ț` (comma
  below); the other four use the addon's usual fonts, but their window titles are drawn in Outfit SemiBold, since the
  title font lacks some of their letters. Turkish writes its capitals with the dotted `İ`. Like the languages before
  them they are **machine-translated** (by an AI), say so on the *Language* card in their own language, and wait for
  corrections from native speakers ([Translating](docs/wiki/Translating.md)); the game's list of addons describes both
  folders in these languages too. The fixed words, the call icon names among them, are in the
  [glossary](docs/translations/glossary.md); every narrow place fits, and the Coach's rules hold in each language.
  Memory after loading stays at about 4 382 KB (budget 5 400). **Not verified in the game**: the five languages chosen
  in the card, the titles in Outfit SemiBold, and whether every text fits on screen.
- **The interface in Chinese, Korean and Japanese (M19.6).** Four more files, complete: *简体中文* (Simplified
  Chinese), *繁體中文* (Traditional Chinese, written for Taiwan with its own terms, not converted), *한국어* and *日本語*.
  A Chinese or Korean game client uses its language by itself; Japanese has no game client and is chosen in
  **Settings → Language**. Chinese and Korean are drawn with the game's own font, so on a client that does not load it
  they stay in the list but cannot be chosen; Japanese is drawn with the Noto Sans JP that ships with the addon, now
  cut to every character of the Japanese file (about 440 KB, budget 800). Like the languages before them they are
  **machine-translated** (by an AI), say so on the *Language* card in their own language, and wait for corrections
  from native speakers ([Translating](docs/wiki/Translating.md)); the game's list of addons describes both folders in
  these languages too. The fixed words, the call icon names among them, are in the
  [glossary](docs/translations/glossary.md); every narrow place (the state badge, the marks, the plates, the *Pull in*
  cell) fits with a wide character counted as two Latin ones, and the Coach's rules hold in each language, the class and
  ability names of the Chinese and Korean clients included. **Not verified in the game**: Chinese and Korean on their
  own clients and on another one (probe P18), Japanese with the bundled font, and whether every text fits on screen.
- **The interface in Russian, Ukrainian, Greek, Vietnamese and Indonesian (M19.5).** Five more languages, complete:
  *Русский*, *Українська*, *Ελληνικά*, *Tiếng Việt* and *Bahasa Indonesia*. A Russian game client uses Russian by
  itself; the other four have no game client and are chosen in **Settings → Language**. The first four are drawn with
  the Noto Sans that ships with the addon (the offline check finds every letter in it); Vietnamese is written in
  precomposed letters. Like the four before them they are **machine-translated** (by an AI), say so on the *Language*
  card in their own language, and wait for corrections from native speakers ([Translating](docs/wiki/Translating.md));
  the game's list of addons describes both folders in these languages too. The fixed words (threat, the roles, the
  reliability categories, the states, the call icon names) are in the [glossary](docs/translations/glossary.md); the
  Coach's rules hold in each of them, and the tests now know the class and ability names of the Russian client. An
  English interface on a Russian client is still possible: choose **English**. **Not verified in the game**: Russian
  on a Russian client and on another, Greek and Vietnamese with the bundled font, and whether every text fits on
  screen there.
- **The interface in German, French, Spanish and Portuguese (M19.4).** Four new languages, complete: *Deutsch*,
  *Français*, *Español* (neutral Spanish, also used by a Mexican game client) and *Português* (Brazilian Portuguese,
  also used by a European Portuguese client). A game client in one of these languages uses it by itself; any client can
  choose it in **Settings → Language**. They are **machine-translated** (by an AI) and the *Language* card says so in
  each language: corrections from native speakers are welcome ([Translating](docs/wiki/Translating.md)). The game's
  list of addons describes both folders in these languages too. The names of the addon and of its features (*Coach*,
  *Dungeon Focus*, *Threat Timeline*, *Threat Replay*, the themes) stay in English; the words that must be the same in
  every key (threat, the roles, the reliability categories, the states, the call icon names) are in the
  [glossary](docs/translations/glossary.md). The Coach's rules hold in every language (no promise, no blame, no class
  or ability named; the tests now know the class and ability names of these four game clients). **Not verified in the
  game**: the four languages on their own clients, and whether every text fits on screen there.
- **The groundwork of the interface translations (M19.2).** No new language yet: English and Italian look as before
  on a Latin client. Each language now has a script, and the addon draws it with a font that has its letters
  ([ADR 0029](docs/adr/0029-each-interface-language-draws-with-a-font-that-covers-its-script.md)): its own fonts for
  Latin, a bundled **Noto Sans** for Cyrillic, Greek, Vietnamese and Romanian, a bundled **Noto Sans JP** for Japanese
  and the game's own font for Chinese and Korean. An English or Italian interface on a Russian, Chinese or Korean game
  client draws with that client's script, so the names the game gives are readable instead of boxes. The *Language*
  card becomes a scrolling list, each language under its own name and in its own font; a language whose letters need a
  font the game does not load is shown in English and cannot be chosen; a translation made by an AI says
  *Machine-translated, needs review by a native speaker* in its own language. *Automatic* follows the game's language,
  machine translations included, and Mexican Spanish and European Portuguese use the Spanish and Brazilian files.
  Offline checks: every letter of every language must be in its font, a machine translation must be complete, the
  bundled fonts stay within their budgets (600 KB and 800 KB), and the narrow places of the nameplates and the Dungeon
  Focus are measured in every language, Chinese, Japanese and Korean characters counting double. A glossary of the
  words every translation writes the same way. **Not verified in the game**: which fonts a game client has (probe P18).

### Development

- **Probe check P18, the languages and fonts of the game client (M19.3;** `tools/probe/AzTw_Probe/Checks_Languages.lua`,
  development only, never distributed; the addon is unchanged). `/atwp run P18` reads which languages the client says
  it has and can install, the system language only as its form and code, the game's font globals (file names only),
  the alphabets of `Enum.FontAlphabet`, which of 17 game font files and of the addon's 11 fonts load, the file the game
  uses per alphabet, a font family of the probe with a mixed Latin and Cyrillic line, and whether `string.format`
  takes positional placeholders. `/atwp show P18` opens a window of fixed test texts, one per script (Greek, Cyrillic,
  Vietnamese, Romanian, Japanese, Chinese, Korean, Thai, Hebrew, Arabic, Hindi) in the font the addon would use, Thai
  and Japanese also in a narrow box, and `/atwp note P18 <row> ok|boxes|reversed|apart|wrap` records what you see. It
  never changes a setting or a game font, reads no name and sends nothing; `tools/check_probe.py` checks that. **Not
  run in the game yet.**

### Documentation

- **Plan for the interface translations (M19.1).** By the owner's decision of 2026-12-09 the interface is to come in
  every feasible language of a list of 28; the wiki stays in English only. Only the plan in this change, no
  translation yet: [M19](docs/roadmap/M19-translations.md) (ten steps and the release `v0.19.0`), the feasibility table
  per language in SPEC-08 §11 (14 languages ship with the addon's fonts; Russian, Ukrainian, Greek, Vietnamese and
  Romanian with a bundled Noto Sans; Japanese with a cut Noto Sans JP; Chinese and Korean with the game's font; Thai,
  Hebrew, Arabic and Hindi excluded because the game's text engine does no right-to-left ordering or shaping), the
  font strategy in [ADR 0029](docs/adr/0029-each-interface-language-draws-with-a-font-that-covers-its-script.md)
  (amends ADR 0009), the translation workflow (every AI translation marked *machine-translated, needs review by a
  native speaker*, a glossary, the same placeholder order, width checks), probe question P18 for what only the game
  can say, and the owner's questions Q113–Q123 in SPEC-09. `v1.0.0` now follows M19.
- **The wiki is in English only, with no broken links** (owner's decision of 2026-12-08,
  [ADR 0028](docs/adr/0028-the-wiki-is-in-english-only.md), amending point 4 of ADR 0009). The 17 Italian pages
  `docs/wiki/*-it.md` are removed, with their links in the sidebar, the footer, the READMEs, `CONTRIBUTING.md`, the
  specs and the roadmap; the wiki sync removes them from the published wiki. The interface stays in English and
  Italian, and `README.it.md` and the Italian specification stay.
- The links of the wiki Home were broken: its *Start here* table used `[[Text|Page]]`, whose `|` splits a table cell, so
  the link showed as `[[Installation` and led nowhere (also in a few rows of *Interface tour*, *Plateswarden* and
  *Settings*). Relative page links such as `[Text](Settings)` also break on the wiki's front page (`/wiki`). Every page
  now links with `[[Text|Page]]`, and with the full wiki address inside tables. `tools/check_docs.py` fails on an
  Italian page, a `[[Text|Page]]` link in a table row, a relative page link, a relative link to a repository file other
  than an image, and a link to a missing page or anchor; its own cases test the rule. The twin-page rule is gone.
- The wiki is rewritten for players: a short Home with a hero image and the animated tour (labelled as design
  previews), one status line (`v0.18.0`, nothing verified in the game) and a *Start here* table; the release history
  moves to the Releases page and this changelog. Two new pages, *First fight* (with tank, damage dealer and healer quick
  guides) and *Troubleshooting*; a new *Installation*; an *At a glance* table (what you see, what it means, what to do)
  and a *not verified in the game* note on each feature page; the *from `v0.x.0`* notes are gone; the sidebar is
  grouped into Getting started, Features, Reference and Help.

- A professional README, in English and Italian: the header and the animated tour first, labelled as design previews;
  a short pitch with badges (CI, long tests, release, licence, client, offline tests); the main features in an image
  grid; installation, quick start, the user manual and an honest status (`v0.18.0`, nothing verified in the game yet);
  an *Engineering* section with an architecture diagram, the reliability categories, the Compat layer checked against
  the API dump, local-only privacy, the offline tests and CI gates, the performance budgets and how the work is run,
  with numbers taken from the repository. The long list of past releases at its top is gone: it is in this changelog.
- `docs/ARCHITECTURE.md` describes the addon as it is at `v0.18.0`: the diagram has the plate registry and the
  Plateswarden module, the module table the files of M9–M18, and §6 says what each milestone added (it was *What is
  planned and not there yet*); the *Aggro lost* row no longer says its switch is off.
- `ROADMAP.md` opens with *Where things stand*; its dated notes move, unchanged and newest first, into a decision log.
- The ADR index groups the decisions by theme and says how to add one; `CONTRIBUTING.md` links the Code of Conduct and
  sums up the rules; `docs/RELEASING.md` has a summary of a release and a table of contents; `docs/third-party.md`
  adds the documentation images and the development tools.
- An animated tour of the interface, `docs/specs/mockups/tour.gif` (and `docs/curseforge/09-tour.gif`), made by the new
  `tools/make_animation.py` from eleven design previews: each view under a title bar with its place in the tour, every
  frame with its *Design preview, not a screenshot* strip; about 1.5 MB.
- The design previews are redrawn for `v0.18.0` (ADR 0013): the invented group has three-part WoW Forever names
  (*Name-Surname-Realm*, with a realm that does not exist), the Dungeon Focus shows invented mobs instead of the demo's,
  the Info page the current version, and the captions no longer call switched-on features (*Aggro lost*,
  *Plateswarden*, class-aware advice, call icons) "behind a switch". The *Advice* card shows its *Tactical advice*
  group and the *Plateswarden* card its call icons. New previews: an overview (the hero image), class-aware advice with
  the ability's icon and cooldown, tactical advice in the Coach and on the plates, and the call icons in Settings with
  their glossary; the old window of `v0.1.0` is gone. The game's ability icons are plain stand-ins drawn by the tool.
  The windows are centred on the stage and the backdrop takes the theme's accent glow. `tools/make_mockups.py` draws
  the scenes of a theme 16 at a time in one browser and cuts them apart, and tries a hung browser again.
- A CurseForge gallery in `docs/curseforge/`, made by the new `tools/make_curseforge.py` from the same scenes: the
  avatar, a header for the description and eight 16:9 images, each marked *Design preview, not a screenshot*, with the
  titles and captions to paste; `docs/curseforge.md` says which file goes where. Nothing is uploaded.

## [0.18.0] - 2026-12-08

### What you get

- **Call icons.** When someone who is **not a tank** takes a mob from the tank, its Plateswarden plate shows an icon of
  the addon's own, with a different one on each loose mob, so the group can call it in voice chat: *kill the Flame*.
  The same icon stands in the Dungeon Focus and at the top of the monitor, and goes away when a tank holds the mob again.
- **The same icon for everyone with Threatwarden**, chosen from the mob itself: nothing is sent between players. A
  **glossary** of twelve names, in English and Italian, is in the *Plateswarden* card of Settings, with two switches.
- It needs the Plateswarden plates that read threat and a known tank. When the game hides a mob's identity, or who holds
  it is not known, there is no icon, never a guessed one.
- **Names with a surname** (*Name-Surname-Realm*) are now taken out of `/atw debug`, and thirteen bugs found in a review
  of the whole addon are fixed, with the Settings window one.
- `callicons` is on by the owner's word of 2026-12-08 (SPEC-09 Q112). **Not verified in the game**: probe P17 and the
  M18 checklist have not been run, so neither the mob's identity in an instance nor two players seeing the same icons
  is known.

### Added

- M18.7: the in-game checklist of M18 ([docs/checklists/M18.md](docs/checklists/M18.md)): probe check P17, the choice
  of the icon on real loose mobs, two players comparing their icons in the same pull, the icons at their size, the
  plates, the Dungeon Focus, the card and the glossary in both languages, and the choices to confirm. Not run in game.
- M18.6: the **settings and glossary of the call icons** (behind the `callicons` switch, then off). The *Plateswarden*
  card gets *Call icons on the plates* and *Call icons in the Dungeon Focus* (both on, saved for the account, not part of
  the role profiles; each acts at once), the **glossary** (every icon with its name in the client's language) and why
  there is no icon: *No known tank: call icons need a tank* or *Mob identity hidden by the game*, kept after the fight
  until the next one. The keys are `settings.plates.callIcons` and `callIconsWindow`, with no new saved-data schema.
  Manual: *Call icons* on the Plateswarden page, with the glossary and how to call a mob, and their limits on *Limits and
  Compatibility* and *Settings*, in both languages. Nothing verified in game yet.
- M18.5: the **call icon on screen** (behind the `callicons` switch, then off). On a Plateswarden plate the icon of a
  loose mob sits in a row of its own, centred above the bar: above the advice line when the plate has one, in its place
  when not; 14 points, in its glossary colour with the same halo as the plate's other icons. The Dungeon Focus (in the
  Monitor tab and in the mob window) shows the same icon before the mob's name, and the monitor's header before the
  monitored mob's; their tooltips name it (*Call icon: Wave (calculated)*). With *Words only* the glossary word takes
  the icon's place; in a narrow name column the word stays whole and the mob's name takes what is left (Q109). An icon
  goes at once when the tank takes the mob back, when its plate goes and at the end of the fight. Nothing is ever drawn
  on the game's plates, and the pull bar has no icons. The views follow `plates.callIcons` and `plates.callIconsWindow`
  (their controls come with M18.6). A second with 40 plates that all show an icon stays within three ticks of the
  monitor. Design preview `call-view`. Nothing verified in game yet.
- M18.4: **loose mobs and the choice of the call icon** (core only, behind the new `callicons` switch, then off). A mob is loose when it is engaged, the unit holding it is known and is not a designated tank,
  a designated tank is in the group and it is not the player's pet. Each client gives every loose mob an icon of the
  glossary chosen only from the mob's GUID (its spawn number, a fixed rule) and the other loose mobs it knows: no
  message is ever sent, and two clients that see the same loose mobs pick the same icons in any order of events. When
  two loose mobs want the same icon, the one with the lower number keeps it and the other takes the next free one
  (so an icon may move while its mob stays loose, Q107). The icon goes at once when a tank holds the mob, when its
  plate goes, at the end of the fight, or two seconds after the holder is no longer known. No icon, with a reason
  counted in `/atw debug`, for a hidden or missing identity, an unknown holder, no known tank, the player's pet (Q108)
  or more loose mobs than icons. Nothing is read from the game for it, and no GUID ever leaves memory. Nothing
  verified in game yet.
- M18.3: the **call icons and their glossary** (art, colours and names). Twelve
  icons of the addon's own, drawn from code by `tools/make_media.py` into `Media/call_icons.tga` (32 px cells): flame,
  wave, leaf, bolt, bell, key, feather, hammer, tower, horn, rose, snow; none is a game icon, a raid target marker or a
  classification icon. The glossary's order is `Data/CallIcons.lua` (the same as the probe's P17) and the names are the
  `CALL_ICON_*` keys: *Flame, Wave, Leaf, Bolt, Bell, Key, Feather, Hammer, Tower, Horn, Rose, Snow* / *Fiamma, Onda,
  Foglia, Fulmine, Campana, Chiave, Piuma, Martello, Torre, Corno, Rosa, Neve* (the proposed answer to Q102). One colour
  token `call-<id>` per icon in `UI/Theme.lua`, the same in every theme so that everyone sees the same colour, with
  variants for the colour-blind palettes; at least 3:1 on the plate's back and on the window, and never close to a
  state colour. A design preview puts the icons beside the raid markers and the classification icons. Nothing verified
  in game yet.
- M18.2: probe check **P17**, the mob's identity on the enemy nameplates (`tools/probe/AzTw_Probe/Checks_Identity.lua`,
  development only, never distributed; the addon is unchanged). With `/atwp watch on` the probe reads, when an enemy
  plate appears and every second in a fight (at most 8 readings a second), whether the game gives the mob's GUID
  (readable, `nil` or secret) and what `C_Secrets.ShouldUnitIdentityBeSecret` predicted; for a readable GUID its type,
  its form (fields, length of the spawn, hexadecimal) and the npc number; whether one plate ever gave another GUID
  without being removed. With its own copy of the rule of SPEC-10 §16 (the constants and the 12 icons of the Q102
  proposal) it counts the preferred icon of each mob per pull, and `/atwp run P17` during a pull applies the rule of
  the clash to the enemy plates in combat and saves the pairs *npc number and icon* (for example `1234 2 Wave`), so two
  players who run it in the same pull compare their exports line by line; `/atwp note P17 pair A` labels the run and
  `/atwp note P17 pair A same|differs` writes the comparison. The GUID never leaves memory: never saved, logged,
  exported or printed, and neither is the stable value. `tools/check_probe.py` now fails if P17 names a call that
  sends a message, casts, targets, writes or asks a position, if `UnitGUID` or a `guid` name appears outside its guid
  section, or if that section saves, logs, counts, prints or returns a GUID. Nothing verified in game yet.
- M18.1: specification and feasibility of **call icons** (SPEC-10 §16, ADR 0027). Each client picks the icon of a loose mob on its own from the mob's GUID, which the server gives the same to everyone: a fixed calculation on the GUID's spawn part gives a preferred icon of the glossary, and a fixed rule settles two loose mobs that want the same icon (the lower number keeps it, the other takes the next free one), so two players who see the same loose mobs see the same icons, with no message between them. A mob is *loose* when the unit holding it is known and is not a designated tank, whatever your own badge says. No icon, never a guessed one, when the game hides the mob's identity, when who holds it is not known, when no tank is known, or when a pet holds it. The icon goes away at once when a tank holds the mob. It sits in its own row above the advice of the plate, and in the Dungeon Focus; never in chat, the Coach strip, reports or exports, and a GUID never leaves memory. New probe question P17 (the mob's identity on the plates, two players in the same pull); settings `settings.plates.callIcons` and `callIconsWindow`, no new schema; open questions Q107–Q108.
- Roadmap: a decision of the owner after comparing the plates with their original mockup. **Call icons** (milestone
  M18, `v0.18.0`, behind the new `callicons` switch): each engaged mob that a non-tank took from the tank gets an icon
  of the addon's own, different from the other loose mobs and chosen from the mob itself, so everyone with
  Threatwarden sees the same icon with no messages between players; it goes away when the tank takes the mob back; a
  glossary of short names in English and Italian to call the mob in voice chat; never a game icon or raid marker.
  Order: M15.7, then M17, then M18. SPEC-00 D62–D63, R23 and Q100–Q103, SPEC-10 §16, ADR 0014
  updated.

### Fixed

- WoW Forever characters are *Name-Surname-Realm*, not *Name-Realm*: `/atw debug` now takes out the name, the surname
  and the realm whatever the client's name calls answer, in every way of writing them (the realm with or without spaces,
  brackets and accents included), and the name of another character of the player's realm. How the client writes a name
  is not verified in the game (SPEC-09 Q111; probe P9 now records its shape, and the probe's own scrubbing takes out
  the surname too) (#189).
- A predicted WARNING no longer stays WARNING through the hysteresis once the prediction ends (79–82 % with a flat
  trend showed a WARNING with no reason): the hysteresis holds only a state entered at its threshold (MON-10), and a
  DANGER for the aggro ends with the aggro, on the monitor and on the plates (#172).
- A roster change no longer gives a unit the reading and trend samples of the unit its token named before (partyN /
  raidN shifting, a new pet): the scanner, the model's trend and the Dungeon Focus rows start again when the token names
  another unit, so no false trend, overtake time or predicted WARNING (#173).
- A mob that nobody of the group is fighting no longer comes back to the Dungeon Focus every 10 s as *Not available*:
  after leaving it is not listed again until the fight ends, and while nobody is on its list it is *Waiting*, not
  *Not available* (SPEC-09 Q110, proposal applied) (#174).
- A unit's highest percentage at the top of the recorded column (384.3 %) is now *at least* (estimated) in the report,
  the Analytics unit cells, the comparison and its aggregates, the fight CSV and the text export, as it already was in
  the timeline and the replay (#178).
- A chained pull on another mob now records that mob right after its start, so the report, the timeline and the replay
  count the second pull's Warning/Danger time, holders and monitored time instead of *no mob* (#175).
- Opening the timeline or a replay of a recording full of unknown (secret) rows, with many changes of target, no
  longer goes over the per-frame budget: the end of a row's period is found without scanning every period, and the
  per-unit unknown time is cut into frames too (#179).
- After a deletion the comparison no longer says *1 new fight: Refresh* when an older fight moves into the most recent
  ones: only a fight recorded after the comparison counts as new, and the *older fights not included* count is kept up
  to date (#180).
- Turning Plateswarden on (`/atw pw on`, the card, the setting) while the cast watch or the pre-aggro hint already runs
  the plate registry now takes the enemy plates already on screen at once, instead of leaving them to the game until
  they come back (#176).
- When the alpha cannot be set in combat (the fallback of SPEC-10 §5.3), a plate frame the game hands to a new enemy in
  the same fight keeps our plate after the fight instead of being given back to the game (#177).
- A change of the window scale made before the Monitor or the Replay window was built now converts its saved position
  too, so the window opens where it was instead of moving (#181).
- The same for the Settings window, when the scale is changed from the game's own options panel before that window
  was ever opened.
- The pre-aggro line of the Monitor chooses its short form at every draw, not only the first, instead of cutting the
  long sentence with "…" in a narrow window (#182).
- `/atw debug` no longer keeps the player's or the realm's name when it starts or ends with a letter that is not ASCII
  or with a bracket; it also removes a realm written without its spaces, a name of two letters and a name that the
  length limit of an error would have cut in two. The whole report is cleaned, not only the list of last errors (#183).
- A change that cannot be saved no longer shows the code's own English reason ("read-only") on the settings cards or in
  chat: they say *Not saved*, and that the saved data is read-only when that is why, in the interface language (#184).

## [0.17.0] - 2026-12-07

### What you get

- **Tactical advice.** With an ability **your character knows**, the Threat Coach can now say *Interrupt* when a mob
  you are fighting casts, *Control it* when a mob is on someone who is not a tank (damage dealers and healers), and
  *Weaken it* on an elite or a boss a tank holds. A threat advice of the same urgency always wins.
- **One advice per plate.** Every Plateswarden plate in Warning or Danger shows its own short advice.
- A *Tactical advice* group in the *Advice* card of Settings, with one switch per rule.
- It needs the Plateswarden plates that read threat. Whether a mob can be affected, and whether an ability worked,
  cannot be known; *Remove its buff* is not active yet.
- `tactics` is on by the owner's word of 2026-12-07 (SPEC-09 Q106). **Not verified in the game**: probe P16, the M17
  checklist and the per-class list have not been run, and the ability table comes from Classic Era.

### Added

- M17.6: the in-game checklist of M17 ([docs/checklists/M17.md](docs/checklists/M17.md)): probe check P16, the cast
  watch on real casts, the tactical rules role by role, the card in both languages and the per-class list. Not run yet.
- **Settings of the tactical advice** (M17.5). The
  *Advice* card gets a *Tactical advice* group: its switch and one per rule (*Interrupt a casting mob*, *Control a mob on
  another*, *Weaken an elite*, *Remove an enemy buff*, *Suggest moving towards the tank*) with the roles that see it, a
  line saying removing a buff needs the game to show enemy buffs, and the note that the advice works only with the
  Plateswarden plates that read threat ([SPEC-09 Q105](docs/specs/SPEC-09-risks-open-questions.md)). The six keys
  `settings.tactics.*` come with `Config.TACTICS_DEFAULTS`, on in the three role profiles, with no new schema and the
  saved choices kept; every switch acts at once and survives `/reload`. Manual: *Tactical advice* in *Alerts and Coach*,
  *Limits and Compatibility* and *Settings*, in both languages, with what is not feasible and why. The per-class check
  list has the new rows R14–R48. Not run in the game.
  The settings reset sorts the rule paths with each path's depth counted once (it was recounted at every comparison): the
  click on *Reset settings* costs 991 000 instructions, under the frame budget of 1 000 000, with the six new keys.
- **One advice per plate** (M15.7, the owner's decision of 2026-12-06; no switch of its own: it lives under
  `platethreat` and the *Advice above the name* setting). Every enemy plate whose badge is
  **Warning or Danger** now shows **its own** short advice above its name, judged on that mob with the Coach's rules
  for your role and in the colour of that plate's badge: for example *Stop damage* on one mob and *Ease off* on another
  at the same time, whatever the Coach strip says about your target; a tank sees *Take it back* on each mob a non-tank
  holds and *Margin shrinking* on each mob with a shrinking margin. Safe, unknown and unread mobs show none, except
  the mob the strip speaks about, which keeps the strip's tip (also while Safe for a prediction, or the Coach mark
  alone for a reassurance: [SPEC-09 Q99](docs/specs/SPEC-09-risks-open-questions.md), proposed answer applied).
  Priorities and cooldowns are per plate (an *Ease off* that leaves a plate waits 8 s before it comes back **on that
  plate**); a rule that needs data a plate's source does not give (a trend, a time to pull, who holds the mob) does
  not fire there; the rules about several mobs or recorded drops stay in the strip. With *Class-aware advice* each
  plate that allows one shows the character's threat tool after the words, the same ability on several plates with the
  game's cooldown. The Coach strip does not change; the Coach off, the setting off or the demo remove every plate
  advice as before. `/atw debug` (*Nameplates*) counts the plates with an advice and their rules, never a name. One
  second with 40 plates, each with an advice and a tool, stays in the budget (data 157 000 instructions of 220 000 and
  0 bytes; with the drawing 463 000 of 660 000 and 0 bytes, mock client). Manual pages *Plateswarden* and *Alerts and
  Coach* in both languages, preview `plates-advice` redrawn with several plates advising at once, line for the
  M15 in-game checklist. SPEC-10 §15.7 and PT-08, SPEC-04 §2.3, §9.6, SPEC-09 Q82 and Q99 updated. Not tried in the
  game.
- M17.4: the **Coach's tactical rules**, built behind the `tactics` switch (then off). With
  an ability the character knows and a visible, followed mob: **X1** *Interrupt* when a mob casts (the tooltip says *It
  can be interrupted* only when the game readably says so, otherwise *Whether it can be interrupted is not known*, and a
  cast the game says cannot be interrupted gets no advice); **X2** *Control it* for a damage dealer or a healer when a mob
  is on someone who is not a tank (never for a tank); **X3** *Weaken it* once per elite or boss a tank holds; **X4**
  *Remove its buff* (waits for probe P16). Each shows the ability's icon with the game's own cooldown and says *you can*,
  never *this will*, and that whether the mob can be affected is not known. They are weighed against the threat rules
  with the rules' priorities (*You have aggro*, *Stop damage* and the other urgent facts always win; *Ease off* loses to
  *Interrupt*): on the plates **each mob's** plate weighs its own, the strip keeps one tip. A damage dealer's or
  healer's *You have aggro* may also offer a control ability after the threat ones, and its tooltip says that moving
  towards the tank can help. They work only where the plates read the threat
  ([SPEC-09 Q105](docs/specs/SPEC-09-risks-open-questions.md)). English and Italian texts; wording rules WR-16–WR-18
  tested. Not tried in the game.
- M17.3: the **tactical tools** and the **cast watch**, built behind the new `tactics` switch (off, and effective only
  with *Class-aware advice*). The ability table gets its tactical rows R14–R48
  (interrupt, silence, stun, incapacitate, root, slow, weaken, remove a buff), taken into the book only with the
  switch; an ability that works only on some creature types stays hidden until probe P16 gives the type numbers, one
  that works only out of doors needs the game to say you are out of doors. A new part, `Data/CastWatch.lua`, follows
  the enemy nameplates' casts (also with Plateswarden off, without drawing a cast bar Plateswarden was told not to
  draw) and says for each whether it can be interrupted: *yes* only when the game readably says so, *no* when it says
  it cannot, *not known* for a hidden, missing or failing answer. Enemy buffs, your own weakening debuffs, the creature
  type and the tank being out of range are built but stay off until P16 says the game lets the addon read them; no
  position, distance or path is ever asked. `/atw debug` gets a *Tactics* section (only with the switch). Not tried in
  the game.
- M17.2: probe check **P16**, enemy casts, group ranges, enemy auras and creature types
  (`tools/probe/AzTw_Probe/Checks_Tactics.lua`, development only, never distributed; the addon is unchanged). From the
  login the probe counts the cast events of the enemy nameplates and reads, at each cast start, whether the game says
  the cast can be interrupted (readable yes or no, secret, or no answer), never the spell. With `/atwp watch on` it
  reads every 2 s whether each group member is in range (`UnitInRange`; of `UnitDistanceSquared` only whether it
  answers: the distance is never kept), counted apart for the tank; in a fight, at most 8 times a second, the helpful
  auras of the enemy plates (the names of their fields and the value of the fields that say their type, such as
  *Magic*; never the aura's name or who put it) and the character's own weakening debuffs on them; the creature type of
  each enemy plate (its number and the game's word) and whether you are indoors. `/atwp run P16` also checks that each
  spell identifier of rows R14–R48 exists, with the game's name, and which of them the character knows. Notes
  `/atwp note P16 tank far` and `/atwp note P16 lock same|differs`; the export proposes the four constants P16
  decides. `tools/check_probe.py` now fails if P16 names a call that casts, targets, writes, creates a frame or asks a
  position, an interaction distance or a speed, or if the distance goes anywhere but its kind. P1's census now has
  108 APIs. Nothing verified in game yet.
- M17.1: specification and feasibility of **tactical advice** (SPEC-04 §10; nothing is built yet). With M17 the Coach
  becomes a tactical coach: with an ability **the character knows**, it may suggest interrupting or silencing a visible
  mob that is casting (whether the cast can be interrupted is said only when the game lets the addon read it,
  otherwise *not known*), controlling a mob that is on someone who is not a tank (stun, incapacitate, root, slow),
  weakening an elite or a boss, and removing an enemy buff only if the game lets the addon read enemy auras. Every
  idea of the owner has a verdict against the API dump: moving away and watching for patrols in combat are **not
  feasible** (no enemy position, distance or path is readable), *move to the tank* is a general sentence, and nothing
  ever says that a mob is immune or that an ability worked. Five new kinds of the ability table and rows R14–R48, each
  identifier checked on Wowhead Classic; no fears, traps or pet abilities. Rules X1–X4 always lose to a threat advice
  of the same urgency. New probe question P16 (enemy casts, group ranges, enemy auras, creature types); new settings
  `settings.tactics.*`, no new schema. Open questions Q91–Q98.

## [0.16.0] - 2026-12-06

### What you get

- **Class-aware advice.** In Warning and Danger the Threat Coach can add **one ability your character knows** to its
  advice: for a damage dealer or a healer one that drops or lowers threat, for a tank one that takes the mob back or
  lowers the second's threat. Its icon, with the game's own cooldown on it, and its name from the game stand next to
  the advice in the Coach strip and after the short words above a Plateswarden plate.
- An ability is shown **only if the game says your character knows it**, at the highest rank known. Whether it is ready
  is shown by the game's cooldown on the icon, or read only where the game allows it. Every sentence says *you can*;
  *whether it works cannot be known* (there is no combat log). Without a known tool the advice is the general one,
  word for word. Mage and Warlock have no tool in the table and get the general advice only.
- A new **Advice** card in Settings: class-aware advice on or off, one switch per kind of tool, and what the ability
  book knows. It belongs to the role profile and applies at once.
- `classadvice` is on by the owner's word of 2026-12-06 (SPEC-09 Q90). **Not verified in the game**: probe P15, the M16
  checklist and the per-class list have not been run, and the ability table comes from Classic Era. A wrong row shows
  nothing, never a wrong advice. The Tactical advice of M17 is not in this version.

### Built in this version (details)

- M16.6: the in-game checklist of M16 ([docs/checklists/M16.md](docs/checklists/M16.md)): probe check P15, the ability
  book, the tool of each Coach rule per role and class, its cooldown against the action bar and the *Advice* card (not
  run yet).
- M16.5: **the *Advice* card** of Settings (still behind `classadvice`, **off**): class-aware advice on or off and one
  switch per kind of tool with the role that sees it, a note that whether an ability worked cannot be known, and what
  the ability book knows now. Every change applies at once, survives `/reload` and belongs to the role profile (new keys
  `settings.advice.*`, all on, no new schema). The manual pages *Alerts and Coach*, *Limits and Compatibility* and
  *Settings* describe the advice (in both languages), and `docs/checklists/abilities.md` is the list to check the
  ability table class by class in the game. Nothing verified in game yet.
- M16.4: **the Coach shows a known threat tool** (still behind `classadvice`, **off**: the Coach is that of
  `v0.15.0`). To its advice it may add one ability the character knows, of the kind the rule allows: for damage and
  healers one that drops threat or lowers it, for a tank one that takes the mob back, on one mob before one on every
  mob around, or one that lowers the second's threat. The Coach strip shows its icon, with the game's own cooldown on
  it, and its name from the game; the advice above a plate's name shows both after the short words, within the same
  width. The tooltip says *You can use …*, what that rests on, whether it is ready where the game says so, *Out of
  range now* when the game says so, and always ends with *Whether it works cannot be known.* A tool readably not
  ready or not usable is passed over for the next one and comes back when it is ready again; with none, the advice is
  exactly the general one. The demo shows an invented *Example ability* and asks the game nothing. A recording keeps
  the rule and the kind of the tool, never the ability. Nothing verified in
  game yet.
- M16.3: **the ability table and the ability book**, behind the new `classadvice` switch (**off**: nothing changes,
  no spell is asked). The table lists, per class, the threat tools of the specification by spell identifier only. The
  book asks the game which of them the character knows (the highest rank known), rebuilt when the spells change; for
  the one tool the Coach will show it asks whether it is ready, not ready or not readable (the game may hide it) and
  whether it is usable now. An unknown, missing or secret answer never makes a tool. `/atw debug` gets an *Advice*
  section with the class, each row's identifier or why it is not known, and the readiness answers, never a spell name.
  The Coach does not use it yet (M16.4). Nothing verified in game yet.
- M16.2: probe check **P15**, known spells and cooldowns (`tools/probe/AzTw_Probe/Checks_Spells.lua`, development
  only, never distributed; the addon is unchanged). `/atwp run P15` reads the character's class, whether every spell
  identifier of the ability table exists and the game's name for it, and, for the identifiers of the character's own
  class, the five calls that may say a spell is known (and which of them still says yes for a lower rank of a known
  one), the icon, the cooldown's secret predictions, the fields of the cooldown table (their kind, never a value), the
  cooldown object (ready, not ready or secret), whether the spell is usable in the current stance or form, and whether
  the target is in range. `/atwp run P15 watch` reads once a second for 20 s while the owner uses a tool in a fight,
  and after the first run the probe also reads at each cooldown event. The opt-in `/atwp run P15 draw` shows for 30 s an
  icon of the probe's own with the game's cooldown swirl of a known tool, to compare with the action bar
  (`/atwp note P15 swirl same|differs|none`). The probe never casts anything; `tools/check_probe.py` now fails if P15
  names a call that casts, uses an action, targets or changes a form, or draws a cooldown outside its swirl trial.
  P1's census now has 98 APIs. Nothing verified in game yet.
- M16.1: specification of **class-aware advice** (SPEC-04 §9; nothing is built yet). In Warning and Danger the Coach
  may add one ability **the character knows** to its advice: for damage and healers one that lowers threat (in Danger
  and Warning) or drops it (only once the mob is on them), for a tank one that takes the mob back or, while the second
  closes in, one that lowers the second's threat. The name and the icon come from the game by spell identifier, so they
  follow the client's language; a wrong identifier shows nothing. Whether it is ready is said only when the game lets
  the addon read it; otherwise the icon carries the game's own cooldown. The words say *you can*, never what it will
  do: without the combat log nobody can know whether it worked. The first table covers every class (Mage and Warlock
  have no threat tool in Classic Era), each identifier with its source; Forever's classes are checked in the game with
  the new probe question P15 and a per-class list. New settings `settings.advice.*`, no new schema. Open questions
  Q85–Q88 (the name on the plate, protecting another when not tanking, dropping threat already in Danger, pets, races
  and items).

## [0.15.0] - 2026-12-04

### What you get

- **Plateswarden**, the addon's own enemy nameplates, is on: health, name, level, classification icon, raid marker,
  target line and cast bar. `/atw pw` or the *Plateswarden* card turns it off. With another nameplate addon it stays off.
- **Your threat on each plate**: the state badge, the percentage or the tank's margin and the change; options to colour
  the health by threat risk and for a compact badge.
- **The Coach's short advice** above the name of one plate.
- Without an assigned role, the raid's main tank and a unit with a tank aura count as tanks.
- `plates` and `platethreat` are on by the owner's decision of 2026-12-04 (SPEC-09 Q89). **Not verified in the game**:
  probe P14 and the M14 and M15 checklists have not been run. The pre-aggro count and the Time-to-Pull column stay off.

### Built in this version (details)

- M15.6: the in-game checklist of M15 ([docs/checklists/M15.md](docs/checklists/M15.md)): the threat on the plates for
  tank, damage and healer, the advice, the two options, the tank detection and the cost. Not run yet.
- M15.5: **the Coach's short advice above the name**, still behind the `platethreat` switch (**off**: nothing changes).
  One plate at a time, that of the mob the Coach speaks about (usually the target), shows the short form of the tip of
  the Coach strip (*Ease off*, *Take it back*, at most three words) with the Coach mark, in the colour of that plate's
  badge; the mark alone for a reassurance or a drop of another unit's threat; nothing for *Not enough data*, for a mob
  without a plate, in the demo, with the Coach off or with the new setting *Advice above the name* off (on by default,
  inactive with *Needs the Coach* while the Coach is off). Same rules, priorities and cooldowns as the strip: the Coach
  evaluates nothing more. No ability is named. While an alert holds the strip the plate keeps the Coach's advice. The
  Italian healer form is *Ti sta addosso* (the specified one had four words, open question Q84). Design preview
  `plates-advice`. No new schema of the saved data. Not tried in the game.
- M15.4: two settings in the *Plateswarden* card, both off by default and shown only with the `platethreat` switch
  (**off**: nothing changes). *Colour health by threat risk*: in combat, the health bar and the classification icon of a
  plate with a badge take the badge's colour; without a badge, and with the option off, they keep the colour of the
  reaction (a hostile enemy stays red); a mob that belongs to others stays grey. *Compact badge*: the badge's icon
  alone, without the word. Each applies to every plate at once. No new schema of the saved data.
- M15.1: specification of **the threat on the nameplates** (SPEC-10 §15; nothing is built yet). Each Plateswarden
  plate will show the player's own threat on that mob with the signs of the threat list: the state badge at the left
  (icon only with *Compact badge*), at the right the holder mark, the percentage (for a tank holding the mob its
  margin, `+12`) and the change, an arrow or `~4 s`, only where the monitor or the Time-to-Pull rules allow it; an
  unknown shows `?` and a short reason, because a plate takes no mouse. No mob is read twice: the plate of the
  monitored mob takes the monitor's rows, a tracked mob the tracker's rows, every other plate one read of the player
  (20 per tick at 2 Hz, only in combat), so 40 plates add at most 40 reads a second; the pre-aggro reads only out of
  combat. The data stay in the core and the drawing in the module; without the module nothing is read for the plates.
  The health bar can take the colour of the threat risk; one short advice of at most three words (the short form of
  the Coach's current advice, for every rule that has one) goes above the name of the mob the Coach speaks about. A
  unit without a role also counts as a tank when the game says it is the raid's main tank or has a tank aura. Open
  questions Q80–Q83 (the tank's margin on the plate, the cost and the monitor reading with the window closed, the
  advice only from the Coach strip, who is a tank without a role); ADR 0019 updated.
- M15.2: the data of the threat on the nameplates, behind the new `platethreat` switch (**off**; nothing is drawn
  yet). For each enemy plate the addon knows which mob it is, takes the player's row from the monitor (the target) or
  from the multi-mob tracker when it has a fresh read, and reads the player's threat on every other plate itself, at
  most 20 reads per tick at 2 Hz and only in combat, never a mob twice. Each plate gets the same state and reason as
  the threat list would give (the rules of the threat states are now one function shared by the monitor and the
  plates), its own hysteresis and dwell, the number (the percentage, or a tank's margin) and the change where it is
  allowed. Without the Plateswarden module nothing is read. With the switch, a group member without a role also
  counts as a tank when the game says it is the raid's main tank or has a tank aura (asked again every 5 s in combat);
  a chosen healer or damage role always wins. `/atw debug` has a line for each. Measured offline: one second with 40
  plates costs less than one tick of the monitor and allocates nothing.
- M15.3: **the threat drawn on the plates**, still behind the `platethreat` switch (**off**: nothing changes). Each
  Plateswarden plate gets the state badge of the threat list at the left of the classification icon (same icon, word,
  colour and palettes), and at the right the mark of who holds the mob, the percentage (for a tank holding the mob its
  margin, `+12`) and the change, an arrow or `~4 s` with the prediction mark, only where it is allowed. In *state
  only* there is no number and no change; an unknown shows the grey badge with `?` and a short reason; nothing appears
  out of combat, before the first read or for a mob whose list you are not on. The secondary-marks setting applies
  (*Words only*: *Aggro*, `+`, `−`, `=`). The badge may be 92 points wide, not 84: the Italian *SCONOSCIUTO* does not
  fit in 84. The core and the module now speak version 2 of their interface: install both folders of the same version.
  Design preview `plates-threat`. Measured offline: one second with 40 plates and their threat costs about 431 000
  instructions (budget 660 000) and allocates nothing. Not tried in the game.

### Fixed

- The long memory test (`Tests/long/test_memory.lua`) failed on a machine with the API dump (4 321 KB after loading,
  budget 4 300) and passed in CI (4 193) for the same addon. The test harness counted the buckets of Lua's string table,
  which jump by 32 to 256 KB with every other string of the state (the dump's 1 700 event names, the test files run
  before): it now leaves them out, the same version measures the same everywhere, and a test of `test_mock.lua` checks
  it. The loaded state did grow with M9–M15 (3 245 KB at M8.6, 4 129 after M15.5, measured the new way), from code
  rather than from tables that could wait, so the four budgets are set again by M8.6's rule, about 1.3 times what is
  measured: 5 400 / 1 600 / 6 900 / 24 600 KB (SPEC-08 §8). Tests only: nothing changes in the game.

## [0.14.0] - 2026-12-03

One release for milestones M13 and M14: there is no `v0.13.0` (owner's decision of 2026-12-03, SPEC-09 Q79). **Not
verified in the game**: no probe answer or in-game checklist exists for what is below.

### What you get

- The fix of the window's title bar error (below).
- A second folder in the zip, `AzerothThreatwarden_Plateswarden`, listed in the game's AddOns list as *Azeroth
  Threatwarden: Plateswarden*. It does nothing in this version.

### Included but switched off

- **Plateswarden**, the addon's own enemy nameplates (switch `plates`), and the **pre-aggro count** of hostile
  nameplates not in combat (switch `preaggro`) are in the code and **off**: nothing of them is shown, no game event
  is registered for them and no frame of the game is touched. They need the answers of the in-game probe questions
  P14 and P13, which nobody has run yet; a later version turns them on.
- `/atw pw` answers *This arrives in a later version.*

### Fixed

- The window no longer raises `UI/Window.lua:416: bad argument #1 to 'SetWidth'` the first time it opens by itself
  (at a fight or a group, the window left closed on a wide tab). The state pill had no width until its first state,
  and the client laid the title bar out inside a `GetWidth` that resolved the window's new size while it was still
  being placed: the pill now starts at the width of its icon (a word width that is not a number counts as none), and
  the size handler waits until the window is in its place, which then lays everything out once. The test client now
  refuses a size that is not a number and runs `OnSizeChanged` inside the read that resolves a new size, as the game
  does.

### Built in this version (details)

- M13.5: the in-game checklist [M13](docs/checklists/M13.md) for the pre-aggro count and line (not run yet).
- M13.4: the **pre-aggro line** (behind the `preaggro` switch, off): out of combat, in a group or an instance, the
  compact Monitor says how many hostile nameplates are not in combat and *may join a pull*, as a hypothesis, or that
  the enemy nameplates are off, or why the count is unknown; zero is *not a guarantee*. A short form in a narrow
  window (SPEC-09 Q78). Its setting *Count hostile nameplates before a pull* (off) is in the *Dungeon Focus* card and
  in the profiles; no new saved-data schema. Not verified in game.
- Roadmap: milestones **M14–M17** planned on the owner's request of 2026-12-02 (nothing is built yet): Threatwarden's
  own enemy nameplates in place of the game's (M14, `v0.14.0`), the player's threat on each plate with the signs of the
  threat list and a short advice above the name (M15, `v0.15.0`), advice by class with abilities the character knows
  (M16, `v0.16.0`) and tactical advice, feasibility first (M17, `v0.17.0`); `v1.0.0` follows M17. New ADRs 0023 (own
  nameplates), 0024 (a secret value may be handed to a display widget, never read) and 0025 (techniques learned from
  ThreatPlates and Plater, code rewritten); ADR 0003 updated (the Coach may name an ability the character knows) and
  ADR 0014 (switches `plates`, `platethreat`, `classadvice`, `tactics`). M13.3 now waits for the nameplate layer of
  M14.3. SPEC-00 D47–D53, SPEC-09 R19–R22 and Q60–Q66.
- Roadmap: the owner's answers of 2026-12-02 on M14–M17 (SPEC-09 Q61–Q63, Q65, Q66; SPEC-00 D54–D57): the nameplates
  are called **Plateswarden** and their command is `/atw pw`; they replicate the threat list (same states, colours,
  icons and rules, the unknown shown as unknown); *debuff* means lowering an enemy's damage or removing its buffs,
  two more kinds of ability for M17; the classification icons follow the ecosystem's table; in M17 the Coach
  also says *Interrupt* when a mob casts and the character knows an interrupt or a silence.
- M14.1: specification of **Plateswarden**, Threatwarden's own enemy nameplates (SPEC-10, for `v0.14.0`, behind the
  `plates` switch; nothing is built yet). Only enemies get a plate of the addon (an attackable unit with a hostile or
  neutral reaction that is not a player); friendly, personal, widget-only, forbidden plates and enemy players keep the
  game's. Every part (colour, health, name, level, classification icon, marker, target, cast) has its source in the
  API dump, its category and its *unknown* form; health, name and cast go to the game's widgets unread. The game's
  plate is made transparent with a guard that keeps it so, never moved, so clicks still select the mob and nothing of
  the game's frame is rewritten; no CVar is ever written. The classification icon follows the game's answer only
  (dragon for a boss in a raid, skull for a world boss or a boss elsewhere, crown, star, eye). The plate's layout in
  points, its reaction colours for every palette, the addons that stop it (Plater, ThreatPlates, TidyPlates, Kui
  Nameplates, NeatPlates, ElvUI), the settings (on by default), `/atw pw` and the budget of one second with 40 plates.
  New probe question **P14** (SPEC-08). The pre-aggro count of M13.3 now reads the shared nameplate registry instead of
  registering nameplate events itself (SPEC-07 §9). ADR 0023 and 0024 updated; new open questions Q67–Q71 (enemy
  players, how the game's plate is hidden, ElvUI, two secret yes-or-no answers left to the game's colour choice, on by
  default). Design previews of the plate in the three themes.
- M14.2: probe check **P14**, enemy nameplates, their secrets and the game's plate frames
  (`tools/probe/AzTw_Probe/Checks_Plates.lua`, development only, never distributed; the addon is unchanged). With
  `/atwp watch on`, in and out of combat, every nameplate is read when it appears and once a second: the kind questions
  of SPEC-10 §2.1 and the kind of unit they make, the kind of answer of every part of the plate (the reaction,
  classification, boss flag, level `-1` and raid marker with their value; never a name, GUID, health, spell name or
  duration), the secret predictions, and whether the game's plate frame and its `UnitFrame` are found, protected or
  forbidden. The opt-in trial `/atwp run P14 hide` makes the game's enemy plates transparent for 60 s exactly as
  Plateswarden will (`SetAlpha(0)` and the guard's two hooks), then gives them back on its own, and counts blocked
  actions, the game putting the alpha back, leaks and clicks on a hidden plate; the owner turns on the game's taint log
  by hand and notes what it says. `/atwp run P14` proposes the verdict of SPEC-08 §1. `tools/check_probe.py` now fails
  if P14 names a CVar or a call that moves, shows, hides or re-parents a frame, or writes a game frame outside its trial.
  P1's census now has 81 APIs. Nothing verified in game yet.
- M14.3: the nameplate layer, behind the new `plates` switch (off; nothing visible changes). `Data/Plates.lua` keeps
  one entry per visible `nameplateN` token, without any frame: its kind (enemy, friendly, player, personal, widgets,
  object, or unknown with the reason and the question that said so), and for an enemy its reaction, colour (hostile,
  neutral, tapped, unknown, or chosen by the game when *tapped* is secret), classification icon and combat flag. It
  works only for a consumer (`Plates.Want`: the plates of M14.4, refused while the switch is off, and the pre-aggro of
  M13.3); with none, no game event is registered and nothing is read; the display events are registered only for the
  plates. The first consumer sweeps nameplate1-40; the registry puts `PLATE_ADDED`, `PLATE_REMOVED`, `PLATE_CHANGED`
  and `PLATE_UPDATE` on the Bus with a token and fixed words only. `Core/Compat.lua` gains the questions of the plates
  (reaction, player, player-controlled, tapped, widgets only, game object, level, boss, raid marker), the lookup of the
  game's plate frame (never a forbidden one, read only), the list of nameplate addons that stop the plates (Plater,
  ThreatPlates, TidyPlates, Kui, NeatPlates, ElvUI), the capability `plates` (with the new state `off`) and the
  hand-overs of health, name, cast and the two *FromBoolean* colours to the plates' widgets, unread. `/atw debug` has a
  *Nameplates* section (counts only). The mock client gains nameplate units and frames, answers that can be secret,
  nil or failing, strict widgets that refuse a secret outside a hand-over, and a log of every touch on a game frame.
  Nothing verified in game yet (P14, and the cost with 40 plates, P10).
- M14.4: the plate frame, behind the `plates` switch (off; nothing visible changes). `UI/Plates.lua` makes one frame of
  the addon per frame of the game's nameplates (never more, reused with the game's pool), a child of the game's base
  plate frame centred on it, without the mouse, so clicks still select the mob. For an enemy the game's own unit frame
  is made transparent through `Core/Compat.lua` (`SetAlpha(0)`, and `SetAlpha(1)` to give it back) with a guard that
  puts the alpha back when the game raises it; nothing else of the game's frame is touched (no new parent, anchor,
  field or script). The plate goes back to the game when the unit leaves, becomes a friend, when the game raises the
  alpha more than 5 times in 10 seconds (a *leak*), when the plates are turned off (at once, in combat too) and at
  logout. A unit frame not there yet is tried again at the next frame and at each update. If a blocked action blames
  the addon in combat, new plates keep the game's look until the fight ends. With Plater, ThreatPlates, TidyPlates,
  Kui Nameplates, NeatPlates or ElvUI loaded (also later) no plate is drawn and the reason is kept. `/atw debug`
  counts frames hidden, re-hidden, leaks and blocked actions; the blocked and forbidden actions are now counted while
  the raid frame overlay or the plates are on. The technique follows ThreatPlates and Plater, rewritten (ADR 0025).
  Measured offline: a second of a fight with 40 plates 147 000 Lua instructions and 2 bytes, within a tick of the
  monitor; turning the plates on with 40 plates on screen 298 000, within its new budget of two ticks. Nothing
  verified in game yet (P14, P10).
- M14.5: the parts of the plate, behind the `plates` switch (off; nothing visible changes). `UI/PlateParts.lua` draws
  the health bar (the game's values go straight to the bar, never read) in red for a hostile mob, yellow for a neutral
  one, grey for one already taken, grey-blue with a dashed contour when the reaction is not known; the name (*Unknown*
  when there is none), the level (`??` for a skull level, nothing when hidden), the classification icon on a dark disc
  over the left edge (raid boss dragon, boss skull, elite star, rare elite crown, rare eye), the raid marker and a line
  under the target's plate, with a hatched bar and `?` when the health does not answer. The reaction and cast colours
  follow the colour-blind palettes (`Theme.PLATE_PALETTES`), texts have a halo of the theme's background, and the
  `dragon` icon comes from Azeroth Accord. The places of the M15 threat signs stay empty. One second of a fight with 40
  plates measures 368 000 Lua instructions (its budget becomes two ticks of the monitor, SPEC-09 Q74) and 0 bytes. New
  questions Q72–Q74. Nothing verified in game yet.
- Fix after M14.4 (behind the `plates` switch): the nameplate registry, the plate frames and `Core/Compat.lua` no
  longer set a key of their reused tables back to nil (a field of a removed plate stays until it is read again, a
  token or a frame given back is `false`): Lua 5.1 rehashed a registry entry twice for every plate removed and added,
  and a table again after a collection. The allocation test of SPEC-10 §11, which failed once on CI and never
  again, now keeps the least of three measures, each after a settle second (as the monitor's budget does), the mock no longer builds a log line
  while it is quiet, and a second test covers a collection that finds plates removed. Measured offline: 0 bytes a
  second. Nothing changes in game that can be seen.
- M14.6: the cast bar of the plate, behind the `plates` switch (off; nothing visible changes). While an enemy casts or
  channels, a bar under its plate shows the spell's name and icon, filled by the game itself as the cast grows or the
  channel shrinks (no per-frame work of the addon); a spell that cannot be interrupted gets a lock and a grey bar, left
  to the game's own choice when it hides the answer, and no lock at all when the game does not say. Casts, channels,
  delays, interrupts and failures leave no bar behind, nor does a plate that goes or is reused while its mob casts. The
  cast events are registered only while the plates and their cast bar setting are on; the nameplate registry tells
  later parts when a cast starts and ends and why, never which spell. `/atw debug` counts the casts. One second of 40
  plates with 10 casters stays within the budget. New open question Q75 (which of the game's two end events says why
  a cast ended).
- M14.6b: **Plateswarden becomes its own addon**, on the owner's decision of 2026-12-03, behind the `plates` switch
  (off; nothing visible changes yet). The drawn plates (the frame on each enemy plate, its parts and the cast bar) move
  into a second folder, `AzerothThreatwarden_Plateswarden`, shown in the game's AddOns list as *Azeroth Threatwarden:
  Plateswarden*: unticking it keeps the game's nameplates, and Threatwarden works the same without it (the nameplate
  registry used by the pre-aggro count stays in the main addon, and nothing of the game's plates is touched). The
  plates' settings stay in Threatwarden's saved data, so unticking and ticking the module keeps them. The module joins
  the main addon once, with no global of its own, and a module from another version is refused. `/atw pw` (from
  `v0.14.0`) says whether Plateswarden is on or off, or how to enable it when it is unticked; the card of M14.7 gets the
  on/off button. Release packages now carry both folders (the module does nothing while the switch is off), and
  `tools/install_addon.py` installs both. New ADR 0026; new open question Q76 (the module's folder name and title).
- M14.7: the **Plateswarden settings**, behind the `plates` switch (off; nothing visible changes yet). Settings gets a
  *Plateswarden* card with the on/off button at the top, the cast bar, the size and the level, the note that the enemy
  nameplates are turned on with the game's key (and when they are off), which other nameplate addon stops Plateswarden
  and its limits; with the module unticked the card only says how to enable it. `/atw pw`, `/atw pw on` and `/atw pw
  off` turn it off and on. The Info page credits ThreatPlates and Plater for the technique. New manual page
  *Plateswarden* in both languages and previews of the card.
- M13.1: feasibility check of *pre-aggro* (SPEC-07 §9, for `v0.13.0`, behind the `preaggro` switch, which arrives in
  M13.3): the owner's idea C, a warning before a pull, checked against the API dump and the probe. A **body pull**, a
  **patrol** walking in and **which mob will join** are **not feasible**: no aggro radius, mob link or patrol path is
  readable by an addon, and enemy distances and positions are never used (they would invent data). What can be built is
  a **count**: out of combat and only in a group or an instance, the hostile, attackable nameplates that are not in
  combat, in one line worded *may join a pull* and labelled **hypothesis** (*at least* when some cannot be read, *not a
  guarantee* at zero, *Enemy nameplates are off* when the game's nameplates are off); never a name, a mark on a plate, a
  distance or a speed, nothing in combat, no alert, nothing saved but one setting, off by default. It ships only if
  the new probe question **P13** (SPEC-08 §1) shows that nameplates answer out of combat without secret values;
  otherwise M13 closes as not feasible with no release. Proposed answers in SPEC-09 Q57–Q59; decisions SPEC-00
  D45–D46. No code changed.
- M13.2: probe check **P13**, enemy nameplates out of combat (`tools/probe/AzTw_Probe/Checks_PreAggro.lua`,
  development only, never distributed; the addon is unchanged). With `/atwp watch on`, out of combat, every nameplate is
  read when it appears, at `UNIT_FLAGS` and then once a second: the kind of answer of the nine questions of the
  pre-aggro count (the reaction number only when readable), and what the count would make of it (counted, excluded per
  reason, unknown per reason); at a pull, whether the plates counted a moment before enter combat within 5 s and whether
  `UNIT_FLAGS` came first; the enemy nameplates setting, **read only**, every second and after `CVAR_UPDATE`, with the
  plates seen before and after the owner presses the game's key; on the side, for SPEC-09 Q59, only whether
  `GetUnitSpeed` answers and is above zero. `/atwp run P13` reads every nameplate now and proposes the verdict of
  SPEC-08 §1. Never a name, a GUID, a position or a distance; never a position, distance or range API, and no CVar
  written: `tools/check_probe.py` now fails if the probe names a CVar writer or P13 names one of those APIs. P1's
  census now has 64 APIs. Nothing verified in game yet.
- M14.8: the [in-game checklist of M14](docs/checklists/M14.md) for the owner to run (Plateswarden, the separate addon
  folder, the probe question P14, the taint log, other nameplate addons). Nothing verified in game yet.
- M13.3: the **pre-aggro count** model (`Data/PreAggro.lua`, behind the new switch `preaggro`, off; nothing is
  shown yet): out of combat, in a group or an instance, how many visible nameplates are hostile, attackable and not in
  combat, read from the nameplate registry of M14.3 (it works without the Plateswarden module) with the seven questions
  of SPEC-07 §9.4 in their order; every unreadable answer stays unknown with its reason, a count with unknown plates is
  *at least*, and the enemy nameplates switched off in the game are said as such, never as zero. Never a name, a
  position, a distance or a CVar written. New `Compat.CountUnit` (strict yes/no answers) and capability `preAggro`;
  the *Pre-aggro* section of `/atw debug`. A full pass of 40 plates measures 106 900 instructions and no allocation.

## [0.12.0] - 2026-12-02

**Signals for your role.**

**It has not been verified in the game.** It has been checked by offline tests with a simulated client only; the
[M12 checklist](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.12.0/docs/checklists/M12.md) and the earlier ones have not been run. The
time to pull of M11 (the *Pull in* column) is still in the code but **switched off**.

### Added

- **Role signals in the Threat Coach**: four more tips, each shown only to the role it is for, from data the monitor
  already reads. They are never alerts (no sound, no border) and have the lowest priority, so a fact or a prediction
  about the same fight always comes first.
  - Tank: *Kor may take another mob in about 6 s* (a prediction about another enemy you hold; needs the Dungeon Focus
    and Time-to-Pull) and the drop of another unit that was at Warning or above on your enemy.
  - Healer: *High threat on 2 mobs: ease off healing* (you are at Warning or above on at least two enemies; needs the
    Dungeon Focus).
  - Damage dealer and healer: *Your threat probably dropped: 90 % to 41 %*.
- **A threat drop seen in the readings**: a fall of at least 25 points from 50 % or more within a second, with no gap, no
  stale reading and no change of who holds the enemy, at most once every 3 s per unit and enemy. It is a **calculated
  fact** when the game's raw threat is readable and a **hypothesis** (*probably*, *the cause is not known*) when only the
  percentage is; a hypothesis has no prediction mark and no confidence pill, and its tooltip says *Basis: hypothesis*.
- **Signals card** in Settings, after *Alerts*: three switches (*Another mob may change hands*, *High threat on
  several mobs*, *Threat drops*), saved in the active profile and on in the three presets; it says when a tip needs the
  Dungeon Focus or Time-to-Pull, and that anything needing the combat log or naming an ability is not available.
- **Percentage drops** in the combat report: one more line in the *Fight* card and in each member's card (when, which
  enemy, *from 90 % to 40 % in 0.5 s*, six lines at most), always a calculated fact. The demo shows one drop.
- `/atw debug` has a *Signals* section with the drops seen and the reasons for each refusal.
- The manual has a *Role signals* section with every signal of the idea and its verdict, in English and Italian: what is
  built, what is a hypothesis, and what waits or is not possible (resisted taunts, resisted drops, redirected threat and
  named abilities need the combat log, which the game does not give addons).
- The [in-game checklist of M12](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.12.0/docs/checklists/M12.md),
  not run yet: the switch in the installed copy, the probe checks it depends on, a drop provoked on purpose in a party
  and each role's tips.

### Good to know

- The *Pull in* column of M11 stays **off** (the first tank tip needs it, so that one does not show until it is on).
- No new saved-data schema: the three new settings are added with their defaults and every saved choice is kept.
- A report is built in slices of 2 500 rows or events per frame instead of 5 000, so that finding the drops keeps every
  frame inside its budget; a large recording takes a few more frames to open.
- The monitor's tick costs about 2 % more with the signals on (offline measure), with no allocation per update.
- No network, no combat log and no name of any ability or class: the signals only read what the monitor already reads.

## [0.11.0] - 2026-12-01

**A window for the mobs, and Settings in a window of its own.**

**It has not been verified in the game.** It has been checked by offline tests with a simulated client only; the
[M11 checklist](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.11.0/docs/checklists/M11.md) and the earlier ones have not been run. The
time to pull of M11 (the *Pull in* column) is in the code but **switched off**.

### Added

- M11.5: the [in-game checklist of M11](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.11.0/docs/checklists/M11.md), not run yet: the time to pull (with the `timetopull`
  switch on in the installed copy), the probe checks it depends on, its cost, the mob window and the Settings window.
- M11.1c: a **gear button** in the title bar of the Monitor window and of the mob window: it opens the settings, and
  closes them.
- M11.1c: **Settings in a window of its own**, beside the Monitor window, which stays on screen. It takes about 55 % of
  the screen's width and 70 % of its height, between a readable minimum and a maximum, with the cards in **two columns**
  where there is room and one where it is narrow. Move and resize it as you like: each character keeps the place and the
  size, `/atw reset` puts the proportional ones back. It shares the lock and the scale, closes with Esc and works in
  combat.
- M11.1b: ***Mob window*** (Settings → *Dungeon Focus*, **off by default**, saved per character): the list of the mobs
  gets a window of its own, so that the players' bars and the mobs are on screen together. It is moved, resized and
  closed with Esc like the Monitor window, keeps its own place, size and *Auto height*, shares the lock, the scale,
  *Rows at most*, the theme, the colours and the marks, reads on its own when the Monitor window is closed, and opens and
  closes in combat. The rows, their order and the pinning click are the same; a click leaves the list open. With
  zero-clutter it steps aside in a fight together with the pull bar and comes back with the `eye` button, `/atw focus`
  or its button. `/atw reset` puts its place and size back too.
- M11.1b: a ***Mobs* button** in the title bar of the Monitor window. With the mob window on it shows and hides that
  window; with it off it opens and closes the list inside the Monitor tab, as a click on the pull bar does, and says so
  in its tooltip. With the mob window on, the pull bar and `/atw focus` show the window instead of swapping the list.
  It is the only change on screen while the setting is off.

### Changed

- M11.1c: the **Settings tab is gone**: the window has *Monitor* and *Reports*. `/atw settings`, `/atw about`,
  `/atw view` and the minimap menu open the Settings window. While it is open, the Monitor window does not close by
  itself.
- M11.1c: with the gear, the compact title bar gives up the name *THREATWARDEN* more often, and then its logo, so that
  the module state keeps its word.

### Fixed

- The Dungeon Focus list no longer fails to redraw (a Lua error caught by the addon and counted in `/atw debug`) when a
  pinned mob that nothing names any more is released.

## [0.10.0] - 2026-11-30

**Why did we lose aggro?** After a fight, the report tells what was recorded each time someone who is not a tank took
the enemy.

**It has not been verified in the game.** It has been checked by offline tests with a simulated client only; the
[M10 checklist](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.10.0/docs/checklists/M10.md) and the earlier ones have not been run.

### Added

- ***Aggro lost* cards** in the report, one for each loss in time order (three open, the others at one click, at most 20):
  who took the enemy, from whom and when; in the 5 seconds before, the highest recorded percentage, the first and last
  reading, the points from the holder, an estimated trend with its confidence, the states, the others above Warning,
  alerts, Coach tips and deaths, what happened next and what was missing. Each value has its category.
- ***Open in replay***: the replay opens, paused, at the start of those seconds with the loss selected. The icon of the
  loss on the timeline and the replay's event detail tell the same facts.
- **Export**: the fight text gets an *Aggro lost* section and the CSV a `loss` column with the `loss_*` rows; *Replace
  names* covers them. The comparison adds the median peak of the losses, naming and ordering nobody.

### Good to know

- Every card ends with **The cause is not known.** The game gives addons no combat log, so taunts and threat drops cannot
  be seen. Percentages are relative to whoever holds the enemy.
- A group needs an assigned tank role: without one, whoever holds the enemy is treated as the tank and no loss is
  counted.
- Saved data does not change. Fights recorded with earlier versions get the cards too.
- In a very long fight with several dozen losses, the 256 KB export limit leaves the last rows out and says how many.

## [0.9.0] - 2026-11-30

**Zero-clutter**: the window shows what helps now and puts the rest away. Everything else is as in `1.0.0-rc.1`; the
final `1.0.0` still comes after the in-game checks.

**It has not been verified in the game.** It has been checked by offline tests with a simulated client only; the
[M9 checklist](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.9.0/docs/checklists/M9.md) and the earlier ones have not been run.

### Added

- *In combat only*, a new choice for when the window shows itself: it opens when a fight starts and closes after it (0 to
  60 seconds, 10 by default), also in a group; a window you opened yourself stays.
- A **minimal view in combat**, on by default: the tabs, the list header and the footer step aside during a fight; the
  footer comes back when it warns about the readings.
- **Smart** pull bar and Coach strip, on by default: the pull bar steps aside when you are alone, where no other mob can
  be read, and for healers and damage dealers in a raid (it comes back when another mob is a danger to you); alone, the
  Coach strip takes no room until its first message.
- An **eye button** in the title bar, and `/atw view`, say what is hidden and why and bring everything back until the end
  of the fight. Your state, unknown rows, your own row and alerts are never hidden, and during a fight parts only come
  back.
- The **Combat view** card in Settings; *Pull bar* and *Coach strip* are kept in your role profile.

### Changed

- With the new defaults the window looks different in combat after the update: turn *Minimal view in combat* off, or set
  *Pull bar* and *Coach strip* to *Always*, to keep it as before. Your saved choices are not changed.
- Account saved data is now schema 9 (new keys only): an older version shows it read-only until you restore a copy.

### Documentation

- Manual pages for zero-clutter in English and Italian, and the in-game checklist for M9.
- Roadmap: milestones M9–M13 planned (ADR 0014, SPEC-09 Q39–Q42).

## [1.0.0-rc.1] - 2026-11-29

**Release candidate** of `1.0.0`, published as a pre-release for those who want to try it. Every milestone of the plan
(M1–M8) is built. It is the same addon as `0.8.0`; nothing in the code changes. The final `1.0.0` comes after the
in-game probe and the checklists.

**It has not been verified in the game.** It has been checked by offline tests with a simulated client only. The M0
probe, the in-game checklists [M1](https://github.com/Finland6738/azeroth-threatwarden/blob/v1.0.0-rc.1/docs/checklists/M1.md) to [M8](https://github.com/Finland6738/azeroth-threatwarden/blob/v1.0.0-rc.1/docs/checklists/M8.md) and the
[full release check](https://github.com/Finland6738/azeroth-threatwarden/blob/v1.0.0-rc.1/docs/checklists/release.md) were **not run**. In particular, **not verified in the game**:

- every item of the Definition of Done that needs the real client: the target client, the API probe, the game functions
  used, the threat monitor in real conditions, unknown and insufficient data, the alerts, the absence of Lua errors,
  performance in party and raid, saved data and its migrations, settings surviving a reload and a logout; the manual is
  still to be reviewed after those checks and the project page is not published;
- the answers to the probe questions P1–P12 and what depends on them: whether threat values can be read or are secret,
  how pulling aggro is computed, which units and mobs answer (Dungeon Focus), the threat and combat events, group roles
  (role profiles), restrictions, and what survives a reload;
- the default thresholds (Warning 82 %, Danger 91 %): set from play experience, not measured against the client (P4);
- the cost of reading threat and frame rate (P10);
- the assumptions of the simulated client: the threat computation, secret values, the raid frames;
- taint from the raid frame marks (off until you turn them on): turn them off if the game reports a blocked action.

What the addon cannot do and what depends on the game:
[Limits and Compatibility](https://github.com/Finland6738/azeroth-threatwarden/wiki/Limits-and-Compatibility).

### Documentation

- M8.R: `v1.0.0-rc.1` prepared: the owner answered SPEC-09 Q31 with a release candidate. Changelog, status, manual,
  CurseForge draft and full release check say what is not verified in the game.
- M8.R: `v0.8.0` released on GitHub; the first box of the release step is ticked in the M8 milestone file. CurseForge
  was skipped (no project ID and no `CF_API_KEY`).

## [0.8.0] - 2026-11-29

The eighth test version: **role profiles, the heatmap and accessibility** (milestone M8), switched on, with a
self-sizing Monitor window, report shortcuts and one-file translations.

It has been checked by offline tests only. The M0 probe (which threat data the client gives an addon), the in-game
checklists of [M1](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.8.0/docs/checklists/M1.md), [M2](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.8.0/docs/checklists/M2.md), [M3](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.8.0/docs/checklists/M3.md), [M4](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.8.0/docs/checklists/M4.md), [M5](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.8.0/docs/checklists/M5.md), [M6](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.8.0/docs/checklists/M6.md), [M7](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.8.0/docs/checklists/M7.md) and [M8](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.8.0/docs/checklists/M8.md) and the
[full release check](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.8.0/docs/checklists/release.md) were **not run** before this tag, so **nothing below has been
verified in the real client** and the [MVP check](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.8.0/docs/checklists/M4.md#12-mvp-check) is **not met yet**. In
particular the raid frame marks (off until you turn them on) have never met the game's protected frames: turn them off
if the game reports a blocked action. The probe is a development tool in the repository and is not part of this package.
What the addon cannot do and what depends on the game:
[Limits and Compatibility](https://github.com/Finland6738/azeroth-threatwarden/wiki/Limits-and-Compatibility).

### Added

- M8.8: **in-game checklists**, for the owner to run; none has been run. `docs/checklists/M8.md` checks the profiles,
  the heat and the raid frame marks with the game's taint log, the palettes and marks, the window comfort, a partial
  language, the update from `v0.7.0` and the cost. `docs/checklists/release.md` is the full check before `v1.0.0`: the
  package, new and old saved data, the probe, every checklist M1–M8, the twelve items of the Definition of Done one by
  one, and the go / no-go. What blocks `v1.0.0` is proposed in SPEC-09 Q38. Nothing changes in the addon.
- M8.7: **documentation of limits**. New wiki page *Limits and Compatibility* (English and Italian, linked from *Home*
  and the sidebar): the client, what the addon can and cannot read, what depends on the probe checks P1–P12, what is
  tested offline and not verified in the game, other addons, performance. The READMEs gain a *Limits* section. The
  CurseForge draft (`docs/curseforge.md`, not published) is rewritten for `v0.8.0` and `v1.0.0` with every feature,
  what each depends on, and the owner's checks before publishing.
- M8.6: the **Dungeon Focus rows get the heat** too (behind `heatmap`, off until `v0.8.0`): a light tint for a mob in
  Warning or Danger, by the state its row shows, with the *Colour the monitor rows* setting.
- M8.5: **translations**. A new language is one file in `Locales/` and one line in the TOC: the *Language* card lists
  every language the addon has, each under its own name (on more than one row if needed), and a partial file shows in
  English what it lacks. Italian stays complete. The new wiki page *Translating* (English and Italian) explains how,
  and `CONTRIBUTING.md` points to it. `tools/check_addon.py` now checks placeholders (kind and order), unknown keys,
  colour and texture codes, empty strings, the language's name and its place in the TOC, and counts missing keys as a
  warning; the tests check in every language that the short words fit and that the Coach names no class, ability or
  number; a test adds a partial German file to a temporary copy. Not verified in the game: the language list in the
  card and a partial language after `/reload`, alphabets other than Latin.
- M8.4b (owner's request): **window comfort**. *Auto height* (Settings, *Window*, on) makes the Monitor window as high
  as its rows: from 3 rows to *Rows at most* (10, 3 to 25), with *+N more* beyond. It grows at once; in combat it gets
  lower 2 s later, so a unit that leaves and comes back does not make it jump, and at once out of combat. Its top edge
  stays where you put it and it stays on the screen. Resizing it by the corner turns *Auto height* off and keeps your
  size; the switch, `/atw reset` and *Reset window* turn it on again. The Settings, Info and Reports tabs keep their
  sizes. A **right click on the minimap button** or on the Addon Compartment entry now opens a small menu of the addon
  (none of the game's menus): *Monitor*, *Last report*, *Last replay*, *Settings*; an entry with nothing to open is
  greyed and says why. A **Last fight** button at the bottom of the Monitor opens the report of the latest finished
  fight (an icon where the words do not fit). Not verified in the game: the window in a raid, the menu from the
  Compartment, the footer with the real fonts.
- M8.4: **accessibility**, behind the `accessibility` switch, which stays off until `v0.8.0`: nothing of it is visible
  yet, and with the switch off the standard colours and *Icons and words* apply. Two colour-blind palettes besides
  *Standard*, *Red-green friendly* (blue, golden amber, vermilion, grey) and *Blue-yellow friendly* (teal, pink, red,
  grey), change only the four state colours: each keeps the same contrast in the three themes and keeps Safe, Warning
  and Danger apart in the simulated vision it is for (the figures are in ui-style §4.4; there is no free colour choice).
  *Marks* chooses how the small marks show: *Icons and words* (as before), *Words only* (role, who holds the mob,
  trend, prediction, old data, pull, pin, Coach and mute as short words, left out where they do not fit) or *Icons only*
  (the pull bar shows the icon and the number, the footer a warning icon when the data is poor, with the words in the
  tooltip; the demo keeps saying it is a demo). The state badge always shows its icon and word, and nothing is lost:
  the tooltips keep it. Both are in the *Appearance* card, with a preview of the four badges, and apply at once. Not
  verified in the game: the palettes seen by colour-blind players, the words at the minimum size.
- M8.3: the **heatmap**, behind the `heatmap` switch, which stays off until `v0.8.0`: nothing of it is visible yet, and
  with the switch off it makes no frame and registers no game event. Each row of the Threat Monitor gets a light tint of
  its own state, in five steps (none on Unknown, nor on Safe below 50 %; stronger as a Warning nears Danger; strongest
  on Danger and on someone who holds the mob without being a tank), changing at most once a second inside a state and
  at once when the state changes, with a 120 ms fade and no flashing; the text stays readable on it in every theme. On
  request (*Mark the game's raid frames*, **off by default**) the addon draws marks for Warning, Danger and aggro on a
  non-tank over the game's own party and raid frames, from a separate overlay that never changes, hooks or attaches to
  them: it only reads where they are, out of combat, and every mark hides when the group changes during a fight. The
  risk of protected frames is said on the card and in the manual, with how to turn the marks off; `/atw debug` gets a
  *Heatmap* section that counts any blocked or forbidden action seen while the marks are on. A *Heatmap* card holds the
  two options. Not verified in the game: the frame names on WoW Forever, the marks at common UI scales, the game's
  taint log with the marks on.
- M8.2: **role profiles** (`Data/Profiles.lua`), behind the `profiles` switch, which stays off until `v0.8.0`: nothing
  of them is visible yet, and with the switch off they register no game event and copy nothing. Three profiles, Tank,
  Healer and Damage, shared by all your characters, hold your thresholds, the order of the list and *Pin me on top*,
  the alert choices, the Coach, *Track other mobs* and the heatmap settings. The profile in use is chosen for each
  character: it follows the role your group assigns you (the game's `UnitGroupRolesAssigned`), stays as it is when you
  have no role or the game hides it, keeps a profile you chose by hand until the group gives you a different role (also
  across a reload), and never changes in combat (a change waits for the end of the fight). A change you make in a card
  is saved in the profile in use and only there. New profiles have the owner's thresholds 82/91 for every role, *Pin me
  on top* for healers and damage dealers, and alerts about other mobs for tanks. A *Profile* card (with *Copy from…*
  and *Reset to preset*), `/atw profile [tank|healer|dps|auto]` and a *Profiles* section of `/atw debug` come with it.
  The saved data goes to **account schema 7 and character schema 3** now, with every key of M8 (profiles, heatmap,
  palette, marks): upgrading copies your settings of today into all three profiles, so nothing on screen changes, and
  every saved value is kept.

### Changed

- M8.R: the `profiles`, `heatmap` and `accessibility` switches are on: role profiles, `/atw profile`, the row and
  Dungeon Focus heat, the optional raid frame marks (off by default), the colour-blind palettes and the *Marks* choice
  are part of this version. Entries below and above that say a part is "behind the switch", "stays off" or that nothing
  of it is visible yet describe it before this release.
- M8.6: **final performance and memory pass**. No click, report, comparison, replay, export or end of a recording costs
  more than 1 000 000 instructions in one frame in the offline measure, whatever the size of the recording (before: up
  to about 12 000 000, most of it never seen by the test counter, which did not count coroutines). A long recording now
  **appears after a moment**: *Building report…*, then the chart filling in (offline about 70 frames for a report at the
  limits); two things asked at once take turns. The summary of a fight in the list is made a slice at a time and waits
  while you fight. Many threat events of one instant are gathered into one full read (past 8 in 100 ms, SPEC-09 Q36).
  *Reset settings* repaints once. A tick of the other mobs now costs about 14 % less than a tick of the monitor with 40 units
  with the list open (it was 2 %). Measured memory and saved size in SPEC-01 §5.1 (ADR 0022). Not verified in the game:
  frame times, FPS and memory in the real client (P10).
- M8.4b: the **notice after a fight** with *Open report* is **on** by default. The saved data goes to **account
  schema 8**: an upgrade turns the notice on once where it was saved off, because the saved data cannot tell a choice
  from the old default; turn it off again in the *Recording* card if you had chosen so. The footer of the Monitor
  says *0.2 s ago · 96 % valid (10 s)*, without *Updated*, to make room for *Last fight*.

### Documentation

- M8.1: specification of **role profiles**, the **heatmap**, **accessibility** and the **release path to 1.0.0**
  (SPEC-07 §3–§7 and SPEC-08 §5–§10, Italian), written before the in-game probe like M2–M7, with two decision
  records ([ADR 0020](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.8.0/docs/adr/0020-role-profiles-are-copies-of-chosen-settings-applied-onto-the-live-settings.md),
  [ADR 0021](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.8.0/docs/adr/0021-raid-frames-are-only-overlaid-never-touched.md)). Three profiles (tank, healer, damage)
  hold your thresholds, alert choices, Coach and heatmap settings; the one in use follows the role your group assigns
  you, stays as it is when there is no role or it cannot be read, keeps a choice you made by hand, and never changes in
  combat; upgrading copies today's settings into all three. The heatmap tints the monitor rows by state; the game's own
  raid frames get marks only through a separate overlay that never touches them (off by default, the taint risk
  written, removed if the game blames it). Colour-blind palettes change only the four state colours, words-only and
  icons-only modes change the small marks, and every state keeps its icon and word. Also: the translator guide and
  locale checks, the final performance budgets, the CurseForge page and a *Limits and Compatibility* page, the M8 and
  release checklists, the account schema 7 and character schema 3 (SPEC-02 §3.11; the plan's "schema 3" was out of
  date), ui-style §3.8 and §4.4, SPEC-00 D25–D29, SPEC-09 Q28–Q31 (Q31: **`v1.0.0` is prepared but not tagged until
  the owner decides**, since nothing has been run in the real client yet), R14, R15, and the M8 steps detailed.
  Nothing changes in the addon yet.
- M7.R: `v0.7.0` released on GitHub; the release step is ticked in the M7 milestone file. CurseForge was skipped (no
  project ID and no `CF_API_KEY`).

## [0.7.0] - 2026-11-27

The seventh test version: the **Dungeon Focus** (milestone M7, multi-target), switched on. In a pull with several mobs a
bar in the Monitor tab says which other mob is most at risk and opens a list of them; a click makes one of them the mob
the monitor follows. Alerts about other mobs are off until you turn them on.

It has been checked by offline tests only. The M0 probe (which threat data the client gives an addon) and the in-game
checklists of [M1](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.7.0/docs/checklists/M1.md), [M2](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.7.0/docs/checklists/M2.md), [M3](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.7.0/docs/checklists/M3.md), [M4](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.7.0/docs/checklists/M4.md), [M5](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.7.0/docs/checklists/M5.md), [M6](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.7.0/docs/checklists/M6.md) and [M7](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.7.0/docs/checklists/M7.md) were
**not run** before this tag, so nothing below has been verified in the real client and the
[MVP check](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.7.0/docs/checklists/M4.md#12-mvp-check) is **not met yet**. M7 was built on a **conditional go**: the Dungeon Focus
reads only what the client allows (probe P5, P6 and P9). If the game does not let an addon read other mobs, it shows
*focus and boss only* or *only your target*, with the reason. The later parts stay switched off. The probe is a
development tool in the repository and is not part of this package.

### Added

- M7.4: **alerts about other mobs**, behind the `multitarget` switch, which stays off until `v0.7.0`, and behind the new
  *Alerts about other mobs* switch of the Alerts card (`alerts.onlyTarget`, on by default: only the monitored mob). A mob
  on someone who is not a tank, someone about to pull a mob, a mob no tank has picked up (to whoever *Alerts about
  others* says, by default only the tank), and your own threat on another mob very high (never told to the tank). Only a
  new and worse condition speaks, once per transition, with a cooldown per mob, the gap between alerts about others, the
  mute and the muted units; a sound only for Danger; with the window closed only while the sound is on. Nothing is
  recorded or written in chat. `/atw debug` says how many were raised. Not verified in the game.
- M7.4: a long offline test of 30 minutes (a raid of 40, 40 nameplates, 12 mobs; mobs out of reach, secrets in the
  fight, changing GUIDs, reshuffled nameplates) that holds the multi-mob tick to its read budget, to at most the work of
  a full monitor tick, to flat memory and to no numbers older than their limit (SPEC-01 §5.1). Offline numbers only; the
  cost in the game is still to be measured.
- M7.3: the **Dungeon Focus view**, behind the `multitarget` switch, which stays off until `v0.7.0`: with the switch off
  nothing of it is visible. In combat a **pull bar** under the header of the Monitor tab says how many mobs are followed
  and the riskiest one besides the monitored (*On Mage*, *Close*, *No tank*), *All safe*, or, when the game lets only
  part of the pull be read, *Focus and boss only*, *Only your target can be read here* or *Threat cannot be read here*,
  with the reason in the tooltip; it never says *All safe* while something is unknown. It opens the **list** in place of
  the threat list: one line per mob by risk (reordered at most once a second, at once on Danger) with state, name, who
  holds it, the closest of the others, percentage and margin, the monitored mob ringed, unknown mobs dashed with their
  reason, *+N more*, and a footer with the reach and the age. A click **pins** a mob as the one the monitor follows (a
  pin in the header releases it; your game target never changes). A **Dungeon Focus** card in Settings (track other
  mobs, mobs followed, enemy nameplates), `/atw focus`, an invented pull of five mobs in the demo, the `pull` and `pin`
  icons, the wiki page *Dungeon Focus* in both languages and design previews in three themes. Not verified in the game.
- M7.2: the **multi-mob tracker** (`Data/MobTracker.lua`, `Data/MobRisk.lua`), behind the `multitarget` switch, which
  stays off until `v0.7.0`: nothing of it is visible yet, and with the switch off it registers no game event and reads
  nothing. In combat it finds the other mobs of a pull from your focus, the bosses, your group's targets and the enemy
  nameplates (only while the game shows them), keys each by its GUID so that the same mob is never listed twice and a
  nameplate that moves keeps its mob, and reads at most 8 of them (the monitored one included) on a tick of its own at
  2 Hz, in turn, within 48 threat reads per tick. Each mob gets a state with the monitor's thresholds: a mob on a
  non-tank, someone about to pull it, a mob no tank has picked up, someone close; unknown mobs say why (waiting for a
  read, no unit names it, too old, secret). When the game hides GUIDs or other mobs, it drops to *focus and boss only*
  or *only your target* and says why. The monitored mob's row comes from the monitor itself and is never read twice.
  A mob of the list can be **pinned** as the one the monitor follows (the click comes with the view in M7.3) without
  touching your game target; a new hostile target, the mob's death and the end of the fight release it. `/atw debug`
  has a *Mobs* section (counts only). The account settings go to **schema 6** (`settings.mobs` and
  `settings.alerts.onlyTarget`, with a migration that keeps every saved value); nothing of the list is saved.

### Changed

- M7.R: the `multitarget` switch is on: the multi-mob tracker, the Dungeon Focus, `/atw focus`, the pin and the alerts
  about other mobs of M7.2–M7.4 are part of this version. Entries below and above that say a part is "behind the switch",
  "stays off" or that nothing of it is visible yet describe it before this release.
- M7.4: the multi-mob tick reads at most **40** threat values (48 in M7.2): with 48 it cost more work than a monitor
  tick in a raid of 40 (not yet visible: the switch is off).

### Documentation

- M7.5: the [in-game checklist of M7](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.7.0/docs/checklists/M7.md): turning `multitarget` on in the installed copy after
  backing up the saved data, dungeon pulls with and without nameplates and focus, loose mobs, the reach and secret
  mobs, pinning, the alerts about other mobs, FPS, small sizes, Italian and the tuning notes (Q25–Q27), with the steps
  that also answer probe checks P5 and P6. Not run yet.
- M7.1: specification of **multi-target tracking** and the **Dungeon Focus** (SPEC-07, Italian), written before the
  in-game M0 probe like M2–M6, with a new decision record
  ([ADR 0019](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.7.0/docs/adr/0019-other-mobs-are-read-by-a-separate-budgeted-rotation-and-only-shown.md)). The milestone's
  gate (the probe must show that other mobs can be read) is answered as a **conditional go**: the addon reads what the
  game allows and, when other mobs cannot be queried or their threat is secret, shows *focus and boss only* or *only your
  target*, with the reason on every mob; what the probe will change is one table of sources, the rate and the read
  budget, and, if no other mob answers at all, the switch of the whole part. The monitor keeps following one mob; the
  other mobs of a pull (focus, bosses, your group's targets and the enemy nameplates) are read on a slower tick in
  turn, at most 8 of them and 48 reads per tick, and are only shown, never recorded. A pull bar in the Monitor tab
  opens a list ordered by risk (a mob on a damage dealer or a healer, someone about to pull, a mob the tank has not
  picked up), and a click makes that mob the one the monitor follows without touching your game target. Alerts about
  other mobs come only if you turn them on. Also: SPEC-00 D21–D24, SPEC-09 Q25 (the release before the probe), Q26
  (limits, sources and alerts), Q27 (the click and the order), R4 revised and R13, the account schema 6 (SPEC-02
  §3.10), ui-style §3.7, and the M7 steps detailed in the milestone file. Nothing changes in the addon yet.
- M6.R: `v0.6.0` released on GitHub; the release step is ticked in the M6 milestone file. CurseForge was skipped (no
  project yet).

## [0.6.0] - 2026-11-27

The sixth test version: **Threat Analytics** and the **export as text and CSV** (milestone M6), switched on. A report of
a recorded fight gets an *Analytics* card, the Reports tab a page that compares fights against the same enemy, and
*Export* opens a box with the text to copy yourself. Nothing is saved, sent or posted.

It has been checked by offline tests only. The M0 probe (which threat data the client gives an addon) and the in-game
checklists of [M1](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.6.0/docs/checklists/M1.md), [M2](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.6.0/docs/checklists/M2.md), [M3](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.6.0/docs/checklists/M3.md), [M4](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.6.0/docs/checklists/M4.md), [M5](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.6.0/docs/checklists/M5.md) and [M6](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.6.0/docs/checklists/M6.md) were
**not run** before this tag, so nothing below has been verified in the real client and the
[MVP check](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.6.0/docs/checklists/M4.md#12-mvp-check) is **not met yet**. How much Analytics can show depends on what the
game gives an addon (probe P3 and P9). The later parts stay switched off. The probe is a development tool in the
repository and is not part of this package.

### Added

- M6.6: the **in-game checklist of M6** ([docs/checklists/M6.md](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.6.0/docs/checklists/M6.md)), not run yet: how to turn
  the `analytics` and `export` switches on in the installed copy and back up the saved data, the Analytics card and
  the comparison, *Insufficient data*, the unstable intervals, every export content and format, names replaced, a long
  fight in the export box, small sizes and Italian, and the tuning notes of Q15 and Q22–Q24. Nothing changes in the
  addon.
- M6.2: the **metrics of one fight** for Threat Analytics (`Data/Metrics.lua`), behind the `analytics` switch, which
  stays off until `v0.6.0`: nothing of it is visible yet. It reads a recorded fight and gives its context, the readable
  samples and how much of combat the enemy was monitored, the threshold crossings of the units with enough data, the
  time with a unit in Warning or Danger, how often the enemy changed hands (tank to tank, to a non-tank, back to a
  tank; never the first holder), how often a non-tank took it, the highest percentage of a unit not holding the enemy,
  the unstable intervals (3 changes of state or holder within 10 s in one pull), the risk situations per minute of
  known combat, deaths and alerts. Every figure keeps its category and is *at least* when data were missing; with
  fewer than half the samples readable, or the enemy monitored for less than half of combat, it says *Insufficient
  data*, and *Not available* where the client gave nothing. Where the combat report has the same figure it is the
  report's own number: the report gets one more hook for the changes of holder and its results do not change. Results
  are built a slice at a time and kept in memory for the 25 latest fights; nothing is saved. `/atw debug` has an
  *Analytics and export* section (switches and counts only).
- Tests: `test_metrics.lua`; the wording test covers the new words and forbids words of merit or ranking (ANA-01).
- M6.3: the **comparison of fights and its aggregates** for Threat Analytics (`Data/Compare.lua`), behind the same
  `analytics` switch, still off: nothing of it is visible yet. Fights are compared only against the same enemy (its
  creature number, else its name and classification; an unknown enemy is never compared), by default with the same
  group size, difficulty (a fight with no recorded difficulty passes and says so) and role as the most recent one, at
  most the 20 most recent (the older ones are counted). Threshold crossings, time in Warning or Danger, unstable
  intervals and the risk rate are compared only between fights with the same recorded thresholds, or all with the game
  states; percentages only where values were recorded; a fight that does not fit says *Not comparable* and why, and
  stays out of that aggregate. The aggregates are a total, a median, the lowest and highest value with their fight, and
  the risk situations per minute weighted on the known time; they need at least 2 comparable fights, and a lower bound
  (*at least*, also the counts and times of an interrupted fight) stays a lower bound in every aggregate it enters.
  Nothing ranks people or declares a trend. An overview lists every enemy from the recording headers alone (nothing
  decoded). The comparison is built one fight at a time and pauses during combat; deleted fights leave it, damaged
  ones are counted apart, new ones are announced. `/atw debug` gets the comparison's counts. The list of recordings
  now carries each one's main enemy and the player's role in its header (nothing saved changes).
- Tests: `test_compare.lua`; `Tests/long/test_compare_long.lua` (twenty fights at the row limit: every frame within
  the report's, the memory within the cache of the metrics).
- M6.4: the **Analytics view** (`UI/Analytics.lua`), behind the same `analytics` switch, still off: nothing of it is
  visible yet. The Reports tab gets a *Recordings · Analytics* selector (`/atw reports` opens Recordings; the choice
  stays until a `/reload`). The Analytics page lists the enemies (nothing decoded) and compares the fights of the one
  clicked: filters for group size, difficulty and role, a context line, a table with an *All fights* row of medians and
  one row per fight, the category of every value as a letter (D, C, E) with category, reason, basis and aggregates in
  the tooltips, *Insufficient data*, *Not available* and *Not comparable* written as words, the least important
  columns dropped in a narrow window and kept in the row tooltip, a click opening the fight's report, *Building*,
  *Paused during combat* and *Refresh*. Each report gets an **Analytics** card after the Timeline card, built after it:
  the readable samples, the metrics of the fight with their category, the unstable intervals (a click replays one) and
  *Compare with other fights*. Small switches for the filters, and tooltips of the table may use up to 32 lines.
- Wiki: new page *Threat Analytics* (English and Italian), linked from *Combat Reports* and the sidebar; previews
  `analytics-overview`, `analytics-compare` (also Aurora and Warden) and `report-analytics`.
- Tests: `test_analytics_view.lua`; `test_reports.lua` and `test_ui_texts.lua` cover the selector, the card and the
  words of the new screens.
- M6.5: the **export as text and CSV** (`Data/Export.lua`, `UI/ExportBox.lua`), behind the `export` switch, which
  stays off until `v0.6.0`: nothing of it is visible yet. *Export* in a report and in the comparison opens a box with
  the text already selected, to copy with Ctrl+C: one fight (text or CSV), its events or its readings (CSV), or the
  comparison (text or CSV). Every value carries its category and status; a missing value is never a zero. The CSV is
  RFC 4180 with an apostrophe before anything a spreadsheet could read as a formula; the text is in the language of the
  interface, in code blocks of at most 1,900 characters. A warning says that the text holds the names of your group, and
  a switch (off by default) replaces them with *You*, *Player 1*, *Pet 1*…; enemy and zone names stay. At most 256 KB of
  whole rows, and the box says how many rows were left out. Nothing is written to a file, to the saved data or to the
  chat, and nothing is sent. The diagnostic box and the export box now share one read-only field (`Widgets.CopyArea`).
  `/atw debug` says what the last export was (content, format, size, rows left out, names replaced or not).
- Tests: `test_export.lua`, `test_export_box.lua`, `Tests/long/test_export_long.lua` and a CSV reader for the tests
  (`Tests/lib/csv.lua`).

### Changed

- M6.R: the `analytics` and `export` switches are on: the metrics, the comparison, the *Analytics* page and card, the
  export and its box of M6.2–M6.5 are part of this version. Entries above that say a part is "behind the switch", "still
  off" or that nothing of it is visible yet describe it before this release.

### Documentation

- M6.1: specification of **Threat Analytics** and the **export** (SPEC-06, Italian), written before the in-game M0
  probe like M2–M5, with a new decision record
  ([ADR 0018](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.6.0/docs/adr/0018-analytics-and-export-are-computed-in-memory-and-leave-only-through-a-copy-box.md)).
  Analytics only read recorded fights and save nothing: where the combat report already has a figure (threshold
  crossings, time in Warning and Danger, highest recorded percentage, aggro taken, tank changes, data quality) it is
  the report's own number, and Analytics adds the time with a unit in Warning or Danger, how often the enemy changed
  hands, the threat closest to the tank, unstable intervals and risk situations per minute. A figure with fewer than
  half the samples readable, or an enemy monitored for less than half the fight, says *Insufficient data*; *state
  only* fights are described with game states and no percentages. Fights are compared only against the same enemy,
  with the same group size, difficulty and role by default and the same recorded thresholds, as medians and ranges;
  nothing ranks people. The export is text (code blocks for a chat) or CSV in a read-only box that you copy yourself,
  at most 256 KB, with a warning about your group's names and an option to replace them with *Player 1, Player 2…*;
  nothing is sent, posted or written to a file. Also: SPEC-00 D17–D20, SPEC-09 Q15 (proposed answer for the export),
  Q22–Q24 (when a metric is insufficient, what is compared, what is exported) and R12, ui-style §3.6, and the M6 steps
  detailed in the milestone file. Nothing changes in the addon yet.
- M5.R: `v0.5.0` released on GitHub; the release step is ticked in the M5 milestone file. CurseForge was skipped (no
  project yet).

## [0.5.0] - 2026-11-26

The fifth test version: the **Threat Timeline** and the **Threat Replay** (milestone M5), switched on. The report of a
recorded fight gets a *Timeline* card, and a window of its own replays the fight (`/atw replay`) with play, pause, seek,
step and the events; estimates and gaps are drawn differently from detected readings, and nothing is filled in. It also
**fixes the Lua error raised when the main window changed size** on its wide layout, present in `v0.4.0`.

It has been checked by offline tests only. The M0 probe (which threat data the client gives an addon) and the in-game
checklists of [M1](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.5.0/docs/checklists/M1.md), [M2](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.5.0/docs/checklists/M2.md), [M3](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.5.0/docs/checklists/M3.md), [M4](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.5.0/docs/checklists/M4.md) and [M5](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.5.0/docs/checklists/M5.md) were **not run** before this tag, so
nothing below has been verified in the real client and the
[MVP check](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.5.0/docs/checklists/M4.md#12-mvp-check) is **not met yet**. What the timeline and the replay can show depends on
what the game gives an addon (probe P3 and P10). The later parts stay switched off. The probe is a development tool in
the repository and is not part of this package.

### Fixed

- The main window no longer raises a Lua error when its wide layout (**Reports** or **Settings**) changes size, and the
  Reports tab follows the new size while the window is resized: the size handler called a function declared after it.
  Present since `v0.4.0`; found by reading the code and reproduced with the mock client, not in the real client.

### Added

- M5.6: the [in-game checklist of M5](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.5.0/docs/checklists/M5.md) for the owner: how to back up the saved data and turn the
  `timeline` and `replay` switches on in the installed copy, the report's *Timeline* card and the replay in a party,
  dungeon and raid, the three outcomes, interrupted and truncated recordings, the controls, combat, keys, dashed lines
  and gaps, line regions, frame rate, colours, window sizes (with the resize error fixed above) and the questions
  Q18–Q21. Not run yet.
- M5.5: the **window of the Threat Replay** (`UI/ReplayWindow.lua`), behind the `replay` and `timeline` switches, which
  stay off until `v0.5.0`: nothing of it is visible yet. A window of its own (`AzerothThreatwardenReplay`) with the
  fight in its title (date, zone, enemy, length, *Interrupted*, and links to the linked recording), the chart with its
  lanes, the controls and the speed, the event list with its filters and the detail at the cursor, with the missing data
  of a selected event; under 760 points one panel with an *Events · Details* selector. It opens from the new **Replay**
  button of a report, from the report's *Timeline* card and with `/atw replay` (or `/atw replay <n>`). Every state is
  said (building, damaged, still recording, deleted, state only, nothing readable, interrupted, limit reached,
  read-only). Keys (Space, arrows, Shift + arrows, Home, End, 1–4) only out of combat with the pointer over the window,
  every other key left to the game; `Esc` closes it. Position, size and speed are kept per character (character data
  **schema 2**, migrated from 1 with nothing lost). Six new icons, `Compat.ModifierDown`, five design previews and the
  wiki page *Threat Replay*. Not tried in the real client.
- Tests: `test_replay_window.lua`, character schema 2, `/atw replay`, and the long test of the replay opened and closed
  210 times on the longest recordings.
- M5.4: the **controller of the Threat Replay** (`Data/Replay.lua`), behind the `replay` and `timeline` switches, which
  stay off until `v0.5.0`: nothing of it is visible yet, and the window comes with the next step. It moves a cursor over
  a recorded fight and never reads the game or writes into the recording: play and pause at 1, 2, 4 and 8× (paused and
  refused during combat), steps to the next recorded moment, 5 s jumps, seeking with a view that follows, the next and
  previous event of the list (key events, alerts and tips, all), and a selected event with the 5 s before and after.
  The detail at the cursor gives every value its category: a reading of that moment is detected, an older one up to
  10 s with nothing recorded in between is an estimate with its age, and a missing one says why and since when (*No
  reading since 1:10.2: secret value*); an old number is never shown as current. *State only* shows the game's
  situation, and the missing data of an event's window is listed even when there is none (*No missing data in this
  window*). A playback tick makes nothing and costs under 900 instructions on the longest recording; `/atw debug` says
  whether the replay is open and playing, its speed and the tick's cost. Not tried in the real client.
- Tests: `test_replay.lua`, the wording rules extended to the texts of the timeline and the replay, and the long test of
  the replay's cost at 30 000 rows.
- M5.3: the **chart of the Threat Timeline** (`UI/Timeline.lua`), still behind the `timeline` switch, which stays off
  until `v0.5.0`: nothing of it is visible yet. With the switch on, the report of the Reports tab gets a *Timeline*
  card: the series of up to six units (the player first), lines solid between readings taken at the recording's pace and
  dashed as estimates, gaps as dashed bands with their reason, out of combat as a plain band, the thresholds and the
  100 % line, changes of enemy, who held it, state lanes, grouped event markers and a time axis. The tooltip gives the
  category of every value and never a number between two readings; a click asks for the replay (when it exists), a drag
  selects an interval with its summary, the right button clears it. Regions are pooled and capped (3 000 lines, 1 200
  textures): past a cap the columns widen instead of leaving data out. A client without line regions shows dots and
  bars. Six series colours per theme (ui-style 3.5); `Compat.CursorPosition`; a pool line in `/atw debug`. Not tried in
  the real client.
- M5.2: the **model of the Threat Timeline** (`Data/Timeline.lua`), behind the `timeline` switch, which stays off until
  `v0.5.0`: nothing of it is visible yet. It reads a recorded fight and keeps, per unit, the readings with a number,
  the line between two of them as solid (taken at the recording's pace), dashed (an estimate, up to 10 s with nothing
  unknown in between) or absent with the reason (another enemy, a read without a value, a target change, a paused
  recording, a change to *state only* or *nothing readable*, the end of combat, leaving the threat list, the sample
  limit, too far apart); the gaps of each unit and of the whole chart with their reason; a marker for every recorded
  event; the outcome (values, state only, nothing readable or mixed); the default series and lanes; for the chart's
  width the first, last, lowest and highest reading of each column, never an average, so every peak stays; and the
  summary of an interval. Periods, holders and crossings come from the combat report's own functions, now shared, so
  report and timeline cannot disagree; the report itself does not change. `/atw debug` has a *Timeline and replay*
  section (switches and counts only).
- Tests: `test_timeline.lua` and the long test of the cost of a view at 30 000 rows.

### Changed

- M5.R: the `timeline` and `replay` switches are on: the timeline model and chart, the report's *Timeline* card, the
  replay controller and window, the **Replay** button and `/atw replay` of M5.2–M5.5 are part of this version. Entries
  above that say a part is "behind the switch (off until `v0.5.0`)" or that the switches have to be turned on by hand
  describe it before this release.

### Documentation

- M5.1: specification of the **Threat Timeline** and the **Threat Replay** (SPEC-05 §4–§5 and §8–§10, SPEC-02 §3.9,
  Italian), written before the in-game M0 probe like M2–M4, with a new decision record
  ([ADR 0017](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.5.0/docs/adr/0017-timeline-and-replay-are-views-over-the-recorded-session.md)). Both only read a recorded
  fight: every point of the chart is a reading the monitor made, the chart never averages or fills in, and a line
  between two readings is solid when they were taken at the recording's own pace, dashed as an *estimate* when they
  are further apart with nothing unknown in between, and absent over a gap, which stays visible with its reason
  (secret value, stale reading, nothing readable, no monitored mob, recording paused, limit reached). *State only* and
  unreadable fights say so instead of showing an empty chart. The replay opens in its own window from the Reports tab,
  the report's new *Timeline* card or `/atw replay`: play and pause (paused during combat), speeds 1–8×, steps to the
  next recorded moment, 5 s jumps, an event list, and an event selected shows the 5 s before and after with the data
  that is missing there. Also: character schema 2 for the replay window's position, size and speed, six series colours
  per theme, SPEC-00 D13–D16, SPEC-09 Q18–Q20 (the replay in combat, the controls, what the chart shows and when a line
  is an estimate) and R11, and the M5 steps detailed in the milestone file. Nothing changes in the addon yet.
- M4.R: `v0.4.0` released on GitHub; the release step is ticked in the M4 milestone file. CurseForge was skipped (no
  project yet).

## [0.4.0] - 2026-11-26

The fourth test version: **recording and the combat report** (milestone M4), switched on. It completes the MVP
milestones (M1–M4) in code. A fight in a group or an instance is recorded and kept through a `/reload`; the new
**Reports** tab (`/atw reports`) lists the recordings and shows a short report of each, which says *Insufficient data*
or *Not available* where it must and never names a cause. The default thresholds are now **Warning 82 % / Danger 91 %**
(saved data schema 5).

It has been checked by offline tests only. The M0 probe (which threat data the client gives an addon) and the in-game
checklists of [M1](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.4.0/docs/checklists/M1.md), [M2](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.4.0/docs/checklists/M2.md), [M3](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.4.0/docs/checklists/M3.md) and [M4](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.4.0/docs/checklists/M4.md) were **not run** before this tag, so
nothing below has been verified in the real client and the
[MVP check](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.4.0/docs/checklists/M4.md#12-mvp-check) is **not met yet**. Timeline, replay and the later parts stay switched off. The
probe is a development tool in the repository and is not part of this package.

### Added

- M4.2: the recorder and the sessions, behind the `recording` switch (off until `v0.4.0`, so nothing changes in the
  game yet). A fight in a group or an instance becomes a session saved at once (a `/reload` keeps it): one row for
  every new reading of a value, a row without a number only when the reason changes, and the monitor's events (combat
  start and end, target changes, states, who holds the mob, mode, deaths, alerts, Coach tips, encounters, gaps of the
  tick). Chained pulls within 5 s stay one session, fights under 3 s are dropped, a `/reload` or a logout in combat
  leaves an *interrupted* session and the next one says which one it continues. Account schema 4 adds
  `settings.recording` and `sessions` (migration 3 → 4); `/atw debug` has a *Recording* section.
- M4.3: the storage of the sessions, behind the same `recording` switch (nothing changes in the game yet). At every
  load each saved session is checked on its own: a session saved during a fight (a `/reload`, a logout or a crash) is
  completed and marked *interrupted* with how it ended (reload, login or unknown), never left open; a damaged one is
  set aside in the `corrupt` list with its header only, without touching the other sessions or the settings, and a
  damaged one found when a report decodes it is set aside once out of combat; two sessions with the same id are told
  apart. At most 25 sessions and about 2 MB (estimated) are kept: after every fight, at load and when the limits
  change, the oldest go first, never the session being recorded. Sessions can be deleted one by one or all at once
  (refused for the session being recorded and on read-only data); nothing is written while the saved data is
  read-only. `/atw debug` counts kept, dropped, pruned, damaged and deleted sessions, never a name.
- M4.4: the combat report, behind the `reports` switch (off until `v0.4.0`, so nothing changes in the game yet). From
  the recorded data only it gives duration, main enemy, tanks observed and tank changes, aggro losses, rises to and
  time in Warning and Danger, the highest percentage recorded, data quality, deaths and alerts, each with its data
  category; it says *Not available* or *Insufficient data* with the reason, writes lower bounds (*at least …*) where part
  of the fight was unknown, marks interrupted and truncated recordings, and never states a cause. Long reports are built
  over several frames. With *Notice after a fight* on (off by default), the Coach strip shows *Fight recorded · …* for
  8 s with *Open report*.
- M4.5: the **Reports** tab and the **Recording** card, behind the `reports` and `recording` switches (off until
  `v0.4.0`, so nothing changes in the game yet). The tab shows how much space the recordings take (an estimate), the
  list newest first (date, zone, main enemy, length, your worst state, badges *Recording*, *Interrupted*, *Limit
  reached* and *Continues*) and, under it, the report of the recording clicked, every metric with its category marker
  and, in its tooltip, the category and the reason. *Delete recording* asks twice; read-only data are shown and not
  changed; an empty list says why. The card chooses when and how often fights are recorded, the number and size limits
  (the oldest recordings go at once), the notice after a fight and *Delete all recordings*. `/atw reports` opens the tab.
- M4.6: long tests of recording (`test_recorder_raid.lua`: an hour of fights in a raid of 40, the limits of a session,
  the store at its limits, repeated `/reload` in combat, the Reports tab opened and closed many times) and a budget for
  recording in `test_monitor_budget.lua` (the monitor with a recording open, and the recording tick alone). The mock
  client's `SetPoint` now replaces a point set again, as the game does.

### Fixed

- M4.R: with the *Recording* card in Settings, the *Monitor* card's reading-rate slider was no longer filled in or
  updated (both cards used the same internal name).
- M4.R: the estimated space of a recording now includes its summary at once, not only after the next `/reload`.
- M4.6: packing the recording every 256 rows (behind the `recording` switch, off until `v0.4.0`) made about 60 KB of
  short-lived garbage in combat; it now reuses one table and makes only the packed strings (about 3 KB). The saved form
  is unchanged.

### Changed

- M4.R: the `recording` and `reports` switches are on: the recorder, the storage, the combat report, the end-of-fight
  notice, the Reports tab, the *Recording* card and `/atw reports` of M4.2–M4.5 are part of this version. Entries above
  that say a part is "behind the switch (off until `v0.4.0`)" describe it before this release.
- The thresholds decided by the owner from play (SPEC-09 Q7): **Warning from 82 %** (was 80 %), **Danger from 91 %**
  (was 95 %); hysteresis and the 1 s dwell are unchanged. Account schema 5: a saved pair still at the old defaults
  80 / 95 becomes 82 / 91 once; thresholds you set yourself stay as they are.
- The alerts and the Coach tell a damage dealer or a healer what to do: at Warning *Threat N %: ease off, fewer casts or
  lower ranks* and *Ease off: less damage (less healing), fewer casts or lower ranks*; at Danger *Threat N %: stop damage
  for a moment* (healer: *stop healing for a moment*) and *Very close to taking aggro: stop damage (healing) for a
  moment*, in English and Italian. A tank is never told to stop: its margin alerts and advice keep their words with the
  new thresholds on the second, and a tank that does not hold the mob is told only how close it is. The generic advice
  of lower spell ranks is the one advice about spells allowed (SPEC-09 Q11); still no class, ability or rank number.

### Documentation

- M4.7: the [in-game checklist of recording and the combat report](docs/checklists/M4.md) (how to turn the two
  switches on for the test, a backup of the saved data first), ending with the walk through the MVP Definition of Done
  (three items done, one open, eight waiting for the owner: the MVP is not complete), and a
  [draft of the CurseForge page](docs/curseforge.md) that says what is not verified (not published; title in SPEC-09
  Q17). Not run in the game.
- M4.1: specification of the recorder, the storage and the combat report (SPEC-05 §1–§3 and SPEC-02 §3.7–§4,
  Italian), written before the in-game M0 probe like M2 and M3, with a new decision record
  ([ADR 0016](docs/adr/0016-recordings-are-the-monitors-readings-in-compact-columns.md)). A fight in a group or an
  instance becomes a **session** that records only what the monitor read (never a second reading of its own, never
  anything filled in afterwards), chained pulls within 5 s stay one session, and fights under 3 s are not kept. Samples
  are stored as compact columns (8 characters each) together with the monitor's events (states, who holds the mob,
  target changes, deaths, alerts, Coach tips); a `/reload` or a logout in combat leaves an *interrupted* session that
  says so. Storage keeps at most 25 sessions and about 2 MB by default (both settings), removes the oldest first, sets a
  damaged session aside on its own, and lets you delete one or all. The report lists duration, main mob, tanks and tank
  changes, aggro losses, threshold crossings and time in Warning and Danger per player, the highest percentage
  recorded and the data quality, each with its data category, saying *Not available*, *Insufficient data* or a lower
  bound where the data is missing, and never a cause. Also: account schema 4 (`settings.recording`, `sessions`), the
  *Recording* card and the *Reports* tab, `/atw reports`, the tests per step, SPEC-09 Q8 and Q15 refined and a new Q16
  (record only in a group or an instance by default), and the M4 steps detailed in the milestone file. Nothing changes
  in the addon yet.
- M3.R: `v0.3.0` released on GitHub; the release step is ticked in the M3 milestone file.

## [0.3.0] - 2026-11-26

The third test version: **Alerts and the Threat Coach** (milestone M3), switched on. When a risk begins (your state
rises to **Warning** or **Danger**, or the unit holding the mob changes) one alert appears in the Monitor tab, with a
tint of the window's border and, if you turn it on, a game sound; never in chat. The Coach shows one short tip at a
time for your role, each with its reason and the category of its data. `/atw mute`, a key binding and an *Alerts* card
in Settings control them. The cooldown, the thresholds and the messages are **provisional**.

It has been checked by offline tests only. The M0 probe (which threat data the client gives an addon) and the
[in-game checklist of M3](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.3.0/docs/checklists/M3.md) were **not run** before this tag, and those of
[M1](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.3.0/docs/checklists/M1.md) and [M2](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.3.0/docs/checklists/M2.md) are **still open**,
so nothing below has been verified in the real client. Recording and reports are switched off until later versions. The
probe is a development tool in the repository and is not part of this package.

### Changed

- M3.R: the `alerts` and `coach` switches are on: the alerts, the Coach, their strip, Settings card, `/atw mute`, key
  binding and row menu of M3.2-M3.5 are part of this version. Entries below that say a part is "behind the `alerts`
  switch (off until `v0.3.0`)" describe it before this release. With the Coach on, the offline cost of a monitor tick
  allocates 39-113 bytes (the strip's new texts) instead of 14-27; the long tests now bound both.

### Added

- M3.5: alert settings and the quick mute, behind the `alerts` and `coach` switches (off until `v0.3.0`, so nothing
  changes yet for players). An *Alerts* card in Settings (alerts, message, visual effect and sound, cooldown, alerts
  about others, the pet, the monitor's thresholds with a button to their card, the note that the game's own threat
  warning may warn twice, and the Threat Coach switch); `/atw mute` and a key binding with no default key
  (`Bindings.xml`) that mute the alerts until the end of the fight, or of the next one; a right-click menu on a row,
  *Mute alerts about this unit* (until a reload, nothing saved). Design previews `settings-alerts` and `alert-muted`;
  manual pages *Settings*, *Commands* and *Alerts and Coach* updated.
- M3.4: the Coach strip in the Monitor view, behind the `alerts` and `coach` switches (off until `v0.3.0`, so nothing
  changes yet for players). Between the header of the enemy and the list: an alert with its state badge for 4 seconds
  (a more severe one replaces it), then the Coach's tip, with a confidence pill for estimates and predictions, *Alerts
  muted*, and *Advice appears during combat* out of combat; hover for the whole text, why, the data category, the
  confidence and since when. In a low window the list header gives way, never the strip. The window's border takes the
  colour of an alert's state once (120 ms in, 1.5 s, 320 ms out; no flashing, no glow); with the window message off the
  title bar's pill shows the state's icon too. Alerts gain a reason in the tooltip (new `ALERT_WHY_*` texts in English
  and Italian), two icons (`coach`, `mute`), design previews and a new manual page *Alerts and Coach*.
- M3.3: the Threat Coach rules, behind the `coach` switch (off until `v0.3.0`, so nothing changes yet for players). One
  tip at a time for your role (tank, DPS, healer), each with its reason, the category of the data it rests on and, for
  estimates and predictions, a confidence; predictions only with medium or high confidence, with *may* and *about*.
  *Not enough data for advice* with the reason when your row is unknown, the tank is unknown or the trend is not ready.
  A tip that leaves does not come back before its cooldown (8 s, 15 s for reassurances); the numbers change at most
  once a second. No message names a cause, an ability or a class (a test checks every Coach and alert text in both
  languages). New setting `settings.coach.enabled` (on by default; its switch comes with the Alerts card in M3.5).
  `/atw debug` shows the current tip and the rules shown.
- M3.2: the alert manager, behind the `alerts` switch (off until `v0.3.0`, so nothing changes yet for players). An alert
  is raised only when a risk **enters**: your state rises to Warning or Danger, or the unit holding the mob changes (a
  new `AGGRO_CHANGED` event of the monitor). Seven kinds (Warning, Danger, aggro, margin, lost mob, pet, others), one
  alert per transition, a cooldown per kind and unit that survives target changes and fights, at most one alert about
  others and one sound every 3 s; only in combat and for the monitored mob. Channels: a message and a visual effect for
  the window (drawn from M3.4), a game sound for Danger and aggro (off by default), never anything in chat. A mute until
  the end of the fight and a per-session exclusion of a unit (their command, key and menu arrive with M3.5). Account
  saved data move to schema 3 (`settings.alerts`; a migration adds the defaults and keeps everything else). `/atw debug`
  has a new *Alerts and Coach* section.

### Documentation

- M3.6: the in-game checklist of M3, [docs/checklists/M3.md](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.3.0/docs/checklists/M3.md): the demo and the Alerts card,
  a damage dealer nearing the tank, the tank losing the margin and the mob, a healer, a hunter's pet, *state only* and
  unknown data, mute and the key, the sound, the game's own warning, readability, and the tuning notes of the cooldown
  (Q12) and of the messages (Q11); how to switch `alerts` and `coach` on in an installed development copy. **Not run
  yet.** README and checklist index updated.
- M3.1: specification of alerts and the Threat Coach (SPEC-04, Italian), written before the in-game M0 probe like M2.
  Alerts fire only when a risk **enters** (a state rises, or the unit holding the mob changes: a new `AGGRO_CHANGED`
  event of the monitor), never on every update, with a cooldown of 8 s per kind and unit, on three channels (a message
  in the window, a one-time tint of the window border, a game sound for Danger and aggro, off by default), never in
  chat and never opening the window; `/atw mute` and a key binding mute them until the end of the fight. The Coach
  picks one tip at a time from a rule table per role (tank, DPS, healer), each with its reason, its data category and,
  for predictions, a confidence (only medium or high); it never names a cause or an ability, and says *Not enough data
  for advice* with the reason when the data is unknown or *state only*. Also: the Coach strip in the window, account
  schema 3 (`settings.alerts`, `settings.coach`), the *Alerts* settings card, the tests per step, SPEC-09 Q11–Q12
  refined, and the M3 steps detailed in the milestone file. Nothing changes in the addon yet.
- M2.R: `v0.2.0` released on GitHub; the release step is ticked in the M2 milestone file.

## [0.2.0] - 2026-11-26

The second test version: the **Threat Monitor** (milestone M2), switched on. On the mob you target (or on your friend's
target) the Monitor tab lists who is on its threat list, the tank, the scaled percentage, the margin, the trend and the
state **Safe**, **Warning**, **Danger** or **Unknown**. What it shows depends on what the client gives an addon:
**values**, **state only** (no numbers) or **unknown**, always with the reason, never an invented number. `/atw demo`
plays an invented fight to try it without one. The thresholds (Warning 80 %, Danger 95 %) and the rate (5 reads per
second) are **provisional**.

It has been checked by offline tests only. The results of the M0 probe (which threat data the client gives an addon)
and the in-game checklists of [M1](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.2.0/docs/checklists/M1.md) and [M2](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.2.0/docs/checklists/M2.md) are **still open**, so nothing
below has been verified in the real client. The monitor was built before the probe, on the specification's assumptions.
Alerts, Coach, recording and reports are switched off until later versions. The probe is a development tool in the
repository and is not part of this package.

### Documentation

- M2.8: the [in-game checklist of M2](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.2.0/docs/checklists/M2.md): the monitor solo, in a party, a dungeon and a raid, the
  tank line and margin, Warning and Danger without flicker, target changes and deaths, *state only* and unknown values,
  sorting, the settings, demo mode, CPU and frame rate in a raid at 2, 5 and 10 Hz, and the threshold tuning notes
  (Q7). README status updated: M2 is complete in code; the in-game check and the probe are open.

### Added

- M2.7: performance budget and long tests of the threat monitor. Long scenarios (`Tests/long/test_monitor_raid.lua`,
  on a simulated raid of 40, `Tests/lib/raid.lua`) play hours of combat ticks through the whole pipeline, from the
  scanner to the list: one mob at 2, 5 and 10 Hz with tank deaths, a boss and four adds with frequent target changes
  through the three probe outcomes, and states oscillating around the thresholds; the state rules are checked on every
  tick and memory, pools and frames stop growing. A per-tick budget (`Tests/long/test_monitor_budget.lua`) fails the
  *Long tests* workflow on a regression of work (VM instructions), allocation or time (relative to a reference loop);
  the workflow now runs on changes to the interface too. The default of 5 reads per second stays provisional until the
  in-game probe P10; its offline cost is recorded in SPEC-09 Q14 and SPEC-01 §5.

- M2.6: monitor settings and demo mode, behind the `monitor` switch. A *Monitor* card in Settings: Warning and Danger
  thresholds (Danger always at least 5 points above), reads per second (2-10 Hz, default 5, provisional), units per read
  (5-40), when the window shows (*In group or combat*, the default: it opens at a fight and on joining a group and
  closes 10 s after a fight outside a group; *Always*; *Manually*), the order of the list, *Pin me on top* and *Follow
  the target of a friend*. The account's saved data move to schema 2 (`settings.monitor`; a migration adds the
  defaults and keeps everything else). `/atw demo` (or the button of the card) plays an invented fight through the same
  model, states and list as a real one, marked *Demo* in the window; it reads nothing from the game, saves nothing, and
  stops with `/atw demo stop`, when the window closes or as soon as a real fight starts. Design previews of the card and
  of the demo, and the wiki pages *Settings*, *Threat Monitor* and *Commands* updated.

- M2.5: the threat list view in the Monitor tab, behind the `monitor` switch (off until v0.2.0; the M1 text stays
  while it is off). `UI/ThreatList.lua`: the header of the monitored mob (name, kind, your state, the tank, the
  margin), one row per unit on its threat list (class colour, role and holder icons, bar, scaled percentage, margin in
  a wide window, a state badge with icon and word, trend arrow or `~2 s` of a prediction, your row ringed), tooltips
  with every value, its reliability category and the reason of everything missing, the *state only*, unreadable, empty,
  out of combat, combat ended, dead and lost views, a data-quality footer, four orders (percentage, absolute threat,
  risk, recent change) with *Me on top*, at most one new order a second and at once on Danger, *+N more* with your row
  always visible, and a narrow layout that keeps the state's word. It redraws once per update, only while visible, and
  writes a text only when it changes. The title bar's pill follows the monitor's mode. New role icons in the icon sheet,
  new locale keys in English and Italian, design previews of every state and the wiki page *Threat Monitor*.
- M2.5: for the view, `Compat.ClassColor` and `Compat.Unit.Classification`, the mob's name, classification and holder
  name in `Data/TargetTracker.lua` (and `TARGET_STATUS` when a dead mob is deselected), and the share of valid reads of
  the last 10 s in `Data/ThreatScanner.lua`.

- M2.2: the threat scanner and the target tracker, behind the `monitor` switch (off until v0.2.0).
  `Data/TargetTracker.lua` picks the monitored mob (the hostile target, or the target of a friendly target), keys it by
  GUID or by a counter when the GUID is secret, and sees target changes, a death, a disappearance and a new creature
  behind the same token (`TARGET_CHANGED`). `Data/ThreatScanner.lua` reads the threat of the player, the pet and the
  party or raid only in combat, with a mob and a consumer (the window on the Monitor tab): threat events gathered to at
  most one full scan every 100 ms plus a 5 Hz tick that stops at the end of combat, a cap of units read per scan with a
  round robin, one pooled record per unit and no allocation per scan; nil, error, missing and secret answers are kept
  as their reason, never as a value (`THREAT_SCANNED`, the threat capabilities). Compat gains allocation-free unit and
  group reads (`Compat.Unit`, `Compat.Group`, the new API entry `group.RaidIndex` for `UnitInRaid`) and the lead of the
  unit holding the mob (`Compat.Threat.ReadLead`). After a `/reload` in combat the combat starts again from the
  player's combat flag at `PLAYER_ENTERING_WORLD` [probe P12].

- M2.3: the threat model and calculator, behind the `monitor` switch. `Data/ThreatModel.lua` keeps one pooled row per
  watched unit: whether it is on the mob's threat list, stale (older than twice its read interval, at least 0.5 s, or
  after the fight), why its values are missing, and every value with its reliability category (detected, calculated,
  estimated, predicted; unknown with a reason when missing). `Data/ThreatCalc.lua` computes the margin (100 minus the
  percentage, or for the tank 100 minus the second highest), the trend (least squares over the valid samples of the
  last 3 s, at least 3 samples over 0.5 s, with a high, medium or low confidence, otherwise *Insufficient data*) and
  the time to overtake (only with a rising trend of at least medium confidence, within 10 s). Samples start again at a
  new mob, a new fight, a new holder of the mob and after a gap of more than 1 s. Each update publishes
  `THREAT_UPDATED` and allocates nothing.

- M2.4: threat states, thresholds and tank detection, behind the `monitor` switch. `Data/ThreatState.lua` gives every
  row on the threat list SAFE, WARNING, DANGER or UNKNOWN with its reason: a non tank on its own percentage (WARNING at
  80 %, DANGER at 95 %, provisional, or while it holds the mob), the tank holding the mob on its margin over the
  second, the game's threat state in *state only* mode, UNKNOWN with the reason when nothing is readable or the row is
  stale. A predicted WARNING when the trend reaches DANGER within 3 s with at least a medium confidence. Hysteresis of 3
  points and a 1 s dwell for falls (rises are immediate), also after the fight, so states never flicker. Tanks are the
  units with the TANK role, or whoever holds the mob when no one has it; a tank that loses the mob to a non tank is
  DANGER (*lost aggro*); no readable holder is an Unknown tank. `STATE_CHANGED` only on a real change of the shown
  state, `THREAT_MODE_CHANGED` when the reading mode changes. The thresholds read the player's settings when they exist
  (M2.6).

### Changed

- M2.R: the `monitor` switch is on: the threat monitor of M2.2-M2.7 (scanner, model, calculator, states, threat list,
  settings and demo mode) is part of this version. The Monitor tab no longer says that monitoring arrives later, and the
  module pill, the `/atw demo` command and the *Monitor* card of Settings work. Entries below that say a part is
  "behind the `monitor` switch (off until v0.2.0)" describe it before this release.

- M2.7: three allocations per tick removed from the threat list, with no change of behaviour: reading a setting
  (`Config:Get`, done at every bar animation) no longer splits its path each time, recolouring a region in
  `UI/Theme.lua` writes over its entry instead of making one, and the list asks for the colour of a class once. In a
  raid of 40 a tick with changing values went from about 12 KB of new tables to a few bytes of new text.

- M2.4: the scanner's allocation test keeps the smallest growth of three batches of 500 scans under 4 KB, as the
  model's test does: a growth of the Lua state outside the scans (2.5-2.8 KB now and then) no longer fails it, while
  an allocation per scan (at least 16 KB) still does.

- M2.1: the test fight scripts (`Tests/lib/fight.lua`) gain the verbs `outcome` (the three probe outcomes,
  `Fight.OUTCOMES`), `role`, `secrets`, `answer`, `clearAnswers`, `silent` and `event`, for the monitor's tests.

### Documentation

- M2.1: specification of the threat monitor, written before the M0 probe results by the owner's decision of
  2026-11-25 and designed for every probe outcome (threat values readable, *state only*, nothing readable). SPEC-03
  §1–§3: per-row reading modes, the monitored mob (target or target of target), units watched and their cap, threat
  events plus a 5 Hz combat tick (provisional), freshness, hysteresis and a 1 s dwell, the tank margin, trend and time
  to overtake with confidence, sorting, and what each state looks like; §5.1 when the window shows itself (Q13); §6 the
  modules, Bus events and tests of each step M2.2–M2.7. SPEC-02: `ThreatRecord` and `ThreatRow` fields, calculated
  values, schema 2 (`settings.monitor`). SPEC-08 §2.1: the fight-script format. The decision is recorded in SPEC-00 §7
  (D7), the roadmap and M0.7's scope.
- M1.R: `v0.1.0` released on GitHub; the release step is ticked in the M1 milestone file.

## [0.1.0] - 2026-11-25

The **first test version**: the foundations of the addon (milestone M1). It is built for WoW Forever (Interface 16001)
and has saved settings with migrations, English and Italian, three themes, a movable window, Settings and an Info page with
the credits, the commands `/atw` and `/threatwarden`, a minimap button, the Addon Compartment entry and the diagnostic
report `/atw debug`. **It reads no threat yet**: the threat monitor arrives in v0.2.0, and every part of a later
milestone is switched off.

It has been checked by offline tests only. The in-game check of M1
([checklist](https://github.com/Finland6738/azeroth-threatwarden/blob/v0.1.0/docs/checklists/M1.md)) and the results of
the M0 probe (which threat data the client gives an addon) are **still open**, so nothing below has been verified in the
real client. The probe is a development tool in the repository and is not part of this package.

### Added

- M1.8: the **Settings** page (`UI/Settings.lua`): Appearance (theme Nebula, Aurora or Warden, neon effects,
  animations, addon or game font), Language (Automatic, English, Italiano, with *Reload now*), Window (lock, scale,
  minimap button, reset window) and *Reset settings*, which asks for a second click. Every change applies at once,
  except the font (complete after a game restart) and the language (after a reload); saved data that cannot be written
  is announced and never rewritten. The same page is in the game's own settings window, if the client allows it. The
  **Info** page (`UI/About.lua`, `/atw about`): logo, version, *Created and designed by Finland. Made with the Italian
  guild NEBULA.* with the NEBULA logo of the theme, the repository and Ko-fi in copy boxes, licence and notices.
  Design previews (`tools/make_mockups.py`, `docs/specs/mockups/`, never screenshots) of the window, Settings and Info
  in three themes and two languages; wiki pages *Installation*, *Interface Tour*, *Settings* and *About*. Not run in
  the game.
- M1.7: the main window (`UI/Window.lua`): compact layout for the Monitor tab (which says that threat monitoring
  arrives in v0.2.0), wide layout for Settings (a placeholder until M1.8), title bar with the logo, the module state
  (*Off* in this version), lock and close; moved by the title bar, resized from the corner grip, scaled and locked;
  position, size, scale, lock, tab and visibility remembered per character; Esc closes it; it comes back inside a
  smaller screen. **`/atw`** and **`/threatwarden`** (`Core/Commands.lua`) with `show`, `hide`, `lock`, `unlock`,
  `reset`, `settings`, `about`, `debug`, `help`, in English and Italian; `demo`, `mute` and `reports` say which version
  brings them. A minimap button (hideable, saved per account) and the Addon Compartment entry (`UI/Launcher.lua`):
  left click shows or hides the window, right click opens Settings. Wiki page *Commands*. Not run in the game.
- M1.6: the look of the addon. `AzerothThreatwarden/Media/` with the textures and icons drawn by
  `tools/make_media.py` (rounded shapes, shadow, glows, the icon sheet with four state icons of different shapes), the
  logo from the owner's picture (also the AddOns list icon), the NEBULA logos for the credits and the fonts Outfit,
  JetBrains Mono and Orbitron with their OFL texts (`tools/make_fonts.py`). `UI/Assets.lua`, `UI/Theme.lua` (Nebula,
  Aurora and **Warden**; the SAFE, WARNING, DANGER and UNKNOWN colours identical in every theme; a theme changes without
  `/reload`; fonts fall back to the game's), `UI/Motion.lua` and the widget kit `UI/Widgets/` (buttons, cards, tabs,
  title bar, dialog, fields, switch, slider, select, tooltip, and the threat bar, state badge and stripe, with no data
  until v0.2.0). The `/atw debug` box now has this look, and the report gains a *Look* section. `check_addon.py` also
  requires every media file in `UI/Assets.lua`, `check_package.py` every media file in the package. Not run in the game.
- M1.5: `Core/Config.lua` keeps the two SavedVariables (`AzerothThreatwardenDB` per account, `AzerothThreatwardenCharDB`
  per character) at schema 1 of SPEC-02 §3: typed rules with enumerations and ranges, defaults added without
  overwriting, one idempotent migration step per version run on a copy, **read-only** when the saved schema is newer
  (or a migration fails: the data is never rewritten), damaged tables set aside under `corrupt` (at most 5) instead of
  stopping the addon, unknown keys always kept; `Config:Set` validates and emits `CONFIG_CHANGED(path)`. The language
  setting `account.settings.language` (`auto`, `enUS`, `itIT`) is applied by `Core/Locale.lua` at load: `auto` follows
  the client, other client languages fall back to English, a change takes effect after `/reload` (the Settings page to
  change it is M1.8). The *Saved data* section of `/atw debug` now comes from Config (schema found, read-only, `corrupt`
  entries, problems corrected, size). Not run in the game.
- M1.4: `Core/Compat.lua`, the only door to the game: the API table of SPEC-01 §8.2 (58 entries, checked against the
  Forever dump) with the states available, missing, restricted and error; the capabilities of §8.4, unknown until a
  reading proves them; the client restrictions; secret-value checks that never read a secret; the normalized threat
  read (`Compat.Threat.Read`: values, state only or none, with the reason), allocation-free, ready for M2.
  `Core/Bus.lua` (internal events), `Core/Scheduler.lua` (named, bounded ticks; none runs yet) and
  `Core/Diagnostics.lua` (the addon's error ring and the diagnostic report, in English and without names).
  **`/atw debug`** opens the report in a box, already selected, to paste into a bug report; the other commands arrive
  with the window (M1.7). A test checks that no file but Compat calls the game. Not run in the game.
- M1.3: the offline test harness `Tests/` (development only, never packaged), adapted from Azeroth Accord:
  `run_tests.py` (lupa 2.8, Lua 5.1, the real libraries and the addon in TOC order, a name filter, `-v`, `--long`, the
  libraries fetched when missing), assertions and harness with a `/reload` and re-login simulation of the SavedVariables,
  and a mock client for the environment, secret values, clock and timers, frames and events, the client build, units and
  groups, combat and instances, and the threat API (computed, scripted, secret and `nil` answers; each file cites the
  Forever dump and marks what is an assumption until the probe). Fight scripts (`lib/fight.lua`) for scripted pulls.
  Tests of the addon's start, `/reload`, feature switches (all off), the language tables (ADR 0009 rule 3) and of the
  harness itself; the first long scenario (a 40-player raid). CI always runs the quick tests, the *Long tests* workflow
  the long ones.
- M1.2: the addon skeleton `AzerothThreatwarden/` — TOC for Interface 16001 with the two SavedVariables, the Addon
  Compartment functions, licence and credits; `embeds.xml` with LibStub, CallbackHandler, AceAddon, AceEvent,
  AceConsole, LibDataBroker and LibDBIcon; `Core/Init.lua` (addon object, Forever check, lifecycle, combat start and
  end, debug sections, Compartment entry points), `Core/Locale.lua` (own language tables, English as fallback),
  `Locales/enUS.lua` and `itIT.lua`, `Core/Features.lua` with every later part switched off. It shows only its entry in
  the AddOns list and in the Addon Compartment; no window, command or saved setting yet. Not run in the game.
- M1.2: tools copied from Azeroth Accord: `fetch_libs.py`, `install_addon.py`, `check_addon.py` (TOC, embeds, locales,
  colours, media) and `check_package.py` (what the release zip holds; never the probe or `assets/`), both run by
  `check_docs.py`; [docs/RELEASING.md](docs/RELEASING.md) and [docs/third-party.md](docs/third-party.md).

### Documentation

- M1.9: the in-game checklist of milestone M1 (`docs/checklists/M1.md`), to be run by the owner in WoW Forever
  and reported with the *In-game test report* form; README status: M1 complete in code, in-game check open. Not run
  in the game.
- M0.0: repository bootstrap. The owner's original specification (`docs/specs/source-specification.md`) and the
  detailed specification in Italian, [SPEC-00](docs/specs/SPEC-00-vision-scope.md) to
  [SPEC-09](docs/specs/SPEC-09-risks-open-questions.md): vision and the binding data reliability categories, platform
  and the threat APIs of the Forever dump (including **secret threat values** and the missing
  `CombatLogGetCurrentEventInfo`), data model, monitor, alerts and Coach, recording and replay, analytics,
  multi-target, the M0 probe checks P1–P12, risks and open questions. The owner's answers of 2026-11-25: names
  `AzerothThreatwarden` and `/atw` (Q1), GPL-3.0 for everything (Q2), MVP = M1–M4 (Q3), a standalone addon with NEBULA
  credits (Q4). ADRs 0001–0015 and their index. `ROADMAP.md` and one file per milestone, M0 to M8, with steps, checks
  and the model and effort of each step's session. `CLAUDE.md`, `CONTRIBUTING.md`, `CODE_OF_CONDUCT.md`, both READMEs
  and the first wiki pages in English and Italian.

- M0.1: probe specification. [SPEC-08 §1](docs/specs/SPEC-08-quality-probe-release.md#1-probe-m0) now details every
  check P1–P12 of the probe `AzTw_Probe`: exact calls and unit tokens (checked against the Forever dump), contexts
  (solo, party, dungeon, raid, battleground), the fields recorded per reading (never names or player GUIDs, secret
  values only as `secret`), how the owner runs it, and the consequence of each verdict (supported / partially / not
  supported) on specs, ADRs and milestones. New common rules PRB-01–PRB-06, the context stamp and P3b (whether a secret
  value can be shown without being read). [docs/spike/README.md](docs/spike/README.md): what the probe is, the planned
  install (`tools/install_probe.py`, `tools/local.ini`), the planned `/atwp` commands and the in-game procedure per
  context. SPEC-01 §2: the threat secrecy checks live in `C_Secrets`.

- M1.1: specification of architecture, data, window and look, written before the probe results (what waits for the
  probe is marked **[probe Pn]**). [SPEC-01](docs/specs/SPEC-01-platform-architecture.md): every M1 module with its
  responsibility, Bus events and tests; the Bus event table up to M4; the feature switches; the Compat API table drawn
  from the Forever dump, the capabilities (`threatValues`, `threatState`, `groupThreat`…) and the normalized threat
  read that asks `C_Secrets` before each call; the `/atw debug` report; languages. [SPEC-02 §3](docs/specs/SPEC-02-data-model-storage.md#3-savedvariables):
  schema 1 of both SavedVariables (keys, types, defaults, enums, `settings.language` for Q5) and the load, migration
  and corruption rules (DAT-24, DAT-25). [SPEC-03 §4–§5](docs/specs/SPEC-03-threat-monitor-ui.md#4-finestra): one window
  with a compact layout (Monitor) and a wide one (Settings, Info, Reports), the module state, tabs, minimap button and
  Addon Compartment, commands and Settings cards. New [ui-style.md](docs/specs/ui-style.md): the differences from
  Accord, the compact combat density, the threat bar and state badge, the **Warden** theme drawn from the logo and the
  four state tokens SAFE / WARNING / DANGER / UNKNOWN, identical in every theme, with icon and word and their contrast
  ratios. New [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) on the Azeroth Unspoken model. ADR 0005 and ADR 0009
  updated: the language is chosen by the addon's own tables (AceLocale's choice is global), and only AceAddon,
  AceEvent, AceConsole, LibDataBroker and LibDBIcon are embedded.

### Added

- M0.2: probe skeleton (development only, never distributed). `tools/probe/AzTw_Probe/` (`## Interface: 16001`,
  `AzTw_ProbeDB`) with `/atwp list|run <id>|export|note <id> <text>|reset|help`, the check registry (P1–P12 answer
  "not implemented yet, step M0.x"), results `{id, verdict, details, build, context, time}`, the context stamp of
  SPEC-08, secret-safe calls, name scrubbing (`<player n>`, `<mob n>`, `<guild>`, `<realm>`) and an export frame with
  the text already selected. `tools/install_probe.py` copies it into the AddOns folder named in `tools/local.ini`.
  `tools/check_probe.py` checks its Lua 5.1 syntax, its TOC and that `.pkgmeta` leaves `tools/` out; it runs from
  `check_docs.py` and in CI.

- M0.3: probe checks P1–P4 (`tools/probe/AzTw_Probe/Checks_ThreatAPI.lua`, development only). P1 logs the six values
  of `GetBuildInfo`, `WOW_PROJECT_ID`, the locale, `C_Secrets.HasSecretRestrictions`,
  `C_CombatLog.IsCombatLogRestricted` and a census of the 49 APIs P2–P12 call. P2 recognises the case of the target
  (none, friendly, hostile not engaged, in combat, dead) and records count, kind and readable value of every return
  of the four threat functions, with the mob's token and with its GUID, reading by itself every 0.5 s in combat once
  run. P3 reads the player, the group and `targettarget` on the same mob with the `C_Secrets` predictions,
  `issecretvalue` and `canaccessvalue`, counts secret values and state per context, and tests once per context
  whether a secret value can be shown without being read (P3b). P4 is the guided tank and DPS trial: `/atwp note P4
  melee|ranged` arms it, it samples at 10 Hz and logs the 3 s before and 1 s after the aggro changes. Each check
  proposes a verdict from SPEC-08 §1. New commands `/atwp ctx <label>` and `/atwp watch on|off` (automatic readings in
  combat, also for later checks); `/atwp reset` also clears what P2–P4 counted. Nothing verified in game yet.

- M0.4: probe checks P5, P6 and P9 (`tools/probe/AzTw_Probe/Checks_Units.lua`, development only), all reading
  through `/atwp watch`. P5 reads, every second in combat (every third in a raid), the threat of the player, the pet and
  every member on every hostile mob a token reaches (`target`, `focus`, `mouseover`, `targettarget`, `pettarget`,
  `boss1–5`, the members' targets, `nameplate1–40`), deduplicated by GUID in memory, and counts each mob token kind ×
  unit kind as number / state / secret / nil / error; it tracks per fight the mobs nobody targets and those seen only on
  a nameplate, asks `UnitTokenFromGUID` for mobs no token reaches any more and `C_Secrets.CanCompareUnitTokens` for the
  target against the other tokens, and counts nameplate events. P6 counts `UNIT_THREAT_LIST_UPDATE` and
  `UNIT_THREAT_SITUATION_UPDATE` per payload kind and context (average and peak per second) and, with a 10 Hz sampling
  of the threat on the target, the delay from a change to the next event, changes without an event within 1 s and
  events without a change. P9 reads `UnitGUID` and `C_Secrets.ShouldUnitIdentityBeSecret` on every unit (GUID types and
  creature ids, never a player GUID), the `UnitTokenFromGUID` round trip, `UnitGroupRolesAssigned`,
  `C_Secrets.ShouldUnitComparisonBeSecret` with `UnitIsUnit`, and checks that a token keeps the same mob GUID until the
  token changes. Each proposes its verdict from SPEC-08 §1. P1's census now has 53 APIs. Nothing verified in game yet.

- M0.5: probe checks P7 and P8 (`tools/probe/AzTw_Probe/Checks_Events.lua`, development only). P7: at login the probe
  tries to register `COMBAT_LOG_EVENT_UNFILTERED`, `COMBAT_LOG_EVENT` and `COMBAT_LOG_EVENT_INTERNAL_UNFILTERED` on a
  frame of its own (inside `pcall`), records whether the client accepted them and any `ADDON_ACTION_BLOCKED` or
  `ADDON_ACTION_FORBIDDEN` (function and whether the probe was blamed), counts every delivery with the number and kind
  of its arguments, never their content, and calls the readers it finds at run time (`CombatLogGetCurrentEventInfo`,
  `C_CombatLogInternal.GetCurrentEventInfo`, `C_CombatLogSecure.GetCurrentEventInfo`) only on the first deliveries and
  once per fight, recording the kinds of what came back; it reads `C_CombatLog.IsCombatLogRestricted()`. With
  `/atwp watch on` it counts `PLAYER_REGEN_*` against `UnitAffectingCombat` (with the delay), `UNIT_TARGET` per payload
  kind and what the mob targets, `PLAYER_TARGET_CHANGED`, encounters (id, difficulty, size, result; never the name),
  deaths of members and mobs with the source that saw them (`UNIT_HEALTH`, `UNIT_FLAGS`, `UNIT_DIED`, `PARTY_KILL`,
  `PLAYER_DEAD`, a poll every second; `UnitIsDead`, `UnitIsDeadOrGhost`, health 0) and the kinds of `UnitHealth` and
  `UnitHealthMax`, and the spells cast by the group (`UNIT_SPELLCAST_SUCCEEDED`, spell id or `secret`) with whether the
  mob the caster targets turned to the caster within 0.5 s; `/atwp note P7 taunt` logs the group's casts of the last
  10 s. P8: after every fight (2 s after its end) and at `/atwp run P8`, `C_DamageMeter.IsDamageMeterAvailable`, the
  values of `Enum.DamageMeterSessionType` and `Enum.DamageMeterType` found at run time (a threat type would be flagged),
  `GetAvailableCombatSessions` and `GetSessionDurationSeconds` against the measured length of the fight,
  `GetCombatSessionFromType` for every pair of values with, of each source, only the kind of every field, the deaths
  and the local player flag (never `name` or `sourceGUID`), and the three damage meter events with their delay after
  `PLAYER_REGEN_*`. Each proposes its verdict from SPEC-08 §1. Nothing verified in game yet.

- M0.6: probe checks P10–P12 (`tools/probe/AzTw_Probe/Checks_Cost.lua`, development only). P10: `/atwp perf [hz]
  [units] [mobs]` times, with `debugprofilestop` and a `C_Timer` ticker, a tick that reads the threat, the state and
  the secrecy predictions of N units on M mobs, at 2, 5 and 10 Hz with 5, 10 and 40 units, 30 s each; it records
  median, 95th percentile and maximum per tick, milliseconds per second, kilobytes of compact samples per minute
  (retained and gross, `GetAddOnMemoryUsage` and `collectgarbage`), FPS before and during, and whether the units were
  real (a raid fight) or simulated; it runs only when asked, stops by itself (or with `/atwp perf stop`) and proposes
  the default sampling rate of Q14. P11: always on, per context, `ADDON_ACTION_BLOCKED` and `ADDON_ACTION_FORBIDDEN`,
  restriction states, the combat lockdown and the probe's failed calls; `/atwp run P11` adds a burst of 1000 threat
  readings in one frame (not during an encounter), a register and unregister round of the threat events and a 10-tick
  ticker. P12: `/atwp run P12` arms a buffer of one compact sample a second in combat in the saved variables, with a
  final stamp at `PLAYER_LOGOUT`; the next load compares it and reads the combat state and the threat again
  (`/atwp note P12 lost` records a reload that saved nothing). Each proposes its verdict from SPEC-08 §1. P1's census
  now has 57 APIs. Nothing verified in game yet.

- The owner's logo (`assets/logo-source.webp`) and the NEBULA logos for the credits (`assets/`).
- Repository tooling adapted from Azeroth Accord: `tools/check_docs.py` (links, wiki twins, ADR index, privacy scan, LF
  endings), `tools/check_pr_docs.py`, `tools/ship_step.py`, `tools/release_notes.py`, `tools/sync_wiki.py`; the
  workflows CI, Docs rule, Long tests, DCO, Release and Wiki sync; issue and pull request templates; `.pkgmeta`,
  `.luarc.json`, `.gitattributes`, `.gitignore`.
