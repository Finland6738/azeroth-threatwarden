-- What the threat on the plates may cost (run_tests.py --long, SPEC-10 §15.9, M15.2): the table of the reads with 40
-- enemy plates (the reads of one round, the ticks it takes, the age past which a read is stale, never more than 40
-- reads a second) and the limit of the data: one second of combat with 40 enemy plates (39 read by themselves, the
-- player a tank holding half of them, 10 changes of state, 10 plates removed and 10 added) costs Data/PlateThreat.lua
-- at most one tick of the monitor (220 000 instructions, Tests/long/test_monitor_budget.lua) and allocates nothing
-- after the warm-up (48 bytes, the smallest of three measures, as SPEC-10 §11). These are offline numbers on the mock
-- client: the cost in the game is the probe's P10 (RATE and READ_BUDGET may change, never to read more).
--
-- With an advice on every plate (M15.7, D61: one advice per plate) the same second is measured again with every plate in
-- WARNING and ten of them flipping between WARNING and DANGER, so that each plate is judged by the Coach's rules at each
-- pass and ten change their advice: the judgment is part of the data's work and stays within the same budget.
--
-- With the call icons (M18.4, SPEC-10 §16.12) the same second is measured again with ten loose mobs and ten changes of
-- who holds a mob: the player (not a tank, a tank in the party) holds ten mobs and ten others flip between the player and
-- the tank, so that Data/CallIcons.lua chooses again at each pass; its work is counted with the data's, same budget, and
-- so is the drawing of the icons on the module's plates (M18.5, UI/CallIcon.lua).
--
-- The threat functions of the client and the two secrecy predictions are replaced by answers from arrays made once (as
-- Tests/lib/raid.lua does), so that what is measured is the addon. The handlers of the module are called directly
-- (PlateThreat.Tick, PlateThreat.Pass, PlateThreat.Handle): the registry's own work is SPEC-10 §11's.

-- M28.3: the count leaves the mock client out, so each limit was lowered to keep the room above the measured value
-- that it had on main, where the mock was counted (2027-01-02: old limit; main -> now, of the measure with the least
-- room).
-- 220 000; 179 700 -> 121 740 (with advice and pet).
local BUDGET = { instructions = 162000, bytes = 48 }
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
	local LOW = 50   -- the percentage of the ten plates that change when they are not at 95

	-- One second of combat: 10 changes of state, 10 plates removed and added, two ticks, five monitor passes and two
	-- tracker passes.
	local function second()
		flip = not flip
		for i = 31, 40 do pct["nameplate" .. i] = flip and 95 or LOW end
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
		Mock.QuietWidgets()   -- what is measured is the addon: the mock's setters make no table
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

	it("with an advice on every plate (WARNING, ten flipping to DANGER) stays within the same budget", function()
		Mock.QuietWidgets()   -- what is measured is the addon: the mock's setters make no table
		forty(false, 0)
		-- What is measured is Data/PlateThreat.lua's work (SPEC-10 §15.9): the drawing of the advice on 40 plates, with a
		-- tool each, is measured by Tests/test_plate_frame.lua, so the module's call to draw a plate does nothing here.
		Mock.ns.PlateBadges.Update = function() end
		for i = 2, 40 do pct["nameplate" .. i] = 85 end
		LOW = 85
		for _ = 1, 10 do second() end
		local advised = 0
		for i = 2, 40 do
			local slot = PT().Of("nameplate" .. i)
			if slot.advice then advised = advised + 1 end
		end
		truthy(advised >= 30, "the plates advise: " .. advised)
		local work = T.instructions(function() for _ = 1, SECONDS do second() end end) / SECONDS
		T.log(("one second with 40 plates, each with an advice: %.0f instructions (budget %d)"):format(work, BUDGET.instructions))
		truthy(work <= BUDGET.instructions, "instructions: " .. work)
		local grown = math.huge
		for _ = 1, 3 do
			collectgarbage("collect")
			collectgarbage("stop")
			for _ = 1, 3 do second() end
			local before = collectgarbage("count")
			for _ = 1, SECONDS do second() end
			grown = math.min(grown, collectgarbage("count") - before)
			collectgarbage("restart")
		end
		grown = grown * 1024 / SECONDS
		T.log(("one second with 40 plates, each with an advice: %.1f bytes allocated (budget %d)"):format(grown, BUDGET.bytes))
		truthy(grown <= BUDGET.bytes, "bytes per second: " .. grown)
		LOW = 50
	end)

	-- The plates without a badge are the ones whose combat is asked again at each tick (SPEC-10 §15.9): all 39, with the
	-- player on no list, half of them out of combat.
	it("with no plate on whose list the player is, the combat asked again, stays within the same budget", function()
		Mock.QuietWidgets()   -- what is measured is the addon: the mock's setters make no table
		local tick = PT().Tick
		forty(false, 0)
		UnitDetailedThreatSituation = function() return nil end
		for i = 21, 40 do Mock.units.Get("m" .. i).combat = false end
		for _ = 1, 10 do second() end
		for i = 2, 40 do falsy(PT().Of("nameplate" .. i).state) end
		contains(PT().DebugLine(), "mob not in combat 20, player not on its list 19")   -- the 40th is the monitor's
		local work = T.instructions(function() for _ = 1, SECONDS do second() end end) / SECONDS
		T.log(("one second with 40 plates without a badge: %.0f instructions (budget %d)"):format(work, BUDGET.instructions))
		truthy(work <= BUDGET.instructions, "instructions: " .. work)
		-- the tick in which all twenty join: each one told on the Bus, marked and read
		local most = 0
		for _ = 1, 5 do
			for i = 21, 40 do Mock.units.Get("m" .. i).combat = false end
			PT().Tick()
			for i = 21, 40 do Mock.units.Get("m" .. i).combat = true end
			Mock.StepClock(0.5)
			most = math.max(most, T.instructions(tick))
		end
		T.log(("the tick in which 20 of 40 mobs join: %d instructions"):format(most))
		truthy(most <= BUDGET.instructions, "instructions: " .. most)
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
		T.log(("one second with 40 plates without a badge: %.1f bytes allocated (budget %d)"):format(grown, BUDGET.bytes))
		truthy(grown <= BUDGET.bytes, "bytes per second: " .. grown)
	end)

	-- With a pet every plate is also asked whether its mob is on it (Y3 of the Coach, SPEC-04 §11.3): the same second,
	-- same budget.
	it("with an advice on every plate and a pet out stays within the same budget", function()
		Mock.QuietWidgets()   -- what is measured is the addon: the mock's setters make no table
		forty(false, 0)
		Mock.pet.Summon{ key = "wolf" }
		Mock.ns.PlateBadges.Update = function() end
		for i = 2, 40 do pct["nameplate" .. i] = 85 end
		LOW = 85
		for _ = 1, 10 do second() end
		local work = T.instructions(function() for _ = 1, SECONDS do second() end end) / SECONDS
		T.log(("one second with 40 plates, each with an advice, and a pet: %.0f instructions (budget %d)"):format(work, BUDGET.instructions))
		truthy(work <= BUDGET.instructions, "instructions: " .. work)
		local grown = math.huge
		for _ = 1, 3 do
			collectgarbage("collect")
			collectgarbage("stop")
			for _ = 1, 3 do second() end
			local before = collectgarbage("count")
			for _ = 1, SECONDS do second() end
			grown = math.min(grown, collectgarbage("count") - before)
			collectgarbage("restart")
		end
		grown = grown * 1024 / SECONDS
		T.log(("one second with 40 plates and a pet: %.1f bytes allocated (budget %d)"):format(grown, BUDGET.bytes))
		truthy(grown <= BUDGET.bytes, "bytes per second: " .. grown)
	end)
