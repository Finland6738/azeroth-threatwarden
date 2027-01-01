-- Data/Report.lua (SPEC-05 §3, §7 M4.4; REC-10, REC-11; ADR 0003): known sessions with known answers for every metric
-- in the three probe outcomes and in a mixed session, interrupted and truncated ones, no readable mob, "Insufficient
-- data" under 3 useful readings, lower bounds with partial coverage, the build in slices equal to the one-pass build,
-- the summary `sum`, the words, and recordings of the real recorder in the three outcomes.

before_boot(function(M) M.reports = true end)   -- the folder of the reports is loaded (ADR 0043)

before_boot(function(M)
	M.features = { monitor = true, alerts = true, coach = true, recording = true, reports = true, aggrolost = false, rolesignals = false }
end)

local function R() return Mock.ns.Report end
local function S() return Mock.ns.Session end
local function St() return Mock.ns.Storage end
local function L() return Mock.ns.L end

local counter = 0

-- A session built with the Session API. spec: units, mobs, events { t, k, m, u, v, a, b, c, n }, rows
-- { t, m, u, p, code }, q = { v, s, x }, dur, fight, state, ended, trunc.
local function build(spec)
	counter = counter + 1
	local s = S().New{ id = "t-" .. counter, started = 1000 + counter, group = "party",
		rec = { hz = 2, warning = 80, danger = 95 } }
	for _, u in ipairs(spec.units or {}) do S().AddUnit(s, u, 0) end
	for _, m in ipairs(spec.mobs or {}) do S().AddMob(s, m, 0) end
	for _, e in ipairs(spec.events or {}) do
		S().AddEvent(s, e[1], e[2], e[3], e[4], e[5], e[6], e[7], e[8], e[9])
	end
	for _, r in ipairs(spec.rows or {}) do S().AddRow(s, r[1], r[2], r[3], r[4], r[5]) end
	if spec.q then
		for key, list in pairs(spec.q) do for i, v in ipairs(list) do s.q[key][i] = v end end
	end
	S().Join(s)
	s.state, s.ended = spec.state or "complete", spec.ended or "combat"
	s.dur, s.fight, s.trunc = spec.dur or 0, spec.fight or spec.dur or 0, spec.trunc
	return s
end

local function compute(s) return R().Compute(s, assert(S().Decode(s))) end

local function unit(report, name)
	for _, u in ipairs(report.units) do if u.name == name then return u end end
	error("no unit " .. name)
end

local function value(cell)
	eq(cell.status, "ok", cell.key)
	return cell.value
end

local ME = { name = "Testchar", role = "DAMAGER", token = "player", me = true }
local TANK = { name = "Bram", class = "WARRIOR", role = "TANK", token = "party1" }
local KOR = { name = "Kor", class = "ROGUE", role = "DAMAGER", token = "party2" }
local BOSS = { name = "Gorrak", class = "elite", npc = 448 }
local ADD = { name = "Pup", class = "normal" }

-- A fight of 40 s in `values` with one of everything.
local function known()
	return {
		units = { ME, TANK, KOR }, mobs = { BOSS, ADD }, dur = 400,
		events = {
			{ 0, "C", 0, 0, 0, "1" }, { 0, "M", 0, 0, 0, "v" }, { 0, "T", 1 },
			{ 0, "A", 1, 2, 0, "1" }, { 0, "S", 1, 2, 0, "S", "-" }, { 0, "S", 1, 1, 0, "S", "-" },
			{ 100, "S", 1, 1, 0, "W", "S" }, { 130, "S", 1, 1, 0, "S", "W" }, { 200, "S", 1, 1, 0, "D", "S" },
			{ 260, "S", 1, 1, 0, "W", "D" }, { 300, "S", 1, 1, 0, "S", "W" },
			{ 310, "A", 1, 3, 2, "0", "1" }, { 320, "S", 1, 3, 0, "D", "-" },
			{ 330, "D", 0, 2, 0, "g" }, { 332, "D", 0, 2, 0, "p" },
			{ 350, "L", 1, 1, 0, "w", "1", "0" }, { 351, "L", 1, 1, 0, "d", "2", "1" },
			{ 360, "N", 0, 0, 0, "e", "1" }, { 400, "c" },
		},
		rows = {
			{ 10, 1, 1, 400, "0" }, { 10, 1, 2, 1000, "3" }, { 100, 1, 1, 820, "0" }, { 150, 1, 2, 1000, "3" },
			{ 200, 1, 1, 960, "1" }, { 260, 1, 1, 850, "1" }, { 285, 1, 3, 700, "0" }, { 290, 1, 2, 1000, "3" },
			{ 300, 1, 1, 500, "0" }, { 300, 1, 3, 950, "1" }, { 320, 1, 3, 1000, "3" }, { 330, 2, 1, 100, "0" },
		},
		q = { v = { 80, 80, 80 }, s = { 0, 0, 0 }, x = { 0, 0, 0 } },
	}
end

