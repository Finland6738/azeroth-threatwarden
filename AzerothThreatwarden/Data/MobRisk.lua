-- MobRisk: the state and reason of one mob from its rows, and the order of the Dungeon Focus (SPEC-07 §1.8, §2.1,
-- ADR 0019). Lua 5.1, no game API (the clock is the caller's). Threatwarden's own.
--
-- A mob's rows are records as Compat.Threat.Read fills them (mode, reason, isTanking, situation, scaledPercent,
-- leadSituation, observedAt, interval) with the unit's role, unitKey and unitToken, and `mobKey` set to the mob they were
-- read on: the pooled rows of a slot of Data/MobTracker.lua, or, for the monitored mob, the records of
-- Data/ThreatScanner.lua themselves (never read twice, MT-03). A row counts when it was read on this mob and is fresh
-- (max(2 * interval, floor) old at most, DAT-12); a row "none" with reason "nil" is a unit not on the mob's list (MON-05).
--
-- Written on the entry of the mob:
--   entry.mode          "values", "state" or "none": the best of its fresh rows (MON-04)
--   entry.holder        the row holding the mob (isTanking, or situation 2-3), nil when no watched unit does
--   entry.top           the closest of the others: highest scaled % (values) or situation (state); topPercent,
--                       topSituation; entry.margin = 100 - topPercent (calculated)
--   entry.selfRec       the player's row when on the list; entry.selfState its state with the rules of a non tank;
--                       entry.selfTank the player holds the mob as a tank, so entry.state is the state to tell them
--                       (SPEC-03 §2.2-§2.3), for the alerts of SPEC-07 §2.5
--   entry.state         the shown state "DANGER", "WARNING", "SAFE", "UNKNOWN" (nil: not listed), entry.reason why
--                       ("aggro", "close", "no-tank", "near"; for SAFE nil, "not-watched" or "margin-unknown"; for
--                       UNKNOWN the reason of SPEC-07 §1.5), entry.stateSince the time of its last change
--
-- Rules (§1.8): DANGER `aggro` with designated tanks and a holder that is not one of them; DANGER `close` when one that
-- does not hold it reaches DANGER D (values), or the holder has situation 2 or a lead situation 2-3 (state); WARNING
-- `no-tank` with designated tanks, none on its list and no watched holder; WARNING `near` from WARNING W (values), or
-- situation 1 or lead 1 (state); otherwise SAFE. Without designated tanks the holder counts as the tank, so `aggro` and
-- `no-tank` never apply. The higher state wins; on a tie the reason in the table's order. Hysteresis and dwell are the
-- monitor's (ThreatState.DEFAULTS, MON-10, MON-12): a state rises at once and falls or turns UNKNOWN only `dwell`
-- seconds after its last change.
--
-- MOB_STATE_CHANGED(mobKey, old, new, reason) is emitted for the shown state of a mob other than the monitored one
-- (old nil: it entered the list, new nil: it left it). Allocation-free (ARC-06).
--
-- Time-to-pull per mob (SPEC-07 §8.3-§8.6, M11.2), only with the `timetopull` switch (and `multitarget`): MobRisk.Pull
-- writes on the entry, from the rings of its followed units (Data/MobTracker.lua) and after Evaluate,
--   pullIn          predicted   whole seconds until a followed unit may take the mob (the shortest), nil with pullReason
--                               (the mob's: the UNKNOWN reason, "state-only", "no-holder", "alone"; else the first of
--                               PULL_REASONS among its followed units)
--   pullUnit        detected    the row of the unit of the time (or, without a time, the closest followed unit)
--   pullTrend       estimated   its trend in points per second, pullConfidence, pullSamples, pullSpan; pullAt the read
--   netTps          estimated   the slope of its raw threat minus the holder's, per second (/ NET_SCALE), netConfidence
--                               (even low), netSamples; nil with netReason ("secret", "missing", "insufficient",
--                               "state-only", "no-holder", or the UNKNOWN reason)
--   hot                         the rotation reads it on every tick within HOT_SHARE (SPEC-07 §8.4); hotAhead, hotP
-- MobRisk.PullFromMonitor does the same for the monitored mob with the monitor's own time (overtakeIn of
-- Data/ThreatModel.lua, §8.5). Nothing of it changes a state, a reason, an alert or a record (TP-04); the order takes
-- it only as a tie-break (§8.8).
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local MobRisk = {}
ns.MobRisk, ns.modules.MobRisk = MobRisk, MobRisk

local type, floor = type, math.floor

