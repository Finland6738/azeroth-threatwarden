-- ThreatScanner: who is read, when, and the pooled records of the reads (SPEC-03 §1.3–§1.4, SPEC-02 §1, ADR 0004).
-- Lua 5.1. Threatwarden's own.
--
-- Units watched, in roster order: "player", "pet" (when it exists), then party1-party4 in a party or raid1-raidN in a
-- raid, without the player's own raidN (Compat.Group.RaidIndex, UnitInRaid). The list is rebuilt only at
-- GROUP_ROSTER_UPDATE, UNIT_PET of the player and COMBAT_STARTED; names, class and role are read then, never per scan.
-- One record per unit from a pool that only grows (DAT-11): a scan allocates nothing (ARC-06, MON-08).
--
-- maxUnits (account.settings.monitor.maxUnits, default 40) is how many units one scan reads: player, pet, the
-- designated tanks (role TANK) and whoever held the mob at the last scan are read every time, the other places go round
-- robin in roster order. Each record carries `interval`, the time expected between two reads of it (1 / rate, times the
-- number of turns of the round robin), for the freshness of Data/ThreatModel.lua (SPEC-03 §1.5).
--
-- The scanner is active only while all of these hold (SPEC-03 §1.4, ARC-05): the `monitor` switch is on and the client
-- is recognised (ARC-01); the player is in combat; TargetTracker has a mob; a consumer wants it
-- (ThreatScanner.Want(name, on): in M2 the Monitor window, while it is shown). Otherwise nothing is read, no
-- tick runs and the threat events are not registered.
--
--   Tick: Scheduler.Start("threat", rate, scan, { combat = true }), rate 2-10 Hz, 5 provisional (Q14) [probe P10].
--   UNIT_THREAT_LIST_UPDATE(unit) for the mob (its token, or UnitIsUnit with it): a full scan is asked.
--   UNIT_THREAT_SITUATION_UPDATE(unit) for a watched token: that unit is read.
-- Asked scans are gathered (MON-07): at most one full scan every MIN_GAP (0.1 s); the waiting one runs at the end of the
-- gap, with one callback made once; a one-unit read merges into a waiting scan, and past UNIT_BURST one-unit reads in a
-- MIN_GAP the others ask a full scan instead (M8.6). Every read is of the current state,
-- with its own observedAt, so a duplicate or late event costs one read at most and never a wrong value; an event for a
-- unit that is not watched, for another mob, or with a secret payload, is ignored. [probe P6]: with timely events M0.7
-- may lower the tick to a safety net (SAFETY_HZ).
--
-- A read is Compat.Threat.Read (values, state only or none, with the reason: secret, nil, error, missing, no-unit),
-- plus Compat.Threat.ReadLead once per scan for the unit holding the mob. Secret values are never read: Compat turns
-- them into nil with their reason. Each full scan emits THREAT_SCANNED(mobKey) and sets the threat capabilities
-- (SPEC-03 §1.1); the mode of the monitor (MON-04) is kept in ThreatScanner.mode for Data/ThreatState.lua (M2.4).
--
-- Who is a tank (rec.role == "TANK", the one place every module asks, SPEC-03 §2.1): the assigned role (Unit.Role); with
-- the `platethreat` switch (SPEC-10 §15.10, SPEC-09 Q83, M15.2) also, only for a unit WITHOUT an assigned role (NONE or
-- secret), the raid's main tank (Unit.MainTank, only in a raid) or the game's tank aura (Unit.EffectiveTank). A chosen
-- HEALER or DAMAGER always wins. rec.roleBy says which decided: "role", "main-tank", "aura" (false: not a tank). The role
-- and the main tank are read at the roster events (GROUP_ROSTER_UPDATE, UNIT_PET, COMBAT_STARTED and, with the switch,
-- PLAYER_ROLES_ASSIGNED); the aura again every TANK_RECHECK seconds in combat, at the scan, for the units without a role
-- (a stance or a form changes without a group event; no UNIT_AURA). An unknown answer says nothing: never a guessed tank.
-- Switch off: the role only, as in v0.14.0 (PT-10), and neither question is asked.
--
-- The roster and the monitored mob are shared (SPEC-03 §8.5, M23.4): the three roster events and Data/TargetTracker.lua's two
-- work while at least one function that needs them is on (ThreatScanner.READERS, FeatureToggles.Follow, asked at CONFIG_LOADED,
-- at login and when one of their settings changes, never in a tick) or a consumer is registered (the window, the alerts, the
-- recorder, the plates and the cursor say so with Want: that is how the plates and Vigilwarden keep them without a listener
-- of their own). With none, no event is registered, nothing is read and no tick runs; with the first, it all starts again at
-- once, also in a fight.
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local ThreatScanner = {}
ns.ThreatScanner, ns.modules.ThreatScanner = ThreatScanner, ThreatScanner

