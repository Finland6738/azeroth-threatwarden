-- ThreatState: the state of every row (SAFE, WARNING, DANGER, UNKNOWN), who the tank is, and the mode of the monitor
-- (SPEC-03 §1.1 MON-04, §2, SPEC-09 Q7, ADR 0003). Lua 5.1, no game API (the clock and the timer through Compat).
-- Threatwarden's own.
--
-- Written on the rows of Data/ThreatModel.lua after each THREAT_UPDATED:
--   row.isTank       the row is treated as a tank (SPEC-03 §2.1): a designated tank (role TANK), or, when no watched unit
--                    has the TANK role (solo, roles NONE or secret [probe P9]), the row holding the mob
--   row.state        "SAFE", "WARNING", "DANGER", "UNKNOWN", or nil when the unit is not on the threat list (MON-05)
--   row.stateReason  why: nil (plain threshold), "predicted" (WARNING from the trend), "aggro" (a non tank holds the mob),
--                    "lost-aggro" (a designated tank lost the mob to a non tank), "behind" (the tank holds the mob but
--                    another has more threat, situation 2), "alone" (no one else on the list), "margin-unknown" (state
--                    only, no lead readable), "state-only" (from the game's state, the thresholds do not apply), or the
--                    reason of an UNKNOWN: secret, missing, error, no-unit, stale (or the second's reason for a tank)
--   row.stateSince   Compat.Now() of the last change of the shown state
--   row.predictedIn  seconds to DANGER of a predicted WARNING, else nil (predicted, ADR 0003)
--
-- Rules (SPEC-03 §2.2–§2.4; since M15.2 one pure function, ThreatState.Judge, which the plates use too): in `values`
-- a non tank compares its scaled % p with WARNING W and DANGER D, and is DANGER while it holds the mob; the tank holding
-- the mob compares the second's s = 100 - margin; in `state` the game's situation (and the holder's lead situation)
-- decide, without thresholds. Hysteresis HYSTERESIS points: a higher state
-- is entered at its threshold and left only HYSTERESIS points below it (MON-10); a state entered for another cause (a
-- predicted WARNING, a DANGER for the aggro) is not held by it and ends with its cause. Dwell DWELL seconds: a row rises at
-- once, but goes down or to UNKNOWN only when its last change is at least DWELL seconds old (MON-12); a held downgrade
-- is checked again by one timer, so it happens after the combat too (no scan then). Entering or leaving the threat
-- list is not a state change of the row and is immediate.
--
-- STATE_CHANGED(unitKey, mobKey, old, new) is emitted only for the shown state, after hysteresis and dwell: old nil =
-- the unit entered the list, new nil = it left it. A new mob or a new combat starts every row again without an event
-- (the pair (unit, mob) is new). THREAT_MODE_CHANGED(mode, reason) is emitted when ThreatScanner.mode or its reason
-- changes (MON-04).
--
-- AGGRO_CHANGED(mobKey, unitKey, oldUnitKey) is emitted when the row holding the mob (ThreatState.tank) is known and
-- differs from the last one known for the same mob and fight (SPEC-04 §1.1): oldUnitKey is nil for the first holder
-- known. A holder that becomes unknown says nothing, and its return is no change. It is emitted after the tanks are
-- known (row.isTank, ThreatState.designated) and BEFORE the STATE_CHANGED of the same update, so that Data/Alerts.lua
-- gives one alert for the change; the row states are not yet brought up to date then.
--
-- Thresholds: account.settings.monitor.warning and .danger (schema 2; their defaults, Q7, and ranges are the one place
-- Core/Config.lua), valid when warning is 50-99, danger 60-100 and at least warning + 5; otherwise both defaults.
-- Allocation-free per update (ARC-06).
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local ThreatState = {}
ns.ThreatState, ns.modules.ThreatState = ThreatState, ThreatState

local type, floor = type, math.floor

-- Decided by the owner (SPEC-09 Q7, 2026-11-26): 82 / 91; the player's settings override warning and danger.
local Limits, Defaults = ns.Config.MONITOR, ns.Config.MONITOR_DEFAULTS
ThreatState.DEFAULTS = { warning = Defaults.warning, danger = Defaults.danger, hysteresis = 3, dwell = 1 }
ThreatState.MIN_WARNING, ThreatState.MAX_WARNING = Limits.warning.min, Limits.warning.max
ThreatState.MIN_DANGER, ThreatState.MAX_DANGER = Limits.danger.min, Limits.danger.max
ThreatState.MIN_GAP = Limits.gap   -- danger at least warning + MIN_GAP
local WARNING_PATH, DANGER_PATH = "account.settings.monitor.warning", "account.settings.monitor.danger"

ThreatState.STATES = { "SAFE", "WARNING", "DANGER", "UNKNOWN" }
local LEVEL = { SAFE = 1, WARNING = 2, DANGER = 3 }   -- UNKNOWN has no level: leaving it is a rise, entering it a fall

ThreatState.mode, ThreatState.modeReason = "none", nil   -- the last mode announced (MON-04)
ThreatState.tank = nil          -- the row holding the mob, or nil: Unknown tank
ThreatState.tankReason = "unknown"   -- nil with a tank; "not-watched" (readable reads, no watched unit holds the mob)
                                     -- or "unknown" (nothing readable says who holds it)
ThreatState.designated = 0      -- watched units with the TANK role
ThreatState.self = nil          -- the player's row when on the list (the header's state, SPEC-03 §2.4)
ThreatState.changes = 0         -- STATE_CHANGED emitted
ThreatState.aggroChanges = 0    -- AGGRO_CHANGED emitted

local warning, danger = ThreatState.DEFAULTS.warning, ThreatState.DEFAULTS.danger
local lastMobKey, wasInCombat = nil, false
local lastHolderKey = nil       -- the unitKey of the last holder known on this mob in this fight
local timerPending, recheckAt = false, nil

local function emit(event, ...)
	if ns.Bus then ns.Bus.Emit(event, ...) end
end

local function whole(v)
	if type(v) ~= "number" or v ~= v then return nil end
	return floor(v + 0.5)
end

local function readSettings()
	local Config = ns.Config
	local w, d
	if Config and Config.Get then
		w, d = whole(Config:Get(WARNING_PATH)), whole(Config:Get(DANGER_PATH))
	end
	local D = ThreatState.DEFAULTS
	w, d = w or D.warning, d or D.danger
	if w < ThreatState.MIN_WARNING or w > ThreatState.MAX_WARNING or d < ThreatState.MIN_DANGER
		or d > ThreatState.MAX_DANGER or d < w + ThreatState.MIN_GAP then
		w, d = D.warning, D.danger
	end
	warning, danger = w, d
end

-- The thresholds in use: warning, danger (percent of the scaled threat).
function ThreatState.Thresholds() return warning, danger end

---------------------------------------------------------------------------------------------------------------------
-- The rules
---------------------------------------------------------------------------------------------------------------------
local function holds(rec)
	if rec.isTanking == true then return true end
	local g = rec.situation
	return type(g) == "number" and g >= 2
end

-- The level a value reaches with hysteresis from the shown state `cur` (SPEC-03 §2.2, MON-10).
local function byThreshold(v, cur)
	local h = ThreatState.DEFAULTS.hysteresis
	local level = LEVEL[cur] or 0
	if v >= danger or (level >= 3 and v >= danger - h) then return "DANGER" end
	if v >= warning or (level >= 2 and v >= warning - h) then return "WARNING" end
	return "SAFE"
end

-- The game's lead situation of the holder (0-3) as a state (SPEC-03 §2.3); nil when not readable.
local function byLead(l)
	if type(l) ~= "number" then return nil end
	if l <= 0 then return "SAFE" end
	if l == 1 then return "WARNING" end
	return "DANGER", "margin"
end

-- ThreatState.Judge(rec, ctx, cur) -> state, reason, predicted seconds: the rules of SPEC-03 §2.2-§2.4 as one pure
-- function (SPEC-10 §15.3), before the dwell. Used by the monitor (below) and by the plates (Data/PlateThreat.lua).
--   rec   a record as Compat.Threat.Read fills it: mode, reason, isTanking, situation, scaledPercent, leadSituation,
--         leadReason
--   ctx   stale (the read is too old), reason (why it is unknown: the read's reason or "stale"), isTank, isHolder (this
--         unit holds the mob), margin (the tank holder's margin over the second, 100 - s, calculated) and marginReason
--         ("alone" when no one else is on the list), holderKnown (some known unit holds the mob) and holderTank (that
--         one is treated as a tank), trend and trendConfidence (nil: no predicted WARNING)
--   cur   the state shown now (hysteresis, MON-10), or nil
--   curReason  the reason of the state shown now (nil or false: reached at its threshold). The hysteresis holds only a
--         state entered at its threshold (MON-10): a predicted WARNING ends with its prediction, a DANGER for the aggro
--         (or behind, from the lead, from the game's state) with its cause, whatever the value (#172)
-- Reads nothing of the game and keeps nothing: the same arguments give the same answer.
function ThreatState.Judge(rec, ctx, cur, curReason)
	if curReason then cur = nil end
	if ctx.stale or rec.mode == "none" then return "UNKNOWN", ctx.reason or "missing" end
	local mode = rec.mode
	if ctx.isHolder and ctx.isTank then
		-- the tank holding the mob: its margin over the second (MON-11)
		if rec.situation == 2 then return "DANGER", "behind" end
		if mode == "values" and type(ctx.margin) == "number" then
			return byThreshold(100 - ctx.margin, cur), nil
		end
		if mode == "values" and ctx.marginReason == "alone" then return "SAFE", "alone" end
		local state, why = byLead(rec.leadSituation)
		if state then return state, why or (mode == "state" and "state-only" or nil) end
		if mode == "state" then
			if rec.situation == 3 then return "SAFE", "margin-unknown" end
			return "UNKNOWN", rec.leadReason or "missing"
		end
		return "UNKNOWN", ctx.marginReason or "missing"
	end
	-- a designated tank that lost the mob to a non tank
	if ctx.isTank and ctx.holderKnown and not ctx.holderTank then return "DANGER", "lost-aggro" end
	if holds(rec) then return "DANGER", "aggro" end
	if mode == "state" then
		local g = rec.situation
		if g == 1 then return "WARNING", "state-only" end
		if g == 0 then return "SAFE", "state-only" end
		return "UNKNOWN", "missing"
	end
	local p = rec.scaledPercent
	if type(p) ~= "number" then return "UNKNOWN", ctx.reason or "missing" end
	local state = byThreshold(p, cur)
	if state == "SAFE" then
		local Calc = ns.ThreatCalc
		local predicted, t = Calc.PredictedWarning(p, ctx.trend, ctx.trendConfidence, danger)
		if predicted then return "WARNING", "predicted", t end
	end
	return state, nil
end
local Judge = ThreatState.Judge

-- The monitor's context of a row (one table, reused: nothing is allocated per update).
local rowCtx = {}

-- The state the row should show, before the dwell: state, reason, predicted seconds.
local function target(row, holderRow, holderTank)
	local ctx = rowCtx
	ctx.stale, ctx.reason = row.stale, row.reason
	ctx.isTank, ctx.isHolder = row.isTank, row.isHolder
	ctx.margin, ctx.marginReason = row.margin, row.marginReason
	ctx.holderKnown, ctx.holderTank = holderRow ~= nil, holderTank
	ctx.trend, ctx.trendConfidence = row.trend, row.trendConfidence
	return Judge(row.record, ctx, row.state, row.stateReason)
end

-- True when going from `old` to `new` is a rise (immediate, MON-12).
local function rises(old, new)
	if old == "UNKNOWN" then return new ~= "UNKNOWN" end
	if new == "UNKNOWN" then return false end
	return LEVEL[new] > LEVEL[old]
end

local recheck

local function holdUntil(due)
	if recheckAt == nil or due < recheckAt then recheckAt = due end
end

local function resetRow(row)
	row.state, row.stateReason, row.stateSince, row.predictedIn, row.stateUnit = nil, nil, 0, nil, nil
	row.ward = false
end

---------------------------------------------------------------------------------------------------------------------
-- Update
---------------------------------------------------------------------------------------------------------------------
-- Brings every row's state up to date with the model, emits AGGRO_CHANGED, STATE_CHANGED and THREAT_MODE_CHANGED.
-- Returns the number of shown state changes.
function ThreatState.Update()
	local Model, Scanner = ns.ThreatModel, ns.ThreatScanner
	if not Model or not Scanner then return 0 end
	local now = ns.Compat.Now()
	local rows, count, mobKey = Model.rows, Model.count, Model.mobKey
	local inCombat = Scanner.inCombat == true
	if mobKey ~= lastMobKey or (inCombat and not wasInCombat) then
		for i = 1, #rows do resetRow(rows[i]) end
		lastHolderKey = nil
	end
	lastMobKey, wasInCombat = mobKey, inCombat

	-- who is a tank (SPEC-03 §2.1)
	local designated, readable = 0, false
	for i = 1, count do
		local rec = rows[i].record
		if rec.role == "TANK" then designated = designated + 1 end
		local row = rows[i]
		if row.present and not row.stale and rec.mode ~= "none" then readable = true end
	end
	local holderRow = Model.holder
	ThreatState.designated = designated
	ThreatState.tank = holderRow
	if holderRow then
		ThreatState.tankReason = nil
	else
		ThreatState.tankReason = readable and "not-watched" or "unknown"
	end
	local holderTank = false
	for i = 1, count do
		local row = rows[i]
		if designated > 0 then
			row.isTank = row.record.role == "TANK"
		else   -- no tank at all: only the own pet is meant to hold a mob (M18.14)
			row.isTank = row.isHolder == true and row.record.unitToken == "pet"
		end
		if row == holderRow then holderTank = row.isTank end
	end

	-- who holds the mob changed (SPEC-04 §1.1): a fact of the monitor, with or without the alerts
	local holderKey = holderRow and mobKey ~= nil and holderRow.record.unitKey or nil
	if holderKey and holderKey ~= lastHolderKey then
		local oldKey = lastHolderKey
		lastHolderKey = holderKey
		ThreatState.aggroChanges = ThreatState.aggroChanges + 1
		emit("AGGRO_CHANGED", mobKey, holderKey, oldKey)
	end

	local dwell, changes, selfRow = ThreatState.DEFAULTS.dwell, 0, nil
	recheckAt = nil
	for i = 1, count do
		local row = rows[i]
		local rec = row.record
		local unitKey = rec.unitKey
		if row.stateUnit ~= unitKey then resetRow(row) end   -- the roster moved this place to another unit
		row.stateUnit = unitKey
		local old = row.state
		if not row.present then
			if old ~= nil then
				resetRow(row)
				row.stateUnit = unitKey
				changes = changes + 1
				ThreatState.changes = ThreatState.changes + 1
				emit("STATE_CHANGED", unitKey, mobKey, old, nil)
			end
		else
			if rec.unitToken == "player" then selfRow = row end
			local new, why, t = target(row, holderRow, holderTank)
			if new == old then
				row.stateReason, row.predictedIn = why, t
			elseif old == nil or rises(old, new) or now - row.stateSince >= dwell - 1e-9 then
				row.state, row.stateReason, row.predictedIn, row.stateSince = new, why, t, now
				changes = changes + 1
				ThreatState.changes = ThreatState.changes + 1
				emit("STATE_CHANGED", unitKey, mobKey, old, new)
			else
				holdUntil(row.stateSince + dwell)   -- a fall too soon: kept, checked again (MON-12)
			end
			-- a tank holding the mob with room: another look of SAFE, for the views only (M18.14)
			row.ward = row.state == "SAFE" and row.isHolder == true and rec.role == "TANK"
		end
	end
	for i = count + 1, #rows do
		local row = rows[i]
		if row.stateUnit ~= nil or row.state ~= nil then resetRow(row) end
	end
	ThreatState.self = selfRow

	local mode, reason = Scanner.mode or "none", Scanner.modeReason
	if mode ~= ThreatState.mode or reason ~= ThreatState.modeReason then
		ThreatState.mode, ThreatState.modeReason = mode, reason
		emit("THREAT_MODE_CHANGED", mode, reason)
	end

	if recheckAt and not timerPending then
		timerPending = true
		if not ns.Compat.After(recheckAt - now + 1e-3, recheck) then timerPending = false end
	end
	return changes
end

-- The state of a row (nil when the unit is not on the list) and its reason.
function ThreatState.Of(row)
	if not row then return nil end
	return row.state, row.stateReason
end

-- The one timer of the held downgrades: the rows age (the model) and the states follow, also after the combat.
recheck = function()
	timerPending = false
	if not (ns.Features and ns.Features.On("monitor")) or not ns.ThreatModel then return end
	ns.ThreatModel.Update()
	emit("THREAT_UPDATED", ns.ThreatModel.mobKey)
end

if ns.Bus then
	local Bus = ns.Bus
	Bus.On("THREAT_UPDATED", function()
		if not (ns.Features and ns.Features.On("monitor")) then return end
		ThreatState.Update()
	end)
	Bus.On("CONFIG_CHANGED", function(path)
		if path == WARNING_PATH or path == DANGER_PATH then readSettings() end
	end)
	Bus.On("CONFIG_LOADED", readSettings)
end

if ns.addon then ns.addon.ThreatState = ThreatState end
