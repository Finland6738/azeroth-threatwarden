# CurseForge page: draft for the owner

Draft of the project page for `v0.8.0` and, after it, `v1.0.0` ([SPEC-08 §9](specs/SPEC-08-quality-probe-release.md#9-pagina-curseforge-e-documentazione-dei-limiti-m87),
Italian; [SPEC-09 Q6](specs/SPEC-09-risks-open-questions.md); the first CurseForge candidate was `v0.4.0`).
**Nothing is published on CurseForge** (releases are on
GitHub only): the owner creates the project and the secret
([RELEASING](RELEASING.md#setting-up-curseforge-once)). Title, summary and keywords follow
[SPEC-00 §6](specs/SPEC-00-vision-scope.md#6-nome-tono-e-identità) and the source specification §16.

## Before publishing

- [ ] The CurseForge project exists and its ID is in the TOC.
- [ ] The `CF_API_KEY` secret is set.
- [ ] The game version **WoW Forever** exists in the project's choices.
- [ ] Approve the title ([Q17](specs/SPEC-09-risks-open-questions.md)): the draft uses the title of the specification,
  ending in *Combat Replay*.
- [ ] The published file is `v0.8.0` or later: profiles, heatmap and accessibility are switched on only from `v0.8.0`
  (M8.R), and the self-sizing window and new translations are first released there. Do not publish this text with an
  older file.
- [ ] Run the [probe](spike/README.md), P1 to P12.
- [ ] Run the in-game checklists ([M1](checklists/M1.md) to [M7](checklists/M7.md), then [M8](checklists/M8.md)) and the
  [full release check](checklists/release.md).
- [ ] Rewrite *What is verified*, the notice at the top of the description and the feature list with what the probe and
  the checklists showed. Remove every feature that did not work; if the game blames the raid frame marks, remove them.
- [ ] For `v1.0.0` ([Q31](specs/SPEC-09-risks-open-questions.md)): the text below is written for the final `1.0.0`
  (released on 2026-12-22 before the in-game checks, by the owner's decision). Drop *Not verified in the game* only for what
  has been verified.
- [ ] Upload the [images](#images): the avatar, the header and the gallery of `docs/curseforge/`, each gallery image
  with its title and its caption as written (every caption ends with *Design preview, not a screenshot.*). They are
  design previews, never to be presented as screenshots; replace them with real screenshots, names hidden, once the
  in-game checks have been made.

> **2026-12-22:** the latest release is now `v1.0.0`: every function is on, by the owner's decision, before the in-game
> checks; the *Pull in* time per mob, the count of hostile nameplates before a pull (off until you turn it on) and the Coach's
> *may flee* tip (silent until a probe gives the number of a humanoid creature) come with it; not tried in the game. The
> description below is updated to it.

> **2026-12-21:** the release `v0.24.0` was: the *What's new* window (once after an update, in a quiet moment; a button on the
> Info page; a fortieth switch in the Features page; a fourth folder in the zip, loaded only when there is something to show; not
> tried in the game).

> **2026-12-20:** the release `v0.23.1` was, fixes only (the periodic work now runs, the addon's own fonts load,
> a round state badge, the pool alert goes away and can be moved, the last fight stays in the windows, raid markers on
> the nameplates; not verified in the game).

> **2026-12-16:** the release `v0.23.0` was (the *Features* page, the crowd control announcement and the ground
> pool alert, both off until you turn them on; not verified in the game). The in-game checks run on the newest version, and
> the final `1.0.0` is planned after them.

> **2026-12-14:** the release `v0.22.0` was (a hint for an enemy behind the camera, the distance band of
> group members, easier-to-read colours; not verified in the game).

> **2026-12-13:** the release `v0.21.0` was (two Coach tips about your pet and the *Vigilwarden* module).

> **2026-12-12:** the latest release is now `v0.20.0`, which changes nothing in the game (M20 is switched off); the
> description below is the one of `v0.19.0` and stays true.

> **2026-12-10:** the release `v0.19.0` was (the interface in 25 languages; all but English and Italian
> machine-translated; not verified in the game). The description below is updated to it.

> **2026-12-08:** the release `v0.18.0` was (call icons: a mob a non-tank takes from the tank gets an icon and a
> name to call it by, the same for everyone with the addon, with no message between players; not verified in the game).

> **2026-12-07:** the release `v0.17.0` was (tactical advice: *Interrupt*, *Control it*, *Weaken it*).

> **2026-12-06:** the release `v0.16.0` was (class-aware advice: the Coach can name a threat ability your
> character knows).

> **2026-12-04:** the release `v0.15.0` was (*Plateswarden* on, with your threat on each plate and the
> Coach's short advice).

> **2026-12-03:** the release `v0.14.0` was (a window error fixed; *Plateswarden* and the pre-aggro count
> included but switched off, so the description below does not list them). There is no `v0.13.0`.

> **2026-12-02:** the latest release is now `v0.12.0` (role signals in the Coach); the final `1.0.0` follows all the
> milestones.

> **2026-12-01:** the release `v0.11.0` was (mob window and Settings window); the final `1.0.0` follows all the
> milestones.

> **2026-11-30:** the latest release is `v0.10.0` (zero-clutter and *Aggro lost* added); the description below is updated to it, and the
> notes about `1.0.0-rc.1` above apply to it too.

## Images

Ready to upload, in [`docs/curseforge/`](curseforge/README.md), made by `python -X utf8 tools/make_curseforge.py` from the
design previews ([ADR 0013](adr/0013-design-previews-original-art-invented-data.md)). Each image of the interface says
*Design preview, not a screenshot* in a strip across its bottom; keep that sentence in the captions. CurseForge does not
take WebP, so these are PNG and JPEG.

| File | Where | Title | Caption |
|---|---|---|---|
| [`00-avatar.png`](curseforge/00-avatar.png) | Project avatar (400 × 400) | — | — |
| [`00-header.jpg`](curseforge/00-header.jpg) | First line of the description, as an image (1600 × 400) | Azeroth Threatwarden | Threat monitor, Coach and combat replay for WoW Forever. Design preview, not a screenshot. |
| [`01-overview.jpg`](curseforge/01-overview.jpg) … [`08-combat-replay.jpg`](curseforge/08-combat-replay.jpg) | *Images* (gallery), in this order (1920 × 1080) | see [the list](curseforge/README.md) | see [the list](curseforge/README.md) |
| [`09-tour.gif`](curseforge/09-tour.gif) | *Images* (gallery), last; or under the header in the description (960 × 643, animated) | A tour of the interface | see [the list](curseforge/README.md) |

The full list with every title and caption, ready to paste, is [`docs/curseforge/README.md`](curseforge/README.md).

## Project name

Azeroth Threatwarden — Threat Meter, Coach & Combat Replay

## Summary

A local-only threat monitor, threat coach, combat report and combat replay addon for WoW Forever. Not yet verified in
the game.

## Description

*Copy from here to the end of the section.*

**Know your threat. Understand your mistakes. Prevent aggro loss.**

Azeroth Threatwarden is a threat meter and threat monitor addon for **WoW Forever** (`## Interface: 16001`), with a
threat coach, an aggro warning, a combat report, a combat replay, threat analytics with export, a Dungeon Focus for the
other mobs of a pull, role profiles and a heatmap. It is an independent addon, for players who want an Omen alternative
that says what it knows and what it does not.

> **Not yet verified in the game.** It has been tested only offline, with a simulated client. The check
> of which data WoW Forever gives an addon has not been run, and no in-game checklist has been completed. The game may
> hide threat values from addons in some situations: the addon then shows only the threat state, or says *Unknown*. It
> does not guess. Everything listed below is what the addon is built to do, not what has been seen working in the game.

### What is in version 1.0.0

| Feature | What it is built to do | What depends on the game |
|---|---|---|
| **Threat monitor** | The group's threat on the enemy you target: tank, percentage, margin, trend and a state (Safe, Warning, Danger, Unknown) | Whether the numbers, or even the state, can be read |
| **Aggro warnings** | Alerts in the addon's window when a risk begins, with a cooldown, an optional sound and a quick mute. Defaults: Warning at 82 %, Danger at 91 % | Readable data; whether the default thresholds suit the game |
| **Threat coach** | Short advice for your role, with its reason and confidence. No class rotations | Readable data and group roles |
| **Combat report** | Fights in a group or instance are recorded on your computer: duration, time in Warning and Danger, tank changes, aggro losses, deaths, alerts, data quality. It never claims to know why | What the monitor could read |
| **Timeline and combat replay** | A chart of a recorded fight with its events; play, pause, seek, step. Estimates and gaps look different from detected readings | What was recorded |
| **Threat analytics** | Numbers per fight with their category and a comparison against the same enemy; *Insufficient data* when there is too little. No player rankings | What was recorded |
| **Export** | A fight, events, readings or a comparison as text or CSV in a box you copy yourself; group names can be replaced. No file is written, nothing is sent | What was recorded |
| **Dungeon Focus** | In a pull with several mobs, the ones your group risks losing; a click makes the monitor follow one, without changing your game target. Alerts about other mobs are optional and off by default | Which mobs an addon may read: possibly only focus and bosses, or only your target. Mobs nobody targets need enemy nameplates |
| **Role profiles** | Tank, Healer and Damage settings that follow your group role or your choice; never changed in combat | Whether the group role can be read; without it the profile stays |
| **Heatmap** | A light tint on monitor rows by state. Optional marks over the game's party and raid frames, **off by default**, drawn on top without changing them | Whether those frames can be read and whether the game objects to it. **Not tried in the game**: turn the marks off if the game reports a blocked action |
| **Accessibility** | Two colour-blind friendly palettes (checked by computer simulation only); marks as icons and words, words only or icons only; a state is always an icon and a word | How they look in the real client |
| **Comfortable window** | The monitor window grows with its rows; a notice at the end of a recorded fight; a menu on the minimap button (right click) and a *Last fight* button open the report and replay without commands | How it behaves with the real fonts, scales and raid sizes |
| **Zero-clutter** | New in 0.9.0: the window can open with combat only; a minimal combat view; the pull bar and the Coach strip step aside where your group or role does not need them; an eye button or `/atw view` brings everything back | Whether the group, the role and other mobs can be read |
| **Why did we lose aggro?** | New in 0.10.0: after a fight, a card for each time a non-tank took the enemy, with what was recorded and a link to the replay. It never claims to know the cause | Whether the monitor sees every change of holder; a tank role in the group |
| **Pull in** | New in 1.0.0: in the Dungeon Focus, a prediction of when another player may take each mob if the trend continues, up to 10 seconds; the pull bar adds it to its warning | Whether the game gives the threat numbers of mobs other than your target; in a dungeon they may be secret. **Not tried in the game** |
| **Before a pull** | New in 1.0.0, off until you turn it on: out of combat, in a group or an instance, how many enemy nameplates are not in combat, as a hypothesis | Whether the game answers about enemy nameplates out of combat. Zero counted is not a guarantee |
| **Mob and Settings windows** | New in 0.11.0: the mobs of a pull in a window of their own (off by default); a gear button opens the Settings in their own window | How they look with the real fonts and screens |
| **Role signals** | New in 0.12.0: tips in the Coach for your role (another mob may change hands, ease off healing, your threat probably dropped), a *Signals* card in Settings and a *Percentage drops* line in the report. Hypotheses are marked as such; never an alert | Whether the game gives threat values in instances; whether the tips help or distract |
| **Plateswarden** | The addon's own enemy nameplates, with your threat, the holder and a short advice on each; a separate module you can untick | Which mobs and values can be read; stays off with another nameplate addon |
| **Class and tactical advice** | The Coach can name a threat ability your character knows, or say *Interrupt*, *Control it*, *Weaken it* | Whether the spell book and casts can be read; the ability table has not been checked on WoW Forever |
| **Call icons** | A mob a non-tank took from the tank gets an icon and a name to call in voice chat, the same for everyone with the addon, with no message between players | Whether a mob's identity can be read; needs a known tank and the Plateswarden plates |
| **Pet tips** | New in 0.21.0: the Coach can say *A mob is on your pet* and, as a hypothesis, *Your pet may have pulled on its own* | Whether the pet's mode and combat can be read |
| **May flee** | In 1.0.0 but **silent**: the Coach's hypothesis that a humanoid mob with little health left may run for help waits for the number the game uses for a humanoid creature, which the addon does not guess | That number (a probe check), and whether enemy health can be read in a dungeon |
| **Vigilwarden** | New in 0.21.0, a separate module you can untick: a greyed-out setting says why; your threat next to the pointer and a taskbar flash on critical alerts (both off at first) | Whether your threat on the pointed enemy can be read and the game icon can flash |
| **Enemies near their aggro radius** | New in 0.21.0, off at first: out of combat, a small panel with a distance band (only a band, from the game's range answers) and an estimated aggro radius for hostile enemies with a nameplate; a mark on one nameplate, a stricter guard while you are away, one line for a ghost, and a click on a row to target by name | Whether the game answers range questions on enemy nameplates, and whether the estimated radius matches the server. It never says an enemy will not attack |
| **Enemy behind the camera** | New in 0.22.0, off at first: out of combat, an arc when an enemy near its estimated aggro radius is behind the camera, as a hypothesis; it needs the panel above | Whether the game says that a nameplate is behind the camera. No arc is not a guarantee |
| **Distance of group members** | New in 0.22.0, off at first: a distance band or *?* on the game's party and raid frames, for healers and tanks; in the power bar by default, or below the frame or top right (your choice, from 0.24.0) | Whether the game answers about group members' range or position, and whether it objects to a label on its frames. **Not tried in the game** |
| **Features page** | New in 0.23.0, 40 switches since 0.24.0: one on/off switch for each function; what you turn off draws and listens to nothing, and nothing saved is deleted | How the page looks and behaves in the real client |
| **Crowd control announcement** | New in 0.23.0, **off until you turn it on**: one message in your party or raid chat for each crowd control you suffer, which other players read | Whether the game tells an addon about the crowd control and lets it write in chat. **Not tried in the game** |
| **Ground pool alert** | New in 0.23.0, off until you turn it on: a *MOVE!* window when hits of one magic school follow one another closely. A guess, with no sound | Whether the game gives the school of a hit. It does not say where a hit comes from |
| **What's new window** | New in 0.24.0: after an update, once for each version, in a quiet moment and never in combat, a card tells you what changed, with a button on the Info page to read it again and a switch in the Features page; in all 25 languages, in a folder of its own that loads only when there is something to show | Whether the game loads the folder on demand and how the window looks in the real client. **Not tried in the game** |
| **Languages** | 25 languages, listed below | Which fonts the game client has; nothing seen in the game |

### Languages

English, Italiano, Deutsch, Français, Español, Português, Русский, Українська, Ελληνικά, Tiếng Việt,
Bahasa Indonesia, 简体中文, 繁體中文, 한국어, 日本語, Polski, Čeština, Română, Magyar, Türkçe, Nederlands, Svenska, Dansk,
Norsk bokmål, Suomi.

**All but English and Italian are machine-translated** (by an AI) and not yet read by a native speaker: **corrections
are welcome** ([how to correct a language](https://github.com/Finland6738/azeroth-threatwarden/wiki/Translating)). Thai,
Hebrew, Arabic and Hindi are left out: the game draws text left to right without joining or reordering letters, so
they would come out reversed or broken. No language has been seen in the game yet.

### Limits

- Only WoW Forever. No support is claimed for any other version of the game.
- The monitor follows one enemy: yours, a friend's target, or the one you pick in the Dungeon Focus. Other mobs are
  only shown, never recorded.
- Values come from what the game gives an addon. When it gives none, you see *state only*, *Not available*,
  *Insufficient data* or *Unknown*. The combat log is not read.
- Predictions say *may*; they are estimates. Thresholds and reading rate are provisional defaults.
- A recording stores what the monitor saw; nothing is filled in afterwards. The oldest are removed at the limits (25
  recordings or about 2 MB by default). A long one takes a moment to appear.
- The replay and the comparison pause during combat. A very long fight does not fit in one export of its readings; the
  box says how many rows were left out.
- Profiles do not guess your role from your specialization and never change in combat.
- Raid frame marks hide if the group changes during a fight; other addons' raid frames get none.
- Performance in party and raid has not been measured in the game.
- Use together with other addons has not been tried.

More: [Limits and Compatibility](https://github.com/Finland6738/azeroth-threatwarden/wiki/Limits-and-Compatibility).

### Not verified in the game

The answers to the questions of the API check (whether threat values can be read, how pulling aggro is computed, which
units and mobs answer, events, group roles, restrictions, what survives a reload); the default thresholds (82 % and
91 %), set from play experience and not measured; performance; the assumptions of the simulated client (threat
computation, secret values, raid frames); whether the raid frame marks cause blocked actions.

### What is verified

*Offline* means automated tests with a simulated client.

| Item | Offline | Real game |
|---|---|---|
| Target client identified and documented | from the game's API list only | **not yet** |
| API probe completed | tool written | **not run** |
| Game functions used, checked on the client | checked against the API list | **not yet** |
| Threat monitor in real conditions | yes | **not yet** |
| Unknown and insufficient data handled | yes | **not yet** |
| Alerts configurable and unobtrusive | yes | **not yet** |
| No Lua errors | yes | **not yet** |
| Performance in party and raid | estimates only | **not yet** |
| Saved data versioned and migrated | yes | **not yet** |
| Settings survive reload and logout | simulated | **not yet** |
| Coach, recording, report, timeline, replay, analytics, export | yes | **not yet** |
| Dungeon Focus, profiles, heatmap, raid frame marks | yes | **not yet** |
| Accessibility, window comfort | yes | **not yet** |
| Plateswarden, class and tactical advice, call icons | yes | **not yet** |
| Vigilwarden, distance bands, behind the camera, group distance, the pet tips, the pool alert | yes | **not yet** |
| The *Features* page, the crowd control announcement | yes | **not yet** |
| The 25 languages and their fonts | yes | **not yet** |

### Privacy

No network, no addon messages, no telemetry, and nothing posted in chat. One exception, **off until you turn it on**: a
single chat message to your group each time you are crowd controlled, which other players read. Recordings keep the names of your
group members so the report can show them; they stay in your saved variables and you can delete them. An export can
hold those names: it leaves the game only if you copy it.

### Commands

`/atw` shows or hides the window, `/atw reports` the reports, `/atw replay` the replay, `/atw focus` the Dungeon Focus,
`/atw profile` the role profile, `/atw view` the hidden parts, `/atw vw` Vigilwarden, `/atw settings` the settings, `/atw mute` mutes alerts, `/atw demo` plays an invented
fight, `/atw help` lists everything.

### Feedback and source

Source code, manual and issues: <https://github.com/Finland6738/azeroth-threatwarden>. Please never paste other
players' names.

GNU GPL v3.0. Created and designed by Finland. Made with the Italian guild NEBULA. World of Warcraft is a trademark of
Blizzard Entertainment, Inc.; this is an independent fan project, not affiliated with or endorsed by Blizzard.

## Categories and keywords

Suggested categories: *Combat*, *Boss Encounters* (only if it fits after the tests). Keywords the text already uses
naturally: threat meter, threat monitor, threat coach, aggro warning, threat analysis (as *combat report*), combat
replay, Omen alternative, WoW Forever.