local Compat = ns.Compat
local Unit, Group, Threat = Compat.Unit, Compat.Group, Compat.Threat
local type, pairs, pcall, error = type, pairs, pcall, error
local floor, ceil = math.floor, math.ceil

-- The settings account.settings.monitor.rate and .maxUnits, their defaults (Q14) and ranges are Core/Config.lua's.
local Limits, Defaults = ns.Config.MONITOR, ns.Config.MONITOR_DEFAULTS
ThreatScanner.DEFAULTS = { rate = Defaults.rate, maxUnits = Defaults.maxUnits }
ThreatScanner.MIN_RATE, ThreatScanner.MAX_RATE = Limits.rate.min, Limits.rate.max
ThreatScanner.MIN_UNITS, ThreatScanner.MAX_UNITS = Limits.maxUnits.min, Limits.maxUnits.max
ThreatScanner.MIN_GAP = 0.1          -- seconds between two full scans asked by events (MON-07)
ThreatScanner.UNIT_BURST = 8         -- units read one by one in a MIN_GAP; more events ask one full scan (M8.6, Q36)
ThreatScanner.SAFETY_HZ = nil        -- [probe P6]: a lower safety-net tick when the events prove timely
ThreatScanner.TICK = "threat"
ThreatScanner.TANK_RECHECK = 5       -- seconds between two questions of the tank aura in combat (SPEC-10 §15.10)
local RATE_PATH, UNITS_PATH = "account.settings.monitor.rate", "account.settings.monitor.maxUnits"

local PARTY, RAID = {}, {}
for i = 1, 4 do PARTY[i] = "party" .. i end
for i = 1, 40 do RAID[i] = "raid" .. i end

ThreatScanner.units = {}      -- the watched tokens, in roster order
ThreatScanner.records = {}    -- the pool: records[i] is the record of units[i] (more may wait unused)
ThreatScanner.count = 0       -- watched units
local units, records = ThreatScanner.units, ThreatScanner.records
local byToken = {}            -- token -> record, for the situation events

ThreatScanner.consumers = {}  -- name -> true
ThreatScanner.enabled = false -- game events of the roster registered (the monitor switch was on at login, something needs them)
local armed = false           -- Enable ran: the monitor switch was on at login
-- The functions that need the shared readers (SPEC-03 §8.5); a consumer of the scanner counts too.
ThreatScanner.READERS = { "monitor", "alerts", "coach", "recording", "heatRaid", "mobs", "plateThreat", "cursor" }
local RealTracker = ns.TargetTracker   -- the demo puts an invented one in ns.TargetTracker while it runs
local readers                          -- FeatureToggles.Follow(READERS), made at the first reading
ThreatScanner.active = false
ThreatScanner.inCombat = false
ThreatScanner.mode = "none"   -- the best mode of the last full scan (MON-04)
ThreatScanner.modeReason = nil
ThreatScanner.lastScanAt = -math.huge
ThreatScanner.scans, ThreatScanner.reads = 0, 0
ThreatScanner.turns = 1       -- turns of the round robin at the last scan (1: everybody read)
ThreatScanner.holder = nil    -- the record holding the mob at the last scan
-- The answers of the wider tank detection that said nothing (numbers only, for /atw debug).
ThreatScanner.tankAnswers = { secret = 0, missing = 0 }
local tankAnswers = ThreatScanner.tankAnswers
local tankCheckedAt = -math.huge   -- Compat.Now() of the last question of the tank auras

