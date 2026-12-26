# 0024. A secret value may be handed to a display widget, never read

- Status: Accepted (owner's decision of 2026-12-02, widened on 2026-12-26; to verify in the game: P14)
- Date: 2026-12-02

## Context

On this client a unit's health, its cast times and other answers can be **secret values**: an addon may not compare
them, do arithmetic on them or use them as a key, but the game's own widgets accept them (a status bar's value, a
font string's text, a cooldown's duration). Until now the rule was only the first half: a secret value becomes `nil`
with the reason `secret`, and the interface says *Unknown*
([ADR 0003](0003-data-reliability-categories.md); SPEC-01 ARC-11). A nameplate without a health bar is not a
nameplate, and the health of a mob in an instance is exactly what may be secret.

## Decision

1. **A secret value may go straight from the game's call into a display widget of the game** (a status bar, a text, a
   cooldown), inside `Core/Compat.lua`, without the addon ever holding it in a variable of its own modules.
2. **It is still never read.** It is not compared, added, formatted by the addon, used as a key, stored, recorded,
   exported, put on the Bus or printed; no decision of the addon (a state, an alert, an advice, a colour) depends on
   it.
3. **Only for what a nameplate shows of the unit itself**: health and cast progress in M14, and the cooldown drawn on
   an ability's icon in M16. Each use is listed in the specification with its dump entry.
4. **Threat is not covered.** A secret threat value is still *Unknown* with its reason everywhere, on the plates too:
   the addon's states and advice are built on threat, and a number the addon cannot reason about must not sit next to
   a state it computed ([SPEC-09 Q60](../specs/SPEC-09-risks-open-questions.md)).
5. The mock client's secret values raise an error on any operation other than being passed to a widget, and the tests
   fail on it.

## Consequences

- The plates show health and casts wherever the game's own plates do.
- What is drawn this way is the game's value shown by the game: its category is *detected*, and nothing about it can
  be recorded or reviewed after the fight.
- `Compat.IsSecret` and ARC-11 hold unchanged for every value the addon reasons about.

## Update 2026-12-02 (M14.1): the list for M14

[SPEC-10 §3](../specs/SPEC-10-nameplates.md#3-i-valori-segreti-passati-ai-widget-adr-0024) lists every use of
point 3 in M14, each as one function of `Core/Compat.lua` that takes the widget and the unit token: the health
(`UnitHealth`, `UnitHealthMax` into a status bar), the **name** (`UnitName` into a font string), the cast (the
duration object of `UnitCastingDuration`/`UnitChannelDuration` into `SetTimerDuration`, the spell's name and icon).
A level, a raid marker or a classification that is secret is **not** handed over: the plate shows its *unknown* form
(for the raid marker until the update of 2026-12-20, below).

Two yes-or-no answers about the unit itself, whether it is tapped by someone else and whether its cast cannot be
interrupted, may be handed to the game's `SetVertexColorFromBoolean` and `SetAlphaFromBoolean`, so that the game picks
between **two** colours of the addon without the addon knowing which. This is a proposal waiting for the owner
([SPEC-09 Q70](../specs/SPEC-09-risks-open-questions.md)): it widens point 2 a little (a colour on the plate then
depends on a secret, chosen by the game). With the answer *no*, those two parts show nothing when they are secret.

## Update 2026-12-20: the raid marker too

In the first tests of `v0.23.0` a mob marked with the skull had no marker on our plate in a dungeon, while the game's
target frame showed it. The owner asked to see the markers, which widens the list of M14.1 by **one** use: the index of
`GetRaidTargetIndex` may go unread to the plate's marker texture (`Compat.Plates.FillMarker`,
[SPEC-10 §3](../specs/SPEC-10-nameplates.md#3-i-valori-segreti-passati-ai-widget-adr-0024)). The level and the
classification stay as they were.

- **The index is probably always secret**, not only in instances: the documentation the game's interface code generates
  marks the answer of `GetRaidTargetIndex` as secret with no condition
  ([RaidMarkersDocumentation.lua](https://raw.githubusercontent.com/Gethe/wow-ui-source/live/Interface/AddOns/Blizzard_APIDocumentationGenerated/RaidMarkersDocumentation.lua)).
  That is the retail client; the dump of Forever does not carry these marks, so it is **not proven** there.
- **The widget method is `SetSpriteSheetCell(index, 4, 4)`**: it is in the dump (its `cell` is a `luaIndex`), accepts a
  secret cell from an addon
  ([SimpleTextureBaseAPIDocumentation.lua](https://raw.githubusercontent.com/Gethe/wow-ui-source/live/Interface/AddOns/Blizzard_APIDocumentationGenerated/SimpleTextureBaseAPIDocumentation.lua))
  and is what the game's target frame calls, through `SetRaidTargetIconTexture`
  ([TargetFrame.lua](https://raw.githubusercontent.com/Gethe/wow-ui-source/live/Interface/AddOns/Blizzard_UnitFrame/Mainline/TargetFrame.lua));
  [oUF](https://raw.githubusercontent.com/oUF-wow/oUF/master/elements/raidtargetindicator.lua) hands it the index the
  same way. The cells are those of the older code that computed the coordinates: from 1, left to right, then down.
  Nothing was copied (ADR 0025).
- **Whether there is a marker** is the only thing the addon learns, from `type()`, which the client answers for a secret
  too ([Secret values](https://warcraft.wiki.gg/wiki/Secret_Values)). Nothing but showing the texture depends on it.
- A texture that got a secret has the secret aspect *TexCoords*: its `GetTexCoord` may answer secrets from then on, also
  after a readable index. The addon never asks for it and keeps no index, so a pooled plate is drawn again at each reading.
- **Risk**: retail 12.2.0 adds *secret tags*, and the wiki says that
  [`SetSpriteSheetCell`](https://warcraft.wiki.gg/wiki/API:TextureBase_SetSpriteSheetCell) wants one the index is not
  documented to have. The dump of Forever (build 70170) has no secret tags. If the game refuses the index, the marker is
  hidden and `/atw debug` counts it as *refused*.

## Update 2026-12-26 (M18.9): the look of a cast, and the word above the name

The owner approved the proposal of M14.1 (Q70): where the client hides whether a cast can be interrupted, the game chooses
between two looks of the addon. M18.9 gives it more to choose with the same flag, and adds one use to the list:

- **the cast bar** (`Compat.Plates.FillLock`): the colour of the fill and of the square at the right
  (`SetVertexColorFromBoolean`), the lock and the other symbol (`SetAlphaFromBoolean`, one the opposite of the other). The
  addon has already chosen the hand or the stopwatch, from what it can read of the character's own abilities. The four go
  together: if the client refuses one, the bar shows its *not known* look, never half of each;
- **the advice line of X1** (`Compat.Plates.ShowInterruptible`): `SetAlphaFromBoolean(flag, 0, 1)` on the frame that holds
  *Interrupt* and its ability, so the words are there only when the cast can be interrupted.

The addon still never reads the flag and learns nothing from it: which advice a plate has does not depend on it, and an X1
that rests on a hidden answer gives way to every threat advice (Q165), because the addon cannot know whether its words are
on the screen. An alpha the game chose stays on the widget, so every other advice, and a plate given back to the pool, puts
the line's alpha back to 1; a new cast or a change of the flag hands it over again.
