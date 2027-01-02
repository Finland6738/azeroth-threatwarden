# Releasing

> Adapted from Azeroth Accord (docs/RELEASING.md), same owner, GPL-3.0
> ([ADR 0012](adr/0012-reuse-accord-and-unspoken-foundations.md)).

How a version of Azeroth Threatwarden is built and published. The workflow is
[release.yml](../.github/workflows/release.yml); the decisions are in
[ADR 0014](adr/0014-one-version-per-milestone-and-feature-switches.md) (versions and switches) and
[ADR 0005](adr/0005-embedded-ace3-savedvariables-and-schema-versions.md) (embedded libraries). The first release
was `v0.1.0`; the latest is `v1.3.0`. The milestone tags `v0.<N>.0`, and by the owner's decision of 2026-12-13 `v0.21.0`,
`v0.22.0` and `v0.23.0`, have the owner's standing approval; any other tag (a fix, a pre-release) is asked first, and only the owner adds secrets. Development steps create no tags.

**At a glance:** a tag on `main` → the *Release* workflow checks what the package will hold → the BigWigs packager
builds the zip with the pinned libraries → the zip itself is checked → a GitHub Release is created with the changelog
section of that version → CurseForge, only once it is set up.

## Contents

- [The versions](#the-versions)
- [What a tag does](#what-a-tag-does)
- [Installing a development copy](#installing-a-development-copy)
- [Try it without publishing anything](#try-it-without-publishing-anything)
- [Setting up CurseForge (once)](#setting-up-curseforge-once)
- [Releasing a version](#releasing-a-version)

## The versions

| Tag | When |
|---|---|
| `v0.1.0` … `v0.8.0` | after milestone M1 … M8 is complete ([the plan](roadmap/README.md)); M0 is the probe and has no release; `v0.4.0` is the MVP |
| `v0.<N>.<F>` | the F-th fix release of milestone N (`v0.2.1`, `v0.2.2`) |
| `v0.9.0` | zero-clutter (M9), released early by the owner's decision of 2026-11-30 |
| `v0.10.0` | *Why did we lose aggro?* (M10), released early by the owner's decision of 2026-11-30 |
| `v0.11.0` | the mob window and the Settings window (M11), `timetopull` off ([SPEC-09 Q55](specs/SPEC-09-risks-open-questions.md)) |
| `v0.12.0` | role signals (M12), `rolesignals` on |
| `v0.14.0` | milestones M13 and M14 in one release, `preaggro` and `plates` off; there is no `v0.13.0` ([SPEC-09 Q79](specs/SPEC-09-risks-open-questions.md)) |
| `v0.15.0` | the threat on the nameplates (M15); `plates` and `platethreat` on ([SPEC-09 Q89](specs/SPEC-09-risks-open-questions.md)) |
| `v0.16.0` | class-aware advice (M16); `classadvice` on ([SPEC-09 Q90](specs/SPEC-09-risks-open-questions.md)) |
| `v0.17.0` | tactical advice (M17) and one advice per plate; `tactics` on ([SPEC-09 Q106](specs/SPEC-09-risks-open-questions.md)) |
| `v0.18.0` | call icons (M18); `callicons` on ([SPEC-09 Q112](specs/SPEC-09-risks-open-questions.md)) |
| `v0.19.0` | the interface in 25 languages (M19), no switch ([SPEC-09 Q123](specs/SPEC-09-risks-open-questions.md)) |
| `v0.20.0` | no visible change: M20 built and switched off, the Vigilwarden module not in the package (owner's word of 2026-12-12) |
| `v0.21.0` | M20 and M21 in one release: the Vigilwarden module enters the package (M21.R; switches: [SPEC-09 Q151](specs/SPEC-09-risks-open-questions.md)) |
| `v0.22.0` | M22, direction and group (M22.R) |
| `v0.23.0` | M23, a Settings switch for every feature (M23.R); the in-game checks and probes run on it |
| `v0.23.1` | fixes of the first game tests of `v0.23.0`, no new feature, no switch changed (owner's decision of 2026-12-20) |
| `v0.24.0` | the What's new popup (M25.R), `news` on, the fourth folder in the package (owner's answer of 2026-12-21, [SPEC-09 Q162](specs/SPEC-09-risks-open-questions.md)); the first version with an entry in the popup's data |
| `v1.0.0` | every switch on: `timetopull`, `preaggro` and `coachflee` too, before the in-game checks and without the full long suite (owner's decision of 2026-12-22, [SPEC-09 Q31](specs/SPEC-09-risks-open-questions.md)); the checks run on it, and from `v1.1.0` on that |
| `v1.1.0` | the retouches M18.8 (tooltips in the colours of the theme) and M18.9 (the cast bar says whether a cast can be interrupted); no switch changed (the owner's request of 2026-12-26) |
| `v1.1.1` | M18.10, the report calculations in small functions with the same results, and development-only changes; nothing a player sees, no switch changed, an entry without pieces in the popup's data (the owner's request of 2026-12-27). **Never published**: it comes out inside `v1.2.0` (the owner's decision of the same day, [SPEC-09 Q166](specs/SPEC-09-risks-open-questions.md)) |
| `v1.2.0` | the Reports window (M18.11 to M18.13), M26, the long builds on the *Jobs* module of `azeroth-lib`, and what `v1.1.1` holds; no switch changed (the owner's request of 2026-12-28). It takes the place of the `v1.1.2` planned for M26 alone |
| `v1.3.0` | M18.14 (*Danger* for whoever holds an enemy without being the tank, *Ward* for the tank), M18.15 (the legend in the game, the fifth folder), the fix of the enemy nameplates and the clearer logo; no switch changed (the owner's yes of 2026-12-31) |
| `v1.3.<F>` | fixes, those of the in-game checks first |

Each version has an in-game checklist in `docs/checklists/`, written by the last step of its milestone.

**No half-finished feature in a release.** Whatever a later milestone left in the addon is hidden behind its switch in
`AzerothThreatwarden/Core/Features.lua` (off in the shipped code, checked by `Tests/test_features.lua` from M1.3) and
switched on when that milestone is complete. A pre-release suffix (`-alpha.N`, `-beta.N`, `-rc.N`) makes the GitHub
Release a pre-release.

## What a tag does

Pushing a tag `vMAJOR.MINOR.PATCH` (optionally with a pre-release suffix) starts the workflow **Release**, which:

1. fetches the libraries and azeroth-kit in a copy of the checkout, where the checks and the notes run, and checks what
   the package will contain (`tools/check_package.py`: the kit's check, then the rules of this addon);
2. builds the zip with the [BigWigs packager](https://github.com/BigWigsMods/packager): libraries from `.pkgmeta`,
   `## Version` filled in with the tag, `Tests/`, `docs/`, `tools/` (with the probe), `assets/` and Markdown left out,
   `LICENSE` kept, development code switched off; six folders at the top of the zip, the addon `AzerothThreatwarden/`
   and its modules `AzerothThreatwarden_Plateswarden/`, from `v0.21.0` `AzerothThreatwarden_Vigilwarden/` and, from `v0.24.0`,
   `AzerothThreatwarden_News/`, `AzerothThreatwarden_Legend/` and, after `v1.3.0`, `AzerothThreatwarden_Reports/` ([ADR 0043](adr/0043-the-reports-are-a-folder-loaded-when-they-are-opened.md)) (`move-folders` of `.pkgmeta`, [ADR 0026](adr/0026-plateswarden-is-a-module-addon-the-player-can-untick.md),
   [ADR 0031](adr/0031-distance-bands-to-enemies-and-the-vigilwarden-module.md),
   [ADR 0036](adr/0036-the-whats-new-popup-is-a-folder-loaded-on-demand.md)), the modules in every package, inert
   while their switches are off; the check requires the News folder's texture `Media/logo_news_256.tga`. A module that must not ship yet goes in `ignore` and in `HELD` of
   `tools/check_package.py`, which then fails if it is in the package (none today);
3. checks the zip itself (`tools/check_package.py --zip`) and keeps it as a workflow artifact for 14 days;
4. creates the **GitHub Release** with that zip (a pre-release when the tag has a suffix); its body is the section of
   `CHANGELOG.md` for the version (`tools/release_notes.py`: the section of the exact tag, else of the base version,
   else *Unreleased*, its links to files of the repository made absolute at the tag);
5. uploads to **CurseForge**, only if both the `CF_API_KEY` secret and the project ID in the TOC are set (not for `-rc`
   tags). Otherwise it says "CurseForge skipped" and the run stays green.

Check the package locally at any time, with no network (once `tools/kit.py fetch` has run) and no secrets:

```bash
python -I -X utf8 tools/check_package.py --list
```

## Installing a development copy

```bash
python -I -X utf8 tools/kit.py fetch
python -I -X utf8 tools/install_addon.py
```

`install_addon.py` replaces `AzerothThreatwarden`, `AzerothThreatwarden_Plateswarden`, `AzerothThreatwarden_Vigilwarden`,
`AzerothThreatwarden_News` (the What's new popup, in the release package from `v0.24.0`), `AzerothThreatwarden_Legend` and
`AzerothThreatwarden_Reports` in `Interface/AddOns/` with the six folders of the repository: every folder is copied
before any is replaced. The AddOns folder comes from `tools/local.ini` (git-ignored; copy `tools/local.example.ini`) or
from `--addons <folder>`; a second working copy without a `tools/local.ini` takes the one of the main copy. A development
copy shows the last tag followed by `+dev` as its version (`v1.3.0+dev`), which the addon reads as a development copy.

## Try it without publishing anything

1. **Dry run**: Actions → *Release* → *Run workflow* on `main`, leave `draft_tag` empty. It builds and checks the zip;
   download it from the run's artifacts and look inside. Nothing is published.
2. **Draft release**: run it again with `draft_tag` = `v0.0.1-alpha.1`. It creates a **draft** GitHub Release with the
   zip; only the repository's owner sees drafts. Open it, then delete the draft. No tag is pushed and CurseForge is not
   touched.

## Setting up CurseForge (once)

CurseForge is **optional and off** until the owner creates the project and the secret
([SPEC-09 Q6](specs/SPEC-09-risks-open-questions.md): proposed from the MVP, `v0.4.0`). The TOC has the project line
commented out and the repository has no `CF_API_KEY` secret, so a tag publishes on GitHub only. To switch it on:

1. Create a project on [CurseForge](https://www.curseforge.com/wow/addons) for World of Warcraft addons: name
   *Azeroth Threatwarden*, licence GPL-3.0, the unofficial notice and the privacy summary
   ([Privacy and Data](wiki/Privacy-and-Data.md)) on the description (draft:
   [curseforge.md](curseforge.md)). Make sure the project's game versions include **WoW Forever**.
2. Copy the **Project ID** (a number, on the project's *About* panel) into the TOC: in
   `AzerothThreatwarden/AzerothThreatwarden.toc` replace the commented line `# ## X-Curse-Project-ID: 0` with
   `## X-Curse-Project-ID: 12345` (your number, two `#` signs, no space in front). Ship that in a normal pull request.
3. Create an API token at <https://www.curseforge.com/account/api-tokens>.
4. Add it in the GitHub repository: **Settings → Secrets and variables → Actions → New repository secret**, name
   `CF_API_KEY`, value the token. The owner does this; never paste the token in an issue, a pull request or a chat.
5. Push a `-beta` tag first, and look at the CurseForge file: its game version and release type (*Beta*).

## Releasing a version

The release-preparation step of the milestone (`M<N>.R`, branch `chore/release-v0.N.0`) does this:

1. Everything merged on `main`, the local checks green (no workflow runs them, [ADR 0006](adr/0006-git-flow-and-automated-shipping.md);
   ask the owner whether to run the full suite with `--long` first), the unfinished parts of later milestones hidden. The in-game checklist of the
   version is run when the owner can; when it was not run before the tag, the changelog section says so.
2. **The news** (from `v0.24.0`, [SPEC-13 §5](specs/SPEC-13-whats-new-popup.md), checked by `tools/check_news.py`). The What's new
   popup tells the player about the three newest versions, so a version cannot go out without its entry. In the folder
   `AzerothThreatwarden_News/`: add the version on top of `Data/Releases.lua` with one to four pieces (an `id`, an icon of the
   sheet, `steps` and `open` where there is something to do), or with **no** pieces when there is nothing a player would read;
   write its texts in the 25 files of `Locales/` (English first; title 34 characters in English and 48 in another language,
   line 60 and 90, *what it is* 140 and 210, a step 64 and 96, a wide letter counting two; the names of the pages and options are
   the core's own words of that language; a translation is `machine` until a native speaker reads it); take the fourth
   version out, its keys with it; set `## X-News-Latest` of the folder's TOC to the newest version that has pieces
   (`none` if none). Write for a player, in the names they see in the addon, and promise nothing that is not proven in the game.
   `python -I -X utf8 tools/check_docs.py` and `python -X utf8 tools/check_fonts.py` (without `-I`, it needs fontTools) say what is
   wrong, including a text that does not fit the window; `release_notes.py --promote` (next step) **stops** until the version has
   its entry. The folder has been in the package since `v0.24.0` (`HELD` of `tools/check_package.py` is empty).
3. In a normal pull request: promote the changelog with `python -I -X utf8 tools/release_notes.py --promote 0.1.0`
   (*Unreleased* becomes `## [0.1.0] - <date>` and a new empty *Unreleased* goes on top), update the status of
   `README.md` and the wiki, and run the dry run above. Check what the release will say:
   `python -I -X utf8 tools/release_notes.py v0.1.0`.
4. Tag the merge commit and push the tag. **Check the git identity first**: an annotated tag records the tagger's name
   and email, and this repository's rule is the GitHub noreply address ([CLAUDE.md](../CLAUDE.md), Privacy).
   `git config user.email` must print an `@users.noreply.github.com` address; then:

   ```bash
   git tag -a v0.1.0 -m "Azeroth Threatwarden 0.1.0"
   git push origin v0.1.0
   ```

5. Watch the run in the Actions tab, then open the GitHub Release (and CurseForge) and download the zip once: the folder
   must have `AzerothThreatwarden/`, `AzerothThreatwarden_Plateswarden/`, `AzerothThreatwarden_Vigilwarden/` and
   `AzerothThreatwarden_News/`, `AzerothThreatwarden_Legend/` and `AzerothThreatwarden_Reports/`, each with its TOC inside.
6. Wrong release? Delete the GitHub Release and the tag (`gh release delete vX --cleanup-tag --yes`), remove the file on
   CurseForge, fix, and tag again with a new patch number; do not reuse a tag that was public.
