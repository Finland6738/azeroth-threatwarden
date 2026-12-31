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
--   none        why a slot without a state has none, for /atw debug: "combat" (the mob is not in combat), "list" (the player
--               is not on its list, MON-05), "unread" (not read yet), "monitor" (the monitor has no row of the player)
--   holds       the player holds the mob (the `tank` mark); isTank: the player counts as its tank (SPEC-03 §2.1)
--   number      a whole number or false, numberKind "percent" (the scaled %) or "margin" (the tank's 100 - s, Q80)
--   arrow       "up", "down", "flat" or false, low (the trend's confidence is low), timeIn (whole seconds of a
--               predicted overtake, the `~4 s`) or false, predict (the WARNING is predicted)
--   advice      the advice above the plate's name (M15.5, M15.7, §15.7): false none, true the `coach` mark alone, or the
--               locale key COACH_SHORT_* of the short form. One advice PER PLATE (D61): every plate with a WARNING or
--               DANGER badge has the short form of the rule that wins on ITS record (CoachRules.JudgePlate: the rules of
--               the strip, the priorities and the cooldowns per plate, the plate's own data only); the plate of the mob
--               the Coach's tip speaks about (tip.about) has the strip's tip instead, also from SAFE for a prediction
--               and the mark alone for a reassurance (Q99). None for A1, a demo tip, the Coach off or `plates.advice`
--               off. The signal rules (T8, T9, D6, D7) are the strip's alone
--   tool        (M16.4, M15.7, SPEC-04 §9.6) false, or the number the view asks ToolFace for: positive the strip's own
--               threat tool, negative the tool of the plate's rule (Coach.PlateTool, shared by the plates of a rule). Its
--               icon and name go after the words. Never with the mark alone
--   holderKey   (M17.4) the unitKey of the unit that holds the mob when it is not the player, else false: only memory, for the
--               tactical rule X2 (a mob on another unit that is not a tank)
--   holderPet   (M18.4) the unit that holds the mob is the player's pet (Q108: no call icon on it)
--   callValue, callIcon, callWhy, callSince   (M18.4) written by Data/CallIcons.lua only (SPEC-10 §16.12): the mob's
--               stable value, its icon's index in the glossary, why it has none, since when its holder is unknown
-- The call icons (M18.4, SPEC-10 §16, only with the `callicons` switch): this module marks Data/CallIcons.lua when a key,
-- a holder, its role, the source or the designated tanks change (CallIcons.dirty), and asks it to choose again once at
-- the end of each pass and tick (CallIcons.Update). A direct call, not a Bus event; nothing is read for it.
-- The tactical rules X1-X4 (M17.4, SPEC-04 §10.5, only with the `tactics` switch and while the cast watch reads) join the
-- same judgment: a plate asks its own tactical rule against its own threat rule with the priorities of SPEC-04 §10.5, on
-- the facts PlateThreat.TacticOf(slot) gives (the plate's registry entry, the cast watch's fact, the monitor's and the
-- tracker's holder); a plate that is not WARNING or DANGER asks the tactical rules alone. PlateThreat.TacticOrder() and
-- .TacticForKey(key) give the strip's Coach the same facts for its one tip (the target's plate first, then the monitored
-- mob, then the highest state, then the order of the tokens). Nothing of the mob is kept: no name, no spell, no GUID.
-- The monitor's mob keeps the monitor's shown state (PT-02: no calculation); the tracker's and the own reads go through
-- ThreatState.Judge with a hysteresis and a dwell of their own per plate (MON-10, MON-12), started again when the mob of
-- the plate changes or a combat begins.
--
-- The signs of M20 (M20.2, SPEC-04 §11, only with the switches `coachflee` and `coachpet`): a followed plate also asks the
-- rules Y1 (a humanoid that may flee) and Y3 (a mob on the pet) on its own mob, also while it is SAFE or has no state
-- (like the tactical rules): `c.flee` and `c.onPet` come from Data/CoachSigns.lua for the plate's key and token; Y2 never
-- (it does not say which mob). The strip's tip does not replace the plate's own sign (the plate judges itself).
-- Active (SPEC-10 §15.8) only while the switches `platethreat` and `plates` are on, the player has *Your threat on the
-- nameplates* on in the Features page (M23.5, SPEC-03 §8.5: the key `settings.features.plateThreat`, read in the gate and
-- never per plate; without that page it does not count), the module is loaded (Plates.Module() == "loaded"), Plateswarden
-- works (the registry's consumer "plates") and the player is in combat. Off, the plates stay: only the tick, the scanner's
-- consumer, the badge, the number, the advice and the call icons go.
-- Only then are GUIDs asked, the scanner wanted (ThreatScanner.Want("plates", true): the monitored mob is read with the
-- window closed, Q81), UNIT_THREAT_LIST_UPDATE registered (it only marks a plate) and the tick "platethreat" run.
-- Otherwise nothing is read, asked or registered (PT-07, PT-10).
--
-- The mob's combat flag is the registry's (Data/Plates.lua), read when the plate appears and at UNIT_FLAGS; since that
-- event may not come, or come before the flag changes, the tick asks it again for the plates without a state or without a
-- readable true (checkCombat), so a badge comes at most one tick late and goes with the mob's combat.
-- Reads (§15.9): the tick at RATE Hz reads the own plates within READ_BUDGET reads (each Read and each ReadLead count):
-- first the marked ones, then the DANGER ones, then in turn after the last read; at least one per tick. A plate whose
-- last read was secret is read again only after RETRY seconds and costs nothing meanwhile. A read is stale after
-- max(2 * I, 1 s), I = (1 / RATE) * the ticks one round of reads takes (DAT-12). The monitor's and the tracker's plates
-- are brought up to date without a read at THREAT_UPDATED and MOBS_UPDATED. No mob is read twice in a tick (PT-03,
-- MT-03): only a plate without a key (`unmatched`) may be the monitored mob read again, and it is counted.
--
-- Bus: PLATE_THREAT_CHANGED(unit) when something shown changes (state, reason, the mark, the whole number, the
-- change, the advice or its tool: judged with the plate at every pass and tick, so a cooldown that ends is seen at
-- the next one, and for every plate at COACH_TIP and at a setting); PLATE_THREAT_CHANGED(nil) for all of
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
	"TARGET_CHANGED", "THREAT_UPDATED", "MOBS_UPDATED", "CONFIG_CHANGED", "COACH_TIP", "ABILITY_BOOK_CHANGED",
	"ABILITY_TOOL_CHECKED", "DEMO_CHANGED", "COACH_SIGN_CHANGED", "CONFIG_LOADED" }

PlateThreat.enabled = false   -- the Bus listeners are there (the switches were on at PLAYER_LOGIN)
PlateThreat.active = false    -- reading (§15.8)
PlateThreat.why = "switch"    -- why it is not active: "switch", "features", "module missing", "module version",
                              -- "plates off", "not in combat"; nil while active
PlateThreat.inCombat = false
PlateThreat.registered = false   -- UNIT_THREAT_LIST_UPDATE is registered

-- Counters for /atw debug (numbers only, PT-09).
PlateThreat.stats = { ticks = 0, reads = 0, leads = 0, guids = 0, compares = 0, marked = 0, unmatchedReads = 0,
	emitted = 0, passes = 0, entered = 0, left = 0 }
local stats = PlateThreat.stats
-- The same for one fight (from the start of the reading to the next one): its ticks, the plates seen at each tick, with a
-- state and without one by reason (slot.none), and the combat flags the tick corrected.
local fight = { ticks = 0, shown = 0, combat = 0, list = 0, unread = 0, monitor = 0, entered = 0, left = 0 }

local slots, INDEX = {}, {}
PlateThreat.slots = slots     -- slots[i] for nameplate i (read only)
local cursor = 0              -- the rotation: the last slot read in turn
local roundTicks = 1          -- ticks one round of the own reads takes
local readsSecond, readsSecondAt, readsLastSecond = 0, -1, 0
local anyShown = false        -- some slot shows something (for PLATE_THREAT_CHANGED(nil))
local advised = 0             -- how many slots have an advice (the mark alone counts)
local adviceSetting = true    -- `plates.advice`, on unless saved off
local OUT                     -- the candidate tip of a plate's judgment (reused, made at PLAYER_LOGIN)
local calls = nil             -- Data/CallIcons.lua (M18.4), set at PLAYER_LOGIN; it works only while calls.on
local tacticsNow = false      -- the tactical rules read too (the Coach says so: the switch, the watch, the book; M17.4)

local function emit(event, ...)
	if ns.Bus then ns.Bus.Emit(event, ...) end
end

-- The call icons must choose again (M18.4): a key, a holder, its role, a source or the designated tanks changed.
local function callMark()
	if calls and calls.on then calls.dirty = true end
end

-- The call icons choose again if something changed (at most once per pass or tick, SPEC-10 §16.12). A plate that goes
-- gives its icon back at once (CallIcons.Release); the new plates and the others wait for the next pass or tick.
local function callUpdate(now)
	if calls and calls.on then calls.Update(now) end
end

local function switchOn()
	local Features = ns.Features
	return Features ~= nil and Features.PlateThreat ~= nil and Features.PlateThreat()
end
PlateThreat.On = switchOn

-- The player's choice of the Features page (M23.5), kept: asked at PLAYER_LOGIN, CONFIG_LOADED and when it changes, never
-- in a tick. Without the page (the switch `featuretoggles`) it does not count.
local CHOICE_PATH = "account.settings.features.plateThreat"
local wanted = true
local function readChoice()
	local FT = ns.FeatureToggles
	wanted = FT == nil or not FT.Active() or FT.Wanted("plateThreat")
end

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
-- What a slot shows, cleared (no badge, no text); `why`: the word of slot.none.
local function clearShown(slot, why)
	slot.none = why or "unread"
	slot.state, slot.reason, slot.since, slot.holds, slot.isTank, slot.ward = false, false, 0, false, false, false
	slot.number, slot.numberKind, slot.arrow, slot.low, slot.timeIn, slot.predict = false, false, false, false, false, false
	-- what the advice judges (M15.7): the record's mode and scaled %, who holds the mob, the trend and the times
	slot.mode, slot.pct, slot.holderKnown, slot.holderTank = "none", false, false, false
	slot.trend, slot.trendConf, slot.ovT, slot.predIn = false, false, false, false
	slot.holderKey, slot.holderPet = false, false
end

-- The advice of a slot, and its count (advised): false none. `veil`: the game shows it or hides it (M18.9).
local function setAdvice(slot, advice, tool, toolFor, veil)
	if (slot.advice ~= false) ~= (advice ~= false) then advised = advised + (advice ~= false and 1 or -1) end
	slot.advice, slot.tool, slot.adviceRule, slot.veil = advice, tool, toolFor, veil or false
end

-- The plate's judgment starts again (a new mob, a new fight): no rule shown, no cooldown.
local function resetJudgment(slot)
	local ps, left = slot.ps, slot.ps and slot.ps.left
	if not ps then return end
	ps.rule, ps.weakened = false, false
	for id in pairs(left) do left[id] = -math.huge end
end

-- A slot without a mob: nothing known, nothing read.
local function clearSlot(slot)
	slot.live, slot.mobKey, slot.keyed, slot.source = false, false, false, "none"
	slot.readAt, slot.retryAt, slot.marked, slot.readTick, slot.lead = 0, 0, false, false, false
	setAdvice(slot, false, false, false)
	callMark()
	resetJudgment(slot)
	clearShown(slot)
end

local function makeSlots()
	if slots[1] then return end
	OUT = ns.CoachRules.NewCandidate()
	local list = ns.Plates.TOKEN_LIST
	for i = 1, PlateThreat.PLATES do
		local rec = Threat.NewRecord()
		-- every field Compat.Threat.Read writes, made once (no new slot of the table in a read)
		rec.mode, rec.reason, rec.isTanking, rec.situation, rec.scaledPercent = "none", false, false, false, false
		rec.rawPercent, rec.rawThreat, rec.leadPercent, rec.leadSituation, rec.leadReason = false, false, false, false, false
		local slot = { unit = list[i], index = i, rec = rec, advice = false, tool = false, adviceRule = false, veil = false,
			petKey = false, petAt = 0, petHow = false, signFlee = false, signPet = false,
			ps = ns.CoachRules.NewState(), target = false, callValue = false, callIcon = false, callWhy = false,
			callSince = 0 }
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
PlateThreat.SlotOf = slotOf   -- also when the plate is gone (Data/CallIcons.lua gives its icon back, M18.4)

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

-- Is the plate the player's target? Only asked while the tactical rules read (the strip's order of mobs, M17.4).
local function markTarget(slot)
	slot.target = tacticsNow and slot.live and Unit.CanCompare(slot.unit, "target") == true
		and Unit.IsUnit(slot.unit, "target") == true or false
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
	markTarget(slot)
	if slot.mobKey ~= old or slot.mobKey == false then
		callMark()
		clearShown(slot)
		resetJudgment(slot)
		slot.readAt, slot.retryAt, slot.lead = 0, 0, false
	end
	slot.marked = true
end

---------------------------------------------------------------------------------------------------------------------
-- Who is a tank, the source
---------------------------------------------------------------------------------------------------------------------
local designated, playerTank = 0, false   -- the watched units with the TANK role; the player is one of them
PlateThreat.designated = 0                  -- the same count, read by Data/CallIcons.lua (M18.4)
local playerRole = false                    -- the player's role as the scanner has it (the Coach's role of a plate, M15.7)

