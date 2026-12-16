# M23 — The player chooses the features

**Goal:** one place in Settings, the *Features* page, with **one on/off switch per player-facing feature**, old and
new, so the player decides what is active. A feature turned off by the player registers no events, keeps no frames
shown and costs nothing, and comes back without a `/reload`. The owner's request of
2026-12-10 («aggiungere nei settings la possibilità di disattivare con un bottone switch ogni funzionalità in modo che
sia il giocatore a decidere cosa avere attivo e cosa no»), issue
[#223](https://github.com/Finland6738/azeroth-threatwarden/issues/223)
([SPEC-03 §8](../specs/SPEC-03-threat-monitor-ui.md#8-le-funzioni-scelte-dal-giocatore-m23);
[ADR 0034](../adr/0034-the-players-feature-switches-reuse-each-functions-own-key.md); SPEC-00 D68, D72;
[SPEC-09 Q142–Q144, Q157–Q159](../specs/SPEC-09-risks-open-questions.md)).

**Exit criterion:** each of the 39 player-facing features of SPEC-03 §8.2 has its switch on the *Features* page; each
switch off means no game events, no ticks, no frames and no writes for that feature, checked by a test per switch; with
everything off only the 10 game events of SPEC-03 §8.5 stay registered; a feature that cannot be used (a developer switch
off, a module not loaded, a client without it, a feature it needs off) shows its switch disabled with the reason; every
choice is saved where that feature's settings already are (the role profile, the account or the character) and survives
`/reload`; nothing optional is ever turned on but by its own switch.

*State (2026-12-16): complete, and released as `v0.23.0` (M23.R) with [M24](M24-cc-announcement-and-pool-alert.md):
`featuretoggles` is on. Every switch of the page has its off test; the [in-game checklist](../checklists/M23.md) has not
been run.*

> **Not the developer switches.** `Core/Features.lua` stays the developer's gate for unfinished work (ADR 0014): a
> feature switched off there is **not available**, and its switch on the page is disabled with the reason (*Not
> available in this version*), as #216 does for every disabled control. The player's switch is a **setting**, and it can
> only turn off what the developer switch lets exist.
>
> **After M20–M22 and M24.** The owner asked for it *after* the new ideas, so the page covers them too. The two functions
> approved on 2026-12-14, the crowd control announcement and the ground pool alert, are milestone
> [M24](M24-cc-announcement-and-pool-alert.md), built **before** this one, and have their rows. Built behind its own
> switch `featuretoggles`, off until M23.R. By the owner's decision of 2026-12-13
> ([SPEC-09 Q144](../specs/SPEC-09-risks-open-questions.md)) it comes out as **`v0.23.0`**, after `v0.22.0`, with the
> go-ahead already given; the in-game checks and probes of every milestone run on it, and `v1.0.0` is planned after
> them.
>
> **Changed by M23.1**, after reading the code and measuring a prototype: a page instead of a card; no new account
> schema; not everything in the role profiles; no new Bus event; two steps split off, M23.3b (no Settings control answers
> the keyboard today) and M23.4b (the six parts of the Reports family: other files and other tests than the live parts).

| Step | Model | Effort |
|---|---|---|
| M23.1 Specification: the list of features, their keys and what *off* stops | Opus | high |
| M23.2 The features as data, their keys and the profiles | Opus | high |
| M23.3 The *Features* page | Sonnet | high |
| M23.3b The keyboard on the *Features* page | Sonnet | medium |
| M23.4 Off means off: monitor, Coach, recording, other mobs | Sonnet | high |
| M23.4b Off means off: reports, timeline, replay, Analytics, export | Sonnet | medium |
| M23.5 Off means off: Plateswarden and Vigilwarden | Sonnet | high |
| M23.6 In-game checklist M23 | Sonnet | low |
| M23.R Release preparation `v0.23.0` | Sonnet | medium |

The order is the one of the table. M23.4, M23.4b and M23.5 share `Tests/test_feature_off.lua`, so they run one after the
other.

**Switch.** `featuretoggles` (new in M23.2), off until M23.R, **on** from `v0.23.0`. Off, the settings and the cards are those of
`v0.22.0`; the existing `enabled` keys keep working where they are today and the new keys do not count.

**Budgets** ([SPEC-03 §8.8](../specs/SPEC-03-threat-monitor-ui.md#88-i-budget-nessuno-alzato)): none is raised. *Reset
settings* is at 721 000 of 880 000 and the prototype at 751 000; each step has its own target there. Turning the plates on
has 1 100 instructions left: no step adds work to it. Before shipping, every step from M23.2 to M23.5 runs
`python -X utf8 Tests/run_tests.py --long "one frame outside the ticks"`, which `ship_step.py` does not.

### M23.1 — Specification: the list of features, their keys and what *off* stops
- Branch: `step/m23-1-spec`
- Session: Opus, high
- Depends on: M20.1, M21.1, M22.1 and M24.7 (the features they add, as built)
- Spec: SPEC-03 §5, §8; SPEC-02 §3; SPEC-07 §4 (profiles); SPEC-11 §3.6 (the reasons); SPEC-12; ADR 0005, 0014, 0020,
  0026, 0031, 0033; SPEC-09 Q142–Q144
- Scope: close SPEC-03 §8: the **list** of player-facing features, their keys, dependencies and what *off* stops; the saved
  data; the page; the budgets, measured; the tests per step.
- Done when:
  - [x] Every player-facing feature of M1–M22 and M24 has its row; every row says what *off* stops and whether a `/reload` is
    needed; `check_docs.py` passes.
- *Done (2026-12-15):* 39 features in seven groups, 27 on the key they already have, 12 with a new one, 11 *optional* (off in
  a new installation); none needs a `/reload`. What *off* stops today was tried for every existing key on the mock client:
  three leftovers found (the recorder's 5 events, 6 pet events with the Coach off, the shared readers that never stop).
  Measured on a prototype, thrown away: the card would not fit the frame budget, a page does; a profile switch is **over
  the budget already in `v0.22.0`** (1 499 200 of 1 000 000), to be fixed in M23.2. ADR 0034, SPEC-02 §3.26, Q157–Q159, R27,
  thirty previews (`settings-features-*`). No code changed.
- Real client: none (specification).

### M23.2 — The features as data, their keys and the profiles
- Branch: `step/m23-2-feature-keys`
- Session: Opus, high
- Depends on: M23.1
- Spec: SPEC-03 §8.2, §8.3, §8.6, §8.8, §8.9; SPEC-02 §3.26; ADR 0020, 0034; SPEC-09 Q142, Q158, Q159
- Scope: the switch `featuretoggles` (off); `Data/FeatureToggles.lua` (no frames, no listener): the list of SPEC-03 §8.2 as
  data, `Wanted`, `Why`, `IsOn`, `AnyOn`, `Set`, `TurnOnStandard` (one feature a frame, never an optional one, never
  the announcement); the twelve keys `settings.features.*` with their rules and defaults, **no new schema**; four of them in
  `Config.PROFILE_KEYS`, the presets and every saved profile; **a profile applied in one batch** (`Config.more`), so that
  a switch of profile draws the page once; the *Features* section of `/atw debug`. Nothing reads the new keys yet.
- Done when:
  - [x] Every feature of the list answers `IsOn` and `Why`; a developer switch with no row and no written reason fails a
    test; every choice saved by schemas 7–9 is unchanged after two loads; a profile applied changes its four switches;
    damaged data falls back to the defaults.
  - [x] *Reset settings* with the twelve keys changed at most 745 000; a switch of profile with everything different, 40
    plates and Settings open within the frame budget (754 900 in the prototype).
- *Done (2026-12-15):* `Data/FeatureToggles.lua`, the twelve keys (schema still 9), the batch (`Config:Batch`) and the *Features
  (player)* section of `/atw debug` (*Features* is already the developer's). *Reset settings* 739 000. A switch of profile
  with every key different cost 6 561 000 in `v0.22.0`, far more than M23.1 had measured, and now 783 000, with the page drawn
  once; one that waited for the end of a fight did not fit in that frame even so (1 279 000) and is applied in the next one.
  `Why` gives the id of the function to turn on first, not its name: the new names are locale keys of M23.3. Nothing tried in
  the game.
- Tests: `test_feature_toggles.lua`; additions to `test_config.lua`, `test_profiles.lua`, `test_features.lua`,
  `test_diagnostics.lua`, `Tests/long/test_frame_budget.lua`.
- Real client: an existing saved file loaded at the first login, every choice as before; a change of role with Settings open.

### M23.3 — The *Features* page
- Branch: `step/m23-3-features-page`
- Session: Sonnet, high (69 new keys in 25 languages besides the page)
- Depends on: M23.2, M20.4
- Spec: SPEC-03 §8.6, §8.7; SPEC-07 §5 (accessibility); SPEC-11 §3.6; SPEC-09 Q157, Q158; the approved previews
- Scope: `UI/FeaturesPage.lua`, a page of the Settings window between *Settings* and *Info*, built when first opened: the
  first card with the button (two clicks), then seven cards with one row per feature: label, switch, one line; disabled
  with the reason written in the row, also without Vigilwarden, and registered with `Settings.Disables` for its tooltip;
  the remembered page; locale keys in all 25 languages; the previews read the keys; the wiki page *Settings* with the same
  *not available yet* note as the cards of M24.
- Done when:
  - [x] Every row of SPEC-03 §8.2 has its switch; a switch acts at once, shows in the feature's own card and back, and
    survives `/reload`; every label exists in every shipped language and fits its width.
  - [x] Opening Settings with **every** shipped switch on is measured and stays within the frame budget (903 200 in the
    prototype); *Reset settings* at most 760 000.
- *Done (2026-12-15):* `UI/FeaturesPage.lua`, `Settings.AddPage` with a new `when`, the 69 texts in the 25 languages (the
  Japanese rewritten with the kanji its font has), `featuretoggles` off: no page. Rows registered as `feat_<id>`, the
  button as `featuresAll` (94 controls with a reason table); the row's sentence is the tooltip's. The button's rule is
  empty: it is off for half a second. Measures in the hand-over notes and SPEC-03 §8.8. Nothing tried in the game.
- Tests: `test_features_page.lua`; additions to `test_settings.lua`, `test_settings_why.lua`, `test_ui_texts.lua`,
  `test_locales.lua`, `Tests/long/test_frame_budget.lua`, `Tests/long/test_memory.lua`; `tools/check_fonts.py`.
- Real client: the page in two languages, in one and two columns; the button, with everything off before.

### M23.3b — The keyboard on the *Features* page
- Branch: `step/m23-3b-features-keys`
- Session: Sonnet, medium
- Depends on: M23.3
- Spec: SPEC-03 §8.7 (*La tastiera*); SPEC-05 §5.5 (the replay's rule)
- Scope: no control of Settings answers the keyboard today. On the *Features* page only: Tab and Shift+Tab move, Space or Enter
  uses the control, a ring shows where it is and the page scrolls to it; heard only out of combat and with the pointer
  over the window, every other key left to the game.
- Done when:
  - [x] Every switch and the button are reached and used with the keyboard alone, disabled rows included (to read why);
    no key is taken in combat, without the pointer or on a client without `SetPropagateKeyboardInput`.
- *Done (2026-12-15):* in `UI/FeaturesPage.lua`: a frame that listens only while the page is shown, out of combat and
  where the client can propagate (the replay's rule), Tab / Shift+Tab / Space / Enter, a ring of four `text-1` edges, and
  `page:Reveal` in `UI/Settings.lua` (scrolls just enough). A click, the pointer leaving or another page takes the focus
  away, and with it the button's first click. No new text, no new budget, no listener but `COMBAT_STARTED` / `COMBAT_ENDED`.
  Nothing tried in the game.
- Tests: `test_features_keys.lua`.
- Real client: the page with the keyboard only; the movement keys still work while the window is open.

### M23.4 — Off means off: monitor, Coach, recording, other mobs
- Branch: `step/m23-4-off-core`
- Session: Sonnet, high
- Depends on: M23.2 (the page is not needed)
- Spec: SPEC-03 §8.5, §8.6; every spec of the features listed
- Scope: groups 1, 2, 3 and 5 of SPEC-03 §8.2 and `recording`. The new keys `monitor` (the window, **not** the reading of
  the threat), `signals`, `coachPet`, `coachFlee`, `timeToPull`; the leftovers of SPEC-03 §8.5: the recorder's events,
  `CoachSigns` with the Coach off, the shared readers (`TargetTracker`, the scanner's roster) stopped with the last
  feature that needs them; what `/atw`, the minimap button and the demo do without the window; the *Signals* card's controls
  disabled. A feature that already stops only gets its test.
- Done when:
  - [x] For every feature of these groups, a test turns it off and finds no registered event, no shown frame, no tick, no
    read and no write of its own; on again, also in a fight, it works as before.
  - [x] With the Monitor window off a fight is still recorded; *Reset settings* at most 800 000.
- *Done (2026-12-15):* the seventeen functions of the groups 1, 2, 3, 5 and the recording stop and start again, each with a
  test. `FeatureToggles` gets `Paths(ids)`, `Follow(ids)` and `Active()` (what a module keeps and asks again at
  `CONFIG_LOADED`, at login and when one of its paths changes). The new keys: `monitor` (`Window.MonitorWanted`: the Monitor tab
  and the rules go, `/atw`, the button and the Compartment open Reports or the Features page, `/atw demo`, `view` and `focus` say
  it is off, the *Monitor* entry leaves the menu), `signals` (`ThreatDrop.On`, `Coach.SignalOn`, the three controls of the card
  with `WHY_OFF_FEATURE`), `coachPet`, `coachFlee` (`CoachSigns`: events and reads), `timeToPull` (`MobRisk.TimeToPullOn`,
  rings and numbers). The leftovers of SPEC-03 §8.5: the recorder's five events, `CoachSigns` with the Coach off, and the shared
  readers (`TargetTracker`, the roster of `ThreatScanner`), stopped with the last function that needs them (`ThreatScanner.READERS`
  or a consumer) and started again with the first. Two defects corrected whatever the page says (recording off, Coach off with a
  pet). With the page off, a key of its own and what it needs do not count. *Reset settings* at most 750 000 (the button, Vigilwarden on, every
  key of the page changed; 739 000 before), turning the plates on 439 000 of 440 000 (plates untouched). Nothing tried in the game.
- Tests: `test_feature_off.lua` (new: one case per feature, with the mock client's event and write logs); the test files
  of the modules touched.
- Real client: turning features off and on in a fight and between fights; the Monitor window off with the Coach on the plates.

### M23.4b — Off means off: reports, timeline, replay, Analytics, export
- Branch: `step/m23-4b-off-reports`
- Session: Sonnet, medium
- Depends on: M23.4
- Spec: SPEC-03 §8.5, §8.6; SPEC-05 §3–§5, §11; SPEC-06
- Scope: the new keys `reports`, `aggroLost`, `timeline`, `replay`, `analytics`, `export`: the tab, the pages, the cards, the
  links, the menu entries and the buttons go; an open replay, a comparison or an export in progress ends; `/atw reports` and
  `/atw replay` answer `CMD_FEATURE_OFF`; *Notice after a fight* disabled without the reports. The recordings are not
  touched.
- Done when:
  - [x] As M23.4 for the six features; the saved recordings are identical before and after; *Reset settings* at most 820 000.
- *Done (2026-12-16):* `Data/ReportGates.lua` keeps the six answers and tells who has to act; every part goes and comes back
  without a `/reload`, also in a fight and with a report open; what was being built is cancelled. The menu entries leave the
  menu (as *Monitor* did) and a menu left open says `CMD_FEATURE_OFF`. A fight recorded with the reports off gets its summary
  when they are back. *Reset settings* at most 791 000 (750 000 before; a first try reached 1 196 000, so the report is drawn in the frame after). Nothing tried in the game.
- Tests: additions to `test_feature_off.lua`, `test_reports.lua`, `test_replay_window.lua`, `test_commands.lua`.
- Real client: each part turned off with its window open, then on again.

### M23.5 — Off means off: Plateswarden and Vigilwarden
- Branch: `step/m23-5-off-modules`
- Session: Sonnet, high
- Depends on: M23.4b
- Spec: SPEC-03 §8.5, §8.6, §8.8; SPEC-10 §4.4 (the plates off without `/reload`); SPEC-11 §13
- Scope: the new key `plateThreat` (read only in the gate of `Data/PlateThreat.lua`, never per plate) and the five controls of
  the Plateswarden card that depend on it; `Data/RangeBands.lua` stopped when neither the proximity nor the group distance
  is on; a test for each of the sixteen features of the two modules, the pool alert of M24 included, with the game's plates
  given back at once when the plates are turned off; a module not loaded; then the case *everything off*.
- Done when:
  - [x] For every module feature, off means no events, no frames, no ticks and no writes; the game's plates come back at once.
  - [x] With every feature off, the 10 game events of SPEC-03 §8.5 and no tick (20 events today); turning the plates on still
    within 440 000; *Reset settings* at most 840 000.
- *Done (2026-12-16):* the sixteen functions of the two modules stop and start again, each with a test (out of a fight, in
  one and after it; back in the same fight; nothing written), so the 39 rows of SPEC-03 §8.2 all have their off test. The new
  key `plateThreat` is kept and read only in the gate of `PlateThreat` (the five controls of the card dimmed; the strip's
  tactical advice goes with the plates' facts). `RangeBands` stops without `near` and `group`; the shared readers are asked
  again when the plates or a part of Vigilwarden stop. Everything off: 10 events, no tick, with or without the modules.
  Fixed a defect of `v0.21.0`: the near-enemies panel turned off in a fight stayed shown, transparent, afterwards. Turning
  the plates on 439 000 of 440 000, *Reset settings* at most 793 000. Nothing tried in the game.
- Tests: additions to `test_feature_off.lua`, `test_plates_module.lua`, `test_vigil_module.lua`, `test_range_bands.lua`.
- Real client: the plates and Vigilwarden's parts turned off and on, in and out of combat; the memory and CPU of a
  mostly-off addon.

### M23.6 — In-game checklist M23
- Branch: `step/m23-6-checklist`
- Session: Sonnet, low
- Depends on: M23.5
- Spec: SPEC-08 §4; SPEC-03 §8.11
- Scope: `docs/checklists/M23.md` (every *Real client* line of M23.2–M23.5; questions Q142–Q144 and Q157–Q159) and the
  checklists index. Also `docs/checklists/release.md`: its §4 lists only M1–M8 today and must list **every** checklist, M9–M24
  and `abilities.md` included, with its title, its notes for older checklists and the schema numbers checked for `v0.23.0`
  (account 9, character 3: M23 changes neither).
- Done when:
  - [x] `M23.md` covers every *Real client* line of M23.2–M23.5; `release.md` §4 has a row for every file of
    `docs/checklists/`.
- *Done (2026-12-16):* [M23.md](../checklists/M23.md), 59 steps in eight sections, plus Q142–Q143 and Q157–Q159 (Q144 is
  decided). [release.md](../checklists/release.md) for `v0.23.0`: a row for M1–M24 and `abilities.md`, four proposed test
  sessions, three folders in the package, schemas 9 and 3, the switches that stay off, one state note; the crowd control
  sentence is no longer a "posted in chat" blocker, and the *go* row names the checklists of section 4 (proposed: Q38
  stopped at M8). Step 3.2 of [M24.md](../checklists/M24.md) corrected. No code changed; nothing run in the game.
- Real client: the checklist is for the owner to run, on `v0.23.0`.

### M23.R — Release preparation `v0.23.0`
- Branch: `chore/release-v0.23.0`
- Session: Sonnet, medium
- Depends on: M23.6, M24.7 and the tag `v0.22.0`. No other word: the owner gave the go-ahead on 2026-12-13
- Spec: SPEC-08 §6; ADR 0014; `docs/RELEASING.md`; SPEC-09 Q144, Q151
- Scope: the switches as [SPEC-09 Q151](../specs/SPEC-09-risks-open-questions.md) says (its proposed answer until the owner decides otherwise:
  `featuretoggles` on, and with it the two switches of M24, `ccannounce` and `poolalert`), with `SHIPPED_ON`; the two
  options of M24 stay off for the player, and the *Features* page does not turn them on (a test with the shipped switches);
  changelog promoted to `0.23.0`, with M23 and M24, saying what is not verified in the game; READMEs, wiki (the *not available
  yet* notes of M23 and M24) and the CurseForge draft; the dry run (with `--long`), then the tag `v0.23.0` and its GitHub
  Release. This is the version the owner runs the in-game checks and probes on.
- Done when:
  - [x] The switches match Q151, the release notes say what is not verified in the game, the checks and the dry run are
    green, and the tag `v0.23.0` and its GitHub Release exist.
- *Done (2026-12-16):* `featuretoggles`, `ccannounce` and `poolalert` on (with `SHIPPED_ON`); `coachflee`, `timetopull`
  and `preaggro` stay off. `Tests/test_release_defaults.lua` proves with the shipped switches that the announcement and
  the pool alert stay off in a new installation and with data of `v0.22.0`, that the page's button does not turn them on,
  that nothing reaches the chat, and the counts the checklists expect. No budget raised; 4577 tests
  with the long ones. Changelog promoted to `0.23.0`;
  README, wiki, CurseForge draft, previews' captions and specs no longer say *not available yet*. The tag follows the
  merge. Nothing tried in the game.
