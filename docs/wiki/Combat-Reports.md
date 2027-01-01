# Combat Reports

> **Not verified in the game yet.** Reports hold only what the monitor could read during the fight.

## At a glance

| What you see | What it means | What to do |
|---|---|---|
| the **Reports** window: a list of fights | every recorded fight, newest first, with your worst state | click a fight to open its report |
| a card for each member | how often and how long they were in Warning and Danger | find who came close to pulling, and when |
| an *Aggro lost* card | a non-tank took the mob at that moment | open the replay at that moment to see how |

The addon records what the monitor read during a fight and shows a short report of it, in the **Reports** window.
Everything stays on your computer. The recordings keep the names and surnames of your companions
([[Privacy and Data|Privacy-and-Data]]).

## The Reports window

The reports have a window of their own, beside the Monitor. Opening it, closing it or moving it changes nothing in the
Monitor. It never opens by itself, also not after a reload. After `v1.3.0` the reports are
[[a folder of their own|Installation#a-sixth-folder-after-v130-reports]]: the first opening after a login takes a moment longer.

| | |
|---|---|
| Size | 960 × 640 at first, never smaller than 480 × 420 or larger than the screen; resize it from the dashed corner |
| Place | the first time beside the Monitor, on the side with more room; then where you leave it, for each character |
| Title bar | the **gear** (Settings), the lock and the cross. The lock and the scale are those of the Monitor |
| Closing | the cross, the word **Reports** in the Monitor again, or `Esc` |
| `/atw reset` | puts its place and size back, without opening it |

**`Esc` closes one window at each press**: first an open menu, question or export box, then Settings, then the windows,
the last opened first.

## Opening a report

- the word **Reports** beside *Monitor* at the top of the Monitor window;
- **Last fight** at the bottom of the Monitor: the report of the latest finished fight;
- a right click on the minimap button (or the Addon Compartment entry), **Last report**;
- *Open report* in the notice that appears for a few seconds in the Monitor after a recorded fight (on by default, in
  the [[Recording card|Settings#recording]]);
- or the command `/atw reports`.

![The Reports window: the table of the recordings](../specs/mockups/previews/reports-list-nebula.webp)

![A report with threat values, each metric with its category](../specs/mockups/previews/report-values-nebula.webp)

![A report when only the state is readable: no percentages](../specs/mockups/previews/report-state-nebula.webp)

![A report when nothing was readable, and why](../specs/mockups/previews/report-unknown-nebula.webp)

*Design previews, not screenshots: drawn from the addon's own layout and texts with invented fights, because the addon
has not been run in the game yet ([all previews](https://github.com/Finland6738/azeroth-threatwarden/blob/main/docs/specs/mockups/previews/README.md)).*

## What gets recorded

By default a fight is recorded only **in a group or an instance**; you can change this, the rate and the limits in the
[[Recording card|Settings#recording]] of Settings. Pulls less than 5 seconds apart are one recording, and a fight
shorter than 3 seconds is not kept. Nor is a fight in which the monitor had no mob to read: it follows your target, or
the target of your friendly target, so a healer who heals with the mouse over the frames and targets nobody has no
recordings. Target the tank to have them. The recording stores only what the monitor read: nothing is filled in afterwards.

With the page [[Features|Settings#features]], or on the Recording card, turning off *Record fights*
closes the fight being recorded and keeps it, and stops the addon listening to the game for the recording; the recordings
you have stay and can be read. The recording does not need the Monitor window: with the window turned off a fight is still
recorded.

## The table

The header says how many recordings there are and about how much space they take (an estimate). The recordings are in a table, the
newest first: **When**, **Place**, **Enemy**, **Length**, **Your worst** state, **Aggro lost**, **Readable** (the share of the fight
the game let the addon read) and **Actions**. What the game did not let the addon read is shown as unknown (*Hidden*, *Unknown*, a
dash or *None*), and the tooltip of the row says why. A click on a header sorts by it, a second click reverses the order; what is
unknown stays at the bottom. The count under the table says which rows are on screen; scroll with the wheel or drag the bar.

The four icons of a row open the **report**, start the **replay**, **export** the fight and **delete** it; hold the mouse over one for
its name and, when it is off, the reason. In a narrow window the place and the enemy join the first column and then *Readable* goes;
the icons always stay inside the window.

Badges, after the time:

| Badge | Meaning |
|---|---|
| Recording | this fight is still open: its report comes when it ends |
| Interrupted | a `/reload`, a logout or a crash stopped the recording; the length says *at least* |
| Limit reached | the samples stop before the end |
| Continues | it follows an interrupted recording |

![The Reports window at its smallest, and the empty list with its reason](../specs/mockups/previews/reports-narrow-nebula.webp)

## The report

A click opens the report in place of the table, and **All recordings** goes back to the table where you left it. A long report is built
over several frames (*Building report…*), in combat too: the game does not stop for it, so the report of a very long raid fight appears
after a moment (more on a slow computer), then its timeline and its analytics one after the other. During a fight the report and the
timeline take a little longer. For the same reason the table may show the summary of a long fight a moment after it ends, and not
during the next fight. It has a **Fight** card (duration, main enemy, tanks observed, tank changes, aggro losses, data quality,
deaths, alerts) and a **Members** table: for each member observed, the rises to and time in Warning and Danger, the highest percentage
recorded, the aggro taken and the data quality. Each value has the letter of its category (**D** detected, **C** calculated, **E**
estimated); a measure nobody has is listed once under the table, with the reason. With the
[[role signals|Alerts-and-Coach#role-signals]] on, the report has one more line, **Percentage drops**.

Every metric has a **category marker** (*detected*, *calculated*, *estimated* or *unknown*); hold the mouse over it to
see what the category means and why a value is missing:

- **Not available**: the game never gave it during this fight (for example percentages when only the state is
  readable).
- **Insufficient data**: there was too little of it.
- **at least …**: part of the time was unknown, so the value is a lower bound.

The report says what happened and when; it never says why.

### Percentage drops

The line counts the times a member's percentage fell by at least 25 points in a second, from at least 50 %, between
readings with no gap and no change of who held the enemy, and says when, on which enemy and *from 88 % to 40 % in 0.5 s*
(six lines at most, then *and N more*). It is **calculated** from the recorded rows, at the step of the recording (so a
drop is seen with the readings the recording keeps, not the faster ones of the live monitor) and always from the
percentage. The report never says *probably*: it does not say what caused a drop, and the live tip about it, a
hypothesis, is not in the report. *No drop recorded* is a fact; with only the state readable the line says *Not
available*, and with too few readings *Insufficient data*; with part of the time unknown the number is a lower bound
(*at least*). The export, the comparison, the timeline and the replay do not change.

## Timeline and replay

Under the first card of a report a **Timeline** card shows the whole fight: the threat of up to six members, who held the
enemy and the events. A click on it opens the [[Threat Replay|Threat-Replay]] at that moment; the **Replay** button of
the first card opens it from the start. Both are off for the fight being recorded.

The report and each of its parts can be turned off one by one in the
[[Features page|Settings#features]]; nothing recorded is deleted.

![The report with the Timeline card and the Replay button](../specs/mockups/previews/report-timeline-nebula.webp)

## Analytics

A report also has an **Analytics** card, and the tab a page that compares fights against the same enemy:
[[Threat Analytics|Threat-Analytics]].

## Why did we lose aggro?

For each time a member the monitor did not treat as a tank took the enemy, the report shows an **Aggro lost** card, in
time order, after the **Fight** card. The first three are open; *and N more aggro losses* opens the others (at most 20
cards, and the report says how many are left). A card tells **what the recording holds** about the 5 seconds before:

![The Aggro lost cards of a report](../specs/mockups/previews/report-aggro-lost-nebula.webp)

![An Aggro lost card when only the state is readable](../specs/mockups/previews/report-aggro-lost-state-nebula.webp)

*Design previews, not screenshots, with invented fights.*

| Line | What it says | Category |
|---|---|---|
| the first lines | who took the enemy, from whom (*tank* when the monitor treated them as one), when; and what came after | detected, calculated |
| Highest recorded | the highest percentage recorded for the taker; between two readings it may have been higher | detected |
| Readings, Change, Points from holder | the first and the last reading, the change between them and how many points the holder was ahead | detected, calculated |
| Trend | how fast the readings rose, with its confidence | estimated (`~`) |
| States, Holder before, Also above Warning | the states of the taker and of the others, and who held the enemy before | calculated, detected |
| Alerts, tips, deaths | what was recorded in those seconds (up to six, then *and N more*) | detected |
| Missing | the gaps of those seconds, with their reason, or *No missing data in this window* | |

The window is shorter, and says why, when the fight or the enemy changed less than 5 seconds before, or the enemy had
just changed hands. **A gap is never crossed**: after one, the change and the trend count only the readings after it,
or say *Not available* with the reason. When only the state was readable the card shows who, when and the game states,
without numbers.

**What the card cannot say.** Every card ends with **The cause is not known.** WoW Forever gives addons no combat log,
so a resisted or missed taunt, a threat drop or a newly pulled enemy cannot be seen. The percentages are **relative to
whoever holds the enemy**: a rising number may come from the taker's threat or from the holder's, and the recording does
not keep the tank's own threat. The card describes; it never says whose fault it was. Hover a line to see its category,
reason and window.

**Open in replay** opens the [[Threat Replay|Threat-Replay]] at the start of those seconds, with the loss selected. For
a loss right after a `/reload`, **Previous recording** opens the report of the part before.

The [[export of a fight|Threat-Analytics]] has every loss too, and the comparison their median peak.

## Deleting

**Delete recording** in a report, **Delete all...** at the top of the Reports window and *Delete all recordings* in the
[[Recording card|Settings#recording]] ask in the same way: a question says how many recordings and about how much space,
and that it cannot be undone. **Cancel** comes first; the button that deletes says what it does and wakes half a second
later, so a double click deletes nothing. Only the recordings counted in the question are deleted: one that ends while
it is open is kept. The recording being made cannot be deleted. Deleting removes the names from the saved data.

![The question before the recordings are deleted](../specs/mockups/previews/reports-delete-nebula.webp)

## Nothing to show

With no recordings the window says why: *Recording is off*, *Recording only in a group or an instance* (or *only in an
instance*), or that your saved data is read-only. If the saved data was written by a newer version of the addon, the
recordings are shown but cannot be changed. A damaged recording is set aside and counted; the others are not touched.
