# Dungeon Focus

> **Not verified in the game yet.** Whether WoW Forever lets an addon read the threat of mobs other than your
> target is still to be checked. The view is made for every answer: it shows what can be read and says why when it
> cannot.

## At a glance

| What you see | What it means | What to do |
|---|---|---|
| a bar under the header: a count and a mob | how many other mobs are at risk, and the worst one | click it to open the list |
| the list of mobs, by risk | who holds each mob, and who is close to taking it | tanks: take back the mob at the top |
| a call icon before a mob's name | a non-tank took that mob from the tank | call it by the icon's name |

In a dungeon pull the **Dungeon Focus** shows the mobs your group is closest to losing: one on a damage dealer or a
healer, one about to be pulled, one no tank has picked up. It sits in the [[Threat Monitor|Threat-Monitor]], and only
shows: the monitor keeps following one mob.

## The pull bar

![The pull bar of the Dungeon Focus: the count and the mob most at risk](../specs/mockups/previews/focus-bar-nebula.webp)

While you fight, a bar appears under the header of the Monitor tab when there is a mob besides the one you monitor. It
says **Pull · 6** (the mobs followed, the monitored one included), then the state of the **riskiest other mob** with a
word: **On Kor** (it is on someone who is not a tank), **Close** (someone is about to pull it), **No tank** (no tank
is on its threat list) or **Getting close**. When every other mob is safe it says **All safe**; if some cannot be read
it says how many are unknown, and never *All safe* when that cannot be known. A pull with a single mob has no bar.
In a group with no tank, and alone, a mob on anyone but your own pet counts as on a non-tank, yours included.

