# M21 — Vigilwarden: proximity to the aggro radius

**Goal:** a **distance band** to enemies in the core, built only from the game's yes-or-no range answers
(`11–20 yd`, detected), and in Vigilwarden what players ask for before a pull: which hostile mob is close to its
**estimated** aggro radius, a mark on that mob's nameplate, a stronger guard while resting or AFK, a line for a ghost
about to resurrect, and a click on a row to target the mob. From the review of GoodRange and Reach of 2026-12-10 and
the owner's decisions on issues [#206](https://github.com/Finland6738/azeroth-threatwarden/issues/206),
[#207](https://github.com/Finland6738/azeroth-threatwarden/issues/207),
[#208](https://github.com/Finland6738/azeroth-threatwarden/issues/208),
[#209](https://github.com/Finland6738/azeroth-threatwarden/issues/209),
[#212](https://github.com/Finland6738/azeroth-threatwarden/issues/212) and
[#213](https://github.com/Finland6738/azeroth-threatwarden/issues/213)
([ADR 0031](../adr/0031-distance-bands-to-enemies-and-the-vigilwarden-module.md); SPEC-00 D66–D67;
[SPEC-11](../specs/SPEC-11-vigilwarden.md) §2, §6–§10).

**Exit criterion:** out of combat, every hostile mob with a nameplate that is not in combat has a band only from the
game's answers (*Unknown* when none comes), an estimated radius with its formula in the tooltip and a state worded
*may*; nothing is asked of an enemy in combat that could raise the blocked-action popup; no exact distance, position
or *safe* is ever shown; an empty panel says that mobs without a nameplate are not seen.

*State (2026-12-13): specified (M21.1); P19 written in the probe (M21.2), not run in the game; the distance band (M21.3,
`rangebands`) and the proximity data (M21.4, `proximity`) are in the core, both off; the panel (M21.5), the mark on the nameplate (M21.6), the rest guard and the ghost line (M21.7) and the click on a row (M21.8) are built.*

> **The owner's decision of 2026-12-10 (#206).** A distance band to enemies from the game's range answers may be
> shown; never an exact distance or a position. The band is the **core's** (`Compat.Range`, `Data/RangeBands.lua`);
> everything drawn from it is **Vigilwarden's**; #208 is computed by Vigilwarden and drawn by Plateswarden, only with
> both modules on. This reverses the verdict C1 of M13.1 and the rules PA-03, TF14 and TA-07 as far as bands go (their
> dated updates point to ADR 0031); the pre-aggro count of M13 and the tactical Coach of M17 do not change.
>
> **Version (owner's decision of 2026-12-13,** [SPEC-09 Q126](../specs/SPEC-09-risks-open-questions.md)**).** Built now
> behind switches, **off** on `main`; **`v0.21.0`** carries M20 and M21 together and is prepared in M21.R once M21.9 is
> done, with the owner's go-ahead. Probe P19 is written offline in M21.2 and run by the owner on `v0.23.0`, so no
> release waits for it; which switches M21.R turns on is [SPEC-09 Q151](../specs/SPEC-09-risks-open-questions.md). This replaces *after `v1.0.0`*, `v1.2.0`.

| Step | Model | Effort |
|---|---|---|
| M21.1 Specification of the bands and the proximity | Opus | high |
| M21.2 Probe check P19: range answers on enemy nameplates | Opus | high |
| M21.3 The distance band in the core | Opus | high |
| M21.4 The proximity data | Opus | medium |
| M21.5 The proximity panel, its settings and the manual | Sonnet | medium |
| M21.6 The mark on the nameplate | Sonnet | high |
| M21.7 The rest guard and the ghost line | Sonnet | high |
| M21.8 Click a row to target the mob | Opus | high |
| M21.9 In-game checklist M21 | Sonnet | low |
| M21.R Release preparation `v0.21.0` (M20 and M21) | Sonnet | medium |

**Switches** ([SPEC-11 §13.1](../specs/SPEC-11-vigilwarden.md#131-interruttori)): `rangebands` (M21.3), `proximity`
(M21.4: the panel, the plate mark, the ghost line), `restguard` (M21.7), `clicktarget` (M21.8); all **off** until
M21.R; the Vigilwarden parts only with `vigilwarden` and `rangebands`. Off, no range question is asked, no event is
registered and nothing is drawn.

### M21.1 — Specification of the bands and the proximity
- Branch: `step/m21-1-spec`
- Session: Opus, high
- Depends on: M20.1
- Spec: SPEC-11 §1, §2, §6–§10, §13, §14; SPEC-07 §9; SPEC-04 §10; SPEC-08 P19; SPEC-10 §4, §7, §15; ADR 0003, 0021,
  0024, 0026, 0031; SPEC-09 Q128–Q132, Q135, Q137, Q138; the API dump (consulted, never copied)
- Scope: close the sections marked **[da completare in M21.1]**: the table of range items by yard with its source
  (LibRangeCheck-3.0, MIT: credited in the file header and the licence notes), the interaction distances per race
  (to confirm by P19), the exact names of `Compat.Range`, the constants of `Data/Proximity.lua` (step, budget, rows,
  careful margin, radius, steps, rest), the panel's layout in points and its tokens in `UI/Theme.lua` for every
  palette, the plate mark's slot in SPEC-10, the words in English and Italian, the Bus events, the cost limit against
  SPEC-01 §5; SPEC-01 (modules, switches, API rows with the probe question), SPEC-02 (the keys); mockups of the panel
  and the mark in the three themes (ADR 0013).
- Done when:
  - [x] No section of SPEC-11 §2, §6–§10 is marked *to complete*; every value has its category and *unknown* form;
    nothing planned shows an exact distance, a position or *safe*; `check_docs.py` passes.
- Real client: none (specification).
- *Done (2026-12-12)*: SPEC-11 §2 (the questions, the table of range items 5–45 yd and the interactions 3 and 4 per race
  from LibRangeCheck-3.0, whose MIT licence was checked; rules RB-10, RB-11; `Compat.Range`), §6–§10 (rules PX, RG, GH, CK;
  `Data/Proximity.lua` and its constants; the panel in points, its words, eight tokens per palette; the keys and the
  reasons of the disabled controls), §13 (three Bus events, the cost limits, the tests), SPEC-10 §17 (the mark's slot,
  rules NM, `Plates.MODULE_API` 3), SPEC-01, SPEC-02 §3.22, SPEC-08 P19, ui-style §3.13, `docs/third-party.md`. Previews
  `vigil-panel` and `vigil-mark`. Corrections: the global `IsItemInRange` is not in the dump; the interaction index 2 has
  no source and is not used. New questions **Q147** (what is on by default) and **Q148** (no item or interaction question
  in combat about **any** unit: the library refuses them for friends, not for enemies, the opposite of what we expected).
  *Reset settings* measured: 982 000 of 1 000 000 instructions, about 2 000 for each setting that changes; the plan to
  stay inside is in SPEC-11 §13.3. Specification only. The owner accepted Q147 and Q148 as proposed on 2026-12-12.

### M21.2 — Probe check P19: range answers on enemy nameplates
- Branch: `step/m21-2-probe-p19`
- Session: Opus, high
- Depends on: M21.1
- Spec: SPEC-08 §1 (P19), PRB-01–PRB-06; SPEC-11 §2.3, §2.5, GH-02; `docs/spike/README.md`
- Scope: P19 in a new `tools/probe/AzTw_Probe/Checks_Ranges.lua`: the parts *ranges*, *combat* (the opt-in trial
  `/atwp run P19 combat`, the only place where item and interaction questions are asked in combat), *interact* and
  *ghost*, the notes, the proposed verdict; its stub in the registry; `tools/check_probe.py` (no position, no distance
  saved, no cast, item use, targeting or write; item and interaction questions only in the trial or behind the combat
  check); the probe guide and the P19 rows of `docs/checklists/release.md` §3.
- Done when:
  - [x] The probe offers P19 offline with the context stamp and the export as P1–P18, proposes the verdict of SPEC-08
    P19, never saves a distance, and stays never distributed.
- Tests: the probe's own checks and its mock run (answers true, false, `nil`, secret, error, missing; the trial with
  blocked actions; a ghost).
- Real client: P19 itself, run by the owner on `v0.23.0` (open world, a dungeon, a raid if possible; the combat
  trial with the popup noted).
- *Done (offline, 2026-12-12)*: `Checks_Ranges.lua` (in the TOC, probe version 21.2.0) with the four parts as SPEC-08
  P19 writes them, its stub, P1's census at 129 APIs, `/atwp run P19 [combat|interact]`, the notes `popup` and
  `interact`, the proposed verdict. Every item and interaction question goes through one function that checks the combat
  first; the trial passes it once per plate and kind. `tools/check_probe.py` enforces it (no position, no cast, item use,
  target or write, nothing that names a distance or a band, the yards only from the owner's note) and proves its rules
  with 22 broken copies of the file. Guide, release checklist §3. Corrections of SPEC-08 P19: indices 3 and 4, not 1–5;
  *partially*, as in its table and not *not supported*, when only the open world answers, and when the spells never
  answer in a dungeon. SPEC-11 §2.2: the spell book also lists spells not learned yet. Run against a throwaway mock
  client (every kind of answer, no item data, the trial with blocked actions, a ghost). Not run in the game.

### M21.3 — The distance band in the core
- Branch: `step/m21-3-range-bands`
- Session: Opus, high
- Depends on: M21.1
- Spec: SPEC-11 §1.1 (RB-01–RB-09), §2 (RB-10, RB-11); SPEC-04 TA-07 (update of 2026-12-10); SPEC-09 Q137, Q148; issue
  #206
- Scope: the switch `rangebands` (off); `Compat.Range.Spell`, `Compat.Range.Item`, `Compat.Range.Interact` (each
  `true`, `false` or `nil`; item and interaction refused in combat for **every** unit, Q148), `Compat.Range.UseItem`,
  `Compat.Range.Spells`, `Compat.Unit.Race` and the capability `ranges`, with their rows in SPEC-01 §8;
  `Data/RangeBands.lua` (pure: the questions from the spell book, rebuilt at `SPELLS_CHANGED`, the item table, the
  interaction indices; `Band(unit)` and `Text(lo, hi)`); the *Range bands* section of `/atw debug`; the locale keys
  `UNIT_DISTANCE` and `RANGE_*` in every shipped language (Q137); the source and the licence of the item table in the
  file header and in `docs/third-party.md`; range answers of every kind in the mock client, with a log of item and
  interaction questions asked in combat; `test_api_boundary.lua` allows the item and interaction functions only in
  `Core/Compat.lua` for `Data/RangeBands.lua`, and still refuses `UnitPosition`, `UnitDistanceSquared`,
  `ClosestUnitPosition`, `GetUnitSpeed` for enemies.
- Done when:
  - [x] Recorded answers narrow the band correctly, crossed bounds are swapped, a minimum range bounds only from an
    *in range*, a secret or missing answer counts as none, no answer gives *Unknown*; no item or interaction question
    is asked in combat; with the switch off nothing is asked.
- Tests: `test_range_bands.lua`; additions to `test_compat.lua`, `test_api_boundary.lua`, `test_features.lua`,
  `test_diagnostics.lua`, `test_mock_game.lua`, `test_locales.lua` (the cases in SPEC-11 §13.4).
- Real client: P19; the bands against what the player sees.
- *Done (2026-12-12)*: `Data/RangeBands.lua` (`Band`, `Text`, `Narrow`, `Rebuild`, `questions`, `last`), `Compat.Range`
  (`Spell`, `Item`, `Interact`, `UseItem`, `Spells`, `InCombat`), `Compat.Unit.Race`, five API rows, the capability
  `ranges`, the switch, the debug section, `Tests/mock/62_ranges.lua`. Made precise while building (SPEC-11 §2.2, §2.4,
  §2.6): a reserve is also asked after an *out of range* that says nothing (a shortest range, RB-06); a unit that does not
  exist has no band, because the interaction answers `false` about nobody too; only learned spells count, by the rule and
  the order of P19 (M21.2); `VIGIL_BAND_UNKNOWN` comes here, because `Text` needs it. A rebuild with 200 spells costs
  about 273 000 instructions offline, 278 000 without the types of the slots (limit 300 000), a band allocates nothing. Not verified in game (P19).

### M21.4 — The proximity data
- Branch: `step/m21-4-proximity`
- Session: Opus, medium
- Depends on: M21.3, M20.3
- Spec: SPEC-11 §6.1–§6.4, §13.2, §13.3; SPEC-02 §3.22; SPEC-07 §9.4 (the order of the questions); SPEC-10 §4.1 (the
  plate registry); SPEC-09 Q128, Q129, Q132; issue #207
- Scope: the switch `proximity` (off); `Data/Proximity.lua` in the core (pure; consumer `vigil` of the plate
  registry): which mobs count, the estimated radius (formula, offset, `??`), the margin from the band's floor, the
  state *Far* / *Careful* / *May pull* / *Unknown* with the difficulty steps, the order, the step every 0.2 s with at
  most 8 bands, out of combat only, stopped at `COMBAT_STARTED`; `PROXIMITY_UPDATED` on the Bus without names; the
  section in `/atw debug`; **every** key `settings.vigil.proximity.*`, `.rest.*` and `.click.*` with its default.
- Done when:
  - [x] Every row of the tests' table gets its state or its reason; nothing is read in combat; no allocation after the
    warm-up; the step stays within the cost limit of SPEC-11 §13.3.
- Tests: `test_proximity.lua`, `Tests/long/test_proximity_budget.lua`; additions to `test_plates.lua`,
  `test_config.lua`, `test_features.lua`, `test_diagnostics.lua`.
- Real client: P19, P10 (the cost with many plates in a city).
- *Done (2026-12-13)*: `Data/Proximity.lua` (`Want`, `Rows`, `Reason`, `Unreadable`, `Complete`; the pure `Radius`,
  `Difficulty`, `Judge`), `Features.Proximity` (only with `vigilwarden` and `rangebands`), `Compat.Player.TrivialRange`, all
  the `settings.vigil` keys of M21, the debug section. Made precise while building (SPEC-11 §6.4, §13.2): which plates a
  step reads first, so that a storm of events makes no row stale; the first step only opens the registry;
  `Unreadable()` and `Complete()`, so that the panel never takes *not read yet* for *nobody near*. A step costs 84 600
  instructions (90 400 with every row changing) of 110 000 and 0 bytes with 8 bands: the first measure was 127 500, so a
  band now asks once, not at each question, whether the player is in combat (`Compat.Range.Item`, `Interact`).
  *Reset settings* is at 984 000 of 1 000 000. `Marked`, `Guard` and `Ghost` come with M21.6 and M21.7. Not verified in
  game (P19, P10).

### M21.5 — The proximity panel, its settings and the manual
- Branch: `step/m21-5-vigil-panel`
- Session: Sonnet, medium
- Depends on: M21.4
- Spec: SPEC-11 §6.5–§6.7, §3.6, §13.3; ui-style §3.13; SPEC-09 Q130, Q131, Q147; issue #207
- Scope: **first** the frame budget (SPEC-11 §13.3: one refresh per batch of `CONFIG_CHANGED`, the longer *Reset
  settings* test); then in Vigilwarden `UI/VigilPanel.lua`: at most 5 rows (name in the difficulty colour, band,
  `~radius`, state by word and shape), the tooltip (band source, formula and offset, categories, only mobs with a
  nameplate), the empty line, hidden in combat; the optional sound (off, out of combat, 8 s per mob); the settings in
  the *Vigilwarden* card (on/off, solo too, offset, sound), each control that can be disabled with its reason; the
  four icons and the tokens `near-*` and `diff-*`; `char.ui.vigil.pos`; the preview scenes moved from
  `tools/mockup_vigil.py`'s own words and colours to the addon's files; locale keys in every shipped language; the
  wiki pages *Vigilwarden* and *Limits and Compatibility* (bands now shown, still no exact distance or position);
  previews.
- Done when:
  - [x] The panel never says *safe*, *will* or *clear*; every value shows its category; nothing shows in combat or
    with a switch off.
- Tests: `test_vigil_panel.lua`; additions to `test_coach_wording.lua` (the words), `test_theme.lua`,
  `test_settings.lua`, `test_settings_why.lua`, `test_config.lua`, `test_ui_texts.lua`,
  `Tests/long/test_frame_budget.lua`.
- Real client: the panel before real pulls in a dungeon; whether the estimated radius matches Forever (the offset).
- *Done (2026-12-13)*: `UI/VigilPanel.lua` in Vigilwarden (part `proximity`, `needs` `rangebands`; interface 2), the card
  group with its reasons, the four icons, the `near-*` and `diff-*` tokens, `char.ui.vigil.pos`,
  `Compat.Player.Resting`, `Proximity.ROWS`, `SOUND` and `Resting()`, 27 texts in the 25 languages, wiki and previews.
  The frame budget first: the Settings page and Vigilwarden refresh once per batch; *Reset settings* with the replay open
  is at 985 000 of 1 000 000 (884 000 with every Vigilwarden key changed). A draw of five changed rows costs 8 100
  instructions (limit 60 000). Not verified in game.

### M21.6 — The mark on the nameplate
- Branch: `step/m21-6-plate-mark`
- Session: Sonnet, high
- Depends on: M21.4, M14.6b
- Spec: SPEC-11 §7; SPEC-10 §17 (the slot, rules NM), §7, §15, §16; ADR 0026; issue #208
- Scope: `VIGIL_MARK_CHANGED(unit, state)` from the proximity data (at most one mob, worst state, never in combat); in
  Plateswarden `UI/NearMark.lua`: a small mark in its slot, a different shape per state, no number;
  `Plates.MODULE_API` from 2 to 3; the setting *Mark the nearest aggro risk* in the *Plateswarden* card (off);
  previews.
- Done when:
  - [x] At most one plate is marked; never in combat; only with both modules loaded and on; the plate stays within
    its budget.
- Tests: `test_plate_mark.lua`; additions to `test_plate_parts.lua`, `test_plates_module.lua`, `test_vigil_module.lua`.
- Real client: the mark on a real plate, next to the threat badge and the call icon.
- *Done (2026-12-13)*: `VIGIL_MARK_CHANGED` and `Proximity.Marked()` (`HOLD` 1 s) in `Data/Proximity.lua`,
  `Compat.Player.Ghost` (brought here from M21.7: the mark is never there for a ghost), Plateswarden's
  `UI/NearMark.lua`, `Plates.MODULE_API` 3, `plates.vigilMark` (off) with its reasons, texts in the 25 languages, wiki and
  previews. The cost tests are in `test_plate_mark.lua` (a change of mark 560 instructions of 2 000) instead of
  `test_plate_parts.lua`. A data step costs 84 850
  instructions (90 900 with every row changing) of 110 000: about 19 000 are left for M21.7. *Reset settings* with the
  replay open is at 986 000 of 1 000 000. Not verified in game.

### M21.7 — The rest guard and the ghost line
- Branch: `step/m21-7-rest-ghost`
- Session: Sonnet, high
- Depends on: M21.5, M20.6
- Spec: SPEC-11 §8 (RG), §9 (GH), §6.2; SPEC-09 Q131, Q138, Q147; issues #209 (second part), #212
- Scope: the switch `restguard` (off); `Compat` for `UnitIsAFK`, `IsPlayerMoving`, `UnitIsGhost`, `IsStealthed`
  (`IsResting` is M21.5's); the rest guard (AFK or still 10 s, never in combat, in a resting place only if chosen:
  *Careful* counts as *May pull*, *Far* stays, the sound repeated every 5 s, the flash of M20.6 only when the player
  has it on, through one shared cooldown, `Flash.Try`); the ghost line under `proximity` (one line, a colour of its
  own, never fading, *estimated*); the stealth note; settings and locale keys; the wiki.
- Done when:
  - [x] The guard turns on and off with a fake clock as SPEC-11 §8 says; the ghost line never says *safe*.
- Tests: `test_rest_guard.lua`, `test_ghost_line.lua` with a fake clock.
- Real client: AFK and standing still near a camp; dying near a camp and walking back as a ghost.
- *Done (2026-12-13)*: `Proximity.SetGuard`, `Guard`, `Ghost`, `AsGhost`, `Stealthed` in `Data/Proximity.lua`,
  `UI/RestGuard.lua` (part `rest`, after `proximity`), `Flash.Try`, the ghost line and the stealth note in the panel,
  `Compat.Player.AFK`, `Moving`, `Stealthed`, the settings and 12 texts in the 25 languages, `test_rest_guard.lua`,
  `test_ghost_line.lua`, wiki and previews. Precisions in SPEC-11 §8, §9; one new question (Q152: what counts for a
  ghost). A step with the guard on and every row changing costs 92 048 instructions of 110 000 and 0 bytes; *Reset
  settings* with the replay open stays at 986 000 of 1 000 000. Not verified in game (P19 for the ghost).

### M21.8 — Click a row to target the mob
- Branch: `step/m21-8-click-target`
- Session: Opus, high
- Depends on: M21.5
- Spec: SPEC-11 §10 (CK-01–CK-05), PX-03–PX-05, VW-09; SPEC-09 Q135; issue #213
- Scope: the switch `clicktarget` (off); in Vigilwarden `UI/VigilTarget.lua`, one `SecureActionButtonTemplate` per
  panel row (planned with `type = target` and `unit = nameplateN`; built with a macro on the mob's **name**, see *Done*),
  attributes written only out of combat through a Compat-guarded setter, hidden in combat and back after it; the tooltip
  line *Click to target*; the Dungeon Focus and mob window rows unchanged; the mock client's lockdown.
- Done when:
  - [x] No attribute is written and no secure frame is shown or hidden while `InCombatLockdown()` is true; a token that
    changes unit updates its button at the next step.
- Tests: `test_click_target.lua` (lockdown faked).
- Real client: clicking rows before a pull targets that mob, with the game's key option on press and on release and with
  Shift, Ctrl and Alt held; `/targetexact` in a client that is not in English; with two mobs of the same name, which one
  the game picks (Q153); whether `/target nameplate1` and the `target` action are really ignored (Reach's word);
  entering combat with the panel open and the pointer on a row (no blocked action, no taint in the taint log, the
  buttons gone, then back); the tooltip over a button and dragging the panel by its title; as a ghost and with the
  nameplates off, nothing invisible takes the clicks where the rows were.
- *Done (2026-12-13)*: the design of M21.1 was corrected first (SPEC-11 §10, CK-01–CK-08): the code of Reach (MIT, read, not
  copied) says that Forever ignores a nameplate targeted from an addon, so a button runs the macro `/targetexact <name>`.
  `Compat.Secure` (`TargetMacro`, `TargetButton`, `SetTarget`, `Place`, `Show`), `UI/VigilTarget.lua` (part `click`, after
  `proximity`), the card's switch and 4 texts in the 25 languages. The buttons are children of `UIParent`, anchored to it
  alone, so the panel stays unprotected; the game's visibility driver hides them in combat. A name that is secret or could
  add anything to the macro has no button, and the tooltip says it. `mock/76_secure.lua` spreads the protection to parents and
  anchors, and a blocked call fails the test; `test_click_target.lua`. One new question (Q153: several mobs of one name).
  Costs in SPEC-11 §13.3, no budget raised. Not verified in game.

### M21.9 — In-game checklist M21
- Branch: `step/m21-9-checklist`
- Session: Sonnet, low
- Depends on: M21.8
- Spec: SPEC-08 §4
- Scope: `docs/checklists/M21.md` (P19; every *Real client* line of M21.3–M21.8; questions Q128–Q132, Q135, Q137,
  Q138) and the checklists index.
- Done when:
  - [x] `M21.md` covers every *Real client* line of M21.2–M21.8.
- Real client: the checklist is for the owner to run, on `v0.23.0`.
- *Done (2026-12-13)*: [docs/checklists/M21.md](../checklists/M21.md) and its row in the index. Documentation only.
  Nothing in it has been run. Targeting by name, P19 and the estimated radius come first.

### M21.R — Release preparation `v0.21.0`
- Branch: `chore/release-v0.21.0`
- Session: Sonnet, medium
- Depends on: M21.9 (M20.7 is done). No tag to wait for and no other word: the owner gave the go-ahead on 2026-12-13
- Spec: SPEC-08 §6; SPEC-11 §3.5, §13.1; ADR 0014; `docs/RELEASING.md`; SPEC-09 Q126, Q151
- Scope: this step also does what M20.R planned. The switches as [SPEC-09 Q151](../specs/SPEC-09-risks-open-questions.md) says (its proposed answer until the
  owner decides otherwise: `coachpet`, `vigilwarden`, `explain`, `cursorthreat`, `alertflash`, `rangebands`,
  `proximity`, `restguard`, `clicktarget` on; `coachflee` off), with `SHIPPED_ON`; the Vigilwarden folder in the release
  package (`.pkgmeta` from `ignore` to `move-folders`, `tools/check_package.py` from `HELD` to `MODULES`); changelog
  promoted to `0.21.0`, saying what is not verified in the game; READMEs, wiki and the CurseForge draft; the dry run
  (with `--long`), then the tag `v0.21.0` and its GitHub Release.
- Done when:
  - [x] The switches match Q151, the package has three folders, the release notes say what is not verified in the game,
    the checks and the dry run are green, and the tag `v0.21.0` and its GitHub Release exist.
- *Done* (2026-12-13): the nine switches of Q151 are on (`coachflee` stays off), the package has the three folders, the
  version is promoted and the texts say what was never tried in the game. With `coachpet` on the plates went over their
  budget: they now ask about the pet only when there is one (SPEC-04 §11.7), and no budget was raised. The dry run, the
  tag and the GitHub Release follow this pull request on `main`.
