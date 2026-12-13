-- The rest guard (M21.7, SPEC-11 §8, RG-01-RG-05, §13.4; SPEC-09 Q131, Q138): while the player is away from the keyboard or
-- has stood still for 10 s, out of combat, *careful* counts as *may*; *far* and *unknown* stay; never in a resting place
-- unless chosen; the sound every 5 s and its end; one flash, with the cooldown of the alerts; nothing asked while off.

local MODULE = "AzerothThreatwarden_Vigilwarden"
local ITEMS = { { 8149, 5 }, { 17626, 10 }, { 4559, 15 }, { 10645, 20 }, { 13289, 25 }, { 835, 30 }, { 18904, 35 },
	{ 4945, 40 }, { 221316, 45 } }

local function L() return Mock.ns.L end
local function PX() return Mock.ns.Proximity end
local function rest() return Mock.moduleNs[MODULE].rest end
local function panel() return Mock.moduleNs[MODULE].panel end
local function frame() return panel().frame end
local function set(key, value) truthy(Mock.ns.Config:Set("account.settings.vigil." .. key, value), key) end

local function setup(M)
	M.before21 = true
	M.features = { proximity = true, rangebands = true, vigilwarden = true, restguard = true, alertflash = true,
		accessibility = true }
	for _, row in ipairs(ITEMS) do M.ranges.Item(row[1], row[2]) end
	M.instance.Set({ type = "party" })
end

local function player() return Mock.units.Get("player") end

-- Level 58 mobs for a level 60 player (radius 18): at 22 yd the band is 21-25, so *careful*; at 12 *may*; at 33 *far*.
local function mob(n, distance, def)
	def = def or {}
	def.hostile, def.distance = true, distance
	def.name = def.name or ("Grim " .. n)
	def.reaction = def.reaction or 2
	def.level = def.level or 58
	Mock.units.Add("m" .. n, def)
	Mock.plates.Show("nameplate" .. n, "m" .. n)
	return Mock.units.Get("m" .. n)
end

-- The proximity on and reading, the player moving, so that the guard waits.
local function on()
	Mock.moving = true
	set("proximity.enabled", true)
	Mock.Advance(1)
end

local function stand() Mock.moving = false end

