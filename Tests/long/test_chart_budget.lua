-- The chart of recordings at the limits as a job (run_tests.py --long, SPEC-05 §4.7, ADR 0022, M26.9): the same regions
-- as a drawing in one go; no frame over FRAME, the budget of Tests/long/test_frame_budget.lua, and nothing between two
-- looks at the clock over PIECE; in a narrow window and in a wide one.
--
-- Work is counted in Lua VM instructions (T.instructions), the same on every machine.

before_boot(function(M) M.reports = true end)   -- the folder of the reports is loaded (ADR 0043)

-- M28.3: the count leaves the mock client out, so each limit was lowered to keep the room above the measured value
-- that it had on main, where the mock was counted (2027-01-02: old limit; main -> now, of the measure with the least
-- room).
-- FRAME: 1 000 000; 852 000 -> 820 000. PIECE: 150 000; 64 000 -> 40 000. FRAMES, for one chart: 15; 9 -> 8.
local FRAME, PIECE = 968000, 126000
local FRAMES = 14

before_boot(function(M)
	M.WorkClock()      -- the drawing is a job of AzerothLib-Jobs-1.0, cut by its work
	M.shipped = true
end)

local env = getfenv(1)
local function common()
	local chunk = assert(loadstring(T.readFile("Tests/fixtures/v1_1_0/common.lua"), "@common.lua"))
	setfenv(chunk, env)
	return chunk()
end

local function nextFrame() Mock.Advance(0.02, 0.02) end

-- What is shown, region by region: its kind, its place and its size, or its text.
local function shown(chart)
	local out = {}
	local function add(i, r, ...)
		local at = { i, tostring(r.kind) }
		for k = 1, select("#", ...) do
			local v = select(k, ...)
			if type(v) ~= "table" then at[#at + 1] = tostring(v) end
		end
		out[#out + 1] = table.concat(at, " ")
	end
	for i, r in ipairs(chart.textures.list) do
		if r:IsShown() then add(i, r, r:GetWidth(), r:GetHeight(), r:GetPoint(1)) end
	end
	for i, r in ipairs(chart.lines.list) do
		if r:IsShown() then
			add(i, r, r:GetStartPoint())
			add(i, r, r:GetEndPoint())
		end
	end
	for i, r in ipairs(chart.texts.list) do
		if r:IsShown() then add(i, r, r:GetText(), r:GetPoint(1)) end
	end
	return table.concat(out, "\n")
end

describe("the chart of a recording at the limits as a job (M26.9, ADR 0022)", function()
	for i, name in ipairs({ "raid", "gaps", "alone" }) do
		for _, width in ipairs({ 700, 1800 }) do
			it("takes few frames, in small pieces: " .. name .. ", " .. width .. " pixels", function()
				local C = common()
				eq(C.LIMITS[i].name, name)
				local ns = Mock.ns
				local TL = ns.Timeline
				local s = C.AddLimit(i)
				for _ = 1, 10 do nextFrame() end
				local model
				TL.Build(s.id, function(m) model = m end)
				for _ = 1, 200 do
					if model then break end
					nextFrame()
				end
				notNil(model)
				truthy(model.rows + model.ne > TL.SPREAD)
				for _ = 1, 10 do nextFrame() end
				local chart = TL.Widget(UIParent, {})
				chart:Layout(width)

				local worst, frames = T.instructions(function() chart:SetModel(model) end, 1000), 1
				notNil(chart.job, "not in the frame that asks")
				while chart.job do
					worst = math.max(worst, T.instructions(nextFrame, 1000))
					frames = frames + 1
					truthy(frames < 1000, "the drawing never ends")
				end
				local cut = shown(chart)

				-- the same in one go, by a pause that only looks
				local piece, at, looks, last = 0, 0, 0, nil
				local function look()
					local now = debugprofilestop()
					looks = looks + 1
					if now - last > piece then piece, at = now - last, looks end
					last = debugprofilestop()
				end
				local run = ns.Work.Run
				ns.Work.Run = function(build)
					last = debugprofilestop()      -- the rest is the frame that asks
					build.work(look, look, look)
					look()
					build.done(true)
				end
				chart.dirty = true
				chart:Redraw()
				ns.Work.Run = run
				isNil(chart.job)
				eq(shown(chart), cut, "wherever it is cut")
				piece = piece * 200000
				T.log(("%s, %d pixels: the worst frame %d instructions, %d frames; the largest piece %d (number %d of %d)"):format(name,
					width, worst, frames, piece, at, looks))
				truthy(worst <= FRAME, "worst frame: " .. worst)
				truthy(frames <= FRAMES, "frames: " .. frames)
				truthy(piece <= PIECE, ("a piece of %d instructions, at most %d"):format(piece, PIECE))
				eq(#Mock.errors, 0)
			end)
		end
	end
end)