local function readTanks()
	local n = 0
	for i = 1, RealScanner.count do
		if RealScanner.records[i].role == "TANK" then n = n + 1 end
	end
	if n ~= designated then callMark() end
	designated = n
	PlateThreat.designated = n
	local me = RealScanner.RecordOf("player")
	playerTank = me ~= nil and me.role == "TANK"
	playerRole = me ~= nil and me.role or false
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
	local e = slot.live and ns.Plates.OwnEntry(slot.unit)
	if not e or e.kind ~= "enemy" or e.combat == false then return "none", nil end
	local key = slot.mobKey
	if key then
		if key == RealTracker.mobKey and RealScanner.active then return "monitor", nil end
		local m = trackerEntry(key, now)
		if m then return "tracker", m end
	end
	return "own", nil
end

-- The mob's combat asked again (§15.9): UNIT_FLAGS may not come, or come before the flag changes, and a mob thought out
-- of combat has no badge for the whole fight. Only for a plate that shows no state or whose combat is not a readable
-- true, so a plate with its badge costs nothing here; a mob that left the combat loses its state by its read first.
local function checkCombat(slot)
	local Plates = ns.Plates
	local e = Plates.OwnEntry(slot.unit)
	if not e or e.kind ~= "enemy" or (e.combat == true and slot.state ~= false) then return end
	if Plates.CheckCombat(e) then
		if e.combat == false then
			stats.left, fight.left = stats.left + 1, fight.left + 1
		else
			stats.entered, fight.entered = stats.entered + 1, fight.entered + 1
		end
	end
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
	slot.trend, slot.trendConf, slot.ovT, slot.predIn = false, false, false, false
