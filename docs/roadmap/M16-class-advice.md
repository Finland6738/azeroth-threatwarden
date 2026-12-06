# M16 — Class-aware advice: the threat tools

**Goal:** in WARNING and DANGER the Coach suggests what **this character** can do about its threat: next to the
general advice (ease off, stop, bring the mob to the tank) it shows an ability the character **knows** that lowers or
drops threat, or, for a tank, one that takes the mob back. The owner's request of 2026-12-02
([SPEC-09 Q60](../specs/SPEC-09-risks-open-questions.md); [ADR 0003](../adr/0003-data-reliability-categories.md), update
of 2026-12-02).

**Exit criterion:** an ability is shown only if the game says the character knows it; whether it is ready is shown by
the game's own cooldown on its icon, or read only where the game allows it; nothing promises an effect; a class with
no known tool gets the general advice only.

*State (2026-12-04): M16.1 done (the specification, SPEC-04 §9; probe question P15 in SPEC-08 §1); M16.2 done (P15 in
the probe, not run in the game); M16.3 and M16.4 done offline (the table, the book, the tool in the Coach strip and on
the plate), behind `classadvice` (off); M16.5 done offline (card, manual, per-class list); M16.6 done (the checklist, not run);
M16.R done (`v0.16.0`, `classadvice` on, before the answer of P15).*

> **Decided by the owner (2026-12-02).** This reverses the rule that the Coach never names an ability (SPEC-09 Q11,
> Q42; ADR 0003 point 5): it may name an ability **the character knows**. Proposed and accepted: when the cooldown is
> secret the icon is shown with the game's own cooldown drawn on it, so the player sees whether it is ready and the
> addon reads nothing. The name and the icon come from the game by spell identifier, so they follow the client's
> language and rank; a wrong identifier in the table shows nothing, never a wrong advice.
>
> **What the dump says.** Present: the *is this spell known* calls, the spell cooldown calls with their duration
> object, and `C_Secrets.ShouldSpellCooldownBeSecret`. Absent: the combat log, so whether an ability **worked**
> (resisted, missed) is never known. Forever's classes drifted from Classic Era: the table is checked in the game,
> class by class (M16.5).

| Step | Model | Effort |
|---|---|---|
| M16.1 Specification and feasibility of class-aware advice | Opus | high |
| M16.2 Probe check P15: known spells and cooldowns | Opus | high |
| M16.3 The ability table and the ability book | Opus | medium |
| M16.4 The Coach shows a known threat tool | Sonnet | high |
| M16.5 The *Advice* card, the manual and the per-class check list | Sonnet | medium |
| M16.6 In-game checklist M16 | Sonnet | low |
| M16.R Release preparation `v0.16.0` | Sonnet | medium |

**Switch.** `classadvice` (new in M16.3) was **off** until M16.R and is **on** from `v0.16.0`. Off, the Coach names no ability, as in `v0.15.0`.

### M16.1 — Specification and feasibility of class-aware advice
- Branch: `step/m16-1-spec`
- Spec: SPEC-04 §2, §8; SPEC-00 §3–§4; SPEC-01 §8; SPEC-08 §1; ADR 0003 (update of 2026-12-02); SPEC-09 Q11, Q42, Q60
- Scope: SPEC-04 §9 *Class-aware advice (M16)*: a **feasibility table** (known spell, ready or not, usable, in range,
  the effect) with the call, its dump entry, its secrecy and the verdict; the **kinds** of threat tool (drops threat,
  lowers threat, takes the mob back, protects another) and which Coach rule may show which kind; the format of the
  table (class, kind, spell identifiers, never a name written by hand); the rules CA-01… (shown only if known; ready
  only when readable, otherwise the game's cooldown on the icon; worded *you can*, never *this will*; one ability at a
  time; never in the demo with a real class's spells); where it shows (the Coach strip and the advice line of the
  plate); probe question **P15** in SPEC-08 §1 (the answers and secrecy of the known and cooldown calls in and out of
  combat, in a dungeon and a raid, and whether the identifiers of the table exist on Forever); settings; tests per
  step; the updates of SPEC-00 §3 (non-goals) and of Q11 and Q42.
- Done when:
  - [x] Every kind of tool has its rules and its verdict; the first table lists every class with the source of each
    identifier; P15 is written; `check_docs.py` passes.
- Real client: none (specification).
- *Done (2026-12-04)*: SPEC-04 §9 (feasibility F1–F11 against the dump: known, ready, usable, in range are buildable
  where readable, the cooldown drawn by the game when secret, whether an ability worked **not feasible**; four kinds
  `drop`, `lower`, `taunt`, `protect` with the rules that may show each; the table format, never a name; the first
  table R1–R13 for every class, each identifier from Wowhead Classic, Mage and Warlock with none; rules CA-01–CA-13,
  WR-13–WR-15; strip and plate line; settings `settings.advice.*` without a new schema, SPEC-02 §3.19; tests per step).
  P15 in SPEC-08 §1; SPEC-01 §8.2 and §8.4 (`abilities`); SPEC-00 §3, Q11, Q42, R21 updated; new Q85–Q88.

