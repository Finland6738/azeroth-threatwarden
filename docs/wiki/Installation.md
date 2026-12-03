# Installation

*Italiano: [[Installazione|Installation-it]]*

> **`v1.0.0-rc.1` is a release candidate (pre-release) of `v1.0.0`, with the features of `v0.8.0`.** It has not been
> verified in the real client ([[what is not verified|Limits-and-Compatibility]]).

The latest release is [`v0.14.0`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v0.14.0): the same features plus the role signals, the mob window, the Settings window, zero-clutter and the *Aggro lost* cards, not verified in game either.

## From a release

1. Download the zip of the latest release (`AzerothThreatwarden-….zip`, not the *Source code* archives) from
   [GitHub Releases](https://github.com/Finland6738/azeroth-threatwarden/releases). A release candidate is not marked
   as *Latest*: take its zip from the [`v1.0.0-rc.1` pre-release](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v1.0.0-rc.1).
2. Extract every folder of the zip into `<WoW folder>/_forever_/Interface/AddOns/`: `AzerothThreatwarden` and, in the
   releases from `v0.14.0`, also `AzerothThreatwarden_Plateswarden` ([see below](#the-second-folder-plateswarden)).
3. Start the game; at the character screen, open *AddOns* and check that Azeroth Threatwarden is enabled.
4. In game, type `/atw`. The window also opens by itself the first time you log in.

## From the source code (testers)

1. Copy `tools/local.example.ini` to `tools/local.ini` and write the path of your AddOns folder in it.
2. In the folder of the repository, run:

```
python -I -X utf8 tools/fetch_libs.py
python -I -X utf8 tools/install_addon.py
```

3. In game, `/reload`. The script installs both folders.

## The second folder: Plateswarden

`AzerothThreatwarden_Plateswarden` is **Plateswarden**, the addon's own enemy nameplates: a separate addon that needs
Azeroth Threatwarden. In the *AddOns* list it is the line *Azeroth Threatwarden: Plateswarden*: untick it to keep the
game's nameplates, tick it again (then `/reload`) to get them back; its settings are kept either way. While it is
loaded you can also turn it off from Threatwarden itself, without `/reload`. Plateswarden is switched off in `v0.14.0`: until a
later version turns it on, the folder is there but does nothing. Then `/atw pw` turns it off and on, and says how to enable it when it is unticked. What it does is on [[Plateswarden|Plateswarden]].

## Updating and removing

To update, replace the folders with the new ones, both from the same zip: your settings are kept in the game's saved
variables and are migrated if needed ([[Privacy and Data|Privacy-and-Data]]). To remove the addon, delete the
`AzerothThreatwarden` and `AzerothThreatwarden_Plateswarden` folders.

## Language

English by default, Italian in an Italian client (`itIT`). You can choose the language in [[Settings|Settings]].

![The threat monitor in English, theme Nebula, invented fight](../specs/mockups/previews/monitor-values-nebula.webp)

![The threat monitor in Italian, theme Warden, invented fight](../specs/mockups/previews/monitor-values-warden-it.webp)

*Design previews, not screenshots: drawn from the addon's own layout and texts, because the addon has not been run in the game yet ([all previews](https://github.com/Finland6738/azeroth-threatwarden/blob/main/docs/specs/mockups/previews/README.md)).*
