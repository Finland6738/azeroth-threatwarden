-- PlateThreat: the player's threat on each enemy plate, as data (SPEC-10 §15.2-§15.4, §15.8, §15.9, §15.12; PT-01 to
-- PT-10; ADR 0003, 0019). Lua 5.1. Threatwarden's own. No frame: the module's view (M15.3-M15.5) draws from it.
--
-- One slot per token nameplate1-40, made once at PLAYER_LOGIN and only rewritten (nothing is allocated after the
-- warm-up; an absent value is `false`, never nil, so a reused table is never rehashed, see Data/Plates.lua). For each
-- enemy entry of the plate registry while the threat on the plates is active:
--   mobKey      the mob ("mob:" .. GUID, the key of the TargetTracker and of the tracker; only in memory, PT-09), or
--               false (`unmatched`), with keyed: "guid", "compare" (a secret GUID, recognised as the monitored mob with
--               UnitIsUnit where C_Secrets.CanCompareUnitTokens allows it) or "none"
--   source      "monitor" (the monitored mob: the monitor's row of the player, no read), "tracker" (a mob of the
--               multi-mob tracker with a fresh read: its row of the player, no read), "own" (one read of "player" on
--               the token, Compat.Threat.Read, plus ReadLead when the player holds it as a tank), "none"
--   state       "SAFE", "WARNING", "DANGER", "UNKNOWN", or false (not on the mob's list, not read yet, not in combat);
--               reason the state's reason (ThreatState.Judge's words, the monitor's for the monitored mob) or false
--   holds       the player holds the mob (the `tank` mark); isTank: the player counts as its tank (SPEC-03 §2.1)
--   number      a whole number or false, numberKind "percent" (the scaled %) or "margin" (the tank's 100 - s, Q80)
--   arrow       "up", "down", "flat" or false, low (the trend's confidence is low), timeIn (whole seconds of a
--               predicted overtake, the `~4 s`) or false, predict (the WARNING is predicted)
--   advice      the Coach's short advice on this plate (M15.5, §15.7): false none, true the `coach` mark alone, or the
--               locale key COACH_SHORT_* of the short form. At most one slot has one: the plate of the mob the Coach's
--               current tip speaks about (tip.about), never another; none for A1, a demo tip, a tip at rest, the Coach
--               off or `plates.advice` off. The Coach evaluates nothing more for it
--   tool        (M16.4, SPEC-04 §9.6) false, or the `seq` of the Coach's threat tool on the plate that has the short
--               form: the view draws its icon and name (Coach.ToolFace) after the words. Never with the mark alone
-- The monitor's mob keeps the monitor's shown state (PT-02: no calculation); the tracker's and the own reads go through
-- ThreatState.Judge with a hysteresis and a dwell of their own per plate (MON-10, MON-12), started again when the mob of
-- the plate changes or a combat begins.
--
-- Active (SPEC-10 §15.8) only while the switches `platethreat` and `plates` are on, the module is loaded
-- (Plates.Module() == "loaded"), Plateswarden works (the registry's consumer "plates") and the player is in combat.
-- Only then are GUIDs asked, the scanner wanted (ThreatScanner.Want("plates", true): the monitored mob is read with the
-- window closed, Q81), UNIT_THREAT_LIST_UPDATE registered (it only marks a plate) and the tick "platethreat" run.
-- Otherwise nothing is read, asked or registered (PT-07, PT-10).
--
-- Reads (§15.9): the tick at RATE Hz reads the own plates within READ_BUDGET reads (each Read and each ReadLead count):
-- first the marked ones, then the DANGER ones, then in turn after the last read; at least one per tick. A plate whose
-- last read was secret is read again only after RETRY seconds and costs nothing meanwhile. A read is stale after
-- max(2 * I, 1 s), I = (1 / RATE) * the ticks one round of reads takes (DAT-12). The monitor's and the tracker's plates
-- are brought up to date without a read at THREAT_UPDATED and MOBS_UPDATED. No mob is read twice in a tick (PT-03,
-- MT-03): only a plate without a key (`unmatched`) may be the monitored mob read again, and it is counted.
--
-- Bus: PLATE_THREAT_CHANGED(unit) when something shown changes (state, reason, the mark, the whole number, the
-- change, the advice: at COACH_TIP, at a plate keyed or gone, at a new target); PLATE_THREAT_CHANGED(nil) for all of
-- them (the end of the combat, the threat on the plates stopping). Never a mobKey, a name or a value (PT-09). Nothing is
-- saved or recorded.
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local PlateThreat = {}
ns.PlateThreat, ns.modules.PlateThreat = PlateThreat, PlateThreat

local Compat = ns.Compat
local Unit, Threat = Compat.Unit, Compat.Threat
-- The real modules: demo mode puts invented ones in ns.TargetTracker and ns.ThreatScanner (Core/Demo.lua).
local RealTracker, RealScanner = ns.TargetTracker, ns.ThreatScanner
local type, floor, ceil, pairs = type, math.floor, math.ceil, pairs

-- The constants of SPEC-10 §15.9, one place each (P10 may change them).
PlateThreat.RATE = 2
PlateThreat.READ_BUDGET = 20
PlateThreat.RETRY = 5
PlateThreat.BADGE_MAX = 92    -- the widest badge (M15.3: SCONOSCIUTO in the badge font is about 90 points)
PlateThreat.RIGHT_MAX = 72    -- the widest right text (M15.3)
PlateThreat.PLATES = 40
PlateThreat.TICK = "platethreat"

PlateThreat.SOURCES = { "monitor", "tracker", "own", "none" }
PlateThreat.STATES = { "DANGER", "WARNING", "SAFE", "UNKNOWN" }
PlateThreat.BUS_EVENTS = { "COMBAT_STARTED", "COMBAT_ENDED", "PLATE_ADDED", "PLATE_REMOVED", "PLATE_CHANGED",
	"TARGET_CHANGED", "THREAT_UPDATED", "MOBS_UPDATED", "CONFIG_CHANGED", "COACH_TIP" }

PlateThreat.enabled = false   -- the Bus listeners are there (the switches were on at PLAYER_LOGIN)
PlateThreat.active = false    -- reading (§15.8)
PlateThreat.why = "switch"    -- why it is not active: "switch", "module missing", "module version", "plates off",
                              -- "not in combat"; nil while active
PlateThreat.inCombat = false
PlateThreat.registered = false   -- UNIT_THREAT_LIST_UPDATE is registered

-- Counters for /atw debug (numbers only, PT-09).
PlateThreat.stats = { ticks = 0, reads = 0, leads = 0, guids = 0, compares = 0, marked = 0, unmatchedReads = 0,
	emitted = 0, passes = 0 }
local stats = PlateThreat.stats

local slots, INDEX = {}, {}
PlateThreat.slots = slots     -- slots[i] for nameplate i (read only)
local cursor = 0              -- the rotation: the last slot read in turn
local roundTicks = 1          -- ticks one round of the own reads takes
local readsSecond, readsSecondAt, readsLastSecond = 0, -1, 0
local anyShown = false        -- some slot shows something (for PLATE_THREAT_CHANGED(nil))
local adviceUnit = false      -- the token whose slot has the advice, false: none
local adviceSetting = true    -- `plates.advice`, on unless saved off

local function emit(event, ...)
	if ns.Bus then ns.Bus.Emit(event, ...) end
end

local function switchOn()
	local Features = ns.Features
	return Features ~= nil and Features.PlateThreat ~= nil and Features.PlateThreat()
end
PlateThreat.On = switchOn

local function whole(v)
	if type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then return false end
	return floor(v + 0.5)
end

local function holdsRec(rec)
	if rec.isTanking == true then return true end
	local g = rec.situation
	return rec.mode ~= "none" and type(g) == "number" and g >= 2
end

---------------------------------------------------------------------------------------------------------------------
-- Slots
---------------------------------------------------------------------------------------------------------------------
-- What a slot shows, cleared (no badge, no text).
local function clearShown(slot)
	slot.state, slot.reason, slot.since, slot.holds, slot.isTank = false, false, 0, false, false
	slot.number, slot.numberKind, slot.arrow, slot.low, slot.timeIn, slot.predict = false, false, false, false, false, false
end

-- A slot without a mob: nothing known, nothing read.
local function clearSlot(slot)
	slot.live, slot.mobKey, slot.keyed, slot.source = false, false, false, "none"
	slot.readAt, slot.retryAt, slot.marked, slot.readTick, slot.lead = 0, 0, false, false, false
	slot.advice, slot.tool = false, false
	clearShown(slot)
end

local function makeSlots()
	if slots[1] then return end
	local list = ns.Plates.TOKEN_LIST
	for i = 1, PlateThreat.PLATES do
		local rec = Threat.NewRecord()
		-- every field Compat.Threat.Read writes, made once (no new slot of the table in a read)
		rec.mode, rec.reason, rec.isTanking, rec.situation, rec.scaledPercent = "none", false, false, false, false
		rec.rawPercent, rec.rawThreat, rec.leadPercent, rec.leadSituation, rec.leadReason = false, false, false, false, false
		local slot = { unit = list[i], index = i, rec = rec }
		clearSlot(slot)
		slots[i] = slot
		INDEX[list[i]] = i
	end
end

-- The slot of a token now shown with a source, nil for any other (one table lookup).
local function slotOf(unit)
	local i = INDEX[unit]
	return i and slots[i] or nil
end

---------------------------------------------------------------------------------------------------------------------
-- The mob of a plate (§15.2)
---------------------------------------------------------------------------------------------------------------------
-- Is the plate the monitored mob? Only where the client permits comparing the two tokens.
local function compareMonitored(slot)
	local mobToken = RealTracker.mobToken
	if mobToken then
		stats.compares = stats.compares + 1
		if Unit.CanCompare(slot.unit, mobToken) == true and Unit.IsUnit(slot.unit, mobToken) == true then
			slot.mobKey, slot.keyed = RealTracker.mobKey or false, "compare"
			return
		end
	end
	slot.mobKey, slot.keyed = false, "none"
end

-- The plate shows a new unit (PLATE_ADDED, PLATE_CHANGED to an enemy, the start): its key, and every state again.
local function keyPlate(slot)
	local old = slot.mobKey
	local guid = Unit.GUID(slot.unit)
	stats.guids = stats.guids + 1
	if guid then
		slot.mobKey, slot.keyed = "mob:" .. guid, "guid"
	else
		compareMonitored(slot)
	end
	slot.live = true
	if slot.mobKey ~= old or slot.mobKey == false then
		clearShown(slot)
		slot.readAt, slot.retryAt, slot.lead = 0, 0, false
	end
	slot.marked = true
end

---------------------------------------------------------------------------------------------------------------------
-- Who is a tank, the source
---------------------------------------------------------------------------------------------------------------------
local designated, playerTank = 0, false   -- the watched units with the TANK role; the player is one of them

local function readTanks()
	local n = 0
	for i = 1, RealScanner.count do
		if RealScanner.records[i].role == "TANK" then n = n + 1 end
	end
	designated = n
	local me = RealScanner.RecordOf("player")
	playerTank = me ~= nil and me.role == "TANK"
end

-- The player counts as the tank of a mob (SPEC-10 §15.3): a designated tank, or, without designated tanks, the holder.
local function tankFor(holds)
	if designated > 0 then return playerTank end
	return holds
end

-- The fresh entry of the tracker for a mob other than the monitored one (SPEC-07 §1.5), or nil.
local function trackerEntry(key, now)
	local MT = ns.MobTracker
	local m = MT and MT.Get(key)
	if not m or not m.slot or m.monitored or m.unknown == "no-token" or m.observedAt <= 0 then return nil end
	local limit, interval = 1, m.interval
	if type(interval) == "number" and 2 * interval > limit then limit = 2 * interval end
	if now - m.observedAt > limit + 1e-9 then return nil end
	return m
end

local function sourceOf(slot, now)
	local e = slot.live and ns.Plates.Entry(slot.unit)
	if not e or e.kind ~= "enemy" or e.combat == false then return "none", nil end
	local key = slot.mobKey
	if key then
		if key == RealTracker.mobKey and RealScanner.active then return "monitor", nil end
		local m = trackerEntry(key, now)
		if m then return "tracker", m end
	end
	return "own", nil
end

---------------------------------------------------------------------------------------------------------------------
-- The state and the texts (§15.3, §15.4)
---------------------------------------------------------------------------------------------------------------------
local LEVEL = { SAFE = 1, WARNING = 2, DANGER = 3 }
local function rises(old, new)
	if old == "UNKNOWN" then return new ~= "UNKNOWN" end
	if new == "UNKNOWN" then return false end
	return LEVEL[new] > LEVEL[old]
end

-- The judged state with the plate's own dwell (MON-12): a rise at once, a fall only `dwell` seconds after the last
-- change (checked again at the next pass: no timer per plate).
local function settle(slot, new, why, now)
	local old = slot.state
	if new == old then
		slot.reason = why or false
	elseif old == false or rises(old, new) or now - slot.since >= ns.ThreatState.DEFAULTS.dwell - 1e-9 then
		slot.state, slot.reason, slot.since = new, why or false, now
	end
end

local ARROW_WORD = { up = "up", down = "down", flat = "flat" }
local function arrowOf(trend)
	local Calc = ns.ThreatCalc
	if trend > Calc.ARROW then return ARROW_WORD.up end
	if trend < -Calc.ARROW then return ARROW_WORD.down end
	return ARROW_WORD.flat
end

-- The number of a judged state: the tank holding the mob shows its margin (`margin`, false without s), anyone else
-- the scaled % (values only); nothing for UNKNOWN.
local function setNumber(slot, rec, margin)
	slot.number, slot.numberKind = false, false
	if slot.state == "UNKNOWN" or slot.state == false or rec.mode ~= "values" then return end
	if slot.holds and slot.isTank then
		local m = whole(margin)
		if m then slot.number, slot.numberKind = m, "margin" end
	else
		local p = whole(rec.scaledPercent)
		if p then slot.number, slot.numberKind = p, "percent" end
	end
end

local function clearChange(slot)
	slot.arrow, slot.low, slot.timeIn, slot.predict = false, false, false, false
end

-- The monitored mob: the monitor's row as the list shows it, no calculation (PT-02).
local function fromMonitor(slot)
	local Model = ns.ThreatModel
	clearChange(slot)
	if not Model or Model.mobKey ~= slot.mobKey then   -- the monitor has not read this mob yet
		clearShown(slot)
		return
	end
	local row = Model.RowOf("player")
	if not row or not row.present or row.state == nil then
		clearShown(slot)
		return
	end
	local rec = row.record
	slot.state, slot.reason, slot.since = row.state, row.stateReason or false, row.stateSince or 0
	slot.holds = row.isHolder == true or holdsRec(rec)
	slot.isTank = row.isTank == true
	if slot.state == "UNKNOWN" then
		slot.number, slot.numberKind = false, false
		return
	end
	setNumber(slot, rec, row.margin)
	if rec.mode ~= "values" then return end
	if row.isHolder then
		if row.isTank then
			-- the mob's time: the shortest overtake of the rows not holding it and not designated tanks (SPEC-07 §8.5)
			local best = false
			for i = 1, Model.count do
				local other = Model.rows[i]
				local t = other.overtakeIn
				if other ~= row and other.present and not other.isHolder and other.record.role ~= "TANK"
					and type(t) == "number" and (best == false or t < best) then
					best = t
				end
			end
			slot.timeIn = best
		end
		return
	end
	if row.overtakeIn then
		slot.timeIn = whole(row.overtakeIn)
	elseif type(row.trend) == "number" then
		slot.arrow, slot.low = arrowOf(row.trend), row.trendConfidence == "low"
	end
	slot.predict = slot.reason == "predicted"
end

local ctx = {}   -- the context of ThreatState.Judge, reused (nothing allocated per plate)

local function judge(slot, rec, now)
	local state, why = ns.ThreatState.Judge(rec, ctx, slot.state or nil)
	settle(slot, state, why, now)
end

-- A mob of the tracker: its row of the player, judged with the plate's dwell (SPEC-10 §15.3).
local function fromTracker(slot, m, now)
	clearChange(slot)
	local rec = m.selfRec
	if not rec then   -- the player is not on the mob's list (MON-05)
		clearShown(slot)
		return
	end
	local holder = m.holder
	local isHolder = holder ~= nil and holder == rec
	local isTank = tankFor(isHolder)
	ctx.stale, ctx.reason = false, rec.reason
	ctx.isTank, ctx.isHolder = isTank, isHolder
	ctx.holderKnown = holder ~= nil
	ctx.holderTank = holder ~= nil and (designated == 0 or holder.role == "TANK")
	local margin = nil
	ctx.margin, ctx.marginReason = nil, nil
	if isHolder and isTank and rec.mode == "values" then
		if type(m.topPercent) == "number" then
			margin = 100 - m.topPercent
			ctx.margin = margin
		elseif m.top == nil then
			ctx.marginReason = "alone"
		else
			ctx.marginReason = m.top.reason or "missing"
		end
	end
	ctx.trend, ctx.trendConfidence = nil, nil   -- a mob's time never changes a state (TP-04)
	judge(slot, rec, now)
	slot.holds = holdsRec(rec) or isHolder
	slot.isTank = isTank
	setNumber(slot, rec, margin)
	if slot.state == "UNKNOWN" or rec.mode ~= "values" then return end
	-- the change: only with the time to pull (SPEC-07 §8.3)
	local Risk = ns.MobRisk
	if not (Risk and Risk.TimeToPullOn()) then return end
	if isHolder and isTank then
		slot.timeIn = whole(m.pullIn)
	elseif m.pullUnit == rec then
		if type(m.pullIn) == "number" then
			slot.timeIn = whole(m.pullIn)
		elseif type(m.pullTrend) == "number" then
			slot.arrow, slot.low = arrowOf(m.pullTrend), m.pullConfidence == "low"
		end
	end
end

local staleLimit = 1

-- A plate read by itself: never a trend or a time (PT-05).
local function fromOwn(slot, now)
	clearChange(slot)
	local rec = slot.rec
	if slot.readAt <= 0 then return end   -- not read yet: what is shown stays (or nothing, §15.3)
	if rec.mode == "none" and rec.reason == "nil" then   -- not on the mob's list (MON-05)
		clearShown(slot)
		return
	end
	local isHolder = holdsRec(rec)
	local isTank = tankFor(isHolder)
	local stale = slot.retryAt <= now and now - rec.observedAt > staleLimit + 1e-9
	ctx.stale, ctx.reason = stale, stale and "stale" or (rec.reason or nil)
	ctx.isTank, ctx.isHolder = isTank, isHolder
	ctx.holderKnown, ctx.holderTank = isHolder, isTank   -- only the player is known as a holder
	ctx.margin, ctx.marginReason = nil, rec.leadReason or "missing"
	ctx.trend, ctx.trendConfidence = nil, nil
	judge(slot, rec, now)
	slot.holds, slot.isTank = isHolder, isTank
	setNumber(slot, rec, nil)
end

-- One plate brought up to date (no read); PLATE_THREAT_CHANGED when something shown changed.
local function update(slot, now)
	local source, m = sourceOf(slot, now)
	if source ~= slot.source then
		if source == "own" then slot.marked = true end   -- the next pass reads it first (§15.2)
		slot.source = source
	end
	local st, why, holds, number, kind = slot.state, slot.reason, slot.holds, slot.number, slot.numberKind
	local arrow, low, timeIn, predict = slot.arrow, slot.low, slot.timeIn, slot.predict
	if source == "monitor" then
		fromMonitor(slot)
	elseif source == "tracker" then
		fromTracker(slot, m, now)
	elseif source == "own" then
		fromOwn(slot, now)
	else
		clearShown(slot)
	end
	if slot.state ~= false then anyShown = true end
	if st ~= slot.state or why ~= slot.reason or holds ~= slot.holds or number ~= slot.number or kind ~= slot.numberKind
		or arrow ~= slot.arrow or low ~= slot.low or timeIn ~= slot.timeIn or predict ~= slot.predict then
		stats.emitted = stats.emitted + 1
		emit("PLATE_THREAT_CHANGED", slot.unit)
	end
end

-- Every live plate (or only those of `only`: "monitor" at THREAT_UPDATED, "tracker" at MOBS_UPDATED), no read.
local function pass(only)
	local now = Compat.Now()
	stats.passes = stats.passes + 1
	readTanks()
	for i = 1, PlateThreat.PLATES do
		local slot = slots[i]
		if slot.live and (only == nil or slot.source == only) then update(slot, now) end
	end
end

---------------------------------------------------------------------------------------------------------------------
-- The advice (§15.7)
---------------------------------------------------------------------------------------------------------------------
local function changed(unit)
	stats.emitted = stats.emitted + 1
	emit("PLATE_THREAT_CHANGED", unit)
end

local function readAdviceSetting()
	local Config = ns.Config
	local value = nil
	if Config and Config.db then value = Config:Get("account.settings.plates.advice") end
	adviceSetting = value ~= false
end

-- The token and the advice (true: the mark alone; else the locale key) the plates should show now, or nil.
local function wantedAdvice()
	if not PlateThreat.active or not adviceSetting then return nil end
	local Coach = ns.Coach
	local tip = Coach and Coach.Current()
	if not tip or tip.demo or not tip.about then return nil end
	local short = ns.CoachRules.SHORT[tip.message]
	if short == nil then return nil end
	local unit = PlateThreat.UnitOf(tip.about)
	if not unit then return nil end
	return unit, short or true, short and tip.tool and tip.tool.seq or false
end

-- Puts the advice where it belongs now, telling the plate that loses it and the one that gets it.
local function retip()
	local unit, value, toolSeq = wantedAdvice()
	local old = adviceUnit
	adviceUnit = unit or false
	if old and old ~= unit then
		local slot = slotOf(old)
		if slot and slot.advice then
			slot.advice, slot.tool = false, false
			changed(old)
		end
	end
	if unit then
		local slot = slotOf(unit)
		if slot and (slot.advice ~= value or slot.tool ~= toolSeq) then
			slot.advice, slot.tool = value, toolSeq or false
			anyShown = true
			changed(unit)
		end
	end
end

---------------------------------------------------------------------------------------------------------------------
-- The reads (§15.9)
---------------------------------------------------------------------------------------------------------------------
local used, budget = 0, 0

local function countRead(now)
	used = used + 1
	stats.reads = stats.reads + 1
	local second = floor(now)
	if second ~= readsSecondAt then
		readsLastSecond = readsSecondAt == second - 1 and readsSecond or 0
		readsSecondAt, readsSecond = second, 0
	end
	readsSecond = readsSecond + 1
end

local function readPlate(slot, now)
	local rec = slot.rec
	local first = used == 0
	rec.mode = Threat.Read("player", slot.unit, rec)
	countRead(now)
	if slot.keyed == "none" then stats.unmatchedReads = stats.unmatchedReads + 1 end
	slot.marked, slot.readTick = false, true
	local held = holdsRec(rec)
	if held and tankFor(true) then
		if used < budget or first then
			Threat.ReadLead("player", slot.unit, rec)
			countRead(now)
			stats.leads = stats.leads + 1
		else
			slot.marked = true   -- no read left for the lead: first at the next tick, with it
		end
		slot.lead = true
	else
		slot.lead = false
	end
	slot.readAt = now
	if rec.mode == "none" and rec.reason == "secret" then slot.retryAt = now + PlateThreat.RETRY else slot.retryAt = 0 end
end

-- May the plate be read in this tick (an own plate, not read yet this tick, not waiting after a secret read)?
local function readable(slot, now)
	return slot.live and slot.source == "own" and not slot.readTick and slot.retryAt <= now
end

-- Reads one plate if the budget allows it. Returns false when the tick must stop.
local function try(slot, now)
	local cost = slot.lead and 2 or 1
	if used > 0 and used + cost > budget then return false end
	readPlate(slot, now)
	return true
end

-- The tick: the sources, the reads within the budget, then every plate judged.
function PlateThreat.Tick()
	if not PlateThreat.active then return false end
	if PlateThreat.Refresh() == false then return false end
	local now = Compat.Now()
	stats.ticks = stats.ticks + 1
	readTanks()
	-- the sources first (no read), and the cost of one round of the own reads
	local cost = 0
	for i = 1, PlateThreat.PLATES do
		local slot = slots[i]
		slot.readTick = false
		if slot.live then
			local source = sourceOf(slot, now)
			if source ~= slot.source then
				if source == "own" then slot.marked = true end
				slot.source = source
			end
			if source == "own" and slot.retryAt <= now then cost = cost + (slot.lead and 2 or 1) end
		end
	end
	budget, used = PlateThreat.READ_BUDGET, 0
	roundTicks = cost > 0 and ceil(cost / budget) or 1
	local interval = roundTicks / PlateThreat.RATE
	staleLimit = 2 * interval > 1 and 2 * interval or 1
	local n = PlateThreat.PLATES
	local going = true
	-- 1. the marked plates (UNIT_THREAT_LIST_UPDATE, a new plate, a new source)
	for i = 1, n do
		local slot = slots[i]
		if going and slot.marked and readable(slot, now) then going = try(slot, now) end
	end
	-- 2. the DANGER plates
	for i = 1, n do
		local slot = slots[i]
		if going and slot.state == "DANGER" and readable(slot, now) then going = try(slot, now) end
	end
	-- 3. in turn after the last one read
	local i, visited = cursor, 0
	while going and visited < n do
		i = i % n + 1
		visited = visited + 1
		local slot = slots[i]
		if readable(slot, now) then
			going = try(slot, now)
			if going then cursor = i end
		end
	end
	anyShown = adviceUnit ~= false
	for k = 1, n do
		local slot = slots[k]
		if slot.live then update(slot, now) end
	end
	return true
end

---------------------------------------------------------------------------------------------------------------------
-- Being active (§15.8)
---------------------------------------------------------------------------------------------------------------------
-- Why the threat on the plates does not read now, or nil.
local function gate()
	if not switchOn() then return "switch" end
	local P = ns.Plates
	local module = P and P.Module() or "missing"
	if module ~= "loaded" then return "module " .. module end
	if not P.Wanted("plates") then return "plates off" end
	if not PlateThreat.inCombat then return "not in combat" end
	return nil
end
PlateThreat.Gate = gate

local function onGameEvent(event, unit)
	if event ~= "UNIT_THREAT_LIST_UPDATE" or not PlateThreat.active or type(unit) ~= "string" then return end
	local slot = slotOf(unit)   -- a token that is not a plate: one lookup
	if slot and slot.live and not slot.marked then
		slot.marked = true
		stats.marked = stats.marked + 1
	end
end
PlateThreat.OnEvent = onGameEvent

local function embed()
	if PlateThreat.RegisterEvent then return true end
	local AceEvent = LibStub and LibStub("AceEvent-3.0", true)
	if not AceEvent then return false end
	AceEvent:Embed(PlateThreat)
	return true
end

-- Plates.Each's function at the start (made once).
local function keyEntry(e)
	local slot = slotOf(e.unit)
	if slot and e.kind == "enemy" then keyPlate(slot) end
end

local function tick() PlateThreat.Tick() end   -- through the table: the tests may wrap the tick

local function start()
	PlateThreat.active = true
	for i = 1, PlateThreat.PLATES do clearSlot(slots[i]) end
	cursor = 0
	if embed() and pcall(PlateThreat.RegisterEvent, PlateThreat, "UNIT_THREAT_LIST_UPDATE", onGameEvent) then
		PlateThreat.registered = true
	end
	RealScanner.Want("plates", true)
	readAdviceSetting()
	ns.Plates.Each(keyEntry)
	retip()   -- a tip may be there already
	ns.Scheduler.Start(PlateThreat.TICK, PlateThreat.RATE, tick, { combat = true })
end

local function stop()
	PlateThreat.active = false
	ns.Scheduler.Stop(PlateThreat.TICK)
	if PlateThreat.registered then
		pcall(PlateThreat.UnregisterEvent, PlateThreat, "UNIT_THREAT_LIST_UPDATE")
		PlateThreat.registered = false
	end
	if RealScanner.consumers.plates then RealScanner.Want("plates", false) end
	for i = 1, PlateThreat.PLATES do clearSlot(slots[i]) end
	if adviceUnit then anyShown, adviceUnit = true, false end
	if anyShown then
		anyShown = false
		stats.emitted = stats.emitted + 1
		emit("PLATE_THREAT_CHANGED", nil)
	end
end

-- Matches the reading with the switches, the module, Plateswarden and the combat. Returns whether it reads.
function PlateThreat.Refresh()
	if not PlateThreat.enabled then return false end
	local why = gate()
	PlateThreat.why = why
	if why == nil then
		if not PlateThreat.active then
			start()
			PlateThreat.Tick()
		end
	elseif PlateThreat.active then
		stop()
	end
	return PlateThreat.active
end

local bus = {
	COMBAT_STARTED = function()
		PlateThreat.inCombat = true
		PlateThreat.Refresh()
	end,
	COMBAT_ENDED = function()
		PlateThreat.inCombat = false
		PlateThreat.Refresh()   -- everything off at once: PLATE_THREAT_CHANGED(nil)
	end,
	PLATE_ADDED = function(unit, kind)
		if not PlateThreat.active then
			if kind == "enemy" and PlateThreat.inCombat then PlateThreat.Refresh() end   -- Plateswarden may just have begun
			return
		end
		local slot = slotOf(unit)
		if slot and kind == "enemy" then
			keyPlate(slot)
			retip()
		end
	end,
	PLATE_REMOVED = function(unit)
		if not PlateThreat.active then return end
		local slot = slotOf(unit)
		if slot and slot.live then
			local shown = slot.state ~= false
			clearSlot(slot)
			if shown then
				stats.emitted = stats.emitted + 1
				emit("PLATE_THREAT_CHANGED", unit)
			end
			retip()
		end
	end,
	PLATE_CHANGED = function(unit, what)
		if not PlateThreat.active or what ~= "kind" then return end
		local slot = slotOf(unit)
		if not slot then return end
		local e = ns.Plates.Entry(unit)
		if e and e.kind == "enemy" then
			keyPlate(slot)
		elseif slot.live then
			local shown = slot.state ~= false or slot.advice ~= false
			clearSlot(slot)
			if shown then
				stats.emitted = stats.emitted + 1
				emit("PLATE_THREAT_CHANGED", unit)
			end
		end
		retip()
	end,
	TARGET_CHANGED = function()
		if not PlateThreat.active then return end
		-- the plates without a GUID compare again with the new monitored mob (at most 40 pairs)
		for i = 1, PlateThreat.PLATES do
			local slot = slots[i]
			if slot.live and slot.keyed ~= "guid" then
				local old = slot.mobKey
				compareMonitored(slot)
				if slot.mobKey ~= old then
					clearShown(slot)
					slot.readAt, slot.retryAt, slot.lead, slot.marked = 0, 0, false, true
				end
			end
		end
		pass(nil)
		retip()
	end,
	THREAT_UPDATED = function()
		if PlateThreat.active then pass("monitor") end
	end,
	MOBS_UPDATED = function()
		if PlateThreat.active then pass("tracker") end
	end,
	CONFIG_CHANGED = function(path)
		if type(path) ~= "string" then return end
		if path == "account.settings" or path:find("^account%.settings%.plates") then
			PlateThreat.Refresh()
			readAdviceSetting()
			if PlateThreat.active then retip() end
		end
	end,
	-- the Coach's tip changed, or there is none any more (Data/Coach.lua). At the end of a fight (the Coach hears
	-- COMBAT_ENDED first) everything goes at once with PLATE_THREAT_CHANGED(nil): nothing to say plate by plate
	COACH_TIP = function()
		if PlateThreat.active and not (ns.addon and ns.addon.inCombat == false) then retip() end
	end,
}

-- One pass without reads ("monitor", "tracker" or nil for every plate), and a Bus event handed to its listener: for
-- the measures of Tests/long/test_plate_budget.lua (SPEC-10 §15.9), which count this module's work alone.
PlateThreat.Pass = pass
function PlateThreat.Handle(event, ...)
	local fn = bus[event]
	if fn then fn(...) end
end

-- PLAYER_LOGIN (Core/Init.lua). Nothing with the switches off (PT-10): no listener, no event, no slot.
function PlateThreat.Enable()
	if PlateThreat.enabled or not switchOn() or not ns.Bus or not ns.Plates then return false end
	makeSlots()
	PlateThreat.enabled = true
	for _, event in ipairs(PlateThreat.BUS_EVENTS) do ns.Bus.On(event, bus[event]) end
	PlateThreat.inCombat = ns.addon ~= nil and ns.addon.inCombat == true
	PlateThreat.Refresh()
	return true
end
if ns.OnEnable then ns.OnEnable(PlateThreat.Enable) end

---------------------------------------------------------------------------------------------------------------------
-- Reading it (the module's view, M15.3-M15.5)
---------------------------------------------------------------------------------------------------------------------
-- The slot of a plate token while it shows something or may (read it, never keep or change it), nil for any other.
function PlateThreat.Of(unit)
	if type(unit) ~= "string" or Compat.IsSecret(unit) then return nil end
	local slot = slotOf(unit)
	if slot and slot.live then return slot end
	return nil
end

-- The token of the plate that has the advice now, or nil.
function PlateThreat.AdviceUnit() return adviceUnit or nil end

-- The token of the plate of a mob (the advice of M15.5, §15.7), nil when no addon plate shows it with a key.
function PlateThreat.UnitOf(mobKey)
	if type(mobKey) ~= "string" or not PlateThreat.active then return nil end
	for i = 1, PlateThreat.PLATES do
		local slot = slots[i]
		if slot.live and slot.mobKey == mobKey then return slot.unit end
	end
	return nil
end

-- The freshness of the own reads now: ticks of one round, and the age past which a read is stale (seconds).
function PlateThreat.Round() return roundTicks, staleLimit end

---------------------------------------------------------------------------------------------------------------------
-- /atw debug, a line of the section *Nameplates* (§15.12): counts and fixed words only (PT-09)
---------------------------------------------------------------------------------------------------------------------
function PlateThreat.DebugLine()
	if not PlateThreat.enabled or not switchOn() then return "plate threat: off (switch)" end
	local why = PlateThreat.active and nil or gate()
	if why == "not in combat" then return "plate threat: idle (not in combat)" end
	if why then return "plate threat: off (" .. why .. ")" end
	local by = { monitor = 0, tracker = 0, own = 0, none = 0 }
	local states = { DANGER = 0, WARNING = 0, SAFE = 0, UNKNOWN = 0 }
	local plates, unmatched, stale, secret = 0, 0, 0, 0
	for i = 1, PlateThreat.PLATES do
		local slot = slots[i]
		if slot.live then
			plates = plates + 1
			by[slot.source] = by[slot.source] + 1
			if slot.keyed == "none" then unmatched = unmatched + 1 end
			if slot.state then states[slot.state] = states[slot.state] + 1 end
			if slot.reason == "stale" then stale = stale + 1 end
			if slot.reason == "secret" then secret = secret + 1 end
		end
	end
	local advice = "none"
	local tip = adviceUnit and ns.Coach and ns.Coach.Current()
	if tip then advice = ("%s (%s)"):format(adviceUnit, tip.rule) end
	return ("plate threat: on · plates %d (monitor %d, tracker %d, own %d, unmatched %d) · reads %d/s (budget %d per tick, "
		.. "round %d ticks) · stale %d · secret %d · states: danger %d, warning %d, safe %d, unknown %d · "
		.. "advice: %s"):format(plates,
		by.monitor, by.tracker, by.own, unmatched, readsLastSecond, PlateThreat.READ_BUDGET, roundTicks, stale, secret,
		states.DANGER, states.WARNING, states.SAFE, states.UNKNOWN, advice)
end

if ns.addon then ns.addon.PlateThreat = PlateThreat end
