# 0043. The reports are a folder the addon loads when they are opened

- Status: Accepted (the owner's yes to the folder, 2027-01-01; built in steps by [M27](../roadmap/M27-reports-on-demand.md), not tried in the game)
- Date: 2027-01-01

## Context

The addon weighs 5 221 KB after the login, with 4 KB free under its limit and a ceiling of 5 400. The kit of the family
([ADR 0038](0038-shared-code-comes-from-azeroth-lib-and-the-kit.md)) would add about 1 100 KB more than the code it replaces.

The reports, the replay, the timeline, the analytics and the export are about a fifth of that weight. They are read only when the player opens
them, which many players do seldom. A copy of the addon without their twelve files logs in with no error and weighs **about 4 300 KB**.

## Decision

1. They go into a folder of their own, `AzerothThreatwarden_Reports`, with `## LoadOnDemand`, the sixth of the package. It joins the core
   as the others do ([ADR 0026](0026-plateswarden-is-a-module-addon-the-player-can-untick.md)).
2. The core keeps what does not wait for a click: recording a fight, its summary, the limits and the saved data, the place of the windows,
   the commands and the buttons. **The saved data do not change.**
3. `Data/ReportsDoor.lua` is the only way in. Whatever opens a report or a replay asks it, and it loads the folder the first time. The core
   names none of the files of the folder anywhere else.
4. A folder that is unticked, missing or of another version opens nothing: a sentence says what to do, and fights are recorded as before.
5. It opens in a fight too, as today.

## Alternatives considered

- **A higher limit.** The kit would need more than 900 KB of it, for every player at every login.
- **The settings in a folder first.** About 300 KB. It may follow, if the kit needs it.
- **One folder for each part.** The parts use one another; the player would have five things to untick.
- **Loading it by itself a little after the login.** The memory would be taken all the same.

## Consequences

- After the login the addon weighs **4 312 KB**, 909 less, and the limit of `Tests/long/test_memory.lua` goes down from 5 225 to 4 315.
  With the rest of the code and the texts of the reports in the folder (M27.3, M27.4): **4 230 KB**, limit 4 233.
- The first opening after a login or a `/reload` waits for the folder: reading its 530 KB of code took 77 ms out of the game, on a busy computer; measured again
  after M27.4, about 31 ms for the code and 25 for the texts. The wait in the game is not measured yet.
- Once opened, the memory is what it was before, until the next `/reload`.
- A file of the folder takes the core's private table from `Module.lua` and registers what it listens to when it loads, not at the login.
- The texts only the reports say are in the folder's `Locales/`, 25 files that call `ns.Locale.Add`. A new language is one file in the core, and one more here
  when it is complete.
- One more folder to install and to keep at the same version.
