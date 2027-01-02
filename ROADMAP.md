# Roadmap

This page is the short version and the rules every step follows. **The development steps of each milestone are in
[docs/roadmap/](docs/roadmap/README.md)**, one file per milestone, with the model and effort of the session that runs
each step; the checks behind the plan are in [SPEC-08](docs/specs/SPEC-08-quality-probe-release.md) (Italian).

## Where things stand (2026-12-28)

- **Built and released:** M1–M19, as `v0.1.0`–`v0.19.0` (M13 and M14 together in `v0.14.0`, so there is no
  `v0.13.0`); M20 and M21 came out together as `v0.21.0`, with Vigilwarden and the pet's Coach tips; M22 as
  `v0.22.0`; M23 and M24 as `v0.23.0`; M25 as `v0.24.0` (2026-12-21), the *What's new* window; the MVP is `v0.4.0`. The latest
  release is
  [`v1.3.0`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v1.3.0) (2026-12-31), the retouches M18.14 and M18.15 (*Danger* for whoever holds an enemy without being the tank, *Ward* for the tank, the legend in the game) and the fix of the enemy nameplates; before it
  [`v1.2.0`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v1.2.0) (2026-12-28), the Reports window (M18.11 to M18.13) and the module *Jobs* of the shared library (M26), with the changes prepared as `v1.1.1`,
  never published; before it [`v1.1.0`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v1.1.0) (2026-12-26), the retouches M18.8 and M18.9: tooltips in the colours of the theme, a cast bar that says whether the cast can
  be interrupted; before it [`v1.0.0`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v1.0.0) (2026-12-22), every
  switch on by the owner's decision, before the in-game checks; before `v0.24.0`
  [`v0.23.1`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v0.23.1) (2026-12-20), fixes of the first
  game tests of `v0.23.0` (that one brought the *Features* page, the crowd control announcement and the ground pool alert).
