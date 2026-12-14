# Spike: the probe addon

`AzTw_Probe` is a **throwaway** addon used in milestone M0 to answer, in the real WoW Forever client, what the design
cannot answer offline: which threat data the client gives an addon, in which contexts, and at which cost. The checks
P1–P12, with their exact calls, contexts, recorded fields and the consequence of each verdict, are specified in
[SPEC-08 §1](../specs/SPEC-08-quality-probe-release.md#1-probe-m0) (in Italian); the steps are in
[M0-probe.md](../roadmap/M0-probe.md). **P13** (enemy nameplates out of combat) was added later for the pre-aggro count
of [M13](../roadmap/M13-pre-aggro.md) ([SPEC-08 P13](../specs/SPEC-08-quality-probe-release.md#p13--targhe-nemiche-fuori-dal-combattimento)),
**P14** (enemy nameplates and the game's plate frames) for *Plateswarden* of [M14](../roadmap/M14-nameplates.md)
([SPEC-08 P14](../specs/SPEC-08-quality-probe-release.md#p14--targhe-dei-nemici-unità-segreti-e-riquadri-del-gioco)),
**P15** (known spells and cooldowns) for the class-aware advice of [M16](../roadmap/M16-class-advice.md)
([SPEC-08 P15](../specs/SPEC-08-quality-probe-release.md#p15--incantesimi-conosciuti-e-cooldown)), **P16** (enemy
casts, group ranges, enemy auras and creature types) for the tactical advice of [M17](../roadmap/M17-tactical-advice.md)
([SPEC-08 P16](../specs/SPEC-08-quality-probe-release.md#p16--lanci-portate-aure-e-tipi-di-creatura)), **P17** (the
mob's identity on the enemy nameplates) for the call icons of [M18](../roadmap/M18-call-icons.md)
([SPEC-08 P17](../specs/SPEC-08-quality-probe-release.md#p17--lidentità-del-mob-sulle-targhe)), **P18** (the
languages and fonts of the client) for the interface translations of [M19](../roadmap/M19-translations.md)
([SPEC-08 P18](../specs/SPEC-08-quality-probe-release.md#p18--lingue-e-font-del-client)), **P19** (the game's range
answers on the enemy nameplates) for the distance bands of [M21](../roadmap/M21-vigilwarden-proximity.md)
([SPEC-08 P19](../specs/SPEC-08-quality-probe-release.md#p19--domande-di-portata-sulle-targhe-nemiche)), and **P20** (the
enemy plates behind the camera, the range answers and positions of group members, the group frames) for the hint and the
group bands of [M22](../roadmap/M22-vigilwarden-direction-and-group.md)
([SPEC-08 P20](../specs/SPEC-08-quality-probe-release.md#p20--la-posizione-delle-targhe-sullo-schermo-e-le-portate-sugli-amici)).

> **Status: P1–P12 written (M0.6).** The probe installs and loads, lists P1–P12, stores notes and exports; P1–P4
> (client, threat functions, secret values, the tank and DPS trial), P5, P6, P9 (units and mobs, threat events, GUIDs
> and roles), P7, P8 (combat events, the damage meter) and P10–P12 (cost of sampling, restrictions, reload and
> logout) work, with `/atwp ctx`, `/atwp watch` and `/atwp perf`. **P13 written (M13.2)**: enemy nameplates out of
> combat, for the pre-aggro count ([P13](#p13-m132)). **P14 written (M14.2)**: enemy nameplates, their secrets and the
> game's plate frames, with the only command of the probe that writes to a game frame, the alpha trial
> ([P14](#p14-m142)). **P15 written (M16.2)**: the spells your character knows and their cooldowns, with the swirl
> drawn on an icon of the probe's own ([P15](#p15-m162)). **P16 written (M17.2)**: enemy casts and whether they can be
> interrupted, the range of your group members, enemy auras and creature types ([P16](#p16-m172)). **P17 written
> (M18.2)**: whether the game gives the identity of the enemy plates in a fight, and which call icon each mob would get
> ([P17](#p17-m182)). **P18 written (M19.3)**: which languages and fonts your client has, and how each script of the
> translations looks, in a window of test texts you look at ([P18](#p18-m193)). **P19 written (M21.2)**: whether the
> game says *in range* or *out of range* about an enemy plate, with a trial in combat that you start yourself
> ([P19](#p19-m212)); to run on `v0.23.0`. **P20 written (M22.2)**: whether the game says that an enemy plate is behind
> the camera, what it answers about the range and the position of your group members, and which group frames can be read
> ([P20](#p20-m222)); to run on `v0.23.0`. Nothing has been verified in the real client yet.

## What the probe is

- It lives in `tools/probe/AzTw_Probe/` (TOC `## Interface: 16001`) and is **never distributed**: it is not part of any
  package or release, and `.pkgmeta` never includes it.
- Every game API call is wrapped in `pcall`; an error is a result, not a crash.
- Every returned value is tested with `issecretvalue` before anything else. A secret value is recorded only as
  `secret`: never compared, formatted, printed or saved. The probe never tries to work around secrecy.
- No player, guild or character name is ever printed or stored, and no player GUID: players become `<player n>`, mobs
  `<mob n>` (plus the GUID type and the creature id, which are not personal data). Unit tokens such as `party2` are kept.
- No network, no addon messages, nothing sent to chat channels, no CVar or game setting changed.
- It never changes a frame of the game, with one exception you start yourself: the P14 trial
  (`/atwp run P14 hide`) makes the game's enemy nameplates transparent for 60 s and then gives them back
  ([P14](#p14-m142)). P15 never casts a spell or uses an action: you use the abilities yourself when the guide asks;
  its swirl trial (`/atwp run P15 draw`) draws on an icon that belongs to the probe, not to the game. P16 only reads:
  it never asks where an enemy is, and of the distance to a group member it keeps only whether the game answered.
  P17 only reads too: the identity of a mob (its GUID) stays in the probe's memory and is never saved or shown; what
  you send back is the npc number and the icon. P18 only reads as well: it draws its test texts on font strings and in a
  window of its own, and never changes the game's fonts or your language. P19 only asks questions the game answers
  with yes or no: it never learns or saves how far a mob is, never uses an item or a spell and never takes a target. The
  questions that could raise a *blocked action* window are asked out of combat only, or in the 10-second trial you
  start (`/atwp run P19 combat`). P20 only asks as well: it never asks where a nameplate is on the screen, and where a
  player is only for the members of your group; of that it keeps whether the game answered, never the place or a
  distance. Its questions that could raise a *blocked action* window follow the same rule (`/atwp run P20 combat`).
- Results are saved in `AzTw_ProbeDB` as `{id, verdict, details, build, context, time}` (verdict: `supported`,
  `partial`, `not supported` or `todo`), plus one log per check. `context` is the stamp of SPEC-08 §1.2.
- Error texts and notes are scrubbed of GUIDs and of the names the probe has seen through a unit token (you, your
  group, your targets, nameplates; also guild and realm). It cannot recognise any other name: never type one in a note.

## Install

1. Copy `tools/local.example.ini` to `tools/local.ini` (git-ignored) and set `addons` to the
   `<WoW folder>/_forever_/Interface/AddOns` folder of your installation.
2. Run:

   ```bash
   python -I -X utf8 tools/install_probe.py
   ```

   It copies `tools/probe/AzTw_Probe/` into that folder and nothing else.
3. In game, `/reload` (restart the client the first time, so that it sees the new folder). The chat shows
   "AzTw Probe: loaded", and `/atwp` lists P1–P20. If it does not load, enable "Load out of date AddOns" and send the
   exact error.

Run the installer again after every update of the probe, then `/reload`. The results in `AzTw_ProbeDB` survive the
update. To remove the probe after M0, delete the `AzTw_Probe` folder from the AddOns folder.

## Commands

All these commands exist (M0.4 and M0.5 add none: P5–P9 read through `/atwp watch`, `/atwp run` and, for the taunt of
P7, `/atwp note P7 taunt`).

| Command | Step | What it does |
|---|---|---|
| `/atwp` or `/atwp list` | M0.2 | Lists P1–P20 with a short description and the last verdict |
| `/atwp run <id>` | M0.2 | Runs one check now, for example `/atwp run P2`; checks that need a fight start their readings by themselves while active |
| `/atwp export` | M0.2 | Opens a movable frame with all results and logs as plain text, already selected: press Ctrl+C and paste it back |
| `/atwp note <id> <text>` | M0.2 | Stores a free-text observation, for example `/atwp note P4 melee`; never write player or guild names in it |
| `/atwp reset` | M0.2 | Clears the stored results and logs and stops a `/atwp perf` run; a running P14 trial is ended first (the plates come back), and so is a P15 swirl trial; an armed P12 buffer is kept (do not reset in the middle of a P12 trial) |
| `/atwp help` | M0.2 | Prints the commands your version has |
| `/atwp ctx <label>` | M0.3 | Labels the current context (`solo`, `party`, `dungeon`, `raid`, `bg`…); every reading also carries the context the probe detects by itself. `/atwp ctx` alone prints the current stamp, `/atwp ctx clear` removes the label |
| `/atwp watch on\|off` | M0.3 | Automatic readings in combat (at combat start, every second, at encounter start, at combat end and 2 s later): used by P3–P7 and P9; out of combat it also turns on the nameplate readings of P13, in and out of combat those of P14, and the range, aura and creature type readings of P16 (auras only in a fight), the identity readings of P17, the range readings of P19 and the camera and group readings of P20. It stays on across `/reload` until `/atwp watch off` |
| `/atwp run P14 hide` / `/atwp run P14 stop` | M14.2 | Starts the P14 alpha trial (the game's enemy nameplates transparent for 60 s, then given back by themselves) / ends it earlier ([P14](#p14-m142)) |
| `/atwp run P15 watch` / `/atwp run P15 draw` | M16.2 | Reads your tools once a second for 20 s (use one of them meanwhile) / shows for 30 s an icon of the probe with the game's cooldown swirl of one tool you know, to compare with your action bar ([P15](#p15-m162)) |
| `/atwp show P18` | M19.3 | Opens the P18 window of test texts, one line per script, to look at and note ([P18](#p18-m193)) |
| `/atwp run P19 combat` / `/atwp run P19 interact` | M21.2 | In a fight: asks for 10 s one spell, one item and one interaction question per enemy plate and counts the blocked actions / out of combat: for 2 minutes says in chat when an interaction answer about your target changes ([P19](#p19-m212)) |
| `/atwp run P20 behind` / `target` / `frames` / `combat` | M22.2 | For 2 minutes, how many enemy plates are behind the camera, at every change / for 2 minutes, out of combat, what the range answers say about the group member you target / once, out of combat, which group frames can be read / in a fight, the 10-second trial of P19 on your group members ([P20](#p20-m222)) |
| `/atwp perf [hz] [units] [mobs]` | M0.6 | P10: times the threat reading at 2, 5 and 10 Hz with 5, 10 and 40 units on 1 mob (or the given rate, units and mobs), 30 seconds each; it stops by itself. `/atwp perf stop` stops it earlier |

Later steps may add commands; the usage line printed by `/atwp help` (and by any unknown command) always lists the
ones your version has.

## What each step adds

| Step | Checks | File |
|---|---|---|
| M0.2 | skeleton, registry, export, name scrubbing, install script | `AzTw_Probe.lua` |
| M0.3 | P1–P4 | `Checks_ThreatAPI.lua` |
| M0.4 | P5, P6, P9 | `Checks_Units.lua` |
| M0.5 | P7, P8 | `Checks_Events.lua` |
| M0.6 | P10–P12 | `Checks_Cost.lua` |
| M13.2 | P13 | `Checks_PreAggro.lua` |
| M14.2 | P14 | `Checks_Plates.lua` |
| M16.2 | P15 | `Checks_Spells.lua` |
| M17.2 | P16 | `Checks_Tactics.lua` |
| M18.2 | P17 | `Checks_Identity.lua` |
| M19.3 | P18 | `Checks_Languages.lua` |
| M21.2 | P19 | `Checks_Ranges.lua` |
| M22.2 | P20 | `Checks_Group.lua` |

## P1–P4 (M0.3)

Each `/atwp run <id>` prints one line: the check, the **proposed** verdict in brackets and its details. The verdict
follows the criteria of SPEC-08 §1; when the evidence is not complete yet it stays `todo` and the details say what is
missing. M0.7 decides the final verdicts from the export, so keep playing the contexts even after a `supported`.

| Check | What you do | What it records |
|---|---|---|
| P1 | Once per client build, after the login: `/atwp run P1` | The six values of `GetBuildInfo`, `WOW_PROJECT_ID` (and every `WOW_PROJECT_*` constant), the client language, `C_Secrets.HasSecretRestrictions()`, `C_CombatLog.IsCombatLogRestricted()` and a census of the APIs P2–P12 use (present or absent) |
| P2 | `/atwp run P2` with no target, a friendly target, a hostile mob not engaged, during a fight and on the corpse. After the first run of the session it also reads by itself every 0.5 s while you are in combat | The case it recognised (a no target, b friendly, c not engaged, d in combat with you, e in combat with someone else, f dead mob); for each of the four threat functions, called with the mob's token and with its GUID, how many values came back and the kind of each (`nil`, `secret`, boolean, number with its value); the threat colours and whether the native threat warning is on |
| P3 | `/atwp watch on` once, `/atwp ctx <label>` when you enter a context, then play; `/atwp run P3` at the end | For you, every group member and `targettarget` on the same hostile mob: the `C_Secrets.ShouldUnitThreat…BeSecret` predictions and whether they were right, which values and which state came back secret, per context. P3b: the first time a value is secret in a context, the probe passes it to a hidden bar and a hidden text and records only whether the client accepted it |
| P4 | In a party with a tank, on one mob with many hit points: the tank builds threat for about 10 s, you write `/atwp note P4 melee` and deal damage until you take the aggro. Three times in melee, three at range (`/atwp note P4 ranged`); then `/atwp run P4` | Each note arms one trial: 10 samples a second of your threat and the tank's, and when the aggro changes the 3 s before and 1 s after, with the highest raw and scaled percentages before the change |

What to expect and what to send back:

- The proposed verdicts: P1 `supported` when the client is build `1.60.1` (70170 or later) with interface 16001; P2
  `supported` when the five cases a–d and f were seen and nothing was missing, out of range or only reachable with the
  GUID; P3 `not supported` when, in a party, dungeon or raid fight, both your values and your state were secret,
  `partial` when something was secret, `supported` only after fights solo, in a party, in a dungeon and in a raid with
  nothing secret; P4 `supported` when the aggro changed at about 110 % raw in melee and 130 % at range, with the
  scaled percentage at about 100 just before.
- If P3 shows the values secret in a party, P4 cannot measure anything there: repeat it in `solo-combat` with a pet or a
  companion as the tank (the probe uses `pet` when you have no group), or leave it without a verdict.
- `/atwp export` contains the per-case counters of P2, the per-context counters of P3, the P4 trials and the logs of
  every reading; send the whole text. A secret value appears only as `S` (or `secret`), never as a number.

## P5, P6 and P9 (M0.4)

The three checks read by themselves while `/atwp watch on` is set: keep it on for every fight in a party, a dungeon
and a raid, and label the context with `/atwp ctx <label>` when you enter it. `/atwp run P5`, `/atwp run P6` and
`/atwp run P9` print the proposed verdict; like P1–P4 it stays `todo` while the evidence is incomplete.

| Check | What you do | What it records |
|---|---|---|
| P5 | In a party or a dungeon, pull 3 or more mobs, at least one that nobody targets; once with the enemy nameplates shown and once hidden (the game's key; the probe never changes a setting). Then `/atwp run P5` | Every second in combat (every third second in a raid): which hostile mobs `target`, `focus`, `mouseover`, `targettarget`, `pettarget`, `boss1–5`, the members' targets and `nameplate1–40` reach (one mob counted once, by GUID in memory), and for each mob token kind × unit kind (you, your pet, the party or raid members) how many readings came back with a number, only a state, secret, `nil` or an error. Per fight: the mobs nobody targets and those seen only on a nameplate, and whether they answered; for mobs no token reaches any more, whether `UnitTokenFromGUID` gives them one; whether the target can be compared with the other tokens (`C_Secrets.CanCompareUnitTokens`); the nameplate events and the time a sweep takes |
| P6 | At least three fights in a party and three in a dungeon, keeping a hostile mob targeted; then `/atwp run P6` | Per context, how many `UNIT_THREAT_LIST_UPDATE` and `UNIT_THREAT_SITUATION_UPDATE` arrived, the kind of unit in their payload (`target`, `nameplate`, `player`, `party`…, or `secret`), the average and the peak per second. In combat the probe also samples the threat on your target ten times a second (you, your pet and up to four members) and measures the delay from a change it sees to the next event (negative when the event came first), the changes with no event within 1 s and the events with no change. The first 20 events of each fight are in the log |
| P9 | `/atwp run P9` when you enter a dungeon (a group from the finder and, if you can, one made by hand) and a raid, again after a pull and after a boss | For every unit (you, the members, target, focus, `targettarget`, nameplates, bosses): whether `UnitGUID` is readable, secret or `nil`, and whether `C_Secrets.ShouldUnitIdentityBeSecret` predicted it; GUID types and creature ids (never a player GUID); whether `UnitTokenFromGUID` leads back to the same GUID; the roles (`TANK`, `HEALER`, `DAMAGER`, `NONE` or secret); whether the target can be compared with each member's target. While watching, it also checks that the target, the focus, the bosses and the nameplates keep the same mob GUID until the token changes, and logs any mob whose GUID changed. `/atwp run P9` also prints the **shape of the character's name** (WoW Forever has surnames, [SPEC-09 Q111](../specs/SPEC-09-risks-open-questions.md)): for you and `party1`, what `UnitName`, `UnitNameUnmodified` and `UnitFullName` answer as number of words, signs between them and whether the realm is there, never a letter of the name. Send those `P9 name shape` lines (or the export) |

What to expect and what to send back:

- The proposed verdicts: P5 `supported` when you and the members answered on the target, the nameplates and the
  members' targets (and the bosses, if any), and a mob seen only on a nameplate answered too; `partial` when some of
  those never answered; `not supported` when only you on your target answered. P6 `supported` after three fights in a
  party or a dungeon when both events arrived, also for mobs, with a median delay of 200 ms or less and few changes
  without an event; `partial` when they are rare, late or only for you; `not supported` when none arrived or their
  payload was always secret. P9 `supported` when GUIDs and roles were readable in a dungeon and no mob GUID changed;
  `partial` when player GUIDs or roles were secret, or roles were always `NONE`; `not supported` when mob GUIDs were
  secret or changed.
- P5 counts a secret answer as an answer and says how many there were: whether they are usable is P3's question. If
  the threat values are secret, P6 cannot measure the delay and stays `todo`; it still counts the events.
- `/atwp export` adds the P5 matrix per context, the P6 counters per context and the P9 counters per context, plus
  the logs `P5`, `P6` and `P9`.

## P7 and P8 (M0.5)

P7 counts the unit events only while `/atwp watch on` is set; its combat log part and P8 work by themselves. Keep the
watch on in a party, a dungeon (with a boss) and, if you can, a raid; `/atwp run P7` and `/atwp run P8` print the
proposed verdict, `todo` while the evidence is incomplete.

| Check | What you do | What it records |
|---|---|---|
| P7 | Nothing at login. In a party and in a dungeon, the tank uses a taunt at least once and, right after it, you write `/atwp note P7 taunt`; fight a boss in the dungeon; let a few mobs die. Then `/atwp run P7` | **Combat log**: at login the probe tries to register `COMBAT_LOG_EVENT_UNFILTERED`, `COMBAT_LOG_EVENT` and `COMBAT_LOG_EVENT_INTERNAL_UNFILTERED` on a frame of its own: whether the client accepted each one, and any blocked or forbidden action that followed (the game may show its "blocked" message once: that is the answer, not a fault). How many events arrived, with the number and the kind of their arguments (never their content), and what the readers found at run time returned (`CombatLogGetCurrentEventInfo`, `C_CombatLogInternal.GetCurrentEventInfo`, `C_CombatLogSecure.GetCurrentEventInfo`: only the kinds), called on the first events and once per fight; `C_CombatLog.IsCombatLogRestricted()`. **Unit events** (watch on): whether `UnitAffectingCombat` agrees with `PLAYER_REGEN_DISABLED`/`ENABLED` at once or how late; `UNIT_TARGET` per kind of unit and what the mob targets after it (you, the group, another player, an NPC, nothing); `PLAYER_TARGET_CHANGED`; encounters (id, difficulty, size, result, never the name); deaths of members and mobs and which source saw each one first (`UNIT_HEALTH`, `UNIT_FLAGS`, `UNIT_DIED`, `PARTY_KILL`, `PLAYER_DEAD`, a check every second), with whether `UnitHealth` and `UnitHealthMax` were readable or secret; the spells cast by you, your pet and the members (spell id, or `secret`) and, when the caster had a hostile target, whether that mob turned to the caster within 0.5 s. Your note logs the group's casts of the last 10 s with their result, so the taunt's spell id can be read |
| P8 | Fight alone (a few mobs) and in a dungeon; the probe reads by itself 2 s after every fight. Then `/atwp run P8` | Whether `C_DamageMeter.IsDamageMeterAvailable()` says yes (and the reason when it says no); the names and values of `Enum.DamageMeterSessionType` and `Enum.DamageMeterType` (a type named like "threat" is flagged at the top of the verdict); the sessions of `GetAvailableCombatSessions` and the durations of `GetSessionDurationSeconds` against the length of the fight measured by the probe; for every session type and meter type, the kind of every field of every source (never its name or GUID), how many sources are you, how many have a death time; the three damage meter events and how long after the start or the end of the fight they came |

What to expect and what to send back:

- The proposed verdicts: P7 `partial` (the expected case) when the combat log gave nothing readable and the unit
  events worked (`UNIT_TARGET` on mobs, readable spell ids, the combat start, a death, a boss in a dungeon and a taunt
  followed by a turn of the mob), `supported` when, in addition, a reader returned readable values; `not supported`
  when `UNIT_TARGET` never came for a mob (or always secret), the group's spell ids were secret in instances, or
  `UnitAffectingCombat` never agreed with the combat events. P8 `not supported` when the damage meter is missing or
  not available (the reason is saved), `partial` when fields were secret in instances, a group showed only your own
  data, death times were secret or the durations were more than 1 s off the fights, `supported` after a fight alone
  and one in a dungeon with everything readable and aligned.
- P7 never treats a taunt as identified by itself: M0.7 reads the spell ids followed by a turn of the mob, and your
  notes, to decide which ones are taunts.
- `/atwp export` adds the combat log registration and counters, the P7 counters per context (combat start, targets,
  casts per spell id, deaths), the encounters, and the P8 counters per context (availability, durations and their
  differences from the fights, the fields per session, the events), plus the logs `P7` and `P8`.

## P10, P11 and P12 (M0.6)

| Check | What you do | What it records |
|---|---|---|
| P10 | In a raid, in a fight (best); otherwise anywhere, in and out of combat. Keep a hostile mob targeted, `/atwp watch off`, then `/atwp perf` and play normally for about 5 minutes. For one configuration only: `/atwp perf 5 40` (rate, units); a third number reads several mobs (`/atwp perf 5 40 8`). `/atwp run P10` only summarises | For each configuration (rate × units × mobs, 30 s): milliseconds per tick (median, 95th percentile, maximum, from `debugprofilestop`) and per second; kilobytes of compact samples per minute (retained: measured with the samples and without them; gross: before the cleanup, so it includes temporary garbage), for the addon and for the whole Lua memory; FPS before and during; how many readings gave a number, `nil`, a secret or an error; whether it was a `raid fight` (40 different units were there) or `simulated` (the available units read again and again) |
| P11 | The log is always on from the login. In **each** context (solo in a fight, party, dungeon, raid and, if you like, battleground), during a fight with a hostile mob targeted and not during a boss: `/atwp run P11`, wait 15 s | Per context: `ADDON_ACTION_BLOCKED` and `ADDON_ACTION_FORBIDDEN` (function, and whether the probe was blamed), restriction state changes and the restrictions active, the combat lockdown, every failed game call of the probe (counts and scrubbed texts). `/atwp run P11` adds 1000 threat readings in one frame (how many answered, `nil`, secret or errored, and whether the answers changed), registers and unregisters the two threat events, and starts a ticker of 10 ticks to see that it keeps running in combat |
| P12 | Alone: `/atwp run P12` (arms a buffer), pull a mob, `/reload` in the middle of the fight, wait 10 s, `/atwp run P12`. Then again for the logout: `/atwp run P12`, pull a mob and log out in the fight (or, if the client does not allow it, right after), log in, wait 10 s, `/atwp run P12` | One compact sample a second in combat in the saved variables, with a final stamp at logout; at the next load: samples found against samples written, whether the final stamp is there, the time since the last sample, combat state and lockdown right after, whether `PLAYER_REGEN_DISABLED` came again, and when the threat on the target answered again |

What to expect:

- A `/atwp perf` run is silent while it measures, prints one line per configuration and ends with the P10 verdict. At
  the end of each configuration there is a short stutter: the probe cleans up the Lua memory to measure it. Nothing
  keeps running afterwards, and a `/reload` cancels the run. The samples themselves are not saved, only the figures.
- The proposed P10 verdict: `supported` when 40 units at 5 Hz stay within the proposed budget (at most 1 ms per tick
  at the 95th percentile and 5 ms per second), `partial` when only fewer units or 2 Hz do, `not supported` when even 5
  units at 2 Hz do not. A `raid fight` result is preferred to a `simulated` one.
- The proposed P11 verdict: `supported` when the bursts answered in a fight alone, in a party, in a dungeon and in a
  raid, with nothing blocked and no limit; `partial` when something was secret or `nil` under a restriction, or the
  ticker or the event registration failed; `not supported` when a threat call or the registration of a threat event was
  blocked or errored where it matters. Blocked actions of other addons, and the refusal of the combat log (P7), are
  counted but do not change it.
- P12: the first `/atwp run P12` arms, the one after the reload reports, the next one arms again. If the run after a
  reload says it armed a **new** buffer, the reload did not save the old one: write `/atwp note P12 lost`. The proposed
  verdict is `supported` after a reload in a fight and a logout with everything found, `partial` when samples or the
  final stamp were missing or the fight was not readable after.

**Numbers to send back.** The whole `/atwp export`. It contains, for P10, one line per configuration (above all
`5Hz x 40 units` and `2Hz x 5 units`: p95 and ms per second, retained KB per minute, FPS before and during, `raid fight`
or `simulated`); for P11 the counters per context, the bursts, tickers and error texts; for P12 each trial with the
samples found, the final stamp and the readings after the load. Say also how many players were in the raid, whether the
watch was on, and anything you saw on screen (a "blocked" message, a freeze).

## P13 (M13.2)

P13 answers one question for the pre-aggro count of [M13](../roadmap/M13-pre-aggro.md): **before a pull**, do the
enemy nameplates answer, and can an addon tell which ones are hostile, attackable and not yet in combat? The count
itself and its rules are in [SPEC-07 §9](../specs/SPEC-07-multi-target-heatmap-profiles.md#9-pre-aggro-m13) (Italian).
The probe never asks where a mob is or how far it is, and never changes a setting: it only **reads** whether the
enemy nameplates are shown. You turn them on and off yourself with the game's key.

| Check | What you do | What it records |
|---|---|---|
| P13 | `/atwp watch on`. With the **enemy nameplates shown**, walk up to groups of mobs and stop before the pull, for a few seconds; `/atwp run P13`. Then pull. Then the same with the **enemy nameplates hidden** (the game's key) and back on. Do it alone in the open world (near hostile and neutral mobs and, if it happens, players of the other faction), in a party in the open world, in a dungeon before trash packs and before a boss, and, if you can, in a raid | From the login: per context, the nameplate events (`NAME_PLATE_UNIT_ADDED`, `_REMOVED`, `UNIT_FLAGS` on a nameplate) and the kind of their payload. With the watch on and out of combat, every nameplate when it appears, at `UNIT_FLAGS` and then once a second: the kind of answer of the nine questions (exists, player, player-controlled, attackable, reaction, dead, tapped by someone else, in combat, classification), the reaction number only when readable, and what the pre-aggro count would make of it (counted, excluded and why, unknown and why); on the side, only whether `GetUnitSpeed` answers and is above zero (never the speed). At a pull, for 5 s: which of the plates counted a moment before enter combat, after how long, and whether `UNIT_FLAGS` came first. Every second and after `CVAR_UPDATE`: whether the enemy nameplates setting reads *on* or *off*, and the plates seen before and after it changes. `/atwp run P13` also reads every nameplate token at once, even with the watch off |

What to expect and what to send back:

- The proposed verdict: `supported` when, alone, in a party and in a dungeon, the nameplates arrived with their event out
  of combat and the questions *attackable*, *reaction* and *in combat* were always readable on the plates of mobs, and the
  setting answered; the details still say if a pull or a run with the nameplates hidden is missing. `partial` when they
  were readable only in some contexts or not always, or the setting never answered; `not supported` when no event came
  out of combat, or one of those three questions was never readable in a dungeon (or anywhere you went). It stays
  `todo` until you have been alone, in a party and in a dungeon.
- The probe needs the game's nameplates: with the enemy nameplates hidden it sees nothing, and that is the point of the
  run with them hidden (it shows whether the setting can be read).
- `/atwp export` adds, per context, the events, the kinds of every answer, the outcomes, the reactions, the
  classifications, the speed kinds, the setting with its changes, and the pulls; the log `P13` has one line for the
  first reading of each mob and for every change of its outcome (mobs as `<mob n>` with GUID type and creature id).
  Send the whole text, and say whether you pressed the nameplates key and when.

## P14 (M14.2)

P14 answers the questions of *Plateswarden*, Threatwarden's own enemy nameplates of
[M14](../roadmap/M14-nameplates.md): which answers of the enemy nameplates an addon can read and which are secret, in
and out of combat, and whether the game's plate can be made transparent and kept so without trouble. The plate itself
and its rules are in [SPEC-10](../specs/SPEC-10-nameplates.md) (Italian). Everything P14 reads is read only, and it
never reads or changes a setting. The **trial** is the only command of the probe that writes to a frame of the game:
it does exactly what Plateswarden will do (`SetAlpha(0)` on the `UnitFrame` of the enemy plates, two hooks that keep
it so, `SetAlpha(1)` at the end) and nothing else: it never moves, re-parents, hides or shows a frame.

| Check | What you do | What it records |
|---|---|---|
| P14 | `/atwp watch on`. With the **enemy nameplates shown**, walk near hostile, neutral and tapped mobs (an elite or a rare, players of the other faction if it happens), `/atwp run P14`, then pull. Then, with the **taint log on**, `/atwp run P14 hide`: the game's enemy plates become transparent for 60 s. During that minute click two or three hidden plates (each should select its mob), pull with the trial running, and look whether any game plate shows up. The trial ends by itself; `/atwp run P14 stop` ends it earlier. Do it alone in the open world, in a party, in a dungeon on trash and before and during a boss, and, if you can, in a raid | From the login: per context, the plate events, the forbidden plate events (only counted), whether each new plate has its frame and `UnitFrame`, and whether a new target has a plate frame. With the watch on, in and out of combat, every nameplate when it appears and once a second: the kind of answer of the eight questions that decide which plates Plateswarden draws (exists, the player itself, widgets only, a game object, a player, player-controlled, attackable, reaction) and the kind of unit they make; the kind of answer of each part of the plate (tapped, classification, boss, level, name, GUID, health, maximum health, raid marker, in combat, cast and channel with their *not interruptible* answer and duration), with the value only for the reaction, the classification, the boss answer, a level of `-1` and the marker; the five secret predictions; whether the game gives the plate's frame and its `UnitFrame`, and whether they are protected or forbidden, in and out of the combat lockdown. During the trial: the plates hidden, each call that worked or failed, a blocked action blaming the probe, how often the game put the alpha back (and how often in 10 s for one plate), plates reused from the game's pool that arrived hidden, and whether a click on a hidden plate selected its mob |

**The game's taint log, turned on by you.** The probe never turns it on (it would mean changing a setting). Before the
trial, type in the chat:

```text
/console taintLog 1
```

Play the trial and the pulls, then `/reload` (or log out) so that the file is complete, and turn it off again, because
the setting stays on across sessions:

```text
/console taintLog 0
```

The file is `<WoW folder>/_forever_/Logs/taint.log`. Search it for `AzTw_Probe`:

- nothing found: `/atwp note P14 taint none`;
- lines that name `AzTw_Probe`: `/atwp note P14 taint seen`, and send those lines (only those) with the export; remove
  any player name from them first.

If a click on a hidden plate did not select its mob, write `/atwp note P14 click no` (the probe also counts the
targets that sat on a hidden plate). Do not use another nameplate addon (Plater, ThreatPlates, TidyPlates, Kui
Nameplates, NeatPlates, ElvUI's plates) during P14: disable it for these sessions.

What to expect and what to send back:

- The proposed verdict: `supported` when, alone, in a party and in a dungeon, *attackable* and *reaction* were always
  readable on the plates of mobs, every enemy plate had its frame, the trial hid the plates in and out of combat with
  no blocked action, the game did not keep putting them back, a click on a hidden plate selected its mob and the taint
  log was clean. `partial` when some answers were secret in some context, some enemy plate had no frame, the trial was
  blocked only in combat, a few plates leaked (shown again more than 5 times in 10 s), or a click did not select.
  `not supported` when no enemy plate frame was ever found, the trial was blocked out of combat, the taint log names
  the probe, half or more of the hidden plates leaked, or *attackable* and *reaction* were never readable. It stays
  `todo` until you have read plates alone, in a party and in a dungeon, run the trial in the open world and in a
  dungeon with a pull in the middle, clicked a hidden plate and noted the taint log.
- During the trial you may briefly see a game plate come back and vanish again: the probe counts that. If game plates
  **stay** visible, write `/atwp note P14` with what you saw (never a player name).
- `/atwp export` adds, per context, the kinds of unit, the kinds of every answer per kind of unit, the predictions,
  the classification with the boss answer and the instance type, the frames, the plate size, the targets, the trial's
  counters and blocked actions, and one line per trial; the log `P14` has one line for the first reading of each mob,
  for every change of its kind and for each trial (mobs as `<mob n>`). Send the whole text and the taint lines, if any.

## P15 (M16.2)

P15 answers the questions of the class-aware advice of [M16](../roadmap/M16-class-advice.md): which spells of the
ability table exist on Forever and with which name, whether an addon can tell which ones **your character** knows (and
which call is right for a lower rank of a known spell), and whether their cooldowns can be read, in and out of combat
and in instances, or only drawn by the game. The table and its rules are in
[SPEC-04 §9](../specs/SPEC-04-alerts-coach.md#9-consigli-per-classe-gli-strumenti-di-threat-m16) (Italian). The probe
**never casts** anything: the abilities are used by you. Play it on **at least one character per role** (a tank, a
damage dealer, a healer) and, if you can, one character of each class that has a row: Warrior, Druid, Rogue, Priest,
Hunter, Paladin, Shaman (Mage and Warlock have no row; P15 says so and reads only the table). Use characters that
have learned their tools (Taunt for a warrior, Feint for a rogue, Fade for a priest and so on).

| Check | What you do | What it records |
|---|---|---|
| P15 | Out of combat: `/atwp run P15`. In a fight: `/atwp run P15 watch`, then **use** one tool of your class from the table (for example Taunt, Feint, Fade, Feign Death, Cower) so that it goes on cooldown, and keep fighting a few seconds. A warrior or a druid, once: stand in the **wrong** stance or form (a warrior in Berserker Stance, a druid in caster form) and `/atwp run P15`. Then, with a tool still on cooldown: `/atwp run P15 draw` and compare the probe's icon with your action bar for the same ability; write `/atwp note P15 swirl same` (the swirl looks like the bar's), `swirl differs` (it is there but not the same) or `swirl none` (nothing turns). Do it alone, in a party, in a dungeon on trash and during a boss, and, if you can, in a raid | From the login: per context, the six spell events (`SPELLS_CHANGED`, `LEARNED_SPELL_IN_SKILL_LINE`, `SPELL_UPDATE_COOLDOWN`, `SPELL_UPDATE_USABLE`, `UPDATE_SHAPESHIFT_FORM`, `PLAYER_TALENT_UPDATE`) and whether their spell id is one of the table. At each `/atwp run P15`: your class; for **every** spell id of the table, whether it exists and the game's name for it (a spell name is not personal data). For the ids of your class, at each run, once a second during a watch and, after the first run of the session, at each cooldown event (at most once a second): the answer of the five *known* calls (`true`, `false`, `nil`, `secret`, `error` or `missing`), and which of them still says `true` for a lower rank of a rank you know; the icon (only whether it answers); the three secret predictions of the cooldown; the fields of `C_Spell.GetSpellCooldown` with the kind of each (never a value); the cooldown object (`ready`, `not ready` or `secret`); `IsSpellUsable` with your stance or form number; `IsSpellInRange` on your target. During the swirl trial: the tool drawn and whether the game accepted a secret cooldown object |

What to expect and what to send back:

- The proposed verdict: `supported` when, alone, in a party and in a dungeon, the *known* calls answered for your
  tools, their cooldown was readable (or secret but drawn by the game like the action bar's: your note `swirl same`),
  a fight read a tool on cooldown, and every row of the table has a spell that exists. `partial` when the *known*
  calls or the cooldown did not answer in some context, the swirl differs or is not drawn, the game refused a secret
  cooldown object, or a row has no existing spell. `not supported` when no spell of the table exists, or no *known*
  call ever said `true` on a character that has learned a tool of its row. It stays `todo` until you have read
  alone, in a party and in a dungeon, read a tool on cooldown in a fight, and written the swirl note.
- A character that has not learned any tool of its row cannot answer: P15 would say `not supported`. Use characters
  that know their tools, and say in the note which ones they know if you are unsure (`/atwp note P15 knows Taunt`).
- The swirl icon appears above the middle of the screen for 30 s, with a line under it. It is the probe's own: it
  does not change your action bar. A loading screen or `/atwp reset` takes it away.
- `/atwp export` adds the table's spell ids with *exists* and the game's name, and, per context, the events, the class,
  the *known* answers, the lower ranks, the cooldown answers, predictions and fields, the usable, range and icon
  answers, the stance or form numbers and the swirl trials; the log `P15` has one line for the first reading of each
  spell id in each context and for every change. Send the whole text, and say which character (class, role, level)
  you played and which tools it knows.

## P16 (M17.2)

P16 answers the questions of the tactical advice of [M17](../roadmap/M17-tactical-advice.md): whether the casts of
enemy nameplates arrive and say if they **can be interrupted**, whether the game tells an addon that a **group member
is out of range**, whether the **buffs of an enemy** (and their type, such as *Magic*) and your own weakening debuffs on
it can be read, and which **creature type** each enemy is. The rules are in
[SPEC-04 §10](../specs/SPEC-04-alerts-coach.md#10-consigli-tattici-m17) (Italian). The probe **never casts** and never
asks where an enemy is: it only reads, and the abilities are used by you. Keep the **enemy nameplates shown** and
`/atwp watch on` all the time. Play it with **a group that has a tank** (a party, then a dungeon; a raid if you can):
the range part needs other players. For the debuff part, play it at least once with a Warrior, Druid, Warlock or
Hunter and use a weakening ability on the mob (*Demoralizing Shout*, *Thunder Clap*, *Demoralizing Roar*, *Curse of
Weakness*, *Scorpid Sting*).

| Check | What you do | What it records |
|---|---|---|
| P16 | `/atwp watch on` once. In a **dungeon**: before a pull with mobs that cast (casters, healers), `/atwp run P16`, then pull; during the pull, if your character has an interrupt (*Kick*, *Pummel*, *Earth Shock*…), **interrupt** a cast; look at the enemy cast bar: when the game shows it can be interrupted or not (the shield or lock on the bar), say if the probe should agree: `/atwp note P16 lock same` (or `lock differs` if you saw something odd). Out of combat, **walk away from the tank** until the game shows them out of range (their party frame fades), wait 5 s, `/atwp note P16 tank far`, then go back. If you see a mob with a buff (an elite that shields itself, a mob in a frenzy), keep fighting it a few seconds. Do the same in a **party** in the open world (also **outdoors**), and, if you can, in a **raid** | From the login: per context, the cast events of the enemy nameplates (start, stop, interrupted, failed, channel, interruptible or not); at each start, whether the game says the cast can be interrupted (`true`, `false`, `secret` or no answer), never which spell. With the watch on, every 2 s: for each group member, whether `UnitInRange` answers and what (in range, checked), counted apart for the tank, and of `UnitDistanceSquared` only whether it answers (the distance is never kept). In a fight, at most 8 times a second in all: the helpful auras of the enemy plates (how many slots, the names of the fields and the value of the fields that say the type, such as *Magic* or *stealable*; never the aura's name, icon or who cast it) and whether your own weakening debuff is on the mob. Once per enemy plate: its creature type (the game's number and word, such as *7 Humanoid*). Indoors or outdoors. At each `/atwp run P16`: whether every spell identifier of the table exists, with the game's name, and which of your class you know |

What to expect and what to send back:

- The proposed verdict: `supported` when, in a party and in a dungeon, enemy casts were read in a fight, the range,
  the auras and the creature types answered at least once, and you wrote both notes. `partial` when one part never
  answered something readable (for example the range is always secret, or whether a cast can be interrupted is always
  secret). `not supported` when, in a dungeon, a pull after `/atwp run P16` brought no cast of an enemy plate at all.
  It stays `todo` until you have read in a party and in a dungeon, a cast was read in a fight, the range, aura and type
  parts were read, and you wrote `tank far` and the lock note.
- If your first dungeon pull after `/atwp run P16` had no caster, P16 may say `not supported` for a while: the first
  enemy cast that arrives in the dungeon takes it back.
- `tank far` is read at the moment you write it: the probe stores, with the note, what the game said about the tank's
  range then. Write it only when the game itself shows the tank out of range.
- `/atwp export` adds the table's spell ids with *exists*, the game's name and how many *known* calls said yes; per
  context the cast, range, aura and type counters; the creature types seen (number and word); and the **four
  constants** that M17.3 will set from P16 (`TANK_RANGE`, `AURAS`, `CREATURE`, `LOCK_READ`), as the readings so far
  would set them. The log `P16` has one line per plate, member and creature type when its reading changes. Send the
  whole text, and say which characters (class, role) you played.

## P17 (M18.2)

P17 answers the question of the call icons of [M18](../roadmap/M18-call-icons.md): whether the game gives an addon the
**identity of the enemy plates** (the mob's GUID) **in a fight**, in the open world, in a dungeon and in a raid, and
whether two players who run Threatwarden in the same pull would see **the same icon on the same mob**. The rules are in
[SPEC-10 §16](../specs/SPEC-10-nameplates.md#16-le-icone-di-chiamata-m18) (Italian). The probe sends nothing to the
other player: each of you runs it alone, and you compare the two exports afterwards. Keep the **enemy nameplates
shown** and `/atwp watch on` all the time. For the comparison you need **a second player with the probe** in the same
dungeon.

| Check | What you do | What it records |
|---|---|---|
| P17 | `/atwp watch on` once. Fight a few mobs alone in the open world. In a **dungeon**, both players with the probe: in the middle of a pull with three or more mobs, both type `/atwp run P17` (at about the same moment, while all the mobs are still alive); then both type `/atwp note P17 pair A` (B for the next pull, and so on). After the pull, compare the line `run … pair A` of the two exports (the list after the colon): if the two lists are the same, both write `/atwp note P17 pair A same`, otherwise `/atwp note P17 pair A differs`. Do it on three trash pulls and a boss; in a **raid** too, if you can | When an enemy plate appears and every second in a fight (at most 8 readings a second): whether the game gives the mob's identity (readable, nothing, or secret) and whether its own prediction said so; for a readable one its type (*Creature*, *Vehicle*…), its form and the npc number (the same for every copy of a mob: not personal data); whether a plate ever showed another mob without going away. For each pull, how many mobs would prefer each icon. At each `/atwp run P17`: the icon each enemy in the fight would get by the rule of the clash, as pairs *npc number and icon*, such as `1234 2 Wave`. Never the GUID itself |

What to expect and what to send back:

- The proposed verdict: `supported` when the identity was readable on every reading in a dungeon fight (and in the
  other contexts you played), the prediction never disagreed, no plate changed mob, every creature had the known form,
  and a `pair … same` note exists. `partial` when some readings were not readable (for example only in a raid), the
  prediction was wrong, a plate changed mob or a creature had another form. `not supported` when the identity was
  never readable in a dungeon fight, or a pair note says `differs`. It stays `todo` until you have readings in a dungeon
  fight and a `pair … same` note.
- The two lists of a pair can differ for a good reason: if one of you did not see a mob's plate (it was behind you or
  too far), that player's list misses that mob, and one other mob may then have another icon (the rule of the clash,
  SPEC-10 §16.5). Write `differs` anyway, and say in a note what you think happened
  (`/atwp note P17 pair A one plate missing`); M18.R reads the two exports.
- `/atwp export` adds the order of the 12 icons the probe uses (with the two constants of the rule), per context the
  answers, predictions, types and forms, the plates that changed mob, the preferred icons per pull, every run with its
  pairs, and the pair notes. The log `P17` has one line per plate when its reading changes. Send the whole text of
  **both** players, and say which of you is which.

## P18 (M19.3)

P18 answers the questions of the interface translations of [M19](../roadmap/M19-translations.md): which languages your
game client has, which of the game's font files load, and whether each script of the translations **reads right** in
the font the addon would draw it with. The rules are in
[SPEC-08 §11](../specs/SPEC-08-quality-probe-release.md#11-lingue-dellinterfaccia-m19) (Italian). You need **Azeroth
Threatwarden installed** next to the probe (from `v0.19.0`, or this repository's `AzerothThreatwarden` folder): the
probe draws the test texts with its fonts. No fight and no group: alone, out of combat. If you can, do it again on a
client in another language (for example a Russian, Korean or Chinese one, if Forever offers it).

| Check | What you do | What it records |
|---|---|---|
| P18 | `/atwp run P18`, then `/atwp show P18`. A window opens with one line per script: `greek`, `cyrillic`, `vietnamese`, `romanian`, `japanese`, `hans` (simplified Chinese), `hant` (traditional Chinese), `korean`, `thai`, `hebrew`, `arabic`, `hindi`, a `game` line in the game's own font, a `family` line (Latin and Cyrillic in one line) and two narrow boxes (`thai-narrow`, `japanese-narrow`). Look at each one and write what you see: `/atwp note P18 greek ok`, or `boxes` (empty squares instead of letters), `reversed` (a right-to-left text in the wrong order), `apart` (letters that should join are separate, or accents sit on top of each other or in the wrong place), `wrap` (a narrow box breaks in a wrong place or the text runs out of it). Then `/atwp run P18` again | The client's language and the ones it can install; your system's language only as its form and code (for example `ll-UU itIT`); the file names of the game's fonts; the alphabets the game knows; which of 17 game font files and of the addon's 11 fonts load; the width of each test line and the lines of the narrow boxes; whether `string.format` takes positional placeholders; your notes, kept per client language. Never a name of a player, a mob or a realm |

What to expect and what to send back:

- Only the first five lines (Greek, Cyrillic, Vietnamese, Romanian, Japanese) and the Chinese and Korean ones decide
  the verdict. The Japanese line has **kana only** for now: the addon's Japanese font gets its kanji with the Japanese
  translation (M19.6), and P18 should be run again then. Thai, Hebrew, Arabic and Hindi are excluded languages: no font
  of the addon or of an English or Italian client has their letters, so **boxes are expected** there; note them
  anyway. If one of them reads right, say so: the exclusion is reopened (SPEC-09 Q118).
- Chinese and Korean are drawn with the game's font for that alphabet. On a client in another language the file may
  not load: the line then shows the client's own font, with *(… fallback)* on its right, and a note on it does not
  count.
- The proposed verdict: `todo` until the addon's fonts load; `not supported` when a line in an addon font has `boxes` or
  `reversed`; `partial` when one has `apart` or `wrap`, or Chinese or Korean do not load on a client of another
  language; `supported` when the five addon lines are `ok` and Chinese and Korean are `ok` on their own client.
- `/atwp export` adds, per client language, the languages, the fonts, the files that load, the family line, the test
  lines with their widths and the notes. Send the whole text, and say which client language you played on.

## P19 (M21.2)

P19 answers the question of the distance bands of [M21](../roadmap/M21-vigilwarden-proximity.md): whether the game
says *in range* or *out of range* about an **enemy nameplate**, and with which questions: the range of your spells, of
17 known items (you do not need to have them) and two interaction distances. The rules are in
[SPEC-11 §2](../specs/SPEC-11-vigilwarden.md#2-la-fascia-di-distanza-core-206-m21) (Italian). Run it on
**`v0.23.0`**, with the **enemy nameplates shown** and `/atwp watch on`, on a character with a **harmful spell that has a
range** (a Mage, Priest, Warlock, Hunter, Shaman or Druid, for example). The probe never learns how far a mob is: the
game answers only yes or no, and only the kinds of the answers are counted.

| Part | What you do | What it records |
|---|---|---|
| *ranges* | `/atwp watch on` once. **Alone in the open world**, out of combat, near a few hostile mobs and a neutral one: stand still a few seconds, walk around them without pulling, `/atwp run P19`. The same in a **dungeon** before two or three pulls, and in a **raid** if you can. Change a talent or learn a spell in between, if it happens | At most once a second for each plate and for 8 plates a second in all: the kind of each answer (`true`, `false`, `nil`, `secret`, `error`, `missing`), apart for hostile mobs, neutral mobs and enemy players, and by the range of the question. For the items, apart when the client already had the item's data and when it had not; which items exist. How your spell book reads, and whether a spell's range changed. In a fight only the spells are asked |
| *combat* | A trial you choose to do, once alone and once in a dungeon. **Pull first**: a hostile mob, and a neutral one if you can; during the fight type `/atwp run P19 combat` (put it in a macro: it is quicker), and keep fighting for 10 s. It stops by itself. The game **may** open a window that says the probe was blocked from an action and offers to disable it: choose **Ignore**. Then write `/atwp note P19 popup seen` if such a window (or a red *action blocked* line) appeared, or `/atwp note P19 popup none` | One spell, one item and one interaction question per enemy plate, one every 0.2 s: the answers, and the blocked actions that name the probe, apart for hostile and neutral mobs and for each kind of question |
| *interact* | Out of combat: target a **neutral** mob (it does not attack) from about 40 yards away, `/atwp run P19 interact`, and **walk**, do not run, towards it. When the chat says `index 4 false -> true`, stop and judge by eye how many yards away it is: `/atwp note P19 interact 4 28`. Go on until `index 3` changes: `/atwp note P19 interact 3 8`. Repeat twice; with a Tauren or an Undead too, if you have one | The answers about your target, your race (the game's English word for it), and the yards **you** wrote: the probe reads none |
| *ghost* | When you happen to die near mobs (no need to do it on purpose): release the spirit, come back to the place as a ghost, stay a few seconds near the mobs, `/atwp run P19` before taking your body back | The same questions, kept apart, whether any plate is seen, and what the game says a ghost can attack and how the mobs feel about it |

What to expect and what to send back:

- The proposed verdict: it stays `todo` until a hostile plate was read out of combat **alone in the open world** and in a
  **dungeon**. Then `supported` when spells **and** items answered *true* or *false* in the dungeon; `partial` when only
  one of them did, when only the open world answered, when a third of the answers or more were secret, or when a range
  question was blocked outside the trial; `not supported` when nothing ever answered *true* or *false*. Neutral mobs,
  players, fights and the ghost are in the details and do not change the verdict.
- `nil` means *no answer*, never *out of range*. On the first reading every item may say `nil`: the client does not have
  its data yet, and the probe asks for them once. Two items of the table may not exist on Forever.
- `the trial works only in a fight` means you typed the command before pulling, or after the fight.
- The combat trial does not change the verdict either: it says whether the addon must keep avoiding those questions in
  a fight ([SPEC-09 Q148](../specs/SPEC-09-risks-open-questions.md)). If a window appears **without** the trial, write it
  in a note: it should never happen.
- `/atwp export` adds one line per item (exists, data, answers), how the spell book reads, the counters per context
  and per kind of unit, the trials with their blocks, the interaction changes, the ghost answers and your notes. Send
  the whole text, and say your class, level and race.

## P20 (M22.2)

P20 answers the questions of [M22](../roadmap/M22-vigilwarden-direction-and-group.md): can the addon hint that a mob is
**behind the camera**, and can it show a **distance band** for the members of your group on their frames? The rules are in
[SPEC-11 §11 and §12](../specs/SPEC-11-vigilwarden.md#11-lindicatore-di-direzione-207-commento-del-proprietario-m22) (Italian).
Run it on **`v0.23.0`**, with the **enemy nameplates shown** and `/atwp watch on`, on a character with a **helpful spell that
has a range** (a Priest, Paladin, Druid, Shaman or Mage), in a group with at least one other player. The probe never asks
where a nameplate is on the screen. It asks where a player is only about the members of your group, and keeps only whether
the game answered.

| Part | What you do | What it records |
|---|---|---|
| *behind* | First turn on the game's option that keeps the nameplates of enemies outside the screen, if your client has one; tell us its name in a note. **Alone in the open world** and in a **dungeon**, out of combat, near two or three mobs: `/atwp run P20 behind`, then turn the camera slowly until a mob is behind it, and back. The chat says how many enemy plates are behind the camera at every change. When you are sure, `/atwp note P20 behind ok`, or `behind wrong` if the number does not follow what you see. Once with the option off too | At most once a second for each enemy plate and for 8 plates a second in all: whether the plate is behind the camera (`true`, `false`, `nil`, `secret`, `error`, `missing`), apart with the option on, off or unreadable; whether the game says the plate's frame is restricted, secret or forbidden; the game's own event, and whether the question agrees with it |
| *group* | With the watch on, in a group: **in the open world** stay out of combat for a minute with the others at different distances, then fight a mob together; the same in a **dungeon**, and in a **raid** if you can. Once, out of combat, target a member, `/atwp run P20 target`, and walk away and back: the chat says which ranges hold (*in range of 30 yd, not of 25 yd*). `/atwp note P20 group ok`, or `group wrong` if it does not match what you see | Every 2 s, for at most 10 members in turn: the kinds of the answers about your helpful spells, the game's own *in range* answer (`UnitInRange`), and whether the game says where the member and you are (readable, secret, nothing; the same map or not), apart in the open world and in an instance. Out of combat also 21 known items and two interactions. Never the place, never a distance |
| *combat* | A trial you choose to do, once in a dungeon: during a fight type `/atwp run P20 combat` (a macro helps) and keep fighting for 10 s. If the game opens a window that offers to disable the probe, choose **Ignore**. Then `/atwp note P20 popup seen`, or `popup none` | One spell, one item and one interaction question per group member, one every 0.2 s: the answers and the blocked actions that name the probe |
| *frames* | Out of combat, `/atwp run P20 frames`: once in a group with the game's normal party frames, once with the *raid-style* ones, and once in a raid if you can | For each family of the game's group frames: how many exist, are visible, belong to a group member and give a rectangle (only that it answered) |

What to expect and what to send back:

- The details start with **three verdicts**, *behind*, *group* and *position*; the verdict of the check is `todo` while one of
  them is, the common one when they agree, and `partial` otherwise.
- *behind* stays `todo` until an enemy plate was read out of combat in a **dungeon** and you wrote the note; with no plate ever
  behind the camera it asks for the game's option first. *group* stays `todo` until a member was read in a dungeon, out of
  combat and in a fight, and `frames` was run. *position* needs the **open world**, out of combat and in a fight.
- `UnitInRange secret` is expected: the client marks that answer as secret. *position* with `nil` in an instance is expected
  too: the game usually does not give positions there.
- A character with no helpful spell (a Warrior, for example) says so in the details: play P20 with another one too.
- `plates restricted true` is expected, and means that the game does not let addons measure a nameplate. If it ever says
  `false`, tell us.
- `/atwp export` adds one line per item, the counters per context, the trials with their blocks, the frames and your notes.
  Send the whole text, and say your class, and which group frames you use.

## In-game procedure per context

Do the contexts in this order; each one assumes the probe is installed and `/atwp watch on` was run once. At the end of
each session in game, `/atwp export` and send the text back. Do not run `/atwp reset` between contexts.

### Solo

| # | Do | Checks |
|---|---|---|
| 1 | Log in, `/atwp run P1` | P1 |
| 2 | `/atwp ctx solo`; with no target, then a friendly target, then a hostile mob not engaged: `/atwp run P2` each time | P2, P3 |
| 3 | Fight a mob of your level (an elite with many hit points is better); after it dies, `/atwp run P2` with the corpse targeted | P2, P3, P8 |
| 4 | `/atwp run P12`, pull a mob, `/reload` in the middle of the fight, wait 10 s, then `/atwp run P12` again; repeat with a logout | P12 |
| 5 | In another fight: `/atwp run P11` | P11 |
| 6 | `/atwp run P8`, `/atwp watch off`, `/atwp perf` out of combat (simulated); then `/atwp watch on` again | P8, P10 |
| 7 | Enemy nameplates shown: walk near hostile and neutral mobs (players of the other faction too, if any), stop, `/atwp run P13`; pull one. Then hide the enemy nameplates with the game's key, wait a few seconds, `/atwp run P13`, and show them again | P13 |
| 8 | Enemy nameplates shown, near hostile, neutral and tapped mobs (an elite or a rare if you find one): `/atwp run P14`, pull one. Then `/console taintLog 1`, `/atwp run P14 hide`, click two or three hidden plates, pull a mob while the trial runs, wait for the end message; `/atwp run P14`. At the end of the session read the taint log and turn it off as [P14](#p14-m142) says | P14 |
| 9 | With a character that knows a tool of the table: `/atwp run P15`; pull a mob, `/atwp run P15 watch`, use the tool; a warrior or druid also once in the wrong stance or form; then `/atwp run P15 draw` while the tool is on cooldown and `/atwp note P15 swirl same` (or `differs`, `none`) | P15 |
| 10 | Enemy nameplates shown: `/atwp run P16` near mobs (outdoors), then fight a mob that casts | P16 |
| 11 | Enemy nameplates shown: fight two or three mobs together; during the fight `/atwp run P17` | P17 |
| 12 | With Azeroth Threatwarden installed, out of combat: `/atwp run P18`, `/atwp show P18`, a `/atwp note P18 <row> <what you see>` for each line of the window, then `/atwp run P18` again; on a client in another language too, if you can | P18 |
| 13 | Enemy nameplates shown, out of combat, near hostile and neutral mobs: `/atwp run P19`; `/atwp run P19 interact`, walk up to a neutral mob and note the yards; pull a hostile and a neutral mob, `/atwp run P19 combat` during the fight, then `/atwp note P19 popup none` (or `seen`). If you die near mobs, `/atwp run P19` as a ghost next to them | P19 |
| 14 | Out of combat near two or three mobs, with the game's option for nameplates outside the screen on: `/atwp run P20 behind`, turn the camera until a mob is behind it and back, `/atwp note P20 behind ok` (or `wrong`); once with the option off | P20 |

### Party (open world, 2–5 players)

| # | Do | Checks |
|---|---|---|
| 1 | `/atwp ctx party`; fight a few single mobs | P3, P6 |
| 2 | With a tank: the tank builds threat for about 10 s, you (DPS) `/atwp note P4 melee` and deal damage until you take aggro; three times in melee, three at range (`/atwp note P4 ranged`); then `/atwp run P4` | P4 |
| 3 | Pull 3 or more mobs, with one that nobody targets, with enemy nameplates shown and then hidden; `/atwp run P5` | P5 |
| 4 | The tank uses a taunt at least once and you write `/atwp note P7 taunt`; `/atwp run P6`, `/atwp run P7` | P6, P7 |
| 5 | During a fight: `/atwp run P11` | P11 |
| 6 | Out of combat, enemy nameplates shown, near a group of mobs: `/atwp run P13`, then pull them; once with the nameplates hidden | P13 |
| 7 | Near a group of mobs: `/atwp run P14`; then `/atwp run P14 hide`, click a hidden plate, pull them while the trial runs | P14 |
| 8 | `/atwp run P15` out of combat; in a fight `/atwp run P15 watch` and use a tool of the table | P15 |
| 9 | With a tank in the group, outdoors: `/atwp run P16`, pull mobs that cast; out of combat walk away from the tank until the game shows them out of range, then `/atwp note P16 tank far` | P16 |
| 10 | Optional: out of combat near a group of mobs `/atwp run P19` | P19 |
| 11 | Out of combat, the others at different distances: wait a minute with the watch on, `/atwp run P20`, `/atwp run P20 frames` (with the normal and with the raid-style party frames); target a member, `/atwp run P20 target`, walk away and back, `/atwp note P20 group ok` (or `wrong`); then fight a mob together | P20 |

### Dungeon (5-player instance)

| # | Do | Checks |
|---|---|---|
| 1 | Entering: `/atwp ctx dungeon`, `/atwp run P9` | P9 |
| 2 | Play trash packs normally (3 or more mobs per pull when possible) | P3, P5, P6 |
| 3 | A boss: let the probe record the fight; after the kill `/atwp run P9` again | P3, P7, P9 |
| 4 | During a trash fight: `/atwp run P11` | P11 |
| 5 | Before a trash pack and before the boss, enemy nameplates shown: stop for a few seconds, `/atwp run P13`, then pull; once with the nameplates hidden | P13 |
| 6 | Before a trash pack: `/atwp run P14`, then `/atwp run P14 hide`, click a hidden plate and pull while the trial runs; before the boss `/atwp run P14 hide` again and pull it (the trial lasts 60 s: start it just before the pull) | P14 |
| 7 | Before a pull `/atwp run P15`; on trash and again during the boss `/atwp run P15 watch` and use a tool of the table; once `/atwp run P15 draw` with the tool on cooldown | P15 |
| 8 | Before a pull with casters `/atwp run P16`, then pull; interrupt a cast if you can; after it `/atwp note P16 lock same` (or `differs`); once out of combat walk away from the tank and `/atwp note P16 tank far`; a boss fight too | P16 |
| 9 | With a second player who has the probe: in the middle of three trash pulls and of a boss, both `/atwp run P17`, then both `/atwp note P17 pair A` (B, C, D for the next ones); after the pull compare the two `run … pair A` lines and both write `/atwp note P17 pair A same` (or `differs`) | P17 |
| 10 | Before two or three pulls, out of combat, stop a few seconds near the mobs and `/atwp run P19`; in one pull `/atwp run P19 combat` during the fight, then `/atwp note P19 popup none` (or `seen`) | P19 |
| 11 | Out of combat near a trash pack: `/atwp run P20`, `/atwp run P20 frames`, then `/atwp run P20 behind` with a mob behind the camera and back; in one pull `/atwp run P20 combat` during the fight, then `/atwp note P20 popup none` (or `seen`) | P20 |
| 12 | At the end: `/atwp run P3`, `P5`, `P6`, `P7`, `P8`, `P13`, `P14`, `P15`, `P16`, `P17`, `P19`, `P20`; then `/reload`, `/console taintLog 0`, read `taint.log` and write `/atwp note P14 taint none` (or `taint seen`) | all of them |

### Raid

| # | Do | Checks |
|---|---|---|
| 1 | In a raid group (a converted party is enough): `/atwp ctx raid`, `/atwp run P9` | P9 |
| 2 | Fight in the raid (a raid instance boss if possible) | P3, P5, P7 |
| 3 | During a long fight with as many players as possible: `/atwp watch off`, `/atwp perf`; then `/atwp watch on` again | P10 |
| 4 | During a fight, after the perf run ended: `/atwp run P11`; then `/atwp run P3` | P3, P11 |
| 5 | Optional: before a pull, enemy nameplates shown, `/atwp run P13` | P13 |
| 6 | Optional, in a raid instance: before a boss `/atwp run P14`, then `/atwp run P14 hide` and pull | P14 |
| 7 | Optional: during a fight `/atwp run P15 watch` and use a tool of the table | P15 |
| 8 | Optional: before a pull `/atwp run P16`; once out of combat away from the tank, `/atwp note P16 tank far` (the range answer in a raid decides one constant) | P16 |
| 9 | Optional: during a fight with several mobs `/atwp run P17` (with a second player and a pair note, as in the dungeon, if you can) | P17 |
| 10 | Optional: before a pull `/atwp run P19`; during a fight `/atwp run P19 combat` and the popup note | P19 |
| 11 | Optional: out of combat `/atwp run P20` and `/atwp run P20 frames`; stay in the raid for a few minutes with the watch on, in and out of combat | P20 |

### Battleground (optional)

| # | Do | Checks |
|---|---|---|
| 1 | `/atwp ctx bg`; play a match; `/atwp run P11` during a fight, `/atwp run P3` at the end | P3, P11 |

## Results

M0.7 reads the exports and writes `docs/spike/M0-results.md`: one row per check with the evidence, the verdict and the
consequence, the feature support matrix per context, and the MVP scope decision. P13 has its row there too; its answer
decides M13.R: the pre-aggro count is released only if P13 is `supported` (or, on the owner's choice, `partial`), and
M13 closes as *not feasible* if it is `not supported` ([M13](../roadmap/M13-pre-aggro.md)). P14 has its row as well;
its answer decides M14.R: Plateswarden is released only if P14 is `supported` (or, on the owner's choice, `partial`),
and if it is `not supported` the plates stay off and the other way of hiding the game's plate goes back to the owner
([M14](../roadmap/M14-nameplates.md), [SPEC-09 Q68](../specs/SPEC-09-risks-open-questions.md)). P15 has its row too;
its answer decides M16.R: the class-aware advice is turned on only if P15 is `supported` (or, on the owner's choice,
`partial`), and if it is `not supported` the Coach stays that of `v0.15.0` ([M16](../roadmap/M16-class-advice.md)).
P16 has its row too; its answer decides M17.R: the tactical advice is turned on only if the casts of enemy plates
arrive in a dungeon, and each other part (range, auras, creature types, *can be interrupted*) turns on only the
constant it decides; if it is `not supported` the `tactics` switch stays off and the choice goes back to the owner
([M17](../roadmap/M17-tactical-advice.md), [SPEC-04 §10.9](../specs/SPEC-04-alerts-coach.md#109-le-costanti-che-p16-decide)).
P17 has its row too; its answer decides M18.R: the call icons are turned on only where the identity of the enemy plates
is readable in a fight and two players got the same icons; if it is `not supported` the `callicons` switch stays off
and the choice goes back to the owner ([M18](../roadmap/M18-call-icons.md)).
P18 has its row too; its answer decides M19.R: a language whose line has `boxes` or `reversed` in the addon's font is
taken off the *Language* card, Chinese and Korean are not selectable where the game's font does not load, and an
`apart` line goes back to the owner ([M19](../roadmap/M19-translations.md),
[SPEC-08 §11](../specs/SPEC-08-quality-probe-release.md#11-lingue-dellinterfaccia-m19)).
P19 has its row too. It runs on `v0.23.0`, after the distance bands and the proximity panel came out with `v0.21.0`
([SPEC-09 Q151](../specs/SPEC-09-risks-open-questions.md)): they stay on if P19 is `supported` (or, on the owner's
choice, `partial`, with what answers); if it is `not supported`, a fix turns the switches of M21 off before `v1.0.0` and
SPEC-11 says why ([M21](../roadmap/M21-vigilwarden-proximity.md),
[SPEC-11 §14](../specs/SPEC-11-vigilwarden.md#14-che-cosa-aspetta-il-probe-e-il-gioco)).
P20 has its row too, with three answers. It runs on `v0.23.0` as well, after `v0.22.0`: *behind* decides whether the hint
*behind the camera* stays on (`direction`), *group* whether the bands of the group members do (`groupdistance`), and
*position* whether those bands may come first from the members' positions in the open world; a part that is
`not supported` is turned off by a fix before `v1.0.0`
([M22](../roadmap/M22-vigilwarden-direction-and-group.md), [SPEC-09 Q134](../specs/SPEC-09-risks-open-questions.md)).
