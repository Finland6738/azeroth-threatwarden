# Azeroth Threatwarden

<img src="assets/logo-source.webp" alt="Azeroth Threatwarden logo" width="160" align="right">

**Know your threat. Understand your mistakes. Prevent aggro loss.** Azeroth Threatwarden is a threat monitoring,
threat coaching and combat analysis addon for **World of Warcraft: Forever**. It shows who is generating threat on
which mob, warns you before you pull aggro, records your fights and explains what happened, always telling what is
**known** from what is **estimated**.

> **Latest: [`v0.18.0`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v0.18.0)** adds **call icons**: a mob that a non-tank takes from the tank gets an icon on its plate and in the
> Dungeon Focus, the same for everyone with Threatwarden and with a name to call it by, with no message between
> players; not verified in the game.
>
> **[`v0.17.0`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v0.17.0)** adds **tactical advice**: with an ability your character knows, the Coach can say
> *Interrupt*, *Control it* or *Weaken it*, and every Plateswarden plate has its own advice; not verified in the game.
>
> **[`v0.16.0`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v0.16.0)** adds **class-aware advice**: in Warning and Danger the Threat Coach can name one threat ability your character knows,
> with the game's own cooldown on its icon; not verified in the game.
>
> **[`v0.15.0`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v0.15.0)** turns on **Plateswarden**, the addon's own enemy nameplates, with your threat on
> each plate and the Coach's short advice; not verified in the game.
>
> **[`v0.14.0`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v0.14.0)** fixes a window error and ships **Plateswarden** (own enemy nameplates) and the **pre-aggro
> count switched off**, until their in-game checks; not verified in the game.
>
> **[`v0.12.0`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v0.12.0)** adds role signals to the Threat Coach (tips for the tank, the healer and the damage dealer, with a *Signals* card in Settings and a line in the report); not verified in the
> game.
>
> **[`v0.11.0`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v0.11.0) adds a window of its own for the mobs and the Settings window**, also not verified in the game.
>
> **[`v0.10.0`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v0.10.0) adds *Why did we lose aggro?*** to zero-clutter (`v0.9.0`) and the features of `v1.0.0-rc.1`: after a fight, a card
> for each time a non-tank took the enemy, with a link to the replay. It has not been verified in the game.

