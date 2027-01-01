-- Report: the combat report of a recorded session (SPEC-05 §3; REC-10, REC-11; ADR 0003, 0016). Lua 5.1, no game API
-- (its build is a job, Core/Work.lua) and nothing saved but the summary `sum` of Data/Storage.lua. Behind the `reports`
-- switch (ADR 0014). Threatwarden's own.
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
--   Report.Build(id, done)                  Storage.Decode, then Compute, as a job (Core/Work.lua);
--                                           done(report) or done(nil, "off" / "unknown" / "recording" / "damaged" /
--                                           "error"); the last report is kept in memory; with the switch `aggrolost`
--                                           the report carries report.aggroLost (Data/AggroLoss.lua, SPEC-05 §11.10),
--                                           with the switch `rolesignals` report.drops (Data/ThreatDrop.lua, SPEC-04
--                                           §8.7: the threat drops of the recorded rows, calculated)
--   Report.Summary(session)                 `sum` (SPEC-02 §4.1) for the list, nil while the switch is off;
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
--   Report.CellText(report, cell) ...       the words of the report, for the Reports window (M4.5)
--
-- A cell is { key, category, status ("ok", "na", "insufficient", "unknown"), value, reason, lower, unknownTime
-- (tenths), basis ("thresholds", "game", "mixed"), truncated }. report.rows holds the cells of the session,
-- report.units one entry per unit with its cells in `cells`. Times are tenths of a second from the start.
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local Report = {}
ns.Report, ns.modules.Report = Report, Report

local Session, Storage = ns.Session, ns.Storage
local type, pairs, ipairs, floor, max, min, sort = type, pairs, ipairs, math.floor, math.max, math.min, table.sort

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

local function byStart(a, b) return a[1] < b[1] end

-- The intervals of `list` joined. `step` (may be nil) lets a long list be sorted and joined in pieces (Work.Sort).
local function merge(list, step)
	if step then list = ns.Work.Sort(list, byStart, step) else sort(list, byStart) end
	local out = {}
	for _, i in ipairs(list) do
		local last = out[#out]
		if last and i[1] <= last[2] then
			if i[2] > last[2] then last[2] = i[2] end
		else
			out[#out + 1] = { i[1], i[2] }
		end
		if step then step() end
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
		index = index, name = Session.NameOf(entry), class = entry.class, role = entry.role, token = entry.token,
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

-- `gaps`: the time of every unit without a reading (mode none, gaps), merged.
local function unitCells(s, d, acc, unit, readable, gaps, step)
	local qv, qs, qx = samples(s, unit.index, unit.index)
	local cells = {}
	unit.cells = cells
	cells.quality = quality(qv, qs, qx, acc.reason)

	local unknown = intersect(merge(unit.inList, step), gaps, step)
	for _, i in ipairs(unit.unknownState) do
		unknown[#unknown + 1] = { i[1], i[2] }
		step()
	end
	local unknownTime = length(merge(unknown, step))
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
		mobs[i] = { index = i, name = Session.NameOf(entry), class = entry.class, rows = 0, monitored = 0 }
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
local function sessionRows(s, acc, mob, readable, sq, step)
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
		value.noneTime = length(merge(acc.none, step))
		value.noMobTime = max(length(acc.combat) - acc.monitored, 0)
		value.gapTime = length(merge(acc.gaps, step))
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
		step()
	end
	local gaps = {}
	for _, list in ipairs({ acc.none, acc.gaps }) do
		for _, i in ipairs(list) do
			gaps[#gaps + 1] = { i[1], i[2] }
			step()
		end
	end
	gaps = merge(gaps, step)
	local cross, worst = 0, nil
	for _, unit in ipairs(units) do
		unitCells(s, d, acc, unit, readable, gaps, step)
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
		units = {}, mobs = acc.mobs,
		rows = sessionRows(s, acc, mob, readable, quality(sv, ss, sx, acc.reason), step),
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

-- `sum` (SPEC-02 §4.1): computed by the same functions as the report, nil while the switch is off. `step` and `pause` are
-- those of the job of Data/Storage.lua (Core/Work.lua).
function Report.Summary(s, step, pause)
	if not on() then return nil end
	local d = Session.Decode(s, pause)
	if not d then return nil end
	return Report.Compute(s, d, step).summary
end

-- "1:42"
function Report.Time(tenths)
	local seconds = floor((tenths or 0) / 10)
	return ("%d:%02d"):format(floor(seconds / 60), seconds % 60)
end

if ns.addon then ns.addon.Report = Report end