-- SPEC-07 §2.1, SPEC-09 Q27: the order of the reasons of the same state (the one place).
MobRisk.REASON_ORDER = { "aggro", "close", "no-tank", "near" }
local REASON_RANK = {}
for i, reason in ipairs(MobRisk.REASON_ORDER) do REASON_RANK[reason] = i end
local OTHER_RANK = #MobRisk.REASON_ORDER + 1

local function Calc() return ns.ThreatCalc end
local function ThreatCalc_MobFit(r, now, out) return ns.ThreatCalc.MobFit(r, now, out) end

local LEVEL = { SAFE = 1, WARNING = 2, DANGER = 3 }   -- UNKNOWN has no level: leaving it is a rise, entering it a fall
local ORDER_RANK = { DANGER = 3, WARNING = 2, SAFE = 1, UNKNOWN = 0 }

MobRisk.changes = 0          -- MOB_STATE_CHANGED emitted

-- SPEC-07 §8.3, §8.6, SPEC-09 Q41: the order of the reasons of a followed unit without a time, and the scale of the raw
-- threat [probe P2] (the one place of each).
MobRisk.PULL_REASONS = { "has-aggro", "low-confidence", "beyond", "not-rising", "insufficient" }
MobRisk.NET_SCALE = 1
local PULL_RANK = {}
for i, reason in ipairs(MobRisk.PULL_REASONS) do PULL_RANK[reason] = i end
local PULL_OTHER = #MobRisk.PULL_REASONS + 1

-- True while the time to pull is computed: the `timetopull` switch, which needs `multitarget` (SPEC-07 §8.11), and the
-- player's switch *Time to pull* of the Features page (M23.4, SPEC-03 §8.5), kept here: MobRisk.ReadWanted asks it again.
local wantPull = true
function MobRisk.TimeToPullOn()
	local Features = ns.Features
	return wantPull and Features ~= nil and Features.On("timetopull") and Features.On("multitarget")
end

-- Asks the Features page's switch again (at CONFIG_LOADED and when a setting it needs changes, never in a tick). With
-- `featuretoggles` off neither the key nor the mobs it needs count, as in v0.22.0. Returns whether it changed.
function MobRisk.ReadWanted()
	local FT = ns.FeatureToggles
	if not FT then return false end
	local want = not FT.Active() or FT.IsOn("timeToPull")
	if want == wantPull then return false end
	wantPull = want
	return true
end

local function emit(event, ...)
	if ns.Bus then ns.Bus.Emit(event, ...) end
end

