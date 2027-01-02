-- The report of recordings at the limits as a job (run_tests.py --long, SPEC-05 §3.4, ADR 0022, M26.5): the same report
-- as v1.1.0 with the *Aggro lost* card and the role signals on and off (Tests/fixtures/v1_1_0/limits_report.txt, made
-- by the code of the tag); no frame over FRAME, the budget of Tests/long/test_frame_budget.lua, few frames, and nothing
-- between two looks at the clock over PIECE, from the decoding to the result.
--
-- Work is counted in Lua VM instructions (T.instructions), the same on every machine.

before_boot(function(M) M.reports = true end)   -- the folder of the reports is loaded (ADR 0043)

-- M28.3: the count leaves the mock client out, so each limit was lowered to keep the room above the measured value
-- that it had on main, where the mock was counted (2027-01-02: old limit; main -> now, of the measure with the least
-- room).
-- FRAME: 1 000 000, now 981 000. PIECE: 150 000; 59 000 -> 38 200. FRAMES: 30, three less now (the largest recording
-- took 23, and 44 to 61 before M26.5).
local FRAME, PIECE = 981000, 129200
local FRAMES = 27

-- As the recording of the fixtures: the addon as shipped, so the card, the drops and every switch are on.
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

describe("the report of recordings at the limits as a job (M26.5, ADR 0022)", function()
	it("is the same as v1.1.0, with its parts on and off", function()
		local C = common()
		local expected = T.readFile(C.DIR .. "limits_report.txt"):gsub("\r", "")
		eq(C.LimitReports(saved(C)), expected)
	end)

	for i, name in ipairs({ "raid", "gaps", "alone", "losses", "drops" }) do
		it("takes few frames, in small pieces: " .. name, function()
			local C = common()
			eq(C.REPORT_LIMITS[i].name, name)
			local ns = Mock.ns
			local s = C.AddLimit(i, C.REPORT_LIMITS)
			for _ = 1, 10 do Mock.Advance(0.02, 0.02) end
			local report
			local worst = T.instructions(function() ns.Report.Build(s.id, function(r) report = r end) end, 1000)
			truthy(worst < 19000, "nothing heavy in the frame that asks: " .. worst)
			local frames = 1
			while not report do
				worst = math.max(worst, T.instructions(function() Mock.Advance(0.02, 0.02) end, 1000))
				frames = frames + 1
				truthy(frames < 1000, "the build never ends")
			end
			truthy(worst <= FRAME, "worst frame: " .. worst)
			truthy(frames <= FRAMES, "frames: " .. frames)
			local whole = report

			-- the same build with a pause that only looks: each piece on its own
			truthy(ns.Storage.Delete(s.id))
			s = C.AddLimit(i, C.REPORT_LIMITS)
			Mock.Advance(0.02, 0.02)
			local piece, at, last, looks = 0, 0, nil, 0
			local function look()
				local now = debugprofilestop()
				looks = looks + 1
				if now - last > piece then piece, at = now - last, looks end
				last = debugprofilestop()
			end
			ns.Work.Jobs().Run = function(_, fn)
				last = debugprofilestop()
				fn(look)
				look()                  -- what is left after the last look
				return {}
			end
			report = nil
			ns.Report.Build(s.id, function(r) report = r end)
			ns.Work.Jobs().Run = nil
			notNil(report)
			deepEq(report, whole, "wherever it is cut")
			piece = piece * 200000
			T.log(("%s: the worst frame %d instructions, %d frames; the largest piece %d (number %d of %d)"):format(name,
				worst, frames, piece, at, looks))
			truthy(piece <= PIECE, ("a piece of %d instructions, at most %d"):format(piece, PIECE))
		end)
	end
end)