> **Status: [`v1.0.0-rc.1`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v1.0.0-rc.1) is a release candidate (pre-release)
> of `v1.0.0`, with the same features as `v0.8.0`. It is checked by offline tests only and has not been verified in the
> game** ([what is not verified](docs/wiki/Limits-and-Compatibility.md#not-verified-in-v100-rc1)). The final `v1.0.0`
> comes after the in-game checks. Download it
> from [GitHub Releases](https://github.com/Finland6738/azeroth-threatwarden/releases)
> ([how to install](docs/wiki/Installation.md)). The Monitor tab shows who threatens the mob you target, the tank, the
> percentage, the margin, the trend and a state, or *state only* / *unknown* with the reason when the client gives no
> numbers; `/atw demo` plays an invented fight. A strip in that tab warns you once when a risk begins and gives one
> short tip with its reason ([Alerts and Coach](docs/wiki/Alerts-and-Coach.md)), never in chat; `/atw mute` silences
> the alerts. Fights in a group or an instance are recorded on your computer, and the Reports tab (`/atw reports`)
> shows a [report of each](docs/wiki/Combat-Reports.md), with a timeline of the threat; the
> [replay](docs/wiki/Threat-Replay.md) (`/atw replay`) steps through a recorded fight;
> [Threat Analytics](docs/wiki/Threat-Analytics.md) describes a fight with numbers, compares fights against the same
> enemy and exports them as text or CSV that you copy yourself. Thresholds (Warning 82 %, Danger 91 %), cooldown and sampling
> rate are provisional ([Threat Monitor](docs/wiki/Threat-Monitor.md)). It also has saved settings (versioned, with
> migrations), the ecosystem look, a movable window (a gear in its title bar opens the Settings, in a window of their own
> sized to the screen, with an Info page with the credits; from `v0.11.0`), the
> [commands](docs/wiki/Commands.md) `/atw` and `/threatwarden`, a minimap button and the Addon Compartment entry. The
> Monitor window grows with its rows, and the latest report and replay open without commands, from a menu (right click on the minimap button) and a *Last fight* button
> ([Interface tour](docs/wiki/Interface-Tour.md)). [Role profiles](docs/wiki/Settings.md#role-profiles) follow your group
> role or your choice, the [heatmap](docs/wiki/Threat-Monitor.md#the-heatmap) tints the rows, and
> [Accessibility](docs/wiki/Settings.md#accessibility) offers colour-blind friendly colours. In a pull with
> several mobs, the [Dungeon Focus](docs/wiki/Dungeon-Focus.md) lists the ones at risk, with optional alerts about them;
> how much it can show depends on what the client lets an addon read. The addon is
> checked by offline tests only: the M0 probe and the in-game checks of [M1](docs/checklists/M1.md),
> [M2](docs/checklists/M2.md), [M3](docs/checklists/M3.md), [M4](docs/checklists/M4.md),
> [M5](docs/checklists/M5.md), [M6](docs/checklists/M6.md), [M7](docs/checklists/M7.md) and
> [M8](docs/checklists/M8.md) are still open, as is the [full release check](docs/checklists/release.md). The
> [probe](docs/spike/README.md) (a development tool, never distributed) checks in the real
> client which threat data WoW Forever gives an addon, because the client may hide threat values from addons in some
> situations: the client and the threat functions, including whether their values are secret (P1–P4), which units and
> mobs answer, the threat events, GUIDs and roles (P5, P6, P9), the combat events and the damage meter (P7, P8), the
> cost of sampling, the restrictions and what survives a reload (P10–P12). So the
> [MVP check](docs/checklists/M4.md#12-mvp-check) is not met yet: it waits for those checks in the real client.

[Italiano](README.it.md) · [Roadmap](ROADMAP.md) · [Specification (Italian)](docs/specs/README.md) ·
[Architecture](docs/ARCHITECTURE.md) · [Decisions](docs/adr/README.md) · [User manual](docs/wiki/Home.md)
([Italiano](docs/wiki/Home-it.md))

## What it looks like

Design previews, not screenshots: drawn from the addon's own layout and texts, because it has not been run in the game
yet ([all previews: English and Italian, three themes](docs/specs/mockups/previews/README.md)).

![The Settings window in two columns, theme Nebula](docs/specs/mockups/previews/settings-nebula.webp)

![The Info page and the credits, theme Warden](docs/specs/mockups/previews/about-warden.webp)

![The threat monitor with an invented fight, theme Aurora](docs/specs/mockups/previews/monitor-values-aurora.webp)

![The Coach strip of a damage dealer, theme Nebula](docs/specs/mockups/previews/coach-dps-nebula.webp)

## Planned features

| Area | What you get | Milestone |
|---|---|---|
| **Threat Monitor** | Every group member's threat on your target, the tank, the scaled percentage (100% pulls aggro), the margin, the trend, and a clear state: **Safe**, **Warning**, **Danger** or **Unknown** | M2 |
| **Alerts and Coach** | Warnings before you overtake the tank, with cooldowns and a quick mute, never in chat; short advice with its reason and a confidence | M3 |
| **Combat Report** | Every fight recorded while it happens; at the end, threshold crossings, time in danger, tank changes | M4 (MVP) |
| **Threat Timeline and Replay** | How threat moved during a fight, with play, pause and seek; estimates and gaps clearly marked | M5 |
| **Threat Analytics** | Descriptive numbers per fight and across fights, and an export to copy; no blame rankings | M6 |
| **Multi-target / Dungeon Focus** | The mobs where your group is closest to losing aggro, if the client allows it; from `v0.11.0` also in a [window of their own](docs/wiki/Dungeon-Focus.md#a-window-of-its-own), off by default | M7, M11.1b |
| **Zero-clutter** | The window opens with combat if you want, a minimal combat view, parts your role or group does not need step aside, one click brings them back | M9 (`v0.9.0`) |
| **Why did we lose aggro?** | A card for each time a non-tank took the enemy, with what was recorded and a link to the replay | M10 (`v0.10.0`) |
| **Profiles and Heatmap** | Presets for tanks, damage dealers and healers; colour-blind friendly states | M8 |

**Next.** M9, M10, the windows of M11 and the role signals of M12 are out, as `v0.9.0`–`v0.12.0`. `v0.15.0` turns on
Threatwarden's **own enemy nameplates**, *Plateswarden*, with your threat on each plate (M14, M15; a separate addon
folder you can untick in the game's AddOns list,
[ADR 0026](docs/adr/0026-plateswarden-is-a-module-addon-the-player-can-untick.md)). The **pre-aggro** count (M13) and the
**Time-to-Pull per mob** column (M11) are built and still off. `v0.16.0` adds **advice by class**: the Coach can name an ability the
character knows (M16, behind a switch you can turn off in the *Advice* card). `v0.17.0` adds **tactical advice** (M17; same card) and its own short advice on every plate in
Warning or Danger (M15.7). `v0.18.0` adds **call icons**
with a glossary for the mobs the tank has lost (M18; two switches in the *Plateswarden* card). The final `v1.0.0` comes
after all the milestones.

**Honest data.** Every number is either read from the game, calculated from it, estimated or predicted, and the
addon shows which; when the game does not give a value, it says *Unknown* instead of guessing
([ADR 0003](docs/adr/0003-data-reliability-categories.md)).

**Private by design.** No network, no addon messages, nothing posted in chat; your recordings stay on your computer and
you can delete them ([ADR 0001](docs/adr/0001-local-only-addon-no-network.md)).

## Limits

> **Nothing has been verified in the game.** Neither the M0 probe, nor any in-game checklist (M1–M8), nor the
> [full release check](docs/checklists/release.md) has been run. Only WoW Forever
> (`## Interface: 16001`); no other version is claimed.

- The addon shows only what the game lets an addon read: percentages, *state only*, or *Unknown* with the reason.
- The monitor follows one enemy; how many other mobs the Dungeon Focus can show depends on the client.
- Performance has offline estimates only. Use with other addons has not been tried.
- Not verified in the game: the probe questions P1–P12, the default thresholds (82 % and 91 %), the cost of reading,
  and what the simulated client assumes (threat computation, secret values, raid frames).
- The raid frame marks of the heatmap are off by default and have not been tried against the game's protected frames;
  turn them off if the game reports a blocked action.

| Item | Offline tests | Real game |
|---|---|---|
| Target client identified and documented | from the API dump only | not verified |
| API probe completed | tool written | not run |
| APIs used, verified on the client | checked against the dump | not verified |
| Threat Monitor in real conditions | tested | not verified |
| Unknown and insufficient data handled | tested | not verified |
| Alerts configurable and unobtrusive | tested | not verified |
| No Lua errors | tested | not verified |
| Performance in party and raid | estimates | not measured |
| Saved data versioned and migrated | tested | not verified |
| Settings survive reload and logout | simulated | not verified |
| Limits and compatibility documented | [manual page](docs/wiki/Limits-and-Compatibility.md) | to review after the checks |
| CurseForge page promising nothing unverified | [draft](docs/curseforge.md) | not published |

Details: [Limits and Compatibility](docs/wiki/Limits-and-Compatibility.md).

## How it is built

- Target: WoW Forever, `## Interface: 16001` ([ADR 0002](docs/adr/0002-wow-forever-target-and-api-dump.md)); Lua 5.1
  with embedded Ace3.
- Threat read only from the game's unit threat API, on events and by bounded sampling during combat
  ([ADR 0004](docs/adr/0004-threat-from-the-unit-threat-api-sampled-in-combat.md)).
- English by default, Italian from the first version; another language is one file and one TOC line, and may be
  partial ([Translating](docs/wiki/Translating.md), [ADR 0009](docs/adr/0009-interface-and-documentation-languages.md)).
- The look of the owner's addon family (Finland Dragon Credit Points, Azeroth Accord), with a **Warden** theme drawn
  from the logo ([ADR 0015](docs/adr/0015-interface-follows-the-ecosystem-style.md)).
- Offline tests with a mock client and scripted fights ([ADR 0010](docs/adr/0010-offline-tests-with-lupa-and-a-mock-client.md)).

## Development

```bash
python -I -X utf8 tools/fetch_libs.py
python -I -X utf8 tools/check_docs.py
python -X utf8 Tests/run_tests.py
```

The first downloads the embedded libraries (never committed), the second checks documentation, addon and package, the
third runs the offline tests (`python -m pip install --user lupa==2.8` once; [CONTRIBUTING](CONTRIBUTING.md#4-checks-and-tests)).
[Releasing](docs/RELEASING.md) and [third-party material](docs/third-party.md).

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). Issues, pull requests and public docs are in English; the specification is in
Italian.

## Licence

[GNU GPL v3.0](LICENSE), for the code and the documentation ([ADR 0011](docs/adr/0011-license-gpl-3.md)).
World of Warcraft is a trademark of Blizzard Entertainment, Inc.; this is an independent fan project, not affiliated
with or endorsed by Blizzard.

## Credits

- **Created and designed by Finland.**
- **Made with the Italian guild NEBULA** ([the guild's page](https://nebula-community.github.io/giochi/wow-forever/)).
  The NEBULA logo is used with the guild's permission.
- Support the project on [Ko-fi](https://ko-fi.com/finland6738); report a problem or suggest something in the
  [issues](https://github.com/Finland6738/azeroth-threatwarden/issues).
