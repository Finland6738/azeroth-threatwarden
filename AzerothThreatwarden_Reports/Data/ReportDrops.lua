-- ReportDrops: the threat drops in a report (M12.2, SPEC-04 §8.7). Lua 5.1; no game API is named (ARC-02). Threatwarden's own,
-- from Data/ThreatDrop.lua of the core (M27.3, ADR 0043), whose rules it uses and to whose table it adds:
--
-- ThreatDrop.ReportHooks(hooks, s) adds to the hooks of Report.Compute what the drops of the
-- recorded rows need (the breaks of the timeline's rule from each event, the holders' periods, each row as the report
-- walks it: no second pass over the rows), and ThreatDrop.ReportDrops(acc, hooks) gives report.drops. In the report a
-- drop is a calculated fact with the full step of the timeline as `span` (max(3 / Hz, 1 s)) and always the form
-- `scaled` (raw threat is not recorded, D37), without its reading (REC-11, D9).
local ns = select(2, ...).ns
if not ns then return end   -- refused by the core (Module.lua)

local ThreatDrop = ns.ThreatDrop
local type, ipairs, floor = type, ipairs, math.floor

---------------------------------------------------------------------------------------------------------------------
-- The report (SPEC-04 §8.7): the drops of the recorded rows, through the hooks of the report's walk
---------------------------------------------------------------------------------------------------------------------
-- The holder of mob `m` at `t` from the periods of the walk: { u, from, to } or nil.
local function holdAt(holds, m, t)
	local list = holds[m]
	if not list then return nil end
	local lo, hi = 1, #list
	while lo <= hi do                          -- the last period starting at or before t
		local mid = floor((lo + hi) / 2)
		if list[mid][2] <= t then lo = mid + 1 else hi = mid - 1 end
	end
	local h = list[hi]
	if h and t < h[3] then return h end
	return nil
end

-- A unit's series of the report starts again: its readings so far are out of the window.
local function startAgain(us)
	us.first, us.prev, us.dirty = #us.win + 1, nil, false
end

-- Adds to `hooks` (a table, maybe the Aggro lost model's) what the drops of session `s` need; returns it.
function ThreatDrop.ReportHooks(hooks, s)
	hooks = hooks or {}
	local rec = type(s) == "table" and type(s.rec) == "table" and s.rec or {}
	local hz = (type(rec.hz) == "number" and rec.hz > 0) and rec.hz or 2
	local R = ThreatDrop.RULES
	local st = {
		join = math.max(30 / hz, 10),           -- the full step of the timeline, in tenths (SPEC-05 §4.3)
		from = R.from * 10, points = R.points * 10, settle = R.settle * 10, again = R.again * 10,
		breaks = {}, exits = {}, holds = {}, units = {}, list = {}, bt = nil, bk = nil,
	}
	hooks.drops = st
	local Timeline = ns.Timeline
	local event = hooks.event
	hooks.event = function(e)
		if event then event(e) end
		Timeline.AddBreaks(e, st.breaks, st.exits)
	end
	local hold = hooks.hold
	hooks.hold = function(u, m, from, to)
		if hold then hold(u, m, from, to) end
		local list = st.holds[m]
		if not list then list = {} st.holds[m] = list end
		list[#list + 1] = { u, from, to }
	end
	local NUMBERED, row = ns.Session.NUMBERED, hooks.row
	hooks.row = function(d, i, u)
		if row then row(d, i, u) end
		if not st.bt then st.bt, st.bk = Timeline.SplitBreaks(st.breaks) end
		local us = st.units[u]
		if not us then
			us = { win = {}, first = 1, prev = nil, dirty = false, hold = nil, held = nil, last = {} }
			st.units[u] = us
		end
		local code = d.s[i]
		if not NUMBERED[code] then
			if us.prev then us.dirty = true end   -- a row without a number of the unit lies between two readings
			return
		end
		local t, m, p = d.t[i], d.m[i], d.p[i]
		local h = holdAt(st.holds, m, t)
		if code == "2" or code == "3" or h == nil or h[1] == u then
			startAgain(us)                        -- the holder's row, or nobody known holds the mob
			if code == "2" or code == "3" or (h and h[1] == u) then us.held = t end
			return
		end
		if us.held and t - us.held <= st.join then startAgain(us) return end
		if us.prev then
			local seg = "none"
			if us.hold == h then
				seg = Timeline.Segment(d, us.prev, i, us.dirty, st.bt, st.bk, st.exits[u], st.join)
			end
			if seg ~= "solid" then startAgain(us) end
		end
		local win = us.win
		while us.first <= #win and t - d.t[win[us.first]] > st.join do us.first = us.first + 1 end
		local best, bi
		for k = us.first, #win do
			local pk = d.p[win[k]]
			if best == nil or pk >= best then best, bi = pk, win[k] end   -- the newest of equal ones, as live
		end
		win[#win + 1] = i
		us.prev, us.dirty, us.hold = i, false, h
		if best == nil or best < st.from or best - p < st.points then return end
		if t - h[2] < st.settle then return end
		if us.last[m] and t - us.last[m] < st.again then return end
		us.last[m] = t
		st.list[#st.list + 1] = { unit = u, mob = m, t = t, from = floor(best / 10 + 0.5), to = floor(p / 10 + 0.5),
			span = t - d.t[bi], kind = "scaled" }
	end
	return hooks
end

-- report.drops from the accumulator of Report.Compute and the hooks of ReportHooks: { key = "drops", status,
-- category, reason, value (how many), lower, list (every drop, in time order), units = { [unit index] = cell } }. A
-- unit cell is { key = "drops", status, category, value, lower, list } or Not available / Insufficient data.
function ThreatDrop.ReportDrops(acc, hooks, step)
	local st = hooks and hooks.drops
	if not st or not acc then return nil end
	local Report = ns.Report
	local out = { key = "drops", units = {}, list = {} }
	if not acc.readableValue then
		local reason = acc.readableState and "state-only" or acc.reason or "other"
		out.status, out.category, out.reason = "na", "unknown", reason
		for i in ipairs(acc.units) do out.units[i] = { key = "drops", status = "na", category = "unknown", reason = reason } end
		return out
	end
	local byUnit, total, lower = {}, 0, false
	for _, unit in ipairs(acc.units) do
		if #unit.numbered < Report.MIN_ROWS then
			out.units[unit.index] = { key = "drops", status = "insufficient", category = "unknown", reason = "few-values" }
		else
			local list = {}
			byUnit[unit.index] = list
			out.units[unit.index] = { key = "drops", status = "ok", category = unit.partial and "estimated" or "calculated",
				value = 0, lower = unit.partial or nil, list = list }
			if unit.partial then lower = true end
		end
	end
	for _, drop in ipairs(st.list) do
		local list = byUnit[drop.unit]
		if list then
			list[#list + 1] = drop
			out.list[#out.list + 1] = drop
			out.units[drop.unit].value = out.units[drop.unit].value + 1
			total = total + 1
		end
		if step then step() end
	end
	out.status, out.value = "ok", total
	out.category, out.lower = lower and "estimated" or "calculated", lower or nil
	return out
end