end

local function numberOr(v)
	if type(v) == "number" and v == v then return v end
	return false
end

-- The monitored mob: the monitor's row as the list shows it, no calculation (PT-02).
local function fromMonitor(slot)
	local Model = ns.ThreatModel
	clearChange(slot)
	-- The monitor has not read the player on this mob yet (a new target, at most MIN_GAP of the scanner): what its plate
	-- showed stays, as for an own plate (§15.3).
	if not Model or Model.mobKey ~= slot.mobKey then return end
	local row = Model.RowOf("player")
	local rec = row and row.record
	if rec and (rec.observedAt or 0) <= 0 then return end
	if not row or not row.present or row.state == nil then
		clearShown(slot, row and not row.present and "list" or "monitor")
		return
	end
	slot.state, slot.reason, slot.since = row.state, row.stateReason or false, row.stateSince or 0
	slot.holds = row.isHolder == true or holdsRec(rec)
	slot.isTank = row.isTank == true
	local holder = ns.ThreatState.tank
	slot.mode, slot.pct = rec.mode, numberOr(rec.scaledPercent)
	-- with no tank at all nobody is loose: there is none to give the mob back to
	slot.holderKnown, slot.holderTank = holder ~= nil, holder ~= nil and (holder.isTank == true or designated == 0)
	slot.holderKey = holder ~= nil and not slot.holds and holder.record and holder.record.unitKey or false
	slot.holderPet = holder ~= nil and not slot.holds and holder.record ~= nil and holder.record.unitToken == "pet"
	if slot.state == "UNKNOWN" then
		slot.number, slot.numberKind = false, false
		return
	end
	setNumber(slot, rec, row.margin)
	if rec.mode ~= "values" then return end
	if row.isHolder then
		if row.isTank then
			-- the mob's time: the shortest overtake of the rows not holding it and not designated tanks (SPEC-07 §8.5)
			local best, bestRow = false, nil
			for i = 1, Model.count do
				local other = Model.rows[i]
				local t = other.overtakeIn
				if other ~= row and other.present and not other.isHolder and other.record.role ~= "TANK"
					and type(t) == "number" and (best == false or t < best) then
					best, bestRow = t, other
				end
			end
			slot.timeIn = best
			if bestRow then   -- the time of the mob is that row's: T4 judges it with its trend (M15.7)
				slot.ovT, slot.trend, slot.trendConf = best, numberOr(bestRow.trend), bestRow.trendConfidence or false
			end
		end
		return
	end
	slot.trend, slot.trendConf = numberOr(row.trend), row.trendConfidence or false
	slot.ovT, slot.predIn = numberOr(row.overtakeIn), numberOr(row.predictedIn)
	if row.overtakeIn then
		slot.timeIn = whole(row.overtakeIn)
	elseif type(row.trend) == "number" then
		slot.arrow, slot.low = arrowOf(row.trend), row.trendConfidence == "low"
	end
	slot.predict = slot.reason == "predicted"
end

local ctx = {}   -- the context of ThreatState.Judge, reused (nothing allocated per plate)

