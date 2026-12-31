# 0041. The legend is a folder the addon loads when its page is opened

- Status: Accepted (the owner's approval of the design, 2026-12-31; not tried in the game)
- Date: 2026-12-31

## Context

The owner asked for an in-game legend of every colour, icon, mark and symbol the player can see. It is some 150 sentences in
25 languages, a few hundred rows of code and data, and a page most players open rarely. The core's memory after the login is
held to a measured limit (`Tests/long/test_memory.lua`), with almost no room left.

## Decision

The legend is a folder of its own, `AzerothThreatwarden_Legend`, with `## LoadOnDemand`, the fifth folder of the package. The
core keeps a door only, `UI/LegendPage.lua`: it adds the page *Legend* to the Settings window and `/atw legend`, and calls
`LoadAddOn` when the page is first shown. The folder joins the core as the other modules do ([ADR 0026](0026-plateswarden-is-a-module-addon-the-player-can-untick.md)),
under the switch `legend`, and draws its samples with the core's widgets, icon sheets and theme tokens. Its texts are its own
(`Locales/`), as the *What's new* popup's are ([ADR 0036](0036-the-whats-new-popup-is-a-folder-loaded-on-demand.md)). It saves
nothing. A folder that is unticked, missing or of another version leaves the page with a sentence that says what to do.

## Alternatives considered

- **In the core.** The sentences alone would have passed the memory limit several times over, for a page seldom opened.
- **In the News folder.** It has another reason to be loaded and another thing to untick.
- **A wiki page only.** The request was for the game, and a page out of the game cannot follow the player's theme, palette,
  *Marks* setting and switches.

## Consequences

- One more folder to install and to keep at the same version as the others.
- A colour or icon changed in the interface changes in the legend by itself; a **new** one has to be added as a row, with its
  text in every language.
