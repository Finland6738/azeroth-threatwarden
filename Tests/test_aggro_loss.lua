-- Data/AggroLoss.lua (SPEC-05 §11, M10.2; AL-01–AL-07; ADR 0003, 0018, 0022): known sessions with known entries to the
-- tenth of a second: every kind of loss, a pet, the cuts of the window and the short window, the peak with the rows that
-- count and those that do not, the run stopped by every break of the timeline's rule, the gaps (Not available with the
-- reason, never a number), the trend equal to the monitor's regression, the other facts of the window, every outcome,
-- interrupted, truncated and events stopped; AL-05 (the count equal to the report and to Analytics), the same session
-- giving the same entries, the build in slices, the session untouched, and the switch off.

before_boot(function(M) M.reports = true end)   -- the folder of the reports is loaded (ADR 0043)

before_boot(function(M)
	M.features = { monitor = true, alerts = true, coach = true, recording = true, reports = true, timeline = true,
		replay = true, analytics = true, export = true, aggrolost = true, rolesignals = false }
end)

local function AL() return Mock.ns.AggroLoss end
local function R() return Mock.ns.Report end
local function S() return Mock.ns.Session end
local function St() return Mock.ns.Storage end

local counter = 0

-- A session built with the Session API (as test_report.lua): units, mobs, events { t, k, m, u, v, a, b, c, n }, rows
-- { t, m, u, p, code }, dur, state, trunc, after.
local function build(spec)
	counter = counter + 1
	local s = S().New{ id = "al-" .. counter, started = 5000 + counter, group = "party", after = spec.after,
		rec = { hz = 2, warning = 80, danger = 95, mode = spec.mode or "values" } }
	for _, u in ipairs(spec.units) do S().AddUnit(s, u, 0) end
	for _, m in ipairs(spec.mobs or { { name = "Gorrak", class = "elite" } }) do S().AddMob(s, m, 0) end
	for _, e in ipairs(spec.events) do S().AddEvent(s, e[1], e[2], e[3], e[4], e[5], e[6], e[7], e[8], e[9]) end
	for _, r in ipairs(spec.rows or {}) do S().AddRow(s, r[1], r[2], r[3], r[4], r[5]) end
	for i = 1, #spec.units do s.q.v[i], s.q.s[i], s.q.x[i] = 10, 0, 0 end
	S().Join(s)
	s.state, s.ended = spec.state or "complete", spec.ended or "combat"
	s.dur, s.fight, s.trunc = spec.dur or 500, spec.dur or 500, spec.trunc
	return s
end

-- The model of `s` as Report.Build makes it: one decoding, the report's walk with the hooks.
local function model(s, step)
	local d = assert(S().Decode(s))
	local report, acc = R().Compute(s, d, step, AL().Hooks())
	return AL().Compute(s, d, report, step, acc), report
end

local function value(c)
	eq(c.status, "ok", c.key .. " " .. tostring(c.reason))
	return c.value
end

local ME = { name = "Testchar", role = "DAMAGER", token = "player", me = true }
local TANK = { name = "Bram", class = "WARRIOR", role = "TANK", token = "party1" }
local KOR = { name = "Kor", class = "ROGUE", role = "DAMAGER", token = "party2" }

