-- Metrics: the analytics of one recorded session (SPEC-06 §1; ANA-01–ANA-05; ADR 0003, 0018). Lua 5.1, no game API
-- (the next frame and the profiling clock through Core/Compat.lua), nothing saved. Behind the `analytics` switch
-- (ADR 0014). Threatwarden's own.
--
-- A read-only view over the session, like the report and the timeline: everything comes from its rows and events
-- (Storage.Decode), with the report's own cells (Report.Compute) and the report's own pass over the events
-- (Report.Walk), so that a metric the report has is the report's number on the same session (ANA-03). Analytics adds
-- what the report has not (time with a unit in Warning or Danger, changes of the enemy's holder, the threat closest
-- to the tank, unstable intervals, risk situations per minute of known combat) and one stricter rule, ANA-02: under
-- half the samples readable, or the enemy monitored for under half of combat, a metric is "Insufficient data". No
-- ranking of people, no verdict, no trend (ANA-01): the units keep the order player, designated tanks, then index.
--
--   Metrics.Compute(session, decoded, step)  the metrics (§1.7); `step` is called once per event and row of each pass
--   Metrics.Build(id, done)                   Storage.Decode, then Compute in slices of SLICE rows or events per frame;
--                                             done(metrics) or done(nil, "off" / "unknown" / "recording" / "damaged" /
--                                             "error"); at most CACHE results in memory, dropped at SESSIONS_CHANGED
--   Metrics.Key(session, mob)                 the comparison key of an enemy (§2.1): "npc:<n>", "name:<name>:<class>"
--   Metrics.Text / ReasonText / Tooltip / IntervalText   the words (ANALYTICS_* keys)
--
-- A cell has the shape of the report's: { key, category, status ("ok", "na", "insufficient"), value, reason, lower,
-- lowerBy (why it is a lower bound), basis, truncated, until, valid, coverage }. Times are tenths of a second.
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local Metrics = {}
ns.Metrics, ns.modules.Metrics = Metrics, Metrics

local Session, Storage, Compat, Report = ns.Session, ns.Storage, ns.Compat, ns.Report
local type, pairs, ipairs, tostring, floor, sort, remove = type, pairs, ipairs, tostring, math.floor, table.sort, table.remove
local concat = table.concat

Metrics.SLICE = 5000              -- rows or events per frame (§1.7)
Metrics.CACHE = 25                -- sessions kept in memory, the least used goes first
Metrics.MIN_VALID = 50            -- % of valid samples under which a metric is "Insufficient data" (ANA-02)
Metrics.MIN_COVERAGE = 50         -- % of combat with the enemy monitored, the same (ANA-02)
Metrics.MIN_RATE_TIME = 300       -- tenths of known combat under which the risk rate is "Insufficient data"
Metrics.UNSTABLE_WINDOW = 100     -- tenths: K changes within this are an unstable interval (§1.5, Q22)
Metrics.UNSTABLE_MIN = 3          -- changes that make an unstable interval
Metrics.MAX_UNSTABLE = 20         -- intervals listed (the others are counted)
Metrics.SESSION_CELLS = { "context", "valid", "crossings", "stateTime", "holders", "aggroTaken", "maxNotHolding",
	"unstable", "risk", "deaths", "alerts" }
Metrics.UNIT_CELLS = Report.UNIT_CELLS
-- The base of each metric of the threat (§1.2): "state" counts values and state-only samples, "values" values only.
Metrics.BASE = { crossings = "state", stateTime = "state", holders = "state", aggroTaken = "state",
	maxNotHolding = "values", unstable = "state", risk = "state", warningCross = "state", dangerCross = "state",
	warningTime = "state", dangerTime = "state", aggro = "state", maxPct = "values" }

local STATE_ONLY = { a = true, b = true, c = true, d = true }
local MODE_NAME = { v = "values", s = "state", n = "none" }
local VALID_MODE = { values = true, state = true, none = true }

local cache = {}                  -- { id, s, metrics }, the most recently used last
Metrics.stats = { builds = 0, ms = nil, frames = 0 }
local listening = false

local function on()
	local F = ns.Features
	local G = ns.ReportGates
	return F ~= nil and F.On("analytics") and (G == nil or G.On("analytics"))
end

local function noop() end

local I, Shared = Report.Intervals, Report.Shared
local cell, missing, percent = Shared.cell, Shared.missing, Shared.percent

-- part / total is under limit % (exact, not rounded: 49.6 % is under 50 %).
local function under(part, total, limit) return part * 100 < limit * total end

local function copy(t)
	local out = {}
	for k, v in pairs(t) do out[k] = v end
	return out
end

-- The comparison key of mob `index` of `s` (§2.1): its creature number, else its name and classification, else nil.
function Metrics.Key(s, index)
	local mob = type(s) == "table" and type(s.mobs) == "table" and s.mobs[index or 0]
	if type(mob) ~= "table" then return nil end
	if (type(mob.npc) == "number" or type(mob.npc) == "string") and mob.npc ~= "" then return "npc:" .. tostring(mob.npc) end
	if type(mob.name) == "string" and mob.name ~= "" then
		return "name:" .. mob.name .. ":" .. (type(mob.class) == "string" and mob.class or "")
	end
	return nil
