-- The line of a ghost (M21.7, SPEC-11 §9, GH-01-GH-03, §13.4; issue #212): one line instead of the rows, for what may be
-- near the spot where the ghost stands, never "safe"; no *attackable* question (a *no* would take every mob away); alone too;
-- nothing with the line off; and the stealth note of §6.2.

local MODULE = "AzerothThreatwarden_Vigilwarden"
local ITEMS = { { 8149, 5 }, { 17626, 10 }, { 4559, 15 }, { 10645, 20 }, { 13289, 25 }, { 835, 30 }, { 18904, 35 },
	{ 4945, 40 }, { 221316, 45 } }

local function L() return Mock.ns.L end
local function PX() return Mock.ns.Proximity end
local function panel() return Mock.moduleNs[MODULE].panel end
local function frame() return panel().frame end
local function set(key, value) truthy(Mock.ns.Config:Set("account.settings.vigil." .. key, value), key) end
local function player() return Mock.units.Get("player") end

local function setup(M)
	M.features = { proximity = true, rangebands = true, vigilwarden = true, accessibility = true }
	for _, row in ipairs(ITEMS) do M.ranges.Item(row[1], row[2]) end
end

local function mob(n, distance, def)
	def = def or {}
	def.hostile, def.distance = true, distance
	def.name = def.name or ("Grim " .. n)
	def.reaction = def.reaction or 2
	Mock.units.Add("m" .. n, def)
	Mock.plates.Show("nameplate" .. n, "m" .. n)
	return Mock.units.Get("m" .. n)
end

-- Alone in the open world, the panel on, then dead and released.
local function die()
	player().ghost = true
	Mock.Fire("PLAYER_ALIVE")
	Mock.Advance(1)
end

local function on() set("proximity.enabled", true) end

local function shown() return frame() ~= nil and frame():IsShown() and frame():GetAlpha() > 0 end
local function ghostText()
	local line = frame() and frame().ghost
	return line and line:IsShown() and line.text:GetText() or nil
end

local function ghostCase(expected, key, make)
	on()
	if make then make() end
	die()
	eq(PX().Ghost(), expected)
	truthy(shown())
	eq(ghostText(), L()[key])
	eq(#Mock.errors, 0)
end

describe("the four lines of a ghost (GH-01, SPEC-11 §9)", function()
	before_boot(setup)

	it("may: a mob within 5 yd of its estimated radius", function()
		ghostCase("may", "VIGIL_GHOST_MAY", function() mob(1, 22) end)
		contains(ghostText(), "(estimated)")
	end)

	it("none: every mob further, and said for this spot only, estimated", function()
		ghostCase("none", "VIGIL_GHOST_NONE", function() mob(1, 33) end)
		contains(ghostText(), "seems near")
		contains(ghostText(), "(estimated)")
	end)

	it("none: no nameplate at all", function() ghostCase("none", "VIGIL_GHOST_NONE") end)

	it("unknown: a mob whose radius or distance cannot be read", function()
		ghostCase("unknown", "VIGIL_GHOST_UNKNOWN", function()
			mob(1, 33)
			mob(2, 33)
			Mock.plates.Answer("m2", "level", "secret")
		end)
	end)

	it("unknown: a nameplate that cannot be read", function()
		ghostCase("unknown", "VIGIL_GHOST_UNKNOWN", function()
			mob(1, 33)
			Mock.plates.Answer("m1", "dead", "secret")
		end)
	end)

	it("may wins over unknown", function()
		ghostCase("may", "VIGIL_GHOST_MAY", function()
			mob(1, 12)
			mob(2, 33)
			Mock.plates.Answer("m2", "level", "secret")
		end)
	end)

	it("with the game's enemy nameplates off says only that note", function()
		on()
		Mock.world.plates.enemyShown = false
		die()
		eq(PX().Ghost(), "plates-off")
		truthy(shown())
		isNil(ghostText())
		eq(frame().note:GetText(), L().PLATES_OFF_NOTE)
	end)

	it("never says safe, and the tooltip says where and what it does not see (GH-03)", function()
		for _, key in ipairs({ "VIGIL_GHOST_MAY", "VIGIL_GHOST_UNKNOWN", "VIGIL_GHOST_NONE", "VIGIL_GHOST_TIP" }) do
			falsy(L()[key]:lower():find("safe", 1, true), key)
		end
		on()
		mob(1, 33)
		die()
		Mock.RunScript(frame().ghost, "OnEnter")
		deepEq(Mock.ns.Widgets.Tooltip.Lines(), { L().VIGIL_GHOST_TIP })
		contains(L().VIGIL_GHOST_TIP, "This is not a guarantee.")
		Mock.RunScript(frame().ghost, "OnLeave")
	end)
end)

describe("what a ghost asks (GH-02)", function()
	before_boot(setup)

	it("never asks whether a mob is attackable, so the game's no takes none away", function()
		-- the game says no to everything; the registry of the plates asks too, so the reading's own question is counted
		local asked = 0
		UnitCanAttack = function() return false end
		local own = Mock.ns.Compat.CountUnit.CanAttack
		Mock.ns.Compat.CountUnit.CanAttack = function(...) asked = asked + 1 return own(...) end
		on()
		mob(1, 12)
		die()
		eq(asked, 0)
		eq(PX().Ghost(), "may")
	end)

	it("counts a mob that is fighting or tapped: it may be free when the player is back", function()
		on()
		mob(1, 12, { combat = true })
		mob(2, 33, { tapDenied = true })
		die()
		eq(PX().Ghost(), "may")
		Mock.units.Get("m1").distance = 40
		Mock.Advance(1)
		eq(PX().Ghost(), "none")
	end)

	it("still leaves out the dead, the neutral and the players", function()
		on()
		mob(1, 12, { dead = true })
		mob(2, 12, { reaction = 4 })
		mob(3, 12).isPlayer = true
		die()
		eq(PX().Ghost(), "none")
	end)

	it("works alone in the open world, where the living player reads nothing", function()
		on()
		mob(1, 12)
		Mock.Advance(1)
		eq(PX().Reason(), "solo")
		falsy(shown())
		die()
		isNil(PX().Reason())
		eq(ghostText(), L().VIGIL_GHOST_MAY)
		player().ghost = false
		Mock.Fire("PLAYER_UNGHOST")
		eq(PX().Reason(), "solo")
		Mock.Advance(1)
		falsy(shown())
		isNil(PX().Ghost())
	end)

	it("notices a change at a step even without the event", function()
		Mock.instance.Set({ type = "party" })
		on()
		mob(1, 12)
		Mock.Advance(1)
		player().ghost = true
		Mock.Advance(1)
		eq(PX().AsGhost(), true)
		eq(ghostText(), L().VIGIL_GHOST_MAY)
	end)
end)

describe("one line instead of everything else (GH-01)", function()
	before_boot(function(M)
		setup(M)
		M.features.restguard = true
		M.instance.Set({ type = "party" })
	end)

	it("shows no row, rings nothing, marks nothing and has no rest guard", function()
		set("proximity.sound", true)
		player().afk = true
		on()
		mob(1, 12)
		Mock.Advance(1)
		truthy(frame().rows[1]:IsShown())
		die()
		falsy(frame().rows[1]:IsShown())
		local _, count = PX().Rows()
		eq(count, 0)
		isNil(PX().Marked())
		eq(PX().Guard(), false)
		falsy(frame().guard:IsShown())
		local before = #Mock.sound.calls
		Mock.Advance(20)
		eq(#Mock.sound.calls, before)
	end)

	it("gives the rows back when the player lives again, without a sound", function()
		set("proximity.sound", true)
		on()
		mob(1, 12)
		die()
		player().ghost = false
		Mock.Fire("PLAYER_UNGHOST")
		Mock.Advance(1)
		truthy(frame().rows[1]:IsShown())
		isNil(ghostText())
		eq(#Mock.sound.calls, 0)
	end)

	it("shows nothing as a ghost with the line off, and reads nothing", function()
		set("proximity.ghost", false)
		on()
		mob(1, 12)
		Mock.Advance(1)
		die()
		eq(PX().Reason(), "ghost")
		falsy(shown())
		isNil(PX().Ghost())
		local reads = PX().stats.reads
		Mock.Advance(2)
		eq(PX().stats.reads, reads)
		player().ghost = false
		Mock.Fire("PLAYER_UNGHOST")
		Mock.Advance(1)
		truthy(shown())
	end)

	it("says so in /atw debug", function()
		on()
		mob(1, 12)
		die()
		contains(table.concat(PX().DebugLines(), "\n"), "rest guard off · ghost may")
	end)
end)

describe("the stealth note (SPEC-11 §6.2)", function()
	before_boot(function(M)
		setup(M)
		M.instance.Set({ type = "party" })
	end)

	local function note() return frame().stealth:IsShown() and frame().stealth:GetText() or nil end

	it("is one more line while stealthed, a hypothesis, and changes no radius", function()
		on()
		mob(1, 12)
		Mock.Advance(1)
		isNil(note())
		local radius = panel().TipLines("nameplate1")[4]
		Mock.stealthed = true
		Mock.Advance(0.4)
		eq(note(), L().VIGIL_STEALTH)
		contains(note(), "(hypothesis)")
		eq(panel().TipLines("nameplate1")[4], radius)
		Mock.stealthed = "secret"
		Mock.Advance(0.4)
		isNil(note())
	end)
end)
