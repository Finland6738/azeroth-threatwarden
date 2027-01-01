# Full release check before `v1.0.0`

The last check before `v1.0.0` ([ADR 0014](../adr/0014-one-version-per-milestone-and-feature-switches.md) point 3,
[SPEC-08 §10](../specs/SPEC-08-quality-probe-release.md#10-checklist-m8-e-checklist-di-rilascio-completa-m88),
Italian). The owner runs it in WoW Forever **on the latest published version**, now `v1.3.0` (`v1.0.0` was released before this check, by the owner's decision of 2026-12-22, [SPEC-09 Q31](../specs/SPEC-09-risks-open-questions.md)). It gathers everything: the package, the
saved data, the [probe](../spike/README.md), every checklist ([M1](M1.md) to [M25](M25.md) and the
[ability table](abilities.md)), the twelve items of the Definition of Done, and it ends with the
[go / no-go](#11-go--no-go-for-v100) of `v1.0.0`, which you plan after these tests
([SPEC-09 Q126](../specs/SPEC-09-risks-open-questions.md)). The pre-release
[`v1.0.0-rc.1`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v1.0.0-rc.1) is out (your answer to
[Q31](../specs/SPEC-09-risks-open-questions.md) on 2026-11-29); it is older than what you test here.

> **State: not run.** Nobody has run the addon, the probe or any checklist on WoW Forever. **Nothing is verified in the
> game**: no item of section 5 that needs the client, none of the probe questions P1–P20, not the default thresholds
> (P4), not the cost (P10), not what the simulated client assumes (threat computation, secret values, raid frames,
> nameplates), not the taint. `v1.0.0` came out **before** this check: what it finds goes into `v1.3.x` fixes.

It takes several sessions: [plan them](#plan-the-sessions). Report problems with the
[*In-game test report* form](https://github.com/Finland6738/azeroth-threatwarden/issues/new?template=ingame_test.yml)
(*Check*: for example `release step 1.3`). Write *pass*, *fail* or *skipped* in every *Result* cell; an empty cell
means not run.

## Plan the sessions

A proposed order, so that the checklists and the probe fit in few sessions. Within a checklist, leave the steps that need
more people or an instance for their session.

| Session | With | Release check | Checklists (the steps that fit) | Probe |
|---|---|---|---|---|
| **A. Alone, open world** | one character, then others of other classes (a pet class) | 1, 2, 9 | [M23](M23.md) (first its section 1), M1, M4, M5, M6, M8 window and profiles, M9, M11, M14, M19, M20, M21, M22 themes and behind the camera, M24 sections 2, 3 and 6, M25 (all but the steps that need a fight), [abilities](abilities.md) | P1, P2, P11–P15, P18, P19 open world, P20 behind |
| **B. A second player, open world** | a tank or a damage dealer; a duel for crowd controls | 5 (notes) | M2, M3, M10, M12, M13, M15, M16, M17, M18 first tries, M20, M22 group, M23 steps marked **G**, M24 sections 1 and 4 | P4, P6, P9, P20 group |
| **C. A dungeon** | a party with a tank and a healer, a boss | 6 (dungeon), 8 | M2, M4, M5, M7, M10, M12, M13, M15, M16, M17, M18, M21, M22, M23 steps marked **D**, M24 1.2, 1.3, 4.6–4.8 and 5.2, M25 section 3 (the reasons to wait) | P3, P5, P7, P8, P10, P16, P17, P19 and P20 combat trials |
| **D. A raid** | ideally 40 players | 6 (raid), 7, 8 | the raid steps of M2, M4–M9, M11, M15, M22 | P10 |

End with sections 5, 10 and 11. A group from the finder (M8) can be met in C.

## What you need

- WoW Forever on **Windows** with at least two characters, one of them a class with a pet; a second player with the same
  version; a party with a tank and a healer or damage dealer, a group from the finder, a dungeon with a boss, and a raid
  (ideally 40 players).
- The **version under test**: the zip of the
  [`v1.3.0` release](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v1.3.0), or of the latest one
  after it. It holds five folders: the addon and its four modules, *Plateswarden*, *Vigilwarden*, *News* and *Legend*. Every switch is on in it,
  `coachflee`, `timetopull` and `preaggro` too: do **not** edit `Features.lua`, and skip the steps of the older checklists
  that turn one of those three on in the installed copy.
- A **backup** of your saved data, with the game closed, as in the
  [M8 checklist](M8.md#back-up-your-saved-data-first), and a copy made by an **older version** (for section 2).
- Lua errors visible: `/console scriptErrors 1`, or BugSack. For section 8, the game's taint log.
- Never attach the saved data files to an issue: they hold the names of your companions.

| | |
|---|---|
| Version tested (`/atw debug`, first lines) | |
| Client version and build | |
| Dates | |

## 1. The package, in a clean folder

With the game closed, delete from `<WoW folder>/_forever_/Interface/AddOns/` the folders `AzerothThreatwarden`,
`AzerothThreatwarden_Plateswarden`, `AzerothThreatwarden_Vigilwarden`, `AzerothThreatwarden_News` and `AzerothThreatwarden_Legend` (your saved data stays in `WTF`).

| # | Check | Result |
|---|---|---|
| 1.1 | Download the zip. It holds **five** folders, `AzerothThreatwarden/`, `AzerothThreatwarden_Plateswarden/`, `AzerothThreatwarden_Vigilwarden/`, `AzerothThreatwarden_Legend/` and `AzerothThreatwarden_News/` (with `Media/logo_news_256.tga`), each with its TOC inside | |
| 1.2 | No development material: no `Tests`, `docs`, `tools`, `assets`, probe or Markdown files; `LICENSE` and the libraries are in `AzerothThreatwarden/` | |
| 1.3 | In the five TOC files `## Version` is the version of the release, not `@project-version@`, and `## Interface: 16001` | |
| 1.4 | Extract them into `AddOns` and start the game: the AddOns list shows the five with name, logo and description (Italian in an Italian client), not *out of date* (if one is, write down the client's interface number) | |
| 1.5 | `/atw debug`: the version; in *Features*, `off: none` and every switch after `on:`; a section *Features (player)* | |

## 2. New data and old data

| # | Check | Result |
|---|---|---|
| 2.1 | **New installation** (both saved files set aside): no error, the window opens, the optional functions are off ([M23 step 2.3](M23.md#2-the-page)); `/atw debug` *Saved data*: `current 9` (account), `current 3` (character), `corrupt entries: 0` | |
| 2.2 | Change settings, record fights, `/reload`, log out and in: everything kept | |
| 2.3 | **Old data** (a copy written by `v0.22.0`, then one by `v0.8.0` or earlier, each put back with the game closed): it updates to 9 and 3, with settings and recordings kept; `corrupt entries: 0`; no error | |
| 2.4 | The same with the second character | |
| 2.5 | The oldest copy you have (`v0.1.0`–`v0.4.0`), if any: it updates too. Write down its version | |
| 2.6 | Restore your own files afterwards | |

## 3. The probe, P1 to P20

Follow [docs/spike/README.md](../spike/README.md), send back the `/atwp export` of each context, and delete the probe
when you are done. Then a development session does **M0.7**: it writes `docs/spike/M0-results.md`, the support matrix,
and changes the specifications and the code where the answers ask for it. If M0.7 changes the addon, release the change
(a fix of `v0.23.0`) and repeat the steps of this check that it touches.

| Check | Question | Run (yes / **not run**) | Verdict |
|---|---|---|---|
| P1 | Client and interface | | |
| P2 | Threat functions on the target | | |
| P3 | Secret values: where | | |
| P4 | The usual rules for taking aggro | | |
| P5 | Which units and mobs answer | | |
| P6 | Threat events | | |
| P7 | Combat events | | |
| P8 | The game's damage meter | | |
| P9 | Identities and group roles, and the shape of a character's name (`P9 name shape` lines, [Q111](../specs/SPEC-09-risks-open-questions.md): then check that `/atw debug` holds no name, surname or realm) | | |
| P10 | Cost of reading | | |
| P11 | Blocks and restrictions | | |
| P12 | `/reload` and logout in combat | | |
| P13 | Enemy nameplates out of combat (for the pre-aggro of [M13](../roadmap/M13-pre-aggro.md); `preaggro` is on from `v1.0.0`: its answer decides whether it stays on) | | |
| P14 | Enemy nameplates, their secrets and the game's plate frames, with the alpha trial and the taint log on (for *Plateswarden* of [M14](../roadmap/M14-nameplates.md); its answer decides whether `plates` stays on) | | |
| P15 | Known spells and cooldowns, with the swirl drawn on the probe's own icon (for the class-aware advice of [M16](../roadmap/M16-class-advice.md); its answer decides whether `classadvice` stays on) | | |
| P16 | Enemy casts and whether they can be interrupted, group ranges with the tank far, enemy auras, creature types (for the tactical advice of [M17](../roadmap/M17-tactical-advice.md); its answer decides whether `tactics` stays on and the four constants of SPEC-04 §10.9) | | |
| P17 | The mob's identity on the enemy nameplates in a fight, with a second player in the same dungeon pull and the pair notes (for the call icons of [M18](../roadmap/M18-call-icons.md); its answer decides whether `callicons` stays on) | | |
| P18 | The languages and fonts of the client, with Azeroth Threatwarden installed: the window of test texts and a note for each line, on your client and, if you can, on one in another language (for the translations of [M19](../roadmap/M19-translations.md); its answer decides which languages the *Language* card offers) | | |
| P19, open world and dungeon | Range answers on enemy nameplates, out of combat, alone in the open world and in a dungeon, with a character that has a harmful ranged spell (for the distance bands of [M21](../roadmap/M21-vigilwarden-proximity.md); its answer decides whether `rangebands` and `proximity` stay on, [Q151](../specs/SPEC-09-risks-open-questions.md)) | | |
| P19, combat trial | `/atwp run P19 combat` during a pull with a hostile and a neutral mob, and the note `popup seen` or `popup none` ([Q148](../specs/SPEC-09-risks-open-questions.md)) | | |
| P19, interactions and ghost | `/atwp run P19 interact` with the yards noted for indices 3 and 4 and your race; the readings as a ghost | | |
| P20, behind the camera | Enemy nameplates behind the camera, alone in the open world and in a dungeon, with the game's option for nameplates outside the screen on and off, and the note `behind ok` or `behind wrong` (for the hint of [M22](../roadmap/M22-vigilwarden-direction-and-group.md); its answer decides whether `direction` stays on, [Q149](../specs/SPEC-09-risks-open-questions.md), [Q151](../specs/SPEC-09-risks-open-questions.md)) | | |
| P20, group | Range answers about the group members, in and out of combat, in the open world and in a dungeon, with a character that has a helpful ranged spell; the note `group ok` or `group wrong`; `/atwp run P20 frames` with the normal and the raid-style party frames, and in a raid if you can (its answer decides whether `groupdistance` stays on, [Q150](../specs/SPEC-09-risks-open-questions.md)) | | |
| P20, positions | Whether the game says where the group members are: in the open world out of combat and in a fight, and in a dungeon (only whether it answers; [Q134](../specs/SPEC-09-risks-open-questions.md)) | | |
| P20, combat trial | `/atwp run P20 combat` during a fight in a dungeon, and the note `popup seen` or `popup none` ([Q148](../specs/SPEC-09-risks-open-questions.md)) | | |
| M0.7 | `docs/spike/M0-results.md` written, specifications and code updated | | |

## 4. The checklists

Run each one on the version under test and send its result table with the form. The older checklists describe their own
version; on this one:

- skip the *Install* and *switch* instructions: the release zip replaces them, and every switch is on in it (`coachflee`,
  `timetopull` and `preaggro` too, from `v1.0.0`);
- the saved data is schema 9 (account) and 3 (character), whatever number an older checklist gives;
- the addon is five folders, not one;
- every checklist: the Monitor window follows its rows (*Auto height*); resizing it by the corner turns that off. A
  right click on the minimap button opens the addon's menu. The *Notice after a fight* is on by default.

| Checklist | What it covers | Notes on this version | Run (yes / **not run**) | Fails still open (issues) |
|---|---|---|---|---|
| [M1](M1.md) | load, commands, window, settings, languages, `/atw debug` | the Monitor tab, the title bar, `/atw demo` and the Settings cards are those of later versions | | |
| [M2](M2.md) | threat monitor, states, performance | where it expects nothing to be read with the window closed, turn *Record fights* off | | |
| [M3](M3.md) | alerts and Coach | as M2; the only message in chat is the crowd control sentence, if you turned it on | | |
| [M4](M4.md) | recording, report, storage, MVP |  | | |
| [M5](M5.md) | timeline and replay |  | | |
| [M6](M6.md) | analytics and export |  | | |
| [M7](M7.md) | multi-target and Dungeon Focus |  | | |
| [M8](M8.md) | profiles, heatmap, accessibility, window, translations | step 1 (update from `v0.7.0`): the schemas are now 9 and 3 | | |
| [M9](M9.md) | zero-clutter | step 1 needs data of schema 8 (`v1.0.0-rc.1` or earlier) | | |
| [M10](M10.md) | "Why did we lose aggro?" |  | | |
| [M11](M11.md) | Time-to-Pull, mob window, Settings window | `timetopull` is on from `v1.0.0`: skip the steps that edit `Features.lua` | | |
| [M12](M12.md) | role signals | its tip *Another mob may change hands* needs `timetopull`, as M11 | | |
| [M13](M13.md) | pre-aggro | `preaggro` is on from `v1.0.0`: skip the steps that edit `Features.lua`; tick the option in the Dungeon Focus card | | |
| [M14](M14.md) | Plateswarden: own enemy nameplates | the `plates` switch is already on: skip the steps that turn it on; the four looks of the cast bar (step 5) are new in `v1.1.0`, a dungeon matters most | | |
| [M15](M15.md) | threat on the nameplates | the switches are already on | | |
| [M16](M16.md) | class-aware advice | the switch is already on | | |
| [M17](M17.md) | tactical advice | the switch is already on | | |
| [M18](M18.md) | call icons, tooltips in the colours of the theme, the Reports window, *Ward*, *Danger* and the legend | the switch is already on; needs a second player; the tooltips are new in `v1.1.0`, the Reports window (section 10) in `v1.2.0`, section 11 (run it first) in `v1.3.0` | | |
| [M19](M19.md) | interface translations |  | | |
| [M20](M20.md) | Coach signals and Vigilwarden | *may flee* (`coachflee`) is on from `v1.0.0` but silent until check P16 gives the number of a humanoid | | |
| [M21](M21.md) | distance bands and aggro proximity | the panel is off until you turn it on | | |
| [M22](M22.md) | behind the camera, group distance, themes and colour vision | both functions are off until you turn them on | | |
| [M23](M23.md) | the player's switches: the *Features* page |  | | |
| [M24](M24.md) | crowd control announcement and ground pool alert | both options are off until you turn them on; needs a second player | | |
| [M25](M25.md) | the What's new popup: the *What's new* button, the switch, the window | `news` is on from `v0.24.0`; one step edits a line of your saved file; best run first on a character that has not seen it | | |
| [abilities.md](abilities.md) | the ability table, class by class (M16) | one character per class you have; with check P15 | | |

[M26](M26.md), the shared library, is not in this table: it changes only how the long work runs. Run it on this version too, and
[M27](M27.md), the reports loaded when they are opened, on the release after `v1.3.0`; the Reports
window, new in `v1.2.0`, and what is new in `v1.3.0` (section 11, the first thing to run) are in [M18](M18.md).

## 5. Definition of Done, item by item

The twelve items of [SPEC-08 §5](../specs/SPEC-08-quality-probe-release.md#5-definition-of-done-dellmvp-fonte-18). An
item is **closed** only when **all** its proofs are done. *Offline* is the state of the automated tests (green in the local run
for the released commit; the GitHub check workflows are removed); the rest is yours.

| # | Item | Offline | What closes it in the game | Result | Closed? |
|---|---|---|---|---|---|
| 1 | Target client identified and documented | from the API dump (build 70170, interface 16001) | P1, M0.7; step 1.4 | | |
| 2 | API probe completed | the tool is written and tested | section 3: P1–P20 run, M0.7 done | | |
| 3 | APIs used verified on the client | checked against the dump | P1–P20; `/atw debug` *APIs* and *Capabilities* in solo, party, dungeon and raid show nothing unexpectedly missing | | |
| 4 | Threat Monitor working in real conditions | tested | [M2](M2.md), values compared with what happens in a party, a dungeon and a raid | | |
| 5 | UNKNOWN and insufficient data handled | done | P3; [M2](M2.md), [M4](M4.md) step 4, [M6](M6.md): no invented number, no 0 for unknown | | |
| 6 | Alerts configurable and non-invasive | done | [M3](M3.md): every channel and setting, never chat (the only message is the crowd control sentence, [M24](M24.md)), not too noisy | | |
| 7 | No Lua error in the planned tests | done, quick and long | section 7 | | |
| 8 | Acceptable performance in party and raid | estimates only | section 6 | | |
| 9 | SavedVariables versioned and managed | done | section 2; file size in [M4](M4.md) step 8 | | |
| 10 | Settings survive logout and reload | tested on a simulation | step 2.2; [M1](M1.md) steps 3 and 7; [M4](M4.md) step 5 (P12) | | |
| 11 | Documentation with limits and compatibility | written | section 10 | | |
| 12 | CurseForge page not promising unverified features | draft written, not published | section 10 | | |

## 6. Performance in party and raid (P10)

The budget proposed for P10 ([Q14](../specs/SPEC-09-risks-open-questions.md)): at most **1 ms** a tick for 95 ticks in
100 and **5 ms** a second; you decide whether what you measure is acceptable. Take the figures from probe P10,
[M2](M2.md) step 10, [M4](M4.md) step 10, [M7](M7.md) step 8 and [M8](M8.md) step 12.

| Context | FPS without / with the addon | Tick ms (median, max) | Memory | Hitches | Acceptable? |
|---|---|---|---|---|---|
| Party | | | | | |
| Dungeon | | | | | |
| Raid 40, all options on | | | | | |

## 7. No Lua error

| # | Check | Result |
|---|---|---|
| 7.1 | The game's Lua errors shown during **every** session of sections 1 to 8: none from the addon | |
| 7.2 | After each section and each checklist, `/atw debug` *Last errors* is empty (paste it if not) | |

## 8. Taint and blocked actions (P11)

| # | Check | Result |
|---|---|---|
| 8.1 | `/console taintLog 1`, `/reload`, then play a dungeon and a raid fight with every option on, the raid frame marks, our nameplates and the clickable rows of the near enemies included; turn functions off and on on the *Features* page; use the minimap menu, the window and the settings in combat; change the roster in combat | |
| 8.2 | No *action blocked* or *interface action failed* naming the addon; `/atw debug` *Heatmap* counts 0 for this addon | |
| 8.3 | After logout, `<WoW folder>/_forever_/Logs/taint.log` has no line naming `AzerothThreatwarden` (paste those lines if it has, names replaced); `/console taintLog 0` | |
| 8.4 | If the raid frame marks caused a block or a taint line: the option is removed in a fix release before `v1.0.0` ([Q29](../specs/SPEC-09-risks-open-questions.md)), and this section is run again | |

## 9. The two languages

| # | Check | Result |
|---|---|---|
| 9.1 | English: window, every tab and Settings card, tooltips, `/atw help`, alerts, Coach, a report, the replay, analytics, an export: no cut text, no key name shown instead of a text | |
| 9.2 | The same in Italian, at the minimum window size too; the texts read as natural Italian | |
| 9.3 | Switching language (*Reload now*) and back loses nothing | |

## 10. The CurseForge page and *Limits and Compatibility*

Read them against what the probe and the checklists **showed**, not against what we expected.

| # | Check | Result |
|---|---|---|
| 10.1 | [*Limits and Compatibility*](../wiki/Limits-and-Compatibility.md) (English): client and build, what can be read, the probe answers, *What is verified*, the limits of the parts, performance, other addons | |
| 10.2 | `README.md`: the status and *Limits* are up to date | |
| 10.3 | [`docs/curseforge.md`](../curseforge.md): every box of *Before publishing*; every feature that did not work removed; no *tested* or *works in raids* without a run that shows it; screenshots only from the game, names hidden | |
| 10.4 | Anything to change goes in a pull request **before** the tag | |
| 10.5 | CurseForge (optional, [Q6](../specs/SPEC-09-risks-open-questions.md)): publish only if you want to and have set up the project and the secret; the title is approved ([Q17](../specs/SPEC-09-risks-open-questions.md)) | |

## 11. Go / no-go for `v1.0.0`

### Blockers

Any of these, still open, means **no-go**, also if you accept to release without a full check (proposed,
[Q38](../specs/SPEC-09-risks-open-questions.md)):

| Blocker | Present? |
|---|---|
| A Lua error caused by the addon | |
| A blocked action or a taint line caused by the addon | |
| Saved data lost, damaged or not migrated | |
| An invented number, an unknown shown as 0, or a secret value read | |
| Anything posted in chat or sent to other players, other than the crowd control sentence you turned on ([ADR 0033](../adr/0033-one-chat-message-for-each-crowd-control-if-the-player-asks.md)) | |
| The addon does not load, or its package is wrong (section 1) | |
| A page or note that claims something verified that was not | |

### Outcome

| Outcome | When | What follows |
|---|---|---|
| **Go** | no blocker; the probe run and M0.7 done; the checklists of section 4 run with no open fail (proposed: [Q38](../specs/SPEC-09-risks-open-questions.md) was written when they ended at M8); the twelve items of section 5 closed | tag `v1.0.0` |
| **Go, not verified** | your explicit choice: no blocker in what you ran, but something was not run or an item is open | tag `v1.0.0`; the notes, README, *Limits and Compatibility* and the CurseForge draft list what is *not verified in the game* |
| **Release candidate** | you want others to try a change first | another pre-release `v1.0.0-rc.N` |
| **No-go** | a blocker, or you are not satisfied | no `v1.0.0`: fixes go out first, then this check again for what they touch |

| | |
|---|---|
| Outcome (**go** / **go, not verified** / **release candidate** / **no-go**) | *not run* |
| Items of section 5 closed (of 12) | |
| Probe run (P1–P20) | |
| Checklists run | |
| What is still not verified | everything, as of today |
| Date | |

**What to do with the answer.** Tell the session that coordinates the work (or write it in an
[issue](https://github.com/Finland6738/azeroth-threatwarden/issues)), with this table. A development session then
prepares `v1.0.0` with your results in a new pull request, ships it, and creates the tag and the GitHub Release
([RELEASING](../RELEASING.md)).