end)

describe("the limit of the data with the call icons (SPEC-10 §16.12, M18.4)", function()
	before_boot(function(M) M.features.callicons = true end)

	it("with ten loose mobs and ten changes of holder a second stays within the same budget", function()
		Mock.QuietWidgets()   -- what is measured is the addon: the mock's setters make no table
		local pull = Fight.new{
			player = { class = "MAGE", role = "DAMAGER" },
			party = { { key = "other", class = "WARRIOR", role = "TANK" } },
		}
		Mock.units.SetToken("target", "m1")
		pull:start()
		for i = 1, 40 do Mock.plates.Show("nameplate" .. i, "m" .. i) end
		for i = 2, 40 do
			local token = "nameplate" .. i
			held[token] = i <= 11   -- ten loose mobs: the player, not a tank, holds them
			pct[token] = 50
		end
		install()
		Mock.plates.Quiet(true)
		Mock.Advance(1)
		truthy(PT().active)
		Mock.ns.Scheduler.Stop(PT().TICK)
		Mock.ns.Scheduler.Stop("threat")
		-- what is measured is the data's work: the drawing of the badges that flip is Tests/test_plate_frame.lua's
		Mock.ns.PlateBadges.Update = function() end
		-- The call icons are drawn (M18.5). Moving the row and writing the image's cell and colour make a table in the mock
		-- client and none in the game: those writes alone do nothing here, so that what the bytes count is the addon.
		local Call, quiet = Mock.ns.PlateCall, {}
		local draw, nothing = Call.Update, function() end
		Call.Update = function(f)
			draw(f)
			local c = f.call
			if c and c.icon and not quiet[c] then
				quiet[c] = true
				c.holder.SetPoint, c.icon.region.SetTexCoord, c.icon.region.SetVertexColor = nothing, nothing, nothing
				for k = 1, #c.icon.copies do c.icon.copies[k].SetTexCoord = nothing end
			end
		end
		local CI = Mock.ns.CallIcons
		truthy(CI.on)
		local flip = false
		local function second()
			flip = not flip
			for i = 31, 40 do held["nameplate" .. i] = flip end   -- ten changes of who holds the mob (never nil: no rehash)
			for i = 21, 30 do PT().Handle("PLATE_REMOVED", "nameplate" .. i) CI.Handle("PLATE_REMOVED", "nameplate" .. i) end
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
		for _ = 1, 10 do second() end
		truthy(CI.Count() >= 10, "the loose mobs have their icons: " .. CI.Count())
		truthy(next(quiet), "and the plates draw them")
		local updates = CI.stats.updates
		local work = T.instructions(function() for _ = 1, SECONDS do second() end end) / SECONDS
		T.log(("one second with 40 plates and the call icons: %.0f instructions (budget %d), %.1f choices"):format(work,
			BUDGET.instructions, (CI.stats.updates - updates) / SECONDS))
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
		T.log(("one second with 40 plates and the call icons: %.1f bytes allocated (budget %d)"):format(grown, BUDGET.bytes))
		truthy(grown <= BUDGET.bytes, "bytes per second: " .. grown)
	end)
end)
