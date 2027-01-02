# M18 — Call icons

**Goal:** on Threatwarden's plates every engaged enemy that **a non-tank has taken from the tank** shows a **call icon**
of the addon's own, different from the icons of the other loose mobs of the pull, with a **glossary** of short names
the group can say in voice chat (*kill the Flame*, *uccidete la Fiamma*). The icon comes **from the mob itself**, so
everyone who has Threatwarden sees the same icon on the same mob with **no messages between players**; it disappears
when the tank takes the mob back. The owner's request of 2026-12-06 (SPEC-00 D62).

**Exit criterion:** in a pull where two mobs get loose, two players with Threatwarden see the same two icons on the same
two mobs, different from each other, without any addon message; each icon goes away when a tank holds its mob again; a
mob whose identity or holder the client cannot read shows **no** icon, never a guessed one; no icon looks like a
game icon.

*State (2026-12-07): M18.1 done (the specification, SPEC-10 §16; probe question P17 in SPEC-08 §1; ADR 0027); M18.2
done (P17 in the probe, not run in the game); M18.3 done (the icons, their colours and the glossary); M18.4 done (the
loose mobs and the choice of the icon, behind the `callicons` switch, off); M18.5 done (the icon on the plates, in
the Dungeon Focus and in the monitor's header); M18.6 done (the two settings, the glossary card and the manual); M18.7
done (the in-game checklist, not run). M18.R done
(`v0.18.0`, `callicons` on, before the answer of P17). M18.8 done (2026-12-26: a retouch after `v1.0.0`, the tooltips in the
colours of the theme).*

> **Decided by the owner (2026-12-06).** Their words: «potremmo aggiungere anche delle icone creando un glossario così è
> più facile chiamare il target (le icone non devono essere icone già in uso nel gioco)» (*we could also add icons with
> a glossary, so calling the target is easier; the icons must not be icons already used in the game*). Their answers:
> the icon comes **from the mob itself**, so everyone with Threatwarden sees the same icon on the same mob, with no
> messages between players ([ADR 0001](../adr/0001-local-only-addon-no-network.md): no network, no addon messages); only
> **engaged enemies whose badge is DANGER because they lost the tank's aggro** (a non-tank has the aggro), each with an
> icon **different from the other loose mobs** of the pull; the icon **disappears when the tank takes the aggro back**;
> the icons are **our own art**, never icons already in the game (not the eight raid target markers), with a
> **glossary** of short names in English and Italian.
>
> **Proposed, waiting for the owner** ([SPEC-09 Q100–Q103](../specs/SPEC-09-risks-open-questions.md)): the icon follows
> the **mob's** fact (*a non-tank holds it*), the same for everyone, not each player's own badge (Q100); two loose mobs
> that fall on the same icon are told apart by a fixed rule, and a client that does not see one of them may differ
> (Q101); twelve icons and their names (Q102); no icon when no tank is known (Q103).
>
> **What the dump says** (`../WoW-Addons/docs/api.json`, interface 16001, build 70170; consulted on 2026-12-06, never
> copied, [ADR 0002](../adr/0002-wow-forever-target-and-api-dump.md)). `UnitGUID(unit)` takes a
> `UnitTokenPvPRestrictedForAddOns` and returns a *nilable* `WOWGUID`; `C_Secrets.ShouldUnitIdentityBeSecret(unit)`
> says whether identity queries (*name or GUID*) give secret values; `UnitCreatureID` and
> `C_CreatureInfo.GetCreatureID(guid)` give only the kind of creature, the same for every copy of a mob, so they cannot
> tell two loose mobs apart; `UnitIsUnit` and `C_Secrets.CanCompareUnitTokens` compare two tokens on one client only.
> A creature's GUID is assigned by the server and is the same on every client, which is what lets two clients pick the
> same icon without talking; whether it is readable on nameplate units in combat inside an instance the dump cannot
> say: that is probe question **P17**. Who holds a mob is known only where the plate's source reads it (the monitor and
> the tracker, SPEC-10 §15.2–§15.3), or when the player holds it.

| Step | Model | Effort |
|---|---|---|
| M18.1 Specification and feasibility of call icons | Opus | high |
| M18.2 Probe check P17: the mob's identity on the plates | Opus | high |
| M18.3 The icon set and the glossary | Sonnet | high |
| M18.4 Loose mobs and the icon choice | Opus | medium |
| M18.5 The icon on the plate and in the Dungeon Focus | Sonnet | high |
| M18.6 Settings, the glossary card and the manual | Sonnet | medium |
| M18.7 In-game checklist M18 | Sonnet | low |
| M18.R Release preparation `v0.18.0` | Sonnet | medium |
| M18.8 Tooltips in the colours of the theme (a retouch, after `v1.0.0`) | Opus | medium |
| M18.9 The cast bar says whether you can interrupt it (a retouch, after `v1.0.0`) | Opus | high |
| M18.14 Holding without being the tank is Danger; *Ward* for the tank (a retouch, after `v1.2.0`, out in `v1.3.0`) | Sonnet | high |
| M18.16 Name and surname of the players (a retouch, after `v1.3.0`) | Opus | medium |

