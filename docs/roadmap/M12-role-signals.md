# M12 — Adaptive class and role signals

**Goal:** signals that adapt to the player's role, built only from what the addon reads: the tank warned about
damage dealers approaching fast on any mob, the healer about threat spread over several mobs, and a *threat drop seen
in the samples* labelled **hypothesis**. Class or ability events (a resisted taunt, a resisted threat drop, threat
redirection) are checked for feasibility and stay out unless the game and the owner allow them. The owner's idea **B**
of 2026-11-27, planned on 2026-11-29
([issue 87](https://github.com/Finland6738/azeroth-threatwarden/issues/87), [SPEC-09 Q39, Q42](../specs/SPEC-09-risks-open-questions.md)).

**Exit criterion:** each role gets only its signals, each signal says on which data it rests and with which category,
a hypothesis is worded *probably* and never as a cause or an alert, and no class or ability is named beyond the
owner's *lower ranks*; released as `v0.12.0` after `v0.11.0`.

*State (2026-12-02): M12.1–M12.5 done and the switch on in `v0.12.0` (M12.R). Not verified in the game: the checklist [M12](../checklists/M12.md) is the owner's.*

> **Before `v1.0.0` since 2026-12-01** ([SPEC-09 Q55](../specs/SPEC-09-risks-open-questions.md); first planned after it, owner's decision of 2026-11-29, [ADR 0014](../adr/0014-one-version-per-milestone-and-feature-switches.md)
> update). Built behind the switch `rolesignals`; M12.R (2026-12-02) turned it **on** and tagged `v0.12.0`, after
> `v0.11.0`.
>
> **What exists and what cannot be read.** The tank's *fast-approaching damage dealer* is Coach T4 (SPEC-04 §2.2); a
> melee / ranged split is not needed (the scaled percentage puts the pull at 100 %); the thresholds are configurable
> (82 / 91, Q7). A resisted taunt, a resisted threat drop, threat redirection or a specific ability's threat drop need
> the **combat log**: `CombatLogGetCurrentEventInfo` is absent from the Forever API dump; `C_CombatLogSecure` and
> `C_CombatLogInternal` are, by their names, for the game's own interface, and `C_CombatLog.IsCombatLogRestricted`
> hints at a restriction (probe P7, [SPEC-09 R3](../specs/SPEC-09-risks-open-questions.md)).
> `UNIT_SPELLCAST_SUCCEEDED` gives a spell ID for group units (P7), but recognising abilities would name them, which
> COA-04 and the owner's answer to Q11 forbid except for the generic *lower ranks*. M12 does not cross that line on
> its own ([SPEC-09 Q42](../specs/SPEC-09-risks-open-questions.md)); the role profiles (M8.2) choose which signals a
> role sees.

| Step | Model | Effort |
|---|---|---|
| M12.1 Specification and feasibility of role signals | Opus | high |
| M12.2 Threat drop seen in the samples and signal keys | Opus | high |
| M12.3 Role-adaptive signals in the Coach | Sonnet | high |
| M12.4 *Signals* card, presets and manual | Sonnet | medium |
| M12.5 In-game checklist M12 | Sonnet | low |
| M12.R Release preparation `v0.12.0` (waits for `v0.11.0`) | Sonnet | medium |

**Switch.** `rolesignals` (new in M12.2) stays **off** until M12.R. Off, the Coach, the alerts and the reports are as
in `v0.11.0`; no drop is computed and only the keys of SPEC-02 §3.16 exist, with their defaults (no new schema, SPEC-09 Q54).

### M12.1 — Specification and feasibility of role signals
- Branch: `step/m12-1-spec`
- Spec: SPEC-04 §2 (every rule), §2.4 (WR-01–WR-07), §2.5, §7; SPEC-03 §2.5; SPEC-07 §1, §4, §8 (M11); SPEC-05 §1.4,
  §3.2; SPEC-08 §1 (P6, P7); SPEC-00 §3 (no class advice, no combat log replacement); SPEC-09 R3, R9, Q11, Q42; ADR
  0003, 0004, 0020; the API dump (consulted, never copied)
- Scope: a new SPEC-04 §8 *Role signals (M12)*: a **feasibility table** for every signal of idea B (fast-approaching
  damage dealer on the monitored mob and on other mobs, healer threat on several mobs, threat drop seen in the samples,
  resisted taunt, resisted threat drop, threat redirection, specific abilities), each with the API or event it would
  need, its presence in the dump, the probe question, the category and the verdict (*built*, *built as hypothesis*,
  *waits for P7 and the owner*, *not feasible*); the **threat drop** (a fall of the scaled percentage, or of the raw
  threat where readable, between readings close in time, with no gap, no change of holder or mob; thresholds and
  minimum spacing; worded *probably*, Coach strip and report only, never an alert, WR-02); the role signals per role
  and how the profiles carry them; the wording test's new rules; what changes in the report (a drop is a calculated
  fact, its reading a hypothesis); the switch, keys, tests per step and what waits for the game; SPEC-09 Q42 detailed;
  the steps below detailed.
- Done when:
  - [x] Every signal of idea B has a verdict with its reason and its source in the dump or the probe; nothing that
    needs the combat log or names an ability is planned for building; the drop's rule leaves no gap or holder change
    counted as a drop; `check_docs.py` passes.
- Real client: none (specification).
- *Done (2026-12-01)*: [SPEC-04 §8](../specs/SPEC-04-alerts-coach.md#8-segnali-di-ruolo-m12) (RS-01–RS-08, WR-08–WR-12)
  and [SPEC-02 §3.16](../specs/SPEC-02-data-model-storage.md#316-le-chiavi-dei-segnali-di-ruolo-m12). Verdicts: B1
  fast-approaching damage dealer on the monitored mob *built* (T4, since v0.3.0), B2 on another mob *built* (new T8,
  with `multitarget` and `timetopull`), B3 healer on several mobs *built* (new D6), B4 threat drop *built as
  hypothesis* (new D7 and T9, `Data/ThreatDrop.lua`, a calculated fact in the report); B5 resisted taunt, B6 resisted
  threat drop, B8 specific abilities *wait for P7 and the owner* (the combat log is unreadable, and casts or auras would
  mean recognising abilities); B7 redirected threat *not feasible* (its amount cannot be told apart). No new alert, no
  new API, no list of spell IDs. **No new account schema**: the three keys `settings.signals.*` are plain new keys
  (SPEC-02 §3.4 point 7), unlike this plan's first wording. SPEC-09 Q42 detailed, new Q53 (the drop's rule, the
  report) and Q54 (signals per role, keys, presets); SPEC-00 D42–D44; SPEC-01 the switch; R17 updated.

### M12.2 — Threat drop seen in the samples and signal keys
- Branch: `step/m12-2-threat-drop`
- Depends on: M12.1
- Spec: SPEC-04 §8.2, §8.4, §8.7–§8.10; SPEC-02 §3.16; SPEC-05 §3.2; ADR 0003, 0005, 0020
- Scope:
  - the `rolesignals` switch (off) in `Core/Features.lua` and `test_features.lua`;
  - `Core/Config.lua`: the keys of SPEC-02 §3.16, whole (`Config.SIGNALS_DEFAULTS`, their rules, the three keys in
    `Config.PROFILE_KEYS` with the group `signals` in `PROFILE_GROUPS`, `true` in the three `PRESETS`); **no new
    schema** (account stays 9), nothing saved changes;
  - behind the switch, `Data/ThreatDrop.lua` (no frames, arrays made with the row, no allocation per update): the drop
    rule of SPEC-04 §8.4 on the monitor's rows at `THREAT_UPDATED`, the forms `raw` and `scaled`, the rejections
    (`holder-rose`, `both-fell`, gap, stale, holder, mob, settle, again, state, secret), `ThreatDrop.RULES` (25 points
    from 50 %, 1 s, share 0.25, settle 3 s, again 3 s, show 5 s), `ThreatDrop.Last(unitKey)` and the Bus event
    `THREAT_DROP(unitKey, mobKey, kind)` (keys only);
  - in `Data/Report.lua`, through the `Report.Walk` hooks, the drops of the recorded rows as calculated facts (the
    full step of the timeline as `span`, always `scaled`), with *Not available*, *Insufficient data*, lower bounds and
    *No drop recorded*;
  - the *Signals* section of `/atw debug` (`Core/Diagnostics.lua`);
  - the offline cost against the monitor's tick with the switch off (at most +3 %).
- Done when:
  - [x] Scripted fights give the drops of SPEC-04 §8.4 in both forms and nothing at a gap, a stale reading, a holder or
    mob change, *state only*, `none`, a secret value, the holder's row, a unit leaving the list, before `settle` or
    within `again`; loading data of schemas 9 and 8 adds the keys and keeps every saved choice; with the switch off
    nothing is computed or registered and the report is as in `v0.11.0`.
- Tests: `test_threat_drop.lua`; additions to `test_config.lua`, `test_report.lua`, `test_features.lua`,
  `test_diagnostics.lua`, `test_profiles.lua`, `test_api_boundary.lua`.
- Real client: whether a real threat drop shows in the readings at 5 Hz, and how often a reading gap looks like one
  (P6, P10); whether raw threat is readable, so that the `raw` form exists (P2, P3).
- *Done (2026-12-01)*: the `rolesignals` switch (off); `settings.signals.*` in the settings and in every profile, on in
  the three presets, with no new schema (loads of schema 9 and 8 data keep every choice). `Data/ThreatDrop.lua`: rings
  of 16 per row holding only readings from 50 % up, the series' peak as a pre-filter, both forms, every refusal counted
  in the *Signals* section (added by the module at login, as *Clutter*), `ThreatDrop.Last`, `THREAT_DROP`. The report
  gets `report.drops` through two new hooks of its walk (`hooks.event`, `hooks.row`) and the timeline's segment rule;
  its row and words in the Reports tab are M12.4. Offline cost +2.2 % of the monitor's tick (149 300 → 152 600
  instructions at 40 units and 5 Hz), no allocation per update. 2359 quick tests, 2442 with `--long`.

### M12.3 — Role-adaptive signals in the Coach
- Branch: `step/m12-3-coach-signals`
- Depends on: M12.2
- Spec: SPEC-04 §2.2–§2.5, §8.5, §8.6
- Scope: behind the switch:
  - the rules **T8** `tank-overtake-mob` (prio 55, predicted, `signals.otherMob`, only with `multitarget` and
    `timetopull`, a mob the player holds), **T9** `tank-drop` (prio 20, drops from Warning up of another unit on the
    tank's mob), **D6** `spread` (healer, prio 65, Warning or above on at least 2 mobs, only with `multitarget`) and
    **D7** `drop` (dps and healer, prio 20, the player's own drop) in `Data/CoachRules.lua` (`TANK`, `OTHER`, `KEYS`)
    and `Data/Coach.lua` (the keys, `THREAT_DROP`, the tracker's entries), with the forms `raw` (calculated) and
    `scaled` (hypothesis);
  - the role from the Coach (SPEC-04 §2.1), never the profile;
  - the four new codes `E`–`H` in `Session.RULE_CODE`, so the `H` events of the recorder keep working;
  - the locale keys of SPEC-04 §8.5 in `enUS` and `itIT`;
  - the strip: no confidence pill and *hypothesis* in the tooltip for a hypothesis;
  - the wording test extended with WR-08–WR-12.
- Done when:
  - [x] Each role sees only its signals; a hypothesis never takes the place of a fact or a prediction and never raises
    an alert; every new text passes the wording test in both languages; with `timetopull` off T8 never fires, without
    `multitarget` D6 never fires; with the switch off the Coach is as in `v0.11.0`.
- Tests: additions to `test_coach.lua`, `test_coach_wording.lua`, `test_coach_strip.lua`, `test_alerts.lua`,
  `test_recorder.lua`; `Tests/long/test_alerts_raid.lua` with the signals on.
- Real client: the signals in a real party for each role; whether they help or distract (the owner's judgement).
- *Done (2026-12-01)*: T8, T9, D6 and D7 in `Data/CoachRules.lua` (a `signal` key each; `Coach.SignalOn` asks the
  switch and the setting, so with the switch off they are never asked and `/atw debug` does not list them), their
  context filled once per evaluation by `Data/Coach.lua` (T8 and D6 from the tracker's entries, T9 and D7 from
  `ThreatDrop.Recent` / `RecentOther`, listened at `THREAT_DROP`); `Session.RULE_CODE` `E`–`H`; the 12 keys of SPEC-04
  §8.5 in both languages with `CAT_HYPOTHESIS` and `STRIP_BASIS_ONLY`; the strip shows no pill and no predict icon for
  a hypothesis and *Basis: hypothesis* in its tooltip. WR-08–WR-12 in `test_coach_wording.lua`. `ThreatDrop.shown`
  counts the shows. The Coach listens to `THREAT_DROP` only with the switch on. No new Q. 2412 quick tests, 2496 with
  `--long`.

### M12.4 — *Signals* card, presets and manual
- Branch: `step/m12-4-signals-card`
- Depends on: M12.3
- Spec: SPEC-04 §8.3, §8.7–§8.9; SPEC-07 §4.2
- Scope: behind the switch:
  - the *Signals* card in `UI/Settings.lua` after *Alerts* (three switches with the role each serves, saved into the
    active profile; the note about what cannot be detected; *Needs the Dungeon Focus* / *Needs Time-to-Pull*);
  - the presets of `tank`, `healer`, `damager` shown and reset by the *Profile* card;
  - the report's drop lines in `UI/Reports.lua`;
  - the invented drop in `Data/Demo.lua`, so the demo shows D7;
  - the wiki pages *Alerts and Coach*, *Settings*, *Combat Reports* and a section *Role signals* with every signal of
    idea B, its verdict and why (both languages), the SPEC-07 §4.2 table with the new keys;
  - previews of the card and of a hypothesis tip.
- Done when:
  - [x] Every option changes what M12.3 shows; the manual lists every signal of idea B with its verdict; the texts fit
    at the minimum size in both languages.
- Tests: additions to `test_settings.lua`, `test_reports.lua`, `test_ui_texts.lua`, `test_profiles.lua`,
  `test_demo.lua`.
- Real client: the card's texts with the real fonts in both languages.
- *Done (2026-12-02)*: the *Signals* card (`buildSignals`, `refreshSignals` in `UI/Settings.lua`) after *Alerts*, only with
  `rolesignals`, `alerts` and `coach` on: three switches saved into the active profile, *Needs the Dungeon Focus* /
  *Needs Time-to-Pull*, inactive with the Coach off, the note; the presets and *Reset to preset* needed no new control
  (M12.2 keys). The report gets one **Percentage drops** row in the *Fight* card and in each unit's card (`words.drops`,
  at most 6 lines, calculated, never *probably*), outside `SESSION_ROWS` and `UNIT_CELLS`. The demo's player falls from 97 %
  to 58 % at 20 s, so the strip shows D7 (form `raw`, a fact). Wiki *Alerts and Coach* (new section *Role signals* with the
  verdict of every idea-B signal), *Settings*, *Combat Reports* in both languages; SPEC-07 §4.2 table; previews
  `settings-signals` and `coach-hypothesis`. New Q56. Counts at the end of the step in the changelog and the pull request.

### M12.5 — In-game checklist M12
- Branch: `step/m12-5-checklist`
- Depends on: M12.4
- Spec: SPEC-08 §4; SPEC-04 §8.11
- Scope: `docs/checklists/M12.md`: switch `rolesignals` on in the installed copy while it is off, with a backup; the
  probe checks P2, P3, P5, P6, P7 (only for Q42), P9, P10 it depends on; a drop provoked on purpose in a party; each
  role's signals; every *Real client* line of M12.2–M12.4; a table linking each line to its section; the checklists
  index.
- Done when:
  - [x] `M12.md` covers every *Real client* line of M12.2–M12.4.
- Real client: the checklist is for the owner to run.
- *Done (2026-12-02)*: `docs/checklists/M12.md` (10 sections: install with the switch on and a backup, demo and card,
  probe P2, P3, P5, P6, P7 for Q42, P9, P10, a drop provoked in a party, each role, dungeon and raid, cost, language,
  switched off, defaults Q42, Q53, Q54, Q56, and a table linking every *Real client* line); the checklists index.

### M12.R — Release preparation `v0.12.0`
- Branch: `chore/release-v0.12.0`
- Depends on: M12.5 **and the tag `v0.11.0`** (until it exists the coordinator skips this step)
- Spec: SPEC-08 §6; ADR 0014 (update of 2026-11-29); `docs/RELEASING.md`
- Scope: the `rolesignals` switch on, `SHIPPED_ON`; the M12 entries of the changelog promoted to `0.12.0`; READMEs, wiki
  and CurseForge draft status; the dry run (with `--long`), then the tag `v0.12.0` (standing approval) and its GitHub
  Release; CurseForge only if set up (Q6).
- Done when:
  - [x] The switch is on; changelog promoted, status updated; the checks are green (quick and long); the dry run is
    green, and the tag `v0.12.0` and its GitHub Release exist.
- *Done (2026-12-02)*: `rolesignals` on in `Core/Features.lua` and in `Tests/test_features.lua`; the changelog section
  `0.12.0` (the M11 entries stay in *Unreleased*: `timetopull` is still off); READMEs, wiki, CurseForge draft and the
  M12 checklist say *on from `v0.12.0`*. The dry run was skipped by the owner's order (2026-12-02);
  [`v0.12.0`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v0.12.0) is published (tag on `f569b79`);
  CurseForge skipped by the workflow (not set up, Q6). Not verified in the game.
