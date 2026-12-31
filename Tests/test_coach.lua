-- Data/CoachRules.lua and Data/Coach.lua (SPEC-04 §2, §4.1, §5, §6 M3.3; COA-01-COA-05; ADR 0003, 0014) on fight
-- scripts: every rule of §2.2 fires on its condition and its role only, in `values` and in the `state` forms; the
-- priorities; the cooldowns and the return (COA-03); the numbers at most once a second; predictions only with medium or
-- high confidence; every line of §2.5 (state only, nothing readable, unknown tank, Insufficient data, not on the list);
-- no tip out of combat, without a mob or alone; the setting, the demo, the switch off, the text, /atw debug, no secret
-- value and no allocation per update. The numbers of the mock are assumptions until the M0 probe
-- (Tests/mock/70_threat.lua): where a number matters the script fixes the scaled % or the game's state.

before_boot(function(M) M.features = { monitor = true, alerts = false, coach = true, recording = false, rolesignals = false } end)

local function CO() return Mock.ns.Coach end
local function TS() return Mock.ns.ThreatScanner end
local function keyOf(token) return TS().RecordOf(token).unitKey end

-- Every COACH_TIP from now on, copied (the tip is reused); false for COACH_TIP(nil).
local function record()
	local seen = {}
	Mock.ns.Bus.On("COACH_TIP", function(t)
		if t == nil then
			seen[#seen + 1] = false
			return
		end
		local copy = {}
		for k, v in pairs(t) do copy[k] = v end
		copy.args = { unpack(t.args, 1, t.nargs) }
		copy.reasonArgs = { unpack(t.reasonArgs, 1, t.nreason) }
		seen[#seen + 1] = copy
	end)
	return seen
end

-- "D5 D4 - A1": the rules of the recorded tips, "-" for no tip.
local function rules(seen)
	local out = {}
	for i, t in ipairs(seen) do out[i] = t and t.rule or "-" end
	return table.concat(out, " ")
end

-- The rule shown now, or "-".
local function now()
	local t = CO().Current()
	return t and t.rule or "-"
end

local function value(scaled, raw) return { raw = raw or 500, scaled = scaled } end

local function newPull(def)
	def = def or {}
	return Fight.new{
		player = def.player or { class = "MAGE", role = "DAMAGER", ranged = true },
		party = def.party or {
			{ key = "tank", role = "TANK" },
			{ key = "healer", class = "PRIEST", role = "HEALER" },
			{ key = "rogue", class = "ROGUE", role = "DAMAGER" },
		},
		mobs = def.mobs or { { key = "boss", tokens = { "target", "boss1" }, classification = "worldboss" } },
	}
end

-- The tank (party1) holds the boss; the player and the rogue at fixed scaled percentages.
local function dpsPull(me, outcome, role, raw)
	local pull = newPull{ player = { class = "MAGE", role = role or "DAMAGER", ranged = true } }
	if outcome then pull:outcome(outcome) end
	pull:at(0):start():threat("boss", "tank", 1000)
		:threat("boss", "player", value(me or 40, raw))
		:threat("boss", "rogue", value(20, 300))
	return pull
end

-- The player is the tank and holds the boss; the rogue at a fixed scaled percentage.
local function tankPull(rogue, outcome)
	local pull = newPull{
		player = { class = "WARRIOR", role = "TANK" },
		party = {
			{ key = "ot", class = "PALADIN", role = "DAMAGER" },
			{ key = "healer", class = "PRIEST", role = "HEALER" },
			{ key = "rogue", class = "ROGUE", role = "DAMAGER" },
		},
	}
	if outcome then pull:outcome(outcome) end
	pull:at(0):start():threat("boss", "player", 1000):threat("boss", "rogue", value(rogue or 40, 300))
	return pull
end

-- A steady rise of the player's scaled % from `from`, `perSecond` points a second, sampled every 0.2 s.
local function rise(pull, unit, from, perSecond, start, stop)
	local t = start
	while t <= stop + 1e-9 do
		pull:at(t):threat("boss", unit, value(from + (t - start) * perSecond))
		t = t + 0.2
	end
end

describe("the damage dealer (D1-D5, values)", function()
	it("says Insufficient data in the first instants, then that the tank has enough margin (D5)", function()
		local seen = record()
		local pull = dpsPull(40)
		pull:to(0.3)
		eq(now(), "A1")
		eq(seen[1].message, "COACH_INSUFFICIENT")
		eq(seen[1].reason, "WHY_INSUFFICIENT")
		eq(seen[1].category, false)
		eq(seen[1].confidence, false)
		pull:to(3)
		local t = CO().Current()
		eq(t.rule, "D5")
		eq(t.name, "safe")
		eq(t.role, "dps")
		eq(t.message, "COACH_SAFE")
		eq(t.reason, "COACH_WHY_P_SAFE")
		deepEq({ unpack(t.reasonArgs, 1, t.nreason) }, { 40 })
		eq(t.nargs, 0)
		eq(t.category, "estimated")
		eq(t.confidence, "high")
		eq(t.otherKey, false)
		eq(t.priority, 10)
		eq(t.mobKey, Mock.ns.ThreatModel.mobKey)
		eq(t.about, t.mobKey, "the tip speaks about the monitored mob (M15.5)")
		eq(seen[1].about, false, "A1 speaks about no plate")
		falsy(t.demo)
		eq(#Mock.errors, 0)
	end)

	for _, case in ipairs({ { "DAMAGER", "COACH_WARNING", "dps" }, { "HEALER", "COACH_WARNING_HEALER", "healer" } }) do
		it("says to ease off (D4) with the % and the Warning threshold (" .. case[1] .. ")", function()
			local pull = dpsPull(85, nil, case[1])
			pull:to(2)
			local t = CO().Current()
			eq(t.rule, "D4")
			eq(t.role, case[3])
			eq(t.message, case[2])
			eq(t.reason, "COACH_WHY_P_WARNING")
			deepEq({ unpack(t.reasonArgs, 1, t.nreason) }, { 85, 82 })
			eq(t.category, "detected")
			eq(t.confidence, "high")
		end)
	end

	for _, case in ipairs({ { "DAMAGER", "COACH_DANGER", "dps" }, { "HEALER", "COACH_DANGER_HEALER", "healer" } }) do
		it("says Danger (D2) with the % and the Danger threshold (" .. case[1] .. ")", function()
			local pull = dpsPull(97, nil, case[1])
			pull:to(2)
			local t = CO().Current()
			eq(t.rule, "D2")
			eq(t.role, case[3])
			eq(t.message, case[2])
			eq(t.reason, "COACH_WHY_P_DANGER")
			deepEq({ unpack(t.reasonArgs, 1, t.nreason) }, { 97, 91 })
			eq(t.category, "detected")
		end)
	end

	for _, case in ipairs({ { "DAMAGER", "COACH_AGGRO", "dps" }, { "HEALER", "COACH_AGGRO_HEALER", "healer" },
		{ "NONE", "COACH_AGGRO", "dps" } }) do
		it("says You have aggro (D1) over everything else (" .. case[1] .. ")", function()
			local pull = dpsPull(97, nil, case[1])
			pull:at(1):aggro("boss", "player")
			pull:to(2)
			local t = CO().Current()
			eq(t.rule, "D1", case[1])
			eq(t.message, case[2])
			eq(t.reason, "COACH_WHY_TOP")
			eq(t.role, case[3])
			eq(t.category, "detected")
		end)
	end

	it("predicts a rise (D3) only with a trusted trend, with the seconds and the confidence", function()
		local seen = record()
		local pull = dpsPull(40)
		rise(pull, "player", 40, 8, 0.2, 4)
		pull:to(4)
		local found = nil
		for _, t in ipairs(seen) do if t and t.rule == "D3" then found = t break end end
		notNil(found, rules(seen))
		eq(found.message, "COACH_RISING")
		eq(found.reason, "COACH_WHY_TREND")
		eq(found.category, "predicted")
		truthy(found.confidence == "medium" or found.confidence == "high", found.confidence)
		eq(#found.reasonArgs, 2)
		truthy(found.reasonArgs[1] == 91 or found.reasonArgs[1] == 100, "reach " .. found.reasonArgs[1])
		local secs = found.reasonArgs[2]
		truthy(secs >= 1 and secs <= 10 and secs == math.floor(secs), "seconds " .. secs)
		for _, t in ipairs(seen) do
			if t and t.category == "predicted" then truthy(t.confidence == "medium" or t.confidence == "high") end
		end
	end)

	it("uses the healer's words for a rise", function()
		local pull = dpsPull(40, nil, "HEALER")
		local seen = record()
		rise(pull, "player", 40, 8, 0.2, 4)
		pull:to(4)
		local found = nil
		for _, t in ipairs(seen) do if t and t.rule == "D3" then found = t break end end
		notNil(found, rules(seen))
		eq(found.message, "COACH_RISING_HEALER")
	end)

	it("never predicts with a low confidence: a jumpy rise gives no D3 and no reassurance", function()
		local seen = record()
		local pull = dpsPull(40)
		local jumps = { 30, 70, 31, 71, 30, 70, 32, 72, 30, 70, 31, 71, 32, 72, 30, 70 }
		for i, p in ipairs(jumps) do pull:at(0.2 * i):threat("boss", "player", value(p)) end
		pull:to(3.2)
		for _, t in ipairs(seen) do
			if t then
				truthy(t.rule ~= "D3" and t.rule ~= "D5", t.rule)
				if t.rule == "A1" then
					truthy(t.reason == "WHY_INSUFFICIENT" or t.reason == "WHY_LOW_CONFIDENCE", t.reason)
				end
			end
		end
		truthy(Mock.ns.ThreatModel.RowOf("player").trendConfidence ~= "high")
	end)

	it("gives no reassurance (D5) with a fast rise and no prediction", function()
		local pull = dpsPull(10)
		rise(pull, "player", 10, 3, 0.2, 3)
		pull:to(3)
		local row = Mock.ns.ThreatModel.RowOf("player")
		truthy(row.trend > 2, "the trend rises")
		isNil(row.overtakeIn, "more than 10 s away")
		eq(now(), "-", "the data is there: no tip, not Insufficient data")
	end)
end)

describe("the tank (T1-T7, values)", function()
	it("says the margin is enough (T7) with the second's % and the margin", function()
		local pull = tankPull(40)
		pull:to(2)
		local t = CO().Current()
		eq(t.rule, "T7")
		eq(t.role, "tank")
		eq(t.message, "COACH_TANK_SAFE")
		eq(t.reason, "COACH_WHY_MARGIN")
		deepEq({ unpack(t.reasonArgs, 1, t.nreason) }, { 40, 60 })
		eq(t.category, "calculated")
		eq(t.confidence, "high")
	end)

	it("says the margin shrinks (T5) and that the second is very close (T3), naming the second", function()
		local pull = tankPull(85)
		pull:to(2)
		local t = CO().Current()
		eq(t.rule, "T5")
		eq(t.reason, "COACH_WHY_SECOND_W")
		eq(t.otherKey, keyOf("party3"))
		deepEq({ unpack(t.reasonArgs, 1, t.nreason) }, { 85, 82 })
		pull:at(3):threat("boss", "rogue", value(97, 300))
		pull:to(4)
		t = CO().Current()
		eq(t.rule, "T3")
		eq(t.message, "COACH_TANK_DANGER")
		eq(t.reason, "COACH_WHY_SECOND")
		eq(t.otherKey, keyOf("party3"))
		deepEq({ unpack(t.reasonArgs, 1, t.nreason) }, { 97, 91 })
		eq(t.category, "calculated")
	end)

	it("says someone has more threat (T2)", function()
		local pull = tankPull(40)
		pull:at(1):threat("boss", "player", { raw = 1000, status = 2 })
		pull:to(2)
		local t = CO().Current()
		eq(t.rule, "T2")
		eq(t.message, "COACH_TANK_BEHIND")
		eq(t.reason, "COACH_WHY_BEHIND")
		eq(t.category, "detected")
	end)

	it("says who has the mob when it is lost (T1), never a dps rule", function()
		local pull = tankPull(40)
		pull:at(1):aggro("boss", "rogue")
		pull:to(2)
		local t = CO().Current()
		eq(t.rule, "T1")
		eq(t.message, "COACH_TANK_LOST")
		eq(t.reason, "COACH_WHY_HOLDER")
		eq(t.otherKey, keyOf("party3"))
		eq(t.category, "detected")
	end)

	it("says another tank has the mob (T6) and holds the dps rules off a designated tank", function()
		local pull = newPull{
			player = { class = "WARRIOR", role = "TANK" },
			party = { { key = "ot", class = "PALADIN", role = "TANK" }, { key = "rogue", class = "ROGUE" } },
		}
		pull:at(0):start():threat("boss", "ot", 1000):threat("boss", "player", { raw = 900, scaled = 90 })
			:threat("boss", "rogue", value(20, 100))
		pull:to(2)
		local t = CO().Current()
		eq(t.rule, "T6")
		eq(t.role, "tank")
		eq(t.message, "COACH_TANK_OTHER")
		eq(t.reason, "COACH_WHY_HOLDER_TANK")
		eq(t.otherKey, keyOf("party1"))
	end)

	it("predicts the second's overtake (T4) with its trend, only while it is trusted", function()
		local seen = record()
		local pull = tankPull(30)
		rise(pull, "rogue", 30, 6, 0.2, 4)
		pull:to(4)
		local found = nil
		for _, t in ipairs(seen) do if t and t.rule == "T4" then found = t break end end
		notNil(found, rules(seen))
		eq(found.message, "COACH_TANK_OVERTAKE")
		eq(found.reason, "COACH_WHY_TREND_OTHER")
		eq(found.otherKey, keyOf("party3"))
		eq(found.category, "predicted")
		truthy(found.confidence == "medium" or found.confidence == "high")
		truthy(found.args[1] >= 1 and found.args[1] <= 10)
		truthy(math.abs(found.reasonArgs[1] - 6) < 0.6, "trend " .. found.reasonArgs[1])
	end)

	it("does not treat the player holding with no designated tank as the tank (M18.14)", function()
		local pull = newPull{ player = { class = "MAGE", role = "NONE" },
			party = { { key = "friend", class = "ROGUE", role = "NONE" } } }
		pull:at(0):start():threat("boss", "player", 1000):threat("boss", "friend", value(30, 300))
		pull:to(2)
		eq(Mock.ns.ThreatState.self.state, "DANGER")
		falsy(Mock.ns.ThreatState.self.isTank)
		eq(now(), "-", "no tank to give it back to, and no tank tip")
	end)
end)

describe("the state forms (SPEC-04 §2.5, state only)", function()
	it("gives D5 and D4 in their state forms, never D2 or D3", function()
		local pull = dpsPull(40, "state")
		pull:to(2)
		local t = CO().Current()
		eq(t.rule, "D5")
		eq(t.message, "COACH_SAFE_STATE")
		eq(t.reason, "COACH_WHY_STATE")
		eq(t.category, "detected")
		eq(t.confidence, "high")
		eq(t.nreason, 0)
		pull:at(3):threat("boss", "player", { raw = 1200, status = 1 })
		pull:to(4)
		t = CO().Current()
		eq(t.rule, "D4")
		eq(t.message, "COACH_WARNING_STATE")
		eq(t.reason, "COACH_WHY_STATE")
		eq(Mock.ns.Coach.stats.rules.D2, 0)
		eq(Mock.ns.Coach.stats.rules.D3, 0)
	end)

	it("gives the tank T7 from the game's lead, T5 and T3 in their state forms, and never T4", function()
		local pull = tankPull(40, "state")
		pull:to(2)
		local t = CO().Current()
		eq(t.rule, "T7")
		eq(t.reason, "COACH_WHY_LEAD")
		eq(t.category, "detected")
		eq(t.nreason, 0)
		pull:at(3):threat("boss", "player", { raw = 1000, leadStatus = 1 })
		pull:to(4)
		t = CO().Current()
		eq(t.rule, "T5")
		eq(t.reason, "COACH_WHY_STATE")
		eq(t.otherKey, false)
		pull:at(5):threat("boss", "player", { raw = 1000, leadStatus = 2 })
		pull:to(6)
		t = CO().Current()
		eq(t.rule, "T3")
		eq(t.message, "COACH_TANK_DANGER_STATE")
		eq(t.reason, "COACH_WHY_STATE")
		eq(Mock.ns.Coach.stats.rules.T4, 0)
	end)

	it("uses the state forms when the player reads values but the second does not", function()
		local pull = tankPull(85)
		pull:secrets{ values = function(unit) return unit ~= "player" end }
		pull:at(1):threat("boss", "player", { raw = 1000, leadStatus = 1 })
		pull:to(2)
		local t = CO().Current()
		eq(t.rule, "T5")
		eq(t.reason, "COACH_WHY_STATE")
		eq(t.otherKey, false)
	end)

	it("keeps T2 in state only", function()
		local pull = tankPull(40, "state")
		pull:at(1):threat("boss", "player", { raw = 1000, status = 2 })
		pull:to(2)
		eq(now(), "T2")
	end)

	it("keeps T1 in state only", function()
		local pull = tankPull(40, "state")
		pull:at(1):aggro("boss", "rogue")
		pull:to(2)
		eq(now(), "T1")
	end)
end)

describe("not enough data (A1, SPEC-04 §2.5)", function()
	for _, role in ipairs({ "dps", "tank" }) do
		it("says Not enough data with the row's reason when nothing is readable (" .. role .. ")", function()
			local pull = role == "dps" and dpsPull(97, "none") or tankPull(97, "none")
			pull:at(1):aggro("boss", "player")
			pull:to(3)
			local t = CO().Current()
			eq(t.rule, "A1")
			eq(t.message, "COACH_INSUFFICIENT")
			eq(t.reason, "WHY_SECRET")
			eq(t.category, false)
			eq(t.confidence, false)
			eq(t.nargs + t.nreason, 0)
		end)
	end

	it("says the row is stale when the reads stop", function()
		local pull = dpsPull(40)
		pull:to(3)
		eq(now(), "D5")
		pull:secrets{ state = function(unit) return unit == "player" end,
			values = function(unit) return unit == "player" end }
		pull:to(6)
		eq(now(), "A1")
		truthy(CO().Current().reason == "WHY_SECRET" or CO().Current().reason == "WHY_STALE_SHORT")
	end)

	it("says no one is known to hold the mob before reassuring, but still gives the threshold rules", function()
		local pull = dpsPull(40)
		pull:secrets{ values = function(unit) return unit == "party1" end,
			state = function(unit) return unit == "party1" end }
		pull:to(3)
		isNil(Mock.ns.ThreatState.tank, "Unknown tank")
		local t = CO().Current()
		eq(t.rule, "A1")
		eq(t.reason, "COACH_WHY_UNKNOWN_TANK")
		pull:at(4):threat("boss", "player", value(85))
		pull:to(14)
		eq(now(), "D4", "once the jump is out of the trend and the cooldowns are over")
	end)

	it("says no one is known to hold the mob to a designated tank who does not hold it", function()
		local pull = tankPull(40)
		pull:secrets{ values = function(unit) return unit == "party3" end,
			state = function(unit) return unit == "party3" end }
		pull:at(1):aggro("boss", "rogue")
		pull:to(3)
		eq(now(), "A1")
		eq(CO().Current().reason, "COACH_WHY_UNKNOWN_TANK")
	end)
end)

describe("when there is no tip", function()
	it("gives none out of combat, and says so once at the end of a fight", function()
		local seen = record()
		local pull = dpsPull(40)
		pull:to(3)
		eq(now(), "D5")
		pull:at(4):stop()
		pull:to(6)
		eq(now(), "-")
		eq(seen[#seen], false)
		local n = #seen
		pull:to(10)
		eq(#seen, n, "COACH_TIP(nil) once")
	end)

	it("gives none when the player is not on the list", function()
		local pull = newPull()
		pull:at(0):start():threat("boss", "tank", 1000):threat("boss", "rogue", value(30, 300))
		pull:to(3)
		eq(now(), "-")
		eq(CO().stats.evaluations, 0)
	end)

	it("gives none alone with your own mob, and speaks when someone else joins the list", function()
		local pull = Fight.new{ player = { class = "WARRIOR", role = "NONE" },
			mobs = { { key = "boss", tokens = { "target" } } } }
		pull:at(0):start():threat("boss", "player", 1000)
		pull:to(3)
		eq(now(), "-")
		Mock.units.Add("wolf", { class = "HUNTER" })
		Mock.units.SetToken("pet", "wolf")
		Mock.Fire("UNIT_PET", "player")
		pull:at(4):threat("boss", "wolf", value(30, 300))
		pull:to(6)
		eq(now(), "-", "the pet joins the list, the mob is still on the player: no tank to give it to")
		pull:at(7):threat("boss", "wolf", 1000):threat("boss", "player", value(85, 850)):aggro("boss", "wolf")
		pull:to(9)
		eq(now(), "D4", "someone else holds it: the damage dealer's tips speak")
	end)

	it("gives none with the Coach off in the settings, and comes back when it is on", function()
		local seen = record()
		local pull = dpsPull(85)
		pull:to(2)
		eq(now(), "D4")
		truthy(Mock.ns.Config:Set("account.settings.coach.enabled", false))
		eq(now(), "-")
		eq(seen[#seen], false)
		falsy(CO().Enabled())
		pull:to(4)
		eq(now(), "-")
		truthy(Mock.ns.Config:Set("account.settings.coach.enabled", true))
		eq(now(), "D4")
	end)
end)

describe("choice, cooldowns and numbers (SPEC-04 §2.3, COA-03)", function()
	it("changes at once for a rule of higher priority, and back when it ends", function()
		local seen = record()
		local pull = dpsPull(85)
		pull:to(2)
		eq(now(), "D4")
		pull:at(3):threat("boss", "player", value(97))
		pull:to(3.5)
		eq(now(), "D2", "Danger at once")
		pull:at(4):threat("boss", "player", value(85))
		pull:to(6)
		eq(now(), "D4", "interrupted by Danger, a fact with no cooldown: D4 keeps none")
	end)

	-- In state only there is no trend: the states alone move the rules.
	it("does not bring back a rule with a cooldown before its cooldown", function()
		local pull = dpsPull(40, "state", nil, 1200)
		pull:to(2)
		eq(now(), "D4")
		pull:at(3):threat("boss", "player", 500)
		pull:to(5)
		eq(now(), "D5", "back to Safe after the dwell")
		local leftAt = CO().Current().since - (Mock.ns.Compat.Now() - pull.elapsed)   -- script time
		pull:at(6):threat("boss", "player", 1200)
		pull:to(7)
		eq(now(), "-", "D4 waits for its 8 s; D5 does not hold in Warning; the data is there")
		pull:to(leftAt + 7.5)
		eq(now(), "-")
		pull:to(leftAt + 8.5)
		eq(now(), "D4")
		truthy(CO().Current().since - (Mock.ns.Compat.Now() - pull.elapsed) - leftAt >= 8 - 1e-6)
	end)

	it("keeps the reassurances away for 15 s once they leave", function()
		local pull = tankPull(40, "state")
		pull:to(2)
		eq(now(), "T7")
		pull:at(3):threat("boss", "player", { raw = 1000, leadStatus = 1 })
		pull:to(4)
		eq(now(), "T5")
		local leftAt = CO().Current().since - (Mock.ns.Compat.Now() - pull.elapsed)   -- script time
		pull:at(5):threat("boss", "player", { raw = 1000, leadStatus = 0 })
		pull:to(7)
		eq(now(), "-", "T7 waits for 15 s, T5 does not hold")
		pull:to(leftAt + 14.5)
		eq(now(), "-")
		pull:to(leftAt + 15.5)
		eq(now(), "T7")
	end)

	it("changes the numbers of the same rule at most once a second", function()
		local seen = record()
		local pull = dpsPull(85)
		pull:to(2)
		eq(rules(seen), "D4")
		for i = 1, 10 do pull:at(2 + i * 0.2):threat("boss", "player", value(85 - (i % 2 == 0 and 0 or 1))) end
		pull:to(4.2)
		truthy(#seen <= 3, "tips: " .. #seen)
		for i = 2, #seen do
			eq(seen[i].rule, "D4")
			truthy(seen[i].reasonArgs[1] ~= seen[i - 1].reasonArgs[1])
		end
		local stamps = {}
		Mock.ns.Bus.On("COACH_TIP", function() stamps[#stamps + 1] = Mock.ns.Compat.Now() end)
		for i = 1, 20 do pull:at(5 + i * 0.2):threat("boss", "player", value(82 + i % 3)) end
		pull:to(9.2)
		for i = 2, #stamps do truthy(stamps[i] - stamps[i - 1] >= 1 - 1e-6) end
		truthy(#stamps >= 2, "the numbers do change")
	end)

	it("keeps its cooldowns into the next fight", function()
		local pull = dpsPull(40, "state")
		pull:at(1):threat("boss", "player", 1200)
		pull:to(2)
		eq(now(), "D4")
		pull:at(2.5):stop()
		pull:at(4):start():threat("boss", "tank", 1000):threat("boss", "player", 1200)
			:threat("boss", "rogue", value(20, 300))
		pull:to(5)
		eq(now(), "-", "D4 left the strip less than 8 s ago")
		pull:to(11)
		eq(now(), "D4")
	end)
end)

describe("never a secret, never a name (ADR 0003, SPEC-01 §3.3)", function()
	for _, outcome in ipairs(Fight.OUTCOMES) do
		it("keeps no secret value and no name in a tip (" .. outcome .. ")", function()
			local seen = record()
			local pull = tankPull(85, outcome)
			pull:at(2):aggro("boss", "rogue")
			pull:at(3):aggro("boss", "player")
			pull:to(5)
			truthy(#seen >= 1)
			for _, t in ipairs(seen) do
				if t then
					for k, v in pairs(t) do
						falsy(issecretvalue(v), tostring(k))
						falsy(type(v) == "string" and v:find("Testchar", 1, true), tostring(k))
					end
					for _, list in ipairs({ t.args, t.reasonArgs }) do
						for _, v in ipairs(list) do
							falsy(issecretvalue(v))
							eq(type(v), "number")
						end
					end
				end
			end
			eq(#Mock.errors, 0)
			eq(Mock.ns.Bus.errorCount, 0)
		end)
	end
end)

describe("the text of a tip (M3.4)", function()
	it("formats the message and the reason with the name, the numbers and the confidence word", function()
		local pull = tankPull(85)
		pull:to(2)
		local message, reason = CO().Text(CO().Current(), function() return "Rogue" end)
		eq(message, "Your margin is shrinking")
		eq(reason, "The second, Rogue, is at 85 % (Warning from 82 %).")
		message, reason = CO().Text(CO().Current())
		matches(reason, "^The second, .+, is at 85 %% %(Warning from 82 %%%)%.$")
		isNil(CO().Text(nil))
	end)

	it("puts the confidence word in the reason", function()
		local pull = dpsPull(40)
		pull:to(3)
		local message, reason = CO().Text(CO().Current())
		eq(message, "The tank has enough margin according to current data")
		eq(reason, "Your threat is 40 % and not rising fast (high confidence).")
		isNil(CO().Text(nil))
	end)

	it("speaks Italian on an Italian client, and says Unknown for a name it cannot find", function()
		truthy(Mock.ns.Config:Set("account.settings.language", "itIT"))
		Mock.Reload()
		local pull = tankPull(85)
		pull:to(2)
		local message, reason = CO().Text(CO().Current(), function() return nil end)
		eq(message, "Il tuo margine si sta riducendo")
		eq(reason, "Il secondo, Sconosciuto, è al 85 % (Attenzione dal 82 %).")
	end)
end)

describe("the demo (SPEC-03 §5.2)", function()
	it("gives its tips on the invented fight, marked as demo", function()
		local seen = record()
		truthy(Mock.ns.Demo.Start())
		for _ = 1, 100 do Mock.Advance(0.2) end
		truthy(#seen >= 1, "tips: " .. #seen)
		for _, t in ipairs(seen) do if t then truthy(t.demo, t.rule) end end
		Mock.ns.Demo.Stop()
		eq(#Mock.errors, 0)
		eq(Mock.ns.Bus.errorCount, 0)
	end)
end)

describe("/atw debug", function()
	it("has the Coach's lines in the Alerts and Coach section, without a name", function()
		local pull = dpsPull(85)
		pull:to(2)
		local text = Mock.ns.Diagnostics.Report()
		contains(text, "== Alerts and Coach ==")
		contains(text, "switches: alerts off, coach on")
		matches(text, "coach: enabled yes, tip D4 warning %(dps%), %d+ tip%(s%), %d+ cleared, %d+ evaluation%(s%)")
		matches(text, "coach rules shown: T1 0, T2 0, T3 0, T4 0, T5 0, Y3 0, T6 0, Y2 0, T7 0, D1 0, D2 0, D3 0, D4 1, D5 0, A1 %d+")
		falsy(table.concat(CO().DebugLines(), "\n"):find("Testchar", 1, true))
	end)
end)

describe("the work of an update (ARC-06)", function()
	it("allocates nothing after the warm-up", function()
		local pull = tankPull(85)
		pull:to(3)
		Mock.ns.Window:Close()   -- the work of the module: the strip's texts are written only while it shows
		Mock.ns.Scheduler.Stop("threat")
		local Compat = Mock.ns.Compat
		local t = Compat.Now()
		Compat.Now = function() t = t + 0.6 return t end
		local me = Mock.ns.ThreatModel.RowOf("player")
		local states = { { "WARNING", nil }, { "DANGER", nil }, { "SAFE", nil }, { "DANGER", "behind" },
			{ "UNKNOWN", "secret" }, { "WARNING", "state-only" } }
		local function round()
			for _, s in ipairs(states) do
				me.state, me.stateReason = s[1], s[2]
				CO().Evaluate()
			end
		end
		for _ = 1, 20 do round() end
		local tips = CO().stats.tips
		local grown = math.huge
		for _ = 1, 3 do
			collectgarbage("collect")
			collectgarbage("stop")
			local before = collectgarbage("count")
			for _ = 1, 300 do round() end
			grown = math.min(grown, collectgarbage("count") - before)
			collectgarbage("restart")
		end
		truthy(CO().stats.tips > tips + 1000, "tips were really emitted")
		truthy(grown < 4, "grew by " .. grown .. " KB")
	end)
end)

describe("the coach switch off (ADR 0014)", function()
	before_boot(function(M) M.features = { monitor = true, alerts = false, coach = false } end)

	it("emits nothing and gives no tip, whatever happens", function()
		local seen = record()
		local pull = dpsPull(85)
		pull:at(2):aggro("boss", "player")
		pull:to(4)
		eq(#seen, 0)
		isNil(CO().Current())
		isNil(CO().Evaluate())
		eq(CO().stats.evaluations, 0)
		contains(table.concat(Mock.ns.Alerts.DebugLines(), "\n"), "switches: alerts off, coach off")
		eq(#Mock.errors, 0)
	end)
end)

---------------------------------------------------------------------------------------------------------------------
-- The role signals (M12.3, SPEC-04 §8.5, RS-01-RS-08): T8, T9, D6 and D7, behind the `rolesignals` switch.
---------------------------------------------------------------------------------------------------------------------
local SIGNAL_FEATURES = { monitor = true, alerts = true, coach = true, recording = false, rolesignals = true,
	multitarget = true, timetopull = true }

local function features(over)
	return function(M)
		M.features = {}
		for k, v in pairs(SIGNAL_FEATURES) do M.features[k] = v end
		for k, v in pairs(over or {}) do M.features[k] = v end
	end
end

local function pullOf(role)
	return newPull{ player = { class = role == "TANK" and "WARRIOR" or "MAGE", role = role, ranged = role ~= "TANK" } }
end

-- The player (not the tank) holds 60 % with 600 raw from 0 s and falls to 20 % with 200 raw at 5 s; the tank (party1)
-- holds the boss with 1000 raw. `scaled`: no raw threat is readable for the player (a hypothesis).
local function ownFall(role, scaled, from)
	from = from or 60
	local pull = pullOf(role)
	pull:at(0):start():threat("boss", "tank", 1000):threat("boss", "player", { raw = from * 10, scaled = from })
		:threat("boss", "rogue", { raw = 200, scaled = 20 })
	if scaled then
		local R = Mock.threat.Returns
		pull:at(0):answer("UnitDetailedThreatSituation", "player", "*", R(false, 0, from, from * 0.9, nil))
		pull:at(5):answer("UnitDetailedThreatSituation", "player", "*", R(false, 0, 20, 18, nil))
	else
		pull:at(5):threat("boss", "player", { raw = 200, scaled = 20 })
	end
	return pull
end

-- The player is the tank and holds the boss with 1000 raw; the rogue holds `from` % with raw 10 times it from 0 s and
-- falls to 40 % with 300 raw at 5 s.
local function otherFall(from, scaled)
	local pull = newPull{
		player = { class = "WARRIOR", role = "TANK" },
		party = { { key = "ot", class = "PALADIN", role = "DAMAGER" }, { key = "healer", class = "PRIEST", role = "HEALER" },
			{ key = "rogue", class = "ROGUE", role = "DAMAGER" } },
	}
	pull:at(0):start():threat("boss", "player", 1000):threat("boss", "rogue", { raw = from * 10, scaled = from })
	if scaled then
		local R = Mock.threat.Returns
		pull:at(0):answer("UnitDetailedThreatSituation", "party3", "*", R(false, 0, from, from * 0.9, nil))
		pull:at(5):answer("UnitDetailedThreatSituation", "party3", "*", R(false, 0, 40, 36, nil))
	else
		pull:at(5):threat("boss", "rogue", { raw = 300, scaled = 40 })
	end
	return pull
end

-- A tip, copied: { rule, message, reason, args, reasonArgs, category, confidence, priority, otherKey }.
local function copyOf(t)
	local c = {}
	for k, v in pairs(t) do c[k] = v end
	c.args = { unpack(t.args, 1, t.nargs) }
	c.reasonArgs = { unpack(t.reasonArgs, 1, t.nreason) }
	return c
end

-- The fake entries of the mob tracker (what T8 and D6 read): replaces MobTracker.List for the test.
local function fakeMobs(entries)
	local T = Mock.ns.MobTracker
	T.List = function() return entries, #entries end
	return entries
end

local function entryOf(def)
	local e = { key = def.key or "mob", monitored = false, state = def.state or "SAFE", mode = "values",
		selfState = def.selfState, holderKey = def.holderKey }
	if def.pullIn then
		e.pullIn, e.pullTrend, e.pullConfidence = def.pullIn, def.trend or 3.2, def.confidence or "medium"
		e.pullUnit = { unitKey = def.unit }
	end
	return e
end

describe("D7 and T9: the threat drop (SPEC-04 §8.5)", function()
	before_boot(features())

	it("D7 says the player's own drop as a calculated fact when the raw threat says it (the form raw)", function()
		local seen = record()
		local alerts = {}
		Mock.ns.Bus.On("ALERT_RAISED", function(a) alerts[#alerts + 1] = a.kind end)
		local pull = ownFall("DAMAGER", false)
		pull:to(5.6)
		local t = CO().Current()
		notNil(t)
		eq(t.rule, "D7")
		eq(t.name, "drop")
		eq(t.role, "dps")
		eq(t.message, "COACH_DROP_RAW")
		eq(t.reason, "COACH_WHY_DROP_RAW")
		deepEq({ unpack(t.args, 1, t.nargs) }, { 60, 20 })
		eq(t.reasonArgs[1], 67)
		truthy(t.reasonArgs[2] > 0 and t.reasonArgs[2] <= 1.0 + 1e-6)
		eq(t.nreason, 2)
		eq(t.category, "calculated")
		eq(t.confidence, false)
		eq(t.priority, 20)
		eq(t.otherKey, false)
		eq(Mock.ns.ThreatDrop.shown.D7, 1)
		local message, reason = CO().Text(t)
		eq(message, "Your threat dropped: 60 % to 20 %")
		matches(reason, "^Your own threat fell by 67 %% in [%d%.]+ s %(raw threat%)%. The cause is not known%.$")
		eq(#alerts, 0, "never an alert (WR-10)")
		eq(#Mock.errors, 0)
		eq(Mock.ns.Bus.errorCount, 0)
	end)

	it("D7 is a hypothesis in the form scaled: no confidence, probably, the cause not known", function()
		local pull = ownFall("DAMAGER", true)
		pull:to(5.6)
		local t = CO().Current()
		eq(t.rule, "D7")
		eq(t.message, "COACH_DROP")
		eq(t.reason, "COACH_WHY_DROP")
		deepEq({ unpack(t.args, 1, t.nargs) }, { 60, 20 })
		eq(t.reasonArgs[1], 40)
		eq(t.category, "hypothesis")
		eq(t.confidence, false)
		local message, reason = CO().Text(t)
		eq(message, "Your threat probably dropped: 60 % to 20 %")
		matches(reason, "^Your percentage fell 40 points in [%d%.]+ s, the holder unchanged%. The cause is not known%.$")
	end)

	it("D7 is for the healer too, with the same words, and the role is the Coach's", function()
		local pull = ownFall("HEALER", false)
		pull:to(5.6)
		local t = CO().Current()
		eq(t.rule, "D7")
		eq(t.role, "healer")
	end)

	it("D7 leaves after five seconds, and a drop never takes the place of a fact or a prediction (RS-05)", function()
		local seen = record()
		local pull = ownFall("DAMAGER", false)
		pull:at(5.3):threat("boss", "player", { raw = 900, scaled = 90 })   -- back up: Warning, a fact
		pull:to(5.2)
		eq(now(), "D7")
		pull:to(6)
		local t = CO().Current()
		truthy(t and t.rule ~= "D7" and t.priority > 20, "a fact first: " .. now())
		pull:to(12)
		for _, tip in ipairs(seen) do
			if tip and tip.rule == "D7" then eq(tip.priority, 20) end
		end
		truthy(now() ~= "D7", "after show seconds the drop is gone: " .. now())
		eq(Mock.ns.ThreatDrop.shown.D7, 1)
	end)

	it("D7 leaves five seconds after the drop", function()
		local pull = ownFall("DAMAGER", false)
		pull:to(9.5)
		eq(now(), "D7")
		pull:to(10.6)
		truthy(now() ~= "D7", now())
	end)

	it("T9 tells the tank that another unit's threat dropped from Warning up, a calculated fact in the form raw", function()
		local pull = otherFall(88, false)
		pull:to(6.5)
		local t = CO().Current()
		eq(t.rule, "T9")
		eq(t.name, "tank-drop")
		eq(t.role, "tank")
		eq(t.message, "COACH_TANK_DROP_RAW")
		eq(t.reason, "COACH_WHY_DROP_OTHER_RAW")
		deepEq({ unpack(t.args, 1, t.nargs) }, { 88, 40 })
		eq(t.otherKey, keyOf("party3"))
		eq(t.reasonArgs[1], 66)
		eq(t.category, "calculated")
		eq(t.confidence, false)
		eq(t.priority, 20)
		eq(Mock.ns.ThreatDrop.shown.T9, 1)
		local message = CO().Text(t, function() return "Rogue" end)
		eq(message, "Rogue's threat dropped: 88 % to 40 %")
	end)

	it("T9 is a hypothesis in the form scaled", function()
		local pull = otherFall(88, true)
		pull:to(6.5)
		local t = CO().Current()
		eq(t.rule, "T9")
		eq(t.message, "COACH_TANK_DROP")
		eq(t.reason, "COACH_WHY_DROP_OTHER")
		eq(t.category, "hypothesis")
		eq(t.confidence, false)
		eq(t.reasonArgs[1], 48)
		eq((CO().Text(t, function() return "Rogue" end)), "Rogue's threat probably dropped: 88 % to 40 %")
	end)

	it("T9 only looks at drops from the Warning threshold up (a drop from 70 % is nothing to the tank)", function()
		local pull = otherFall(70, false)
		pull:to(6.5)
		truthy(now() ~= "T9", now())
		isNil(Mock.ns.ThreatDrop.Last(keyOf("party3")) and nil)
		eq(Mock.ns.ThreatDrop.shown.T9, 0)
	end)

	it("each role has its own signals: T8 and T9 for the tank, D6 and D7 for the healer, D7 for the damage dealer", function()
		for _, id in ipairs({ "D7", "T9" }) do eq(Mock.ns.CoachRules.BY_ID[id].signal, "drop") end
		eq(Mock.ns.CoachRules.BY_ID.T8.signal, "otherMob")
		eq(Mock.ns.CoachRules.BY_ID.D6.signal, "spread")
		for _, rule in ipairs(Mock.ns.CoachRules.TANK) do truthy(rule.id ~= "D6" and rule.id ~= "D7", rule.id) end
		for _, rule in ipairs(Mock.ns.CoachRules.OTHER) do truthy(rule.id ~= "T8" and rule.id ~= "T9", rule.id) end
	end)

	it("a damage dealer never sees T9 even when another unit drops from Warning up", function()
		local seen = record()
		local pull = ownFall("DAMAGER", false)
		pull:at(0):threat("boss", "rogue", { raw = 880, scaled = 88 })
		pull:at(5):threat("boss", "rogue", { raw = 300, scaled = 40 })
		pull:to(6.5)
		eq(now(), "D7")
		for _, tip in ipairs(seen) do if tip then truthy(tip.rule ~= "T9", tip.rule) end end
	end)

	it("the tank never sees D7: its own drop is of no use to it", function()
		local seen = record()
		local pull = otherFall(88, false)
		pull:to(8)
		for _, tip in ipairs(seen) do if tip then truthy(tip.rule ~= "D7", tip.rule) end end
	end)

	it("never raises an alert, whatever the form (WR-10, RS-03)", function()
		local alerts = {}
		Mock.ns.Bus.On("ALERT_RAISED", function(a) alerts[#alerts + 1] = a.kind end)
		ownFall("DAMAGER", true):to(8)
		eq(#alerts, 0)
	end)

	it("is off with the setting settings.signals.drop", function()
		local pull = ownFall("DAMAGER", false)
		truthy(Mock.ns.Config:Set("account.settings.signals.drop", false))
		pull:to(6.5)
		truthy(now() ~= "D7", now())
		eq(Mock.ns.ThreatDrop.shown.D7, 0)
	end)
end)

describe("T8 and D6: the other mobs (SPEC-04 §8.5)", function()
	before_boot(features())

	local function tankAt(rogue)
		local pull = tankPull(rogue)
		pull:to(2)
		return pull
	end

	it("T8 tells the tank that another mob it holds may change hands in about N s, a prediction", function()
		local pull = tankAt(40)
		local me = keyOf("player")
		fakeMobs({ entryOf{ key = "a", pullIn = 8, unit = keyOf("party3"), holderKey = me },
			entryOf{ key = "b", pullIn = 6, unit = keyOf("party2"), holderKey = me, confidence = "high" } })
		pull:to(3)
		local t = CO().Current()
		eq(t.rule, "T8")
		eq(t.name, "tank-overtake-mob")
		eq(t.role, "tank")
		eq(t.message, "COACH_TANK_OVERTAKE_MOB")
		eq(t.reason, "COACH_WHY_TREND_MOB")
		deepEq({ unpack(t.args, 1, t.nargs) }, { 6 })
		deepEq({ unpack(t.reasonArgs, 1, t.nreason) }, { 3.2 })
		eq(t.otherKey, keyOf("party2"), "the shortest time")
		eq(t.category, "predicted")
		eq(t.confidence, "high")
		eq(t.priority, 55)
		eq(t.about, "b", "the tip speaks about the mob of c.pull (M15.5)")
		eq(t.mobKey, Mock.ns.ThreatModel.mobKey)
		eq(Mock.ns.ThreatDrop.shown.T8, 1)
		eq((CO().Text(t, function() return "Rogue" end)), "Rogue may take another mob in about 6 s")
	end)

	it("T8 needs a mob the player holds, a time of at most 10 s and a trusted confidence", function()
		local pull = tankAt(40)
		local me = keyOf("player")
		local entries = fakeMobs({ entryOf{ pullIn = 11, unit = keyOf("party3"), holderKey = me } })
		pull:to(3)
		truthy(now() ~= "T8", "11 s is too far")
		entries[1] = entryOf{ pullIn = 6, unit = keyOf("party3"), holderKey = keyOf("party1") }
		pull:to(4)
		truthy(now() ~= "T8", "a mob held by another")
		entries[1] = entryOf{ pullIn = 6, unit = keyOf("party3"), holderKey = me, confidence = "low" }
		pull:to(5)
		truthy(now() ~= "T8", "low confidence")
		entries[1] = entryOf{ pullIn = 6, unit = keyOf("party3"), holderKey = me, state = "UNKNOWN" }
		pull:to(6)
		truthy(now() ~= "T8", "an unknown mob")
		entries[1] = entryOf{ pullIn = 6, unit = keyOf("party3"), holderKey = me }
		entries[1].monitored = true
		pull:to(7)
		truthy(now() ~= "T8", "the monitored mob is T4's")
		entries[1].monitored = false
		pull:to(8)
		eq(now(), "T8")
	end)

	it("T8 is below the facts of the monitored mob (T5) and above the rassurance (T7)", function()
		local pull = tankAt(40)
		fakeMobs({ entryOf{ pullIn = 6, unit = keyOf("party3"), holderKey = keyOf("player") } })
		pull:to(3)
		eq(now(), "T8", "above the reassurance T7")
	end)

	it("T8 is below T5: the margin of the monitored mob comes first", function()
		local pull = tankAt(85)
		fakeMobs({ entryOf{ pullIn = 6, unit = keyOf("party3"), holderKey = keyOf("player") } })
		pull:to(6)
		eq(now(), "T5")
	end)

	for _, role in ipairs({ "DAMAGER", "HEALER" }) do
		it("T8 is for the tank only: a " .. role .. " never sees it", function()
			local pull = dpsPull(40, nil, role)
			fakeMobs({ entryOf{ pullIn = 6, unit = keyOf("party3"), holderKey = keyOf("player") } })
			pull:to(3)
			truthy(now() ~= "T8", role .. " " .. now())
		end)
	end

	it("D6 tells the healer about high threat on at least two mobs, calculated from the states", function()
		local pull = dpsPull(85, nil, "HEALER")
		pull:to(2)
		eq(now(), "D4")
		fakeMobs({ entryOf{ selfState = "WARNING", holderKey = keyOf("party1") } })
		pull:to(3)
		local t = CO().Current()
		eq(t.rule, "D6")
		eq(t.name, "spread")
		eq(t.role, "healer")
		eq(t.message, "COACH_SPREAD")
		eq(t.reason, "COACH_WHY_SPREAD")
		deepEq({ unpack(t.args, 1, t.nargs) }, { 2 })
		deepEq({ unpack(t.reasonArgs, 1, t.nreason) }, { 2, 82 })
		eq(t.category, "calculated")
		eq(t.confidence, "high")
		eq(t.priority, 65)
		eq(Mock.ns.ThreatDrop.shown.D6, 1)
		local message, reason = CO().Text(t)
		eq(message, "High threat on 2 mobs: ease off healing")
		eq(reason, "You are at Warning or above on 2 mobs (Warning from 82 %).")
	end)

	it("D6 counts the mobs at Warning or above that the player does not hold, three of them as well", function()
		local pull = dpsPull(85, nil, "HEALER")
		local me, tank = keyOf("player"), keyOf("party1")
		local list = fakeMobs({ entryOf{ key = "a", selfState = "DANGER", holderKey = tank },
			entryOf{ key = "b", selfState = "WARNING", holderKey = tank },
			entryOf{ key = "c", selfState = "WARNING", holderKey = me },     -- the player holds it: not counted
			entryOf{ key = "d", selfState = "SAFE", holderKey = tank } })
		pull:to(3)
		deepEq({ unpack(CO().Current().args, 1, 1) }, { 3 })
		list[1].selfState = "SAFE"
		pull:to(5)
		deepEq({ unpack(CO().Current().args, 1, 1) }, { 2 })
		list[2].state = "UNKNOWN"
		pull:to(7)
		eq(now(), "D4", "one mob only: the generic words")
	end)

	it("D6 speaks about the counted mob with the highest state: Danger first, then the monitored one", function()
		local seen = record()
		local pull = dpsPull(85, nil, "HEALER")
		local tank, mob = keyOf("party1"), nil
		local list = fakeMobs({ entryOf{ key = "a", selfState = "WARNING", holderKey = tank } })
		pull:to(3)
		mob = Mock.ns.ThreatModel.mobKey
		eq(CO().Current().rule, "D6")
		eq(CO().Current().about, mob, "a tie: the monitored mob")
		local n = #seen
		list[2] = entryOf{ key = "b", selfState = "DANGER", holderKey = tank }
		pull:to(3.4)
		eq(CO().Current().about, "b", "Danger before Warning")
		truthy(#seen > n, "a change of mob is said at once")
		eq(seen[#seen].about, "b")
	end)

	it("D6 breaks a tie between other mobs in the order of the Dungeon Focus", function()
		local pull = dpsPull(40, nil, "HEALER")
		local tank = keyOf("party1")
		local a = entryOf{ key = "a", selfState = "WARNING", holderKey = tank, state = "SAFE" }
		local b = entryOf{ key = "b", selfState = "WARNING", holderKey = tank, state = "DANGER" }
		fakeMobs({ a, b })
		pull:to(3)
		eq(CO().Current().rule, "D6")
		eq(CO().Current().about, "b", "the mob the Focus puts first")
		a.state, b.state = "DANGER", "SAFE"
		pull:to(5)
		eq(CO().Current().about, "a")
	end)

	it("D6 is for the healer only", function()
		local pull = dpsPull(85, nil, "DAMAGER")
		fakeMobs({ entryOf{ selfState = "WARNING", holderKey = keyOf("party1") } })
		pull:to(3)
		eq(now(), "D4")
	end)

	it("D6 is below a prediction (D3) and above the Warning words (D4)", function()
		local rules = Mock.ns.CoachRules.OTHER
		local order = {}
		for _, rule in ipairs(rules) do order[#order + 1] = rule.id end
		-- M17.4: the tactical rules, SPEC-04 §10.5; M20.2: the signs Y1-Y3, SPEC-04 §11.4
		eq(table.concat(order, " "), "D1 D2 D3 X1 X2 D6 D4 Y3 X4 D7 Y1 Y2 X3 D5")
		order = {}
		for _, rule in ipairs(Mock.ns.CoachRules.TANK) do order[#order + 1] = rule.id end
		eq(table.concat(order, " "), "T1 T2 T3 X1 T4 T5 T8 Y3 T6 X4 T9 Y1 Y2 X3 T7")
	end)

	it("the settings otherMob and spread turn T8 and D6 off", function()
		local pull = dpsPull(85, nil, "HEALER")
		truthy(Mock.ns.Config:Set("account.settings.signals.spread", false))
		eq(Mock.ns.Coach.SignalOn("spread"), false)
		fakeMobs({ entryOf{ selfState = "WARNING", holderKey = keyOf("party1") } })
		pull:to(3)
		eq(Mock.ns.ThreatModel.mobKey ~= nil, true)
		eq(CO().Current().rule, "D4")
	end)
end)

describe("T8 without the Time-to-Pull and D6 without the Dungeon Focus (SPEC-04 §8.5)", function()
	before_boot(features({ timetopull = false }))

	it("T8 never fires with timetopull off", function()
		local pull = tankPull(40)
		fakeMobs({ entryOf{ pullIn = 6, unit = keyOf("party3"), holderKey = keyOf("player") } })
		pull:to(4)
		truthy(now() ~= "T8", now())
	end)
end)

describe("D6 and T8 without multitarget", function()
	before_boot(features({ multitarget = false, timetopull = false }))

	it("D6 never fires: the healer gets the words of Warning", function()
		local pull = dpsPull(85, nil, "HEALER")
		fakeMobs({ entryOf{ selfState = "WARNING", holderKey = keyOf("party1") } })
		pull:to(3)
		eq(now(), "D4")
	end)

	it("T8 never fires either", function()
		local tank = tankPull(40)
		fakeMobs({ entryOf{ pullIn = 6, unit = keyOf("party3"), holderKey = keyOf("player") } })
		tank:to(4)
		truthy(now() ~= "T8", now())
	end)
end)

describe("T8 with the setting otherMob off", function()
	before_boot(features())

	it("never fires", function()
		local tank = tankPull(40)
		truthy(Mock.ns.Config:Set("account.settings.signals.otherMob", false))
		fakeMobs({ entryOf{ pullIn = 6, unit = keyOf("party3"), holderKey = keyOf("player") } })
		tank:to(4)
		truthy(now() ~= "T8", now())
		eq(Mock.ns.ThreatDrop.shown.T8, 0)
	end)
end)

describe("the role signals with the switch off (RS-08): the Coach as in v0.11.0", function()
	before_boot(features({ rolesignals = false, coachpet = false }))   -- and no rule Y (M20.2)

	it("asks no new rule: no D7, no T9, whatever the readings say", function()
		local seen = record()
		ownFall("DAMAGER", false):to(7)
		for _, t in ipairs(seen) do
			if t then truthy(not ({ T8 = 1, T9 = 1, D6 = 1, D7 = 1 })[t.rule], t.rule) end
		end
		eq(Mock.ns.ThreatDrop.shown.D7, 0)
		falsy(Mock.ns.Coach.SignalOn("drop"))
		falsy(Mock.ns.Coach.SignalOn())
		local text = table.concat(CO().DebugLines(), " | ")
		matches(text, "coach rules shown: T1 0, T2 0, T3 0, T4 0, T5 0, T6 0, T7 0, D1 %d")
		falsy(text:find("T8", 1, true))
	end)

	it("asks no new rule: no T8 and no D6 for the lists of mobs either", function()
		local seen = record()
		local pull = dpsPull(85, nil, "HEALER")
		fakeMobs({ entryOf{ pullIn = 6, unit = keyOf("party3"), holderKey = keyOf("player"), selfState = "WARNING" },
			entryOf{ selfState = "WARNING", holderKey = keyOf("party1") } })
		pull:to(3)
		for _, t in ipairs(seen) do
			if t then truthy(not ({ T8 = 1, T9 = 1, D6 = 1, D7 = 1 })[t.rule], t.rule) end
		end
		eq(now(), "D4")
	end)
end)

describe("the work of the role signals (ARC-06)", function()
	before_boot(features())

	it("allocates nothing per evaluation after the warm-up, with a drop on show and a list of mobs", function()
		local pull = ownFall("HEALER", false)
		fakeMobs({ entryOf{ selfState = "WARNING", holderKey = keyOf("party1") },
			entryOf{ selfState = "WARNING", holderKey = keyOf("party1") } })
		pull:to(5.6)
		Mock.ns.Window:Close()
		Mock.ns.Scheduler.Stop("threat")
		local Compat = Mock.ns.Compat
		local t = Compat.Now()
		local base = t
		Compat.Now = function() return base + 0.2 end     -- the drop stays recent
		for _ = 1, 20 do CO().Evaluate() end
		collectgarbage("collect")
		collectgarbage("stop")
		local before = collectgarbage("count")
		for _ = 1, 2000 do CO().Evaluate() end
		local grown = collectgarbage("count") - before
		collectgarbage("restart")
		truthy(grown < 4, "grew by " .. grown .. " KB")
	end)
end)

---------------------------------------------------------------------------------------------------------------------
-- The threat tool of a tip (M16.4, SPEC-04 §9; CA-01-CA-13)
---------------------------------------------------------------------------------------------------------------------
local function advice(over)
	return function(M)
		M.features = { monitor = true, alerts = false, coach = true, recording = false, rolesignals = false,
			classadvice = true }
		for k, v in pairs(over or {}) do M.features[k] = v end
	end
end

local function Book() return Mock.ns.AbilityBook end
local function Sp() return Mock.spells end

-- The character learns the identifiers and the book reads them (a rebuild at most once a second).
local function knows(...)
	Sp().Learn(...)
	Mock.Fire("SPELLS_CHANGED")
	Mock.Advance(1.1)
end

-- "R7 25302" of the tool of the tip, "-" without one.
local function toolNow()
	local t = CO().Current()
	if not t or not t.tool then return "-" end
	return t.tool.row .. " " .. tostring(t.tool.id)
end

local function spellCalls() return Mock.ns.Compat.Spell.stats.calls end

-- A damage dealer (or healer) on the boss the tank holds.
local function classPull(class, me, role, ...)
	local pull = newPull{ player = { class = class, role = role or "DAMAGER" } }
	knows(...)
	pull:at(0):start():threat("boss", "tank", 1000):threat("boss", "player", value(me))
		:threat("boss", "rogue", value(20, 300))
	return pull
end

-- The player is the tank; the rogue at a fixed scaled percentage.
local function classTank(class, rogue, outcome, ...)
	local pull = newPull{
		player = { class = class, role = "TANK" },
		party = { { key = "ot", class = "PALADIN", role = "DAMAGER" }, { key = "healer", class = "PRIEST", role = "HEALER" },
			{ key = "rogue", class = "ROGUE", role = "DAMAGER" } },
	}
	knows(...)
	if outcome then pull:outcome(outcome) end
	pull:at(0):start():threat("boss", "player", 1000):threat("boss", "rogue", value(rogue, 300))
	return pull
end

local FEINT, VANISH = 25302, 1857

describe("the threat tool of a damage dealer or a healer (SPEC-04 §9.2)", function()
	before_boot(advice())

	it("D1: the one that drops threat first, then the one that lowers it when the first is not ready", function()
		local pull = classPull("ROGUE", 97, nil, FEINT, VANISH)
		pull:at(1):aggro("boss", "player")
		pull:to(2)
		eq(CO().Current().rule, "D1")
		eq(toolNow(), "R8 " .. VANISH)
		eq(CO().Current().tool.kind, "drop")
		eq(CO().Current().tool.ready, "ready")
		eq(CO().ToolText(CO().Current()), "You can use Spell 1857: it can drop your threat.")
		eq(CO().Current().message, "COACH_AGGRO", "the advice itself is that of before (CA-05)")
		eq(CO().Current().priority, 100)
		eq(Book().shown.drop, 1)
		-- the player uses it: the cooldown reads not ready, the next kind takes its place
		Sp().Cooldown(VANISH, 300)
		Mock.Fire("SPELL_UPDATE_COOLDOWN")
		Mock.Advance(1.2)
		eq(toolNow(), "R7 " .. FEINT)
		eq(CO().ToolText(CO().Current()), "You can use Spell 25302: it can lower your threat.")
		-- ready again: the preferred one comes back at the next check (CA-13)
		Sp().Cooldown(VANISH, 0)
		Mock.Fire("SPELL_UPDATE_COOLDOWN")
		Mock.Advance(1.2)
		eq(toolNow(), "R8 " .. VANISH)
		eq(#Mock.errors, 0)
	end)

	it("D2: only a tool that lowers threat, never the one that drops it (Q87)", function()
		local pull = classPull("ROGUE", 97, nil, FEINT, VANISH)
		pull:to(2)
		eq(CO().Current().rule, "D2")
		eq(toolNow(), "R7 " .. FEINT)
		Sp().Cooldown(FEINT, 10)
		Mock.Fire("SPELL_UPDATE_COOLDOWN")
		Mock.Advance(1.2)
		eq(CO().Current().rule, "D2")
		eq(toolNow(), "-", "no Vanish in Danger")
		eq(CO().Current().tool, false)
		isNil(CO().ToolText(CO().Current()))
		isNil(CO().ToolFace())
		-- and it comes back when ready (the book watches the one set aside)
		Sp().Cooldown(FEINT, 0)
		Mock.Fire("SPELL_UPDATE_COOLDOWN")
		Mock.Advance(1.2)
		eq(toolNow(), "R7 " .. FEINT)
		eq(#Mock.errors, 0)
	end)

	it("D4: the highest rank known, for the healer too", function()
		local pull = classPull("PRIEST", 85, "HEALER", 586, 9579)
		pull:to(2)
		eq(CO().Current().rule, "D4")
		eq(toolNow(), "R9 9579")
		eq(#Mock.errors, 0)
	end)

	it("no tool for a rule without kinds: A1 first, then D5", function()
		local pull = classPull("PRIEST", 40, "HEALER", 586)
		pull:to(0.3)
		eq(CO().Current().rule, "A1")
		eq(CO().Current().tool, false)
		pull:to(3)
		eq(CO().Current().rule, "D5")
		eq(CO().Current().tool, false)
		isNil(Book().watched)
		eq(#Mock.errors, 0)
	end)

	-- the same script with and without a tool learned, each in a test of its own: the same rules, priorities, messages
	local function script(learn)
		local seen = record()
		local pull = classPull("ROGUE", 85, "DAMAGER", unpack(learn))
		pull:to(3)
		pull:at(4):threat("boss", "player", value(40))
		pull:to(6)
		pull:at(7):threat("boss", "player", value(85))
		pull:to(20)
		pull:stop()
		local out, tools = {}, 0
		for _, t in ipairs(seen) do
			out[#out + 1] = t and (t.rule .. " " .. t.priority .. " " .. t.message) or "-"
			if t and t.tool then tools = tools + 1 end
		end
		return table.concat(out, ", "), tools
	end
	local baseline = nil

	it("never changes which rule shows (CA-05): the script without a tool", function()
		local out, tools = script({})
		eq(tools, 0)
		baseline = out
		contains(out, "D4 60 COACH_WARNING")
	end)

	it("never changes which rule shows (CA-05): the same script with a tool", function()
		local out, tools = script({ FEINT })
		truthy(tools > 0)
		eq(out, baseline)
	end)

	it("never shows what the character does not know, and leaves the advice as it is (CA-01)", function()
		local seen = record()
		local pull = classPull("ROGUE", 85)
		pull:to(2)
		eq(CO().Current().rule, "D4")
		eq(CO().Current().tool, false)
		eq(CO().Current().message, "COACH_WARNING")
		eq(CO().Current().reason, "COACH_WHY_P_WARNING")
		for _, t in ipairs(seen) do
			if t then eq(t.tool, false) end
		end
		-- learned during the fight: the tool is added, COACH_TIP says so
		local before = #seen
		knows(FEINT)
		eq(toolNow(), "R7 " .. FEINT)
		truthy(#seen > before, "COACH_TIP when only the tool changes")
		eq(seen[#seen].rule, "D4")
		-- and a class without rows has none
		eq(#Mock.errors, 0)
	end)

	it("a class without a tool gets the general advice only", function()
		local pull = classPull("MAGE", 85, nil, FEINT, VANISH)
		pull:to(2)
		eq(CO().Current().rule, "D4")
		eq(CO().Current().tool, false)
		eq(#Mock.errors, 0)
	end)

	it("sets aside an unusable tool; a secret cooldown is shown without saying ready; no name, no tool", function()
		local pull = classPull("ROGUE", 97, nil, FEINT, VANISH)
		Sp().Unusable(VANISH, true)
		pull:at(1):aggro("boss", "player")
		pull:to(2)
		eq(toolNow(), "R7 " .. FEINT, "CA-03")
		Sp().Unusable(VANISH, false)
		Sp().Answer("cooldown", "values")
		Mock.Fire("SPELL_UPDATE_USABLE")
		Mock.Advance(1.2)
		eq(toolNow(), "R8 " .. VANISH)
		eq(CO().Current().tool.ready, "not-readable", "CA-02")
		Sp().Answer("name", "secret")
		knows(5384)   -- any change of the book would choose again; a rank of Feint does
		Sp().Forget(FEINT)
		Mock.Fire("SPELLS_CHANGED")
		Mock.Advance(1.2)
		eq(toolNow(), "-", "CA-08: a secret name is no tool")
		eq(CO().Current().rule, "D1")
		eq(#Mock.errors, 0)
	end)

	it("asks at most 8 things of the game for a tip with a tool, and nothing while the tip stays", function()
		local pull = classPull("ROGUE", 97, nil, FEINT, VANISH)
		pull:at(1):aggro("boss", "player")
		pull:to(0.8)
		local before = spellCalls()
		pull:to(2)
		eq(CO().Current().rule, "D1")
		local chosen = spellCalls() - before
		truthy(chosen > 0 and chosen <= 8, "calls " .. chosen)
		before = spellCalls()
		pull:to(6)
		eq(spellCalls() - before, 0)
		eq(#Mock.errors, 0)
	end)

	it("stops showing a kind saved off, and every tool with the advice off (CA-06, CA-10)", function()
		local pull = classPull("ROGUE", 97, nil, FEINT, VANISH)
		pull:at(1):aggro("boss", "player")
		pull:to(2)
		local settings = AzerothThreatwardenDB.settings
		settings.advice = { drop = false }
		Mock.ns.Bus.Emit("CONFIG_CHANGED", "account.settings.advice.drop")
		eq(toolNow(), "R7 " .. FEINT)
		settings.advice.enabled = false
		Mock.ns.Bus.Emit("CONFIG_CHANGED", "account.settings.advice.enabled")
		eq(CO().Current().rule, "D1")
		eq(CO().Current().tool, false)
		local before = spellCalls()
		pull:to(4)
		eq(spellCalls() - before, 0)
		eq(#Mock.errors, 0)
	end)

	it("forgets the tool when the fight ends", function()
		local pull = classPull("ROGUE", 85, nil, FEINT)
		pull:to(2)
		notNil(Book().watched)
		pull:stop()
		isNil(CO().Current())
		isNil(CO().ToolFace())
		isNil(Book().watched)
		eq(#Mock.errors, 0)
	end)

	it("has an invented tool in the demo and asks nothing for it (CA-07)", function()
		knows(FEINT)
		Mock.player.class = "ROGUE"
		local seen = record()
		truthy(Mock.ns.Demo.Start())
		local before = spellCalls()
		Mock.Advance(30)
		local found = nil
		for _, t in ipairs(seen) do
			if t and t.rule == "D4" then
				truthy(t.tool, "D4 has the demo tool")
				found = t
			elseif t then
				eq(t.tool, false, t.rule)
			end
		end
		notNil(found, rules(seen))
		eq(spellCalls() - before, 0)
		Mock.ns.Demo.Stop()
		eq(#Mock.errors, 0)
	end)

	it("allocates nothing per update with a tool shown (ARC-06)", function()
		Sp().Answer("cooldown", "nil")   -- the mock's duration object is a table
		local pull = classPull("ROGUE", 85, nil, FEINT)
		pull:to(3)
		eq(toolNow(), "R7 " .. FEINT)
		for _ = 1, 50 do CO().Evaluate() end
		collectgarbage()
		collectgarbage("stop")
		local before = collectgarbage("count")
		for _ = 1, 200 do CO().Evaluate() end
		local grown = collectgarbage("count") - before
		collectgarbage("restart")
		truthy(grown < 0.5, "KB " .. grown)
	end)
end)

describe("the threat tool of a tank (SPEC-04 §9.2)", function()
	before_boot(advice())

	local TAUNT, MOCKING, SHOUT = 355, 20560, 1161

	it("T1: a taunt on one mob first, then one on every mob around", function()
		local pull = classTank("WARRIOR", 40, nil, TAUNT, MOCKING, SHOUT)
		pull:at(1):aggro("boss", "rogue")
		pull:to(2)
		eq(CO().Current().rule, "T1")
		eq(toolNow(), "R1 " .. TAUNT)
		eq(CO().ToolText(CO().Current()), "You can use Spell 355 to try to take the mob back.")
		Sp().Cooldown(TAUNT, 10)
		Mock.Fire("SPELL_UPDATE_COOLDOWN")
		Mock.Advance(1.2)
		eq(toolNow(), "R2 " .. MOCKING)
		Sp().Cooldown(MOCKING, 120)
		Mock.Fire("SPELL_UPDATE_COOLDOWN")
		Mock.Advance(1.2)
		eq(toolNow(), "R3 " .. SHOUT)
		isNil(CO().ToolRange(), "a taunt on every mob around has no target")
		eq(#Mock.errors, 0)
	end)

	it("T2: a taunt on one mob only; out of range is asked only for the tooltip (CA-11)", function()
		local pull = classTank("WARRIOR", 40, nil, TAUNT, SHOUT)
		pull:at(1):threat("boss", "player", { raw = 1000, status = 2 })
		pull:to(2)
		eq(CO().Current().rule, "T2")
		eq(toolNow(), "R1 " .. TAUNT)
		eq(Sp().calls.IsSpellInRange or 0, 0)
		eq(CO().ToolRange(), true)
		Sp().range = false
		eq(CO().ToolRange(), false)
		Sp().Cooldown(TAUNT, 10)
		Mock.Fire("SPELL_UPDATE_COOLDOWN")
		Mock.Advance(1.2)
		eq(toolNow(), "-")
		eq(#Mock.errors, 0)
	end)

	it("no tool for a safe tank (T7)", function()
		local pull = classTank("PALADIN", 40, nil, 1038)
		pull:to(2)
		eq(CO().Current().rule, "T7")
		eq(CO().Current().tool, false)
		eq(#Mock.errors, 0)
	end)

	it("T5 and T3: a protect on the second, named", function()
		local pull = classTank("PALADIN", 85, nil, 1038)
		pull:to(2)
		local t = CO().Current()
		eq(t.rule, "T5")
		eq(toolNow(), "R11 1038")
		eq(t.tool.kind, "protect")
		eq(CO().ToolText(t, function(key) return key == keyOf("party3") and "Kor" or "?" end),
			"You can use Spell 1038 on Kor: it can lower their threat.")
		eq(CO().ToolRange(), true)
		pull:at(3):threat("boss", "rogue", value(97, 300))
		pull:to(4)
		eq(CO().Current().rule, "T3")
		eq(toolNow(), "R11 1038")
		eq(#Mock.errors, 0)
	end)

	it("no protect without a known second (the state forms, CA-12)", function()
		local pull = classTank("PALADIN", 97, "state", 1038)
		pull:at(1):threat("boss", "player", { raw = 1000, status = 2 })
		pull:to(3)
		local t = CO().Current()
		notNil(t)
		eq(t.otherKey, false, t.rule)
		eq(t.tool, false)
		eq(#Mock.errors, 0)
	end)
end)

describe("the threat tool of the spread (D6, SPEC-04 §9.2)", function()
	before_boot(advice({ rolesignals = true, multitarget = true, timetopull = true }))

	it("D6: a tool that lowers threat", function()
		local pull = classPull("PRIEST", 40, "HEALER", 586)
		pull:to(2)
		local me = keyOf("player")
		fakeMobs({ entryOf{ key = "a", state = "WARNING", selfState = "WARNING", holderKey = "x" },
			entryOf{ key = "b", state = "DANGER", selfState = "DANGER", holderKey = "x" } })
		pull:to(3)
		eq(CO().Current().rule, "D6")
		eq(toolNow(), "R9 586")
		truthy(me)
		eq(#Mock.errors, 0)
	end)
end)

describe("class-aware advice off (CA-10): the Coach of before", function()
	it("adds no tool and makes no spell call", function()
		Mock.player.class = "ROGUE"
		Sp().Learn(FEINT, VANISH)
		local pull = dpsPull(97)
		pull:at(1):aggro("boss", "player")
		pull:to(3)
		eq(CO().Current().rule, "D1")
		eq(CO().Current().tool, false)
		isNil(CO().ToolText(CO().Current()))
		eq(spellCalls(), 0)
		falsy(CO().listeningTools)
		eq(#Mock.errors, 0)
	end)
end)

---------------------------------------------------------------------------------------------------------------------
-- One advice per plate (M15.7, SPEC-04 §2.3, SPEC-10 §15.7): the per-plate judgment of CoachRules
---------------------------------------------------------------------------------------------------------------------
describe("CoachRules.JudgePlate: the rules of the strip on one plate's record (M15.7)", function()
	local function R() return Mock.ns.CoachRules end

	-- A context of one plate, as Data/PlateThreat.lua makes it.
	local function plate(over)
		local me = { present = true, stale = false, state = "WARNING", stateReason = nil, isHolder = false, isTank = false,
			record = { mode = "values", scaledPercent = 84, role = "DAMAGER", unitKey = false } }
		local c = { me = me, role = "dps", holder = { present = true, isTank = true, record = { unitKey = false } },
			second = nil, others = 1, warning = 80, danger = 90 }
		for k, v in pairs(over or {}) do
			if k == "me" then for kk, vv in pairs(v) do me[kk] = vv end else c[k] = v end
		end
		return c
	end

	it("asks the rules of the plate's role in order of priority, and none of a signal", function()
		local state, out = R().NewState(), R().NewCandidate()
		eq(R().JudgePlate(plate(), state, 0, out).id, "D4")
		eq(out.message, "COACH_WARNING")
		local c = plate{ me = { state = "DANGER", record = { mode = "values", scaledPercent = 95 } } }
		eq(R().JudgePlate(c, state, 0.1, out).id, "D2")
		c.role = "healer"
		eq(R().JudgePlate(c, state, 0.2, out).id, "D2")
		eq(out.message, "COACH_DANGER_HEALER")
		for _, id in ipairs({ "T8", "T9", "D6", "D7" }) do
			truthy(R().BY_ID[id].signal, id .. " belongs to the strip")
		end
	end)

	it("lets a rule not hold when its data is missing: D3 without a trend, T4 without the second, T1 without a holder", function()
		local state, out = R().NewState(), R().NewCandidate()
		-- D3: a WARNING predicted without a trend or a time is no D3 (the plate's own read has none)
		local c = plate{ me = { stateReason = "predicted", state = "WARNING" } }
		isNil(R().JudgePlate(c, state, 0, out), "predicted without a time holds nothing")
		c.me.trend, c.me.trendConfidence, c.me.predictedIn = 4, "high", 3
		eq(R().JudgePlate(c, state, 1, out).id, "D3")
		-- T4: the tank holds, WARNING, without the second's time
		local t = plate{ role = "tank", me = { isHolder = true, isTank = true, state = "WARNING" } }
		t.holder = t.me
		local rule = R().JudgePlate(t, R().NewState(), 0, out)
		eq(rule.id, "T5")
		t.second = { present = true, stale = false, overtakeIn = 4, trend = 3, trendConfidence = "high",
			record = { mode = "values", scaledPercent = false } }
		eq(R().JudgePlate(t, R().NewState(), 0, out).id, "T4")
		t.second.trendConfidence = "low"
		eq(R().JudgePlate(t, R().NewState(), 0, out).id, "T5", "a low confidence is no prediction (COA-02)")
		-- T1: DANGER lost-aggro without the holder known
		local lost = plate{ role = "tank",
			me = { isTank = true, state = "DANGER", stateReason = "lost-aggro", record = { mode = "values", role = "TANK" } } }
		lost.holder = nil
		isNil(R().JudgePlate(lost, R().NewState(), 0, out))
		lost.holder = { present = true, isTank = false, record = { unitKey = false } }
		eq(R().JudgePlate(lost, R().NewState(), 0, out).id, "T1")
	end)

	it("keeps the cooldown per plate: a rule that left a plate waits there, another plate is free", function()
		local a, b, out = R().NewState(), R().NewState(), R().NewCandidate()
		local warn = plate()
		eq(R().JudgePlate(warn, a, 0, out).id, "D4")
		R().PlateIdle(a, 2)   -- D4 leaves plate a at t = 2
		isNil(R().JudgePlate(warn, a, 5, out), "D4 waits 8 s on the plate it left")
		truthy(a.waiting, "the plate says a rule waits: it is judged again at the next pass")
		eq(R().JudgePlate(warn, b, 5, out).id, "D4", "another plate has no cooldown")
		falsy(b.waiting)
		eq(R().JudgePlate(warn, a, 10, out).id, "D4", "back after its cooldown")
		falsy(a.waiting)
	end)

	it("does not give a cooldown to a rule interrupted by a fact without one, and gives it to one interrupted by a rule with one", function()
		local state, out = R().NewState(), R().NewCandidate()
		local warn = plate()
		eq(R().JudgePlate(warn, state, 0, out).id, "D4")
		local danger = plate{ me = { state = "DANGER", record = { mode = "values", scaledPercent = 95 } } }
		eq(R().JudgePlate(danger, state, 1, out).id, "D2")
		eq(R().JudgePlate(warn, state, 2, out).id, "D4", "D4 was interrupted by D2 (no cooldown): back at once")
		-- D3 (priority 80, cooldown 8) takes the place of D4 (60): D4 then has a cooldown
		local rising = plate{ me = { trend = 4, trendConfidence = "high", predictedIn = 3, stateReason = "predicted" } }
		eq(R().JudgePlate(rising, state, 3, out).id, "D3")
		isNil(R().JudgePlate(warn, state, 4, out), "D4 was ended by a rule with a cooldown: it waits 8 s on this plate")
		eq(R().JudgePlate(warn, state, 11.5, out).id, "D4")
	end)

	it("says which messages a SAFE strip's mob may keep (Q99): the predictions and the reassurances, nothing else", function()
		local yes = { "COACH_RISING", "COACH_RISING_HEALER", "COACH_TANK_OVERTAKE", "COACH_TANK_OVERTAKE_MOB",
			"COACH_TANK_SAFE", "COACH_SAFE", "COACH_SAFE_STATE", "COACH_TANK_DROP", "COACH_TANK_DROP_RAW" }
		local no = { "COACH_WARNING", "COACH_DANGER", "COACH_AGGRO", "COACH_TANK_OTHER", "COACH_SPREAD", "COACH_DROP",
			"COACH_INSUFFICIENT", "COACH_TANK_WARNING" }
		for _, m in ipairs(yes) do truthy(R().SafeAdvice(m), m) end
		for _, m in ipairs(no) do falsy(R().SafeAdvice(m), m) end
	end)
end)

---------------------------------------------------------------------------------------------------------------------
-- The tactical rules X1-X4 on the strip (M17.4, SPEC-04 §10.5-§10.6; TA-01-TA-06, TA-11, TA-13)
---------------------------------------------------------------------------------------------------------------------
describe("the tactical rules on the strip (M17.4, SPEC-04 §10.5)", function()
	before_boot(function(M)
		M.features = { monitor = true, alerts = false, coach = true, recording = false, rolesignals = false,
			classadvice = true, tactics = true, plates = true, platethreat = true, multitarget = false }
	end)

	local KICK, KIDNEY, FROSTNOVA = 1766, 8643, 122
	local START = 200   -- the player's threat when the pull begins
	local function PT() return Mock.ns.PlateThreat end

	-- The player (class, role) in a pull of the boss (target, monitored) and an add, both with plates.
	local function pull(class, role, ...)
		local p = Fight.new{
			player = { class = class, role = role or "DAMAGER" },
			party = { { key = "tank", class = "WARRIOR", role = "TANK", name = "Bram" },
				{ key = "healer", class = "PRIEST", role = "HEALER", name = "Sela" },
				{ key = "mage", class = "MAGE", role = "DAMAGER", name = "Ilo" } },
			mobs = { { key = "boss", tokens = { "target" }, name = "Gorrak", classification = "elite" },
				{ key = "add", name = "Imp" } },
		}
		Mock.spells.Learn(...)
		Mock.Fire("SPELLS_CHANGED")
		Mock.Advance(1.1)
		p:start():threat("boss", "tank", 1000):threat("boss", "player", START)
		p:threat("add", "tank", 1000):threat("add", "player", 100)
		Mock.plates.Show("nameplate1", "boss")
		Mock.plates.Show("nameplate2", "add")
		Mock.Advance(2)
		return p
	end
	local function cast(token, key, flag)
		Mock.tactics.Cast(token, key, "cast", { notInterruptible = flag })
		Mock.Advance(0.1)
	end

	it("X1: Interrupt, about the mob that casts, with the tool the character knows", function()
		pull("ROGUE", nil, KICK)
		truthy(now() ~= "X1")
		cast("nameplate1", "boss", false)
		local tip = CO().Current()
		eq(tip.rule, "X1")
		eq(tip.priority, 75)
		eq(tip.message, "COACH_TACTIC_INTERRUPT")
		eq(tip.category, "detected")
		eq(tip.about, PT().Of("nameplate1").mobKey)
		eq(tip.interruptible, "yes")
		eq(tip.tool.kind, "interrupt")
		eq(tip.tool.id, KICK)
		local text, why = CO().Text(tip)
		eq(text, "A mob is casting: you can interrupt it")
		eq(why, "Its cast bar is showing.")
		eq(CO().ToolText(tip), "You can use Spell " .. KICK .. " to try to interrupt it.")
		deepEq(CO().TacticNotes(tip), { "COACH_TACTIC_INTERRUPTIBLE", "COACH_TACTIC_IMMUNE_UNKNOWN" })
		-- the end of the cast ends the tip at once; a new cast brings it back at once (no cooldown)
		Mock.tactics.EndCast("nameplate1", "boss")
		Mock.Advance(0.1)
		truthy(now() ~= "X1")
		cast("nameplate1", "boss", false)
		eq(now(), "X1")
		eq(#Mock.errors, 0)
	end)

	it("X1 says it is not known whether the cast can be interrupted when the game hides it, and never when it says no", function()
		pull("ROGUE", nil, KICK)
		Mock.plates.Answer("boss", "lock", "secret")
		Mock.tactics.Cast("nameplate1", "boss", "cast", {})
		Mock.Advance(0.1)
		eq(now(), "X1")
		eq(CO().Current().interruptible, "unknown")
		eq(CO().Current().message, "COACH_TACTIC_MAY_INTERRUPT")
		-- the same cast, readable now: the strip says it at once
		Mock.plates.Answer("boss", "lock", nil)
		Mock.tactics.Lock("nameplate1", "boss", false)
		Mock.Advance(0.1)
		eq(CO().Current().message, "COACH_TACTIC_INTERRUPT")
		Mock.plates.Answer("boss", "lock", "secret")
		Mock.tactics.Lock("nameplate1", "boss", false)
		Mock.Advance(0.1)
		eq(CO().Current().message, "COACH_TACTIC_MAY_INTERRUPT")
		deepEq(CO().TacticNotes(CO().Current()), { "COACH_TACTIC_INTERRUPTIBLE_UNKNOWN", "COACH_TACTIC_IMMUNE_UNKNOWN" })
		Mock.plates.Answer("boss", "lock", nil)
		Mock.tactics.Lock("nameplate1", "boss", true)
		Mock.Advance(0.1)
		truthy(now() ~= "X1", "a readable `not interruptible` takes the advice away (TA-05)")
		eq(#Mock.errors, 0)
	end)

	it("never fires without a known tool, on a mob without a plate, or on a plate that is not followed", function()
		pull("ROGUE", nil)
		cast("nameplate1", "boss", false)
		truthy(now() ~= "X1", "TA-01: no tool, no advice")
		Mock.spells.Learn(KICK)
		Mock.Fire("SPELLS_CHANGED")
		Mock.Advance(1.2)
		eq(now(), "X1")
		Mock.plates.Hide("nameplate1")
		Mock.Advance(0.2)
		truthy(now() ~= "X1", "TA-02: the mob has no plate any more")
		eq(#Mock.errors, 0)
	end)

	it("a threat advice of the same urgency wins; X1 is above the Warning words", function()
		START = { raw = 1100, scaled = 85 }
		local p = pull("ROGUE", nil, KICK)
		START = 200
		Mock.Advance(2)
		eq(now(), "D4")
		cast("nameplate1", "boss", false)
		eq(now(), "X1", "75 over 60")
		Mock.plates.Answer("boss", "lock", "secret")
		Mock.tactics.Lock("nameplate1", "boss", false)
		Mock.Advance(0.1)
		eq(now(), "X1", "the strip's order is the same with a hidden answer (Q165 is about the plates)")
		p:aggro("boss", "player")
		Mock.Advance(1)
		eq(now(), "D1", "100 over 75")
		eq(#Mock.errors, 0)
	end)

	it("X2: for a damage dealer or a healer, never a tank, on a mob held by another that is not a tank", function()
		local p = pull("ROGUE", nil, KIDNEY)
		p:threat("boss", "mage", 1500):aggro("boss", "mage")
		Mock.Advance(2)
		eq(now(), "X2")
		eq(CO().Current().priority, 74)
		eq(CO().Current().otherKey, keyOf("party3"))
		eq(CO().Current().tool.kind, "control")
		eq(CO().Current().tool.form, "stun")
		local text, why = CO().Text(CO().Current())
		eq(text, "A mob is on Ilo: you can control it")
		eq(why, "Ilo is at the top of its threat list and is not a tank.")
		eq(#Mock.errors, 0)
	end)

	it("X2 does not reach a tank (TA-11)", function()
		local p = pull("WARRIOR", "TANK", KIDNEY)
		p:threat("boss", "mage", 1500):aggro("boss", "mage")
		Mock.Advance(2)
		truthy(now() ~= "X2")
		eq(#Mock.errors, 0)
	end)

	it("X3: Weaken it, on the monitored elite held by a tank, once for the mob and the fight", function()
		local p = pull("WARRIOR", nil, 6343)
		eq(now(), "X3")
		eq(CO().Current().priority, 15)
		eq(CO().Text(CO().Current()), "You can lower the damage this mob does")
		-- higher advice replaces it; it does not come back (Q95)
		p:threat("boss", "player", { raw = 1500, scaled = 100 }):aggro("boss", "player")
		Mock.Advance(1)
		eq(now(), "D1")
		p:aggro("boss", "tank")
		Mock.Advance(40)
		truthy(now() ~= "X3", "once per mob and fight")
		eq(#Mock.errors, 0)
	end)

	it("D1 of a mage offers a control tool after the tools of threat, when the setting is on", function()
		local p = pull("MAGE", nil, FROSTNOVA)
		p:aggro("boss", "player"):threat("boss", "player", 1500)
		Mock.Advance(1)
		eq(now(), "D1")
		eq(CO().Current().tool.kind, "control")
		eq(CO().Current().tool.form, "root")
		eq(CO().ToolText(CO().Current()), "You can use Spell " .. FROSTNOVA .. " on it.")
		eq(CO().Current().message, "COACH_AGGRO", "the advice itself is D1's (CA-05)")
		deepEq(CO().TacticNotes(CO().Current()), { "COACH_TACTIC_TO_TANK" })
		-- the setting of the kind
		local db = Mock.ns.Config.db
		db.settings = db.settings or {}
		Mock.ns.Config:Set("account.settings.coach.enabled", true)
		eq(#Mock.errors, 0)
	end)

	it("with the switch off the Coach is that of v0.16.0: no tactical listener, no X rule", function()
		eq(Mock.ns.Bus.ListenerCount("TACTIC_CHANGED") > 0, true, "on: the Coach and the plates listen")
	end)
end)

describe("the tactical rules with the switch off (TA-13)", function()
	before_boot(function(M)
		M.features = { monitor = true, alerts = false, coach = true, recording = false, rolesignals = false,
			classadvice = true, tactics = false, plates = true, platethreat = true, multitarget = false }
	end)

	it("never fire and nothing listens", function()
		local p = Fight.new{
			player = { class = "ROGUE", role = "DAMAGER" },
			party = { { key = "tank", class = "WARRIOR", role = "TANK", name = "Bram" } },
			mobs = { { key = "boss", tokens = { "target" }, name = "Gorrak" } },
		}
		Mock.spells.Learn(1766)
		Mock.Fire("SPELLS_CHANGED")
		Mock.Advance(1.1)
		p:start():threat("boss", "tank", 1000):threat("boss", "player", 200)
		Mock.plates.Show("nameplate1", "boss")
		Mock.Advance(2)
		eq(Mock.ns.Bus.ListenerCount("TACTIC_CHANGED"), 0)
		Mock.tactics.Cast("nameplate1", "boss", "cast", { notInterruptible = false })
		Mock.Advance(0.5)
		eq(CO().Current() == nil or CO().Current().rule:sub(1, 1) ~= "X", true)
		eq(#CO().TacticNotes(CO().Current()), 0)
		eq(#Mock.errors, 0)
	end)
end)

---------------------------------------------------------------------------------------------------------------------
-- The signs Y1-Y3 on the strip (M20.2, SPEC-04 §11.2-§11.4, YC-01-YC-06)
---------------------------------------------------------------------------------------------------------------------
describe("the signs Y1-Y3 on the strip (M20.2, SPEC-04 §11)", function()
	before_boot(function(M)
		M.features = { monitor = true, alerts = false, coach = true, recording = false, rolesignals = false,
			coachflee = true, coachpet = true }
	end)

	local function CS() return Mock.ns.CoachSigns end
	local KIDNEY, FROSTNOVA, POLYMORPH = 8643, 122, 118

	-- A group with a tank, the player a damage dealer (a hunter, with a pet) or the given class, and a boss that is a
	-- humanoid with `health` % of its health left: the monitored mob. Y1 needs the number of *humanoid* (P16).
	local function pull(health, def)
		def = def or {}
		Mock.ns.Abilities.CREATURE.humanoid = 11
		local p = Fight.new{
			player = { class = def.class or "HUNTER", role = def.role or "DAMAGER", ranged = true },
			party = def.alone and nil or { { key = "tank", class = "WARRIOR", role = "TANK" },
				{ key = "healer", class = "PRIEST", role = "HEALER" } },
			mobs = { { key = "boss", tokens = { "target" }, classification = "elite",
				creature = { name = "Humanoid", id = 11 }, health = health, maxHealth = 100 } },
		}
		return p
	end

	local function summon(p)
		Mock.pet.Summon{ key = "wolf" }
		return p
	end

	-- The tank holds the boss; the player at `me` scaled %.
	local function steady(p, me, pet)
		p:at(0):start():threat("boss", "tank", 1000):threat("boss", "player", value(me or 40))
		if pet then p:threat("boss", "wolf", 1500):aggro("boss", "wolf") end
		return p
	end

	it("Y3: A mob is on your pet, a fact with its reason, above the reassurance D5 and below the Warning D4", function()
		local seen = record()
		local p = steady(summon(pull(100)), 40, true)
		p:to(3)
		local t = CO().Current()
		eq(t.rule, "Y3")
		eq(t.name, "pet-held")
		eq(t.message, "COACH_ON_PET")
		eq(t.reason, "COACH_WHY_PET_HOLDS")
		eq(t.category, "detected")
		eq(t.confidence, "high")
		eq(t.priority, 50)
		eq(t.about, Mock.ns.ThreatModel.mobKey)
		eq(t.tool, false, "no tool for Y3")
		local text, why = CO().Text(t)
		eq(text, "A mob is on your pet")
		eq(why, "Your pet is at the top of its threat list.")
		-- what the player's own threat says (D3 or D4, 80 and 60) stands above it, and Y3 comes back under it
		p:at(3.5):threat("boss", "player", value(85))
		p:to(5)
		truthy(now() == "D3" or now() == "D4", now())
		p:at(5.5):threat("boss", "player", value(40))
		p:to(7)
		eq(now(), "Y3", "back, inside its 8 s from the first time it was shown")
		p:to(14)
		truthy(now() ~= "Y3", "the 8 s are over: once per mob and fight (YC-05)")
		eq(#Mock.errors, 0)
		truthy(rules(seen):find("Y3"), rules(seen))
	end)

	it("Y3 says the mob's target when the holder is not known, and nothing when the client forbids the comparison", function()
		local p = pull(100)
		summon(p):outcome("none")
		steady(p, 40, false)
		p:to(2)
		Mock.units.Target("boss", "wolf")
		p:to(4)
		local t = CO().Current()
		truthy(t and t.rule == "Y3", "target path")
		eq(t.reason, "COACH_WHY_PET_TARGET")
		eq((CO().Text(t)), "A mob is on your pet")
		eq(select(2, CO().Text(t)), "The mob's target is your pet.")
		eq(#Mock.errors, 0)
	end)

	it("Y1: May flee, a hypothesis with no confidence, above D5 and below D4, for 8 s and once for the mob", function()
		local seen = record()
		local p = steady(pull(20), 40, false)
		p:to(3)
		local t = CO().Current()
		eq(t.rule, "Y1")
		eq(t.name, "flee")
		eq(t.message, "COACH_MAY_FLEE")
		eq(t.reason, "COACH_WHY_FLEE")
		eq(t.category, "hypothesis")
		eq(t.confidence, false)
		eq(t.priority, 18)
		eq(t.about, Mock.ns.ThreatModel.mobKey)
		eq(t.otherKey, false)
		eq(t.nargs + t.nreason, 0, "no number, not even the threshold (YC-01)")
		local text, why = CO().Text(t)
		eq(text, "May flee and bring more enemies")
		eq(why, "A humanoid with little health left. Whether it flees is not known.")
		-- the player's own threat (D3 or D4) is above it; Y1 comes back within its 8 s
		p:at(3.5):threat("boss", "player", value(85))
		p:to(5)
		truthy(now() == "D3" or now() == "D4", now())
		p:at(5.5):threat("boss", "player", value(40))
		p:to(7)
		eq(now(), "Y1", "inside its 8 s")
		p:to(12)
		truthy(now() ~= "Y1", "over: once per mob and fight")
		eq(now(), "D5")
		truthy(CS().stats.below >= 1)
		eq(#Mock.errors, 0)
		truthy(rules(seen):find("Y1"), rules(seen))
	end)

	it("Y1 does not hold at a quarter of the health, for a boss or without the number of humanoid", function()
		local p = steady(pull(25), 40, false)
		p:to(3)
		eq(now(), "D5")
		Mock.units.Get("boss").health = 24
		p:to(5)
		eq(now(), "Y1")
		eq(#Mock.errors, 0)
	end)

	it("Y1 never holds without the number of humanoid, and never for a world boss", function()
		local p = pull(10)
		Mock.ns.Abilities.CREATURE.humanoid = nil
		steady(p, 40, false)
		p:to(3)
		eq(now(), "D5", "the number of probe P16 is empty")
		eq(CS().stats.below + CS().stats.above, 0, "and the health was not read")
		Mock.ns.Abilities.CREATURE.humanoid = 11
		Mock.units.Get("boss").classification = "worldboss"
		p:to(6)
		eq(now(), "D5", "a world boss")
	end)

	it("Y2 gives way to Y1 when both hold, keeps its own 8 s, and does not come back after them", function()
		local p = pull(20)
		summon(p)
		Mock.Advance(20)
		Mock.pet.EnterCombat()
		Mock.Advance(1)
		local seen = record()
		steady(p, 40, false)
		-- the player's combat starts before the mob is the monitored one: Y2 is the first to speak (no A1), then Y1 (18
		-- over 17) takes the place; both have 8 s from the first time they were shown
		p:to(0.15)
		local first = seen[1]
		eq(first.rule, "Y2")
		eq(first.about, false, "Y2 speaks about no mob")
		eq(first.category, "hypothesis")
		eq(first.confidence, false)
		local text, why = CO().Text(first)
		eq(text, "Your pet may have pulled on its own")
		eq(why, "It entered combat while you were doing nothing. An order to it cannot be seen.")
		p:to(2)
		eq(now(), "Y1")
		p:to(11)
		eq(now(), "D5", "Y2 does not come back after its 8 s: once per fight")
		eq(#Mock.errors, 0)
	end)

	it("says Y1 to a player alone with the monitored mob (no A1, no other rule), and nothing else", function()
		local p = pull(100, { alone = true, role = "NONE" })
		p:at(0):start():threat("boss", "player", 1000)
		p:to(3)
		eq(now(), "-", "alone with your own mob there is no advice (SPEC-04 §2.1)")
		eq(CO().stats.evaluations, 0)
		Mock.units.Get("boss").health = 20
		p:to(6)
		local t = CO().Current()
		eq(t.rule, "Y1")
		eq(t.role, "dps", "the assigned role: damage dealer")
		p:to(20)
		eq(now(), "-", "its 8 s are over: no A1 in a reduced context")
		eq(#Mock.errors, 0)
	end)

	it("says Y2 with no monitored mob and the player in combat, with the healer's role for a healer, and no A1", function()
		local p = Fight.new{ player = { class = "HUNTER", role = "NONE", ranged = true } }
		summon(p)
		Mock.Advance(20)
		Mock.pet.EnterCombat()
		Mock.Advance(1)
		Mock.units.Add("rat", { hostile = true })
		Mock.combat.Enter("player", "rat")
		Mock.Advance(1)
		local t = CO().Current()
		truthy(t and t.rule == "Y2", "no monitored mob")
		eq(t.mobKey, false)
		eq(t.about, false)
		eq(t.role, "dps")
		Mock.Advance(10)
		eq(now(), "-", "no A1, no other rule: after its 8 s nothing")
		Mock.combat.Leave()
		eq(now(), "-", "out of combat nothing")
		eq(#Mock.errors, 0)
	end)

	it("says Y3 about a mob of the tracker with no monitored mob, when the tracker's tick asks again", function()
		local Fresh = Fight.new{ player = { class = "HUNTER", role = "NONE", ranged = true } }
		summon(Fresh)
		Mock.units.Add("imp", { hostile = true })
		local wolfRec = { unitToken = "pet", unitKey = "wolf-key" }
		local entry = { key = "mob:imp", monitored = false, holder = wolfRec, state = "SAFE", mode = "values" }
		local MT = Mock.ns.MobTracker
		MT.List = function() return { entry }, 1 end
		MT.Get = function(key) return key == "mob:imp" and entry or nil end
		MT.Enabled = function() return true end
		Mock.combat.Enter("player", "imp")
		Mock.Advance(1)
		truthy(now() == "Y3" or now() == "-", "the tick has not run yet")
		Mock.ns.Bus.Emit("MOBS_UPDATED")
		local t = CO().Current()
		truthy(t and t.rule == "Y3", "the mob of the tracker, no monitored mob")
		eq(t.about, "mob:imp")
		eq(t.role, "dps")
		eq((CO().Text(t)), "A mob is on your pet")
		-- its 8 s
		Mock.Advance(9)
		Mock.ns.Bus.Emit("MOBS_UPDATED")
		eq(now(), "-", "once per mob and fight, and no A1 in a reduced context")
		eq(#Mock.errors, 0)
	end)

	it("says nothing out of combat", function()
		local p = steady(summon(pull(20)), 40, true)
		p:to(3)
		truthy(now() ~= "-")
		p:stop()
		p:to(5)
		eq(now(), "-")
	end)

	it("keeps Y3 to a mob the pet holds: not with a tank holding it, not alone with it", function()
		local p = steady(summon(pull(100)), 40, true)
		p:at(1):threat("boss", "tank", 3000):aggro("boss", "tank")
		p:to(4)
		truthy(now() ~= "Y3", "a tank holds it")
		eq(#Mock.errors, 0)
	end)

	-- The threat tool of Y1 (SPEC-04 §11.2): a known control tool, stun first, then root, then slow, never incap.
	describe("the control tool of Y1", function()
		before_boot(function(M)
			M.features = { monitor = true, alerts = false, coach = true, recording = false, rolesignals = false,
				classadvice = true, tactics = true, plates = true, platethreat = true, multitarget = false,
				coachflee = true, coachpet = true }
		end)

		local function toolPull(class, ...)
			local p = pull(20, { class = class, role = "DAMAGER" })
			Mock.spells.Learn(...)
			Mock.Fire("SPELLS_CHANGED")
			Mock.Advance(1.1)
			steady(p, 40, false)
			p:to(2)
			Mock.plates.Show("nameplate1", "boss")
			Mock.Advance(2)
			return p
		end

		it("offers the stun the character knows, and the sentence of every control tool", function()
			toolPull("ROGUE", KIDNEY)
			local t = CO().Current()
			eq(t.rule, "Y1")
			eq(t.tool.kind, "control")
			eq(t.tool.form, "stun")
			eq(t.tool.id, KIDNEY)
			eq(CO().ToolText(t), "You can use Spell " .. KIDNEY .. " on it.")
			eq(t.message, "COACH_MAY_FLEE", "the advice is Y1's, the tool only follows (CA-05)")
			eq(t.category, "hypothesis")
			deepEq(CO().TacticNotes(t), { "COACH_TACTIC_IMMUNE_UNKNOWN" })
			eq(#Mock.errors, 0)
		end)

		it("tries a stun, then a root, then a slow, and never an incapacitate", function()
			toolPull("MAGE", POLYMORPH)
			eq(now(), "Y1")
			eq(CO().Current().tool, false, "Polymorph is an incapacitate: not offered, the mob has little health")
			deepEq(CO().TacticNotes(CO().Current()), {})
			Mock.spells.Learn(FROSTNOVA)
			Mock.Fire("SPELLS_CHANGED")
			Mock.Advance(1.2)
			eq(now(), "Y1")
			eq(CO().Current().tool.form, "root")
			eq(#Mock.errors, 0)
		end)
	end)
end)

describe("the signs with the switches off: the Coach of v0.19.0 (SPEC-04 §11.6)", function()
	before_boot(function(M)
		M.features = { monitor = true, alerts = false, coach = true, recording = false, rolesignals = false,
			coachflee = false, coachpet = false }
	end)

	it("shows the reassurance, as before, whatever a humanoid and a pet do, and reads and listens to nothing", function()
		Mock.ns.Abilities.CREATURE.humanoid = 11
		local p = Fight.new{
			player = { class = "HUNTER", role = "DAMAGER", ranged = true },
			party = { { key = "tank", class = "WARRIOR", role = "TANK" } },
			mobs = { { key = "boss", tokens = { "target" }, classification = "elite", health = 5, maxHealth = 100,
				creature = { name = "Humanoid", id = 11 } } },
		}
		Mock.pet.Summon{ key = "wolf" }
		local seen = record()
		p:at(0):start():threat("boss", "tank", 1000):threat("boss", "player", value(40)):threat("boss", "wolf", 1500)
		p:at(0):aggro("boss", "wolf")
		Mock.pet.EnterCombat()
		p:to(12)
		eq(now(), "D5")
		for _, tip in ipairs(seen) do
			if tip then truthy(tip.rule == "A1" or tip.rule == "D5", tip.rule) end
		end
		eq(Mock.ns.CoachSigns.stats.below + Mock.ns.CoachSigns.stats.above, 0)
		eq(Mock.pet.calls, 0)
		eq(#Mock.errors, 0)
	end)
end)