-- The data quality (MON-03, SPEC-03 §1.5): reads of the last QUALITY_SECONDS in one-second buckets, made once.
-- A read "nil" (not on the list) is not an error and does not count.
ThreatScanner.QUALITY_SECONDS = 10
local qualitySecond, qualityGood, qualityAll = {}, {}, {}
for i = 1, 10 do qualitySecond[i], qualityGood[i], qualityAll[i] = -1, 0, 0 end

local function countQuality(mode, reason, now)
	if mode == "none" and reason == "nil" then return end
	local second = floor(now)
	local i = second % 10 + 1
	if qualitySecond[i] ~= second then qualitySecond[i], qualityGood[i], qualityAll[i] = second, 0, 0 end
	qualityAll[i] = qualityAll[i] + 1
	if mode ~= "none" then qualityGood[i] = qualityGood[i] + 1 end
end

-- The percentage (0-100) of valid reads (values or state) in the last 10 s, or nil when there were none.
function ThreatScanner.Quality(now)
	local second = floor(now)
	local good, all = 0, 0
	for i = 1, 10 do
		local age = second - qualitySecond[i]
		if qualitySecond[i] >= 0 and age >= 0 and age < 10 then
			good, all = good + qualityGood[i], all + qualityAll[i]
		end
	end
	if all == 0 then return nil end
	return good * 100 / all
end

local rate, maxUnits = ThreatScanner.DEFAULTS.rate, ThreatScanner.DEFAULTS.maxUnits
local scanning, pending = false, false
local burstAt, burstReads                     -- the start of the MIN_GAP of the one-unit reads, and how many it saw
local window = { shown = false }
local cursor = 0              -- the round robin: the last record index read in turn

local function emit(event, ...)
	if ns.Bus then ns.Bus.Emit(event, ...) end
end

local function clampSetting(path, low, high, default)
	local value = ns.Config and ns.Config.Get and ns.Config:Get(path)
	if type(value) ~= "number" or value ~= value then return default end
	value = floor(value + 0.5)
	if value < low then return low end
	if value > high then return high end
	return value
end

local function readSettings()
	rate = clampSetting(RATE_PATH, ThreatScanner.MIN_RATE, ThreatScanner.MAX_RATE, ThreatScanner.DEFAULTS.rate)
	maxUnits = clampSetting(UNITS_PATH, ThreatScanner.MIN_UNITS, ThreatScanner.MAX_UNITS, ThreatScanner.DEFAULTS.maxUnits)
end

function ThreatScanner.Rate() return rate end
function ThreatScanner.MaxUnits() return maxUnits end

---------------------------------------------------------------------------------------------------------------------
-- Records and the roster
---------------------------------------------------------------------------------------------------------------------
local function clearReading(rec)
	rec.mode, rec.reason, rec.observedAt, rec.source, rec.stale = "none", nil, 0, "unknown", false
	rec.isTanking, rec.situation, rec.scaledPercent, rec.rawPercent, rec.rawThreat = nil, nil, nil, nil, nil
	rec.leadPercent, rec.leadSituation, rec.leadReason = nil, nil, nil
	rec.mobToken, rec.mobKey, rec.scanned = nil, nil, false
end

local function newRecord()
	local rec = Threat.NewRecord()
	rec.interval = 1 / rate
	clearReading(rec)
	return rec
end

-- The wider tank detection is on: the `platethreat` switch, with `plates` (SPEC-10 §15.10, §15.12).
local function widerOn()
	local Features = ns.Features
	return Features ~= nil and Features.PlateThreat ~= nil and Features.PlateThreat()
end
ThreatScanner.WiderTanks = widerOn

local function counted(reason)
	if reason == "secret" then
		tankAnswers.secret = tankAnswers.secret + 1
	elseif reason == "missing" then
		tankAnswers.missing = tankAnswers.missing + 1
	end
end

-- Alone no unit is a tank (M18.14, SPEC-03 §2.1): whoever holds a mob there is the one it hits, whatever role or aura
-- the game gives.
local function noTankAlone(rec)
	if rec.role == "TANK" and not Group.InGroup() then rec.role, rec.roleBy = nil, false end
end