local function judge(slot, rec, now)
	local state, why = ns.ThreatState.Judge(rec, ctx, slot.state or nil, slot.reason)
	settle(slot, state, why, now)
end

-- A mob of the tracker: its row of the player, judged with the plate's dwell (SPEC-10 §15.3).
local function fromTracker(slot, m, now)
	clearChange(slot)
	local rec = m.selfRec
	if not rec then   -- the player is not on the mob's list (MON-05)
		clearShown(slot, "list")
		return
	end
	local holder = m.holder
	local isHolder = holder ~= nil and holder == rec
	local isTank = playerTank   -- the player counts as the tank of a mob only as a designated tank (SPEC-10 §15.3)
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
	slot.mode, slot.pct = rec.mode, numberOr(rec.scaledPercent)
	slot.holderKnown, slot.holderTank = ctx.holderKnown, ctx.holderTank
	slot.holderKey = holder ~= nil and not isHolder and holder.unitKey or false
	slot.holderPet = holder ~= nil and not isHolder and holder.unitToken == "pet"
	setNumber(slot, rec, margin)
	if slot.state == "UNKNOWN" or rec.mode ~= "values" then return end
	-- the change: only with the time to pull (SPEC-07 §8.3)
	local Risk = ns.MobRisk
	if not (Risk and Risk.TimeToPullOn()) then return end
	if (isHolder and isTank) or m.pullUnit == rec then
		slot.ovT, slot.trend, slot.trendConf = numberOr(m.pullIn), numberOr(m.pullTrend), m.pullConfidence or false
	end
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
		clearShown(slot, "list")
		return
	end
	local isHolder = holdsRec(rec)
	local isTank = playerTank
	local stale = slot.retryAt <= now and now - rec.observedAt > staleLimit + 1e-9
	ctx.stale, ctx.reason = stale, stale and "stale" or (rec.reason or nil)
	ctx.isTank, ctx.isHolder = isTank, isHolder
	ctx.holderKnown, ctx.holderTank = isHolder, isTank   -- only the player is known as a holder
	ctx.margin, ctx.marginReason = nil, rec.leadReason or "missing"
	ctx.trend, ctx.trendConfidence = nil, nil
	judge(slot, rec, now)
	slot.holds, slot.isTank = isHolder, isTank
	slot.mode, slot.pct = rec.mode, numberOr(rec.scaledPercent)
	slot.holderKnown, slot.holderTank = isHolder, isTank
	slot.holderKey, slot.holderPet = false, false   -- another holder is not known from the player's own read
	setNumber(slot, rec, nil)
end

---------------------------------------------------------------------------------------------------------------------
-- The advice: one per plate (§15.7, M15.7)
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

-- What every plate's advice of one pass shares, read once per pass: may a plate carry an advice (the plates read,
-- `plates.advice` is on, the Coach is on: the switch and the setting; the Coach has no mute, SPEC-04 §1.5; the demo
-- is not running), the strip's tip, and the thresholds.
local adviceNow, stripTip, thrWarning, thrDanger = false, nil, 0, 0
-- Which of the two is asked: Y1 with `coachflee`; Y3 with `coachpet` and only with a pet (without one no mob is on it,
-- so no plate is asked).
local fleeNow, petNow = false, false
local function readAdvice()
	local Coach, Features = ns.Coach, ns.Features
	local Demo = ns.Demo
	adviceNow = PlateThreat.active and adviceSetting and Coach ~= nil and Features ~= nil and Features.On("coach")
		and Coach.Enabled() and not (Demo and Demo.IsActive())   -- invented values never advise on a real plate
	if adviceNow then
		stripTip = Coach.Current()
		thrWarning, thrDanger = ns.ThreatState.Thresholds()
		tacticsNow = Coach.TacticsOn ~= nil and Coach.TacticsOn()
		local Signs = ns.CoachSigns
		fleeNow = Signs ~= nil and Signs.FleeOn()
		petNow = Signs ~= nil and Signs.PetOn() and ns.Compat.Unit.Exists("pet") == true
	else
		stripTip = nil
		tacticsNow = false
		fleeNow, petNow = false, false
	end
end

-- The context of CoachRules' rules for one plate, made from the plate's own record (reused tables, nothing allocated):
-- the rules read it as they read the strip's rows. What the plate's source does not have is absent, so the rule that
-- needs it does not hold (D3 and T4 without a trend and a time, T1 without a holder, never an invented value).
local PM = { present = true, stale = false, state = false, stateReason = nil, isHolder = false, isTank = false,
	margin = nil, trend = nil, trendConfidence = nil, overtakeIn = nil, predictedIn = nil, trendReason = nil,
	record = { mode = "none", scaledPercent = false, role = false, unitKey = false } }
local PH = { present = true, stale = false, isTank = false, record = { mode = "none", scaledPercent = false, role = false,
	unitKey = false } }
local PS = { present = true, stale = false, overtakeIn = nil, trend = nil, trendConfidence = nil,
	record = { mode = "values", scaledPercent = false, role = false, unitKey = false } }
local PC = { me = PM, role = "dps", holder = nil, second = nil, others = 1, warning = 0, danger = 0, tac = nil,
	tacOnly = false, strip = false, hasTool = nil, flee = false, onPet = false, petPulled = false, noTank = false }

local function plateContext(slot)
	PM.state, PM.stateReason = slot.state, slot.reason or nil
	PM.isHolder, PM.isTank = slot.holds, slot.isTank
	PC.noTank = designated == 0
	local record = PM.record
	record.mode, record.scaledPercent = slot.mode, slot.pct
	record.role = playerTank and "TANK" or playerRole
	if slot.isTank then
		PC.role = "tank"
		PM.trend, PM.trendConfidence, PM.overtakeIn, PM.predictedIn = nil, nil, nil, nil
		if slot.ovT then   -- the time of the mob a tank holds is the second's: T4 judges it with its trend
			PS.overtakeIn, PS.trend, PS.trendConfidence = slot.ovT, slot.trend or nil, slot.trendConf or nil
			PC.second = PS
		else
			PC.second = nil
		end
	else
		PC.role = playerRole == "HEALER" and "healer" or "dps"
		PM.trend, PM.trendConfidence = slot.trend or nil, slot.trendConf or nil
		PM.overtakeIn, PM.predictedIn = slot.ovT or nil, slot.predIn or nil
		PC.second = nil
	end
	if slot.holds then
		PC.holder = PM
	elseif slot.holderKnown then
		PH.isTank = slot.holderTank
		PC.holder = PH
	else
		PC.holder = nil
	end
	PC.warning, PC.danger = thrWarning, thrDanger
