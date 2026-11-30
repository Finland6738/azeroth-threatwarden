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
-- `no-combat-log`. The words are M10.3's (keys AGGROLOST_*); this file only gives the facts.
--
--   AggroLoss.On()                         the switches `aggrolost` and `reports` are both on
--   AggroLoss.Hooks()                      the hooks Report.Compute needs for the losses (states, watched periods,
--                                          holders, the rows without a number): pass them, then Compute
--   AggroLoss.Compute(s, d, report, step, acc)   report.aggroLost (SPEC-05 §11.10) from the same decoding `d` and the
--                                          accumulator `acc` of that Report.Compute; `step` is called once per event,
--                                          loss and row looked at, so the work is cut into frames like the report's
--
-- Report.Build calls both with the switch on, in its own slices (ADR 0022); the result lives and dies with the report.
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local AggroLoss = {}
ns.AggroLoss, ns.modules.AggroLoss = AggroLoss, AggroLoss

local type, pairs, ipairs, floor, max, min, sort = type, pairs, ipairs, math.floor, math.max, math.min, table.sort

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
local CUT_RANK = { combat = 1, target = 2, holder = 3 }

local function on()
	local F = ns.Features
	return F ~= nil and F.On("aggrolost") and F.On("reports")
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
local function cell(key, category, value, extra)
	local out = { key = key, category = category, status = "ok", value = value }
	if extra then for k, v in pairs(extra) do out[k] = v end end
	return out
end

local function missing(key, status, reason)
	return { key = key, category = "unknown", status = status, reason = reason }
