-- What the threat on the plates may cost (run_tests.py --long, SPEC-10 §15.9, M15.2): the table of the reads with 40
-- enemy plates (the reads of one round, the ticks it takes, the age past which a read is stale, never more than 40
-- reads a second) and the limit of the data: one second of combat with 40 enemy plates (39 read by themselves, the
-- player a tank holding half of them, 10 changes of state, 10 plates removed and 10 added) costs Data/PlateThreat.lua
-- at most one tick of the monitor (220 000 instructions, Tests/long/test_monitor_budget.lua) and allocates nothing
-- after the warm-up (48 bytes, the smallest of three measures, as SPEC-10 §11). These are offline numbers on the mock
-- client: the cost in the game is the probe's P10 (RATE and READ_BUDGET may change, never to read more).
--
-- The threat functions of the client and the two secrecy predictions are replaced by answers from arrays made once (as
-- Tests/lib/raid.lua does), so that what is measured is the addon. The handlers of the module are called directly
-- (PlateThreat.Tick, PlateThreat.Pass, PlateThreat.Handle): the registry's own work is SPEC-10 §11's.

local BUDGET = { instructions = 220000, bytes = 48 }
local SECONDS = 20

local function PT() return Mock.ns.PlateThreat end

before_boot(function(M)
	M.features = { plates = true, platethreat = true, multitarget = false, recording = false }
	for i = 1, 40 do M.units.Add("m" .. i, { hostile = true, combat = true }) end
end)

-- The answers: the player holds the mobs of `held` (as a tank, with a lead situation 0), elsewhere it has pct[token].
local held, pct = {}, {}
local function install()
	UnitDetailedThreatSituation = function(unit, mob)
		if held[mob] then return true, 3, 100, 100, 1000 end
		local p = pct[mob] or 50
		return false, 0, p, p, 500
	end
	UnitThreatSituation = function(unit, mob) return held[mob] and 3 or 0 end
	UnitThreatLeadSituation = function() return 0 end
	UnitThreatPercentageOfLead = function() return 130 end
	C_Secrets.ShouldUnitThreatStateBeSecret = function() return false end
	C_Secrets.ShouldUnitThreatValuesBeSecret = function() return false end
end

-- In combat with 40 enemy plates, the first one the target (the monitored mob). `tank`: the player's role is TANK and
-- it holds `hold` of the other 39.
local function forty(tank, hold)
	local pull = Fight.new{
		player = { class = tank and "WARRIOR" or "MAGE", role = tank and "TANK" or "DAMAGER" },
		party = { { key = "other", class = "ROGUE", role = "DAMAGER" } },
	}
	Mock.units.SetToken("target", "m1")
	pull:start()
	for i = 1, 40 do Mock.plates.Show("nameplate" .. i, "m" .. i) end
	for i = 2, 40 do
		local token = "nameplate" .. i
		held[token] = (i - 1) <= (hold or 0) or nil
		pct[token] = 50
	end
	install()
	Mock.plates.Quiet(true)
	Mock.Advance(1)
	truthy(PT().active)
	Mock.ns.Scheduler.Stop(PT().TICK)        -- the test's own ticks from now on
	Mock.ns.Scheduler.Stop("threat")
	return pull
end

-- The own reads of one tick.
local function readsOfTick()
	local before = PT().stats.reads
	PT().Tick()
	return PT().stats.reads - before
end

describe("the reads with 40 plates (SPEC-10 §15.9, the table)", function()
	it("reads 39 plates in 2 ticks for a damage dealer: I 1 s, stale after 2 s, at most 40 reads a second", function()
		forty(false, 0)
		for _ = 1, 4 do
			Mock.StepClock(0.5)
			truthy(readsOfTick() <= PT().READ_BUDGET)
		end
		local rounds, stale = PT().Round()
		eq(rounds, 2)
		eq(stale, 2)
		local n = 0
		for i = 1, 40 do if PT().Of("nameplate" .. i).source == "own" then n = n + 1 end end
		eq(n, 39)
		eq(PT().Of("nameplate1").source, "monitor")
		local second = 0
		for _ = 1, 2 do
			Mock.StepClock(0.5)
			second = second + readsOfTick()
		end
		truthy(second <= 40, "reads in a second: " .. second)
	end)

	it("reads 78 for a tank holding all 39 (Read and ReadLead): 4 ticks, stale after 4 s", function()
		forty(true, 39)
		for _ = 1, 8 do
			Mock.StepClock(0.5)
			truthy(readsOfTick() <= PT().READ_BUDGET)
		end
		local rounds, stale = PT().Round()
		eq(rounds, 4)
		eq(stale, 4)
		local s = PT().Of("nameplate2")
		eq(s.state, "SAFE")
		truthy(s.holds)
		eq(PT().DebugLine():match("stale (%d+)"), "0", "a round of 2 s keeps every read fresh")
	end)

	it("reads 11 plates of a party pull of 12 in one tick: I 0.5 s, stale after 1 s", function()
		forty(false, 0)
		for i = 13, 40 do PT().Handle("PLATE_REMOVED", "nameplate" .. i) end
		Mock.StepClock(0.5)
		eq(readsOfTick(), 11)
		local rounds, stale = PT().Round()
		eq(rounds, 1)
		eq(stale, 1)
	end)
end)

describe("the limit of the data (SPEC-10 §15.9)", function()
	local flip = false

	-- One second of combat: 10 changes of state, 10 plates removed and added, two ticks, five monitor passes and two
	-- tracker passes.
	local function second()
		flip = not flip
		for i = 31, 40 do pct["nameplate" .. i] = flip and 95 or 50 end
		for i = 21, 30 do PT().Handle("PLATE_REMOVED", "nameplate" .. i) end
		for i = 21, 30 do PT().Handle("PLATE_ADDED", "nameplate" .. i, "enemy") end
		for k = 1, 5 do
			Mock.StepClock(0.2)
			PT().Pass("monitor")
			if k == 2 or k == 5 then
				PT().Tick()
				PT().Pass("tracker")
			end
		end
	end

	it("costs no more than one tick of the monitor and allocates nothing after the warm-up", function()
		forty(true, 20)   -- the player a tank holding half of them
		for _ = 1, 10 do second() end
		local work = T.instructions(function() for _ = 1, SECONDS do second() end end) / SECONDS
		T.log(("one second with 40 plates: %.0f instructions (budget %d)"):format(work, BUDGET.instructions))
		truthy(work <= BUDGET.instructions, "instructions: " .. work)
		local grown = math.huge
		for _ = 1, 3 do
			collectgarbage("collect")
			collectgarbage("stop")
			second()
			local before = collectgarbage("count")
			for _ = 1, SECONDS do second() end
			grown = math.min(grown, collectgarbage("count") - before)
			collectgarbage("restart")
		end
		grown = grown * 1024 / SECONDS
		T.log(("one second with 40 plates: %.1f bytes allocated (budget %d)"):format(grown, BUDGET.bytes))
		truthy(grown <= BUDGET.bytes, "bytes per second: " .. grown)
		-- and what it shows is still right
		local n = 0
		for i = 2, 40 do
			local s = PT().Of("nameplate" .. i)
			if s and s.state then n = n + 1 end
		end
		truthy(n >= 30, "the plates show their state: " .. n)
	end)
end)