end

---------------------------------------------------------------------------------------------------------------------
-- Unstable intervals (§1.5)
---------------------------------------------------------------------------------------------------------------------
local function unstableIntervals(changes)
	sort(changes, function(a, b)
		if a.t ~= b.t then return a.t < b.t end
		return a.seq < b.seq
	end)
	local K, W, n = Metrics.UNSTABLE_MIN, Metrics.UNSTABLE_WINDOW, #changes
	local found = {}
	for i = 1, n - K + 1 do
		local j = i + K - 1
		local a, b = changes[i], changes[j]
		if a.pull == b.pull and b.t - a.t <= W then
			local last = found[#found]
			if last and last.pull == a.pull and a.t <= last.to then
				if b.t > last.to then last.to = b.t end
				last.hi = j
			else
				found[#found + 1] = { from = a.t, to = b.t, pull = a.pull, lo = i, hi = j }
			end
		end
	end
	local list, total = {}, 0
	for k, iv in ipairs(found) do
		local lo, hi = iv.lo, iv.hi
		-- the changes in the same tenth as an end belong to the interval too
		while lo > 1 and changes[lo - 1].t == iv.from and changes[lo - 1].pull == iv.pull do lo = lo - 1 end
		while hi < n and changes[hi + 1].t == iv.to and changes[hi + 1].pull == iv.pull do hi = hi + 1 end
		local holders, crossings = 0, 0
		for x = lo, hi do
			if changes[x].kind == "holder" then holders = holders + 1 else crossings = crossings + 1 end
		end
		total = total + iv.to - iv.from
		if k <= Metrics.MAX_UNSTABLE then
			list[k] = { from = iv.from, to = iv.to, holders = holders, crossings = crossings,
				moment = iv.from == iv.to or nil }
		end
	end
	return { count = #found, total = total, list = list, changes = n }
end

---------------------------------------------------------------------------------------------------------------------
-- The metrics (§1.2–§1.7)
--
-- Metrics.Compute fills one table, `x`, which every piece below reads: { s, d, step, report, lossAcc, sunits, rec, acc,
-- metrics } and what each piece says it adds.
---------------------------------------------------------------------------------------------------------------------
-- The hooks of the metrics on the report's pass over the events. Adds wd, dd (the intervals in Warning or Danger, and in
-- Danger), watch, changes (crossings and changes of holder), pending (event -> its change), holders (the counts).
local function walkHooks(x)
	local wd, dd, watch, changes, pending = {}, {}, {}, {}, {}
	local holders = { total = 0, tankToTank = 0, toOther = 0, backToTank = 0, other = 0, targets = 0 }
	x.wd, x.dd, x.watch, x.changes, x.pending, x.holders = wd, dd, watch, changes, pending, holders
	local sunits = x.sunits
	local seq = 0
	local function change(kind, t, e)
		seq = seq + 1
		local c = { kind = kind, t = t, seq = seq }
		changes[seq] = c
		pending[e] = c
	end
	return {
		state = function(_, _, state, from, to)
			if state == "W" or state == "D" then wd[#wd + 1] = { from, to } end
			if state == "D" then dd[#dd + 1] = { from, to } end
		end,
		cross = function(_, _, t, _, e) change("cross", t, e) end,
		watch = function(m, from, to) watch[#watch + 1] = { from, to, m } end,
		holder = function(_, _, t, e)
			-- a change only from a known old holder: the first holder of a period (v = 0) is not one
			local v = e.v
			if not (v and v > 0 and sunits[v]) then return end
			holders.total = holders.total + 1
			if e.a == "1" and e.b == "1" then holders.tankToTank = holders.tankToTank + 1
			elseif e.a == "0" then holders.toOther = holders.toOther + 1
			elseif e.a == "1" and e.b == "0" then holders.backToTank = holders.backToTank + 1
			else holders.other = holders.other + 1 end
			change("holder", t, e)
		end,
	}
end

-- A short pass of its own over the events: the pull of every change, and the mode bands (the outcome, SPEC-05 §4.6),
-- returned.
local function modeBands(x)
	local pending, step, start = x.pending, x.step, x.rec.mode
	local pull, inFight = 0, false
	local modes, mode, modeFrom, modeReason = {}, VALID_MODE[start] and start or nil, 0, nil
	local function closeMode(t)
		if mode and t > modeFrom then modes[#modes + 1] = { modeFrom, t, mode } end
	end
	for _, e in ipairs(x.d.events) do
		local k = e.k
		if k == "C" then
			if not inFight then inFight, pull = true, pull + 1 end
		elseif k == "c" then
			inFight = false
		elseif k == "M" then
			local name = MODE_NAME[e.a]
			if name then
				local reason = name == "none" and (e.b or "X") or nil
				if name ~= mode or reason ~= modeReason then
					closeMode(e.t)
					mode, modeFrom, modeReason = name, e.t, reason
				end
			end
		end
		local c = pending[e]
		if c then c.pull = pull end
		step()
	end
	closeMode(x.report.dur)
	return modes
end

-- The rows: what was readable (returned: values, states). Adds nh, the readings of units not holding the enemy (codes 0
-- and 1), and the highest of them: best, bestT, bestU, bestM (percentage, time, unit, mob).
local function readRows(x)
	local hasNum, hasState, nh = false, false, 0
	local best, bestT, bestU, bestM
	local NUMBERED = Session.NUMBERED
	local d, sunits, step = x.d, x.sunits, x.step
	local du, ds, dp, dt, dm = d.u, d.s, d.p, d.t, d.m
	for i = 1, d.n do
		local u, code = du[i], ds[i]
		if sunits[u] then
			if NUMBERED[code] then
				hasNum = true
				if code == "0" or code == "1" then
					nh = nh + 1
					local p = dp[i]
					if not best or p > best then best, bestT, bestU, bestM = p, dt[i], u, dm[i] end
				end
			elseif STATE_ONLY[code] then
				hasState = true
			end
		end
		step()
	end
	x.nh, x.best, x.bestT, x.bestU, x.bestM = nh, best, bestT, bestU, bestM
	return hasNum, hasState
end

-- A copy of the intervals of `list`, joined to those of `out`.
local function spans(list, out)
	for _, p in ipairs(list) do out[#out + 1] = { p[1], p[2] } end
	return out
end

-- The bases (§1.2). Adds combat, unknownMob (the enemy's unknown time), known (its known time), coverage, V and S (samples
-- with a value, with a state), N (all the samples), valid.
local function measureBases(x)
	local acc = x.acc
	local combat = I.length(I.merge(spans(acc.combat, {})))
	local watched = I.merge(spans(x.watch, {}))
	local unknownMob = I.length(I.intersect(watched, I.merge(spans(acc.gaps, spans(acc.none, {})))))
	local known = I.length(watched) - unknownMob
	x.combat, x.unknownMob, x.known = combat, unknownMob, known
	x.coverage = combat > 0 and percent(known, combat) or nil

	local V, S, X = Shared.samples(x.s, 1, #x.sunits)
	local N = V + S + X
	x.V, x.S, x.N = V, S, N
	x.valid = N > 0 and { state = percent(V + S, N), values = percent(V, N) } or nil
end

-- The cells of unit `index` from the report's `cells`: those of the threat only over enough valid samples (ANA-02).
local function unitCells(x, index, cells)
	local qv, qs, qx = Shared.samples(x.s, index, index)
	local total = qv + qs + qx
	local out = {}
	for _, key in ipairs(Metrics.UNIT_CELLS) do
		local c = copy(cells[key])
		local base = Metrics.BASE[key]
		if base and c.status == "ok" then
			local part = base == "values" and qv or qv + qs
			local pct = total > 0 and percent(part, total) or nil
			c.valid = pct
			if total == 0 then c = missing(key, "insufficient", "no-ticks")
			elseif under(part, total, Metrics.MIN_VALID) then
				c = missing(key, "insufficient", "low-valid", { valid = pct })
			end
		end
		out[key] = c
	end
	return out
end

-- The units, in the order player, designated tanks, then index (ANA-01: never by a metric).
local function unitList(x)
	local units = {}
	for k, u in ipairs(x.report.units) do
		units[k] = { index = u.index, name = u.name, class = u.class, role = u.role, token = u.token, me = u.me, pet = u.pet,
			status = u.status, reason = u.reason, cells = unitCells(x, u.index, u.cells) }
	end
	return Shared.inOrder(units)
end

-- The basis of the state metrics of the session: the units' (thresholds, game states or both).
local function basisOf(units, outcome)
	local game, thresholds = false, false
	for _, u in ipairs(units) do
		local b = u.cells.warningCross.basis
		if b == "game" or b == "mixed" then game = true end
		if b == "thresholds" or b == "mixed" then thresholds = true end
	end
	return (game and thresholds and "mixed") or (game and "game") or (thresholds and "thresholds")
		or (outcome == "state" and "game") or (outcome == "values" and "thresholds") or nil
end

-- The cell `key` of a metric of the session on `base`: made by `maker`, unless §1.3 points 1 and 3 say why it may not be
-- computed.
local function measured(x, key, base, maker)
	local readable, prevailing = x.report.readable, x.report.rows.tanks.reason or "other"
	local values, N, combat = base == "values", x.N, x.combat
	local status, reason = "insufficient", nil
	if values and not readable.values then status, reason = "na", readable.state and "state-only" or prevailing
	elseif not readable.any then status, reason = "na", prevailing
	elseif N == 0 then reason = "no-ticks"
	elseif under(values and x.V or x.V + x.S, N, Metrics.MIN_VALID) then reason = "low-valid"
	elseif combat == 0 or under(x.known, combat, Metrics.MIN_COVERAGE) then reason = "little-monitored" end
	local c = reason and missing(key, status, reason) or maker(x)
	c.valid, c.coverage = x.valid and x.valid[base] or nil, x.coverage
	return c
end

-- A cell of the state base: estimated and a lower bound with unknown time of the enemy, cut events or a cause in `by`.
local function bounded(x, key, category, value, by)
	by = by or {}
	if x.unknownMob > 0 then by.unknown = true end
	if x.acc.eventsCut then by.events = true end
	if not next(by) then return cell(key, category, value) end
	return cell(key, "estimated", value, { lower = true, lowerBy = by })
end

---------------------------------------------------------------------------------------------------------------------
-- One maker per cell of the session (§1.4). Those of Metrics.BASE are called only when the metric may be computed
-- (`measured`), so the report's holders and losses are there; in the order of Metrics.SESSION_CELLS: make.risk reads two
-- cells made before.
---------------------------------------------------------------------------------------------------------------------
local make = {}

-- detected; the duration at least in an interrupted session, as the report
function make.context(x)
	local s, metrics = x.s, x.metrics
	local dv, mob = x.report.rows.duration.value, x.report.rows.mob.value or {}
	return cell("context", "detected", {
		dur = dv.dur, fight = dv.fight, pulls = dv.pulls, mob = mob.index, mobName = mob.name, mobClass = mob.class,
		others = mob.others or 0, encounter = mob.encounter, group = s.group, inst = s.inst, diff = s.diff, zone = s.zone,
		units = #x.sunits, rec = metrics.rec, outcome = metrics.outcome, state = s.state, ended = s.ended, after = s.after,
	}, { lower = metrics.recordedUntil and true or nil, ["until"] = metrics.recordedUntil })
end

-- calculated: the report's data quality and the coverage
function make.valid(x)
	local quality, trunc = x.report.rows.quality, x.s.trunc
	if quality.status ~= "ok" then return missing("valid", "insufficient", "no-ticks", { coverage = x.coverage }) end
	local qv = quality.value
	return cell("valid", "calculated", { values = qv.values, state = qv.state, unknown = qv.unknown, ticks = qv.ticks,
		coverage = x.coverage, known = x.known, combat = x.combat },
		{ reason = quality.reason, truncated = trunc and true or nil, ["until"] = trunc })
end

-- the sum over the units whose report cell (and ANA-02 of the unit) is ok
function make.crossings(x)
	local W, D, counted, excluded, partial = 0, 0, 0, 0, nil
	for _, u in ipairs(x.metrics.units) do
		local wc, dc = u.cells.warningCross, u.cells.dangerCross
		if wc.status == "ok" and dc.status == "ok" then
			W, D, counted = W + wc.value, D + dc.value, counted + 1
			if wc.lower then partial = true end
		else
			excluded = excluded + 1
		end
	end
	if counted == 0 then return missing("crossings", "insufficient", "no-units") end
	return bounded(x, "crossings", "calculated", { warning = W, danger = D, units = counted, excluded = excluded },
		{ units = excluded > 0 or nil, partial = partial })
end

-- the union of the state intervals of all units (already cut to combat and the monitored enemy)
function make.stateTime(x)
	if x.known < Report.MIN_KNOWN then return missing("stateTime", "insufficient", "little-known") end
	return bounded(x, "stateTime", "calculated", { warningAny = I.length(I.merge(x.wd)),
		dangerAny = I.length(I.merge(x.dd)), unknownTime = x.unknownMob > 0 and x.unknownMob or nil })
end

-- who took the enemy from a known holder, split three ways; the monitored enemy's own changes as context
function make.holders(x)
	local holders, prev = x.holders, nil
	for _, w in ipairs(x.watch) do
		if prev and prev[3] ~= w[3] then
			for _, p in ipairs(x.acc.combat) do
				if prev[1] >= p[1] and w[2] <= p[2] then holders.targets = holders.targets + 1 break end
			end
		end
		prev = w
	end
	return bounded(x, "holders", "detected", holders)
end

-- the report's aggro losses (every A to a non-tank, the first holder too)
function make.aggroTaken(x)
	return bounded(x, "aggroTaken", "detected", #x.report.rows.aggroLosses.value)
end

-- the highest percentage of a unit that did not hold the enemy (rows 0 and 1)
function make.maxNotHolding(x)
	if x.nh < Report.MIN_ROWS then return missing("maxNotHolding", "insufficient", "few-not-holding") end
	local cap, trunc = x.best >= Session.MAX_N, x.s.trunc
	return cell("maxNotHolding", cap and "estimated" or "detected",
		{ pct = x.best / 10, t = x.bestT, unit = x.bestU, mob = x.bestM, rows = x.nh },
		{ lower = cap or nil, lowerBy = cap and { cap = true } or nil, truncated = trunc and true or nil, ["until"] = trunc })
end

-- K changes within W in the same pull (§1.5)
function make.unstable(x)
	return bounded(x, "unstable", "calculated", unstableIntervals(x.changes))
end

-- entries into Danger of the counted units plus the enemy taken by a non-tank, per minute of known combat
function make.risk(x)
	local cells, known = x.metrics.cells, x.known
	local crossings = cells.crossings
	if crossings.status ~= "ok" then return missing("risk", crossings.status, crossings.reason) end
	if known < Metrics.MIN_RATE_TIME then return missing("risk", "insufficient", "short-known") end
	local situations = crossings.value.danger + cells.aggroTaken.value
	-- a lower bound for every cause of the two: those of the session are in both
	return bounded(x, "risk", "calculated",
		{ situations = situations, perMinute = floor(situations * 6000 / known + 0.5) / 10, known = known },
		crossings.lowerBy and copy(crossings.lowerBy))
end

-- only with the switch `aggrolost`: the median of the highest recorded readings of this fight's aggro losses, for the
-- comparison (SPEC-05 §11.12); a loss without a peak stays out of it
function make.lossPeak(x)
	local losses = ns.AggroLoss.Compute(x.s, x.d, x.report, x.step, x.lossAcc).list
	local list, capped = {}, nil
	for _, loss in ipairs(losses) do
		local c = loss.cells.peak
		if c.status == "ok" then
			list[#list + 1] = c.value.pct
			if c.lower then capped = true end
		end
		x.step()
	end
	if #list == 0 then return missing("lossPeak", "na", "no-peak") end
	sort(list)
	local half = floor((#list + 1) / 2)
	local median = #list % 2 == 1 and list[half] or floor((list[half] + list[half + 1]) * 5 + 0.5) / 10
	return cell("lossPeak", capped and "estimated" or "calculated",
		{ pct = median, peaks = #list, losses = #losses }, { lower = capped, lowerBy = capped and { cap = true } })
end

-- The metrics without their cells, from what the passes found.
local function newMetrics(x, outcome, units)
	local s, last = x.s, x.report.dur
	local metrics = {
		id = s.id, started = s.started, zone = s.zone, outcome = outcome, state = s.state, ended = s.ended,
		after = s.after, trunc = s.trunc, eventsCut = x.acc.eventsCut, group = s.group, inst = s.inst, diff = s.diff,
		rec = copy(x.rec), dur = last, recordedUntil = s.state == "interrupted" and last or nil, combat = x.combat,
		known = x.known, unknownTime = x.unknownMob, coverage = x.coverage, valid = x.valid, cells = {}, units = units,
		mobs = {},
	}
	for i, entry in ipairs(s.mobs) do
		metrics.mobs[i] = { index = i, name = type(entry.name) == "string" and entry.name ~= "" and entry.name or nil,
			class = entry.class }
	end
	for _, u in ipairs(units) do
		if u.me then metrics.role = u.role end
	end
	local mob = x.report.rows.mob.value
	metrics.mob = mob and mob.index or nil
	metrics.key = Metrics.Key(s, metrics.mob)
	return metrics
end

-- The metrics of `s` from its decoded rows and events `d`. `step` (may be nil) is called once per event and row of
-- every pass, so the work can be cut into slices; the result is the same either way. Nothing of `s` or `d` changes.
function Metrics.Compute(s, d, step)
	step = step or noop
	-- with the `aggrolost` switch the report's walk also keeps what the losses need (SPEC-05 §11.12)
	local AggroLoss = ns.AggroLoss
	local lossHooks = AggroLoss and AggroLoss.On() and AggroLoss.Hooks() or nil
	local report, lossAcc = Report.Compute(s, d, step, lossHooks)
	local x = { s = s, d = d, step = step, report = report, lossAcc = lossAcc, sunits = s.units,
		rec = type(s.rec) == "table" and s.rec or {} }
	x.acc = Report.Walk(s, d, step, walkHooks(x))
	local modes = modeBands(x)
	local outcome = Shared.outcome(modes, x.acc.combat, readRows(x))
	measureBases(x)
	local metrics = newMetrics(x, outcome, unitList(x))
	x.metrics = metrics

	local cells, rows = metrics.cells, report.rows
	for _, key in ipairs(Metrics.SESSION_CELLS) do
		local base, maker = Metrics.BASE[key], make[key]
		-- without a maker (deaths, alerts): the report's row, as context
		cells[key] = base and measured(x, key, base, maker) or maker and maker(x) or copy(rows[key])
	end
	local basis = basisOf(metrics.units, outcome)
	for _, key in ipairs({ "crossings", "stateTime", "unstable", "risk" }) do cells[key].basis = basis end
	if lossHooks then cells.lossPeak = measured(x, "lossPeak", "values", make.lossPeak) end
	return metrics
end

---------------------------------------------------------------------------------------------------------------------
-- Building in slices, the cache (§1.7)
---------------------------------------------------------------------------------------------------------------------
local function find(id, s)
	for i, entry in ipairs(cache) do
		if entry.id == id then
			if entry.s == s then
				remove(cache, i)
				cache[#cache + 1] = entry
				return entry.metrics
			end
			remove(cache, i)
			return nil
		end
	end
	return nil
end

local function store(id, s, metrics)
	for i, entry in ipairs(cache) do
		if entry.id == id then remove(cache, i) break end
	end
	cache[#cache + 1] = { id = id, s = s, metrics = metrics }
	while #cache > Metrics.CACHE do remove(cache, 1) end
end

local function listen()
	if listening or not ns.Bus then return end
	listening = true
	ns.Bus.On("SESSIONS_CHANGED", function()
		for i = #cache, 1, -1 do
			if Storage.Get(cache[i].id) ~= cache[i].s then remove(cache, i) end
		end
	end)
end

function Metrics.Listening() return listening end

function Metrics.Build(id, done)
	if not on() then done(nil, "off") return end
	listen()
	local s = Storage.Get(id)
	if not s then done(nil, "unknown") return end
	if s.state == "open" or (ns.Recorder and ns.Recorder.current == s) then done(nil, "recording") return end
	local hit = find(id, s)
	if hit then done(hit) return end

	local ms, frames = 0, 0
	local step, pause, edge = Report.Slicer(s, Metrics.SLICE)
	local co = coroutine.create(function()
		edge()
		local d, why = Storage.Decode(id, pause)
		if not d then return nil, why end
		edge()
		local result = Metrics.Compute(s, d, step)
		edge()
		return result
	end)
	local function resume()
		if Storage.Get(id) ~= s then done(nil, "unknown") return end   -- deleted while building
		if not on() then done(nil, "off") return end                    -- turned off while building (M23.4b)
		local before = Compat.ProfileMs()
		local ok, result, why = coroutine.resume(co)
		local after = Compat.ProfileMs()
		frames = frames + 1
		if before and after then ms = ms + after - before end
		if not ok then
			local Diag = ns.Diagnostics
			Metrics.lastError = Diag and Diag.CleanError(result) or tostring(result)
			done(nil, "error")
		elseif coroutine.status(co) == "dead" then
			if not result then done(nil, why) return end
			store(id, s, result)
			local st = Metrics.stats
			st.builds, st.frames, st.ms = st.builds + 1, frames, (before and after) and ms or nil
			done(result)
		elseif not ns.Scheduler.Frame(resume) then
			resume()
		end
	end
	resume()
end

-- The metrics of session `id` kept in memory, nil without them (or when the session is not the same table).
function Metrics.Cached(id)
	for _, entry in ipairs(cache) do
		if entry.id == id and Storage.Get(id) == entry.s then return entry.metrics end
	end
	return nil
end

function Metrics.CacheSize() return #cache end

-- The metrics carry the losses of *Aggro lost*: what was made with other choices is made again (M23.4b).
if ns.ReportGates then
	ns.ReportGates.Watch(function()
		for i = #cache, 1, -1 do cache[i] = nil end
	end)
end

---------------------------------------------------------------------------------------------------------------------
-- Words (ADR 0009; ANA-01: no ranking, no merit, no blame, no trend; ANA-04: the category of every value)
---------------------------------------------------------------------------------------------------------------------
local STATUS_KEY = { na = "REPORT_NA", insufficient = "REPORT_INSUFFICIENT", unknown = "REPORT_UNKNOWN" }
Metrics.REASON_KEYS = {
	["low-valid"] = "ANALYTICS_WHY_LOW_VALID", ["little-monitored"] = "ANALYTICS_WHY_LITTLE_MONITORED",
	["no-units"] = "ANALYTICS_WHY_NO_UNITS", ["few-not-holding"] = "ANALYTICS_WHY_FEW_NOT_HOLDING",
	["short-known"] = "ANALYTICS_WHY_SHORT_KNOWN", ["no-peak"] = "ANALYTICS_WHY_NO_PEAK",
}
Metrics.METRIC_KEYS = {
	context = "ANALYTICS_METRIC_CONTEXT", valid = "ANALYTICS_METRIC_VALID", crossings = "ANALYTICS_METRIC_CROSSINGS",
	stateTime = "ANALYTICS_METRIC_STATE_TIME", holders = "ANALYTICS_METRIC_HOLDERS",
	aggroTaken = "ANALYTICS_METRIC_AGGRO_TAKEN", maxNotHolding = "ANALYTICS_METRIC_CLOSEST",
	unstable = "ANALYTICS_METRIC_UNSTABLE", risk = "ANALYTICS_METRIC_RISK", deaths = "REPORT_METRIC_DEATHS",
	alerts = "REPORT_METRIC_ALERTS",
}
Metrics.ABOUT_KEYS = {
	context = "ANALYTICS_ABOUT_CONTEXT", valid = "ANALYTICS_ABOUT_VALID", crossings = "ANALYTICS_ABOUT_CROSSINGS",
	stateTime = "ANALYTICS_ABOUT_STATE_TIME", holders = "ANALYTICS_ABOUT_HOLDERS",
	aggroTaken = "ANALYTICS_ABOUT_AGGRO_TAKEN", maxNotHolding = "ANALYTICS_ABOUT_CLOSEST",
	unstable = "ANALYTICS_ABOUT_UNSTABLE", risk = "ANALYTICS_ABOUT_RISK", deaths = "ANALYTICS_ABOUT_DEATHS",
	alerts = "ANALYTICS_ABOUT_ALERTS",
}
local LOWER_KEYS = { { "unknown", "ANALYTICS_LOWER_UNKNOWN" }, { "events", "ANALYTICS_LOWER_EVENTS" },
	{ "units", "ANALYTICS_LOWER_UNITS" }, { "partial", "ANALYTICS_LOWER_PARTIAL" }, { "cap", "ANALYTICS_LOWER_CAP" } }
local CATEGORY_KEY = { detected = "CAT_DETECTED", calculated = "CAT_CALCULATED", estimated = "CAT_ESTIMATED" }
local CLASS_KEY = { elite = "MON_CLASS_ELITE", rare = "MON_CLASS_RARE", rareelite = "MON_CLASS_RAREELITE",
	worldboss = "MON_CLASS_BOSS" }

local function atLeast(text, lower)
	if lower then return ns.L.REPORT_AT_LEAST:format(text) end
	return text
end

function Metrics.UnitName(metrics, index)
	return Report.UnitName(metrics, index)
end

-- "0:12–0:19 · 3 changes" or "at 1:12 · 3 changes"
function Metrics.IntervalText(iv)
	local L = ns.L
	local n = iv.holders + iv.crossings
	if iv.moment then return L.ANALYTICS_MOMENT:format(Report.Time(iv.from), n) end
	return L.ANALYTICS_INTERVAL:format(Report.Time(iv.from), Report.Time(iv.to), n)
end

local words = {}

function words.context(metrics, c)
	local L, v = ns.L, c.value
	local parts = { atLeast(Report.Time(v.dur), c.lower) }
	if v.fight then parts[#parts + 1] = L.REPORT_IN_COMBAT:format(atLeast(Report.Time(v.fight), c.lower)) end
	if v.pulls > 1 then parts[#parts + 1] = L.REPORT_PULLS:format(v.pulls) end
	parts[#parts + 1] = v.mobName or L.MON_UNKNOWN_MOB
	if CLASS_KEY[v.mobClass or ""] then parts[#parts + 1] = L[CLASS_KEY[v.mobClass]] end
	return concat(parts, " · ")
end

function words.valid(_, c)
	local L, v = ns.L, c.value
	local text = L.REPORT_QUALITY:format(v.values, v.state, v.unknown)
	if v.coverage then text = text .. " · " .. L.ANALYTICS_COVERAGE:format(v.coverage) end
	return text
end

function words.crossings(_, c)
	local L, v = ns.L, c.value
	local text = L.ANALYTICS_CROSSINGS:format(atLeast(("%d"):format(v.warning), c.lower),
		atLeast(("%d"):format(v.danger), c.lower))
	if v.excluded == 1 then text = text .. " · " .. L.ANALYTICS_NOT_COUNTED_ONE
	elseif v.excluded > 1 then text = text .. " · " .. L.ANALYTICS_NOT_COUNTED:format(v.excluded) end
	return text
end

function words.stateTime(_, c)
	local v = c.value
	return ns.L.ANALYTICS_STATE_TIME:format(atLeast(Report.Time(v.warningAny), c.lower),
		atLeast(Report.Time(v.dangerAny), c.lower))
end

function words.holders(_, c)
	local L, v = ns.L, c.value
	local text
	if v.total == 0 then
		text = L.ANALYTICS_HOLDERS_NONE
	else
		text = L.ANALYTICS_HOLDERS:format(atLeast(("%d"):format(v.total), c.lower), v.tankToTank, v.toOther,
			v.backToTank)
	end
	if v.targets > 0 then text = text .. " · " .. L.ANALYTICS_TARGETS:format(v.targets) end
	return text
end

function words.aggroTaken(_, c)
	return atLeast(("%d"):format(c.value), c.lower)
end

function words.maxNotHolding(metrics, c)
	local L, v = ns.L, c.value
	return L.ANALYTICS_CLOSEST:format(Report.UnitName(metrics, v.unit),
		atLeast(L.TIMELINE_PERCENT:format(v.pct), c.lower), Report.Time(v.t))
end

function words.unstable(_, c)
	local L, v = ns.L, c.value
	if v.count == 0 then return L.ANALYTICS_UNSTABLE_NONE end
	local span = atLeast(Report.Time(v.total), c.lower)
	if v.count == 1 then return L.ANALYTICS_UNSTABLE_ONE:format(span) end
	return L.ANALYTICS_UNSTABLE:format(atLeast(("%d"):format(v.count), c.lower), span)
end

function words.risk(_, c)
	local v = c.value
	return ns.L.ANALYTICS_RISK:format(atLeast(("%d"):format(v.situations), c.lower),
		atLeast(("%.1f"):format(v.perMinute), c.lower))
end

-- The text of a cell of `metrics`: its value, or Not available / Insufficient data.
function Metrics.Text(metrics, c)
	if c.status ~= "ok" then return ns.L[STATUS_KEY[c.status] or "REPORT_UNKNOWN"] end
	if c.key == "deaths" or c.key == "alerts" then return Report.CellText(metrics, c) end
	local fn = words[c.key]
	return fn and fn(metrics, c) or ns.L.REPORT_UNKNOWN
end

-- The short reason of a cell that is not ok ("Fewer than half the samples readable: 38 %"), nil without one.
function Metrics.ReasonText(c)
	local L, reason = ns.L, c.reason
	if reason == "low-valid" then return L.ANALYTICS_WHY_LOW_VALID:format(c.valid or 0) end
	if reason == "little-monitored" then return L.ANALYTICS_WHY_LITTLE_MONITORED:format(c.coverage or 0) end
	local key = Metrics.REASON_KEYS[reason or ""]
	if key then return L[key] end
	return Report.ReasonText(reason)
end

-- Why a value is a lower bound, one line per cause (`lowerBy` of a cell).
function Metrics.LowerLines(lowerBy)
	local lines = {}
	if lowerBy then
		for _, pair in ipairs(LOWER_KEYS) do
			if lowerBy[pair[1]] then lines[#lines + 1] = ns.L[pair[2]] end
		end
	end
	return lines
end

-- The tooltip of a cell (§1.3): what it measures, the category, the basis, the valid samples and the coverage, the
-- reason, why it is a lower bound, how far the data go.
function Metrics.Tooltip(metrics, c)
	local L, lines = ns.L, { tokens = {} }   -- `tokens`: the secondary lines (UI/Widgets/Tooltip.lua)
	local function note(text)
		lines[#lines + 1] = text
		lines.tokens[#lines] = "text-2"
	end
	local about = Metrics.ABOUT_KEYS[c.key]
	if about then lines[#lines + 1] = L[about] end
	if CATEGORY_KEY[c.category] then lines[#lines + 1] = L.ANALYTICS_TIP_CATEGORY:format(L[CATEGORY_KEY[c.category]]) end
	local basis = Report.BasisText(metrics, c.basis)
	if basis then note(basis) end
	if c.valid then lines[#lines + 1] = L.ANALYTICS_TIP_VALID:format(c.valid) end
	if c.coverage then lines[#lines + 1] = L.ANALYTICS_COVERAGE:format(c.coverage) end
	if c.status ~= "ok" then
		local reason = Metrics.ReasonText(c)
		if reason then lines[#lines + 1] = reason end
		if c.reason == "low-valid" or c.reason == "little-monitored" then note(L.ANALYTICS_TIP_STRICTER) end
	elseif c.reason then
		local reason = Metrics.ReasonText(c)
		if reason then lines[#lines + 1] = reason end
	end
	if c.lower then
		for _, line in ipairs(Metrics.LowerLines(c.lowerBy)) do note(line) end
	end
	if metrics.recordedUntil then note(L.REPORT_RECORDED_UNTIL:format(Report.Time(metrics.recordedUntil))) end
	if c.truncated and metrics.trunc then note(L.REPORT_TRUNCATED:format(Report.Time(metrics.trunc))) end
	return lines
end

---------------------------------------------------------------------------------------------------------------------
-- /atw debug, section Analytics and export (SPEC-06 §5): switches and counts, never a name, a zone or an enemy
---------------------------------------------------------------------------------------------------------------------
function Metrics.DebugLines()
	local F = ns.Features
	local lines = {
		("switches: analytics %s, export %s"):format(F and F.On("analytics") and "on" or "off",
			F and F.On("export") and "on" or "off"),
	}
	local st = Metrics.stats
	lines[#lines + 1] = ("metrics cache: %d of %d sessions"):format(#cache, Metrics.CACHE)
	if st.builds == 0 then
		lines[#lines + 1] = "metrics last build: none"
	else
		lines[#lines + 1] = ("metrics last build: %s over %d frames, %d builds"):format(
			st.ms and ("%.1f ms"):format(st.ms) or "unknown ms", st.frames, st.builds)
	end
	if Metrics.lastError then lines[#lines + 1] = "metrics last build error: " .. Metrics.lastError end
	if Metrics.ExtraLines then   -- the comparison's (Data/Compare.lua)
		for _, line in ipairs(Metrics.ExtraLines()) do lines[#lines + 1] = line end
	end
	return lines
end

-- The section comes after Timeline and replay: it is added at PLAYER_LOGIN, like theirs.
local function addSection()
	if ns.addon and ns.addon.AddDebugSection then ns.addon:AddDebugSection("Analytics and export", Metrics.DebugLines) end
end
if ns.OnEnable then ns.OnEnable(addSection) else addSection() end
if ns.addon then ns.addon.Metrics = Metrics end