-- The role of a unit without an assigned role from the main tank (asked at the roster events: `events`) and the aura.
local function widerTank(rec, events)
	local token = rec.unitToken
	if events then
		local mainTank, why = nil, nil
		if Group.InRaid() then
			mainTank, why = Unit.MainTank(token)
			counted(why)
		end
		rec.mainTank = mainTank == true
	end
	local aura, why = Unit.EffectiveTank(token)
	counted(why)
	if rec.mainTank then
		rec.role, rec.roleBy = "TANK", "main-tank"
	elseif aura == true then
		rec.role, rec.roleBy = "TANK", "aura"
	else
		rec.role, rec.roleBy = nil, false
	end
	noTankAlone(rec)
end

-- Name, class and role of a record, and its key ("unit:" .. GUID, else "tok:" .. token). Never a secret value.
local function readIdentity(rec)
	local token = rec.unitToken
	local guid = Unit.GUID(token)
	rec.unitKey = guid and ("unit:" .. guid) or ("tok:" .. token)
	rec.unitName = (Unit.Name(token))
	rec.classFile = (Unit.Class(token))
	local role, reason = Unit.Role(token)
	rec.role, rec.roleBy, rec.assigned, rec.mainTank = role, role == "TANK" and "role" or false, role ~= nil, false
	if role == nil and widerOn() then widerTank(rec, true) end
	noTankAlone(rec)
	if reason == "secret" then
		Compat:SetCapability("roles", Compat.RESTRICTED, "secret role")
	elseif reason == nil or reason == "none" then
		Compat:SetCapability("roles", Compat.AVAILABLE, nil)
	end
end

local function addUnit(n, token, always)
	local rec = records[n]
	if not rec then
		rec = newRecord()
		records[n] = rec
	end
	local oldToken, oldKey = rec.unitToken, rec.unitKey
	rec.unitToken, rec.always, rec.inUse = token, always, true
	units[n] = token
	byToken[token] = rec
	readIdentity(rec)
	-- a new token, or the same token naming another unit (a roster change shifts partyN / raidN, a new pet): the read
	-- of the previous unit is not this one's (#173, SPEC-03 §2.5, ADR 0003)
	if oldToken ~= token or oldKey ~= rec.unitKey then clearReading(rec) end
	return n
end

-- Builds the list of watched units again (SPEC-03 §1.3). Allocates only for a bigger roster than ever before.
function ThreatScanner.Rebuild()
	for token in pairs(byToken) do byToken[token] = nil end
	local n = addUnit(1, "player", true)
	if Unit.Exists("pet") == true then n = addUnit(n + 1, "pet", true) end
	if Group.InRaid() then
		local size, me = Group.Size(), Group.RaidIndex()
		if size > 40 then size = 40 end
		for i = 1, size do
			local token = RAID[i]
			if i ~= me and not (me == nil and Unit.IsUnit(token, "player") == true) then
				n = addUnit(n + 1, token, false)
			end
		end
	elseif Group.InGroup() then
		local size = Group.Size() - 1
		if size > 4 then size = 4 end
		for i = 1, size do n = addUnit(n + 1, PARTY[i], false) end
	end
	for i = n + 1, #units do units[i] = nil end
	for i = n + 1, #records do
		local rec = records[i]
		if rec.inUse then
			clearReading(rec)
			rec.inUse, rec.unitToken, rec.unitKey, rec.unitName, rec.classFile, rec.role = false, nil, nil, nil, nil, nil
			rec.roleBy, rec.assigned, rec.mainTank = false, false, false
		end
	end
	ThreatScanner.count = n
	if cursor > n then cursor = 0 end
	ThreatScanner.holder = nil
	tankCheckedAt = Compat.Now()
	return n
end

-- The tank auras again (SPEC-10 §15.10): every TANK_RECHECK seconds, at a scan, for the units without a role.
local function recheckTanks(now)
	if now - tankCheckedAt < ThreatScanner.TANK_RECHECK - 1e-6 or not widerOn() then return end
	tankCheckedAt = now
	for i = 1, ThreatScanner.count do
		local rec = records[i]
		if rec.assigned == false then widerTank(rec, false) end
	end
end

function ThreatScanner.RecordOf(token) return byToken[token] end

