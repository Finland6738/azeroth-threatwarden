# Azeroth Threatwarden Architecture

This document describes how the addon is built: its modules, how a threat reading travels from the client to the
screen, what it saves, and where a new module plugs in. It follows the model of Azeroth Unspoken's
`docs/ARCHITECTURE.md` ([ADR 0012](adr/0012-reuse-accord-and-unspoken-foundations.md)). It was first written in step
**M1.1** as the design of M1 and has grown with every milestone; as of `v0.18.0` every module below is in the code, and
[§6](#6-how-the-milestones-built-it) says which milestone added what. Parts whose behaviour depends on the M0 probe
results are marked **[probe Pn]**. The detailed specification is in Italian: [SPEC-01](specs/SPEC-01-platform-architecture.md) (modules, Bus events, Compat), [SPEC-02](specs/SPEC-02-data-model-storage.md)
(data), [SPEC-03](specs/SPEC-03-threat-monitor-ui.md) (window and commands) and [ui-style](specs/ui-style.md) (look).
The reasons behind the choices are in the [ADRs](adr/README.md).

## Contents

1. [Overview](#1-overview)
2. [Modules and responsibilities](#2-modules-and-responsibilities)
3. [Flow of a threat update](#3-flow-of-a-threat-update)
4. [Data and SavedVariables](#4-data-and-savedvariables)
5. [Extension points](#5-extension-points)
6. [How the milestones built it](#6-how-the-milestones-built-it)
7. [What waits for the probe](#7-what-waits-for-the-probe)

## 1. Overview

The addon is a pipeline: the **client** raises events and answers API calls; **Compat** is the only door to it and
says what is available, missing or secret; the **Scanner** reads threat on events and on a bounded combat tick; the
**Model** turns readings into records that carry their reliability category; **ThreatState** decides SAFE, WARNING,
DANGER or UNKNOWN; the **views**, **Alerts** and the **Recorder** listen on the internal **Bus**. Beside them, the
**plate registry** follows the visible nameplates, and the **Plateswarden** module addon draws its own plates from it.
Nothing leaves the computer, except the one chat message below, if the player asks for it.

```mermaid
flowchart LR
    subgraph Client["WoW Forever client"]
        EV["Game events"]
        API["Unit threat API,<br/>C_Secrets, timers"]
    end

    subgraph Core["Core/"]
        INIT["Init<br/>lifecycle, Forever check,<br/>combat start/end"]
        COMPAT["Compat<br/>API table, capabilities,<br/>secret values"]
        SCHED["Scheduler<br/>bounded ticks"]
        BUS["Bus<br/>internal events"]
        CFG["Config<br/>schema, migrations"]
        LOC["Locale<br/>language"]
        FEAT["Features<br/>switches"]
        DIAG["Diagnostics<br/>/atw debug"]
    end

    subgraph Data["Data/"]
        TT["TargetTracker"]
        SCAN["ThreatScanner"]
        MODEL["ThreatModel + ThreatCalc<br/>records, categories"]
        STATE["ThreatState<br/>SAFE/WARNING/DANGER/UNKNOWN"]
        ALR["Alerts + Coach (M3)"]
        REC["Recorder, Session, Storage (M4)"]
        PLR["Plates + PlateThreat<br/>nameplate registry (M14, M15)"]
    end

    subgraph UI["UI/"]
        THEME["Theme, Assets, Motion,<br/>Widgets"]
        WIN["Window, Launcher"]
        LIST["ThreatList (M2)"]
        SET["Settings, About"]
    end

    subgraph PWM["AzerothThreatwarden_Plateswarden/ (module addon)"]
        PWUI["Plates, PlateParts,<br/>PlateThreat, CallIcon"]
    end

    subgraph VWM["AzerothThreatwarden_Vigilwarden/ (module addon)"]
        VWUI["Vigil (its parts<br/>from M20.4)"]
    end

    subgraph NWM["AzerothThreatwarden_News/ (loaded on demand)"]
        NWUI["Offer, News"]
    end

    subgraph LGM["AzerothThreatwarden_Legend/ (loaded on demand)"]
        LGUI["Legend, Samples"]
    end

    subgraph RPM["AzerothThreatwarden_Reports/ (loaded on demand)"]
        RPUI["Reports, ReplayWindow,<br/>Timeline, Analytics, Export"]
    end

    SV[("SavedVariables<br/>AzerothThreatwardenDB<br/>AzerothThreatwardenCharDB")]

    EV --> INIT
    EV --> COMPAT
    API --> COMPAT
    INIT --> BUS
    COMPAT --> SCAN
    SCHED --> SCAN
    TT --> SCAN --> MODEL --> STATE
    COMPAT --> PLR --> PWUI
    WN["WhatsNew (M25)"] -. loads .-> NWUI
    SET -. loads .-> LGUI
    DOOR["ReportsDoor (M27)"] -. loads .-> RPUI
    REC --> DOOR
    COMPAT --> WN
    STATE --> BUS
    BUS --> LIST
    BUS --> ALR
    BUS --> REC
    REC --> SV
    CFG <--> SV
    CFG --> BUS
    BUS --> THEME
    SET --> CFG
    WIN --> LIST
    WIN --> SET
    FEAT -. gates .-> Data
    DIAG -. reads .-> COMPAT
    DIAG -. reads .-> BUS
    DIAG -. reads .-> CFG
```

Principles everything else rests on:

- **Unknown is shown, never invented** ([ADR 0003](adr/0003-data-reliability-categories.md)): every value carries a
  category (detected, calculated, estimated, predicted, hypothesis); a secret, missing or stale value is an explicit
  state with its reason.
- **Secret values are never read** ([SPEC-01](specs/SPEC-01-platform-architecture.md) ARC-11): every returned value is
  checked with `issecretvalue` before anything else touches it.
- **One door to the game** (ARC-02): only `Core/Compat.lua` and the files of `Core/Compat/` call the client ([ADR 0045](adr/0045-compat-is-a-folder-of-files-and-stays-the-only-door.md)); no `UI/` file does (a test checks it).
- **A missing API switches a function off, not the addon** (ARC-10).
- **Local only** ([ADR 0001](adr/0001-local-only-addon-no-network.md)): no network, no addon messages, nothing posted
  in chat. One exception ([ADR 0033](adr/0033-one-chat-message-for-each-crowd-control-if-the-player-asks.md)): the crowd
  control announcement of `Data/ControlNotice.lua`, off until the player turns it on.
- **A release never carries half a feature** ([ADR 0014](adr/0014-one-version-per-milestone-and-feature-switches.md)):
  later parts stay behind `Core/Features.lua`.

## 2. Modules and responsibilities

Files are loaded in the order of the TOC (`AzerothThreatwarden/AzerothThreatwarden.toc`): the libraries, then `Bus` and
`Compat` first (the language of the client is asked while `Locales/` load), `Locale`, `Locales/`, `Init`, `Features`,
`Scheduler`, `Config`, `Diagnostics`, `Commands`, then `UI/`. Every file
receives `ADDON_NAME, ns = ...`; modules attach to `ns` (`ns.Compat`, `ns.Config`…) and, for tests, to the addon object
`AzerothThreatwarden`, the only global besides the SavedVariables, the three Addon Compartment functions, the key
binding names and the frames named `AzerothThreatwarden…` that the game needs (ARC-04). Most of `Core/` and `UI/` is
copied from Azeroth Accord and renamed; each copied file says so in its header.

| File | Responsibility | Milestone |
|---|---|---|
| `Core/Locale.lua` | language tables registered by `Locales/`; `ns.L` answers in the active language with English as fallback; the language is chosen at load from `settings.language` (*auto*, English, Italian) | M1.2, M1.5 |
| `Locales/enUS.lua`, `itIT.lua` | every visible string, one file per language ([ADR 0009](adr/0009-interface-and-documentation-languages.md)) | M1.2 → |
| `Core/Init.lua` | the AceAddon object; the Forever check (diagnostic mode on another client); lifecycle (`ADDON_LOADED` → Config, Locale, Compat; `PLAYER_LOGIN` → interface); combat start and end from `PLAYER_REGEN_*`; `/atw debug` sections | M1.2 |
| `Core/Features.lua` | the switches of later parts (`monitor`, `alerts`, `coach`, `recording`, `reports`, …), `monitor` on since `v0.2.0`, `alerts` and `coach` since `v0.3.0`, `recording` and `reports` since `v0.4.0`, `timeline` and `replay` since `v0.5.0`, `analytics` and `export` since `v0.6.0`, `multitarget` since `v0.7.0`, `profiles`, `heatmap` and `accessibility` since `v0.8.0` | M1.2 |
| `Core/Bus.lua` | internal publish/subscribe (`Bus.On`, `Off`, `Emit`); a failing listener never stops the others; an emit allocates nothing and refuses a secret argument | M1.4 |
| `Core/Compat.lua`, `Core/Compat/` | one table, `ns.Compat`, in files by topic ([ADR 0045](adr/0045-compat-is-a-folder-of-files-and-stays-the-only-door.md)): `Catalogue`, `Client`, `Units`, `Spells`, `Plates`, `Player`, `Range`. The API table (state per API: available, missing, restricted, error), the capabilities (`threatValues`, `threatState`, `groupThreat`…: available, missing, restricted, unknown), guarded calls, secret-value checks, the normalized threat read, timers, restrictions | M1.4, M29.3 |
| `Core/Scheduler.lua` | named, bounded ticks (1–10 Hz), only while needed, each guarded and timed | M1.4 |
| `Core/Config.lua`, `Core/Config/` | one table, `ns.Config`, in three files. The two SavedVariables (schema 9 for the account, 3 for the character): the first has the defaults, get, set and reset; `Rules` the typed rules; `Load` the cleaning, the migrations and the loading, read-only on a newer schema, damaged tables set aside under `corrupt` | M1.5, M29.4 |
| `Core/Diagnostics.lua`, `UI/DiagnosticsBox.lua` | error ring buffer and the `/atw debug` report (English, no names), shown in a copy box (a movable dialog of the widget kit since M1.6) | M1.4 |
| `Core/Commands.lua` | `/threatwarden` and `/atw` | M1.7 |
| `UI/Assets.lua`, `Theme.lua`, `Motion.lua`, `Widgets/` | the ecosystem look: Nebula, Aurora and Warden themes, the state tokens, fonts, 9-slice shapes (`Media/`, made by `tools/make_media.py` and `make_fonts.py`), the widget kit plus `ThreatBar` and `StateBadge`; the theme changes without `/reload` | M1.6 |
| `UI/Window.lua`, `UI/Launcher.lua` | the Monitor window (compact layout for Monitor, wide layout for Reports), tabs, the title bar with the gear, move, lock, resize, scale; the minimap button and the Addon Compartment entry | M1.7 |
| `UI/SettingsWindow.lua` | the Settings window: a window of its own, 55 % x 70 % of the screen until the player moves or sizes it (per character), sharing the lock and the scale; Settings and Info in one or two columns of cards ([SPEC-03 §4.10](specs/SPEC-03-threat-monitor-ui.md#410-la-finestra-settings-m111c), Italian) | M11.1c |
| `UI/Shortcuts.lua` | the monitor, the latest report and replay and Settings with a click: the menu of the minimap button and the compartment, the *Last fight* button, the end-of-fight notice | M8.4b |
| `UI/Settings.lua`, `UI/About.lua` | Settings (Appearance, Language, Window, Reset) and Info with the NEBULA credits, in the Settings window and in the game's own settings panel (through Compat) | M1.8 |
| `Data/TargetTracker.lua`, `Data/ThreatScanner.lua` | the monitored mob; threat reads on events and a bounded tick in combat | M2 (switch `monitor`, on since `v0.2.0`) |
| `Data/ThreatModel.lua`, `Data/ThreatCalc.lua`, `Data/ThreatState.lua` | records, categories, staleness; margin, trend, time to overtake; states with hysteresis | M2 (switch `monitor`, on since `v0.2.0`) |
| `UI/ThreatList.lua` | the threat list in the Monitor tab | M2 (switch `monitor`, on since `v0.2.0`) |
| `Core/Demo.lua`, `Data/Demo.lua` | demo mode: an invented fight through the same model, states and list, nothing read or saved | M2 (switch `monitor`, on since `v0.2.0`) |
| `Data/Alerts.lua` | alerts when a state or the aggro holder changes, with a cooldown per kind and unit, channels, sound (through Compat) and mute ([SPEC-04](specs/SPEC-04-alerts-coach.md), Italian) | M3.2 (switch `alerts`, on since `v0.3.0`) |
| `Data/Coach.lua`, `Data/CoachRules.lua` | rule-based tips (T1–T7, D1–D5, A1) with reason, category and confidence, one at a time, cooldowns, numbers at most once a second ([SPEC-04](specs/SPEC-04-alerts-coach.md), Italian) | M3.3 (switch `coach`, on since `v0.3.0`) |
| `UI/CoachStrip.lua` | the Coach strip | M3.4 (switches `alerts`, `coach`) |
| `Bindings.xml` | the key binding of the quick mute (loaded by the client by its name, not listed in the TOC); with `UI/Settings.lua` (*Alerts* card), `Core/Commands.lua` (`/atw mute`) and the row menu of `UI/ThreatList.lua` | M3.5 (switch `alerts`) |
| `Data/Recorder.lua`, `Data/Session.lua`, `Data/Storage.lua`, `Data/Report.lua`, `UI/Reports.lua` | sessions holding what the monitor read, as compact columns; events, `/reload` and logout, limits and pruning, damaged sessions set aside; the combat report with categories and *Insufficient data*; the Reports tab ([SPEC-05](specs/SPEC-05-recording-report-replay.md), Italian; [ADR 0016](adr/0016-recordings-are-the-monitors-readings-in-compact-columns.md)) | Recorder and Session since M4.2, Storage since M4.3, Report since M4.4, the Reports tab and the *Recording* card since M4.5 (switches `recording`, `reports`, on since `v0.4.0`) |
| `Data/ReportsDoor.lua`, `UI/ReportWords.lua` | the one way from the core to the reports, the replay and the charts ([ADR 0043](adr/0043-the-reports-are-a-folder-loaded-when-they-are-opened.md)); the sizes, dates and reasons the core says without them | M27.1 |
| `AzerothThreatwarden_Reports/` | the folder the door loads at the first opening: `Data/ReportBuild.lua` (the whole report as a job and its words), `ReportDrops.lua` (its threat drops), `AggroLoss.lua`, `Timeline.lua`, `Metrics.lua`, `Compare.lua`, `Export.lua`, `Replay.lua` and `UI/Timeline.lua`, `ReportsTable.lua`, `Reports.lua`, `Analytics.lua`, `ExportBox.lua`, `ReplayWindow.lua`, described in the rows here with their paths inside it | M27.2 |
| `Data/Timeline.lua`, `Data/Replay.lua`, `UI/Timeline.lua`, `UI/ReplayWindow.lua` | read-only views over a recorded session: the timeline model (series of real readings, first/last/min/max per column for the width, solid, dashed and absent segments, gaps with their reason, event markers), the chart drawn from bounded pools of line regions and textures, the replay controller (cursor, playback paused in combat, steps, ±5 s around an event, missing data) and its own window `AzerothThreatwardenReplay`, opened from the Reports tab ([SPEC-05 §4–§5](specs/SPEC-05-recording-report-replay.md), Italian; [ADR 0017](adr/0017-timeline-and-replay-are-views-over-the-recorded-session.md)) | the model `Data/Timeline.lua` since M5.2 (with `Report.Walk`, the report's periods, holders and crossings shared), the chart `UI/Timeline.lua` since M5.3, the controller `Data/Replay.lua` since M5.4; the replay window `UI/ReplayWindow.lua` since M5.5 (switches `timeline`, `replay`, on since `v0.5.0`) |
| `Data/Metrics.lua`, `Data/Compare.lua`, `UI/Analytics.lua`, `Data/Export.lua`, `UI/ExportBox.lua` | read-only analytics computed in memory: the metrics of one fight with the report's own cells and `Report.Walk` (plus time with a unit in Warning or Danger, changes of the enemy's holder, the threat closest to the tank, unstable intervals, risk situations per minute), *Insufficient data* under half the samples readable; comparisons of fights against the same enemy with medians and ranges, paused in combat; the *Analytics* page and card of the Reports tab; the export as text or CSV in a read-only copy box, names replaceable ([SPEC-06](specs/SPEC-06-analytics-export.md), Italian; [ADR 0018](adr/0018-analytics-and-export-are-computed-in-memory-and-leave-only-through-a-copy-box.md)) | the metrics `Data/Metrics.lua` since M6.2 (with a `holder` hook added to `Report.Walk`); the comparison `Data/Compare.lua` since M6.3 (with the main enemy and the player's role in the headers of `Storage.List`); the view `UI/Analytics.lua` since M6.4; the export `Data/Export.lua` and `UI/ExportBox.lua` since M6.5 (their read-only field is `Widgets.CopyArea`, shared with the diagnostic box); switches `analytics`, `export`, on since `v0.6.0` |
| `Data/MobRisk.lua`, `Data/MobTracker.lua`, `UI/FocusList.lua` | the other mobs of a pull, read on a tick of their own at 2 Hz in a bounded rotation (at most 8 mobs, 40 reads per tick, 10 units per mob), keyed by GUID, with a *reach* that drops to focus and boss, or to the target only, with its reason; the state and reason of each mob; the pull bar and the Dungeon Focus list in the Monitor tab, a click pinning the monitor's mob (`TargetTracker.Pin`); alerts on other mobs with `alerts.onlyTarget` off; nothing recorded ([SPEC-07 §0–§2](specs/SPEC-07-multi-target-heatmap-profiles.md), Italian; [ADR 0019](adr/0019-other-mobs-are-read-by-a-separate-budgeted-rotation-and-only-shown.md)) | the tracker and the risk since M7.2, the view since M7.3, the alerts about other mobs since M7.4 (switch `multitarget`, on since `v0.7.0`; a conditional go before the probe) |
| `Data/Profiles.lua`, `UI/RaidOverlay.lua` | role profiles (`tank`, `healer`, `damager`) as copies of a fixed list of settings, applied onto the live settings out of combat and chosen from the assigned role; the heat of the monitor rows; marks over the game's raid frames through a detached overlay that only reads their geometry out of combat; the colour-blind palettes and the marks modes ([SPEC-07 §3–§6](specs/SPEC-07-multi-target-heatmap-profiles.md), Italian; [ADR 0020](adr/0020-role-profiles-are-copies-of-chosen-settings-applied-onto-the-live-settings.md), [ADR 0021](adr/0021-raid-frames-are-only-overlaid-never-touched.md)) | the profiles since M8.2 (switch `profiles`, on since `v0.8.0`); the heat of the rows and the overlay since M8.3 (switch `heatmap`, on since `v0.8.0`); the palettes and the marks since M8.4 (switch `accessibility`, on since `v0.8.0`) |
| `Data/Clutter.lua` | the rules of zero-clutter: which parts of the compact Monitor view are shown, out or waiting, and why ([SPEC-03 §7](specs/SPEC-03-threat-monitor-ui.md), Italian) | M9.2 (switch `zeroclutter`, on since `v0.9.0`) |
| `Data/AggroLoss.lua` | the model of the *Aggro lost* cards: one entry per aggro loss of a recorded fight, built with the report from the same decoding and walk, with only recorded and calculated facts, the gaps and their reasons, and the cause always Not available; the monitor's regression (`ThreatCalc.Fit`) and the timeline's segment rule (`Timeline.Segment`) are used, not copied ([SPEC-05 §11](specs/SPEC-05-recording-report-replay.md#11-aggro-lost-m10), Italian) | M10.2, the card in M10.3 (switch `aggrolost`, on since `v0.10.0`) |
| `UI/MobWindow.lua` | the Dungeon Focus in a window of its own, off by default ([SPEC-07 §2.10](specs/SPEC-07-multi-target-heatmap-profiles.md), Italian) | M11.1b (`v0.11.0`); the time to pull per mob behind `timetopull`, off |
| `Data/ThreatDrop.lua` | the threat drop seen in the samples: a calculated fact whose meaning is a hypothesis ([SPEC-04 §8](specs/SPEC-04-alerts-coach.md), Italian) | M12 (switch `rolesignals`, on since `v0.12.0`) |
| `Data/PreAggro.lua`, `UI/PreAggroLine.lua` | the count of hostile nameplates not yet in combat, as a hypothesis, and its line in the Monitor tab ([SPEC-07 §9](specs/SPEC-07-multi-target-heatmap-profiles.md), Italian) | M13.3, M13.4 (switch `preaggro`, off) |
| `Data/Plates.lua` | the registry of the visible nameplates, in the core so that it works with the module unticked ([SPEC-10](specs/SPEC-10-nameplates.md), Italian; [ADR 0023](adr/0023-own-enemy-nameplates-replace-the-games.md)) | M14.3 (switch `plates`, on since `v0.15.0`) |
| `Data/PlateThreat.lua` | the player's threat on each enemy plate, as data, read within the monitor's budget | M15.2 (switch `platethreat`, on since `v0.15.0`) |
| `Data/Abilities.lua`, `Data/AbilityBook.lua` | the table of threat and tactical tools per class, and the ones the character is detected to know ([SPEC-04 §9–§10](specs/SPEC-04-alerts-coach.md), Italian) | M16.3, M17.3 (switch `classadvice`, on since `v0.16.0`) |
| `Data/CastWatch.lua` | the tactical facts of the enemy plates (casts that can be interrupted or controlled) | M17 (switch `tactics`, on since `v0.17.0`) |
| `Data/CoachSigns.lua` | the facts of the Coach's rules Y1–Y3: a humanoid with little readable health *may flee*, the pet *may have pulled* on its own, *a mob is on your pet* ([SPEC-04 §11](specs/SPEC-04-alerts-coach.md), Italian); no frame, no number, no name | M20.2 (switches `coachflee` and `coachpet`, off until `v1.1.0`) |
| `Data/CallIcons.lua` | the call icons of the loose mobs, chosen from the mob's identity, and their glossary ([ADR 0027](adr/0027-call-icons-are-chosen-from-the-mobs-identity-never-sent.md)) | M18.3, M18.4 (switch `callicons`, on since `v0.18.0`) |
| `Data/ControlNotice.lua` | the crowd control announcement: which crowd controls, the text, the channel, one message for each, the limit, the stop after a message the game blocks; the only caller of `Compat.Chat.Send` ([SPEC-12 §1](specs/SPEC-12-cc-announcement-and-pool-alert.md), Italian; [ADR 0033](adr/0033-one-chat-message-for-each-crowd-control-if-the-player-asks.md)); no frame | M24.3 (switch `ccannounce`, on from `v0.23.0`) |
| `Data/PoolWatch.lua` | the ground pool alert as data: hits of one magic school that follow one another closely, a hypothesis; only the kind and the school of each hit (the amount is secret and never named), seven runs, the alert at the third hit and its end; no frame, and nothing registered unless a consumer, the setting, Vigilwarden and the switch are all on ([SPEC-12 §2](specs/SPEC-12-cc-announcement-and-pool-alert.md), Italian) | M24.5 (switch `poolalert`, on from `v0.23.0`) |
| `AzerothThreatwarden_Vigilwarden/UI/PoolAlert.lua` | the window of the pool alert: *MOVE!* between chevrons, six segments, the school and *hypothesis*; locked and without the mouse in play, moved out of combat with the mouse or the arrow keys; its group on the *Vigilwarden* card ([SPEC-12 §2.4-§2.6](specs/SPEC-12-cc-announcement-and-pool-alert.md), Italian) | M24.6 (module interface 4) |
| `Data/FeatureToggles.lua` | the functions the player sees, as data: the key that turns each one off (its own of before, or one of the twelve `settings.features.*`), the developer switch, the module and the functions it needs, whether it works now and, if not, the first reason; the choice written, and all but the optional ones turned on, one a frame; its section of `/atw debug`; no frame, no event and no listener ([SPEC-03 §8](specs/SPEC-03-threat-monitor-ui.md#8-le-funzioni-scelte-dal-giocatore-m23), Italian, [ADR 0034](adr/0034-the-players-feature-switches-reuse-each-functions-own-key.md)) | M23.2 (switch `featuretoggles`, on from `v0.23.0`; the page is M23.3) |
| `Data/WhatsNew.lua`, `AzerothThreatwarden_News/` (`Module.lua`, `Data/Offer.lua`, `UI/News.lua`) | the *What's new* popup ([ADR 0036](adr/0036-the-whats-new-popup-is-a-folder-loaded-on-demand.md), [SPEC-13](specs/SPEC-13-whats-new-popup.md), Italian): in the core whether there is news after an update, whether the moment is quiet, the loading of the folder and the last version seen, with no frame, event or listener and a 1 Hz tick only while there is something to show; in the folder, which the game does not load at the login, which versions an opening offers (the texts are M25.4, the window M25.5) | M25.3 (switch `news`, off; the folder is not in the package until M25.R) |
| `UI/LegendPage.lua`, `AzerothThreatwarden_Legend/` (`Module.lua`, `Data/Texts.lua`, `UI/Samples.lua`, `UI/Legend.lua`) | the in-game legend ([ADR 0041](adr/0041-the-legend-is-a-folder-loaded-when-its-page-is-opened.md), [SPEC-03 §4.12](specs/SPEC-03-threat-monitor-ui.md#412-la-legenda-m1815), Italian): in the core the page of the Settings window, `/atw legend` and the loading of the folder; in the folder its 25 languages, the samples made with the core's widgets and tokens and the rows with the condition of each | M18.15 (switch `legend`) |
| `AzerothThreatwarden_Plateswarden/` (`Module.lua`, `UI/Plates.lua`, `UI/PlateParts.lua`, `UI/PlateThreat.lua`, `UI/CallIcon.lua`) | the module addon the player can untick ([ADR 0026](adr/0026-plateswarden-is-a-module-addon-the-player-can-untick.md)): its own frame on each enemy plate with the game's unit frame hidden under it, health, name, cast bar, the threat badge and advice, the call icon; it draws from the core's data and reads nothing of the game itself | M14.4–M14.6, M15.3–M15.5, M18.5 |
| `Data/Vigil.lua`, `AzerothThreatwarden_Vigilwarden/` (`Module.lua`, `UI/Vigil.lua`) | the module addon of the comforts ([ADR 0031](adr/0031-distance-bands-to-enemies-and-the-vigilwarden-module.md), [SPEC-11 §3](specs/SPEC-11-vigilwarden.md), Italian): in the core its version, its state, the list of its parts and its section of `/atw debug`; in the module the view that starts and stops the parts. `JoinModule` refuses it while its switch is off (`ns.MODULE_SWITCH`) | M20.3 (switch `vigilwarden`, on from `v0.21.0`, the first release whose zip has the folder) |

### Internal events (Bus)

| Event | Raised by | Heard by | Since |
|---|---|---|---|
| `ADDON_READY` | Init, after Config, Locale and Compat | modules that prepare state | M1 |
| `CONFIG_LOADED`, `CONFIG_CHANGED(path)` | Config | Theme, Window, Launcher, Settings | M1 |
| `DISPLAY_CHANGED` | Init (screen size or interface scale) | Window | M1 |
| `ENTERING_WORLD` | Init (`PLAYER_ENTERING_WORLD`) | Settings | M3.5 |
| `SETTINGS_CHANGED(key)` | Settings | no one yet (views follow `CONFIG_CHANGED`) | M1 |
| `THEME_CHANGED(themeId)` | Theme | Settings, other views | M1 |
| `CAPABILITY_CHANGED(id, state)` | Compat | Window (module state), ThreatState | M1 |
| `COMBAT_STARTED`, `COMBAT_ENDED` | Init | Scheduler, Window, Scanner, Recorder | M1 |
| `WINDOW_SHOWN(shown)`, `TAB_CHANGED(tabId)` | Window | Scanner, Demo, tabs | M1 |
| `GROUP_CHANGED(inGroup)`, `DEMO_CHANGED(active)` | Init, Demo | Window; ThreatList and Settings for the demo | M2 (switch `monitor`, on since `v0.2.0`) |
| `TARGET_CHANGED`, `TARGET_STATUS`, `THREAT_SCANNED`, `THREAT_UPDATED`, `STATE_CHANGED`, `THREAT_MODE_CHANGED` | Data | ThreatList, Window; Alerts and Recorder later | M2 (switch `monitor`, on since `v0.2.0`) |
| `AGGRO_CHANGED(mobKey, unitKey, oldUnitKey)` | ThreatState, before the `STATE_CHANGED` of the same update | Alerts; Coach later | M3.2 (switch `monitor`) |
| `ALERT_RAISED(alert)`, `MUTE_CHANGED(muted)` | Alerts | Window, Coach strip, Recorder later | M3.2 (switch `alerts`, on since `v0.3.0`) |
| `COACH_TIP(tip)` | Coach, after each `THREAT_UPDATED` when the tip changes (`nil`: no tip) | Coach strip, Recorder later | M3.3 (switch `coach`, on since `v0.3.0`) |
| `SESSION_STARTED(id)`, `SESSION_ENDED(id, state)`, `SESSIONS_CHANGED()` | Recorder, Storage | Reports, Report, Coach strip (end-of-fight notice); Timeline and Replay from M5 | M4 (switch `recording`, on since `v0.4.0`) |
| `REPLAY_REQUESTED(id, t)` | the report's timeline card, the *Replay* button, `/atw replay` | the replay window | M5.5 (switch `replay`, on since `v0.5.0`) |

Event arguments never hold a secret value or a player name: threat events pass keys (`unitKey`, `mobKey`) into the
model.

## 3. Flow of a threat update

Built in M2. The path from the client to a row of the threat list; the numbered decisions in Compat are the ones
the probe answers.

```mermaid
sequenceDiagram
    autonumber
    participant W as WoW client
    participant I as Init / AceEvent
    participant S as Scheduler
    participant SC as ThreatScanner
    participant C as Compat
    participant M as ThreatModel + Calc
    participant ST as ThreatState
    participant B as Bus
    participant L as ThreatList

    W->>I: PLAYER_REGEN_DISABLED
    I->>B: COMBAT_STARTED
    B->>SC: start
    SC->>S: Start("threat", hz) [probe P10]
    W-->>SC: UNIT_THREAT_LIST_UPDATE (unitTarget) [probe P6]
    S->>SC: tick (bounded, guarded, timed)
    loop each observed unit on the monitored mob [probe P5]
        SC->>C: Threat.Read(unit, mob, record)
        Note over C: 1. ShouldUnitThreatStateBeSecret? → none<br/>2. ShouldUnitThreatValuesBeSecret? → state only<br/>3. UnitDetailedThreatSituation → values<br/>every return checked with issecretvalue [probe P2, P3]
        C-->>SC: mode + record (nil fields keep a reason)
    end
    SC->>M: records (pooled, no allocation per tick)
    M->>M: category, staleness, margin, trend, prediction
    M->>ST: updated records
    ST->>ST: thresholds, hysteresis, tank margin
    ST->>B: THREAT_UPDATED, STATE_CHANGED (on a change only)
    B->>L: repaint the rows that changed
    W->>I: PLAYER_REGEN_ENABLED
    I->>B: COMBAT_ENDED
    B->>S: Stop("threat")
```

1. Combat starts: `Init` turns `PLAYER_REGEN_DISABLED` into `COMBAT_STARTED`. Outside combat nothing is read (ARC-05).
2. The Scanner reads on the threat events and on a bounded tick from the Scheduler; the default rate comes from the
   probe's cost measure **[probe P10]** (provisional 5 Hz, [SPEC-09 Q14](specs/SPEC-09-risks-open-questions.md)).
3. For each unit, `Compat.Threat.Read` asks `C_Secrets` **before** calling and picks the mode: `values`, `state`
   (state only, MON-02) or `none`. A secret or missing value stays `nil` with its reason (`secret`, `nil`, `error`,
   `missing`); it is never compared, formatted or saved.
4. The Model keeps the category of each value (detected, calculated, estimated, predicted); the Calc computes the
   margin and, with at least 3 valid samples, the trend and the time to overtake.
5. ThreatState applies the thresholds (WARNING 82 %, DANGER 91 %, decided by the owner, hysteresis 3 points, Q7) and emits
   `STATE_CHANGED` only on a transition.
6. The list repaints only what changed; a value that is not known is drawn as UNKNOWN with its reason in the tooltip.
7. Combat ends: the tick stops. From M4 the Recorder has been sampling the Model's rows on its own bounded tick and
   recording the Bus events of steps 4–5 into a session (it never calls the threat functions itself, ADR 0016); 5 s
   after the end, unless a chained pull continues it, the session closes and Storage applies the limits.

What M1 does in this flow: steps 1 and the end (`COMBAT_STARTED`/`ENDED`), the Scheduler with no tick running, and,
from M1.4, `Compat.Threat.Read` tested against scripted answers in the mock client. The `monitor` switch is off.

## 4. Data and SavedVariables

```mermaid
flowchart LR
    subgraph Disk["Saved files (WTF)"]
        A["AzerothThreatwardenDB<br/>(account)"]
        C["AzerothThreatwardenCharDB<br/>(per character)"]
    end
    subgraph Mem["In memory"]
        CFGA["Config.db.account<br/>settings, corrupt"]
        CFGC["Config.db.char<br/>ui"]
        POOL["ThreatRecord pool<br/>(never saved)"]
    end
    A -- "Config:Load: migrate, defaults, rules" --> CFGA
    C -- "Config:Load" --> CFGC
```

| Variable | Schema 1 (M1) | Later |
|---|---|---|
| `AzerothThreatwardenDB` | `schema`, `settings` (`language`, `theme`, `effects`, `animations`, `font`, `minimap`), `corrupt` | schema 2 (M2): `settings.monitor`; schema 3 (M3): `settings.alerts`, `settings.coach`; schema 4 (M4): `settings.recording`, `sessions`; schema 5 (fix Q7): the old default thresholds 80/95 become 82/91; schema 6 (M7): `settings.mobs`, `settings.alerts.onlyTarget`; schema 7 (M8): `profiles`, `settings.heatmap`, `settings.palette`, `settings.marks` (M8.2, today's settings copied into the three profiles), and character schema 3 `profile` ([ADR 0020](adr/0020-role-profiles-are-copies-of-chosen-settings-applied-onto-the-live-settings.md)) |
| `AzerothThreatwardenCharDB` | `schema`, `ui` (`shown`, `locked`, `scale`, `pos`, `size.compact`, `size.wide`, `lastTab`, `lastPage`) | schema 2 (M5): `ui.replay` (`pos`, `size`, `speed` of the replay window); schema 3 (M8.2): `profile` (`active`, `auto`, `role`) |

- Defaults, rules (type, range, enum) and migrations live in `Config` ([SPEC-02 §3](specs/SPEC-02-data-model-storage.md#3-savedvariables)).
  A wrong value goes back to its default; a damaged table is set aside under `corrupt` (at most 5 entries); a newer
  schema or a failing migration leaves the data untouched and the addon read-only on it; unknown keys are never
  deleted.
- Every shape change raises the schema by one with an idempotent migration and a test that starts from the previous
  version's data.
- Threat records live in memory only, in a pool; from M4 sessions store compact samples (one string per column,
  8 characters a sample, [SPEC-02 §4](specs/SPEC-02-data-model-storage.md#4-sessioni-registrate-schema-4-m4)) with a
  code that keeps the category and the reason, and gaps are recorded as gaps. `Data/Storage.lua` checks each session
  at load and sets a damaged one aside on its own. Player names are saved only inside sessions, locally ([SPEC-09 Q15](specs/SPEC-09-risks-open-questions.md)).

## 5. Extension points

### For those writing a new module inside the addon

1. Create the file in the right folder (`Core/` infrastructure, `Data/` logic without frames, `UI/` views) and add it
   to the TOC **after** the modules it uses at load.
2. Every new client API: check it in the Forever dump (`../WoW-Addons/docs/api.json`,
   [ADR 0002](adr/0002-wow-forever-target-and-api-dump.md)), add it to the Compat API table and call it only through
   Compat; a missing or secret answer must degrade without an error, with a test for each case.
3. Talk to other modules through the Bus; document a new event at the top of `Core/Bus.lua` and in SPEC-01 §3.3.
4. Every value shown has a category; unknown is shown with its reason.
5. New saved data: defaults and rules in `Config`, a schema bump with its migration and tests.
6. Every visible string is a key in `Locales/enUS.lua` and `itIT.lua` (of the core, or of the folder that alone says it); every colour a token of `UI/Theme.lua`.
7. A part that belongs to a later milestone lands behind a switch in `Core/Features.lua`.
8. Periodic work goes through `Core/Scheduler.lua`; nothing runs on a fixed `OnUpdate`.
9. Test it offline ([ADR 0010](adr/0010-offline-tests-with-lupa-and-a-mock-client.md)): `Tests/test_<module>.lua` on
   the mock client of `Tests/mock/` (add the API there, with its dump entry), with fight scripts (`Tests/lib/fight.lua`)
   for what depends on a fight. What runs on every tick keeps inside the budget of `Tests/long/test_monitor_budget.lua`
   (work, allocation and time in a raid of 40, [SPEC-01 §5](specs/SPEC-01-platform-architecture.md#5-prestazioni-fonte-9)).

### For other addons, macros and players (no stability guarantee)

| Point | Use |
|---|---|
| `/threatwarden`, `/atw` (and `SlashCmdList` from a macro) | show, hide, lock, unlock, reset, settings, about, debug, help |
| The Addon Compartment and the minimap button | open the window or Settings |
| `/atw debug` | a report to paste into a bug report |

Threatwarden offers no public Lua API and reads nothing from other addons ([SPEC-09 Q4](specs/SPEC-09-risks-open-questions.md));
internal tables reachable through `AzerothThreatwarden` exist for tests and may change in any version.

### Adding a language

One more file in `Locales/` that calls `ns.Locale.Register("<code>", { LANGUAGE_NAME = "…", … })` and one line in the
TOC with the other languages. `Config.LANGUAGES` is derived from the registered tables (`Locale.Choices`), and the
*Language* card shows each language's own name. A new file may be partial (missing keys fall back to English, counted as
a warning); `itIT` stays complete. The sentences only the reports say are in `AzerothThreatwarden_Reports/Locales/` (`ns.Locale.Add`, ADR 0043); a
complete language has its file there too. `tools/check_addon.py` and the tests check the files, and `Tests/new_locale.py` adds
a partial `deDE` to a temporary copy to prove nothing else is needed
([SPEC-08 §7](specs/SPEC-08-quality-probe-release.md#7-traduzioni-e-controlli-delle-lingue-m85), the wiki page
[Translating](wiki/Translating.md)).

## 6. How the milestones built it

From the [roadmap](roadmap/README.md): each milestone added the parts below behind its switch, and its release turned
the switch on (except where the table says *off*). The M0 probe is written and waits for the real client.

| Milestone | What it adds | Where it hooks in |
|---|---|---|
| M1 (`v0.1.0`) | skeleton, tests, Compat, Config, languages, look, window, settings, credits, `/atw debug` | everything above marked M1 |
| M2 (`v0.2.0`) | threat on the target, tank, percentages, states, trend, threat list, demo mode | `Data/` scanner, model, state; `UI/ThreatList.lua`; switch `monitor` |
| M3 (`v0.3.0`) | thresholds, alert channels, cooldowns, rule-based Coach | listens to `STATE_CHANGED` and the new `AGGRO_CHANGED`; account schema 3; switches `alerts`, `coach` |
| M4 (`v0.4.0`, MVP) | recorder, sessions, storage limits, combat report | listens to the model and `COMBAT_*`; `db.sessions`; Reports tab |
| M5 (`v0.5.0`) | timeline and replay of a recorded fight | read sessions only (same period functions as the report); character schema 2; switches `timeline`, `replay` |
| M6 (`v0.6.0`) | metrics, comparison, analytics view, text and CSV export | read sessions only, nothing saved (ADR 0018); a `holder` hook in `Report.Walk`; switches `analytics`, `export` |
| M7 (`v0.7.0`) | several mobs and dungeon focus, a **conditional go** before the probe: it reads what the client allows and drops to focus and boss, or to the target only | a separate `MobTracker` beside the Scanner, a pin rule in TargetTracker, account schema 6; capability `otherMobs`; switch `multitarget` (ADR 0019) |
| M8 (`v0.8.0`) | role profiles, heatmap, accessibility, translations, performance pass, CurseForge page and limits, release checklist; `v0.8.0`, then `v1.0.0` prepared and tagged only on the owner's answer (SPEC-09 Q31) | `Data/Profiles.lua` writing the active profile onto the live settings (ADR 0020); row heat in ThreatList and a detached `UI/RaidOverlay.lua` that never touches the game's raid frames (ADR 0021); palettes of the state tokens in Theme; account schema 7, character schema 3; switches `profiles`, `heatmap`, `accessibility` |
| M9 (`v0.9.0`) | zero-clutter: the window shows itself in combat, a minimal combat view, parts the role does not need step aside | `Data/Clutter.lua` over the compact view; switch `zeroclutter` |
| M10 (`v0.10.0`) | the *Aggro lost* cards of a report | `Data/AggroLoss.lua` in the report's slices (ADR 0022); switch `aggrolost` |
| M11 (`v0.11.0`) | the mob window and the Settings window; the time to pull per mob, built and **off** | `UI/MobWindow.lua`, `UI/SettingsWindow.lua`; switch `timetopull` |
| M12 (`v0.12.0`) | role signals and the threat drop seen in the samples | `Data/ThreatDrop.lua` and new Coach rules; switch `rolesignals` |
| M13 (in `v0.14.0`) | the pre-aggro count, built and **off** | `Data/PreAggro.lua` counting from the plate registry; switch `preaggro` |
| M14 (`v0.14.0`, on from `v0.15.0`) | Threatwarden's own enemy nameplates | `Data/Plates.lua` in the core and the module addon `AzerothThreatwarden_Plateswarden/` (ADR 0023–0026); switch `plates` |
| M15 (`v0.15.0`) | the player's threat and advice on every plate | `Data/PlateThreat.lua` and the module's `UI/PlateThreat.lua`; switch `platethreat` |
| M16 (`v0.16.0`) | class-aware advice with the game's own cooldown | `Data/Abilities.lua`, `Data/AbilityBook.lua` read by the Coach; switch `classadvice` |
| M17 (`v0.17.0`) | tactical advice: interrupt, control, weaken | `Data/CastWatch.lua` over the plate registry; switch `tactics` |
| M18 (`v0.18.0`) | call icons with a glossary | `Data/CallIcons.lua` and the module's `UI/CallIcon.lua`, shown in the Dungeon Focus too (ADR 0027); switch `callicons` |

## 7. What waits for the probe

M1 reads no threat, so its foundations stand whatever the probe finds. These points are written as proposals and
M0.7 confirms or changes them ([SPEC-01 §12](specs/SPEC-01-platform-architecture.md#12-cosa-aspetta-il-probe)):

- **Secret threat values** (P3): whether `values`, `state` or `none` is what a player sees in a party, a dungeon and a
  raid; the `C_Secrets` predictions used before each read. If even the state is secret in groups, the Monitor tab and
  the `threat*` capabilities change with the owner's decision; Core, Config and UI do not.
- **Argument form** of the threat functions (token or GUID, P2) and the meaning of `UnitThreatPercentageOfLead`.
- **Threat events** (P6): event-driven reads or sampling first.
- **Other units and mobs** (P5): the group list in M2 and the reach of M7, whose sources M0.7 may turn off in one
  table (`MobTracker.SOURCES`).
- **GUIDs and roles** (P9): the keys of records and sessions.
- **Combat events** (P7, P8): what the Recorder can mark (taunts, deaths, encounters).
- **Cost** (P10): the default sampling rate and the unit limits.
- **`/reload` in combat** (P12): how the Recorder closes an interrupted session.
- `WOW_PROJECT_ID` on Forever (P1) for the Forever check.

Nothing of this document has run in the real client yet.
