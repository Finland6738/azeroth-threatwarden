# 0014. One version per milestone, feature switches for unfinished parts; v1.0.0 after the last milestone

- Status: Accepted
- Date: 2026-11-25 (the rules of Azeroth Accord, ADR 0020 there and its update of 2026-11-25)

## Decision

1. Every milestone N is released as **`v0.N.0`** after it is complete: `v0.1.0` (M1) … `v0.8.0` (M8). M0 is the probe
   and has no release. Minor numbers may go past 9.
2. Fixes to a released milestone raise only the last number: `v0.2.1`, `v0.2.2`.
3. **`v1.0.0`** is released when every planned milestone is done, after the full release check.
4. Pre-release suffixes (`-alpha.N`, `-beta.N`, `-rc.N`) stay available.
5. **No half-finished feature in a release**: what a later milestone left in the code is switched off in
   `AzerothThreatwarden/Core/Features.lua` (off in the shipped code, checked by `Tests/test_features.lua`) until that
   milestone is complete.
6. Before every tag a release-preparation step (`M<N>.R`, branch `chore/release-v0.N.0`) hides the unfinished parts,
   promotes the changelog with `tools/release_notes.py --promote`, updates the status of the READMEs and the wiki, and
   runs the Release workflow as a dry run. Then the annotated tag is pushed and the GitHub Release and its zip are
   checked. Milestone tags have the owner's standing approval; any other tag is asked first.
7. GitHub Releases from `v0.1.0`; CurseForge from the MVP (`v0.4.0`), when the owner sets it up
   ([SPEC-09 Q6](../specs/SPEC-09-risks-open-questions.md)).

## Consequences

- Each milestone file ends with its in-game checklist step and a release-preparation step.
- The "Unreleased" section of the changelog is promoted to `0.N.0` at each milestone release.
- After `v1.0.0`, the milestones after M8 follow the update below.

## Update 2026-11-29: milestones after v1.0.0

The owner's post-1.0 ideas became milestones M9–M13 (owner's decision of 2026-11-29,
[SPEC-09 Q39](../specs/SPEC-09-risks-open-questions.md)). Point 3 now reads "`v1.0.0` is released when M1–M8 are
done, after the full release check": M9–M13 are not needed for it. Points 1 and 6 are extended for them:

1. **Built now, behind a switch.** Each milestone from M9 on is built step by step on `main`, behind its own switch in
   `Core/Features.lua` (`zeroclutter`, `aggrolost`, `timetopull`, `rolesignals`, `preaggro`), **off** in the shipped
   code and checked by `Tests/test_features.lua`. With every switch off, `main` behaves as `v1.0.0`: a migration of
   such a milestone only adds keys with their defaults and changes nothing on screen.
2. **Released as `v1.N.0` after `v1.0.0`.** M9 is released as `v1.1.0`, M10 as `v1.2.0`, M11 as `v1.3.0`, M12 as
   `v1.4.0`, M13 as `v1.5.0`, in that order: the release step `M<N>.R` (branch `chore/release-v1.N.0`) waits for the
   tag `v1.0.0` and for the release of the milestone before it, then turns its switch on and follows point 6. Fixes
   raise only the last number (`v1.1.1`).
3. **Same standing approval.** These `v1.N.0` tags have the owner's standing approval, like the `v0.N.0` tags; the tag
   `v1.0.0` itself is still asked (SPEC-09 Q31, Q38).
4. **A milestone may end without a release.** M13 starts with a feasibility check; if it finds nothing readable without
   inventing data, it closes with a documented *not feasible* and no tag.
5. While an `M<N>.R` waits, the coordinating session skips it and starts the next milestone's first step; the release
   steps then run in order once `v1.0.0` exists. How `v1.0.0` itself is cut while `main` carries these switched-off
   parts, and what its changelog says about them, is [SPEC-09 Q40](../specs/SPEC-09-risks-open-questions.md).

## Update 2026-11-30: M9 released early as v0.9.0

