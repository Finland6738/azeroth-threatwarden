-- Off means off, the core (M23.4, SPEC-03 §8.5, ADR 0034): a function the player turned off in the Features page registers no
-- game event, shows no frame, has no tick, reads nothing and writes nothing of its own, in a fight and between fights; turned on
-- again it works at once, in a fight too, without a /reload. One case per function of the groups *Monitor and alerts*, *Coach*,
-- *Announcement*, *Recording* and *Other mobs* of SPEC-03 §8.2 (the six of the Reports family, M23.4b, too), then what is shared (the roster and the
-- monitored mob stop with the last function that needs them), the Monitor window (it is the window, not the reading) and the
-- two defects that are corrected whatever the switch `featuretoggles` says.
--
-- A case plays a scene (a party, a pull) on fresh clients: `base` has everything on, `quiet` turns the function off before the
-- pull and `fight` in the middle of it, then on again. What it compares is what the scene leaves behind: the game events that
-- have a frame registered (Mock.AllEvents; AceEvent registers an event once, so an event another function still wants stays
-- registered, as in the client), the ticks of the Scheduler, the consumers of the readers and the frames on the screen
-- (Mock.VisibleFrames). Where a function reads or writes, its own test looks at that too.
--
-- The Reports family shows nothing in this scene (no recording yet): what its parts do with a recording and their windows
-- open is at the end of the file. M23.5 (the modules) adds its cases; a list below that changes with them is written out here
-- so that the change is seen.

local A = "account.settings."

local FEATURES = { featuretoggles = true, coachflee = true, timetopull = true, preaggro = true, ccannounce = true }

before_boot(function(M)
	M.shipped = true
	M.features = FEATURES
end)

local function ns() return Mock.ns end

local function set(path, value)
	local ok, why = ns().Config:Set(path, value)
	assert(ok, tostring(path) .. ": " .. tostring(why))
end

-- The settings that are off in a new installation, on, so that every function of the groups is on in the scene.
local function everythingOn()
	set(A .. "heatmap.raidFrames", true)
	set(A .. "announce.enabled", true)
	set("char.ui.mobs.window", true)
	set(A .. "mobs.preAggro", true)
	set(A .. "view.minimal", true)
	set(A .. "alerts.sound", true)
end

local function newPull()
	return Fight.new{
		player = { class = "MAGE", role = "DAMAGER", ranged = true },
		party = { { key = "tank", class = "WARRIOR", role = "TANK" }, { key = "healer", class = "PRIEST", role = "HEALER" } },
		mobs = { { key = "boss", tokens = { "target", "boss1" }, classification = "elite" },
			{ key = "add", tokens = { "nameplate1" }, classification = "elite" } },
	}
end

-- What the scene leaves behind now.
local function snapshot()
	local out = { events = Mock.AllEvents(), ticks = {}, consumers = {}, frames = Mock.VisibleFrames() }
	for _, name in ipairs(ns().Scheduler.Active()) do out.ticks[name] = true end
	for _, reader in ipairs({ "ThreatScanner", "MobTracker", "Plates" }) do
		for id in pairs(ns()[reader].consumers or {}) do out.consumers[reader .. ":" .. id] = true end
	end
	return out
end

