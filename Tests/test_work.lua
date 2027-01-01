-- Core/Work.lua (SPEC-01 §5, ARC-07; ADR 0022, M26.4): the shape of a long build as a job, seen through the timeline and
-- with builds of the test's own. `done` answers once in every case; a frame of its own for the result; the same result
-- wherever the work is cut. The numbers of a recording at the limits are Tests/long/test_timeline_budget.lua's.
before_boot(function(M) M.reports = true end)   -- the folder of the reports is loaded (ADR 0043)

before_boot(function(M)
	M.WorkClock()
	M.features = { recording = true, reports = true, timeline = true }
end)

local function Work() return Mock.ns.Work end
local function nextFrame() Mock.Advance(0.02, 0.02) end

-- 40 members read `ticks` times.
local function add(id, ticks)
	local ns = Mock.ns
	local S = ns.Session
	local s = S.New{ id = id, started = 100000, group = "raid", rec = { hz = 2, warning = 80, danger = 95, mode = "values" } }
	for u = 1, 40 do S.AddUnit(s, { name = "Raider" .. u, token = "raid" .. u, me = u == 1 or nil }, 0) end
	S.AddMob(s, { name = "Boss" }, 0)
	S.AddEvent(s, 0, "C", 0, 0, 0, "1")
	S.AddEvent(s, 0, "M", 0, 0, 0, "v")
	S.AddEvent(s, 0, "T", 1)
	for tick = 1, ticks do
		for u = 1, 40 do
			local known = (tick + u) % 5 > 0
			S.AddRow(s, tick * 5, 1, u, known and (tick * 7 + u * 13) % 1100 or -1, known and "0" or "S")
		end
		S.AddEvent(s, tick * 5, "S", 1, 1 + tick % 40, 0, tick % 3 == 0 and "U" or "W", "S")
	end
	S.AddEvent(s, ticks * 5 + 5, "c")
	S.Join(s)
	s.state, s.ended, s.dur, s.fight = "complete", "combat", ticks * 5 + 5, ticks * 5 + 5
	truthy(ns.Storage.Add(s))
	return s
end

-- Asks for the timeline of `s`; the answers so far: { n, model, why }.
local function ask(s)
	local got = { n = 0 }
	Mock.ns.Timeline.Build(s.id, function(model, why) got.n, got.model, got.why = got.n + 1, model, why end)
	return got
end

local function finish(got)
	for i = 1, 3000 do
		if got.n > 0 then break end
		nextFrame()
		truthy(i < 3000, "the build never ends")
	end
	for _ = 1, 20 do nextFrame() end
	eq(got.n, 1, "done is called once")
end

