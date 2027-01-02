# Azeroth Threatwarden

![Azeroth Threatwarden: the Monitor window beside three Plateswarden nameplates (design preview)](docs/curseforge/00-header.jpg)

<sub>*Design preview, not a screenshot: drawn from the addon's own layout, colours and texts, with invented players and
mobs ([ADR 0013](docs/adr/0013-design-previews-original-art-invented-data.md)).*</sub>

[![Release](https://img.shields.io/github/v/release/Finland6738/azeroth-threatwarden?sort=semver)](https://github.com/Finland6738/azeroth-threatwarden/releases)
[![Licence: GPL-3.0](https://img.shields.io/github/license/Finland6738/azeroth-threatwarden)](LICENSE)
![WoW Forever · Interface 16001](https://img.shields.io/badge/WoW%20Forever-Interface%2016001-8a5cf6)
![Offline tests](https://img.shields.io/badge/offline%20tests-4%2C744%20passing-2ea44f)

**Know your threat. Understand your mistakes. Prevent aggro loss.**

Azeroth Threatwarden is a threat meter, coach and combat analyser for **World of Warcraft: Forever**. It shows who holds
each mob and by how much, warns you once before you pull aggro, suggests an ability your character actually knows, puts
your threat on its own enemy nameplates, and records your group fights so you can replay them and see why aggro was
lost. Every value is labelled as read from the game, calculated, estimated or predicted, and when the game does not give
a value the addon says *Unknown* instead of guessing. It runs entirely in your client: no network, no addon messages,
and nothing posted in chat unless you turn on the one option that does it: a message to your group when you are crowd
controlled.

[User manual](docs/wiki/Home.md) · [Install](docs/wiki/Installation.md) ·
[Architecture](docs/ARCHITECTURE.md) · [Decisions](docs/adr/README.md) · [Roadmap](ROADMAP.md) ·
[Changelog](CHANGELOG.md)

> [!IMPORTANT]
> **`v1.3.0`: built and tested offline, not yet verified in the game.** Every feature below is covered by automated
> tests on a simulated client, but none has run in the real WoW Forever client yet. Read [Status](#status) before you
> rely on it.

## Contents

- [A tour of the interface](#a-tour-of-the-interface)
- [Features](#features)
- [Installation](#installation) · [Quick start](#quick-start) · [User manual](#user-manual)
- [Status](#status)
- [Engineering](#engineering)
- [Contributing](#contributing) · [Licence](#licence) · [Credits](#credits)

## A tour of the interface

![An animated tour of eleven views: the monitor, an aggro warning, tactical advice, the nameplates, the call icons, the Dungeon Focus, the report, the replay, Analytics and the themes (design preview)](docs/curseforge/09-tour.gif)

<sub>*Design preview, not a screenshot. More previews, in English and Italian and in the three themes:
[the full gallery](docs/specs/mockups/previews/README.md).*</sub>

## Features

<table>
<tr>
<td width="50%" valign="top">

![The threat monitor: tank, percentage, margin, trend and state for every group member (design preview)](docs/curseforge/02-threat-monitor.jpg)

**Threat Monitor.** Everyone's threat on your target: the tank, the scaled percentage (100 % pulls aggro), the margin,
the trend and a clear state, **Safe** (**Ward** for the tank that holds the mob with room), **Warning**, **Danger** or **Unknown**, with the reason when the game gives no
number. `/atw demo` plays an invented fight. [More](docs/wiki/Threat-Monitor.md)

</td>
<td width="50%" valign="top">

![The Coach suggesting an interrupt the character knows, with its cooldown and its reason (design preview)](docs/curseforge/03-coach-tactics.jpg)

**Alerts and Threat Coach.** One warning when a risk begins, never in chat, with cooldowns and a one-key mute. The
Coach gives one short tip with its reason and confidence, and can name a threat or tactical ability (*Interrupt*,
*Control it*, *Weaken it*) only when the game says your character knows it. [More](docs/wiki/Alerts-and-Coach.md)

</td>
</tr>
<tr>
<td width="50%" valign="top">

![Plateswarden nameplates with the player's threat and one short advice on each enemy (design preview)](docs/curseforge/04-nameplates.jpg)

**Plateswarden nameplates.** The addon's own enemy nameplates, with health, a cast bar that says whether the cast can
be interrupted, your threat state and percentage on each plate, and its own advice on every plate in Warning or Danger. A separate folder you can untick to keep the
game's plates. [More](docs/wiki/Plateswarden.md)

</td>
<td width="50%" valign="top">

![Call icons on mobs taken from the tank, each with a short name to call it by (design preview)](docs/curseforge/05-call-icons.jpg)

**Call icons.** A mob that a non-tank takes from the tank gets an icon and a short name to call it by on voice chat. The
icon is chosen from the mob itself, so everyone with the addon sees the same one with no message sent between players.
[More](docs/wiki/Plateswarden.md)

</td>
</tr>
<tr>
<td width="50%" valign="top">

![The Dungeon Focus listing the mobs of a pull the group risks losing, in a window of its own (design preview)](docs/curseforge/06-dungeon-focus.jpg)

**Dungeon Focus.** In a pull with several mobs, the ones your group is closest to losing, with optional alerts, in the
Monitor tab or in a window of their own. How many mobs it can follow depends on what the client lets an addon read.
[More](docs/wiki/Dungeon-Focus.md)

</td>
<td width="50%" valign="top">

![An Aggro lost card after a fight, with the recorded facts and a link to the replay (design preview)](docs/curseforge/07-aggro-lost.jpg)

**Combat reports and *Why did we lose aggro?*** Group and instance fights are recorded on your computer. Each report,
in a window of its own beside the Monitor, shows threshold crossings, time in danger and tank changes, plus a card for every aggro loss with what was recorded;
the cause stays *not known* unless the data shows it. [More](docs/wiki/Combat-Reports.md)

</td>
</tr>
<tr>
<td width="50%" valign="top">

![The replay of a recorded fight: the threat chart with its events, play, pause and seek (design preview)](docs/curseforge/08-combat-replay.jpg)

**Timeline and replay.** How threat moved during a fight, with play, pause, seek and steps between events; gaps and
estimates are drawn differently from real readings. [More](docs/wiki/Threat-Replay.md)

</td>
<td width="50%" valign="top">

![Threat Analytics comparing fights against the same enemy (design preview)](docs/specs/mockups/previews/analytics-compare-nebula.webp)

**Threat Analytics and export.** Descriptive numbers for a fight, comparisons across fights against the same enemy
(medians and ranges, no blame rankings), and an export as text or CSV that you copy yourself.
[More](docs/wiki/Threat-Analytics.md)

</td>
</tr>
</table>

**Vigilwarden**, a companion module you can untick, adds small comforts: why a setting is greyed out, your threat next
to the pointer, a taskbar flash on critical alerts, and, out of combat, the enemies near their **estimated** aggro radius
as distance bands, with a mark on one nameplate and a click on a row to target by name. It can also hint that such an
enemy is behind the camera, label your group's frames with a distance band, and show a **MOVE!** alert when you may be
standing in a damaging pool (a guess, with no sound). Only the first is on at first.
[More](docs/wiki/Vigilwarden.md)

**You choose what runs.** The *Features* page of Settings has one on/off switch for each function: what you turn off
draws and listens to nothing ([More](docs/wiki/Settings.md#features)). And if you turn it on, a
**crowd control announcement** tells your group in chat when you are stunned, feared or otherwise controlled
([More](docs/wiki/Settings.md#crowd-control-announcement)).

Also: a **zero-clutter** combat view that hides what your role does not need, **role profiles** for tanks, healers and
damage dealers, a threat **heatmap**, **colour-blind palettes**, three themes (Nebula, Aurora and Warden, with
the controls in the theme's colour or in teal), and an
interface in **English, Italian, German, French, Spanish, Portuguese, Russian, Ukrainian, Greek, Vietnamese,
Indonesian, Chinese (simplified and traditional), Korean, Japanese, Polish, Czech, Romanian, Hungarian, Turkish,
Dutch, Swedish, Danish, Norwegian and Finnish** (all but English and Italian machine-translated, open to corrections),
where a new language is one file and one line ([Translating](docs/wiki/Translating.md)). The names of players,
pets and mobs are drawn in the font of their own alphabet (Latin, Greek, Cyrillic, Vietnamese, Japanese, Korean and
Chinese), whatever the interface language is.

## Installation

Requires **World of Warcraft: Forever** (`## Interface: 16001`); no other client is claimed.

1. Download the zip of the [latest release](https://github.com/Finland6738/azeroth-threatwarden/releases/latest)
   (`AzerothThreatwarden-….zip`, not the *Source code* archives).
2. Extract all five folders, `AzerothThreatwarden`, `AzerothThreatwarden_Plateswarden`,
   `AzerothThreatwarden_Vigilwarden`, `AzerothThreatwarden_News` and `AzerothThreatwarden_Legend`, into `<WoW folder>/_forever_/Interface/AddOns/`.
3. Enable Azeroth Threatwarden in the game's AddOns list. Untick *Plateswarden* there if you prefer the game's
   nameplates, *Vigilwarden* if you do not want its comforts, and *News* if you never want the *What's new* window.

Details, updating and installing from source: [Installation](docs/wiki/Installation.md).

## Quick start

| Command | What it does |
|---|---|
| `/atw` | shows or hides the window (`/threatwarden` works too) |
| `/atw demo` | plays an invented fight, to see the monitor without a group |
| `/atw settings` | opens the Settings window |
| `/atw legend` | explains every colour, icon and mark of the addon |
| `/atw mute` | silences the alerts until the end of the fight |
| `/atw reports` | opens the combat reports |
| `/atw replay` | replays the latest recorded fight |
| `/atw focus` | opens the Dungeon Focus |
| `/atw profile tank` | picks a role profile by hand (`tank`, `healer`, `dps`, `auto`) |
| `/atw pw` | turns Plateswarden off or on |
| `/atw vw` | turns Vigilwarden off or on |
| `/atw debug` | opens a diagnostic report to paste into a bug report |

The minimap button and the Addon Compartment open the same things. Every command: [Commands](docs/wiki/Commands.md).

## User manual

The [wiki](docs/wiki/Home.md) is the user manual, in English:
[First fight](docs/wiki/First-Fight.md) · [Troubleshooting](docs/wiki/Troubleshooting.md) ·
[Interface tour](docs/wiki/Interface-Tour.md) · [Threat Monitor](docs/wiki/Threat-Monitor.md) ·
[Alerts and Coach](docs/wiki/Alerts-and-Coach.md) · [Plateswarden](docs/wiki/Plateswarden.md) ·
[Vigilwarden](docs/wiki/Vigilwarden.md) ·
[Dungeon Focus](docs/wiki/Dungeon-Focus.md) · [Combat Reports](docs/wiki/Combat-Reports.md) ·
[Threat Replay](docs/wiki/Threat-Replay.md) · [Threat Analytics](docs/wiki/Threat-Analytics.md) ·
[Settings](docs/wiki/Settings.md) · [Privacy and Data](docs/wiki/Privacy-and-Data.md) ·
[Limits and Compatibility](docs/wiki/Limits-and-Compatibility.md) ·
[Reporting bugs](docs/wiki/Reporting-Bugs-and-Feedback.md)

## Status

**Latest release: [`v1.3.0`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v1.3.0)** (2026-12-31):
a [legend in the game](docs/wiki/Settings.md#legend) explains every colour, icon and mark (`/atw legend`, a fifth folder in the zip);
whoever holds an enemy without being the tank now reads **Danger**, and a tank holding it with room reads *Ward*; the enemy
nameplates should no longer turn back into the game's in a fight; and the logo is clearer. Copy all five folders.

On `main`, for the next version: the reports are in a sixth folder, `AzerothThreatwarden_Reports`, loaded only when you open one.
[`v1.2.0`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v1.2.0) (2026-12-28): the reports [have a window of their own](docs/wiki/Combat-Reports.md), beside the Monitor, with every fight in a table and a button that
deletes them all; `Esc` closes one window at a time; long reports and exports are built with the first module of the shared library `azeroth-lib`.
[`v1.1.0`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v1.1.0) (2026-12-26): the cast bar of the nameplates [says whether a cast can be interrupted](docs/wiki/Plateswarden.md#can-you-interrupt-it),
with a colour and a symbol; the Coach says *you may be able to interrupt it* when nobody knows; and every tooltip of the addon has
the colours of the theme. [`v1.0.0`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v1.0.0)
(2026-12-22) turned on every function of the addon, by the owner's decision, before the checks in the game. The three parts that
were kept off until then came with it: the [*Pull in* time per mob](docs/wiki/Dungeon-Focus.md#pull-in-how-soon-a-mob-may-change-hands),
the [count of hostile nameplates before a pull](docs/wiki/Dungeon-Focus.md#before-a-pull) (off until you tick it) and the Coach's
*may flee* tip, whose switch is on but which stays silent until a probe gives the number the game uses for a humanoid; see the
[changelog](CHANGELOG.md). [`v0.24.0`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v0.24.0)
(2026-12-21) brought a *What's new* window that tells you once, after an update, what changed (in 25 languages, in a folder of its own that
loads only when there is something to show), with a button on the [Info page](docs/wiki/About.md#the-whats-new-button) and a
switch in the *Features* page, which now has 40 of them.
[`v0.23.1`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v0.23.1) (2026-12-20) fixed what the first game
tests of `v0.23.0` found: the periodic work (threat on the nameplates, proximity, recordings) runs, the addon's own fonts load, the
state badge is a round pill, the pool alert goes away and can be moved, the last fight stays in the windows until the next one,
and raid markers are back on the nameplates. [`v0.23.0`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v0.23.0)
(2026-12-16), brought a [*Features* page](docs/wiki/Settings.md#features) in Settings with one on/off switch for each function,
and two new things that stay off until you turn them on: a
[chat message to your group](docs/wiki/Settings.md#crowd-control-announcement) when you are crowd controlled, which other
players read, and an [alert for damaging ground pools](docs/wiki/Vigilwarden.md#the-alert-for-damage-under-your-feet).
It also fixes a few things: see the [changelog](CHANGELOG.md). Milestones M1 to M25 are built and released, and the M0
probe is written. The in-game checks run on the latest published version, now `v1.3.0` (the owner's decision of 2026-12-22).

> [!WARNING]
> **Nothing has been verified in the real game yet.** The addon is checked by offline tests on a simulated client. The
> [M0 probe](docs/spike/README.md), which asks the real client what threat data it gives an addon, has not been run,
> and neither have the in-game checklists of [M1 to M24](docs/checklists/README.md) or the
> [full release check](docs/checklists/release.md).

| Item | Offline tests | Real game |
|---|---|---|
| Threat Monitor, alerts, Coach, recording, reports, replay, analytics | tested | not verified |
| Plateswarden, class-aware and tactical advice, call icons | tested | not verified |
| Vigilwarden: its comforts, distance bands, click to target, behind the camera, group distance, pool alert | tested | not verified |
| The *Features* page and the crowd control announcement | tested | not verified |
| Interface in 25 languages and their fonts | tested | not verified |
| Unknown, secret and missing data handled | tested | not verified |
| No Lua errors, no taint or blocked action | tested on a simulation | not verified |
| Saved data versioned and migrated; settings survive `/reload` | tested | not verified |
| Game APIs used | checked against the Forever API dump | not verified |
| Performance in party and raid | offline budgets | not measured |

What that means in practice:

- The addon shows only what the game lets an addon read: percentages, *state only*, or *Unknown* with the reason. If
  the client hides threat in some situations, those parts will say so rather than show a number.
- The default thresholds (Warning 82 %, Danger 91 %) and the reading rate are provisional until the probe has run.
- Whether two players really see the same call icon on the same mob has not been tried.
- The *Pull in* time per mob needs the threat numbers of mobs other than your target, which the game may keep secret in a
  dungeon; the pre-aggro count needs the game to answer about enemy nameplates out of combat. Neither has been tried.
- Vigilwarden's aggro radius is an estimate from the classic formula, not tried on this server; its distance bands depend
  on what the game answers on enemy nameplates, which is not known yet; a click on a row goes by name.
- Whether the game says that a nameplate is behind the camera, and answers range questions about group members, is not
  known; both options are off until you turn them on.
- Whether the game tells an addon about a crowd control or the school of a hit, and lets your group read the message, is
  not known; the announcement and the pool alert are off until you turn them on, and the alert is only a guess.
- Whether the game says that a cast can be interrupted, or picks the right look of the cast bar where it hides the answer, has not
  been tried.
- The Coach's *may flee* tip is silent until the probe gives the number of a humanoid creature; the addon does not guess it.
- The raid frame marks of the heatmap are off by default; turn them off if the game reports a blocked action.

Everything else: [Limits and Compatibility](docs/wiki/Limits-and-Compatibility.md).

## Engineering

A WoW addon runs inside a client you cannot start in CI, against an API that may hide its own values. The project is
built around that constraint: one guarded door to the game, values that carry their reliability, and a simulated client
that lets every feature be tested before it reaches a player.

### Architecture at a glance

```mermaid
flowchart LR
    GAME["WoW Forever client<br/>events and APIs"]
    COMPAT["Core/Compat<br/>the only door to the game,<br/>secret-value guard"]
    SCAN["ThreatScanner<br/>events + bounded tick"]
    MOBS["MobTracker<br/>budgeted rotation"]
    PLATES["Plates registry"]
    MODEL["ThreatModel + Calc<br/>every value tagged<br/>with its category"]
    STATE["ThreatState<br/>Safe / Warning /<br/>Danger / Unknown"]
    BUS(("Bus"))
    VIEWS["UI views<br/>monitor, focus, reports"]
    COACH["Alerts + Coach"]
    REC["Recorder"]
    PW["Plateswarden<br/>module addon"]
    SV[("SavedVariables<br/>versioned schema")]

    GAME --> COMPAT
    COMPAT --> SCAN --> MODEL --> STATE --> BUS
    COMPAT --> MOBS --> BUS
    COMPAT --> PLATES --> PW
    BUS --> VIEWS
    BUS --> COACH
    BUS --> REC --> SV
```

- **Layers.** `Core/` is infrastructure (Compat, Bus, Scheduler, Config, Locale, feature switches), `Data/` is logic
  with no frames, `UI/` is views with no game calls. Modules talk through an internal event bus that allocates nothing
  on emit and refuses secret arguments.
- **Size.** About 51,000 lines of Lua 5.1 in 90 files (translations aside) across the addon and its two modules, with embedded Ace3 and one module
  (*Jobs*, for long work) of the shared library [`azeroth-lib`](https://github.com/Finland6738/azeroth-lib).
- **Feature switches.** Unfinished parts live behind `Core/Features.lua`, so a release never carries half a feature
  ([ADR 0014](docs/adr/0014-one-version-per-milestone-and-feature-switches.md)).
- **Saved data** has a schema version and an idempotent migration for every change, each tested from the previous
  version's data ([ADR 0005](docs/adr/0005-embedded-ace3-savedvariables-and-schema-versions.md)).

The full design: [ARCHITECTURE.md](docs/ARCHITECTURE.md).

### Honest data

Every value the addon shows, records or reports carries one of five categories
([ADR 0003](docs/adr/0003-data-reliability-categories.md)):

| Category | Meaning | Example |
|---|---|---|
| **Detected** | read from an API or an event | a unit's threat percentage |
| **Calculated** | derived from detected values | the margin to the tank |
| **Estimated** | from incomplete samples | the trend of the last seconds |
| **Predicted** | a projection of a trend | *may take aggro in about 2 s* |
| **Hypothesis** | an interpretation that cannot be proven | what a threat drop seen in the samples *probably* means |

A value the client hides, refuses or leaves stale becomes an explicit state (*Unknown*, *Not available*, *Insufficient
data*) with its reason. The data model keeps the category next to each value, so recordings and reports keep it too.

### One door to the game

- Only `Core/Compat.lua` and the files of `Core/Compat/` name a game API; a test scans every other file and fails if one does
  (`Tests/test_api_boundary.lua`).
- Every API is checked against a dump of the WoW Forever client's API
  ([ADR 0002](docs/adr/0002-wow-forever-target-and-api-dump.md)); the mock client cites the dump entries it imitates
  and, where the dump is available, rejects event names the client does not have.
- Secret values are never read: every answer is checked with `issecretvalue` first. A secret may only be handed,
  unread, to a game widget that displays it, such as a health bar
  ([ADR 0024](docs/adr/0024-secret-values-may-be-handed-to-display-widgets-unread.md)).
- A missing API switches one function off, not the addon.

### Private by design

No network, no addon messages, nothing posted in chat
([ADR 0001](docs/adr/0001-local-only-addon-no-network.md)). The one exception is an option you turn on yourself: one chat
message to your group for each crowd control you suffer
([ADR 0033](docs/adr/0033-one-chat-message-for-each-crowd-control-if-the-player-asks.md)). Recordings stay on your computer and you can delete them;
they leave the game only when you copy an export yourself
([ADR 0018](docs/adr/0018-analytics-and-export-are-computed-in-memory-and-leave-only-through-a-copy-box.md)). Even the
shared call icons need no messages: each player's addon derives the same icon from the mob
([ADR 0027](docs/adr/0027-call-icons-are-chosen-from-the-mobs-identity-never-sent.md)).

### Testing

The game cannot run in a test, so the addon runs on a simulated one
([ADR 0010](docs/adr/0010-offline-tests-with-lupa-and-a-mock-client.md)):

- **4,744 offline tests** in the quick suite (109 files, all passing on `main`), plus 14 files of long scenarios, run
  the real addon code on Lua 5.1 through
  [lupa](https://github.com/scoder/lupa), on the mock client of `azeroth-kit` (frames, timers, secret values, widgets)
  with our own parts of the game on top: units, threat, nameplates, spells, combat, raid frames and taint.
- **Scripted fights** (`Tests/lib/fight.lua`) describe who has how much threat and when, the tank's death, a mob that
  vanishes or changes GUID.
- **Long scenarios** (`Tests/long/`, 14 files) run hours of combat ticks in a 40-player raid, recording with the store at
  its limits, replay, export and a `/reload`, and enforce the performance budgets below. They run
  by hand.
- **Checks before merging.** Every change must pass the checks (documentation, links and privacy scan, the probe addon, the
  release package contents, and the test suite) and the *Docs rule*, which refuses a code change without a changelog
  entry and documentation. They run on the maintainer's PC before every merge; no GitHub workflow runs them. Third-party actions of the
  release and wiki workflows are pinned to commit SHAs.

### Performance budgets

Measured offline on the mock client, where a regression fails the build; the cost in the real game waits for the probe.

| What | Budget | Measured when set |
|---|---|---|
| One monitor tick in a 40-player raid | 220,000 Lua VM instructions, 48 bytes allocated | 156,000–168,000 instructions, 14–27 bytes |
| The threat on 40 enemy nameplates for one second | within one monitor tick, no allocation after warm-up | within budget |
| Heavy work outside the ticks (reports, analytics) | 1,000,000 instructions per frame, cut into slices ([ADR 0022](docs/adr/0022-heavy-work-outside-the-ticks-is-cut-into-frames.md)) | within budget |
| Memory after loading | 5,400 KB, libraries included | 4,129 KB (2026-12-04) |

Threat is read only in combat, on named, bounded ticks of 1–10 Hz; nothing runs on a fixed `OnUpdate`.

### How the work is run

- **Specification first.** An [original specification](docs/specs/source-specification.md) and fourteen detailed
  specification documents (in Italian) define what the addon does; open questions are tracked with a proposed answer
  in [SPEC-09](docs/specs/SPEC-09-risks-open-questions.md).
- **Decisions on record.** [37 architecture decision records](docs/adr/README.md) say why it is built this way; a
  changed decision gets a dated update, never a silent rewrite.
- **Milestones in small steps.** The [roadmap](ROADMAP.md) splits twenty-six milestones (M0–M25) into small steps, each
  one branch and one pull request (more than 170 merged so far), squashed into a single commit and fast-forwarded onto `main`
  only after the checks pass ([ADR 0006](docs/adr/0006-git-flow-and-automated-shipping.md)).
- **Releases from a tag.** A tag builds the package with the BigWigs packager, checks its contents, and publishes a
  GitHub Release whose notes come from the changelog ([Releasing](docs/RELEASING.md)).
- **Documentation as code.** The wiki is generated from [`docs/wiki/`](docs/wiki/Home.md), and a check makes sure every
  link leads to a page that exists; the design previews are rendered from the addon's own theme and texts by
  `tools/make_mockups.py`.

## Development

```bash
python -I -X utf8 tools/kit.py fetch           # the libraries and azeroth-kit, pinned in .pkgmeta, never committed (Python 3.11 or later)
python -m pip install --user lupa==2.8         # once
python -I -X utf8 tools/check_docs.py          # documentation, links, privacy, TOC and package checks
python -X utf8 Tests/run_tests.py              # the offline tests (add --long for the long scenarios)
```

See [CONTRIBUTING](CONTRIBUTING.md#4-checks-and-tests), [Releasing](docs/RELEASING.md) and
[third-party material](docs/third-party.md).

## Contributing

Bug reports, in-game test reports and ideas are welcome: see [CONTRIBUTING.md](CONTRIBUTING.md) and the
[Code of Conduct](CODE_OF_CONDUCT.md). Issues, pull requests and public documentation are in English; the specification
is in Italian.

## Licence

[GNU GPL v3.0](LICENSE), for the code and the documentation ([ADR 0011](docs/adr/0011-license-gpl-3.md)).
World of Warcraft is a trademark of Blizzard Entertainment, Inc.; this is an independent fan project, not affiliated
with or endorsed by Blizzard.

## Credits

- **Created and designed by Finland.**
- **Made with the Italian guild NEBULA** ([the guild's page](https://nebula-community.github.io/giochi/wow-forever/)).
  The NEBULA logo is used with the guild's permission.
- Libraries, fonts and their licences: [third-party material](docs/third-party.md).
- Support the project on [Ko-fi](https://ko-fi.com/finland6738); report a problem or suggest something in the
  [issues](https://github.com/Finland6738/azeroth-threatwarden/issues).