By the owner's decision of 2026-11-30 ([SPEC-09 Q47](../specs/SPEC-09-risks-open-questions.md)) zero-clutter (M9) is
released as `v0.9.0`, before `v1.0.0`, with the `zeroclutter` switch **on**. This replaces, for M9 only, point 2 of the
update above:

- there is no `v1.1.0` for M9, and `v1.0.0` includes zero-clutter, so its release check also needs the
  [M9 checklist](../checklists/M9.md);
- `v0.9.0` is lower than `v1.0.0-rc.1` in version order although it holds newer code; the owner accepted this;
- M10–M13 keep their numbers (`v1.2.0`–`v1.5.0`) and still wait for the tag `v1.0.0`; M10.R no longer waits for a tag
  `v1.1.0`.

## Update 2026-11-30: M10 released early as v0.10.0

By the owner's request of 2026-11-30 ([SPEC-09 Q49](../specs/SPEC-09-risks-open-questions.md)) M10 is released as
`v0.10.0`, before `v1.0.0`, with the `aggrolost` switch **on**:

- there is no `v1.2.0` for M10, and `v1.0.0` includes the *Aggro lost* cards, so its release check also needs the
  [M10 checklist](../checklists/M10.md);
- M11–M13 keep their numbers (`v1.3.0`–`v1.5.0`) and wait for the tag `v1.0.0`.

## Update 2026-12-01: v1.0.0 after every milestone, v0.11.0 without the time to pull

By the owner's decisions of 2026-12-01 ([SPEC-09 Q55](../specs/SPEC-09-risks-open-questions.md)). This replaces points 2,
3 and 5 of the update of 2026-11-29, and the numbers kept by the two updates of 2026-11-30:

- the final `v1.0.0` comes **after all the milestones**, M13 included;
- until then each milestone N is released as `v0.N.0` (M11 `v0.11.0`, M12 `v0.12.0`, M13 `v0.13.0` if feasible), in
  that order, without waiting for `v1.0.0`; there is no `v1.1.0` to `v1.5.0` plan any more;
- `v0.11.0` ships the mob window and the Settings window (M11.1b, M11.1c) with the `timetopull` switch **off**: when the
  *Pull in* column is turned on is open (Q55).

## Update 2026-12-02: M14–M17, the nameplates and the wider Coach

The owner asked for Threatwarden's own nameplates and for advice by class and known abilities
([SPEC-09 Q60–Q66](../specs/SPEC-09-risks-open-questions.md)). They are four more milestones, built like M9–M13: each
behind its own switch in `Core/Features.lua`, off on `main` until its release step.

| Milestone | Switch | Release |
|---|---|---|
| [M14 Nameplates](../roadmap/M14-nameplates.md) | `plates` | `v0.14.0` |
| [M15 Threat on the nameplates](../roadmap/M15-threat-on-nameplates.md) | `platethreat` (needs `plates`) | `v0.15.0` |
| [M16 Class-aware advice](../roadmap/M16-class-advice.md) | `classadvice` | `v0.16.0` |
| [M17 Tactical advice](../roadmap/M17-tactical-advice.md) | `tactics` (needs `classadvice`) | `v0.17.0` |

By the decision of 2026-12-01 `v1.0.0` follows every milestone, so it now follows **M17** (proposed in Q64 until the
owner says otherwise). Each release waits for the one before it, for the owner's word and, where its file says so,
for the answer of its probe question (P14, P15, P16). M13.3 waits for the nameplate layer of M14.3, but `v0.13.0`
is still released before `v0.14.0`.

## Update 2026-12-03: one release `v0.14.0` for M13 and M14, switches off

By the owner's decision of 2026-12-03 ([SPEC-09 Q79](../specs/SPEC-09-risks-open-questions.md)):

- **one release, `v0.14.0`, carries M13 and M14; there is no `v0.13.0`** tag or release (M13.R is done inside it);
- `preaggro` and `plates` ship **off**, because the probe answers P13 and P14 do not exist yet. This is an exception to
  point 6 and to the table above: a later version turns each switch on, after its probe answer and in-game checklist;
