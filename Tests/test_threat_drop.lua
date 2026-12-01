-- Data/ThreatDrop.lua (SPEC-04 §8.4, §8.9, §8.10 M12.2; RS-01, RS-06-RS-08; ADR 0003): the threat drop seen in the
-- samples on fight scripts at 5 Hz. A drop in `values` in its two forms (`raw` with the raw threat of the unit and of the
-- holder, `scaled` without it); no drop at a gap, a stale reading, a new holder, a new mob, state only, `none`, a secret
-- value, the holder's row, a unit leaving the list, before `settle` or within `again`; `holder-rose` and `both-fell`;
-- the three probe outcomes; ThreatDrop.Last; no allocation per update after the warm-up; the cost against the monitor's
-- tick; the switch off (no listener, no array). The mock's numbers are assumptions until the probe (P2, P3, P6, P10):
-- the scripts fix the scaled percentages they need.

before_boot(function(M)
	M.features = { monitor = true, alerts = true, coach = true, rolesignals = true }
end)

local function TD() return Mock.ns.ThreatDrop end
local function keyOf(token) return Mock.ns.ThreatScanner.RecordOf(token).unitKey end

-- Every THREAT_DROP from now on: { unit, mob, kind }.
local function drops()
	local seen = {}
	Mock.ns.Bus.On("THREAT_DROP", function(unitKey, mobKey, kind)
		seen[#seen + 1] = { unit = unitKey, mob = mobKey, kind = kind }
	end)
	return seen
end

local function refused(why) return TD().counts.refused[why] end

-- The tank (party1) holds the boss from 0 s; the player (a ranged mage) at 90 % with 900 raw, the rogue at 30 %.
local function newPull(outcome)
	local pull = Fight.new{
		player = { class = "MAGE", role = "DAMAGER", ranged = true },
		party = { { key = "tank", role = "TANK" }, { key = "rogue", class = "ROGUE", role = "DAMAGER" } },
		mobs = { { key = "boss", tokens = { "target", "boss1" }, classification = "worldboss" },
			{ key = "add", tokens = { "nameplate2" } } },
	}
	if outcome then pull:outcome(outcome) end
	pull:at(0):start():threat("boss", "tank", 1000)
		:threat("boss", "player", { raw = 900, scaled = 90 })
		:threat("boss", "rogue", { raw = 300, scaled = 30 })
	return pull
end

-- The player's own threat falls at 5 s: 90 % to 40 %, raw 900 to 400 (a share of 0.56), the tank's raw unchanged.
local function fall(pull, at)
	pull:at(at or 5):threat("boss", "player", { raw = 400, scaled = 40 })
end

describe("a drop in values (SPEC-04 §8.4)", function()
	it("is seen at 5 Hz in the form raw, calculated from the raw threat of the unit and of the holder", function()
		local seen = drops()
		local t0 = Mock.ns.Compat.Now()
		local pull = newPull()
		fall(pull)
		pull:to(6)
		eq(#seen, 1)
		eq(seen[1].unit, keyOf("player"))
		eq(seen[1].mob, Mock.ns.TargetTracker.mobKey)
		eq(seen[1].kind, "raw")
		local d = TD().Last(keyOf("player"))
		notNil(d)
		eq(d.unitKey, keyOf("player"))
		eq(d.mobKey, Mock.ns.TargetTracker.mobKey)
		eq(d.from, 90)
		eq(d.to, 40)
		eq(d.kind, "raw")
		near(d.raw, 1 - 400 / 900, 1e-9)
		truthy(d.span > 0 and d.span <= TD().RULES.span + 1e-6, "span " .. tostring(d.span))
		truthy(d.at - t0 >= 5 and d.at - t0 <= 5.3, "at " .. tostring(d.at - t0))
		isNil(d.demo)
		eq(TD().counts.drops.raw, 1)
		eq(TD().counts.drops.scaled, 0)
		isNil(TD().Last(keyOf("party2")), "the rogue did not drop")
		isNil(TD().Last(Mock.ns.ThreatState.tank.record.unitKey), "nor the tank")
		pull:finish()
	end)

	it("is seen in the form scaled, a hypothesis, when the raw threat is not readable", function()
		local seen = drops()
		local pull = newPull()
		local R = Mock.threat.Returns
		pull:at(0):answer("UnitDetailedThreatSituation", "player", "*", R(false, 0, 90, 82, nil))
		pull:at(5):answer("UnitDetailedThreatSituation", "player", "*", R(false, 0, 40, 36, nil))
		pull:to(6)
		eq(#seen, 1)
		eq(seen[1].kind, "scaled")
		local d = TD().Last(keyOf("player"))
		eq(d.from, 90)
		eq(d.to, 40)
		eq(d.kind, "scaled")
		isNil(d.raw)
		eq(TD().counts.drops.scaled, 1)
	end)

	it("is seen in the form scaled when only the holder's raw threat is missing", function()
		local seen = drops()
		local pull = newPull()
		local R = Mock.threat.Returns
		pull:at(0):answer("UnitDetailedThreatSituation", "party1", "*", R(true, 3, 100, 100, nil))
		fall(pull)
		pull:to(6)
		eq(#seen, 1)
		eq(seen[1].kind, "scaled")
	end)

	it("needs 25 points from 50 % at least", function()
		local seen = drops()
		local pull = newPull()
		pull:at(4):threat("boss", "player", { raw = 900, scaled = 49 })
		pull:at(5):threat("boss", "player", { raw = 300, scaled = 10 })   -- 39 points, but from under 50 %
		pull:at(8):threat("boss", "player", { raw = 900, scaled = 90 })
		pull:at(9):threat("boss", "player", { raw = 500, scaled = 66 })   -- 24 points
		pull:to(10)
		eq(#seen, 0)
		pull:at(12):threat("boss", "player", { raw = 300, scaled = 65 })  -- 66 to 65 is no drop either
		pull:at(13):threat("boss", "player", { raw = 900, scaled = 75 })
		pull:at(14):threat("boss", "player", { raw = 400, scaled = 50 })  -- 25 points from 75 %
		pull:to(15)
		eq(#seen, 1)
		eq(TD().Last(keyOf("player")).from, 75)
		eq(TD().Last(keyOf("player")).to, 50)
	end)
end)

describe("the raw threat says it is no drop (SPEC-04 §8.4)", function()
	it("holder-rose: the percentage fell because the holder's raw threat rose", function()
		local seen = drops()
		local pull = newPull()
		pull:at(5):threat("boss", "tank", 2250):threat("boss", "player", { raw = 900, scaled = 40 })
		pull:to(6)
		eq(#seen, 0)
		truthy(refused("holder-rose") >= 1)
	end)

	it("both-fell: the raw threat of the unit and of the holder fell together", function()
		local seen = drops()
		local pull = newPull()
		pull:at(5):threat("boss", "tank", 500):threat("boss", "player", { raw = 400, scaled = 40 })
		pull:to(6)
		eq(#seen, 0)
		truthy(refused("both-fell") >= 1)
	end)
end)

describe("no drop (RS-06)", function()
	it("before the holder has held the mob for `settle` seconds", function()
		local seen = drops()
		local pull = newPull()
		fall(pull, 2)
		pull:to(3)
		eq(#seen, 0)
		truthy(refused("settle") >= 1)
	end)

	it("twice within `again` seconds on the same mob, then again after it", function()
		local seen = drops()
		local pull = newPull()
		fall(pull, 5)
		pull:at(5.6):threat("boss", "player", { raw = 900, scaled = 90 })
		pull:at(6.4):threat("boss", "player", { raw = 400, scaled = 40 })
		pull:to(7)
		eq(#seen, 1)
		truthy(refused("again") >= 1)
		pull:at(8.6):threat("boss", "player", { raw = 900, scaled = 90 })
		pull:at(9.4):threat("boss", "player", { raw = 400, scaled = 40 })
		pull:to(10)
		eq(#seen, 2)
	end)

	it("on the holder's row", function()
		local seen = drops()
		local pull = newPull()
		pull:at(5):threat("boss", "tank", { raw = 1000, scaled = 40 })
		pull:to(6)
		eq(#seen, 0)
	end)

	it("at a new holder", function()
		local seen = drops()
		local pull = newPull()
		pull:at(4.9):taunt("boss", "rogue")
		fall(pull, 5)
		pull:to(6)
		eq(#seen, 0)
		truthy(refused("holder") + refused("settle") >= 1)
	end)

	it("at a new monitored mob", function()
		local seen = drops()
		local pull = newPull()
		pull:at(0):threat("add", "tank", 1000):threat("add", "player", { raw = 400, scaled = 40 })
		pull:at(5):token("target", "add")
		pull:to(6)
		eq(#seen, 0)
		truthy(refused("mob") >= 1)
	end)

	it("when the unit leaves the list", function()
		local seen = drops()
		local pull = newPull()
		pull:at(5):drop("boss", "player")
		pull:to(6)
		eq(#seen, 0)
		isNil(TD().Last(keyOf("player")))
	end)

	it("across a secret value", function()
		local seen = drops()
		local pull = newPull()
		pull:at(4.5):answer("UnitDetailedThreatSituation", "player", "*", Mock.threat.SECRET)
		pull:at(5):clearAnswers():threat("boss", "player", { raw = 400, scaled = 40 })
		pull:to(6)
		eq(#seen, 0)
		truthy(refused("secret") >= 1)
	end)

	it("across a stale reading, and across a gap of more than `span`", function()
		local seen = drops()
		local pull = newPull()
		pull:to(4)
		Mock.ns.Scheduler.Stop("threat")          -- from now on a reading only when the scripts ask one
		pull:at(4.7):event("UNIT_THREAT_SITUATION_UPDATE", "party2")   -- the player's row is stale at this update
		fall(pull, 4.9)
		pull:to(5.5)
		eq(#seen, 0)
		truthy(refused("stale") >= 1)
		-- a gap: the readings of 5.x and of 6.8 are more than a second apart
		pull:at(5.6):threat("boss", "player", { raw = 900, scaled = 90 })
		pull:at(6.8):threat("boss", "player", { raw = 400, scaled = 40 })
		pull:to(7)
		eq(#seen, 0)
		truthy(refused("gap") + refused("stale") >= 2)
	end)

	it("with the same script and no stale reading, there is one (the control of the test above)", function()
		local seen = drops()
		local pull = newPull()
		pull:to(4)
		Mock.ns.Scheduler.Stop("threat")
		fall(pull, 4.4)
		pull:to(5)
		eq(#seen, 1)
	end)
end)

describe("the three probe outcomes (Fight.OUTCOMES)", function()
	for _, outcome in ipairs(Fight.OUTCOMES) do
		it("in " .. outcome .. ": a drop only with values", function()
			local seen = drops()
			local pull = newPull(outcome)
			fall(pull)
			pull:to(6)
			eq(#seen, outcome == "values" and 1 or 0)
			if outcome == "state" then truthy(refused("secret") + refused("state") >= 0) end
			eq(#Mock.errors, 0)
		end)
	end
end)

describe("the fight", function()
	it("starts the series and forgets the drops at a new combat; nothing is emitted out of combat", function()
		local seen = drops()
		local pull = newPull()
		fall(pull)
		pull:at(7):stop()
		pull:to(8)
		eq(#seen, 1)
		pull:at(9):start():threat("boss", "tank", 1000):threat("boss", "player", { raw = 900, scaled = 90 })
		pull:to(9.5)
		isNil(TD().Last(keyOf("player")), "a new fight")
	end)

	it("writes nothing into the saved data", function()
		local before = Mock.ns.Config.Copy(AzerothThreatwardenDB)
		before.sessions = nil
		local pull = newPull()
		fall(pull)
		pull:to(6)
		local after = Mock.ns.Config.Copy(AzerothThreatwardenDB)
		after.sessions = nil
		deepEq(after, before)
	end)
end)

describe("/atw debug, section Signals (SPEC-04 §8.9)", function()
	it("gives the switch, the keys, the rules, the drops by form, the refusals and the signals shown, never a name", function()
		local pull = newPull()
		fall(pull)
		pull:to(6)
		local text = Mock.ns.Diagnostics.Report()
		contains(text, "== Signals ==")
		contains(text, "switch: on")
		contains(text, "keys: otherMob on, spread on, drop on")
		contains(text, "rules: points 25, from 50 %, span 1.0 s, share 0.25, settle 3 s, again 3 s, show 5 s")
		contains(text, "drops: raw 1, scaled 0; last drop: ")
		contains(text, "refused: gap ")
		contains(text, "shown: T8 0, T9 0, D6 0, D7 1")   -- the Coach showed D7 (M12.3)
		local section = text:match("== Signals ==\n(.-)\n==")
		notNil(section)
		for _, name in ipairs({ "Testchar", "tank", "rogue", "Creature", "Player%-" }) do falsy(section:find(name), name) end
	end)
end)

-- A raid of 40 (Tests/lib/raid.lua) whose ticks the test makes, with the window on the Monitor tab.
local function raidTick(rate)
	local ns = Mock.ns
	local raid = Raid.new()
	truthy(ns.Config:Set("account.settings.monitor.show", "manual"))
	truthy(ns.Config:Set("account.settings.monitor.rate", rate))
	ns.Window:Open()
	ns.Window:SelectTab("monitor")
	raid:advance(1)
	ns.Scheduler.Stop("threat")
	local Scan, dt = ns.ThreatScanner.Scan, 1 / rate
	return function()
		raid:step(dt)
		Mock.StepClock(dt)
		Scan()
	end, raid
end

describe("the cost (RS-07, SPEC-04 §8.9)", function()
	it("allocates nothing per update after the warm-up, drops included", function()
		local tick, raid = raidTick(5)
		-- three damage dealers rise and fall by 30 points around 70 % every 2 s: drops in both forms or refused ones
		for u = 10, 12 do raid.wave[u] = { base = 70, amplitude = 40, period = 2 } end
		for _ = 1, 600 do tick() end
		local before = TD().counts.drops.raw + TD().counts.drops.scaled + refused("holder-rose") + refused("again")
		collectgarbage("collect")
		collectgarbage("stop")
		local counting = function()
			local m0 = collectgarbage("count")
			for _ = 1, 400 do TD().Update() end
			return collectgarbage("count") - m0
		end
		local grown = counting()
		collectgarbage("restart")
		eq(grown, 0, "KB grown by 400 updates of ThreatDrop alone")
		for _ = 1, 200 do tick() end
		local after = TD().counts.drops.raw + TD().counts.drops.scaled + refused("holder-rose") + refused("again")
		truthy(after > before, "the drop path ran: " .. before .. " -> " .. after)
		eq(Mock.ns.Bus.errorCount, 0)
	end)

	it("costs at most 3 % more than the monitor's tick without it (offline, Lua VM instructions)", function()
		local TICKS = 200
		local function measure(on)
			boot(function(M) M.features = { monitor = true, alerts = true, coach = true, rolesignals = on } end)
			local tick = raidTick(5)
			for _ = 1, 300 do tick() end
			return T.instructions(function() for _ = 1, TICKS do tick() end end) / TICKS
		end
		local off = measure(false)
		local on = measure(true)
		truthy(TD().enabled, "measured with the switch on")
		local ratio = on / off
		T.log(("ThreatDrop: %.0f instructions per tick off, %.0f on, +%.2f %%"):format(off, on, (ratio - 1) * 100))
		truthy(ratio <= 1.03, ("+%.2f %% over the monitor's tick"):format((ratio - 1) * 100))
	end)
end)

describe("with the switch off (RS-08, ADR 0014)", function()
	before_boot(function(M) M.features = { monitor = true, alerts = true, coach = true, rolesignals = false } end)

	it("registers no listener, makes no array, emits no drop and adds no debug section", function()
		falsy(TD().enabled)
		eq(Mock.ns.Bus.ListenerCount("THREAT_DROP"), 0)
		local seen = drops()
		local pull = newPull()
		fall(pull)
		pull:to(6)
		eq(#seen, 0)
		eq(#TD().series, 0)
		eq(TD().updates, 0)
		isNil(TD().Last(keyOf("player")))
		local text = Mock.ns.Diagnostics.Report()
		falsy(text:find("== Signals ==", 1, true))
		-- the keys are there anyway (SPEC-02 §3.16)
		deepEq(Mock.ns.Config:Get("account.settings.signals"), { otherMob = true, spread = true, drop = true })
	end)
end)
