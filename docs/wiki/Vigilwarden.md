# Vigilwarden

> **Not verified in the game.** New in `v0.21.0`, with two more comforts in `v0.22.0` and one more in `v0.23.0`. Every comfort on this page is tested offline on a simulated client only;
> none has been tried in the real game yet.

**Vigilwarden** is a companion of Azeroth Threatwarden for small comforts, in a folder of its own like
[[Plateswarden|Plateswarden]]: whoever does not want them unticks one line in the game's *AddOns* list, and none of them
exists.

The [[Features page|Settings#features]] has a switch for each comfort. A comfort
turned off runs nothing and shows nothing, and comes back at once without a reload.

## What it gives you

Nine comforts, on the *Vigilwarden* card of [[Settings|Settings#vigilwarden]]:

| Comfort | On at first |
|---|---|
| [why a setting cannot be changed](#why-a-setting-cannot-be-changed) | yes |
| [your threat next to the pointer](#your-threat-next-to-the-pointer) | no |
| [the game icon flashes on critical alerts](#the-game-icon-flashes-on-critical-alerts) | no |
| [enemies near their aggro radius](#enemies-near-their-aggro-radius), with the [mark on the nameplate](#a-mark-on-the-nameplate) and the [line for a ghost](#as-a-ghost) | no (the mark is off too) |
| [the rest guard](#the-rest-guard) | yes, with the enemies panel |
| [click a row to target the enemy](#click-a-row-to-target-the-enemy) | yes, with the enemies panel |
| [enemy behind the camera](#enemy-behind-the-camera) | no |
| [the distance of group members](#the-distance-of-group-members) | no |
| [the alert for damage under your feet](#the-alert-for-damage-under-your-feet) | no |

## Why a setting cannot be changed

The first comfort. In the Settings window some choices are greyed out: the sounds of the alerts while alerts are off, the
*Reload now* button while the chosen language is already on screen, and so on. With Vigilwarden, pointing at one of them
says why, and what turns it back on (for example *Alerts are off. Turn them on in the Alerts card.*). When more than one
thing is in the way, the line names the first to fix. It can be turned off with *Explain disabled settings* on the
Vigilwarden card. Without the module, or with that switch off, nothing is added; the few hints the addon already gave stay.

## Your threat next to the pointer

The second comfort, off unless you turn it on with *Your threat near the cursor* on the Vigilwarden card. In combat, when
you point at an enemy that has you on its threat list, a small label next to the pointer says where you stand, in the same
words as the threat list:

| What the game lets the addon read | The label |
|---|---|
| the values | the state mark and your percentage (for example *72%*), *detected* |
| only the state | the state mark and its word (*SAFE*, *WARD*, *WARNING*, *DANGER*), with no number, *detected, state only* |
| nothing | *UNKNOWN* and why (secret value, out of date, not available) |

A mob that does not have you on its list shows nothing. The label never takes your clicks, shows only in combat, and uses
a reading the addon already has when there is a fresh one, else reads at most five times a second. Four sliders set how
far it sits from the pointer, its text size and its opacity.

## The game icon flashes on critical alerts

The third comfort, off unless you turn it on with *Flash the game icon on critical alerts* on the Vigilwarden card. It is
for when another window is in front of the game, or when you do not look at the screen: the game's icon in the taskbar
flashes when you take aggro, lose the mob as a tank or reach *Danger*. Nothing flashes on the screen.

It follows the alerts of the addon that are about you, so it works with their window, border effect and sound off too,
but not while alerts are off or muted, and never in the demo. It flashes at most once every 10 seconds; an alert in
between is skipped. The switch is greyed out when alerts are off or this game client has no such function. Whether the
icon really flashes on this client has not been tried.

## Enemies near their aggro radius

The fourth comfort, off unless you turn it on with *Enemies near their aggro radius* on the Vigilwarden card. **Out of
combat**, in a group or an instance (or also alone, with *Also when alone*), a small panel under the Monitor window lists
up to five hostile enemies, the closest to pulling first:

| In a row | What it is |
|---|---|
| the name and level | the name in the difficulty colour, as WoW has it (purple, red, orange, yellow, green, grey; purple is seven levels above you or more, and `??`), `+` for an elite, `??` when the game hides the level |
| the state, a word and a shape | *Far*, *Careful* (less than 5 yards to spare), *May pull* (the distance band reaches into the estimated radius) or *Unknown* |
| the distance | a **band** such as *21–25 yd*, from the game's yes-or-no range answers (*detected*), or *distance unknown* |
| the radius | *aggro ~21 yd, estimated*: the classic formula on the two levels, 20 yards plus the difference, from 5 to 45, plus your correction |

Point at a row to read the band, how many answers of the game it rests on, the formula with its numbers, the margin and
the limits. There is never an exact distance, a position or a direction, and nothing here ever says *safe*.

**What it cannot see.** Only enemies with a nameplate are seen: with the game's enemy nameplates off the panel says so, and
an empty panel means *none of the enemies with a nameplate seems near*, not that there are none. Neutral (yellow) enemies,
enemies already in combat and those tapped by others are left out. It is all an estimate: whether the radius matches this
server has not been tried.

The card also has a correction of the radius (-10 to +10 yards) and a sound, off by default, when an enemy enters *May
pull* (at most one every 8 seconds for an enemy, one every 3 seconds in all, silent with `/atw mute`). The panel hides in
combat, and in a city or an inn while it has no row. Drag its title to move it (not while the window is locked);
`/atw reset` puts it back under the Monitor window.

With stealth on, one more line under the rows says that enemies may notice you only from closer. It is a *hypothesis*:
the estimated radius does not change.

### The rest guard

The fifth comfort, on with the panel unless you turn off *Rest guard* on the Vigilwarden card. It is for the moments when
you are not looking. **Out of combat**, when you are away from the keyboard, or have stood still for 10 seconds, *Careful*
counts as *May pull*: the panel says *Rest guard* in its title bar, the rows and the mark on the nameplate follow, the
sound (if you turned it on) repeats every 5 seconds while an enemy is in *May pull*, and the game icon flashes once if
you turned the [flash](#the-game-icon-flashes-on-critical-alerts) on (at most one flash every 10 seconds in all). *Far*
and *Unknown* stay as they are. It never works in combat, and not in a city or an inn unless you choose *Also in cities
and inns*. Sitting, eating and drinking are not read. Moving, or coming back to the keyboard, turns it off.

### Click a row to target the enemy

The sixth comfort, on with the panel unless you turn off *Click a row to target the enemy* on the Vigilwarden card. **Out
of combat**, a left click on a row makes that enemy your target. One click, one target: the addon never targets anybody by
itself, and in combat the game hides the buttons together with the panel.

**It may pick another enemy of the same name.** As far as is known this game does not let an addon target one given
nameplate, so the click asks the game for the enemy's *name*, like typing `/targetexact` yourself. With two enemies called
the same the game chooses, and the addon cannot tell which. The tooltip of every row says so: look at your target before you
act. A row whose name cannot be read, or that the game would not take as a plain name, cannot be clicked, and its
tooltip says that too. Drag the panel by its title, as before.

None of this has been tried in the game.

### As a ghost

With *Check the spot as a ghost* on (it is, with the panel), a ghost sees **one line** instead of the rows, also alone in
the open world, about the spot where the ghost stands now:

| The line | When |
|---|---|
| *An enemy may reach this spot (estimated).* | an enemy's distance band is within 5 yards of its estimated radius, or inside it |
| *Unknown: the distance of some enemies cannot be read.* | none of those, but some enemy could not be read |
| *No enemy with a nameplate seems near this spot (estimated).* | every enemy with a nameplate was read and none is near |

It is never a promise about resurrecting there: enemies without a nameplate are not seen. Because a ghost may be told it
can attack nobody, that question is not asked; enemies already fighting, or tapped by others, count too, since they may be
free by the time you stand up. Whether the game answers these questions for a ghost, and whether it shows enemy
nameplates to one, has not been tried. With the setting off, the panel shows nothing while you are a ghost.

### A mark on the nameplate

With [[Plateswarden|Plateswarden#the-mark-of-the-nearest-aggro-risk]] installed too, *Mark the nearest aggro risk* on the
*Plateswarden* card (off unless you turn it on) puts a small mark on **one** nameplate, the enemy in the panel's worst
state. It needs the proximity of this module to be on.

## Turning it on and off

| Where | What you do there |
|---|---|
| the game's *AddOns* list | untick *Azeroth Threatwarden: Vigilwarden* and type `/reload` to be without it; your choices stay saved |
| the *Vigilwarden* card of [Settings](https://github.com/Finland6738/azeroth-threatwarden/wiki/Settings) | turn it on or off at once, without a `/reload`; when the module is unticked, the card says how to enable it |
| `/atw vw`, `/atw vw on`, `/atw vw off` | the same from the chat box; the answer is only in your own chat |
| `/atw vw status` | says whether it is on, and which of its parts are |

It needs Azeroth Threatwarden of the **same version**: a Vigilwarden of another version does nothing, and both the card
and `/atw vw` say so. Azeroth Threatwarden works the same without it.

Vigilwarden stays on your computer: no network, no messages to other players, and it posts nothing in chat
([[Privacy and Data|Privacy-and-Data]]).

## Enemy behind the camera

The seventh comfort, new in `v0.22.0`, **off unless you turn it on**. It is an option of the card that works only with the enemies panel on. Out of combat, when an
enemy that is *Careful* or *May pull* has its nameplate **behind the camera**, an arc appears below the middle of the screen:

| What you see | What it means |
|---|---|
| a thin open arc | such an enemy behind the camera is *Careful* |
| a thick arc with a dot | it *May pull* |
| under it, *Behind the camera* and the state with *hypothesis* | the game says where the plate is relative to the camera; that the enemy may come from there is our guess |

It follows the **camera**, not your character: turn the camera and the answer changes. It cannot say left, right or ahead,
because the game does not let an addon see where a nameplate is on the screen. **No arc is not a guarantee**: an enemy
without a nameplate is not seen at all. The game has an option that keeps nameplates outside the screen; with it off,
enemies behind the camera may have none, and the card says so (or says *unknown* when the option cannot be read). The
tooltip of a row in the panel also says whether that enemy is behind the camera now. *Height on the screen* moves the arc up
or down. It asks the game nothing in combat.

## The distance of group members

The eighth comfort, new in `v0.22.0`, **off unless you turn it on**. It is for healers and tanks (turn on *Also as damage dealer* to have it
with that role). On each frame of the game's party or raid, the classic party frames too, a small label says how far that
member is. **You choose where it goes**, with *Position* under the switches in the card (new in `v0.24.0`, not tried in the game yet):

| *Position* | Where the label is |
|---|---|
| *In the power bar* (the default) | the text alone, in white with a black outline and no box, at the right end of the frame's mana, energy or rage bar, as tall as the bar at most; where the addon cannot read the bar, in a strip of the same height along the bottom of the frame |
| *Below the frame* | the small dark label under the bottom edge of the frame, at its right, covering nothing; where another frame lies right under it, that label goes in the power bar instead |
| *Top right* | the small dark label inside the top right corner of the frame, just under the little marks the heatmap draws on the frames |

A change shows at once (in a fight, on the places the frames had when it began). The label says:

| The label | What it means |
|---|---|
| a band such as *11–15 yd* | the member is farther than the first number and no farther than the second |
| *?* | the game gave no answer: the distance is unknown, not far |
| no label | your own frame, a disconnected member, or nothing to ask (see below) |

It is always a band, never an exact distance, and no colour says whether it is near or far. In the open world the band is
*calculated* from the positions of the members of your group (and of nobody else: never of an enemy). Where the game
does not give positions, as in an instance, it is *detected* from the game's range answers about your helpful spells,
items and interactions. In combat only the spells can be asked, so there the band is wider, usually *< 40 yd* or
*> 40 yd* for a healer; a character with no helpful ability with a range (warriors, rogues, hunters) sees no label in
combat inside an instance.

The game's frames are only read, out of combat (their place, and for the power bar its height), and never changed. After a
change of the group in combat every label hides until the fight ends. A label covers a small part of the frame: try
another *Position*, or turn the option off if it is in the way, or if the game reports a problem with an addon. Try the
three places in a party and in a raid and see whether the text in the bar can be read; `/atw debug` says how many power
bars were read and how many frames got the fixed strip.

![The group distance labels in the three places, theme Nebula](../specs/mockups/previews/vigil-group-nebula.webp)

*Design preview, not a screenshot.*

## The alert for damage under your feet

The ninth comfort, new in `v0.23.0`, **off unless you turn it on**. It has not been tried in the game.

A visual alert for damaging ground pools. When hits of the **same magic school** follow one another closely (the third
one, each at most about 2 seconds after the one before), a window shows **MOVE!** between arrows that point outwards, with
*You may be standing in a pool*, one segment for each hit, the school and the number of hits, and the word *hypothesis*.

![The window of the pool alert, theme Nebula](../specs/mockups/previews/vigil-pool-nebula.webp)

*Design preview, not a screenshot.*

**It is a guess, and it says so.** The game gives an addon neither what hit you nor where a pool is, and the amount of a
hit is hidden. So the addon only looks at the school of each hit, and:

| What can happen | Why |
|---|---|
| the alert shows and there is no pool | a fast poison, or two casters on the same school, hit just like a pool |
| no alert and you are in a pool | a pool that hits every 3 seconds, a physical one, or a game that hides the hits |

**A poison is not a pool.** When hits of one school never pause, it is more likely a poison or a curse than a pool, so the
window **goes away after 8 seconds** and that school does not raise it again until its hits have paused for a little over 2
seconds. A pool you leave and enter again raises it again; another school can raise it at any time.

**No alert is not a guarantee.** The arrows point outwards on both sides because no direction is known, and the window never
says *safe*. When the hits stop it says *Hits stopped* for a moment and fades away. It plays no sound and writes nothing in
chat. With the animations off it stands still.

**Moving the window.** Whenever it is on screen, **hold *Shift* and drag it with the left button**, in a fight too. It takes
the mouse only while *Shift* is held, so it never eats a click while you play; let go of *Shift* and the drag stops where
the window is. The place is saved for each character. To move it with no alert on screen, use the *Vigilwarden* card: *Move
the window* (out of combat only) shows it with a dashed edge and a handle, and you drag it where you want, or move it with
the arrow keys (with *Shift*, one point at a time). *Enter*, *Esc*, *Lock here*, closing the Settings window and a fight
that starts lock it. The card also gives three sizes and
*Starting position* (over your character), and `/atw reset` puts it back there.

If the game hides your hits here, the card says so after twenty hits it could not read.

## What is planned for it

These are plans, and they can change: a few more comforts, in a later version. The plan is in the
[roadmap](https://github.com/Finland6738/azeroth-threatwarden/blob/main/ROADMAP.md).
