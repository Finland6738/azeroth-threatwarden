# First fight

Your first group fight with Azeroth Threatwarden, then a short guide for each role. Each part says **what you see**,
**what it means** and **what to do**.

> **Not verified in the game yet.** Everything here is tested offline on a simulated client. Which threat numbers
> WoW Forever gives an addon is still to be checked: you may see percentages, states only, or *Unknown* with a reason
> ([[Limits and Compatibility|Limits-and-Compatibility]]).

## Before the pull

1. [[Install the addon|Installation]] and log in. The window opens by itself the first time; after that, `/atw` shows
   or hides it.
2. No group at hand? Type `/atw demo`. It plays an invented fight, so you can see Safe, Warning and Danger before a real
   pull. `/atw demo stop` ends it, and a real fight ends it by itself.
3. Join a group. Your **role profile** follows the role the group gives you (Tank, Healer or Damage), with settings
   suited to it. `/atw profile` says which one is in use ([[Role profiles|Settings#role-profiles]]).
4. Turn the game's **enemy nameplates** on (the game's key) if you want [[Plateswarden|Plateswarden]], the addon's own
   nameplates with your threat on each mob.

## During the fight

![The monitor in a fight: one damage dealer in Warning, one in Danger](../specs/mockups/previews/monitor-values-nebula.webp)

*Design preview, not a screenshot, with an invented fight.*

| What you see | What it means | What to do |
|---|---|---|
| A row for each player, with a bar and a percentage | their threat on your target; **100 % pulls aggro** | watch your own row: it has a ring around the name |
| **Safe** | below 82 % | nothing: keep playing |
| **Warning** | from 82 %, or predicted to reach 91 % within 3 s | ease off: fewer casts or lower ranks |
| **Danger** | from 91 %, or you hold the mob without being the tank (alone too) | stop damage or healing for a moment |
| **Ward** | you are the tank and hold the mob with a safe margin | keep it up |
| **Unknown** and a dashed bar | the game gave nothing readable | hold the mouse over the row to read why |
| `—` and no bar | *state only*: the game gives states, not numbers | read the state word; there is no percentage to watch |
| A strip under the header | an alert, or one short advice from the Coach | read it; hold the mouse over it for the reason |

The thresholds (82 % and 91 %) are the defaults and can be changed in [[Settings|Settings#monitor]].

## After the fight

- **Last fight**, at the bottom of the window, opens the report of the fight you just finished
  ([[Combat Reports|Combat-Reports]]). Fights are recorded in a group or an instance.
- If a non-tank took a mob, the report has a *Why did we lose aggro?* card for it, with a link to the
  [[replay|Threat-Replay]] at that moment.
- `/atw replay` replays the latest fight.

## Tank

![The tank's view: the margin over the second on the list](../specs/mockups/previews/monitor-tank-warden.webp)

*Design preview, not a screenshot, with an invented fight.*

| What you see | What it means | What to do |
|---|---|---|
| **Margin** in the header | how far the second on the list is from taking the mob | keep it wide; a small margin is your cue |
| Your state in Warning or Danger | the **second** is from 82 % or 91 % of your threat | build more threat on this mob |
| *The second may overtake you* | the Coach sees the second closing in | use a threat ability, or ask them to ease off |
| An ability icon next to the advice | an ability your character knows that can take the mob back or lower another player's threat | use it if it is ready (the game's cooldown is drawn on the icon) |
| A **call icon** on a mob's plate | a non-tank took that mob from you | call it by the icon's name (*the Flame is loose*) and take it back |
| The pull bar and the [Dungeon Focus](https://github.com/Finland6738/azeroth-threatwarden/wiki/Dungeon-Focus) | the other mobs of the pull, by risk | open it (`/atw focus`) to see which mob is slipping away |

A tank is never told to stop. Alerts about other players are on by default for the tank profile.

## Damage dealer

![The strip of a damage dealer: a predicted rise, with its confidence](../specs/mockups/previews/coach-dps-nebula.webp)

*Design preview, not a screenshot, with an invented fight.*

| What you see | What it means | What to do |
|---|---|---|
| **Warning**: *Threat 85 %: ease off, fewer casts or lower ranks* | you are close to the tank's threat | slow down, or use a lower rank of the same spell |
| **Danger**: *Threat 93 %: stop damage for a moment* | one more big hit may pull the mob | stop for a moment and let the tank build threat |
| `~2 s` next to your bar | a prediction: you may take aggro in about 2 seconds | ease off now |
| An ability icon next to the advice | an ability your character knows that can drop or lower your threat | use it if it is ready |
| *Interrupt* or *Control* on a mob's plate | tactical advice: a mob you follow is casting, or a mob is on a non-tank | interrupt it, or control it, if you can |
| The mob turns to you anyway | you took aggro | the [Combat Reports](https://github.com/Finland6738/azeroth-threatwarden/wiki/Combat-Reports) card shows the moment and the replay |

## Healer

| What you see | What it means | What to do |
|---|---|---|
| **Warning**: *ease off, fewer casts or lower ranks* | your healing threat is close to the tank's | heal more efficiently, or use lower ranks |
| **Danger**: *Threat 93 %: stop healing for a moment* | the mob may turn to you | pause for a moment if the tank can take it |
| *High threat on 2 mobs: ease off healing* | your healing makes threat on several mobs at once | ease off; you are at risk on more than one mob |
| An ability icon next to the advice | an ability your character knows that can lower your threat | use it if it is ready |

Healing makes threat on every mob that fights your group. That is why a healer is often the first to pull loose mobs:
the [[Dungeon Focus|Dungeon-Focus]] shows them.

## Where to go next

- Every part of the list, and the heatmap: [[Threat Monitor|Threat-Monitor]].
- Every alert and every kind of advice: [[Alerts and Coach|Alerts-and-Coach]].
- Colours, thresholds, sounds and the window: [[Settings|Settings]].
- Something looks wrong: [[Troubleshooting|Troubleshooting]].
