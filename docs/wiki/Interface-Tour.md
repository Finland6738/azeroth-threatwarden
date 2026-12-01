# Interface tour

*Italiano: [[Giro dell'interfaccia|Interface-Tour-it]]*

What the addon shows today.

## The window

Open it with `/atw`, the minimap button or the Addon Compartment. The **title bar** has the logo, the state of the
[[threat monitor|Threat-Monitor]] (*Idle*, *Live*, *State only*, *Unavailable* or *Demo*), the **gear** (the
[settings](#settings-and-info), new for the next release), the lock and the close button. Below it are the tabs:
**Monitor** and **Reports**. Move the window by its title bar and resize it from the dashed corner; the
[[Commands|Commands]] page lists the commands. In a narrow window the name gives way first, then the logo, so that the
state keeps its word.

The **Monitor** tab is small, to sit over the game. By default it is **as high as its rows**, up to 10 of them, and
grows downward from where you put it ([[Auto height|Threat-Monitor#the-height-of-the-window]]); at its bottom right,
**Last fight** opens the report of your latest fight.

![The Monitor tab with an invented fight, theme Nebula](../specs/mockups/previews/monitor-values-nebula.webp)

![The Monitor tab with an invented fight, theme Aurora](../specs/mockups/previews/monitor-values-aurora.webp)

![The Monitor tab with an invented fight, theme Warden](../specs/mockups/previews/monitor-values-warden.webp)

The **Mobs button** in the title bar (new, for the next release) opens the [[Dungeon Focus|Dungeon-Focus]]: in the same
window, or, with *Mob window* on, in a [second window](Dungeon-Focus#a-window-of-its-own) beside it.

![The Monitor window and the mob window side by side](../specs/mockups/previews/focus-window-warden.webp)

In a fight a strip above the list shows [[alerts and advice|Alerts-and-Coach]]:

![The strip of a damage dealer, theme Nebula](../specs/mockups/previews/coach-dps-nebula.webp)

From `v0.9.0` the window can leave room to the game by itself
([[Zero-clutter|Threat-Monitor#zero-clutter]]): in combat the tabs, the list header and the footer step aside, and the
**eye button** in the title bar brings everything back. The choices are on the
[[Combat view card|Settings#combat-view]] of Settings:

![The Combat view card, theme Nebula: the top and the page scrolled down](../specs/mockups/previews/settings-combat-view-nebula.webp)

## Reports, replay and analytics with clicks only

No command is needed:

| You want | Click |
|---|---|
| the report of the latest fight | **Last fight** at the bottom of the Monitor; or right click on the minimap button, **Last report**; or *Open report* in the notice that appears after a recorded fight |
| the list of recorded fights | the **Reports** tab at the top of the window, then a fight of the list |
| the replay of the latest fight | right click on the minimap button, **Last replay** |
| the replay of another fight | the **Reports** tab, the fight, then **Replay** (or a click on its **Timeline** card, which opens it at that moment) |
| analytics and comparison | the **Reports** tab, then **Analytics** in the selector at its top; the **Analytics** card of a report leads there too |

The entry of the Addon Compartment (if your client has one) opens the same menu as the minimap button:

| Menu entry | What it opens |
|---|---|
| Monitor | the window on the Monitor tab |
| Last report | the **Reports** tab on the latest finished fight |
| Last replay | the [[Threat Replay|Threat-Replay]] of the same fight |
| Settings | the [[Settings window|Settings#the-settings-window]] |

An entry (or the *Last fight* button) with nothing to open is greyed; hold the mouse over it to read why: no finished
fight yet, or the fight still being recorded. What gets recorded is on [[Combat Reports|Combat-Reports]].

![The Reports tab: the list of recordings, and the empty list with its reason](../specs/mockups/previews/reports-list-nebula.webp)

## Settings and Info

The **gear** opens a second window, sized to your screen, beside the Monitor window
([[how it behaves|Settings#the-settings-window]]). It has two pages, chosen with the pills at its top:
[[Settings|Settings]] and [[Info|About]]. Scroll with the mouse wheel.

![The gear in the title bar and the Settings window it opens](../specs/mockups/previews/window-settings-gear-nebula.webp)

![The Settings window in two columns, theme Nebula](../specs/mockups/previews/settings-nebula.webp)

![The Info page, theme Warden: the logo, the credits, the links](../specs/mockups/previews/about-warden.webp)

The interface is in English or Italian:

![The Settings window in Italian, theme Aurora](../specs/mockups/previews/settings-aurora-it.webp)

*Design previews, not screenshots: drawn from the addon's own layout and texts, because the addon has not been run in the game yet ([all previews](https://github.com/Finland6738/azeroth-threatwarden/blob/main/docs/specs/mockups/previews/README.md)).*
