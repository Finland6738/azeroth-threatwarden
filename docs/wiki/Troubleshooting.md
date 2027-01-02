# Troubleshooting

Common problems and what to do about them. If yours is not here, see
[[Reporting Bugs and Feedback|Reporting-Bugs-and-Feedback]]: type `/atw debug` in the game and paste the report.

> **Not verified in the game yet.** The addon has only run on a simulated client, so some real problems may not be
> listed here. Every report helps.

## The window

| Problem | What to do |
|---|---|
| The window does not show | type `/atw`. If the addon does not answer, open *AddOns* at the character screen and check that *Azeroth Threatwarden* is enabled ([Installation](https://github.com/Finland6738/azeroth-threatwarden/wiki/Installation)) |
| The window is off screen, too big or too small | type `/atw reset`: position, size and scale go back to the defaults, and the window shows in the centre |
| The window cannot be moved or resized | it is locked: click the lock in its title bar, or type `/atw unlock` |
| The window opens and closes by itself | that is *When the window shows* in the Monitor card, and the Combat view card: change them in [Settings](https://github.com/Finland6738/azeroth-threatwarden/wiki/Settings#monitor) |
| Parts of the window disappear in combat | that is zero-clutter: click the **eye button** in the title bar, or type `/atw view`, to bring everything back ([Zero-clutter](https://github.com/Finland6738/azeroth-threatwarden/wiki/Threat-Monitor#zero-clutter)) |
| The title bar says *Unsupported client* | the client does not look like WoW Forever: the monitor stays off ([Which game](https://github.com/Finland6738/azeroth-threatwarden/wiki/Limits-and-Compatibility#which-game)) |

## Threat values

| Problem | What to do |
|---|---|
| I see *Unknown* or *Threat data unavailable* | the game gave nothing readable. Hold the mouse over the row to read the reason. The addon never invents a number |
| I see `—` and no bars | *state only*: the game gives each player's state, but no numbers ([Threat Monitor](https://github.com/Finland6738/azeroth-threatwarden/wiki/Threat-Monitor#when-the-game-hides-the-numbers)) |
| The window says *No target* | target an enemy, or a friend who targets one (a healer selecting the tank works) |
| I get two threat warnings for the same thing | the game has its own threat warning in its options: turn off one of the two ([Alerts and Coach](https://github.com/Finland6738/azeroth-threatwarden/wiki/Alerts-and-Coach#the-games-own-threat-warning)) |
| The alerts are too many | mute them for this fight with `/atw mute`, or change them in the [Alerts card](https://github.com/Finland6738/azeroth-threatwarden/wiki/Settings#alerts) |
| Names in another alphabet are empty boxes, or the window is drawn with the game's own font | check *Settings → Appearance → Font* is **Addon font**; after an update that adds a font, restart the game (`/reload` is not enough). `/atw debug`, section *Look*, says which font file is drawn |

## Nameplates (Plateswarden)

| Problem | What to do |
|---|---|
| I see the game's nameplates, not the addon's | turn the enemy nameplates on with the game's key; then type `/atw pw` to see whether Plateswarden is on |
| `/atw pw` says Plateswarden is not enabled | tick *Azeroth Threatwarden: Plateswarden* in the game's *AddOns* list, then type `/reload` ([Installation](https://github.com/Finland6738/azeroth-threatwarden/wiki/Installation#the-second-folder-plateswarden)) |
| A report or a replay does not open and a line in the chat names *Azeroth Threatwarden: Reports* | do what it says: tick it in the game's *AddOns* list, or install the folders of the same zip, then type `/reload`. Your recordings are safe (from the version after `v1.3.0`) |
| `/atw pw` says it comes from another version | install all the folders from the same zip, then type `/reload` |
| A nameplate has no threat badge in combat | you are not on that mob's threat list yet (often so for a healer at the pull), or the mob is not in combat; after the fight `/atw debug` counts the reasons in the line *plate threat last fight* |
| Plateswarden stays off | another nameplate addon is loaded (Plater, ThreatPlates, TidyPlates, Kui_Nameplates, NeatPlates or ElvUI): Plateswarden says which one, and leaves the plates to it |
| I want the game's nameplates back | type `/atw pw off`, or untick *Plateswarden* in the *AddOns* list ([Plateswarden](https://github.com/Finland6738/azeroth-threatwarden/wiki/Plateswarden#turning-it-on-and-off)) |
| A mob has no call icon | the addon does not guess: no icon when it cannot tell who holds the mob, no tank is known, the game hides the mob's identity, or there are more loose mobs than icons ([Call icons](https://github.com/Finland6738/azeroth-threatwarden/wiki/Plateswarden#call-icons)) |

## Reports and saved data

| Problem | What to do |
|---|---|
| My fight was not recorded | by default only fights in a group or an instance are recorded, and fights shorter than 3 seconds are not kept ([Recording card](https://github.com/Finland6738/azeroth-threatwarden/wiki/Settings#recording)) |
| *Last fight* is greyed | no finished fight yet, or the fight is still being recorded: hold the mouse over it to read why |
| *Not saved: your saved data is read-only* | the saved data was written by a newer version of the addon, or could not be updated: install the latest version ([Read-only data](https://github.com/Finland6738/azeroth-threatwarden/wiki/Settings#read-only-data)) |
| The game says an action was blocked by an addon | if the raid frame marks are on, turn them off: Settings → Heatmap → *Mark the game's raid frames* ([The heatmap](https://github.com/Finland6738/azeroth-threatwarden/wiki/Threat-Monitor#the-heatmap)). Then please [report it](https://github.com/Finland6738/azeroth-threatwarden/wiki/Reporting-Bugs-and-Feedback) with `/atw debug` |

## What's new

> **New in `v0.24.0`, and not tried in the game yet.**

| Problem | What to do |
|---|---|
| The window did not open by itself after an update | it opens once for each version and account, about ten seconds after the login and only in a quiet moment: not in combat, in an instance, over another window, at a merchant, a mailbox or a map. It waits up to five minutes, then leaves it for the next login. The *What's new after an update* switch of the [Features page](https://github.com/Finland6738/azeroth-threatwarden/wiki/Settings#features) must be on |
| I closed it and want to read it again | click *What's new* on the Info page ([About](https://github.com/Finland6738/azeroth-threatwarden/wiki/About#the-whats-new-button)) |
| A sentence under the button says why it did not open | *Tick…*: tick *Azeroth Threatwarden: News* in the AddOns list and `/reload`. *The folder … is missing* or *comes from another version*: install the addon again, all folders from the same zip. *The news cannot be opened now*: `/reload`, then [report it](https://github.com/Finland6738/azeroth-threatwarden/wiki/Reporting-Bugs-and-Feedback) with `/atw debug`. *After combat*: try after the fight |
| I do not want it | turn off *What's new after an update* in the [Features page](https://github.com/Finland6738/azeroth-threatwarden/wiki/Settings#features), or untick the folder in the AddOns list |

## The language

The interface follows the language of your game when it has a translation, English otherwise. To choose another one,
open [[Settings|Settings#language]], pick it and press **Reload now**. All but English and Italian are
machine-translated: [[corrections are welcome|Translating]].
