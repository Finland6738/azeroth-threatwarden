# 0037. The last fight is a frozen copy that only the windows read

- Status: Accepted (owner's decision of 2026-12-20 on what is shown, with an approved mockup; not verified in the game)
- Date: 2026-12-20

## Context

In the first tests of `v0.23.0` the owner asked that the data of the windows reset when a **new fight starts**, not when
the fight ends. Until now the death of the followed mob emptied the Monitor at once, the end of the combat marked every
row stale, so *Unknown* ([DAT-12](../specs/SPEC-02-data-model-storage.md), [SPEC-03 §1.5](../specs/SPEC-03-threat-monitor-ui.md)),
any change of target cleared them, and the list of the other mobs was emptied.

Those rules are right for what reads the data as a fact of now: the alerts, the Coach, the plates, the call icons, the
recorder, the raid marks. [ADR 0003](0003-data-reliability-categories.md) forbids presenting an old value as live.

## Decision

1. **The model does not change.** DAT-12, `clearAll` and the life cycle of the mobs stay as they were.
2. `Data/LastFight.lua` keeps a **frozen copy** of the last valid readings: the rows of the monitored mob after each full
   scan that read somebody, the list of the mobs after each tick that could read one. Only `UI/ThreatList.lua`,
   `UI/FocusList.lua` and `UI/MobWindow.lua` read it; a test checks that no other file names it.
3. A kept value is **detected (or calculated) at that moment** and is said so: the tag *Last fight*, the footer with the
   time since the end (or *Target died*) and *last readings, not live*, the age in the tooltip, no state or class
   colour, the words and icons kept. What speaks of now or of the future is left out: trend, prediction, time to pull, heat,
   call icons, the menu and the click that pins. A row that could not be read stays *Unknown* with its reason.
4. The copy goes at the next `COMBAT_STARTED`, before anything of the new fight is drawn. Nothing is saved.

## Alternatives

- **Not marking the rows stale after the combat**: the least code, but every reader of the model would see old readings
  as current, and each would need its own exception.
- **Copying when the mob goes away**: cheaper, but the client may empty the threat list unit by unit before it says that
  the mob is dead, and the copy would hold the last unit or none.
- **Reading the recording of the fight**: it exists only when recording is on, at 2 Hz, and is closed later.

## Consequences

- One more copy per scan (no allocation after the warm-up; about 5 500 instructions with 40 units, 3 % of a tick of the monitor, measured offline).
- The old situation *Combat ended*, with its stale rows, remains only for a fight in which nothing could be read.
- The memory after loading was at its budget: the 3 844 codes of `Data/Session.lua` are now made by the first recording
  that packs its rows, not at load (about 165 KB less for who does not record).