- the module folder `AzerothThreatwarden_Plateswarden` is in the package, inert (ADR 0026);
- M15–M17 keep their planned numbers (`v0.15.0`–`v0.17.0`).

## Update 2026-12-04: `v0.15.0` turns `plates` and `platethreat` on

By the owner's decision ([SPEC-09 Q89](../specs/SPEC-09-risks-open-questions.md)) both switches are on from `v0.15.0`,
before probe P14 and the in-game checklists of M14 and M15: another exception to point 6. Plateswarden is part of the
addon and needs no third-party addon.

## Update 2026-12-06: `v0.16.0` turns `classadvice` on

By the owner's word ([SPEC-09 Q90](../specs/SPEC-09-risks-open-questions.md)) `classadvice` is on from `v0.16.0`, before
the answer of probe P15 and the M16 checklist: another exception to point 6 and to the rule of the milestone file that
M16.R waits for P15. The *Advice* card and its keys turn it off; a wrong table row shows nothing, never a wrong advice.

## Update 2026-12-06: M15.7 and M18

By the owner's decisions of 2026-12-06 ([SPEC-00 D61–D63](../specs/SPEC-00-vision-scope.md#7-registro-delle-decisioni)):

- **M15.7** (one advice per plate) changes a feature that is already on (`platethreat`, the setting *Advice above the
  name*). It lands whole in one step, so it has **no switch of its own**, and it goes out with the first release the
  owner asks for after it (a patch `v0.16.x` or `v0.17.0`).
- **M18 — Call icons** is a new milestone after M17, behind a new switch:

| Milestone | Switch | Release |
|---|---|---|
| [M18 Call icons](../roadmap/M18-call-icons.md) | `callicons` (needs `plates` and `platethreat`) | `v0.18.0` |

  `callicons` is off until M18.R, which waits for the tag `v0.17.0`, the answer of probe question P17 (or the owner's
  word to release before it) and the owner's word. `v1.0.0` now follows M18.

## Update 2026-12-07: `v0.17.0` turns `tactics` on

