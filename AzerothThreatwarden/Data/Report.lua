-- Report: the combat report of a recorded session (SPEC-05 §3; REC-10, REC-11; ADR 0003, 0016). Lua 5.1, no game API
-- (the next frame through Core/Scheduler.lua) and nothing saved but the summary `sum` of Data/Storage.lua. Behind the
-- `reports` switch (ADR 0014). Threatwarden's own.
--
-- Everything comes from the rows and the events of the session only, so the same data give the same report. A metric
-- that cannot be said is not invented: it is "na" (Not available: the client never gave it in this session),
-- "insufficient" (under MIN_ROWS useful rows or under 1 s of known state) or "unknown" (a name or a mob not readable),
-- with a reason code. With unknown time the counts and times of a unit are lower bounds (category estimated). A
-- report never says why something happened: at most "+N points in the 3 s before" an aggro loss (calculated).
--
--   Report.Compute(session, decoded, step, hooks)  the report table (one pass; `step` is called once per row and
--                                           event) and the pass's accumulator; `hooks` as Walk's, and hooks.rows = true
--                                           keeps each unit's rows without a number too (unit.others, M10.2)
--   Report.Build(id, done)                  Storage.Decode, then Compute in slices of SLICE rows or events per frame;
--                                           done(report) or done(nil, "off" / "unknown" / "recording" / "damaged" /
--                                           "error"); the last report is kept in memory; with the switch `aggrolost`
--                                           the report carries report.aggroLost (Data/AggroLoss.lua, SPEC-05 §11.10),
--                                           with the switch `rolesignals` report.drops (Data/ThreatDrop.lua, SPEC-04
--                                           §8.7: the threat drops of the recorded rows, calculated)
--   Report.Summary(session)                 `sum` (SPEC-02 §4.1) for the list, nil while the switch is off;
--   Report.SummaryTask(session)             the same as a coroutine that yields between frames (M8.6)
--   Report.Slicer(session, slice)           how a build is cut into frames (ARC-07): step, pause, edge
--   Report.Walk(session, decoded, step, hooks)  the pass over the events alone (periods, states, holders, crossings),
--                                           with optional hooks, so that Data/Timeline.lua (M5.2) uses the same
--                                           functions: hooks.state(u, m, state, from, to), hooks.hold(u, m, from, to),
--                                           hooks.cross(u, m, t, state, event), hooks.watch(m, from, to),
--                                           hooks.holder(u, m, t, event) where the report counts an A (M6.2),
--                                           hooks.event(event) for every event (M12.2); Compute also calls
--                                           hooks.row(d, i, u) for every row of a known unit as it walks them (M12.2)
--   Report.Intervals, Report.Prevailing(acc) the interval helpers and the prevailing reason, shared with the timeline
--   Report.Shared                           the cells, the samples, the outcome and the order of the units, shared with the
--                                           timeline, Data/AggroLoss.lua, Data/Metrics.lua and Data/Export.lua (M18.10)
--   Report.CellText(report, cell) ...       the words of the report, for the Reports tab (M4.5)
--
-- A cell is { key, category, status ("ok", "na", "insufficient", "unknown"), value, reason, lower, unknownTime
-- (tenths), basis ("thresholds", "game", "mixed"), truncated }. report.rows holds the cells of the session,
-- report.units one entry per unit with its cells in `cells`. Times are tenths of a second from the start.
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local Report = {}
ns.Report, ns.modules.Report = Report, Report

local Session, Storage, Scheduler = ns.Session, ns.Storage, ns.Scheduler
local type, pairs, ipairs, tostring, floor, max, min, sort = type, pairs, ipairs, tostring, math.floor, math.max, math.min, table.sort
local concat = table.concat

Report.SLICE = 2500                 -- rows or events per frame (§3.4)
Report.AT_ONCE = 500                -- rows and events a build takes in the caller's frame; more take their own (M8.6)
Report.MIN_ROWS = 3                 -- useful readings below which a unit metric is "Insufficient data" (REC-10)
Report.MIN_KNOWN = 10               -- tenths of known state below which a state metric is "Insufficient data"
Report.POINTS_WINDOW = 30           -- tenths before an aggro loss for "+N points in the 3 s before"
Report.DEATH_WINDOW = 30            -- tenths: two death events of one unit this close are one death
Report.SESSION_ROWS = { "duration", "mob", "tanks", "tankChanges", "aggroLosses", "quality", "deaths", "alerts" }
Report.UNIT_CELLS = { "warningCross", "dangerCross", "warningTime", "dangerTime", "maxPct", "aggro", "quality" }

local LEVEL = { S = 1, W = 2, D = 3 }
local WORST = { U = 1, S = 2, W = 3, D = 4 }
-- Codes of the rows without a readable value (SPEC-02 §4.2) and of the reasons of M (SPEC-02 §4.3).
local ROW_REASON = Session.REASON_WORD
local ROW_REASON_ORDER = { "S", "E", "M", "U", "X", "T" }
local MODE_REASON = Session.REASON_WORD
local STATE_ONLY = Session.STATE_ONLY
local ALERT_NAME = Session.ALERT_NAME
Report.ALERT_ORDER = { "warning", "danger", "aggro", "margin", "lost", "pet", "other" }

local cache = { s = nil, report = nil }

local function on()
	local F = ns.Features
	local G = ns.ReportGates
	return F ~= nil and F.On("reports") and (G == nil or G.On("reports"))
end

local function noop() end

