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

*State (2026-12-03): M14.1–M14.8 done (SPEC-10, probe P14, the registry, the plate frame, its parts, the cast bar,
the drawn plates in their own addon folder, the card, the command and the manual), all behind the `plates` switch.*

> **Decided by the owner (2026-12-02).** Own plates, not an overlay on other addons; enemies only (friendly plates stay
> the game's); the health bar is **red** for a hostile unit and **yellow** for a neutral one by default; the
> classification icon is the ecosystem's (Azeroth Accord): `dragon` raid boss, `skull` world or dungeon boss, `star`
> elite, `eye` rare, `crown` rare elite, in the colour of the bar, **half over the left edge of the bar** on a dark
> disc; the addon never writes a CVar (the player turns the enemy nameplates on with the game's key); health and cast
> values go to the bar widgets unread; with Plater or ThreatPlates loaded the plates do not start. The way a plate is
> created and filled follows what ThreatPlates and Plater do on this client, **rewritten** in this architecture: no
> code of theirs is copied.
>
> **Decided by the owner (2026-12-03).** The plates are **modular and can be unticked in the game's AddOns list**;
> when they are loaded, Settings still has a button to turn them off. The drawn plates are a second addon,
> `AzerothThreatwarden_Plateswarden` (name and title to confirm, SPEC-09 Q76); the registry, Compat, the theme, the
> strings and the settings stay in the core ([ADR 0026](../adr/0026-plateswarden-is-a-module-addon-the-player-can-untick.md)).
>
> **Order with M13.** M13.3 (the count of hostile nameplates) reads the nameplate units through the layer of M14.3, so
> M14.1–M14.3 come before M13.3; (2026-12-03: both came out together in `v0.14.0`; there is no `v0.13.0`.)

*Released (2026-12-03): in `v0.14.0` with the switch off ([SPEC-09 Q79](../specs/SPEC-09-risks-open-questions.md)).*

| Step | Model | Effort |
|---|---|---|
| M14.1 Specification of the nameplates and probe question P14 | Opus | high |
| M14.2 Probe check P14: nameplate units and the game's plate frames | Opus | high |
| M14.3 The nameplate layer: Compat and the plate registry | Opus | high |
| M14.4 The plate frame: created, anchored, the game's plate hidden | Opus | high |
| M14.5 The parts: health, name, level, classification, marker, target | Sonnet | high |
| M14.6 The cast bar | Opus | high |
| M14.6b Plateswarden as its own addon | Opus | high |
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
  - [x] Every part of the plate has its source, category and its *unknown* form; every decision of Q60 is a rule with
    a number; P14 is written; M14.2–M14.7 are detailed; `check_docs.py` passes.
- Real client: none (specification).
- *Done (2026-12-02):* [SPEC-10](../specs/SPEC-10-nameplates.md) §1–§14: rules NP-01–NP-16; who gets a plate (the
  kind questions in order, enemy players left to the game, Q67); every part with its dump entry, category and
  *unknown* form; the closed list of secret values handed to widgets (§3), with two secret yes-or-no answers handed to
  the game's colour choice as a proposal (Q70); the registry `Data/Plates.lua` with consumers `plates` and `preaggro`
  (nothing registered without a consumer) and the `PLATE_*` Bus events; the game's `UnitFrame` hidden with
  `SetAlpha(0)` and a guard, never moved (Q68); the classification rule; the layout in points; the reaction tokens per
  palette; the addons that stop the plates, ElvUI included (Q69); settings, on by default (Q71), and `/atw pw`; the
  budget of one second with 40 plates. SPEC-08 P14; SPEC-07 §9.4–§9.9 (M13.3 reads the registry); SPEC-01, ui-style
  §3.11, ADR 0023 and 0024 updated; previews of the plate in the three themes.

### M14.2 — Probe check P14: nameplate units and the game's plate frames
- Branch: `step/m14-2-probe-p14`
- Depends on: M14.1
- Spec: SPEC-08 §1 (P14), PRB-01–PRB-06; SPEC-10 §2, §5; `docs/spike/README.md`
- Scope: P14 in a new `tools/probe/AzTw_Probe/Checks_Plates.lua`: the read-only part (the kind questions of SPEC-10
  §2.1 and the parts of §2.2 on every nameplate unit, as kinds of answer, in and out of combat; the `C_Secrets`
  predictions; `GetNamePlateForUnit`, `IsProtected` and `IsForbidden` of the base frame and of its `UnitFrame`; the
  forbidden events counted; the target's plate frame), and the opt-in alpha trial `/atwp run P14 hide` (60 s, then
  undone; exactly SPEC-10 §5.1–§5.2: `SetAlpha(0)`, the guard's two hooks, `SetAlpha(1)`; blocked actions, guard
  returns, pooled frames, clicks that still select); its stub in the registry; `tools/check_probe.py` (no CVar; on a
  game frame only `SetAlpha` and the two hooks, and only inside the trial; never `SetParent`, `ClearAllPoints`,
  `SetPoint`, `Hide`, `Show`); the probe guide (how the owner turns on the game's taint log by hand) and the P14 row of
  `docs/checklists/release.md` §3. Never a name, GUID, health, spell name or duration value in the export.
- Done when:
  - [x] The probe offers P14 offline with the context stamp and the export as P1–P13, proposes the verdict of SPEC-08
    P14, and undoes the alpha trial on its own; it stays never distributed.
- Tests: the probe's own checks and its mock run (nameplate units of every kind, protected and forbidden frames,
  secret answers, the trial undone at `NAME_PLATE_UNIT_REMOVED` and at the end).
- Real client: P14 itself, run by the owner with the probe (open world, a dungeon with a boss, a raid if possible; the
  trial with a pull in the middle and the taint log on).
- *Done (offline, 2026-12-02): `Checks_Plates.lua` (in the TOC, probe version 14.2.0) with P14 as SPEC-08 §1 writes
  it. Read only, from the login: the plate events, the forbidden plate events (counted only), the frame and its
  `UnitFrame` at each `NAME_PLATE_UNIT_ADDED` and `NAME_PLATE_CREATED`, the target's plate at `PLAYER_TARGET_CHANGED`;
  with `/atwp watch on`, in and out of combat, each plate when it appears and once a second: the eight kind questions
  of SPEC-10 §2.1 and the kind of unit they make, the parts of §2.2 by kind (reaction, classification, `UnitIsBossMob`,
  level `-1`, marker with their value; never a name, GUID, health, spell name or duration), the five `C_Secrets`
  predictions, `GetNamePlateForUnit`, `IsForbidden` and both returns of `IsProtected` of the base frame and of its
  `UnitFrame` with the lockdown, and the plate size. `/atwp run P14` sweeps the 40 tokens and proposes the verdict.
  The trial `/atwp run P14 hide` (60 s, `/atwp run P14 stop` ends it; also undone at a reset and a loading screen)
  hides the `UnitFrame` of enemy plates with `SetAlpha(0)` and the guard's two hooks, once per frame, gives the alpha
  back at `NAME_PLATE_UNIT_REMOVED` and at the end, and counts calls, blocked actions blaming the probe, guard returns
  (game `SetAlpha`, `OnShow`, or an alpha found changed at the once-a-second check), leaks (more than 5 returns in
  10 s), pooled frames arriving hidden and clicks on a hidden plate; the owner notes the taint log with
  `/atwp note P14 taint none` (or `taint seen`). P14 stub in the registry, `/atwp run <id>` passes the rest of the line
  to the check, P1's census at 81 APIs, `tools/check_probe.py` keeps every frame write of P14 inside its trial section
  and fails on a CVar or a frame-moving call. Guide, P14 rows of the release checklist. Smoke-tested against the
  throwaway mock client (every kind of unit, secret answers, secret dungeon, no frames, forbidden `UnitFrame`, alpha
  blocked always or in combat only, game fades and leaks, taint noted, reset and loading screen mid-trial, watch off,
  secret payloads; only `SetAlpha(0/1)` and the two hooks reach a game frame, no field written, every frame back at
  alpha 1). Not run in the game.*

### M14.3 — The nameplate layer: Compat and the plate registry
- Branch: `step/m14-3-plate-layer`
- Depends on: M14.1
- Spec: SPEC-10 §2, §4.1–§4.2, §6, §9, §12; SPEC-01 §8; ADR 0003, 0023
- Scope: the `plates` switch (off) in `Core/Features.lua`; in `Core/Compat.lua` the questions of SPEC-10 §12 with
  their rows in SPEC-01 §8.2 (dump entries, probe P14; `Unit.Reaction`, `Unit.IsPlayer`, `Unit.PlayerControlled`,
  `Unit.IsTapDenied` are written here if M13.3 has not yet), the fills of §3 (written here, used from M14.4), the frame
  lookup, `OthersLoaded` with the list of §9, the capability `plates`, secret answers as *not available*;
  `Data/Plates.lua` (no frames): the entries of §4.1 kept from the events of §4.2, the kind questions in their order,
  the classification rule of §6, the consumers (`Plates.Want`: nothing registered without one; the display events only
  for `plates`), the sweep, `PLATE_ADDED`, `PLATE_REMOVED`, `PLATE_CHANGED`, `PLATE_UPDATE` on the Bus (never a name or
  a secret value in an argument), `Plates.Entry`, `Each`, `Count`; the *Nameplates* section of `/atw debug`; nameplate
  units and frames in the mock client, with secret values that fail on any use but a widget hand-over and a log of
  every touch on a game frame. M13.3 reads this registry as the consumer `preaggro`.
- Done when:
  - [x] Every answer of the mock (hostile, neutral, friendly, tapped, player, personal, widgets, object, each
    classification, boss in a raid and in a dungeon, secret, missing, forbidden) gives the entry or the reason of
    SPEC-10; with no consumer nothing is registered and nothing is read; the `preaggro` consumer registers no display
    event; no `UI/` file calls the game; no file of the addon names a function of NP-02.
- Tests: `test_plates.lua`; additions to `test_compat.lua`, `test_api_boundary.lua`, `test_features.lua`,
  `test_diagnostics.lua`, `test_mock_game.lua`.
- Real client: P14; the cost with 40 plates (P10).
- *Done (offline, 2026-12-02): the `plates` switch (off); `Data/Plates.lua` (no frame) with the kind questions of
  SPEC-10 §2.1 in order, the colour, the classification of §6, the consumers (`plates` refused while the switch is
  off, `preaggro` without display events), the sweep, the events of §4.2 and `PLATE_ADDED/REMOVED/CHANGED/UPDATE`
  (a token and words only), `Entry`/`Each`/`Count`, the *Nameplates* section of `/atw debug`; in `Core/Compat.lua`
  14 new API rows (SPEC-01 §8.2), the questions (reaction, player, player-controlled, tapped, widgets, object,
  level, boss, marker), `Plates.FrameFor`/`TargetFrame`/`GameUnitFrame` (read only), `OthersLoaded`, the six
  hand-overs of §3, the capability `plates` with the new state `off`. The mock client's `Tests/mock/57_nameplates.lua`:
  plate frames from a pool (forbidden ones too), answers secret/nil/failing per unit, strict widgets, the touch log.
  What the code fixed where SPEC-10 left room is in SPEC-10 §12 (*Fatto in M14.3*). Not verified in game.*

### M14.4 — The plate frame: created, anchored, the game's plate hidden
- Branch: `step/m14-4-plate-frame`
- Depends on: M14.3
- Spec: SPEC-10 §4.3–§4.4, §5, §11, §12; ADR 0023, 0025
- Scope: `UI/Plates.lua`: one frame of the addon per game plate frame, a child of the base plate frame (never of the
  `UnitFrame`), made at `NAME_PLATE_CREATED` or at the first `PLATE_ADDED` of an older frame, kept in a weak table and
  reused with the game's pool; the game's `UnitFrame` hidden with `SetAlpha(0)` and given back with `SetAlpha(1)`
  through `Core/Compat.lua` only, with the guard of §5.2 (two hooks added once per frame, a re-entry flag, counted),
  the retry when the `UnitFrame` is not there yet, the *leak* rule of §5.3, and the fallback to the game's plate when
  P14 says the alpha cannot be set in combat; no mouse; scale and alpha inherited once; turning the plates on and off
  (§4.4) gives the game's plates back at once, also in combat and at `PLAYER_LOGOUT`; no plate when an addon of §9 is
  loaded (the reason kept for the card of M14.7); the counters of §12 and of blocked and forbidden actions in
  `Core/Diagnostics.lua`; the offline measure of §11. Its header says the technique comes from ThreatPlates and Plater
  (ADR 0025).
- Done when:
  - [x] In the mock every touch of a game frame other than those SPEC-10 lists fails the test; a pooled game frame
    handed to another plate is hidden again for an enemy and given back for a friend; the guard puts the alpha back
    and does nothing once the plates are off; turning the plates off gives the game's plates back at once; one second
    with 40 plates stays within the budget of §11.
- Tests: `test_plate_frame.lua`; additions to `test_mock.lua` (the log of touches), `test_diagnostics.lua`.
- Real client: no blocked action and no taint in a dungeon and a raid; the plate follows the mob; clicks select it; no
  game plate shows through.
- *Done (offline, 2026-12-02): `UI/Plates.lua` (`ns.PlateFrames`): one frame per game plate frame, child of the base
  frame, centred, no mouse, weak table, reused with the pool; the game's `UnitFrame` hidden and given back only by
  `Compat.Plates.HideGameFrame`/`ShowGameFrame` (`SetAlpha(0/1)`, the guard `hooksecurefunc(…, "SetAlpha")` and
  `HookScript("OnShow")` once per frame, a re-entry flag, `Compat.Plates.onGuard`), the retry at the next frame and at
  each `PLATE_UPDATE`, the *leak* rule (`Plates.LEAK` returns in `Plates.LEAK_WINDOW` s), the fallback of §5.3
  (`Compat.Plates.alphaInCombat`, turned off by a blocked action naming the addon in combat), on/off of §4.4 (setting
  `account.settings.plates.enabled`, missing = on; the size `account.settings.plates.size` as our scale), at
  `PLAYER_LOGOUT`, and an addon of §9 at login or at a later `ADDON_LOADED`. New API row `plates.Hook`
  (`hooksecurefunc`, 81 rows); `Core/Diagnostics.lua` counts blocked and forbidden actions for the overlay and the
  plates (`WatchActions(on, who)`, `OnAction`); the view's lines in the *Nameplates* section of `/atw debug`. The mock
  client's touch log, game-side actions, blocked alpha and quiet mode are tested in `test_mock_game.lua` (where the
  nameplate mock lives since M14.3). The measure of §11: 147 000 instructions and 2 bytes per second with 40 plates;
  turning on with 40 plates 298 000, over one tick, so §11 gives it two (the registry's sweep asks 12 questions per
  unit; one `UnitExists` per token less in the sweep). What the code fixed is in SPEC-10 §12 (*Fatto in M14.4*). Not
  verified in game.*

### M14.5 — The parts: health, name, level, classification, marker, target
- Branch: `step/m14-5-plate-parts`
- Depends on: M14.4
- Spec: SPEC-10 §2.2, §3, §6, §7, §8; ui-style §3.11, §4.3, §4.4; ADR 0024
- Scope: `UI/PlateParts.lua`: the health bar filled by `Compat.Plates.FillHealth` (values **never read**, ADR 0024)
  in the reaction token (hostile, neutral, tapped, unknown with the dashed outline; tapped handed to the game's colour
  choice when secret, Q70); the name by `FillName` (`PLATE_NAME_UNKNOWN` when it has no answer); the level (`??` for
  `-1`, none when secret); the classification icon on its dark disc across the left edge, in the bar's colour, no disc
  without an icon; the raid marker (none when secret); the target's line from `Compat.Plates.TargetFrame()` without
  `UnitIsUnit`; the empty places of M15 (badge, right text, advice line), not drawn; the fonts `PlateName` and
  `PlateLevel` with their outline and halo; the tokens of SPEC-10 §8 in `UI/Theme.lua` for every palette; the `dragon`
  icon ported from Azeroth Accord into `tools/make_media.py` with its provenance line (ADR 0012).
- Done when:
  - [x] No health, name, tapped or marker value is compared, stored or printed (the mock's secret values fail the test
    if they are); every part shows its *unknown* form of SPEC-10 §2.2; every classification of SPEC-10 §6 shows its
    icon or none; the three palettes pass the contrast test of SPEC-10 §8.
- Tests: `test_plate_parts.lua`; additions to `test_theme.lua`, `test_assets.lua`, `test_ui_texts.lua`.
- Real client: the bar matches the game's health; boss, elite and rare icons on real mobs; the marker; the target's
  line; many plates at once.
- *Done (offline, 2026-12-03): `UI/PlateParts.lua` (the health bar through `Compat.Plates.FillHealth`, the reaction
  tokens with the dashed contour and the game's choice for a secret *tapped*, the name with `PLATE_NAME_UNKNOWN`, the
  level, the classification icon on its disc, the raid marker, the target's line, the unknown forms; the places of M15
  as measures only), `Theme.PLATE_PALETTES`, the fonts `PlateName`/`PlateLevel` with a halo of `bg` copies, the
  `dragon` icon of Accord in `tools/make_media.py`; `FillName` fills the halo copies too; the registry reports a
  reaction that changes under a secret *tapped*. One second of 40 plates now measures 368 000 instructions (budget two
  ticks, Q74) and 0 bytes; turning on 435 000. Open choices Q72–Q74. What the code fixed is in SPEC-10 §12 (*Fatto in
  M14.5*). Not verified in game.*

### M14.6 — The cast bar
- Branch: `step/m14-6-plate-cast`
- Depends on: M14.5
- Spec: SPEC-10 §2.2 (cast), §3, §4.2, §7.1; ADR 0024
- Scope: the cast bar of a plate: the spell cast events of SPEC-10 §2.2 registered by the registry only with
  `plates.cast` on; `FillCast` (the duration object handed to `SetTimerDuration`, growing for a cast and shrinking for
  a channel, no `OnUpdate`), `FillSpell` (the spell's name and icon from the game), `FillLock` (*not interruptible*:
  read when readable, handed to `SetAlphaFromBoolean` and `SetVertexColorFromBoolean` when secret, Q70; no mark when
  `nil`, never a guess); `PLATE_CAST_STARTED(unit, kind)` and `PLATE_CAST_ENDED(unit, kind, why)` on the Bus for M17
  (no spell data in the arguments).
- Done when:
  - [x] Casts, channels, delays, interrupts, failures and a unit removed or a frame reused while casting leave no bar
    behind; a secret duration or flag is never compared; with the setting off no cast event is registered.
- Tests: `test_plate_cast.lua`; additions to `test_compat.lua`, `test_mock_game.lua`.
- Real client: casts and channels of real mobs, interrupted casts, the bar's timing against the game's, the lock on a
  cast that cannot be interrupted.
- *Done (offline, 2026-12-03): the registry keeps `cast` (`cast`, `channel` or nil) in an enemy's entry and registers
  the ten cast events of SPEC-10 §2.2 only with the display events and while the view wants them
  (`Plates.WantCasts`, from `account.settings.plates.cast`, a missing key on); a cast already going when a plate
  appears is asked once (`Compat.Plates.Casting`); `PLATE_CAST_STARTED(unit, kind)` and `PLATE_CAST_ENDED(unit, kind,
  why)`, the first event that ends a cast giving the why (Q75); `PLATE_UPDATE` with `cast` (delayed, channel updated)
  and `lock`. `UI/PlateParts.lua` draws the bar under the target's line: `FillSpell` (name with its halo, icon; no
  answer, no bar), `FillCast` (the duration object to `SetTimerDuration`, no `OnUpdate`; failing, no fill), `FillLock`
  (the `lock` icon and `plate-cast-locked`, or the game's choice when secret, none when nil); filled once per cast and
  cleared with the frame. `Compat.Plates.CastSecret` (new API row `secret.SpellCasting`, 82 rows) for `/atw debug`.
  The registry asks its questions through `Compat.OwnUnit` (its own tokens are not checked for secrecy again): one
  second of 40 plates, 10 of them casting, measures 396 000 instructions and 0 bytes, turning on 422 000 (two ticks). What the code fixed is in SPEC-10 §12 (*Fatto in M14.6*).
  Not verified in game.*

### M14.6b — Plateswarden as its own addon
- Branch: `step/m14-6b-plates-module`
- Depends on: M14.6
- Spec: SPEC-10 §4.4, §4.5, §10; SPEC-01 §3; ADR 0026
- Scope: the owner's decision of 2026-12-03: the drawn plates become a second addon folder next to the core,
  `AzerothThreatwarden_Plateswarden` (title *Azeroth Threatwarden: Plateswarden*, SPEC-09 Q76), with its own TOC (same
  Interface and version, `## Dependencies: AzerothThreatwarden`, no SavedVariables); `UI/Plates.lua` and
  `UI/PlateParts.lua` move there; the registry, Compat, the theme, the media, the strings and `settings.plates.*` stay
  in the core. A documented interface: the module joins the core's namespace once through the core's addon object
  (`JoinModule`, refused for an unknown folder, a second join or another version) and registers its view with the
  registry; without it the registry refuses the consumer `plates` and touches nothing. `/atw pw` answers (switch off:
  later version; module missing: how to enable it; loaded: on, off or stopped by another addon). The package carries
  both folders (`.pkgmeta`, `tools/check_package.py`, `tools/install_addon.py`, `tools/check_addon.py`, the harness).
- Done when:
  - [x] The core loads and works without the module (the pre-aggro registry included) and never touches the game's
    plates; the module joins, registers and does nothing with the switch off; on and off with the module loaded follow
    SPEC-10 §4.4; every plate test of M14.3–M14.6 passes from the new place; the package checks know both folders.
- Tests: `test_plates_module.lua`; additions to `test_init.lua`, `test_api_boundary.lua`, `test_diagnostics.lua`; the
  self-tests of `tools/check_addon.py` and `tools/check_package.py`.
- Real client: the module's line in the AddOns list; unticked, the core alone and `/atw pw`; ticked again after
  `/reload`; the core unticked (the module does not load).
- *Done (offline, 2026-12-03): `AzerothThreatwarden_Plateswarden/` with its TOC, `Module.lua` (the join),
  `UI/PlateParts.lua` and `UI/Plates.lua` moved; `Core/Init.lua` `JoinModule` with `ns.MODULES` and `ns.moduleState`;
  `Data/Plates.lua` `MODULE`, `MODULE_TITLE`, `MODULE_API`, `RegisterView`, `Module()`, the consumer `plates` refused
  without a view, *module loaded/missing/version* in `/atw debug`; `/atw pw` with its answer lines (`on`, `off` come
  in M14.7). The harness loads the module after the core's `ADDON_LOADED` with its own name and private table and
  can leave it out (`Mock.addons`); `.pkgmeta` moves the second folder, `tools/check_package.py` wants both top
  folders and the same version, `tools/check_addon.py` checks the module's TOC, files, keys, colours and media,
  `tools/install_addon.py` copies both. The module ships in every package, inert while the switch is off. ADR 0026,
  SPEC-10 §4.5 and *Fatto in M14.6b*, SPEC-01 §3, Q76; the Installation page (both languages). Not verified in game.*

### M14.7 — The *Plateswarden* card, the manual and the previews
- Branch: `step/m14-7-plates-card`
- Depends on: M14.6b
- Spec: SPEC-10 §4.5, §9, §10, §14; SPEC-03 §5; SPEC-02 §3 (keys); ADR 0026
- Scope: the *Plateswarden* card in Settings (the **on/off button** at the top, the owner's decision of 2026-12-03;
  *Cast bar*, *Size*, *Level*; with the module not loaded (`Plates.Module()` `missing` or `version`) the card shows
  instead the form *module not loaded* with the sentence of `/atw pw` (tick it in the AddOns list, then `/reload`)
  and keeps the settings saved; the note *Turn the enemy
  nameplates on with the game's key* and its form when `Compat.EnemyPlatesShown()` says they are off, the reason when
  another nameplate addon stopped them, the limits line); the keys `settings.plates.*` in `Config.PLATES_DEFAULTS`
  with their defaults (no new schema unless a value must be cleaned, SPEC-10 §10), not in the role profiles; the
  command `/atw pw` (`on`, `off` and on/off without an argument; the answer lines and the *module
  missing* form are M14.6b's); the locale keys of SPEC-10 §10 in `enUS` and `itIT`; the wiki page
  *Plateswarden* and the *Limits and Compatibility* page (the known limits of SPEC-10 §14) in both languages; the
  credits of the techniques on the About page (ADR 0025); the previews of the card, and the plate previews of M14.1
  redrawn from `UI/Theme.lua` instead of the values of SPEC-10 §8.
- Done when:
  - [x] Every setting changes the plates at once and survives `/reload`; with the switch off the card is not there and
    `/atw pw` says the feature comes in a later version; with the module unticked the card shows how to enable it.
- Tests: additions to `test_settings.lua`, `test_config.lua`, `test_commands.lua`, `test_about.lua`, `test_ui_texts.lua`.
- Real client: the card in both languages; the settings on real plates.
- *Done (offline, 2026-12-03): the card in Settings after *Heatmap* (on/off at the top, cast bar, size, level, the
  reason of another addon, the game's key note and its *off* form, the limits; without the module only how to enable
  it), `/atw pw` with `on`, `off` and the toggle (a bare command changes nothing while another addon stops the plates),
  `Config.PLATES_DEFAULTS` (no new schema), `Compat.EnemyPlatesShown` (83 API rows), the credits on the Info page, the
  wiki page *Plateswarden* in both languages and the previews. SPEC-10 §12 *Fatto in M14.7*. Not verified in game.*

### M14.8 — In-game checklist M14
- Branch: `step/m14-8-checklist`
- Depends on: M14.7
- Spec: SPEC-08 §4
- Scope: `docs/checklists/M14.md` (the switch on in the installed copy while it is off; P14 of the probe; every
  *Real client* line of M14.3–M14.7, M14.6b included (the module unticked and ticked again); the taint log; with and without another nameplate addon); the checklists index.
- Done when:
  - [x] `M14.md` covers every *Real client* line of M14.3–M14.7.
- Real client: the checklist is for the owner to run.
- *Done (2026-12-03):* [M14 checklist](../checklists/M14.md): both folders and the switch turned on in the installed
  copy, P14 and P10, the plates, parts and cast bar, the card and `/atw pw`, the module unticked, the taint log,
  Plater, ThreatPlates and ElvUI, Q67–Q77, and a table mapping each *Real client* line to its section. Not run yet.

### M14.R — Release preparation `v0.14.0`
- Branch: `chore/release-v0.14.0`
- Depends on: M14.8, the previous release and **the answer of P14**
- Spec: SPEC-08 §6; ADR 0014; `docs/RELEASING.md`
- Scope: the `plates` switch on, `SHIPPED_ON`; the M14 entries of the changelog promoted to `0.14.0`; READMEs, wiki
  and CurseForge draft status; the dry run (with `--long`), then the tag `v0.14.0` and its GitHub Release, on the
  owner's word as for the other releases.
- Done when:
  - [x] The switch is on, the checks and the dry run are green, and the tag `v0.14.0` and its GitHub Release exist.
- *Done (2026-12-03):* released inside **`v0.14.0`** (one release for M13 and M14, no `v0.13.0`; SPEC-09 Q79, ADR 0014
  update) with the `plates` switch **off**: no `SHIPPED_ON` change. Turning it on waits for the answer of P14 and the
  [M14 checklist](../checklists/M14.md), in a later version.
