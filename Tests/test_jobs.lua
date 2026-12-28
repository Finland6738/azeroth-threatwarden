-- The shared library azeroth-lib, of which only Jobs is taken (ADR 0039, M26.3): what is loaded, the queue of
-- Scheduler.Frame inside one of its jobs, the light work that does not wait behind it, and the work clock of the mock that
-- cuts a job in the same places at every run (ADR 0010). The rest of the queue is Tests/test_scheduler.lua's.

local JOBS = "AzerothLib-Jobs-1.0"

local function S() return Mock.ns.Scheduler end

describe("what is loaded of azeroth-lib (ADR 0039)", function()
	it("is Jobs and no other module, Comm first of all", function()
		notNil(LibStub(JOBS, true))
		isNil(LibStub("AzerothLib-Comm-1.0", true))
		local found = {}
		for name in LibStub:IterateLibraries() do
			if name:find("^AzerothLib%-") then found[#found + 1] = name end
		end
		deepEq(found, { JOBS })
	end)
end)

describe("the queue of Scheduler.Frame inside Jobs (ARC-07)", function()
	it("sets no timer of its own, and goes on in a fight", function()
		Mock.combat.Enter()
		local timers, ran = Mock.PendingTimers(), 0
		truthy(S().Frame(function() ran = ran + 1 end))
		eq(Mock.PendingTimers(), timers)
		eq(ran, 0, "nothing in the caller's frame")
		Mock.Advance(0.02, 0.02)
		eq(ran, 1)
		eq(S().Waiting(), 0)
	end)
end)

-- A fight at the limit of the rows of one recording: 40 members, 750 ticks.
local function largest()
	local Session = Mock.ns.Session
	local s = Session.New{ id = "largest", started = 100000, group = "raid",
		rec = { hz = 2, warning = 80, danger = 95, mode = "values" } }
	for u = 1, 40 do
		Session.AddUnit(s, { name = "Raider" .. u, token = "raid" .. u, me = u == 1 or nil,
			role = u <= 2 and "TANK" or "DAMAGER", class = "ROGUE" }, 0)
	end
	Session.AddMob(s, { name = "Boss", class = "worldboss", npc = 9001 }, 0)
	Session.AddEvent(s, 0, "C", 0, 0, 0, "1")
	Session.AddEvent(s, 0, "T", 1)
	for tick = 1, 750 do
		for u = 1, 40 do
			local p = u == 2 and 1000 or ((tick * 7 + u * 13) % 1100)
			Session.AddRow(s, tick * 5, 1, u, p, p >= 1000 and "3" or "0")
		end
	end
	for u = 1, 40 do s.q.v[u] = 750 end
	Session.AddEvent(s, 3755, "c")
	Session.Join(s)
	s.state, s.ended, s.dur, s.fight = "complete", "combat", 3755, 3755
	eq(s.n, Session.LIMITS.rows)
	return s
end

describe("light work does not wait behind a long build (M26.3)", function()
	before_boot(function(M)
		M.features = { ccannounce = true, recording = true, reports = true }
		M.chat.expected = true
		M.group.Set({ members = { { key = "mate", class = "PRIEST" } } })
	end)

	it("sends the crowd control message at the next frame while the largest report is built", function()
		local ns = Mock.ns
		truthy(ns.Config:Set("account.settings.announce.enabled", true))
		truthy(ns.Config:Set("account.settings.recording.maxKB", ns.Config.RECORDING.maxKB.max))
		local s = largest()
		truthy(ns.Storage.Add(s))
		local built = false
		ns.Report.Build(s.id, function(report) built = report ~= nil end)
		falsy(built)
		truthy(ns.Work.Jobs():Count() > 0, "the report is being built")

		Mock.control.Add()
		Mock.Advance(0.02, 0.02)
		eq(#Mock.chat.sent, 1)
		falsy(built)

		for _ = 1, 500 do
			if built then break end
			Mock.Advance(0.02, 0.02)
		end
		truthy(built)
	end)
end)

describe("the work clock of the mock (M.WorkClock, ADR 0010)", function()
	before_boot(function(M) M.WorkClock() end)

	-- About two instructions for each turn.
	local function spin(turns)
		local sum = 0
		for i = 1, turns do sum = sum + i end
		return sum
	end

	it("counts 200 000 instructions as 1 ms, as T.instructions does, with or without a count", function()
		local before = debugprofilestop()
		local work = T.instructions(function() spin(200000) end)
		near(debugprofilestop() - before, work / 200000, 0.001)
		truthy(work >= 400000 and work <= 440000, work)
		before = debugprofilestop()
		spin(200000)
		near(debugprofilestop() - before, work / 200000, 0.01)
	end)

	it("counts the work done inside a job, also one made before the count", function()
		local jobs = LibStub(JOBS):New("probe")
		jobs:Run(function(yield)
			yield(0)
			spin(100000)
		end)
		local before = debugprofilestop()
		local work = T.instructions(function() Mock.Advance(0.02, 0.02) end, 1000)
		truthy(work >= 200000, work)
		truthy(debugprofilestop() - before >= 1)
	end)

	it("cuts a job in the same places at two runs", function()
		-- The units done at the end of each frame of one job of 200 units of about 25 000 instructions.
		local function run()
			local jobs, unit, done = LibStub(JOBS):New("probe"), 0, false
			jobs:Run(function(yield)
				for i = 1, 200 do
					spin(12345)
					unit = i
					yield()
				end
				done = true
			end)
			local places = { unit }
			while not done do
				Mock.Advance(0.02, 0.02)
				places[#places + 1] = unit
				truthy(#places < 100)
			end
			return places
		end
		local first = run()
		Mock.Advance(1)
		local second = run()
		deepEq(second, first)
		truthy(#first >= 4 and #first <= 12, "frames: " .. #first)   -- about 4 ms of work in each
	end)
end)
