-- Adapted from Azeroth Accord (Tests/test_features.lua), same owner, GPL-3.0 (ADR 0012).
-- The feature switches (Core/Features.lua, SPEC-01 §3.4, ADR 0014): in the shipped code the parts of the released
-- milestones are on and every part of a later milestone is off; a part that is off registers no game event, prints
-- nothing and writes no data. The release step that turns
-- a switch on changes this file with it.

before_boot(function(M) M.reports = true end)   -- the folder of the reports is loaded (ADR 0043)

local function A() return AzerothThreatwarden end

-- SPEC-01 §3.4: the switches, and those on in this version (M2.R: the threat monitor; M3.R: alerts
-- and Coach; M4.R: recording and report; M5.R: timeline and replay;
-- M6.R: analytics and export; M7.R: multi-target; M8.R: profiles, heatmap and accessibility). `zeroclutter` (M9.2) stays
-- on from v0.9.0 (owner's decision of 2026-11-30, ADR 0014). `aggrolost` (M10.2) on from v0.10.0
-- (owner's decision of 2026-11-30, ADR 0014). `timetopull` (M11.2) stays off until v1.0.0.
-- `rolesignals` (M12.2) on from v0.12.0 (M12.R). `plates` (M14.3) and `preaggro` (M13.3) ship off in v0.14.0
-- (owner's decision of 2026-12-03): a later version turns them on, with the answers of P14 and P13. `classadvice`
-- (M16.3) is on from v0.16.0 (M16.R, owner's decision of 2026-12-06, SPEC-09 Q90), before the answer of P15; `tactics`
-- (M17.3) from v0.17.0 (M17.R, owner's decision of 2026-12-07, SPEC-09 Q106), before the answer of P16; `callicons`
-- (M18.4) from v0.18.0 (M18.R, owner's word of 2026-12-08, SPEC-09 Q112), before the answer of P17. `coachpet` (M20.2),
-- `vigilwarden`, `explain`, `cursorthreat`, `alertflash` (M20), `rangebands`, `proximity`, `restguard` and `clicktarget`
-- (M21) are on from v0.21.0 (M21.R, SPEC-09 Q151), before the answer of P19. `coachflee` stays off until P16 gives the
-- number of *humanoid*. `direction` (M22.3) and `groupdistance` (M22.4) are on from v0.22.0 (M22.R, SPEC-09 Q151), before the answer of P20.
-- `ccannounce` (M24.3), `poolalert` (M24.5) and `featuretoggles` (M23.2) are on from v0.23.0 (M23.R, SPEC-09 Q151).
-- `news` (M25.3) is on from v0.24.0 (M25.R, owner's answer of 2026-12-21, SPEC-09 Q162).
-- `timetopull`, `preaggro` and `coachflee` are on from v1.0.0 (owner's decision of 2026-12-22, SPEC-09 Q31, Q151): every switch is
-- on; `coachflee` stays silent while `Abilities.CREATURE` has no number for *humanoid* (probe P16).
-- `legend` (M18.15, the in-game legend) is on from the start (owner's approval of 2026-12-31).
local SWITCHES = { "accessibility", "aggrolost", "alertflash", "alerts", "analytics", "callicons", "ccannounce", "classadvice", "clicktarget", "coach", "coachflee", "coachpet", "cursorthreat", "direction", "explain", "export", "featuretoggles", "groupdistance", "heatmap",
	"legend", "monitor", "multitarget", "news",
	"plates", "platethreat", "poolalert", "preaggro", "profiles", "proximity", "rangebands", "recording", "replay", "reports", "restguard", "rolesignals", "tactics", "timeline", "timetopull", "vigilwarden", "zeroclutter" }
local SHIPPED_ON = { callicons = true, tactics = true, classadvice = true, plates = true, platethreat = true, accessibility = true, alerts = true, analytics = true, coach = true, export = true,
	heatmap = true, monitor = true, multitarget = true, profiles = true, recording = true, reports = true, replay = true,
	timeline = true, zeroclutter = true, aggrolost = true, rolesignals = true, coachpet = true, vigilwarden = true, explain = true,
	cursorthreat = true, alertflash = true, rangebands = true, proximity = true, restguard = true, clicktarget = true,
	direction = true, groupdistance = true, ccannounce = true, poolalert = true, featuretoggles = true, news = true,
	timetopull = true, preaggro = true, coachflee = true, legend = true }

local function switchNames()
	local names = {}
	for key, value in pairs(A().Features) do
		if type(value) ~= "function" then names[#names + 1] = key end
	end
	table.sort(names)
	return names
end

describe("the feature switches in the shipped code", function()
	before_boot(function(M) M.shipped = true end)

	it("are exactly those of SPEC-01 §3.4", function()
		deepEq(switchNames(), SWITCHES)
	end)

	it("are on for the released parts only", function()
		for _, name in ipairs(switchNames()) do
			local on = SHIPPED_ON[name] == true
			eq(A().Features[name], on, name)
			eq(A().Features.On(name), on, name)
		end
	end)

	it("are written as false in the source, one per line", function()
		local source = Mock.ReadSource("AzerothThreatwarden/Core/Features.lua")
		local body = source:match("local Features = (%b{})")
		notNil(body)
		local found = 0
		for name, value in body:gmatch("([%a_]+)%s*=%s*(%a+)") do
			eq(value, tostring(SHIPPED_ON[name] == true), name)
			found = found + 1
		end
		eq(found, #SWITCHES)
		falsy(source:find("Features%.[%a_]+%s*=%s*true"), "no switch is turned on after the table")
	end)

	it("let the distance of group members work only with Vigilwarden and the range bands (SPEC-11 §13.1)", function()
		local Features = A().Features
		for n = 0, 7 do
			Features.groupdistance, Features.vigilwarden, Features.rangebands = n % 2 == 1, math.floor(n / 2) % 2 == 1, n >= 4
			eq(Features.GroupDistance(), n == 7, n)
		end
		Features.groupdistance, Features.vigilwarden, Features.rangebands = true, true, true
	end)

	it("let the pool alert work only with Vigilwarden (SPEC-12 §3.1)", function()
		local Features = A().Features
		for n = 0, 3 do
			Features.poolalert, Features.vigilwarden = n % 2 == 1, n >= 2
			eq(Features.PoolAlert(), n == 3, n)
		end
		Features.poolalert, Features.vigilwarden = false, true
	end)

	it("answer false for a name without a switch", function()
		eq(A().Features.On("unknown"), false)
		eq(A().Features.On(nil), false)
		eq(A().Features.On("On"), false)
	end)
end)

describe("a part that is switched off", function()
	local GAME_EVENTS = { "UNIT_THREAT_LIST_UPDATE", "UNIT_THREAT_SITUATION_UPDATE", "PLAYER_TARGET_CHANGED",
		"UNIT_TARGET", "GROUP_ROSTER_UPDATE", "ENCOUNTER_START", "ENCOUNTER_END", "NAME_PLATE_UNIT_ADDED",
		"NAME_PLATE_UNIT_REMOVED", "NAME_PLATE_CREATED", "UNIT_FACTION", "UNIT_CLASSIFICATION_CHANGED", "UNIT_HEALTH",
		"RAID_TARGET_UPDATE", "SPELLS_CHANGED", "LEARNED_SPELL_IN_SKILL_LINE", "PLAYER_LEVEL_UP", "PLAYER_TALENT_UPDATE",
		"SPELL_UPDATE_COOLDOWN", "SPELL_UPDATE_USABLE", "UPDATE_SHAPESHIFT_FORM", "LOSS_OF_CONTROL_ADDED",
		"LOSS_OF_CONTROL_UPDATE", "UNIT_COMBAT" }

	before_boot(function(M)
		M.features = { monitor = false, alerts = false, coach = false, recording = false, reports = false,
			timeline = false, replay = false, analytics = false, export = false, multitarget = false, profiles = false,
			heatmap = false, accessibility = false, zeroclutter = false, aggrolost = false, timetopull = false,
			rolesignals = false, plates = false, preaggro = false, platethreat = false, classadvice = false, coachpet = false,
			vigilwarden = false, explain = false, cursorthreat = false, alertflash = false, rangebands = false,
			proximity = false, restguard = false, clicktarget = false, direction = false, groupdistance = false, ccannounce = false, poolalert = false, featuretoggles = false, news = false }
	end)

	it("registers none of the game events of the later parts (SPEC-01 §8.2)", function()
		for _, event in ipairs(GAME_EVENTS) do eq(Mock.Listeners(event), 0, event) end
		truthy(Mock.Listeners("PLAYER_REGEN_DISABLED") > 0, "the events of M1 are registered")
	end)

	it("reads no threat, prints nothing and writes nothing during a fight", function()
		local pull = Fight.new{ party = { { key = "tank", role = "TANK" } },
			mobs = { { key = "boss", tokens = { "target" } } } }
		pull:at(0):start():threat("boss", "tank", 1000)
		pull:at(2):threat("boss", "player", 900)
		pull:at(5):stop()
		pull:finish()
		for _, name in ipairs({ "UnitDetailedThreatSituation", "UnitThreatSituation", "UnitThreatPercentageOfLead",
			"UnitThreatLeadSituation" }) do
			isNil(Mock.threat.calls[name], name)
		end
		eq(#Mock.output, 0)
		deepEq(AzerothThreatwardenDB, Mock.ns.Config.defaults.account, "only the defaults Config writes at load")
		deepEq(AzerothThreatwardenCharDB, Mock.ns.Config.defaults.char)
		eq(Mock.PendingTimers(), 0)
	end)
end)

describe("the shipped code", function()
	it("runs the monitor, the alerts, the Coach and the recording of fights", function()
		truthy(Mock.Listeners("PLAYER_TARGET_CHANGED") > 0, "the monitor is on")
		truthy(Mock.Listeners("GROUP_ROSTER_UPDATE") > 0, "the monitor is on")
		for _, event in ipairs({ "ENCOUNTER_START", "ENCOUNTER_END", "PLAYER_LOGOUT" }) do
			truthy(Mock.Listeners(event) > 0, "recording is on: " .. event)
		end
	end)
end)

describe("zero-clutter in the shipped code (v0.9.0)", function()
	it("is on: Data/Clutter.lua listens and In combat only is a mode of its own", function()
		eq(A().Features.On("zeroclutter"), true)
		truthy(Mock.ns.Clutter.Enabled())
		truthy(Mock.ns.Config:Set("account.settings.monitor.show", "combat"))
		eq(Mock.ns.Window.ShowMode(), "combat")
	end)
end)

describe("a test that changes a switch", function()
	before_boot(function(M) M.features = { monitor = false, alerts = false } end)

	it("has it from before ADDON_LOADED, through a /reload too", function()
		eq(A().Features.On("monitor"), false)
		eq(A().Features.On("alerts"), false)
		Mock.Reload()
		eq(A().Features.On("monitor"), false)
		eq(A().Features.On("alerts"), false)
	end)
end)

describe("the next test", function()
	it("gets the shipped switches again", function()
		eq(A().Features.On("monitor"), true)
		eq(A().Features.On("alerts"), true)
	end)
end)

describe("the Aggro lost model in the shipped code (v0.10.0)", function()
	it("is on: a report is built with the losses", function()
		eq(A().Features.On("aggrolost"), true)
		local AL = Mock.ns.AggroLoss
		truthy(AL.On())
		local calls = 0
		local compute, hooks = AL.Compute, AL.Hooks
		AL.Compute = function(...) calls = calls + 1 return compute(...) end
		AL.Hooks = function(...) calls = calls + 1 return hooks(...) end
		local pull = Fight.new{ party = { { key = "tank", role = "TANK" } },
			mobs = { { key = "boss", tokens = { "target" } } } }
		pull:at(0):start():threat("boss", "tank", 1000)
		pull:at(2):threat("boss", "player", 900)
		pull:at(4):threat("boss", "player", 1100)
		pull:at(8):stop()
		pull:finish()
		Mock.Advance(7)
		local list = Mock.ns.Storage.List()
		eq(#list, 1)
		local report
		Mock.ns.Report.Build(list[1].id, function(r) report = r end)
		Mock.Advance(1)
		notNil(report)
		notNil(report.aggroLost)
		truthy(calls > 0)
		AL.Compute, AL.Hooks = compute, hooks
	end)
end)

describe("Plateswarden in the shipped code (v0.15.0)", function()
	before_boot(function(M) M.shipped = true end)

	it("is on, with the threat on the plates", function()
		eq(A().Features.On("plates"), true)
		truthy(A().Features.PlateThreat())
		eq(Mock.ns.Plates.Module(), "loaded")
	end)
end)

describe("Plateswarden switched off (M14.3, SPEC-10 NP-09)", function()
	it("makes no frame, registers no event and touches no game frame; the registry waits for a consumer", function()
		eq(A().Features.On("plates"), false)
		Mock.units.Add("orc", { hostile = true })
		Mock.plates.Show("nameplate1", "orc")
		local P = Mock.ns.Plates
		falsy(P.running)
		falsy(P.Want("plates", true), "the plates' consumer is refused")
		for _, event in ipairs(P.DISPLAY_EVENTS) do falsy(P.registered[event], event) end
		for _, event in ipairs(P.BASE_EVENTS) do falsy(P.registered[event], event) end
		deepEq(Mock.plates.Touches(), {})
		eq(P.stats.reads, 0)
	end)

	it("lets the registry serve another consumer without display events (the pre-aggro, SPEC-07 §9.8)", function()
		local P = Mock.ns.Plates
		truthy(P.Want("preaggro", true))
		for _, event in ipairs(P.BASE_EVENTS) do truthy(P.registered[event], event) end
		for _, event in ipairs(P.DISPLAY_EVENTS) do falsy(P.registered[event], event) end
		P.Want("preaggro", false)
	end)
end)

describe("the threat on the plates switched off (M15.2, SPEC-10 PT-10)", function()
	it("counts only together with `plates`", function()
		eq(A().Features.On("platethreat"), false)
		falsy(A().Features.PlateThreat())
		local F = A().Features
		F.platethreat = true
		falsy(F.PlateThreat(), "without `plates`")
		F.plates = true
		truthy(F.PlateThreat())
		F.platethreat, F.plates = false, false
	end)

	it("listens to nothing, reads nothing and leaves the tanks to the assigned roles", function()
		local PT = Mock.ns.PlateThreat
		falsy(PT.enabled)
		falsy(PT.active)
		eq(PT.stats.reads, 0)
		eq(PT.stats.guids, 0)
		isNil(PT.slots[1], "no slot made")
		falsy(Mock.ns.ThreatScanner.WiderTanks())
		eq(PT.DebugLine(), "plate threat: off (switch)")
	end)
end)

describe("the call icons switched off (M18.4, SPEC-10 CI-09)", function()
	it("count only together with `plates` and `platethreat`", function()
		local F = A().Features
		eq(F.On("callicons"), false)
		falsy(F.CallIcons())
		F.callicons = true
		falsy(F.CallIcons(), "without `plates` and `platethreat`")
		F.plates = true
		falsy(F.CallIcons(), "without `platethreat`")
		F.platethreat = true
		truthy(F.CallIcons())
		F.callicons, F.platethreat, F.plates = false, false, false
	end)

	it("listen to nothing, compute nothing and send nothing", function()
		local CI = Mock.ns.CallIcons
		falsy(CI.on)
		eq(CI.stats.updates, 0)
		eq(CI.stats.emitted, 0)
		eq(Mock.ns.Bus.ListenerCount("CALL_ICONS_CHANGED"), 0)
		eq(CI.Of("nameplate1"), false)
		eq(CI.DebugLine(), "call icons: off (switch)")
	end)
end)

describe("the Coach's signs switched off (M20.2, SPEC-04 §11.6)", function()
	before_boot(function(M) M.features = { coachflee = false, coachpet = false } end)

	it("count only together with the Coach", function()
		local F = A().Features
		eq(F.coachflee, false)
		eq(F.coachpet, false)
		eq(F.On("coachflee"), false)
		falsy(F.CoachFlee())
		falsy(F.CoachPet())
		F.coachflee, F.coachpet = true, true
		truthy(F.CoachFlee() and F.CoachPet())
		F.coach = false
		falsy(F.CoachFlee() or F.CoachPet(), "without the Coach")
		F.coach, F.coachflee, F.coachpet = true, false, false
	end)

	it("register no game event, add no Bus listener of their own, read nothing and show no rule Y", function()
		local S = Mock.ns.CoachSigns
		falsy(S.enabled)
		falsy(S.On())
		isNil(next(S.registered))
		for _, event in ipairs({ "UNIT_FLAGS", "PET_ATTACK_START", "PLAYER_ENTER_COMBAT", "START_AUTOREPEAT_SPELL" }) do
			eq(Mock.Listeners(event), 0, event)
		end
		falsy(S.MayFlee("mob:x", "target", 0))
		falsy(S.OnPet("mob:x", "target", 0))
		falsy(S.PetPulled(0))
		eq(S.stats.below + S.stats.above + S.stats.types + S.stats.modes + S.stats.compares, 0)
		local text = Mock.ns.Coach.DebugLines()
		eq(#text, 2, "no line of the signs in /atw debug")
	end)
end)

describe("Vigilwarden switched off (M20.3, SPEC-11 §3.4)", function()
	before_boot(function(M) M.features = { vigilwarden = false } end)

	it("has no card, no section of /atw debug and no line of /atw help; only its saved keys exist", function()
		eq(A().Features.On("vigilwarden"), false)
		eq(Mock.ns.Vigil.Module(), "off")
		A().Window:OpenPage("settings")
		local f = A().SettingsWindow.View().settings
		isNil(f.vigilCard)
		isNil(f.vigilEnabled)
		falsy(Mock.ns.Diagnostics.Report():find("== Vigilwarden ==", 1, true))
		Mock.ClearOutput()
		truthy(Mock.Slash("/atw help"))
		falsy(Mock.PlainOutput():find("/atw vw", 1, true))
		deepEq(Mock.ns.Config:Get("account.settings.vigil"), Mock.ns.Config.VIGIL_DEFAULTS)
		eq(#Mock.errors, 0)
	end)
end)

describe("the distance bands switched off (M21.3, SPEC-11 RB-09)", function()
	before_boot(function(M)
		M.features = { rangebands = false }
		M.units.Add("orc", { hostile = true, distance = 12 })
		M.units.SetToken("target", "orc")
		M.ranges.Learn(101, { max = 20 })
		M.ranges.Item(8149, 5, false)
	end)

	it("register no event, ask nothing, request no item data and make no section", function()
		eq(A().Features.On("rangebands"), false)
		local RB = Mock.ns.RangeBands
		falsy(RB.enabled)
		isNil(next(RB.registered))
		isNil(RB.RegisterEvent, "AceEvent is not embedded")
		Mock.Fire("SPELLS_CHANGED")
		Mock.Fire("PLAYER_TALENT_UPDATE")
		eq(RB.stats.events, 0)
		deepEq({ RB.Band("target") }, { nil, nil, "off" })
		falsy(RB.Rebuild())
		falsy(Mock.ns.Diagnostics.Report():find("== Range bands ==", 1, true))
		isNil(next(Mock.ranges.calls), "no range, item, book or race call reached the client")
		eq(#Mock.ranges.log, 0)
		eq(#RB.questions, 0)
		eq(#Mock.errors, 0)
	end)
end)

describe("the proximity switched off (M21.4, SPEC-11 §13.1, VW-08)", function()
	local function world(M)
		M.units.Add("orc", { hostile = true, distance = 1 })
		M.instance.Set({ type = "party" })
	end

	it("works only with `vigilwarden` and `rangebands`", function()
		boot(world)
		local F = A().Features
		for n = 0, 7 do
			F.proximity, F.vigilwarden, F.rangebands = n % 2 == 1, math.floor(n / 2) % 2 == 1, n >= 4
			eq(F.Proximity(), n == 7, n)
		end
		F.proximity, F.vigilwarden, F.rangebands = true, true, true
	end)

	for _, off in ipairs({ "proximity", "vigilwarden", "rangebands" }) do
		it("without `" .. off .. "`: a consumer reads nothing, no event, no registry, no tick, no section", function()
			boot(function(M)
				world(M)
				M.features = { proximity = true, vigilwarden = true, rangebands = true }
				M.features[off] = false
			end)
			local PX, updates = Mock.ns.Proximity, 0
			Mock.ns.Bus.On("PROXIMITY_UPDATED", function() updates = updates + 1 end)
			Mock.plates.Show("nameplate1", "orc")
			falsy(PX.Want("panel", true))
			Mock.Fire("GROUP_ROSTER_UPDATE")
			Mock.Fire("PLAYER_ENTERING_WORLD", false, false)
			Mock.combat.Enter()
			Mock.combat.Leave()
			Mock.Advance(2)
			falsy(PX.enabled)
			falsy(PX.active)
			eq(PX.Reason(), "off")
			eq(select(2, PX.Rows()), 0)
			isNil(next(PX.registered))
			falsy(Mock.ns.Plates.Wanted("vigil"))
			falsy(Mock.ns.Scheduler.IsRunning(PX.TICK))
			eq(updates, 0)
			eq(#Mock.ranges.log, 0)
			falsy(Mock.ns.Diagnostics.Report():find("== Proximity ==", 1, true))
			deepEq(AzerothThreatwardenDB.settings.vigil, Mock.ns.Config.VIGIL_DEFAULTS, "the keys are there anyway")
			eq(#Mock.errors, 0)
		end)
	end
end)

describe("the pre-aggro count switched off (M13.3, SPEC-07 PA-09)", function()
	before_boot(function(M)
		M.units.Add("orc", { hostile = true })
		M.instance.Set({ type = "party" })
		M.group.Set({ members = { { key = "mate", class = "PRIEST" } } })
	end)

	it("registers no event, listens to nothing, reads nothing and makes no section, even with the setting on", function()
		eq(A().Features.On("preaggro"), false)
		local PA = Mock.ns.PreAggro
		falsy(PA.enabled)
		Mock.ns.Config.db.account.settings.mobs.preAggro = true
		Mock.ns.Bus.Emit("CONFIG_CHANGED", PA.SETTING)
		Mock.plates.Show("nameplate1", "orc")
		Mock.Advance(3)
		falsy(PA.active)
		for _, event in ipairs(PA.EVENTS) do falsy(PA.registered[event], event) end
		falsy(Mock.ns.Plates.Wanted("preaggro"))
		falsy(Mock.ns.Plates.running)
		eq(PA.stats.reads, 0)
		eq(PA.stats.passes, 0)
		falsy(Mock.ns.Scheduler.IsRunning(PA.TICK))
		local titles = {}
		for _, section in ipairs(A().debugSections) do titles[section.title] = true end
		falsy(titles["Pre-aggro"], "no debug section")
		Mock.ns.Config.db.account.settings.mobs.preAggro = nil
	end)
end)

describe("class-aware advice switched off (M16.3, SPEC-04 CA-10)", function()
	before_boot(function(M)
		M.features = { rangebands = false }   -- it listens to SPELLS_CHANGED for itself (M21.3)
		M.player.class = "ROGUE"
		M.spells.Learn(25302, 1857)
	end)

	it("ships off: no listener, no spell event, no spell or class call, no book and no debug section", function()
		eq(A().Features.On("classadvice"), false)
		local B = Mock.ns.AbilityBook
		falsy(B.enabled)
		falsy(B.active)
		for _, event in ipairs({ "SPELLS_CHANGED", "LEARNED_SPELL_IN_SKILL_LINE", "PLAYER_LEVEL_UP",
			"PLAYER_TALENT_UPDATE", "SPELL_UPDATE_COOLDOWN", "SPELL_UPDATE_USABLE", "UPDATE_SHAPESHIFT_FORM" }) do
			eq(Mock.Listeners(event), 0, event)
			Mock.Fire(event)
		end
		Mock.ns.Config:Set("account.settings.coach.enabled", false)
		Mock.ns.Config:Set("account.settings.coach.enabled", true)
		local pull = Fight.new{ mobs = { { key = "boss", tokens = { "target" } } } }
		pull:at(0):start():threat("boss", "player", 900)
		pull:at(5):stop()
		pull:finish()
		local calls = 0
		for _, n in pairs(Mock.spells.calls) do calls = calls + n end
		eq(calls, 0, "no call of F1-F8")
		eq(B.Count(), 0)
		eq(#B.rows, 0)
		eq(B.stats.rebuilds, 0)
		local titles = {}
		for _, section in ipairs(A().debugSections) do titles[section.title] = true end
		falsy(titles.Advice, "no debug section")
	end)
end)

describe("tactical advice switched off (M17.3, SPEC-04 TA-13)", function()
	before_boot(function(M)
		M.features = { classadvice = true }
		M.units.Add("orc", { hostile = true, combat = true })
		M.player.class = "ROGUE"
		M.spells.Learn(1769, 8643)
	end)

	it("when off: no listener, no consumer, no cast or zone event, no call, no tactical row, no section", function()
		eq(A().Features.On("tactics"), false)
		eq(A().Features.Tactics(), false)
		truthy(A().Features.On("classadvice"), "class-aware advice is on")
		local W = Mock.ns.CastWatch
		falsy(W.enabled)
		falsy(W.active)
		eq(Mock.ns.Bus.ListenerCount("TACTIC_CHANGED"), 0)
		falsy(Mock.ns.Plates.Wanted("tactics"))
		Mock.plates.Show("nameplate1", "orc")
		Mock.tactics.Cast("nameplate1", "orc", "cast", { notInterruptible = false })
		Mock.Fire("ZONE_CHANGED_INDOORS")
		eq(Mock.Listeners("ZONE_CHANGED_INDOORS"), 0)
		eq(Mock.Listeners("UNIT_AURA"), 0)
		isNil(W.Fact("nameplate1"))
		eq(W.stats.locks, 0)
		for _, name in ipairs({ "UnitInRange", "UnitCreatureType", "IsOutdoors", "GetAuraSlots" }) do
			eq(Mock.tactics.calls[name] or 0, 0, name)
		end
		falsy(Mock.ns.AbilityBook.tactics)
		eq(#Mock.ns.AbilityBook.For("interrupt"), 0)
		for _, entry in ipairs(Mock.ns.AbilityBook.rows) do
			falsy(Mock.ns.Abilities.IsTactic(entry.row.kind), entry.row.row)
		end
		local titles = {}
		for _, section in ipairs(A().debugSections) do titles[section.title] = true end
		falsy(titles.Tactics, "no debug section")
	end)
end)
