-- What a comparison of twenty fights may cost (run_tests.py --long, SPEC-06 §2.4, M6.3): twenty sessions of the same
-- enemy at the row limit (30 000 rows: 40 units for 750 recording ticks), compared with Compare.Build. The queue builds
-- one session at a time, as one job; every frame of it is measured against FRAME, and the memory
-- after the comparison must not grow past what the cache of the metrics holds. Offline numbers on the mock client: the
-- cost in the game is the probe's P10.
--
-- Work is counted in Lua VM instructions (T.instructions), the same on every machine.

before_boot(function(M) M.reports = true end)   -- the folder of the reports is loaded (ADR 0043)

local FIGHTS = 20

-- A frame of the comparison, a job since M26.6, may cost at most FRAME, the limit of one frame outside the ticks
-- (docs/roadmap/M26-azeroth-lib.md, "What must not get slower"): a job fills the time of its frame, so the number of the
-- time it was cut by rows (1.5 times the report's worst frame then, 585 000) is no measure any more.
-- M28.3: the count leaves the mock client out, so each limit was lowered to keep the room above the measured value
-- that it had on main, where the mock was counted (2027-01-02: old limit; main -> now, of the measure with the least
-- room).
-- FRAME: 1 000 000; 833 000 -> 829 000.
local FRAME = 996000
-- What a second comparison of the same twenty fights (all from the cache) may leave in memory.
local REPEAT_KB = 256

before_boot(function(M)
	M.WorkClock()      -- the report is a job of AzerothLib-Jobs-1.0, cut by its work (M26.5)
	M.features = { monitor = true, alerts = true, coach = true, recording = true, reports = true, timeline = true,
		analytics = true }
end)

local env = getfenv(1)
local function common()
	local chunk = assert(loadstring(T.readFile("Tests/fixtures/v1_1_0/common.lua"), "@common.lua"))
	setfenv(chunk, env)
	return chunk()
end

local function saved(C)
	local function text(name) return (T.readFile(C.DIR .. name .. ".txt"):sub(1, -2)) end
	return { account = text("saved_account"), char = text("saved_char") }
end

-- Runs `start` and then the frames after it while a job runs,
-- each measured; returns the worst frame and how many frames there were.
local function pump(start)
	local Jobs = Mock.ns.Work.Jobs()
	local worst, count = T.instructions(start, 1000), 1
	while Jobs:Count() > 0 do
		local work = T.instructions(function() Mock.Advance(0.02, 0.02) end, 1000)
		count = count + 1
		if work > worst then worst = work end
		truthy(count < 20000, "never ends")
	end
	return worst, count
end

local function kb()
	collectgarbage("collect")
	collectgarbage("collect")
	return collectgarbage("count")
end

describe("the cost of a comparison of twenty fights at the row limit (SPEC-06 §2.4)", function()
	it("keeps every frame within the report's budget and the memory within the cache", function()
		local Compare, Metrics, Report = Mock.ns.Compare, Mock.ns.Metrics, Mock.ns.Report
		-- twenty full raid sessions need more than the default 2 MB of recordings (about 250 KB each)
		truthy(Mock.ns.Config:Set("account.settings.recording.maxKB", Mock.ns.Config.RECORDING.maxKB.max))
		local sessions = {}
		local C = common()
		for k = 1, FIGHTS do sessions[k] = C.AddFight(k) end
		eq(#Compare.Set("npc:9001").fights, FIGHTS)

		local report
		local reportWorst, reportFrames = pump(function() Report.Build(sessions[1].id, function(r) report = r end) end)
		notNil(report)
		T.log(("report: worst frame %d instructions over %d frames"):format(reportWorst, reportFrames))

		-- a cache smaller than the set first: every session built, the memory held at the cache
		local CACHE = Metrics.CACHE
		Metrics.CACHE = 5
		local before = kb()
		local small
		local worst, count = pump(function() Compare.Build("npc:9001", nil, nil, function(r) small = r end) end)
		notNil(small)
		eq(#small.rows, FIGHTS)
		eq(small.counted, FIGHTS)
		eq(small.aggregates.warningCross.n, FIGHTS)
		eq(small.aggregates.closest.n, FIGHTS)
		eq(Metrics.CacheSize(), 5)
		T.log(("comparison: worst frame %d instructions over %d frames (%.2f of the report's)"):format(worst, count,
			worst / reportWorst))
		truthy(worst <= FRAME and reportWorst <= FRAME, ("a frame of %d instructions"):format(math.max(worst, reportWorst)))
		truthy(count >= FIGHTS, "one session at a time")
		small = nil
		Compare.Cancel()
		local afterSmall = kb()
		T.log(("with a cache of 5: %.0f KB kept"):format(afterSmall - before))

		-- the default cache holds all twenty; the same comparison again comes from it and keeps nothing more
		Metrics.CACHE = CACHE
		local result
		pump(function() Compare.Build("npc:9001", nil, nil, function(r) result = r end) end)
		notNil(result)
		eq(#result.rows, FIGHTS)
		eq(Metrics.CacheSize(), FIGHTS)
		local first = kb()
		T.log(("with the default cache: %.0f KB kept"):format(first - before))
		local again
		local worst2, count2 = pump(function() Compare.Build("npc:9001", nil, nil, function(r) again = r end) end)
		notNil(again)
		local second = kb()
		T.log(("again from the cache: worst frame %d over %d frames; %.0f KB more"):format(worst2, count2,
			second - first))
		truthy(second - first <= REPEAT_KB, ("grew %.0f KB"):format(second - first))
		eq(count2, 1, "all from memory, in one frame")
		truthy((afterSmall - before) * 2 < first - before, "the memory follows the cache, not the set")
		eq(#Mock.errors, 0)
	end)
end)