**Click the bar** (or type `/atw focus`) to see the list; click again to go back to the threat list. The **Mobs
button** in the title bar of the Monitor window does the same; it is dimmed while there is
no list to show. With the [mob window](#a-window-of-its-own) on, the three open that window instead.

## The list

![The list of the Dungeon Focus: by risk, the monitored mob ringed, unknown mobs with their reason](../specs/mockups/previews/focus-list-nebula.webp)

One line per mob, from the riskiest: **Danger** (a mob on a non-tank first, then one about to be pulled), then
**Warning** (no tank, then getting close), **Safe**, and the **unknown** ones last. The order changes at most once a
second, and at once when a mob enters Danger. A line shows the state, the name, who holds the mob (a shield for a tank,
a warning triangle for anyone else), the closest of the others with their share of threat and the margin left. The
monitored mob has a ring. A mob a tank holds with a safe margin reads **Ward**. A narrow window shortens or drops names, never the state. If the mobs do not fit, the last
line says *+N more* (the least risky ones). The footer says the **reach**, the mobs followed out of the limit and how
old the data is.

With the heatmap ([[Settings → Heatmap|Settings#heatmap]] → *Colour the monitor rows*) the line of a mob
in Warning or Danger also gets a light tint of that state.

Hover a line to see every value with its kind (*detected*, *calculated*), the age, where the mob was found (your focus,
a boss, a nameplate, a group member's target) and what a click does.

An **unknown** mob never shows a number: its line says why. *Secret value*: the game hides its threat. *No unit*: no
unit names it any more (its nameplate left the screen and nobody targets it). *Stale*: the last reading is too old.
*Waiting*: not read yet, or nobody of your group is on its threat list yet. The last values, with their age, stay in
the tooltip only. A mob that nobody of your group is fighting (another player's fight next to yours) leaves the list
after 10 seconds and does not come back until the end of the fight, unless you target it.

## After the fight

The bar, the list and the [window of its own](#a-window-of-its-own) keep the **last mobs that could be read** until the next
fight starts, as the [[Monitor|Threat-Monitor#before-and-after-a-fight]] does: muted colours, *Last fight* in the bar and the
time since the end in the footer. A mob that dies while others live leaves the list as always, so after a pull killed one by one
only the last mobs are there. A click on a kept line does nothing: that mob is gone.

## Pull in: how soon a mob may change hands

> **On from `v1.0.0`** (in a new installation too; its switch is *Time to pull* on the [[Features|Settings#features]] page).
> Not tried in the game yet: it needs the threat numbers of mobs other than your target, which the game may keep secret.

![The list with the Pull in column and the tooltip of a mob about to change hands](../specs/mockups/previews/focus-list-pull-nebula.webp)

With it on, each line has a **Pull in** column left of the percentage:

- **`~4 s`** with a small prediction mark: the closest of the others **may** take the mob in **about** 4 seconds if its
  threat keeps rising as it did. It is a prediction, rounded up, shown only up to 10 seconds, only when the trend is
  at least of medium confidence (dimmer then), and never as `0`. It does not count down between two readings.
- **`—`**: no time. The tooltip says why: not enough readings yet, low confidence, not getting closer, more than 10
  seconds away, already at 100 %, the holder is not in the list, no one else to compare, or only the state can be
  read.
- **Nothing** on an unknown mob, which says why as before.

The tooltip gives the time, the **trend** (estimated, in points per second), the **raw** share of the holder's threat
(detected), the **net threat** per second that unit gains on the holder (estimated, only where the raw threat can be
read) and how old the reading is. For the monitored mob they come from the monitor (*From the monitor*).

The pull bar adds the time to its warning (*Close · ~4 s*) and, when no other mob is in Warning or Danger, says *A mob
may change hands in about 4 s*; its tooltip names the nearest pull. Between two mobs with the same state, reason and
margin, the one with the shortest time comes first. A mob's time changes no state, alert or recording.

To make room, at the default width the lines drop the name of the closest (the tooltip keeps it); a wider window shows
it again. The words-only [[marks|Settings#marks]] leave out the prediction mark, not the number.

**What it needs from the game**: the threat **numbers** of mobs other than your target, readable and not secret, read
often enough (at least five readings in two seconds). If the game gives only the state, mobs show it with `—`; if it
gives nothing, they stay unknown. Which of these happens waits for the M0 probe.

## Following a mob

**Click a line** to **pin** that mob: the monitor follows it, with its header and rows, and a pin appears next to its
name. **Your target in the game does not change**: an addon cannot change it. The pin is released when you click the pin
(or the mob's line again), when you pick **another enemy** as your target, when the mob dies or can no longer be
found, and at the end of the fight. A mob without a stable identity cannot be followed, and its tooltip says so.

## A window of its own

By default there is one window: the players' threat, with the mobs one click away in its place. Turn on **Mob window**
in the [[Dungeon Focus card|Settings#dungeon-focus]] of Settings to have **two**: the Monitor window keeps the players'
bars and the pull bar, and the mobs get their own small window, so you see both at once.

![The Monitor window and the mob window side by side](../specs/mockups/previews/focus-window-nebula.webp)

- It **opens as soon as you turn it on**, beside the Monitor window. Afterwards it is as you left it, for each
  character.
- **Open and close it** with the **Mobs button** in the title bar of the Monitor window, or with its cross or `Esc`.
  A click on the pull bar and `/atw focus` open it, or bring it to the front.
- The **list is the same**: the same lines, order, tooltips and [pinning click](#following-a-mob). A click leaves the
  window open; a click on the monitored mob does nothing.
- **Move** it by its title bar and **resize** it from the dashed corner. It keeps its own place, size and *Auto height*
  (as high as its mobs, from 3 lines to [[Rows at most|Settings#window]]; a resize by hand turns off only its own). The
  **lock**, the **scale**, the theme, the colours and the marks are those of the Monitor window. `/atw reset` puts both
  windows back.
- It works **with the Monitor window closed** too, and opens and closes in combat. Out of combat it keeps the
  [last fight](#after-the-fight), or says that the mobs of a fight appear there. The rules of *Show the window* do not open or close it.
- With [[zero-clutter|Threat-Monitor#zero-clutter]] it follows the pull bar: when the bar steps aside in a fight (alone,
  a healer or damage dealer in a raid, nothing to read) **so does the window**, and it comes back with the eye button,
  the Mobs button, `/atw focus`, a group or a danger to you. Set *Pull bar* to *Always* to keep it. In the minimal
  combat view its footer steps aside too, until it has a warning.

Turning *Mob window* off brings back the single window; turning *Track other mobs* off hides the mob window and its
button.

## Before a pull

> **In the addon from `v1.0.0`**, off until you turn it on. The line comes only if the game lets an addon read the enemy
> nameplates out of combat (probe P13). Not verified in game.

Turn on **Count hostile nameplates before a pull** in the [[Dungeon Focus card|Settings#dungeon-focus]] (off by
default). **Out of combat, in a group or an instance**, a line then stands where the pull bar stands in a fight (under
the bar of the last fight, while that one is there):

![The line before a pull: how many hostile nameplates are not in combat, a hypothesis (behind a switch)](../specs/mockups/previews/focus-preaggro-nebula.webp)

| The line says | What it means |
|---|---|
| *3 hostile not in combat · may join a pull · hypothesis* | three enemy nameplates are hostile, attackable and not in combat. The count is calculated; that they may join is a **hypothesis** |
| *At least 3 hostile not in combat (2 unreadable) · …* | two more nameplates could not be read |
| *No hostile out of combat on nameplates · not a guarantee* | none was counted. **This does not mean it is safe** |
| *Enemy nameplates are off · nothing to count* | press the game's nameplate key to turn them on; the addon never does |
| *Pre-pull: Unknown · …* | the game keeps the answers secret or does not give them |

In a narrow window the line is shorter (*3 hostile · may join a pull · hypothesis*); its tooltip always has the whole
sentence.

**What can never be known before a pull**: how far a mob is, how close you can go before it notices you, where a
patrol walks, and which mobs come together. The addon counts nameplates and nothing else: it names no mob, marks no
plate and says no distance. A mob without a nameplate is not counted, and one in another room that has a nameplate is.

The line disappears when a fight starts and is not there alone in the open world, in the demo, or while the window is
closed (with *In combat only* the window is closed out of combat).

## What the game must allow

The mobs are found through your focus, the bosses, your group's targets and the **enemy nameplates** (the game's
nameplate key shows them; the addon never turns them on). When the game does not let an addon read some of them, the
view reduces itself and says what it can do, with the reason in the tooltip:

| The bar says | What it means |
|---|---|
| *Focus and boss only* | only your focus and the bosses answer |
| *Only your target can be read here* | no other mob answers: only the monitor works |
| *Threat cannot be read here* | not even your target can be read |

Which of these happens depends on the answers of the M0 probe: which sources reply at all, whether the identity of mobs
is hidden in instances, whether their threat is secret. Until it is run, nothing here is verified in the game. The
Dungeon Focus is **only shown**: nothing of it is saved or recorded, and at most 8 mobs are followed at once.

## Alerts

The bar is enough to see the other mobs, so by default the [[alerts|Alerts-and-Coach]] speak only about the monitored
one. Turn on **Alerts about other mobs** in the [[Alerts card|Settings#alerts]] to be warned when another mob goes onto
someone who is not a tank, when someone is about to pull one, when no tank has picked one up, or when your own threat on
one is very high: see [[Alerts about other mobs|Alerts-and-Coach#alerts-about-other-mobs]].

## Settings and demo

The [[Dungeon Focus card|Settings#dungeon-focus]] of Settings turns it off, sets how many mobs are followed, whether
nameplates are used and whether the mobs have a window of their own. [[Demo mode|Threat-Monitor#demo-mode]] (`/atw demo`) adds an invented pull of five mobs beside the
demo golem, to see the bar and the list without a fight; a mob cannot be pinned there.

*Design previews, not screenshots: drawn from the addon's own layout and texts, with invented mobs, because the addon has not been run in the game yet ([all previews](https://github.com/Finland6738/azeroth-threatwarden/blob/main/docs/specs/mockups/previews/README.md)).*