**Switch.** `callicons` (new in M18.4), only with `plates` and `platethreat`; **off** until M18.R, **on** from `v0.18.0`. Off, the plates
are those of the release before and nothing more is read.

### M18.1 — Specification and feasibility of call icons
- Branch: `step/m18-1-spec`
- Depends on: M15.7
- Spec: SPEC-10 §15 (§15.2 the mob's key, §15.3 who holds it, §15.10 the designated tanks), §6 (classification icons);
  SPEC-07 §1 (the tracker), §1.3; SPEC-03 §1.2, §2.1; SPEC-08 §1; ui-style; ADR 0001, 0003, 0012, 0024; SPEC-00 D62;
  SPEC-09 Q100–Q103
- Scope: SPEC-10 §16 *Call icons (M18)*: a **feasibility table** with the call, its dump entry, its secrecy, the probe
  question, the category and the verdict for each part: the mob's identity on nameplate units (`UnitGUID`,
  `C_Secrets.ShouldUnitIdentityBeSecret`, `issecretvalue`; why `UnitCreatureID` and `GetCreatureID` cannot be used),
  who holds the mob and whether that unit is a designated tank, for each plate source (monitor, tracker, own read), and
  what *lost the tank's aggro* reads (a non-tank holds it; the player's own DANGER `aggro` and `lost-aggro` of SPEC-10
  §15.3 as special cases; Q100); **the choice of the icon**: a stable value of the mob taken from its GUID (the spawn
  part, written as a pure function with its test vectors), a fixed glossary order, the **collision rule** among the
  loose mobs a client knows (Q101) written down with the case of two clients that see different plates, counted in
  `/atw debug`; the icon kept for a mob while it stays loose, given back when a tank holds it (the dwell, if any,
  written with its reason), at the end of combat, when the plate goes; the **unknown** cases (identity secret or `nil`,
  holder not known, no designated tank, Q103) → no icon, with the reason in `/atw debug`; nothing on the Bus, in debug
  or in saved data but tokens, counts and glossary indexes (PT-09: never a GUID); where the icon shows (the plate: its
  place in the layout of §7 next to the name or the advice line, its size; the Dungeon Focus row of the mob; the
  monitor's header for the monitored mob) and where it never shows (the game's plates, other addons' plates, chat);
  **probe question P17** in SPEC-08 §1 (if the dump cannot settle it); the glossary's requirements for M18.3 (Q102:
  count, names in both languages, shapes that are not raid markers or classification icons, a colour each from
  `UI/Theme.lua`, never the only sign); settings; cost (one more field per plate, no read of its own); tests per step;
  a new ADR (*call icons are chosen from the mob's identity, never sent*), SPEC-00 §1 and §5, SPEC-01 (module, Bus
  event, switch, Compat rows).
- Done when:
  - [x] Every part has a verdict with its source; the collision rule and the unknown cases are written with an example;
    two clients with the same visible plates provably pick the same icons (a pure function of the GUIDs and the set
    of loose mobs); P17 is written or the dump settles it; `check_docs.py` passes.
