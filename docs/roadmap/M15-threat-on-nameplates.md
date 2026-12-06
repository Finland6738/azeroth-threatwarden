# M15 — Threat on the nameplates

**Goal:** each Threatwarden plate shows **the player's own threat on that mob** with the same signs as the threat
list: the state badge (icon, word and colour) at the left, the percentage and its change at the right (an arrow, or
`~4 s` for a predicted overtake), and a **short advice above the name** on the most urgent plate. The owner's request
of 2026-12-02 ([SPEC-09 Q60](../specs/SPEC-09-risks-open-questions.md)).

**Exit criterion:** in a pull of several mobs the player sees on each plate the state the monitor would show for it,
an unknown value is shown as unknown with its reason, and one short advice tells what to do on the mob that needs it
most; nothing is read twice and the cost stays within the budget.

*State (2026-12-03): M15.1 done (the specification, SPEC-10 §15); M15.2 done (the data in the core, behind the
`platethreat` switch, off); M15.3 done (the badge and the texts drawn by the module, still behind the switch);
M15.4 done (the health coloured by risk and the compact badge); M15.5 done (the Coach's short advice on one plate); M15.6 done (the in-game checklist, not run yet); M15.R done (`v0.15.0`, `plates` and `platethreat` on).
M15.7 (one advice per plate) added on 2026-12-06 by the owner's decision, done the same day (no switch of its own; it goes out with the next release).*

> **Decided by the owner (2026-12-02).** The badge is the pill of the threat list (DANGER, WARNING, SAFE, UNKNOWN), at
> the **left** of the classification icon; no glowing border; only the player's row, not the other players'; the
> health bar keeps its reaction colour by default and takes the colour of the threat risk only with the setting
> *Colour health by threat risk*; the classification icon follows the colour of the bar. Proposed and accepted: a
> *compact badge* setting (icon only) for large pulls; the advice in **short forms** of two or three words, on one
> plate at a time; the full sentence stays in the Coach strip.
>
> **Decided by the owner (2026-12-06): one advice per plate** (SPEC-00 D61, [SPEC-09 Q82](../specs/SPEC-09-risks-open-questions.md)).
> Comparing the built plates with the original mockup the owner said: «i consigli vanno messi sopra al nome del mob in
> questione, non sul nostro target» (*the advice goes above the name of the mob it is about, not on our target*). Asked
> with an example, they chose: **every mob in WARNING or DANGER shows its own short advice** above its name (mob A in
> DANGER *Ferma i danni*, mob B in WARNING *Rallenta* at the same time); SAFE mobs show none. This replaces *one plate
> at a time* above and the proposed answer of Q82; M15.7 builds it.
>
> **The plates replicate the addon** (SPEC-00 D55, [Q65](../specs/SPEC-09-risks-open-questions.md)): the same states,
> colours, icons and rules as the threat list, for the unknown too. A plate never shows what the threat list would
> not show for the same reading.

| Step | Model | Effort |
|---|---|---|
| M15.1 Specification of the threat on the plates | Opus | high |
| M15.2 The player's threat per plate and the wider tank detection | Opus | high |
| M15.3 Badge, percentage and trend on the plate | Sonnet | high |
| M15.4 Health coloured by threat risk and the compact badge | Sonnet | medium |
| M15.5 The short advice above the name | Sonnet | high |
| M15.6 In-game checklist M15 | Sonnet | low |
| M15.R Release preparation `v0.15.0` | Sonnet | medium |
| M15.7 One advice per plate (added 2026-12-06) | Sonnet | high |

**Switch.** `platethreat` (new in M15.2), only with `plates`; **off** until M15.R. Off, the plates are those of
`v0.14.0` and nothing more is read. M15.7 has **no switch of its own**: it lands whole in one step, under
`platethreat` (on since `v0.15.0`) and the setting *Advice above the name*, and goes out with the first release the
owner asks for after it (SPEC-00 D63).

### M15.1 — Specification of the threat on the plates
- Branch: `step/m15-1-spec`
- Spec: SPEC-10; SPEC-03 §2; SPEC-04 §2, §8; SPEC-07 §1, §8; SPEC-01 §8.3; ADR 0003, 0004, 0019
- Scope: SPEC-10 *Threat on the plates*: which reads feed a plate (the monitor's records for the monitored mob, the
  tracker's rows for the mobs it follows, and one read of `player` on the other nameplate units, within one budget and
  never twice, MT-03); the state of the plate from the rules of SPEC-03 §2 for the player's role, in `values` and in
  *state only*; the trend and the time to pull only where SPEC-07 §8 allows them; every *unknown* with its reason; the
  **wider tank detection** (the raid's main tank assignment and the game's *effectively a tank* answer next to the
  assigned role, each with its dump entry and its secrecy, changing the monitor's designated tanks in one place); the
  rules of the badge, the right text and the compact form; the health colour option; the **short forms** of every
  Coach rule (a table: rule, short text in English and Italian, at most three words) and the rule that picks the one
  plate that shows the advice; the highlight of the plate the Coach strip speaks about; settings, budget, tests per
  step.
- Done when:
  - [x] Every Coach rule has its short form or the reason it has none; every state of SPEC-03 §2 has its plate form
    in `values`, *state only* and *none*; the read budget with 40 plates is written; `check_docs.py` passes.
- Real client: none (specification).
- *Done (2026-12-03)*: SPEC-10 §15 (PT-01–PT-10). The data live in the core (`Data/PlateThreat.lua`, no frames; the
  wider tank detection in `Core/Compat.lua` and `Data/ThreatScanner.lua`; the Coach's short forms), the drawing in the
  module (a new `UI/PlateThreat.lua`); without the module the core reads nothing for the plates. Sources: the monitor's
  records for the monitored mob, the tracker's rows for its mobs, one read of `player` (two for a tank holding it) on
  every other plate, 20 per tick at 2 Hz, only in combat; the pre-aggro reads only out of combat, so the two never
  share a second. A plate takes no mouse, so an unknown shows `?` and a short reason at the right. Short forms for
  T1–T6, T8, D1–D4, D6, D7; none for T7, D5 (reassurances), T9 (another unit's threat) and A1. Proposed answers
  [SPEC-09 Q80–Q83](../specs/SPEC-09-risks-open-questions.md) (the tank's margin on the plate, the cost and the
  monitor reading with the window closed, the advice only from the strip, who is a tank without a role).
  Updates: SPEC-01 §8.2, SPEC-02 §3.18, SPEC-03 §2.1, SPEC-04 §2.3, SPEC-07 §9.7, ADR 0019.

### M15.2 — The player's threat per plate and the wider tank detection
- Branch: `step/m15-2-plate-threat`
- Depends on: M15.1, M14.5
- Spec: SPEC-10; SPEC-01 §8.3; ADR 0019
- Scope (all in the core, `AzerothThreatwarden/`): the `platethreat` switch (off); `Data/PlateThreat.lua` (no
  frames): for each enemy entry of `Data/Plates.lua` the mob's key, the source (monitor, tracker, own read) and the
  player's state, reason, number and change of SPEC-10 §15.2–§15.4, read through `Compat.Threat.Read` only for its own
  plates, marked by `UNIT_THREAT_LIST_UPDATE` and read by a budgeted tick (§15.9); a consumer of the Scanner while
  active; nothing without the module; `PLATE_THREAT_CHANGED` on the Bus; the rules of `Data/ThreatState.lua` as one
  function (`ThreatState.Judge`); the wider tank detection (`Compat.Unit.MainTank`, `Unit.EffectiveTank`,
  `Data/ThreatScanner.lua`, §15.10); the lines of `/atw debug` (*Nameplates*, *Threat scanner*).
- Done when:
  - [x] Every scripted answer (values, state only, secret, `nil`, error, the unit gone) gives the state or the reason
    of SPEC-10; no mob is read twice in a tick; the long test with 40 plates stays within the budget; with the switch
    off nothing is read.
- Tests: `test_plate_threat.lua`, `Tests/long/test_plate_budget.lua`; additions to `test_compat.lua`,
  `test_threat_state.lua`, `test_scanner.lua`, `test_multi_mob.lua`, `test_plates_module.lua` (the core without the
  module reads nothing), `test_features.lua`, `test_diagnostics.lua`.
- Real client: P2, P3, P5 on nameplate units; the tank detection on each tank class; the cost in a raid.
- *Done (2026-12-03)*: the switch `platethreat` (off, only with `plates`: `Features.PlateThreat()`);
  `Data/PlateThreat.lua` (no frame): a slot per `nameplateN` with the mob's key (GUID, or the monitored mob by
  comparison, else `unmatched` and counted), the source (monitor, tracker when its read is fresh, own read), the state
  and reason, the holder mark, the number (percent, or the tank's margin) and the change as data, a dwell per plate;
  own reads 20 per tick at 2 Hz (marked, DANGER, then in turn; a secret one again after 5 s), `PLATE_THREAT_CHANGED`,
  a line in *Nameplates*. `ThreatState.Judge` (the monitor's tests unchanged). `Compat.Unit.MainTank`,
  `Unit.EffectiveTank`; the scanner makes a tank of a unit without a role from them (`rec.roleBy`, the aura again every
  5 s in combat, `PLAYER_ROLES_ASSIGNED`), with a line in *Threat scanner*. The long test measured one second with 40
  plates at 124 440 instructions and 0 bytes (budget 220 000 and 48). Nothing is drawn: M15.3.

### M15.3 — Badge, percentage and trend on the plate
- Branch: `step/m15-3-plate-badge`
- Depends on: M15.2
- Spec: SPEC-10; ui-style; SPEC-03 §3
- Scope (in the module, `AzerothThreatwarden_Plateswarden/`: a new `UI/PlateThreat.lua` after `UI/PlateParts.lua`,
  and `UI/Plates.lua`; in the core `Plates.MODULE_API` 2 and the `PLATE_WHY_*` keys): on each plate the state pill of
  the threat list at the left of the classification icon, and at the right the holder mark, the scaled percentage (the
  margin for a tank holding the mob, Q80) and the change, an arrow or the predicted time (`~4 s`, with its prediction
  mark), only where SPEC-10 §15.4 allows it; *state only* shows the pill alone; UNKNOWN shows the grey pill with `?`
  and the short reason at the right (a plate takes no mouse: no tooltip); nothing out of combat, before the first read
  or on a unit that has no threat list; the accessibility palettes and the marks setting apply.
- Done when:
  - [x] The plate and the threat list show the same state, colour, icon and word for the same record; a predicted
    value carries its mark; nothing invented is shown in any mode.
- Tests: `test_plate_badge.lua` (with the module loaded); additions to `test_theme.lua`, `test_marks.lua`,
  `test_ui_texts.lua`, `test_plates_module.lua`, `test_plate_frame.lua` (the cost of a second with the threat parts).
- Real client: a pull of several mobs as tank, healer and DPS; the plate against the threat list.
- *Done (2026-12-03)*: `AzerothThreatwarden_Plateswarden/UI/PlateThreat.lua` (`ns.PlateBadges`; the pill is the
  threat list's `Widgets.StateBadge`), called by `UI/Plates.lua` at a plate taken or given back, a theme, palette or
  marks change and `PLATE_THREAT_CHANGED`; `Plates.MODULE_API` 2; `PLATE_WHY_*`. *state only* has no number and no
  change, and keeps the holder mark (the table of SPEC-10 §15.3). `BADGE_MAX` raised from 84 to 92: the Italian
  *SCONOSCIUTO* in the badge font does not fit in 84 (SPEC-10 §15.5). Preview `plates-threat`. One second with 40
  plates and their threat measured about 431 000 instructions and 0 bytes (budget 660 000 and 48). Not tried in the
  game.

### M15.4 — Health coloured by threat risk and the compact badge
- Branch: `step/m15-4-plate-colour`
- Depends on: M15.3
- Spec: SPEC-10; SPEC-03 §5
- Scope: the settings *Colour health by threat risk* (`settings.plates.riskColour`; off: red, yellow, grey by
  reaction; on: the badge's state token in combat, the reaction colour without a badge) and *Compact badge*
  (`settings.plates.compact`, icon only); the classification icon follows the bar's colour in both. In the core:
  `Core/Config.lua`, the *Plateswarden* card in `UI/Settings.lua`, the locale keys; in the module:
  `UI/PlateParts.lua` (the colour) and `UI/PlateThreat.lua` (the compact badge); the wiki in both languages,
  previews.
- Done when:
  - [x] Each setting changes every plate at once; with the option on the bar and the pill never disagree.
- Tests: additions to `test_plate_parts.lua`, `test_plate_badge.lua`, `test_settings.lua`, `test_config.lua`.
- Real client: both options in a real pull, in the three palettes.
- *Done (2026-12-04)*: `settings.plates.riskColour` and `compact` (both off, no new schema); two switches with a note
  in the *Plateswarden* card, only with `platethreat`. `UI/PlateParts.lua` paints the bar and the classification icon
  with the badge's state token (a readable *tapped* stays grey, a secret one goes to the game with that colour);
  `UI/PlateThreat.lua` draws the compact badge (a 14 square, the icon alone); `UI/Plates.lua` tells both. The owner
  confirmed on 2026-12-04 that the bar stays red by default and that the option stays, off. Preview
  `plates-threat-options`. Not tried in the game.

### M15.5 — The short advice above the name
- Branch: `step/m15-5-plate-advice`
- Depends on: M15.3
- Spec: SPEC-10; SPEC-04 §2, §8
- Scope: the short form of the Coach's current rule above the name of **one** plate (the plate of the mob the tip
  speaks about, SPEC-10 §15.7), in the colour of that plate's badge, with the same rules, priorities and cooldowns as
  the strip; the `coach` icon marks the plate the strip speaks about (alone for T7, D5, T9). In the core:
  `Data/CoachRules.lua` (`SHORT`), `Data/Coach.lua` (`tip.about`), the locale keys `COACH_SHORT_*` in `enUS` and
  `itIT`, the setting `settings.plates.advice` and its control; in the module: the advice line in `UI/PlateThreat.lua`;
  the wording test on the short forms (*may*, *probably* where they interpret; no ability named before M16).
- Done when:
  - [x] At most one plate shows an advice at a time; it is the short form of what the strip says; it goes with the
    rule that made it; turning the Coach off removes it (the Coach has no mute, SPEC-04 §1.5).
- Tests: `test_plate_advice.lua` (with the module loaded); additions to `test_coach.lua`, `test_coach_wording.lua`,
  `test_locales.lua`, `test_settings.lua`, `test_config.lua`.
- Real client: the advice in real fights: is it on the right mob, and readable among many plates?
- *Done (2026-12-04)*: `CoachRules.SHORT` and `COACH_SHORT_*` (their arguments in `KEYS`, none); `tip.about` in
  `Data/Coach.lua` (T8 its mob, D6 the highest counted mob, false for A1; a change of mob is said at once);
  `Data/PlateThreat.lua` puts `advice` on that one plate (§15.8 places the choice in the core) and says it with
  `PLATE_THREAT_CHANGED`; the line is drawn by `UI/PlateThreat.lua`; `settings.plates.advice` (on, no new schema) with
  its switch in the card, only with `platethreat`. An alert holding the strip and a demo tip are noted in SPEC-10 §15.7.
  *Ti sta addosso* replaces the four-word Italian healer form ([SPEC-09 Q84](../specs/SPEC-09-risks-open-questions.md)).
  One second with 40 plates, their threat and an advice measured about 434 000 instructions and 0 bytes (budget 660 000
  and 48). Preview `plates-advice`. Not tried in the game.

### M15.6 — In-game checklist M15
- Branch: `step/m15-6-checklist`
- Depends on: M15.4, M15.5
- Spec: SPEC-08 §4
- Scope: `docs/checklists/M15.md` (every *Real client* line of M15.2–M15.5, per role); the checklists index.
- Done when:
  - [x] `M15.md` covers every *Real client* line of M15.2–M15.5.
- Real client: the checklist is for the owner to run.
- *Done (2026-12-04)*: [docs/checklists/M15.md](../checklists/M15.md), by role, with a table of where each *Real client*
  line is checked, and the checklists index. Docs only. Nobody has run it.

### M15.R — Release preparation `v0.15.0`
- Branch: `chore/release-v0.15.0`
- Depends on: M15.6 and the tag `v0.14.0`
- Spec: SPEC-08 §6; ADR 0014; `docs/RELEASING.md`
- Scope: the `platethreat` switch on, `SHIPPED_ON`; changelog promoted to `0.15.0`; READMEs, wiki and CurseForge
  draft status; the dry run (with `--long`), then the tag `v0.15.0` and its GitHub Release, on the owner's word.
- Done when:
  - [x] The switch is on, the checks and the dry run are green, and the tag `v0.15.0` and its GitHub Release exist.
- *Done (2026-12-04)*: on the owner's word, `plates` and `platethreat` on (SPEC-09 Q89), changelog promoted, manual
  updated; the tag follows the merge of this change. Not verified in the game.

### M15.7 — One advice per plate
- Branch: `step/m15-7-advice-per-plate`
- Depends on: M15.5, M16.4 (the tool on the plate)
- Spec: SPEC-10 §15.7 (the owner's decision of 2026-12-06) and PT-08; SPEC-04 §2.2–§2.3, §9.6, §10.5; SPEC-03 §2;
  SPEC-00 D61; SPEC-09 Q82, Q99
- Scope: replace *one advice on the plate of the mob the strip speaks about* with **one advice per plate**. In the core
  (`AzerothThreatwarden/`): a pure per-plate judgment (`CoachRules.JudgePlate` or the like, no frames, no allocation)
  that runs the rules of SPEC-04 §2.2 for the player's role (SPEC-03 §2.1, the designated tanks of SPEC-10 §15.10) on
  the record `Data/PlateThreat.lua` already holds for each plate (state, reason, holder, `s`, trend and time only where
  PT-05 allows them), only for plates with a **WARNING or DANGER** badge; a rule that needs data the plate's source
  lacks does not fire there (D3 and T4 without an admitted trend or time, T1 without a known holder); the **short
  forms** per rule as today (`CoachRules.SHORT`, `COACH_SHORT_*`, no new words); **priorities and cooldowns per plate**
  (COA-03 on each plate: a rule with a cooldown that leaves a plate does not come back on that plate before it), kept
  in the plate's reused slot and reset with its `mobKey` or a new fight; the **plate of the mob the strip speaks
  about** keeps the strip's tip and the `coach` mark, and from SAFE follows Q99 (the predictions D3, T4, T8); the
  role-signal rules (T8, T9, D6, D7) stay strip-only; the **class-aware tool of M16 per plate** where that plate's rule
  allows a kind (SPEC-04 §9.2), the same tool allowed on several plates with the game's cooldown; the `advice` and
  `tool` fields of each plate filled by the judgment and told with `PLATE_THREAT_CHANGED` only when they change; a
  line in `/atw debug` (*Nameplates*: plates with an advice). In the module
  (`AzerothThreatwarden_Plateswarden/UI/PlateThreat.lua`): the advice line drawn on every plate that has one (today it
  is drawn on one). The **Coach strip is unchanged** (its one tip, `tip.about`, its alerts); the Coach off, *Advice
  above the name* off or the demo remove every plate advice as today. The manual (*Plateswarden* and *Threat Coach*,
  both languages) and a preview with several plates advising at once.
- Done when:
  - [x] With mob A in DANGER and mob B in WARNING (as a DPS) A shows *Stop damage* and B *Ease off* at the same time,
    whatever the strip says; a SAFE plate shows nothing except the strip's mob under Q99; a tank sees *Take it back* on
    each mob a non-tank holds and *Margin shrinking* on each mob with a WARNING margin.
  - [x] A rule never fires on a plate whose source lacks its data; cooldowns hold per plate; the strip shows the same
    tip as before for the same data; with the Coach off nothing is drawn.
  - [x] One second with 40 plates, each with an advice and a tool, stays within the budget of SPEC-10 §15.9 (660 000
    instructions and 48 bytes in the mock client).
- Tests: `test_plate_advice.lua` (several plates at once, per role and per source; the cooldown per plate; Q99; the
  tool per plate; the switch and the settings off); additions to `test_coach.lua` (the per-plate judgment against the
  strip's for the same record), `test_coach_strip.lua` (unchanged), `test_plate_threat.lua`, `test_plate_frame.lua`
  and `Tests/long/test_plate_budget.lua` (the cost with an advice on every plate), `test_diagnostics.lua`.
- Real client: a pull of several mobs as DPS, healer and tank: does each mob in WARNING or DANGER show its own advice,
  and are many advices readable together? (a line for `docs/checklists/M15.md`).
- *Done (2026-12-06)*: `CoachRules.JudgePlate` (with `NewState`, `NewCandidate`, `PlateIdle`, `SafeAdvice`) asks the
  strip's own rules, in order of priority, on a context that `Data/PlateThreat.lua` makes from the plate's record (reused
  tables, nothing allocated); no signal rule (T8, T9, D6, D7) and no A1; a rule whose data the source lacks simply does
  not hold (D3 and T4 need a trend and a time: the monitor's and the tracker's plates; T1 and T6 need a known holder).
  COA-03 per plate lives in the slot (`ps.rule`, `ps.left`, `ps.waiting`) and restarts with the mob and the fight. Each
  slot has `advice`, `tool` (positive: the strip's tool; negative: the tool of the plate's rule) and `adviceRule`; the
  plate of the strip's mob takes the strip's tip, from SAFE only a prediction or the mark alone (Q99,
  `CoachRules.SafeAdvice`). `Coach.PlateTool` chooses one tool per rule, shared by its plates; a `protect` (T3, T5) needs
  the unit and has no tool on a plate ([Q104](../specs/SPEC-09-risks-open-questions.md), proposed answer applied);
  `AbilityBook.WatchAlso` keeps those tools checked with the readiness events. A plate read by itself is judged again
  only when what it shows changes or a rule waits for its cooldown. The view draws the line on every plate that has
  one and hands the game's cooldown to every line with a tool; the *Advice above the name* note says *on each plate in
  Warning or Danger*. `/atw debug`: *advice: 2 (D2 1, D4 1)*. Cost: one second with 40 plates, each judged, costs the
  data module 157 000 instructions (of 220 000) and 0 bytes; with an advice and a tool drawn on every plate 463 000 (of
  660 000) and 0 bytes. Tests: `test_plate_advice.lua` rewritten (several plates at once by role and source, cooldown and
  priority per plate, Q99, the strip's own judgment equal to the plate's, the tool per plate, switches and settings),
  additions to `test_coach.lua`, `test_plate_threat.lua`, `test_plate_frame.lua`, `test_ability_book.lua`,
  `test_diagnostics.lua` and `Tests/long/test_plate_budget.lua`: 2994 tests in 73 files, 3084 in 86 files with `--long`, all passing. Preview `plates-advice` redrawn; manual and
  checklist updated. Not tried in the game.
