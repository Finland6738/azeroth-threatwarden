-- MouseThreat: the player's threat on the unit under the pointer (`mouseover`), for the label near the cursor of
-- Vigilwarden (M20.5, SPEC-11 §4, issue #214). Threatwarden's own. Lua 5.1, no frame.
--
-- MouseThreat.Read() fills and returns ONE reused record { source, mode, percent, state, reason }, or nil when there is
-- nothing to show: no hostile living `mouseover`, demo mode, or the player is not on its threat list (CT-02). `mode` is
-- "values" (percent: the whole scaled %), "state" (no number) or "none" (state "UNKNOWN", `reason` says why; only on a mob
-- the player fights). The sources, in order, the first that has the mob (SPEC-11 §4.2):
--   monitor  the monitored mob: the monitor's row of the player, its shown state; no read
--   tracker  a mob of the multi-mob tracker, its row of the player read less than FRESH seconds ago; no read
--   plate    its plate has an own read of the player less than FRESH seconds old (SPEC-10 §15.2); no read
--   own      one read of "player" on "mouseover" (plus the lead when the player holds it as its tank, as the plates), at
--            most one every INTERVAL seconds: outside the budgets of the tracker and of the plates (CT-04)
-- The state comes from ThreatState.Judge with the player's thresholds, a hysteresis and a dwell of its own (CT-05),
-- started again when the mob changes. No trend, no time, no prediction.
--
-- MouseThreat.Listen(fn) registers UPDATE_MOUSEOVER_UNIT (which only says that the mouseover changed; nil unregisters):
-- the only game event, and only while the label's part works in combat. Nothing of the mob is kept beyond its key and
-- its shown state: no name, no GUID or value on the Bus, in /atw debug or in saved data (CT-06).
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local MouseThreat = {}
ns.MouseThreat, ns.modules.MouseThreat = MouseThreat, MouseThreat

local Compat = ns.Compat
local Unit, Threat = Compat.Unit, Compat.Threat
-- The real modules: demo mode puts invented ones in ns.TargetTracker and ns.ThreatScanner (Core/Demo.lua).
local RealTracker, RealScanner = ns.TargetTracker, ns.ThreatScanner
local type, floor, huge = type, math.floor, math.huge

MouseThreat.UNIT = "mouseover"
MouseThreat.INTERVAL = 0.2   -- seconds between two reads of its own (CT-04)
MouseThreat.FRESH = 1        -- a read of the tracker or of a plate older than this is not used
local UNIT = MouseThreat.UNIT

MouseThreat.record = { source = false, mode = "none", percent = false, state = false, reason = false, ward = false }
local out = MouseThreat.record

-- Counts for /atw debug (numbers only).
MouseThreat.stats = { reads = 0, leads = 0, secret = 0, stale = 0, missing = 0, error = 0, ["no-unit"] = 0,
	lastSource = false }
local stats = MouseThreat.stats

-- The mob under the pointer: its readable GUID and key (false without one), made again only when the mob changes.
local mobGUID, mobKey = false, false
-- The shown state of this mob and the dwell that holds it (MON-10, MON-12).
local shown, shownReason, since = false, false, 0
-- The last own read: when it was made and whether its record still speaks of the mob under the pointer.
local ownAt, ownValid = -huge, false
local own = nil          -- the reused record of the own read, made at the first use
local ctx = {}           -- the context of ThreatState.Judge, reused

local function forget()
	shown, shownReason, since = false, false, 0
	ownValid = false
end

-- A living hostile unit is under the pointer (CT-01).
function MouseThreat.Enemy()
	return Unit.Exists(UNIT) == true and Unit.IsDead(UNIT) ~= true and Unit.CanAttack("player", UNIT) == true
end

-- The pointer left or came over a unit (UPDATE_MOUSEOVER_UNIT): a mob without a readable GUID starts again.
function MouseThreat.Changed()
	if not mobGUID then forget() end
	ownValid = false
end

function MouseThreat.Reset()
	mobGUID, mobKey = false, false
	forget()
end

local function identify()
	local guid = Unit.GUID(UNIT) or false
	if guid ~= mobGUID then
		mobGUID, mobKey = guid, guid and ("mob:" .. guid) or false
		forget()
	end
end

---------------------------------------------------------------------------------------------------------------------
-- The record
---------------------------------------------------------------------------------------------------------------------
local function unknown(source, reason)
	reason = reason or "missing"
	if stats[reason] == nil then reason = "missing" end
	stats[reason] = stats[reason] + 1
	out.source, out.mode, out.percent, out.state, out.reason = source, "none", false, "UNKNOWN", reason
	out.ward = false
	return out
end

-- `ward`: a tank holding the mob with room, another look of SAFE (M18.14).
local function answer(source, mode, scaled, state, reason, ward)
	if state == "UNKNOWN" or state == false or state == nil or (mode ~= "values" and mode ~= "state") then
		return unknown(source, reason)
	end
	local percent = false
	if mode == "values" and type(scaled) == "number" and scaled == scaled and scaled ~= huge and scaled ~= -huge then
		percent = floor(scaled + 0.5)
	end
	out.source, out.mode, out.percent, out.state, out.reason = source, percent and "values" or "state", percent, state,
		false
	out.ward = ward == true and state == "SAFE"
	return out
end

---------------------------------------------------------------------------------------------------------------------
-- Sources
---------------------------------------------------------------------------------------------------------------------
-- The monitored mob, by its key, or (a secret GUID) by the comparison of the two tokens where the client allows it.
local function isMonitored()
	if not RealTracker.mobKey or not RealScanner.active then return false end
	if mobKey then return mobKey == RealTracker.mobKey end
	local token = RealTracker.mobToken
	return token ~= nil and Unit.CanCompare(UNIT, token) == true and Unit.IsUnit(UNIT, token) == true
end

-- The record, false when the monitor has the mob and the player is not on its list, nil when it cannot say yet.
local function fromMonitor()
	local Model = ns.ThreatModel
	if not Model or Model.mobKey ~= RealTracker.mobKey then return nil end
	local row = Model.RowOf("player")
	if not row then return nil end
	local rec = row.record
	if not row.present then
		if rec.mode == "none" and rec.reason == "nil" then return false end
		return nil
	end
	if row.state == nil then return nil end
	shown, shownReason, since = row.state, row.stateReason or false, row.stateSince or 0
	return answer("monitor", rec.mode, rec.scaledPercent, row.state, row.stateReason or row.reason, row.ward)
end

local LEVEL = { SAFE = 1, WARNING = 2, DANGER = 3 }
local function rises(old, new)
	if old == "UNKNOWN" then return new ~= "UNKNOWN" end
	if new == "UNKNOWN" then return false end
	return LEVEL[new] > LEVEL[old]
end

-- ThreatState.Judge on ctx, with the dwell: a rise at once, a fall only `dwell` seconds after the last change.
local function judge(rec, now)
	local new, why = ns.ThreatState.Judge(rec, ctx, shown or nil, shownReason)
	if new == shown then
		shownReason = why or false
	elseif shown == false or rises(shown, new) or now - since >= ns.ThreatState.DEFAULTS.dwell - 1e-9 then
		shown, shownReason, since = new, why or false, now
	end
end

local function holds(rec)
	if rec.isTanking == true then return true end
	local g = rec.situation
	return rec.mode ~= "none" and type(g) == "number" and g >= 2
end

-- The watched units with the TANK role and whether the player is one (SPEC-03 §2.1): count, playerTank.
local function tanks()
	local n, mine = 0, false
	for i = 1, RealScanner.count do
		local r = RealScanner.records[i]
		if r.role == "TANK" then
			n = n + 1
			if r.unitToken == "player" then mine = true end
		end
	end
	return n, mine
end

-- A mob of the tracker read less than FRESH seconds ago: the record, false when not on its list, nil otherwise.
local function fromTracker(now)
	local MT = ns.MobTracker
	local m = mobKey and MT and MT.Get(mobKey)
	if not m or not m.slot or m.monitored or m.unknown == "no-token" or m.observedAt <= 0
		or now - m.observedAt > MouseThreat.FRESH + 1e-9 then
		return nil
	end
	local rec = m.selfRec
	if not rec then return false end
	if now - (rec.observedAt or 0) > MouseThreat.FRESH + 1e-9 then return nil end
	local holder = m.holder
	local isHolder = holder ~= nil and holder == rec
	local designated, playerTank = tanks()
	local isTank = playerTank
	ctx.stale, ctx.reason = false, rec.reason
	ctx.isTank, ctx.isHolder = isTank, isHolder
	ctx.holderKnown = holder ~= nil
	ctx.holderTank = holder ~= nil and (designated == 0 or holder.role == "TANK")
	ctx.margin, ctx.marginReason = nil, nil
	if isHolder and isTank and rec.mode == "values" then
		if type(m.topPercent) == "number" then
			ctx.margin = 100 - m.topPercent
		elseif m.top == nil then
			ctx.marginReason = "alone"
		else
			ctx.marginReason = m.top.reason or "missing"
		end
	end
	ctx.trend, ctx.trendConfidence = nil, nil
	judge(rec, now)
	return answer("tracker", rec.mode, rec.scaledPercent, shown, shownReason, isHolder and isTank)
end

-- The plate of the mob with a fresh own read: its shown state. false: the plate's read says not on the list.
local function fromPlate(now)
	local PlateThreat = ns.PlateThreat
	if not mobKey or not PlateThreat or not PlateThreat.active then return nil end
	local slots = PlateThreat.slots
	for i = 1, #slots do
		local slot = slots[i]
		if slot.live and slot.mobKey == mobKey then
			local rec = slot.rec
			if slot.source ~= "own" or slot.readAt <= 0 or now - (rec.observedAt or 0) > MouseThreat.FRESH + 1e-9 then
				return nil
			end
			if rec.mode == "none" and rec.reason == "nil" then return false end
			if slot.state == false then return nil end
			shown, shownReason, since = slot.state, slot.reason, slot.since
			return answer("plate", rec.mode, rec.scaledPercent, slot.state, slot.reason or rec.reason, slot.ward)
		end
	end
	return nil
end

local function read()
	if not own then
		own = Threat.NewRecord()
		-- every field Compat.Threat.Read writes, made once (no new key of the table in a read)
		own.mode, own.reason, own.isTanking, own.situation, own.scaledPercent = "none", false, false, false, false
		own.rawPercent, own.rawThreat, own.leadPercent, own.leadSituation, own.leadReason =
			false, false, false, false, false
	end
	own.mode = Threat.Read("player", UNIT, own)
	stats.reads = stats.reads + 1
	if holds(own) then
		local _, playerTank = tanks()
		if playerTank then
			Threat.ReadLead("player", UNIT, own)
			stats.leads = stats.leads + 1
		end
	end
end

-- A mob the player fights: an unreadable threat on it says Unknown (CT-02); on any other, nothing.
local function fought()
	if mobKey then
		if mobKey == RealTracker.mobKey then return true end
		local MT = ns.MobTracker
		if MT and MT.Get(mobKey) then return true end
	end
	return Unit.AffectingCombat(UNIT) == true
end

local function fromOwn(now)
	if now - ownAt >= MouseThreat.INTERVAL - 1e-3 then
		read()
		ownAt, ownValid = now, true
	end
	if not ownValid then return nil end
	local rec = own
	if rec.mode == "none" then
		if rec.reason == "nil" or not fought() then return nil end
		return unknown("own", rec.reason)
	end
	local isHolder = holds(rec)
	local _, isTank = tanks()
	ctx.stale, ctx.reason = false, rec.reason or nil
	ctx.isTank, ctx.isHolder = isTank, isHolder
	ctx.holderKnown, ctx.holderTank = isHolder, isTank
	ctx.margin, ctx.marginReason = nil, rec.leadReason or "missing"
	ctx.trend, ctx.trendConfidence = nil, nil
	judge(rec, now)
	return answer("own", rec.mode, rec.scaledPercent, shown, shownReason, isHolder and isTank)
end

-- The record of the mob under the pointer, or nil (nothing to show).
function MouseThreat.Read()
	local Demo = ns.Demo
	if (Demo and Demo.IsActive()) or not MouseThreat.Enemy() then return nil end
	local now = Compat.Now()
	identify()
	local found = nil
	if isMonitored() then found = fromMonitor() end
	if found == nil then found = fromTracker(now) end
	if found == nil then found = fromPlate(now) end
	if found == nil then found = fromOwn(now) end
	if not found then return nil end
	stats.lastSource = found.source
	return found
end

---------------------------------------------------------------------------------------------------------------------
-- The game event
---------------------------------------------------------------------------------------------------------------------
local EVENT = "UPDATE_MOUSEOVER_UNIT"   -- system Unit, no argument
local listener = nil
MouseThreat.listening = false

local function onEvent()
	if listener then listener() end
end

-- fn() at each change of the mouseover; nil stops listening. Returns whether it listens.
function MouseThreat.Listen(fn)
	listener = fn
	if fn and not MouseThreat.listening then
		if not MouseThreat.RegisterEvent then
			local AceEvent = LibStub and LibStub("AceEvent-3.0", true)
			if not AceEvent then return false end
			AceEvent:Embed(MouseThreat)
		end
		MouseThreat.listening = pcall(MouseThreat.RegisterEvent, MouseThreat, EVENT, onEvent)
	elseif not fn and MouseThreat.listening then
		pcall(MouseThreat.UnregisterEvent, MouseThreat, EVENT)
		MouseThreat.listening = false
	end
	return MouseThreat.listening
end

if ns.addon then ns.addon.MouseThreat = MouseThreat end