-- Rows every 5 tenths of unit u on mob m from a to b, p(t) the value, code(t) the code (default 0).
local function series(rows, u, m, a, b, p, code)
	for t = a, b, 5 do rows[#rows + 1] = { t, m, u, p(t), code and code(t) or "0" } end
	return rows
end

-- The fight of the card of SPEC-05 §11.11, in tenths: Kor (3) takes Gorrak from Bram (2, tank) at 30.0 s after
-- rising from 70.0 % at 25.0 s to 92.5 % at 29.5 s; Bram takes it back at 34.0 s.
local function known(extra)
	local events = {
		{ 0, "C", 0, 0, 0, "1" }, { 0, "M", 0, 0, 0, "v" }, { 0, "T", 1 },
		{ 0, "A", 1, 2, 0, "1" }, { 0, "S", 1, 1, 0, "S", "-" }, { 0, "S", 1, 2, 0, "S", "-" },
		{ 0, "S", 1, 3, 0, "S", "-" },
		{ 260, "S", 1, 1, 0, "D", "S" }, { 270, "S", 1, 3, 0, "W", "S" }, { 280, "S", 1, 1, 0, "S", "D" },
		{ 280, "H", 0, 1, 0, "A", "e", "m" }, { 290, "S", 1, 3, 0, "D", "W" }, { 290, "L", 1, 3, 0, "d", "2", "0", "cm" },
		{ 298, "D", 0, 2, 0, "g" }, { 300, "A", 1, 3, 2, "0", "1" }, { 300, "L", 1, 3, 0, "a", "3", "1", "dh" },
		{ 320, "S", 1, 3, 0, "S", "D" }, { 340, "A", 1, 2, 3, "1", "0" }, { 500, "c" },
	}
	local rows = {}
	series(rows, 3, 1, 200, 295, function(t) return t < 250 and 700 or 700 + (t - 250) * 5 end)
	rows[#rows + 1] = { 300, 1, 3, 1000, "3" }
	series(rows, 2, 1, 5, 495, function() return 1000 end, function() return "3" end)
	series(rows, 1, 1, 200, 300, function(t) return 400 end)
	table.sort(rows, function(a, b)
		if a[1] ~= b[1] then return a[1] < b[1] end
		return a[3] < b[3]
	end)
	local spec = { units = { ME, TANK, KOR }, events = events, rows = rows, dur = 500 }
	if extra then extra(spec) end
	return spec
end

-- Adds event `e` to the events of `sp` in time order (after those of the same tenth).
local function insertEvent(sp, e)
	local at = #sp.events + 1
	for i, old in ipairs(sp.events) do
		if old[1] > e[1] then at = i break end
	end
	table.insert(sp.events, at, e)
end

local function sortRows(rows)
	table.sort(rows, function(a, b)
		if a[1] ~= b[1] then return a[1] < b[1] end
		return a[3] < b[3]
	end)
end

describe("the entry of a known loss in values (SPEC-05 §11.3–§11.6)", function()
	it("gives every cell to the tenth, each with its category", function()
		local out, report = model(build(known()))
		eq(out.count, 1)
		eq(#out.list, 1)
		eq(out.count, #report.rows.aggroLosses.value, "AL-05")
		local l = out.list[1]
		eq(l.t, 300)
		eq(l.mob, 1)
		eq(l.to, 3)
		eq(l.from, 2)
		eq(l.kind, "from")
		eq(l.fromTank, true)
		eq(l.toTank, false)
		isNil(l.pet)
		eq(l.pull, 1)
		deepEq(l.window, { 250, 300 })
		isNil(l.cut)
		eq(l.outcome, "values")
		local c = l.cells
		eq(c.peak.category, "detected")
		deepEq(value(c.peak), { pct = 92.5, t = 295, before = 5 })
		eq(value(c.run).readings, 10)
		eq(c.run.value.from, 250)
		isNil(c.run.value.why)
		eq(c.start.category, "detected")
		deepEq(value(c.start), { pct = 70, t = 250 })
		deepEq(value(c.finish), { pct = 92.5, t = 295 })
		eq(c.margin.category, "calculated")
		deepEq(value(c.margin), { from = 30, to = 7.5 })
		deepEq(value(c.change), { points = 22.5, span = 45, rise = true })
		eq(c.trend.category, "estimated")
		near(value(c.trend).slope, 5, 1e-9)
		eq(c.trend.value.confidence, "high")
		eq(c.trend.value.n, 10)
		eq(value(c.unknown), 0)
		eq(c.state.category, "calculated")
		eq(c.state.basis, "thresholds")
		deepEq(value(c.state), { { state = "S", from = 0, to = 270 }, { state = "W", from = 270, to = 290 },
			{ state = "D", from = 290, to = 320 } })
		deepEq(value(c.holder), { u = 2, tank = true, since = 0 })
		eq(c.holder.sinceCategory, "calculated")
		local others = value(c.others)
		eq(others.total, 1)
		deepEq(others.list[1], { u = 1, state = "D", p = 400, t = 250, pct = 40 })
		local alerts = value(c.alerts)
		eq(#alerts, 2)
		deepEq(alerts[1], { t = 290, kind = "danger", u = 3, m = 1, muted = false, category = "calculated",
			confidence = "medium" })
		eq(alerts[2].kind, "aggro")
		eq(alerts[2].muted, true, "the alert of the loss itself is in the window")
		deepEq(value(c.tips), { { t = 280, rule = "D3", category = "estimated", confidence = "medium" } })
		deepEq(value(c.deaths), { { t = 298, u = 2 } })
		deepEq(value(c.after), { held = 40, ends = "next", u = 2, tank = true })
		deepEq(c.cause, { key = "cause", category = "unknown", status = "na", reason = "no-combat-log" })
		eq(#l.missing, 0)
		for _, key in ipairs(AL().CELLS) do notNil(c[key], key) end
	end)

	it("never says a cause: every entry of every outcome has the cause Not available", function()
		for _, spec in ipairs({ known(), known(function(sp) sp.events[2] = { 0, "M", 0, 0, 0, "s" } end) }) do
			for _, l in ipairs(model(build(spec)).list) do
				eq(l.cells.cause.status, "na")
				eq(l.cells.cause.reason, "no-combat-log")
			end
		end
	end)
end)

describe("the kinds of loss and the pet (§11.3)", function()
	it("says from with the holder treated as a tank or not, from b", function()
		local spec = known(function(sp) sp.events[15] = { 300, "A", 1, 3, 2, "0", "0" } end)
		local l = model(build(spec)).list[1]
		eq(l.kind, "from")
		eq(l.fromTank, false)
		eq(l.cells.holder.value.tank, false)
	end)

	it("says first at the start of a fight, with no earlier holder", function()
		local spec = known(function(sp) sp.events[4] = { 0, "A", 1, 3, 0, "0" } end)
		local out = model(build(spec))
		local l = out.list[1]
		eq(l.t, 0)
		eq(l.kind, "first")
		isNil(l.from)
		eq(l.cells.holder.status, "unknown")
		eq(l.cells.holder.reason, "no-earlier-holder")
		eq(l.cut, "combat")
		deepEq(l.window, { 0, 0 })
		eq(l.cells.peak.status, "insufficient")
		eq(l.cells.peak.reason, "short-window")
	end)

	it("says first after a change of the monitored mob", function()
		local spec = known(function(sp)
			sp.mobs = { { name = "Gorrak" }, { name = "Pup" } }
			sp.events[#sp.events] = { 400, "T", 2 }
			sp.events[#sp.events + 1] = { 420, "A", 2, 1, 0, "0" }
			sp.events[#sp.events + 1] = { 500, "c" }
		end)
		local out = model(build(spec))
		eq(out.count, 2)
		local l = out.list[2]
		eq(l.mob, 2)
		eq(l.kind, "first")
		eq(l.cut, "target")
		deepEq(l.window, { 400, 420 })
		eq(l.cells.peak.status, "insufficient")
		eq(l.cells.peak.reason, "no-readings")
		local entry = l.missing[1]
		eq(entry.kind, "noreading")
		eq(entry.u, 1)
		-- the first loss ended when the enemy changed: at least
		local after = out.list[1].cells.after
		eq(after.category, "calculated")
		eq(after.value.ends, "next")
	end)

	it("says reload in the first period after a /reload, with the session before", function()
		local s = build{ units = { ME, TANK, KOR }, after = "before-1",
			events = { { 0, "C", 0, 0, 0, "r" }, { 0, "M", 0, 0, 0, "v" }, { 0, "T", 1 }, { 30, "A", 1, 3, 0, "0" },
				{ 200, "c" } },
			rows = series({}, 3, 1, 5, 25, function(t) return 800 + t end), dur = 200 }
		local l = model(s).list[1]
		eq(l.kind, "reload")
		eq(l.after, "before-1")
		eq(l.cells.holder.reason, "reload")
		eq(l.cells.holder.after, "before-1")
		eq(l.cut, "combat")
		deepEq(l.window, { 0, 30 })
		deepEq(value(l.cells.peak), { pct = 82.5, t = 25, before = 5 })
		deepEq(value(l.cells.after), { held = 170, ends = "combat" })
	end)

	it("marks a pet, by its flag or its token", function()
		for _, pet in ipairs({ { name = "Wolf", token = "pet", pet = true }, { name = "Cat", token = "partypet2" },
			{ name = "Boar", token = "raidpet12" } }) do
			local spec = known(function(sp) sp.units[3] = pet end)
			eq(model(build(spec)).list[1].pet, true, pet.token)
		end
	end)

	it("gives no entry to an A to a tank, out of combat, or without a mob", function()
		local spec = known(function(sp)
			sp.events[#sp.events + 1] = { 520, "A", 1, 3, 2, "0", "1" }   -- after the c: out of combat
		end)
		local out, report = model(build(spec))
		eq(out.count, 1)
		eq(#out.list, 1)
		eq(#report.rows.aggroLosses.value, 1)
	end)
end)

describe("the window and its cuts (§11.4)", function()
	it("is cut at the start of combat", function()
		local s = build{ units = { ME, TANK, KOR },
			events = { { 0, "C", 0, 0, 0, "1" }, { 0, "M", 0, 0, 0, "v" }, { 0, "T", 1 }, { 0, "A", 1, 2, 0, "1" },
				{ 32, "A", 1, 3, 2, "0", "1" }, { 200, "c" } },
			rows = series({}, 3, 1, 5, 30, function(t) return 500 + 10 * t end), dur = 200 }
		local l = model(s).list[1]
		eq(l.cut, "combat")
		deepEq(l.window, { 0, 32 })
		eq(l.cells.run.value.why, "first")
		eq(l.cells.run.value.from, 5)
		isNil(l.cells.run.cut, "nothing before the first reading is missing")
		eq(value(l.cells.start).t, 5)
	end)

	it("is cut at the previous A of the same mob: two close losses never count one rise twice", function()
		local spec = known(function(sp)
			sp.events[#sp.events] = { 350, "A", 1, 1, 2, "0", "1" }
			sp.events[#sp.events + 1] = { 500, "c" }
			series(sp.rows, 1, 1, 305, 345, function(t) return 600 + (t - 300) * 8 end)
			sortRows(sp.rows)
		end)
		local out = model(build(spec))
		eq(out.count, 2)
		local l = out.list[2]
		eq(l.kind, "from")
		eq(l.from, 2)
		eq(l.cut, "holder")
		deepEq(l.window, { 340, 350 })
		deepEq(value(l.cells.holder), { u = 2, tank = true, since = 340 })
		eq(value(l.cells.run).readings, 2)
		deepEq(value(l.cells.start), { pct = 92, t = 340 })
		deepEq(value(l.cells.finish), { pct = 96, t = 345 })
		eq(l.cells.trend.status, "insufficient")
		eq(l.cells.trend.reason, "few-values")
		-- the loss before ended at the A of the tank, which is not a loss
		deepEq(value(out.list[1].cells.after), { held = 40, ends = "next", u = 2, tank = true })
	end)

	it("is cut at the last change of the monitored mob", function()
		local s = build{ units = { ME, TANK, KOR }, mobs = { { name = "Gorrak" }, { name = "Pup" } },
			events = { { 0, "C", 0, 0, 0, "1" }, { 0, "M", 0, 0, 0, "v" }, { 0, "T", 1 }, { 0, "A", 1, 2, 0, "1" },
				{ 100, "T", 2 }, { 100, "A", 2, 2, 0, "1" }, { 130, "A", 2, 3, 2, "0", "1" }, { 200, "c" } },
			rows = series({}, 3, 2, 105, 125, function(t) return 900 + t - 100 end), dur = 200 }
		local l = model(s).list[1]
		-- the A of the tank at 10.0 s and the change of mob share the tenth: the earlier cut (target) is named
		eq(l.cut, "target")
		deepEq(l.window, { 100, 130 })
		deepEq(value(l.cells.peak), { pct = 92.5, t = 125, before = 5 })
	end)

	it("under 1 s has no peak and no margin, but the facts of the events", function()
		local s = build{ units = { ME, TANK, KOR },
			events = { { 0, "C", 0, 0, 0, "1" }, { 0, "M", 0, 0, 0, "v" }, { 0, "T", 1 },
				{ 4, "L", 1, 3, 0, "w", "1", "0", "cm" }, { 6, "A", 1, 3, 2, "0", "1" }, { 200, "c" } },
			rows = { { 2, 1, 3, 900, "0" }, { 5, 1, 3, 950, "0" } }, dur = 200 }
		local l = model(s).list[1]
		deepEq(l.window, { 0, 6 })
		for _, key in ipairs({ "peak", "run", "start", "finish", "margin", "change", "trend" }) do
			eq(l.cells[key].status, "insufficient", key)
			eq(l.cells[key].reason, "short-window", key)
			isNil(l.cells[key].value, key)
		end
		eq(#value(l.cells.alerts), 1)
	end)
end)

describe("the peak (§11.5)", function()
	it("counts rows 0, 1 and 4 under 100 %, never 2, 3 and 4 from 100 % on", function()
		local s = build{ units = { ME, TANK, KOR },
			events = { { 0, "C", 0, 0, 0, "1" }, { 0, "M", 0, 0, 0, "v" }, { 0, "T", 1 }, { 0, "A", 1, 2, 0, "1" },
				{ 300, "A", 1, 3, 2, "0", "1" }, { 400, "c" } },
			rows = { { 260, 1, 3, 800, "0" }, { 265, 1, 3, 850, "1" }, { 270, 1, 3, 990, "4" }, { 275, 1, 3, 1050, "4" },
				{ 280, 1, 3, 999, "2" }, { 285, 1, 3, 1000, "3" }, { 290, 1, 3, 940, "1" } }, dur = 400 }
		local l = model(s).list[1]
		deepEq(value(l.cells.peak), { pct = 99, t = 270, before = 30 })
		eq(value(l.cells.run).readings, 4)
		deepEq(value(l.cells.start), { pct = 80, t = 260 })
		deepEq(value(l.cells.finish), { pct = 94, t = 290 })
	end)

	it("says at least for the top of the column (3843), estimated", function()
		local s = build{ units = { ME, TANK, KOR },
			events = { { 0, "C", 0, 0, 0, "1" }, { 0, "M", 0, 0, 0, "v" }, { 0, "T", 1 }, { 0, "A", 1, 2, 0, "1" },
				{ 300, "A", 1, 3, 2, "0", "1" }, { 400, "c" } },
			rows = { { 280, 1, 3, 800, "0" }, { 285, 1, 3, 3843, "1" }, { 290, 1, 3, 900, "1" } }, dur = 400 }
		local p = model(s).list[1].cells.peak
		eq(p.category, "estimated")
		eq(p.lower, true)
		eq(p.value.pct, 384.3)
	end)
end)

describe("the run and the gaps (§11.5, §11.7)", function()
	-- the known fight with the rows of Kor changed between 25.0 s and 30.0 s
	local function withKor(fn, more)
		return known(function(sp)
			local rows = {}
			for _, r in ipairs(sp.rows) do
				if r[3] ~= 3 or r[1] < 250 then rows[#rows + 1] = r end
			end
			fn(rows)
			sortRows(rows)
			sp.rows = rows
			if more then more(sp) end
		end)
	end

	it("stops at a row without a number, says from when and why, and counts the unknown time", function()
		local spec = withKor(function(rows)
			series(rows, 3, 1, 250, 270, function(t) return 700 + (t - 250) * 5 end)
			rows[#rows + 1] = { 275, 1, 3, -1, "S" }
			series(rows, 3, 1, 280, 295, function(t) return 700 + (t - 250) * 5 end)
		end)
		local l = model(build(spec)).list[1]
		local run = value(l.cells.run)
		eq(run.why, "row")
		eq(run.reason, "secret")
		eq(run.from, 280)
		eq(run.at, 270)
		eq(run.readings, 4)
		eq(l.cells.run.cut, true)
		deepEq(value(l.cells.start), { pct = 85, t = 280 })
		deepEq(value(l.cells.margin), { from = 15, to = 7.5 })
		deepEq(value(l.cells.peak), { pct = 92.5, t = 295, before = 5 })
		eq(l.cells.peak.unknownTime, 5)
		eq(value(l.cells.unknown), 5)
		deepEq(l.missing, { { kind = "unknown", from = 275, to = 280, reason = "secret", u = 3 } })
	end)

	it("says Not available with the reason when nothing is readable after the gap, never a number", function()
		local spec = withKor(function(rows)
			series(rows, 3, 1, 250, 270, function(t) return 700 + (t - 250) * 5 end)
			series(rows, 3, 1, 275, 295, function() return -1 end, function() return "S" end)
		end)
		local l = model(build(spec)).list[1]
		deepEq(value(l.cells.peak), { pct = 80, t = 270, before = 30 })
		eq(value(l.cells.run).readings, 0)
		for _, key in ipairs({ "start", "finish", "margin", "change", "trend" }) do
			eq(l.cells[key].status, "na", key)
			eq(l.cells[key].reason, "secret", key)
			isNil(l.cells[key].value, key)
		end
		eq(value(l.cells.unknown), 25)
	end)

	it("says Not available with the reason when the window has no reading at all", function()
		local spec = withKor(function(rows)
			series(rows, 3, 1, 250, 295, function() return -1 end, function() return "E" end)
		end)
		local l = model(build(spec)).list[1]
		for _, key in ipairs({ "peak", "start", "margin", "trend" }) do
			eq(l.cells[key].status, "na", key)
			eq(l.cells[key].reason, "error", key)
		end
		eq(value(l.cells.unknown), 50, "the gap opened at 24.5 s covers the window")
	end)

	it("stops at a pause of the recording (G)", function()
		local spec = withKor(function(rows)
			series(rows, 3, 1, 250, 270, function(t) return 700 + (t - 250) * 5 end)
			series(rows, 3, 1, 285, 295, function(t) return 700 + (t - 250) * 5 end)
		end, function(sp)
			insertEvent(sp, { 285, "G", 0, 0, 0, "t", "-", "-", 10 })
		end)
		local l = model(build(spec)).list[1]
		eq(l.cells.run.value.why, "tick")
		eq(l.cells.run.value.from, 285)
		eq(value(l.cells.unknown), 10)
		eq(l.missing[1].kind, "tick")
	end)

	it("stops at the exit from the threat list", function()
		local spec = withKor(function(rows)
			series(rows, 3, 1, 250, 295, function(t) return 700 + (t - 250) * 5 end)
		end, function(sp)
			insertEvent(sp, { 282, "S", 1, 3, 0, "-", "W" })
			insertEvent(sp, { 284, "S", 1, 3, 0, "W", "-" })
		end)
		local l = model(build(spec)).list[1]
		eq(l.cells.run.value.why, "exit")
		eq(l.cells.run.value.from, 285)
	end)

	it("stops at a band without values, with the reason of the mode", function()
		local spec = known(function(sp)
			insertEvent(sp, { 281, "M", 0, 0, 0, "n", "S" })
			insertEvent(sp, { 284, "M", 0, 0, 0, "v" })
			local rows = {}
			for _, r in ipairs(sp.rows) do
				if r[1] < 281 or r[1] > 284 then rows[#rows + 1] = r end
			end
			sp.rows = rows
		end)
		local l = model(build(spec)).list[1]
		eq(l.outcome, "values")
		eq(l.cells.run.value.why, "mode")
		eq(l.cells.run.value.reason, "secret")
		eq(l.cells.run.value.from, 285)
		deepEq(l.missing, { { kind = "mode", from = 281, to = 284, reason = "secret" } })
		eq(value(l.cells.unknown), 3)
	end)

	it("never joins two mobs: a reading on another mob is a break", function()
		local spec = withKor(function(rows)
			series(rows, 3, 1, 250, 270, function(t) return 700 + (t - 250) * 5 end)
			rows[#rows + 1] = { 275, 2, 3, 100, "0" }
			series(rows, 3, 1, 280, 295, function(t) return 700 + (t - 250) * 5 end)
		end, function(sp) sp.mobs = { { name = "Gorrak" }, { name = "Pup" } } end)
		local l = model(build(spec)).list[1]
		eq(l.cells.run.value.why, "mob")
		eq(l.cells.run.value.from, 280)
	end)
end)

describe("the trend (§11.5)", function()
	it("is the monitor's regression on the same readings, with its confidence thresholds", function()
		local TC = Mock.ns.ThreatCalc
		local cases = {
			{ name = "linear", p = function(t) return 700 + (t - 250) * 5 end, count = 6, confidence = "medium" },
			{ name = "noisy", p = function(t) return 800 + ((t / 5) % 2) * 60 end, count = 6, confidence = "low" },
			{ name = "medium", p = function(t) return 700 + (t - 250) * 3 + ((t / 5) % 3) * 12 end, count = 6 },
			{ name = "three", p = function(t) return 700 + (t - 250) * 2 end, count = 3, confidence = "low" },
		}
		for _, case in ipairs(cases) do
			local first = 300 - case.count * 5
			local spec = known(function(sp)
				local rows = {}
				for _, r in ipairs(sp.rows) do
					if r[3] ~= 3 or r[1] >= 300 then rows[#rows + 1] = r end
				end
				series(rows, 3, 1, first, 295, case.p)
				sortRows(rows)
				sp.rows = rows
			end)
			local trend = model(build(spec)).list[1].cells.trend
			local ring = TC.NewSamples()
			for t = first, 295, 5 do TC.Push(ring, t / 10, case.p(t) / 10) end
			local slope, confidence, n, r2 = TC.Trend(ring)
			eq(trend.status, "ok", case.name)
			near(trend.value.slope, slope, 1e-9, case.name)
			eq(trend.value.confidence, confidence, case.name)
			eq(trend.value.n, n, case.name)
			near(trend.value.r2, r2, 1e-9, case.name)
			if case.confidence then eq(confidence, case.confidence, case.name) end
		end
	end)

	it("needs 3 readings over 0.5 s, and 8 with R² >= 0.8 for high confidence (5 s at 2 Hz, Q46)", function()
		local TC = Mock.ns.ThreatCalc
		local ts, ps = {}, {}
		for i = 1, 8 do ts[i], ps[i] = 25 + i / 2, 70 + i * 2.5 end
		local slope, confidence, n, r2 = TC.TrendOf(ts, ps, 1, 8)
		near(slope, 5, 1e-9)
		eq(confidence, "high")
		eq(n, 8)
		near(r2, 1, 1e-9)
		eq(select(2, TC.TrendOf(ts, ps, 2, 8)), "medium", "7 readings")
		slope, confidence = TC.TrendOf({ 1, 1.1, 1.2 }, { 50, 51, 52 }, 1, 3)
		isNil(slope)
		eq(confidence, "unknown")
		slope = TC.TrendOf({ 1, 1.25, 1.5 }, { 50, 51, 52 }, 1, 3)
		near(slope, 4, 1e-9)
		isNil((TC.TrendOf({}, {}, 1, 0)))
	end)
end)

describe("the other facts of the window (§11.6)", function()
	it("names at most 5 other units above Warning: the player, the tanks, then by index", function()
		local units = { ME, TANK, KOR }
		for i = 4, 10 do
			units[i] = { name = "Unit" .. i, role = i == 9 and "TANK" or "DAMAGER", token = "raid" .. i }
		end
		local spec = known(function(sp)
			sp.units = units
			for u = 4, 10 do
				table.insert(sp.events, 8, { 0, "S", 1, u, 0, "S", "-" })
				sp.events[#sp.events + 1] = { 0, "S", 1, u, 0, "S", "-" }
			end
			local events = {}
			for _, e in ipairs(sp.events) do events[#events + 1] = e end
			for u = 4, 10 do events[#events + 1] = { 275, "S", 1, u, 0, u % 2 == 0 and "D" or "W", "S" } end
			table.sort(events, function(a, b) return a[1] < b[1] end)
			sp.events = events
		end)
		local others = value(model(build(spec)).list[1].cells.others)
		eq(others.total, 8)
		eq(others.more, 3)
		eq(#others.list, 5)
		local order = {}
		for i, e in ipairs(others.list) do order[i] = e.u end
		deepEq(order, { 1, 9, 4, 5, 6 })
		eq(others.list[3].state, "D")
		eq(others.list[4].state, "W")
		isNil(others.list[3].pct, "no reading of unit 4")
	end)

	it("says what came after: the end of combat, a change of mob, an interruption, events stopped", function()
		local ends = {
			{ "combat", function(sp) sp.events[18] = { 345, "c" } sp.events[19] = nil end, 45, false },
			{ "target", function(sp)
				sp.mobs = { { name = "Gorrak" }, { name = "Pup" } }
				sp.events[18] = { 330, "T", 2 }
			end, 30, true },
			{ "interrupted", function(sp)
				sp.events[19], sp.events[18] = nil, nil
				sp.state, sp.ended = "interrupted", "reload"
			end, nil, true },
			{ "events", function(sp)
				sp.events[18] = { 325, "Z", 0, 0, 0, "e" }
				sp.events[19] = nil
			end, 25, true },
		}
		for _, case in ipairs(ends) do
			local spec = known(case[2])
			local s = build(spec)
			local out = model(s)
			local after = out.list[1].cells.after
			eq(after.value.ends, case[1], case[1])
			if case[3] then eq(after.value.held, case[3], case[1]) else truthy(after.value.held > 0, case[1]) end
			eq(after.lower, case[4] or nil, case[1])
			eq(after.category, case[4] and "estimated" or "calculated", case[1])
			if case[1] == "events" then
				eq(out.lower, true)
				eq(out.eventsCut, 325)
			end
		end
	end)
end)

describe("the outcomes of the window (§11.8)", function()
	it("state only: who and when and the game states, no number", function()
		local spec = known(function(sp)
			sp.events[2] = { 0, "M", 0, 0, 0, "s" }
			for _, r in ipairs(sp.rows) do r[4], r[5] = -1, r[5] == "3" and "d" or "b" end
		end)
		local l = model(build(spec)).list[1]
		eq(l.outcome, "state")
		for _, key in ipairs({ "peak", "run", "start", "finish", "margin", "change", "trend" }) do
			eq(l.cells[key].status, "na", key)
			eq(l.cells[key].reason, "state-only", key)
		end
		eq(l.cells.state.category, "detected")
		eq(l.cells.state.basis, "game")
		eq(#value(l.cells.state), 3)
		eq(value(l.cells.holder).u, 2)
		eq(value(l.cells.after).ends, "next")
		eq(l.missing[1].kind, "state")
	end)

	it("nothing readable in the window: Not available with the mode's reason", function()
		local spec = known(function(sp)
			insertEvent(sp, { 200, "M", 0, 0, 0, "n", "S" })
			local rows = {}
			for _, r in ipairs(sp.rows) do
				if r[1] < 200 or r[1] > 300 then rows[#rows + 1] = r end
			end
			sp.rows = rows
		end)
		local l = model(build(spec)).list[1]
		eq(l.outcome, "none")
		eq(l.cells.peak.reason, "secret")
		eq(l.cells.state.status, "na")
		eq(l.cells.others.status, "na")
		eq(value(l.cells.holder).u, 2)
		eq(#value(l.cells.deaths), 1)
	end)

	it("mixed: values and state in the window, the run stops at the band", function()
		local spec = known(function(sp)
			insertEvent(sp, { 260, "M", 0, 0, 0, "s" })
			insertEvent(sp, { 275, "M", 0, 0, 0, "v" })
			for _, r in ipairs(sp.rows) do
				if r[1] >= 260 and r[1] < 275 then r[4], r[5] = -1, r[5] == "3" and "d" or "b" end
			end
		end)
		local l = model(build(spec)).list[1]
		eq(l.outcome, "mixed")
		eq(l.cells.state.basis, "mixed")
		eq(l.cells.run.value.why, "row")
		eq(l.cells.run.value.reason, "state-only")
		eq(l.cells.run.value.from, 275)
		deepEq(value(l.cells.peak), { pct = 92.5, t = 295, before = 5 })
	end)

	it("samples stopped before the window: Not available (limit); the events stay", function()
		local spec = known(function(sp)
			sp.trunc = 240
			local rows = {}
			for _, r in ipairs(sp.rows) do
				if r[1] < 240 then rows[#rows + 1] = r end
			end
			sp.rows = rows
		end)
		local l = model(build(spec)).list[1]
		eq(l.outcome, "limit")
		eq(l.cells.peak.reason, "limit")
		eq(#value(l.cells.alerts), 2)
		eq(l.missing[#l.missing].kind, "limit")
	end)

	it("a session with nothing readable has no entry", function()
		local s = build{ units = { ME, TANK, KOR }, mode = "none",
			events = { { 0, "C", 0, 0, 0, "1" }, { 0, "M", 0, 0, 0, "n", "S" }, { 0, "T", 1 }, { 200, "c" } },
			rows = series({}, 3, 1, 5, 195, function() return -1 end, function() return "S" end), dur = 200 }
		for i = 1, 3 do s.q.v[i], s.q.x[i] = 0, 10 end
		local out, report = model(s)
		eq(report.rows.aggroLosses.status, "na")
		eq(out.status, "na")
		eq(out.reason, "secret")
		isNil(out.count)
		eq(#out.list, 0)
	end)
end)

describe("the model as a whole (AL-01, AL-05, AL-07; ADR 0022)", function()
	local function stored(spec)
		local s = build(spec)
		truthy(St().Add(s))
		truthy(St().Closed(s, true))
		for _ = 1, 50 do if s.sum then break end Mock.Advance(0.02, 0.02) end
		return s
	end

	local function built(id)
		local report
		R().Build(id, function(r) report = r end)
		for _ = 1, 200 do
			if report then break end
			Mock.Advance(0.02, 0.02)
		end
		return report
	end

	it("gives the same entries for the same session, in slices or in one pass, and leaves the session untouched", function()
		local spec = known(function(sp)
			sp.events[#sp.events] = { 350, "A", 1, 1, 2, "0", "1" }
			sp.events[#sp.events + 1] = { 380, "A", 1, 3, 1, "0", "0" }
			sp.events[#sp.events + 1] = { 500, "c" }
		end)
		local s = build(spec)
		local function copy(v)
			if type(v) ~= "table" then return v end
			local out = {}
			for k, x in pairs(v) do out[k] = copy(x) end
			return out
		end
		local before = copy(s)
		local whole = model(s)
		local steps = 0
		local sliced = model(s, function() steps = steps + 1 end)
		deepEq(sliced, whole)
		deepEq(model(s), whole, "same session, same entries")
		truthy(steps > 0)
		eq(whole.count, 3)
		local times = {}
		for i, l in ipairs(whole.list) do times[i] = l.t end
		deepEq(times, { 300, 350, 380 }, "in time order")
		deepEq(s, before, "the session is only read")
	end)

	it("is built with the report: report.aggroLost, the report itself unchanged", function()
		local s = stored(known())
		local report = built(s.id)
		notNil(report)
		notNil(report.aggroLost)
		eq(report.aggroLost.count, 1)
		local plain = R().Compute(s, assert(S().Decode(s)))
		local copy = {}
		for k, v in pairs(report) do if k ~= "aggroLost" then copy[k] = v end end
		deepEq(copy, plain)
	end)

	it("matches the report's row and Analytics' aggroTaken (AL-05)", function()
		local spec = known(function(sp)
			sp.events[#sp.events] = { 350, "A", 1, 1, 2, "0", "1" }
			sp.events[#sp.events + 1] = { 500, "c" }
		end)
		local s = build(spec)
		local d = assert(S().Decode(s))
		local out, report = model(s)
		local metrics = Mock.ns.Metrics.Compute(s, d)
		eq(out.count, 2)
		eq(#report.rows.aggroLosses.value, 2)
		eq(metrics.cells.aggroTaken.value, 2)
	end)

	it("with the switch off computes nothing: the report has no aggroLost", function()
		Mock.ns.Features.aggrolost = false
		local s = stored(known())
		local report = built(s.id)
		notNil(report)
		isNil(report.aggroLost)
		Mock.ns.Features.aggrolost = true
	end)

	for _, outcome in ipairs(Fight.OUTCOMES) do
		it("works on a recording of the real recorder in " .. outcome, function()
			local pull = Fight.new{
				player = { class = "MAGE", role = "DAMAGER", ranged = true },
				party = { { key = "tank", role = "TANK", name = "Bram" }, { key = "healer", class = "PRIEST" } },
				mobs = { { key = "boss", tokens = { "target", "boss1" }, classification = "worldboss", name = "Gorrak" } },
			}
			pull:outcome(outcome)
			pull:at(0):start():threat("boss", "tank", 1000):threat("boss", "player", { raw = 500, scaled = 40 })
			pull:at(5):threat("boss", "player", { raw = 900, scaled = 85 })
			pull:at(10):threat("boss", "player", { raw = 1200, scaled = 120 }):aggro("boss", "player")
			pull:at(20):stop()
			pull:finish()
			Mock.Advance(7)
			local report = built(St().List()[1].id)
			notNil(report, outcome)
			local al = report.aggroLost
			notNil(al, outcome)
			if outcome == "none" then
				eq(al.status, "na", outcome)
			else
				eq(al.count, #report.rows.aggroLosses.value, outcome)
				truthy(al.count >= 1, outcome)
				local l = al.list[1]
				eq(l.outcome, outcome == "values" and "values" or "state", outcome)
				eq(l.cells.cause.reason, "no-combat-log")
				if outcome == "values" then
					eq(l.cells.peak.status, "ok")
					truthy(l.cells.peak.value.pct >= 85)
				else
					eq(l.cells.peak.reason, "state-only")
				end
			end
			eq(#Mock.errors, 0, outcome)
		end)
	end
end)

describe("the words of a card (SPEC-05 §11.11, M10.3)", function()
	local function rows(spec)
		local out, report = model(build(spec))
		report.aggroLost = out
		local l = out.list[1]
		local by = {}
		for _, row in ipairs(AL().Rows(report, l)) do by[row.key] = row end
		return by, l, report
	end

	it("gives every row in order with a category, the same words for the card, the detail and the tooltip", function()
		local by, l, report = rows(known())
		local list = AL().Rows(report, l)
		eq(#list, #AL().ROWS)
		for i, spec in ipairs(AL().ROWS) do
			eq(list[i].key, spec[1])
			notNil(list[i].category, spec[1])
			truthy(list[i].text ~= "", spec[1])
		end
		eq(AL().Headline(report, l), "Kor took the enemy from Bram (tank)")
		eq(by.holder.text, "Bram (tank) held it from 0:00.0")
		eq(by.states.text, "Kor: Warning from 0:27.0, Danger from 0:29.0")
		eq(by.others.text, "You (Danger, 40.0 %)")
		eq(by.after.text, "Kor held it for 4.0 s, then Bram (tank) again")
		contains(by.events.text, "Coach tip (rule D3) at 0:28.0 (estimated, medium confidence)")
		contains(by.events.text, "Alert: Danger · Kor · 0:29.0 (calculated, medium confidence)")
		contains(by.events.text, "(muted)")
		contains(by.events.text, "Bram died at 0:29.8")
		eq(AL().Text(report, l, by.margin), "Points from holder: 30.0 → 7.5 (calculated)")
		local tip = AL().Tooltip(report, l, by.margin)
		eq(tip[1], "Points from holder")
		eq(tip[#tip], "In the 5.0 s before (0:25.0–0:30.0)")
		eq(AL().Notes(report, l)[1], "The cause is not known.")
		eq(AL().Find(report, 300, 3), l)
		isNil(AL().Find(report, 300, 2))
		eq(#AL().MarkerLines(report, l), 3)
	end)

	it("says a pet beside its name, and the player's own as yours", function()
		for token, text in pairs({ pet = "Wolf (your pet)", partypet2 = "Wolf (pet)" }) do
			local _, l, report = rows(known(function(sp) sp.units[3] = { name = "Wolf", token = token, pet = true } end))
			eq(AL().Headline(report, l), text .. " took the enemy from Bram (tank)")
		end
	end)

	it("lists six alerts, tips and deaths at most, then how many more", function()
		local _, l, report = rows(known(function(sp)
			for i = 1, 6 do insertEvent(sp, { 280 + i, "D", 0, 1, 0, "g" }) end
		end))
		local lines = {}
		for line in (AL().Rows(report, l)[10].text .. "\n"):gmatch("(.-)\n") do lines[#lines + 1] = line end
		eq(#lines, AL().MAX_LIST + 1)
		eq(lines[#lines], Mock.ns.L.TIMELINE_MORE:format(4))
	end)

	it("keeps predicted and hypothesis on the alerts and tips recorded so", function()
		local _, l, report = rows(known(function(sp)
			insertEvent(sp, { 271, "H", 0, 1, 0, "M", "h", "-" })
			insertEvent(sp, { 272, "L", 1, 1, 0, "w", "1", "0", "ph" })
		end))
		local text = AL().Rows(report, l, true)[10].text
		local L = Mock.ns.L
		contains(text, L.AGGROLOST_RECORDED:format("", L.CAT_HYPOTHESIS, L.CAT_UNKNOWN))
		contains(text, L.AGGROLOST_RECORDED:format("", L.CAT_PREDICTED, L.CONF_HIGH))
	end)

	it("says what is missing with the reason, and never a number after a gap with no reading", function()
		local by, l, report = rows(known(function(sp)
			for _, r in ipairs(sp.rows) do
				if r[3] == 3 and r[1] >= 280 and r[1] < 300 then r[4], r[5] = -1, "S" end
			end
		end))
		eq(by.change.status, "na")
		eq(by.change.category, "unknown")
		eq(by.change.text, "Not available · secret value")
		eq(by.margin.text, "Not available · secret value")
		contains(by.peak.text, "of the window unknown")
		contains(by.missing.text, "Kor: no readings")
		eq(by.missing.category, "unknown")
		eq(AL().MarkerLines(report, l)[2], "Not available · secret value (unknown)")
	end)

	it("says the outcome's note with nothing readable and with the samples stopped", function()
		local _, l, report = rows(known(function(sp)
			insertEvent(sp, { 200, "M", 0, 0, 0, "n", "S" })
			local kept = {}
			for _, r in ipairs(sp.rows) do
				if r[1] < 200 or r[1] > 300 then kept[#kept + 1] = r end
			end
			sp.rows = kept
		end))
		eq(AL().OutcomeNote(report, l), "Nothing was readable in the 5.0 s before (secret value).")
		eq(#AL().Notes(report, l), 1, "the cause only: there is no percentage")
		_, l, report = rows(known(function(sp)
			sp.trunc = 240
			local kept = {}
			for _, r in ipairs(sp.rows) do
				if r[1] < 240 then kept[#kept + 1] = r end
			end
			sp.rows = kept
		end))
		eq(AL().OutcomeNote(report, l), "Samples stopped at 0:24.0 (limit reached).")
	end)

	it("has one line in /atw debug with counts and costs, never a name", function()
		eq(AL().DebugLines({})[1], "aggro lost: on, no report built yet")
		local s = build(known())
		truthy(St().Add(s))
		truthy(St().Closed(s, true))
		local done
		R().Build(s.id, function(r) done = r end)
		for _ = 1, 200 do
			if done then break end
			Mock.Advance(0.02, 0.02)
		end
		matches(AL().DebugLines({})[1], "^aggro lost: on, 1 losses in the last report, computed in .- over %d+ frames$")
		contains(table.concat(Mock.ns.Timeline.DebugLines(), "\n"), "aggro lost: on")
	end)
end)