-- The thresholds of the monitor (the player's settings, SPEC-03 §2) and its hysteresis and dwell.
local function thresholds()
	local State = ns.ThreatState
	local w, d = 82, 91
	if State and State.Thresholds then w, d = State.Thresholds() end
	local D = State and State.DEFAULTS or { hysteresis = 3, dwell = 1 }
	return w, d, D.hysteresis, D.dwell
end

-- The level a percentage reaches with hysteresis from the shown level `level` (MON-10).
local function byThreshold(p, level, w, d, h)
	if p >= d or (level >= 3 and p >= d - h) then return 3 end
	if p >= w or (level >= 2 and p >= w - h) then return 2 end
	return 1
end

local function holds(rec)
	if rec.mode == "none" then return false end
	if rec.isTanking == true then return true end
	local g = rec.situation
	return type(g) == "number" and g >= 2
end

-- true when `rec` was read on this mob and is fresh at `now` (DAT-12); the floor is 1 s for the mobs of the rotation
-- and the monitor's 0.5 s for the monitored mob.
local function usable(rec, key, now, floor)
	if rec.mobKey ~= key or rec.stale == true then return false end
	local at = rec.observedAt
	if type(at) ~= "number" or at <= 0 then return false end
	local limit = floor
	local interval = rec.interval
	if type(interval) == "number" and 2 * interval > limit then limit = 2 * interval end
	return now - at <= limit + 1e-9
end

-- Which of recs[1 .. count] count for the mob being summarized: each is checked once a tick (reused, no table made).
local fresh = {}

-- The rows of the mob: its mode, holder, closest other and the player's row. Returns the reason of a mob in `none`.
local function summarize(entry, recs, count, now, floor, designated)
	local key = entry.key
	local best, noneReason = nil, nil
	local holder, selfRec = nil, nil
	local top, topPercent, topSituation = nil, nil, nil
	local tankOnList, anyRow, secretRows, onList = false, false, false, false
	for i = 1, count do
		local rec = recs[i]
		local counts = rec ~= nil and usable(rec, key, now, floor)
		fresh[i] = counts
		if counts then
			anyRow = true
			local mode, reason = rec.mode, rec.reason
			local present = not (mode == "none" and reason == "nil")
			if present then
				onList = true
				if reason == "secret" then secretRows = true end
				if mode == "values" then best = "values"
				elseif mode == "state" then if best ~= "values" then best = "state" end
				elseif not noneReason then noneReason = reason end
				if rec.role == "TANK" then tankOnList = true end
				if not holder and holds(rec) then holder = rec end
				if rec.unitToken == "player" then selfRec = rec end
			end
		end
	end
	-- the closest of the others, once the holder is known
	for i = 1, count do
		local rec = recs[i]
		if fresh[i] and rec ~= holder and rec.mode ~= "none" then
			local p = rec.mode == "values" and rec.scaledPercent or nil
			if type(p) == "number" then
				if topPercent == nil or p > topPercent then top, topPercent = rec, p end
			end
			local g = rec.situation
			if type(g) == "number" and (topSituation == nil or g > topSituation) then
				topSituation = g
				if topPercent == nil then top = rec end
			end
		end
	end
	entry.mode = best or "none"
	entry.holder, entry.selfRec, entry.top = holder, selfRec, top
	entry.topPercent, entry.topSituation = topPercent, topSituation
	entry.margin = topPercent and (100 - topPercent) or nil
	entry.tankOnList, entry.designated, entry.secretRows = tankOnList, designated, secretRows
	if best then return nil end
	-- no fresh row, or read rows with no watched unit on its list yet: a candidate (§1.7), never a missing API (#174)
	if not anyRow or not onList then return "pending" end
	return noneReason or "missing"
end

-- Is the mob on someone who should not have it: not a designated tank, or, with no tank at all, not the own pet
-- (M18.14).
local function loose(holder, tanks)
	if not holder then return false end
	if tanks then return holder.role ~= "TANK" end
	return holder.unitToken ~= "pet"
end

-- A tank holding the mob with room: another look of SAFE, for the views only (M18.14).
local function warded(entry)
	return entry.state == "SAFE" and entry.holder ~= nil and entry.holder.role == "TANK"
end

-- The state the mob should show, before the dwell: state, reason.
local function target(entry, w, d, h)
	local holder = entry.holder
	local tanks = entry.designated > 0
	local level = LEVEL[entry.state] or 0
	local noTank = tanks and not entry.tankOnList and holder == nil
	if entry.mode == "values" then
		if loose(holder, tanks) then return "DANGER", "aggro" end
		if holder and holder.situation == 2 then return "DANGER", "close" end
		local p = entry.topPercent
		local reached = type(p) == "number" and byThreshold(p, level, w, d, h) or 1
		if reached == 3 then return "DANGER", "close" end
		if noTank then return "WARNING", "no-tank" end
		if reached == 2 then return "WARNING", "near" end
		return "SAFE", holder == nil and "not-watched" or nil
	end
	-- state only: the game's situations, no thresholds (SPEC-03 §2.3)
	if loose(holder, tanks) then return "DANGER", "aggro" end
	local lead = holder and holder.leadSituation
	if holder and (holder.situation == 2 or (type(lead) == "number" and lead >= 2)) then return "DANGER", "close" end
	if noTank then return "WARNING", "no-tank" end
	if entry.topSituation == 1 or lead == 1 then return "WARNING", "near" end
	if holder == nil then return "SAFE", "not-watched" end
	if type(lead) ~= "number" then return "SAFE", "margin-unknown" end
	return "SAFE", nil
end

-- The player's own state on the mob with the rules of a non tank (SPEC-03 §2.2-§2.3); nil when not on its list.
local function selfTarget(entry, w, d, h)
	local rec = entry.selfRec
	if not rec then return nil end
	if rec.mode == "none" then return "UNKNOWN" end
	if holds(rec) then return "DANGER" end
	if rec.mode == "state" then
		local g = rec.situation
		if g == 1 then return "WARNING" end
		if g == 0 then return "SAFE" end
		return "UNKNOWN"
	end
	local p = rec.scaledPercent
	if type(p) ~= "number" then return "UNKNOWN" end
	local level = byThreshold(p, LEVEL[entry.selfState] or 0, w, d, h)
	return level == 3 and "DANGER" or (level == 2 and "WARNING" or "SAFE")
end

local function rises(old, new)
	if old == "UNKNOWN" then return new ~= "UNKNOWN" end
	if new == "UNKNOWN" then return false end
	return LEVEL[new] > LEVEL[old]
end

-- Brings the entry's state up to date from `recs[1..count]` at `now`. `unknown`: why the mob cannot be read now
-- (pending, no-token, stale, secret...), nil when its rows decide. `designated`: the watched units with the TANK role.
-- `floor`: the minimum freshness of a row (1 s, or 0.5 s for the monitored mob). Returns true when the shown state
-- changed. MOB_STATE_CHANGED only for a mob that is not the monitored one (entry.monitored).
function MobRisk.Evaluate(entry, recs, count, now, unknown, designated, floor)
	local w, d, h, dwell = thresholds()
	local why = summarize(entry, recs, count or 0, now, floor or 1, designated or 0)
	entry.why = unknown or why
	local new, reason
	if unknown then
		new, reason = "UNKNOWN", unknown
		entry.mode = "none"
	elseif why then
		new, reason = "UNKNOWN", why
	else
		new, reason = target(entry, w, d, h)
	end
	entry.selfState = selfTarget(entry, w, d, h)
	entry.selfTank = entry.selfRec ~= nil and entry.holder == entry.selfRec and entry.selfRec.role == "TANK"
	local old = entry.state
	if new == old then
		entry.reason = reason
		entry.ward = warded(entry)
		return false
	end
	if old ~= nil and not rises(old, new) and now - (entry.stateSince or 0) < dwell - 1e-9 then
		entry.ward = warded(entry)
		return false   -- a fall too soon: kept (MON-12); the next tick looks again
	end
	entry.state, entry.reason, entry.stateSince = new, reason, now
	entry.ward = warded(entry)
	if not entry.monitored then
		MobRisk.changes = MobRisk.changes + 1
		emit("MOB_STATE_CHANGED", entry.key, old, new, reason)
	end
	return true
end

-- The mob leaves the list: MOB_STATE_CHANGED(key, old, nil) for a mob other than the monitored one, and no state.
function MobRisk.Leave(entry)
	local old = entry.state
	entry.state, entry.reason, entry.stateSince, entry.selfState, entry.ward = nil, nil, 0, nil, false
	entry.selfTank = false
	if old ~= nil and not entry.monitored then
		MobRisk.changes = MobRisk.changes + 1
		emit("MOB_STATE_CHANGED", entry.key, old, nil, nil)
	end
end

---------------------------------------------------------------------------------------------------------------------
-- Time-to-pull per mob (SPEC-07 §8, M11.2)
---------------------------------------------------------------------------------------------------------------------
-- Empties the pull*, net* and hot fields of an entry.
function MobRisk.ClearPull(entry)
	entry.pullIn, entry.pullReason, entry.pullUnit, entry.pullTrend, entry.pullConfidence = nil, nil, nil, nil, nil
	entry.pullSamples, entry.pullSpan, entry.pullAt, entry.pullFromMonitor = 0, 0, nil, false
	entry.netTps, entry.netConfidence, entry.netSamples, entry.netReason = nil, nil, 0, nil
	entry.hot, entry.hotAhead, entry.hotP = false, nil, nil
end

-- The reason of the mob itself, before its units (§8.3): the UNKNOWN reason, state-only, no-holder; nil when its rows
-- in values and its holder let the followed units decide. Also the reason of the net threat for such a mob.
local function mobReason(entry)
	if entry.state == "UNKNOWN" or entry.mode == "none" then
		local why = entry.why
		if why == nil and entry.state == "UNKNOWN" then why = entry.reason end
		return why or "missing", why or "missing"
	end
	if entry.mode == "state" then return "state-only", entry.secretRows and "secret" or "state-only" end
	if entry.holder == nil then return "no-holder", "no-holder" end
	return nil, nil
end

local fit = {}           -- the sums of one ring (reused)
local fits = { {}, {} }  -- and of each ring of a mob of the rotation, fitted once per read (FOLLOW is at most 2)

-- The net threat of the ring `r` from its sums `fit`, or its reason.
local function writeNet(entry, r, fit)
	local net = fit.net
	entry.netSamples = fit.netN or 0
	if net ~= nil then
		entry.netTps, entry.netConfidence, entry.netReason = net / MobRisk.NET_SCALE, fit.netConfidence, nil
		return
	end
	entry.netTps, entry.netConfidence = nil, nil
	entry.netReason = (r.count > 0 and not r.hasD[r.head]) and "missing" or "insufficient"
end

-- MobRisk.Pull(entry, rings, nRings, now, readAt, w, hotAhead): the time to pull of a mob of the rotation from the
-- rings of its followed units (§8.3), its net threat (§8.6) and whether it is hot (§8.4). `readAt`: the observedAt of
-- the mob's last read (a unit's newest sample counts only when it is from that read); `w`: the WARNING threshold;
-- `hotAhead`: HOT_AHEAD seconds. Call after Evaluate, on each read of the mob. Allocation-free.
function MobRisk.Pull(entry, rings, nRings, now, readAt, w, hotAhead)
	local why, netWhy = mobReason(entry)
	entry.pullAt, entry.pullFromMonitor = entry.observedAt, false
	if why then
		MobRisk.ClearPull(entry)
		entry.pullReason, entry.netReason, entry.pullAt = why, netWhy, entry.observedAt
		return
	end
	local holderKey = entry.holder.unitKey
	local best, bestRing = nil, nil
	local reason, reasonRank = nil, PULL_OTHER + 1
	local close, closeP = nil, nil
	local ahead, hotP, hot = nil, nil, false
	local followed = 0
	local bestFit, closeFit = nil, nil
	for k = 1, nRings do
		local r = rings[k]
		if r.unitKey then
			followed = followed + 1
			-- a ring counts when its newest sample is from this read, on this holder: only those are fitted
			local current = r.count > 0 and r.holderKey == holderKey and r.t[r.head] >= readAt - 1e-9
			if not current then
				if PULL_RANK.insufficient < reasonRank then reason, reasonRank = "insufficient", PULL_RANK.insufficient end
			else
				local fit = ThreatCalc_MobFit(r, now, fits[k])
				local p = fit.p
				if closeP == nil or p > closeP then close, closeP, closeFit = r, p, fit end
				local t, tWhy = Calc().Overtake(p, fit.trend, fit.confidence)
				if t then
					if best == nil or t < best then
						best, bestRing, bestFit = t, r, fit
					end
					hot = true
					if ahead == nil or t < ahead then ahead = t end
				else
					local rank = PULL_RANK[tWhy] or PULL_OTHER
					if rank < reasonRank then reason, reasonRank = tWhy, rank end
				end
				if p >= w then hot = true end
				local rough = fit.rough
				if rough ~= nil and rough > 1e-6 and p < 100 then
					local est = (100 - p) / rough
					if est <= hotAhead then
						hot = true
						if ahead == nil or est < ahead then ahead = est end
					end
				end
				if hotP == nil or p > hotP then hotP = p end
			end
		end
	end
	entry.hot, entry.hotAhead, entry.hotP = hot, hot and ahead or nil, hot and hotP or nil
	if followed == 0 then
		MobRisk.ClearPull(entry)
		entry.pullReason, entry.netReason, entry.pullAt = "alone", "insufficient", entry.observedAt
		return
	end
	local r, fit = bestRing or close, bestFit or closeFit
	if best then
		entry.pullIn, entry.pullReason = best, nil
		entry.pullTrend, entry.pullConfidence, entry.pullSamples, entry.pullSpan = fit.trend, fit.confidence, fit.n, fit.span
	else
		entry.pullIn, entry.pullReason = nil, reason or "insufficient"
		entry.pullTrend, entry.pullConfidence, entry.pullSamples, entry.pullSpan = nil, nil, 0, 0
	end
	if r then
		entry.pullUnit = r.row or nil
		if not best then
			entry.pullTrend, entry.pullConfidence, entry.pullSamples, entry.pullSpan = fit.trend, fit.trend and fit.confidence or nil, fit.n, fit.span
		end
		writeNet(entry, r, fit)
	else
		entry.pullUnit = nil
		entry.netTps, entry.netConfidence, entry.netSamples, entry.netReason = nil, nil, 0, "insufficient"
	end
end

-- MobRisk.PullFromMonitor(entry, rows, count, rings, nRings, now, designated): the monitored mob (§8.5): its time is the
-- monitor's (the shortest overtakeIn of the rows of Data/ThreatModel.lua that do not hold it and are not designated
-- tanks), never computed again; its net threat comes from its own rings, fed from the monitor's records.
function MobRisk.PullFromMonitor(entry, rows, count, rings, nRings, now, designated)
	local why, netWhy = mobReason(entry)
	if why then
		MobRisk.ClearPull(entry)
		entry.pullReason, entry.netReason, entry.pullFromMonitor = why, netWhy, true
		return
	end
	local best, bestRow, reason, reasonRank, candidates = nil, nil, nil, PULL_OTHER + 1, 0
	local close, closeP = nil, nil
	for i = 1, count do
		local row = rows[i]
		local rec = row and row.record
		if rec and row.present and not row.isHolder and not (designated > 0 and rec.role == "TANK") then
			candidates = candidates + 1
			local t = row.overtakeIn
			if t then
				if best == nil or t < best then best, bestRow = t, row end
			else
				local rank = PULL_RANK[row.overtakeReason] or PULL_OTHER
				if rank < reasonRank then reason, reasonRank = row.overtakeReason, rank end
			end
			local p = rec.mode == "values" and not row.stale and rec.scaledPercent or nil
			if type(p) == "number" and (closeP == nil or p > closeP) then close, closeP = row, p end
		end
	end
	entry.hot, entry.hotAhead, entry.hotP, entry.pullFromMonitor = false, nil, nil, true
	if candidates == 0 then
		MobRisk.ClearPull(entry)
		entry.pullReason, entry.netReason, entry.pullFromMonitor = "alone", "insufficient", true
		return
	end
	local row = bestRow or close
	entry.pullIn, entry.pullReason = best, best == nil and (reason or "insufficient") or nil
	entry.pullUnit = row and row.record or nil
	entry.pullTrend = row and row.trend or nil
	entry.pullConfidence = row and row.trend and row.trendConfidence or nil
	entry.pullSamples, entry.pullSpan = row and row.trendSamples or 0, nil
	entry.pullAt = row and row.record.observedAt or entry.observedAt
	-- the net threat: the ring of that unit, when one follows it
	local unitKey = row and row.record.unitKey
	for k = 1, nRings do
		local r = rings[k]
		if r.unitKey and r.unitKey == unitKey and r.count > 0 and r.holderKey == entry.holder.unitKey then
			ThreatCalc_MobFit(r, now, fit)
			writeNet(entry, r, fit)
			return
		end
	end
	entry.netTps, entry.netConfidence, entry.netSamples, entry.netReason = nil, nil, 0, "insufficient"
