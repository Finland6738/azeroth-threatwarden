-- The summaries of recordings at the limits as a job (run_tests.py --long, SPEC-05 §3.4, ADR 0022, M26.8): the `sum` of
-- each is the summary of its report, which is that of v1.1.0 (Tests/fixtures/v1_1_0/limits_report.txt); no frame over
-- FRAME, the budget of Tests/long/test_frame_budget.lua, and nothing between two looks at the clock over PIECE.
--
-- Work is counted in Lua VM instructions (T.instructions), the same on every machine.

before_boot(function(M) M.reports = true end)   -- the folder of the reports is loaded (ADR 0043)

-- M28.3: the count leaves the mock client out, so each limit was lowered to keep the room above the measured value
-- that it had on main, where the mock was counted (2027-01-02: old limit; main -> now, of the measure with the least
-- room).
-- FRAME: 1 000 000, now 992 000. PIECE: 150 000, now 149 000. FRAMES, for one recording: 30, one less now.
local FRAME, PIECE = 992000, 149000
local FRAMES = 29

before_boot(function(M)
	M.WorkClock()      -- the summaries are a job of AzerothLib-Jobs-1.0, cut by its work
	M.shipped = true
end)

local env = getfenv(1)
local function common()
	local chunk = assert(loadstring(T.readFile("Tests/fixtures/v1_1_0/common.lua"), "@common.lua"))
	setfenv(chunk, env)
	return chunk()
end

describe("the summaries at the limits as a job (M26.8, ADR 0022)", function()
	for i, name in ipairs({ "raid", "gaps", "alone", "losses", "drops" }) do
		it("take few frames, in small pieces: " .. name, function()
			local C = common()
			eq(C.REPORT_LIMITS[i].name, name)
			local ns = Mock.ns
			local s = C.AddLimit(i, C.REPORT_LIMITS)
			for _ = 1, 10 do Mock.Advance(0.02, 0.02) end
			isNil(s.sum)

			local worst, frames = T.instructions(function() ns.Storage.Closed(s, true) end, 1000), 1
			isNil(s.sum, "not in the frame of the close")
			while not s.sum do
				worst = math.max(worst, T.instructions(function() Mock.Advance(0.02, 0.02) end, 1000))
				frames = frames + 1
				truthy(frames < 1000, "the summary never ends")
			end
			local sum, report = s.sum, nil
			ns.Report.Build(s.id, function(r) report = r end)
			for _ = 1, 100 do Mock.Advance(0.02, 0.02) end
			deepEq(sum, report.summary)

			-- the same in one go, by a pause that only looks
			local jobs, piece, at, looks, last = ns.Work.Jobs(), 0, 0, 0, nil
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
			s.sum = nil
			ns.Storage.Closed(s, true)
			jobs.Run = nil
			deepEq(s.sum, sum, "wherever it is cut")
			piece = piece * 200000
			T.log(("%s: the worst frame %d instructions, %d frames; the largest piece %d (number %d of %d)"):format(name,
				worst, frames, piece, at, looks))
			truthy(worst <= FRAME, "worst frame: " .. worst)
			truthy(frames <= FRAMES, "frames: " .. frames)
			truthy(piece <= PIECE, ("a piece of %d instructions, at most %d"):format(piece, PIECE))
			eq(#Mock.errors, 0)
		end)
	end
end)