local function states()
	local out, rows, n = {}, PX().Rows()
	for k = 1, n do out[#out + 1] = rows[k].unit .. " " .. rows[k].state end
	return out
end

describe("when the guard is on (RG-01)", function()
	before_boot(setup)

	it("turns Careful into May pull after 10 s standing still, and not before", function()
		mob(1, 22)
		on()
		deepEq(states(), { "nameplate1 careful" })
		eq(PX().Guard(), false)
		stand()
		Mock.Advance(9.9)
		eq(PX().Guard(), false)
		deepEq(states(), { "nameplate1 careful" })
		Mock.Advance(0.5)
		eq(PX().Guard(), true)
		deepEq(states(), { "nameplate1 may" })
		eq(#Mock.errors, 0)
	end)

	it("a single step moving starts the wait again", function()
		on()
		stand()
		Mock.Advance(9)
		Mock.moving = true
		Mock.Advance(0.2)
		stand()
		Mock.Advance(9)
		eq(PX().Guard(), false)
		Mock.Advance(1.2)
		eq(PX().Guard(), true)
	end)

	it("is on at once while away from the keyboard, moving or not, and off when back", function()
		on()
		player().afk = true
		Mock.Advance(0.4)
		eq(PX().Guard(), true)
		player().afk = false
		Mock.Advance(0.4)
		eq(PX().Guard(), false)
	end)

	it("an answer that cannot be read turns nothing on: without the movement only the absence counts", function()
		on()
		for _, value in ipairs({ "secret", "nil", "error" }) do
			Mock.moving = value
			Mock.Advance(12)
			eq(PX().Guard(), false, value)
		end
		for _, value in ipairs({ "secret", "nil", "number", "error" }) do
			player().afk = value
			Mock.Advance(1)
			eq(PX().Guard(), false, value)
		end
		player().afk = true
		Mock.moving = "secret"
		Mock.Advance(0.4)
		eq(PX().Guard(), true)
		eq(#Mock.errors, 0)
	end)
end)

describe("where and on whom (RG-02, RG-03)", function()
	before_boot(setup)

	it("never in a resting place, unless the player chose it too", function()
		mob(1, 22)
		on()
		Mock.resting = true
		player().afk = true
		Mock.Advance(1)
		eq(PX().Guard(), false)
		set("rest.inns", true)
		Mock.Advance(0.4)
		eq(PX().Guard(), true)
		set("rest.inns", false)
		Mock.Advance(0.4)
		eq(PX().Guard(), false)
	end)

	it("never in combat: it stops with the fight and waits 10 s again after it", function()
		mob(1, 22)
		on()
		stand()
		Mock.Advance(11)
		eq(PX().Guard(), true)
		Mock.combat.Enter()
		Mock.Advance(0.5)
		eq(PX().Guard(), false)
		Mock.combat.Leave()
		Mock.Advance(9)
		eq(PX().Guard(), false)
		Mock.Advance(3)
		eq(PX().Guard(), true)
	end)

	it("leaves Far and Unknown as they are and changes all the Careful rows at once, those not read too", function()
		for n = 1, 20 do mob(n, 22) end
		mob(21, 33)
		mob(22, 33)
		Mock.plates.Answer("m22", "level", "secret")
		on()
		Mock.Advance(1)
		player().afk = true
		Mock.Advance(0.2)
		local rows, n = PX().Rows()
		local by = {}
		for k = 1, n do by[rows[k].state] = (by[rows[k].state] or 0) + 1 end
		deepEq(by, { may = 20, far = 1, unknown = 1 })
		player().afk = false
		Mock.Advance(0.2)
		rows, n = PX().Rows()
		by = {}
		for k = 1, n do by[rows[k].state] = (by[rows[k].state] or 0) + 1 end
		deepEq(by, { careful = 20, far = 1, unknown = 1 })
	end)

	it("the mark follows the rows", function()
		mob(1, 22)
		on()
		deepEq({ PX().Marked() }, { "nameplate1", "careful" })
		player().afk = true
		Mock.Advance(0.4)
		deepEq({ PX().Marked() }, { "nameplate1", "may" })
	end)
end)

describe("what the panel says", function()
	before_boot(setup)

	it("says Rest guard in the header and in the tooltip, only while it is on", function()
		mob(1, 22)
		on()
		falsy(frame().guard:IsShown())
		player().afk = true
		Mock.Advance(0.6)
		truthy(frame().guard:IsShown())
		eq(frame().guard:GetText(), L().VIGIL_GUARD)
		eq(frame().rows[1].word:GetText(), L().VIGIL_STATE_MAY)
		local tip = panel().TipLines("nameplate1")
		eq(tip[#tip - 1], L().VIGIL_TIP_GUARD)
		eq(tip[#tip], L().VIGIL_TIP_LIMIT)
		player().afk = false
		Mock.Advance(0.6)
		falsy(frame().guard:IsShown())
		for _, text in ipairs(panel().TipLines("nameplate1")) do truthy(text ~= L().VIGIL_TIP_GUARD) end
	end)
end)

describe("the sound and the flash (RG-04, RG-05)", function()
	before_boot(setup)

	local function played() return #Mock.sound.calls end
	local function flashed() return #Mock.flash.calls end

	it("rings every 5 s while a mob is in May pull and stops as soon as the guard is off", function()
		set("proximity.sound", true)
		mob(1, 22)
		on()
		eq(played(), 0)
		player().afk = true
		Mock.Advance(0.4)
		eq(played(), 1)
		Mock.Advance(4.4)
		eq(played(), 1)
		Mock.Advance(1)
		eq(played(), 2)
		Mock.Advance(10)
		eq(played(), 4)
		player().afk = false
		Mock.Advance(0.4)
		Mock.Advance(20)
		eq(played(), 4)
		eq(Mock.ns.Scheduler.IsRunning(rest().TICK), false)
	end)

	it("does not ring without the sound setting, muted, or with no mob in May pull", function()
		mob(1, 22)
		on()
		player().afk = true
		Mock.Advance(12)
		eq(played(), 0)
		set("proximity.sound", true)
		Mock.ns.Alerts.ToggleMute()
		Mock.Advance(12)
		eq(played(), 0)
		Mock.units.Get("m1").distance = 33
		Mock.Advance(1)
		Mock.ns.Alerts.ToggleMute()
		Mock.Advance(12)
		eq(played(), 0)
	end)

	it("flashes once when it turns on with a mob there, and again only for a mob that enters", function()
		set("flash.enabled", true)
		mob(1, 22)
		on()
		player().afk = true
		Mock.Advance(1)
		eq(flashed(), 1)
		Mock.Advance(30)
		eq(flashed(), 1, "the same mob does not flash again")
		mob(2, 12)
		Mock.Advance(1)
		eq(flashed(), 2)
		eq(rest().stats.flashes, 2)
	end)

	it("shares the cooldown of 10 s with the alerts", function()
		set("flash.enabled", true)
		mob(1, 22)
		on()
		Mock.ns.Bus.Emit("ALERT_RAISED", { kind = "aggro", subject = "self" })
		eq(flashed(), 1)
		player().afk = true
		Mock.Advance(1)
		eq(flashed(), 1, "held by the cooldown")
		eq(Mock.moduleNs[MODULE].flash.stats.held, 1)
	end)

	it("does not flash without the player's flash setting, or muted", function()
		mob(1, 22)
		on()
		player().afk = true
		Mock.Advance(1)
		eq(flashed(), 0)
		player().afk = false
		Mock.Advance(1)
		set("flash.enabled", true)
		Mock.ns.Alerts.ToggleMute()
		player().afk = true
		Mock.Advance(1)
		eq(flashed(), 0)
	end)
end)

describe("off, nothing is asked and nothing changes (VW-08)", function()
	before_boot(setup)

	local function counted()
		local n = { afk = 0, moving = 0 }
		local afk, moving = UnitIsAFK, IsPlayerMoving
		UnitIsAFK = function(...) n.afk = n.afk + 1 return afk(...) end
		IsPlayerMoving = function(...) n.moving = n.moving + 1 return moving(...) end
		return n
	end

	it("with its setting off: no question and the state stays Careful", function()
		set("rest.enabled", false)
		local n = counted()
		mob(1, 22)
		on()
		player().afk = true
		Mock.Advance(12)
		deepEq(n, { afk = 0, moving = 0 })
		deepEq(states(), { "nameplate1 careful" })
	end)

	it("with the switch restguard off: no part, no question, no card", function()
		boot(function(M)
			setup(M)
			M.features.restguard = false
		end)
		local n = counted()
		mob(1, 22)
		on()
		player().afk = true
		Mock.Advance(12)
		deepEq(n, { afk = 0, moving = 0 })
		for _, part in ipairs(Mock.ns.Vigil.Available()) do truthy(part.id ~= "rest") end
	end)

	it("stops when the proximity is turned off and starts again with it", function()
		mob(1, 22)
		on()
		player().afk = true
		Mock.Advance(1)
		truthy(PX().Guard())
		set("proximity.enabled", false)
		eq(PX().Guard(), false)
		set("proximity.enabled", true)
		Mock.Advance(1)
		truthy(PX().Guard())
	end)
end)
