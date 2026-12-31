# Azeroth Threatwarden

**Know your threat. Understand your mistakes. Prevent aggro loss.**

Azeroth Threatwarden is a threat addon for **World of Warcraft: Forever**. It shows who holds each mob and how close you
are to pulling it, warns you once before you do, and suggests what to do about it. It can also suggest an ability your
character knows. It draws its own enemy nameplates with your threat on them, and it records your fights so you can
replay them and see why aggro was lost.

It never guesses. Every number says whether it was read from the game, calculated, estimated or predicted. When the game
gives nothing, you read *Unknown* and the reason. It works on your computer: no network, no addon messages, and nothing
posted in chat. The one exception is an option you have to turn on yourself, the
[[crowd control announcement|Settings#crowd-control-announcement]] (off until you turn it on).

![The Monitor window beside three Plateswarden nameplates](../curseforge/00-header.jpg)

*Design preview, not a screenshot: drawn from the addon's own layout, colours and texts, with invented players and mobs.*

> **Current version: [`v1.3.0`](https://github.com/Finland6738/azeroth-threatwarden/releases/latest).** Every feature
> is tested offline on a simulated client. **Nothing has been verified in the real game yet.** See
> [[Limits and Compatibility|Limits-and-Compatibility]].

## Start here

| I want to… | Read |
|---|---|
| Install the addon | [Installation](https://github.com/Finland6738/azeroth-threatwarden/wiki/Installation) |
| Get through my first fight with it | [First fight](https://github.com/Finland6738/azeroth-threatwarden/wiki/First-Fight) |
| Understand the threat list | [Threat Monitor](https://github.com/Finland6738/azeroth-threatwarden/wiki/Threat-Monitor) |
| Know what to do as a **tank** | [Tank quick guide](https://github.com/Finland6738/azeroth-threatwarden/wiki/First-Fight#tank) |
| Know what to do as a **damage dealer** | [Damage dealer quick guide](https://github.com/Finland6738/azeroth-threatwarden/wiki/First-Fight#damage-dealer) |
| Know what to do as a **healer** | [Healer quick guide](https://github.com/Finland6738/azeroth-threatwarden/wiki/First-Fight#healer) |
| Change colours, thresholds, alerts or language | [Settings](https://github.com/Finland6738/azeroth-threatwarden/wiki/Settings) |
| Fix something that does not work | [Troubleshooting](https://github.com/Finland6738/azeroth-threatwarden/wiki/Troubleshooting) |

## What it does

| Feature | In one line | Page |
|---|---|---|
| Threat Monitor | everyone's threat on your target, the tank, your margin and a state: *Safe* (*Ward* for the tank that holds the mob), *Warning*, *Danger* or *Unknown* | [Threat Monitor](https://github.com/Finland6738/azeroth-threatwarden/wiki/Threat-Monitor) |
| Alerts and Coach | one warning when a risk begins, one short advice with its reason, abilities your character knows | [Alerts and Coach](https://github.com/Finland6738/azeroth-threatwarden/wiki/Alerts-and-Coach) |
| Plateswarden | the addon's own enemy nameplates, with your threat, advice and call icons on each mob | [Plateswarden](https://github.com/Finland6738/azeroth-threatwarden/wiki/Plateswarden) |
| Vigilwarden | small comforts: why a setting is greyed out, your threat by the pointer, the enemies near their aggro radius (estimated), a hint for an enemy behind the camera, the distance band of group members | [Vigilwarden](https://github.com/Finland6738/azeroth-threatwarden/wiki/Vigilwarden) |
| Dungeon Focus | the other mobs of a pull, sorted by risk, in the window or in a window of their own | [Dungeon Focus](https://github.com/Finland6738/azeroth-threatwarden/wiki/Dungeon-Focus) |
| Combat Reports | every group fight recorded, with *Why did we lose aggro?* cards | [Combat Reports](https://github.com/Finland6738/azeroth-threatwarden/wiki/Combat-Reports) |
| Threat Replay | how threat moved during a recorded fight, second by second | [Threat Replay](https://github.com/Finland6738/azeroth-threatwarden/wiki/Threat-Replay) |
| Threat Analytics | numbers about your fights, comparisons and a text export you copy yourself | [Threat Analytics](https://github.com/Finland6738/azeroth-threatwarden/wiki/Threat-Analytics) |

![An animated tour of the interface: the monitor, an aggro warning, tactical advice, the nameplates, the call icons, the Dungeon Focus, the report, the replay, Analytics and the themes](../curseforge/09-tour.gif)

*Design preview, not a screenshot, with invented players and mobs.*

## Reference and help

- [[Commands|Commands]]: every `/atw` command, the key binding and the minimap button.
- [[Interface tour|Interface-Tour]]: the window, its tabs and where each button leads.
- [[Privacy and Data|Privacy-and-Data]]: what the addon keeps, and where.
- [[Limits and Compatibility|Limits-and-Compatibility]]: what the game lets an addon read, and what is not verified.
- [[Reporting Bugs and Feedback|Reporting-Bugs-and-Feedback]]: how to report a problem or suggest something.
- [[Translating|Translating]]: add a language to the interface.
- [[About and credits|About]].

What changed in each version: the [Releases](https://github.com/Finland6738/azeroth-threatwarden/releases) page and the
[changelog](https://github.com/Finland6738/azeroth-threatwarden/blob/main/CHANGELOG.md).