end

---------------------------------------------------------------------------------------------------------------------
-- The tactical facts of a plate (M17.4, SPEC-04 §10.5-§10.6, TA-02, TA-03)
---------------------------------------------------------------------------------------------------------------------
-- One reused table for the plate being judged (read it at once, never keep it); see Data/CoachRules.lua for the fields.
local TAC = { followed = false, casting = false, serial = 0, interruptible = "unknown", why = false, loose = false, heldByTank = false,
	elite = false, monitored = false, weaken = "unknown", weakenDone = false, weakenShown = false, strippable = "unknown",
	creature = false }
local ELITE = { dragon = true, skull = true, star = true, crown = true }   -- the plate's class of an elite or a boss (§6)

-- Does the Coach know this mob (TA-03)? The monitored mob, a mob of the tracker, or one the player is on the list of.
local function followed(slot)
	local source = slot.source
	return source == "monitor" or source == "tracker" or (source == "own" and slot.state ~= false)
end

-- Does the Coach follow the mob of this plate (a live plate with a key and a source, SPEC-04 §11.3)? Read by the strip's
-- Coach for the mobs on which Y3 may hold.
function PlateThreat.Followed(slot)
	return slot ~= nil and slot.live and slot.mobKey ~= false and followed(slot)
end

-- The facts of the plate's mob, or nil: no live slot, no tactical reading (the watch off, TA-13), a plate that is not an
-- enemy in combat (TA-02), or no fact of the cast watch. `followed` says whether the rules may speak of it.
function PlateThreat.TacticOf(slot)
	local W = ns.CastWatch
	if not (slot and slot.live and W and W.active) then return nil end
	local e = ns.Plates.Entry(slot.unit)
	if not (e and e.kind == "enemy" and e.combat == true) then return nil end
	local f = W.Fact(slot.unit)
	if not f then return nil end
	TAC.followed = followed(slot)
	TAC.casting, TAC.serial, TAC.interruptible, TAC.why = f.casting, f.serial, f.interruptible, f.why
	TAC.loose = not slot.holds and slot.holderKnown and not slot.holderTank and slot.holderKey or false
	TAC.heldByTank = (slot.holds and (slot.isTank or designated == 0))
		or (not slot.holds and slot.holderKnown and slot.holderTank) or false
	TAC.elite = ELITE[e.class] == true
	TAC.monitored = slot.source == "monitor"
	TAC.weaken, TAC.strippable, TAC.creature = f.weaken, f.strippable, f.creature
	TAC.weakenDone, TAC.weakenShown = slot.ps.weakened, slot.ps.rule == "X3"
	return TAC
end

-- The plate of a mob key, or nil.
function PlateThreat.SlotOfKey(key)
	if not key then return nil end
	for i = 1, PlateThreat.PLATES do
		local slot = slots[i]
		if slot and slot.live and slot.mobKey == key then return slot end
	end
	return nil
end

-- The facts of the plate of a mob key (TacticOf), or nil.
function PlateThreat.TacticForKey(key)
	return PlateThreat.TacticOf(PlateThreat.SlotOfKey(key))
end

-- X3 was shown on this mob: it does not come back in this fight (Q95, without readable auras).
function PlateThreat.MarkWeakened(key)
	local slot = PlateThreat.SlotOfKey(key)
	if slot then slot.ps.weakened = true end
end