describe("a build over a recording (Work.Build)", function()
	it("does nothing of a large one in the frame that asks, and gives the whole model", function()
		local s = add("large", 200)
		local got = ask(s)
		eq(got.n, 0)
		finish(got)
		local ns = Mock.ns
		deepEq(got.model, ns.Timeline.Compute(s, assert(ns.Session.Decode(s))))
		truthy(ns.Timeline.stats.frames >= 3, "frames: " .. ns.Timeline.stats.frames)
		truthy(ns.Timeline.stats.ms > 1, "ms: " .. ns.Timeline.stats.ms)
	end)

	it("ends a small one in the frame that asks", function()
		nextFrame()
		local got = ask(add("small", 5))
		eq(got.n, 1)
		notNil(got.model)
		eq(Mock.ns.Timeline.stats.frames, 1)
	end)

	it("lets `done` of a small one ask for a build that runs at once", function()
		local s, other = add("first", 5), add("second", 5)
		nextFrame()
		local second
		Work().Build(s.id, { on = function() return true end, compute = function() return {} end,
			done = function() second = ask(other) end })
		notNil(second, "the first ends in the frame that asks")
		eq(second.n, 1)
		notNil(second.model)
	end)

	it("goes on in a fight, with less for each frame", function()
		local quiet = ask(add("quiet", 200))
		finish(quiet)
		local frames = Mock.ns.Timeline.stats.frames
		Mock.combat.Enter()
		local fight = ask(add("fight", 200))
		finish(fight)
		notNil(fight.model)
		truthy(Mock.ns.Timeline.stats.frames > frames, "frames in a fight: " .. Mock.ns.Timeline.stats.frames)
	end)

	it("answers `unknown` when the recording is deleted meanwhile, wherever the build is", function()
		for after = 1, 5 do
			local s = add("deleted" .. after, 750)
			local got = ask(s)
			for _ = 1, after do nextFrame() end
			eq(got.n, 0)
			truthy(Mock.ns.Storage.Delete(s.id))
			nextFrame()
			eq(got.why, "unknown")
			finish(got)
			eq(Work().Jobs():Count(), 0)
		end
	end)

	it("answers `off` when the function is turned off meanwhile", function()
		local got = ask(add("off", 750))
		nextFrame()
		truthy(Mock.ns.Config:Set("account.settings.features.timeline", false))
		finish(got)
		eq(got.why, "off")
		isNil(got.model)
		eq(Work().Jobs():Count(), 0)
	end)

	it("answers `damaged` for one that cannot be read", function()
		local s = add("damaged", 200)
		s.cols.s = ("?"):rep(s.n)
		local got = ask(s)
		finish(got)
		eq(got.why, "damaged")
	end)

	it("answers `error` when the calculation raises, keeps the text and tells nobody else", function()
		local compute = Mock.ns.Timeline.Compute
		for _, ticks in ipairs({ 5, 200 }) do
			Mock.ns.Timeline.Compute = function(_, _, step)
				for _ = 1, 250 do step() end
				error("boom")
			end
			Mock.ns.Timeline.lastError = nil
			local got = ask(add("error" .. ticks, ticks))
			finish(got)
			eq(got.why, "error")
			contains(Mock.ns.Timeline.lastError, "boom")
			eq(#Mock.errors, 0)
		end
		-- and the next one works
		Mock.ns.Timeline.Compute = compute
		local got = ask(add("after", 200))
		finish(got)
		notNil(got.model)
	end)

	it("sends an error of `done` to the game's handler, and does not call it again", function()
		local s, calls = add("done", 200), 0
		Mock.ns.Timeline.Build(s.id, function()
			calls = calls + 1
			error("boom")
		end)
		for _ = 1, 60 do nextFrame() end
		eq(calls, 1)
		eq(#Mock.errors, 1)
		contains(Mock.errors[1].message, "boom")
		for i = #Mock.errors, 1, -1 do Mock.errors[i] = nil end
		notNil(Mock.ns.Timeline.Cached(), "the model is kept all the same")
		eq(Work().Jobs():Count(), 0)
	end)

	it("answers both when the same recording is asked for twice", function()
		local s = add("twice", 200)
		local first, second = ask(s), ask(s)
		finish(first)
		finish(second)
		deepEq(first.model, second.model)
	end)

	it("gives the result in a frame without other long work of the addon", function()
		local ns, worked = Mock.ns, {}
		local got = { n = 0 }
		ns.Timeline.Build(add("alone", 200).id, function() got.n, got.at = got.n + 1, GetTime() end)
		-- something else of the addon works in every frame for a while
		local left = 40
		local function busy()
			worked[GetTime()] = true
			left = left - 1
			if left > 0 then ns.Work.Later(busy) end
		end
		ns.Work.Later(busy)
		finish(got)
		falsy(worked[got.at], "nothing else in the frame of the result")
	end)

	it("gives the same model one unit a frame, on a client without a clock", function()
		debugprofilestop = nil
		local s = add("clockless", 100)
		local got = ask(s)
		finish(got)
		local ns = Mock.ns
		deepEq(got.model, ns.Timeline.Compute(s, assert(ns.Session.Decode(s))))
		isNil(ns.Timeline.stats.ms, "no time is invented")
		truthy(ns.Timeline.stats.frames > 40, "frames: " .. ns.Timeline.stats.frames)
	end)

	it("answers at once on a client without frames, an error too", function()
		LibStub("AzerothLib-Jobs-1.0").frame = nil
		local got = ask(add("frameless", 200))
		eq(got.n, 1)
		notNil(got.model)
		Mock.ns.Timeline.Compute = function() error("boom") end
		got = ask(add("frameless2", 200))
		eq(got.n, 1)
		eq(got.why, "error")
		eq(#Mock.errors, 0)
	end)

	it("is one Jobs object for the whole addon", function()
		eq(Work().Jobs(), Work().Jobs())
		Work().Later(function() end)
		eq(Work().Jobs():Count(), 1)
		nextFrame()
		eq(Work().Jobs():Count(), 0)
	end)
end)

describe("a function in a frame of its own (Work.Later, M26.9)", function()
	it("runs one a frame, in the order asked, one that asks again going to the end", function()
		local seen, again = {}, true
		local function a()
			seen[#seen + 1] = "a"
			if again then
				again = false
				notNil(Work().Later(a))
			end
		end
		local timers = Mock.PendingTimers()
		notNil(Work().Later(a))
		notNil(Work().Later(function() seen[#seen + 1] = "b" end))
		eq(Mock.PendingTimers(), timers, "no timer of its own")
		deepEq(seen, {}, "nothing in the caller's frame")
		nextFrame()
		deepEq(seen, { "a" })
		nextFrame()
		deepEq(seen, { "a", "b" })
		nextFrame()
		deepEq(seen, { "a", "b", "a" })
		eq(Work().Jobs():Count(), 0)
	end)

	it("goes on in a fight, before a build asked for sooner", function()
		Mock.combat.Enter()
		local got = ask(add("behind", 2000))
		local at
		Work().Later(function() at = got.n end)
		nextFrame()
		eq(at, 0)
		finish(got)
	end)

	it("keeps the others going when one fails, which the client's handler hears", function()
		local ran = false
		Work().Later(function() error("boom") end)
		Work().Later(function() ran = true end)
		nextFrame()
		nextFrame()
		truthy(ran)
		eq(#Mock.errors, 1)
		contains(Mock.errors[1].message, "boom")
		Mock.errors[1] = nil
	end)

	it("can be cancelled, and runs at once on a client without frames", function()
		local ran = 0
		local function count() ran = ran + 1 end
		truthy(Work().Later(count):Cancel())
		nextFrame()
		eq(ran, 0)
		LibStub("AzerothLib-Jobs-1.0").frame = nil
		isNil(Work().Later(count))
		eq(ran, 1)
	end)
end)

describe("a long list put in order (Work.Sort)", function()
	local function less(a, b) return a[1] < b[1] end
	local function noop() end

	it("gives what table.sort gives, whatever the order before", function()
		for _, n in ipairs({ 0, 1, 2, 800, 801, 2500 }) do
			for _, make in ipairs({ function(i) return i end, function(i) return -i end, function(i) return i * 7919 % 1009 end,
				function(i) return i % 700 end }) do
				local list, expected = {}, {}
				for i = 1, n do
					list[i] = { make(i), i }
					expected[i] = list[i][1]
				end
				table.sort(expected)
				local out, steps = {}, 0
				for i, entry in ipairs(Work().Sort(list, less, function() steps = steps + 1 end)) do out[i] = entry[1] end
				deepEq(out, expected)
				truthy(n <= 800 or steps >= n, "a long one can give way")
			end
		end
	end)

	it("keeps the order of equal entries in a long one", function()
		local list = {}
		for i = 1, 2000 do list[i] = { i % 3, i } end
		local out = Work().Sort(list, less, noop)
		for i = 2, #out do
			truthy(out[i - 1][1] < out[i][1] or out[i - 1][2] < out[i][2])
		end
	end)
end)
