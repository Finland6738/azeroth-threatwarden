# M24 — Crowd control announcement and ground pool alert

**Goal:** two functions the owner approved on 2026-12-14. (1) When the player suffers a crowd control the addon tells the
group **in chat**, once for each, with the type, the player's health and the time left only where the game lets the addon
read them. (2) A **visual alert** in the addon's own style, *MOVE!*, when hits follow one another as those of a ground pool
do: always a **hypothesis**, in a window the player places anywhere
([SPEC-12](../specs/SPEC-12-cc-announcement-and-pool-alert.md);
[ADR 0033](../adr/0033-one-chat-message-for-each-crowd-control-if-the-player-asks.md); SPEC-00 D71).

**Exit criterion:** with both options on, the offline client sees one message for each crowd control on the right channel
and none where the chat is closed, and one alert for each run of hits; no secret value is read, nothing is invented, nothing
else ever reaches the chat; with the options or the switches off neither costs anything. No budget is raised.

*State (2026-12-14): specified (M24.1); *Reset settings* cheaper (M24.2); the announcement's data and chat built behind
`ccannounce`, off (M24.3), and its card (M24.4); the pool alert's data built behind `poolalert`, off (M24.5), and its
window and card (M24.6); the in-game checklist written (M24.7). **M24 is complete**, and released with `v0.23.0` (M23.R), which turned both
switches on; both options stay off until the player turns them on. The checklist has not been run.*

| Part | Verdict of M24.1 |
|---|---|
| The chat message, once for each crowd control | buildable; the fixed sentence (*I am crowd controlled*) always works offline |
| The type, the time left and the health in it | **not readable** in the client documented today (always secret): built, but the fixed sentence is what to expect |
| Say inside instances | buildable, the least certain part: the game may ask for a key press |
| The pool alert | buildable as a **hypothesis**, from the kind and the school of each hit; the amount is secret and is not used |
| What hit the player, where to go | **not feasible**: the game gives neither |

> **Built before M23, with a higher number.** M23 lists every function of the addon in one card, with a switch each. Its
> list must cover these two, so they come first: after `v0.22.0`, M24.1–M24.7, then M23.1. M24 has **no release of its
> own** and no M24.R: its two switches stay **off** on `main` and **M23.R** turns them on, with **`v0.23.0`**, the version
> the owner runs every in-game check on ([ADR 0014](../adr/0014-one-version-per-milestone-and-feature-switches.md), update
> of 2026-12-14; [SPEC-09 Q151](../specs/SPEC-09-risks-open-questions.md)).
>
> **No probe question** for the announcement (owner: «niente prova»); its lines are in the in-game checklist.

| Step | Model | Effort |
|---|---|---|
| M24.1 Specification of both functions | Opus | high |
| M24.2 A cheaper *Reset settings* | Sonnet | high |
| M24.3 The crowd control announcement: data and chat | Opus | high |
| M24.4 The announcement's card | Sonnet | medium |
| M24.5 The pool alert: data | Sonnet | high |
| M24.6 The pool alert: window and card | Sonnet | high |
| M24.7 In-game checklist M24 | Sonnet | low |

