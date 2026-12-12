# Installation

Azeroth Threatwarden runs on **World of Warcraft: Forever** only (interface `16001`). It comes as two folders: the addon
itself and **Plateswarden**, its own enemy nameplates, which you can switch off.

> **Not verified in the game yet.** The current version, `v0.19.0`, is tested offline on a simulated client only
> ([[Limits and Compatibility|Limits-and-Compatibility]]).

## Install from a release

1. Open the [latest release](https://github.com/Finland6738/azeroth-threatwarden/releases/latest) and download the zip
   `AzerothThreatwarden-….zip`. Do not take the *Source code* archives: they are not the addon.
2. Extract **both** folders of the zip into `<WoW folder>/_forever_/Interface/AddOns/`:
   - `AzerothThreatwarden`: the addon;
   - `AzerothThreatwarden_Plateswarden`: its nameplates ([see below](#the-second-folder-plateswarden)).
3. Start the game. At the character screen, open **AddOns** and check that *Azeroth Threatwarden* is enabled.
4. Log in. The window opens by itself the first time; after that, type `/atw` to show or hide it.

Next: [[your first fight|First-Fight]].

## The second folder: Plateswarden

`AzerothThreatwarden_Plateswarden` is **Plateswarden**, the addon's own enemy nameplates. It is a separate addon that
needs Azeroth Threatwarden, and it is on by default.

- **Keep the game's nameplates:** untick *Azeroth Threatwarden: Plateswarden* in the **AddOns** list, then `/reload`.
  Your settings are kept.
- **Switch it off for now:** type `/atw pw off`, or use the Plateswarden card of [[Settings|Settings#plateswarden]].
  No `/reload` needed.
- **Check it:** `/atw pw` says whether it is on, and how to enable it when it is unticked.

What it shows: [[Plateswarden|Plateswarden]].

## Update

Replace both folders with the ones from the new zip. Always take both from the **same** zip: Plateswarden refuses to
run with another version of the addon, and `/atw pw` says so. Your settings and recordings are kept, and updated to the
new version when needed ([[Privacy and Data|Privacy-and-Data]]).

## Remove

Delete the `AzerothThreatwarden` and `AzerothThreatwarden_Plateswarden` folders. The saved settings and recordings
stay in the game's saved variables until you delete them there too.

## Language

The interface speaks 25 languages and follows the language of your game when it has a translation, English otherwise.
All but English and Italian are machine-translated. You can choose the language in
[[Settings|Settings#language]].

## From the source code (testers)

1. Copy `tools/local.example.ini` to `tools/local.ini` and write the path of your AddOns folder in it.
2. In the folder of the repository, run:

```
python -I -X utf8 tools/fetch_libs.py
python -I -X utf8 tools/install_addon.py
```

3. In the game, type `/reload`. The script installs the two folders above and a third, `AzerothThreatwarden_Vigilwarden`:
   [[Vigilwarden|Vigilwarden]], a module that is not released yet and does nothing.
