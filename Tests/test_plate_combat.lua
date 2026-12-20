-- The mob's combat flag on a plate while UNIT_FLAGS does not come, or comes too early (SPEC-10 §15.2, §15.9, §15.12): the
-- tick of Data/PlateThreat.lua asks the registry (Plates.CheckCombat) again, so the badge comes within a tick and goes
-- with the mob's combat; the counts of /atw debug say why a plate shows nothing; a healer's fight, off the mob's list and
-- then on it. No test here relies on UNIT_FLAGS unless it says so.

local TICK = 0.5

local function PT() return Mock.ns.PlateThreat end
local function P() return Mock.ns.Plates end
local function slot(token) return PT().Of(token) end
local function badge(token)
	local f = Mock.ns.PlateFrames.ForUnit(token)
	local t = f and f.threat
	return t ~= nil and t.shown == true and t.badge:IsShown() == true
end
local function fighting(key, on) Mock.units.Get(key).combat = on end
local function has(text, part) truthy(text and text:find(part, 1, true), tostring(text) .. "\n  without: " .. part) end

before_boot(function(M)
	M.features = { plates = true, platethreat = true, multitarget = false, recording = false }
end)

-- A healer in a party: the target is the tank, whose target is the boss; the plates are there before the pull.
local function healer(adds)
	local mobs = { { key = "boss" } }
	for i = 1, adds or 2 do mobs[#mobs + 1] = { key = "add" .. i } end
	local pull = Fight.new{
		player = { class = "PRIEST", role = "HEALER", ranged = true },
		party = { { key = "tank", class = "WARRIOR", role = "TANK" }, { key = "mage", class = "MAGE", role = "DAMAGER" } },
		mobs = mobs,
	}
	pull:target("player", "tank"):target("tank", "boss")
	Mock.plates.Show("nameplate1", "boss")
	for i = 1, adds or 2 do Mock.plates.Show("nameplate" .. (i + 1), "add" .. i) end
	return pull
end

-- The pull: the player and the group in combat, the mobs not yet flagged.
local function engage(pull)
	Mock.combat.Enter("tank", "mage")
	for _, mob in ipairs(pull.mobs) do pull:threat(mob, "tank", 1000):threat(mob, "player", 300) end
	return pull
end

describe("the mob's combat without its event (SPEC-10 §15.9)", function()
	it("a plate there before the pull gets its badge within a tick when no UNIT_FLAGS comes", function()
		local pull = engage(healer())
		eq(P().Entry("nameplate2").combat, false)
		falsy(badge("nameplate2"), "the mob is not in combat yet")
		for _, mob in ipairs(pull.mobs) do fighting(mob, true) end
		Mock.Advance(TICK + 0.01)
		for i = 1, 3 do
			truthy(badge("nameplate" .. i), "plate " .. i)
			eq(P().Entry("nameplate" .. i).combat, true)
		end
		eq(slot("nameplate1").source, "monitor", "the tank's target")
		eq(slot("nameplate2").source, "own")
		eq(PT().stats.entered, 3)
		eq(#Mock.errors, 0)
	end)

	it("so does one whose UNIT_FLAGS came before the flag changed", function()
		local pull = engage(healer())
		for i = 1, 3 do Mock.Fire("UNIT_FLAGS", "nameplate" .. i) end
		for _, mob in ipairs(pull.mobs) do fighting(mob, true) end
		Mock.Advance(TICK + 0.01)
		for i = 1, 3 do truthy(badge("nameplate" .. i), "plate " .. i) end
	end)

	it("a plate that appears in the fight before its mob joins gets it too", function()
		local pull = engage(healer(1))
		fighting("boss", true) fighting("add1", true)
		Mock.Advance(1)
		Mock.units.Add("late", { hostile = true })
		Mock.plates.Show("nameplate9", "late")
		Mock.Advance(1)
		falsy(badge("nameplate9"))
		fighting("late", true)
		pull:threat("late", "tank", 1000):threat("late", "player", 300)
		Mock.Advance(TICK + 0.01)
		truthy(badge("nameplate9"))
	end)

	it("the others who read the flag hear of it: the Bus says flags, and the entry is right", function()
		engage(healer())
		local got = {}
		Mock.ns.Bus.On("PLATE_CHANGED", function(unit, what) got[#got + 1] = unit .. " " .. what end)
		fighting("add1", true)
		Mock.Advance(TICK + 0.01)
		deepEq(got, { "nameplate2 flags" })
		Mock.Advance(3)
		eq(#got, 1, "once for a change")
	end)

	it("a mob that leaves the combat without the event loses its badge within a tick", function()
		local pull = engage(healer())
		for _, mob in ipairs(pull.mobs) do fighting(mob, true) end
		Mock.Advance(1)
		truthy(badge("nameplate2"))
		Mock.threat.Wipe("add1")
		fighting("add1", false)
		Mock.Advance(2 * TICK + 0.01)
		falsy(badge("nameplate2"))
		eq(P().Entry("nameplate2").combat, false, "asked again because the plate shows nothing")
		eq(slot("nameplate2").source, "none")
		eq(PT().stats.left, 1)
		truthy(badge("nameplate3"), "the others stay")
	end)

	it("a secret answer stays unknown, never false: the plate is read", function()
		engage(healer())
		for _, how in ipairs({ "secret", "nil" }) do
			local ask = UnitAffectingCombat
			UnitAffectingCombat = function(unit)
				if unit == "nameplate2" then if how == "secret" then return Mock.Secret("boolean") end error("no answer") end
				return ask(unit)
			end
			Mock.Advance(TICK + 0.01)
			local e = P().Entry("nameplate2")
			isNil(e.combat, how)
			eq(e.combatReason, how == "secret" and "secret" or "error")
			truthy(badge("nameplate2"), how .. ": the own read decides (§15.2)")
			UnitAffectingCombat = ask
			Mock.Advance(TICK + 0.01)
			eq(e.combat, false, how .. ": readable again")
			isNil(e.combatReason)
			falsy(badge("nameplate2"))
		end
		eq(#Mock.errors, 0)
	end)

	it("asks no plate that shows its state in combat, and nothing at all out of combat", function()
		local pull = engage(healer())
		for _, mob in ipairs(pull.mobs) do fighting(mob, true) end
		Mock.Advance(1)
		local asked, ask = 0, UnitAffectingCombat
		UnitAffectingCombat = function(unit)
			if unit:find("^nameplate") then asked = asked + 1 end
			return ask(unit)
		end
		Mock.Advance(3)
		eq(asked, 0)
		pull:stop()
		asked = 0
		Mock.Advance(3)
		eq(asked, 0)
		UnitAffectingCombat = ask
	end)
end)

describe("a healer's fight (SPEC-10 §15.3)", function()
	it("shows nothing off the mob's list (MON-05), and the badge within a tick once on it, whatever the source", function()
		local pull = healer(3)
		Mock.combat.Enter("tank", "mage", unpack(pull.mobs))
		for _, mob in ipairs(pull.mobs) do pull:threat(mob, "tank", 1000) end
		Mock.Advance(2)
		for i = 1, 4 do falsy(badge("nameplate" .. i), "plate " .. i) end
		has(PT().DebugLine(), "no state 4 (mob not in combat 0, player not on its list 4, not read yet 0, no monitor row 0)")
		pull:silent(true)   -- no threat event either
		for _, mob in ipairs(pull.mobs) do pull:threat(mob, "player", 200) end
		Mock.Advance(TICK + 0.01)
		for i = 1, 4 do truthy(badge("nameplate" .. i), "plate " .. i) end
		has(PT().DebugLine(), "no state 0 (")
	end)

	it("a change of the tank's target never takes a badge away, not for a moment", function()
		local pull = engage(healer(2))
		for _, mob in ipairs(pull.mobs) do fighting(mob, true) end
		Mock.Advance(2)
		local lost = {}
		Mock.ns.Bus.On("PLATE_THREAT_CHANGED", function(unit)
			local s = unit and slot(unit)
			if s and (s.state == false or s.state == "UNKNOWN") then lost[#lost + 1] = unit .. " " .. tostring(s.reason) end
		end)
		for k = 1, 12 do
			Mock.units.Target("tank", pull.mobs[k % 3 + 1])
			Mock.Fire("UNIT_TARGET", "target")
			Mock.Advance(k % 2 == 0 and 0.03 or 1.3)
		end
		deepEq(lost, {})
		for i = 1, 3 do truthy(badge("nameplate" .. i), "plate " .. i) end
		eq(#Mock.errors, 0)
	end)
end)

describe("/atw debug says why a plate has no badge (SPEC-10 §15.12)", function()
	it("counts the reasons now and the ticks of the fight, and keeps the last fight", function()
		eq(PT().FightLine(), "plate threat fights: none yet")
		local pull = engage(healer(2))
		fighting("boss", true)
		Mock.Advance(2)
		local line = PT().DebugLine()
		has(line, "no state 2 (mob not in combat 2, player not on its list 0, not read yet 0, no monitor row 0)")
		has(PT().FightLine(), "plate threat this fight: ")
		fighting("add1", true)
		pull:drop("add2", "player")
		fighting("add2", true)
		Mock.Advance(2)
		has(PT().DebugLine(), "no state 1 (mob not in combat 0, player not on its list 1")
		pull:stop()
		Mock.plates.Hide("nameplate1")
		eq(PT().DebugLine(), "plate threat: idle (not in combat)")
		local text = PT().FightLine()
		local ticks, plates, with, off, list = text:match("^plate threat last fight: (%d+) ticks · plates seen (%d+), with a state (%d+), "
			.. "without: mob not in combat (%d+), player not on its list (%d+), not read yet %d+, no monitor row %d+ · ")
		notNil(ticks, text)
		eq(tonumber(plates), 3 * tonumber(ticks))
		truthy(tonumber(with) > 0 and tonumber(off) > 0 and tonumber(list) > 0, text)
		has(text, "combat flag corrected: entered 3, left 0")
		local section = table.concat(P().DebugLines(), "\n")
		has(section, "plate threat last fight: ")
		has(section, "threat badges: on screen 0, appeared 2")
		for _, name in ipairs({ "boss", "add1", "Creature" }) do falsy(text:find(name, 1, true)) end
		-- the next fight starts from nothing
		engage(pull)
		has(PT().FightLine(), "plate threat this fight: 1 ticks")
	end)
end)