**Switches** ([SPEC-12 §3.1](../specs/SPEC-12-cc-announcement-and-pool-alert.md#31-interruttori)): `ccannounce` (M24.3) and
`poolalert` (M24.5), off until M23.R, **on** from `v0.23.0`. Both options are also off in the player's settings.

**Budgets.** *Reset settings* has its own limit, **880 000** instructions (M24.2; at most 700 000 measured, 977 000
before), and every step that adds a setting keeps it. Turning the plates on with 40 mobs costs 439 000 of 440 000: no step of M24 touches the plates' code.

### M24.1 — Specification of both functions
- Branch: `step/m24-1-spec`
- Session: Opus, high
- Depends on: `v0.22.0`
- Spec: SPEC-12 (new); SPEC-00, SPEC-01, SPEC-02, SPEC-04, SPEC-11, SPEC-09; ADR 0001, 0003, 0013, 0014, 0024, 0031, 0032;
  the API dump (consulted, never copied)
- Scope: a feasibility table per function; the rules, the texts, the channel, the limits; where each part lives; settings,
  cards, switches, events, costs and tests; ADR 0033 and the update of ADR 0001; this plan and what it changes in M23;
  previews of the pool alert and of the two cards in the three themes.
- Done when:
  - [x] Each part has a verdict with its reason and source; every step has its scope and tests; `check_docs.py` passes.
- Real client: none (specification).
- *Done (2026-12-14):* SPEC-12, ADR 0033, the keys (SPEC-02 §3.25), previews `vigil-pool`, `settings-announce` and
  `settings-pool`, questions Q154–Q156. The type, the time and the health are always secret in the client's documentation
  (build 71346), so the fixed sentence is the expected message. The cost of *Reset settings* was measured part by part for
  M24.2.

### M24.2 — A cheaper *Reset settings*
- Branch: `step/m24-2-cheaper-reset`
- Session: Sonnet, high
- Depends on: M24.1
- Spec: SPEC-12 §3.2; SPEC-11 §13.3; SPEC-01 §5 (ARC-07); SPEC-08 §8; ADR 0022
- Scope: make the heaviest frame of the addon cheaper **before** any setting is added, for M24 and M23. The repaint of the
  theme, the redraw of the Reports page and the double refresh of the Settings page share one frame today: spread what can
  wait over the next frames (`Scheduler.Frame`) or do it once, and find out why deferring the Settings page breaks two
  checks of the suite. No setting, text or behaviour changes; nothing half painted for longer than a frame or two.
- Done when:
  - [x] Every *Reset settings* measure of `Tests/long/test_frame_budget.lua` is at most **880 000** instructions, with a
    limit of its own in the test; no other frame goes over 1 000 000; the rest of the long suite is green.
- Tests: SPEC-12 §3.3; the whole long suite (`--long`).
- Real client: *Reset settings* with the Reports page, the replay and the Settings window open: everything repainted, no
  visible flash of the old look.
- *Done (2026-12-14):* at most 700 000 instructions (977 000 before), and 700 000 also from the button, which was at
  1 191 000 and that the test now measures. Nothing is left for a later frame: each token looked up once per repaint, the
  Settings page drawn once, the Reports page redrawing only the use of the store. Deferring the Settings page broke two
  checks because it took a turn of the `Scheduler.Frame` queue from the unit cards made ahead. Not verified in the game.

### M24.3 — The crowd control announcement: data and chat
- Branch: `step/m24-3-cc-announce`
- Session: Opus, high
- Depends on: M24.2
- Spec: SPEC-12 §1, §3; SPEC-01 §3, §8; SPEC-02 §3.25; ADR 0001, 0003, 0033; SPEC-09 Q154, Q155
- Scope: the switch `ccannounce` (off); in Compat `UnitEvent`, `Control.Read`, `Player.HealthPercent`, `Chat.Locked`,
  `Chat.Restricted` and `Chat.Send`, the **only** caller of `SendChatMessage`, for three channels; `Data/ControlNotice.lua`
  (the kinds, the text, the channel, one message per crowd control, the limit, the stop after a blocked call); the two keys
  of `settings.announce`; the message's locale keys in the 25 languages; the debug section; the mock client's loss of
  control, chat and lockdown; the API boundary test.
- Done when:
  - [x] One message for each new crowd control and none for an update; the eight forms of the text; silent alone, dead, in
    battlegrounds and while the chat is closed, with no error and nothing sent later; no secret value reaches the text;
    nothing else of the addon can reach the chat.
- Tests: `test_control_notice.lua` and the additions of SPEC-12 §3.3.
- Real client: a stun, a fear, a root and a silence in a party: one message each, seen by another player; a renewed crowd
  control; two at once; *say* in a dungeon; the silence during a boss; the counters of `/atw debug`.
- *Done (2026-12-14):* `Data/ControlNotice.lua`, the Compat functions of SPEC-12 §1.7 (plus `Player.DeadOrGhost` and
  `Chat.IsSend`), `Diagnostics.ClaimActions`, two settings, twelve keys in the 25 languages. One crowd control costs at most
  4 700 instructions, *Reset settings* 704 000 of 880 000; the longest message is 95 bytes. Three rules made more precise, always towards silence: an unreadable
  place is silence, a late frame drops the message, only an announced effect opens the half second. In every test of the
  suite a chat call that the test did not expect is a failure. Nothing verified in the game.

### M24.4 — The announcement's card
- Branch: `step/m24-4-cc-card`
- Session: Sonnet, medium
- Depends on: M24.3
- Spec: SPEC-12 §1.8; SPEC-11 §3.6 (the reasons); ADR 0033
- Scope: the card *Crowd control announcement* after *Signals*: the switch, the channel, the message as it will be read, what
  the game hides, when it is silent, the line of a blocked message; the reasons of the disabled controls; locale keys in the
  25 languages; the texts that say *nothing is posted in chat* (README, wiki *Privacy and Data*, *Home*, *Alerts and Coach*,
  CurseForge, `docs/ARCHITECTURE.md`), the wiki page *Settings*; the preview from the real files.
- Done when:
  - [x] The card says that others will read the message and shows it in the chosen language; every text of the repository
    about the chat is true with the option on and off; *Reset settings* stays under the limit of M24.2.
- Tests: the additions of SPEC-12 §3.3.
- Real client: the card in two languages, with the keyboard; the message in a language with another script.
- *Done (2026-12-14):* the card after *Signals*, only with `ccannounce` (still off), with both messages taken from
  `ControlNotice.Compose`, the line of `Reason()` and the two disabled controls explained by Vigilwarden; thirteen new keys
  in the 25 languages and `ABOUT_PURPOSE2` and the TOC notes reworded; README, manual, CurseForge page, architecture and
  contributing guide name the one exception. Nothing verified in the game.

### M24.5 — The pool alert: data
- Branch: `step/m24-5-pool-watch`
- Session: Sonnet, high
- Depends on: M24.3 (`Compat.UnitEvent`)
- Spec: SPEC-12 §2.1–§2.3, §3; SPEC-01 §3, §8; SPEC-02 §3.25; ADR 0003; SPEC-09 Q156
- Scope: the switch `poolalert` (off); `Data/PoolWatch.lua`: which hits count, seven runs, the alert at the third hit, its
  end, the unread hits; the event `POOL_ALERT_CHANGED`; the keys `settings.vigil.pool.*` and `char.ui.vigil.pool`; the debug
  section; the mock client's `UNIT_COMBAT`.
- Done when:
  - [x] Every row of the table of SPEC-12 §2.2 gives its answer; physical hits never count; the amount is never touched; a
    secret argument is no hit; nothing is registered with the part off; an event costs at most 400 instructions and 0 bytes.
- Tests: `test_pool_watch.lua` and the additions of SPEC-12 §3.3.
- Real client: the counters of `/atw debug` in a pool, under a poison, against a caster and against melee mobs; how a hit
  fully absorbed by a shield and a fully resisted one arrive.
- *Done (2026-12-14):* `Data/PoolWatch.lua`, the switch and `Features.PoolAlert`, three keys, the *Pool alert* debug
  section, `Mock.combat.Hit`. An event costs at most 398 instructions and 0 bytes (measured without the cost of the
  client's own functions), a step 276, *Reset settings* 712 000 of 880 000. What is visible (the Bus event, the tick)
  comes on the next frame, never inside the combat event; SPEC-12 §2.2 made more precise towards saying less (*Hits
  stopped* goes at a new hit and is skipped when another run is still alive). Not verified in the game.

### M24.6 — The pool alert: window and card
- Branch: `step/m24-6-pool-alert`
- Session: Sonnet, high
- Depends on: M24.5
- Spec: SPEC-12 §2.4–§2.6; SPEC-11 §3; ui-style §3.15, §4; SPEC-07 §5; ADR 0013, 0026, 0031
- Scope: in Vigilwarden `UI/PoolAlert.lua`, the window of the approved model (the word between chevrons that point outwards,
  the six segments, the school, *hypothesis*, *Hits stopped*), locked and without the mouse in play, unlocked from the card
  out of combat with a dashed edge, a handle, the arrow keys, the starting position and three sizes; `/atw reset`; the part
  `pool` and the module's interface 4; its group in the *Vigilwarden* card; seven school icons drawn by
  `tools/make_media.py` with their origin; locale keys in the 25 languages; the wiki page *Vigilwarden*; the previews from
  the real files.
- Done when:
  - [x] The window says *may* and *hypothesis* in every form, never uses a state colour, takes no click while locked, moves
    with mouse and keyboard, stays on the screen in three sizes, and stands still with the animations off; the word fits in
    every language; *Reset settings* stays under the limit of M24.2.
- Tests: `test_pool_alert.lua` and the additions of SPEC-12 §3.3.
- Real client: the window in a pool, in the three themes and with each palette; moving it with the mouse and the keys; the
  three sizes at two interface scales; a fight that starts while it is unlocked.
- *Done (2026-12-15):* `UI/PoolAlert.lua` in Vigilwarden (module interface 4), the group on the *Vigilwarden* card, seven
  school icons, 22 keys in the 25 languages, `tools/check_fonts.py` measuring the texts with the real fonts. The first draw,
  which builds the window, costs 5 814 instructions of the addon's own code and every later event at most 2 024 (limit
  6 000). *MOVE!* and *hypothesis* in every form; in *Hits stopped* the line under the word states the fact, so it has no
  *may* (the approved model; SPEC-12 PW-01). *Reset settings* 721 000 of 880 000. `poolalert` stays off. Nothing verified
  in the game.

### M24.7 — In-game checklist M24
- Branch: `step/m24-7-checklist`
- Session: Sonnet, low
- Depends on: M24.4, M24.6
- Spec: SPEC-08 §4; SPEC-12 §4
- Scope: `docs/checklists/M24.md` (every *Real client* line of M24.2–M24.6, what only the game can say in SPEC-12 §4,
  questions Q154–Q156) and the checklists index. The announcement needs a second player.
- Done when:
  - [x] `M24.md` covers every *Real client* line of M24.2–M24.6.
- Real client: the checklist is for the owner to run, on `v0.23.0`.
- *Done (2026-12-15):* [docs/checklists/M24.md](../checklists/M24.md), the questions that decide first, then *Reset settings*,
  the announcement alone and with a second player, the pool alert's data, its window and card, and Q154–Q156. Nothing
  tried in the game.

**No M24.R.** M23.R turns `ccannounce` and `poolalert` on and releases them with M23 as `v0.23.0`.
