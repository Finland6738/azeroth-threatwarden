# Ability table: per-class in-game check

The ability table ([`Data/Abilities.lua`](../../AzerothThreatwarden/Data/Abilities.lua),
[SPEC-04 §9.4](../specs/SPEC-04-alerts-coach.md#94-la-prima-tabella), Italian) comes from Classic Era. WoW Forever's
classes may differ, so **every row is checked in the game, class by class**. It is **not done yet**: nobody has run any of
it. This list has one entry per row; a test fails if a row of the table is missing here.

A wrong identifier shows nothing; it never shows a wrong advice. What must never happen: a Lua error or a blocked action,
an ability your character does not know, a name of another ability, a sentence that promises an effect.

## Before you start

1. Run [probe check P15](../spike/README.md#p15-m162) on the same character: it says which identifiers exist and what the
   game calls them.
2. Install the addon from an up-to-date `main` as in the [M15 checklist](M15.md#install-the-version-under-test). From `v0.16.0`
   the switch `classadvice` is on as shipped; to turn it off, change `classadvice = true,` to `false,` in the
   **installed** `AzerothThreatwarden/Core/Features.lua` (never the repository's).
3. In game: the Threat Coach on, `/console scriptErrors 1`. The *Advice* card of Settings shows how many tools the book
   knows; `/atw debug`, section *Advice*, has a line per row of your class (*known* with its identifier, *not known*,
   *does not exist*, *not readable*). The report has no names, so it is safe to paste.

## For every row of your class

| Step | What to check |
|---|---|
| a | `/atw debug`: the line of the row says *known* with the identifier of your highest rank (or *not known* if you have not learned it) |
| b | Learn it, a new rank, or unlearn it if you can: the line and the card's count follow without `/reload` |
| c | In a group fight, reach the situation of its kind (below): the strip and the plate show its icon and the name the game gives it |
| d | Use it: the cooldown on the icon matches the action bar; note whether the tooltip says *Ready.*, *Whether it is ready: see its icon.* or the tool is replaced |
| e | Wrong stance or form, no resources, out of range: what the strip and the tooltip say |

Situations by kind: `drop` the enemy is on you; `lower` Warning or Danger (or a healer high on several mobs); `taunt`
you are the tank and someone else has the mob; `protect` you are the tank and the second on the list is close.

Write *pass*, *fail* or *not learned* for each row, with the client build, in the [results](#results).

## Warrior

| Row | Identifiers (highest rank first) | Reference name | Kind | Also check | Result |
|---|---|---|---|---|---|
| R1 | 355 | *Taunt* | `taunt` | Defensive Stance only; other stances | |
| R2 | 20560, 20559, 7402, 7400, 694 | *Mocking Blow* | `taunt` | Battle Stance; lower ranks | |
| R3 | 1161 | *Challenging Shout* | `taunt` (area) | shown only when no single-target taunt can be used, on a lost mob | |

## Druid

| Row | Identifiers (highest rank first) | Reference name | Kind | Also check | Result |
|---|---|---|---|---|---|
| R4 | 6795 | *Growl* | `taunt` | Bear Form; other forms | |
| R5 | 5209 | *Challenging Roar* | `taunt` (area) | Bear Form; only when *Growl* cannot be used | |
| R6 | 9892, 9000, 8998 | *Cower* | `lower` | Cat Form; other forms | |

## Rogue

| Row | Identifiers (highest rank first) | Reference name | Kind | Also check | Result |
|---|---|---|---|---|---|
| R7 | 25302, 11303, 8637, 6768, 1966 | *Feint* | `lower` | lower ranks; no energy | |
| R8 | 1857, 1856 | *Vanish* | `drop` | only once the mob is on you | |

## Priest

| Row | Identifiers (highest rank first) | Reference name | Kind | Also check | Result |
|---|---|---|---|---|---|
| R9 | 10942, 10941, 9592, 9579, 9578, 586 | *Fade* | `lower` | as damage and as healer | |

## Hunter

| Row | Identifiers (highest rank first) | Reference name | Kind | Also check | Result |
|---|---|---|---|---|---|
| R10 | 5384 | *Feign Death* | `drop` | only once the mob is on you; the pet is not covered | |

## Paladin

| Row | Identifiers (highest rank first) | Reference name | Kind | Also check | Result |
|---|---|---|---|---|---|
| R11 | 1038 | *Blessing of Salvation* | `protect` (ally) | as tank, on the second of the list; range in the tooltip | |
| R12 | 25895 | *Greater Blessing of Salvation* | `protect` (ally) | which of R11 and R12 shows when both are known | |

## Shaman

| Row | Identifiers (highest rank first) | Reference name | Kind | Also check | Result |
|---|---|---|---|---|---|
| R13 | 25908 | *Tranquil Air Totem* | `lower` | totem down or not: the advice cannot know it | |

## Mage and Warlock

No threat row (the Mage and the Warlock have tactical rows, below). Check that the card says *No threat tool known for this character*, that the Coach shows the general advice only,
and that `/atw debug` says *no row for this class*.

## Tactical rows (M17.5)

From `v0.17.0` the switch `tactics` is on as shipped; until then change `tactics = false,` to `true,` in the **installed**
`AzerothThreatwarden/Core/Features.lua` (never the repository's). The tactical rows are in the book only with `classadvice`,
`tactics` and the *Tactical advice* switch of the *Advice* card. Run [probe check P16](../spike/README.md) first: it says which
identifiers exist and, for the rows marked *needs P16*, whether the game shows enemy buffs and creature numbers. The same
steps a to e apply; the situations by kind are:

`interrupt` and `silence`: a mob you follow is casting (rule X1; the tip says *Interrupt*; *not known* when the game hides
whether it can be interrupted); `control`: a mob is on someone who is not the tank (rule X2, never for a tank; also D1);
`weaken`: an elite or boss held by a tank (rule X3); `strip`: only with P16 (rule X4). No advice may name a position, a
distance, or promise that a mob is affected.

### Warrior

| Row | Identifiers (highest rank first) | Reference name | Kind | Also check | Result |
|---|---|---|---|---|---|
| R14 | 6554, 6552 | *Pummel* | `interrupt` | cooldown 10 s | |
| R15 | 1672, 1671, 72 | *Shield Bash* | `interrupt` | needs a shield; cooldown 12 s | |
| R24 | 12809 | *Concussion Blow* | `control` (`stun`) | talent | |
| R34 | 7373, 7372, 1715 | *Hamstring* | `control` (`slow`) | lower ranks | |
| R41 | 11556, 11555, 11554, 6190, 1160 | *Demoralizing Shout* | `weaken` | area | |
| R42 | 11581, 11580, 8205, 8204, 8198, 6343 | *Thunder Clap* | `weaken` | area | |

### Druid

| Row | Identifiers (highest rank first) | Reference name | Kind | Also check | Result |
|---|---|---|---|---|---|
| R19 | 16979 | *Feral Charge* | `interrupt` | talent; Bear Form; the character charges (8 to 25 yards): is that a tool or a risk? | |
| R23 | 8983, 6798, 5211 | *Bash* | `control` (`stun`) | Bear Form | |
| R28 | 18658, 18657, 2637 | *Hibernate* | `control` (`incap`) | only beasts and dragonkin, once P16 gives the numbers | |
| R33 | 9853, 9852, 5196, 5195, 1062, 339 | *Entangling Roots* | `control` (`root`) | only outdoors (the tooltip says so; indoors the row must not show) | |
| R43 | 9898, 9747, 9490, 1735, 99 | *Demoralizing Roar* | `weaken` | Bear Form; area | |

### Rogue

| Row | Identifiers (highest rank first) | Reference name | Kind | Also check | Result |
|---|---|---|---|---|---|
| R16 | 1769, 1768, 1767, 1766 | *Kick* | `interrupt` | cooldown 10 s | |
| R22 | 8643, 408 | *Kidney Shot* | `control` (`stun`) | finishing move (combo points) | |
| R26 | 11286, 11285, 8629, 1777, 1776 | *Gouge* | `control` (`incap`) | the mob must face you | |

### Priest

| Row | Identifiers (highest rank first) | Reference name | Kind | Also check | Result |
|---|---|---|---|---|---|
| R20 | 15487 | *Silence* | `silence` | talent | |
| R27 | 10955, 9485, 9484 | *Shackle Undead* | `control` (`incap`) | only undead, once P16 gives the numbers | |
| R47 | 988, 527 | *Dispel Magic* | `strip` | needs P16; on an enemy it removes a helpful aura | |

### Hunter

| Row | Identifiers (highest rank first) | Reference name | Kind | Also check | Result |
|---|---|---|---|---|---|
| R30 | 19503 | *Scatter Shot* | `control` (`incap`) | talent; damage breaks it | |
| R35 | 14268, 14267, 2974 | *Wing Clip* | `control` (`slow`) | melee range | |
| R36 | 5116 | *Concussive Shot* | `control` (`slow`) | cooldown 12 s | |
| R45 | 14277, 14276, 14275, 3043 | *Scorpid Sting* | `weaken` | lower ranks | |
| R48 | 19801 | *Tranquilizing Shot* | `strip` | needs P16; removes enrage (Frenzy) | |

### Paladin

| Row | Identifiers (highest rank first) | Reference name | Kind | Also check | Result |
|---|---|---|---|---|---|
| R21 | 10308, 5589, 5588, 853 | *Hammer of Justice* | `control` (`stun`) | cooldown 1 min | |
| R29 | 20066 | *Repentance* | `control` (`incap`) | talent; only humanoids, once P16 gives the numbers | |

### Shaman

| Row | Identifiers (highest rank first) | Reference name | Kind | Also check | Result |
|---|---|---|---|---|---|
| R18 | 10414, 10413, 10412, 8046, 8045, 8044, 8042 | *Earth Shock* | `interrupt` | also does damage; shares its cooldown with R37 | |
| R37 | 10473, 10472, 8058, 8056 | *Frost Shock* | `control` (`slow`) | shares its cooldown with R18 | |
| R40 | 2484 | *Earthbind Totem* | `control` (`slow`) | a totem | |
| R46 | 8012, 370 | *Purge* | `strip` | needs P16 (enemy buffs readable); removes magic | |

### Mage

| Row | Identifiers (highest rank first) | Reference name | Kind | Also check | Result |
|---|---|---|---|---|---|
| R17 | 2139 | *Counterspell* | `interrupt` | cooldown 30 s | |
| R25 | 12826, 12825, 12824, 118 | *Polymorph* | `control` (`incap`) | only beasts, humanoids and critters once P16 gives the creature numbers; damage breaks it | |
| R32 | 10230, 6131, 865, 122 | *Frost Nova* | `control` (`root`) | area around you | |
| R38 | 10161, 10160, 10159, 8492, 120 | *Cone of Cold* | `control` (`slow`) | cone in front | |

### Warlock

| Row | Identifiers (highest rank first) | Reference name | Kind | Also check | Result |
|---|---|---|---|---|---|
| R31 | 18647, 710 | *Banish* | `control` (`incap`) | only demons and elementals, once P16 gives the numbers; the mob becomes invulnerable | |
| R39 | 18223 | *Curse of Exhaustion* | `control` (`slow`) | talent | |
| R44 | 11708, 11707, 7646, 6205, 1108, 702 | *Curse of Weakness* | `weaken` | lower ranks | |

### Checks for every class

- With each switch of the *Tactical advice* group off, its rule disappears at once and stays off after `/reload`.
- With *Plateswarden* off, or its plates not reading threat, no tactical advice shows on the plates (SPEC-09 Q105).
- In the Italian client every sentence is the addon's Italian; only the ability name is the game's.

## Every class

- Is there a threat ability on this character that the table does **not** have (Forever may have added one)? Note its
  name and, from P15 or a tooltip, its identifier and where the identifier comes from.
- Italian and English client: the name is the game's, the sentences are the addon's.
- With each switch of the *Advice* card off, its kind disappears at once and stays off after `/reload`.

## Results

| Date | Client build | Class, level | Rows passed | Rows failed or not learned | Notes |
|---|---|---|---|---|---|
| | | | | | |