-- The names in `a` that `b` has fewer of, sorted ("UNIT_PET x2" for two frames).
local function fewer(a, b)
	local out = {}
	for name, n in pairs(a) do
		local d = (type(n) == "number" and n or 1) - (type(b[name]) == "number" and b[name] or (b[name] and 1 or 0))
		if d > 0 then out[#out + 1] = name .. (d > 1 and (" x" .. d) or "") end
	end
	table.sort(out)
	return out
end

-- What `a` has and `b` has not: events (e:), ticks (t:), consumers (c:) and frames (f:), each list sorted.
local function lost(a, b)
	local out = {}
	for _, part in ipairs({ { "events", "e" }, { "ticks", "t" }, { "consumers", "c" } }) do
		for _, name in ipairs(fewer(a[part[1]], b[part[1]])) do out[#out + 1] = part[2] .. ":" .. name end
	end
	for _, name in ipairs(a.frames) do
		local found = false
		for _, other in ipairs(b.frames) do found = found or other == name end
		if not found then out[#out + 1] = "f:" .. name end
	end
	return out
end

-- Plays the scene. `change(ns)` is the player's choice, made `when` = "quiet" (before the pull), "fight" (in the middle of it)
-- or nil (never); `back(ns)` turns the function on again in the fight. Returns what the scene left: quiet, in the fight, on again.
local function play(change, when, back)
	Mock.pet.Summon{ key = "wolf" }
	everythingOn()
	local pull = newPull()
	Mock.Fire("GROUP_ROSTER_UPDATE")
	ns().Window:Open()
	Mock.Advance(2)
	if when == "quiet" then change(ns()) end
	local quiet = snapshot()
	pull:at(0):start():threat("boss", "tank", 1000)
	pull:at(1):threat("boss", "player", 950)
	pull:to(2)
	if when == "fight" then
		change(ns())
		Mock.Advance(1)
	end
	local fight = snapshot()
	local again
	if back then
		back(ns())
		Mock.Advance(1)
		again = snapshot()
	end
	return quiet, fight, again
end

-- Each function: the key that turns it off, and what it takes away from the scene, between fights (quiet) and in a fight.
-- SPELLS_CHANGED and PLAYER_TALENT_UPDATE are the ability book's alone here: the distance bands, which listen to them too,
-- are stopped with `near` and `group` off (M23.5).
local CASES = {
	{ id = "monitor", path = "features.monitor",
		quiet = { "e:COMPACT_UNIT_FRAME_PROFILES_LOADED", "e:CVAR_UPDATE", "t:preaggro", "t:raidoverlay", "c:MobTracker:window",
			"c:Plates:preaggro", "c:ThreatScanner:window", "f:AzerothThreatwardenRaidOverlay" },
		fight = { "e:COMPACT_UNIT_FRAME_PROFILES_LOADED", "e:CVAR_UPDATE", "c:MobTracker:window", "c:ThreatScanner:window",
			"f:AzerothThreatwardenRaidOverlay" },
		again = { "f:AzerothThreatwardenRaidOverlay" } },   -- the marks on the raid frames wait for the end of the fight
	{ id = "minimal", path = "view.minimal", quiet = {}, fight = {} },
	{ id = "heatRows", path = "heatmap.rows", quiet = {}, fight = {} },
	{ id = "heatRaid", path = "heatmap.raidFrames",
		quiet = { "e:COMPACT_UNIT_FRAME_PROFILES_LOADED", "t:raidoverlay", "f:AzerothThreatwardenRaidOverlay" },
		fight = { "e:COMPACT_UNIT_FRAME_PROFILES_LOADED", "f:AzerothThreatwardenRaidOverlay" },
		-- the game's raid frames are not read in a fight: the marks wait for its end, as when the setting is turned on there
		again = { "f:AzerothThreatwardenRaidOverlay" } },
	{ id = "alerts", path = "alerts.enabled", quiet = { "c:ThreatScanner:alerts" }, fight = { "c:ThreatScanner:alerts" } },
	{ id = "coach", path = "coach.enabled",
		quiet = { "e:LEARNED_SPELL_IN_SKILL_LINE", "e:PET_ATTACK_START", "e:PLAYER_ENTER_COMBAT", "e:PLAYER_LEVEL_UP", "e:PLAYER_TALENT_UPDATE", "e:SPELLS_CHANGED",
			"e:SPELL_UPDATE_COOLDOWN", "e:SPELL_UPDATE_USABLE", "e:START_AUTOREPEAT_SPELL", "e:UNIT_SPELLCAST_SENT",
			"e:UPDATE_SHAPESHIFT_FORM", "e:ZONE_CHANGED_INDOORS", "c:Plates:tactics" },
		fight = { "e:LEARNED_SPELL_IN_SKILL_LINE", "e:PLAYER_LEVEL_UP", "e:PLAYER_TALENT_UPDATE", "e:SPELLS_CHANGED", "e:SPELL_UPDATE_COOLDOWN", "e:SPELL_UPDATE_USABLE",
			"e:UPDATE_SHAPESHIFT_FORM", "e:ZONE_CHANGED_INDOORS", "c:Plates:tactics" } },
	{ id = "signals", path = "features.signals", quiet = {}, fight = {} },
	{ id = "coachPet", path = "features.coachPet",
		quiet = { "e:PET_ATTACK_START", "e:PLAYER_ENTER_COMBAT", "e:START_AUTOREPEAT_SPELL", "e:UNIT_SPELLCAST_SENT" }, fight = {} },
	{ id = "coachFlee", path = "features.coachFlee", quiet = {}, fight = {} },
	{ id = "advice", path = "advice.enabled",
		quiet = { "e:LEARNED_SPELL_IN_SKILL_LINE", "e:PLAYER_LEVEL_UP", "e:PLAYER_TALENT_UPDATE", "e:SPELLS_CHANGED", "e:SPELL_UPDATE_COOLDOWN", "e:SPELL_UPDATE_USABLE",
			"e:UPDATE_SHAPESHIFT_FORM", "e:ZONE_CHANGED_INDOORS", "c:Plates:tactics" },
		fight = { "e:LEARNED_SPELL_IN_SKILL_LINE", "e:PLAYER_LEVEL_UP", "e:PLAYER_TALENT_UPDATE", "e:SPELLS_CHANGED", "e:SPELL_UPDATE_COOLDOWN", "e:SPELL_UPDATE_USABLE",
			"e:UPDATE_SHAPESHIFT_FORM", "e:ZONE_CHANGED_INDOORS", "c:Plates:tactics" } },
	{ id = "tactics", path = "tactics.enabled", quiet = { "e:ZONE_CHANGED_INDOORS", "c:Plates:tactics" },
		fight = { "e:ZONE_CHANGED_INDOORS", "c:Plates:tactics" } },
	{ id = "announce", path = "announce.enabled", quiet = { "e:LOSS_OF_CONTROL_ADDED" }, fight = { "e:LOSS_OF_CONTROL_ADDED" } },
	{ id = "recording", path = "recording.enabled",
		quiet = { "e:ENCOUNTER_END", "e:ENCOUNTER_START", "e:PLAYER_DEAD", "e:UNIT_DIED" },
		fight = { "e:ENCOUNTER_END", "e:ENCOUNTER_START", "e:PLAYER_DEAD", "e:UNIT_DIED", "t:record", "c:ThreatScanner:recorder" },
		-- a fight that has begun is not recorded from the middle: the next one is
		again = { "t:record", "c:ThreatScanner:recorder" } },
	{ id = "mobs", path = "mobs.enabled",
		quiet = { "c:MobTracker:mobwindow", "c:ThreatScanner:mobwindow", "f:AzerothThreatwardenMobs" },
		fight = { "e:INSTANCE_ENCOUNTER_ENGAGE_UNIT", "e:PLAYER_FOCUS_CHANGED", "t:mobs", "c:MobTracker:mobwindow",
			"c:ThreatScanner:mobwindow", "f:AzerothThreatwardenMobs" } },
	{ id = "mobWindow", path = "char.ui.mobs.window", char = true,
		quiet = { "c:MobTracker:mobwindow", "c:ThreatScanner:mobwindow", "f:AzerothThreatwardenMobs" },
		fight = { "c:MobTracker:mobwindow", "c:ThreatScanner:mobwindow", "f:AzerothThreatwardenMobs" } },
	{ id = "timeToPull", path = "features.timeToPull", quiet = {}, fight = {} },
	{ id = "reports", path = "features.reports", quiet = {}, fight = {} },
	{ id = "aggroLost", path = "features.aggroLost", quiet = {}, fight = {} },
	{ id = "timeline", path = "features.timeline", quiet = {}, fight = {} },
	{ id = "replay", path = "features.replay", quiet = {}, fight = {} },
	{ id = "analytics", path = "features.analytics", quiet = {}, fight = {} },
	{ id = "export", path = "features.export", quiet = {}, fight = {} },
	{ id = "preAggro", path = "mobs.preAggro", quiet = { "e:CVAR_UPDATE", "t:preaggro", "c:Plates:preaggro" },
		fight = { "e:CVAR_UPDATE" } },
}

-- The scene with everything on, played in the first test of each group and kept for the two that follow it (the tests of a
-- group run in the order they are written, each on a fresh client).
local function checkBase(base)
	local quiet, fight = play(function() end, nil)
	base.quiet, base.fight = quiet, fight
	truthy(fight.ticks.threat, "the scanner reads")
	truthy(fight.ticks.record, "the recording runs")
	truthy(fight.ticks.mobs, "the other mobs are followed")
	truthy(quiet.ticks.raidoverlay, "the marks on the raid frames")
	truthy(quiet.consumers["ThreatScanner:window"], "the window wants the readings")
	truthy(quiet.consumers["ThreatScanner:alerts"], "the alerts want them too")
	truthy(ns().TargetTracker.enabled)
	truthy(ns().ThreatScanner.enabled)
end

for _, case in ipairs(CASES) do
	local path = case.char and case.path or (A .. case.path)
	local function off() set(path, false) end
	local function on() set(path, true) end
	local base = {}

	describe("turning off " .. case.id, function()
		it("has the whole scene to compare with", function() checkBase(base) end)

		it("takes away, between fights, only its own events, ticks, consumers and frames", function()
			local quiet, fight = play(off, "quiet")
			deepEq(lost(base.quiet, quiet), case.quiet, "quiet")
			deepEq(lost(base.fight, fight), case.fight, "fight")
			deepEq(lost(quiet, base.quiet), {}, "nothing is gained when quiet")
			deepEq(lost(fight, base.fight), {}, "nothing is gained in the fight")
			eq(#Mock.errors, 0)
		end)

		it("goes at once in a fight, and comes back at once, without a /reload", function()
			local _, fight, again = play(off, "fight", on)
			deepEq(lost(base.fight, fight), case.fight, "turned off in the fight")
			deepEq(lost(fight, base.fight), {}, "nothing is gained")
			deepEq(lost(base.fight, again), case.again or {}, "on again")
			deepEq(lost(again, base.fight), {}, "nothing more than before")
			eq(#Mock.errors, 0)
		end)
	end)
end

---------------------------------------------------------------------------------------------------------------------
-- The Monitor window is the window, not the reading of the threat (SPEC-03 §8.5)
---------------------------------------------------------------------------------------------------------------------
local function W() return ns().Window end
local function SW() return ns().SettingsWindow end
local function sessions() return AzerothThreatwardenDB.sessions end
local function say(line)
	Mock.ClearOutput()
	truthy(Mock.Slash(line), line)
	return Mock.PlainOutput()
end

local function fightFor(seconds)
	local pull = newPull()
	pull:at(0):start():threat("boss", "tank", 1000):threat("boss", "player", { raw = 500, scaled = 40 })
	pull:at(seconds):stop()
	return pull
end

describe("the Monitor window off", function()
	it("has no Monitor tab: the window, the minimap button and the Compartment open Reports", function()
		set(A .. "features.monitor", false)
		falsy(W().MonitorWanted())
		W():Open()
		truthy(W():IsShown())
		eq(W():Tab(), "reports")
		truthy(W():Frame().tabs.wide.hidden.monitor, "the tab is not drawn")
		W():Close()
		falsy(W():IsShown())
		Mock.Fire("PLAYER_LOGIN")   -- nothing new at a second login of the launcher
		AzerothThreatwarden_OnAddonCompartmentClick(nil, "LeftButton")
		truthy(W():IsShown())
		eq(W():Tab(), "reports")
		AzerothThreatwarden_OnAddonCompartmentClick(nil, "LeftButton")
		falsy(W():IsShown())
		ns().Launcher.Click("LeftButton")
		truthy(W():IsShown())
		falsy(SW().IsShown())
		eq(#Mock.errors, 0)
	end)

	it("opens the Features page when the reports are off too: a click never does nothing", function()
		set(A .. "features.monitor", false)
		set(A .. "features.reports", false)
		W():Close()
		say("/atw")
		falsy(W():IsShown())
		truthy(SW().IsShown())
		eq(ns().Config:Get("char.ui.lastPage"), "features")
		SW().Close()
		ns().Launcher.Click("LeftButton")
		truthy(SW().IsShown())
		SW().Close()
		say("/atw show")
		truthy(SW().IsShown())
	end)

	it("writes nothing that was saved: the tab and the window are as the player left them", function()
		W():ShowMonitor()
		eq(W():Tab(), "monitor")
		truthy(AzerothThreatwardenCharDB.ui.shown)
		local tab = AzerothThreatwardenCharDB.ui.lastTab
		set(A .. "features.monitor", false)
		contains(AzerothThreatwarden.Diagnostics.Report(), "the Monitor window is turned off in the Features page")
		eq(W():Tab(), "reports", "the window went to Reports")
		truthy(W():IsShown())
		eq(AzerothThreatwardenCharDB.ui.lastTab, tab)
		truthy(AzerothThreatwardenCharDB.ui.shown)
		set(A .. "features.monitor", true)
		eq(W():Tab(), "monitor", "and comes back to the tab it left")
		truthy(W():IsShown())
		eq(AzerothThreatwardenCharDB.ui.lastTab, tab)
	end)

	it("closes a window that has nothing else to show, and shows it again when the Monitor is back", function()
		W():ShowMonitor()
		set(A .. "features.reports", false)
		set(A .. "features.monitor", false)
		falsy(W():IsShown())
		truthy(AzerothThreatwardenCharDB.ui.shown, "closed by the switch, not by the player")
		set(A .. "features.monitor", true)
		truthy(W():IsShown())
		eq(W():Tab(), "monitor")
	end)

	for _, rule in ipairs({ "auto", "always", "combat" }) do
		it("is not opened by the rule " .. rule .. " (In group or combat, Always, In combat only)", function()
			set(A .. "monitor.show", rule)
			W():Close()
			set(A .. "features.monitor", false)
			eq(W().ShowMode(), "manual")
			local pull = fightFor(3)
			pull:to(1)
			falsy(W():IsShown(), "in the fight")
			pull:finish()
			Mock.Advance(1)
			falsy(W():IsShown(), "after it")
			eq(ns().Config:Get(A .. "monitor.show"), rule, "the setting stays saved")
		end)
	end

	it("comes back at once with the rule, in the middle of a fight too", function()
		set(A .. "monitor.show", "auto")
		set(A .. "features.monitor", false)
		W():Close()
		local pull = fightFor(6)
		pull:to(1)
		falsy(W():IsShown())
		set(A .. "features.monitor", true)
		truthy(W():IsShown(), "opened by the rule of the fight that is on")
		eq(W():Tab(), "monitor")
		pull:finish()
	end)

	it("still records a fight, with the Coach, the alerts and the other mobs going on", function()
		set(A .. "features.monitor", false)
		Mock.pet.Summon{ key = "wolf" }
		local pull = fightFor(8)
		pull:to(4)
		truthy(ns().Recorder.current, "a session is open")
		truthy(ns().Scheduler.IsRunning("record"))
		truthy(ns().Scheduler.IsRunning("threat"), "read for the recording and the alerts, not for the window")
		falsy(ns().ThreatScanner.consumers.window)
		falsy(ns().MobTracker.consumers.window)
		truthy(ns().ThreatScanner.consumers.recorder)
		pull:finish()
		Mock.Advance(6)
		eq(#sessions(), 1)
		eq(sessions()[1].state, "complete")
		eq(W():Tab(), "reports", "the window has no Monitor tab to show")
		eq(#Mock.errors, 0)
	end)

	it("answers /atw demo and /atw view that it is off, and the Settings button too", function()
		set(A .. "features.monitor", false)
		local off = ns().L.CMD_FEATURE_OFF:format(ns().L.FEATURE_MONITOR)
		contains(say("/atw demo"), off)
		contains(say("/atw demo stop"), off)
		contains(say("/atw view"), off)
		falsy(ns().Demo.IsActive())
		local ok, why = ns().Demo.Start()
		falsy(ok)
		eq(why, "window")
		contains(say("/atw focus"), off, "the list of the Dungeon Focus is in the window")
		set("char.ui.mobs.window", true)
		set(A .. "mobs.enabled", true)
		falsy(say("/atw focus"):find(off, 1, true), "the mob window does not need it")
		truthy(ns().MobWindow.IsShown())
		set(A .. "features.monitor", true)
		truthy(ns().Demo.Start())
		ns().Demo.Stop()
	end)

	it("stops a demo that is running", function()
		truthy(ns().Demo.Start())
		truthy(ns().Demo.IsActive())
		set(A .. "features.monitor", false)
		falsy(ns().Demo.IsActive())
		falsy(ns().Scheduler.IsRunning("demo"))
	end)

	it("takes the Monitor out of the menu of the button", function()
		local function texts()
			local out = {}
			for _, item in ipairs(ns().Shortcuts.MenuItems()) do out[#out + 1] = item.text end
			return out
		end
		eq(#texts(), 4)
		eq(texts()[1], ns().L.TAB_MONITOR)
		set(A .. "features.monitor", false)
		eq(#texts(), 3)
		eq(texts()[1], ns().L.MENU_LAST_REPORT)
		set(A .. "features.monitor", true)
		eq(#texts(), 4)
	end)

	it("is not asked for at login: the window left open comes back on Reports, never the Settings", function()
		W():ShowMonitor()
		set(A .. "features.monitor", false)
		Mock.Reload()
		falsy(W().MonitorWanted())
		truthy(W():IsShown())
		eq(W():Tab(), "reports")
		falsy(SW().IsShown())
		set(A .. "features.reports", false)
		Mock.Reload()
		falsy(W():IsShown())
		falsy(SW().IsShown())
	end)

	it("asks its readers nothing: the window consumers are gone at once", function()
		W():ShowMonitor()
		Mock.Advance(1)
		truthy(ns().ThreatScanner.consumers.window)
		set(A .. "features.monitor", false)
		falsy(ns().ThreatScanner.consumers.window)
		falsy(ns().MobTracker.consumers.window)
		set(A .. "features.monitor", true)
		truthy(ns().ThreatScanner.consumers.window)
	end)
end)

describe("the Monitor window off, with the other functions that need it", function()
	it("takes with it the minimal view, the heat of the rows, the marks on the raid frames and the pre-aggro count", function()
		set(A .. "view.minimal", true)
		set(A .. "heatmap.rows", true)
		set(A .. "heatmap.raidFrames", true)
		set(A .. "mobs.preAggro", true)
		local pull = fightFor(6)
		pull:to(1)
		truthy(ns().Clutter.Minimal(), "the minimal view")
		truthy(ns().Heatmap.RowsOn(), "the heat of the rows")
		truthy(ns().RaidOverlay.Active(), "the marks")
		truthy(ns().PreAggro.settingOn, "the count")
		set(A .. "features.monitor", false)
		falsy(ns().Clutter.Minimal())
		falsy(ns().Heatmap.RowsOn())
		falsy(ns().RaidOverlay.Active())
		falsy(ns().PreAggro.settingOn)
		set(A .. "features.monitor", true)
		truthy(ns().Heatmap.RowsOn())
		truthy(ns().RaidOverlay.Active())
		pull:finish()
	end)
end)

---------------------------------------------------------------------------------------------------------------------
-- The recording
---------------------------------------------------------------------------------------------------------------------
local function savedSessions() return Mock.ns.Config.Copy(sessions()) end

describe("the recording off", function()
	it("opens no session, writes nothing in the sessions and keeps no tick", function()
		set(A .. "recording.enabled", false)
		local before = savedSessions()
		for _, event in ipairs({ "UNIT_DIED", "PLAYER_DEAD", "ENCOUNTER_START", "ENCOUNTER_END" }) do
			eq(Mock.Listeners(event), 0, event)
		end
		falsy(ns().Recorder.listening)
		local pull = fightFor(8)
		pull:to(4)
		isNil(ns().Recorder.current)
		falsy(ns().Scheduler.IsRunning("record"))
		falsy(ns().ThreatScanner.consumers.recorder)
		pull:finish()
		Mock.Advance(6)
		deepEq(sessions(), before)
		eq(ns().Recorder.stats.opened, 0)
		eq(ns().Recorder.stats.lastSkip, "off")
	end)

	it("closes and keeps the session that was open", function()
		local pull = fightFor(12)
		pull:to(6)
		truthy(ns().Recorder.current)
		set(A .. "recording.enabled", false)
		isNil(ns().Recorder.current)
		falsy(ns().Scheduler.IsRunning("record"))
		eq(#sessions(), 1)
		eq(sessions()[1].state, "complete")
		local function record(s) return { s.ev, s.cols, s.n, s.ne, s.dur, s.fight, s.state } end   -- the summary comes later, from the report
		local kept = record(sessions()[1])
		pull:finish()
		Mock.Advance(10)
		eq(#sessions(), 1)
		deepEq(record(sessions()[1]), kept, "nothing more is written, the session is as it was closed")
		for _, event in ipairs({ "UNIT_DIED", "PLAYER_DEAD", "ENCOUNTER_START", "ENCOUNTER_END" }) do
			eq(Mock.Listeners(event), 0, event)
		end
	end)

	it("records again from the next fight when it is turned on, events at once", function()
		set(A .. "recording.enabled", false)
		local pull = fightFor(6)
		pull:finish()
		Mock.Advance(6)
		eq(#sessions(), 0)
		set(A .. "recording.enabled", true)
		for _, event in ipairs({ "UNIT_DIED", "PLAYER_DEAD", "ENCOUNTER_START", "ENCOUNTER_END" }) do
			eq(Mock.Listeners(event), 1, event)
		end
		pull:at(20):start():threat("boss", "tank", 1000):threat("boss", "player", { raw = 500, scaled = 40 })
		pull:at(26):stop()
		pull:finish()
		Mock.Advance(6)
		eq(#sessions(), 1)
	end)

	it("does not touch the monitor, the alerts or the Coach", function()
		set(A .. "recording.enabled", false)
		local pull = fightFor(8)
		pull:to(3)
		truthy(ns().Scheduler.IsRunning("threat"))
		truthy(ns().TargetTracker.mobKey)
		pull:finish()
	end)
end)

---------------------------------------------------------------------------------------------------------------------
-- The role signals
---------------------------------------------------------------------------------------------------------------------
-- The player's threat falls at 5 s (90 % to 40 %): a drop with the signals on.
local function dropFight()
	local pull = Fight.new{
		player = { class = "MAGE", role = "DAMAGER", ranged = true },
		party = { { key = "tank", role = "TANK" }, { key = "rogue", class = "ROGUE", role = "DAMAGER" } },
		mobs = { { key = "boss", tokens = { "target", "boss1" }, classification = "worldboss" } },
	}
	pull:at(0):start():threat("boss", "tank", 1000):threat("boss", "player", { raw = 900, scaled = 90 })
		:threat("boss", "rogue", { raw = 300, scaled = 30 })
	pull:at(5):threat("boss", "player", { raw = 400, scaled = 40 })
	pull:at(8):stop()
	return pull
end

describe("the role signals off", function()
	it("work with the switch on: a drop is followed, born and in the report", function()
		local seen = {}
		ns().Bus.On("THREAT_DROP", function() seen[#seen + 1] = true end)
		local pull = dropFight()
		pull:to(7)
		truthy(ns().ThreatDrop.On())
		truthy(ns().Coach.SignalOn("drop"))
		eq(#seen, 1)
		pull:finish()
		Mock.Advance(6)
		local got
		ns().Report.Build(sessions()[1].id, function(report) got = report end)
		for _ = 1, 60 do Mock.Advance(0.05) end
		notNil(got)
		notNil(got.drops, "the report has its drops")
	end)

	it("follow nothing, make no drop, and the report has no drops row", function()
		set(A .. "features.signals", false)
		falsy(ns().ThreatDrop.On())
		falsy(ns().Coach.SignalOn())
		falsy(ns().Coach.SignalOn("drop"))
		local seen = {}
		ns().Bus.On("THREAT_DROP", function() seen[#seen + 1] = true end)
		local pull = dropFight()
		pull:to(7)
		eq(#seen, 0)
		eq(ns().ThreatDrop.updates, 0, "not one reading was looked at")
		for i = 1, #ns().ThreatDrop.series do eq(ns().ThreatDrop.series[i].n, 0) end
		pull:finish()
		Mock.Advance(6)
		eq(#sessions(), 1, "the fight is recorded all the same")
		local got
		ns().Report.Build(sessions()[1].id, function(report) got = report end)
		for _ = 1, 60 do Mock.Advance(0.05) end
		notNil(got)
		isNil(got.drops)
		eq(#Mock.errors, 0)
	end)

	it("forget the series when turned off in a fight, and follow again when turned on", function()
		local pull = dropFight()
		pull:to(3)
		truthy(ns().ThreatDrop.updates > 0)
		set(A .. "features.signals", false)
		local at = ns().ThreatDrop.updates
		pull:to(4)
		eq(ns().ThreatDrop.updates, at)
		for i = 1, #ns().ThreatDrop.series do eq(ns().ThreatDrop.series[i].n, 0) end
		set(A .. "features.signals", true)
		pull:to(6)
		truthy(ns().ThreatDrop.updates > at)
		pull:finish()
	end)

	it("go with the Coach they need, when the page counts; without the page they do not", function()
		set(A .. "coach.enabled", false)
		falsy(ns().ThreatDrop.On())
		falsy(ns().Coach.SignalOn())
		set(A .. "coach.enabled", true)
		truthy(ns().ThreatDrop.On())
	end)

	it("disable the three controls of the Signals card, and say why", function()
		ns().Window:OpenPage("settings")
		local view = SW().View()
		view:Refresh()
		local f = view.settings
		for _, id in ipairs({ "sigOtherMob", "sigSpread", "sigDrop" }) do truthy(f[id].control:IsEnabled(), id) end
		set(A .. "features.signals", false)
		view:Refresh()
		local why = ns().L.WHY_OFF_FEATURE:format(ns().L.FEATURE_SIGNALS)
		for _, id in ipairs({ "sigOtherMob", "sigSpread", "sigDrop" }) do
			falsy(f[id].control:IsEnabled(), id)
			eq(ns().Settings.OnDisabledHover(id), why, id)
		end
		set(A .. "features.signals", true)
		view:Refresh()
		for _, id in ipairs({ "sigOtherMob", "sigSpread", "sigDrop" }) do
			truthy(f[id].control:IsEnabled(), id)
			isNil(ns().Settings.OnDisabledHover(id), id)
		end
		set(A .. "coach.enabled", false)
		view:Refresh()
		eq(ns().Settings.OnDisabledHover("sigDrop"), ns().L.WHY_OFF_COACH, "the Coach comes first")
	end)
end)

---------------------------------------------------------------------------------------------------------------------
-- The signs of the pet and of the health, and the Coach off
---------------------------------------------------------------------------------------------------------------------
local function CS() return ns().CoachSigns end

local function humanoid(on) ns().Abilities.CREATURE.humanoid = on and 11 or nil end

local function orc()
	Mock.units.Add("orc", { hostile = true, creature = { name = "Humanoid", id = 11 }, health = 20, maxHealth = 100 })
	Mock.units.SetToken("target", "orc")
end

describe("the pet's signs off", function()
	it("register no game event with a pet out of combat, read no pet and hold never", function()
		Mock.pet.Summon{ key = "wolf" }
		truthy(CS().PetOn())
		truthy(CS().registered.UNIT_PET and CS().registered.PET_ATTACK_START)
		set(A .. "features.coachPet", false)
		falsy(CS().PetOn())
		isNil(next(CS().registered), "nothing registered by the signs")
		local calls = Mock.pet.calls
		Mock.pet.EnterCombat()
		Mock.pet.Attack()
		Mock.pet.PlayerActs("cast")
		Mock.Advance(1)
		eq(Mock.pet.calls, calls, "the pet bar was not read")
		falsy(CS().PetPulled(Mock.ns.Compat.Now()))
		falsy(CS().OnPet("mob:a", "target", Mock.ns.Compat.Now()))
	end)

	it("come back at once, with the pet that is there, without a /reload", function()
		set(A .. "features.coachPet", false)
		Mock.pet.Summon{ key = "wolf" }
		isNil(next(CS().registered))
		set(A .. "features.coachPet", true)
		truthy(CS().registered.UNIT_PET and CS().registered.PET_ATTACK_START)
	end)

	it("say so to the Coach, which looks again", function()
		local told = 0
		ns().Bus.On("COACH_SIGN_CHANGED", function() told = told + 1 end)
		set(A .. "features.coachPet", false)
		eq(told, 1)
		set(A .. "features.coachPet", true)
		eq(told, 2)
	end)
end)

describe("the sign of the health off (the switch coachflee is on in this scene)", function()
	it("reads no health, and holds never; on again it reads", function()
		humanoid(true)
		orc()
		local reads = 0
		local plain = UnitHealth
		UnitHealth = function(...) reads = reads + 1 return plain(...) end
		truthy(CS().FleeOn())
		set(A .. "features.coachFlee", false)
		falsy(CS().FleeOn())
		falsy(CS().MayFlee("mob:a", "target", Mock.ns.Compat.Now()))
		eq(reads, 0)
		set(A .. "features.coachFlee", true)
		truthy(CS().MayFlee("mob:a", "target", Mock.ns.Compat.Now()))
		eq(reads, 1)
		UnitHealth = plain
		humanoid(nil)
	end)
end)

describe("the Coach off, with a pet (the defect of v0.22.0, corrected whatever the page says)", function()
	before_boot(function(M)
		M.shipped = true
		M.features = { coachflee = true, timetopull = true }   -- the switch `featuretoggles` off
	end)

	it("registers no game event of the pet's signs, and again when it is turned on", function()
		Mock.pet.Summon{ key = "wolf" }
		truthy(CS().registered.UNIT_PET and CS().registered.UNIT_FLAGS)
		set(A .. "coach.enabled", false)
		isNil(next(CS().registered), "nothing registered by the signs")
		set(A .. "coach.enabled", true)
		truthy(CS().registered.UNIT_PET and CS().registered.UNIT_FLAGS)
	end)

	it("and the recording off writes nothing and registers none of its five events", function()
		set(A .. "recording.enabled", false)
		for _, event in ipairs({ "UNIT_DIED", "PLAYER_DEAD", "ENCOUNTER_START", "ENCOUNTER_END" }) do
			eq(Mock.Listeners(event), 0, event)
		end
		fightFor(6):finish()
		Mock.Advance(6)
		eq(#sessions(), 0)
	end)
end)

---------------------------------------------------------------------------------------------------------------------
-- The time to pull
---------------------------------------------------------------------------------------------------------------------
describe("the time to pull off (the switch timetopull is on in this scene)", function()
	it("is not worked out, and the rings and the numbers go; on again they come back", function()
		set(A .. "mobs.enabled", true)
		local pull = newPull()
		pull:at(0):start():threat("boss", "tank", 1000):threat("boss", "player", { raw = 500, scaled = 50 })
			:threat("add", "tank", 1000):threat("add", "player", { raw = 400, scaled = 40 })
		pull:to(3)
		truthy(ns().MobRisk.TimeToPullOn())
		truthy(ns().MobTracker.TimeToPullOn())
		set(A .. "features.timeToPull", false)
		falsy(ns().MobRisk.TimeToPullOn())
		falsy(ns().MobTracker.TimeToPullOn())
		local list, n = ns().MobTracker.List()
		for i = 1, n do
			isNil(list[i].pullIn, "no time to pull")
			isNil(list[i].pullUnit)
		end
		pull:to(5)
		for i = 1, n do isNil(list[i].pullIn) end
		set(A .. "features.timeToPull", true)
		truthy(ns().MobRisk.TimeToPullOn())
		truthy(ns().MobTracker.TimeToPullOn())
		pull:finish()
		eq(#Mock.errors, 0)
	end)

	it("goes with the other mobs it needs, when the page counts", function()
		truthy(ns().MobRisk.TimeToPullOn())
		set(A .. "mobs.enabled", false)
		falsy(ns().MobRisk.TimeToPullOn())
		set(A .. "mobs.enabled", true)
		truthy(ns().MobRisk.TimeToPullOn())
	end)
end)

---------------------------------------------------------------------------------------------------------------------
-- What is shared stops with the last function that needs it (FT-10, SPEC-03 §8.5)
---------------------------------------------------------------------------------------------------------------------
-- The functions that need the monitored mob and the roster: the Monitor window, the alerts, the Coach, the recording, the marks
-- on the raid frames and the other mobs (the threat on the plates and the cursor are of M23.5; the modules are not loaded here).
local READERS = { A .. "features.monitor", A .. "alerts.enabled", A .. "coach.enabled", A .. "recording.enabled",
	A .. "heatmap.raidFrames", A .. "mobs.enabled" }

local function threatReads()
	local n = 0
	for _, count in pairs(Mock.threat.calls) do n = n + count end
	return n
end

describe("the roster and the monitored mob", function()
	before_boot(function(M)
		M.shipped = true
		M.features = FEATURES
		M.addons = { AzerothThreatwarden_Plateswarden = false, AzerothThreatwarden_Vigilwarden = false }
	end)

	local function allOff(except)
		for _, path in ipairs(READERS) do
			if path ~= except then set(path, false) end
		end
	end

	it("work while one function needs them, and stop with the last", function()
		set(A .. "heatmap.raidFrames", false)
		truthy(ns().TargetTracker.enabled)
		truthy(ns().ThreatScanner.enabled)
		eq(Mock.Listeners("PLAYER_TARGET_CHANGED"), 1)
		eq(Mock.Listeners("UNIT_TARGET"), 1)
		for i, path in ipairs(READERS) do
			if path ~= A .. "heatmap.raidFrames" then
				set(path, false)
				local last = i == #READERS
				eq(ns().TargetTracker.enabled, not last, path)
				eq(ns().ThreatScanner.enabled, not last, path)
			end
		end
		eq(Mock.Listeners("PLAYER_TARGET_CHANGED"), 0)
		eq(Mock.Listeners("UNIT_TARGET"), 0)
		eq(#ns().Scheduler.Active(), 0, "no tick: " .. table.concat(ns().Scheduler.Active(), ", "))
		isNil(ns().TargetTracker.mobKey)
		eq(#Mock.errors, 0)
	end)

	it("read nothing in a fight, and the mob is not followed, when nothing needs them", function()
		allOff()
		local reads = threatReads()
		local pull = newPull()
		pull:at(0):start():threat("boss", "tank", 1000):threat("boss", "player", { raw = 500, scaled = 50 })
		pull:to(3)
		eq(threatReads(), reads, "not one threat read")
		falsy(ns().Scheduler.IsRunning("threat"))
		isNil(ns().TargetTracker.mobKey)
		eq(#sessions(), 0)
		pull:finish()
		eq(#Mock.errors, 0)
	end)

	it("start again with the first function that turns on, in the middle of a fight", function()
		set(A .. "alerts.sound", true)   -- the alerts read with the window closed only for their sound
		allOff()
		local pull = newPull()
		pull:at(0):start():threat("boss", "tank", 1000):threat("boss", "player", { raw = 500, scaled = 50 })
		pull:to(3)
		falsy(ns().ThreatScanner.enabled)
		set(A .. "alerts.enabled", true)
		truthy(ns().TargetTracker.enabled)
		truthy(ns().ThreatScanner.enabled)
		notNil(ns().TargetTracker.mobKey, "the target is the monitored mob at once")
		Mock.Advance(1)
		truthy(ns().Scheduler.IsRunning("threat"))
		truthy(ns().ThreatScanner.consumers.alerts)
		truthy(ns().ThreatScanner.count >= 3, "the roster was read again")
		pull:finish()
		eq(#Mock.errors, 0)
	end)

	it("start again with the recording alone, for the next fight", function()
		allOff()
		set(A .. "recording.enabled", true)
		truthy(ns().ThreatScanner.enabled)
		local pull = fightFor(8)
		pull:finish()
		Mock.Advance(6)
		eq(#sessions(), 1)
	end)

	it("follow a consumer of the scanner, whatever the functions say", function()
		allOff()
		falsy(ns().ThreatScanner.enabled)
		ns().ThreatScanner.Want("plates", true)
		truthy(ns().ThreatScanner.enabled)
		truthy(ns().TargetTracker.enabled)
		ns().ThreatScanner.Want("plates", false)
		falsy(ns().ThreatScanner.enabled)
		falsy(ns().TargetTracker.enabled)
	end)

	it("let go of the pinned mob and tell it when they stop", function()
		set(A .. "mobs.enabled", true)
		local told = {}
		ns().Bus.On("TARGET_CHANGED", function(key) told[#told + 1] = key or "none" end)
		local pull = newPull()
		pull:at(0):start():threat("boss", "tank", 1000):threat("boss", "player", { raw = 500, scaled = 50 })
		pull:to(2)
		notNil(ns().TargetTracker.mobKey)
		allOff()
		isNil(ns().TargetTracker.mobKey)
		eq(told[#told], "none", "TARGET_CHANGED(nil)")
		pull:finish()
	end)
end)

---------------------------------------------------------------------------------------------------------------------
-- Without the page (the switch featuretoggles off) the addon is as it was
---------------------------------------------------------------------------------------------------------------------
describe("without the Features page", function()
	before_boot(function(M)
		M.shipped = true
		M.features = { coachflee = true, timetopull = true, preaggro = true, ccannounce = true, featuretoggles = false }
	end)
	local base = {}

	it("has the whole scene to compare with", function()
		local quiet, fight = play(function() end, nil)
		base.quiet, base.fight = quiet, fight
		falsy(ns().FeatureToggles.Active())
	end)

	it("counts none of the five new keys: not the window, the signals, the pet, the health nor the time to pull", function()
		local function offKeys()
			for _, key in ipairs({ "monitor", "signals", "coachPet", "coachFlee", "timeToPull" }) do
				set(A .. "features." .. key, false)
			end
		end
		local quiet, fight = play(offKeys, "quiet")
		deepEq(lost(base.quiet, quiet), {})
		deepEq(lost(base.fight, fight), {})
		truthy(ns().Window.MonitorWanted() == true)
		truthy(ns().ThreatDrop.On())
		truthy(ns().MobRisk.TimeToPullOn())
		truthy(CS().PetOn())
		truthy(CS().FleeOn())
		eq(#Mock.errors, 0)
	end)

	it("and the signals do not need the Coach, as before", function()
		set(A .. "coach.enabled", false)
		truthy(ns().ThreatDrop.On())
	end)
end)

---------------------------------------------------------------------------------------------------------------------
-- The Reports family (M23.4b): nothing of the saved recordings changes, and the parts stop in a fight too
---------------------------------------------------------------------------------------------------------------------
local FAMILY = { "reports", "aggroLost", "timeline", "replay", "analytics", "export" }

describe("the Reports family off", function()
	-- A recorded fight, with its report open and the replay on it.
	local function watching()
		local pull = fightFor(12)
		pull:finish()
		Mock.Advance(10)
		eq(#sessions(), 1)
		local id = sessions()[1].id
		W():Open()
		truthy(W():SelectTab("reports"))
		local view = W():Frame().pages.reports.view
		view:Select(id)
		Mock.Advance(1)
		truthy(ns().ReplayWindow.Open(id))
		Mock.Advance(1)
		return view, id, pull
	end
	-- A second fight of the same party: it starts `at` seconds into the scene and goes on for eight.
	local function again(pull, at)
		pull:at(at):start():threat("boss", "tank", 1000):threat("boss", "player", { raw = 500, scaled = 40 })
		pull:at(at + 8):stop()
		return pull
	end

	for _, id in ipairs(FAMILY) do
		it("leaves the recordings as they are with " .. id .. " turned off and on, out of and in a fight", function()
			local _, _, first = watching()
			local before = savedSessions()
			set(A .. "features." .. id, false)
			Mock.Advance(2)
			set(A .. "features." .. id, true)
			Mock.Advance(2)
			deepEq(sessions(), before)
			local pull = again(first, 40)
			pull:to(43)
			before = Mock.ns.Config.Copy(sessions()[1])
			set(A .. "features." .. id, false)
			Mock.Advance(1)
			set(A .. "features." .. id, true)
			Mock.Advance(1)
			deepEq(sessions()[1], before)
			pull:finish()
			eq(#Mock.errors, 0)
		end)
	end

	it("leaves no tick and no replay with the whole family off, and records all the same", function()
		local _, _, first = watching()
		set(A .. "features.reports", false)
		falsy(ns().ReplayWindow.IsShown())
		falsy(ns().Scheduler.IsRunning("replay"))
		for _, id in ipairs(FAMILY) do falsy(ns().ReportGates.On(id), id) end
		again(first, 40):finish()
		Mock.Advance(10)
		eq(#sessions(), 2)
		isNil(ns().Report.Cached())
		set(A .. "features.reports", true)
		for _, id in ipairs(FAMILY) do truthy(ns().ReportGates.On(id), id) end
		eq(#Mock.errors, 0)
	end)

	it("is not asked about in a tick: the answers are kept", function()
		local asked = 0
		local FT = ns().FeatureToggles
		ns().ReportGates.On("reports")
		local plain = FT.IsOn
		FT.IsOn = function(...) asked = asked + 1 return plain(...) end
		for _ = 1, 20 do
			for _, id in ipairs(FAMILY) do ns().ReportGates.On(id) end
		end
		FT.IsOn = plain
		eq(asked, 0)
	end)
end)

---------------------------------------------------------------------------------------------------------------------
-- The two modules (M23.5): Plateswarden and Vigilwarden, the sixteen functions, then everything off
---------------------------------------------------------------------------------------------------------------------
-- A scene of their own: a party in a party instance, a mob behind the camera near its aggro radius out of combat (the
-- panel, the hint, the rest guard, the mark), then a pull with a loose mob (the badges, the advice, the call icon), the
-- pointer on an enemy (the label near the cursor) and fire under the player's feet (the pool alert). The same moments are
-- looked at out of combat (`before`), in the fight and after it (`after`): a function's `works` answers whether what it
-- draws is there at the moments where it has something to show.
local MODULE_P, MODULE_V = "AzerothThreatwarden_Plateswarden", "AzerothThreatwarden_Vigilwarden"

local MODULE_FEATURES = { featuretoggles = true, coachflee = true, timetopull = true, preaggro = true, ccannounce = true,
	poolalert = true }

local RANGE_ITEMS = { { 8149, 5 }, { 17626, 10 }, { 4559, 15 }, { 10645, 20 }, { 13289, 25 }, { 835, 30 }, { 18904, 35 },
	{ 4945, 40 }, { 221316, 45 }, { 1251, 15 }, { 17757, 20 }, { 954, 30 }, { 1713, 40 } }

local function moduleWorld(M)
	M.shipped = true
	M.features = MODULE_FEATURES
	for _, row in ipairs(RANGE_ITEMS) do M.ranges.Item(row[1], row[2]) end
	M.instance.Set({ type = "party" })
end

local function part(name) return Mock.moduleNs[MODULE_V][name] end
local function plate(i) return ns().PlateFrames.ForUnit("nameplate" .. i) end
local function visible(frame) return frame ~= nil and frame:IsShown() == true end
local function anyPlate(fn)
	for i = 1, 3 do
		local f = plate(i)
		if f and fn(f) then return true end
	end
	return false
end

-- The settings that are off in a new installation, on.
local function modulesOn()
	everythingOn()
	for _, path in ipairs({ "vigil.cursor.enabled", "vigil.flash.enabled", "vigil.proximity.enabled", "vigil.proximity.sound",
		"vigil.direction.enabled", "vigil.group.enabled", "vigil.group.dps", "vigil.pool.enabled", "plates.vigilMark" }) do
		set(A .. path, true)
	end
end

local function modulePull()
	return Fight.new{
		player = { class = "MAGE", role = "DAMAGER", ranged = true },
		party = { { key = "tank", class = "WARRIOR", role = "TANK" }, { key = "healer", class = "PRIEST", role = "HEALER" } },
		mobs = { { key = "boss", tokens = { "target" }, classification = "elite" }, { key = "add", classification = "elite" } },
	}
end

-- Plays the module scene. `change` is the player's choice, made `when` = "quiet" (before anything is looked at) or
-- "fight"; `back` turns the function on again in the fight. `see()` is asked at each moment. Returns a table of
-- { snap, seen } for "before", "fight", "again" (with `back`) and "after".
local function playModules(see, change, when, back)
	Mock.units.Get("player").position = { 0, 0, 1 }
	modulesOn()
	local pull = modulePull()
	for _, key in ipairs({ "tank", "healer" }) do
		local def = Mock.units.Get(key)
		def.distance, def.position = 12, { 12, 0, 1 }
	end
	Mock.raidFrames.Party({ "party1", "party2" })
	Mock.Fire("GROUP_ROSTER_UPDATE")
	ns().Window:Open()
	local m1 = Mock.units.Add("m1", { hostile = true, name = "Grim", level = 58, reaction = 2 })
	m1.distance, m1.behind = 12, true
	Mock.plates.Show("nameplate3", "m1")
	Mock.moving = false
	if when == "quiet" then change() end
	local out = {}
	local function moment(name)
		out[name] = { snap = snapshot(), seen = see and see() or nil }
	end
	Mock.Advance(12)
	moment("before")
	Mock.units.Get("boss").combat, Mock.units.Get("add").combat = true, true
	Mock.plates.Show("nameplate1", "boss")
	Mock.plates.Show("nameplate2", "add")
	pull:at(12.5):start():threat("boss", "tank", 1000):threat("boss", "player", 950):threat("add", "player", 900)
	pull:at(13):threat("boss", "player", 1200)
	Mock.units.SetToken("mouseover", "add")
	Mock.Fire("UPDATE_MOUSEOVER_UNIT")
	pull:to(15)
	for _ = 1, 3 do
		Mock.combat.Hit({ school = 4 })
		Mock.Advance(0.7)
	end
	Mock.Advance(0.2)
	if when == "fight" then
		change()
		Mock.Advance(1)
	end
	moment("fight")
	if back then
		back()
		Mock.Advance(1)
		for _ = 1, 3 do
			Mock.combat.Hit({ school = 4 })
			Mock.Advance(0.7)
		end
		Mock.Advance(0.2)
		moment("again")
	end
	pull:at(25):stop()
	pull:finish()
	Mock.units.Get("boss").combat, Mock.units.Get("add").combat = false, false
	Mock.plates.Hide("nameplate1")
	Mock.plates.Hide("nameplate2")
	Mock.Advance(14)   -- the flash's and the rest guard's cooldowns, the pool alert's end
	moment("after")
	return out
end

-- The sixteen functions of the two modules (SPEC-03 §8.2, rows 24 to 39): the key that turns each one off, what it
-- draws or does, and the moments at which that is there with everything on. What `quiet`, `fight` and `after` list is
-- what the function takes away from the scene at that moment (events, ticks, consumers, frames).
local MODULE_CASES = {
	{ id = "plates", path = "plates.enabled", at = { "before", "fight" },
		works = function() return ns().Compat.Plates.HiddenCount() > 0 end },
	{ id = "plateThreat", path = "features.plateThreat", at = { "fight" },
		works = function() return ns().PlateThreat.active end },
	{ id = "plateAdvice", path = "plates.advice", at = { "fight" },
		works = function() return ns().PlateThreat.AdviceCount() > 0 end },
	{ id = "callIcons", path = "plates.callIcons", at = { "fight" },
		works = function() return anyPlate(function(f) return f.call ~= nil and f.call.holder:IsShown() end) end },
	{ id = "callIconsWindow", path = "plates.callIconsWindow", at = { "fight" },
		works = function()
			local lists = { ns().ThreatList.view and ns().ThreatList.view.focus }
			for _, f in ipairs(ns().FocusList.standalone) do lists[#lists + 1] = f end
			for _, list in ipairs(lists) do
				for _, w in ipairs(list.rows) do
					if w:IsVisible() and w.call and w.call:IsShown() then return true end
				end
			end
			return false
		end },
	{ id = "vigilMark", path = "plates.vigilMark", at = { "before" },
		works = function() return anyPlate(function(f) return f.nearMark ~= nil and f.nearMark.shown end) end },
	{ id = "vigil", path = "vigil.enabled", at = { "before" },
		works = function() return visible(part("panel").frame) end },
	{ id = "explain", path = "vigil.explain.enabled", at = { "before", "fight", "after" },
		works = function() return ns().Settings.OnDisabledHover ~= nil end },
	{ id = "cursor", path = "vigil.cursor.enabled", at = { "fight" },
		works = function() return visible(part("cursor").frame) end },
	-- an alert about the player makes the icon flash, once the cooldown of the last one is over
	{ id = "flash", path = "vigil.flash.enabled", at = { "after" },
		works = function()
			local done = part("flash").stats.done
			Mock.Advance(11)
			ns().Bus.Emit("ALERT_RAISED", { subject = "self", kind = "aggro" })
			Mock.Advance(0.02)
			return part("flash").stats.done > done
		end },
	{ id = "near", path = "vigil.proximity.enabled", at = { "before", "after" },
		works = function() return visible(part("panel").frame) end },
	{ id = "rest", path = "vigil.rest.enabled", at = { "before", "after" },
		works = function() return ns().Proximity.Guard() end },
	{ id = "click", path = "vigil.click.enabled", at = { "before", "after" },
		works = function() local b = part("target").buttons[1] return b ~= nil and b:IsShown() end },
	{ id = "direction", path = "vigil.direction.enabled", at = { "before", "after" },
		works = function() return visible(part("behind").frame) end },
	-- turned on in a fight, the labels wait for its end: the game's frames are not read in combat
	{ id = "group", path = "vigil.group.enabled", at = { "before", "fight", "after" }, afterFight = true,
		works = function() return visible(Mock.moduleNs[MODULE_V].group.frame) end },
	{ id = "pool", path = "vigil.pool.enabled", at = { "fight" },
		works = function() return visible(part("pool").frame) end },
}

-- What each function takes away from the scene at each moment: events (e:), ticks (t:), consumers (c:) and frames (f:).
-- A function that only listens to the Bus or draws on unnamed frames takes nothing here; `works` sees it.
-- (PLAYER_LEVEL_CHANGED: the colours of the level numbers, Data/LevelColour.lua, listened to only while the plates are on)
local PLATE_EVENTS = { "e:ADDON_LOADED", "e:NAME_PLATE_CREATED", "e:PLAYER_LEVEL_CHANGED", "e:RAID_TARGET_UPDATE", "e:UNIT_HEALTH",
	"e:UNIT_LEVEL", "e:UNIT_MAXHEALTH", "e:UNIT_NAME_UPDATE" }
local function with(base, ...)
	local out = {}
	for _, v in ipairs(base) do out[#out + 1] = v end
	for _, v in ipairs({ ... }) do out[#out + 1] = v end
	return out
end
local VIGIL_AWAY = { "e:PLAYER_ALIVE", "e:PLAYER_UNGHOST", "e:UNIT_COMBAT", "t:direction", "t:grouprange",
	"t:grouprange.copy", "t:proximity", "t:vigil.rest", "c:Plates:vigil", "f:AzerothThreatwardenBehind",
	"f:AzerothThreatwardenGroupRange", "f:AzerothThreatwardenVigil" }
local NEAR_AWAY = { "e:PLAYER_ALIVE", "e:PLAYER_UNGHOST", "t:direction", "t:proximity", "t:vigil.rest", "c:Plates:vigil",
	"f:AzerothThreatwardenBehind", "f:AzerothThreatwardenVigil" }
local TAKES = {
	plates = { before = with(PLATE_EVENTS, "c:Plates:plates"),
		fight = with(PLATE_EVENTS, "t:platethreat", "c:Plates:plates", "c:ThreatScanner:plates"),
		after = with(PLATE_EVENTS, "c:Plates:plates") },
	plateThreat = { fight = { "t:platethreat", "c:ThreatScanner:plates" } },
	vigil = { before = VIGIL_AWAY,
		fight = { "e:MODIFIER_STATE_CHANGED", "e:PLAYER_ALIVE", "e:PLAYER_UNGHOST", "e:UNIT_COMBAT", "e:UPDATE_MOUSEOVER_UNIT",
			"t:grouprange", "t:pool", "t:vigil.cursor", "f:AzerothThreatwardenGroupRange", "f:AzerothThreatwardenPool", "f:AzerothThreatwardenVigil" },
		after = { "e:PLAYER_ALIVE", "e:PLAYER_UNGHOST", "e:UNIT_COMBAT", "t:direction", "t:grouprange", "t:grouprange.copy",
			"t:proximity", "t:vigil.rest", "c:Plates:vigil", "f:AzerothThreatwardenBehind", "f:AzerothThreatwardenGroupRange",
			"f:AzerothThreatwardenVigil" } },
	cursor = { fight = { "e:UPDATE_MOUSEOVER_UNIT", "t:vigil.cursor" } },
	near = { before = NEAR_AWAY, fight = { "e:PLAYER_ALIVE", "e:PLAYER_UNGHOST", "f:AzerothThreatwardenVigil" },
		after = NEAR_AWAY },
	rest = { before = { "t:vigil.rest" }, after = { "t:vigil.rest" } },
	direction = { before = { "t:direction", "f:AzerothThreatwardenBehind" },
		after = { "t:direction", "f:AzerothThreatwardenBehind" } },
	group = { before = { "t:grouprange", "t:grouprange.copy", "f:AzerothThreatwardenGroupRange" },
		fight = { "t:grouprange", "f:AzerothThreatwardenGroupRange" },
		after = { "t:grouprange", "t:grouprange.copy", "f:AzerothThreatwardenGroupRange" } },
	pool = { before = { "e:UNIT_COMBAT" },
		fight = { "e:MODIFIER_STATE_CHANGED", "e:UNIT_COMBAT", "t:pool", "f:AzerothThreatwardenPool" },
		after = { "e:UNIT_COMBAT" } },
}

local function copy(t) return ns().Config.Copy(t) end
local function saved()
	return { account = copy(AzerothThreatwardenDB.settings), ui = copy(AzerothThreatwardenCharDB.ui) }
end

describe("the modules: what the scene shows with everything on", function()
	before_boot(moduleWorld)

	it("has every one of the sixteen functions at work, at the moments where it has something to show", function()
		local seen = playModules(function()
			local out = {}
			for _, case in ipairs(MODULE_CASES) do
				if case.id ~= "flash" then out[case.id] = case.works() == true end
			end
			return out
		end)
		for _, case in ipairs(MODULE_CASES) do
			for _, at in ipairs(case.at) do
				if case.id ~= "flash" then truthy(seen[at].seen[case.id], case.id .. " at " .. at) end
			end
		end
		truthy(MODULE_CASES[10].works(), "flash")
		eq(#Mock.errors, 0)
	end)
end)

for _, case in ipairs(MODULE_CASES) do
	local path = A .. case.path
	local function off() set(path, false) end
	local function on() set(path, true) end

	describe("turning off " .. case.id .. " (modules)", function()
		before_boot(moduleWorld)
		local base = {}

		it("has the scene to compare with", function() base.scene = playModules() end)

		it("leaves nothing of it between the fights and in them, and writes nothing", function()
			local kept
			local out = playModules(function() return case.works() == true end, function()
				off()
				kept = saved()
			end, "quiet")
			local takes = TAKES[case.id] or {}
			for _, moment in ipairs({ "before", "fight", "after" }) do
				deepEq(lost(base.scene[moment].snap, out[moment].snap), takes[moment] or {}, moment)
				deepEq(lost(out[moment].snap, base.scene[moment].snap), {}, "nothing gained, " .. moment)
				for _, at in ipairs(case.at) do
					if at == moment then falsy(out[moment].seen, case.id .. " at " .. moment) end
				end
			end
			deepEq(saved(), kept, "nothing written by it")
			eq(#Mock.errors, 0)
		end)

		it("goes at once in a fight, and after it", function()
			local out = playModules(function() return case.works() == true end, off, "fight")
			for _, moment in ipairs({ "fight", "after" }) do
				for _, at in ipairs(case.at) do
					if at == moment then falsy(out[moment].seen, case.id .. " at " .. moment) end
				end
			end
			eq(#Mock.errors, 0)
		end)

		it("comes back at once, turned on again in the same fight, without a /reload", function()
			local out = playModules(function() return case.works() == true end, off, "fight", on)
			for _, at in ipairs(case.at) do
				-- out of a fight the function is looked at after it: the scene has no second "before"
				local moment = at == "fight" and not case.afterFight and "again" or "after"
				truthy(out[moment].seen, case.id .. " at " .. moment)
			end
			deepEq(lost(base.scene.after.snap, out.after.snap), {}, "as before, after the fight")
			deepEq(lost(out.after.snap, base.scene.after.snap), {}, "nothing more than before")
			eq(#Mock.errors, 0)
		end)
	end)
end

---------------------------------------------------------------------------------------------------------------------
-- What is shared stops with the plates and with Vigilwarden too (FT-10): the only reader left is theirs
---------------------------------------------------------------------------------------------------------------------
describe("the shared readings, when only a module's function needs them", function()
	before_boot(moduleWorld)

	local function only(keep)
		for _, path in ipairs(READERS) do set(path, false) end
		set(A .. "features.plateThreat", keep == "plateThreat")
		set(A .. "vigil.cursor.enabled", keep == "cursor")
	end

	local function reading()
		-- UNIT_TARGET is the tracker's alone (the plates' registry also listens to the target)
		return ns().TargetTracker.enabled, ns().ThreatScanner.enabled, Mock.Listeners("UNIT_TARGET")
	end

	for _, case in ipairs({ { keep = "plateThreat", path = A .. "plates.enabled" },
		{ keep = "cursor", path = A .. "vigil.enabled" } }) do
		it("stop with " .. case.path .. " off, though its listener is not there, and start again, in a fight too", function()
			only(case.keep)
			local pull = modulePull()
			local function want(on, when)
				local tracker, scanner, listeners = reading()
				eq(tracker, on, "tracker, " .. when)
				eq(scanner, on, "scanner, " .. when)
				eq(listeners, on and 1 or 0, "the event, " .. when)
			end
			want(true, "before")
			set(case.path, false)
			want(false, "off, out of a fight")
			set(case.path, true)
			pull:at(0):start():threat("boss", "tank", 1000):threat("boss", "player", 500)
			pull:to(2)
			want(true, "on again, in the fight")
			notNil(ns().TargetTracker.mobKey)
			set(case.path, false)
			want(false, "off in the fight")
			falsy(ns().Scheduler.IsRunning("threat"))
			isNil(ns().TargetTracker.mobKey)
			set(case.path, true)
			want(true, "on again in the same fight")
			notNil(ns().TargetTracker.mobKey)
			pull:finish()
			eq(#Mock.errors, 0)
		end)
	end
end)

---------------------------------------------------------------------------------------------------------------------
-- The protected buttons, the plates of the game and the card (VW-09, SPEC-10 §4.4)
---------------------------------------------------------------------------------------------------------------------
describe("turning a module's part off in a fight", function()
	before_boot(moduleWorld)

	it("writes nothing protected in the lockdown: the buttons go when the fight ends", function()
		playModules(nil, function() set(A .. "vigil.click.enabled", false) end, "fight")
		local b = part("target").buttons[1]
		falsy(b.on, "cleared after the fight")
		falsy(b:IsShown())
		falsy(part("target").stats.locked == 0, "it was refused by the lockdown and waited")
		deepEq(Mock.secure.blocked, {})
		deepEq(Mock.taint, {})
		eq(#Mock.errors, 0)
	end)

	it("gives the game's plates back at once, in a fight", function()
		local seen = {}
		playModules(function() return ns().Compat.Plates.HiddenCount() end,
			function()
				seen.before = ns().Compat.Plates.HiddenCount()
				set(A .. "plates.enabled", false)
				seen.after = ns().Compat.Plates.HiddenCount()
			end, "fight")
		eq(seen.before, 3)
		eq(seen.after, 0)
	end)

	it("hides the panel of the near enemies after the fight, not only makes it transparent", function()
		playModules(nil, function() set(A .. "vigil.proximity.enabled", false) end, "fight")
		falsy(part("panel").frame:IsShown())
		eq(#Mock.errors, 0)
	end)
end)

describe("the Plateswarden card with the threat on the plates off", function()
	before_boot(moduleWorld)

	local IDS = { "platesRiskColour", "platesCompact", "platesAdvice", "platesCallIcons", "platesCallIconsWindow" }
	local function card()
		ns().Window:OpenPage("settings")
		local view = ns().SettingsWindow.View()
		view:Refresh()
		return view, view.settings
	end

	it("keeps the five controls that draw from it, inactive with the reason, and leaves the rest", function()
		local view, f = card()
		for _, id in ipairs(IDS) do truthy(f[id].control:IsEnabled(), id) end
		local shown = f.platesAdvice.control:IsOn()
		set(A .. "features.plateThreat", false)
		view:Refresh()
		local why = ns().L.WHY_OFF_FEATURE:format(ns().L.FEATURE_PLATETHREAT)
		for _, id in ipairs(IDS) do
			falsy(f[id].control:IsEnabled(), id)
			eq(ns().Settings.OnDisabledHover(id), why, id)
		end
		for _, id in ipairs({ "platesEnabled", "platesCast", "platesLevel" }) do truthy(f[id].control:IsEnabled(), id) end
		eq(f.platesAdvice.control:IsOn(), shown, "the saved choice stays")
		falsy(f.platesCallWhy:IsShown())
		set(A .. "features.plateThreat", true)
		view:Refresh()
		for _, id in ipairs(IDS) do
			truthy(f[id].control:IsEnabled(), id)
			isNil(ns().Settings.OnDisabledHover(id), id)
		end
		eq(#Mock.errors, 0)
	end)

	it("leaves them active with the plates off, whose switch says it, and with the Coach off says the Coach", function()
		local view, f = card()
		set(A .. "plates.enabled", false)
		view:Refresh()
		truthy(f.platesRiskColour.control:IsEnabled())
		set(A .. "coach.enabled", false)
		view:Refresh()
		eq(ns().Settings.OnDisabledHover("platesAdvice"), ns().L.WHY_OFF_COACH)
	end)
end)

---------------------------------------------------------------------------------------------------------------------
-- Modules not loaded, and everything off (SPEC-03 §8.5: ten game events and no tick)
---------------------------------------------------------------------------------------------------------------------
local TEN_EVENTS = { "ADDON_LOADED", "ADDON_RESTRICTION_STATE_CHANGED", "DISPLAY_SIZE_CHANGED", "GROUP_ROSTER_UPDATE",
	"PLAYER_ENTERING_WORLD", "PLAYER_LOGIN", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_ROLES_ASSIGNED",
	"UI_SCALE_CHANGED" }

local function eventNames()
	local out = {}
	for name in pairs(Mock.AllEvents()) do out[#out + 1] = name end
	table.sort(out)
	return out
end

local function everyFunction(value)
	local saved = {}
	for _, row in ipairs(ns().FeatureToggles.LIST) do
		saved[row.id] = ns().Config:Get(row.path)
		local want = false
		if value then want = value[row.id] end
		set(row.path, want)
	end
	return saved
end

local function nothingAtWork(when)
	deepEq(eventNames(), TEN_EVENTS, "the game events, " .. when)
	deepEq(ns().Scheduler.Active(), {}, "no tick, " .. when)
	for _, reader in ipairs({ "ThreatScanner", "MobTracker", "Plates" }) do
		isNil(next(ns()[reader].consumers or {}), reader .. " has no consumer, " .. when)
	end
end

describe("the modules not loaded", function()
	before_boot(function(M)
		moduleWorld(M)
		M.addons = { [MODULE_P] = false, [MODULE_V] = false }
	end)

	it("changes nothing and raises nothing when their functions are turned off and on", function()
		local before = snapshot()
		local FT = ns().FeatureToggles
		for _, row in ipairs(FT.LIST) do
			if row.group == "plates" or row.group == "vigil" then
				eq(FT.Why(row.id), "WHY_OFF_MODULE", row.id)
				falsy(FT.IsOn(row.id), row.id)
				eq(FT.Set(row.id, false), false, row.id)
				set(row.path, false)
				set(row.path, true)
			end
		end
		Mock.Advance(2)
		ns().Window:OpenPage("features")
		deepEq(lost(before, snapshot()), {})
		eq(#Mock.errors, 0)
	end)

	it("keeps the same ten events and no tick with every function off", function()
		everyFunction()
		Mock.Advance(2)
		nothingAtWork("quiet")
		local pull = modulePull()
		pull:at(0):start():threat("boss", "tank", 1000):threat("boss", "player", 500)
		pull:to(3)
		nothingAtWork("in a fight")
		pull:finish()
		eq(#Mock.errors, 0)
	end)
end)

describe("everything off, with the two modules", function()
	before_boot(moduleWorld)

	it("keeps ten game events and no tick or consumer, between fights and in them", function()
		local kept
		playModules(function()
			nothingAtWork("at this moment")
			return true
		end, function() kept = everyFunction() end, "quiet")
		notNil(kept)
		eq(#Mock.errors, 0)
	end)

	it("and in a fight that had everything on, then everything on again with the state of before", function()
		local base = {}
		local choices
		local out = playModules(nil, function()
			base.fight = snapshot()
			choices = everyFunction()
			Mock.Advance(1)
			nothingAtWork("turned off in the fight")
		end, "fight", function() everyFunction(choices) end)
		-- the marks on the raid frames and the labels of the group wait for the end of the fight, the recording for the
		-- next one (as when its setting is turned on in a fight)
		local waits = { "f:AzerothThreatwardenGroupRange", "f:AzerothThreatwardenRaidOverlay",
			"e:COMPACT_UNIT_FRAME_PROFILES_LOADED", "t:record", "c:ThreatScanner:recorder" }
		local late = {}
		for _, name in ipairs(lost(base.fight, out.again.snap)) do
			local expected = false
			for _, one in ipairs(waits) do expected = expected or one == name end
			if not expected then late[#late + 1] = name end
		end
		deepEq(late, {}, "on again in the fight, but what waits for it to end")
		eq(#Mock.errors, 0)
	end)

	it("comes back after the fight exactly as it was", function()
		local plain = playModules()
		local reference = plain.after.snap
		boot(moduleWorld)
		local choices
		local out = playModules(nil, function() choices = everyFunction() end, "fight",
			function() everyFunction(choices) end)
		deepEq(lost(reference, out.after.snap), {}, "nothing missing")
		deepEq(lost(out.after.snap, reference), {}, "nothing more")
		eq(#Mock.errors, 0)
	end)
end)

---------------------------------------------------------------------------------------------------------------------
-- Every row of SPEC-03 §8.2 has its off test
---------------------------------------------------------------------------------------------------------------------
-- The popup after an update is not a thing of a fight: it asks at the login, and what it does with the player's switch off (no
-- read, no write, no tick, and the button of *Info* still works) is the business of Tests/test_whats_new.lua.
local ELSEWHERE = { news = true }

describe("the 40 functions of the page", function()
	it("each has a case in this file that turns it off: a new one without it fails here", function()
		local tested = {}
		for id in pairs(ELSEWHERE) do tested[id] = true end
		for _, list in ipairs({ CASES, MODULE_CASES }) do
			for _, case in ipairs(list) do
				falsy(tested[case.id], case.id .. " once")
				tested[case.id] = true
			end
		end
		local n = 0
		for _, row in ipairs(ns().FeatureToggles.LIST) do
			truthy(tested[row.id], row.id .. " has no case")
			n = n + 1
		end
		eq(n, 40)
		eq(#CASES + #MODULE_CASES, 39)
	end)
end)
