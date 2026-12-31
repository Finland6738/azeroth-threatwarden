# Threat Replay

> **Not verified in the game yet.** The replay shows only what was recorded.

## At a glance

| What you see | What it means | What to do |
|---|---|---|
| a chart of threat over time | each player's percentage during the fight | drag the cursor, or press play |
| markers on the chart | events: tank changes, alerts, gaps in the readings | click one to jump to it |
| dashed or broken lines | gaps and estimates, drawn apart from real readings | trust the solid parts; hover the rest for why |

The replay shows how threat moved during a fight the addon [[recorded|Combat-Reports]]: a chart over time, the events,
and what was recorded at the moment you choose. It only reads the recording: it never reads the game and changes
nothing in it. It has a window of its own, apart from the main window.

![The replay of a fight with threat values: the chart, the controls, the events and the detail at the cursor](../specs/mockups/previews/replay-values-nebula.webp)

![A selected event: the window of 5 s around it and its missing data](../specs/mockups/previews/replay-event-nebula.webp)

![The replay when only the state is readable: lanes and states, no percentages](../specs/mockups/previews/replay-state-nebula.webp)

![The replay when nothing was readable, and why](../specs/mockups/previews/replay-unknown-nebula.webp)

*Design previews, not screenshots: drawn from the addon's own layout and texts with invented fights, because the addon
has not been run in the game yet ([all previews](https://github.com/Finland6738/azeroth-threatwarden/blob/main/docs/specs/mockups/previews/README.md)).*

## Opening it

The replay can be turned off in the [[Features page|Settings#features]],
by its own switch or by those of the timeline and the reports: an open replay then closes and `/atw replay` says which one
is off.

- **Replay** in the card at the top of a report, in the [[Reports window|Combat-Reports#the-reports-window]]. It is off, with the reason in its
  tooltip, for the fight being recorded and for a damaged recording.
- A click on the report's **Timeline** card opens the replay at that moment.
- **Last replay** in the menu of a right click on the minimap button (or the Addon Compartment entry) opens the latest
  finished fight.
- `/atw replay` opens the latest finished fight; `/atw replay 2` opens the second one of the list (1 is the newest).

A long fight appears after a moment (*Building…* first), and its chart fills in over a fraction of a second, also after
a zoom or a change of size; the game does not stop for it. During a fight it takes a little longer, because the addon then
works less in each frame.

The window starts in the centre; move it by its title bar and resize it from the dashed corner (from 640 × 420 to
1400 × 1000). Its place, its size and the playback speed are remembered for each character.

## The chart

| What you see | What it means |
|---|---|
| a **solid line** | two readings taken at the recording's pace |
| a **dashed line** | an **estimate**: the two readings are further apart, with nothing unknown recorded between them (up to 10 s) |
| a **hatched band** | a **gap**: nothing is known there, and the reason is in it or in its tooltip. No line crosses it |
| a plain band | out of combat |
| thin lines at two heights | the Warning and Danger thresholds of that recording, and the 100 % line |
| the strips under the chart | who held the enemy, and each member's state |
| the icons under them | the events; icons close together are grouped with their number |

Every point is a reading the addon really recorded: nothing is averaged or filled in. Hold the mouse over the chart to
see each value with its category; **drag** to select an interval and see its summary, **right click** to clear it, use
the **wheel** to zoom, and click to move the cursor there. Up to six members have a line: click a name in the detail to
show or hide it.

## Controls

| Button | Key | What it does |
|---|---|---|
| bar and triangle, left | `Home` | go to the start |
| two arrows, left | `Up` | previous event |
| one arrow, left | `Left` | one recorded moment back |
| play / pause | `Space` | play or pause |
| one arrow, right | `Right` | one recorded moment forward |
| two arrows, right | `Down` | next event |
| bar and triangle, right | `End` | go to the end |
| 1× 2× 4× 8× | `1` – `4` | playback speed |
| | `Shift` + `Left` / `Right` | 5 s back or forward |
| **Zoom to selection**, **Whole fight** | | show only the selected interval, or everything again (in a narrow window these are icons) |

The keys work **only out of combat and while the pointer is over the window**; every other key goes to the game.
`Esc` closes the window, in combat too.

## Events and details

The **event list** has three filters: *Key events*, *Alerts & tips* and *All*. During playback the last event passed is
highlighted and kept in view (for 3 seconds after you scroll, the list stays where you put it). Click an event to jump to
it: the 5 seconds before and after are selected, and the detail lists the readings around it and **what is missing** in
that window, or says that nothing is.

The **detail** shows what was recorded at the cursor: the enemy, whether values were readable, whether you were in
combat, who held the enemy, and each member's state and reading. An old reading appears as an estimate with its age
(*~61.0 % · 1.8 s before*); without a reading it says why and since when (*No reading since 1:10.2: secret value*). Hold
the mouse over a line to see its category. Each event in the list carries the mark of its category; an alert or a tip
may also be *predicted* (from the trend of the readings) or a *hypothesis* (something the game cannot confirm).
A narrow window shows one of the two panels, with the *Events · Details*
selector.

## Opening on an aggro loss

**Open in replay** on an *Aggro lost* card of a report ([[Why did we lose aggro?|Combat-Reports]]) opens the replay with
the cursor at the **start of the seconds before**, paused: the loss is the selected event, the 5 seconds before and
after are selected and in view, the member who took the enemy and the one who held it are among the lines of the chart,
and the detail lists the same facts as the card, ending with *The cause is not known.* **Play** shows those seconds up
to the takeover and beyond (not during combat). On the chart, the tooltip of the loss's icon adds the highest recorded
percentage, the change with its trend and the same sentence.

![The replay opened on an aggro loss](../specs/mockups/previews/replay-aggro-lost-nebula.webp)

*A design preview, not a screenshot, with an invented fight.*

## During combat

The playback pauses when a fight starts and **Play** stays off until it ends; seeking, picking an event and reading the
detail still work. The window takes no keys then, and it never opens or closes by itself.

## Limits

- Nothing is rebuilt: if the game did not give a value, the replay shows a gap, never a guess. It says what happened and
  when, never why.
- A recording holds only what the monitor read at its rate (2 times a second by default). What can be read on WoW Forever
  during real group fights is not verified yet: it may be percentages, only the threat state, or nothing at all. The
  replay shows whichever it was.
- A fight interrupted by a `/reload` has a badge, and the buttons *Continued from…* and *Continues in…* open the other
  part. A recording that reached its limit shows where the samples stopped.
- A deleted recording closes its replay.
