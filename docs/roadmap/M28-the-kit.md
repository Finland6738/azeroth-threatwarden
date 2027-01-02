# M28 — The kit

**Goal:** the addon takes its tools, look and widgets from `azeroth-kit`, the common base of the owner's addons
([ADR 0038](../adr/0038-shared-code-comes-from-azeroth-lib-and-the-kit.md)), in two rounds
([ADR 0044](../adr/0044-the-kit-enters-fetched-not-loaded-and-not-shipped.md)).

**Exit criterion:** round 1: the kit is in the repository at its tag, and the player and the game notice nothing. Round 2: no copy of what the kit has is left
here, the player keeps the settings as written below, and the memory after loading is under 5 400 KB.

| Step | What it does | Memory after loading |
|---|---|---|
| M28.1 The kit enters | the kit at `v1.0.0`, fetched and checked; not loaded, not in the package | as before, 4 230 KB |
| M28.2 – M28.10 | round 2, [below](#round-2): **opened by the owner on 2027-01-02**, one step at a time; M28.2 and M28.3 done | at most 5 400 KB, estimated 5 330 |

### M28.1 — The kit enters
- Branch: `step/m28-1-kit-enters`
- Spec: ADR 0044
- Scope: the external in `.pkgmeta`, `tools/kit.py`, `kit.toml`; one fetcher; `kit.py check` among the local checks; the kit kept out of the package and of a local install.
- Done when:
  - [x] An empty copy of the repository fetches everything with `tools/kit.py fetch`, and `tools/kit.py check` passes.
  - [x] The package made by the packager has the same files as before, and `tools/check_package.py` fails if the kit would ship or be loaded.
  - [x] The memory after loading has not moved, and no file of the addon changed.
- Real client: nothing new.
- *Done (2027-01-01)*: as above. No theme, widget, mock client or tool of this repository was replaced, but the download of `tools/fetch_libs.py`.
- The tag is `v1.1.0` since 2027-01-02, with what round 2 asked of the kit ([below](#what-the-kit-has-since-v110)).
- The tag is `v1.2.0` since 2027-01-02, with the new colours of a level ([below](#the-colours-of-a-level-m284)).

## Round 2

**Opened by the owner on 2027-01-02** («Sì, aprili»), together with group 2 of [M29](M29-refactor.md): the steps run one at a time, each in a
session of its own. The plan was written before, on the owner's word to plan and not to do the work. Every number below marked *measured* was
measured on 2027-01-01 with the kit at `v1.0.0`; the others are estimates.

### What each part becomes

| Ours | From the kit | Stays ours, and why |
|---|---|---|
| `UI/Theme.lua`, `Motion.lua`, `Assets.lua` | the theme, the motion and the media of its core | the colours of our own signs, if the kit has no token for them |
| `Widgets/Core.lua`, `Controls.lua` | Button, Card, Badge, Tabs, ButtonGroup (our Segmented), TitleBar, Dialog, TextBox, CopyBox, RadioGroup and List (our ChoiceList), Switch, Range (our slider), Select, Menu, ScrollArea | nothing |
| `Widgets/ThinBar.lua`, `Tooltip.lua`, `Escape.lua` | Progress, Tooltip, its keys | nothing |
| `Widgets/Threat.lua`, `FocusList`, `ThreatList`, `CoachStrip`, `PreAggroLine`, `RaidOverlay` | the theme only | the threat bar, the marks of a state, the calls, the Coach: only this addon has them |
| `Window`, `MobWindow`, `SettingsWindow`, `ReportsWindow`, the windows of the other folders | Window, in its compact style for the monitor and the mob window | what is in them, and when they show |
| `ReportsTable`, the charts of `Analytics` | Table, LineChart, BarChart, Heatmap | the words and the numbers |
| `Timeline`, `ReplayWindow` | the theme and the controls | the chart: the kit has no timeline to drag, zoom and play |
| Plateswarden, Vigilwarden | the theme only | their frames and signs. The family *Game* of the kit (289 KB) is not taken |
| `Media/`: shapes, glows, text fonts, common icons | its `Media/`, and its `Media/Alphabets` as one more external | the logos, `direction.tga`, `dash.tga`, `blob_radial.tga`, the icons the kit does not have |
| `Tests/mock`: core, secrets, clock, frames, font metrics, timers, client | its mock client | threat, units, nameplates, ranges, spells, tactics, raid frames, pets, combat; taint and secure frames until compared |
| `tools/`: `check_addon`, `check_docs`, `check_package`, `check_pr_docs`, `install_addon`, `release_notes`, `ship_step`, `sync_wiki`, the test runner, the workflows | the tools of the same name | `check_colour_vision`, `check_fonts`, `check_news`, the probe, `make_curseforge`, `make_fixtures`, `make_animation`, the mockups; `make_fonts` and `make_media` for what stays in `Media/` |

### The steps

One thing in each pull request. A step deletes our copy in the same pull request that takes the kit's: the two are
never both on `main`. Each one lowers or raises the limit of `Tests/long/test_memory.lua` to what it measures, never over 5 400 KB.

| Step | What it does | What it deletes | After loading (estimate) | Model, effort |
|---|---|---|---|---|
| [x] M28.2 The tools | our checks, installer and shipping script become the kit's, with our own rules kept as settings of them ([done](#m282--the-tools)) | our copies of those tools | 4 232 (measured) | Sonnet, high |
| [x] M28.3 The mock client | the tests run on the kit's, with our domains added; the test runner with it | the common files of `Tests/mock`, our runner | 4 213 (measured), limit 4 216: no file of the addon changed, the mock client did | Sonnet, high |
| [ ] M28.4 The look | **the game loads the core of the kit**: theme, fonts, motion, media; the settings of the player are converted; [the colours of a level](#the-colours-of-a-level-m284) | `Theme`, `Motion`, `Assets`, the media the kit has; the entry of the kit in `ignore:` of `.pkgmeta`; `KIT_HELD` in `tools/check_package.py` | 4 704 | Opus, high |
| [ ] M28.5 Buttons, badges, bars, tooltips | the families Base, Actions, Feedback | ours of the same kind | 4 933 | Sonnet, medium |
| [ ] M28.6 Choices and fields | Choices, Inputs | switches, sliders, selects, text boxes | 5 137 | Sonnet, medium |
| [ ] M28.7 Windows | Windows, Navigation, the Escape key | title bar, tabs, dialogs, menu, `Escape` | 5 256 | Opus, high |
| [ ] M28.8 Cards and lists | Content | cards, choice lists | 5 345 | Sonnet, medium |
| [ ] M28.9 The reports | Data and Charts, **in `AzerothThreatwarden_Reports`** | `ReportsTable`, the charts of `Analytics` | the same: loaded with the reports | Sonnet, high |
| [ ] M28.10 No copy left | what is still ours twice, the licences, the manual, a checklist for the game | the last copies, `Widgets/Core.lua`, `Controls.lua` | 5 330 | Sonnet, medium |

### M28.2 — The tools
- Branch: `step/m28-2-tools`
- Spec: ADR 0044
- Done when:
  - [x] The checks, the installer, the release notes, the shipping script and the wiki workflow are the kit's; our rules are added, none is lost.
  - [x] No file of the addon's folders changed, and the memory after loading has not moved.
- Real client: nothing new.
- *Done (2027-01-02)*: `tools/check_pr_docs.py` and `tools/sync_wiki.py` are deleted (`tools/kit.py check-pr-docs`, and the kit's wiki workflow).
  Where this addon has a rule the kit does not, a file of `tools/` with the same name and command loads the kit's tool and adds it
  (`tools/kit_bridge.py`); the exceptions are in `[skip]` and `[allow]` of `kit.toml`, each with its reason. The kit's check of the documents
  found 9 links to headings that were not there, now fixed. Each rule was tried with a fault put in on purpose, old tools against new.
  **Still ours:** the test runner (the kit's cannot run our harness and mock client; still so after M28.3, below) and the release workflow (the
  kit's has no place for our rules of the package). The release workflow now fetches the kit in a copy of the checkout. Neither workflow
  has run on GitHub since the change.

### M28.3 — The mock client
- Branch: `step/m28-3-mock-client`
- Spec: ADR 0010, ADR 0044
- Done when:
  - [x] The tests run on the kit's mock client with our domains on top, and our copies of the common files of `Tests/mock` are deleted.
  - [x] No file of the addon's folders changed, and the fetched copy of the kit is not edited.
  - [x] The same list of cases as on `main`.
  - [ ] Each one that passed still passes: checked on the files [named below](#what-was-run), not on all the normal ones.
- Real client: nothing new.
- *Done (2027-01-02)*: as below. The runner stays ours. Memory after loading 4 213 KB, limit 4 216.

**What stays in `Tests/mock`.** The domains only this addon has, and four files on the kit: `00_kit.lua` (the host, the globals, the clock,
the events of the dump), `05_threat_secrets.lua` (secrets that raise on every use, and `C_Secrets`), `20_widgets.lua` (the screen, cursor and
keys, getters and helpers of our tests, the measure of a text, the setters that make no table during a measure) and `40_player.lua`.
`21_font_metrics.lua` stays as it was: the kit has no widths of our fonts. Deleted: `00_core`, `05_secrets`, `10_clock`, `20_frames`,
`25_ui`, `30_timers`, `40_client`.

**The test runner stays ours.** The kit's runs only `Tests/test_*.lua` and `.py` on its own client in a strict environment: it does not load
an addon by its TOC, and has no `Tests/long/`, `--long` or `--real-widths`.

**The instructions of the mock are not counted** (`Tests/lib/harness.lua`). The kit's widgets cost far more Lua than ours did, and in the
game a widget method runs no Lua instruction at all. A budget now counts the addon and its libraries only, so **every instruction limit
was lowered** to keep the room above the measured value that it had on `main`, where the mock was counted. Each one has its numbers in a
comment beside it. The bytes of the mock are kept out of the measures as before, by writing into place in the measured part
(`Mock.QuietWidgets`, the sizes asked once and `SetShown` in `long/test_monitor_budget.lua`, the kit's `string.format` taken without its
table); the hooks' own garbage is not counted either. Limits of bytes, of KB and of reads did not move.

| Budget | `main`, mock counted | now, the addon only | limit was | limit is |
|---|---|---|---|---|
| Settings, first opening, one frame | 833 000 | 324 000 | 1 000 000 | 491 000 |
| Settings, every switch on, one frame | 986 000 | 408 000 | 1 000 000 | 422 000 |
| A change of profile, one frame | 953 000 | 485 000 | 1 000 000 | 532 000 |
| *Reset settings*, the click's frame | 753 000 | 573 000 | 880 000 | 700 000 |
| Monitor, worst tick (2 Hz, new targets) | 210 718 | 146 229 | 220 000 | 155 500 |
| One recording tick, on average | 26 852 | 21 922 | 36 000 | 31 000 |
| Export, largest piece | 92 700 | 70 900 | 150 000 | 128 200 |
| Report, largest piece | 59 000 | 38 200 | 150 000 | 129 200 |
| Proximity, a step | 88 170 | 52 838 | 110 000 | 74 600 |
| 40 plates, one second | 179 700 | 121 740 | 220 000 | 162 000 |
| A step of the direction | 4 800 | 2 700 | 10 000 | 7 900 |

`long/test_frame_budget.lua` has one limit for each action, 1 000 000 less what the old mock counted in it (from nothing to 578 000), in a
table of the file. Planted in a throwaway copy, the slowdowns that `main` caught turn their cases red again: 10 000 instructions at each
scan of the monitor, 175 000 at the opening of the Settings, 6 200 in a tick of the mobs, 22 000 in a step of Proximity, 5 300 in a step
of the direction, a loop in each row of *Pull in*, one table at each scan, and 130 000 in one piece of a report.

**A count one instruction at a time could not fail.** `T.instructions(fn, 1)` to `(fn, 3)` read 1 on the first version of this step: the
count is set again after each block of the mock, less the 3 instructions the hook counts itself, and a count under 1 takes the hook away.
Repaired, with a case in `test_mock_game.lua` that is new: the list of cases is that of `main` and this one.

**The shares of the multi-mob tick.** *Pull in* may add 8.5 % to a tick of the mobs (`long/test_multi_mob_long.lua`, the owner's number).
Without the mock the tick is smaller, and `main` itself read +9.2 % with 12 mobs: the 8.5 % stays, over the addon's tick plus a constant
for what the old mock weighed, 12 249 instructions, so that the tightest case keeps the same 508 instructions of room. The mean tick of the
mobs under the monitor's was 5 % at least (SPEC-08 §8): the test now asks 8.32 %, which keeps the same 6 047 instructions of room.

<a id="what-the-stricter-mock-found"></a>
#### What the stricter mock found

Two defects of the addon, repaired in a change of its own before this step (pull request 347): no file of the addon changes here.

1. `UI/FocusList.lua`: a row that had the cells of *Pull in* handed `SetPoint` a `nil` offset when the column went away (the list of the
   last fight, or the option off and the window resized). The API dump gives the offsets as not nilable; the old mock took them.
2. `UI/Theme.lua`: `/atw debug` counted the textures the client refused, and the client refuses none: it answers `true` also for a file it
   does not have (the kit's fact G11, seen in the game).

<a id="what-was-run"></a>
#### What was run

On the mock of the kit, on the final code: every file this step changes, long and normal, `long/test_memory.lua` and
`long/test_news_memory.lua`. The other long files ran before the last changes of the mock and of the harness.

**Of the 126 normal files, 75 did not run on the final code**, by the owner's choice; they run with the full suite before the next
release. 70 of them passed on an earlier state of the branch; `test_timeline.lua`, `test_ui_texts.lua`, `test_vigil_module.lua`,
`test_vigil_panel.lua` and `test_work.lua` did not run at all. The same pass found 8 red files, repaired here: four lacked a method of
ours (`RegisterAllEvents` heard nothing, `IsObjectType`, the button highlight, `SetVertTile`), four looked in a way the kit's client does
not allow (a text with no font, a client with no reload function, the parts of a text, the place of the cursor).

#### Where the two clients differ

Each is the client's behaviour as the kit has it, unless said. The tests look in another way, and ask for the same.

| | Ours | The kit's | What was done |
|---|---|---|---|
| `SetTexture` of a missing file | `false` | `true`, and no texture (seen in the game) | defect 2 |
| `SetPoint` with a `nil` offset | taken as 0 | raises (the dump: not nilable; not measured) | defect 1 |
| A scroll frame with two anchors | `SetHeight` changed it | its height comes from the anchors | two cases hold it by one anchor |
| A frame with no anchor | had a size and a place | has no rectangle | the timeline cases anchor it |
| `UIParent` | 1920 by 1080 | 768 units high, `SetSize` does nothing | our layer anchors it to a screen of ours |
| A `FontString` with no font | took a text | `SetText` raises | the case gives it one |
| Width of a `FontString` not set, measure of a text | 0; 6 points for a character | the text's; half the height of the font | ours kept for our tests |
| `OnSizeChanged` | while the size is read | on the next frame | ours kept; in one case a new height of the window now lays the view out at the window's width, as the game does: the case widens the window |
| A secret value | raises on any use | can be joined and formatted, `rawequal` raises | ours kept, and `Mock.Same` |
| An animation | ended by the test | advances with the time | `Mock.holdAnimations` |
| `SetTimerDuration` with a secret duration | taken | refused (not measured: check in the game) | ours kept for the plates |
| `GetBuildInfo` | 6 values | 4 | ours kept |
| `debug`, `math.randomseed` | there | not in the client | `Mock.debug`, `Mock.Seed` |
| The short Lua names (`sort`, `mod`, `sqrt`…) | not globals | globals, as in the client | `test_api_boundary.lua` counts them as Lua |
| `GetTexture` after `SetColorTexture` | the last file | `nil` | the cases read the look |
| A method nobody added | taken | raises, naming it | added in our files |
| `RegisterAllEvents` | heard every event | not there | ours, over `Mock.Fire` |
| A timer that is over | let its callback go | kept with all it captured: about 1 MB more over 150 fights (a fault of the mock) | ours lets it go (`00_kit.lua`) |

**To ask of the kit** for the mock client: secrets that raise on every use, as a switch; widths of an addon's fonts; the getters
`GetTexCoord`, `IsSnappingToPixelGrid`, `GetDrawLayer`, `GetHitRectInsets`, `IsMouseWheelEnabled`, those of a `Line`, the template of a frame
and the clicks registered; `RegisterAllEvents`, `IsObjectType`, the highlight of a button, `SetVertTile`; `GetBuildInfo` with 6 values; sizes given as a text; `OnSizeChanged` while a size is read, as a switch; its own
reference to `issecretvalue` and the like, so that a test can take the global away; a screen whose size can be set; animations held; `Show`,
`Hide`, the setters, the sizes and `string.format` and `strjoin` with no table made; a finished timer that keeps nothing; a runner that
takes an addon's harness.

**To ask of the kit** (each would let a file of ours go):

| Tool | What is missing |
|---|---|
| `check-docs` | `[allow]`: an old commit made on GitHub's site, a licence file with its author's address, our rules of the wiki pages |
| `check-addon` | an exemption for one line of colour, not a whole file; languages that may be partial by their review mark; exceptions for the texts that are diagnostics |
| `check-package` | a way to add an addon's own rules; a setting for «fetched and held back» |
| `install-addon` | a setting to leave an external out |
| `ship-step` | «no checks on GitHub» and the command it prints, as settings; a place for local checks of the addon; the title on a step of one commit; moving `main` in the same call |
| `release-notes` | a check of the addon before `--promote` |
| `release.yml` | a place for the checks of the addon |
| test runner | an addon's own harness and mock client |

M28.4 also adds the media of the kit to the licences and to [third-party](../third-party.md). The whole suite does not run in a step: it runs once, with the
code finished, before the next release.

### The memory

Measured with `Tests/long/test_memory.lua`, the kit loaded in a throwaway copy and nothing drawn with it:

| | KB |
|---|---|
| The addon today | 4 232, measured |
| The core of the kit | 632 more, measured (the 1 200 of [M27](M27-reports-on-demand.md#what-is-left-before-the-kit) was too much) |
| Its families, without Charts and Game | 957 more, measured |
| Everything of ours that goes | at most 425 less, from the weight of each file |
| **At the login, with the table of the kit (72) in the folder of the reports** | **about 5 330: 70 under the ceiling** |
| The charts of the kit (531) and its table | only when the reports are opened |

- 70 KB is little: frames drawn at the login are not in the numbers. A step that would pass 5 400 stops and asks.
- The Settings in a folder of their own would give about 300 KB back. It is still open, as it was ([SPEC-09 Q169](../specs/SPEC-09-risks-open-questions.md)).
- The folder of the reports is an addon of its own: it takes `UI/Charts` and `UI/Data` with one external each (`path:`), and its `Module.lua` has to
  hand them the kit of the core before they load. Written in the kit's documents since `v1.1.0`, **not tried**.

### What the player keeps

The saved settings are converted once, in M28.4, to the nearest of the kit.

| Setting | Becomes |
|---|---|
| Theme Nebula, Aurora | the same |
| Theme Warden | Comet, which the kit made from it |
| Colours for colour blindness | the same two |
| Font of the addon or of the game; effects; animations | the same |
| Marks: icon and word, one of them | the same: they are on our own signs |
| Size of the windows, 50 – 200 % by 5 | the same: our limits are asked of the kit (Q171); the saved value is converted |
| Colour of what is on: theme or teal | the same: the kit has both (Q172) |
| Places and sizes of the windows, Plateswarden and its size | the same |

New for the player: high contrast, the size of the text, a more readable font. Text boxes and menus become square. The colours of the threat, the calls
and the casts are identical in the kit; those of hostile and neutral nameplates and of the levels are not (Q173).

### The colours of a level (M28.4)

The owner's rule of 2027-01-02, the same in every addon, and the kit's since `v1.2.0`: Threatwarden takes it with M28.4 and keeps no limits of its own.
The difference is the unit's level less the player's.

| Difference | Colour |
|---|---|
| -7 and less | grey |
| -6 to -3 | green |
| -2 to +2 | yellow |
| +3 and +4 | orange |
| +5 and +6 | red |
| +7 and more, or `??` | violet |

A boss is **always violet**, whatever its level, also in a dungeon and when a level cannot be read. The player's own number is always yellow.

Two things differ from `Data/LevelColour.lua` of today: the grey is fixed (nothing is asked of the game about who gives nothing), and a boss is always
violet. What M28.4 does:

- Whoever draws a level by itself passes the boss: `ns.Kit.LevelScale.Tokens(difference, isPlayer, ns.Kit.Units.IsBoss(unit))`. A `UnitFrame` followed by
  `Units` does it alone; one given its values by the addon is given `who = "boss"`.
- The plates and the Vigilwarden panel lose our limits (`Proximity.Difficulty`, used by `Data/LevelColour.lua`). The steps of the estimated reach read the
  same names of difficulty, so they are checked too.
- `LevelScale.lua` and `Units.lua` are in the family *Game*, which is not taken whole: whether they can be named alone, and what they weigh, is checked
  there. `Units` asks the game itself, outside Compat ([ADR 0045](../adr/0045-compat-is-a-folder-of-files-and-stays-the-only-door.md)): also to be
  settled there. **Not tried.**

### What the kit has since `v1.1.0`

What this plan found missing in `v1.0.0`. None of it was tried in the game.

1. Mock client, for M28.3: `Mock.StepClock`, `Mock.Listeners`, `Mock.FinishAnimations`, the getters `IsClampedToScreen`, `NumLines`, `IsMouseEnabled`,
   `GetMinMaxValues`, `GetTextureSliceMargins` (they refuse where nobody knows what the client answers) and `Mock.AddMethod`. In the kit's own trial with `v1.0.0`,
   1 180 of 1 317 of our tests passed on it; 33 of the others read inside our mock widgets and are rewritten here.
2. Names in other alphabets, for M28.4: the font follows the letters of a text written with `Theme.SetText`, after `Theme.Font`, as our `Theme.SetNameText` does
   ([ADR 0035](../adr/0035-the-font-of-a-name-follows-the-text-and-korean-and-chinese-are-bundled.md)). The alphabets are one more external, named in `alphabets`.
3. For M28.9: a family may be in a folder loaded on demand (one `path:` external for each family at the tag of the core, a `move-folders` line for each,
   `## Dependencies` and `## LoadOnDemand`, one line that sets `ns.Kit`). `LineChart.xml` can be taken alone (with `Base.xml` and `Progress.xml`);
   `Charts.xml` wants it on a line before.
4. For M28.4, windows: limits from 50 to 200 % by 5 are asked with `scale = { least, most, step }` (Q171). Our saved size is converted to a whole percent
   (1.25 is 125), on a step and inside the limits, or it counts as 100 %.
5. For M28.4, the colour of what is on (Q172): `activeColour`, `theme` or `teal`. Our `get` answers `theme` while nothing is saved, as ours was the first value,
   and our `set` keeps it; four new texts, `KIT_ACTIVE_COLOUR…`, in our languages.

Still not in the kit: a timeline. It is not asked, ours stays.

### What the owner decided

On 2027-01-01, in [SPEC-09](../specs/SPEC-09-risks-open-questions.md): the memory goes up one step at a time, never over 5 400 KB (Q170), and the Settings stay in the
addon (Q169); the windows keep their sizes, 50 to 200 % (Q171); the player keeps the choice of the colour of what is on (Q172); the nameplates and the levels take the
colours of the kit, orange for a neutral enemy and violet for a boss, after the owner has seen them on a picture (Q173). The owner decided the limits of the levels
on 2027-01-02 ([above](#the-colours-of-a-level-m284)), and still sees a picture in M28.4 before the plates and the levels change colour. When round 2 opens is still the owner's word.
