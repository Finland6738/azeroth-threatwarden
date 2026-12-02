# Installation

*Italiano: [[Installazione|Installation-it]]*

> **`v1.0.0-rc.1` is a release candidate (pre-release) of `v1.0.0`, with the features of `v0.8.0`.** It has not been
> verified in the real client ([[what is not verified|Limits-and-Compatibility]]).

The latest release is [`v0.12.0`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v0.12.0): the same features plus the role signals, the mob window, the Settings window, zero-clutter and the *Aggro lost* cards, not verified in game either.

## From a release

1. Download the zip of the latest release (`AzerothThreatwarden-….zip`, not the *Source code* archives) from
   [GitHub Releases](https://github.com/Finland6738/azeroth-threatwarden/releases). A release candidate is not marked
   as *Latest*: take its zip from the [`v1.0.0-rc.1` pre-release](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v1.0.0-rc.1).
2. Extract the `AzerothThreatwarden` folder into `<WoW folder>/_forever_/Interface/AddOns/`.
3. Start the game; at the character screen, open *AddOns* and check that Azeroth Threatwarden is enabled.
4. In game, type `/atw`. The window also opens by itself the first time you log in.

## From the source code (testers)

1. Copy `tools/local.example.ini` to `tools/local.ini` and write the path of your AddOns folder in it.
2. In the folder of the repository, run:

```
python -I -X utf8 tools/fetch_libs.py
python -I -X utf8 tools/install_addon.py
```

3. In game, `/reload`.

## Updating and removing

To update, replace the folder with the new one: your settings are kept in the game's saved variables and are migrated
if needed ([[Privacy and Data|Privacy-and-Data]]). To remove the addon, delete the `AzerothThreatwarden` folder.

## Language

English by default, Italian in an Italian client (`itIT`). You can choose the language in [[Settings|Settings]].

![The threat monitor in English, theme Nebula, invented fight](../specs/mockups/previews/monitor-values-nebula.webp)

![The threat monitor in Italian, theme Warden, invented fight](../specs/mockups/previews/monitor-values-warden-it.webp)

*Design previews, not screenshots: drawn from the addon's own layout and texts, because the addon has not been run in the game yet ([all previews](https://github.com/Finland6738/azeroth-threatwarden/blob/main/docs/specs/mockups/previews/README.md)).*