By the owner's word ([SPEC-09 Q106](../specs/SPEC-09-risks-open-questions.md)) `tactics` is on from `v0.17.0`, before
the answer of probe P16 and the M17 checklist. What waits for P16 (enemy auras, creature types, the tank's range) stays
off by its constants; the *Advice* card turns the rest off.

## Update 2026-12-08: `v0.18.0` turns `callicons` on

By the owner's word ([SPEC-09 Q112](../specs/SPEC-09-risks-open-questions.md)) `callicons` is on from `v0.18.0`, before
the answer of probe P17 and the M18 checklist: another exception to the rule that M18.R waits for P17. Where the game
hides a mob's identity there is no icon, never a guessed one; the two *Call icons* settings turn them off.

## Update 2026-12-10: `v0.19.0` before `v1.0.0`

M19, the interface translations, is released as `v0.19.0` by the owner's word ([SPEC-09 Q123](../specs/SPEC-09-risks-open-questions.md)).
It has no switch and turns none on: `timetopull` and `preaggro` stay off. `v1.0.0` follows.

## Update 2026-12-12: `v0.20.0` before `v1.0.0`

By the owner's word `v0.20.0` is released with no visible change: the code of M20 it carries stays switched off and the
Vigilwarden folder stays out of the package. It does not release M20 ([SPEC-09 Q126](../specs/SPEC-09-risks-open-questions.md)):
turning M20 on and shipping the module still wait for `v1.0.0` and the owner's word.

## Update 2026-12-13: `v0.21.0`–`v0.23.0` before the in-game checks, then `v1.0.0`

By the owner's decision of 2026-12-13 ([SPEC-09 Q126 and Q144](../specs/SPEC-09-risks-open-questions.md)):

- **`v0.21.0` carries M20 and M21 together**, prepared in M21.R once M21.9 is done; M20 has no release of its own (M20.R
  is closed and M21.R does its work);
- **`v0.22.0` carries M22** (M22.R) and **`v0.23.0` carries M23** (M23.R). This is an exception to point 1: from here the
  minor number is no longer the milestone's;
- the three releases have the owner's go-ahead: each `.R` step runs when its milestone's steps are done, without waiting
  for another word;
- the in-game checks and probes (every checklist, P1–P20) run on `v0.23.0`; no release up to it waits for them, and each
  one says what is not verified in the game;
- **`v1.0.0` is planned with the owner only after those checks** (point 3 stands: after the full release check). It turns
  on `timetopull` and `preaggro`;
- which new switches are on before the checks is open: [SPEC-09 Q151](../specs/SPEC-09-risks-open-questions.md).

This replaces what the update of 2026-12-12 says about M20 waiting for `v1.0.0`, and the plan of `v1.1.0`–`v1.4.0` for
M20–M23 ([SPEC-09 Q126 and Q144](../specs/SPEC-09-risks-open-questions.md), as first proposed).

## Update 2026-12-13: `v0.21.0` released

M21.R released `v0.21.0` with M20 and M21. On: `coachpet`, `vigilwarden`, `explain`, `cursorthreat`, `alertflash`,
`rangebands`, `proximity`, `restguard`, `clicktarget` (the proposed answer of [SPEC-09 Q151](../specs/SPEC-09-risks-open-questions.md),
not yet confirmed). Off: `coachflee` (until P16), `timetopull` and `preaggro` (until `v1.0.0`). The Vigilwarden folder is
in the release package, so it has three folders. Nothing of M20 and M21 has been tried in the game.

## Update 2026-12-14: `v0.22.0` released

M22.R released `v0.22.0` with M22. On, with those of `v0.21.0`: `direction` and `groupdistance` (the proposed answer of
[SPEC-09 Q151](../specs/SPEC-09-risks-open-questions.md), not yet confirmed); both options are off in the player's
settings. Off: `coachflee` (until P16), `timetopull` and `preaggro` (until `v1.0.0`). Nothing of M20–M22 has been tried
in the game; probe check P20 runs on `v0.23.0`.

## Update 2026-12-14: M24 is built before M23 and comes out with it

The owner approved two more functions, the crowd control announcement and the ground pool alert: milestone
[M24](../roadmap/M24-cc-announcement-and-pool-alert.md). It has the next free number but is built **before** M23, whose
*Features* card must list its two functions too. It has no version and no release step of its own:

| Milestone | Switch | Release |
|---|---|---|
| [M24 Crowd control announcement and ground pool alert](../roadmap/M24-cc-announcement-and-pool-alert.md) | `ccannounce`, `poolalert` (needs `vigilwarden`) | `v0.23.0`, with M23 |

Both switches are off on `main` until **M23.R** turns them on together with `featuretoggles`
([SPEC-09 Q151](../specs/SPEC-09-risks-open-questions.md)); both options stay off in the player's settings. The in-game
checks still run on `v0.23.0`.

## Update 2026-12-16: `v0.23.0` released

M23.R released `v0.23.0` with M23 and M24. On, with those of `v0.22.0`: `featuretoggles`, `ccannounce` and `poolalert`
(the proposed answer of [SPEC-09 Q151](../specs/SPEC-09-risks-open-questions.md), not yet confirmed); the announcement
and the pool alert are off in the player's settings, and nothing turns them on. Off: `coachflee` (until P16),
`timetopull` and `preaggro` (until `v1.0.0`). Nothing of this version has been tried in the game: every checklist and
the probe run on it, and `v1.0.0` is planned with the owner after them.

## Update 2026-12-21: `v0.24.0` prepared

M25.R prepares `v0.24.0` with M25, the What's new popup (the owner's answer to [SPEC-09 Q162](../specs/SPEC-09-risks-open-questions.md), "Prepara la v0.24.0"). On, with those of `v0.23.0`: `news`. The package has a fourth folder, `AzerothThreatwarden_News`, and `HELD` of `tools/check_package.py` is empty. From this version a release cannot be prepared without its entry in the popup's data, in the 25 languages (`tools/release_notes.py --promote` stops). Off: `coachflee` (until P16), `timetopull` and `preaggro` (until `v1.0.0`). The tag waits for the owner's word, and nothing of this version has been tried in the game.

