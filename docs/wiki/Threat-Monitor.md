# Threat Monitor

> **Not verified in the game yet.** Which threat data WoW Forever gives an addon is still to be checked, so the
> monitor is made for every answer: values, *state only*, or *Unknown* with the reason. The thresholds and the reading
> rate are provisional.

## At a glance

| What you see | What it means | What to do |
|---|---|---|
| a row per player, with a bar and a percentage | their threat on the mob; 100 % pulls aggro | watch your own row, the one with a ring |
| **Safe** (**Ward** for the tank that holds it), **Warning**, **Danger** or **Unknown** | how close each one is to taking the mob | ease off at Warning, stop for a moment at Danger |
| `?`, a dashed bar, or `—` | the game gave no number, or only the state | hold the mouse over the row to read why |

The **Monitor** window shows who threatens the mob you are fighting. It reads the game while you are in combat, a mob is
monitored and the window is open. By default the window opens by itself when a fight starts or you join a
group ([[when the window shows|Settings#monitor]]); thresholds, rate, order and the rest are in the
[[Monitor card of Settings|Settings#monitor]].

![The monitor with threat values: one damage dealer in WARNING, one in DANGER](../specs/mockups/previews/monitor-values-nebula.webp)

## The header

- The **mob**: the enemy you target or, if you target a friend (a healer selecting the tank), the friend's target. Its
  kind (*Elite*, *Rare*, *Boss*) is written next to its name.
- **Your state**, with an icon and a word.
- **Tank**: who holds the mob. If nobody in your group holds it you read *(not in the list)* after the name, and
  *Unknown tank* when nothing readable says who it is.
- **Margin**: for a damage dealer or healer, how far you are from 100 % (taking aggro); for the tank, how far the
  second one is from 100 %.

A strip with [[alerts and advice|Alerts-and-Coach]] sits under the header. In a pull with several mobs a bar under the header opens the [[Dungeon Focus|Dungeon-Focus]], and a pin
next to the mob's name marks a mob you chose to follow from its list. The **Mobs button** in the title bar opens that list, or [[the mob window|Dungeon-Focus#a-window-of-its-own]] if you turned it on: then the
players and the mobs are on screen together.

## The list

One row for each unit on the mob's threat list (you, your pet, your party or raid):

| Part of a row | Meaning |
|---|---|
| Strip on the left, badge on the right | the state: **Safe** (**Ward** for the tank that holds the mob), **Warning**, **Danger** or **Unknown**, always with an icon and a word |
| Role icon, shield icon | the assigned role; the shield marks who holds the mob |
| Name | the class colour (your own row has a ring around it) |
| Bar and number | the scaled threat: 100 % means pulling aggro. The ticks are the Warning (82 %) and Danger (91 %) thresholds, or yours |
| Arrow | the trend of the last seconds (an *estimate*); `~2 s` means *may take aggro in about 2 s* (a *prediction*) |
| `?` and a dashed bar | unknown: hover the row to read why |
| `—` and no bar | *state only*: the game gives the state but hides the numbers |

Hover a row to see every value with its kind (*detected*, *calculated*, *estimated*, *predicted*) and, for anything
missing, the reason (*Secret value*, *Not available*, *Insufficient data*, *Stale*). A narrow window drops the role
icon, the trend and the bar before the words.

Click **Sort** to change the order: *Percentage*, *Absolute threat* (only where the game gives it), *Risk*, *Recent
change*. Unknown rows are always last. **Me on top** keeps your row first. The order changes at most once a second, and
at once when someone enters Danger. Both choices are saved. When the list does not fit, the last line says *+N more* and your row stays visible.

![The tank's view, with the margin over the second](../specs/mockups/previews/monitor-tank-warden.webp)

## The height of the window

**Auto height** (on, in the [[Window card|Settings#window]]) makes the window as high as what it shows: from 3 rows to
**Rows at most** (10, you can choose 3 to 25). With more units than that, the last line says *+N more*. The top edge
stays where you put the window and it grows downward; near the bottom of the screen it moves up only as much as needed
and goes back when it gets lower. It grows at once; in a fight it gets lower **2 seconds** later, so a member who leaves
and comes back does not make it jump, and out of combat at once. With the [[Dungeon Focus|Dungeon-Focus]] list open it
follows the mobs of that list. **Resize it by the dashed corner** and *Auto height* turns off, keeping your size; turn it
on again in Settings or with `/atw reset`. The Reports window and the Settings window keep their own sizes.

## The states

| State | For a damage dealer or healer | For the tank holding the mob |
|---|---|---|
| **Safe** | below 82 % | the second one is below 82 % |
| **Warning** | from 82 %, or predicted to reach 91 % within 3 s | the second one is from 82 % |
| **Danger** | from 91 %, or holding the mob | the second one is from 91 %, or has more threat |
| **Unknown** | the game gives nothing readable, or the data is old | the same |

**Who is a tank.** A tank is a unit with the tank role in your group. Holding an enemy without that role is always
**Danger**, whatever the percentage says, and so is holding one when you play alone: then nobody is a tank, even with
the role. A tank in a group made by hand needs the role set (*Set Role* on the portrait menu), or reads Danger too;
`/atw debug` says how many tanks the addon sees. The one exception is your own pet in a group with no tank at all, or
alone: holding the enemy is its job.

**Ward.** A tank that holds the enemy with a safe margin reads **Ward** instead of Safe, in mauve (pink in the
red-green palette) with a magnet: *you are holding it*. It is Safe in another look, so alerts, the Coach, recordings and
reports treat it as Safe; when the margin shrinks it turns to Warning and Danger as above. The plates, the Dungeon Focus
and the mouse cursor show it too.

The thresholds come from play: from **82 %** a damage dealer or a healer eases off (fewer casts, less damage or
healing, or lower spell ranks), from **91 %** they stop damage or healing for a moment; the
[[alerts and the Coach|Alerts-and-Coach]] say so. You can change them in [[Settings|Settings#monitor]]. A state rises at once and falls only after a second, so it does not flicker.

## The heatmap

![The heatmap of the rows: a tint of each state, stronger near the next one](../specs/mockups/previews/monitor-heat-nebula.webp)

**The names.** Players are shown with name and surname, when the game gives both. A name too long for its column ends with
"…": the tooltip of the row has it whole. Older recordings hold first names only, and show those.

**The rows.** Each row gets a light tint of its own state behind its name, bar and badge, stronger as it nears the next
state. It only repeats what the badge says: the icon and the word stay, and a row whose state is **Unknown** has no tint
at all.

| Tint | When |
|---|---|
| none | Unknown; Safe below 50 % (for the tank holding the mob: the second below 50 %); Safe when the game gives only states |
| very light | Safe from 50 % |
| light | Warning below the middle of the two thresholds (86.5 % with 82 and 91), or when the game gives only states |
| medium | Warning from that middle |
| strong | Danger, which includes whoever holds the mob without being a tank |

A row changes tint at most once a second while its state stays the same, and a border has 2 points of margin, so the
tint does not flicker; a change of state (Danger above all) changes it at once. The change fades in 120 ms when
animations are on; it never flashes. The text stays readable on the strongest tint in every theme. The rows of the
[[Dungeon Focus|Dungeon-Focus]] get the same tint for a mob in **Warning** (light) or **Danger** (strong), and none when
it is Safe or Unknown. The [demo](#demo-mode) shows it too.

**The game's raid frames (off by default).** With *Mark the game's raid frames* on, the addon draws a **mark** over the
game's own party and raid frames (the *Compact Raid Frames*) of whoever is in **Warning** or **Danger**, or holds the mob
without being a tank: a border of their state's colour and a small badge with the icon and the word on the top edge.
Safe and Unknown get nothing. The marks never take the mouse: clicks, menus and click-casting stay the game's. They are
not shown in the demo.

How it stays out of the game's way: the marks live in a separate frame of the addon on top of the screen. The addon
never changes, hooks or attaches anything to the game's frames: out of combat it only **reads** where they are and whose
they are, and copies that. In combat the places stay as they were copied; if the group changes during a fight (someone
joins, leaves or moves) the frames may have moved, so **every mark hides until the fight ends**. Frames of other addons
that replace the game's raid frames get no marks.

> **The risk, said plainly.** The game's raid frames are protected code. An addon that writes into them can make the
> game block an action ("*action blocked by an addon*") or break the frames in combat; this one only reads them and
> should not, but it has **not been tried in the game yet**. If the game ever reports a problem with an addon while the
> marks are on, **turn them off**: [[Settings → Heatmap|Settings#heatmap]] → *Mark the game's raid frames*. `/atw debug`
> (section *Heatmap*) counts any blocked or forbidden action seen while the marks are on; please include it in a
> [[bug report|Reporting-Bugs-and-Feedback]]. If the game blames the marks even once, the option will be removed and the
> tint of the rows stays.

## When the game hides the numbers

![State only: states without percentages](../specs/mockups/previews/monitor-state-nebula.webp)

In **state only** mode the game tells who holds the mob and each one's state, but no numbers: no bars, no margin, no
trend, and the footer says *State only*.

![Threat data unavailable](../specs/mockups/previews/monitor-unknown-warden.webp)

When nothing is readable you see **Threat data unavailable** with the reason: never an invented number, never an empty
bar that looks like 0 %.

## Before and after a fight

![No target](../specs/mockups/previews/monitor-no-target-nebula.webp)

Without an enemy the window says *No target*. Out of combat, before your first fight, it says *Not in combat*.

**The last fight stays until the next one starts.** When a fight ends, the window keeps the last valid readings: the mob, who
held it, and the rows with their percentage, margin and state, in the same order. You can change or clear your target, and
the group can change: they stay. When the next fight starts they go at once.

They are the readings **of that moment**, not of now, and the window says so:

| What you see | What it means |
|---|---|
| **Last fight** next to the mob's name, and muted colours | this is not live; the icons and words of the states still read as before |
| *Ended 25 s ago · last readings, not live* at the bottom | how long ago the fight ended (in a narrow window the second half is in the tooltip) |
| *Target died* (or *Target lost*) *· last readings, not live* | you are still fighting, the mob you followed is gone and you follow no other; target another mob and the window is live again |

There is no trend, no prediction and no tint on these rows, and hovering one says how old its reading is. A unit that could
not be read stays *Unknown* with its reason. If nothing could be read in the whole fight, nothing is kept: the window says
*Combat ended*, *Target died* or *Target lost*. Nothing of this is saved: a `/reload` clears it. The *Last fight* **button**
at the bottom right is another thing: it opens the [[report|Combat-Reports]] of your latest recorded fight.

## Zero-clutter

The window shows what helps now and puts the rest away. Everything is set on the
[[Combat view card|Settings#combat-view]].

**The minimal view in combat.** From the start of a fight to its end, in the Monitor window, the tabs, the list header and
the footer are out. The title bar (move, lock, close), the mob, your state, the rows and the Coach strip stay. The
footer comes back, until the end of the fight, as soon as it warns: few or old readings, a reduced reach of the other
mobs, the demo. The data quality is also in the tooltip of the state pill.

![The minimal combat view in a party](../specs/mockups/previews/monitor-minimal-nebula.webp)

**Parts that follow your group and role** (with *Smart*):

| Situation | Pull bar | Coach strip |
|---|---|---|
| Alone | out; it comes back if you join a group | no room until the first message of the fight |
| Party | shown | shown |
| Raid, tank, or a role that cannot be read | shown | shown |
| Raid, healer or damage dealer | out; it comes back, until the end of the fight, when another mob is a danger to you | shown |
| A group where no other mob can be read | out | shown |

The group role is the one your group gives you, never guessed. The reach of the other mobs is the one known when the
fight starts. During the [demo](#demo-mode) only the minimal view applies, so that the invented pull is seen.

**How to bring every part back:**

- **One click on the eye button** in the title bar, there while something is out: everything is shown until the end of
  the fight. Its tooltip says what is hidden and why.
- Type **`/atw view`**: the same. With nothing hidden it opens the Combat view settings.
- `/atw focus` (and the Mobs button) brings back the pull bar and opens its list, or the
  [[mob window|Dungeon-Focus#a-window-of-its-own]], which steps aside with the bar.
- To keep them for good: turn *Minimal view in combat* off, or set *Pull bar* or *Coach strip* to *Always* on the
  [[Combat view card|Settings#combat-view]].

![Alone in combat: the Coach strip has no room, and the tooltip of the eye button says why](../specs/mockups/previews/monitor-minimal-solo-warden.webp)

**What is never hidden:** the state pill, your state with its word and icon, a row that is *Unknown* with its reason, your
own row, an alert, and the mark of the demo. During a fight a part can only come back, never go; the top edge of the
window stays where you put it.

## Demo mode

Type `/atw demo`, or press **Start the demo** in the Monitor card of Settings, to watch an invented fight without being
in one: a *Demo golem*, an invented tank, healer and damage dealer, and you. Warning, Danger, a tank that loses the
mob and takes it back, and the predictions show up in turn, then the fight starts again. Use it to see what the monitor
looks like and to try the settings.

![Demo mode: an invented fight, said to be one](../specs/mockups/previews/monitor-demo-nebula.webp)

- The pill says **Demo**, the footer says *DEMO · invented fight, not the game* and the tooltips say the values are
  invented.
- Nothing is read from the game, and the demo saves nothing. What you change meanwhile (a setting, the order of the
  list, the window's place) is saved as usual.
- It ends with `/atw demo stop` (or `/atw demo` again), when you close the window, and **by itself as soon as a real
  fight starts**. It cannot start during combat and does not survive a reload.
- With the *Threat Monitor window* turned off in the
  [[Features|Settings#features]] page the demo says so and does not start, and a demo in progress ends.

## The footer and the title bar

The footer says how old the data is and how many reads of the last 10 s were usable
(*0.2 s ago · 96 % valid (10 s)*). At its right, **Last fight** opens the [[report|Combat-Reports]] of your latest
finished fight; where the words do not fit it is a small clock icon. It is greyed, and its tooltip says why, while
there is no finished fight. If the footer's text is cut, hold the mouse over it to read it all. The pill in the title bar
says *Idle*, *Live*, *State only*, *Unavailable* or *Demo*.

You can choose colour-blind friendly state colours and show the small marks as words only or icons only:
[[Settings → Accessibility|Settings#accessibility]].

*Design previews, not screenshots: drawn from the addon's own layout and texts, with an invented fight, because the addon has not been run in the game yet ([all previews](https://github.com/Finland6738/azeroth-threatwarden/blob/main/docs/specs/mockups/previews/README.md)).*