---------------------------------------------------------------------------------------------------------------------
-- Intervals (tenths): lists of { from, to }
---------------------------------------------------------------------------------------------------------------------
local function add(list, from, to)
	if to > from then list[#list + 1] = { from, to } end
end

local function merge(list)
	sort(list, function(a, b) return a[1] < b[1] end)
	local out = {}
	for _, i in ipairs(list) do
		local last = out[#out]
		if last and i[1] <= last[2] then
			if i[2] > last[2] then last[2] = i[2] end
		else
			out[#out + 1] = { i[1], i[2] }
		end
	end
	return out
end

-- `step` (may be nil) is called once per interval looked at.
local function intersect(a, b, step)
	local out, i, j = {}, 1, 1
	while i <= #a and j <= #b do
		local from, to = max(a[i][1], b[j][1]), min(a[i][2], b[j][2])
		add(out, from, to)
		if a[i][2] < b[j][2] then i = i + 1 else j = j + 1 end
		if step then step() end
	end
	return out
end

local function length(list)
	local total = 0
	for _, i in ipairs(list) do total = total + i[2] - i[1] end
	return total
end

---------------------------------------------------------------------------------------------------------------------
-- The pass over the events
---------------------------------------------------------------------------------------------------------------------
local function newUnit(index, entry)
	return {
		index = index, name = entry.name, class = entry.class, role = entry.role, token = entry.token,
		me = entry.me == true, pet = entry.pet == true,
		numbered = {},              -- indexes of the rows with a number
		others = {},                -- indexes of the rows without one, only with hooks.rows (M10.2)
		stateRows = 0, unknownRows = 0, max = nil, maxAt = nil, maxMob = nil,
		inList = {}, unknownState = {}, warning = {}, danger = {}, safe = {},
		warningCross = 0, dangerCross = 0, aggro = 0, game = false, thresholds = false, worst = nil,
	}
end

-- The walk over the events keeps its state in one table, `w`: acc and its units, mobs and hooks; inFight, mode and
-- curMob (the monitored mob, 0 for none); fightFrom, monFrom, noneFrom (when the open periods began); open (unit * 100
-- + mob -> { u, m, state, from }), holders (mob -> { u, from }), lastKnown (unit * 100 + mob -> the level of the last
-- known state).
local function closeState(w, key, t)
	local o = w.open[key]
	if not o then return end
	w.open[key] = nil
	local u, state, from = w.units[o.u], o.state, o.from
	if t <= from then return end
	add(u.inList, from, t)
	add(state == "W" and u.warning or state == "D" and u.danger or state == "S" and u.safe or u.unknownState, from, t)
	if w.hooks.state then w.hooks.state(o.u, o.m, state, from, t) end
end

local function closeHolder(w, m, t)
	local h = w.holders[m]
	if not h then return end
	w.holders[m] = nil
	if t > h.from then
		local held = w.acc.held
		held[h.u] = (held[h.u] or 0) + t - h.from
		if w.hooks.hold then w.hooks.hold(h.u, m, h.from, t) end
	end
end

-- The monitored mob stops being watched (combat ends or another mob): what rested on it ends.
local function endWatch(w, t)
	local curMob, monFrom = w.curMob, w.monFrom
	for key, o in pairs(w.open) do
		if o.m == curMob or not w.inFight then closeState(w, key, t) end
	end
	closeHolder(w, curMob, t)
	if monFrom then
		if w.hooks.watch and t > monFrom then w.hooks.watch(curMob, monFrom, t) end
		local mob, acc = w.mobs[curMob], w.acc
		if mob then mob.monitored = mob.monitored + t - monFrom end
		acc.monitored = acc.monitored + t - monFrom
		w.monFrom = nil
	end
end

local function endFight(w, t)
	if not w.inFight then return end
	for key in pairs(w.open) do closeState(w, key, t) end
	for m in pairs(w.holders) do closeHolder(w, m, t) end
	endWatch(w, t)
	if w.noneFrom then add(w.acc.none, w.noneFrom, t) w.noneFrom = nil end
	add(w.acc.combat, w.fightFrom, t)
	w.inFight = false
end

-- An `S` of a known unit: the crossing, if it is one, and the interval of the state it opens.
local function stateEvent(w, e)
	local t, m, u, new, old = e.t, e.m, e.u, e.a, e.b
	local unit, key, level = w.units[u], u * 100 + m, LEVEL[new]
	if level then w.acc.readableState = true end
	if w.inFight then
		if unit.me and WORST[new] and (not unit.worst or WORST[new] > WORST[unit.worst]) then unit.worst = new end
		local before = w.lastKnown[key] or 0
		if level then
			-- after an unknown state, against the last known one
			if level >= LEVEL.W and level > (old == "U" and before or LEVEL[old] or 0) then
				if new == "W" then unit.warningCross = unit.warningCross + 1
				else unit.dangerCross = unit.dangerCross + 1 end
				if w.hooks.cross then w.hooks.cross(u, m, t, new, e) end
			end
			if w.mode == "s" then unit.game = true elseif w.mode == "v" then unit.thresholds = true end
		end
		w.lastKnown[key] = level or new == "U" and (LEVEL[old] or before) or 0
	end
	closeState(w, key, t)
	if w.inFight and m > 0 and m == w.curMob and new ~= "-" then w.open[key] = { u = u, m = m, state = new, from = t } end
end

-- An `A` in combat: who holds the mob, a change between tanks or an aggro loss.
local function holderEvent(w, e)
	local t, m, u, v = e.t, e.m, e.u, e.v
	local acc, units = w.acc, w.units
	closeHolder(w, m, t)
	if not units[u] then return end
	if m == w.curMob then w.holders[m] = { u = u, from = t } end
	if w.hooks.holder then w.hooks.holder(u, m, t, e) end
	if not acc.heldOrder[u] then
		acc.heldOrder[u] = true
		acc.holderList[#acc.holderList + 1] = u
	end
	if e.a == "1" and e.b == "1" and units[v] then
		acc.changes[#acc.changes + 1] = { t = t, mob = m, from = v, to = u }
	elseif e.a == "0" then
		units[u].aggro = units[u].aggro + 1
		acc.losses[#acc.losses + 1] = { t = t, mob = m, to = u, from = units[v] and v or nil }
	end
end

-- Walks the events: combat periods, mob periods, mode, gaps, states, holders, crossings, deaths, alerts, encounters.
local function walkEvents(d, acc, step)
	local units, mobs, hooks = acc.units, acc.mobs, acc.hooks or {}
	local w = { acc = acc, units = units, mobs = mobs, hooks = hooks, inFight = false, curMob = 0, open = {}, holders = {},
		lastKnown = {} }
	local deathAt, alerts = {}, acc.alerts
	for _, e in ipairs(d.events) do
		local t, k, m, u, a = e.t, e.k, e.m, e.u, e.a
		if k == "C" then
			if not w.inFight then
				w.inFight, w.fightFrom, w.lastKnown = true, t, {}
				acc.pulls = acc.pulls + 1
				if w.curMob > 0 then w.monFrom = t end
				if w.mode == "n" then w.noneFrom = t end
			end
		elseif k == "c" then
			endFight(w, t)
		elseif k == "T" then
			if m ~= w.curMob then
				if w.inFight then endWatch(w, t) end
				w.curMob, w.lastKnown = m, {}
				if w.inFight and m > 0 then w.monFrom = t end
			end
			if m > 0 and mobs[m] and not mobs[m].first then mobs[m].first = t end
		elseif k == "M" then
			if w.inFight then
				if w.noneFrom then add(acc.none, w.noneFrom, t) end
				w.noneFrom = a == "n" and t or nil
			end
			w.mode = a
			if a == "n" and MODE_REASON[e.b] then acc.modeReason = MODE_REASON[e.b] end
			if a == "v" then acc.valuesMode = true elseif a == "s" then acc.stateMode = true end
		elseif k == "G" then
			if e.n > 0 then add(acc.gaps, max(t - e.n, 0), t) end
		elseif k == "S" and units[u] then
			stateEvent(w, e)
		elseif k == "A" then
			if w.inFight and m > 0 then holderEvent(w, e) end
		elseif k == "D" then
			local key = u > 0 and ("u" .. u) or ("m" .. m)
			if (u > 0 and units[u]) or (u == 0 and mobs[m]) then
				if not deathAt[key] or t - deathAt[key] > Report.DEATH_WINDOW then
					acc.deaths[#acc.deaths + 1] = { t = t, unit = u > 0 and u or nil, mob = u == 0 and m or nil }
				end
				deathAt[key] = t
			end
		elseif k == "L" then
			local kind = ALERT_NAME[a] or "other"
			alerts.count = alerts.count + 1
			alerts.kinds[kind] = (alerts.kinds[kind] or 0) + 1
			if e.c == "1" then alerts.muted = alerts.muted + 1 end
		elseif k == "N" then
			if a == "s" then acc.encounter = "started"
			elseif a == "e" then
				acc.encounter = (e.b == "1" and "success") or (e.b == "0" and "failed") or "ended"
			end
		elseif k == "Z" then
			if a == "e" then acc.eventsCut = true end
		end
		if hooks.event then hooks.event(e) end
		step()
	end
	endFight(w, acc.last)           -- an interrupted session: the open period ends at the last record
end

local function walkRows(d, acc, step)
	local units, mobs = acc.units, acc.mobs
	local NUMBERED = Session.NUMBERED
	local keep = acc.hooks ~= nil and acc.hooks.rows == true
	local rowHook = acc.hooks ~= nil and acc.hooks.row or nil
	for i = 1, d.n do
		local unit, mob = units[d.u[i]], mobs[d.m[i]]
		local code = d.s[i]
		if mob then mob.rows = mob.rows + 1 end
		if unit and rowHook then rowHook(d, i, d.u[i]) end
		if unit then
			if NUMBERED[code] then
				unit.numbered[#unit.numbered + 1] = i
				acc.readableValue = true
				local p = d.p[i]
				if not unit.max or p > unit.max then unit.max, unit.maxAt, unit.maxMob = p, d.t[i], d.m[i] end
			else
				if keep then unit.others[#unit.others + 1] = i end
				if STATE_ONLY[code] then
					unit.stateRows = unit.stateRows + 1
					acc.readableState = true
				elseif ROW_REASON[code] then
					unit.unknownRows = unit.unknownRows + 1
					acc.reasons[code] = (acc.reasons[code] or 0) + 1
				end
			end
		end
		step()
	end
end

-- "+N points in the 3 s before": the unit's numbered rows on that mob in the window, at least two, and N > 0.
local function pointsBefore(d, unit, loss)
	local rows = unit.numbered
	local lo, hi = 1, #rows
	while lo <= hi do                          -- the last row not after the loss
		local mid = floor((lo + hi) / 2)
		if d.t[rows[mid]] <= loss.t then lo = mid + 1 else hi = mid - 1 end
	end
	local newest, oldest, count
	count = 0
	for i = hi, 1, -1 do
		local row = rows[i]
		if d.t[row] < loss.t - Report.POINTS_WINDOW then break end
		if d.m[row] == loss.mob then
			newest = newest or d.p[row]
			oldest = d.p[row]
			count = count + 1
		end
	end
	if count < 2 then return nil end
	local points = floor((newest - oldest) / 10 + 0.5)
	if points <= 0 then return nil end
	return points
end

---------------------------------------------------------------------------------------------------------------------
-- The cells
---------------------------------------------------------------------------------------------------------------------
local function cell(key, category, value, extra)
	local out = { key = key, category = category, status = "ok", value = value }
	if extra then for k, v in pairs(extra) do out[k] = v end end
	return out
end

local function missing(key, status, reason, extra)
	local out = { key = key, category = "unknown", status = status, reason = reason }
	if extra then for k, v in pairs(extra) do out[k] = v end end
	return out
end

local function percent(part, total) return floor(part * 100 / total + 0.5) end

local function quality(v, s, x, reason)
	local total = v + s + x
	if total <= 0 then return missing("quality", "insufficient", "no-ticks") end
	return cell("quality", "calculated", { values = percent(v, total), state = percent(s, total),
		unknown = percent(x, total), ticks = total }, { reason = x > 0 and reason or nil })
end

local function prevailing(acc)
	local best, count = nil, 0
	for _, code in ipairs(ROW_REASON_ORDER) do
		local n = acc.reasons[code]
		if n and n > count then best, count = ROW_REASON[code], n end
	end
	return best or acc.modeReason or "other"
end

local function tick(list, i)
	local v = type(list) == "table" and list[i]
	if type(v) == "number" and v == v and v >= 0 then return v end
	return 0
end

-- The samples of the units `first` to `last` of `s` together: with a value, with a state only, unknown.
local function samples(s, first, last)
	local q = type(s.q) == "table" and s.q or {}
	local v, st, x = 0, 0, 0
	for i = first, last do v, st, x = v + tick(q.v, i), st + tick(q.s, i), x + tick(q.x, i) end
	return v, st, x
end

local function unitCells(s, d, acc, unit, readable)
	local qv, qs, qx = samples(s, unit.index, unit.index)
	local cells = {}
	unit.cells = cells
	cells.quality = quality(qv, qs, qx, acc.reason)

	local gaps = {}
	for _, i in ipairs(acc.none) do gaps[#gaps + 1] = { i[1], i[2] } end
	for _, i in ipairs(acc.gaps) do gaps[#gaps + 1] = { i[1], i[2] } end
	local unknown = intersect(merge(unit.inList), merge(gaps))
	for _, i in ipairs(unit.unknownState) do unknown[#unknown + 1] = { i[1], i[2] } end
	local unknownTime = length(merge(unknown))
	local known = length(unit.warning) + length(unit.danger) + length(unit.safe)
	local partial = unknownTime > 0 or unit.unknownRows > 0
	unit.unknownTime, unit.partial = unknownTime, partial

	local useful = #unit.numbered + max(qs, unit.stateRows)
	unit.status = "ok"
	if not readable then
		unit.status, unit.reason = "na", acc.reason
	elseif useful < Report.MIN_ROWS then
		unit.status, unit.reason = "insufficient", "few-rows"
	end
	if unit.status ~= "ok" then
		for _, key in ipairs(Report.UNIT_CELLS) do
			if key ~= "quality" or unit.status == "insufficient" then cells[key] = missing(key, unit.status, unit.reason) end
		end
		return
	end

	local basis = (unit.game and unit.thresholds and "mixed") or (unit.game and "game")
		or (unit.thresholds and "thresholds") or nil
	local category = partial and "estimated" or "calculated"
	local function stateCell(key, value, isTime)
		if known < Report.MIN_KNOWN then return missing(key, "insufficient", "little-known") end
		return cell(key, category, value, { lower = partial or nil,
			unknownTime = isTime and unknownTime > 0 and unknownTime or nil, basis = basis })
	end
	cells.warningCross = stateCell("warningCross", unit.warningCross, false)
	cells.dangerCross = stateCell("dangerCross", unit.dangerCross, false)
	cells.warningTime = stateCell("warningTime", length(unit.warning), true)
	cells.dangerTime = stateCell("dangerTime", length(unit.danger), true)
	if not acc.readableValue then
		cells.maxPct = missing("maxPct", "na", acc.readableState and "state-only" or acc.reason)
	elseif #unit.numbered < Report.MIN_ROWS then
		cells.maxPct = missing("maxPct", "insufficient", "few-values")
	else
		-- the top of the column (3843) is at least 384.3 % (SPEC-06 §1.4, ADR 0003, #178)
		local cap = unit.max >= Session.MAX_N
		cells.maxPct = cell("maxPct", cap and "estimated" or "detected",
			{ pct = unit.max / 10, t = unit.maxAt, mob = unit.maxMob },
			{ truncated = s.trunc and true or nil, lower = cap or nil, lowerBy = cap and { cap = true } or nil })
	end
	cells.aggro = cell("aggro", partial and "estimated" or "detected", unit.aggro, { lower = partial or nil })
	if s.trunc then cells.quality.truncated = true end
end

local function mainMob(acc, readable)
	local best
	for _, mob in ipairs(acc.mobs) do
		-- most rows (with nothing readable: most monitored time); the first monitored wins a tie
		local score = readable and mob.rows or mob.monitored
		if not best or score > (readable and best.rows or best.monitored) then best = mob end
	end
	return best
end

local function newAcc(s, d)
	local units, mobs = {}, {}
	for i, entry in ipairs(s.units) do units[i] = newUnit(i, entry) end
	for i, entry in ipairs(s.mobs) do
		mobs[i] = { index = i, name = entry.name, class = entry.class, rows = 0, monitored = 0 }
	end
	local last = type(s.dur) == "number" and s.dur or 0
	if d.n > 0 then last = max(last, d.t[d.n]) end
	if d.ne > 0 then last = max(last, d.events[d.ne].t) end
	local acc = {
		units = units, mobs = mobs, last = last, pulls = 0, monitored = 0, combat = {}, none = {}, gaps = {},
		held = {}, heldOrder = {}, holderList = {}, changes = {}, losses = {}, deaths = {}, reasons = {},
		alerts = { count = 0, muted = 0, kinds = {} },
	}
	return acc
end

-- What the readable rows say of a session, "values", "state" or "none"; "mixed" with both, or when the readable mode
-- changes during combat (SPEC-05 §4.6). `modes` bands { from, to, mode }, `combat` periods, both in order of time and
-- not overlapping. A `none` band before the first readable one is the monitor's first tenth before its first read (the
-- recorder opens with the mode in force): it does not make a session mixed.
local function outcome(modes, combat, hasNum, hasState)
	if hasNum and hasState then return "mixed" end
	if not hasNum and not hasState then return "none" end
	local only, seen, j = hasNum and "values" or "state", false, 1
	for _, band in ipairs(modes) do
		while combat[j] and combat[j][2] <= band[1] do j = j + 1 end
		if combat[j] and band[2] > combat[j][1] then
			if band[3] == only then seen = true
			elseif seen or band[3] ~= "none" then return "mixed" end
		end
	end
	return only
end

-- Sorts `units`: the player first, then the designated tanks, then the others; in each by `score`, the highest first
-- (nil: not at all), then by index.
local function inOrder(units, score)
	local function rank(u) return (u.me and 1) or (u.role == "TANK" and 2) or 3 end
	sort(units, function(a, b)
		if rank(a) ~= rank(b) then return rank(a) < rank(b) end
		if score and score(a) ~= score(b) then return score(a) > score(b) end
		return a.index < b.index
	end)
	return units
end

Report.Intervals = { add = add, merge = merge, intersect = intersect, length = length }
-- What the other calculations over a session (Data/AggroLoss.lua, Timeline.lua, Metrics.lua, Export.lua) do as the
-- report does.
Report.Shared = { cell = cell, missing = missing, percent = percent, samples = samples, outcome = outcome,
	inOrder = inOrder }
Report.Prevailing = prevailing

-- The pass over the events of `s` alone, with the hooks of the timeline (see the head of the file): the periods
-- (acc.combat, acc.none, acc.gaps), the states, the holders and the crossings by the report's own rules.
function Report.Walk(s, d, step, hooks)
	local acc = newAcc(s, d)
	acc.hooks = hooks
	walkEvents(d, acc, step or noop)
	return acc
end

-- Who held the monitored mob, the longest first.
local function heldBy(acc)
	local tanks = {}
	for _, u in ipairs(acc.holderList) do
		local unit = acc.units[u]
		tanks[#tanks + 1] = { unit = u, held = acc.held[u] or 0, designated = unit.role == "TANK",
			lower = unit.partial or nil }
	end
	sort(tanks, function(a, b)
		if a.held ~= b.held then return a.held > b.held end
		return a.unit < b.unit
	end)
	return tanks
end

-- The cells of the session, in the order of Report.SESSION_ROWS. `sq` is the quality cell of all the samples.
local function sessionRows(s, acc, mob, readable, sq)
	local rows = {}
	local function row(c) rows[#rows + 1] = c rows[c.key] = c end
	-- the metrics of the threat: Not available with nothing readable
	local function threatRow(key, value, extra)
		row(readable and cell(key, "detected", value, extra) or missing(key, "na", acc.reason))
	end

	-- Duration: a fight of 0 in an interrupted session is unknown, never invented.
	local interrupted = s.state == "interrupted"
	local fight = type(s.fight) == "number" and s.fight or 0
	row(cell("duration", "detected", { dur = acc.last, fight = (not (interrupted and fight == 0)) and fight or nil,
		pulls = acc.pulls }, { lower = interrupted or nil }))

	if not mob then
		row(missing("mob", "unknown", "no-mob"))
	else
		local c = cell("mob", "detected", { index = mob.index, name = mob.name, class = mob.class,
			others = #acc.mobs - 1, encounter = acc.encounter })
		if mob.name == nil then c.status, c.category, c.reason = "unknown", "unknown", "name" end
		row(c)
	end

	threatRow("tanks", heldBy(acc), { timeCategory = "calculated" })
	threatRow("tankChanges", acc.changes)
	threatRow("aggroLosses", acc.losses)
	if sq.status == "ok" then
		local value = sq.value
		value.noneTime = length(merge(acc.none))
		value.noMobTime = max(length(acc.combat) - acc.monitored, 0)
		value.gapTime = length(merge(acc.gaps))
		sq.truncated = s.trunc and true or nil
	end
	row(sq)
	row(cell("deaths", "detected", acc.deaths))
	threatRow("alerts", acc.alerts)
	return rows
end

-- The report of `s` from its decoded rows and events `d`. `step` (may be nil) is called once per event and row, so the
-- work can be cut into slices.
function Report.Compute(s, d, step, hooks)
	step = step or noop
	local acc = newAcc(s, d)
	acc.hooks = hooks
	local units, last = acc.units, acc.last
	walkEvents(d, acc, step)
	walkRows(d, acc, step)

	local sv, ss, sx = samples(s, 1, #units)
	if sv > 0 then acc.readableValue = true end
	if ss > 0 then acc.readableState = true end
	local values, state = acc.readableValue == true, acc.readableState == true
	local readable = values or state
	acc.reason = prevailing(acc)

	for _, loss in ipairs(acc.losses) do
		loss.points = pointsBefore(d, units[loss.to], loss)
	end
	local cross, worst = 0, nil
	for _, unit in ipairs(units) do
		unitCells(s, d, acc, unit, readable)
		cross = cross + unit.warningCross + unit.dangerCross
		if unit.me and unit.worst and (not worst or WORST[unit.worst] > WORST[worst]) then worst = unit.worst end
	end

	local interrupted = s.state == "interrupted"
	local mob = mainMob(acc, readable)
	local report = {
		id = s.id, started = s.started, state = s.state, ended = s.ended, interrupted = interrupted or nil,
		truncated = s.trunc, eventsCut = acc.eventsCut, recordedUntil = interrupted and last or nil, dur = last,
		pulls = acc.pulls, zone = s.zone, group = s.group, inst = s.inst, diff = s.diff, rec = s.rec or {},
		readable = { values = values, state = state, any = readable },
		units = {}, mobs = acc.mobs, rows = sessionRows(s, acc, mob, readable, quality(sv, ss, sx, acc.reason)),
	}

	-- The units: the player first, then the designated tanks, then by the number of crossings.
	local order = {}
	for i, unit in ipairs(units) do order[i] = unit end
	inOrder(order, function(u) return u.warningCross + u.dangerCross end)
	for i, u in ipairs(order) do
		report.units[i] = { index = u.index, name = u.name, class = u.class, role = u.role, token = u.token,
			me = u.me or nil, pet = u.pet or nil, status = u.status, reason = u.reason, cells = u.cells,
			worst = u.worst }
	end

	local total = sv + ss + sx
	report.summary = { mob = mob and mob.index or nil, worst = worst, cross = readable and cross or nil,
		aggro = readable and #acc.losses or nil, valid = total > 0 and percent(sv + ss, total) or nil }
	return report, acc
end

-- The work of a build of `s` cut into frames (ARC-07, SPEC-08 §8), for a coroutine: `step`, called once per row or
-- event, yields every `slice` of them; `pause` yields at once, or with a `part` of a frame (the decoding gives it) once the
-- parts make a whole one; `edge` is `pause` for a recording of more than AT_ONCE rows and events (or than one slice) and
-- does nothing for a smaller one. A large recording is built with nothing of it in the caller's frame, and its end is a
-- frame of its own, free for what shows the result. The timeline is a job instead (Core/Work.lua, M26.4), and the
-- other builds follow; this goes away with the last of them.
function Report.Slicer(s, slice)
	local count, done = 0, 0
	local function pause(part)
		done = done + (part or 1)
		if done < 1 then return end
		count, done = 0, 0
		coroutine.yield()
	end
	local function step()
		count = count + 1
		if count >= slice then pause() end
	end
	local large = (s.n or 0) + (s.ne or 0) > min(slice, Report.AT_ONCE)
	return step, pause, large and pause or noop
end

-- `sum` (SPEC-02 §4.1): computed by the same functions as the report, nil while the switch is off. `step` and `pause`
-- (Report.Slicer) cut a large one into frames.
function Report.Summary(s, step, pause)
	if not on() then return nil end
	local d = Session.Decode(s, pause)
	if not d then return nil end
	return Report.Compute(s, d, step).summary
end

-- Report.Summary as a coroutine, for Data/Storage.lua: resume it, a frame at a time, until it is dead.
function Report.SummaryTask(s)
	local step, pause, edge = Report.Slicer(s, Report.SLICE)
	return coroutine.create(function()
		edge()
		local sum = Report.Summary(s, step, pause)
		return sum
	end)
end

---------------------------------------------------------------------------------------------------------------------
-- Building in slices (§3.4)
---------------------------------------------------------------------------------------------------------------------
function Report.Build(id, done)
	if not on() then done(nil, "off") return end
	local s = Storage.Get(id)
	if not s then done(nil, "unknown") return end
	if s.state == "open" or (ns.Recorder and ns.Recorder.current == s) then done(nil, "recording") return end
	if cache.s == s then done(cache.report) return end

	-- with the drops of the role signals each row costs more (the hooks of ThreatDrop): half the rows per frame keep a
	-- frame inside its budget (M12.R)
	local ThreatDrop = ns.ThreatDrop
	local slice = Report.SLICE
	if ThreatDrop ~= nil and ThreatDrop.On() then slice = math.max(1, math.floor(slice / 2)) end
	local step, pause, edge = Report.Slicer(s, slice)
	local frames = 0
	-- the losses' work for /atw debug: the clock at its start and end, the resumes it spans, the time inside them
	local started, ended, first, last
	local ms = 0
	local co = coroutine.create(function()
		edge()
		local d, why = Storage.Decode(id, pause)
		if not d then return nil, why end
		edge()
		local AggroLoss, ThreatDrop = ns.AggroLoss, ns.ThreatDrop
		local losses = AggroLoss ~= nil and AggroLoss.On()
		local hooks = losses and AggroLoss.Hooks() or nil
		local drops = ThreatDrop ~= nil and ThreatDrop.On()
		if drops then hooks = ThreatDrop.ReportHooks(hooks, s) end
		local result, acc = Report.Compute(s, d, step, hooks)
		if drops then result.drops = ThreatDrop.ReportDrops(acc, hooks) end
		if losses then
			edge()
			started, first = ns.Compat.ProfileMs(), frames
			result.aggroLost = AggroLoss.Compute(s, d, result, step, acc)   -- the same decoding and walk (§11.10)
			ended, last = ns.Compat.ProfileMs(), frames
		end
		edge()
		return result
	end)
	local function resume()
		if Storage.Get(id) ~= s then done(nil, "unknown") return end   -- deleted while building
		if not on() then done(nil, "off") return end                    -- turned off while building (M23.4b)
		frames = frames + 1
		local before = first and not last and ns.Compat.ProfileMs() or nil
		local ok, result, why = coroutine.resume(co)
		if first and (not last or last == frames) then       -- this frame's part of the losses' work
			local a, b = before or started, ended or ns.Compat.ProfileMs()
			if a and b then ms = ms + b - a end
		end
		if not ok then
			Report.lastError = tostring(result)
			done(nil, "error")
		elseif coroutine.status(co) == "dead" then
			if not result then done(nil, why) return end
			if result.aggroLost then
				ns.AggroLoss.stats = { losses = #result.aggroLost.list, ms = started and ms or nil,
					frames = last - first + 1 }
			end
			cache.s, cache.report = s, result
			done(result)
		elseif not Scheduler.Frame(resume) then
			resume()
		end
	end
	resume()
end

function Report.Cached() return cache.report end

-- A report made with other parts than the player wants now (the losses of *Aggro lost*) is made again (M23.4b).
if ns.ReportGates then
	ns.ReportGates.Watch(function() cache.s, cache.report = nil, nil end)
end

if ns.Bus then
	ns.Bus.On("SESSIONS_CHANGED", function()
		if cache.s and Storage.Get(cache.report.id) ~= cache.s then cache.s, cache.report = nil, nil end
	end)
end

---------------------------------------------------------------------------------------------------------------------
-- Words (SPEC-04 §2.4, ADR 0009): what the Reports tab and the notice write. No cause, no ability, no hypothesis.
---------------------------------------------------------------------------------------------------------------------
local STATUS_KEY = { na = "REPORT_NA", insufficient = "REPORT_INSUFFICIENT", unknown = "REPORT_UNKNOWN" }
Report.REASON_KEYS = {
	secret = "REPORT_WHY_SECRET", missing = "REPORT_WHY_MISSING", error = "REPORT_WHY_ERROR",
	["no-unit"] = "REPORT_WHY_NO_UNIT", other = "REPORT_WHY_OTHER", stale = "REPORT_WHY_STALE",
	["state-only"] = "REPORT_WHY_STATE_ONLY", ["few-rows"] = "REPORT_WHY_FEW_ROWS",
	["few-values"] = "REPORT_WHY_FEW_VALUES", ["little-known"] = "REPORT_WHY_LITTLE_KNOWN",
	["no-ticks"] = "REPORT_WHY_NO_TICKS", ["no-mob"] = "REPORT_WHY_NO_MOB", name = "REPORT_WHY_NAME",
}
Report.METRIC_KEYS = {
	duration = "REPORT_METRIC_DURATION", mob = "REPORT_METRIC_MOB", tanks = "REPORT_METRIC_TANKS",
	tankChanges = "REPORT_METRIC_TANK_CHANGES", aggroLosses = "REPORT_METRIC_AGGRO_LOSSES",
	quality = "REPORT_METRIC_QUALITY", deaths = "REPORT_METRIC_DEATHS", alerts = "REPORT_METRIC_ALERTS",
	warningCross = "REPORT_METRIC_WARNING_CROSS", dangerCross = "REPORT_METRIC_DANGER_CROSS",
	warningTime = "REPORT_METRIC_WARNING_TIME", dangerTime = "REPORT_METRIC_DANGER_TIME",
	maxPct = "REPORT_METRIC_MAX", aggro = "REPORT_METRIC_AGGRO",
	drops = "REPORT_METRIC_DROPS",      -- M12.4: report.drops and its unit cells (SPEC-04 §8.7), the rows of UI/Reports.lua
}
local BASIS_KEY = { thresholds = "REPORT_BASIS_THRESHOLDS", game = "REPORT_BASIS_GAME", mixed = "REPORT_BASIS_MIXED" }
local ENDED_KEY = { reload = "REPORT_ENDED_RELOAD", login = "REPORT_ENDED_LOGIN" }
local ENCOUNTER_KEY = { started = "REPORT_ENCOUNTER_STARTED", success = "REPORT_ENCOUNTER_SUCCESS",
	failed = "REPORT_ENCOUNTER_FAILED", ended = "REPORT_ENCOUNTER_ENDED" }
local CLASS_KEY = { elite = "MON_CLASS_ELITE", rare = "MON_CLASS_RARE", rareelite = "MON_CLASS_RAREELITE",
	worldboss = "MON_CLASS_BOSS" }

-- "1:42"
function Report.Time(tenths)
	local seconds = floor((tenths or 0) / 10)
	return ("%d:%02d"):format(floor(seconds / 60), seconds % 60)
end

-- "12.5 s"
function Report.Seconds(tenths)
	return ns.L.REPORT_SECONDS:format((tenths or 0) / 10)
end

function Report.UnitName(report, index)
	for _, u in ipairs(report.units) do
		if u.index == index then
			if type(u.name) == "string" and u.name ~= "" then return u.name end
			return u.token or ns.L.REPORT_UNKNOWN
		end
	end
	return ns.L.REPORT_UNKNOWN
end

function Report.MobName(report, index)
	local mob = report.mobs[index or 0]
	if mob and type(mob.name) == "string" and mob.name ~= "" then return mob.name end
	return ns.L.MON_UNKNOWN_MOB
end

-- The reason of a cell for its tooltip, nil without one.
function Report.ReasonText(reason)
	local key = Report.REASON_KEYS[reason or ""]
	return key and ns.L[key] or nil
end

-- The basis of a state metric ("game states", or the thresholds the report was recorded with).
function Report.BasisText(report, basis)
	local key = BASIS_KEY[basis or ""]
	if not key then return nil end
	if basis == "game" then return ns.L[key] end
	return ns.L[key]:format(report.rec.warning or 0, report.rec.danger or 0)
end

local function atLeast(text, lower)
	if lower then return ns.L.REPORT_AT_LEAST:format(text) end
	return text
end

local function list(lines, empty)
	if #lines == 0 then return ns.L[empty] end
	return concat(lines, "\n")
end

local words = {}

function words.duration(report, c)
	local L, v = ns.L, c.value
	local parts = { atLeast(Report.Time(v.dur), c.lower) }
	if v.fight then parts[#parts + 1] = L.REPORT_IN_COMBAT:format(atLeast(Report.Time(v.fight), c.lower)) end
	if v.pulls > 1 then parts[#parts + 1] = L.REPORT_PULLS:format(v.pulls) end
	return concat(parts, " · ")
end

function words.mob(report, c)
	local L, v = ns.L, c.value
	local parts = { Report.MobName(report, v.index) }
	if CLASS_KEY[v.class or ""] then parts[#parts + 1] = L[CLASS_KEY[v.class]] end
	if v.others == 1 then parts[#parts + 1] = L.REPORT_OTHER_MOB
	elseif v.others > 1 then parts[#parts + 1] = L.REPORT_OTHER_MOBS:format(v.others) end
	if ENCOUNTER_KEY[v.encounter or ""] then parts[#parts + 1] = L[ENCOUNTER_KEY[v.encounter]] end
	return concat(parts, " · ")
end

function words.tanks(report, c)
	local L, lines = ns.L, {}
	for _, h in ipairs(c.value) do
		local line = L.REPORT_HELD:format(Report.UnitName(report, h.unit), atLeast(Report.Seconds(h.held), h.lower))
		if h.designated then line = L.REPORT_DESIGNATED:format(line) end
		lines[#lines + 1] = line
	end
	return list(lines, "REPORT_NO_HOLDER")
end

function words.tankChanges(report, c)
	local L, lines = ns.L, {}
	for _, e in ipairs(c.value) do
		lines[#lines + 1] = L.REPORT_TANK_CHANGE:format(Report.Time(e.t), Report.UnitName(report, e.from),
			Report.UnitName(report, e.to))
	end
	return list(lines, "REPORT_NO_TANK_CHANGE")
end

function words.aggroLosses(report, c)
	local L, lines = ns.L, {}
	for _, e in ipairs(c.value) do
		local line
		if e.from then
			line = L.REPORT_AGGRO_FROM:format(Report.Time(e.t), Report.UnitName(report, e.to),
				Report.UnitName(report, e.from))
		else
			line = L.REPORT_AGGRO:format(Report.Time(e.t), Report.UnitName(report, e.to))
		end
		if e.points then line = L.REPORT_WITH_POINTS:format(line, L.REPORT_POINTS:format(e.points)) end
		lines[#lines + 1] = line
	end
	return list(lines, "REPORT_NO_AGGRO_LOSS")
end

function words.quality(_, c)
	local L, v = ns.L, c.value
	local lines = { L.REPORT_QUALITY:format(v.values, v.state, v.unknown) }
	if (v.noneTime or 0) > 0 then lines[#lines + 1] = L.REPORT_GAP_NONE:format(Report.Seconds(v.noneTime)) end
	if (v.noMobTime or 0) > 0 then lines[#lines + 1] = L.REPORT_GAP_NO_MOB:format(Report.Seconds(v.noMobTime)) end
	if (v.gapTime or 0) > 0 then lines[#lines + 1] = L.REPORT_GAP_TICK:format(Report.Seconds(v.gapTime)) end
	return concat(lines, "\n")
end

function words.deaths(report, c)
	local L, lines = ns.L, {}
	for _, e in ipairs(c.value) do
		local name = e.unit and Report.UnitName(report, e.unit) or Report.MobName(report, e.mob)
		lines[#lines + 1] = L.REPORT_DEATH:format(Report.Time(e.t), name)
	end
	return list(lines, "REPORT_NO_DEATH")
end

function words.alerts(_, c)
	local L, v = ns.L, c.value
	if v.count == 0 then return L.REPORT_NO_ALERT end
	local lines = { L.REPORT_ALERT_TOTAL:format(v.count, v.muted) }
	for _, kind in ipairs(Report.ALERT_ORDER) do
		if v.kinds[kind] then
			lines[#lines + 1] = L.REPORT_ALERT_KIND:format(L["REPORT_ALERT_" .. kind:upper()], v.kinds[kind])
		end
	end
	return concat(lines, "\n")
end

-- The percentage drops (M12.4, SPEC-04 §8.7): a calculated fact, never its reading. The session's cell (it has `units`)
-- names the unit of each drop, a unit's does not; at most DROPS_SHOWN lines, then how many more.
Report.DROPS_SHOWN = 6
function words.drops(report, c)
	local L = ns.L
	if (c.value or 0) == 0 then return L.REPORT_NO_DROP end
	local lines = { L.REPORT_DROPS_TOTAL:format(atLeast(("%d"):format(c.value), c.lower)) }
	local list_ = c.list or {}
	for i = 1, min(#list_, Report.DROPS_SHOWN) do
		local d = list_[i]
		local span = Report.Seconds(d.span)
		if c.units then
			lines[#lines + 1] = L.REPORT_DROP_BY:format(Report.Time(d.t), Report.UnitName(report, d.unit),
				Report.MobName(report, d.mob), d.from, d.to, span)
		else
			lines[#lines + 1] = L.REPORT_DROP:format(Report.Time(d.t), Report.MobName(report, d.mob), d.from, d.to, span)
		end
	end
	if #list_ > Report.DROPS_SHOWN then lines[#lines + 1] = L.REPORT_DROPS_MORE:format(#list_ - Report.DROPS_SHOWN) end
	return concat(lines, "\n")
end

local function count(_, c) return atLeast(("%d"):format(c.value), c.lower) end

local function duration(_, c)
	local text = atLeast(Report.Seconds(c.value), c.lower)
	if c.unknownTime then text = text .. " · " .. ns.L.REPORT_UNKNOWN_TIME:format(Report.Seconds(c.unknownTime)) end
	return text
end

words.warningCross, words.dangerCross, words.aggro = count, count, count
words.warningTime, words.dangerTime = duration, duration

function words.maxPct(_, c)
	return atLeast(ns.L.REPORT_MAX:format(c.value.pct, Report.Time(c.value.t)), c.lower)
end

-- The text of a cell of `report`: its value, or Not available / Insufficient data / Unknown.
function Report.CellText(report, c)
	if c.status ~= "ok" then
		if c.key == "mob" and c.value then return words.mob(report, c) end
		if c.key == "tanks" and c.status == "na" then return ns.L.REPORT_NA_TANKS end
		return ns.L[STATUS_KEY[c.status]]
	end
	local fn = words[c.key]
	return fn and fn(report, c) or ns.L.REPORT_UNKNOWN
end

-- The lines above the report: interrupted, recorded until, samples or events stopped at a limit.
function Report.Headlines(report)
	local L, out = ns.L, {}
	if report.interrupted then
		out[#out + 1] = L.REPORT_INTERRUPTED:format(L[ENDED_KEY[report.ended or ""] or "REPORT_ENDED_UNKNOWN"])
		out[#out + 1] = L.REPORT_RECORDED_UNTIL:format(Report.Time(report.recordedUntil))
	end
	if report.truncated then out[#out + 1] = L.REPORT_TRUNCATED:format(Report.Time(report.truncated)) end
	if report.eventsCut then out[#out + 1] = L.REPORT_EVENTS_CUT end
	return out
end

if ns.addon then ns.addon.Report = Report end
