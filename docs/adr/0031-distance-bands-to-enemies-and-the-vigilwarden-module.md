# 0031. Distance bands to enemies from the game's range answers, and the Vigilwarden module

- Status: Accepted (owner's decision of 2026-12-10; written in the plan of M20–M22; folder name and title of the module
  to confirm, [SPEC-09 Q127](../specs/SPEC-09-risks-open-questions.md))
- Date: 2026-12-10
- Amends: [ADR 0003](0003-data-reliability-categories.md) (notes), and supersedes the rule *no distance to an enemy*
  of SPEC-07 §9 (C1, PA-03), SPEC-04 §10 (TF14, TA-07) and decisions D45 and D58 of SPEC-00 §7, as far as distance
  bands go

## Context

Since M13.1 (2026-12-02) the specification ruled out **any** distance to an enemy: the verdict C1 of SPEC-07 §9.2 and
rule PA-03 for the pre-aggro count, TF14 and TA-07 of SPEC-04 §10 for the tactical Coach. The reasons were that
`UnitPosition` and `UnitDistanceSquared` do not answer for enemies, that the interaction distances are fixed and say
nothing about aggro, and that the aggro radius cannot be read.

On 2026-12-10 the owner had two MIT addons reviewed, GoodRange and Reach (ideas only, no code copied). Both show the
distance to an enemy without reading a position: they ask the game **yes-or-no range questions** (is this unit within
the range of this spell, of this item, of this interaction?) and narrow the answers down to a **band**, for example
*11–20 yd*. Each answer is the game's own; the band is what those answers say together. The functions are in the
Forever dump (build 70170): `C_Spell.IsSpellInRange(spellIdentifier, targetUnit)` → `inRange` (*nilable*),
`C_Item.IsItemInRange(itemInfo, targetToken)` → `result` (*nilable*) and `CheckInteractDistance(unit, distIndex)` →
`result`. On hostile units the item and interaction questions are expected to be refused in combat (the blocked-action
popup), so in combat a band comes from spell ranges only and is coarser.

The review became issues #206–#217. The owner decided on each of them on 2026-12-10 (the comments of the issues):
#206 approved, a new companion module named **Vigilwarden**, and a split of the issues between the core, Vigilwarden
and Plateswarden. #215 was closed as not wanted.

## Decision

1. **A distance band to an enemy may be shown.** It is built only from the game's yes-or-no range answers
   (`C_Spell.IsSpellInRange`, `C_Item.IsItemInRange`, `CheckInteractDistance`), each through `Core/Compat.lua` and
   checked against the dump. Its category is **detected** ([ADR 0003](0003-data-reliability-categories.md)): a band
   says what the game answered, nothing more. It is written as a range (`11–20 yd`), a floor (`> 45 yd`) or a ceiling
   (`< 5 yd`), never as one number.
2. **Never an exact distance or a position of an enemy.** `UnitPosition`, `UnitDistanceSquared`,
   `ClosestUnitPosition`, `GetUnitSpeed` and the minimap are still never asked about an enemy, and no band is turned
   into a number by taking its middle. A band never moves on screen like a radar dot.
3. **Unknown stays unknown.** A secret answer, a `nil`, an error or a missing function is *no answer*; the band is
   built from the other answers, and with no answer at all the band is *Unknown*. In combat the item and interaction
   questions are not asked of a hostile unit, so they can never raise the blocked-action popup.
4. **What a band feeds keeps its own category.** The aggro radius of a mob is not readable: Vigilwarden may show an
   **estimate** of it from a published formula with the player's offset, labelled *estimated*; a margin between a
   band and an estimated radius is *estimated*; the warning drawn from it is worded *may* (*may pull*), never *will*,
   never *safe* (SPEC-07 PA-02 holds). A direction drawn from where a nameplate sits on the screen, if the probe says
   it can be read, is at most a **hypothesis** (only mobs with a nameplate are seen), never *detected*.
5. **The band is the core's; what is drawn from it is Vigilwarden's.** `Compat.Range` and the pure module
   `Data/RangeBands.lua` live in the core, behind the switch `rangebands`, so any later consumer reads the same band.
   The proximity rows, the rest guard, the ghost check, click to target, the threat near the cursor, the reasons of
   disabled settings, the taskbar flash, the direction indicator and the distance of group members live in
   **Vigilwarden**.
