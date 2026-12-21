-- The colour of a mob's level number (fix `level-colours`, SPEC-11 §6.3, SPEC-10 §7.1): the classic scale of
-- Proximity.Difficulty with purple on top, Data/LevelColour.lua (the player's level and the limit, read once per change),
-- the number on the plates, the name in Vigilwarden's panel. Invented mobs (ADR 0013).

local function LC() return Mock.ns.LevelColour end
local function PX() return Mock.ns.Proximity end
local function Th() return Mock.ns.Theme end
local function V() return Mock.ns.PlateFrames end
local function entity(key) return Mock.units.Get(key) end
local function partsOf(plate) return V().FrameOf(plate).parts end

local function isInk(fs, token, note)
	local r, g, b = fs:GetTextColor()
	local er, eg, eb = Th().Color(token)
	near(r, er, 1e-6, note or token); near(g, eg, 1e-6, note or token); near(b, eb, 1e-6, note or token)
end

local function setup(M)
	M.units.Add("orc", { name = "Orc Grunt", hostile = true, level = 60, health = 60, maxHealth = 100 })
	M.units.Add("boar", { name = "Boar", hostile = true, level = 60 })
	M.features = { plates = true }
end

describe("the scale of the difficulty (SPEC-11 §6.3)", function()
	before_boot(setup)

	it("has purple from +7 and for ??, red +5 and +6, orange +3 and +4, yellow -2 to +2, green, grey past the limit", function()
		local cases = { { 60 + 8, "purple" }, { 60 + 7, "purple" }, { 60 + 6, "red" }, { 60 + 5, "red" }, { 60 + 4, "orange" },
			{ 60 + 3, "orange" }, { 60 + 2, "yellow" }, { 60, "yellow" }, { 60 - 2, "yellow" }, { 60 - 3, "green" },
			{ 60 - 8, "green" }, { 60 - 9, "grey" }, { -1, "purple" } }
		for _, c in ipairs(cases) do eq(PX().Difficulty(c[1], 60, 8), c[2], tostring(c[1])) end
		eq(PX().Difficulty(1, 60, false), "green", "grey needs the limit of the game")
		eq(PX().Difficulty(-1, false, false), "purple", "?? without the player's level")
	end)

	it("keeps the steps of the state and the radius of ?? as they were", function()
		eq(PX().Radius(-1, 60, 0), 45)
		local _, stepped = PX().Judge(2, false, false)
		eq(stepped, "careful")
		local _, down = PX().Judge(2, true, false)   -- green or grey: one step lower
		eq(down, "far")
		eq(PX().STEPS.low, -1)
	end)
end)

describe("the colour of a level (Data/LevelColour.lua)", function()
	before_boot(setup)

	it("gives each difficulty its token, and text-2 for a player whose level is not known, but purple for ??", function()
		Mock.units.Get("player").level = 60
		LC().Read()
		local want = { [68] = "diff-purple", [67] = "diff-purple", [66] = "diff-red", [65] = "diff-red", [64] = "diff-orange",
			[63] = "diff-orange", [62] = "diff-yellow", [58] = "diff-yellow", [57] = "diff-green", [52] = "diff-green",
			[51] = "diff-grey", [-1] = "diff-purple" }
		for level, token in pairs(want) do eq(LC().Token(level), token, tostring(level)) end
		Mock.plates.Answer("player", "level", "secret")
		LC().Read()
		for _, level in ipairs({ 67, 60, 30 }) do eq(LC().Token(level), "text-2", tostring(level)) end
		eq(LC().Token(-1), "diff-purple")
	end)

	it("takes green when the game's limit cannot be read, and grey from its answer", function()
		Mock.units.Get("player").level = 60
		Mock.plates.Answer("player", "trivial", "secret")
		LC().Read()
		eq(LC().Token(20), "diff-green")
		Mock.plates.Answer("player", "trivial", nil)
		entity("player").trivial = 5
		LC().Read()
		eq(LC().Token(20), "diff-grey")
		eq(LC().Token(54), "diff-green")
	end)

	it("reads the player's level once per change: at the level up, from the event's argument, not at every colour", function()
		Mock.units.Get("player").level = 60
		LC().Read()
		local reads = LC().stats.reads
		for _ = 1, 50 do LC().Token(65) end
		eq(LC().stats.reads, reads, "a colour reads nothing")
		local heard = 0
		Mock.ns.Bus.On("LEVEL_COLOURS_CHANGED", function() heard = heard + 1 end)
		entity("player").level = 60   -- the game still says the old one while the event is delivered
		Mock.Fire("PLAYER_LEVEL_CHANGED", 60, 61, true)
		eq(LC().State(), 61)
		eq(heard, 1)
		eq(LC().Token(67), "diff-red")   -- 61 + 6
		Mock.Fire("PLAYER_LEVEL_CHANGED", 61, 70, true)
		eq(LC().State(), 70)
		eq(LC().Token(68), "diff-yellow")
		eq(LC().Token(67), "diff-green")
		eq(heard, 2)
		Mock.Fire("PLAYER_LEVEL_CHANGED", 70, 70, true)
		eq(heard, 2, "nothing changed: nothing said")
		eq(#Mock.errors, 0)
	end)
end)

describe("the number on a plate (SPEC-10 §7.1)", function()
	before_boot(setup)

	local function player(level)
		entity("player").level = level
		Mock.Fire("PLAYER_LEVEL_CHANGED", level - 1, level, true)
	end

	it("takes the colour of its difficulty, ?? purple, and keeps its text, size and place", function()
		player(60)
		local p = partsOf(Mock.plates.Show("nameplate1", "orc"))
		isInk(p.level, "diff-yellow")
		eq(p.level:GetText(), "60")
		eq(p.level:GetFontObject(), Th().Font("PlateLevel"))
		for level, token in pairs({ [67] = "diff-purple", [66] = "diff-red", [63] = "diff-orange", [57] = "diff-green",
			[40] = "diff-grey", [-1] = "diff-purple" }) do
			entity("orc").level = level
			Mock.Fire("UNIT_LEVEL", "nameplate1")
			isInk(p.level, token, tostring(level))
		end
		eq(#Mock.errors, 0)
	end)

	it("shows nothing for a level that is secret, and the next mob on the same frame has its own colour", function()
		player(60)
		entity("orc").level = 67
		local plate = Mock.plates.Show("nameplate1", "orc")
		local p = partsOf(plate)
		isInk(p.level, "diff-purple")
		Mock.plates.Strict()
		Mock.plates.Answer("orc", "level", "secret")
		Mock.Fire("UNIT_LEVEL", "nameplate1")
		falsy(p.level:IsShown())
		Mock.plates.Answer("orc", "level", nil)
		Mock.plates.Hide("nameplate1")
		entity("boar").level = 58
		local again = Mock.plates.Show("nameplate1", "boar")
		isInk(partsOf(again).level, "diff-yellow", "another mob on the frame: its own colour")
		eq(partsOf(again).level:GetText(), "58")
	end)

	it("is text-2 when the player's own level cannot be read, and ?? is still purple", function()
		Mock.plates.Answer("player", "level", "secret")
		Mock.Fire("PLAYER_LEVEL_CHANGED", 59, false, true)
		local p = partsOf(Mock.plates.Show("nameplate1", "orc"))
		isInk(p.level, "text-2")
		entity("orc").level = -1
		Mock.Fire("UNIT_LEVEL", "nameplate1")
		isInk(p.level, "diff-purple")
	end)

	it("colours the numbers again at a level up, and with the new palette and theme", function()
		player(60)
		entity("orc").level = 66
		local p = partsOf(Mock.plates.Show("nameplate1", "orc"))
		isInk(p.level, "diff-red")
		player(62)   -- now +4
		isInk(p.level, "diff-orange")
		player(55)   -- +11
		isInk(p.level, "diff-purple")
		for _, palette in ipairs({ "redgreen", "blueyellow", "standard" }) do
			truthy(Th().SetPalette(palette))
			isInk(p.level, "diff-purple", palette)
		end
		for _, theme in ipairs({ "aurora", "warden", "nebula" }) do
			truthy(Th().Apply(theme))
			isInk(p.level, "diff-purple", theme)
		end
		eq(#Mock.errors, 0)
	end)

	it("costs nothing the plates did not: no read of the player at the colour, only at a change", function()
		player(60)
		local reads = LC().stats.reads
		for i = 1, 40 do
			Mock.units.Add("m" .. i, { name = "Mob " .. i, hostile = true, level = 55 + i % 14 })
			Mock.plates.Show("nameplate" .. i, "m" .. i)
		end
		eq(LC().stats.reads, reads)
	end)
end)

describe("the name in Vigilwarden's panel", function()
	local ITEMS = { { 8149, 5 }, { 17626, 10 }, { 4559, 15 }, { 10645, 20 }, { 13289, 25 }, { 835, 30 }, { 18904, 35 },
		{ 4945, 40 }, { 221316, 45 } }
	before_boot(function(M)
		M.features = { plates = true, proximity = true, rangebands = true, vigilwarden = true }
		for _, row in ipairs(ITEMS) do M.ranges.Item(row[1], row[2]) end
		M.instance.Set({ type = "party" })
	end)

	it("follows the same scale, purple included, and the level beside it stays as it was", function()
		entity("player").level = 60
		Mock.Fire("PLAYER_LEVEL_CHANGED", 59, 60, true)
		for i, level in ipairs({ 67, 65, 63 }) do
			Mock.units.Add("m" .. i, { name = "Grim " .. i, hostile = true, distance = 15 + i, level = level, reaction = 2 })
			Mock.plates.Show("nameplate" .. i, "m" .. i)
		end
		Mock.ns.Config:Set("account.settings.vigil.proximity.enabled", true)
		Mock.Advance(1.5)
		local seen = {}
		local function walk(node)
			for _, child in ipairs({ node:GetChildren() }) do walk(child) end
			for _, region in ipairs({ node:GetRegions() }) do
				if region.GetText and region:GetText() and region:GetText():find("^Grim %d") then
					seen[region:GetText()] = { region:GetTextColor() }
				end
			end
		end
		walk(UIParent)
		local function eqColour(name, token)
			local c, e = seen[name], { Th().Color(token) }
			truthy(c ~= nil, name .. " is on the panel")
			near(c[1], e[1], 1e-6, name); near(c[2], e[2], 1e-6, name); near(c[3], e[3], 1e-6, name)
		end
		eqColour("Grim 1", "diff-purple")
		eqColour("Grim 2", "diff-red")
		eqColour("Grim 3", "diff-orange")
		eq(#Mock.errors, 0)
	end)
end)

describe("the module off (SPEC-11 §6.3)", function()
	before_boot(function(M)
		setup(M)
		M.addons = { AzerothThreatwarden_Vigilwarden = false }
	end)

	it("colours the plates' numbers with the Vigilwarden folder unticked", function()
		entity("player").level = 60
		Mock.Fire("PLAYER_LEVEL_CHANGED", 59, 60, true)
		entity("orc").level = 67
		local p = partsOf(Mock.plates.Show("nameplate1", "orc"))
		isInk(p.level, "diff-purple")
		eq(#Mock.errors, 0)
	end)
end)