local function clearAll()
	for i = 1, ThreatScanner.count do clearReading(records[i]) end
	ThreatScanner.holder = nil
	ThreatScanner.mode, ThreatScanner.modeReason = "none", nil
end

---------------------------------------------------------------------------------------------------------------------
-- Reading
---------------------------------------------------------------------------------------------------------------------
local RANK = { values = 3, state = 2, none = 1 }

local function readOne(rec, mobToken, mobKey)
	rec.mode = Threat.Read(rec.unitToken, mobToken, rec)
	rec.mobToken, rec.mobKey, rec.stale, rec.scanned = mobToken, mobKey, false, true
	countQuality(rec.mode, rec.reason, Compat.Now())
	ThreatScanner.reads = ThreatScanner.reads + 1
end

local function holds(rec)
	if rec.isTanking == true then return true end
	local s = rec.situation
	return rec.mode ~= "none" and type(s) == "number" and s >= 2
end

-- What the reads of the last scan proved (SPEC-03 §1.1). Only a decisive answer changes a capability.
local function setCapabilities(anyValues, anyState, anySecret, anyMissing, groupRead, holder)
	if anyValues then
		Compat:SetCapability("threatValues", Compat.AVAILABLE, nil)
	elseif anySecret then
		Compat:SetCapability("threatValues", Compat.RESTRICTED, "secret values")
	elseif anyMissing then
		Compat:SetCapability("threatValues", Compat.MISSING, nil)
	end
	if anyValues or anyState then
		Compat:SetCapability("threatState", Compat.AVAILABLE, nil)
	elseif anySecret then
		Compat:SetCapability("threatState", Compat.RESTRICTED, "secret state")
	elseif anyMissing then
		Compat:SetCapability("threatState", Compat.MISSING, nil)
	end
	if holder then
		if holder.leadPercent ~= nil then
			Compat:SetCapability("threatLead", Compat.AVAILABLE, nil)
		elseif holder.leadReason == "secret" then
			Compat:SetCapability("threatLead", Compat.RESTRICTED, "secret lead")
		elseif holder.leadReason == "missing" then
			Compat:SetCapability("threatLead", Compat.MISSING, nil)
		end
	end
	if groupRead then Compat:SetCapability("groupThreat", Compat.AVAILABLE, nil) end
end

local function scanBody()
	local Tracker = ns.TargetTracker
	if not (Tracker and Tracker.Check()) or not ThreatScanner.active then return end
	local mobToken, mobKey = Tracker.mobToken, Tracker.mobKey
	recheckTanks(Compat.Now())
	local count, period = ThreatScanner.count, 1 / rate
	local budget = maxUnits
	local lastHolder = ThreatScanner.holder

	-- first the units read every time
	local fixed = 0
	for i = 1, count do
		local rec = records[i]
		rec.scanned = false
		if rec.always or rec.role == "TANK" or rec == lastHolder then
			fixed = fixed + 1
			if budget > 0 then
				readOne(rec, mobToken, mobKey)
				rec.interval = period
				budget = budget - 1
			end
		end
	end
	-- then the others in turn
	local others = count - fixed
	local turns = 1
	if others > 0 then
		if budget <= 0 then
			turns = 0   -- no place left: they wait (interval nil below)
		else
			turns = ceil(others / budget)
			local visited, i = 0, cursor
			while budget > 0 and visited < count do
				i = i % count + 1
				visited = visited + 1
				local rec = records[i]
				if not rec.scanned then
					readOne(rec, mobToken, mobKey)
					budget = budget - 1
					cursor = i
				end
			end
		end
		for i = 1, count do
			local rec = records[i]
			if not (rec.always or rec.role == "TANK" or rec == lastHolder) then
				rec.interval = turns > 0 and period * turns or nil
			end
		end
	end
	ThreatScanner.turns = turns

	-- who holds the mob, the lead of the holder, the mode and the capabilities
	local holder, best, bestReason, playerRec = nil, nil, nil, nil
	local anyValues, anyState, anySecret, anyMissing, groupRead = false, false, false, false, false
	for i = 1, count do
		local rec = records[i]
		if rec.scanned then
			local mode, reason = rec.mode, rec.reason
			if not holder and holds(rec) then holder = rec end
			if mode == "values" then anyValues = true elseif mode == "state" then anyState = true end
			if reason == "secret" then anySecret = true elseif reason == "missing" then anyMissing = true end
			if mode ~= "none" and not rec.always then groupRead = true end
			if reason ~= "nil" or mode ~= "none" then
				if not best or RANK[mode] > RANK[best] then best = mode end
				if mode == "none" and not bestReason then bestReason = reason end
			end
			if rec.unitToken == "player" then playerRec = rec end
		end
	end
	if holder then Threat.ReadLead(holder.unitToken, mobToken, holder) end
	ThreatScanner.holder = holder
	if playerRec and (playerRec.reason ~= "nil" or playerRec.mode ~= "none") then bestReason = playerRec.reason end
	ThreatScanner.mode = best or "none"
	if best then ThreatScanner.modeReason = bestReason else ThreatScanner.modeReason = "nil" end
	setCapabilities(anyValues, anyState, anySecret, anyMissing, groupRead, holder)

	ThreatScanner.lastScanAt = Compat.Now()
	ThreatScanner.scans = ThreatScanner.scans + 1
	emit("THREAT_SCANNED", mobKey)