### M16.2 — Probe check P15: known spells and cooldowns
- Branch: `step/m16-2-probe-p15`
- Depends on: M16.1
- Spec: SPEC-08 §1 (P15), PRB-01–PRB-06
- Scope: P15 in the probe addon, its stub, `tools/check_probe.py`, the guide and the results template.
- Done when:
  - [x] The probe offers P15 offline with the context stamp and the export as the other checks.
- Tests: the probe's own checks and its mock run.
- Real client: P15 itself, run by the owner on at least one character per role.
- *Done (offline, 2026-12-04): `Checks_Spells.lua` (in the TOC, probe version 16.2.0) with P15 as SPEC-08 §1 writes it,
  its own copy of the rows R1–R13 (codes and identifiers only). Read only: the six spell events from the login, with
  whether their spell id is one of the table; `/atwp run P15` reads the class, whether each of the 29 identifiers exists
  and its game name, and for the class's identifiers the five *known* calls, the lower ranks of a known one, the icon,
  the three cooldown predictions, the fields of `GetSpellCooldown` (kinds only), the cooldown object (`ready`,
  `not ready`, `secret`), `IsSpellUsable` with the stance or form number and `IsSpellInRange` on the target;
  `/atwp run P15 watch` reads once a second for 20 s, and after the first run also at `SPELL_UPDATE_COOLDOWN` (once a
  second at most). The swirl trial `/atwp run P15 draw` hands the cooldown object of a known tool to the probe's own
  `Cooldown` widget for 30 s (cleared at a reset and a loading screen) and the owner notes `swirl same|differs|none`.
  Proposes the verdict of SPEC-08 P15. P15 stub in the registry, usage line with `watch|draw`, P1's census at 98 APIs,
  `tools/check_probe.py` fails on a call that casts, uses, targets, changes a form or hooks, and on
  `SetCooldownFromDurationObject` outside the swirl section. Guide, P15 rows of the release checklist. Smoke-tested
  against the throwaway mock client (a rogue with lower ranks, every context, secret cooldown values and a secret
  object, a widget that refuses a secret object, secret *known* answers, `nil` cooldowns, nothing known, no identifier
  existing, a dead row, a mage, a secret class, missing APIs, a reset and a loading screen during the trial; no
  cooldown object saved, no player name). Not run in the game.*

### M16.3 — The ability table and the ability book
- Branch: `step/m16-3-ability-book`
- Depends on: M16.1
- Spec: SPEC-04 §9; SPEC-01 §8
- Scope: the `classadvice` switch (off); `Data/Abilities.lua` (the table of SPEC-04 §9, data only); in
  `Core/Compat.lua` the known and cooldown calls with their dump entries and the capability `abilities`;
  `Data/AbilityBook.lua` (no frames): for the player's class the known tools per kind, refreshed when the spells
  change, each with *ready*, *not ready* or *not readable*; the *Advice* section of `/atw debug`; spells and
  cooldowns in the mock client.
- Done when:
  - [x] An unknown, missing or secret answer never yields an ability; every class of the table has a test; with the
    switch off nothing is read.
- Tests: `test_abilities.lua`, `test_ability_book.lua`; additions to `test_compat.lua`, `test_api_boundary.lua`,
  `test_features.lua`, `test_mock_game.lua`.
- Real client: P15; the book on real characters.
- *Done (offline, 2026-12-04)*: switch `classadvice` (off). `Data/Abilities.lua`: R1–R13 of SPEC-04 §9.4, codes and
  identifiers only (the test reads the rows from the specification). `Core/Compat.lua`: seven entries of SPEC-01 §8.2
  (92 APIs), `Compat.Unit.ClassBase`, `Compat.Spell.Exists`, `Known` (`Spell.KNOWN`: `C_SpellBook.IsSpellKnown`, then
  `IsPlayerSpell`), `Name`, `Icon`, `Ready` (the duration object's `HasSecretValues`, `IsZero`, never kept), `Usable`,
  `InRange`, `FillCooldown` (the only hand-over of the object, for M16.4), the capability `abilities`.
  `Data/AbilityBook.lua`: the highest rank known per row, `For(kind)`, `Check`/`Watch` (ready, not ready, not readable;
  usable), rebuilt at the five events of F11 and the watched tool checked at the three readiness events, each at most
  once a second; `ABILITY_BOOK_CHANGED`; the *Advice* section of `/atw debug` (row codes and identifiers, never a name).
  Reads nothing with the switch, the Coach or `settings.advice.enabled` off. Mock client `Tests/mock/58_spells.lua`.
  Not run in the game.

### M16.4 — The Coach shows a known threat tool
- Branch: `step/m16-4-coach-tools`
- Depends on: M16.3, M15.5
- Spec: SPEC-04 §9; ADR 0003
- Scope: `Data/CoachRules.lua` and `Data/Coach.lua`: the rules of SPEC-04 §9 add the tool of the right kind to their
  message when the book has one; `UI/CoachStrip.lua` and the plate's advice line show its icon (with the game's
  cooldown on it) and its name from the game; the recorder keeps the rule and the kind, never a spell name; the
  wording test on the new sentences.
