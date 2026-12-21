# 0036. The What's new popup is a folder the addon loads on demand

- Status: Accepted (owner's decision of 2026-12-20 on the folder, written in M25.1; its name is to confirm,
  [SPEC-09 Q161](../specs/SPEC-09-risks-open-questions.md); the core's side and the loading are built in M25.3; on and in the package from `v0.24.0`, M25.R;
  nothing is verified in the game)
- Date: 2026-12-20

## Context

The owner asked for a popup that shows each release's news once, in all 25 languages
([#275](https://github.com/Finland6738/azeroth-threatwarden/issues/275)). It is used for a minute after an update and never
again until the next one, but as files of the addon it would weigh on every login of every player.

Measured offline on 2026-12-20 (`Tests/long/test_memory.lua`): the addon takes 5 261 KB after loading in `v0.23.1`
(5 393 the day before its release) and its budget is 5 400, which the owner does not want raised. A prototype of the part that
only decides *whether* to show something takes about 9 KB and fits; the window, three releases of data and 25 language files would add many times that.

The project already has two module folders, Plateswarden and Vigilwarden
([ADR 0026](0026-plateswarden-is-a-module-addon-the-player-can-untick.md),
[ADR 0031](0031-distance-bands-to-enemies-and-the-vigilwarden-module.md)). They load at every login, because they work in every
fight. ADR 0026 considered a folder loaded by the core and refused it for the nameplates: a second path to test, and a load
in the middle of the game's frame pool. Neither reason holds here: the popup is opened out of combat, seldom, and touches no
frame of the game.

## Decision

1. **A third kind of folder: loaded on demand.** `AzerothThreatwarden_News/` (proposed name) has `## LoadOnDemand: 1` in its
   TOC, the core as its dependency, the same interface and version as the core, and no SavedVariables. It holds the window, the
   texts in 25 languages, the data of the three latest releases and the logo texture.
2. **The core decides, the folder shows.** The core keeps one file without frames, `Data/WhatsNew.lua`: whether there is
   something to show, whether the moment is quiet, the loading, the last version seen. It joins the folder through the hand-over
   of ADR 0026 (`JoinModule`, with a version of the interface between the two).
3. **The core asks the folder's TOC before loading it.** The game answers for the metadata of an addon that is not loaded:
   its `Version`, which must be the core's, and a field of ours, `X-News-Latest`, the newest release that has something to say.
   So a login with nothing to show loads nothing, and a folder of another version is never run.
4. **The addon loads only this folder, and only for two reasons**: there is news to show in a quiet moment, or the player
   asked from *Info*. One attempt for each session.
5. **The player's choice wins.** The folder is in the game's AddOns list like the others; unticked, the popup never opens. The
   addon never calls `EnableAddOn` or any other function that changes that list, and says why only where the player looks for it.
6. **The texts live in the folder**, with the same rules as the addon's (a key in every language, English as the fallback, only
   English and the active language built). This is an exception to ADR 0026, whose modules use the core's strings: here the
   strings are most of the weight.
7. **A release cannot go out without its entry**: the checks of the repository and `tools/release_notes.py --promote` refuse
   it. An entry may say that there is nothing to show.

## Alternatives considered

- **Files of the core**, with memory saved elsewhere to make room: every player would carry the texts of three releases in
  memory at every login for a window seen once.
- **A module loaded at login**, like the other two: the same weight, in another folder.
- **Raising the budget**: refused by the owner.
- **Reading `CHANGELOG.md` or the release page**: an addon can read neither a file nor the network
  ([ADR 0001](0001-local-only-addon-no-network.md)), and the changelog is written for developers.
- **A line in the chat** instead of a window: not what was asked, and nothing is posted in chat by default.
- **Loading the folder to ask it what it has**: simpler, but it would load at every login, which is the cost to avoid.

## Consequences

- Positive: a login with nothing to show costs two settings and at most three questions to the game; the budget stays.
- Positive: later, other things used seldom can follow the same way; each asks for its own decision.
- Negative: a fourth folder in the download and in the AddOns list; the packager, `tools/check_package.py`,
  `tools/check_addon.py`, `tools/install_addon.py`, the test harness and the mock client must know a folder that does not load
  at login.
- Negative: once loaded it stays in memory until the next `/reload`: the game cannot unload an addon.
- Negative: every release needs its texts in 25 languages before it can go out.
- Not verified in the game: the metadata of a folder that is not loaded, what `LoadAddOn` answers for an unticked one, no
  taint after loading, the folder's line in the AddOns list.
- Detailed design: [SPEC-13](../specs/SPEC-13-whats-new-popup.md) (Italian).

## Update (2026-12-21, M25.4): the data and the checks

Point 6 and 7 are built. The folder's texts are 25 files of `Locales/` that register a function with `News.Register` (a mark,
`LANGUAGE_REVIEW`, and a builder), as the core's files do; `News.Text` answers in the core's active language, then in English.
`tools/check_news.py` (called by `tools/check_docs.py`) refuses a release whose data, texts or `## X-News-Latest` are wrong, and
`tools/release_notes.py --promote` refuses to rename *Unreleased* to a version without its entry. `tools/check_fonts.py` measures the
texts in the window with the fonts' own widths ([ADR 0029](0029-each-interface-language-draws-with-a-font-that-covers-its-script.md)).
The core got no key and no byte: after loading it still takes 5 241 KB.

