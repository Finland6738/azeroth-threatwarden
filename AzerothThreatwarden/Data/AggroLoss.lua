-- AggroLoss: the model of the *Aggro lost* cards of a recorded session (SPEC-05 §11; AL-01–AL-07; ADR 0003, 0018,
-- 0022). Lua 5.1, no frame and no game API, nothing saved. Behind the `aggrolost` switch (ADR 0014). Threatwarden's own.
--
-- One entry per aggro loss of the report (AL-05: the `A` events with `a = 0` that Report.Walk counts), in time order,
-- built only from the rows and the events of the session: the window of the seconds before the loss, the highest
-- recorded reading of the unit that took the enemy, the run of its readings after the last gap with the start, the end,
-- the points from the holder, the change and the trend (the regression of Data/ThreatCalc.lua), the states, the other
-- units above Warning, the alerts, tips and deaths recorded in the window, what came after and what was missing. Every
-- value is a cell with its category; what is missing is "na" (Not available) with its reason, "insufficient" or
-- "unknown", never a number. The cause is never known (AL-02): every entry has the cell `cause`, Not available,
-- `no-combat-log`. The words (keys AGGROLOST_*, M10.3) are here too, so that the card, the marker's tooltip, the
-- replay's detail and the export (M10.4) say the same things.
--
--   AggroLoss.On()                         the switches `aggrolost` and `reports` are both on
--   AggroLoss.Hooks()                      the hooks Report.Compute needs for the losses (states, watched periods,
--                                          holders, the rows without a number): pass them, then Compute
--   AggroLoss.Compute(s, d, report, step, acc)   report.aggroLost (SPEC-05 §11.10) from the same decoding `d` and the
--                                          accumulator `acc` of that Report.Compute; `step` is called once per event,
--                                          loss and row looked at, so the work is cut into frames like the report's
--
--   AggroLoss.Find(report, t, u)           the entry of the loss at time t by unit u, and its number; nil for none
--   AggroLoss.Title / Headline / WindowText / OutcomeNote / Notes (report, loss)   the lines of a card (§11.11)
--   AggroLoss.Rows(report, loss, all)      the rows of a card, in the order of AggroLoss.ROWS: { key, label, text,
--                                          category, status, reason, lower, dim, extra = { tooltip lines } }; `all`
--                                          (the export, M10.4) lists every alert, tip and death, not MAX_LIST of them
--   AggroLoss.Text(report, loss, row)      "label: value (category)"; AggroLoss.Tooltip(report, loss, row) its lines
--   AggroLoss.MarkerLines(report, loss)    the three lines a marker's tooltip adds: the peak, the change with the
--                                          trend, the cause
--   AggroLoss.DebugLines(lines)            the line of /atw debug (switch on): counts and costs, never a name
--
-- Report.Build calls both with the switch on, in its own slices (ADR 0022); the result lives and dies with the report.
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local AggroLoss = {}
ns.AggroLoss, ns.modules.AggroLoss = AggroLoss, AggroLoss

local type, pairs, ipairs, tostring = type, pairs, ipairs, tostring
local floor, max, min, sort, concat = math.floor, math.max, math.min, table.sort, table.concat

-- The constants of SPEC-09 Q46, each in this one place.
AggroLoss.WINDOW = 50          -- tenths before the loss (5 s)
AggroLoss.MIN_WINDOW = 10      -- tenths: a shorter window has no peak and no margin (short-window)
AggroLoss.MAX_OTHERS = 5       -- other units above Warning named on a card, then "and N more"
AggroLoss.MAX_LIST = 6         -- alerts, tips and deaths listed on a card, then "and N more"
AggroLoss.SHOWN = 3            -- cards open in the report (M10.3)
AggroLoss.MAX_CARDS = 20       -- cards at most (M10.3)

-- The cells of an entry, in the order of the card.
AggroLoss.CELLS = { "peak", "run", "start", "finish", "margin", "change", "trend", "unknown", "state", "holder",
	"others", "alerts", "tips", "deaths", "after", "cause" }
AggroLoss.CUTS = { "combat", "target", "holder" }
AggroLoss.OUTCOMES = { "values", "state", "none", "mixed", "limit" }

local ROW_REASON = { S = "secret", E = "error", M = "missing", U = "no-unit", X = "other", T = "stale" }
local MODE_REASON = { S = "secret", E = "error", M = "missing", U = "no-unit", T = "stale", X = "other" }
local MODE_NAME = { v = "values", s = "state", n = "none" }
local STATE_ONLY = { a = true, b = true, c = true, d = true }
local ALERT_NAME = { w = "warning", d = "danger", a = "aggro", m = "margin", l = "lost", p = "pet", o = "other" }
local LEVEL = { W = 1, D = 2 }

local function on()
	local F = ns.Features
	local G = ns.ReportGates
	return F ~= nil and F.On("aggrolost") and F.On("reports") and (G == nil or G.On("aggroLost"))
end
AggroLoss.On = on

local function noop() end

local function nameOf(map, code)
	for name, c in pairs(map) do
		if c == code then return name end
	end
	return "unknown"
end

