# M25 — The What's new popup

**Goal:** after an update the player sees once, in a quiet moment, what is new in that release: a card with the addon's logo
faded behind the text, a summary of up to four pieces and, only where it helps, a detail page like a small guide
(what it is, two or three steps, a button that opens the setting). In all 25 languages, in a folder of its own that the addon
loads only when there is something to show
([#275](https://github.com/Finland6738/azeroth-threatwarden/issues/275);
[SPEC-13](../specs/SPEC-13-whats-new-popup.md);
[ADR 0036](../adr/0036-the-whats-new-popup-is-a-folder-loaded-on-demand.md); SPEC-00 D73).

**Exit criterion:** in the offline client an updated account sees the popup once, never in combat, in an instance or over another
window, and a login with nothing to show loads nothing and leaves nothing running; the addon stays within 5 400 KB after loading; no
release can be prepared without its entry in every language. No budget is raised.

*State (2026-12-21): specified (M25.1); M25.2 to M25.6 built (the part that decides, the data, the window, the *Info* button and the switch's row), the switch `news` on from M25.R and the folder in the package.*

> **Version `v0.24.0`.** The owner answered [SPEC-09 Q162](../specs/SPEC-09-risks-open-questions.md) on 2026-12-21: the popup comes out before
> `v1.0.0`, in a version of its own after `v0.23.1`. M25.R turns the switch `news` on and puts the folder in the package; **the tag is the owner's
> separate word**. The names of the folder are Q161.

| Step | Model | Effort |
|---|---|---|
| M25.1 Specification and previews | Opus | high |
| M25.2 A little more room in the memory | Sonnet | low |
| M25.3 The folder loaded on demand, and when it opens | Opus | high |
| M25.4 The news as data, 25 languages, the release checks | Sonnet | high |
| M25.5 The window | Sonnet | high |
| M25.6 The *Info* page, the switch, the manual | Sonnet | medium |
| M25.7 In-game checklist M25 | Sonnet | low |
| M25.R Release preparation | Sonnet | medium |

**Budgets** ([SPEC-13 §7](../specs/SPEC-13-whats-new-popup.md#7-il-costo)). The addon takes 5 261 KB after loading
(`v0.23.1`) and may take 5 400; the part of the popup that stays in the core needs about 9 KB before its texts, so **it fits already**.
The large saving planned here, the codes of `Data/Session.lua` made by the first recording, came out with `v0.23.1`. M25.2 keeps
only the small one that is left, about 21 KB: nothing after it needs it, and it goes before M25.3 only because both
change `Core/Compat.lua`.

### M25.1 — Specification and previews
- Branch: `step/m25-1-news-popup-spec`
- Session: Opus, high
- Depends on: the owner's decisions and approved mockup of 2026-12-20 (#275)
- Spec: SPEC-13 (new); ui-style §3.16; SPEC-00, SPEC-01, SPEC-02, SPEC-09; ADR 0036 (new), 0001, 0003, 0009, 0026, 0029, 0034
- Scope: the behaviour, every reason to wait, the skipped releases, the data with its limits, the saved value, the loading on
  demand and its failures, the cost, the tests; the logo without its backdrop (`news_logo` of `tools/make_media.py`) and the
  measured contrast; the previews (`tools/mockup_news.py`); this plan.
- Done when:
  - [x] Every state, reason to wait and failure has its rule and its test; the memory and the contrast are measured;
    `check_docs.py` passes.
- Real client: none (specification).
- *Done (2026-12-20):* SPEC-13, ADR 0036, 19 previews, questions Q161–Q164, risk R28. Measured: 5 261 KB after loading
  on `v0.23.1` (5 393 before it); a saving of 21 KB tried on a copy; at 18 % every text keeps 4.5:1 (the least 4.69, `accent-text` in Aurora).

### M25.2 — A little more room in the memory
- Branch: `step/m25-2-memory-room`
- Session: Sonnet, low
- Depends on: M25.1
- Spec: SPEC-13 §7; SPEC-08 §8
- Scope: `since` and `probe` of the catalogue of `Core/Compat.lua` (130 entries) become comments that the test reads from the file.
  Nothing the player sees changes. The codes of `Data/Session.lua` are **already done** (`v0.23.1`).
- Done when:
  - [x] `Tests/long/test_memory.lua` measures at most **5 245 KB** after loading (5 261 today); no budget is raised;
    every entry of the catalogue still says since when and which probe.
- *Done (2026-12-21):* `since`/`probe` of the 129 entries are a trailing comment `-- since Mn, probe Pn`; `test_compat.lua`
  reads them from the file; nothing else read the fields. Memory after loading: 5 261 → 5 238 KB (4 850 tests, long suite).
- Tests: SPEC-13 §9, row M25.2; the whole long suite.
- Real client: nothing to see; the memory line of `/atw debug`.

### M25.3 — The folder loaded on demand, and when it opens
- Branch: `step/m25-3-on-demand`
- Session: Opus, high
- Depends on: M25.1 (M25.2 first, only because both change `Core/Compat.lua`)
- Spec: SPEC-13 §3, §4, §6; SPEC-02 §3.27; ADR 0026, 0036; SPEC-09 Q161
- Scope: the switch `news` (off); the folder with its TOC and `Module.lua` and a view that only answers; `Data/WhatsNew.lua`; the
  Compat functions of SPEC-13 §6.2; `account.newsSeen` and `settings.features.news`; the *News* debug section; the folder in
  `.pkgmeta`, `HELD`, `tools/check_package.py`, `tools/check_addon.py`, `tools/install_addon.py`, `Tests/run_tests.py`, the long tests'
  workflow; `LoadOnDemand`, `LoadAddOn` and the metadata in the mock client.
- Done when:
  - [x] Each row of SPEC-13 §3.1, §3.2, §4.2 and §6.3 gives its answer; a login with nothing to show loads nothing and leaves no frame,
    event, tick or listener; never twice for a version; the costs of §7 hold.
- *Done (2026-12-21):* `Data/WhatsNew.lua` in the core and the folder with `Module.lua`, `Data/Offer.lua` (what an opening offers) and a view
  that answers *not on the screen* until M25.5, so no version can be taken as seen by mistake. A folder that does not say
  `X-News-Latest` is *not known*: nothing is written. Costs: at most 2 700 instructions at the login, 1 700 and 0 bytes a tick. Memory
  after loading 5 238 → 5 241 KB: about 27 KB more, nearly all given back by the catalogue of `Core/Compat.lua`.
- Tests: SPEC-13 §9, row M25.3.
- Real client: `/atw debug`, *News*: the version of the folder read before it loads; what the game answers with the folder
  unticked; the reasons to wait near a merchant, at the mailbox, with the map open, in a dungeon.

### M25.4 — The news as data, 25 languages, the release checks
- Branch: `step/m25-4-news-data`
- Session: Sonnet, high
- Depends on: M25.3
- Spec: SPEC-13 §5; ADR 0009, 0029; SPEC-08 §11; SPEC-09 Q163
- Scope: `Data/Releases.lua` with the three latest releases and their texts in 25 languages, machine-translated ones marked as today;
  the words of the window; `tools/check_news.py`, called by `tools/check_docs.py`; `release_notes.py --promote` that stops without an
  entry; `tools/check_fonts.py` on the new files, with the room of the window; `docs/RELEASING.md`; the glossary if a term is new.
- Done when:
  - [x] Each rule of SPEC-13 §5.4 refuses a made-up mistake and accepts the real data; every text fits in every language.
- Tests: SPEC-13 §9, row M25.4.
- Real client: none (data).
- *Done (2026-12-21):* `Data/Releases.lua` (0.24.0: 1 piece; 0.23.1: 4; 0.23.0: 3, with 3 detail pages), `Data/Texts.lua`
  (`News.Register`, `News.Text`, `News.L`, `News.Release`: English and the active language only) and 25 files of `Locales/` with
  37 keys each (28 texts, 9 words of the window); English is the source, the 24 others `machine`. `tools/check_news.py` (37 made-up
  mistakes) is called by `check_docs.py`; `check_fonts.py` measures the texts in the window's room (the greatest, Greek, takes 365 of
  428 points for a title); `release_notes.py --promote` stops without an entry; `check_addon.py` reads the folder's own keys. Memory
  after loading unchanged (5 241 KB).

### M25.5 — The window
- Branch: `step/m25-5-window`
- Session: Sonnet, high
- Depends on: M25.4
- Spec: SPEC-13 §2, §8; ui-style §3.16; ADR 0013, 0015; SPEC-09 Q164
- Scope: `UI/News.lua` of the folder: the summary, the details, the dots and arrows, the other releases, the scale, closed by a
  fight; the five font objects; the texture `logo_news_256.tga` from `tools/make_media.py` and its line in `docs/third-party.md`; the
  previews redrawn from the folder's own files instead of the drafts of `tools/mockup_news.py`.
- Done when:
  - [x] Every transition of SPEC-13 §2.3 works; no key is taken; the 25 languages fit at every scale; the contrast of ui-style §3.16
    is computed on the shipped texture; the memory of the loaded folder is measured and has its limit.
- *Done (2026-12-21):* `UI/News.lua` (one `Widgets.Dialog` without a veil, the summary, the details, the foot, the other versions, the scale 0.75 to the
  screen, closed by Esc, the cross and `COMBAT_STARTED`), the five font objects, `logo_news_256.tga` (`tools/make_media.py`, `docs/third-party.md`),
  and `News.METRICS`, which `tools/check_fonts.py` and `tools/mockup_news.py` read: the greatest page of the 25 languages is 518 of 600 points in
  the check and in the test alike. Contrast measured on the shipped texture (`test_theme.lua`): the numbers of ui-style §3.16. Memory: the folder 171 KB
  loaded, 425 KB with the window drawn, limit **553 KB** (`Tests/long/test_news_memory.lua`); the core stays at 5 241 KB. The previews are redrawn from
  `Releases.lua` and `Locales/`; `View.ShowCard` is M25.6, so the button opens the Features page for now.
- Tests: SPEC-13 §9, row M25.5.
- Real client: the three themes, the logo's edge, the smallest and the largest scale, Esc, dragging, a fight that starts with it
  open, Korean and Russian.

### M25.6 — The *Info* page, the switch, the manual
- Branch: `step/m25-6-info-and-switch`
- Session: Sonnet, medium
- Depends on: M25.5
- Spec: SPEC-13 §4.3, §5.5, §6.3, §6.4; SPEC-03 §4.4, §8 (the fortieth row)
- Scope: the *What's new* button of *Info* and its sentences; the row and the card of the *Features* page, and every text that says *39
  functions*; `View.ShowCard`; the core's keys of SPEC-13 §5.1 in 25 languages; the wiki (*About*, *Settings*, *Installation*, *Troubleshooting*), README
  and CurseForge page; the previews of *Info* and *Features*.
- Done when:
  - [x] The button opens the popup or says why not; every destination opens; off means no read and no write; the memory stays within
    5 400 KB and the *Features* page within its frame budget.
- *Done (2026-12-21):* the button of *Info* (`info.news`, with `About.NewsWhy` for the sentences of SPEC-13 §6.3, which reuse `CMD_VW_VERSION`), the fortieth row
  (`news`, `unseen`, the card *The addon*) and `View.ShowCard`; none of the three is seen while the switch `news` is off. Eight keys in 25 languages. The memory
  came first: the 104 rules of `Core/Config.lua` that were one table each are two shared ones, about 18 KB for about 6 KB of this step: **5 206 KB** after loading in the
  whole long suite (the limit of `test_memory.lua` goes from 5 245 to 5 210). The *Features* page with 40 rows costs 440 000 instructions in its first frame and the
  button's click 14 000 (the window's own frame 49 000). Previews `about-news-*` and `settings-features-addon-*`; wiki, README and CurseForge page say *not available
  yet*. 5 028 tests, the long ones included.
- Tests: SPEC-13 §9, row M25.6.
- Real client: the button with the folder unticked, missing and of another version; the setting opened at its card.

### M25.7 — In-game checklist M25
- Branch: `step/m25-7-checklist`
- Session: Sonnet, low
- Depends on: M25.6
- Spec: SPEC-08 §4; SPEC-13 §10
- Scope: `docs/checklists/M25.md` (every *Real client* line of M25.2–M25.6, SPEC-13 §10, Q161–Q164) and the checklists index. It says
  how to see the popup twice: the saved value is per account.
- Done when:
  - [x] `M25.md` covers every *Real client* line of M25.2–M25.6.
- *Done (2026-12-21):* `docs/checklists/M25.md` (7 sections, about 85 steps): which build it needs (the switch and the four folders; a copy of the repository says `@project-version@`, so its four TOCs need one number to open by itself), the switch and the 40 / 39 counts, how to see the popup twice (the *Info* button, or one edited line `newsSeen` of the account's file with the game closed; never delete the file, which would count as a first installation), the reasons to wait, what `/atw debug` *News* answers to the questions of SPEC-13 §10, the look, Q161–Q164. Also the note of the *What's new after an update* row, `FEATURE_NEWS_NOTE`, begins with a capital in the 21 languages with capitals (it stands alone: the function is on by default), with a test; no other note breaks the rule. Previews `settings-features-addon-*` redrawn.
- Real client: the checklist is for the owner to run.

### M25.R — Release preparation
- Branch: `chore/release-<version>` (the version is Q162)
- Session: Sonnet, medium
- Depends on: M25.7 and the owner's word on Q162
- Spec: ADR 0014; docs/RELEASING.md; SPEC-13 §5
- Scope: the switch `news` on, the folder out of `HELD` (and the package check requiring its texture, `Media/logo_news_256.tga`, which `.pkgmeta` must not ignore); the entry of this release in 25 languages; the changelog promoted; README,
  ROADMAP and the wiki's status. **The tag only after the owner's word.**
- Done when:
  - [x] The package has the fourth folder; every check passes; the release says what was not verified in the game.
- *Done (2026-12-21):* `news` is on (`Core/Features.lua`); the folder is out of `HELD` (now empty) and of `ignore`, in `MODULES` and `move-folders`, and
  `tools/check_package.py` requires `Media/logo_news_256.tga` (self-test: a package without it, or without the folder, is refused). The entry of `0.24.0` was
  complete; `X-News-Latest` is `0.24.0`. The Italian news texts were approved by the owner the same day (`LANGUAGE_REVIEW = "reviewed"`, the first step of the detail
  reads *clicca una novità*). Changelog promoted to `[0.24.0] - 2026-12-21`, saying that nothing of the popup has been tried in the game. Q162 answered by the owner
  (2026-12-21, "Prepara la v0.24.0"); the tag waits for a separate word. The *Info* previews are redrawn with the button. Tests changed: the features list, the
  report's sections and switches, `test_release_defaults` (40 functions, 25 working), the long frame budget (29 functions turned on, was 28). 5 029 tests with the
  long ones, green in one run; memory after loading **5 207 KB** (limits 5 400 and 5 210 unchanged).
  The six Italian texts added later the same day for the group labels' place, the plates' scale and the coloured levels were approved
  by the owner on 2026-12-22.