- Done when:
  - [x] No sentence promises an effect; an ability is never shown when the book says unknown; the general advice is
    unchanged when there is none.
- Tests: additions to `test_coach.lua`, `test_coach_strip.lua`, `test_coach_wording.lua`, `test_plate_advice.lua`,
  `test_recorder.lua`.
- Real client: each rule on a real character; the cooldown on the icon against the action bar.
- *Done (offline, 2026-12-04)*: the rules of SPEC-04 §9.2 carry their kinds; the Coach adds one tool after the rule
  (`tip.tool`), chosen at a change of the tip or of the book, never per update; icon, game cooldown and name in the
  strip and after the plate's short form (`Widgets.ToolIcon`, new Bus event `ABILITY_TOOL_CHECKED`); tooltip ending
  with *Whether it works cannot be known.*; the demo's invented tool; the `H` event keeps the kind (`d-l-t-p-`). Tests
  in `test_coach.lua`, `test_coach_strip.lua`, `test_coach_wording.lua`, `test_plate_advice.lua`,
  `test_recorder.lua` and the long raid. Not run in the game.

### M16.5 — The *Advice* card, the manual and the per-class check list
- Branch: `step/m16-5-advice-card`
- Depends on: M16.4
- Spec: SPEC-04 §9; SPEC-03 §5
- Scope: the *Advice* card in Settings (class-aware advice on or off, per kind), the keys with their migration and
  the role profiles; the locale keys; the wiki pages *Threat Coach* and *Limits and Compatibility* in both languages
  (what is known, what is never known: whether an ability worked); `docs/checklists/abilities.md`, the list to check
  the table class by class in the game.
- Done when:
  - [x] Every setting acts at once and survives `/reload`; the per-class list covers every row of the table.
- Tests: additions to `test_settings.lua`, `test_config.lua`, `test_profiles.lua`, `test_ui_texts.lua`.
- Real client: the card in both languages; the per-class list.
- *Done (offline, 2026-12-04)*: card *Advice* after *Signals* (on or off, the four kinds, the note, the book's status
  line); `settings.advice.*` in `Config.ADVICE_DEFAULTS` and the role profiles, no new schema; wiki *Alerts and Coach*,
  *Limits and Compatibility* and *Settings* in both languages; `docs/checklists/abilities.md` (a test keeps one entry
  per row R1–R13); preview `settings-advice`. Switch `classadvice` still off. Not run in the game.

### M16.6 — In-game checklist M16
- Branch: `step/m16-6-checklist`
- Depends on: M16.5
- Spec: SPEC-08 §4
- Scope: `docs/checklists/M16.md` (P15; every *Real client* line of M16.3–M16.5); the checklists index.
- Done when:
  - [x] `M16.md` covers every *Real client* line of M16.3–M16.5.
- Real client: the checklist is for the owner to run.
- *Done (2026-12-05)*: [docs/checklists/M16.md](../checklists/M16.md): the switch in the installed copy, P15, the book,
  each rule with a tool per role and class, the cooldown against the action bar, the card in both languages, Q85–Q88,
  and a table mapping every *Real client* line; the rows stay in `abilities.md`; added to the checklists index. Not run
  in the game.

### M16.R — Release preparation `v0.16.0`
- Branch: `chore/release-v0.16.0`
- Depends on: M16.6, the tag `v0.15.0` and **the answer of P15**
- Spec: SPEC-08 §6; ADR 0014; `docs/RELEASING.md`
- Scope: the `classadvice` switch on, `SHIPPED_ON`; changelog promoted to `0.16.0`; READMEs, wiki and CurseForge
  draft status; the dry run (with `--long`), then the tag `v0.16.0` and its GitHub Release, on the owner's word.
- Done when:
  - [x] The switch is on, the checks and the dry run are green, and the tag `v0.16.0` and its GitHub Release exist.
- *Done (2026-12-06)*: on the owner's word ("fai la release v0.16"), `classadvice` on before the answer of P15
  (SPEC-09 Q90), changelog promoted, manual updated; the tag follows the merge of this change. Not verified in the game.
