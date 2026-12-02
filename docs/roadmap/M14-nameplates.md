# M14 — Nameplates: the plate itself

**Goal:** Threatwarden draws its **own enemy nameplates** in place of the game's: a health bar, the name, the level,
the classification icon, the raid marker, the target highlight and a cast bar, simple and minimal, ready to carry the
threat information of M15. In the interface the feature is called **Plateswarden** (the owner's name, SPEC-00 D54).
The owner's request of 2026-12-02
([SPEC-09 Q60](../specs/SPEC-09-risks-open-questions.md); ADR [0023](../adr/0023-own-enemy-nameplates-replace-the-games.md),
[0024](../adr/0024-secret-values-may-be-handed-to-display-widgets-unread.md),
[0025](../adr/0025-nameplate-techniques-are-learned-from-other-addons-and-rewritten.md)).

**Exit criterion:** with the game's enemy nameplates on, every enemy has a Threatwarden plate that follows it, shows
its health and casts without reading a secret value, can be clicked as the game's, and causes no blocked action or
taint; with another nameplate addon loaded Threatwarden draws none and says why.

*State (2026-12-02): planned. Nothing is built yet.*

> **Decided by the owner (2026-12-02).** Own plates, not an overlay on other addons; enemies only (friendly plates stay
> the game's); the health bar is **red** for a hostile unit and **yellow** for a neutral one by default; the
> classification icon is the ecosystem's (Azeroth Accord): `dragon` raid boss, `skull` world or dungeon boss, `star`
> elite, `eye` rare, `crown` rare elite, in the colour of the bar, **half over the left edge of the bar** on a dark
> disc; the addon never writes a CVar (the player turns the enemy nameplates on with the game's key); health and cast
> values go to the bar widgets unread; with Plater or ThreatPlates loaded the plates do not start. The way a plate is
> created and filled follows what ThreatPlates and Plater do on this client, **rewritten** in this architecture: no
> code of theirs is copied.
>
> **Order with M13.** M13.3 (the count of hostile nameplates) reads the nameplate units through the layer of M14.3, so
> M14.1–M14.3 come before M13.3; `v0.13.0` is still released before `v0.14.0`.

| Step | Model | Effort |
|---|---|---|
| M14.1 Specification of the nameplates and probe question P14 | Opus | high |
| M14.2 Probe check P14: nameplate units and the game's plate frames | Opus | high |
| M14.3 The nameplate layer: Compat and the plate registry | Opus | high |
| M14.4 The plate frame: created, anchored, the game's plate hidden | Opus | high |
| M14.5 The parts: health, name, level, classification, marker, target | Sonnet | high |
| M14.6 The cast bar | Opus | high |
| M14.7 The *Plateswarden* card, the manual and the previews | Sonnet | medium |
| M14.8 In-game checklist M14 | Sonnet | low |
| M14.R Release preparation `v0.14.0` | Sonnet | medium |

**Switch.** `plates` (new in M14.3) stays **off** until M14.R. Off, no nameplate event is registered, no frame is made
and the game's plates are never touched.

### M14.1 — Specification of the nameplates and probe question P14
- Branch: `step/m14-1-spec`
- Spec: SPEC-00 §3–§5, D47–D53; SPEC-01 §8; SPEC-07 §1.2, §9; SPEC-08 §1; ui-style; ADR 0003, 0021, 0023–0025; the API
  dump (consulted, never copied); the installed ThreatPlates and Plater, **read for their technique only**
- Scope: a new `docs/specs/SPEC-10-nameplates.md` (Italian) and its row in the specs index: what is read for a plate
  and its category (reaction, classification, name, level, health, cast, marker, target), each with its dump entry and
  what happens when the answer is secret, missing or forbidden; the life of a plate (`NAME_PLATE_CREATED`,
  `NAME_PLATE_UNIT_ADDED`, `_REMOVED`, the forbidden variants left to the game); how the game's own unit frame is hidden
  and put back without taint, and the watch that keeps it hidden; the click area; the rules NP-01… (enemies only; never
  a CVar written; the personal plate, friendly units and widget-only plates left to the game; nothing in the demo that
  looks like a real mob); the classification rule (`dragon` in a raid instance for a boss, `skull` for a world boss or
  a boss in a dungeon, `star`, `eye`, `crown` from the game's answer, never a guess); the layout in points (badge slot
  at the left, the icon on its disc across the left edge, the bar, the slot at the right, the name and the advice line
  above); the reaction tokens of `UI/Theme.lua` for every palette; the list of nameplate addons that stop the plates;
  settings and their defaults; the budget per frame with 40 plates; probe question **P14** in SPEC-08 §1 (secrecy of
  health, name, GUID, classification, reaction and `UnitIsBossMob` on nameplate units in the open world, a dungeon and
  a raid; whether the game's plate frame is protected; taint after hiding it); the update of SPEC-07 §9.8 so that the
  pre-aggro count of M13.3 reads the registry of M14.3 and registers no nameplate event of its own; modules, events
  and tests per step; mockups of the plate in the three themes.
- Done when:
  - [ ] Every part of the plate has its source, category and its *unknown* form; every decision of Q60 is a rule with
    a number; P14 is written; M14.2–M14.7 are detailed; `check_docs.py` passes.
- Real client: none (specification).

### M14.2 — Probe check P14: nameplate units and the game's plate frames
- Branch: `step/m14-2-probe-p14`
- Depends on: M14.1
- Spec: SPEC-08 §1 (P14), PRB-01–PRB-06; `docs/spike/README.md`
- Scope: P14 in `tools/probe/AzTw_Probe/` (the answers of SPEC-08 §1 and their secrecy on nameplate units, in and out
  of combat; `IsProtected` and `IsForbidden` of the game's plate frames, read only; never a name or a GUID in the
  export), its stub in the registry, `tools/check_probe.py`, the probe guide and the results template.
- Done when:
  - [ ] The probe offers P14 offline with the context stamp and the export as P1–P13; it stays never distributed.
- Tests: the probe's own checks and its mock run.
- Real client: P14 itself, run by the owner with the probe.

### M14.3 — The nameplate layer: Compat and the plate registry
- Branch: `step/m14-3-plate-layer`
- Depends on: M14.1
- Spec: SPEC-10; SPEC-01 §8; ADR 0003, 0023
- Scope: the `plates` switch (off) in `Core/Features.lua`; in `Core/Compat.lua` the nameplate calls of SPEC-10 with
  their dump entries and the capability `plates` (frame lookup, the unit reads, the list of other nameplate addons
  loaded), secret answers as *not available*; `Data/Plates.lua` (no frames): the registry of the nameplate units now on
  screen (token, kind of unit, reaction, classification kind, in combat) kept from the three events, with
  `PLATE_ADDED`, `PLATE_REMOVED` and `PLATE_CHANGED` on the Bus (never a name or a secret value in an argument); the
  *Nameplates* section of `/atw debug`; nameplate units and frames in the mock client. M13.3 reads this registry.
- Done when:
  - [ ] Every answer of the mock (hostile, neutral, friendly, tapped, each classification, secret, missing, forbidden)
    gives the entry or the reason of SPEC-10; with the switch off nothing is registered; no `UI/` file calls the game.
- Tests: `test_plates.lua`; additions to `test_compat.lua`, `test_api_boundary.lua`, `test_features.lua`,
  `test_diagnostics.lua`, `test_mock_game.lua`.
- Real client: P14; the cost with 40 plates (P10).

### M14.4 — The plate frame: created, anchored, the game's plate hidden
- Branch: `step/m14-4-plate-frame`
- Depends on: M14.3
- Spec: SPEC-10; ADR 0023, 0025
- Scope: `UI/Plates.lua`: one frame of the addon per nameplate, a child of the game's nameplate frame, made at
  `PLATE_ADDED` from a pool and released at `PLATE_REMOVED`; the game's own unit frame hidden as SPEC-10 says (through
  `Core/Compat.lua` only, never in combat lockdown where the game forbids it) and shown again when the plates are
  turned off, for a friendly unit and at logout; the click area; scale and alpha that do not inherit the game's twice;
  no plate when another nameplate addon is loaded (a reason kept for the card of M14.7); the counters of blocked and
  forbidden actions in `Core/Diagnostics.lua`.
- Done when:
  - [ ] In the mock every touch of a game frame other than those SPEC-10 lists fails the test; a pooled game frame
    handed to another plate is hidden again; turning the plates off gives the game's plates back at once.
- Tests: `test_plate_frame.lua`; additions to `test_mock.lua` (the taint log), `test_diagnostics.lua`.
- Real client: no blocked action and no taint in a dungeon and a raid; the plate follows the mob; clicks select it.

### M14.5 — The parts: health, name, level, classification, marker, target
- Branch: `step/m14-5-plate-parts`
- Depends on: M14.4
- Spec: SPEC-10; ui-style; ADR 0024
- Scope: `UI/PlateParts.lua`: the health bar fed with values **never read** (ADR 0024), in the reaction token (hostile,
  neutral, tapped, unknown) of `UI/Theme.lua`, new for every palette; the name and the level (a secret name stays the
  game's text, never compared); the classification icon on its dark disc across the left edge of the bar, in the bar's
  colour, with the `dragon` icon ported from Azeroth Accord into `tools/make_media.py` (ADR 0012); the raid marker in
  its own colours; the highlight of the target; the empty slots of M15 (badge, right text, advice line).
- Done when:
  - [ ] No health, name or marker value is compared, stored or printed (the mock's secret values fail the test if
    they are); every classification of SPEC-10 shows its icon or none; the three palettes pass the contrast test.
- Tests: `test_plate_parts.lua`; additions to `test_theme.lua`, `test_assets.lua`, `test_ui_texts.lua`.
- Real client: the bar matches the game's health; boss, elite and rare icons on real mobs; the marker; many plates.

### M14.6 — The cast bar
- Branch: `step/m14-6-plate-cast`
- Depends on: M14.5
- Spec: SPEC-10; ADR 0024
- Scope: the cast bar of a plate: the spell cast events of nameplate units through `Core/Compat.lua`, the duration
  handed to the bar unread, the spell's name and icon from the game, *not interruptible* shown only when the game says
  so in a readable way (otherwise no mark, never a guess); `PLATE_CAST_STARTED` and `PLATE_CAST_ENDED` on the Bus for
  M17 (no spell data in the arguments).
- Done when:
  - [ ] Casts, channels, interrupts and a unit removed while casting leave no bar behind; a secret duration or flag is
    never compared; with the setting off no cast event is registered.
- Tests: `test_plate_cast.lua`; additions to `test_compat.lua`, `test_mock_game.lua`.
- Real client: casts and channels of real mobs, interrupted casts, the bar's timing against the game's.

### M14.7 — The *Plateswarden* card, the manual and the previews
- Branch: `step/m14-7-plates-card`
- Depends on: M14.6
- Spec: SPEC-10; SPEC-03 §5; SPEC-02 (schema)
- Scope: the *Plateswarden* card in Settings (on or off, the cast bar, the size, the level, the note *Turn the enemy
  nameplates on with the game's key*, the reason when another nameplate addon stopped them), the keys
  `settings.plates.*` with their migration; the command `/atw pw`; the locale keys in `enUS` and `itIT`; the wiki
  page *Plateswarden* and the *Limits and Compatibility* page in both languages; the credits of the techniques on the About
  page (ADR 0025); previews.
- Done when:
  - [ ] Every setting changes the plates at once and survives `/reload`; with the switch off the card is not there.
- Tests: additions to `test_settings.lua`, `test_config.lua`, `test_commands.lua`, `test_about.lua`, `test_ui_texts.lua`.
- Real client: the card in both languages; the settings on real plates.

### M14.8 — In-game checklist M14
- Branch: `step/m14-8-checklist`
- Depends on: M14.7
- Spec: SPEC-08 §4
- Scope: `docs/checklists/M14.md` (the switch on in the installed copy while it is off; P14 of the probe; every
  *Real client* line of M14.3–M14.7; the taint log; with and without another nameplate addon); the checklists index.
- Done when:
  - [ ] `M14.md` covers every *Real client* line of M14.3–M14.7.
- Real client: the checklist is for the owner to run.

### M14.R — Release preparation `v0.14.0`
- Branch: `chore/release-v0.14.0`
- Depends on: M14.8, the previous release and **the answer of P14**
- Spec: SPEC-08 §6; ADR 0014; `docs/RELEASING.md`
- Scope: the `plates` switch on, `SHIPPED_ON`; the M14 entries of the changelog promoted to `0.14.0`; READMEs, wiki
  and CurseForge draft status; the dry run (with `--long`), then the tag `v0.14.0` and its GitHub Release, on the
  owner's word as for the other releases.
- Done when:
  - [ ] The switch is on, the checks and the dry run are green, and the tag `v0.14.0` and its GitHub Release exist.
