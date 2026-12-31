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
- [ ] For `v1.3.0` ([Q31](specs/SPEC-09-risks-open-questions.md)): the text below is written for `1.3.0` (like `1.0.0`, released
  before the in-game checks, by the owner's decision). Drop *Not verified in the game* only for what
  has been verified.
- [ ] Upload the [images](#images): the avatar, the header and the gallery of `docs/curseforge/`, each gallery image
  with its title and its caption as written (every caption ends with *Design preview, not a screenshot.*). They are
  design previews, never to be presented as screenshots; replace them with real screenshots, names hidden, once the
  in-game checks have been made.

> **2026-12-31, after `v1.3.0` (M18.16):** the header, the gallery and the tour are drawn again, with the new logo and the players' names and surnames.
> The surnames come with the next version: upload the images with it. `06-dungeon-focus.jpg` and the tour still show a tank as *Safe* in place of *Ward*.

> **2026-12-31:** the description below is updated for `v1.3.0`, ready to paste: the legend, *Ward*, *Danger* for whoever holds without the tank role,
> the fifth folder; not tried in the game. No image was drawn again for it: `06-dungeon-focus.jpg` and the tour still show a tank holding an enemy as *Safe*
> (it now reads *Ward*), and every image shows the old logo in its title bars.

> **2026-12-28:** the description below is updated for `v1.2.0`, ready to paste: the Reports window with its table, *Delete all...* and *By place*; not tried
> in the game. `v1.1.1` is not published on its own; what it holds comes with this version.
> The image `07-aggro-lost.jpg` and the tour are drawn again: upload them in place of the old ones.

> **2026-12-27:** the description below named `v1.1.0` in its version box and in the title of *Features*: `v1.1.1` is not published on its own ([Q166](specs/SPEC-09-risks-open-questions.md)). Nothing else changes, and no image does.

> **2026-12-26:** the description below is updated for `v1.1.0`, ready to paste: the four looks of the nameplates' cast bar, the Coach's
> *Interrupt?* when nobody knows, the tooltips in the colours of the theme; not tried in the game. The header, the first four images of
> the gallery and the tour are drawn again: upload them in place of the old ones.

> **2026-12-22:** the description below was rewritten for `v1.0.0` in the structure of the live page (which still showed the
> `v0.18.0` text).

> **2026-12-22:** the release `v1.0.0` was: every function is on, by the owner's decision, before the in-game
> checks; the *Pull in* time per mob, the count of hostile nameplates before a pull (off until you turn it on) and the Coach's
> *may flee* tip (silent until a probe gives the number of a humanoid creature) come with it; not tried in the game.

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

The text for `v1.3.0`, ready to paste in CurseForge's editor (Markdown): copy everything inside the box. It keeps the structure the
owner put on the live page (the title line, the Ko-fi badge, the footer). The two lines in brackets mark where the header image and
the animated tour already uploaded on the page stay: keep those images there and delete the two lines. Everything it lists is
tested offline only; the *Version 1.3.0* box and *What is verified* say so, and change only after the in-game checks.

````markdown
# Know your threat. Understand your mistakes. Prevent aggro loss.

[![Support me on Ko-fi](https://storage.ko-fi.com/cdn/kofi3.png)](https://ko-fi.com/finland6738)

*(image: header — keep the header image already uploaded on this page)*

**Azeroth Threatwarden** is a threat monitor, threat coach and combat analysis addon for **WoW Forever** (`## Interface: 16001`). It shows who has threat on your enemies, warns you before you pull aggro, gives you its own enemy nameplates and lets you replay a fight afterwards. It is an independent addon, for players who want an Omen alternative that says what it knows and what it does not.

> **Version 1.3.0: every function is in, but the in-game tests have not been done yet.** It has been tested only offline, with a simulated client; the checks in the game come after this release. WoW Forever may hide some data from addons: the addon then shows only the threat state, or says *Unknown*. It does not guess.

*(image: tour gif — keep the animated tour already uploaded on this page)*

## Features (version 1.3.0)

### During the fight

- **Threat monitor**: the group's threat on your enemy, with the tank, percentage, margin, trend and a clear state: *Safe*, *Warning*, *Danger* or *Unknown*. Whoever holds an enemy without being the tank reads *Danger*, and a tank holding it with room reads *Ward* (new in 1.3.0).
- **Aggro warnings**: alerts when a risk begins, with a cooldown, an optional sound and a quick mute. Defaults: Warning at 82 %, Danger at 91 %.
- **Dungeon Focus**: in a pull with several mobs, the ones your group risks losing, also in a window of their own. A click makes the monitor follow one, without changing your game target.
- **Pull in** (new in 1.0.0): in the Dungeon Focus, a prediction of when another player may take each mob if the trend continues, up to 10 seconds.
- **Before a pull** (new in 1.0.0, off until you turn it on): out of combat, in a group or an instance, how many enemy nameplates are not in combat. A hypothesis: zero counted is not a guarantee.
- **The last fight stays**: when a fight ends, the windows keep its last readings, marked *Last fight*, until the next one starts.
- **Zero-clutter**: a minimal combat view that opens with combat if you want and hides what your role or group does not need. One click brings everything back.

### Plateswarden: enemy nameplates

- The addon's own **enemy nameplates**: health, name, level coloured by difficulty as in WoW (purple from 7 levels above), classification, raid marker, target and cast bar, at a size from 50 % to 200 %.
- **Can you interrupt it?** (new in 1.1.0): the cast bar says it with a colour and a symbol. Blue with a hand: it can be interrupted. Yellow with a stopwatch: it can, but your ability is not ready. Grey with a lock: it cannot. Violet with a question mark: not known.
- **Your threat on every plate**, with a state badge and who holds the mob.
- **A short advice on every plate** in Warning or Danger, such as *Ease off* or *Take it back*.
- **Call icons**: a mob that a non-tank took from the tank gets an icon and a name to call in voice chat, such as *"kill the Flame"*. Players with Threatwarden see the same icon, with no messages between them.
- It is a separate module: untick it in the AddOns list, or type `/atw pw off`, to keep the game's plates.
- **The game's plates should no longer come back in a fight** (fixed in 1.3.0, not tried in the game yet).

### Threat Coach

- **Advice for your role**, with its reason and how confident it is. No class rotations.
- **Advice for your class**: it can name a threat ability your character actually knows, with its cooldown.
- **Tactical advice**: *Interrupt*, *Control it* or *Weaken it*, when you know an ability that fits. When nobody knows whether a cast can be interrupted, it asks: *Interrupt?*
- **Role signals** for tanks, healers and damage dealers, and **pet tips**: *A mob is on your pet* and, as a hypothesis, *Your pet may have pulled on its own*.
- **May flee** (in 1.0.0, but silent for now): a humanoid mob with little health left may run for help. It needs a check in the game first, and stays quiet until then.

### Vigilwarden: comforts

A second module you can untick. Most of its parts are off until you turn them on.

- **Disabled settings explain why**, your **threat next to the mouse pointer**, and the **game icon flashes** on a critical alert.
- **Enemies near their aggro radius**: out of combat, a small panel with a distance band and an estimated aggro radius for nearby hostile enemies; a mark on one nameplate, a stricter guard while you are away, and a click on a row to target the mob.
- **Enemy behind the camera**: an arc when such an enemy is behind your camera, as a hypothesis.
- **Distance of group members**: a distance band on the game's party and raid frames, for healers and tanks; in the power bar, below the frame or top right.
- **Damage under your feet**: a *MOVE!* window when hits of one magic school follow one another closely. A guess, with no sound.

### After the fight

- **Reports window** (new in 1.2.0): every recorded fight in a table beside the monitor, to sort, open, replay, export or delete, one or all of them.
- **Combat report**: duration, time in Warning and Danger, tank changes, aggro losses, deaths, alerts and data quality.
- **Why did we lose aggro?**: a card for each time a non-tank took the enemy, with what was recorded and a link to the replay. It never claims to know the cause.
- **Timeline and combat replay**: play, pause, seek and step through a recorded fight. Estimates and gaps look different from detected readings.
- **Threat analytics and export**: compare fights against the same enemy and copy them as text or CSV, with group names replaced if you wish. No player rankings.

### Made your way

- **A legend in the game** (new in 1.3.0): a page of Settings, or `/atw legend`, explains every colour, icon and mark, with pictures, only for what you have switched on.
- **A switch for every function**: the *Features* page of Settings turns each of the 40 functions on or off. What is off draws and listens to nothing, and nothing you saved is deleted.
- **What's new**: after an update, once and in a quiet moment (never in combat), a small window tells you what changed. A button on the Info page opens it again; a switch turns it off.
- **Crowd control announcement** (off until you turn it on): one chat message to your group each time you are crowd controlled. Other players read it.
- **Role profiles** (Tank, Healer, Damage) that can follow your group role.
- **Heatmap** tint on monitor rows, and optional marks on the game's party and raid frames (off by default).
- **Three themes**: Nebula, Aurora and Warden; from 1.1.0 the tooltips of the addon have their colours too.
- **Accessibility**: colour-blind friendly palettes, and states shown with icons and words, not colour alone.
- **25 languages**: English, Italiano, Deutsch, Français, Español, Português, Русский, Українська, Ελληνικά, Tiếng Việt, Bahasa Indonesia, 简体中文, 繁體中文, 한국어, 日本語, Polski, Čeština, Română, Magyar, Türkçe, Nederlands, Svenska, Dansk, Norsk bokmål, Suomi. All but English and Italian are machine-translated: corrections are welcome.

## Honest by design

Every value is **detected, calculated, estimated, predicted or a hypothesis**, and the addon says which. What cannot be known is shown as unknown, never invented. Advice says *you can*, never *this will*.

## Install

The zip holds **five folders**: `AzerothThreatwarden` and its modules `_Plateswarden`, `_Vigilwarden`, `_News` and `_Legend`. Copy all five into `Interface/AddOns`; you can untick the last four in the game.

## Limits

- **WoW Forever only.** No support is claimed for any other version of the game.
- The monitor follows one enemy at a time. Other mobs are shown but not recorded, and what can be read about them depends on the game. *Pull in* needs the threat numbers of mobs other than your target, which the game may keep secret in a dungeon.
- Advice on the plates, tactical advice and call icons need the Plateswarden nameplates. Call icons also need a known tank.
- The yellow look of the cast bar needs the tactical advice, which knows your abilities. In a dungeon the game may hide from addons whether a cast can be interrupted: the game itself then chooses the look, and the addon does not know which one it shows.
- The class ability table comes from Classic Era and has not been checked class by class on WoW Forever.
- Vigilwarden's aggro radius is an estimate from the classic formula; its distance bands depend on what the game answers about enemy nameplates.
- A recording stores only what the monitor saw. The oldest are removed at the limit (25 recordings or about 2 MB by default).
- Plateswarden stays off if Plater, ThreatPlates, TidyPlates, Kui_Nameplates, NeatPlates or ElvUI is loaded.
- Performance in party and raid has not been measured in the game.

## Not verified in the game

Which threat data WoW Forever gives an addon (the API check has not been run); the default thresholds (82 % and 91 %), set from play experience and not measured; *Pull in*, the count before a pull and the *may flee* tip; whether the cast bar shows the right look, above all in a dungeon; the new tooltips; Vigilwarden's distance bands and aggro radius; the crowd control announcement and the pool alert; the What's new window; the legend, *Ward* and the fixed nameplates; performance; the assumptions of the simulated client (threat computation, secret values, raid frames); whether the raid frame marks cause blocked actions.

## What is verified

| Area | Offline tests | Real game |
|---|---|---|
| All features listed above | Yes, with a simulated client | **Not yet** |
| Which data WoW Forever gives an addon | No | **Not yet** |
| Pull in, the count before a pull, may flee | Simulated | **Not yet** |
| Whether a cast can be interrupted | Simulated | **Not yet** |
| Same call icon on two players' screens | Simulated | **Not yet** |
| The 25 languages and their fonts | Yes | **Not yet** |
| Performance in party and raid | Estimates only | **Not yet** |

## Privacy

No network, no addon messages, no telemetry, and nothing posted in chat. One exception, **off until you turn it on**: a single chat message to your group each time you are crowd controlled, which other players read. Recordings keep the names of your group members so the report can show them; they stay in your saved variables and you can delete them. An export can hold those names: it leaves the game only if you copy it.

## Commands

| Command | What it does |
|---|---|
| `/atw` | Show or hide the window |
| `/atw settings` | Open the settings |
| `/atw legend` | Open the legend of colours and icons |
| `/atw focus` | Open the Dungeon Focus |
| `/atw pw` | Turn Plateswarden on or off |
| `/atw vw` | Turn Vigilwarden on or off |
| `/atw reports` | Open the combat reports |
| `/atw replay` | Replay the latest fight |
| `/atw profile` | Show or choose the role profile |
| `/atw view` | Show what zero-clutter has hidden |
| `/atw mute` | Mute the alerts |
| `/atw demo` | Play an invented fight |
| `/atw help` | List all commands |

## Feedback and source

Source code, manual and issues: <https://github.com/Finland6738/azeroth-threatwarden>. When you report a problem, please never paste other players' names.

---

GNU GPL v3.0. Created and designed by Finland. Made with the Italian guild NEBULA. World of Warcraft is a trademark of Blizzard Entertainment, Inc.; this is an independent fan project, not affiliated with or endorsed by Blizzard.
````

## Categories and keywords

Suggested categories: *Combat*, *Boss Encounters* (only if it fits after the tests). Keywords the text already uses
naturally: threat meter, threat monitor, threat coach, aggro warning, threat analysis (as *combat report*), combat
replay, Omen alternative, WoW Forever.