end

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
				open = { from = t, a = e.a, i = i, to = nil, n = #periods + 1 }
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

-- The modes in [a, b] (the mode at a for an empty window): values, state, none present, and the last none's reason.
local function modesIn(ctx, a, b)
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
	return hasV, hasS, hasN, reason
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

local function readings(s, d, ctx, acc, loss, from, gaps, cells, step)
	local unit = acc.units[loss.to]
	local numbered, others, dt, dp, ds, dm = unit.numbered, unit.others, d.t, d.p, d.s, d.m
	local t, m = loss.t, loss.mob

	-- every reading of the window (ascending), and the position of the last numbered row at or before t
	local hi = lastAtOrBefore(numbered, dt, t)
	local inWindow = {}                                -- positions in `numbered` of the readings
	for k = hi, 1, -1 do
		local i = numbered[k]
		if dt[i] < from then break end
		step()
		if dm[i] == m and notHolding(ds[i], dp[i]) then inWindow[#inWindow + 1] = k end
	end
	if #inWindow == 0 then
		local reason
		for _, g in ipairs(gaps) do
			if g.u == loss.to then reason = g.reason break end
		end
		if reason then
			seriesNa(cells, "na", reason)
		else
			seriesNa(cells, "insufficient", "no-readings")
			gaps[#gaps + 1] = { kind = "noreading", from = from, to = t, u = loss.to }
		end
		return
	end

	-- the peak: the highest of all the readings of the window, the earliest of equals
	local best
	for j = #inWindow, 1, -1 do
		local i = numbered[inWindow[j]]
		if not best or dp[i] > dp[best] then best = i end
	end
	local p = dp[best]
	local top = p >= ns.Session.MAX_N
	cells.peak = cell("peak", top and "estimated" or "detected", { pct = p / 10, t = dt[best], before = t - dt[best] },
		{ lower = top or nil, unknownTime = cells.unknown.value > 0 and cells.unknown.value or nil })

	-- the run: from the last numbered row back while the segments hold (Timeline's rule, §4.3)
	local Timeline = ns.Timeline
	local rec = type(s.rec) == "table" and s.rec or {}
	local hz = (type(rec.hz) == "number" and rec.hz > 0) and rec.hz or 2
	local join = max(30 / hz, 10)
	local k, why, reason, at = hi, nil, nil, nil
	local exits = ctx.exits[loss.to]
	local lastRow = numbered[hi]
	if lastRow and dt[lastRow] >= from then
		-- what lies between the last reading and the loss: a gap there leaves no run at all (§11.7)
		local o = others[firstIndexAfter(others, lastRow)]
		local kind, w = Timeline.Between(dt[lastRow], t, o ~= nil and dt[o] <= t, ctx.bt, ctx.bk, exits, join)
		if dm[lastRow] ~= m then kind, w = "none", "mob" end
		if kind == "none" then
			why, at, k = w, dt[lastRow], hi + 1
			reason = breakReason(d, ctx, w, others[lastAtOrBefore(others, dt, t)], dt[lastRow], t)
		end
	end
	while not why and k > 1 do
		local prev, i = numbered[k - 1], numbered[k]
		if dt[prev] < from then break end
		step()
		local o = others[firstIndexAfter(others, prev)]
		local kind, w = Timeline.Segment(d, prev, i, o ~= nil and o < i, ctx.bt, ctx.bk, exits, join)
		if kind == "none" then
			why, at = w, dt[prev]
			reason = breakReason(d, ctx, w, others[firstIndexAfter(others, i) - 1], dt[prev], dt[i])
			break
		end
		k = k - 1
	end
	if k == 1 and not why and dt[numbered[1]] >= from then why, reason = "first", "first" end

	local run = {}                                     -- the readings of the run, ascending
	for j = #inWindow, 1, -1 do
		if inWindow[j] >= k then run[#run + 1] = numbered[inWindow[j]] end
	end
	local runFrom = run[1] and dt[run[1]] or nil
	cells.run = cell("run", "calculated", { from = runFrom, readings = #run, why = why, reason = reason, at = at },
		{ cut = (why ~= nil and why ~= "first") or nil })   -- "first": nothing was before, nothing is missing

	if #run < 2 then
		-- no reading after the last gap: Not available with the gap's reason; one reading: Insufficient data. The
		-- peak stays, over every reading of the window (§11.7).
		local status, r = "insufficient", "few-values"
		if #run == 0 and why and why ~= "first" then status, r = "na", reason end
		for _, key in ipairs({ "start", "finish", "margin", "change", "trend" }) do cells[key] = missing(key, status, r) end
		return
	end
	local first, last = run[1], run[#run]
	local function reading(key, i)
		local q = dp[i]
		local high = q >= ns.Session.MAX_N
		return cell(key, high and "estimated" or "detected", { pct = q / 10, t = dt[i] }, { lower = high or nil })
	end
	cells.start = reading("start", first)
	cells.finish = reading("finish", last)
	cells.margin = cell("margin", "calculated", { from = (1000 - dp[first]) / 10, to = (1000 - dp[last]) / 10 })
	cells.change = cell("change", "calculated", { points = (dp[last] - dp[first]) / 10, span = dt[last] - dt[first],
		rise = dp[last] > dp[first] })
	local ts, ps = {}, {}
	for j, i in ipairs(run) do ts[j], ps[j] = dt[i] / 10, dp[i] / 10 end
	local slope, confidence, n, r2 = ns.ThreatCalc.TrendOf(ts, ps, 1, #run)
	if slope then
		cells.trend = cell("trend", "estimated", { slope = slope, confidence = confidence, n = n, r2 = r2 })
	else
		cells.trend = missing("trend", "insufficient", "few-values")
	end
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

local function entry(s, d, ctx, acc, report, h, prevA, nextA, step)
	local I = ns.Report.Intervals
	local hooks = acc.hooks
	local t, m, e = h.t, h.m, h.e
	local i = ctx.pos[e] or 0
	local period = periodOf(ctx, i)
	local from = acc.units[e.v] and e.v or nil

	-- the window (§11.4)
	local base = t - AggroLoss.WINDOW
	local start, cut = base, nil
	local function cutAt(x, name)
		if x and x > base and (x > start or (x == start and cut and CUT_RANK[name] < CUT_RANK[cut])) then
			start, cut = x, name
		end
	end
	if period then cutAt(period.from, "combat") end
	local ms = mobStartOf(ctx, m, i)
	if ms then cutAt(ms.t, "target") end
	if prevA then cutAt(prevA.t, "holder") end
	if start < 0 then start = 0 end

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
	local hasV, hasS, hasN, noneReason = modesIn(ctx, start, t)
	local outcome
	if type(s.trunc) == "number" and s.trunc <= start then outcome = "limit"
	elseif hasV and hasS then outcome = "mixed"
	elseif hasV then outcome = "values"
	elseif hasS then outcome = "state"
	elseif hasN then outcome = "none"
	else outcome = "values" end                    -- no mode recorded: the rows decide (a reading or none)
	loss.outcome = outcome

	local taker = {}
	for _, g in ipairs(gaps) do
		if g.u == nil or g.u == h.u then taker[#taker + 1] = g end
	end
	cells.unknown = cell("unknown", "calculated", unknownTime(taker, I))

	if outcome == "limit" then
		seriesNa(cells, "na", "limit")
	elseif outcome == "state" then
		seriesNa(cells, "na", "state-only")
	elseif outcome == "none" then
		seriesNa(cells, "na", noneReason or "other")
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
		cells.state = missing("state", "na", noneReason or "other")
		cells.others = missing("others", "na", noneReason or "other")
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
			out.list[#out.list + 1] = entry(s, d, ctx, acc, report, h, prev[k], nextOf[h], step)
			step()
		end
	end
	return out
end

if ns.addon then ns.addon.AggroLoss = AggroLoss end
