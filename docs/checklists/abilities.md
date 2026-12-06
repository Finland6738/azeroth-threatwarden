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

No row. Check that the card says *No threat tool known for this character*, that the Coach shows the general advice only,
and that `/atw debug` says *no row for this class*.

## Every class

- Is there a threat ability on this character that the table does **not** have (Forever may have added one)? Note its
  name and, from P15 or a tooltip, its identifier and where the identifier comes from.
- Italian and English client: the name is the game's, the sentences are the addon's.
- With each switch of the *Advice* card off, its kind disappears at once and stays off after `/reload`.

## Results

| Date | Client build | Class, level | Rows passed | Rows failed or not learned | Notes |
|---|---|---|---|---|---|
| | | | | | |