---------------------------------------------------------------------------------------------------------------------
-- Cells (as the report's: { key, category, status, value, reason, lower })
---------------------------------------------------------------------------------------------------------------------
local cell, missing = ns.Report.Shared.cell, ns.Report.Shared.missing

local function cause()
	return { key = "cause", category = "unknown", status = "na", reason = "no-combat-log" }
end

---------------------------------------------------------------------------------------------------------------------
-- Searches over ascending lists
---------------------------------------------------------------------------------------------------------------------
-- The last position of `rows` (row indexes, ascending in time) whose time is <= t; 0 for none.
local function lastAtOrBefore(rows, dt, t)
	local lo, hi = 1, #rows
	while lo <= hi do
		local mid = floor((lo + hi) / 2)
		if dt[rows[mid]] <= t then lo = mid + 1 else hi = mid - 1 end
	end
	return hi
end

-- The first position of `rows` whose index is greater than `i`.
local function firstIndexAfter(rows, i)
	local lo, hi = 1, #rows
	while lo <= hi do
		local mid = floor((lo + hi) / 2)
		if rows[mid] <= i then lo = mid + 1 else hi = mid - 1 end
	end
	return lo
end

-- The first event at or after time t.
local function firstEvent(events, t)
	local lo, hi = 1, #events
	while lo <= hi do
		local mid = floor((lo + hi) / 2)
		if events[mid].t < t then lo = mid + 1 else hi = mid - 1 end
	end
	return lo
end

---------------------------------------------------------------------------------------------------------------------
-- The hooks of the report's walk
---------------------------------------------------------------------------------------------------------------------
function AggroLoss.Hooks()
	local h = { rows = true, states = {}, watched = {}, holders = {} }
	-- the states of one unit on one mob are closed in time order and never overlap: lists by unit * 100 + mob,
	-- ascending in both ends, searched with a binary search (§11.10: no pass over all of them per loss)
	h.state = function(u, m, state, from, to)
		local key = u * 100 + m
		local list = h.states[key]
		if not list then list = {} h.states[key] = list end
		list[#list + 1] = { from, to, state, m }
	end
	h.watch = function(m, from, to) h.watched[#h.watched + 1] = { from, to, m } end
	h.holder = function(u, m, t, e) h.holders[#h.holders + 1] = { u = u, m = m, t = t, e = e } end
	return h
end

---------------------------------------------------------------------------------------------------------------------
-- The pass over the events: breaks (Timeline's rule), mode bands, combat periods, mob periods, positions of the A
---------------------------------------------------------------------------------------------------------------------
local function scan(s, d, last, step)
	local Timeline = ns.Timeline
	local rec = type(s.rec) == "table" and s.rec or {}
	local ctx = { breaks = {}, exits = {}, bands = {}, periods = {}, mobStarts = {}, pos = {}, ticks = {} }
	local breaks, exits, bands, periods = ctx.breaks, ctx.exits, ctx.bands, ctx.periods
	local mode = MODE_NAME[({ values = "v", state = "s", none = "n" })[rec.mode] or ""]
	local modeFrom, modeReason = 0, nil
	local inFight, curMob, open = false, 0, nil
	for i, e in ipairs(d.events) do
		local t, k = e.t, e.k
		Timeline.AddBreaks(e, breaks, exits)
		if k == "C" then
			if not inFight then
				inFight = true
				open = { t = t, a = e.a, i = i, to = nil, n = #periods + 1 }
				periods[#periods + 1] = open
			end
		elseif k == "c" then
			if inFight then
				inFight = false
				open.to, open.closed = t, true
			end
		elseif k == "T" then
			if e.m ~= curMob then
				curMob = e.m
				if e.m > 0 then ctx.mobStarts[#ctx.mobStarts + 1] = { t = t, m = e.m, i = i } end
			end
		elseif k == "M" then
			local name = MODE_NAME[e.a]
			if name then
				local reason = name == "none" and (MODE_REASON[e.b] or "other") or nil
				if name ~= mode or reason ~= modeReason then
					if mode and t > modeFrom then bands[#bands + 1] = { modeFrom, t, mode, modeReason } end
					mode, modeFrom, modeReason = name, t, reason
				end
			end
		elseif k == "A" then
			ctx.pos[e] = i
		elseif k == "G" then
			if e.n > 0 then ctx.ticks[#ctx.ticks + 1] = { max(t - e.n, 0), t } end
		elseif k == "Z" then
			if e.a == "e" and not ctx.eventsCut then ctx.eventsCut = t end
		end
		step()
	end
	if mode and last > modeFrom then bands[#bands + 1] = { modeFrom, last, mode, modeReason } end
	if inFight then open.to = last end
	ctx.bt, ctx.bk = Timeline.SortBreaks(breaks)
	return ctx
end

-- The combat period of the event at position i (the last one started before it).
local function periodOf(ctx, i)
	local found
	for _, p in ipairs(ctx.periods) do
		if p.i < i then found = p else break end
	end
	return found
end

-- The last change of the monitored mob to m before the event at position i.
local function mobStartOf(ctx, m, i)
	local found
	for _, st in ipairs(ctx.mobStarts) do
		if st.i >= i then break end
		if st.m == m then found = st end
	end
	return found
end

-- What could be read in the window [a, b] (§11.8): the modes in it (the mode at a for an empty window); and the reason
-- of its last time with nothing readable.
local function windowOutcome(s, ctx, a, b)
	local hasV, hasS, hasN, reason = false, false, false, nil
	for _, band in ipairs(ctx.bands) do
		local inside
		if b > a then inside = band[2] > a and band[1] < b else inside = band[1] <= a and band[2] >= a end
		if inside then
			if band[3] == "values" then hasV = true
			elseif band[3] == "state" then hasS = true
			else hasN, reason = true, band[4] end
		end
	end
	local outcome = "values"                       -- no mode recorded: the rows decide (a reading or none)
	if type(s.trunc) == "number" and s.trunc <= a then outcome = "limit"
	elseif hasV and hasS then outcome = "mixed"
	elseif hasS then outcome = "state"
	elseif hasN and not hasV then outcome = "none" end
	return outcome, reason or "other"
end

---------------------------------------------------------------------------------------------------------------------
-- Gaps of the window (§11.7)
---------------------------------------------------------------------------------------------------------------------
-- The gaps of unit u on mob m inside [a, b]: rows with a reason, each up to the next row of the unit.
local function unitGaps(d, unit, u, m, a, b, out, step)
	local others, numbered, dt = unit.others, unit.numbered, d.t
	if #others == 0 then return end
	local first = lastAtOrBefore(others, dt, a)      -- a gap opened before the window may reach into it
	if first < 1 then first = 1 end
	for pos = first, #others do
		local r = others[pos]
		local tr = dt[r]
		if tr > b then break end
		step()
		local code = d.s[r]
		if d.m[r] == m and ROW_REASON[code] then
			local nextIdx = others[pos + 1]
			local n = numbered[firstIndexAfter(numbered, r)]
			if n and (not nextIdx or n < nextIdx) then nextIdx = n end
			local to = nextIdx and dt[nextIdx] or b
			local from = max(tr, a)
			to = min(to, b)
			if to > from then
				out[#out + 1] = { kind = code == "T" and "stale" or "unknown", from = from, to = to,
					reason = ROW_REASON[code], u = u }
			end
		end
	end
end

-- The gaps of the whole chart inside [a, b]: mode none, state only, recording paused, samples stopped.
local function wholeGaps(s, ctx, a, b, out)
	for _, band in ipairs(ctx.bands) do
		local from, to = max(band[1], a), min(band[2], b)
		if to > from then
			if band[3] == "none" then
				out[#out + 1] = { kind = "mode", from = from, to = to, reason = band[4] or "other" }
			elseif band[3] == "state" then
				out[#out + 1] = { kind = "state", from = from, to = to, reason = "state-only" }
			end
		end
	end
	for _, g in ipairs(ctx.ticks) do
		local from, to = max(g[1], a), min(g[2], b)
		if to > from then out[#out + 1] = { kind = "tick", from = from, to = to } end
	end
	if type(s.trunc) == "number" and s.trunc < b then
		out[#out + 1] = { kind = "limit", from = max(s.trunc, a), to = b, start = s.trunc, reason = "limit" }
	end
end

local function sortMissing(list)
	sort(list, function(x, y)
		if x.from ~= y.from then return x.from < y.from end
		if (x.u or 0) ~= (y.u or 0) then return (x.u or 0) < (y.u or 0) end
		return x.kind < y.kind
	end)
end

-- The unknown time of the taker in the window: its gaps and those of the whole chart but state only (calculated).
local function unknownTime(list, I)
	local parts = {}
	for _, g in ipairs(list) do
		if g.kind ~= "state" and g.kind ~= "noreading" then parts[#parts + 1] = { g.from, g.to } end
	end
	return I.length(I.merge(parts))
end

---------------------------------------------------------------------------------------------------------------------
-- The readings of the taker (§11.5)
---------------------------------------------------------------------------------------------------------------------
-- A reading says the unit was not holding: codes 0 and 1, and 4 under 100 %.
local function notHolding(code, p)
	return code == "0" or code == "1" or (code == "4" and p < 1000)
end

-- The reason of a break of the run, for the words: the row's, the mode's, or the break itself.
local function breakReason(d, ctx, why, r, t1, t2)
	if why == "row" then
		if r then
			local code = d.s[r]
			if STATE_ONLY[code] then return "state-only" end
			return ROW_REASON[code] or "other"
		end
		return "other"
	end
	if why == "mode" then
		for _, band in ipairs(ctx.bands) do
			if band[1] > t1 and band[1] < t2 then
				return band[3] == "state" and "state-only" or (band[4] or "other")
			end
		end
		return "other"
	end
	return why
end

local function seriesNa(cells, status, reason)
	for _, key in ipairs({ "peak", "run", "start", "finish", "margin", "change", "trend" }) do
		cells[key] = missing(key, status, reason)
	end
end

-- A cell with the percentage `p` in `value`; the top of the column is a lower bound.
local function percentCell(key, p, value, unknown)
	local top = p >= ns.Session.MAX_N
	value.pct = p / 10
	return cell(key, top and "estimated" or "detected", value, { lower = top or nil, unknownTime = unknown })
end

-- The run of the unit's numbered rows that ends at the one in position `hi`, the last at or before the loss: back while
-- the segments hold (Timeline's rule, §4.3). Returns the position of its first row (hi + 1: no run), and what cut it:
-- why, the reason for the words, the time of the reading before the gap.
local function runBack(s, d, ctx, unit, loss, hi, from, step)
	local Timeline = ns.Timeline
	local numbered, others, dt, t = unit.numbered, unit.others, d.t, loss.t
	local rec = type(s.rec) == "table" and s.rec or {}
	local hz = (type(rec.hz) == "number" and rec.hz > 0) and rec.hz or 2
	local join, exits = max(30 / hz, 10), ctx.exits[loss.to]
	local lastRow = numbered[hi]
	if lastRow and dt[lastRow] >= from then
		-- what lies between the last reading and the loss: a gap there leaves no run at all (§11.7)
		local o, at = others[firstIndexAfter(others, lastRow)], dt[lastRow]
		local kind, why = Timeline.Between(at, t, o ~= nil and dt[o] <= t, ctx.bt, ctx.bk, exits, join)
		if d.m[lastRow] ~= loss.mob then kind, why = "none", "mob" end
		if kind == "none" then
			return hi + 1, why, breakReason(d, ctx, why, others[lastAtOrBefore(others, dt, t)], at, t), at
		end
	end
	for k = hi, 2, -1 do
		local prev, i = numbered[k - 1], numbered[k]
		local at = dt[prev]
		if at < from then return k end
		step()
		local o = others[firstIndexAfter(others, prev)]
		local kind, why = Timeline.Segment(d, prev, i, o ~= nil and o < i, ctx.bt, ctx.bk, exits, join)
		if kind == "none" then
			return k, why, breakReason(d, ctx, why, others[firstIndexAfter(others, i) - 1], at, dt[i]), at
		end
	end
	-- "first": nothing was before, nothing is missing
	if hi >= 1 and dt[numbered[1]] >= from then return 1, "first", "first" end
	return hi
end

-- What the readings `run` (rows, ascending, at least two) say: start, end, points from the holder, change and trend.
local function runCells(d, run, cells)
	local dt, dp = d.t, d.p
	local first, last = run[1], run[#run]
	local p1, p2 = dp[first], dp[last]
	cells.start = percentCell("start", p1, { t = dt[first] })
	cells.finish = percentCell("finish", p2, { t = dt[last] })
	cells.margin = cell("margin", "calculated", { from = (1000 - p1) / 10, to = (1000 - p2) / 10 })
	cells.change = cell("change", "calculated", { points = (p2 - p1) / 10, span = dt[last] - dt[first], rise = p2 > p1 })
	local ts, ps = {}, {}
	for j, i in ipairs(run) do ts[j], ps[j] = dt[i] / 10, dp[i] / 10 end
	local slope, confidence, n, r2 = ns.ThreatCalc.TrendOf(ts, ps, 1, #run)
	cells.trend = slope and cell("trend", "estimated", { slope = slope, confidence = confidence, n = n, r2 = r2 })
		or missing("trend", "insufficient", "few-values")
end

local function readings(s, d, ctx, acc, loss, from, gaps, cells, step)
	local unit = acc.units[loss.to]
	local numbered, dt, dp = unit.numbered, d.t, d.p
	local t, m = loss.t, loss.mob

	-- every reading of the window (the last first), and the position of the last numbered row at or before t; the peak:
	-- the highest of them, the earliest of equals
	local hi = lastAtOrBefore(numbered, dt, t)
	local inWindow, best = {}, nil                     -- positions in `numbered` of the readings
	for k = hi, 1, -1 do
		local i = numbered[k]
		if dt[i] < from then break end
		step()
		if d.m[i] == m and notHolding(d.s[i], dp[i]) then
			inWindow[#inWindow + 1] = k
			if not best or dp[i] >= dp[best] then best = i end
		end
	end
	if not best then
		for _, g in ipairs(gaps) do
			if g.u == loss.to and g.reason then return seriesNa(cells, "na", g.reason) end
		end
		seriesNa(cells, "insufficient", "no-readings")
		gaps[#gaps + 1] = { kind = "noreading", from = from, to = t, u = loss.to }
		return
	end
	local unknown = cells.unknown.value
	cells.peak = percentCell("peak", dp[best], { t = dt[best], before = t - dt[best] }, unknown > 0 and unknown or nil)

	local k, why, reason, at = runBack(s, d, ctx, unit, loss, hi, from, step)
	local run = {}                                     -- the readings of the run, ascending
	for j = #inWindow, 1, -1 do
		if inWindow[j] >= k then run[#run + 1] = numbered[inWindow[j]] end
	end
	local cutShort = why ~= nil and why ~= "first"
	cells.run = cell("run", "calculated", { from = run[1] and dt[run[1]] or nil, readings = #run, why = why, reason = reason,
		at = at }, { cut = cutShort or nil })
	if #run >= 2 then return runCells(d, run, cells) end
	-- no reading after the last gap: Not available with the gap's reason; one reading: Insufficient data. The
	-- peak stays, over every reading of the window (§11.7).
	local status, r = "insufficient", "few-values"
	if #run == 0 and cutShort then status, r = "na", reason end
	for _, key in ipairs({ "start", "finish", "margin", "change", "trend" }) do cells[key] = missing(key, status, r) end
end

---------------------------------------------------------------------------------------------------------------------
-- The other facts of the window (§11.6)
---------------------------------------------------------------------------------------------------------------------
local function touches(st, a, b)
	return st[1] <= b and (st[2] > a or (st[2] == a and st[1] == a))
end

-- The states of unit u on mob m that touch [a, b], in order: fn(st) for each.
local function eachState(hooks, u, m, a, b, fn)
	local list = hooks.states[u * 100 + m]
	if not list then return end
	local lo, hi = 1, #list
	while lo <= hi do                                  -- the first one ending at or after a
		local mid = floor((lo + hi) / 2)
		if list[mid][2] < a then lo = mid + 1 else hi = mid - 1 end
	end
	for i = lo, #list do
		local st = list[i]
		if st[1] > b then break end
		if touches(st, a, b) then fn(st) end
	end
end

local function stateCell(hooks, u, m, a, b)
	local list = {}
	eachState(hooks, u, m, a, b, function(st) list[#list + 1] = { state = st[3], from = st[1], to = st[2] } end)
	return list
end

local function othersCell(d, acc, hooks, loss, a, b, values, step)
	local units, m = acc.units, loss.mob
	local found = {}
	for u, unit in ipairs(units) do
		if u ~= loss.to and u ~= loss.from then
			local level = 0
			step()
			eachState(hooks, u, m, a, b, function(st)
				if LEVEL[st[3]] and LEVEL[st[3]] > level then level = LEVEL[st[3]] end
			end)
			if level > 0 then
				local entry = { u = u, state = level == 2 and "D" or "W" }
				if values then
					local rows = unit.numbered
					for k = lastAtOrBefore(rows, d.t, b), 1, -1 do
						local i = rows[k]
						if d.t[i] < a then break end
						step()
						if d.m[i] == m and (not entry.p or d.p[i] >= entry.p) then entry.p, entry.t = d.p[i], d.t[i] end
					end
					if entry.p then entry.pct = entry.p / 10 end
				end
				found[#found + 1] = entry
			end
		end
	end
	local function rank(e)
		local unit = units[e.u]
		return (unit.me and 1) or (unit.role == "TANK" and 2) or 3
	end
	sort(found, function(x, y)
		local rx, ry = rank(x), rank(y)
		if rx ~= ry then return rx < ry end
		return x.u < y.u
	end)
	local shown = {}
	for i = 1, min(#found, AggroLoss.MAX_OTHERS) do shown[i] = found[i] end
	return { list = shown, more = max(#found - AggroLoss.MAX_OTHERS, 0), total = #found }
end

-- The alerts, tips and deaths recorded in [a, b].
local function windowEvents(d, a, b, step)
	local Session = ns.Session
	local alerts, tips, deaths = {}, {}, {}
	local events = d.events
	for i = firstEvent(events, a), #events do
		local e = events[i]
		if e.t > b then break end
		step()
		if e.k == "L" then
			local raw = e.raw or "--"
			alerts[#alerts + 1] = { t = e.t, kind = ALERT_NAME[e.a] or "other", u = e.u, m = e.m, muted = e.c == "1",
				category = nameOf(Session.CATEGORY_CODE, raw:sub(1, 1)),
				confidence = nameOf(Session.CONFIDENCE_CODE, raw:sub(2, 2)) }
		elseif e.k == "H" then
			tips[#tips + 1] = { t = e.t, rule = nameOf(Session.RULE_CODE, e.a), category = nameOf(Session.CATEGORY_CODE, e.b),
				confidence = nameOf(Session.CONFIDENCE_CODE, e.c) }
		elseif e.k == "D" then
			deaths[#deaths + 1] = { t = e.t, u = e.u > 0 and e.u or nil, m = e.u == 0 and e.m or nil }
		end
	end
	return alerts, tips, deaths
end

-- What came after: the next A of the mob in the period, or the end of the period, of the mob's watch or of the session.
local function afterCell(s, ctx, hooks, acc, h, nextA, period)
	local t, m = h.t, h.m
	local periodEnd = period and period.to or acc.last
	if nextA and nextA.t <= periodEnd then
		local value = { held = nextA.t - t, ends = "next", u = nextA.u, tank = nextA.e.a == "1",
			loss = nextA.e.a == "0" or nil }
		return cell("after", "calculated", value)
	end
	local watchEnd
	for _, w in ipairs(hooks.watched) do
		if w[3] == m and w[1] <= t and w[2] >= t then watchEnd = w[2] end
	end
	local value, lower = { held = nil }, false
	local stop = periodEnd
	if watchEnd and watchEnd < periodEnd then
		stop, value.ends, lower = watchEnd, "target", true
	elseif period and not period.closed and s.state == "interrupted" then
		value.ends, lower = "interrupted", true
	else
		value.ends = "combat"
	end
	if ctx.eventsCut and ctx.eventsCut <= stop then value.ends, lower, stop = "events", true, max(ctx.eventsCut, t) end
	value.held = max(stop - t, 0)
	return cell("after", lower and "estimated" or "calculated", value, { lower = lower or nil })
end

---------------------------------------------------------------------------------------------------------------------
-- The entries
---------------------------------------------------------------------------------------------------------------------
local function isPet(unit)
	if unit.pet then return true end
	local token = type(unit.token) == "string" and unit.token or ""
	return token == "pet" or token:match("^partypet%d+$") ~= nil or token:match("^raidpet%d+$") ~= nil
end

-- Where the window of the holder event `h` starts and what cut it (§11.4): the start of the combat `period`, of the
-- watch of the mob or of the holder before, `prevA`; the latest of them, and the first named of equal times.
local function windowOf(ctx, h, i, period, prevA)
	local start, cut = h.t - AggroLoss.WINDOW, nil
	local function cutAt(from, name)
		if from and from.t > start then start, cut = from.t, name end
	end
	cutAt(period, "combat")
	cutAt(mobStartOf(ctx, h.m, i), "target")
	cutAt(prevA, "holder")
	return max(start, 0), cut
end

local function entry(s, d, ctx, acc, h, prevA, nextA, step)
	local hooks = acc.hooks
	local t, m, e = h.t, h.m, h.e
	local i = ctx.pos[e] or 0
	local period = periodOf(ctx, i)
	local from = acc.units[e.v] and e.v or nil
	local start, cut = windowOf(ctx, h, i, period, prevA)

	local kind = "first"
	if from then kind = "from"
	elseif period and period.a == "r" and not prevA then kind = "reload" end

	local loss = {
		t = t, mob = m, to = h.u, from = from, kind = kind, pet = isPet(acc.units[h.u]) or nil,
		toTank = e.a == "1", fromTank = from ~= nil and e.b == "1",
		pull = period and period.n or nil,
		after = kind == "reload" and s.after or nil,
		window = { start, t }, cut = cut, cells = {}, missing = {},
	}
	local cells = loss.cells

	-- what is missing in the window, and the outcome (§11.7, §11.8)
	local gaps = loss.missing
	wholeGaps(s, ctx, start, t, gaps)
	unitGaps(d, acc.units[h.u], h.u, m, start, t, gaps, step)
	if from then unitGaps(d, acc.units[from], from, m, start, t, gaps, step) end
	local outcome, noneReason = windowOutcome(s, ctx, start, t)
	loss.outcome = outcome

	local taker = {}
	for _, g in ipairs(gaps) do
		if g.u == nil or g.u == h.u then taker[#taker + 1] = g end
	end
	cells.unknown = cell("unknown", "calculated", unknownTime(taker, ns.Report.Intervals))

	if outcome == "limit" then
		seriesNa(cells, "na", "limit")
	elseif outcome == "state" then
		seriesNa(cells, "na", "state-only")
	elseif outcome == "none" then
		seriesNa(cells, "na", noneReason)
	elseif t - start < AggroLoss.MIN_WINDOW then
		seriesNa(cells, "insufficient", "short-window")
	else
		readings(s, d, ctx, acc, { t = t, mob = m, to = h.u }, start, gaps, cells, step)
	end
	sortMissing(gaps)

	-- the states (§11.6): thresholds in values, game states in state only
	local basis = (outcome == "mixed" and "mixed") or (outcome == "state" and "game") or "thresholds"
	local category = outcome == "state" and "detected" or "calculated"
	if outcome == "none" then
		cells.state = missing("state", "na", noneReason)
		cells.others = missing("others", "na", noneReason)
	else
		cells.state = cell("state", category, stateCell(hooks, h.u, m, start, t), { basis = basis })
		cells.others = cell("others", category, othersCell(d, acc, hooks, { to = h.u, from = from, mob = m }, start, t,
			outcome == "values" or outcome == "mixed", step), { basis = basis })
	end

	if from then
		local since = prevA and prevA.u == from and prevA.t or nil
		cells.holder = cell("holder", "detected", { u = from, tank = e.b == "1", since = since },
			{ sinceCategory = since and "calculated" or nil })
	else
		cells.holder = missing("holder", "unknown", kind == "reload" and "reload" or "no-earlier-holder")
		if kind == "reload" then cells.holder.after = s.after end
	end

	local alerts, tips, deaths = windowEvents(d, start, t, step)
	cells.alerts = cell("alerts", "detected", alerts)
	cells.tips = cell("tips", "detected", tips)
	cells.deaths = cell("deaths", "detected", deaths)
	cells.after = afterCell(s, ctx, hooks, acc, h, nextA, period)
	cells.cause = cause()
	return loss
end

-- report.aggroLost (SPEC-05 §11.10). `acc` is the accumulator of Report.Compute(s, d, step, AggroLoss.Hooks()).
function AggroLoss.Compute(s, d, report, step, acc)
	step = step or noop
	local hooks = acc.hooks
	local out = { count = #acc.losses, lower = acc.eventsCut or nil, eventsCut = nil, list = {} }
	if not report.readable.any then
		out.count, out.status, out.reason = nil, "na", acc.reason
		return out
	end
	local ctx = scan(s, d, acc.last, step)
	out.eventsCut = ctx.eventsCut

	-- the holders of each mob in event order: the A before and after each loss, in the same combat period
	local holders = hooks.holders
	local prev, nextOf, lastOf = {}, {}, {}
	for k, h in ipairs(holders) do
		local before = lastOf[h.m]
		if before then
			local pb, ph = periodOf(ctx, ctx.pos[before.e] or 0), periodOf(ctx, ctx.pos[h.e] or 0)
			if pb == ph then
				prev[k] = before
				nextOf[before] = h
			end
		end
		lastOf[h.m] = h
		step()
	end
	for k, h in ipairs(holders) do
		if h.e.a == "0" then
			out.list[#out.list + 1] = entry(s, d, ctx, acc, h, prev[k], nextOf[h], step)
			step()
		end
	end
	return out
end

---------------------------------------------------------------------------------------------------------------------
-- Words (§11.11, M10.3; ADR 0003, 0009; AL-02, AL-03, AL-06): only recorded and calculated facts, each with its
-- category; no cause and no blame; the trend is an estimate and the note on the relative percentages says "may"
---------------------------------------------------------------------------------------------------------------------
local STATUS_KEY = { na = "REPORT_NA", insufficient = "REPORT_INSUFFICIENT", unknown = "REPORT_UNKNOWN" }
local CATEGORY_KEY = { detected = "CAT_DETECTED", calculated = "CAT_CALCULATED", estimated = "CAT_ESTIMATED",
	predicted = "CAT_PREDICTED", unknown = "CAT_UNKNOWN" }
local CATEGORY_NOTE = { detected = "REPORTS_NOTE_DETECTED", calculated = "REPORTS_NOTE_CALCULATED",
	estimated = "REPORTS_NOTE_ESTIMATED", unknown = "REPORTS_NOTE_UNKNOWN" }
local CONFIDENCE_KEY = { high = "CONF_HIGH", medium = "CONF_MEDIUM", low = "CONF_LOW" }
local ALERT_KEY = { warning = "REPORT_ALERT_WARNING", danger = "REPORT_ALERT_DANGER", aggro = "REPORT_ALERT_AGGRO",
	margin = "REPORT_ALERT_MARGIN", lost = "REPORT_ALERT_LOST", pet = "REPORT_ALERT_PET", other = "REPORT_ALERT_OTHER" }
local STATE_KEY = { S = "TIMELINE_STATE_SAFE", W = "TIMELINE_STATE_WARNING", D = "TIMELINE_STATE_DANGER",
	U = "TIMELINE_STATE_UNKNOWN" }
local CUT_KEY = { combat = "AGGROLOST_CUT_COMBAT", target = "AGGROLOST_CUT_TARGET", holder = "AGGROLOST_CUT_HOLDER" }
-- the reasons that are not the report's or the timeline's
AggroLoss.REASON_KEYS = {
	["no-readings"] = "AGGROLOST_WHY_NO_READINGS", ["short-window"] = "AGGROLOST_WHY_SHORT",
	["few-values"] = "AGGROLOST_WHY_FEW", ["no-combat-log"] = "AGGROLOST_WHY_NO_LOG",
	["state-only"] = "REPLAY_WHY_STATE_ONLY", limit = "REPLAY_WHY_LIMIT", tick = "REPLAY_WHY_TICK",
	combat = "REPLAY_WHY_COMBAT", target = "REPLAY_WHY_TARGET", mob = "REPLAY_WHY_TARGET", exit = "REPLAY_WHY_EXIT",
	far = "TIMELINE_WHY_STALE",
}

local function categoryName(category) return ns.L[CATEGORY_KEY[category] or "CAT_UNKNOWN"] end
local function tagged(text, category) return ns.L.TIP_TAGGED:format(text, categoryName(category)) end
local function timeText(t) return ns.Timeline.TimeText(t) end
local function seconds(tenths) return ns.Report.Seconds(tenths) end

function AggroLoss.ReasonText(reason)
	local key = AggroLoss.REASON_KEYS[reason or ""]
	if key then return ns.L[key] end
	return ns.Timeline.ReasonText(reason)
end

local function unitOf(report, u)
	for _, unit in ipairs(report.units) do
		if unit.index == u then return unit end
	end
	return nil
end

local function name(report, u) return ns.Report.UnitName(report, u) end

-- The unit that took the enemy: a pet says so beside its name.
local function takerName(report, loss)
	local text = name(report, loss.to)
	if not loss.pet then return text end
	if text == ns.L.EXPORT_YOUR_PET then return text end      -- the replaced name of the export already says it
	local unit = unitOf(report, loss.to)
	return ns.L[unit and unit.token == "pet" and "AGGROLOST_YOUR_PET" or "AGGROLOST_PET"]:format(text)
end

local function tankName(report, u, tank)
	local text = name(report, u)
	if tank then return ns.L.AGGROLOST_TANK:format(text) end
	return text
end

function AggroLoss.Find(report, t, u)
	local model = report and report.aggroLost
	for k, loss in ipairs(model and model.list or {}) do
		if loss.t == t and loss.to == u then return loss, k end
	end
	return nil
end

function AggroLoss.Title(report, loss)
	local L = ns.L
	local mob = ns.Report.MobName(report, loss.mob)
	if loss.pull then return L.AGGROLOST_TITLE_PULL:format(timeText(loss.t), mob, loss.pull) end
	return L.AGGROLOST_TITLE:format(timeText(loss.t), mob)
end

function AggroLoss.Headline(report, loss)
	local L, who = ns.L, takerName(report, loss)
	if loss.kind == "from" then return L.AGGROLOST_FROM:format(who, tankName(report, loss.from, loss.fromTank)) end
	if loss.kind == "reload" then return L.AGGROLOST_RELOAD:format(who) end
	return L.AGGROLOST_FIRST:format(who)
end

-- "In the 5.0 s before (1:07.4–1:12.4)", and with a cut what cut it
function AggroLoss.WindowText(_, loss)
	local L = ns.L
	local a, b = loss.window[1], loss.window[2]
	if loss.cut then
		return L.AGGROLOST_WINDOW_CUT:format(seconds(b - a), L[CUT_KEY[loss.cut]], timeText(a), timeText(b))
	end
	return L.AGGROLOST_WINDOW:format(seconds(b - a), timeText(a), timeText(b))
end

-- The extra note of an outcome (§11.8); nil for values and mixed.
function AggroLoss.OutcomeNote(_, loss)
	local L = ns.L
	if loss.outcome == "state" then return L.AGGROLOST_NOTE_STATE end
	if loss.outcome == "none" then
		return L.AGGROLOST_NOTE_NONE:format(seconds(loss.window[2] - loss.window[1]),
			AggroLoss.ReasonText(loss.cells.peak.reason))
	end
	if loss.outcome == "limit" then
		for _, g in ipairs(loss.missing) do
			if g.kind == "limit" then return L.AGGROLOST_NOTE_LIMIT:format(timeText(g.start or g.from)) end
		end
	end
	return nil
end

local function relative(report, loss)
	if loss.from then return ns.L.AGGROLOST_RELATIVE:format(name(report, loss.to), name(report, loss.from)) end
	return ns.L.AGGROLOST_RELATIVE_UNKNOWN:format(name(report, loss.to))
end

-- The cause, always (AL-02), and with percentages the note on what they are relative to (§11.9).
function AggroLoss.Notes(report, loss)
	local lines = { ns.L.AGGROLOST_CAUSE }
	if loss.cells.peak.status == "ok" then lines[2] = relative(report, loss) end
	return lines
end

-- "Not available · secret value"
local function absent(c)
	local L = ns.L
	local text = L[STATUS_KEY[c.status] or "REPORT_UNKNOWN"]
	if c.reason then text = L.AGGROLOST_PAIR:format(text, AggroLoss.ReasonText(c.reason)) end
	return text
end

local function percent(value, lower)
	local text = ns.L.TIMELINE_PERCENT:format(value)
	if lower then return ns.L.REPORT_AT_LEAST:format(text) end
	return text
end

local words = {}

function words.after(report, loss, c)
	local L, v, who = ns.L, c.value, name(report, loss.to)
	local held = seconds(v.held)
	if v.ends == "next" then
		local key = v.u == loss.from and "AGGROLOST_AFTER_BACK" or "AGGROLOST_AFTER_NEXT"
		return L[key]:format(who, held, tankName(report, v.u, v.tank))
	end
	if v.ends == "target" then return L.AGGROLOST_AFTER_TARGET:format(who, held) end
	if v.ends == "interrupted" then return L.AGGROLOST_AFTER_INTERRUPTED:format(who, held) end
	if v.ends == "events" then return L.AGGROLOST_AFTER_EVENTS:format(who, held) end
	return L.AGGROLOST_AFTER_COMBAT:format(who, held)
end

function words.peak(_, loss, c)
	local L = ns.L
	local text
	if c.status ~= "ok" then
		text = absent(c)
	else
		local v = c.value
		text = L.AGGROLOST_PEAK:format(percent(v.pct, c.lower), timeText(v.t), seconds(v.before))
	end
	local unknown = loss.cells.unknown.value
	if unknown and unknown > 0 then
		text = L.AGGROLOST_PAIR:format(text, L.AGGROLOST_UNKNOWN_TIME:format(seconds(unknown)))
	end
	return text
end

function words.readings(_, loss, c)
	local L, cells = ns.L, loss.cells
	if c.status ~= "ok" then return absent(c) end
	local a, b = c.value, cells.finish.value
	local text = L.AGGROLOST_READINGS:format(percent(a.pct, c.lower), timeText(a.t),
		percent(b.pct, cells.finish.lower), timeText(b.t))
	local run = cells.run
	if run.status == "ok" and run.cut and run.value.from then
		text = text .. "\n" .. L.AGGROLOST_RUN_FROM:format(timeText(run.value.from),
			AggroLoss.ReasonText(run.value.reason))
	end
	return text
end

function words.change(_, _, c)
	local L = ns.L
	if c.status ~= "ok" then return absent(c) end
	local v = c.value
	if v.rise then return L.AGGROLOST_CHANGE:format(v.points, seconds(v.span)) end
	return L.AGGROLOST_NO_RISE:format(v.points)
end

function words.margin(_, _, c)
	if c.status ~= "ok" then return absent(c) end
	return ns.L.AGGROLOST_MARGIN:format(c.value.from, c.value.to)
end

function words.trend(_, _, c)
	local L = ns.L
	if c.status ~= "ok" then return absent(c) end
	local v = c.value
	return L.AGGROLOST_TREND:format(v.slope, L[CONFIDENCE_KEY[v.confidence] or "CAT_UNKNOWN"], v.n)
end

function words.states(report, loss, c)
	local L = ns.L
	if c.status ~= "ok" then return absent(c) end
	local parts, safe = {}, false
	for _, st in ipairs(c.value) do
		if st.state == "S" then
			safe = true
		else
			parts[#parts + 1] = L.AGGROLOST_STATE_FROM:format(L[STATE_KEY[st.state] or "TIMELINE_STATE_UNKNOWN"],
				timeText(st.from))
		end
	end
	local who = name(report, loss.to)
	if #parts > 0 then return L.AGGROLOST_STATES:format(who, concat(parts, ", ")) end
	if safe then return L.AGGROLOST_SAFE:format(who) end
	return L.AGGROLOST_NO_STATE
end

function words.holder(report, _, c)
	local L = ns.L
	if c.status ~= "ok" then
		return L[c.reason == "reload" and "AGGROLOST_HOLDER_RELOAD" or "AGGROLOST_HOLDER_NONE"]
	end
	local v = c.value
	local who = tankName(report, v.u, v.tank)
	if v.since then return L.AGGROLOST_HELD_SINCE:format(who, timeText(v.since)) end
	return L.AGGROLOST_HELD:format(who)
end

function words.others(report, _, c)
	local L = ns.L
	if c.status ~= "ok" then return absent(c) end
	local v = c.value
	if v.total == 0 then return L.AGGROLOST_NO_OTHERS end
	local parts = {}
	for _, e in ipairs(v.list) do
		local unit = unitOf(report, e.u)
		local who = unit and unit.me and L.UNIT_YOU or name(report, e.u)
		local state = L[STATE_KEY[e.state]]
		if e.pct then state = L.AGGROLOST_STATE_PCT:format(state, percent(e.pct)) end
		parts[#parts + 1] = L.TIP_TAGGED:format(who, state)
	end
	local text = concat(parts, ", ")
	if v.more > 0 then text = L.AGGROLOST_AND_MORE:format(text, v.more) end
	return text
end

-- Alerts, tips and deaths in order of time, MAX_LIST of them at most (§11.6); each alert and tip with its recorded
-- category and confidence.
function words.events(report, loss, _, all)
	local L, cells = ns.L, loss.cells
	local list = {}
	local function add(t, text) list[#list + 1] = { t, #list, text } end
	local function recorded(text, e)
		return L.AGGROLOST_RECORDED:format(text, categoryName(e.category),
			L[CONFIDENCE_KEY[e.confidence] or "CAT_UNKNOWN"])
	end
	for _, e in ipairs(cells.alerts.value) do
		local who = (e.u and e.u > 0) and name(report, e.u) or ns.Report.MobName(report, e.m)
		local text = L.AGGROLOST_ALERT:format(L[ALERT_KEY[e.kind] or "REPORT_ALERT_OTHER"], who, timeText(e.t))
		if e.muted then text = L.TIMELINE_MUTED:format(text) end
		add(e.t, recorded(text, e))
	end
	for _, e in ipairs(cells.tips.value) do
		add(e.t, recorded(L.AGGROLOST_TIP:format(tostring(e.rule), timeText(e.t)), e))
	end
	for _, e in ipairs(cells.deaths.value) do
		add(e.t, e.u and L.AGGROLOST_DIED:format(name(report, e.u), timeText(e.t))
			or L.AGGROLOST_TARGET_DIED:format(timeText(e.t)))
	end
	sort(list, function(x, y)
		if x[1] ~= y[1] then return x[1] < y[1] end
		return x[2] < y[2]
	end)
	local lines = {}
	local most = all and #list or AggroLoss.MAX_LIST
	for i = 1, min(#list, most) do lines[i] = list[i][3] end
	if #list > most then lines[#lines + 1] = L.TIMELINE_MORE:format(#list - most) end
	if #cells.alerts.value == 0 and #cells.tips.value == 0 then lines[#lines + 1] = L.AGGROLOST_NO_ALERTS end
	if #cells.deaths.value == 0 then lines[#lines + 1] = L.AGGROLOST_NO_DEATHS end
	return concat(lines, "\n")
end

-- The missing data of the window, in the words of the replay (§5.3).
function words.missing(report, loss)
	local L, lines = ns.L, {}
	local why = ns.Timeline.ReasonText
	for _, g in ipairs(loss.missing) do
		local from, to = timeText(g.from), timeText(g.to)
		local text
		if g.kind == "noreading" then text = L.REPLAY_MISSING_UNIT_WINDOW:format(name(report, g.u))
		elseif g.u then text = L.REPLAY_MISSING_UNIT:format(name(report, g.u), from, to, why(g.reason))
		elseif g.kind == "mode" then text = L.REPLAY_MISSING_MODE:format(from, to, why(g.reason))
		elseif g.kind == "state" then text = L.REPLAY_MISSING_STATE:format(from, to)
		elseif g.kind == "tick" then text = L.REPLAY_MISSING_TICK:format(from, to)
		else text = L.REPLAY_MISSING_LIMIT:format(timeText(g.start or g.from)) end
		lines[#lines + 1] = text
	end
	if #lines == 0 then return L.REPLAY_MISSING_NONE end
	return concat(lines, "\n")
end

-- The rows of a card: the key of the words, the cell whose status and category it shows (none: its own), the label
-- (none: the readings of the unit by name).
AggroLoss.ROWS = {
	{ "after", "after", "AGGROLOST_ROW_AFTER" }, { "peak", "peak", "AGGROLOST_ROW_PEAK" }, { "readings", "start" },
	{ "change", "change", "AGGROLOST_ROW_CHANGE" }, { "margin", "margin", "AGGROLOST_ROW_MARGIN" },
	{ "trend", "trend", "AGGROLOST_ROW_TREND" }, { "states", "state", "AGGROLOST_ROW_STATES" },
	{ "holder", "holder", "AGGROLOST_ROW_HOLDER" }, { "others", "others", "AGGROLOST_ROW_OTHERS" },
	{ "events", "alerts", "AGGROLOST_ROW_EVENTS" }, { "missing", false, "AGGROLOST_ROW_MISSING" },
}

local function rowOf(report, loss, spec, all)
	local key, source, label = spec[1], spec[2], spec[3]
	local c = source and loss.cells[source] or nil
	local row = { key = key, text = words[key](report, loss, c, all), extra = {},
		label = label and ns.L[label] or ns.L.AGGROLOST_ROW_READINGS:format(name(report, loss.to)) }
	if c then
		row.status, row.reason, row.lower = c.status, c.reason, c.lower
		row.category = c.status == "ok" and c.category or "unknown"
	else
		row.status = "ok"
		row.category = #loss.missing > 0 and "unknown" or "detected"
	end
	local ok, extra = row.status == "ok", row.extra
	if key == "readings" and ok and loss.cells.finish.lower then row.category, row.lower = "estimated", true end
	if (key == "states" or key == "others") and ok then extra[#extra + 1] = ns.Report.BasisText(report, c.basis) end
	if key == "trend" and ok then row.dim = c.value.confidence == "low" or nil end
	if key == "holder" and ok and c.value.since then
		extra[#extra + 1] = ns.L.REPORTS_TIP_TIME:format(categoryName(c.sinceCategory))
	end
	if (key == "peak" or key == "readings") and ok then extra[#extra + 1] = relative(report, loss) end
	return row
end

function AggroLoss.Rows(report, loss, all)
	local rows = {}
	for i, spec in ipairs(AggroLoss.ROWS) do rows[i] = rowOf(report, loss, spec, all) end
	return rows
end

function AggroLoss.Text(_, _, row) return ns.L.TIMELINE_STATE:format(row.label, tagged(row.text, row.category)) end

function AggroLoss.Tooltip(report, loss, row)
	local L = ns.L
	-- `tokens`: the secondary lines (UI/Widgets/Tooltip.lua)
	local lines = { row.label, L.REPORTS_TIP_CATEGORY:format(categoryName(row.category)),
		L[CATEGORY_NOTE[row.category] or "REPORTS_NOTE_UNKNOWN"], tokens = { [3] = "text-2" } }
	local function note(text)
		lines[#lines + 1] = text
		lines.tokens[#lines] = "text-2"
	end
	if row.status ~= "ok" and row.reason then lines[#lines + 1] = AggroLoss.ReasonText(row.reason) end
	if row.lower then note(L.REPORTS_TIP_LOWER) end
	for _, line in ipairs(row.extra) do note(line) end
	note(AggroLoss.WindowText(report, loss))
	return lines
end

function AggroLoss.MarkerLines(report, loss)
	local L, cells = ns.L, loss.cells
	local function of(c) return c.status == "ok" and c.category or "unknown" end
	local second = tagged(words.change(report, loss, cells.change), of(cells.change))
	if cells.trend.status == "ok" then
		second = L.AGGROLOST_PAIR:format(second,
			tagged(words.trend(report, loss, cells.trend), of(cells.trend)))
	end
	return {
		L.AGGROLOST_MARKER_PEAK:format(tagged(words.peak(report, loss, cells.peak), of(cells.peak))),
		second,
		L.AGGROLOST_CAUSE,
		tokens = { [3] = "text-2" },
	}
end

---------------------------------------------------------------------------------------------------------------------
-- /atw debug (§11.13): only with the switch on; counts and costs, never a name, a zone or a mob
---------------------------------------------------------------------------------------------------------------------
function AggroLoss.DebugLines(lines)
	if not on() then return lines end
	local st = AggroLoss.stats
	if not st then
		lines[#lines + 1] = "aggro lost: on, no report built yet"
	else
		lines[#lines + 1] = ("aggro lost: on, %d losses in the last report, computed in %s over %d frames"):format(
			st.losses, st.ms and ("%.1f ms"):format(st.ms) or "unknown ms", st.frames)
	end
	return lines
end

if ns.addon then ns.addon.AggroLoss = AggroLoss end
