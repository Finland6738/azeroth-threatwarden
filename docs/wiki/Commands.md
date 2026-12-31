# Commands

Type a command in the game's chat box. `/atw` and `/threatwarden` are the same command. The answers appear only in your
own chat window, in the addon's language; nothing is ever posted to other players.

| Command | What it does |
|---|---|
| `/atw` | shows or hides the window |
| `/atw show` | shows the window |
| `/atw hide` | hides the window |
| `/atw lock` | locks the window: it cannot be moved or resized |
| `/atw unlock` | unlocks the window |
| `/atw reset` | puts the window's position, size and scale back to the defaults, turns [Auto height](https://github.com/Finland6738/azeroth-threatwarden/wiki/Threat-Monitor#the-height-of-the-window) on again and shows it in the centre; the [Settings window](https://github.com/Finland6738/azeroth-threatwarden/wiki/Settings#the-settings-window) goes back to its proportional size |
| `/atw settings` | opens the [Settings window](https://github.com/Finland6738/azeroth-threatwarden/wiki/Settings#the-settings-window) |
| `/atw about` | opens its [Info](https://github.com/Finland6738/azeroth-threatwarden/wiki/About) page |
| `/atw legend` | opens the [Legend](https://github.com/Finland6738/azeroth-threatwarden/wiki/Settings#legend) page: what every colour, icon and mark means |
| `/atw debug` | opens the [diagnostic report](https://github.com/Finland6738/azeroth-threatwarden/wiki/Reporting-Bugs-and-Feedback), ready to copy (always in English) |
| `/atw help` | lists the commands |
| `/atw demo` | starts [demo mode](https://github.com/Finland6738/azeroth-threatwarden/wiki/Threat-Monitor#demo-mode), an invented fight (typed again, stops it). With the Threat Monitor window turned off in the [Features page](https://github.com/Finland6738/azeroth-threatwarden/wiki/Settings#features)  it says so |
| `/atw demo stop` | ends demo mode (`/atw demo off` too) |
| `/atw mute` | mutes the [alerts](https://github.com/Finland6738/azeroth-threatwarden/wiki/Alerts-and-Coach#muting) until the end of this fight, or of the next one; typed again, unmutes them |
| `/atw reports` | opens the [Reports window](https://github.com/Finland6738/azeroth-threatwarden/wiki/Combat-Reports). With the reports turned off in the Features page it says so |
| `/atw replay` | opens the [Threat Replay](https://github.com/Finland6738/azeroth-threatwarden/wiki/Threat-Replay) of the latest finished fight. With the replay, the timeline or the reports turned off in the Features page it says which one |
| `/atw replay 2` | the replay of the second fight of the list (1 is the newest) |
| `/atw focus` | opens the list of the [Dungeon Focus](https://github.com/Finland6738/azeroth-threatwarden/wiki/Dungeon-Focus) (typed again, closes it); it says so when there is no other mob or the part is off in Settings. With the [mob window](https://github.com/Finland6738/azeroth-threatwarden/wiki/Dungeon-Focus#a-window-of-its-own) on it opens that window, or brings it to the front |
| `/atw profile` | says which [role profile](https://github.com/Finland6738/azeroth-threatwarden/wiki/Settings#role-profiles) is in use and where it comes from |
| `/atw profile tank` | chooses a profile by hand: `tank`, `healer` or `dps`; in combat it applies after the fight |
| `/atw profile auto` | the profile follows the role your group gives you again |
| `/atw view` | shows every part [zero-clutter](https://github.com/Finland6738/azeroth-threatwarden/wiki/Threat-Monitor#zero-clutter) has hidden, until the end of the fight; with nothing hidden, opens the [Combat view card](https://github.com/Finland6738/azeroth-threatwarden/wiki/Settings#combat-view). With the Threat Monitor window turned off in the Features page it says so |
| `/atw pw` | turns [Plateswarden](https://github.com/Finland6738/azeroth-threatwarden/wiki/Plateswarden) off, or on again, and says what it is now; says how to enable it when it is unticked |
| `/atw pw on`, `/atw pw off` | turns it on or off |
| `/atw vw` | turns [Vigilwarden](https://github.com/Finland6738/azeroth-threatwarden/wiki/Vigilwarden) off, or on again, and says what it is now; says how to enable it when it is unticked |
| `/atw vw on`, `/atw vw off` | turns it on or off |
| `/atw vw status` | says whether it is on, and which of its parts are |

A command whose part is switched off in your version answers with the version that brings it. An unknown word
answers *Unknown command* and points to `/atw help`.

## Key binding

The game's key bindings have **Mute alerts** under *Azeroth Threatwarden* (in the addons' category),
with no key set: it does the same as `/atw mute`. Its name is in the language of your game.

## The window

- It opens the first time you log in; afterwards it stays open or closed as you left it, for each character. It
  can also open and close by itself ([[when the window shows|Settings#monitor]]; on the [[Combat view card|Settings#combat-view]]).
- **Move** it by dragging its title bar, **resize** it from the dashed corner at the bottom right. The lock button in
  the title bar stops both.
- The **Monitor** window is small, to sit over the game, and by default [[as high as its rows|Threat-Monitor#the-height-of-the-window]]
  (resizing it by the corner turns that off). The word **Reports** beside *Monitor* opens and closes the
  [[Reports window|Combat-Reports#the-reports-window]], which is larger and leaves the Monitor as it is.
- The **gear** in the title bar opens the [[Settings window|Settings#the-settings-window]],
  beside this one.
- Reports and the replay open **without commands** too: the *Last fight* button of the Monitor, the menu below and the
  *Reports* button ([[Interface tour|Interface-Tour#reports-replay-and-analytics-with-clicks-only]]).
- The pill in the title bar says what the [[threat monitor|Threat-Monitor#the-footer-and-the-title-bar]] is doing:
  *Idle*, *Live*, *State only*, *Unavailable* or *Demo*.
- `Esc` closes one window of the addon at each press, the last opened first. A window can be shown, hidden, moved and
  resized in combat too.
- The **Mobs button** in its title bar opens the list of the
  [[Dungeon Focus|Dungeon-Focus]], or shows and hides the [[mob window|Dungeon-Focus#a-window-of-its-own]]. `Esc` closes
  that window too, and the lock and `/atw reset` apply to both.

## Minimap button and Addon Compartment

The button on the minimap and the entry in the game's Addon Compartment (if your client has it) work the same way:
**left click** shows or hides the window, **right click** opens a small menu: *Monitor*, *Last report*, *Last replay*
and *Settings*. An entry with nothing to open is greyed, and its tooltip says why; a click elsewhere or `Esc` closes the
menu. Drag the minimap button to move it around the minimap.

Point at either of them to read the version, what the monitor is doing and what the two buttons do.

## Tooltips

Point at a row, a value or a button with only an icon to read more. Every tooltip of the addon has the colours of the
[[theme|Settings]] you chose and follows a change at once:

- the first line is the title; lighter lines are secondary: how old a reading is, where it was seen, what a click does;
- a line about a state has its icon at the left: a shield for *Safe*, a triangle for *Warning*, an octagon for *Danger*. The
  word is always written, and *Unknown* has no icon.

The game's own tooltips and those of other addons are not touched.
