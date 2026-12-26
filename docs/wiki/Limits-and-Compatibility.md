# Limits and Compatibility

> **Nothing in this manual has been verified in the game yet, up to `v1.1.0`.** The addon is checked by offline tests
> on a simulated client. The probe that asks the game which data it gives an addon has **not been run**, and neither
> have the in-game checklists (M1 to M25) or the
> [full release check](https://github.com/Finland6738/azeroth-threatwarden/blob/main/docs/checklists/release.md).

This page says what the addon can and cannot read, what depends on the game, and what is still to be checked. Every
part of the addon is covered by it, including the *Aggro lost* cards (they rely on the holder changes the monitor sees
in a group) and zero-clutter (it relies on the group, the assigned role and the enemies the game lets an addon read).

## Which game

- **World of Warcraft: Forever only**, interface `16001`. No support is claimed for any other version of the game.
- What the addon knows about the game comes from a list of its API (build `1.60.1`, 70170), not from trying it there.
  Another build may differ.
- On a client that does not look like WoW Forever the window, the settings and `/atw debug` still open, the monitor
  stays off and the title bar says *Unsupported client*.

## What the addon reads, and what it cannot

The addon reads what the game offers to addons: the threat of your group on a mob (the unit threat functions), the
units, names, classes and roles needed to show it, and the start and end of combat. It does not read the combat log,
and it never reads or works around a value the game marks as secret.

| The game gives | You see |
|---|---|
| numbers | percentages, margin, trend, states |
| only the state | **state only**: who holds the mob and each state, no bars, margin or trend |
| nothing readable, or old data | **Unknown**, with the reason. Never a 0 standing for "unknown" |

- The monitor follows **one enemy**: your target, a friend's target, or the mob you pick in the
  [[Dungeon Focus|Dungeon-Focus]]. The other mobs are only shown, never recorded, and only as far as the game lets an
  addon read them: it may be your focus and the bosses only, or your target only. Mobs nobody targets need the enemy
  nameplates.
- Values are *detected*, *calculated*, *estimated* or *predicted*, and say which. Predictions say *may*.
- The thresholds (Warning 82 %, Danger 91 %), the cooldown and the reading rate are provisional.
- Reports, replay and analytics hold only what the monitor read at the recording rate; gaps stay gaps. They say what
  happened and when, never why.
- Recordings are limited (25 recordings or about 2 MB by default); the oldest are removed first.

## What depends on the game

A small test addon (the *probe*, never distributed) will ask the real client these questions. Until it is run, every
answer is open.

| Check | The question | If the answer is bad |
|---|---|---|
| P1 | Which client and interface is it? | diagnostic mode only |
| P2 | Do the threat functions answer on your target? | *Unknown*, with the reason |
| P3 | Are the values secret, and where (dungeon, raid, combat)? | *state only* or *Unknown* there. If the state is secret too in groups, there is little the addon can do, and its scope has to be decided again |
| P4 | Does threat follow the usual rules for taking aggro? | thresholds and predictions have to be revised |
| P5 | Which units and mobs can be asked? | a smaller Dungeon Focus, or only your target |
| P6 | Do the threat events arrive? | the monitor relies on its timed reads |
| P7, P8 | Can fight events or the game's damage meter be read? | reports hold only what the monitor sees |
| P9 | Are unit identities and group roles readable? | fewer mobs can be followed; the role profile does not change by itself |
| P10 | What does reading cost in a raid? | a lower reading rate or fewer units |
| P11 | Does the game block or restrict anything, also when the addon reads the raid frames? | parts are switched off where it happens; the raid frame marks are removed |
| P12 | What survives a `/reload` or a logout in combat? | the fight in progress may be incomplete or lost |

## What is verified

*Offline* means automated tests with a simulated client: they show that the code does what we intend, not that the
game behaves as we assumed.

| Item | Offline | In the real game |
|---|---|---|
| Target client identified and documented | from the API list only | **not verified** (P1) |
| API probe completed | the tool is written | **not run** |
| The game functions used, checked on the client | checked against the API list | **not verified** |
| Threat Monitor working in real conditions | tested | **not verified** |
| Unknown and insufficient data handled | tested | **not verified** |
| Alerts configurable and unobtrusive | tested | **not verified** |
| No Lua errors | tests run without errors | **not verified** |
| Performance in party and raid | estimates only | **not measured** |
| Saved data versioned and migrated | tested | **not verified** |
| Settings survive `/reload` and logout | tested on a simulation | **not verified** |
| Limits and compatibility documented | this page | to be reviewed after the in-game checks |
| Project page that promises nothing unverified | draft written | not published |

This holds for every part: monitor, alerts, coach, recording, report, timeline, replay, analytics, export, Dungeon
Focus and settings, and role profiles, heatmap, accessibility, the self-sizing window with its report
shortcuts, and new translations.

## Limits of single parts

- **Pull in** (the time per mob of the [[Dungeon Focus|Dungeon-Focus#pull-in-how-soon-a-mob-may-change-hands]], on from
  `v1.0.0`) is a prediction from the threat numbers of mobs other than your target. Where the game gives only the state, or
  keeps the numbers secret (in a dungeon most of them may be), the column shows `—` with the reason. Not tried in the game.
- **May flee** (a tip of the [[Threat Coach|Alerts-and-Coach]], from `v1.0.0`) is silent until the probe (P16) gives the number
  the game uses for a humanoid creature; the addon does not guess it.
- **Role profiles** follow the role your group assigns. Without a role, or when the game hides it, the
  profile stays as it is. They never change in combat.
- **Raid frame marks** (off by default) draw on top of the game's own party and raid frames after reading
  their position. They should not make the game block an action, but this has **not been tried in the game**: turn them
  off if it ever does ([[Threat Monitor|Threat-Monitor#the-heatmap]]). They hide until the fight ends if the group
  changes during it, and other addons' frames get none.
- **Colour-blind palettes** were checked with a computer simulation, not by colour-blind players. A state
  is always an icon and a word.
- **Languages**: English and Italian, and German, French, Spanish, Portuguese, Russian, Ukrainian, Greek, Vietnamese,
  Indonesian, Chinese (simplified and traditional), Korean, Japanese, Polish, Czech, Romanian, Hungarian, Turkish,
  Dutch, Swedish, Danish, Norwegian and Finnish translated by an AI and not yet read by a native speaker. A new language is one file
  ([[Translating|Translating]]); alphabets other than Latin have not been tried in the game. The fonts for Cyrillic, Greek, Vietnamese, Romanian,
  Japanese, Korean and simplified Chinese ship with the addon and are checked offline (traditional Chinese uses the
  game's own font).
- **Names in other alphabets** (Monitor, Dungeon Focus, reports, timeline, replay, analytics, alerts and tips, export
  box, Vigilwarden panel): drawn with the font of their own script, but not tried in the game. They stay empty boxes
  for Arabic, Hebrew, Thai and Hindi, for the rare or traditional Chinese characters outside the 6,763 of GB 2312 (the
  game's own font draws them on a Chinese client), and for letters a font does not have when two scripts mix in one
  name (Korean with Greek, for example); the names on the plates of Plateswarden keep the Latin font for now. **After
  the update restart the game once**: it reads new font files only at start.
- **Window and shortcuts**: the self-sizing Monitor window, the menu on the minimap button, *Last fight*
  and the notice after a fight have not been seen in the game.

## Before a pull

The [[line before a pull|Dungeon-Focus#before-a-pull]] is in the addon from `v1.0.0`, off until you turn it on, before the
probe (P13) has said whether the game answers. It only counts hostile enemy nameplates that are not in combat, as a hypothesis. No addon can know before a
pull a mob's exact distance or aggro radius, a patrol's path, or which mobs come together; zero counted does not mean safe;
without the game's enemy nameplates there is nothing to count. Not verified in game: whether the count matches the
mobs that then join.

## Enemies near their aggro radius (Vigilwarden)

Out of combat the panel of [[Vigilwarden|Vigilwarden#enemies-near-their-aggro-radius]] shows a **distance band** to each
hostile enemy with a nameplate and an **estimated** aggro radius; [[Plateswarden|Plateswarden#the-mark-of-the-nearest-aggro-risk]]
can mark the worst one's plate, and a ghost gets one line about the spot where it stands. There is never an exact
distance or a position, enemies without a nameplate are not seen, and no state says a mob will not pull. Not verified in game: whether the game answers
the range questions on enemy nameplates, and whether the classic radius matches this server.

A [[click on a row|Vigilwarden#click-a-row-to-target-the-enemy]] targets by **name**, out of combat only: with several
enemies of the same name the game may pick another one, and the addon cannot tell. An enemy whose name cannot be read
cannot be clicked. Not verified in game.

## Behind the camera and the distance of group members (Vigilwarden)

Both are **off** until you turn them on, and **not verified in the game** (probe check P20).

- The [[arc for an enemy behind the camera|Vigilwarden#enemy-behind-the-camera]] is a hypothesis, out of combat only,
  and follows the camera. It cannot say left, right or ahead, and **no arc is not a guarantee**.
- The [[labels of group members|Vigilwarden#the-distance-of-group-members]] show a band or *?*, never a number.
  Whether the game answers the range questions about them, or gives their positions, is not known. A label covers a
  corner of the game's frame: turn the option off if the game reports a blocked action.

## Performance

Only offline estimates exist: no frame rate, time or memory figure comes from the game. In a 40-player raid at the
default 5 reads a second the cost may be higher than we aim for; lower *Reads per second* or *Units per read* in
[[Settings|Settings#monitor]] if the game feels slower. A very long recording appears after a moment, because the addon
builds it over several frames.

## Not verified yet

Besides every row of the table above:

- the answers to the probe questions P1–P12 and everything that depends on them;
- the default thresholds (Warning 82 %, Danger 91 %): set from play experience, not measured against the client (P4);
- the cost of reading threat and the frame rate (P10);
- what the simulated client assumes: how the game computes threat, which values are secret, how the raid frames are
  built;
- whether the raid frame marks cause taint or blocked actions.

## Plateswarden

*Not verified in the game* ([[Plateswarden|Plateswarden]]):

- The enemy nameplates must be on, with the game's key: the addon never writes that option.
- What the game draws inside its own enemy plate (quest marks, for example) is hidden with it.
- Parts of the addon's plate outside the game's health bar may not be clickable.
- Enemy players, friendly units and your own plate keep the game's plates.
- With another nameplate addon (Plater, ThreatPlates, TidyPlates, Kui_Nameplates, NeatPlates, ElvUI) it stays off.
- Which values the game keeps secret on the plates, and whether hiding its plate is safe in combat, is the open check
  P14.

## Call icons

*Not verified in the game* ([[Plateswarden|Plateswarden#call-icons]]):

- A player **without Threatwarden** sees no icon: nothing is sent to anyone and no game raid marker is set. Calling
  with the names works only among players who have the addon, in the same version.
- Two loose mobs may want the same icon. A fixed rule gives each a different one; a client that **does not see one of
  the two** (no plate for it, or it does not know who holds it) may then show a **different icon** on the other. The
  other mobs have the same icon on every computer.
- For the same reason an icon may change while its mob stays loose, when another mob that wants it gets loose.
- A mob is shown only where the addon knows who holds it: with only your own reading, only a mob that you hold.
  A mob whose threat list you are not on yet has no icon.
- Whether the game lets an addon read the mobs' identity in dungeons and raids is the open check P17. Where it does
  not, there is no icon.

## Class-aware advice

*Not verified in the game*
([[Alerts and Coach|Alerts-and-Coach#class-aware-advice]]):

- **Known:** which abilities of the addon's table your character knows; whether one is ready, usable or in range, only
  where the game lets an addon read it.
- **Never known:** whether an ability **worked** (resisted, missed, immune), how much threat it removed, or whether its
  effect is already active. There is no combat log. The advice says *you can*, never what will happen.
- The table comes from Classic Era and may be wrong for Forever: an identifier the game does not know shows nothing.
  Which spells it knows, and which values it keeps secret, is the open check P15.
- Pet, racial and item abilities are not in it; Mage and Warlock have no tool.

## Tactical advice

*Not verified in the game*
([[Alerts and Coach|Alerts-and-Coach#tactical-advice]]):

- **Known:** which abilities of the table your character knows; whether a mob you follow is casting; whether the cast
  can be interrupted, **only if** the game lets an addon read it (otherwise *not known*, never *yes*). Where the game hides
  it, as in dungeons, the game itself chooses the colour and the symbol of the
  [[cast bar|Plateswarden#can-you-interrupt-it]]: the addon hands it two looks and never learns which one is shown.
- **Not feasible, and why:** the position, the distance or the path of an enemy (the game does not give them), a
  *move away* or *the patrol is coming* in combat, whether a mob is immune or whether an ability worked (no combat
  log), fears (a feared mob may run into others).
- **Waits for a probe check (P16):** whether the tank is in range, enemy buffs and debuffs (so *remove a buff*, and
  knowing that your debuff is already on), the creature type (so abilities that work only on some types).
- **Needs the Plateswarden plates that read threat:** with the game's nameplates, or Plateswarden off, there is no
  tactical advice (SPEC-09 Q105).

## Other addons

Azeroth Threatwarden is independent: it needs no other addon and shares no data with any. It copies nothing from other
threat meters. Running it together with other addons has not been tried. The raid frame marks only look for the game's
own frames. The game's own threat warning, if on, may warn you a second time.

## Privacy and data

Your data stays on your computer: [[Privacy and Data|Privacy-and-Data]]. Found a difference between this page and the game?
[[Tell us|Reporting-Bugs-and-Feedback]].
