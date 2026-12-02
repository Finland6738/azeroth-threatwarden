# 0023. Threatwarden draws its own enemy nameplates in place of the game's

- Status: Accepted (owner's decision of 2026-12-02, before the M0 probe; to verify in the game: P14, no taint, no
  blocked action)
- Date: 2026-12-02

## Context

A player looks at the mobs, not at a window. The owner asked for nameplates that carry the signs of the threat list
(state, change of threat, a short advice) next to what every nameplate shows, simple and minimal, and chose **not to
lean on another addon**: no overlay on the plates of Plater or ThreatPlates, Threatwarden draws its own
([SPEC-09 Q60](../specs/SPEC-09-risks-open-questions.md)).

The game gives one nameplate frame per visible unit (`C_NamePlate.GetNamePlateForUnit`, `NAME_PLATE_CREATED`,
`NAME_PLATE_UNIT_ADDED`, `NAME_PLATE_UNIT_REMOVED`, all in the API dump) and draws its own unit frame inside it.
Nameplate addons make their frames children of that frame and hide the game's. On this client the game's unit frame
can be protected, so hiding it needs care, and health, cast times, names and identifiers can be secret values. A
plate moves every frame, so the detached overlay at fixed coordinates of
[ADR 0021](0021-raid-frames-are-only-overlaid-never-touched.md) cannot follow it.

## Decision

1. **Own plates for enemies only.** For each enemy nameplate the addon makes one frame of its own, a child of the
   game's nameplate frame, from a pool. Friendly units, the personal plate, widget-only plates and forbidden plates
   stay the game's.
2. **The game's unit frame is hidden, never changed.** It is hidden and shown again in the one way the specification
   lists (M14.1, SPEC-10), through `Core/Compat.lua` only; no field, texture or anchor is written on it. Turning the
   plates off, a friendly unit and logout give it back.
3. **No CVar is ever written.** The player turns the enemy nameplates on with the game's own key; the card says so.
4. **Not together with another nameplate addon.** When a known nameplate addon is loaded the plates do not start and
   the card says why. Nothing is read from that addon and there is no dependency on it.
5. **Behind the `plates` switch**, off until `v0.14.0`; every game call goes through `Core/Compat.lua`, no `UI/` file
   calls the game, and the mock client fails a test on any other touch of a game frame.
6. **Removed if the game blames it.** If the in-game check finds a blocked action or a taint entry that cannot be
   fixed, the plates stay off and the threat signs go back to the windows only.

## Consequences

- A whole new surface to keep working at every client patch: the largest maintenance cost the addon has taken on.
- ADR 0021 stays as it is for the raid frames; this decision covers nameplates only.
- Players of Plater or ThreatPlates do not get Threatwarden's plates; the monitor, the Dungeon Focus and the Coach
  work for them as before.
- What a plate may show of a secret value is in [ADR 0024](0024-secret-values-may-be-handed-to-display-widgets-unread.md);
  where the technique comes from is in [ADR 0025](0025-nameplate-techniques-are-learned-from-other-addons-and-rewritten.md).
- Steps: [M14](../roadmap/M14-nameplates.md), then [M15](../roadmap/M15-threat-on-nameplates.md).

## Alternatives considered

- **An overlay on whatever plate is there.** Small and compatible with every addon; rejected by the owner, who wants
  one coherent plate and no reliance on other addons.
- **Recolouring the game's own health bar.** Hooks on protected code and a real risk of taint.

## Update 2026-12-02 (M14.1): how the game's frame is hidden

[SPEC-10](../specs/SPEC-10-nameplates.md) names the one way of point 2, as a proposal the owner may change
([SPEC-09 Q68](../specs/SPEC-09-risks-open-questions.md)) and the probe checks (P14):

- The game's `UnitFrame` is found with `C_NamePlate.GetNamePlateForUnit(unit, false)` and a `rawget` of its field;
  nothing is touched when either frame is forbidden.
- It is hidden with **`SetAlpha(0)`** and given back with `SetAlpha(1)`. Alpha is not a protected operation, and it
  leaves the frame's parent, anchors, events and click area as they are, so a click still selects the unit through
  the game's plate. ThreatPlates and Plater instead detach a protected frame from its parent; that writes an anchor and
  stays excluded by point 2 unless the owner decides otherwise after P14.
- A **guard** keeps it hidden: two hooks added once per frame (`hooksecurefunc(unitFrame, "SetAlpha", …)` and
  `HookScript("OnShow", …)`) put the alpha back to zero while the addon owns that frame and do nothing otherwise. They
  write nothing on the frame. If the game shows the frame too often, the addon's plate for that unit goes and the
  game's stays.
- The addon's frame is a child of the game's base plate frame (never of the `UnitFrame`), takes no mouse and inherits
  the plate's scale and alpha once.
- The registry of the nameplate units (`Data/Plates.lua`, no frames) is shared: the pre-aggro count of M13.3 reads it
  as a consumer, also while the `plates` switch is off.