- **Switched off:** nothing. The last three, the time to pull per mob (M11, `timetopull`), the pre-aggro count (M13, `preaggro`,
  a player's option off by default) and the Coach's *may flee* tip (M20, `coachflee`, silent until probe check P16 gives the
  number of a humanoid), came on with `v1.0.0`.
- **Next:** the in-game checks on the latest published version, run by the owner. Every milestone up to M25 is built and released: M20–M22
  were the ideas of issues #206–#217 with the companion module *Vigilwarden*
  ([ADR 0031](docs/adr/0031-distance-bands-to-enemies-and-the-vigilwarden-module.md)), M24 the crowd control announcement
  and the ground pool alert, both off until the player turns them on, and M23 a Settings switch for every feature
  ([ADR 0034](docs/adr/0034-the-players-feature-switches-reuse-each-functions-own-key.md)). Which functions came out
  switched on is [SPEC-09 Q151](docs/specs/SPEC-09-risks-open-questions.md), and questions Q154–Q159 keep their proposed
  answers until the owner decides.
- **Waiting for the real client:** the in-game checklists and the probe checks P1–P20
  ([docs/checklists/](docs/checklists/README.md), [full release check](docs/checklists/release.md)). They run on
  the latest published version, now `v1.3.0`; no release up to it waited for them (the owner's decision of 2026-12-22,
  [SPEC-09 Q31](docs/specs/SPEC-09-risks-open-questions.md)), and every release says what is not verified in the game.
- **After those checks:** fixes as `v1.3.x`.

The dated decisions that shaped this plan are in the [decision log](#decision-log) at the end of this page.

## Milestones

| Milestone | Branch prefix | Content | Exit criterion | Release |
|---|---|---|---|---|
| **[M0 – Probe](docs/roadmap/M0-probe.md)** | `step/m0-…` | A probe addon (never distributed) answers P1–P12 in the real client: threat APIs, **secret values**, units and mobs, events, combat log, cost | `docs/spike/M0-results.md`, support matrix, specs and ADRs updated | — |
| **[M1 – Foundations](docs/roadmap/M1-foundations.md)** | `step/m1-…` | Skeleton (TOC 16001, Ace3), offline tests with a mock client, Compat, Config with schema, English and Italian, the ecosystem look (Nebula, Aurora, Warden), window, settings, credits, `/atw debug` | loads with no error, window and settings work in both languages | `v0.1.0` |
| **[M2 – Threat Monitor](docs/roadmap/M2-threat-monitor.md)** | `step/m2-…` | Threat on the target, tank, scaled percentage, margin, trend, SAFE / WARNING / DANGER / UNKNOWN, sorting, demo mode | a DPS nearing the tank goes WARNING then DANGER in game | `v0.2.0` |
| **[M3 – Alerts and Coach](docs/roadmap/M3-alerts-coach.md)** | `step/m3-…` | Thresholds, alert channels, cooldowns, quick mute, rule-based Coach with reason and confidence | one alert per transition, never in chat | `v0.3.0` |
| **[M4 – Recording and report](docs/roadmap/M4-recording-report.md)** | `step/m4-…` | Recorder, sessions, storage limits, combat report — **the MVP** | sessions survive `/reload`, honest reports | `v0.4.0` |
| **[M5 – Timeline and Replay](docs/roadmap/M5-timeline-replay.md)** | `step/m5-…` | Threat over time, play, pause, seek, events | a fight replays with estimates and gaps visible | `v0.5.0` |
| **[M6 – Analytics and export](docs/roadmap/M6-analytics-export.md)** | `step/m6-…` | Descriptive metrics, comparison, text and CSV export | every metric traceable to samples | `v0.6.0` |
| **[M7 – Multi-target](docs/roadmap/M7-multi-target.md)** | `step/m7-…` | Several mobs, dungeon focus — a **conditional go** before M0 (reads what the client allows, D21) | clean degradation on unreachable mobs | `v0.7.0` |
| **[M8 – Profiles and polish](docs/roadmap/M8-profiles-polish.md)** | `step/m8-…` | Role profiles, heatmap, accessibility, translator guide, CurseForge page | full release checklist | `v0.8.0` (`v1.0.0` after the in-game checks) |
| **[M9 – Zero-clutter](docs/roadmap/M9-zero-clutter.md)** | `step/m9-…` | Smart defaults: the window shows itself in combat, parts the role or group does not need hide or collapse, a minimal combat view (idea E, [issue 84](https://github.com/Finland6738/azeroth-threatwarden/issues/84)) | nothing unneeded takes room, every hidden part comes back with one click | `v0.9.0` |
| **[M10 – "Why did we lose aggro?"](docs/roadmap/M10-aggro-lost.md)** | `step/m10-…` | An *Aggro lost* card from the recorded samples: who peaked, the margin closing, a link to the replay; the cause stays *not known* (idea D, [issue 85](https://github.com/Finland6738/azeroth-threatwarden/issues/85)) | every loss has a card with recorded facts only | `v0.10.0` |
| **[M11 – Time-to-Pull per mob](docs/roadmap/M11-time-to-pull.md)** | `step/m11-…` | Seconds until a mob may change holder, with net threat per second, in the Dungeon Focus; for every probe outcome (idea A, [issue 86](https://github.com/Finland6738/azeroth-threatwarden/issues/86)) | a time only with enough samples, *Unknown* with the reason otherwise | `v0.11.0` (column off) |
| **[M12 – Adaptive role signals](docs/roadmap/M12-role-signals.md)** | `step/m12-…` | Signals per role and a *threat drop seen in the samples* as a hypothesis; combat-log events checked and left out (idea B, [issue 87](https://github.com/Finland6738/azeroth-threatwarden/issues/87)) | no cause, no ability named, hypotheses worded *probably* | `v0.12.0` |
| **[M13 – Pre-aggro](docs/roadmap/M13-pre-aggro.md)** | `step/m13-…` | **Feasibility first**: at most hostile nameplates not yet in combat, as a hypothesis; never positions or aggro radius (idea C, [issue 88](https://github.com/Finland6738/azeroth-threatwarden/issues/88)) | a hint that invents nothing, or a documented *not feasible* | in `v0.14.0`, switched off (no `v0.13.0`) |
| **[M14 – Nameplates](docs/roadmap/M14-nameplates.md)** | `step/m14-…` | Threatwarden's **own enemy nameplates** (*Plateswarden*) in place of the game's: health, name, level, the classification icon (dragon, skull, star, eye, crown), raid marker, target, cast bar; red for hostile and yellow for neutral; no CVar written, secret values never read ([ADR 0023](docs/adr/0023-own-enemy-nameplates-replace-the-games.md)–[0025](docs/adr/0025-nameplate-techniques-are-learned-from-other-addons-and-rewritten.md)) | every enemy has a plate that follows it, with no blocked action or taint | `v0.14.0` (switched off) |
| **[M15 – Threat on the nameplates](docs/roadmap/M15-threat-on-nameplates.md)** | `step/m15-…` | On each plate the player's own threat with the signs of the threat list: the state badge at the left, the percentage and its change at the right, a short advice above the name of the most urgent plate (from M15.7, decided on 2026-12-06: its own advice on **every** plate in WARNING or DANGER); the health bar in the risk colour as an option | the plate shows the state the monitor would show, unknown as unknown | `v0.15.0` (M15.7 in the next release) |
| **[M16 – Class-aware advice](docs/roadmap/M16-class-advice.md)** | `step/m16-…` | In WARNING and DANGER the Coach shows a threat tool **the character knows** (drop or lower threat, take the mob back), with the game's own cooldown on its icon ([ADR 0003](docs/adr/0003-data-reliability-categories.md), update of 2026-12-02) | an ability only if known, never a promised effect | `v0.16.0` |
| **[M17 – Tactical advice](docs/roadmap/M17-tactical-advice.md)** | `step/m17-…` | **Feasibility first**: control (stun, root, slow, crowd control), interrupt and silence with known abilities; where to stand only as far as the game lets an addon know; patrols and enemy distances stay not feasible | every advice names a known ability and shows what is not known | `v0.17.0` |
| **[M18 – Call icons](docs/roadmap/M18-call-icons.md)** | `step/m18-…` | **Feasibility first**: on each engaged mob that a non-tank took from the tank, a **call icon** of our own (never a game icon or raid marker), different from the other loose mobs, chosen **from the mob itself** so everyone with Threatwarden sees the same icon with no messages ([ADR 0001](docs/adr/0001-local-only-addon-no-network.md)); it goes when the tank takes the mob back; a **glossary** of short names in English and Italian for voice chat | two players see the same icons on the same loose mobs, no icon guessed | `v0.18.0` |
| **[M19 – Interface translations](docs/roadmap/M19-translations.md)** | `step/m19-…` | **Feasibility first**: the interface in every feasible language of the owner's list of 28 (22 new languages in 23 files), machine-translated and marked *needs review by a native speaker*; a font per script ([ADR 0029](docs/adr/0029-each-interface-language-draws-with-a-font-that-covers-its-script.md)): the addon's fonts for Latin, a bundled Noto Sans for Cyrillic, Greek, Vietnamese and Romanian, a cut Noto Sans JP for Japanese, the game's font for Chinese and Korean; Thai, Hebrew, Arabic and Hindi excluded (no shaping in the game's text engine, probe P18); the wiki stays in English | every shipped language complete, labelled and drawn with a font that covers it; no game name shown as boxes | `v0.19.0` |
| **[M20 – Comfort and Coach](docs/roadmap/M20-comfort-and-coach.md)** | `step/m20-…` | Two Coach signals in the core (a humanoid at low health *may flee*, the pet's lines) and the new companion module **Vigilwarden** ([ADR 0031](docs/adr/0031-distance-bands-to-enemies-and-the-vigilwarden-module.md)): disabled settings say why, your threat near the cursor, the game icon flashing on critical alerts ([#209](https://github.com/Finland6738/azeroth-threatwarden/issues/209), [#210](https://github.com/Finland6738/azeroth-threatwarden/issues/210), [#211](https://github.com/Finland6738/azeroth-threatwarden/issues/211), [#214](https://github.com/Finland6738/azeroth-threatwarden/issues/214), [#216](https://github.com/Finland6738/azeroth-threatwarden/issues/216)) | Vigilwarden can be unticked, and nothing it shows invents data | `v0.21.0` (with M21) |
| **[M21 – Vigilwarden: proximity](docs/roadmap/M21-vigilwarden-proximity.md)** | `step/m21-…` | A **distance band** to enemies from the game's range answers in the core (detected, never a number or a position; probe P19); in Vigilwarden the hostile mobs near their **estimated** aggro radius (*Careful*, *May pull*), a mark on the worst one's plate, the rest guard, the ghost line, click to target ([#206](https://github.com/Finland6738/azeroth-threatwarden/issues/206)–[#209](https://github.com/Finland6738/azeroth-threatwarden/issues/209), [#212](https://github.com/Finland6738/azeroth-threatwarden/issues/212), [#213](https://github.com/Finland6738/azeroth-threatwarden/issues/213)) | every band from the game's answers, nothing asked in combat that the game blocks, never *safe* | `v0.21.0` |
| **[M22 – Vigilwarden: direction and group](docs/roadmap/M22-vigilwarden-direction-and-group.md)** | `step/m22-…` | **Feasibility first** (done, M22.1): a hint when a mob near its aggro radius is *behind the camera* (a hypothesis; left, right and ahead are **not feasible**), and the band of group members on their frames (probe P20; [#207](https://github.com/Finland6738/azeroth-threatwarden/issues/207), [#217](https://github.com/Finland6738/azeroth-threatwarden/issues/217)) | a hint from the game's answers, or a documented *not feasible* | `v0.22.0` |
| **[M23 – The player chooses the features](docs/roadmap/M23-feature-toggles.md)** | `step/m23-…` | Built (M23.1–M23.6), [in-game checklist](docs/checklists/M23.md) not run: a *Features* page in Settings with one on/off switch for each of the 39 player-facing features, old and new; separate from the developer switches; off means no events and no cost; each choice saved where that feature's settings already are; nothing optional turns itself on ([#223](https://github.com/Finland6738/azeroth-threatwarden/issues/223)) | every feature can be turned off and costs nothing while off | `v0.23.0` |
| **[M24 – Crowd control announcement and ground pool alert](docs/roadmap/M24-cc-announcement-and-pool-alert.md)** | `step/m24-…` | **Built before M23** (specified, M24.1): one chat message to the group for each crowd control the player suffers, off by default ([ADR 0033](docs/adr/0033-one-chat-message-for-each-crowd-control-if-the-player-asks.md)), with the type, the health and the time only where the game lets them be read (today it hides all three); in Vigilwarden a movable *MOVE!* window when hits follow one another like those of a ground pool, always a hypothesis | one message for each crowd control and nothing else in chat; the alert never claims to know | `v0.23.0` (with M23) |
| **[M25 – The What's new popup](docs/roadmap/M25-whats-new.md)** | `step/m25-…` | **Built and released as `v0.24.0`** (M25.R, 2026-12-21; specified in M25.1; the part that decides and the folder loaded on demand, M25.3, the news as data in 25 languages with their checks, M25.4, the window, M25.5, the *Info* button with the fortieth row of the *Features* page, M25.6, and its in-game checklist, M25.7; the switch is on and the folder in the package; nothing of it has been tried in the game): after an update, once for each version and account and only in a quiet moment, a card with the addon's logo behind the text shows the news of the release: a summary and, where it helps, detail pages like a small guide, in all 25 languages; reopened from *Info*, with a switch ([#275](https://github.com/Finland6738/azeroth-threatwarden/issues/275)). The window and its texts are a folder the addon loads only when there is something to show ([ADR 0036](docs/adr/0036-the-whats-new-popup-is-a-folder-loaded-on-demand.md)). Before `v1.0.0`, as its own version: [SPEC-09 Q162](docs/specs/SPEC-09-risks-open-questions.md), answered by the owner on 2026-12-21 | an updated account sees it once, and a login with nothing to show loads nothing | `v0.24.0` |
| **[M26 – The shared library](docs/roadmap/M26-azeroth-lib.md)** | `step/m26-…` | The module *Jobs* of `azeroth-lib` `v0.5.0` in place of the long builds driven by hand, after a step that frees the memory it needs; the other seven modules are not taken ([ADR 0039](docs/adr/0039-only-jobs-of-azeroth-lib-is-taken-now.md)) | the same results and saved data as `v1.1.0`, no limit raised | `v1.2.0`, with the changes of `v1.1.1` (Q166) and the Reports window |
| **[M27 – The reports on demand](docs/roadmap/M27-reports-on-demand.md)** | `step/m27-…` | The reports, the replay, the timeline, the analytics and the export in a folder loaded when they are opened ([ADR 0043](docs/adr/0043-the-reports-are-a-folder-loaded-when-they-are-opened.md)), to make room for the kit | about 990 KB less at the login (4 230 KB), the same reports and saved data: built, not tried in the game | with the next release |
| **[M28 – The kit](docs/roadmap/M28-the-kit.md)** | `step/m28-…` | The common base of the owner's addons, `azeroth-kit`, in two rounds ([ADR 0044](docs/adr/0044-the-kit-enters-fetched-not-loaded-and-not-shipped.md)): first fetched and checked, then the tools, the look and the widgets made again with it | round 1: nothing changes for the player, the memory and the package stay as they are (done); round 2: nine steps, opened by the owner on 2027-01-02, one at a time (M28.2 done) | nothing to release for round 1 |
| **[M29 – The refactor](docs/roadmap/M29-refactor.md)** | `step/m29-…` | The files and functions too long to change safely become smaller, in three groups: `Compat` and `Config` in files by topic behind the same names; Settings, the threat list, the window and the reports along with round 2 of the kit; three functions that run in a fight after the owner's test in the game | planned in twelve steps, **group 1 finished** (M29.2 to M29.4), group 2 opened on 2027-01-02 with round 2 of M28 and not started ([SPEC-09 Q174 to Q176](docs/specs/SPEC-09-risks-open-questions.md)); nothing changes for the player, no limit raised | nothing of its own |

**Versions** ([ADR 0014](docs/adr/0014-one-version-per-milestone-and-feature-switches.md)): every milestone N is
released as `v0.N.0` after its release preparation `M<N>.R`; fixes raise only the last number; `v1.0.0` follows M8.
Since 2026-12-01 `v1.0.0` follows every milestone, M13 included, and M11–M13 are released as `v0.11.0`–`v0.13.0`
([SPEC-09 Q55](docs/specs/SPEC-09-risks-open-questions.md)). Since 2026-12-13 M20 and M21 come out together as
`v0.21.0`, M22 as `v0.22.0` and M23 as `v0.23.0` (with M24, built before it), and `v1.0.0` is planned with the owner after the in-game checks on
`v0.23.0` ([SPEC-09 Q126](docs/specs/SPEC-09-risks-open-questions.md)).

Unfinished parts of later milestones are switched off in `Core/Features.lua`: a release never carries half a feature.

## Rules for every step

1. Take the first unticked step of the current milestone file; branch from an up-to-date `main`
   (`step/m<N>-<k>-<name>`).
2. Keep the step small; open an issue for anything outside it.
3. Update in the same branch: `CHANGELOG.md`, the affected specs and ADRs, `README.md` when features
   or status change, and **`docs/wiki/` (English only) for anything a user can see**; tick the step with a *Done*
   note.
4. Run `python -I -X utf8 tools/check_docs.py` and, from M1.3, the test files the change touches. Ask the owner once
   whether to run the full suite, without waiting for the answer (no answer means no;
   [ADR 0006](docs/adr/0006-git-flow-and-automated-shipping.md)).
5. Ship: `python -I -X utf8 tools/ship_step.py --title "M<N>: <summary>" --body-file <pr.md> --commit "<message>"`
   (add `--suite` only when they already said yes)
   squashes the step into one noreply commit, pushes, opens the pull request, and fast-forwards `main` (the
   local checks are the only gate)
   ([ADR 0006](docs/adr/0006-git-flow-and-automated-shipping.md)). The wiki is published automatically after the merge.
6. The pull request says honestly what was **not** verified in the real client.

## Decision log

The owner's dated decisions about the plan, newest first. They are kept as written; a later entry may replace an
earlier one.

**2027-01-02 (round 2 of the kit opened):** the owner said yes («Sì, aprili») to round 2 of M28 and to group 2 of M29 together (Q170, Q176).
The steps run one at a time. M28.2 is done: the development tools are those of `azeroth-kit`, with this addon's rules added. Nothing changes for the
player.

**2027-01-01 (M29 planned):** the owner asked for the plan of the refactor, not for the work. It is [M29](docs/roadmap/M29-refactor.md): documents only,
no step started; when each group starts is asked in [SPEC-09](docs/specs/SPEC-09-risks-open-questions.md) (Q174 to Q176).

**2027-01-02 (group 1 of M29 started):** the owner said yes (Q174): it starts at once, before round 2 of the kit. M29.2 is done: it frees 3.36 KB where 3.5 was asked, and the owner accepted it. M29.3 is done too: `Compat` is in eight files and 2.2 KB are left for M29.4.

**2027-01-02 (group 1 of M29 finished):** M29.4 is done: `Config` is in three files by topic. 1.04 KB are free under the limit of 4 233 without the API dump, 2.41 with it. Not tried in the game; groups 2 and 3 are not started.

**2026-12-31 (`v1.3.0`):** the owner said yes to preparing the next version, with what had reached `main` since `v1.2.0`; the number is
`v1.3.0` because the legend is a new function. The in-game checks move to it; the tag is a separate word.

**2026-12-28 (`v1.2.0`):** the owner used `main` with M26 in the game, found nothing wrong, and asked for the reports in a window of their own that does not
close the Monitor, with a table, icons and a button that deletes every recording (M18.11 to M18.13), then for a new release. As it adds something a player sees,
it is `v1.2.0` and not `v1.1.2`: the owner approved the number, the Italian news texts and the publication the same day. It holds M26 and the changes of `v1.1.1` too.

**2026-12-27 (the shared library):** the owner decided that the released addons take the modules of `azeroth-lib` now, Threatwarden first,
because it has no network; Accord and Unspoken follow only when it holds. The plan is M26
([ADR 0039](docs/adr/0039-only-jobs-of-azeroth-lib-is-taken-now.md)). It comes out as `v1.1.2` with the changes of `v1.1.1`, and its code does not wait for the tests in the game (Q166 and Q167, decided the same day).

**2026-12-27 (`v1.1.1`):** the owner asked for `v1.1.1` once the implementations were finished, that is with M18.10 on `main`. It holds
that step and development-only changes: no new function, no switch changed, no piece in the *What's new* popup. The in-game checks
move to it; its tag is a separate word. *Later the same day:* the owner decided that it is not published alone, but inside `v1.1.2` with M26
([SPEC-09 Q166](docs/specs/SPEC-09-risks-open-questions.md)).

**2026-12-26 (`v1.1.0`):** the owner approved the tooltips in the colours of the theme (M18.8) and the four looks of the cast bar
(M18.9), and asked for `v1.1.0` with both once the cast bar was on `main`, with its entry in the *What's new* popup. No switch
changes. The in-game checks move to it; its tag is a separate word. The owner read and approved the ten
Italian texts of the `1.1.0` news entry the same day.

**2026-12-22 (`v1.0.0` now):** "facciamo subito release v1". `v0.24.0` first, then `v1.0.0` at once, with **every switch on**
(`timetopull`, `preaggro` and `coachflee` too) and without the full long suite before the tag; the in-game checks and the probe
run on `v1.0.0`, after it ([SPEC-09 Q31](docs/specs/SPEC-09-risks-open-questions.md), Q151; it replaces the plan of 2026-11-29
that made the final `v1.0.0` wait for those runs). The owner read and approved the eight Italian texts of the `1.0.0`
news entry the same day, before the tag.

**2026-12-20 (the What's new popup):** the owner asked for a popup that shows the news of each release once after an update,
with the addon's logo behind the text, approved its mockup and decided its texts (25 languages), its pages (a summary, then
details) and its folder loaded on demand (SPEC-00 D73). It is milestone **M25**, specified in
[SPEC-13](docs/specs/SPEC-13-whats-new-popup.md); its place before `v1.0.0`, as `v0.24.0`, is
[SPEC-09 Q162](docs/specs/SPEC-09-risks-open-questions.md) (answered by the owner on 2026-12-21: "Prepara la v0.24.0").

**2026-12-15 (M23 specified):** not an owner's decision: the specification step changed the plan after measuring it. A page
instead of a card (the card would go over the frame budget), no new account schema, and two more steps, M23.3b (the
keyboard) and M23.4b (the Reports family). What is the owner's to decide is in SPEC-09 Q157–Q159, each with a proposed
answer that is applied until then.

**2026-12-14 (two more functions):** the owner approved a chat message to the group when the player suffers a crowd control
([ADR 0033](docs/adr/0033-one-chat-message-for-each-crowd-control-if-the-player-asks.md), the only exception to *nothing in
chat*) and a visual alert for damaging ground pools (SPEC-00 D71). They are milestone **M24**, built after `v0.22.0` and
before M23, and come out with it as `v0.23.0`; the order is now M24.1–M24.7, M23.1–M23.6, M23.R.

**2026-12-13 (versions):** by the owner's decision `v0.21.0` follows M21.R (M20 and M21 together; M20 has no release of
its own), `v0.22.0` follows M22.R and `v0.23.0` follows M23.R; the three have the go-ahead already. The in-game checks
and probes (P1–P20) run on `v0.23.0`, no release up to it waits for them, and `v1.0.0` is planned with the owner after
them. Whether the new functions come out switched on is open ([SPEC-09 Q151](docs/specs/SPEC-09-risks-open-questions.md), with the proposed answer the `.R` steps
apply). This replaces the numbers `v1.1.0`–`v1.4.0` and the order *M20 after `v1.0.0`* of the entries below.

**2026-12-10 (ideas #206–#217):** the owner approved a **distance band** to enemies from the game's range answers
(never an exact distance or a position), created the companion module **Vigilwarden** next to Plateswarden, split the
issues between the core, Vigilwarden and Plateswarden, and closed #215 as not wanted
([ADR 0031](docs/adr/0031-distance-bands-to-enemies-and-the-vigilwarden-module.md), SPEC-00 D66). The plan makes them
milestones **M20–M22** (D67): built behind switches, off; probes P19 and P20 and the in-game checks after `v1.0.0`;
released as `v1.1.0`–`v1.3.0` on the owner's word (proposed, [SPEC-09 Q126](docs/specs/SPEC-09-risks-open-questions.md)).
The owner also asked, after the new ideas, for a Settings switch for **every** feature so the player chooses what is
active: milestone **M23** ([#223](https://github.com/Finland6738/azeroth-threatwarden/issues/223), SPEC-00 D68, `v1.4.0` proposed in Q144).

**2026-12-10:** by the owner's word `v0.19.0` is released first, with M19; `v1.0.0` comes later
([SPEC-09 Q123](docs/specs/SPEC-09-risks-open-questions.md)).

**2026-12-09:** the owner asked for the interface in "all possible" of 28 languages: milestone **M19**, planned in
M19.1 (SPEC-00 D65, [SPEC-08 §11](docs/specs/SPEC-08-quality-probe-release.md#11-lingue-dellinterfaccia-m19)). 22 new
languages ship, Thai, Hebrew, Arabic and Hindi are excluded; no switch; released as `v0.19.0`, and `v1.0.0` follows M19
(proposed, [SPEC-09 Q123](docs/specs/SPEC-09-risks-open-questions.md)). The wiki stays in English only.

**2026-12-08:** `v0.18.0` turns `callicons` **on**, by the owner's word, before probe P17 and the M18 checklist
([SPEC-09 Q112](docs/specs/SPEC-09-risks-open-questions.md)).

**2026-12-07:** `v0.17.0` turns `tactics` **on**, by the owner's word, before probe P16 and the M17 checklist
([SPEC-09 Q106](docs/specs/SPEC-09-risks-open-questions.md)).

**2026-12-06:** `v0.16.0` turns `classadvice` **on**, by the owner's word, before probe P15 and the M16 checklist
([SPEC-09 Q90](docs/specs/SPEC-09-risks-open-questions.md)).

**2026-12-06 (plan):** by the owner's decisions after comparing the plates with their mockup, **M15.7** puts its own
short advice on every plate in WARNING or DANGER (SPEC-00 D61, [SPEC-09 Q82](docs/specs/SPEC-09-risks-open-questions.md)),
and milestone **M18** adds call icons with a glossary (D62, open questions Q100–Q103). Order of the chain (D63):
M15.7 (done, 2026-12-06), then M17.2–M17.6, then M18; every release waits for the owner's word; `v1.0.0` follows M18.

**2026-12-04:** `v0.15.0` turns `plates` and `platethreat` **on**, by the owner's decision, before probe P14 and the
M14 and M15 checklists ([SPEC-09 Q89](docs/specs/SPEC-09-risks-open-questions.md)).

**2026-12-03:** M13 and M14 came out together as `v0.14.0`, with `preaggro` and `plates` **off**; there is no `v0.13.0`
([SPEC-09 Q79](docs/specs/SPEC-09-risks-open-questions.md)).

**2026-12-02:** the owner asked for Threatwarden's own nameplates and for advice by class and known abilities:
milestones **M14–M17**, each behind its own switch, released as `v0.14.0`–`v0.17.0`; `v1.0.0` follows M17
([SPEC-09 Q60–Q66](docs/specs/SPEC-09-risks-open-questions.md)). M13.3 waits for the nameplate layer of M14.3.

**2026-12-01:** `v1.0.0` will follow all the milestones; M11 came out as
[`v0.11.0`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v0.11.0), with the *Pull in* column off
([SPEC-09 Q55](docs/specs/SPEC-09-risks-open-questions.md)). This replaces the waits for `v1.0.0` below.

**2026-11-30:** M10 came out early too, as [`v0.10.0`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v0.10.0) ([SPEC-09 Q49](docs/specs/SPEC-09-risks-open-questions.md)).

**2026-11-30:** M9 came out early as [`v0.9.0`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v0.9.0), with its switch on, so `v1.0.0` includes it ([SPEC-09 Q47](docs/specs/SPEC-09-risks-open-questions.md)).

**2026-11-29 (after `v1.0.0`, owner's decision):** the owner's five post-1.0 ideas are milestones **M9–M13**, in the
order E, D, A, B, C ([SPEC-09 Q39](docs/specs/SPEC-09-risks-open-questions.md)). They are built now, one step at a
time, each behind its own switch in `Core/Features.lua`, **off** on `main`; every `M<N>.R` waits for the tag `v1.0.0`
and the previous release, and the coordinator skips it meanwhile and goes on with the next milestone. M13 starts with a
feasibility check and may close there as *not feasible*.

**2026-11-29 (status):** M1–M8 are complete in code and released as `v0.1.0`–`v0.8.0` (the MVP is `v0.4.0`). M0 waits
for the owner's runs in the real client (M0.7), as do the in-game checklists M1–M8 and the
[full release check](docs/checklists/release.md); their exit criteria and the
[MVP check](docs/checklists/M4.md#12-mvp-check) are open. The owner answered
[SPEC-09 Q31](docs/specs/SPEC-09-risks-open-questions.md) with a release candidate: [`v1.0.0-rc.1`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v1.0.0-rc.1)
is out as a pre-release, and the final `v1.0.0` waits for those runs (blockers: Q38).