6. **Vigilwarden is a module addon, like Plateswarden** ([ADR 0026](0026-plateswarden-is-a-module-addon-the-player-can-untick.md)):
   a folder of its own next to the core (`AzerothThreatwarden_Vigilwarden`, *Azeroth Threatwarden: Vigilwarden*,
   proposed, SPEC-09 Q127), `## Dependencies: AzerothThreatwarden`, no SavedVariables, joined once through
   `AzerothThreatwarden:JoinModule` with its own interface version; its settings, strings, colours and media stay in
   the core. Unticked in the AddOns list, none of its features exists: the core does not explain disabled settings,
   does not flash the taskbar and draws no proximity row (the owner's decision on #216). It may draw on Plateswarden's
   plates only through the plate registry and only when both modules are loaded and on (#208).
7. **The owner's split of the issues** (2026-12-10): core #206 (bands), #210 (a humanoid at low health may flee),
   #211 (the pet's signals); Vigilwarden #207, #209 (the taskbar flash included), #212, #213, #214, #216, #217;
   Vigilwarden computes and Plateswarden draws #208; #215 is not wanted.
8. **After `v1.0.0`.** The features of this ADR are built behind switches that stay off until their release; the
   probe questions P19 and P20 and the in-game checks wait until after `v1.0.0`, and every release waits for the
   owner's word (SPEC-09 Q126). *Replaced on 2026-12-13: see the update at the end.*

## Alternatives considered

- **Keep the old rule (no distance at all).** Safe, but it throws away answers the game gives on purpose, and keeps
  out the one pre-aggro help players ask for (which mob is close). Not taken by the owner.
- **Show the middle of the band as a number** (*about 15 yd*). An apparent precision the answers do not have, and a
  number would read as a measured distance. Refused (point 2).
- **A continuous estimator** (GoodRange's model between checks). It shows a precision we cannot guarantee; left out by
  the review.
- **Everything in the core.** Simpler to build, but the owner wants the new comforts excludable from the AddOns list,
  as Plateswarden.
- **Bands inside Vigilwarden.** The Coach or a later core feature would then depend on a module; the band is data,
  and data stays in the core with Compat (as the plate registry, ADR 0026).
- **Exact distances to group members from `UnitPosition`** (#217). Allowed by the game in the open world for friends,
  but a second kind of distance with other rules; proposed as bands only (SPEC-09 Q134).

## Consequences

- SPEC-07 §9 (C1, PA-03), SPEC-04 §10 (TF14, TA-07), SPEC-00 D45 and D58 get a dated update that points here; the
  pre-aggro count of M13 and the tactical Coach of M17 do not change and still name none of these functions.
- A new specification, [SPEC-11](../specs/SPEC-11-vigilwarden.md), with the band (core), the module and its
  features; new Coach lines in [SPEC-04 §11](../specs/SPEC-04-alerts-coach.md); probe questions P19 (range answers on
  hostile nameplate units) and P20 (where a nameplate sits on the screen) in SPEC-08 §1; milestones
  [M20](../roadmap/M20-comfort-and-coach.md), [M21](../roadmap/M21-vigilwarden-proximity.md) and
  [M22](../roadmap/M22-vigilwarden-direction-and-group.md).
- The API boundary test changes: the item and interaction range functions are allowed in `Core/Compat.lua` for
  `Data/RangeBands.lua` only, and are still refused everywhere else.
- The release package, `tools/check_package.py`, `tools/install_addon.py`, `tools/check_addon.py`, `.pkgmeta` and the
  test harness learn a third folder (M20.3), as they learned the second in M14.6b.
- One more module to maintain, and a table of range items to keep in step with the game (credited to
  LibRangeCheck-3.0, MIT, in the file and in the licence notes).
- Update 2026-12-12 (M20.3): the module exists, with its own switch. `ns.MODULE_SWITCH[folder]` names the switch of a
  module and `JoinModule` refuses it while that is off (`ns.moduleState[folder]` is `off`); Plateswarden has none. The
  folder is in the repository and not in the release package (`ignore` in `.pkgmeta`, `HELD` in `tools/check_package.py`)
  until M20.R.
- Update 2026-12-12 (M21.1): the specification is complete (SPEC-11 §2, §6–§10). LibRangeCheck-3.0 is MIT (checked in
  its repository) and has a branch for WoW Forever; its range table is the source of ours, numbers only. Two corrections:
  the global `IsItemInRange` is not in the dump, only `C_Item.IsItemInRange`; and that library refuses the item and
  interaction questions in combat for units the player can **not** attack and allows them for the others, the opposite of
  the expectation in *Context*. Point 3 is kept and made wider: in combat `Compat` asks them about **no** unit at all, a
  group member included, until P19 and P20 answer (SPEC-09 Q148). The click to target brings the addon's first protected
  frames: the panel that holds them is never anchored to another window of the addon, which would become protected too.
- Update 2026-12-13 (M22.1): the direction of point 4 cannot be drawn from where a nameplate sits on the screen. Since
  2019 nameplates are *restricted* frames: the client refuses to let addons measure them
  ([Blizzard's announcement](https://eu.forums.blizzard.com/en/wow/t/56696/1)), and a frame anchored to one inherits the
  limit. A restriction of the game is not worked around, so left, right and ahead are **not feasible**. What is left is one
  yes-or-no answer of the game, `C_NamePlateManager.IsNamePlateUnitBehindCamera`, which the game's own plates use: a hint
  that a mob near its estimated aggro radius is *behind the camera*, a **hypothesis**, never *behind you* (SPEC-11 §11,
  SPEC-09 Q149). For group members (#217) the bands come from helpful spells, items and interactions, and in combat from
  spells only; `UnitInRange` is out, because the client marks its answers as always secret (SPEC-11 §12, Q150). Both
  parts wait for P20.
- Update 2026-12-13 (M21.8): the click to target goes by the mob's **name**, not by its nameplate. The authors of Reach
  (MIT, code read, none copied) found that Forever ignores a nameplate targeted from an addon; a secure macro button that
  runs `/targetexact <name>` works with a readable name. With several mobs of one name the game may pick another one, which
  the tooltip and the card say (SPEC-09 Q153); a name that is secret, or that could add anything to the macro, gives no
  button. The *first protected frames* of the M21.1 update do **not** make the panel protected: they are children of
  `UIParent`, anchored to it alone and laid over the rows, and the game's own visibility driver hides them in combat
  (SPEC-11 §10). Not tried in the game.
- Update 2026-12-13 (owner's decision, written in M22.2; SPEC-09 Q134): the band of a **group member** may come first from
  its **position**. `UnitPosition` is asked only about `party1–4` and `raid1–40` (and the player, to compare), in the open
  world, in the same instance as the player, and every value is tested for secrecy before it is used; anywhere else, or
  without a readable answer, the band comes from the range answers as before. What is shown is always a **band**, never
  the number: one function of `Core/Compat.lua` compares the two positions with the steps of the band and gives back the
  two steps, so no coordinate and no distance leaves it. Such a band is *calculated*; one built from range answers stays
  *detected*. Point 2 does not change: a position of an **enemy** is never asked, and `UnitDistanceSquared`,
  `ClosestUnitPosition`, `GetUnitSpeed` and the minimap are asked about nobody. This replaces the alternative *Exact
  distances to group members* above only as far as the **source** goes. The API boundary test enforces it, and P20 asks
  whether the positions answer in the open world, in an instance and in combat, and whether they are secret.
- Not verified in the game yet: whether the range answers come on hostile nameplate units in WoW Forever, in and out
  of combat, whether they are secret, and whether the blocked-action popup appears (P19).

## Update 2026-12-13: point 8 replaced

By the owner's decision ([ADR 0014](0014-one-version-per-milestone-and-feature-switches.md), update of 2026-12-13) the
features of this ADR come out **before** `v1.0.0`: `v0.21.0` (M20 and M21) and `v0.22.0` (M22), with the go-ahead already
given. P19, P20 and the in-game checks run on `v0.23.0`, and no release waits for them; which switches are on before
them is [SPEC-09 Q151](../specs/SPEC-09-risks-open-questions.md). The Vigilwarden folder enters the release package in
M21.R, not in M20.R.
