-- Demo: demo mode, an invented fight through the same model, states and list as a real one (SPEC-03 §5.2, M2.6).
-- Lua 5.1, no game API. `/atw demo` starts it, `/atw demo stop` ends it.
-- Modelled on Azeroth Accord (Core/Demo.lua), same owner, GPL-3.0 (ADR 0012). Changed: no overlay of the game's API and
-- no copy of the saved data; the demo stands in for the two modules that read the game, TargetTracker and
-- ThreatScanner, and writes nothing.
--
--   * Reads nothing: while it runs, ns.TargetTracker and ns.ThreatScanner (and, with the `multitarget` switch on,
--     ns.MobTracker) are invented sources (Data/Demo.lua); Data/ThreatModel.lua, Data/ThreatState.lua, UI/ThreatList.lua
--     and UI/FocusList.lua read them as they read the real ones. The real modules stay as they were and are put back at
--     the end. A mob cannot be pinned in the demo.
--   * Saves nothing: the demo writes no setting; it shows the window without recording it (`char.ui` stays). What the
--     player does meanwhile (a setting, the list's order, moving the window) is saved as always.
--   * Stops by itself: at the start of a real combat, before any module reacts to it (this file loads before the Data
--     modules, so its listener runs first), and when the window is closed (nothing runs while nobody looks, ARC-05).
--     It never survives a /reload or a logout.
--   * Shows itself: the module state of the title bar says *Demo*, the list's footer and tooltips say that the fight is
--     invented.
-- Alerts (M3) and recording (M4) must ignore the events of a demo: Demo.IsActive().
--
-- One tick (Scheduler "demo") at the configured rate (account.settings.monitor.rate), so the setting can be tried.
-- Bus: THREAT_SCANNED(mobKey) at every step (and MOBS_UPDATED() with `multitarget`), DEMO_CHANGED(active) after the
-- mode changed.
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local Demo = {}
ns.Demo, ns.modules.Demo = Demo, Demo

local ipairs, pairs, type, floor = ipairs, pairs, type, math.floor

Demo.TICK = "demo"
local RATE_PATH = "account.settings.monitor.rate"

local active = false
local real = {}           -- the modules put aside: real.tracker, real.scanner, real.mobs
local startedAt = 0       -- of the current turn of the fight
local turns = 0           -- every turn is a new mob, so samples and states start again
Demo.starts = 0

---------------------------------------------------------------------------------------------------------------------
-- The two invented sources: only what the model, the states, the list and the window read
---------------------------------------------------------------------------------------------------------------------
local Tracker = { status = "active", enabled = true }
function Tracker.MobName() return ns.L.DEMO_MOB end
function Tracker.MobClassification() return "elite" end
function Tracker.HolderName() return nil end
function Tracker.CanPin() return false end
function Tracker.Pin() return false, "demo" end
function Tracker.Pinned() return nil end

local Scanner = { records = {}, count = 0, inCombat = true, mode = "values", scans = 0, lastScanAt = 0 }
local rate = 5
function Scanner.Rate() return rate end
function Scanner.Quality() return 100 end

local function readRate()
	local value = ns.Config and ns.Config:Get(RATE_PATH)
	rate = type(value) == "number" and floor(value) or ns.Config.MONITOR_DEFAULTS.rate
end

local function buildRecords()
	local units = ns.DemoData.UNITS
	for i, unit in ipairs(units) do
		local rec = ns.Compat.Threat.NewRecord()
		rec.unitToken, rec.unitKey = unit.token, "demo:" .. unit.token
		rec.unitName, rec.classFile, rec.role = unit.name, unit.classFile, unit.role
		rec.stale = false
		Scanner.records[i] = rec
	end
	Scanner.count = #units
end

---------------------------------------------------------------------------------------------------------------------
-- The invented multi-mob tracker (SPEC-07 §2.6): the monitored golem and the five mobs of Data/Demo.lua, all read-only
---------------------------------------------------------------------------------------------------------------------
local Mobs = { reach = "all", reachReason = nil, lastTickAt = nil, list = {}, listCount = 0 }
local mobByKey, mobEntries = {}, {}
local golem = { key = nil, n = 1, monitored = true, source = "monitored", stateSince = 0 }
local NO_RINGS = {}

function Mobs.Enabled()
	local value = ns.Config and ns.Config:Get("account.settings.mobs.enabled")
	if type(value) ~= "boolean" then return ns.Config.MOBS_DEFAULTS.enabled end
	return value
end
function Mobs.Max()
	local value = ns.Config and ns.Config:Get("account.settings.mobs.max")
	return type(value) == "number" and floor(value) or ns.Config.MOBS_DEFAULTS.max
end
function Mobs.List() return Mobs.list, Mobs.listCount end
function Mobs.Reach() return Mobs.reach, Mobs.reachReason end
function Mobs.Get(key) return mobByKey[key] end
function Mobs.Rows(key)
	local entry = mobByKey[key]
	if not entry then return nil, 0 end
	if entry.monitored then return Scanner.records, Scanner.count end
	return entry.rows, entry.rows and #entry.rows or 0
end
function Mobs.NameOf(key)
	local entry = mobByKey[key]
	if not entry then return nil, nil end
	if entry.monitored then return ns.L.DEMO_MOB, "elite" end
	return entry.nameKey and ns.L[entry.nameKey] or nil, entry.classification
end
function Mobs.TargetName() return nil end

local function buildMobs()
	for i = #mobEntries, 1, -1 do mobEntries[i] = nil end
	for key in pairs(mobByKey) do mobByKey[key] = nil end
	local entries = ns.DemoData.Mobs(Scanner.records, ns.MobRisk ~= nil and ns.MobRisk.TimeToPullOn())
	local n = 1
	Mobs.list[1] = golem
	golem.state, golem.reason, golem.stateSince = nil, nil, 0
	for i, entry in ipairs(entries) do
		mobEntries[i] = entry
		n = n + 1
		Mobs.list[n] = entry
		mobByKey[entry.key] = entry
	end
	for i = n + 1, #Mobs.list do Mobs.list[i] = nil end
	Mobs.listCount = n
end

local function tickMobs(now)
	if golem.key ~= Tracker.mobKey then
		if golem.key then mobByKey[golem.key] = nil end
		golem.key, golem.state = Tracker.mobKey, nil
		mobByKey[golem.key] = golem
	end
	ns.DemoData.TickMobs(mobEntries, now)
	if ns.MobRisk then
		ns.MobRisk.Evaluate(golem, Scanner.records, Scanner.count, now, nil, 1, 0.5)
		-- its time is the monitor's of the demo (SPEC-07 §8.5, §8.11): no rings, so no net threat
		local Model = ns.ThreatModel
		if Model and ns.MobRisk.TimeToPullOn() then
			ns.MobRisk.PullFromMonitor(golem, Model.rows, Model.count, NO_RINGS, 0, now, 1)
		end
	end
	golem.observedAt = now
	Mobs.lastTickAt = now
end

local function emit(event, ...)
	if ns.Bus then ns.Bus.Emit(event, ...) end
end

local function say(key)
	if ns.addon then ns.addon:Print(ns.L[key]) end
end

---------------------------------------------------------------------------------------------------------------------
-- Playing
---------------------------------------------------------------------------------------------------------------------
local function newTurn(now)
	turns = turns + 1
	startedAt = now
	Tracker.mobKey, Tracker.mobToken = "demo:" .. turns, nil
end

-- One step of the fight: the records written, then the model as after a scan.
function Demo.Tick()
	if not active then return false end
	local now = ns.Compat.Now()
	if now - startedAt >= ns.DemoData.LENGTH then newTurn(now) end
	local period, key = 1 / rate, Tracker.mobKey
	Scanner.holder = ns.DemoData.Fill(Scanner.records, now - startedAt)
	for i = 1, Scanner.count do
		local rec = Scanner.records[i]
		rec.observedAt, rec.interval, rec.mobKey = now, period, key
	end
	Scanner.lastScanAt, Scanner.scans = now, Scanner.scans + 1
	emit("THREAT_SCANNED", key)
	if real.mobs then
		tickMobs(now)
		emit("MOBS_UPDATED")
	end
	return true
end

local function tick() Demo.Tick() end

function Demo.IsActive() return active end

-- The demo needs the Monitor window: the player's switch of the Features page (M23.4, SPEC-03 §8.5) counts like the developer's.
local function windowOff()
	local FT = ns.FeatureToggles
	return FT ~= nil and FT.Active() and not FT.Wanted("monitor")
end

-- Starts the demo. Returns true, or false and why: "active", "off" (the monitor is switched off), "window" (the player
-- turned the Monitor window off), "unsupported", "combat".
function Demo.Start()
	if active then return false, "active" end
	if not (ns.Features and ns.Features.On("monitor")) then return false, "off" end
	if windowOff() then return false, "window" end
	if ns.addon and ns.addon.isForever == false then return false, "unsupported" end
	if ns.addon and ns.addon.inCombat then return false, "combat" end
	readRate()
	buildRecords()
	Scanner.scans = 0
	real.tracker, real.scanner = ns.TargetTracker, ns.ThreatScanner
	ns.TargetTracker, ns.ThreatScanner = Tracker, Scanner
	if ns.Features.On("multitarget") and ns.MobTracker then
		real.mobs, ns.MobTracker = ns.MobTracker, Mobs
		buildMobs()
	end
	active = true
	Demo.starts = Demo.starts + 1
	newTurn(ns.Compat.Now())
	if ns.Window then ns.Window:ShowMonitor() end
	Demo.Tick()
	ns.Scheduler.Start(Demo.TICK, rate, tick)
	emit("DEMO_CHANGED", true)
	return true
end

-- Ends the demo and puts the real sources back. Returns false when it was not running.
function Demo.Stop()
	if not active then return false end
	active = false
	ns.Scheduler.Stop(Demo.TICK)
	ns.TargetTracker, ns.ThreatScanner = real.tracker, real.scanner
	if real.mobs then ns.MobTracker = real.mobs end
	real.tracker, real.scanner, real.mobs = nil, nil, nil
	-- the model and the states go back to what the real modules last read
	emit("THREAT_SCANNED", ns.TargetTracker and ns.TargetTracker.mobKey)
	emit("DEMO_CHANGED", false)
	return true
end

-- "off" is not listed: with the monitor switched off neither the command nor the button reaches the demo.
local WHY_NOT = { unsupported = "MODULE_TIP_UNSUPPORTED", combat = "DEMO_IN_COMBAT" }

-- Starts or ends the demo and answers in the chat window (the command and the button of Settings).
function Demo.Toggle()
	if active then
		Demo.Stop()
		say("DEMO_STOPPED")
		return true
	end
	local ok, why = Demo.Start()
	if ok then
		say("DEMO_STARTED")
	elseif WHY_NOT[why] then
		say(WHY_NOT[why])
	elseif why == "window" and ns.addon then
		ns.addon:Print(ns.L["CMD_FEATURE_OFF"]:format(ns.L["FEATURE_MONITOR"]))
	end
	return ok, why
end

-- `/atw demo [stop]`.
function Demo.Command(word)
	word = type(word) == "string" and word:lower() or ""
	if word == "" then return Demo.Toggle() end
	if word == "stop" or word == "off" then
		if active then return Demo.Toggle() end
		return say("DEMO_NOT_RUNNING")
	end
	say("DEMO_USAGE")
end

function Demo.DebugLines()
	return { ("%s, started %d time(s)"):format(active and "running" or "off", Demo.starts) }
end

if ns.Bus then
	local Bus = ns.Bus
	-- registered before the Data modules (TOC order): the real sources are back before they see the combat
	Bus.On("COMBAT_STARTED", function()
		if Demo.Stop() then say("DEMO_COMBAT") end
	end)
	Bus.On("WINDOW_SHOWN", function(shown)
		if not shown and Demo.Stop() then say("DEMO_STOPPED") end
	end)
	Bus.On("CONFIG_CHANGED", function(path)
		if not active then return end
		if path == RATE_PATH then
			readRate()
			ns.Scheduler.Start(Demo.TICK, rate, tick)
		elseif path == "account.settings.features.monitor" and windowOff() then
			Demo.Stop()   -- the Monitor window is gone: so is the demo that plays in it
		end
	end)
end

if ns.addon then
	ns.addon.Demo = Demo
	ns.addon:AddDebugSection("Demo", Demo.DebugLines)
end