## Update (2026-12-21, M25.5): the window

`UI/News.lua` of the folder is the window: a `Widgets.Dialog` without a veil, so the game behind stays visible and clickable
([SPEC-09 Q164](../specs/SPEC-09-risks-open-questions.md), applied), with its own texture of the logo (`Media/logo_news_256.tga`, the only file of the folder's
`Media/`; `tools/check_addon.py` knows a folder's own media). Its five font objects are added to the core's table and built by the core's own setup when the window
is first built, so the core did not grow. Once loaded and drawn the folder takes about 425 KB in the offline test (limit 553, its own, measured by
`Tests/long/test_news_memory.lua`): it is not part of the 5 400 KB after loading, because the game does not load it at the login.

## Update (2026-12-21, M25.6): the *Info* button, the fortieth row and `View.ShowCard`

The core now has the last of its parts. **While the developer's switch `news` is off the player sees nothing of it**: no button in *Info*, no
row or card in the *Features* page (the row is in `FeatureToggles.LIST` with `unseen`, and `FeatureToggles.Shown` leaves it out of the page, of the
count of `/atw debug` and of the button that turns functions on), as the card of the crowd control announcement stays out with `ccannounce`. The wiki, the README and the
CurseForge page say *not available yet* and name no version, as they did for the pool alert. `View.ShowCard(name)` opens the *Settings* page at any card, and the
popup's button uses it, with the *Features* page as the answer for a card that is not there. The core has eight new keys (the sentences of
SPEC-13 §6.3 reuse `CMD_VW_VERSION`). The memory needed a real saving first: the 104 rules of `Core/Config.lua` that were each their own table
`{ type = "boolean" }` or `{ type = "table", container = true }` (and the ones the profile loops and `FEATURE_DEFAULTS` made) are two shared tables, since a rule is only read: about
18 KB, against the 6 KB the keys, the row, the button and `ShowCard` cost. Nothing is raised: the inner limit of `Tests/long/test_memory.lua` goes down.

## Update (2026-12-21, M25.R): the popup comes out as `v0.24.0`

The owner answered [SPEC-09 Q162](../specs/SPEC-09-risks-open-questions.md) with "Prepara la v0.24.0": the popup comes out before `v1.0.0`, in a version of its own. M25.R turns the developer's switch `news` on, takes the folder out of `HELD` and of `ignore` and puts it in `move-folders`, so the package has **four** folders, and `tools/check_package.py` requires the folder's texture `Media/logo_news_256.tga`. The entry of `0.24.0` in `Data/Releases.lua` is the first, and the *Features* page has 40 rows. What was said in M25.6 about the wiki, the README and the CurseForge page (*not available yet*) is replaced by the description of the shipped popup. The tag is the owner's separate word; nothing of the popup has been tried in the game.
