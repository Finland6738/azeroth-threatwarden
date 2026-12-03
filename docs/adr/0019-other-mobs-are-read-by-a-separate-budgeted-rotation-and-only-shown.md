# 0019. Other mobs are read by a separate, budgeted rotation and only shown; the monitor keeps one mob

- Status: Accepted (M7.1, before the M0 probe: a conditional go; to verify in M0: P5, P6, P9, P10; updated in M11.1)
- Date: 2026-11-27

## Context

M7 adds multi-target tracking and a Dungeon Focus view (the owner's specification §5.6): several mobs of a pull, the
risk of losing each one, a click to monitor one of them. Its roadmap gate needs the probe to show that the threat of
mobs other than the target can be read (P5, P6); the probe has not been run, and the owner's standing decision D7 is to
proceed and design for every outcome. Since M2 the monitor follows exactly one mob (the target or the target of
target), and the alerts, the Coach, the recorder, the report, the timeline and the analytics are all built on that one
mob's rows and keys. Four questions had to be settled before the modules are written:

1. **One monitor for many mobs, or one monitor and a second reader.** The scanner could read every unit on every mob,
   and every module downstream would have to learn which mob a row belongs to; or the monitor could stay as it is and
   another module read the other mobs.
2. **The cost.** A raid of 40 units on 8 mobs is 320 threat reads per pass; the monitor's own 40-unit tick is already
   above the budget proposed for P10 in the offline measure of M2.7.
3. **Identity.** Nameplate tokens are reassigned as plates appear and vanish, the members' targets change every few
   seconds, and GUIDs may be secret in instances (P9): a mob must keep one key, and the same mob must not be shown
   twice.
4. **What the probe may close.** Other mobs might answer with values, with the state only, with secrets, or not at
   all, and only some tokens might answer.

## Decision

1. **The monitor keeps one mob.** `Data/TargetTracker.lua`, `Data/ThreatScanner.lua`, the model, the states, the
   alerts of the monitored mob, the Coach and the recorder are unchanged. A new `Data/MobTracker.lua` reads the other
   mobs on a tick of its own (`"mobs"`, 2 Hz), and `Data/MobRisk.lua` gives each one a state and a reason with the
   monitor's own thresholds, hysteresis and dwell. The monitored mob's row in the list is built from the monitor's rows,
   never read twice.
2. **A bounded rotation.** At most 8 mobs (2 to 12, a setting), at most 40 reads per tick (48 until M7.4 measured it), at most 10 units per mob
   read (the player, the pet, the designated tanks and the last holder always, the others in turn); events only move a
   mob to the front of the next tick, never read outside it; a mob whose reads are all secret is read again after
   5 s. No trend or prediction on other mobs (with the `timetopull` switch on, see the update of 2026-11-30).
3. **Keys from GUIDs, tokens only when stable.** A mob is `mob:<GUID>`, the TargetTracker's own key, with the tokens
   that name it now (focus, boss, nameplates, the members' targets), checked against the GUID before every read and
   found again with `UnitTokenFromGUID`. Without a readable GUID only `focus` and `boss1–5` are used, compared with
   `UnitIsUnit` when the client permits it; otherwise only the target. The *reach* of the tracker (all mobs, focus and
   boss only, the target only, nothing) follows from the readings of the current fight and is always shown with its
   reason.
4. **Only shown, never saved; a click pins.** The list is not recorded and adds no session data; four settings (account
   schema 6) are the only new saved keys. A click on a mob pins it as the monitor's mob (a rule before the target's,
   released by the player, a new hostile target, its death or the end of the fight); no protected function is called.
   Alerts on other mobs exist only with `alerts.onlyTarget` off and are not recorded.
5. **The probe changes constants, not the design.** Which sources are on (`MobTracker.SOURCES`), the rate and the
   budget (`MobTracker.RATE`, `READ_BUDGET`) and, with the owner, the `multitarget` switch are the only places M0.7
   touches; every outcome already degrades by itself.

The detailed rules are in [SPEC-07 §0–§2](../specs/SPEC-07-multi-target-heatmap-profiles.md) (Italian).

## Alternatives considered

- **One scanner for every mob.** One reading path, but every downstream module (states, alerts, Coach, recorder,
  report, timeline, analytics) would need a mob dimension, the recordings a new format, and the monitor's cost would
  grow with the number of mobs.
- **Every unit on every mob, every tick.** Complete, but 320 reads per pass in a raid; the rotation keeps a party
  complete on every tick and a raid fresh within about one and a half seconds.
- **Nameplates and members' targets keyed by token.** Simpler, but a token that is reassigned would carry one mob's
  numbers onto another, and the same mob would appear under two tokens.
- **Recording the other mobs.** A fuller report of a pull, but the sessions would grow by up to eight times and change
  format before anyone has seen whether the client allows it.
- **Waiting for the probe.** Against the owner's decision D7; the design costs nothing if a source is closed, and one
  switch removes the whole part.

## Consequences

- Positive: nothing already released changes behaviour; the cost has a fixed ceiling per tick; a closed source or a
  secret value shows as a reason, not as a number; the probe's verdict is applied by changing constants.
- Negative: other mobs are less fresh than the monitored one (about once a second in a raid); without the game's enemy
  nameplates most mobs nobody targets are invisible; whether any of this answers on Forever is unknown until the probe
  and the checklist M7.5.

## Update (2026-11-30, M11.1): a trend and a time to pull per mob, behind `timetopull`

The owner's idea A (M11) asks for the seconds until the closest unit may take each mob of the pull. Point 2 said *no
trend or prediction on other mobs*, because a rotation gives them too few samples. That holds while the new switch
`timetopull` is off. With it on ([SPEC-07 §8](../specs/SPEC-07-multi-target-heatmap-profiles.md#8-time-to-pull-per-mob-m11),
[SPEC-09 Q41](../specs/SPEC-09-risks-open-questions.md)):

1. **Two followed units per mob.** The two candidates with the highest scaled percentage (not the holder, not a
   designated tank) join the units read on every read of that mob, inside the same `UNITS_PER_MOB`; each has a ring of
   16 samples made once with its slot. A ring restarts on a gap longer than the mob's own freshness limit
   (`max(2 · I, 1 s)`), a new holder, a unit leaving the followed pair, the mob losing its slot, and the start or end of
   a fight.
2. **Stricter rules for a prediction.** The monitor's regression with rules of its own: a 5 s window, at least 5
   readings over at least 2 s, confidence at least medium, at most 10 s, rounded up, worded with *may* and *about*.
   Against the real spacing of the rotation this means a mob gets a time only when it is read at least once a second.
3. **The rotation prefers the mobs near the pull, within the same budget.** After the marked and DANGER mobs, the *hot*
   ones (a followed unit at WARNING or above, or rising towards the pull within 20 s) are read on every tick while the
   tick's reads stay within half of `READ_BUDGET`; the rest rotate as before. No read is added: a party still reads its
   other mobs every second, a raid every 1.5 s with 8 slots (2.5 s instead of 2 s with 12).
4. **Only shown.** The time never changes a mob's state, the order beyond a tie-break, the alerts, the Coach or the
   recording; nothing is saved. The net threat per second is estimated only from raw threat values that are readable
   and not secret. *State only* mobs show their state without a time; unreadable ones stay Unknown with the reason.
5. **The monitored mob** shows the monitor's own time; the monitor does not change.

Alternatives considered: a larger budget only for the mobs near the pull (the cost would rise exactly when the pull is
busiest, against SPEC-01 §5.1); a margin and an estimated trend without a time (safer, but not what the idea asks);
the monitor's 3 s window (a rotated mob never reaches medium confidence in it). Consequences: with readable values on
other mobs (probe P5, P3) a few mobs at a time get a time, in a raid usually one; the mobs tick does slightly more work
per read, bounded in SPEC-07 §8.10 and measured in M11.4; whether any of this answers on Forever is still the probe's
to say.

*Built in M11.2 (2026-12-01)*, behind `timetopull` (off): points 1–5 as written; with the switch off a test checks that
the tracker reads exactly as in v0.10.0, tick for tick. Until the probe, a read with a secret raw threat and a readable
scaled percentage is *state only* (the threat read is shared with the monitor and does not change), so such a mob has
no time instead of a time without net threat (SPEC-07 §8.12, SPEC-09 Q41).

*Measured in M11.4 (2026-12-01)*: **one followed unit per mob, not two** (point 1). With two, a mobs tick cost 13–17 %
more than with the switch off, and still 8.0–10.1 % more after removing repeated work, over the 8 % of SPEC-07 §8.10;
with one it costs 5.7–7.6 % more with the pull bar or the list. A rotated mob gets a time and a net threat only for its
highest candidate. The hot pass and the budgets do not change, and neither does the monitor's own budget
([SPEC-09 Q52](../specs/SPEC-09-risks-open-questions.md)).

*Update (2026-12-03, M15.1)*: the nameplates show **the player's own threat** on every enemy plate
([SPEC-10 §15](../specs/SPEC-10-nameplates.md#15-la-threat-sulle-targhe-m15), behind `platethreat`). This is a third
reader of other mobs, under the same rules: a plate of the monitored mob takes the monitor's records and a plate of a
tracked mob the tracker's rows, so no mob is read twice in a tick (MT-03); every other plate gets **one** read of
`player` (two for a tank holding it, with the lead situation), at most 20 per tick at 2 Hz, only in combat, never
from an event. These reads are only shown: they never change the monitor, the tracker, the alerts or the recording,
and a plate read alone has no trend and no time (MT-07). The Coach still judges the monitored mob; its short advice
goes on the plate of the mob it speaks about ([SPEC-09 Q81, Q82](../specs/SPEC-09-risks-open-questions.md)).