end

-- The rank of a reason in REASON_ORDER (1 first), after them every other reason.
function MobRisk.ReasonRank(reason) return REASON_RANK[reason] or OTHER_RANK end

-- true when mob `a` comes before mob `b` in the Dungeon Focus (SPEC-07 §2.1): the state (UNKNOWN last), the reason,
-- the smaller margin (values) or the higher situation of the closest (state), the player's own state, then the order of
-- discovery (entry.n), never the name. With the `timetopull` switch (SPEC-07 §8.8) the margin is compared in whole
-- points, as shown, and on a tie a mob with a time to pull comes first, the shortest.
function MobRisk.Before(a, b)
	local ra, rb = ORDER_RANK[a.state] or 0, ORDER_RANK[b.state] or 0
	if ra ~= rb then return ra > rb end
	local qa, qb = REASON_RANK[a.reason] or OTHER_RANK, REASON_RANK[b.reason] or OTHER_RANK
	if qa ~= qb then return qa < qb end
	local ttp = MobRisk.TimeToPullOn()
	local ma, mb = a.margin, b.margin
	if ma ~= nil and mb ~= nil then
		if ttp then ma, mb = floor(ma + 0.5), floor(mb + 0.5) end
		if ma ~= mb then return ma < mb end
	elseif ma ~= nil or mb ~= nil then
		return ma ~= nil
	else
		local ga, gb = a.topSituation or -1, b.topSituation or -1
		if ga ~= gb then return ga > gb end
	end
	if ttp then
		local pa, pb = a.pullIn, b.pullIn
		if pa ~= pb then
			if pa == nil then return false end
			if pb == nil then return true end
			return pa < pb
		end
	end
	local sa, sb = ORDER_RANK[a.selfState] or -1, ORDER_RANK[b.selfState] or -1
	if sa ~= sb then return sa > sb end
	return (a.n or 0) < (b.n or 0)
end

-- Sorts list[1..count] in place in the order of §2.1 (an insertion sort: stable and allocation-free). Returns list.
function MobRisk.Order(list, count)
	local Before = MobRisk.Before
	for i = 2, count do
		local item = list[i]
		local j = i - 1
		while j >= 1 and Before(item, list[j]) do
			list[j + 1] = list[j]
			j = j - 1
		end
		list[j + 1] = item
	end
	return list
end

if ns.addon then ns.addon.MobRisk = MobRisk end
