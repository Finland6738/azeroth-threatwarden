-- The metrics of recordings at the limits and a comparison of twenty fights as jobs (run_tests.py --long, SPEC-06 §1
-- and §2.4, ADR 0022, M26.6): the same as v1.1.0 (Tests/fixtures/v1_1_0/limits_metrics.txt and limits_comparison.txt,
-- made by the code of the tag); no frame over FRAME, the budget of Tests/long/test_frame_budget.lua, few frames, and
-- nothing between two looks at the clock over PIECE, from the decoding to the result.
--
-- Work is counted in Lua VM instructions (T.instructions), the same on every machine.

before_boot(function(M) M.reports = true end)   -- the folder of the reports is loaded (ADR 0043)

-- M28.3: the count leaves the mock client out, so each limit was lowered to keep the room above the measured value
-- that it had on main, where the mock was counted (2027-01-02: old limit; main -> now, of the measure with the least
-- room).
-- FRAME: 1 000 000, now 981 000. PIECE: 150 000; 56 300 -> 38 200. FRAMES, for one recording's metrics: 30, three
-- less now.
local FRAME, PIECE = 981000, 131900
local FRAMES = 27

before_boot(function(M)
	M.WorkClock()      -- a build is a job of AzerothLib-Jobs-1.0, cut by its work
	M.shipped = true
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

local function expected(C, name) return (T.readFile(C.DIR .. name .. ".txt"):gsub("\r", "")) end

-- Runs `start(done)` with its job run whole, in one go, by a pause that only looks: -> the result, the largest piece
-- in instructions, which one it was and how many there were.
local function pieces(start)
	local jobs = Mock.ns.Work.Jobs()
	local piece, at, last, looks = 0, 0, nil, 0
	local function look()
		local now = debugprofilestop()
		looks = looks + 1
		if now - last > piece then piece, at = now - last, looks end
		last = debugprofilestop()
	end
	jobs.Run = function(_, fn)
		last = debugprofilestop()
		fn(look)
		look()                  -- what is left after the last look
		return { Waiting = function() return false end }
	end
	local result
	start(function(r) result = r end)
	jobs.Run = nil
	notNil(result)
	return result, piece * 200000, at, looks
end

-- Runs `start(done)` and the frames after it until the result: -> it, the worst frame and the number of frames.
local function pump(start)
	local result
	local worst = T.instructions(function() start(function(r) result = r end) end, 1000)
	truthy(worst < 19000, "nothing heavy in the frame that asks: " .. worst)
	local frames = 1
	while not result do
		worst = math.max(worst, T.instructions(function() Mock.Advance(0.02, 0.02) end, 1000))
		frames = frames + 1
		truthy(frames < 5000, "the build never ends")
	end
	return result, worst, frames
end

describe("the metrics and the comparison at the limits as jobs (M26.6, ADR 0022)", function()
	it("give the same metrics as v1.1.0, with the card on and off", function()
		local C = common()
		eq(C.LimitMetrics(saved(C)), expected(C, "limits_metrics"))
	end)

	it("give the same comparison of twenty fights as v1.1.0", function()
		local C = common()
		eq(C.Comparison(saved(C)), expected(C, "limits_comparison"))
	end)

	for i, name in ipairs({ "raid", "gaps", "alone", "losses", "drops" }) do
		it("takes few frames, in small pieces: " .. name, function()
			local C = common()
			eq(C.REPORT_LIMITS[i].name, name)
			local ns = Mock.ns
			local s = C.AddLimit(i, C.REPORT_LIMITS)
			for _ = 1, 10 do Mock.Advance(0.02, 0.02) end
			local whole, worst, frames = pump(function(done) ns.Metrics.Build(s.id, done) end)
			truthy(worst <= FRAME, "worst frame: " .. worst)
			truthy(frames <= FRAMES, "frames: " .. frames)

			truthy(ns.Storage.Delete(s.id))
			s = C.AddLimit(i, C.REPORT_LIMITS)
			Mock.Advance(0.02, 0.02)
			local again, piece, at, looks = pieces(function(done) ns.Metrics.Build(s.id, done) end)
			deepEq(again, whole, "wherever it is cut")
			T.log(("%s metrics: the worst frame %d instructions, %d frames; the largest piece %d (number %d of %d)")
				:format(name, worst, frames, piece, at, looks))
			truthy(piece <= PIECE, ("a piece of %d instructions, at most %d"):format(piece, PIECE))
		end)
	end

	it("compares twenty fights in small pieces", function()
		local C = common()
		local ns = Mock.ns
		truthy(ns.Config:Set("account.settings.recording.maxKB", ns.Config.RECORDING.maxKB.max))
		for k = 1, C.FIGHTS do C.AddFight(k) end
		local result, piece, at, looks = pieces(function(done) ns.Compare.Build("npc:9001", nil, nil, done) end)
		eq(result.counted, C.FIGHTS)
		T.log(("comparison: the largest piece %d instructions (number %d of %d)"):format(piece, at, looks))
		truthy(piece <= PIECE, ("a piece of %d instructions, at most %d"):format(piece, PIECE))
		eq(#Mock.errors, 0)
	end)
end)