## Update 2026-12-22: `v1.0.0`, every switch on

The owner decided on 2026-12-22 ("facciamo subito release v1", [SPEC-09 Q31](../specs/SPEC-09-risks-open-questions.md)): `v0.24.0`
first (released), then `v1.0.0` at once, with **every switch of `Core/Features.lua` on** and without the full long suite before
the tag (only the long tests the switches touch). On, with those of `v0.24.0`: `timetopull`, `preaggro` and `coachflee`.
`coachflee` is on without the number of *humanoid* that probe P16 gives: `Abilities.CREATURE` stays empty, so its rule never
shows and reads nothing ([SPEC-09 Q151](../specs/SPEC-09-risks-open-questions.md)). `preaggro` stays a player's option, off by
default. The in-game checks and the probe run on `v1.0.0`, after it; a blocker they find ([SPEC-09 Q38](../specs/SPEC-09-risks-open-questions.md))
is fixed in a `v1.0.x`. The switch mechanism stays for any part a later version adds.

## Update 2026-12-26: `v1.1.0` prepared

The first version after `v1.0.0` holds two retouches the owner approved on 2026-12-26 and planned in M18: the tooltips in the colours
of the theme (M18.8) and the cast bar that says whether a cast can be interrupted (M18.9). It is a minor version, as it adds something a
player sees; a fix alone raises the last number. No switch is added or changed: every one stays on. The in-game checks and the
probe, not run yet, move to it. The tag waits for the owner's word.

## Update 2026-12-27: `v1.1.1` prepared

Asked for by the owner once the implementations were finished. It holds M18.10, the report calculations cut into small functions with the
same results, and changes for the development only (the tests on several cores, the check workflows removed). It raises the last number,
as nothing a player sees is added. No switch is added or changed. It is the first version whose entry in the *What's new* data has
no pieces ([ADR 0036](0036-the-whats-new-popup-is-a-folder-loaded-on-demand.md)). The in-game checks and the probe, not run yet, move
to it. The tag waits for the owner's word.

## Update 2026-12-27, later: `v1.1.1` is not published alone

Decided by the owner ([SPEC-09 Q166](../specs/SPEC-09-risks-open-questions.md)). `v1.1.1` gets no tag. Its changes come out inside `v1.1.2`, together with
[M26](../roadmap/M26-azeroth-lib.md), and the notes of `v1.1.2` say so. Until then the latest published version is `v1.1.0`, and the
in-game checks run on the latest published version. The tag of `v1.1.2` waits for the owner's word.

## Update 2026-12-28: `v1.2.0` prepared, in place of `v1.1.2`

Asked for by the owner after using `main` with M26 in the game. It holds the Reports window, the table of the recordings and *By place* (M18.11 to M18.13,
[ADR 0040](0040-the-reports-have-a-window-and-escape-closes-one-at-a-time.md)), M26 and the changes of `v1.1.1`. It is a minor version, as it adds something a
player sees; `v1.1.2`, planned for M26 alone, does not exist. No switch is added or changed. The in-game checks move to it. The owner gave the word for the tag on 2026-12-28.

## Update 2026-12-31: `v1.3.0` prepared

The owner said yes to preparing the next version. It holds what reached `main` after `v1.2.0`: M18.14 (*Danger* for whoever holds an enemy
without the tank role, *Ward* for the tank), M18.15 (the legend in the game, in the folder `AzerothThreatwarden_Legend`,
[ADR 0041](0041-the-legend-is-a-folder-loaded-when-its-page-is-opened.md)), the fixes of the enemy nameplates, of the Dungeon Focus tooltip and of
*predicted* and *hypothesis* written as *unknown*, and a clearer logo. It is a minor version, as the legend is a new function. No switch of an
earlier version changes. The in-game checks move to it. The tag waits for the owner's word.