-- Is `a` the better mob to speak of than `b` (the strip's order, SPEC-04 §10.5)? The player's target, the monitored mob,
-- the higher state, the lower token.
local RANK = { DANGER = 3, WARNING = 2, SAFE = 1 }
local function before(a, b)
	if a.target ~= b.target then return a.target end
	local ma, mb = a.source == "monitor", b.source == "monitor"
	if ma ~= mb then return ma end
	local ra, rb = RANK[a.state] or 0, RANK[b.state] or 0
	if ra ~= rb then return ra > rb end
	return a.index < b.index
end

local order, orderCount = {}, 0
-- The plates the strip may speak of for a tactical rule, in the order of preference: followed enemy plates in combat with a
-- fact of the cast watch. The array is this module's (nothing allocated): read it, never keep it. Returns it and its count.
function PlateThreat.TacticOrder()
	local W = ns.CastWatch
	local n = 0
	if W and W.active then
		local Plates = ns.Plates
		for i = 1, PlateThreat.PLATES do
			local slot = slots[i]
			if slot and slot.live and followed(slot) then
				local e = Plates.Entry(slot.unit)
				if e and e.kind == "enemy" and e.combat == true and W.Fact(slot.unit) then
					local j = n
					while j >= 1 and before(slot, order[j]) do
						order[j + 1] = order[j]
						j = j - 1
					end
					order[j + 1] = slot
					n = n + 1
				end
			end
		end
	end
	for i = n + 1, orderCount do order[i] = nil end
	orderCount = n
	return order, n
end

-- Which plate is the player's target (only while the tactical rules read: at most 40 comparisons, at a change of target).
local function markTargets()
	for i = 1, PlateThreat.PLATES do
		if slots[i] then markTarget(slots[i]) end
	end
end

-- The context of CoachRules' rules for one plate: its tactical facts, and the question "is there a tool" (TA-01).
local function tacticContext(slot)
	PC.hasTool = ns.Coach.HasTool
	PC.strip = false
	if tacticsNow then
		PC.tac = PlateThreat.TacticOf(slot)
	else
		PC.tac = nil
	end
	return PC.tac
end

-- Is the mob of the plate on the pet (Y3, CoachSigns.OnPet)? Asked again every CoachSigns.EVERY seconds and, while the
-- plate shows Y3, at every pass, so that its end is seen at once; between two, the plate keeps the answer (a pass asks
-- 40 plates five to seven times a second: the plates' budget, SPEC-10 §15.9).
local function onPetOf(slot, now)
	local Signs = ns.CoachSigns
	if slot.petKey ~= slot.mobKey or now - slot.petAt >= Signs.EVERY or now < slot.petAt or slot.ps.rule == "Y3" then
		slot.petKey, slot.petAt = slot.mobKey, now
		slot.petHow = Signs.OnPet(slot.mobKey, slot.unit, now, slot)
	end
	return slot.petHow
end

-- Y1 and Y3 on the plate's own mob (never Y2), readable facts only: may it flee, how is it on the pet (false: neither).
local function signsOf(slot, now)
	local flee, onPet = false, false
	if (fleeNow or petNow) and PlateThreat.Followed(slot) then
		flee = fleeNow and ns.CoachSigns.MayFlee(slot.mobKey, slot.unit, now) or false
		onPet = petNow and onPetOf(slot, now) or false
	end
	return flee, onPet
end

-- Did they change since the plate was judged? A sign is the one thing a plate's advice takes from outside its record.
local function signsChanged(slot, now)
	local flee, onPet = signsOf(slot, now)
	return flee ~= slot.signFlee or onPet ~= slot.signPet
end

-- The advice a plate has now (§15.7): `advice`, `tool` and the rule's id (or the strip's rule) it comes from. Its own
-- rule from its own record when its badge is WARNING or DANGER, and (M17.4) its own tactical rule weighed against it
-- with the priorities of SPEC-04 §10.5 (a plate with no such badge asks the tactical rules alone); the strip's tip,
-- instead, on the plate of the mob the strip speaks about (also from SAFE for a prediction, the mark alone for a
-- reassurance, Q99; a tactical tip never replaces a plate's own judgment). An X1 that is not a readable yes gives way to
-- a threat advice (Q165); from a secret answer it is the word of a yes with `veil`: the view hands the flag to the game,
-- which shows the line or hides it (M18.9). Returns whether the slot's advice, tool or veil changed.
local function refreshAdvice(slot, now)
	local advice, tool, from, veil, unsure = false, false, false, false, false
	slot.signFlee, slot.signPet = false, false
	if slot.live and adviceNow then
		local Coach, Rules = ns.Coach, ns.CoachRules
		local state = slot.state
		local threat = state == "WARNING" or state == "DANGER"
		local tac = tacticContext(slot)
		local own = nil   -- the rule that wins on the plate's own record
		-- The signs are read first: a plate with no threat, no tactic and no sign that holds has nothing to judge (most
		-- plates).
		local flee, onPet = signsOf(slot, now)
		slot.signFlee, slot.signPet = flee, onPet
		if threat or tac or flee or onPet then
			plateContext(slot)
			PC.tacOnly = not threat
			PC.flee, PC.onPet, PC.petPulled = flee, onPet, false
			local rule = Rules.JudgePlate(PC, slot.ps, now, OUT)
			own = rule
			if rule and rule.sign then ns.CoachSigns.Shown(rule.id, slot.mobKey, now) end
			if rule then
				local short = Rules.SHORT[OUT.message]
				if short then
					advice, from = short, rule.id
					unsure = OUT.interruptible == "unknown"
					veil = unsure and tac.why == "secret"
					if veil then advice = "COACH_SHORT_INTERRUPT" end
					tool = Coach.PlateTool(rule, tac and tac.creature or false,
						tac and (tac.strippable == "magic" or tac.strippable == "enrage") and tac.strippable or nil)
				end
			end
		else
			Rules.PlateIdle(slot.ps, now)
		end
		local tip = stripTip
		local key = slot.mobKey
		local tipRule = tip and Rules.BY_ID[tip.rule]
		-- the strip's tip replaces the plate's own advice, except that a tactical rule of the plate that is above it stays
		if tip and key and tip.about == key and not tip.demo and not (tipRule and (tipRule.tactic or tipRule.sign))
			and not (own and own.tactic and own.priority > (tipRule and tipRule.priority or 0)
				and not (unsure and Rules.SHORT[tip.message]))
			and (state == "WARNING" or state == "DANGER" or (state == "SAFE" and Rules.SafeAdvice(tip.message))) then
			local short = Rules.SHORT[tip.message]
			if short ~= nil then
				advice = short or true
				tool = short and tip.tool and tip.tool.seq or false
				from, veil = tip.rule or "strip", false
			end
		end
	end
	if slot.advice == advice and slot.tool == tool and slot.adviceRule == from and slot.veil == veil then return false end
	local was = slot.advice ~= advice or slot.tool ~= tool or slot.veil ~= veil
	setAdvice(slot, advice, tool, from, veil)
	if advice ~= false then anyShown = true end
	if advised == 0 and ns.Coach and ns.Coach.PlateToolsStop then ns.Coach.PlateToolsStop() end   -- no tool to watch
	return was
end

-- Every live plate judged again (the strip's tip, a setting, the book changed), each one that changed told.
local function adviseAll()
	readAdvice()
	local now = Compat.Now()
	for i = 1, PlateThreat.PLATES do
		local slot = slots[i]
		if slot.live and refreshAdvice(slot, now) then changed(slot.unit) end
	end
end

-- The plate is read by itself from now on: first in the next reads (§15.2), and a read of before, from another source's
-- time, is not its reading any more: until the new one what it shows stays, neither cleared nor `stale`.
local function toOwn(slot, now)
	slot.marked = true
	if slot.retryAt <= now then slot.readAt = 0 end
end

-- One plate brought up to date (no read); PLATE_THREAT_CHANGED when something shown changed.
local function update(slot, now)
	local source, m = sourceOf(slot, now)
	local src = slot.source
	if source ~= slot.source then
		if source == "own" then toOwn(slot, now) end
		slot.source = source
	end
	local st, why, holds, number, kind = slot.state, slot.reason, slot.holds, slot.number, slot.numberKind
	local arrow, low, timeIn, predict = slot.arrow, slot.low, slot.timeIn, slot.predict
	local hk, ht, hp = slot.holderKnown, slot.holderTank, slot.holderPet
	if source == "monitor" then
		fromMonitor(slot)
	elseif source == "tracker" then
		fromTracker(slot, m, now)
	elseif source == "own" then
		fromOwn(slot, now)
	else
		clearShown(slot, "combat")
	end
	local ward = slot.ward
	slot.ward = slot.state == "SAFE" and slot.holds == true and slot.isTank == true
	if slot.state ~= false then anyShown = true end
	if hk ~= slot.holderKnown or ht ~= slot.holderTank or hp ~= slot.holderPet or (st == false) ~= (slot.state == false)
		or source ~= src then
		callMark()
	end
	local shownChanged = st ~= slot.state or why ~= slot.reason or holds ~= slot.holds or number ~= slot.number
		or ward ~= slot.ward or kind ~= slot.numberKind or arrow ~= slot.arrow or low ~= slot.low or timeIn ~= slot.timeIn
		or predict ~= slot.predict
	-- its own advice, on its own record (M15.7). A plate read by itself has no trend and no time: its record changes
	-- only with what it shows, so it is judged again only then, while a rule waits for its cooldown, or when a sign of
	-- M20 changes (Y1, Y3)
	local adviceChanged = false
	if source ~= "own" or shownChanged or slot.ps.waiting or signsChanged(slot, now) then adviceChanged = refreshAdvice(slot, now) end
	if adviceChanged or shownChanged then
		stats.emitted = stats.emitted + 1
		emit("PLATE_THREAT_CHANGED", slot.unit)
	end
end

-- Every live plate (or only those of `only`: "monitor" at THREAT_UPDATED, "tracker" at MOBS_UPDATED), no read.
local function pass(only)
	local now = Compat.Now()
	stats.passes = stats.passes + 1
	readTanks()
	readAdvice()
	for i = 1, PlateThreat.PLATES do
		local slot = slots[i]
		if slot.live and (only == nil or slot.source == only) then update(slot, now) end
	end
	callUpdate(now)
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
	if held and playerTank then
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
			checkCombat(slot)
			local source = sourceOf(slot, now)
			if source ~= slot.source then
				if source == "own" then toOwn(slot, now) end
				slot.source = source
				callMark()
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
	anyShown = advised > 0
	readAdvice()
	for k = 1, n do
		local slot = slots[k]
		if slot.live then
			update(slot, now)
			local word = slot.state == false and slot.none or "shown"
			fight[word] = fight[word] + 1
		end
	end
	fight.ticks = fight.ticks + 1
	callUpdate(now)
	return true
end

---------------------------------------------------------------------------------------------------------------------
-- Being active (§15.8)
---------------------------------------------------------------------------------------------------------------------
-- Why the threat on the plates does not read now, or nil.
local function gate()
	if not switchOn() then return "switch" end
	if not wanted then return "features" end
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
	for key in pairs(fight) do fight[key] = 0 end
	for i = 1, PlateThreat.PLATES do clearSlot(slots[i]) end
	cursor = 0
	if embed() and pcall(PlateThreat.RegisterEvent, PlateThreat, "UNIT_THREAT_LIST_UPDATE", onGameEvent) then
		PlateThreat.registered = true
	end
	RealScanner.Want("plates", true)
	readAdviceSetting()
	readAdvice()
	ns.Plates.Each(keyEntry)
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
	if advised > 0 then anyShown = true end
	for i = 1, PlateThreat.PLATES do clearSlot(slots[i]) end
	advised = 0
	if ns.Coach and ns.Coach.PlateToolsStop then ns.Coach.PlateToolsStop() end
	if calls and calls.on then calls.ReleaseAll() end   -- the call icons go with the reading (CI-09)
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
			readAdvice()
			update(slot, Compat.Now())   -- the strip's mob has its advice as soon as its plate shows a state
		end
	end,
	PLATE_REMOVED = function(unit)
		if not PlateThreat.active then return end
		local slot = slotOf(unit)
		if slot and slot.live then
			local shown = slot.state ~= false or slot.advice ~= false
			clearSlot(slot)
			if shown then
				stats.emitted = stats.emitted + 1
				emit("PLATE_THREAT_CHANGED", unit)
			end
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
			if calls and calls.on then calls.Release(slot) end   -- no longer an enemy: its call icon back at once
		end
	end,
	TARGET_CHANGED = function()
		if not PlateThreat.active then return end
		readAdvice()
		markTargets()
		-- the plates without a GUID compare again with the new monitored mob (at most 40 pairs)
		for i = 1, PlateThreat.PLATES do
			local slot = slots[i]
			if slot.live and slot.keyed ~= "guid" then
				local old = slot.mobKey
				compareMonitored(slot)
				if slot.mobKey ~= old then
					clearShown(slot)
					resetJudgment(slot)
					slot.readAt, slot.retryAt, slot.lead, slot.marked = 0, 0, false, true
				end
			end
		end
		pass(nil)
	end,
	THREAT_UPDATED = function()
		if PlateThreat.active then pass("monitor") end
	end,
	MOBS_UPDATED = function()
		if PlateThreat.active then pass("tracker") end
	end,
	CONFIG_LOADED = function()
		readChoice()
		PlateThreat.Refresh()
	end,
	CONFIG_CHANGED = function(path)
		if type(path) ~= "string" then return end
		if path == CHOICE_PATH or path == "account.settings" then readChoice() end
		if path == "account.settings" or path:find("^account%.settings%.plates") or path:find("^account%.settings%.coach")
			or path:find("^account%.settings%.advice") or path:find("^account%.settings%.tactics") or path == CHOICE_PATH then
			PlateThreat.Refresh()
			readAdviceSetting()
			if PlateThreat.active then
				if ns.Coach then ns.Coach.PlateToolsChanged() end   -- a kind of tool may be on or off now
				adviseAll()
			end
		end
	end,
	-- the Coach's tip changed, or there is none any more (Data/Coach.lua). At the end of a fight (the Coach hears
	-- COMBAT_ENDED first) everything goes at once with PLATE_THREAT_CHANGED(nil): nothing to say plate by plate
	COACH_TIP = function()
		if PlateThreat.active and not (ns.addon and ns.addon.inCombat == false) then adviseAll() end
	end,
	-- the threat tools the plates' advice may show: the book, or a tool's readiness (the game's own), changed
	ABILITY_BOOK_CHANGED = function()
		if PlateThreat.active and ns.Coach then
			ns.Coach.PlateToolsChanged()
			adviseAll()
		end
	end,
	ABILITY_TOOL_CHECKED = function()
		if PlateThreat.active and ns.Coach then
			ns.Coach.PlateToolsChanged()
			adviseAll()
		end
	end,
	-- a sign of M20 was born or ended (the end of a rule's HOLD seconds, Data/CoachSigns.lua): every plate is judged again
	COACH_SIGN_CHANGED = function()
		if PlateThreat.active and not (ns.addon and ns.addon.inCombat == false) then adviseAll() end
	end,
	-- the demo runs (no advice on a real plate) or has ended
	DEMO_CHANGED = function()
		if PlateThreat.active then adviseAll() end
	end,
	-- a cast began or ended, a lock changed, a plate's aura fact changed (Data/CastWatch.lua; listened only with `tactics`)
	TACTIC_CHANGED = function(unit)
		if not PlateThreat.active or type(unit) ~= "string" then return end
		local slot = slotOf(unit)
		if slot and slot.live then
			readAdvice()
			if refreshAdvice(slot, Compat.Now()) then changed(unit) end
		end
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
	calls = ns.CallIcons   -- Data/CallIcons.lua, loaded after this file; it works only with its switch (M18.4)
	for _, event in ipairs(PlateThreat.BUS_EVENTS) do ns.Bus.On(event, bus[event]) end
	if ns.Features.Tactics and ns.Features.Tactics() then ns.Bus.On("TACTIC_CHANGED", bus.TACTIC_CHANGED) end   -- TA-13
	PlateThreat.inCombat = ns.addon ~= nil and ns.addon.inCombat == true
	readChoice()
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

-- How many plates have an advice now (the mark alone counts).
function PlateThreat.AdviceCount() return advised end

-- The name and the icon of a plate's threat tool, whether it is the demo's, and the spell for its cooldown (the view
-- draws them after the words): the strip's own tool for a positive `tool`, the tool of the plate's rule for a negative.
function PlateThreat.ToolFace(slot)
	local seq = slot and slot.tool
	local Coach = ns.Coach
	if not seq or not Coach then return nil end
	if seq < 0 then return Coach.PlateToolFace(seq) end
	local name, icon, demo = Coach.ToolFace()
	local tip = Coach.Current()
	return name, icon, demo, tip and tip.tool and tip.tool.id or nil
end

-- The freshness of the own reads now: ticks of one round, and the age past which a read is stale (seconds).
function PlateThreat.Round() return roundTicks, staleLimit end

---------------------------------------------------------------------------------------------------------------------
-- /atw debug, a line of the section *Nameplates* (§15.12): counts and fixed words only (PT-09)
---------------------------------------------------------------------------------------------------------------------
local NONE = "mob not in combat %d, player not on its list %d, not read yet %d, no monitor row %d"
function PlateThreat.DebugLine()
	if not PlateThreat.enabled or not switchOn() then return "plate threat: off (switch)" end
	local why = PlateThreat.active and nil or gate()
	if why == "not in combat" then return "plate threat: idle (not in combat)" end
	if why then return "plate threat: off (" .. why .. ")" end
	local by = { monitor = 0, tracker = 0, own = 0, none = 0 }
	local states = { DANGER = 0, WARNING = 0, SAFE = 0, UNKNOWN = 0 }
	local none = { combat = 0, list = 0, unread = 0, monitor = 0 }
	local plates, unmatched, stale, secret = 0, 0, 0, 0
	for i = 1, PlateThreat.PLATES do
		local slot = slots[i]
		if slot.live then
			plates = plates + 1
			by[slot.source] = by[slot.source] + 1
			if slot.keyed == "none" then unmatched = unmatched + 1 end
			if slot.state then states[slot.state] = states[slot.state] + 1
			else none[slot.none] = none[slot.none] + 1 end
			if slot.reason == "stale" then stale = stale + 1 end
			if slot.reason == "secret" then secret = secret + 1 end
		end
	end
	local advice = "none"
	if advised > 0 then
		local counts, ids = {}, {}
		for i = 1, PlateThreat.PLATES do
			local slot = slots[i]
			if slot.live and slot.advice ~= false then
				local id = slot.adviceRule or "?"
				if not counts[id] then ids[#ids + 1] = id end
				counts[id] = (counts[id] or 0) + 1
			end
		end
		table.sort(ids)
		for i = 1, #ids do ids[i] = ("%s %d"):format(ids[i], counts[ids[i]]) end
		advice = ("%d (%s)"):format(advised, table.concat(ids, ", "))
	end
	return ("plate threat: on · plates %d (monitor %d, tracker %d, own %d, unmatched %d) · reads %d/s (budget %d per tick, "
		.. "round %d ticks) · stale %d · secret %d · states: danger %d, warning %d, safe %d, unknown %d · "
		.. "no state %d (" .. NONE .. ") · advice: %s"):format(plates,
		by.monitor, by.tracker, by.own, unmatched, readsLastSecond, PlateThreat.READ_BUDGET, roundTicks, stale, secret,
		states.DANGER, states.WARNING, states.SAFE, states.UNKNOWN,
		none.combat + none.list + none.unread + none.monitor, none.combat, none.list, none.unread, none.monitor, advice)
end

-- The second line: the fight going on or, out of combat, the last one, so that the command may be run after a fight. The
-- plates are counted once per tick: 3 plates for 10 ticks are 30.
function PlateThreat.FightLine()
	local f = fight
	if f.ticks == 0 then return "plate threat fights: none yet" end
	return ("plate threat %s fight: %d ticks · plates seen %d, with a state %d, without: " .. NONE
		.. " · combat flag corrected: entered %d, left %d"):format(PlateThreat.active and "this" or "last", f.ticks,
		f.shown + f.combat + f.list + f.unread + f.monitor, f.shown, f.combat, f.list, f.unread, f.monitor, f.entered, f.left)
end

if ns.addon then ns.addon.PlateThreat = PlateThreat end
