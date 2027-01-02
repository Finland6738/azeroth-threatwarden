# Development roadmap

One file per milestone; each file lists the **development steps** of that milestone. A step is one branch and one pull
request, shipped automatically with `tools/ship_step.py` when its checks are green
([ADR 0006](../adr/0006-git-flow-and-automated-shipping.md)). The short overview is in [ROADMAP.md](../../ROADMAP.md);
the behaviour every step implements is in the [specification](../specs/README.md) (Italian).

| Milestone | File | Goal | Steps | Release |
|---|---|---|---|---|
| **M0** | [M0-probe.md](M0-probe.md) | Verify the threat APIs in the real client | 7 | — |
| **M1** | [M1-foundations.md](M1-foundations.md) | Skeleton, tests, Compat, Config, languages, the ecosystem look, window, settings, credits | 9 + R | `v0.1.0` |
| **M2** | [M2-threat-monitor.md](M2-threat-monitor.md) | Threat on the target, tank, percentages, states, trend, the threat list | 8 + R | `v0.2.0` |
| **M3** | [M3-alerts-coach.md](M3-alerts-coach.md) | Thresholds, alert channels, cooldowns, rule-based Coach | 6 + R | `v0.3.0` |
| **M4** | [M4-recording-report.md](M4-recording-report.md) | Recorder, sessions, storage limits, combat report (**MVP**) | 7 + R | `v0.4.0` |
| **M5** | [M5-timeline-replay.md](M5-timeline-replay.md) | Threat Timeline and Threat Replay | 6 + R | `v0.5.0` |
| **M6** | [M6-analytics-export.md](M6-analytics-export.md) | Descriptive metrics, comparison, export | 6 + R | `v0.6.0` |
| **M7** | [M7-multi-target.md](M7-multi-target.md) | Several mobs and the dungeon focus, a **conditional go** before M0 (reads what the client allows, D21) | 5 + R | `v0.7.0` |
| **M8** | [M8-profiles-polish.md](M8-profiles-polish.md) | Role profiles, heatmap, accessibility, translations, CurseForge page | 8 + R | `v0.8.0` (`v1.0.0` after the in-game checks) |
| **M9** | [M9-zero-clutter.md](M9-zero-clutter.md) | Zero-clutter: show in combat, hide what the role or group does not need, minimal combat view (idea E) | 5 + R | `v0.9.0` |
| **M10** | [M10-aggro-lost.md](M10-aggro-lost.md) | "Why did we lose aggro?": the *Aggro lost* card from the recorded samples (idea D) | 5 + R | `v0.10.0` |
| **M11** | [M11-time-to-pull.md](M11-time-to-pull.md) | Time-to-Pull per mob in the Dungeon Focus, for every probe outcome (idea A) | 5 + R | `v0.11.0` |
| **M12** | [M12-role-signals.md](M12-role-signals.md) | Adaptive role signals; a threat drop seen in the samples as a hypothesis (idea B) | 5 + R | `v0.12.0` |
| **M13** | [M13-pre-aggro.md](M13-pre-aggro.md) | Pre-aggro, **feasibility first**: at most hostile nameplates not in combat, as a hypothesis (idea C) | 5 + R | in `v0.14.0`, switched off |
| **M14** | [M14-nameplates.md](M14-nameplates.md) | Threatwarden's own enemy nameplates (*Plateswarden*): health, name, classification icon, marker, target, cast bar | 8 + R | `v0.14.0` (switched off) |
| **M15** | [M15-threat-on-nameplates.md](M15-threat-on-nameplates.md) | The player's threat on each plate: state badge, percentage and change, a short advice above the name (one per plate in WARNING or DANGER from M15.7) | 6 + R + 1 | `v0.15.0`; M15.7 in the next release |
| **M16** | [M16-class-advice.md](M16-class-advice.md) | Class-aware advice: a threat tool the character knows, with the game's cooldown on its icon | 6 + R | `v0.16.0` |
| **M17** | [M17-tactical-advice.md](M17-tactical-advice.md) | Tactical advice, **feasibility first**: control, interrupt and silence with known abilities | 6 + R | `v0.17.0` |
| **M18** | [M18-call-icons.md](M18-call-icons.md) | Call icons, **feasibility first**: an icon of our own on each mob a non-tank took from the tank, the same for everyone with the addon, with a glossary to call it; M18.8, the tooltips in the colours of the theme, and M18.9, the cast bar that says whether a cast can be interrupted, are retouches after `v1.0.0`; M18.10 cuts the long functions of the report calculations; M18.11 to M18.13 give the reports a window of their own; M18.14 makes holding without being the tank *Danger* and gives the tank *Ward*; M18.15 is the legend in the game | 7 + R + 8 | `v0.18.0`; M18.8 and M18.9 in `v1.1.0`, M18.10 to M18.13 in `v1.2.0`, M18.14 and M18.15 in `v1.3.0` |
| **M19** | [M19-translations.md](M19-translations.md) | Interface translations, **feasibility first**: every feasible language of the owner's 28, machine-translated and marked for native review, a font per script; Thai, Hebrew, Arabic and Hindi excluded | 10 + R | `v0.19.0` |
| **M20** | [M20-comfort-and-coach.md](M20-comfort-and-coach.md) | Comfort and Coach: *may flee* and the pet's signals in the Coach; the module **Vigilwarden** with disabled settings that say why, your threat near the cursor and the taskbar flash | 7 + R | `v0.21.0` (with M21) |
| **M21** | [M21-vigilwarden-proximity.md](M21-vigilwarden-proximity.md) | Vigilwarden proximity: the distance band in the core (probe P19), the mobs near their estimated aggro radius, the plate mark, the rest guard, the ghost line, click to target | 9 + R | `v0.21.0` |
| **M22** | [M22-vigilwarden-direction-and-group.md](M22-vigilwarden-direction-and-group.md) | Vigilwarden direction and group, **feasibility first** (done, M22.1): a hint when a mob near its aggro radius is behind the camera (a hypothesis; left, right and ahead are not feasible) and the band of group members (probe P20) | 5 + R | `v0.22.0` |
| **M23** | [M23-feature-toggles.md](M23-feature-toggles.md) | The player chooses the features: a *Features* page in Settings with one on/off switch for each of the 39 player-facing features (40 with M25's); off means no events and no cost; nothing optional turns itself on | 8 + R | `v0.23.0` |
| **M24** | [M24-cc-announcement-and-pool-alert.md](M24-cc-announcement-and-pool-alert.md) | **Built before M23** (specified, M24.1): one chat message to the group for each crowd control the player suffers (off by default), and Vigilwarden's alert of a ground pool, a hypothesis in a window the player places | 7, no R | `v0.23.0` (with M23) |
| **M25** | [M25-whats-new.md](M25-whats-new.md) | The *What's new* popup (built, M25.R prepared `v0.24.0`): after an update, once and in a quiet moment, the news of the release in a summary with detail pages, in 25 languages, in a folder loaded only when there is something to show | 7 + R | `v0.24.0` ([SPEC-09 Q162](../specs/SPEC-09-risks-open-questions.md)) |
| **M26** | [M26-azeroth-lib.md](M26-azeroth-lib.md) | The shared library (**built, its [session in the game](../checklists/M26.md) not run**): the *Jobs* module of `azeroth-lib` in place of our own code for the long builds; nothing changes for the player, except large reports that can be ready sooner | 10 + R | `v1.2.0`, with the changes of `v1.1.1` and the Reports window ([SPEC-09 Q166](../specs/SPEC-09-risks-open-questions.md)) |
| **M27** | [M27-reports-on-demand.md](M27-reports-on-demand.md) | The reports, the replay and the charts in a folder loaded only when they are opened: about 990 KB less at the login, to make room for the kit (**built, its [session in the game](../checklists/M27.md) not run**) | 5 | with the next release |
| **M28** | [M28-the-kit.md](M28-the-kit.md) | The common base `azeroth-kit`, in two rounds: first fetched and checked, not loaded and not in the package (**done**); then the tools, the look and the widgets made again with it (**opened on 2027-01-02, one step at a time; M28.2 done**) | 1, then 9 | nothing to release for round 1 |
| **M29** | [M29-refactor.md](M29-refactor.md) | The refactor: smaller files and functions, nothing changes for the player (**group 1 finished**): `Compat` and `Config` first, the windows along with round 2 of M28 (opened on 2027-01-02), what runs in a fight after the owner's test | 12 | nothing of its own ([SPEC-09 Q174 to Q176](../specs/SPEC-09-risks-open-questions.md)) |

```mermaid
flowchart LR
  M0[M0 Probe] --> M1[M1 Foundations] --> M2[M2 Threat Monitor] --> M3[M3 Alerts and Coach] --> M4[M4 Recording and report = MVP]
  M4 --> M5[M5 Timeline and Replay] --> M6[M6 Analytics and export] --> M7[M7 Multi-target] --> M8[M8 Profiles and polish]
  M8 --> M9[M9 Zero-clutter] --> M10[M10 Aggro lost] --> M11[M11 Time-to-Pull] --> M12[M12 Role signals] --> M13[M13 Pre-aggro]
  M13 --> M14[M14 Nameplates] --> M15[M15 Threat on the nameplates] --> M16[M16 Class-aware advice] --> M17[M17 Tactical advice]
  M17 --> M18[M18 Call icons] --> M19[M19 Translations]
  V1F[v1.0.0]
  M19 --> M20[M20 Comfort and Coach] --> M21[M21 Vigilwarden proximity] --> M22[M22 Direction and group] --> M24[M24 CC announcement and pool alert] --> M23[M23 Feature switches]
  M23 --> M25[M25 What's new] --> V1F --> V11[v1.1.0: M18.8, M18.9] --> V111[v1.1.1: M18.10, not published alone] --> M26[M26 The shared library] --> V120[v1.2.0: with M18.11 to M18.13]
  V120 --> V130[v1.3.0: M18.14, M18.15]
  V130 --> CHECKS[In-game checks on the latest published version]
```

**2027-01-01 (M29 planned):** the refactor has its plan. Its group 1 does not need the kit; each step of its group 2 has its place between two steps of M28, and no
step of M28 changes; its group 3 waits for the owner's test in the game.

**2027-01-02 (group 1 of M29 started):** the owner said yes (Q174); M29.2, the room in `Compat`, is done: it frees 3.36 KB where 3.5 was asked, and the owner accepted it. M29.3, `Compat` in eight files, is done too: 2.2 KB are left for M29.4.

**2027-01-02 (group 1 of M29 finished):** M29.4 is done: `Config` is in three files by topic, and 1.0 KB is free under the limit. Groups 2 and 3 are not started.

**2027-01-02 (round 2 of the kit opened):** the owner said yes to round 2 of M28 and to group 2 of M29 together («Sì, aprili»). M28.2 is done.

**2026-12-31 (`v1.3.0`):** M18.14 and M18.15, with the fix of the enemy nameplates and the clearer logo, come out as `v1.3.0` (the legend is
new for a player). The in-game checks move to it.

**2026-12-28 (`v1.2.0`):** M26 and the Reports window (M18.11 to M18.13), asked for by the owner after using `main` in the game, come out together as `v1.2.0`, in place of
the `v1.1.2` planned below: the window is something new for a player. The in-game checks move to it.

**2026-12-27 (M26 planned):** the owner decided that the released addons take the modules of `azeroth-lib`, Threatwarden first. It is **M26**
([ADR 0039](../adr/0039-only-jobs-of-azeroth-lib-is-taken-now.md)): one module of eight, *Jobs*, because the memory after loading has only 1 to 3 KB free and the
limit is not raised. A step that frees memory comes first, and one short session in the game at the end. The owner decided the same day that
`v1.1.1` does not come out alone, but inside `v1.1.2` with M26 (SPEC-09 Q166), and that the code does not wait for the tests in the game (Q167).

**2026-12-27 (`v1.1.1`):** the owner asked for `v1.1.1` once the implementations were finished: M18.10 and development-only changes, nothing a
player sees, prepared in the session `chore/release-v1-1-1`. The in-game checks and the probes, not run yet, move to it; the tag is a
separate word. *Later the same day:* it is not published alone (Q166, above).

**2026-12-26 (`v1.1.0`):** the owner asked for `v1.1.0` with the two retouches M18.8 and M18.9 and its entry in the *What's new*
popup, prepared in the session `chore/release-v1-1-0`. No switch changes and no milestone of its own. The in-game checks and the
probes, not run yet, move to it; the tag is a separate word.

**2026-12-22 (`v1.0.0` now):** the owner decided "facciamo subito release v1": after `v0.24.0`, `v1.0.0` at once, with every switch
of `Core/Features.lua` on (`timetopull`, `preaggro` and `coachflee` too) and without the full long suite before the tag. The in-game
checks and the probes run on `v1.0.0`, after it ([SPEC-09 Q31](../specs/SPEC-09-risks-open-questions.md)); the drawing above shows
the new order. The release step was the session `chore/release-v1.0.0`.

**2026-12-20 (M25 specified):** the owner asked for a popup with the news of each release
([#275](https://github.com/Finland6738/azeroth-threatwarden/issues/275), SPEC-00 D73). It is **M25**
([SPEC-13](../specs/SPEC-13-whats-new-popup.md), [ADR 0036](../adr/0036-the-whats-new-popup-is-a-folder-loaded-on-demand.md)). Its place
before or after `v1.0.0` is [SPEC-09 Q162](../specs/SPEC-09-risks-open-questions.md), so it is not in the drawing above; its steps can be
built with the switch `news` off. The popup fits in the memory budget since
`v0.23.1`; M25.2 is a small further saving. **2026-12-21:** the owner answered Q162 ("Prepara la v0.24.0"): the popup comes out as
`v0.24.0`, before `v1.0.0`; M25.R prepares it (the tag is a separate word).

**2026-12-15 (M23 specified):** M23.1 changed the plan of M23 after reading the code and measuring
([ADR 0034](../adr/0034-the-players-feature-switches-reuse-each-functions-own-key.md)): a page instead of a card, each key where it
lives today, no new schema, and two more steps, **M23.3b** (the keyboard) and **M23.4b** (the Reports family). The order is
M23.2, M23.3, M23.3b, M23.4, M23.4b, M23.5, M23.6, M23.R.

**2026-12-14 (M24 before M23):** the owner approved the crowd control announcement and the ground pool alert (SPEC-00 D71,
[SPEC-12](../specs/SPEC-12-cc-announcement-and-pool-alert.md)). They are **M24**, the next free number, but the
coordinator runs M24.2–M24.7 **before** M23.1, because M23's card lists every function. M24 has no `.R` step: its switches
`ccannounce` and `poolalert` are turned on by M23.R, with `v0.23.0`.

**2026-12-13 (versions):** by the owner's decision M20 and M21 come out together as `v0.21.0` (prepared in M21.R; M20
has no release of its own), M22 as `v0.22.0` and M23 as `v0.23.0`. The three releases have the go-ahead: each `.R` step
runs when its milestone's steps are done, without waiting for another word. The in-game checks and probes (P1–P20) run
on `v0.23.0`, and `v1.0.0` is planned with the owner after them
([ADR 0014](../adr/0014-one-version-per-milestone-and-feature-switches.md), update of 2026-12-13). Which switches are on
is [SPEC-09 Q151](../specs/SPEC-09-risks-open-questions.md). This replaces the order and the numbers of the entry of 2026-12-10 below.

**2026-12-10 (ideas #206–#217):** the owner approved distance bands to enemies from the game's range answers and a
new companion module, **Vigilwarden**, and split the issues between the core, Vigilwarden and Plateswarden
([ADR 0031](../adr/0031-distance-bands-to-enemies-and-the-vigilwarden-module.md), SPEC-00 D66). The plan (D67): **M20**
(the module and the comforts that need no distance, the Coach's new signals), **M21** (the band, probe P19 and the
proximity features), **M22** (feasibility first: direction and group, probe P20), specified in
[SPEC-11](../specs/SPEC-11-vigilwarden.md) and [SPEC-04 §11](../specs/SPEC-04-alerts-coach.md#11-segnali-nuovi-del-coach-m20).
They come **after `v1.0.0`**: the steps may be built before it, each behind a switch that stays off; the probes, the
checklists and every `M<N>.R` wait for `v1.0.0` and the owner's word ([SPEC-09 Q126](../specs/SPEC-09-risks-open-questions.md)).
The owner also asked, *after* the new ideas, for a Settings switch for every feature so the player chooses what is
active: **M23** ([#223](https://github.com/Finland6738/azeroth-threatwarden/issues/223), [SPEC-03 §8](../specs/SPEC-03-threat-monitor-ui.md#8-le-funzioni-scelte-dal-giocatore-m23), SPEC-00 D68), separate from the developer switches
of `Core/Features.lua`, proposed as `v1.4.0` (Q144).

**2026-12-09:** the owner asked for the interface in "all possible" of 28 languages (SPEC-00 D65): milestone
**M19**, specified in M19.1 ([SPEC-08 §11](../specs/SPEC-08-quality-probe-release.md#11-lingue-dellinterfaccia-m19),
[ADR 0029](../adr/0029-each-interface-language-draws-with-a-font-that-covers-its-script.md)). It has no switch (each
step lands complete languages), is released as `v0.19.0` on the owner's word, and `v1.0.0` follows it
([SPEC-09 Q123](../specs/SPEC-09-risks-open-questions.md)). The wiki stays in English only.

M0 can change the plan: each probe check names the specs and ADRs it may revise, and M0.7 rewrites the milestones the
results contradict (above all M2 if threat values are secret, M7 if other mobs cannot be queried). M1 may start while
the owner runs the probe, because it does not read threat yet. **M2 also starts before M0.7**, by the owner's decision
of 2026-11-25 ("Parti con M2"): its specification (M2.1) is designed for every probe outcome, and M0.7 revises M2 where
the results contradict it.

**2026-12-06:** comparing the built plates with their original mockup, the owner decided that **every mob in WARNING or
DANGER shows its own short advice** above its name, not only the mob the Coach strip speaks about (SPEC-00 D61,
[SPEC-09 Q82](../specs/SPEC-09-risks-open-questions.md)): step **M15.7**. They also asked for **call icons** with a
glossary (SPEC-00 D62): milestone **M18**, behind the switch `callicons`, released as `v0.18.0`. The coordinator's
order (SPEC-00 D63): **M15.7 next** (before M17.2), then M17.2–M17.6, then M18.1–M18.7; M15.7 has no switch and goes
out with the first release the owner asks for after it; `v0.17.0`, `v0.18.0` and every other release wait for the
owner's word; `v1.0.0` follows M18.

**2026-12-02:** M14–M17 are the owner's request for Threatwarden's own nameplates and for advice by class and known
abilities ([SPEC-09 Q60–Q66](../specs/SPEC-09-risks-open-questions.md); ADR 0023–0025; ADR 0003 and 0014, updates of
2026-12-02). Each is built behind its own switch and released as `v0.14.0`–`v0.17.0`; `v1.0.0` follows M17. The
count of M13.3 reads the nameplate layer of M14.3, so the coordinator runs M14.1–M14.3 before M13.3 (M13.2, the
probe question, does not wait).

**2026-12-01:** by the owner's decision `v1.0.0` comes after every milestone, and M11–M13 are released as
`v0.11.0`–`v0.13.0` without waiting for it ([SPEC-09 Q55](../specs/SPEC-09-risks-open-questions.md)). It replaces the
waits described in the paragraph *After `v1.0.0`* below.

**2026-11-30:** M10 came out early too, as `v0.10.0` with its switch on ([SPEC-09 Q49](../specs/SPEC-09-risks-open-questions.md)).

**2026-11-30:** M9 came out early as `v0.9.0` with its switch on ([SPEC-09 Q47](../specs/SPEC-09-risks-open-questions.md)).

**After `v1.0.0`** (owner's decision of 2026-11-29, [ADR 0014](../adr/0014-one-version-per-milestone-and-feature-switches.md#update-2026-11-29-milestones-after-v100)):
M9–M13 are the owner's post-1.0 ideas E, D, A, B, C, in that order. They are built **now**, each behind its own switch
in `Core/Features.lua`, off on `main`, so `main` keeps behaving as `v1.0.0`. Each `M<N>.R` waits for the tag `v1.0.0`
and for the release of the milestone before it (`v1.1.0` … `v1.5.0`); while it waits, the coordinator skips it and
starts the next milestone's first step. M13 opens with a feasibility check and closes there if nothing can be read
without inventing data.

## Rules every step follows

1. **Take the first unticked step** of the current milestone and tick it in the same pull request, with a short
   *Done* note.
2. Every milestone opens with a **specification step** (`M<N>.1`) and closes with its **in-game checklist**
   (`docs/checklists/M<N>.md`), followed by the **release preparation** `M<N>.R` ([ADR 0014](../adr/0014-one-version-per-milestone-and-feature-switches.md); M24 comes out with M23 and has none).
3. Parts of later milestones stay switched off in `Core/Features.lua`; a release never carries half a feature.
4. **No change without tests**; `python -I -X utf8 tools/check_docs.py` always passes.

## How a step is written

```
### M<N>.<k> — Title
- Branch:      step/m<N>-<k>-<short-name>
- Session:     model and effort (table below)
- Depends on:  previous steps
- Spec:        the sections it implements
- Scope:       what it creates or changes
- Done when:   acceptance criteria (checkboxes)
- Tests:       offline tests that must exist and pass
- Real client: what only the game can confirm (listed in the PR as "not verified")
```

## Definition of done (every step)

- [ ] The acceptance criteria of the step are met.
- [ ] `python -I -X utf8 tools/check_docs.py` and, from M1.3 on, the test files the step touches pass locally; the full
      suite (`python -X utf8 Tests/run_tests.py`) runs only when the owner says yes, asked before shipping (ADR 0006).
- [ ] `CHANGELOG.md` ("Unreleased"), the affected specs and ADRs (and the ADR index), both READMEs when features or
      status change, and `docs/wiki/` (in English, [ADR 0028](../adr/0028-the-wiki-is-in-english-only.md)) for anything a user can see are updated in the same PR.
- [ ] The pull request lists what was **not** verified in the real client.
- [ ] No personal data; every new API is checked against the Forever dump and guarded by Compat.
- [ ] The step's checkboxes in its milestone file are ticked in the same pull request.

## Sessions: one fresh session per step

The coordinating session does not implement steps. For each step it starts **one new session** (fresh context, same
folder, no worktree, one at a time, because every step touches `CHANGELOG.md` and the roadmap), with this brief:

- "Only this step": the step's section of the milestone file, the specs to read, the feature switches to respect;
- the flow of [CLAUDE.md](../../CLAUDE.md) and `tools/ship_step.py` (the step session asks the owner about the full
  suite); no `gh pr merge`; never run `tools/kit.py sync-wiki`;
- the report, in Italian: pull request, commit on `main`, number of tests, what is not verified in the game.

After the session the coordinator checks: `git fetch`, `git checkout main`, `git merge --ff-only origin/main`; the
noreply author in `git log`; the ticked box; a clean checkout. Only then the next step starts. An owner's answer that
changes while a step runs is forwarded to that session. A step waiting for the owner may let a later independent step
go first.

### Model and effort per kind of step

| Kind of step | Model | Effort |
|---|---|---|
| Specification, architecture, protected APIs, secret values or taint, security, data migrations | Opus | high |
| Non-trivial data logic | Opus | medium |
| UI views, standard features on existing foundations | Sonnet | medium |
| Features with many edge cases or heavy tests | Sonnet | high |
| Checklists, documentation, release preparation | Sonnet | low or medium |

Each milestone file repeats the table for its own steps.