end

-- One full scan now (the tick, a gathered event, a test). Allocation-free after the warm-up (MON-08).
function ThreatScanner.Scan()
	if scanning or not ThreatScanner.active then return false end
	scanning = true
	local ok, err = pcall(scanBody)
	scanning = false
	if not ok then error(err, 0) end
	return true
end
local scan = ThreatScanner.Scan

-- The waiting scan of MON-07: the one callback, made once.
local function flush()
	pending = false
	if ThreatScanner.active and Compat.Now() - ThreatScanner.lastScanAt >= ThreatScanner.MIN_GAP - 1e-6 then scan() end
end

-- An event asks a full scan: now, or at the end of the gap when one ran less than MIN_GAP ago.
function ThreatScanner.RequestScan()
	if not ThreatScanner.active or scanning or pending then return false end
	local wait = ThreatScanner.lastScanAt + ThreatScanner.MIN_GAP - Compat.Now()
	if wait <= 1e-6 then return scan() end
	pending = true
	if not Compat.After(wait, flush) then pending = false end
	return false
end

-- An event asks one unit: read now, unless a full scan is waiting (it will read the unit). Each such read redraws the
-- model, the states and the list, about 40 % of a scan: past UNIT_BURST of them in a MIN_GAP (many units changing
-- status at once, in one frame) the others are gathered into one full scan, so that a burst has a bounded cost.
local function requestUnit(rec)
	if not ThreatScanner.active or scanning or pending then return end
	local now = Compat.Now()
	if not burstAt or now - burstAt >= ThreatScanner.MIN_GAP - 1e-6 or now < burstAt then burstAt, burstReads = now, 0 end
	burstReads = burstReads + 1
	if burstReads > ThreatScanner.UNIT_BURST then
		ThreatScanner.RequestScan()
		return
	end
	local Tracker = ns.TargetTracker
	local mobToken, mobKey = Tracker.mobToken, Tracker.mobKey
	if not mobToken then return end
	readOne(rec, mobToken, mobKey)
	emit("THREAT_SCANNED", mobKey)
end

---------------------------------------------------------------------------------------------------------------------
-- Being active
---------------------------------------------------------------------------------------------------------------------
local function hasConsumer()
	for _ in pairs(ThreatScanner.consumers) do return true end
	return false
end

local function shouldRun()
	if not ThreatScanner.enabled or not (ns.Features and ns.Features.On("monitor")) then return false end
	if ns.addon and ns.addon.isForever == false then return false end
	local Tracker = ns.TargetTracker
	return ThreatScanner.inCombat and Tracker ~= nil and Tracker.mobToken ~= nil and hasConsumer()
end

local threatEvents = {}

local function tick() scan() end

local function start()
	ThreatScanner.active = true
	readSettings()
	ThreatScanner:RegisterEvent("UNIT_THREAT_LIST_UPDATE", threatEvents.onEvent)
	ThreatScanner:RegisterEvent("UNIT_THREAT_SITUATION_UPDATE", threatEvents.onEvent)
	ns.Scheduler.Start(ThreatScanner.TICK, rate, tick, { combat = true })
	scan()
