# About and credits

![Azeroth Threatwarden logo](../../assets/logo-source.webp)

**Azeroth Threatwarden** is a threat monitor, alerts, coaching and combat analysis addon for World of Warcraft:
Forever. It runs only in your client: no addon messages, no telemetry, and your recordings stay on your computer
([[Privacy and Data|Privacy-and-Data]]).

## Credits

- **Created and designed by Finland.**
- **Made with the Italian guild NEBULA** ([the guild's page](https://nebula-community.github.io/giochi/wow-forever/)).
  The NEBULA logo is used with the guild's permission.

The way [[Plateswarden|Plateswarden]] creates and fills its nameplates was learned from **ThreatPlates** and
**Plater**. The code is rewritten: none of theirs is copied. The Info page says so too, once Plateswarden is switched on.

## In the game

The same credits are on the **Info** page of Settings: open it with `/atw about`, or with the **Info** pill at the top of
the Settings window (also in the game's own settings window). It shows the logo and the version, the credits with the
NEBULA logo (the dark one on the Nebula and Warden themes, the light one on Aurora), the links, the licence and the
notices.

![The Info page, theme Warden: the logo, the credits, the links](../specs/mockups/previews/about-warden.webp)

![The Info page, theme Aurora, with the light NEBULA logo](../specs/mockups/previews/about-aurora.webp)

*Design previews, not screenshots: drawn from the addon's own layout and texts, because the addon has not been run in the game yet ([all previews](https://github.com/Finland6738/azeroth-threatwarden/blob/main/docs/specs/mockups/previews/README.md)).*

The game cannot open a web page, so every link is a box: click it, the text is selected, press **Ctrl+C** and paste it
into your browser. The boxes cannot be edited.

## The What's new button

> **Not available yet.** The button and everything it opens are switched off in the released versions. They arrive with a
> later version; until then the Info page is as described above.

A button, ***What's new***, will stand under the version in the first card of the Info page. It opens the window that tells
you what changed in the last releases, the same one that opens by itself, once for each version and account, after an
update and in a quiet moment (never in combat). The button opens it whenever you want, **also if you turned the popup off
in the [[Features page|Settings#features]]**, and nothing is asked of the game until you click it.

If it cannot open, a sentence under the button says why:

| Sentence | What to do |
|---|---|
| *Tick "Azeroth Threatwarden: News" in the game's AddOns list, then type /reload.* | the folder was unticked: tick it |
| *The folder "Azeroth Threatwarden: News" is missing: install the addon again.* | install the addon again, with all its folders from the same zip |
| *"Azeroth Threatwarden: News" comes from another version of Azeroth Threatwarden. Install the folders of the same version, then type /reload.* | the folders come from two different zips |
| *The news cannot be opened now.* | the game refused to load the folder: `/reload`, and if it happens again [report it](https://github.com/Finland6738/azeroth-threatwarden/wiki/Reporting-Bugs-and-Feedback) with `/atw debug` |
| *After combat.* | try again when the fight is over |

![The Info page with the What's new button, and the sentence when the folder is unticked, theme Nebula](../specs/mockups/previews/about-news-nebula.webp)

*Design preview, not a screenshot.*

## Links

| What | Address |
|---|---|
| Source code, manual and bug reports | https://github.com/Finland6738/azeroth-threatwarden |
| Support the project (Ko-fi) | https://ko-fi.com/finland6738 |

## Licence and notices

Azeroth Threatwarden is free software under the **GNU GPL v3.0**. The fonts, the pictures and the libraries that come
with it, and the licence of each, are listed in
[docs/third-party.md](https://github.com/Finland6738/azeroth-threatwarden/blob/main/docs/third-party.md).

It is a fan-made addon. It is not made by, and not affiliated with, Blizzard Entertainment.