- Real client: none (specification).
- *Done (2026-12-07)*: SPEC-10 §16 (rules CI-01–CI-11; the feasibility table: the GUID readable where the game allows
  it, P17; `UnitCreatureID` and `GetCreatureID` give only the kind of creature, `UnitIsUnit` only compares on one
  client; who holds the mob from the monitor and the tracker, from the player's own read only when the player holds
  it; *loose* is the mob's fact, Q100); the stable value from the GUID's spawn part (`CallIcons.Value`: hexadecimal
  modulo 65521, mixed by 40503; `Prefer` = value mod n + 1) with 12 test vectors; the two-pass collision rule
  (`Assign`) with the example of two clients that see different plates; the icon released at once to a tank, after
  `HOLD` = 2 s when the holder becomes unknown; the reasons for no icon (`no-identity`, `not-creature`, `form`,
  `holder-unknown`, `no-tank`, `pet`, `full`); the icon in its own 14-point row above the advice, in the Dungeon Focus
  and the monitor's header, never elsewhere; the glossary's requirements for M18.3; the keys
  `settings.plates.callIcons` and `callIconsWindow`; the Bus event `CALL_ICONS_CHANGED`; cost (no read of its own) and
  tests per step. Probe question P17 in SPEC-08 §1 (the dump cannot say when identity is secret on the plates).
  ADR 0027; SPEC-00 §1, §5 and D64; SPEC-01 (module, Bus event, switch, Compat rows); SPEC-02 §3.18; new owner questions
  Q107 (an icon may change while its mob stays loose, for the same icons everywhere) and Q108 (no icon on a mob a pet
  holds); Q100, Q101 and Q103 applied.

### M18.2 — Probe check P17: the mob's identity on the plates
- Branch: `step/m18-2-probe-p17`
- Depends on: M18.1
- Spec: SPEC-08 §1 (P17), PRB-01–PRB-06
- Scope: P17 in the probe addon (read only, nothing sent), its stub, `tools/check_probe.py`, the guide and the results
  template: on every `nameplateN` in combat, in the open world, a dungeon and a raid, whether `UnitGUID` answers, is
  `nil` or secret, and what `C_Secrets.ShouldUnitIdentityBeSecret` says; the **icon the rule of M18.1 would pick** for
  each mob (its glossary name, never the GUID), so two players running P17 in the same pull can compare their exports
  and say whether they match.
- Done when:
  - [x] The probe offers P17 offline with the context stamp and the export as the other checks; the export holds no
    GUID.
- Tests: the probe's own checks and its mock run.
- Real client: P17 itself, run by the owner with a second player in the same dungeon.
- *Done (offline, 2026-12-07): `Checks_Identity.lua` (in the TOC, probe version 18.2.0) with P17 as SPEC-08 §1 writes
  it. Read only, nothing sent, in three parts: with `/atwp watch on`, at each enemy plate that appears and every second
  in a fight (at most 8 readings a second), `ShouldUnitIdentityBeSecret` and the kind of the `UnitGUID` answer, with the
  type, the form (fields, spawn length, hexadecimal) and the npc number of a readable GUID and whether the prediction
  agreed; the GUID of each token kept in memory and compared until the token goes; the probe's own copy of
  `CallIcons.Value`, `Prefer` and `Assign` (PRIME 65521, MIX 40503, the 12 icons of the Q102 proposal) giving the
  preferred icon of each mob, counted per pull, and at `/atwp run P17` the rule of the clash on the enemy plates in
  combat, saved as sorted pairs *npc number, index and name of the icon*. Notes `pair <letter>` (labels the last run)
  and `pair <letter> same|differs`. Proposes the verdict of SPEC-08 P17. The GUID lives only between the
  `guid: begin` and `guid: end` lines, which never save, log, count, print or return it; `tools/check_probe.py`
  checks that, and that `UnitGUID` and any `guid` name stay inside and nothing sends a message. P17 stub in the
  registry; P1's census unchanged (108 APIs: P17 uses none that is not listed). Guide and the P17 row of the release
  checklist. Smoke-tested against the throwaway mock client: the vectors of SPEC-10 §16.3, the example of §16.5 (the
  same pairs whatever the order of the plates, and the pairs of a client without mob A), the GUID secret in a dungeon
  or only in a raid, `nil` in a party, the prediction wrong, a token that changes mob, a spawn with a `G`, the pair
  noted *differs*, 20 plates under the 8-a-second budget with 8 mobs left *full*, missing APIs; no GUID piece, stable
  value or mob name saved, exported or printed. Not run in the game.*

### M18.3 — The icon set and the glossary
- Branch: `step/m18-3-icon-set`
- Depends on: M18.1
- Spec: SPEC-10 §16; ui-style; ADR 0012, 0013, 0015; SPEC-09 Q102
- Scope: the call icons as **original art** drawn by `tools/make_media.py` (white shapes with alpha, tinted by a theme
  token, the method of the ecosystem's asset pipeline documented in `../azeroth-unspoken`, read only, ADR 0012: each
  shape drawn from code, nothing copied from the game or another addon), mirrored in `UI/Assets.lua` and checked by
  `test_assets.lua` and `tools/check_addon.py`; legible at the plate size and at 16 px in the Dungeon Focus; checked against the eight raid target
  markers and the classification icons (D50) side by side in a preview; one colour token per icon in `UI/Theme.lua` for
  each palette (contrast at least 3:1 on `plate-back` and the window background); the **glossary**: the order and the
  names (`CALL_ICON_*` in `enUS` and `itIT`, one short word each, not sounding like another in either language); the
  table in the core (`Data/CallIcons.lua` holds the order, never a name written by hand outside the locales).
- Done when:
  - [x] Every icon exists in the media folder and in `UI/Assets.lua`; none matches a raid marker or a classification
    icon in the preview; every name exists in both languages; the contrast test passes in every palette.
- Tests: additions to `test_assets.lua`, `test_theme.lua` (the tokens and their contrast), `test_locales.lua`,
  `test_ui_texts.lua` (the names fit).
- Real client: the icons at the plate's size in a real pull, in the three palettes.
- *Done (2026-12-07)*: twelve original silhouettes drawn by `draw_call_icon` in `tools/make_media.py` into
  `Media/call_icons.tga` (128 × 128, 32 px cells, a sheet of their own), listed in `UI/Assets.lua`
  (`Assets.callIcons`, `CallIconCoords`) and in `docs/third-party.md`; `Data/CallIcons.lua` with `ORDER` only; the names
  `CALL_ICON_*` in `enUS` and `itIT` as Q102 proposes (the probe's list of P17 is unchanged, a test compares them); the
  tokens `call-<id>` in `UI/Theme.lua`, outside the themes, three palettes, at least 3:1 on `plate-back`, `bg`,
  `surface-1` and `surface-2` of every theme and at least 20 (CIE76) from the state fills and from each other; the
  design preview `call-icons` (three themes, two languages) with plain stand-ins of the eight raid markers and the five
  classification icons. Nothing on screen changes, so the manual and the READMEs are unchanged. Not seen in the game.

### M18.4 — Loose mobs and the icon choice
- Branch: `step/m18-4-call-icons-core`
- Depends on: M18.1, M18.3 (the glossary order), M15.7
- Spec: SPEC-10 §16, §15.2–§15.3, §15.10; SPEC-01 §8; ADR 0001, 0003
- Scope (all in the core, `AzerothThreatwarden/`): the `callicons` switch (off, only with `plates` and
  `platethreat`); `Data/CallIcons.lua` (no frames): from the plates' records of `Data/PlateThreat.lua` the **loose**
  mobs (held by a non-tank, by the rule of Q100 and Q103), the stable value from each mob's GUID, the icon by the
  glossary order and the collision rule of Q101, kept while the mob stays loose and given back when a tank holds it,
  at `COMBAT_ENDED` and when its plate goes; no read of its own (it uses the keys and holders PlateThreat already has);
  every unknown case gives no icon and a counted reason; `CALL_ICONS_CHANGED` on the Bus (plate tokens and glossary
  indexes only, never a GUID); a section in `/atw debug` (loose mobs, icons given, collisions, mobs without identity,
  without holder, without a known tank); the mock client's GUIDs for nameplate units.
- Done when:
  - [x] The same loose mobs give the same icons in any order of events; two loose mobs never share an icon on one
    client; a secret or `nil` identity, an unknown holder or no known tank gives no icon; a tank taking the mob back
    removes its icon at once; with the switch off nothing is registered.
- *Done (2026-12-07)*: `Data/CallIcons.lua` has `Value`/`KeyValue` (the spawn's bytes, no substring), `Prefer`,
  `Assign` (the two passes on reused arrays), the loose set from PlateThreat's slots (`holderKnown`, `holderTank`, the
  new `holderPet`, `PlateThreat.designated`), `HOLD`, the seven reasons, `CALL_ICONS_CHANGED`, `Of`, `ForKey` and a
  line in the *Nameplates* section of `/atw debug` (only with the switch). PlateThreat marks the changes and calls
  `CallIcons.Update` once at the end of each pass and tick; a plate that goes gives its icon back at once
  (`CallIcons.Release`) without a new choice. Mock: `Mock.plates.Show(..., { guid = ... })`, `guid = false` for none.
  `test_call_icons.lua` (29 tests), additions to `test_plate_threat.lua`, `test_features.lua`, `test_diagnostics.lua`
  and `Tests/long/test_plate_budget.lua` (one second with 10 loose mobs and 10 changes of holder: about 180 000
  instructions of 220 000, 0 bytes). No Compat entry needed. Nothing verified in game.
- Tests: `test_call_icons.lua` (the stable value against fixed GUIDs, the collision rule, two simulated clients with
  different visible plates, the unknown cases, the release on a tank's take-back, the end of combat, a plate reused);
  additions to `test_plate_threat.lua`, `test_features.lua`, `test_diagnostics.lua`, `test_compat.lua` (if a new
  Compat entry is needed).
- Real client: P17; the icons on real loose mobs.

### M18.5 — The icon on the plate and in the Dungeon Focus
- Branch: `step/m18-5-call-icons-view`
- Depends on: M18.4
- Spec: SPEC-10 §16, §7; SPEC-07 §2 (the Dungeon Focus); SPEC-03 §1.6
- Scope: in the module (`AzerothThreatwarden_Plateswarden/`): the call icon on the plate in the place SPEC-10 §16
  gives it, with its colour token and the halo of the plate's texts, shown and hidden at `CALL_ICONS_CHANGED`; in the
  core's window: the icon before the mob's name in the Dungeon Focus row and in the monitor's header for the monitored
  mob, where SPEC-10 §16 says it is useful; *Words only* shows the glossary name instead of the icon; previews with
  three loose mobs.
- Done when:
  - [x] The plate, the Dungeon Focus and the header show the same icon for the same mob; it goes at once when the tank
    holds the mob; nothing is drawn on the game's plates; the cost of a second with 40 plates stays within the budget
    of SPEC-10 §15.9.
- *Done (2026-12-07)*: the module's `UI/CallIcon.lua` (14 points, centred above the bar, above the advice line or in
  its place, glossary colour and halo, *Words only* the word at most 60 wide; told by `UI/Plates.lua` at
  `CALL_ICONS_CHANGED` and `PLATE_THREAT_CHANGED`); in the core `Widgets.CallOf` and `Widgets.CallMark`, used by the
  Dungeon Focus rows (Monitor tab and mob window) and the monitor's header, with the tooltip line `FOCUS_TIP_CALL`.
  The views already follow `plates.callIcons` and `plates.callIconsWindow` (M18.6 adds the keys' defaults and the
  controls). New owner question Q109 (*Words only* in a narrow name column: the word wins over the mob's name).
  `test_call_icon_view.lua`, additions to `test_plate_frame.lua` (about 477 000 instructions of 660 000),
  `test_focus_list.lua` and `test_marks.lua`; preview `call-view`. The views listen through `CallIcons.Listen` (new in
  `Data/CallIcons.lua`), so that with the switch off nothing listens (CI-09), and the long measure of a second with 40
  plates now counts the drawing of the icons too (about 190 000 instructions of 220 000, no bytes). The manual is
  M18.6's: with the switch off nothing changes on screen. Nothing verified in game.
- Tests: `test_call_icon_view.lua` (with the module loaded); additions to `test_plate_frame.lua` (the cost),
  `test_focus_list.lua`, `test_marks.lua` (*Words only*).
- Real client: a pull with loose mobs as tank and as DPS: is the icon readable among many plates and in the Dungeon
  Focus?

### M18.6 — Settings, the glossary card and the manual
- Branch: `step/m18-6-call-icons-card`
- Depends on: M18.5
- Spec: SPEC-10 §16; SPEC-03 §5; SPEC-02 (the keys)
- Scope: the settings (*Call icons* on the plates, in the Dungeon Focus; under `settings.plates.*`, with the role
  profiles where SPEC-10 §16 says so) in the *Plateswarden* card, with the **glossary** shown in the card (each icon
  with its name in the client's language) and the reason when there are no icons (*No known tank*, *Mob identity
  hidden by the game*); the keys with their migration if any; the wiki pages *Plateswarden* (a *Call icons* section
  with the glossary table and how to call a mob) and *Limits and Compatibility* in both languages, saying that a
  player without Threatwarden sees no icon and that a client that does not see one of two colliding mobs may show a
  different icon (Q101).
- Done when:
  - [x] Every setting acts at once and survives `/reload`; the glossary in the card and in the manual match the locale
    keys in both languages.
- *Done (2026-12-08)*: `settings.plates.callIcons` and `callIconsWindow` (both on, no new schema, outside the role
  profiles); in the *Plateswarden* card, with the `callicons` switch, the two switches, the glossary in the order of
  `CallIcons.ORDER` and the reason when there is no icon (`CallIcons.Why()` and the Bus event `CALL_ICONS_WHY_CHANGED`,
  kept after the fight until the next one, SPEC-10 §16.10); manual *Plateswarden*, *Limits and Compatibility* and
  *Settings* in both languages (a test checks the glossary tables against the locales). The switch stays off. No design
  preview of the new rows of the card. Nothing verified in game.
- Tests: additions to `test_settings.lua`, `test_config.lua`, `test_profiles.lua`, `test_ui_texts.lua`.
- Real client: the card in both languages; the glossary read aloud in a group.

### M18.7 — In-game checklist M18
- Branch: `step/m18-7-checklist`
- Depends on: M18.6
- Spec: SPEC-08 §4
- Scope: `docs/checklists/M18.md` (P17; every *Real client* line of M18.3–M18.6, with a part for two players in the
  same pull comparing their icons); the checklists index.
- Done when:
  - [x] `M18.md` covers every *Real client* line of M18.3–M18.6.
- Real client: the checklist is for the owner to run, with a second player.
- *Done (2026-12-08): [M18.md](../checklists/M18.md) (switch off, probe P17, the choice of the icon, two players in the
  same pull, the icons at their size in the three palettes, the plates and the Dungeon Focus, the card and glossary,
  questions Q100–Q103 and Q107–Q109) and the checklists index. Not run in game.*

### M18.R — Release preparation `v0.18.0`
- Branch: `chore/release-v0.18.0`
- Depends on: M18.7, the tag `v0.17.0`, **the answer of P17** (or the owner's word to release before it) and the owner's
  word
- Spec: SPEC-08 §6; ADR 0014; `docs/RELEASING.md`
- Scope: the `callicons` switch on, `SHIPPED_ON`; changelog promoted to `0.18.0`; READMEs, wiki and CurseForge draft
  status; the dry run (with `--long`), then the tag `v0.18.0` and its GitHub Release, on the owner's word.
- Done when:
  - [x] The switch is on, the checks and the dry run are green, and the tag `v0.18.0` and its GitHub Release exist.
- *Done (2026-12-08)*: on the owner's word («poi rilascia la v0.18.0», *then release v0.18.0*), taken as the go-ahead to
  release before the answer of P17: `callicons` on (SPEC-09 Q112), changelog promoted with the M18 steps, the audit fixes
  (#172–#184), the Settings window fix and the three-part names (#189), manual and READMEs updated; the tag follows the
  merge of this change. **P17 is still unverified in game**, like the M18 checklist.

### M18.8 — Tooltips in the colours of the theme
- Branch: `step/m18-8-themed-tooltips`
- Depends on: M18.R (retouches are planned here); after `v1.0.0`
- Spec: ui-style §3.17, §4.3, §4.5; SPEC-03 §4.6; ADR 0012
- Scope: `UI/Widgets/Tooltip.lua` in the form of Azeroth Accord (a `surface-3` panel with a `border` ring, radius 8, a soft shadow; title,
  data, secondary lines, and lines of a kind with an icon); every caller marks its secondary and state lines without changing what an
  export prints; every button with only an icon has the tooltip; the minimap button and the Addon Compartment show the addon's own
  tooltip, never the game's restyled; the tokens `inverse-*` go if nothing else uses them; the previews.
- Done when:
  - [x] Every tooltip follows the theme and the palette live; no meaning by colour alone, and *Unknown* never looks like a state; the
    contrasts hold in the three themes and palettes; no budget is raised.
- Tests: `test_widgets.lua`, `test_theme.lua`, `test_launcher.lua`, and the files that compare the lines of a tooltip.
- Real client: [M18.md](../checklists/M18.md#9-the-tooltips) step 9.
- *Done (2026-12-26)*: as above; the content stays a list of strings with `tokens` beside it. No button with only an icon was without
  a tooltip, so there are no new texts. LibDBIcon calls the launcher's `OnEnter` and `OnLeave` because `OnTooltipShow` is absent.
  `inverse-*` and `Compat.Tooltip` removed; 112 previews drawn again. The rows of a report write their tooltip when it is shown, not when the
  report opens. Memory after loading 5 207 KB of 5 210 in `test_memory.lua` alone (5 196 before). Not seen in the game.

### M18.9 — The cast bar says whether you can interrupt it
- Branch: `step/m18-9-cast-interrupt`
- Depends on: M18.8
- Spec: SPEC-10 §2.2, §3, §7.1, §8, §15.7; SPEC-04 §10.5 (X1), TA-04, TA-05; ADR 0024; SPEC-09 Q70, Q97, Q165
- Scope: the four looks of the cast bar the owner approved on 2026-12-26 (blue and a hand, yellow and a stopwatch, grey and a lock, violet
  and a question mark), 15 points high with a 12-point symbol; the stopwatch from the readiness of the tools of X1, also when a cooldown
  ends during the cast; a secret answer handed to the game for the whole look and for *Interrupt* on the plate; the Coach's
  *you may be able to interrupt it* and *Interrupt?* where nobody knows, in the 25 languages; an X1 that is not sure never replaces a
  threat advice on a plate.
- Done when:
  - [x] Every look is right with a readable, a secret and a missing answer; a reused plate keeps nothing of a hidden advice; the colours
    pass the contrast and colour vision checks in the three palettes; no budget is raised.
- Tests: `test_plate_cast.lua`, `test_plate_advice.lua`, `test_compat.lua`, `test_coach.lua`, `test_coach_strip.lua`, `test_coach_wording.lua`,
  `test_theme.lua`, `test_plate_parts.lua`, `test_cast_watch.lua`.
- Real client: [M14.md](../checklists/M14.md) step 5 (the four looks, above all in a dungeon) and [M17.md](../checklists/M17.md) (X1, Q165).
- *Done (2026-12-26)*: as above. The two colour-blind palettes have their own yellow, and red-green its own violet, because the approved ones were
  too near other colours there. With the tactical advice off, or no known tool, a cast that can be interrupted always shows the hand. The cast
  bar is made at the first cast of a plate. Memory after loading 5 208 KB of 5 210, as before the step: the room came from the catalogue of
  `Core/Compat.lua` (one path is a string, no index of the ids). Not seen in the game.

### M18.10 — The report calculations in small functions
- Branch: `step/m18-10-split-reports`
- Depends on: `v1.1.0`
- Spec: SPEC-05 §3, §4, §11; SPEC-06 §1, §4; ADR 0038
- Scope: the overlong functions of the read-only calculations that stay in this repository, cut into named functions of about 80 lines or less,
  with no change for the player: `Metrics.Compute`, the walk of the report and `Report.Compute`, the walk of the timeline and
  `Timeline.Compute`, the readings and the entry of an aggro loss, the CSV of a fight. What will come from azeroth-lib and azeroth-kit (`Core/`,
  `UI/`, the coroutines that cut the work into frames) waits for them, and so do the functions that run in combat, for the in-game tests.
- Done when:
  - [x] The old and the new code give the same results, the same exports byte by byte and the same number of steps; no budget is raised.
- Tests: the existing ones, unchanged: `test_metrics.lua`, `test_report.lua`, `test_timeline.lua`, `test_aggro_loss.lua`, `test_export.lua`, and
  the long ones of memory, frames, timeline and export.
- Real client: nothing new to try.
- *Done (2026-12-27)*: as above; the longest of the cut functions is now 77 lines, it was 412. The state of a pass is one table handed to its
  pieces. The cells, the samples, the outcome of a session and the order of its units, written up to three times, are `Report.Shared`; without
  that the new functions did not fit the memory. Memory after loading 5 209 KB of 5 210 (5 207 before).

### M18.11 — The Reports window, one Escape for each window, one question before deleting
- Branch: `step/m18-11-reports-window`
- Depends on: `M26`
- Spec: SPEC-03 §4.2, §4.4, §4.11; SPEC-05 §2.4, §2.5, §3.6; SPEC-06 §3; ADR 0040
- Scope: `UI/ReportsWindow.lua`, a window of the reports that leaves the Monitor as it is, opened by every way that led to the *Reports* tab,
  with its place and size for each character; `Esc` closes one window at a press; *Delete all...* and every other delete behind one dialog, also
  the button in Settings; the open recording is no longer counted in the limits of the pruning.
- Done when:
  - [x] Opening, closing and moving the Reports window changes nothing in the Monitor.
  - [x] One `Esc` closes one window; two quick clicks delete nothing; a recording that ends while the question is open is kept.
  - [x] No limit of memory or of frames is raised.
- Tests: `test_reports_window.lua`, `test_escape.lua`, `test_storage.lua`, and the ones of the views that moved.
- Real client: the window and its first place, the `Esc` order (the stand-in shown again), the dialog.
- *Done (2026-12-28)*: as above. The Monitor turned off no longer turns into the reports: its window closes and comes back with it, and the
  Reports window never opens by itself. The dialog's confirm button wakes after half a second.

### M18.12 — The recordings in a table, the report in the same window

- Branch: `step/m18-12-reports-table`
- Depends on: `M18.11`
- Spec: SPEC-05 §3.6, §11.11
- Scope: `UI/ReportsTable.lua`, the list as a table with sortable headers, four action icons, a scroll bar and a narrow layout; the report
  in place of the table with *All recordings*; the members in one table; no text of the window under 12 pt; only the rows on screen have
  frames.
- Done when:
  - [x] No action icon leaves the window at 480, 640 and 960 pt, at scales 0.5, 1 and 2, with the longest languages.
  - [x] Unknown values show as unknown; the headers sort with the unknown last.
  - [x] No limit of memory or of frames is raised.
- Tests: `test_reports_table.lua`, and the ones of the views that moved.
- Real client: the widths with the game's font, the scroll bar (drag and wheel), the tooltips of the headers and actions.
- *Done (2026-12-28)*: as above. Only the rows on screen have frames (one row for each recording cost 935 000 instructions at the first
  opening with 25). The badges of a recording sit after the time, inside the first column, and a narrow table hides those that do not fit.

### M18.13 — *By place* when the game hid every enemy name

- Branch: `step/m18-13-analytics-places`
- Depends on: `M18.12`
- Spec: SPEC-06 §2.3; ADR 0003
- Scope: with no recording of a readable enemy, the *Analytics* page shows one card *By place* (place, fights, time in combat, your worst
  states) in place of the enemies and the comparison; nothing is compared across unknown enemies and no name is guessed (ANA-01). The memory
  limit after loading goes down to what is measured.
- Done when:
  - [x] With only unknown enemies the page groups the fights by place; one readable enemy brings the usual page back.
  - [x] A fight with no zone says *Unknown zone*.
  - [x] No limit of memory or of frames is raised; the memory limit after loading is the measured one.
- Tests: `test_places.lua`, `test_analytics_view.lua`, `long/test_memory.lua`.
- Real client: the card in a dungeon, where the game hides the names.
- *Done (2026-12-28)*: as above; the memory limit after loading went from 5 208 to **5 207 KB**.

### M18.14 — Holding a mob without being the tank is Danger; *Ward* for the tank

- Branch: `step/m18-14-holder-danger-ward`
- Depends on: `M18.13`
- Spec: SPEC-03 §2.1; SPEC-10 §15.3; ui-style §4.2; SPEC-09 Q168
- Scope: a fix and the owner's request of 2026-12-31. Whoever holds a mob without being a designated tank is DANGER, and alone
  nobody is a tank; with no designated tank only the own pet holding stays SAFE. A designated tank holding with a safe margin
  reads *Ward* (a fifth fill, mauve or pink, with a magnet): a look of SAFE, nothing else changes. With no tank no new alert or
  *You have aggro* advice appears, and reports count as before.
- Done when:
  - [x] A damage dealer or a healer at 100 % reads DANGER in the monitor, on the plates, in the Dungeon Focus and beside the cursor.
  - [x] A tank holding with margin reads *Ward* in the same four places; narrower margins read WARNING and DANGER.
  - [x] Alone, a pull plays no new alert; a mob the pet takes back above Danger still says to stop.
  - [x] The new fill keeps the contrast rules (ui-style §4.2) in every theme and palette.
- Tests: `test_holder_badge.lua`, `test_theme.lua`, `test_assets.lua`, `test_ui_texts.lua`.
- Real client: a solo fight, a dungeon with roles and a group made by hand (does *Set Role* give the role the addon reads?); the
  magnet at the size of a plate badge.
- *Done (2026-12-31)*: as above. The approved mauve `#9C729F` became `#9474A3`, too close to the *horn* call icon otherwise. Not
  tried in the game. A follow-up fix the same day: the tooltip of a mob the tank holds says the tank's state, not the non-tank one.

### M18.15 — A legend of every colour, icon and mark, in the game

- Branch: `step/m18-15-legend`
- Depends on: `M18.14`
- Spec: SPEC-03 §4.12; ui-style §3.18; ADR 0041
- Scope: the owner's request of 2026-12-31. A page *Legend* of the Settings window (also `/atw legend`), in five tabs, drawn
  with the interface's own widgets, icons and tokens, explaining only what the player can meet. In a folder loaded on demand.
- Done when:
  - [x] The design (place, tabs, texts) is approved by the owner on a mockup before the code.
  - [x] Every colour, icon, mark and symbol found in the code has a row; a function, module or setting that is off takes its rows away.
  - [x] The samples follow the theme, the palette and *Marks*; no colour outside `UI/Theme.lua`, no game API in the folder.
  - [x] The 25 languages have every text.
- Tests: `test_legend.lua`, `test_features.lua`, `test_features_page.lua`, `test_commands.lua`, `test_config.lua`,
  `long/test_memory.lua`; `tools/check_addon.py`, `tools/check_package.py`, `tools/check_fonts.py`.
- Real client: the page in the Settings window and in the game's own panel, its rows in a long language, the folder unticked.
- *Done (2026-12-31)*: as above. The Italian texts are the ones approved on the mockup, not yet read in the game. Not tried in
  the game.

### M18.16 — *Name Surname* on the screen, *Name-Surname-Forever* in the file

- Branch: `step/m18-16-player-names`
- Depends on: `M18.15`
- Spec: SPEC-01 §9; SPEC-02 §4.1; SPEC-10; ADR 0042
- Scope: the owner's rule for all their addons (2026-12-31). Every view shows a player's name and surname; a recording keeps them with `Forever`.
- Done when:
  - [x] Every view, and the export, shows *Name Surname*; pets, mobs and companions that are no players keep their names.
  - [x] New recordings hold `Name-Surname-Forever`; the first names saved before are read as they are, with no new schema.
  - [x] A surname that is missing or secret is never guessed.
  - [x] The memory after loading stays under its limit, which is not raised (5 210 KB, 5 214 before; limit 5 218).
- Tests: `test_names.lua` and the files of what shows, records or exports a name; `long/test_memory.lua`.
- Real client: the surname of the **other** players, in a group and in a dungeon.
- *Done (2026-12-31)*: as above. The memory came from the table of the game's functions, whose entries are now kept by position. Not tried in the
  game.

### M18.17 — The addon's fonts load in the game

- Branch: `step/m18-17-font-loading`
- Depends on: `M18.16`
- Spec: SPEC-08 LOC-14; ADR 0035 point 5
- Scope: issue 339, first part. A font file goes straight on a font object and only an error refuses it, as azeroth-kit
  learnt in the game; no trial on a FontString. `/atw debug` says which file is drawn.
- Done when:
  - [x] The mock client answers as the real one, and the old trial fails the tests (29 objects of 29 on the game's font).
  - [x] Every font object and every font of a name holds the addon's file; a missing file still falls to the next candidate.
  - [x] The memory after loading stays under its limit, which is not raised.
- Tests: `test_font_loading.lua` and the files that touch fonts; `long/test_memory.lua`.
- Real client: `/atw debug`, section *Look*: *using the game's font: 0*, and in the line *drawn:* `Outfit-Regular.ttf` with two
  different widths. No new file, so a `/reload` is enough.
- *Done (2027-01-02)*: as above. Not tried in the game.

