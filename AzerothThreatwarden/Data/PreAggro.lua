-- PreAggro: the hostile nameplates not in combat (SPEC-07 §9.3-§9.8, PA-01-PA-10; ADR 0003, 0019). Lua 5.1, no frame,
-- no OnUpdate. Behind the `preaggro` switch (ADR 0014), off until M13.R and the answer of probe P13. Threatwarden's
-- own.
--
-- The count: how many of the visible nameplates are units that are hostile, attackable and not in combat. The count is
-- CALCULATED from detected answers; what it means for a pull (they *may* join one) is a HYPOTHESIS, never a guess of
-- which mob, where, how far or when (PA-01-PA-03). Only a number: never a name, a GUID, a token or a list leaves here.
--
--   The plates   the entries of the plate registry (Data/Plates.lua, M14.3, SPEC-10 §4.1), as its consumer "preaggro"
--                (Plates.Want): the registry registers the nameplate events and sweeps nameplate1-40 when the count
--                turns on; this file registers no nameplate event of its own (SPEC-07 §9.8, SPEC-09 Q64) and works
--                without the module AzerothThreatwarden_Plateswarden (ADR 0026).
--   The questions, for each plate, in this order (SPEC-07 §9.4): the first exclusion, or the first answer that is not
--                there, decides (a secret answer after an exclusion does not count; the order of probe P13):
--                  1 UnitExists(t)                 false: out of the set
--                  2 UnitIsPlayer(t), UnitPlayerControlled(t)   one true: `player` (a true of either wins over the
--                                                  other's missing answer, as P13 counts it)
--                  3 UnitCanAttack("player", t)     false: `friendly`
--                  4 UnitReaction(t, "player")      above HOSTILE (3): `neutral`
--                  5 UnitIsDead(t)                  true: `dead`
--                  6 UnitIsTapDenied(t)             true: `tapped`
--                  7 UnitAffectingCombat(t)         true: `combat`
--                A plate through all seven is counted. An answer secret, nil, failing or with the API missing makes the
--                plate unknown with the reason `secret`, `no-answer` (nil, an error) or `missing`.
--   The state    PreAggro.state (one table, reused): count (nil when there is no count: then `reason` says why),
--                unknown, plates (seen), reason: `off` (switch or setting), `combat`, `solo` (neither a group nor an
--                instance), `plates-off` (the game's enemy nameplates read as off, Q58), `missing` (an API of question
--                3, 4 or 7, or the registry cannot run), `secret` or `no-answer` (every plate seen is unknown: `secret`
--                when one of them is secret); nil with a count, zero included.
--   When         active while the switch and the setting are on, the player is out of combat (COMBAT_STARTED and
--                COMBAT_ENDED of the Bus; at login the player's own flag) and in a group or an instance (asked again at
--                GROUP_ROSTER_UPDATE and PLAYER_ENTERING_WORLD). Active: PLATE_ADDED, PLATE_REMOVED and PLATE_CHANGED
--                only mark a plate (nothing is read inside an event); a tick at RATE reads the marked plates and every
--                FULL seconds all of them (a mob's combat flag may change without a flags event [probe P13]). Not
--                active: no tick, no reading, the registry let go (Plates.Want("preaggro", false)).
--   Bus          PRE_AGGRO_UPDATED(count, unknown, reason) only when one of the three changes.
--   Game events  GROUP_ROSTER_UPDATE, PLAYER_ENTERING_WORLD, CVAR_UPDATE (the enemy plates read again), only while the
--                switch and the setting are on. The setting is settings.mobs.preAggro (off by default); the line of
--                it is UI/PreAggroLine.lua.
--   Never        a position, a distance, a range, a speed or the camera (PA-03, test_api_boundary), a CVar written
--                (PA-07), a frame of the game's plates (PA-08), anything saved (PA-06).
--
-- Switch off: no listener, no game event, no reading, no debug section (PA-09). Nothing is allocated per tick after the
-- warm-up (PA-10, §9.7): the plates' outcomes live in arrays of PLATES places made once.
-- What the client answers on the mobs' plates out of combat is [probe P13]; the cost with many plates is [probe P10].
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local PreAggro = {}
ns.PreAggro, ns.modules.PreAggro = PreAggro, PreAggro

local Compat = ns.Compat
local type, ipairs = type, ipairs

-- The constants of SPEC-07 §9.7, one place each (P10 and P13 may change RATE and FULL).
PreAggro.RATE = 2       -- Hz: the tick that reads the marked plates
PreAggro.FULL = 1       -- seconds between two passes over every plate
PreAggro.HOSTILE = 3    -- the highest reaction counted (1 hated .. 3 hostile; 4 is neutral)
PreAggro.PLATES = 40    -- nameplate1 .. nameplate40

PreAggro.EXCLUDED = { "player", "friendly", "neutral", "dead", "tapped", "combat" }
PreAggro.UNKNOWN = { "secret", "no-answer", "missing" }
PreAggro.REASONS = { "off", "combat", "solo", "plates-off", "missing", "secret", "no-answer" }
PreAggro.EVENTS = { "GROUP_ROSTER_UPDATE", "PLAYER_ENTERING_WORLD", "CVAR_UPDATE" }
PreAggro.SETTING = "account.settings.mobs.preAggro"
PreAggro.TICK = "preaggro"   -- the name of its tick in Core/Scheduler.lua

-- The result (§9.4): read it, never keep or change it.
PreAggro.state = { count = nil, unknown = 0, plates = 0, reason = "off" }
local state = PreAggro.state

PreAggro.enabled = false    -- the Bus listeners are there (switch on, PLAYER_LOGIN)
PreAggro.active = false     -- the count reads (§9.5)
PreAggro.why = "off"        -- why it does not read (the reasons off, combat, solo), nil while active
PreAggro.inCombat = false
PreAggro.inGroup = false
PreAggro.inInstance = false
PreAggro.settingOn = false
PreAggro.registered = {}    -- game event -> true while registered
PreAggro.enemyPlates = "unknown"   -- "shown", "off", or "unknown (<reason>)" for /atw debug

-- Counters for /atw debug (numbers only, PA-06).
PreAggro.stats = { passes = 0, full = 0, reads = 0, marked = 0, gone = 0, emitted = 0 }
local stats = PreAggro.stats
-- The plates of the last summary, per outcome: counted, each exclusion, each unknown reason.
PreAggro.tally = { counted = 0 }
local tally = PreAggro.tally
for _, word in ipairs(PreAggro.EXCLUDED) do tally[word] = 0 end
for _, word in ipairs(PreAggro.UNKNOWN) do tally[word] = 0 end
local UNKNOWN_WORD = { secret = true, ["no-answer"] = true, missing = true }

-- One place per token, made once with false (never nil again: a reused table is not rehashed, see Data/Plates.lua).
local TOKENS, INDEX = {}, {}
local outcome, marked = {}, {}   -- index -> the plate's word (false: not seen); index -> marked since the last read
for i = 1, PreAggro.PLATES do
	outcome[i], marked[i] = false, false
end

local lastFull = nil     -- Compat.Now() of the last full pass
local fullDue = true     -- the next tick reads every plate
local platesOff = false  -- the game's enemy nameplates read as off at the last full pass
local registryDown = false   -- the registry could not run (Plates.Want answered false)
local capMissing = false     -- an API of question 3, 4 or 7 is missing (the capability `preAggro`)
-- What the last pass saw, for the capability `preAggro` (SPEC-01 §8.4).
local sawFull, sawSecret, sawMissing = false, false, false

local function switchOn() return ns.Features ~= nil and ns.Features.On("preaggro") end
PreAggro.On = switchOn

local function Plates() return ns.Plates end

-- The questions about the registry's own tokens (Compat.CountUnit: the tokens are the registry's strings, never an
-- event's; an answer that is not a boolean is no answer).
local Ask = Compat.CountUnit

---------------------------------------------------------------------------------------------------------------------
-- The questions (§9.4)
---------------------------------------------------------------------------------------------------------------------
-- Compat's reasons as the count names them: "secret", "missing"; nil, an error or no unit are no answer.
local function unknownOf(reason)
	if reason == "secret" then
		sawSecret = true
		return "secret"
	end
	if reason == "missing" then return "missing" end
	return "no-answer"
end

-- A question of 3, 4 or 7 without its API: the whole count is `missing` (the capability, §9.8).
local function needed(reason)
	if reason == "missing" then sawMissing = true end
	return unknownOf(reason)
end

-- The outcome of one plate: "counted", an exclusion, an unknown reason, or false when the unit no longer exists.
local function decide(unit)
	local v, why = Ask.Exists(unit)
	if why then
		stats.reads = stats.reads + 1
		return unknownOf(why)
	end
	if not v then
		stats.reads = stats.reads + 1
		return false
	end
	local p, pw = Ask.IsPlayer(unit)
	if p == true then
		stats.reads = stats.reads + 2
		return "player"
	end
	local c, cw = Ask.PlayerControlled(unit)
	stats.reads = stats.reads + 3
	if c == true then return "player" end
	if pw then return unknownOf(pw) end
	if cw then return unknownOf(cw) end
	v, why = Ask.CanAttack("player", unit)
	stats.reads = stats.reads + 1
	if why then return needed(why) end
	if not v then return "friendly" end
	local reaction
	reaction, why = Ask.Reaction(unit, "player")
	stats.reads = stats.reads + 1
	if why then return needed(why) end
	if reaction > PreAggro.HOSTILE then return "neutral" end
	v, why = Ask.IsDead(unit)
	stats.reads = stats.reads + 1
	if why then return unknownOf(why) end
	if v then return "dead" end
	v, why = Ask.IsTapDenied(unit)
	stats.reads = stats.reads + 1
	if why then return unknownOf(why) end
	if v then return "tapped" end
	v, why = Ask.AffectingCombat(unit)
	stats.reads = stats.reads + 1
	if why then return needed(why) end
	sawFull = true   -- all seven answered (§9.8: the capability is `available`)
	if v then return "combat" end
	return "counted"
end

local function readSlot(i)
	marked[i] = false
	local word = decide(TOKENS[i])
	if word == false then stats.gone = stats.gone + 1 end
	outcome[i] = word
end

-- Plates.Each's function for a full pass (made once).
local function readEntry(e)
	local i = INDEX[e.unit]
	if i then readSlot(i) end
end

local function clearSlots()
	for i = 1, PreAggro.PLATES do
		outcome[i], marked[i] = false, false
	end
end

---------------------------------------------------------------------------------------------------------------------
-- The summary and the Bus
---------------------------------------------------------------------------------------------------------------------
local function setState(count, unknown, plates, reason)
	local changed = state.count ~= count or state.unknown ~= unknown or state.reason ~= reason
	state.count, state.unknown, state.plates, state.reason = count, unknown, plates, reason
	if changed then
		stats.emitted = stats.emitted + 1
		if ns.Bus then ns.Bus.Emit("PRE_AGGRO_UPDATED", count, unknown, reason) end
	end
	return changed
end

local function resetTally()
	tally.counted = 0
	for _, word in ipairs(PreAggro.EXCLUDED) do tally[word] = 0 end
	for _, word in ipairs(PreAggro.UNKNOWN) do tally[word] = 0 end
end

-- The count from the plates' outcomes (no reading).
local function summarize()
	resetTally()
	local plates, unknown = 0, 0
	for i = 1, PreAggro.PLATES do
		local word = outcome[i]
		if word then
			plates = plates + 1
			tally[word] = tally[word] + 1
			if UNKNOWN_WORD[word] then unknown = unknown + 1 end
		end
	end
	local reason = nil
	if registryDown or capMissing then
		reason = "missing"
	elseif platesOff then
		reason = "plates-off"
	elseif plates > 0 and unknown == plates then
		reason = (tally.secret > 0 and "secret") or (tally.missing > 0 and "missing") or "no-answer"
	end
	if reason then
		return setState(nil, unknown, plates, reason)
	end
	return setState(tally.counted, unknown, plates, nil)
end
PreAggro.Summarize = summarize

-- The capability `preAggro` (SPEC-01 §8.4) from what a pass saw: `available` after a plate with all seven answers,
-- `restricted` when an answer was secret (never over `available` or `missing`), `missing` without an API of question
-- 3, 4 or 7.
local function capability()
	local state0 = Compat.Capability("preAggro")
	if sawMissing then
		capMissing = true
		if state0 ~= "missing" then Compat:SetCapability("preAggro", "missing", "question 3, 4 or 7 missing") end
	elseif sawFull then
		if state0 ~= "available" and state0 ~= "missing" then Compat:SetCapability("preAggro", "available", nil) end
	elseif sawSecret and state0 == "unknown" then
		Compat:SetCapability("preAggro", "restricted", "answers secret")
	end
	sawFull, sawSecret, sawMissing = false, false, false
end

---------------------------------------------------------------------------------------------------------------------
-- The tick (§9.5, §9.7)
---------------------------------------------------------------------------------------------------------------------
-- Whether the game shows the enemy nameplates (read only, Q58): false only for a readable "off".
local function readEnemyPlates()
	local shown, why = Compat.EnemyPlatesShown()
	stats.reads = stats.reads + 1
	if shown == true then
		PreAggro.enemyPlates = "shown"
	elseif shown == false then
		PreAggro.enemyPlates = "off"
	else
		PreAggro.enemyPlates = why == "secret" and "unknown (secret)" or (why == "missing" and "unknown (missing)")
			or "unknown (no-answer)"
	end
	return shown ~= false
end

-- One tick: every plate when a full pass is due, otherwise the marked ones. Nothing is allocated.
function PreAggro.Tick()
	if not PreAggro.active then return false end
	local now = Compat.Now() or 0
	stats.passes = stats.passes + 1
	capMissing = capMissing or Compat.Capability("preAggro") == "missing"
	if fullDue or lastFull == nil or now - lastFull >= PreAggro.FULL - 1e-6 then
		fullDue, lastFull = false, now
		stats.full = stats.full + 1
		platesOff = not readEnemyPlates()
		if platesOff or capMissing or registryDown then
			clearSlots()
		else
			Plates().Each(readEntry)
		end
	elseif not (platesOff or capMissing or registryDown) then
		local P = Plates()
		for i = 1, PreAggro.PLATES do
			if marked[i] then
				if P.Entry(TOKENS[i]) then readSlot(i) else outcome[i], marked[i] = false, false end
			end
		end
	end
	capability()
	summarize()
	return true
end

---------------------------------------------------------------------------------------------------------------------
-- When it reads (§9.5)
---------------------------------------------------------------------------------------------------------------------
-- The setting, and the player's Monitor window it needs (the Features page, *preAggro* needs *monitor*, M23.4, SPEC-03 §8.5):
-- the count has its line there. Without that page the window always counts.
local MONITOR_PATH = "account.settings.features.monitor"
local function readSettings()
	local Config = ns.Config
	local v = Config and Config.Get and Config:Get(PreAggro.SETTING)
	local FT = ns.FeatureToggles
	PreAggro.settingOn = v == true and (FT == nil or not FT.Active() or FT.Wanted("monitor"))
end

local function readPlace()
	PreAggro.inGroup = Compat.Group.InGroup() == true
	local kind = Compat.InstanceType()
	PreAggro.inInstance = kind ~= nil and kind ~= "none"
end

-- Why the count does not read now (off, combat, solo), or nil.
local function gate()
	if not switchOn() or not PreAggro.settingOn then return "off" end
	if PreAggro.inCombat then return "combat" end
	if not (PreAggro.inGroup or PreAggro.inInstance) then return "solo" end
	return nil
end

local handlers = {}

local function onEvent(event, ...)
	local fn = handlers[event]
	if fn then fn(...) end
end

local function embed()
	if PreAggro.RegisterEvent then return true end
	local AceEvent = LibStub and LibStub("AceEvent-3.0", true)
	if not AceEvent then return false end
	AceEvent:Embed(PreAggro)
	return true
end

-- The game events of §9.8: only while the switch and the setting are on.
local function setEvents(on)
	if on and not embed() then return end
	for _, event in ipairs(PreAggro.EVENTS) do
		if on and not PreAggro.registered[event] then
			if pcall(PreAggro.RegisterEvent, PreAggro, event, onEvent) then PreAggro.registered[event] = true end
		elseif not on and PreAggro.registered[event] then
			pcall(PreAggro.UnregisterEvent, PreAggro, event)
			PreAggro.registered[event] = nil
		end
	end
end

local function start()
	PreAggro.active = true
	clearSlots()
	fullDue, lastFull, platesOff = true, nil, false
	local P = Plates()
	registryDown = not (P and P.Want("preaggro", true))
	local S = ns.Scheduler
	if S then S.Start(PreAggro.TICK, PreAggro.RATE, PreAggro.Tick) end
end

local function stop()
	PreAggro.active = false
	local S = ns.Scheduler
	if S then S.Stop(PreAggro.TICK) end
	local P = Plates()
	if P and P.Wanted("preaggro") then P.Want("preaggro", false) end
	clearSlots()
	registryDown, platesOff = false, false
end

-- Matches the reading with the switch, the setting, the combat and the place. Returns whether it reads.
function PreAggro.Refresh()
	if not PreAggro.enabled then return false end
	local wanted = switchOn() and PreAggro.settingOn
	setEvents(wanted)
	if wanted and not PreAggro.inCombat then readPlace() end
	local why = gate()
	PreAggro.why = why
	if why == nil then
		if not PreAggro.active then start() end
	else
		if PreAggro.active then stop() end
		resetTally()
		setState(nil, 0, 0, why)
	end
	return PreAggro.active
end

-- A plate to read at the next tick (the registry's events only mark, §9.5).
local function mark(unit)
	if not PreAggro.active then return end
	local i = INDEX[unit]
	if i and not marked[i] then
		marked[i] = true
		stats.marked = stats.marked + 1
	end
end

local bus = {
	COMBAT_STARTED = function()
		PreAggro.inCombat = true
		PreAggro.Refresh()   -- PA-05: the count stops, nothing is read until COMBAT_ENDED
	end,
	COMBAT_ENDED = function()
		PreAggro.inCombat = false
		PreAggro.Refresh()
	end,
	PLATE_ADDED = function(unit) mark(unit) end,
	PLATE_REMOVED = function(unit)
		if not PreAggro.active then return end
		local i = INDEX[unit]
		if i then outcome[i], marked[i] = false, false end
	end,
	PLATE_CHANGED = function(unit, what)
		if what ~= "class" then mark(unit) end   -- kind, colour, flags: the questions may answer otherwise
	end,
	CONFIG_LOADED = function()
		readSettings()
		PreAggro.Refresh()
	end,
	CONFIG_CHANGED = function(path)
		if path ~= PreAggro.SETTING and path ~= MONITOR_PATH then return end
		readSettings()
		PreAggro.Refresh()
	end,
}
PreAggro.BUS_EVENTS = { "COMBAT_STARTED", "COMBAT_ENDED", "PLATE_ADDED", "PLATE_REMOVED", "PLATE_CHANGED",
	"CONFIG_LOADED", "CONFIG_CHANGED" }

handlers.GROUP_ROSTER_UPDATE = function() PreAggro.Refresh() end
handlers.PLAYER_ENTERING_WORLD = function() PreAggro.Refresh() end
handlers.CVAR_UPDATE = function()
	fullDue = true   -- the enemy plates are read again at the next tick (the payload is not read)
end
PreAggro.OnEvent = onEvent

-- PLAYER_LOGIN (Core/Init.lua). Nothing with the switch off (PA-09): no listener, no event, no section.
function PreAggro.Enable()
	if PreAggro.enabled or not switchOn() or not ns.Bus then return false end
	local P = Plates()
	if not P then return false end
	local list = P.TOKEN_LIST
	for i = 1, PreAggro.PLATES do
		TOKENS[i] = list[i]
		INDEX[list[i]] = i
	end
	PreAggro.enabled = true
	for _, event in ipairs(PreAggro.BUS_EVENTS) do ns.Bus.On(event, bus[event]) end
	if ns.addon and ns.addon.AddDebugSection then ns.addon:AddDebugSection("Pre-aggro", PreAggro.DebugLines) end
	PreAggro.inCombat = (ns.addon and ns.addon.inCombat == true) or Compat.Unit.AffectingCombat("player") == true
	readSettings()
	PreAggro.Refresh()
	return true
end
if ns.OnEnable then ns.OnEnable(PreAggro.Enable) end

---------------------------------------------------------------------------------------------------------------------
-- /atw debug, section *Pre-aggro* (§9.8): counts and fixed words only (PA-06)
---------------------------------------------------------------------------------------------------------------------
function PreAggro.DebugLines()
	local head
	if not PreAggro.settingOn then
		head = "Pre-aggro: off (setting)"
	elseif PreAggro.active then
		head = "Pre-aggro: on · active"
	else
		head = "Pre-aggro: on · stopped (" .. tostring(PreAggro.why) .. ")"
	end
	local excluded = {}
	for i, word in ipairs(PreAggro.EXCLUDED) do excluded[i] = word .. " " .. tally[word] end
	local unknown = {}
	for i, word in ipairs(PreAggro.UNKNOWN) do unknown[i] = word .. " " .. tally[word] end
	local capState = Compat.Capability("preAggro")
	return {
		head,
		("plates %d · counted %s · unknown %d (%s) · reason %s"):format(state.plates,
			state.count ~= nil and tostring(state.count) or "none", state.unknown, table.concat(unknown, ", "),
			state.reason or "none"),
		"excluded: " .. table.concat(excluded, ", "),
		("enemy plates: %s · group %s · instance %s · capability %s"):format(PreAggro.enemyPlates,
			PreAggro.inGroup and "yes" or "no", PreAggro.inInstance and "yes" or "no", capState),
		("passes %d (full %d) · reads %d · marked %d · gone %d · updates %d"):format(stats.passes, stats.full,
			stats.reads, stats.marked, stats.gone, stats.emitted),
	}
end

if ns.addon then ns.addon.PreAggro = PreAggro end
