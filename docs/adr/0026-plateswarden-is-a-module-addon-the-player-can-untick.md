# 0026. Plateswarden is a module addon that the player can untick

- Status: Accepted (owner's decision of 2026-12-03; folder name and title to confirm, SPEC-09 Q76)
- Date: 2026-12-03

## Context

M14 draws Threatwarden's own enemy nameplates (*Plateswarden*, [ADR 0023](0023-own-enemy-nameplates-replace-the-games.md)).
Until M14.6 the drawn plates were files of the addon itself (`UI/Plates.lua`, `UI/PlateParts.lua`), turned on and off
by a setting. The owner decided on 2026-12-03 that the plate part must be **modular and excludable from the game's
AddOns list**, and that, when it is loaded, Settings must still have a button to turn it off.

Two things must stay in the addon whatever the player chooses: the plate registry `Data/Plates.lua` (the pre-aggro
count of M13.3 reads it as the consumer `preaggro`, [SPEC-07 §9.8](../specs/SPEC-07-multi-target-heatmap-profiles.md))
and the nameplate functions of `Core/Compat.lua` (the only door to the game, ARC-02). The saved settings of the plates
must survive the module being unticked and ticked again.

## Decision

1. **A second addon folder next to the core.** `AzerothThreatwarden_Plateswarden/`, titled *Azeroth Threatwarden:
   Plateswarden* in the AddOns list (both proposed, [SPEC-09 Q76](../specs/SPEC-09-risks-open-questions.md)), with its
   own TOC: the same Interface and version as the core, `## Dependencies: AzerothThreatwarden`, the core's logo, **no
   SavedVariables**. It holds only the drawn plates: `UI/PlateParts.lua` (the parts and the cast bar) and
   `UI/Plates.lua` (the frame on each plate, the game's frame hidden and given back, on and off). Its textures, fonts,
   colours and strings stay the core's (`Media/`, `UI/Theme.lua`, `Locales/`), so a theme, a palette or a language
   is one place for both.
2. **The module works on the core's private namespace, through one hand-over.** The core's addon object (the
   project's only global, ARC-04) offers `AzerothThreatwarden:JoinModule(folder, api)`. The module's first file,
   `Module.lua`, calls it once and keeps the namespace in the module's own private table for its other files. The core
   gives it only to a folder it knows (`ns.MODULES`, written by `Data/Plates.lua`), only once, and only for the
   version of the interface it offers (`Plates.MODULE_API`): a module of another version is refused, does nothing,
   and `/atw pw` says so. No new global.
3. **The module registers its view with the registry** (`Plates.RegisterView`): that is how the core knows it is
   loaded (`Plates.Module()`: `loaded`, `missing` or `version`). Without a view the registry refuses the consumer
   `plates`, so the core alone never registers a display event and never touches a frame of the game's plates.
4. **Settings stay in the core**: `settings.plates.*` in the core's account variable. Unticking the module keeps them;
   ticking it again finds them.
5. **Two ways to turn the plates off, both kept.** The AddOns list (the module does not load at all; a `/reload` or a
   new login is the game's) and the setting `settings.plates.enabled` while it is loaded (SPEC-10 §4.4: our frames
   hidden, the game's plates back at once, events unregistered, no `/reload`). M14.7's *Plateswarden* card has the
   on/off button, and a *module not loaded* form that says how to enable it.
6. **It ships in every package from M14.6b**, inert while the `plates` switch is off (no frame, no event, no touch):
   the release zip has two top folders, and players see the module in the AddOns list from `v0.14.0`.

## Alternatives considered

- **One addon with a setting only** (as up to M14.6): simpler, but the plate code is loaded and its events wired even
  for a player who never wants it, and the owner asked for the AddOns list.
- **A load-on-demand module loaded by the core**: the core would call `LoadAddOn` when the setting is on. A second
  path to test, a load in the middle of the game's frame pool, and the AddOns list would no longer be the player's
  choice. Not taken.
- **The registry in the module too**: the core's pre-aggro count would then depend on the module. Refused by
  [SPEC-07 §9.8](../specs/SPEC-07-multi-target-heatmap-profiles.md) and SPEC-10 §4.1.
- **A global of the module** (its own namespace table in `_G`): against ARC-04; the hand-over through the core's object
  gives the same without a new name.
- **Own strings and media in the module**: a second locale table per language and a second copy of the icons; one
  theme or language change would then be two places.

## Consequences

- The release zip, `tools/check_package.py`, `tools/install_addon.py`, `tools/check_addon.py`, `.pkgmeta` and the test
  harness know two folders; the harness loads the module after the core's `ADDON_LOADED`, as the client does, and a
  test can leave it out (`Mock.addons`).
- A player who unticks the module and keeps the switch on sees the game's plates and `/atw pw` says how to get them
  back; the pre-aggro count keeps working.
- The two folders must be installed from the same version; a mismatch is detected at the join (not only by the TOC).
- Update 2026-12-12 (M20.3): a second module follows this decision, Vigilwarden
  ([ADR 0031](0031-distance-bands-to-enemies-and-the-vigilwarden-module.md)); the tools and the test harness know three
  folders, the release package still two.
- Not verified in the game yet: the module's line in the AddOns list, its dependency on the core, unticking and
  ticking it with `/reload` (checklist M14).
