# Installation

Azeroth Threatwarden runs on **World of Warcraft: Forever** only (interface `16001`). It comes as five folders: the addon
itself, **Plateswarden**, its own enemy nameplates, **Vigilwarden**, a few comforts, **News**, the window that tells you what
changed after an update, and **Legend**, the page that explains its colours and icons; you can switch off the last four.

> **Not verified in the game yet.** The current version, `v1.3.0`, is tested offline on a simulated client only
> ([[Limits and Compatibility|Limits-and-Compatibility]]).

## Install from a release

1. Open the [latest release](https://github.com/Finland6738/azeroth-threatwarden/releases/latest) and download the zip
   `AzerothThreatwarden-….zip`. Do not take the *Source code* archives: they are not the addon.
2. Extract **all five** folders of the zip into `<WoW folder>/_forever_/Interface/AddOns/`:
   - `AzerothThreatwarden`: the addon;
   - `AzerothThreatwarden_Plateswarden`: its nameplates ([see below](#the-second-folder-plateswarden));
   - `AzerothThreatwarden_Vigilwarden`: its comforts ([see below](#the-third-folder-vigilwarden));
   - `AzerothThreatwarden_News`: the *What's new* window ([see below](#the-fourth-folder-news));
   - `AzerothThreatwarden_Legend`: the *Legend* page ([see below](#the-fifth-folder-legend)).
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

## The third folder: Vigilwarden

`AzerothThreatwarden_Vigilwarden` is **Vigilwarden**, a few comforts around the fight. It is a separate addon that needs
Azeroth Threatwarden. Without it, untick *Azeroth Threatwarden: Vigilwarden* in the **AddOns** list, then `/reload`; or
type `/atw vw off`. What it gives: [[Vigilwarden|Vigilwarden]].

## The fourth folder: News

`AzerothThreatwarden_News` holds the window that tells you what changed after an update, with its texts in the 25 languages.
It is in the zip from `v0.24.0`. It is a separate addon that needs Azeroth Threatwarden,
and the game loads it **only when there is something to show** (or when you click *What's new* on the Info page), so a
login with nothing new leaves nothing running. Untick *Azeroth Threatwarden: News* in the **AddOns** list if you never want
it; the button on the Info page then says how to tick it back. What it gives: [[About|About#the-whats-new-button]].

## The fifth folder: Legend

`AzerothThreatwarden_Legend` holds the [[Legend|Settings#legend]] page, with its texts in the 25 languages. It is in the zip from
`v1.3.0`. It is a separate
addon that needs Azeroth Threatwarden, and the game loads it **only when you open the page**.

## A sixth folder, after v1.3.0: Reports

From the version after `v1.3.0` the zip has one more folder, `AzerothThreatwarden_Reports`, with the
[[reports|Combat-Reports]], the [[replay|Threat-Replay]], the [[analytics|Threat-Analytics]] and the export. The game loads it **only when you
open one of them**, so the addon takes less memory; the first opening after a login or a `/reload` takes a moment longer. Keep it ticked in
the **AddOns** list: without it your fights are still recorded, but you cannot open them, and a line in your chat says why.

## Update

Replace all the folders with the ones from the new zip. Always take them from the **same** zip: Plateswarden and
Vigilwarden refuse to run with another version of the addon, and `/atw pw` and `/atw vw` say so; the News folder is left alone
when it comes from another version, and the button on the Info page says so. Your settings and recordings are kept, and updated to the
new version when needed ([[Privacy and Data|Privacy-and-Data]]).

## Remove

Delete the `AzerothThreatwarden`, `AzerothThreatwarden_Plateswarden`, `AzerothThreatwarden_Vigilwarden`,
`AzerothThreatwarden_News` and `AzerothThreatwarden_Legend` folders, and `AzerothThreatwarden_Reports` if you have it. The saved settings and recordings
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

3. In the game, type `/reload`. The script installs all the folders above.