describe("a known session in values (SPEC-05 §3.2)", function()
	it("gives the known answer for every session metric, each with its category", function()
		local r = compute(build(known()))
		local d = r.rows.duration
		eq(d.category, "detected")
		eq(value(d).dur, 400)
		eq(d.value.fight, 400)
		eq(d.value.pulls, 1)
		falsy(d.lower)
		local mob = value(r.rows.mob)
		eq(mob.index, 1)
		eq(mob.name, "Gorrak")
		eq(mob.class, "elite")
		eq(mob.others, 1)
		eq(mob.encounter, "success")
		local tanks = value(r.rows.tanks)
		eq(r.rows.tanks.timeCategory, "calculated")
		eq(#tanks, 2)
		eq(tanks[1].unit, 2)
		eq(tanks[1].held, 310)
		eq(tanks[1].designated, true)
		eq(tanks[2].unit, 3)
		eq(tanks[2].held, 90)
		eq(tanks[2].designated, false)
		eq(#value(r.rows.tankChanges), 0)
		local losses = value(r.rows.aggroLosses)
		eq(#losses, 1)
		eq(losses[1].t, 310)
		eq(losses[1].to, 3)
		eq(losses[1].from, 2)
		eq(losses[1].points, 25)
		local deaths = value(r.rows.deaths)
		eq(#deaths, 1, "two records of one death")
		eq(deaths[1].unit, 2)
		local alerts = value(r.rows.alerts)
		eq(alerts.count, 2)
		eq(alerts.muted, 1)
		eq(alerts.kinds.warning, 1)
		eq(alerts.kinds.danger, 1)
		local q = value(r.rows.quality)
		eq(r.rows.quality.category, "calculated")
		eq(q.values, 100)
		eq(q.unknown, 0)
		eq(q.noMobTime, 0)
		eq(r.rows.quality.reason, nil)
	end)

	it("gives each unit its crossings, times, maximum, aggro and quality", function()
		local r = compute(build(known()))
		eq(r.units[1].name, "Testchar", "the player first")
		eq(r.units[2].name, "Bram", "then the designated tanks")
		local me = unit(r, "Testchar").cells
		eq(value(me.warningCross), 1, "S to W; D to W is no rise")
		eq(value(me.dangerCross), 1)
		eq(value(me.warningTime), 70)
		eq(value(me.dangerTime), 60)
		eq(me.warningTime.category, "calculated")
		eq(me.warningTime.basis, "thresholds")
		falsy(me.warningTime.lower)
		eq(value(me.maxPct).pct, 96)
		eq(me.maxPct.value.t, 200)
		eq(me.maxPct.category, "detected")
		eq(value(me.aggro), 0)
		local kor = unit(r, "Kor").cells
		eq(value(kor.dangerCross), 1, "the entry on the list")
		eq(value(kor.dangerTime), 80, "until the end of the combat")
		eq(value(kor.aggro), 1)
	end)

	it("summarizes it for the list (SPEC-02 §4.1)", function()
		deepEq(R().Summary(build(known())), { mob = 1, worst = "D", cross = 3, aggro = 1, valid = 100 })
	end)

	it("lists tank changes between two units treated as tanks", function()
		local spec = known()
		spec.events[12] = { 310, "A", 1, 3, 2, "1", "1" }
		local r = compute(build(spec))
		eq(#value(r.rows.tankChanges), 1)
		deepEq(r.rows.tankChanges.value[1], { t = 310, mob = 1, from = 2, to = 3 })
		eq(#value(r.rows.aggroLosses), 0)
	end)

	it("says points only with two readings with a number in the 3 s before and a rise", function()
		local spec = known()
		spec.rows[7] = { 200, 1, 3, 700, "0" }
		table.sort(spec.rows, function(a, b) return a[1] < b[1] end)
		local r = compute(build(spec))
		isNil(r.rows.aggroLosses.value[1].points)
	end)

	it("counts a rise from UNKNOWN only above the last known state", function()
		local spec = known()
		spec.events = {
			{ 0, "C", 0, 0, 0, "1" }, { 0, "M", 0, 0, 0, "v" }, { 0, "T", 1 },
			{ 0, "S", 1, 1, 0, "W", "-" }, { 50, "S", 1, 1, 0, "U", "W" }, { 60, "S", 1, 1, 0, "W", "U" },
			{ 70, "S", 1, 1, 0, "U", "W" }, { 80, "S", 1, 1, 0, "D", "U" }, { 400, "c" },
		}
		local me = unit(compute(build(spec)), "Testchar").cells
		eq(me.warningCross.value, 1)
		eq(me.dangerCross.value, 1)
	end)

	it("counts only inside the combat periods and while the mob is monitored", function()
		local spec = known()
		spec.events = {
			{ 0, "C", 0, 0, 0, "1" }, { 0, "M", 0, 0, 0, "v" }, { 0, "T", 1 }, { 0, "S", 1, 1, 0, "W", "-" },
			{ 100, "T", 2 }, { 150, "S", 2, 1, 0, "D", "-" }, { 200, "c" }, { 260, "C", 0, 0, 0, "2" },
			{ 270, "S", 2, 1, 0, "D", "-" }, { 300, "c" },
		}
		spec.dur, spec.fight = 300, 240
		local r = compute(build(spec))
		local me = unit(r, "Testchar").cells
		eq(me.warningTime.value, 100, "until the other mob")
		eq(me.dangerTime.value, 80, "until each end of combat")
		eq(me.dangerCross.value, 2, "a new combat starts again")
		eq(r.rows.duration.value.pulls, 2)
		eq(r.rows.duration.value.fight, 240)
	end)
end)

describe("partial coverage (REC-10)", function()
	it("shows lower bounds with the unknown time, in mode none, gaps and UNKNOWN states", function()
		local spec = known()
		spec.events = {
			{ 0, "C", 0, 0, 0, "1" }, { 0, "M", 0, 0, 0, "v" }, { 0, "T", 1 }, { 0, "S", 1, 1, 0, "W", "-" },
			{ 100, "M", 0, 0, 0, "n", "S" }, { 150, "M", 0, 0, 0, "v" }, { 250, "G", 0, 0, 0, "t", "-", "-", 20 },
			{ 300, "S", 1, 1, 0, "U", "W" }, { 320, "S", 1, 1, 0, "S", "U" }, { 400, "c" },
		}
		local r = compute(build(spec))
		local me = unit(r, "Testchar").cells
		eq(me.warningTime.status, "ok")
		eq(me.warningTime.category, "estimated")
		eq(me.warningTime.lower, true)
		eq(me.warningTime.unknownTime, 90, "50 s none + 20 gap + 20 UNKNOWN")
		eq(me.warningCross.lower, true)
		eq(me.aggro.category, "estimated")
		eq(r.rows.quality.value.noneTime, 50)
		eq(r.rows.quality.value.gapTime, 20)
		eq(R().CellText(r, me.warningTime), "at least 30.0 s · 9.0 s unknown")
		eq(R().CellText(r, me.warningCross), "at least 1")
	end)

	it("marks a unit with a read without a value", function()
		local spec = known()
		spec.rows[#spec.rows + 1] = { 340, 1, 1, -1, "S" }
		local me = unit(compute(build(spec)), "Testchar").cells
		eq(me.warningTime.lower, true)
		eq(me.warningTime.category, "estimated")
	end)

	it("counts the time without a monitored mob", function()
		local spec = known()
		spec.events = { { 0, "C", 0, 0, 0, "1" }, { 100, "T", 1 }, { 300, "T", 0, 0, 0, "n" }, { 400, "c" } }
		eq(compute(build(spec)).rows.quality.value.noMobTime, 200)
	end)
end)

describe("Insufficient data (REC-10)", function()
	it("is said for the whole row under 3 useful readings", function()
		local spec = known()
		spec.units = { ME, TANK, KOR, { name = "Sela", role = "HEALER", token = "party3" } }
		spec.rows[#spec.rows + 1] = { 340, 1, 4, 100, "0" }
		spec.rows[#spec.rows + 1] = { 350, 1, 4, 110, "0" }
		spec.q = { v = { 80, 80, 80, 2 }, s = { 0, 0, 0, 0 }, x = { 0, 0, 0, 0 } }
		local sela = unit(compute(build(spec)), "Sela")
		eq(sela.status, "insufficient")
		for _, key in ipairs(R().UNIT_CELLS) do
			eq(sela.cells[key].status, "insufficient", key)
			eq(sela.cells[key].category, "unknown", key)
		end
	end)

	it("is said for the maximum under 3 readings with a number and for states under 1 s known", function()
		local spec = known()
		spec.units = { ME }
		spec.rows = { { 10, 1, 1, 400, "0" }, { 20, 1, 1, 410, "0" }, { 30, 1, 1, -1, "a" } }
		spec.events = { { 0, "C", 0, 0, 0, "1" }, { 0, "T", 1 }, { 0, "S", 1, 1, 0, "S", "-" }, { 5, "c" } }
		spec.q = { v = { 5 }, s = { 0 }, x = { 0 } }
		local me = unit(compute(build(spec)), "Testchar").cells
		eq(me.maxPct.status, "insufficient")
		eq(me.warningTime.status, "insufficient")
		eq(me.quality.status, "ok")
	end)
end)

describe("state only", function()
	local function stateSpec()
		return {
			units = { ME, TANK }, mobs = { BOSS }, dur = 200,
			events = {
				{ 0, "C", 0, 0, 0, "1" }, { 0, "M", 0, 0, 0, "s" }, { 0, "T", 1 }, { 0, "A", 1, 2, 0, "1" },
				{ 0, "S", 1, 1, 0, "S", "-", "s" }, { 100, "S", 1, 1, 0, "W", "S", "s" },
				{ 150, "A", 1, 1, 2, "0", "1" }, { 200, "c" },
			},
			rows = { { 5, 1, 1, -1, "a" }, { 5, 1, 2, -1, "d" }, { 100, 1, 1, -1, "b" } },
			q = { v = { 0, 0 }, s = { 40, 40 }, x = { 0, 0 } },
		}
	end

	it("gives everything but the percentages, from the game states", function()
		local r = compute(build(stateSpec()))
		local me = unit(r, "Testchar").cells
		eq(me.warningCross.value, 1)
		eq(me.warningTime.value, 100)
		eq(me.warningTime.basis, "game")
		eq(me.maxPct.status, "na")
		eq(me.maxPct.reason, "state-only")
		eq(R().CellText(r, me.maxPct), "Not available")
		eq(R().BasisText(r, "game"), "Game states")
		local losses = r.rows.aggroLosses.value
		eq(#losses, 1)
		isNil(losses[1].points)
		eq(r.rows.quality.value.state, 100)
		eq(r.rows.tanks.status, "ok")
	end)

	it("mixes game states and thresholds when the mode changes midway", function()
		local spec = known()
		table.insert(spec.events, 11, { 305, "M", 0, 0, 0, "s", "s" })
		table.insert(spec.events, 14, { 340, "S", 1, 1, 0, "D", "S", "s" })
		local me = unit(compute(build(spec)), "Testchar").cells
		eq(me.dangerTime.basis, "mixed")
		eq(me.maxPct.status, "ok")
	end)
end)

describe("nothing readable", function()
	local function noneSpec()
		return {
			units = { ME, TANK }, mobs = { { name = "Gorrak" }, ADD }, dur = 300,
			events = {
				{ 0, "C", 0, 0, 0, "1" }, { 0, "M", 0, 0, 0, "n", "S" }, { 0, "T", 1 }, { 200, "T", 2 },
				{ 250, "D", 0, 1, 0, "p" }, { 300, "c" },
			},
			rows = { { 5, 1, 1, -1, "S" }, { 5, 1, 2, -1, "S" } },
			q = { v = { 0, 0 }, s = { 0, 0 }, x = { 60, 60 } },
		}
	end

	it("says duration, mob, deaths and quality, and Not available with its reason for the threat", function()
		local r = compute(build(noneSpec()))
		eq(r.rows.duration.value.dur, 300)
		eq(r.rows.mob.value.index, 1, "the most monitored")
		eq(#r.rows.deaths.value, 1)
		eq(r.rows.quality.value.unknown, 100)
		eq(r.rows.quality.reason, "secret")
		for _, key in ipairs({ "tanks", "tankChanges", "aggroLosses", "alerts" }) do
			eq(r.rows[key].status, "na", key)
			eq(r.rows[key].reason, "secret", key)
			eq(r.rows[key].category, "unknown", key)
		end
		eq(R().CellText(r, r.rows.tanks), "Not available (unknown tank)")
		local me = unit(r, "Testchar")
		eq(me.status, "na")
		eq(me.cells.warningCross.status, "na")
		eq(me.cells.quality.status, "ok")
		deepEq(r.summary, { mob = 1, valid = 0 })
	end)

	it("shows an unreadable mob name as unknown and no mob at all as unknown", function()
		local spec = noneSpec()
		spec.mobs = { {} }
		spec.events = { { 0, "C", 0, 0, 0, "1" }, { 0, "T", 1 }, { 300, "c" } }
		local r = compute(build(spec))
		eq(r.rows.mob.status, "unknown")
		contains(R().CellText(r, r.rows.mob), L().MON_UNKNOWN_MOB)
		spec.mobs, spec.rows, spec.events = {}, {}, { { 0, "C", 0, 0, 0, "1" }, { 300, "c" } }
		r = compute(build(spec))
		eq(r.rows.mob.status, "unknown")
		eq(R().CellText(r, r.rows.mob), "Unknown")
	end)
end)

describe("interrupted and truncated sessions (SPEC-05 §3.1)", function()
	it("counts up to the last record and says why and until when", function()
		local spec = known()
		spec.events[#spec.events] = nil            -- no `c`: the combat never ended
		spec.state, spec.ended, spec.dur, spec.fight = "interrupted", "reload", 360, 0
		local r = compute(build(spec))
		eq(r.interrupted, true)
		eq(r.recordedUntil, 360)
		eq(r.rows.duration.lower, true)
		isNil(r.rows.duration.value.fight, "a fight of 0 after a crash is unknown, never invented")
		eq(unit(r, "Kor").cells.dangerTime.value, 40, "until the last record")
		deepEq(R().Headlines(r), { "Interrupted (reload)", "Recorded until 0:36" })
		eq(R().CellText(r, r.rows.duration), "at least 0:36")
	end)

	it("says where the samples stopped", function()
		local spec = known()
		spec.trunc = 320
		local r = compute(build(spec))
		eq(r.truncated, 320)
		eq(unit(r, "Testchar").cells.maxPct.truncated, true)
		eq(r.rows.quality.truncated, true)
		deepEq(R().Headlines(r), { "Samples stopped at 0:32: limit reached" })
	end)
end)

describe("the words (REC-11, ADR 0009)", function()
	it("writes every cell in both languages", function()
		local s = build(known())
		for _, code in ipairs({ "enUS", "itIT" }) do
			Mock.WholeLocales()
			Mock.ns.Locale.Apply(code)
			local r = compute(s)
			for _, c in ipairs(r.rows) do truthy(#R().CellText(r, c) > 0, c.key) end
			for _, u in ipairs(r.units) do
				for _, key in ipairs(R().UNIT_CELLS) do truthy(#R().CellText(r, u.cells[key]) > 0, key) end
			end
		end
		Mock.ns.Locale.Apply("enUS")
		local r = compute(s)
		eq(R().CellText(r, r.rows.duration), "0:40 · 0:40 in combat")
		eq(R().CellText(r, r.rows.aggroLosses), "0:31  Kor took aggro from Bram (+25 points in the 3 s before)")
		eq(R().CellText(r, r.rows.tankChanges), "No tank change recorded")
		eq(R().CellText(r, r.rows.deaths), "0:33  Bram died")
		eq(R().CellText(r, unit(r, "Testchar").cells.maxPct), "96 % at 0:20")
		eq(R().ReasonText("secret"), L().REPORT_WHY_SECRET)
	end)

	it("has a key for every metric, reason and alert kind", function()
		for _, list in ipairs({ R().METRIC_KEYS, R().REASON_KEYS }) do
			Mock.WholeLocales()
			for _, key in pairs(list) do notNil(Mock.ns.Locale.Strings("itIT")[key], key) end
		end
		for _, kind in ipairs(R().ALERT_ORDER) do
			notNil(Mock.ns.Locale.Strings("enUS")["REPORT_ALERT_" .. kind:upper()], kind)
		end
	end)
end)

local function add(s)
	truthy(St().Add(s))
	truthy(St().Closed(s, true))
	return s
end

describe("Build (SPEC-05 §3.4)", function()
	it("gives the same report in slices as in one pass, over several frames", function()
		local s = add(build(known()))
		local whole = compute(s)
		R().AT_ONCE = 1      -- the build does not end in the frame that asks for it
		local got, calls = nil, 0
		R().Build(s.id, function(report) got, calls = report, calls + 1 end)
		isNil(got, "more frames to go")
		for _ = 1, 40 do Mock.Advance(0.05) end
		eq(calls, 1)
		deepEq(got, whole)
		eq(R().Cached(), got)
		R().Build(s.id, function(report) eq(report, got, "from memory") calls = calls + 1 end)
		eq(calls, 2)
		eq(#Mock.errors, 0)
	end)

	it("refuses an unknown, damaged or open session, and drops what is gone", function()
		local why
		local function done(_, reason) why = reason end
		R().Build("nope", done)
		eq(why, "unknown")
		local s = add(build(known()))
		R().Build(s.id, done)
		Mock.Advance(0.05)
		eq(R().Cached().id, s.id)
		truthy(St().Delete(s.id))
		isNil(R().Cached())
		local bad = add(build(known()))
		bad.cols.s = string.rep("?", bad.n)
		R().Build(bad.id, done)
		Mock.Advance(0.05)
		eq(why, "damaged")
		local open = build(known())
		open.state = "open"
		St().Add(open)
		R().Build(open.id, done)
		eq(why, "recording")
	end)

	it("stops when the session goes while it is being built", function()
		local s = add(build(known()))
		R().AT_ONCE = 1      -- the build does not end in the frame that asks for it
		local why
		R().Build(s.id, function(_, reason) why = reason end)
		truthy(St().Delete(s.id))
		for _ = 1, 40 do Mock.Advance(0.05) end
		eq(why, "unknown")
	end)

	it("makes the summary of a large recording as a job, nothing of it in combat (M8.6, M26.8)", function()
		R().AT_ONCE = 3
		local s = add(build(known()))
		isNil(s.sum, "not in the frame of the close")
		for _ = 1, 40 do Mock.Advance(0.05) end
		deepEq(s.sum, { mob = 1, worst = "D", cross = 3, aggro = 1, valid = 100 })
		s.sum = nil
		St().Load()
		Mock.combat.Enter()
		for _ = 1, 40 do Mock.Advance(0.05) end
		isNil(s.sum, "paused in combat")
		Mock.combat.Leave()
		for _ = 1, 40 do Mock.Advance(0.05) end
		notNil(s.sum)
		-- a recording deleted while its summary is made is dropped
		local gone = add(build(known()))
		truthy(St().Delete(gone.id))
		for _ = 1, 40 do Mock.Advance(0.05) end
		isNil(gone.sum)
		eq(#Mock.errors, 0)
	end)

	it("makes the others when one raises, and leaves that one without", function()
		local list = {}
		for i = 1, 4 do list[i] = add(build(known())) end
		for _, s in ipairs(list) do s.sum = nil end
		R().AT_ONCE = 3
		local summary = R().Summary
		R().Summary = function(s, ...)
			if s == list[2] then error("broken") end
			return summary(s, ...)
		end
		St().Load()
		for _ = 1, 40 do Mock.Advance(0.05) end
		deepEq({ list[1].sum ~= nil, list[2].sum ~= nil, list[3].sum ~= nil, list[4].sum ~= nil }, { true, false, true, true })
		eq(Mock.ns.Work.Jobs():Count(), 0)
	end)

	it("builds a report asked for while 25 summaries wait before them (M26.8)", function()
		local list = {}
		for i = 1, 25 do list[i] = add(build(known())) end
		for _, s in ipairs(list) do s.sum = nil end
		R().AT_ONCE = 3
		debugprofilestop = nil                  -- one unit of work a frame, so that they last
		St().Load()
		local made, at = 0, nil
		local summary = R().Summary
		R().Summary = function(...)
			made = made + 1
			return summary(...)
		end
		Mock.Advance(0.05)
		R().Build(list[25].id, function(r) at = r and made end)
		for _ = 1, 400 do Mock.Advance(0.05) end
		notNil(at)
		truthy(at <= 2, "summaries begun before the report: " .. at)
		for _, s in ipairs(list) do notNil(s.sum) end
	end)

	it("leaves a recording without `sum` at a logout in the middle, and makes it at the next login", function()
		local s = add(build(known()))
		local sum = s.sum
		s.sum = nil
		R().AT_ONCE = 3
		St().Load()
		Mock.Reload()
		falsy(Mock.savedText.AzerothThreatwardenDB:find('["sum"]', 1, true))
		for _ = 1, 40 do Mock.Advance(0.05) end
		deepEq(St().List()[1].sum, sum)
	end)

	it("makes many small summaries over several frames, not all in one (M8.6)", function()
		local list = {}
		for i = 1, 6 do list[i] = add(build(known())) end
		for _, s in ipairs(list) do s.sum = nil end
		R().AT_ONCE = 40                        -- a known() session has some 30 rows and events
		St().Load()
		local function made()
			local n = 0
			for _, s in ipairs(list) do if s.sum then n = n + 1 end end
			return n
		end
		truthy(made() >= 1 and made() < 6, "in the frame of the load: " .. made())
		for _ = 1, 40 do Mock.Advance(0.05) end
		eq(made(), 6)
		eq(#Mock.errors, 0)
	end)

	it("lets Storage write `sum` at the close", function()
		local s = add(build(known()))
		deepEq(s.sum, { mob = 1, worst = "D", cross = 3, aggro = 1, valid = 100 })
		deepEq(St().List()[1].sum, s.sum)
	end)
end)

describe("with the `reports` switch off (ADR 0014)", function()
	before_boot(function(M)
		M.features = { monitor = true, alerts = true, coach = true, recording = true, reports = false }
	end)

	it("builds nothing and writes no summary", function()
		local s = add(build(known()))
		isNil(s.sum)
		local why
		R().Build(s.id, function(_, reason) why = reason end)
		eq(why, "off")
	end)
end)

describe("the report with the hooks of the Aggro lost model (M10.2, SPEC-05 §11.10)", function()
	local function withSecret()
		local spec = known()
		spec.rows[#spec.rows + 1] = { 390, 1, 1, -1, "S" }
		return build(spec)
	end

	it("is the same report: the hooks only collect, and the rows without a number are kept aside", function()
		local s = withSecret()
		local d = assert(S().Decode(s))
		local plain = R().Compute(s, d)
		local hooks = Mock.ns.AggroLoss.Hooks()
		local hooked, acc = R().Compute(s, d, nil, hooks)
		deepEq(hooked, plain)
		eq(#hooks.holders, 2, "every A the report counts")
		truthy(#hooks.watched >= 1)
		notNil(hooks.states[101], "unit 1 on mob 1")
		eq(#acc.units[1].others, 1)
		eq(#acc.units[1].numbered, 6)
	end)

	it("keeps no rows aside without the hooks", function()
		local s = withSecret()
		local _, acc = R().Compute(s, assert(S().Decode(s)))
		for _, unit in ipairs(acc.units) do eq(#unit.others, 0) end
	end)
end)

describe("recordings of the real recorder", function()
	for _, outcome in ipairs(Fight.OUTCOMES) do
		it("report a party fight in " .. outcome, function()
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
			local list = St().List()
			eq(#list, 1)
			notNil(list[1].sum, "summary at the close")
			local report
			R().Build(list[1].id, function(r) report = r end)
			Mock.Advance(1)
			notNil(report)
			eq(report.rows.duration.value.dur, 200)
			eq(report.rows.mob.value.name, outcome == "none" and report.rows.mob.value.name or "Gorrak")
			local me
			for _, u in ipairs(report.units) do if u.me then me = u end end
			notNil(me)
			if outcome == "values" then
				eq(me.cells.maxPct.status, "ok")
				truthy(me.cells.maxPct.value.pct >= 85)
				truthy(me.cells.warningCross.value + me.cells.dangerCross.value >= 1)
				truthy(#report.rows.aggroLosses.value >= 1)
			elseif outcome == "state" then
				eq(me.cells.maxPct.status, "na")
				eq(me.cells.maxPct.reason, "state-only")
				truthy(me.cells.dangerCross.status == "ok", me.cells.dangerCross.status)
				truthy(#report.rows.aggroLosses.value >= 1)
			else
				eq(me.status, "na")
				eq(report.rows.aggroLosses.status, "na")
				eq(report.rows.quality.value.unknown, 100)
			end
			for _, c in ipairs(report.rows) do truthy(#R().CellText(report, c) > 0, c.key) end
			eq(#Mock.errors, 0)
		end)
	end
end)

describe("the threat drops of the recorded rows (M12.2, SPEC-04 §8.7)", function()
	before_boot(function(M)
		M.features = { monitor = true, alerts = true, coach = true, recording = true, reports = true, aggrolost = false,
			rolesignals = true }
	end)

	local function TD() return Mock.ns.ThreatDrop end

	-- 20 s at 2 Hz: Bram (2) holds Gorrak from 0; Kor (3) at 90 % until 6.0 s, then `kor(t)`; the player at 30 %.
	-- `extra` events are added in time order.
	local function dropSpec(kor, extra)
		local events = {
			{ 0, "C", 0, 0, 0, "1" }, { 0, "M", 0, 0, 0, "v" }, { 0, "T", 1 }, { 0, "A", 1, 2, 0, "1" },
			{ 0, "S", 1, 1, 0, "S", "-" }, { 0, "S", 1, 3, 0, "W", "-" },
		}
		for _, e in ipairs(extra or {}) do events[#events + 1] = e end
		for i, e in ipairs(events) do e.order = i end
		table.sort(events, function(a, b)
			if a[1] ~= b[1] then return a[1] < b[1] end
			return a.order < b.order
		end)
		events[#events + 1] = { 200, "c" }
		local rows = {}
		for t = 0, 195, 5 do
			rows[#rows + 1] = { t, 1, 1, 300, "0" }
			rows[#rows + 1] = { t, 1, 2, 1000, "3" }
			local p, code = kor(t)
			if p then rows[#rows + 1] = { t, 1, 3, p, code or "0" } end
		end
		return { units = { ME, TANK, KOR }, mobs = { BOSS }, dur = 200, events = events, rows = rows,
			q = { v = { 40, 40, 40 }, s = { 0, 0, 0 }, x = { 0, 0, 0 } } }
	end
	local function fallAt(at) return function(t) return t < at and 900 or 400 end end

	-- report.drops as Report.Build makes it, and the report.
	local function dropsOf(s, hooks)
		local d = assert(S().Decode(s))
		hooks = TD().ReportHooks(hooks, s)
		local report, acc = R().Compute(s, d, nil, hooks)
		return TD().ReportDrops(acc, hooks), report
	end

	it("are calculated facts: the unit, the time, the mob, from and to, in the full step of the timeline", function()
		local drops = dropsOf(build(dropSpec(fallAt(65))))
		eq(drops.status, "ok")
		eq(drops.category, "calculated")
		eq(drops.value, 1)
		isNil(drops.lower)
		eq(#drops.list, 1)
		deepEq(drops.list[1], { unit = 3, mob = 1, t = 65, from = 90, to = 40, span = 5, kind = "scaled" })
		eq(drops.units[3].value, 1)
		eq(drops.units[3].category, "calculated")
		eq(drops.units[3].list[1], drops.list[1])
		eq(drops.units[1].status, "ok")
		eq(drops.units[1].value, 0, "No drop recorded: a fact, never invented")
		eq(drops.units[2].value, 0, "the holder's row never drops")
	end)

	it("are always scaled and never a hypothesis (REC-11, D9)", function()
		local drops = dropsOf(build(dropSpec(fallAt(65))))
		for _, drop in ipairs(drops.list) do eq(drop.kind, "scaled") end
		for _, c in pairs(drops.units) do ne(c.category, "hypothesis") end
		ne(drops.category, "hypothesis")
	end)

	it("need the holder to hold for 3 s, and come once in 3 s on a mob", function()
		eq(dropsOf(build(dropSpec(fallAt(10)))).value, 0, "before settle (the readings of 90 % are out of the step at 3.0 s)")
		local again = function(t)
			if t < 65 or (t >= 75 and t < 85) or (t >= 100 and t < 110) then return 900 end
			return 400
		end
		local drops = dropsOf(build(dropSpec(again)))
		-- 6.5 s; 8.5 s is within again; 9.5 s is 3 s later with 90 % at 8.0 s still in the step; 11.0 s is within again
		eq(drops.value, 2)
		eq(drops.list[1].t, 65)
		eq(drops.list[2].t, 95)
	end)

	it("never across a break of the timeline's rule, a new holder or a reading too far", function()
		-- a gap of ticks between 6.0 and 6.5 s
		eq(dropsOf(build(dropSpec(fallAt(65), { { 65, "G", 0, 0, 0, "t", "-", "-", 4 } }))).value, 0, "gap")
		-- Kor leaves the list and comes back
		eq(dropsOf(build(dropSpec(fallAt(65), { { 62, "S", 1, 3, 0, "-", "W" }, { 64, "S", 1, 3, 0, "S", "-" } }))).value,
			0, "exit")
		-- the player takes the mob at 6.2 s
		eq(dropsOf(build(dropSpec(fallAt(65), { { 62, "A", 1, 1, 2, "0", "1" } }))).value, 0, "holder")
		-- the mode goes to state only and back
		eq(dropsOf(build(dropSpec(fallAt(65), { { 62, "M", 0, 0, 0, "s" }, { 63, "M", 0, 0, 0, "v" } }))).value, 0, "mode")
		-- a row without a number between b and c
		local secret = function(t)
			if t == 60 then return -1, "S" end
			return t < 65 and 900 or 400
		end
		eq(dropsOf(build(dropSpec(secret))).value, 0, "a row without a number")
		-- Kor read every 2.0 s: more than the step of 1.5 s at 2 Hz
		local far = function(t)
			if t % 20 ~= 0 then return nil end
			return t < 80 and 900 or 400
		end
		eq(dropsOf(build(dropSpec(far))).value, 0, "too far")
	end)

	it("say Not available in state only and with nothing readable, Insufficient data under 3 readings", function()
		local state = dropSpec(function() return -1, "a" end)
		for _, r in ipairs(state.rows) do r[4], r[5] = -1, r[3] == 2 and "d" or "a" end
		state.events[2] = { 0, "M", 0, 0, 0, "s" }
		state.q = { v = { 0, 0, 0 }, s = { 40, 40, 40 }, x = { 0, 0, 0 } }
		local drops = dropsOf(build(state))
		eq(drops.status, "na")
		eq(drops.reason, "state-only")
		eq(drops.category, "unknown")
		eq(drops.units[3].status, "na")
		local none = dropSpec(function() return -1, "S" end)
		for _, r in ipairs(none.rows) do r[4], r[5] = -1, "S" end
		none.events[2] = { 0, "M", 0, 0, 0, "n", "S" }
		none.events[5], none.events[6] = { 0, "S", 1, 1, 0, "U", "-" }, { 0, "S", 1, 3, 0, "U", "-" }
		none.q = { v = { 0, 0, 0 }, s = { 0, 0, 0 }, x = { 40, 40, 40 } }
		drops = dropsOf(build(none))
		eq(drops.status, "na")
		eq(drops.reason, "secret")
		local few = dropSpec(function(t) if t <= 5 then return 900 end end)
		drops = dropsOf(build(few))
		eq(drops.units[3].status, "insufficient")
		eq(drops.units[3].reason, "few-values")
		eq(drops.status, "ok")
	end)

	it("are a lower bound with a partial coverage", function()
		local spec = dropSpec(fallAt(65))
		spec.rows[#spec.rows + 1] = { 196, 1, 3, -1, "S" }
		local drops = dropsOf(build(spec))
		eq(drops.units[3].lower, true)
		eq(drops.units[3].category, "estimated")
		eq(drops.units[3].value, 1)
		eq(drops.lower, true)
		eq(drops.category, "estimated")
	end)

	it("leave the rest of the report as it is, with the hooks of the Aggro lost model too", function()
		local s = build(dropSpec(fallAt(65)))
		local d = assert(S().Decode(s))
		local plain = R().Compute(s, d)
		local _, hooked = dropsOf(s)
		deepEq(hooked, plain)
		local losses = Mock.ns.AggroLoss.Hooks()
		local drops, both = dropsOf(s, losses)
		deepEq(both, plain)
		eq(drops.value, 1)
		eq(#losses.holders, 1, "the Aggro lost hooks still collect")
	end)

	it("come with Report.Build, in slices as in one pass; nothing is saved", function()
		local s = add(build(dropSpec(fallAt(65))))
		local sum = Mock.ns.Config.Copy(s.sum)
		R().AT_ONCE = 1      -- the build does not end in the frame that asks for it
		local got
		R().Build(s.id, function(report) got = report end)
		isNil(got, "over several frames")
		for _ = 1, 60 do Mock.Advance(0.05) end
		notNil(got)
		notNil(got.drops)
		eq(got.drops.value, 1)
		local plain = R().Compute(s, assert(S().Decode(s)))
		local rest = {}
		for k, v in pairs(got) do if k ~= "drops" then rest[k] = v end end
		deepEq(rest, plain)
		deepEq(s.sum, sum, "the summary does not change")
	end)
end)

describe("the report with the `rolesignals` switch off (RS-08)", function()
	before_boot(function(M)
		M.features = { monitor = true, alerts = true, coach = true, recording = true, reports = true, aggrolost = true,
			rolesignals = false }
	end)

	it("is the report of v0.11.0: no drops, the same cells", function()
		local s = add(build(known()))
		local got
		R().Build(s.id, function(report) got = report end)
		for _ = 1, 20 do Mock.Advance(0.05) end
		notNil(got)
		isNil(got.drops)
		local d = assert(S().Decode(s))
		local hooks = Mock.ns.AggroLoss.Hooks()
		local plain = R().Compute(s, d, nil, hooks)
		plain.aggroLost = got.aggroLost
		deepEq(got, plain)
		isNil(hooks.event)
		isNil(hooks.row)
	end)
end)
