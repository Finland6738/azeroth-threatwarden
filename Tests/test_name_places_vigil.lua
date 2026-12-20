-- The names of the Vigilwarden panel (ADR 0035): the name of a mob near its aggro radius, written in its own row, takes
-- the font of its script, in the row and in its tooltip, and the row reused for a Latin name goes back. The panel's
-- setup is the one of test_vigil_panel.lua; the names are invented.

local MODULE = "AzerothThreatwarden_Vigilwarden"
local ITEMS = { { 8149, 5 }, { 17626, 10 }, { 4559, 15 }, { 10645, 20 }, { 13289, 25 }, { 835, 30 }, { 18904, 35 },
	{ 4945, 40 }, { 221316, 45 } }

local function Th() return Mock.ns.Theme end
local function panel() return Mock.moduleNs[MODULE].panel end
local function frame() return panel().frame end
local function set(key, value) truthy(Mock.ns.Config:Set("account.settings.vigil." .. key, value), key) end
local function file(fs) return (fs:GetFontObject():GetFont():match("([^\\]+)$")) end

before_boot(function(M)
	M.before21 = true
	M.features = { proximity = true, rangebands = true, vigilwarden = true, accessibility = true }
	for _, row in ipairs(ITEMS) do M.ranges.Item(row[1], row[2]) end
	M.instance.Set({ type = "party" })
end)

local function mob(n, distance, name)
	Mock.units.Add("m" .. n, { hostile = true, distance = distance, name = name, reaction = 2 })
	Mock.plates.Show("nameplate" .. n, "m" .. n)
end

local function on()
	set("proximity.enabled", true)
	Mock.Advance(1)
end

local function rowNamed(text)
	for _, line in ipairs(frame().rows) do
		if line:IsShown() and line.name:GetText() == text then return line end
	end
end

describe("the Vigilwarden panel", function()
	it("draws a mob's name in the font of its script, and a Latin one in the interface's", function()
		mob(1, 12, "Горрак-Шторм")
		mob(2, 20, "Grim Ox")
		mob(3, 25, "雷霆之王")
		on()
		local cyr, latin, han = rowNamed("Горрак-Шторм"), rowNamed("Grim Ox"), rowNamed("雷霆之王")
		notNil(cyr); notNil(latin); notNil(han)
		eq(file(cyr.name), "NotoSans-Medium.ttf")
		eq(latin.name:GetFontObject(), Th().Font("Row"))
		eq(file(han.name), "NotoSansSC-Regular.ttf")
		eq(#Mock.errors, 0)
	end)

	it("takes the plain font back when a row is reused for a Latin name", function()
		mob(1, 12, "Горрак-Шторм")
		on()
		local row = rowNamed("Горрак-Шторм")
		notNil(row)
		eq(file(row.name), "NotoSans-Medium.ttf")
		Mock.plates.Hide("nameplate1")
		mob(2, 14, "Grim Ox")
		Mock.Advance(2)
		local again = rowNamed("Grim Ox")
		notNil(again)
		eq(again.name:GetFontObject(), Th().Font("Row"))
	end)

	it("shows the name in the tooltip in its font", function()
		mob(1, 12, "김철수-박-서버")
		on()
		local row = rowNamed("김철수-박-서버")
		notNil(row)
		Mock.RunScript(row, "OnEnter")
		local tip = Mock.ns.Widgets.Tooltip.Frame().lines[1]
		contains(tip:GetText(), "김철수-박-서버")
		eq(file(tip), "NotoSansKR-Regular.ttf")
		Mock.RunScript(row, "OnLeave")
	end)
end)
