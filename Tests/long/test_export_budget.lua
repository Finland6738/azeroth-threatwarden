-- The exports of recordings at the limits as jobs (run_tests.py --long, SPEC-06 §4.6, ADR 0022, M26.7): byte by byte
-- those of v1.1.0 (Tests/fixtures/v1_1_0/limits_exports.txt, made by the code of the tag), with the names and without;
-- no frame over FRAME, the budget of Tests/long/test_frame_budget.lua, few frames, and nothing between two looks at the
-- clock over PIECE, the join of the text included.
--
-- Work is counted in Lua VM instructions (T.instructions), the same on every machine.

before_boot(function(M) M.reports = true end)   -- the folder of the reports is loaded (ADR 0043)

-- M28.3: the count leaves the mock client out, so each limit was lowered to keep the room above the measured value
-- that it had on main, where the mock was counted (2027-01-02: old limit; main -> now, of the measure with the least
-- room).
-- FRAME: 1 000 000; 868 000 -> 855 000. PIECE: 150 000; 92 700 -> 70 900. FRAMES, for one export of a report that
-- is open: 12, one less now.
local FRAME, PIECE = 987000, 128200
local FRAMES = 11

before_boot(function(M)
	M.WorkClock()      -- an export is a job of AzerothLib-Jobs-1.0, cut by its work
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

-- Runs `start(done)` with its jobs run whole, in one go, by a pause that only looks: -> the text, the largest piece in
-- instructions, which one it was and how many there were.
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
		return { Waiting = function() return false end, Cancel = function() return false end }
	end
	local text
	start(function(t) text = t end)
	jobs.Run = nil
	notNil(text)
	return text, piece * 200000, at, looks
end

-- Runs `start(done)` and the frames after it until the text: -> it, the worst frame and the number of frames.
local function pump(start)
	local text
	local worst = T.instructions(function() start(function(t) text = t end) end, 1000)
	local frames = 1
	while not text do
		worst = math.max(worst, T.instructions(function() Mock.Advance(0.02, 0.02) end, 1000))
		frames = frames + 1
		truthy(frames < 5000, "the export never ends")
	end
	return text, worst, frames
end

describe("the exports at the limits as jobs (M26.7, ADR 0022)", function()
	it("are those of v1.1.0, with the names and without", function()
		local C = common()
		eq(C.LimitExports(saved(C)), (T.readFile(C.DIR .. "limits_exports.txt"):gsub("\r", "")))
	end)

	for i, name in ipairs({ "raid", "gaps", "alone", "losses", "drops" }) do
		it("take few frames, in small pieces: " .. name, function()
			local C = common()
			eq(C.REPORT_LIMITS[i].name, name)
			local ns = Mock.ns
			-- as a player finds it: the report is open already, so its cells and the metrics are made
			local function stored()
				local s = C.AddLimit(i, C.REPORT_LIMITS)
				local ready
				ns.Report.Build(s.id, function() ns.Metrics.Build(s.id, function(m) ready = m end) end)
				for _ = 1, 200 do
					Mock.Advance(0.02, 0.02)
					if ready then break end
				end
				truthy(ready)
				return s
			end
			local s = stored()
			local whole = {}
			for n, e in ipairs(C.EXPORTS) do
				local request = { kind = e[1], format = e[2], id = s.id, replace = true }
				local text, worst, frames = pump(function(done) ns.Export.Build(request, done) end)
				whole[n] = text
				T.log(("%s %s %s: the worst frame %d instructions, %d frames"):format(name, e[1], e[2], worst, frames))
				truthy(worst <= FRAME, "worst frame: " .. worst)
				truthy(frames <= FRAMES, "frames: " .. frames)
				Mock.Advance(0.02, 0.02)
			end
			for n, e in ipairs(C.EXPORTS) do
				local request = { kind = e[1], format = e[2], id = s.id, replace = true }
				local text, piece, at, looks = pieces(function(done) ns.Export.Build(request, done) end)
				truthy(text == whole[n], "wherever it is cut: " .. e[1] .. " " .. e[2])
				T.log(("%s %s %s: the largest piece %d (number %d of %d)"):format(name, e[1], e[2], piece, at, looks))
				truthy(piece <= PIECE, ("%s %s: a piece of %d instructions, at most %d"):format(e[1], e[2], piece, PIECE))
			end
			eq(#Mock.errors, 0)
		end)
	end

	it("write the comparison of twenty fights in small pieces", function()
		local C = common()
		local ns = Mock.ns
		truthy(ns.Config:Set("account.settings.recording.maxKB", ns.Config.RECORDING.maxKB.max))
		for k = 1, C.FIGHTS do C.AddFight(k) end
		local result
		ns.Compare.Build("npc:9001", nil, nil, function(r) result = r end)
		for _ = 1, 2000 do
			Mock.Advance(0.02, 0.02)
			if result then break end
		end
		eq(result.counted, C.FIGHTS)
		Mock.Advance(0.02, 0.02)
		for _, format in ipairs({ "csv", "text" }) do
			local request = { kind = "compare", format = format, result = result, replace = true }
			local whole, worst, frames = pump(function(done) ns.Export.Build(request, done) end)
			local text, piece, at, looks = pieces(function(done) ns.Export.Build(request, done) end)
			T.log(("compare %s: the worst frame %d, %d frames; the largest piece %d (number %d of %d)"):format(format, worst,
				frames, piece, at, looks))
			truthy(text == whole, format)
			truthy(worst <= FRAME, "worst frame: " .. worst)
			truthy(piece <= PIECE, ("%s: a piece of %d instructions, at most %d"):format(format, piece, PIECE))
		end
	end)
end)
