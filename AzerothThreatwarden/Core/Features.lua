-- Features: the switches that keep an unfinished part out of a release (ADR 0014, SPEC-01 §3.4). Lua 5.1.
-- Adapted from Azeroth Accord (Core/Features.lua), same owner, GPL-3.0 (ADR 0012).
-- While a switch is off nothing of the part is visible, it registers no game event and it writes no data; a command of
-- it answers that it arrives in a later version. Modules ask Features.On(name) when they act, never once at load.
-- Each switch is turned on by the release step of its milestone: `monitor` is on since v0.2.0, `alerts` and `coach`
-- since v0.3.0, `recording` and `reports` since v0.4.0, `timeline` and `replay` since v0.5.0,
-- `analytics` and `export` since v0.6.0, `multitarget` since v0.7.0, `profiles`, `heatmap` and
-- `accessibility` since v0.8.0. M20 and M21 came on together in v0.21.0, M22 in v0.22.0 and M24 and M23 in v0.23.0, before any check in
-- the game (SPEC-09 Q151). The last three, `timetopull`, `preaggro` and `coachflee`, came on with v1.0.0 (owner's decision of
-- 2026-12-22, SPEC-09 Q31): every switch of this file is on.
--
--   monitor          threat reading, threat list, states, demo      M2.R
--   alerts, coach    alerts; Threat Coach                            M3.R
--   recording        recording of fights                             M4.R
--   reports          combat report and the Reports window               M4.R
--   timeline, replay threat timeline; replay                         M5.R
--   analytics, export metrics and comparison; text and CSV export    M6.R (the export needs analytics and reports)
--   multitarget      several mobs and dungeon focus (only if the probe allows it)   M7.R
--   profiles, heatmap role profiles (Data/Profiles.lua, the Profile card, /atw profile); the heat of the monitor
--                    rows, the overlay on the game's raid frames (UI/RaidOverlay.lua), the Heatmap card   M8.R
--   accessibility    the colour-blind palettes and the secondary marks (UI/Theme.lua), Colours and Marks in the
--                    Appearance card; off, `standard` and `both` apply                                   M8.R
--   zeroclutter      zero-clutter (SPEC-03 §7): the rules of Data/Clutter.lua, the *In combat only* show rule, the
--                    minimal combat view, the `eye` button, the Combat view card, /atw view; off, the window opens,
--                    closes and lays out as in v1.0.0 (ZC-07)   M9.R (v0.9.0)
--   aggrolost        the Aggro lost cards (SPEC-05 §11): the model of each aggro loss (Data/AggroLoss.lua), computed
--                    with the report; off, nothing of it is computed and the report, timeline, replay, Analytics and
--                    export are as in v0.9.0 (AL-07)   M10.R (v0.10.0)
--   timetopull       Time-to-Pull per mob (SPEC-07 §8): the followed units, rings and hot pass of Data/MobTracker.lua,
--                    the pull*/net* fields of Data/MobRisk.lua and its tie-break; only with `multitarget`; off, the
--                    tracker, the list and the order are as in v0.10.0 (TP-07)   M11, off in v0.11.0 (SPEC-09 Q55), on since v1.0.0
--   rolesignals      role signals (SPEC-04 §8): the threat drop seen in the samples (Data/ThreatDrop.lua, THREAT_DROP),
--                    the drops of the report, the *Signals* section of /atw debug; from M12.3 the Coach's T8, T9, D6,
--                    D7, from M12.4 the *Signals* card; off, nothing of it is computed or registered and the Coach,
--                    the alerts, the report, the export and the demo are as in v0.11.0 (RS-08); the keys
--                    settings.signals.* exist anyway   M12.R, on from v0.12.0
--   plates           Plateswarden (SPEC-10): the addon's own enemy nameplates, their card, /atw pw; off, no frame is
--                    made, no display event is registered and no frame of the game is touched (NP-09). The plate
--                    registry (Data/Plates.lua) works anyway, only for another consumer (the pre-aggro count of M13)
--   M14, shipped off in v0.14.0 (SPEC-09 Q79), on since v0.15.0 (owner's decision of 2026-12-04, SPEC-09 Q89)
--   preaggro         the pre-aggro count (SPEC-07 §9): the hostile nameplates not in combat (Data/PreAggro.lua, the
--                    consumer "preaggro" of the plate registry), out of combat in a group or an instance; off, no event
--                    is registered, nothing is read and no debug section is made (PA-09); the key
--                    settings.mobs.preAggro exists anyway (M13.4). Does not depend on `multitarget`
--   M13, shipped off in v0.14.0 (SPEC-09 Q79), on since v1.0.0 (owner's decision of 2026-12-22), before the answer of P13
--   platethreat      the threat on the plates (SPEC-10 §15): the player's threat per enemy plate (Data/PlateThreat.lua),
--                    the wider tank detection of the scanner (main tank, the game's tank aura, §15.10, Q83); effective
--                    only with `plates` (Features.PlateThreat); off, the plates are those of v0.14.0, nothing is read
--                    or registered for them and the designated tanks are the assigned roles only (PT-10)   M15.R, on since v0.15.0
--   classadvice      class-aware advice (SPEC-04 §9): the ability table (Data/Abilities.lua) and the book of the tools
--                    the character knows (Data/AbilityBook.lua), the *Advice* section of /atw debug; from M16.4 the
--                    Coach names a known tool; off, no spell call is made, no spell event is registered, no book is
--                    made and the Coach is that of v0.15.0 (CA-10)   M16.R, on since v0.16.0 (owner's decision of 2026-12-06, SPEC-09 Q90)
--   tactics          tactical advice (SPEC-04 §10): the tactical kinds of the ability table (control, interrupt, silence,
--                    weaken, strip) in the book, the cast watch (Data/CastWatch.lua, the consumer "tactics" of the
--                    plate registry), the *Tactics* section of /atw debug; from M17.4 the Coach's rules X1-X4.
--                    Effective only with `classadvice` (Features.Tactics); off, no consumer of the registry, no call of
--                    SPEC-04 §10.1, no tactical row in the book and the Coach is that of v0.16.0 (TA-13)   M17.R, on since v0.17.0 (owner's decision of 2026-12-07, SPEC-09 Q106)
--   M17.R, only with the answer of P16
--   callicons        call icons (SPEC-10 §16, ADR 0027): the loose mobs of the plates and the icon of the glossary chosen
--                    from each mob's GUID (Data/CallIcons.lua, a line of the *Nameplates* section of /atw debug).
--                    Effective only with `plates` and `platethreat` (Features.CallIcons); off, nothing is computed, no
--                    Bus listener is added, no CALL_ICONS_CHANGED is sent and the plates are those of v0.17.0 (CI-09)
--   M18.R, on since v0.18.0 (owner's word of 2026-12-08, SPEC-09 Q112), before the answer of P17
--   coachflee        the Coach's rule Y1 *may flee* (SPEC-04 §11): a followed humanoid with little readable health
--                    (Data/CoachSigns.lua; the health of an enemy is read only for it). Effective only with `coach`
--                    (Features.CoachFlee) and, before P16 gives the number of *humanoid*, never shown; off, nothing is
--                    read or registered for it and the Coach is that of v0.19.0   M20.2, on since v1.0.0 (owner's decision of 2026-12-22):
--                    the rule stays silent while Abilities.CREATURE has no number for *humanoid* (SPEC-09 Q151)
--   coachpet         the Coach's rules Y2 *your pet may have pulled* and Y3 *a mob is on your pet* (SPEC-04 §11):
--                    the pet's combat, mode and target (Data/CoachSigns.lua). Effective only with `coach`
--                    (Features.CoachPet); off, no game event is registered for it and the Coach is that of v0.19.0
--                    M20.2; M21.R, on since v0.21.0 (SPEC-09 Q151)
--   vigilwarden      Vigilwarden (SPEC-11 §3, ADR 0031), the module addon AzerothThreatwarden_Vigilwarden: it joins the core
--                    (Data/Vigil.lua), its card, /atw vw, the *Vigilwarden* section of /atw debug. Each of its parts has a
--                    switch of its own, asked together with this one (Vigil.PartOn, Vigil.Available); off, the core refuses
--                    the module (ns.MODULE_SWITCH) and nothing of it exists; the keys settings.vigil.* exist anyway
--                    M20.3; M21.R, on since v0.21.0 (SPEC-09 Q151)
--   explain          disabled settings explain why (SPEC-11 §3.6): the part *explain* of Vigilwarden gives the reason of a
--                    disabled control (UI/SettingsWhy.lua). Effective only with `vigilwarden`; off, no line is added
--                    anywhere and no card has its switch   M20.4; M21.R, on since v0.21.0 (SPEC-09 Q151)
--   cursorthreat     your threat near the cursor (SPEC-11 §4): the part *cursor* of Vigilwarden draws it from
--                    Data/MouseThreat.lua. Effective only with `vigilwarden`; off, no label, event, tick or read, and no
--                    card has its controls   M20.5; M21.R, on since v0.21.0 (SPEC-09 Q151)
--   alertflash       the game icon flashes on critical alerts (SPEC-11 §5): the part *flash* of Vigilwarden
--                    (UI/AlertFlash.lua). Effective only with `vigilwarden`; off, no ALERT_RAISED listener, no call and no
--                    card has its switch   M20.6; M21.R, on since v0.21.0 (SPEC-09 Q151)
--   rangebands       the distance bands to enemies (SPEC-11 §2, ADR 0031): Data/RangeBands.lua, built only from the
--                    game's yes-or-no range answers, and the *Range bands* section of /atw debug. Nothing is shown: the
--                    panel is Vigilwarden's (`proximity`, M21.4-M21.5); off, no range question is asked, no event is
--                    registered and no debug section is made (RB-09)   M21.3; M21.R, on since v0.21.0 (SPEC-09 Q151)
--   proximity        the mobs near their estimated aggro radius, out of combat (SPEC-11 §6): the rows of Data/Proximity.lua
--                    (the consumer "vigil" of the plate registry), the *Proximity* section of /atw debug; from M21.5
--                    Vigilwarden's panel, from M21.6 the mark on a plate, from M21.7 the line of a ghost. Effective only
--                    with `vigilwarden` and `rangebands` (Features.Proximity); off, no event, no tick, nothing is read and
--                    no section is made; the keys settings.vigil.* exist anyway   M21.4; M21.R, on since v0.21.0 (SPEC-09 Q151)
--   restguard        the rest guard (SPEC-11 §8, issue #209): the part *rest* of Vigilwarden (UI/RestGuard.lua); while
--                    the player is away from the keyboard or stands still, *Careful* counts as *May pull*. Effective only
--                    with `vigilwarden`, `rangebands` and `proximity`; off, no AFK or movement question is asked, no card
--                    has its switches and the panel is that of M21.5   M21.7; M21.R, on since v0.21.0 (SPEC-09 Q151)
--   clicktarget      a click on a row of the panel targets the mob (SPEC-11 §10, issue #213): the part *click* of
--                    Vigilwarden (UI/VigilTarget.lua), the addon's only protected frames (Compat.Secure). Effective only
--                    with `vigilwarden`, `rangebands` and `proximity`; off, no such frame is made, no card has its
--                    switch and the panel is that of M21.7   M21.8; M21.R, on since v0.21.0 (SPEC-09 Q151)
--   direction        the hint of an enemy behind the camera (SPEC-11 §11, issue #207): Data/Direction.lua and the part
--                    *direction* of Vigilwarden (UI/BehindHint.lua), a hypothesis from the one yes-or-no answer the game gives
--                    about a plate. Effective only with `vigilwarden`, `rangebands` and `proximity` (Features.Direction);
--                    off, the game is asked nothing about the camera, no listener, tick or frame exists and no card has its
--                    switch   M22.3; M22.R, on since v0.22.0 (SPEC-09 Q151)
--   groupdistance    the distance band of group members on the game's party and raid frames (SPEC-11 §12, issue #217):
--                    Data/GroupRange.lua, the friendly questions of Data/RangeBands.lua and the part *group* of Vigilwarden
--                    (UI/GroupRange.lua). Effective only with `vigilwarden` and `rangebands` (Features.GroupDistance); off,
--                    nothing is asked, registered or allocated and no card has its switches   M22.4; M22.R, on since v0.22.0
--                    (SPEC-09 Q151)
--   ccannounce       the crowd control announcement (SPEC-12 §1, ADR 0033): Data/ControlNotice.lua, one message in the party
--                    or raid chat for each crowd control the player suffers, the only text of the addon others can read. It
--                    also needs the player's own setting (settings.announce.enabled, off); off, no game event, no read, no
--                    message and no section of /atw debug; the keys settings.announce.* exist anyway
--                    M24.3 (its card M24.4); M23.R, on since v0.23.0 (SPEC-09 Q151)
--   poolalert        the ground pool alert (SPEC-12 §2, ADR 0003): Data/PoolWatch.lua, hits of one magic school that follow
--                    one another closely, as a hypothesis; from M24.6 the window of Vigilwarden. Effective only with
--                    `vigilwarden` (Features.PoolAlert), and it also needs the player's own setting
--                    (settings.vigil.pool.enabled, off); off, no game event, no read and no section of /atw debug; the keys
--                    exist anyway   M24.5 (its window M24.6); M23.R, on since v0.23.0 (SPEC-09 Q151)
--   featuretoggles   the player's own switches (SPEC-03 §8, ADR 0034): Data/FeatureToggles.lua, one row per function the
--                    player sees, and from M23.3 the *Features* page. Not to be confused with the switches of this file,
--                    which the player's never write: a function off here is *not available in this version* there. Off,
--                    the keys settings.features.* exist and do not count, no section of /atw debug is made and everything
--                    is as in v0.22.0   M23.2 (its page M23.3); M23.R, on since v0.23.0 (SPEC-09 Q151)
--   news             the What's new popup (SPEC-13, ADR 0036): Data/WhatsNew.lua asks at the login whether there is
--                    something to show and loads the folder AzerothThreatwarden_News, which joins only while this is on. It
--                    also needs the player's own switch (settings.features.news, on); off, nothing is asked, read or written, no tick
--                    starts and there is no section of /atw debug; the keys exist anyway   M25.3; M25.R, on since v0.24.0 (SPEC-09 Q162)
--   legend           the in-game legend (M18.15, SPEC-03 §4.13): UI/LegendPage.lua, the page *Legend* of the Settings window
--                    and /atw legend; the folder AzerothThreatwarden_Legend joins only while this is on. Off, there is no page
--                    and the command says it is not there
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local Features = {
	monitor = true,
	alerts = true,
	coach = true,
	recording = true,
	reports = true,
	timeline = true,
	replay = true,
	analytics = true,
	export = true,
	multitarget = true,
	profiles = true,
	heatmap = true,
	accessibility = true,
	zeroclutter = true,
	aggrolost = true,
	timetopull = true,
	rolesignals = true,
	plates = true,
	preaggro = true,
	platethreat = true,
	classadvice = true,
	tactics = true,
	callicons = true,
	coachflee = true,
	coachpet = true,
	vigilwarden = true,
	explain = true,
	cursorthreat = true,
	alertflash = true,
	rangebands = true,
	proximity = true,
	restguard = true,
	clicktarget = true,
	direction = true,
	groupdistance = true,
	ccannounce = true,
	poolalert = true,
	featuretoggles = true,
	news = true,
	legend = true,
}
ns.Features, ns.modules.Features = Features, Features

-- True while the switch `name` is on; false for a name without a switch.
function Features.On(name)
	return Features[name] == true
end

-- True while the threat on the plates is switched on: `platethreat` together with `plates` (SPEC-10 §15.12).
function Features.PlateThreat()
	return Features.platethreat == true and Features.plates == true
end

-- True while tactical advice is switched on: `tactics` together with `classadvice` (SPEC-04 §10, TA-13).
function Features.Tactics()
	return Features.tactics == true and Features.classadvice == true
end

-- True while the Coach's rule Y1 is switched on: `coachflee` together with `coach` (SPEC-04 §11.6).
function Features.CoachFlee()
	return Features.coachflee == true and Features.coach == true
end

-- True while the Coach's rules Y2 and Y3 are switched on: `coachpet` together with `coach` (SPEC-04 §11.6).
function Features.CoachPet()
	return Features.coachpet == true and Features.coach == true
end

-- True while the proximity is switched on: `proximity` together with `vigilwarden` and `rangebands` (SPEC-11 §13.1).
function Features.Proximity()
	return Features.proximity == true and Features.vigilwarden == true and Features.rangebands == true
end

-- True while the hint behind the camera is switched on: `direction` together with the proximity (SPEC-11 §13.1).
function Features.Direction()
	return Features.direction == true and Features.Proximity()
end

-- True while the distance of group members is switched on: `groupdistance` together with `vigilwarden` and
-- `rangebands` (SPEC-11 §13.1).
function Features.GroupDistance()
	return Features.groupdistance == true and Features.vigilwarden == true and Features.rangebands == true
end

-- True while the pool alert is switched on: `poolalert` together with `vigilwarden` (SPEC-12 §3.1).
function Features.PoolAlert()
	return Features.poolalert == true and Features.vigilwarden == true
end

-- True while call icons are switched on: `callicons` together with `plates` and `platethreat` (SPEC-10 §16.11, CI-09).
function Features.CallIcons()
	return Features.callicons == true and Features.PlateThreat()
end

if ns.addon then ns.addon.Features = Features end