end

local function stop()
	ThreatScanner.active, pending = false, false
	burstAt = nil
	ns.Scheduler.Stop(ThreatScanner.TICK)
	ThreatScanner:UnregisterEvent("UNIT_THREAT_LIST_UPDATE")
	ThreatScanner:UnregisterEvent("UNIT_THREAT_SITUATION_UPDATE")
end

-- Starts or stops the scanner to match its conditions. Returns whether it is active.
function ThreatScanner.Refresh()
	local want = shouldRun()
	if want and not ThreatScanner.active then start()
	elseif not want and ThreatScanner.active then stop() end
	return ThreatScanner.active
end

-- Does anything need the roster and the monitored mob now? A function of READERS that works, or a consumer.
function ThreatScanner.Needed()
	local FT = ns.FeatureToggles
	if FT and not readers then
		readers = FT.Follow(ThreatScanner.READERS)
		-- the module of the plates and Vigilwarden say what they need with Want: their own switches are not listened to here
		-- (Plates.Want and Vigilwarden's view ask again when the plates or a part of the module stop or start, M23.5)
		readers.paths["account.settings.plates.enabled"] = nil
		readers.paths["account.settings.vigil.enabled"] = nil
	end
	return readers == nil or readers.on or hasConsumer()
end

local onRoster

-- The roster events, the tracker and the scanner follow what is needed (SPEC-03 §8.5).
local function syncRoster()
	if not armed then return end
	local want = ThreatScanner.Needed()
	if want and not ThreatScanner.enabled then
		ThreatScanner:RegisterEvent("GROUP_ROSTER_UPDATE", onRoster)
		ThreatScanner:RegisterEvent("UNIT_PET", onRoster)
		-- the roles chosen again (SPEC-10 §15.10): only with the wider tank detection (PT-10)
		if widerOn() then ThreatScanner:RegisterEvent("PLAYER_ROLES_ASSIGNED", onRoster) end
		ThreatScanner.enabled = true
		readSettings()
		ThreatScanner.inCombat = ns.addon and ns.addon.inCombat == true or false
		ThreatScanner.Rebuild()
		if RealTracker then RealTracker.Sync(true) end
	elseif not want and ThreatScanner.enabled then
		ThreatScanner.enabled = false
		ThreatScanner:UnregisterEvent("GROUP_ROSTER_UPDATE")
		ThreatScanner:UnregisterEvent("UNIT_PET")
		ThreatScanner:UnregisterEvent("PLAYER_ROLES_ASSIGNED")
		ThreatScanner.Refresh()   -- stops the tick and the threat events
		clearAll()
		if RealTracker then RealTracker.Sync(false) end
	end
	ThreatScanner.Refresh()
end

-- Asks the functions again (the answer is kept) and follows them. Returns whether the readers work now.
function ThreatScanner.SyncReaders()
	ThreatScanner.Needed()
	if readers then readers:Read() end
	syncRoster()
	return ThreatScanner.enabled
end

-- A consumer wants the readings (on) or no longer (off): the window in M2, alerts (M3) and recording (M4) later.
function ThreatScanner.Want(name, on)
	if type(name) ~= "string" then return false end
	ThreatScanner.consumers[name] = on and true or nil
	syncRoster()
	return ThreatScanner.Refresh()
end

local function windowWants()
	return window.shown
end

---------------------------------------------------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------------------------------------------------
function threatEvents.onEvent(event, unit)
	if not ThreatScanner.active or type(unit) ~= "string" or Compat.IsSecret(unit) then return end
	local mobToken = ns.TargetTracker and ns.TargetTracker.mobToken
	if not mobToken then return end
	if event == "UNIT_THREAT_LIST_UPDATE" then
		if unit == mobToken or Unit.IsUnit(unit, mobToken) == true then
			Compat:SetCapability("threatEvents", Compat.AVAILABLE, nil)
			ThreatScanner.RequestScan()
		end
	elseif event == "UNIT_THREAT_SITUATION_UPDATE" then
		local rec = byToken[unit]
		if rec then requestUnit(rec) end
	end
end

function onRoster(event, unit)
	if event == "UNIT_PET" and unit ~= "player" then return end
	ThreatScanner.Rebuild()
	ThreatScanner.Refresh()
end

function ThreatScanner.Enable()
	if armed or not (ns.Features and ns.Features.On("monitor")) then return false end
	local AceEvent = LibStub and LibStub("AceEvent-3.0", true)
	if not AceEvent then return false end
	AceEvent:Embed(ThreatScanner)
	armed = true
	readSettings()
	ThreatScanner.inCombat = ns.addon and ns.addon.inCombat == true or false
	if ns.addon and ns.addon.AddDebugSection then ns.addon:AddDebugSection("Threat scanner", ThreatScanner.DebugLines) end
	ThreatScanner.SyncReaders()
	ThreatScanner.Refresh()
	return true
end

if ns.Bus then
	local Bus = ns.Bus
	Bus.On("COMBAT_STARTED", function()
		ThreatScanner.inCombat = true
		if not ThreatScanner.enabled then return end
		ThreatScanner.Rebuild()
		clearAll()
		ThreatScanner.Refresh()
	end)
	Bus.On("COMBAT_ENDED", function()
		ThreatScanner.inCombat = false
		for i = 1, ThreatScanner.count do records[i].stale = true end   -- SPEC-03 §1.4: kept, all stale
		ThreatScanner.Refresh()
	end)
	Bus.On("TARGET_CHANGED", function()
		if not ThreatScanner.enabled then return end
		clearAll()
		local was = ThreatScanner.active
		if ThreatScanner.Refresh() and was then ThreatScanner.RequestScan() end
	end)
	Bus.On("WINDOW_SHOWN", function(shown)
		window.shown = shown == true
		ThreatScanner.Want("window", windowWants())
	end)
	Bus.On("CONFIG_LOADED", function()
		if armed then ThreatScanner.SyncReaders() end
	end)
	Bus.On("CONFIG_CHANGED", function(path)
		if readers and readers:Concerns(path) then
			ThreatScanner.SyncReaders()
			return
		end
		if path ~= RATE_PATH and path ~= UNITS_PATH then return end
		local oldRate = rate
		readSettings()
		if ThreatScanner.active and rate ~= oldRate then
			ns.Scheduler.Start(ThreatScanner.TICK, rate, tick, { combat = true })
		end
	end)
end
if ns.OnEnable then ns.OnEnable(ThreatScanner.Enable) end

-- How many watched units are tanks, by what decided it: total, role, main tank, aura.
function ThreatScanner.Tanks()
	local all, byRole, byMain, byAura = 0, 0, 0, 0
	for i = 1, ThreatScanner.count do
		local rec = records[i]
		if rec.role == "TANK" then
			all = all + 1
			if rec.roleBy == "main-tank" then byMain = byMain + 1
			elseif rec.roleBy == "aura" then byAura = byAura + 1
			else byRole = byRole + 1 end
		end
	end
	return all, byRole, byMain, byAura
end

-- /atw debug: counts and modes only, never a name, a GUID or a value.
function ThreatScanner.DebugLines()
	local lines = {
		("%s, %d unit(s) watched, max %d, %g Hz, %d turn(s)"):format(ThreatScanner.active and "active" or "idle",
			ThreatScanner.count, maxUnits, rate, ThreatScanner.turns),
		("%d scan(s), %d read(s), mode %s%s"):format(ThreatScanner.scans, ThreatScanner.reads, ThreatScanner.mode,
			ThreatScanner.modeReason and (" (" .. ThreatScanner.modeReason .. ")") or ""),
	}
	if widerOn() then   -- SPEC-10 §15.10: the wider tank detection
		local all, byRole, byMain, byAura = ThreatScanner.Tanks()
		lines[#lines + 1] = ("tanks: %d (role %d, main tank %d, aura %d) · answers secret %d, missing %d"):format(all,
			byRole, byMain, byAura, tankAnswers.secret, tankAnswers.missing)
	end
	return lines
end

if ns.addon then ns.addon.ThreatScanner = ThreatScanner end
