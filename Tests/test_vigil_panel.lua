-- UI/VigilPanel.lua of Vigilwarden: the panel of the mobs near their estimated aggro radius (M21.5, SPEC-11 §6.5-§6.7,
-- §13.4; issue #207): every shape of a row in the three marks modes, the tooltip in every case, the empty, unreadable,
-- plates-off and resting panels, the place under and above the Monitor window and after a move, never anchored to anything
-- but UIParent, nothing measured in combat, the rows that stay still under the pointer and the sound with a fake clock.

local MODULE = "AzerothThreatwarden_Vigilwarden"
local ITEMS = { { 8149, 5 }, { 17626, 10 }, { 4559, 15 }, { 10645, 20 }, { 13289, 25 }, { 835, 30 }, { 18904, 35 },
	{ 4945, 40 }, { 221316, 45 } }

local function L() return Mock.ns.L end
local function panel() return Mock.moduleNs[MODULE].panel end
local function frame() return panel().frame end
local function config() return Mock.ns.Config end
local function set(key, value) truthy(config():Set("account.settings.vigil." .. key, value), key) end
local function PX() return Mock.ns.Proximity end

local function setup(M)
	M.before21 = true
	M.features = { proximity = true, rangebands = true, vigilwarden = true, accessibility = true }
	for _, row in ipairs(ITEMS) do M.ranges.Item(row[1], row[2]) end
	M.instance.Set({ type = "party" })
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

local function on()
	set("proximity.enabled", true)
	Mock.Advance(1)
end

local function shown() return frame() ~= nil and frame():IsShown() and frame():GetAlpha() > 0 end
local function lines()
	local out = {}
	for _, line in ipairs(frame().rows) do
		if line:IsShown() then
			out[#out + 1] = ("%s | %s | %s | %s%s"):format(line.name:GetText(), line.level:GetText(), line.word:GetText(),
				line.band:GetText(), line.radius:GetText())
		end
	end
	return out
end
local function note() return frame().note:IsShown() and frame().note:GetText() or nil end

local function tip(i)
	Mock.RunScript(frame().rows[i], "OnEnter")
	local got = Mock.ns.Widgets.Tooltip.Lines()
	Mock.RunScript(frame().rows[i], "OnLeave")
	return got
end

describe("the panel and its switches (SPEC-11 §6.7, VW-08)", function()
	before_boot(setup)

	it("is off by default: nothing is read and no frame is made", function()
		mob(1, 12)
		Mock.Advance(2)
		isNil(frame())
		eq(PX().Reason(), "off")
		isNil(PX().consumers.panel)
	end)

	it("reads and shows while on; turned off it hides, stops wanting the data and keeps the settings", function()
		mob(1, 12)
		on()
		truthy(shown())
		truthy(PX().consumers.panel)
		set("proximity.enabled", false)
		falsy(shown())
		isNil(PX().consumers.panel)
		eq(PX().Reason(), "off")
		set("proximity.enabled", true)
		Mock.Advance(1)
		truthy(shown())
	end)

	it("is not there without the switch rangebands", function()
		boot(function(M) M.features = { proximity = true, vigilwarden = true, poolalert = false } end)
		deepEq(Mock.ns.Vigil.Available(), {})
		set("proximity.enabled", true)
		Mock.Advance(1)
		isNil(panel().frame)
		isNil(PX().consumers.panel)
	end)

	it("stops with the module's own setting and starts again", function()
		mob(1, 12)
		on()
		set("enabled", false)
		falsy(shown())
		set("enabled", true)
		Mock.Advance(1)
		truthy(shown())
	end)
end)

describe("a row (SPEC-11 §6.5, §6.6)", function()
	before_boot(setup)

	it("says the name, the level, the state's word, the band and the estimated radius, at most five", function()
		mob(1, 12, { name = "Ashfang Raider" })
		mob(2, 33, { name = "Gloomtide Warden", level = 61, classification = "elite" })
		mob(3, 40, { name = "Dustplain Strider", level = -1 })
		on()
		local got = lines()
		eq(#got, 3)
		contains(table.concat(got, "\n"), "Ashfang Raider | 60 | May pull | ")
		contains(table.concat(got, "\n"), "Gloomtide Warden | 61+ | ")
		contains(table.concat(got, "\n"), "Dustplain Strider | ?? | May pull | ")
		contains(got[1], " yd · aggro ~")
		contains(got[1], "yd, estimated")
		eq(frame().title:GetText(), "Aggro proximity")
		eq(frame().category:GetText(), "estimated")
		falsy(frame().more:IsShown())
		isNil(note())
		for n = 4, 8 do mob(n, 12) end
		Mock.Advance(1)
		eq(#lines(), 5)
		eq(frame().more:GetText(), "+3 more")
	end)

	it("tells the state by its word and shape; *Words only* drops the shape, *Icons only* keeps the word", function()
		mob(1, 12)
		on()
		local line = frame().rows[1]
		truthy(line.icon:IsShown())
		eq(line.iconState, "may")
		notNil(Mock.ns.Assets.IconCoords("near-may"))
		truthy(config():Set("account.settings.marks", "text"))
		falsy(line.icon:IsShown())
		eq(line.word:GetText(), "May pull")
		truthy(config():Set("account.settings.marks", "icons"))
		truthy(line.icon:IsShown())
		eq(line.word:GetText(), "May pull")
	end)

	it("says Unknown, with no radius claim, when the level or the band cannot be read", function()
		local e = mob(1, 12, { name = "Murkfen Lurker" })
		on()
		Mock.plates.Answer("m1", "level", "secret")
		Mock.Advance(1)
		local got = lines()[1]
		contains(got, " | Unknown | ")
		contains(got, "aggro radius unknown")
		falsy(got:find("aggro ~", 1, true))
		Mock.plates.ResetAnswers()
		e.distance = nil
		Mock.ranges.Answer("interact", "nil")   -- the interaction answers `false` about nobody: here, no answer at all
		Mock.Advance(2)
		contains(lines()[1], "distance unknown")
	end)
end)

describe("the tooltip of a row (SPEC-11 §6.6)", function()
	before_boot(setup)

	it("says where each value comes from, in the order of the specification, and never more than the floor", function()
		mob(1, 33, { name = "Ridgeback Prowler", level = 61 })
		on()
		local t = tip(1)
		eq(t[1], "Ridgeback Prowler, 61")
		contains(t[2], "Distance: ")
		contains(t[2], " (detected)")
		contains(t[3], "answers of the game: abilities ")
		eq(t[4], "Aggro radius: ~21 yd (estimated)")
		eq(t[5], "20 + enemy level 61 - your level 60, from 5 to 45; your correction 0")
		contains(t[6], "outside the radius (estimated)")
		contains(t[6], "At least ~")
		eq(t[7], "Only enemies with a nameplate are seen. This is not a guarantee.")
		isNil(t[8])
	end)

	it("says the band reaches inside, the hidden level's formula, the correction and the step", function()
		mob(1, 3, { name = "Ashfang Raider", level = -1, classification = "elite" })
		set("proximity.offset", 3)
		on()
		local t = tip(1)
		eq(t[1], "Ashfang Raider, ??")
		eq(t[5], "45 for an enemy whose level is not shown; your correction +3")
		eq(t[6], "The band reaches into the estimated radius.")
		eq(t[7], "Elite or boss: one step higher.")
	end)

	it("says the step down of a low level and why a value is unknown", function()
		mob(1, 33, { level = 52 })
		on()
		contains(table.concat(tip(1), "\n"), "Low level for you: one step lower.")
		Mock.plates.Answer("m1", "level", "secret")
		Mock.Advance(1)
		contains(table.concat(tip(1), "\n"), "aggro radius unknown (")
	end)
end)

describe("the empty, unreadable, plates-off and resting panels (SPEC-11 §6.6, §6.7, VW-04)", function()
	before_boot(setup)

	it("says it is empty only when every plate was read and none was unreadable", function()
		on()
		Mock.Advance(1)
		truthy(shown())
		eq(note(), L().VIGIL_EMPTY)
		contains(L().VIGIL_EMPTY, "Enemies without a nameplate are not seen.")
		mob(1, 12)
		Mock.plates.Answer("m1", "dead", "secret")
		Mock.Advance(1)
		eq(note(), "1 nameplates could not be read.")
	end)

	it("with the game's enemy nameplates off shows only that note", function()
		mob(1, 12)
		on()
		truthy(frame().rows[1]:IsShown())
		Mock.world.plates.shown = false
		SetCVar = nil
		GetCVarBool = function() return false end
		Mock.Advance(1)
		truthy(shown())
		eq(note(), L().PLATES_OFF_NOTE)
		falsy(frame().rows[1]:IsShown())
	end)

	it("hides in a resting place without a row, shows there with one", function()
		Mock.resting = true
		on()
		Mock.Advance(1)
		falsy(shown())
		mob(1, 12)
		Mock.Advance(1)
		truthy(shown())
		Mock.plates.Hide("nameplate1")
		Mock.Advance(1)
		falsy(shown())
		Mock.resting = false
		Mock.Advance(1)
		truthy(shown(), "a change of rest is said by the data")
	end)

	it("is not shown alone without the setting, and shows with *Also when alone*", function()
		boot(function(M) setup(M); M.instance.Set({ type = "none" }) end)
		mob(1, 12)
		on()
		isNil(frame())
		set("proximity.solo", true)
		Mock.Advance(1)
		truthy(shown())
	end)
end)

describe("in combat (PX-01, PX-02, PX-04)", function()
	before_boot(setup)

	it("disappears at once when the fight starts, before the lockdown, and comes back after it", function()
		mob(1, 12)
		on()
		local real = Mock.ns.Compat.InCombatLockdown
		Mock.ns.Compat.InCombatLockdown = function() return false end   -- as at PLAYER_REGEN_DISABLED
		Mock.combat.Enter()
		falsy(frame():IsShown())
		Mock.ns.Compat.InCombatLockdown = real
		Mock.Advance(2)
		falsy(frame():IsShown())
		Mock.combat.Leave()
		Mock.Advance(1)
		truthy(shown())
	end)

	it("when the lockdown refuses to hide it, turns transparent and hides at the end of the fight", function()
		mob(1, 12)
		on()
		Mock.combat.Enter()
		truthy(frame():IsShown())
		eq(frame():GetAlpha(), 0)
		contains(table.concat(panel().DebugLines(), "\n"), "refused by lockdown")
		set("proximity.enabled", false)
		Mock.combat.Leave()
		Mock.Advance(1)
		falsy(shown())
		set("proximity.enabled", true)
		Mock.Advance(1)
		eq(frame():GetAlpha(), 1, "visible again after having turned transparent")
		truthy(shown())
	end)

	it("ends a drag that a fight interrupts, so that it is placed again", function()
		mob(1, 12)
		on()
		Mock.RunScript(frame().header, "OnDragStart", "LeftButton")
		truthy(frame().moving)
		Mock.ns.Compat.InCombatLockdown = function() return false end
		Mock.combat.Enter()
		falsy(frame().moving)
	end)
end)

describe("the place of the panel (PX-03)", function()
	before_boot(setup)

	local function point()
		local p, rel, relPoint, x, y = frame():GetPoint(1)
		return p, rel, relPoint, x, y
	end

	it("stands under the Monitor window, anchored to UIParent only, and never to another window", function()
		mob(1, 12)
		on()
		local p, rel, relPoint, x, y = point()
		eq(p, "TOPLEFT")
		truthy(rel == UIParent)
		eq(relPoint, "BOTTOMLEFT")
		local sw, sh = UIParent:GetWidth(), UIParent:GetHeight()
		local W = Mock.ns.Window
		local mw, mh = W.Size("compact")
		local pos = config():Get("char.ui.pos")
		if W.frame then
			mw, mh = W.frame:GetWidth(), W.frame:GetHeight()
			pos = W.Geometry.CurrentPos(W.frame) or pos
		end
		local left, top = W.Rect(pos, mw, mh, sw, sh)
		eq(x, left)
		eq(y, top - mh - 8)
		eq(frame():GetNumPoints(), 1)
	end)

	it("goes above it where there is no room, keeps where the player put it, and /atw reset takes that away", function()
		truthy(config():Set("char.ui.pos", { point = "BOTTOMLEFT", relativePoint = "BOTTOMLEFT", x = 100, y = 0 }))
		mob(1, 12)
		on()
		local _, _, _, _, y = point()
		local monitor = Mock.ns.Window.frame
		local W = Mock.ns.Window
		local _, top = W.Rect(W.Geometry.CurrentPos(monitor), monitor:GetWidth(), monitor:GetHeight(),
			UIParent:GetWidth(), UIParent:GetHeight())
		truthy(top - monitor:GetHeight() - 8 - frame():GetHeight() < 0, "no room under it")
		eq(y, top + 8 + frame():GetHeight())
		frame():ClearAllPoints()
		frame():SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", 300, 400)
		frame().moving = true
		Mock.RunScript(frame().header, "OnDragStop")
		deepEq(config():Get("char.ui.vigil.pos"),
			{ point = "TOPLEFT", relativePoint = "BOTTOMLEFT", x = 300, y = 400 })
		local _, _, _, x2, y2 = point()
		eq(x2, 300)
		eq(y2, 400)
		truthy(Mock.ns.Window:Reset())
		Mock.Advance(1)
		isNil(config():Get("char.ui.vigil.pos"))
		local _, _, _, x3 = point()
		eq(x3, 100)
	end)

	it("keeps a moved panel where it was when the scale changes", function()
		truthy(config():Set("char.ui.vigil.pos", { point = "TOPLEFT", relativePoint = "BOTTOMLEFT", x = 300, y = 400 }))
		mob(1, 12)
		on()
		truthy(config():Set("char.ui.scale", 1.2))
		local pos = config():Get("char.ui.vigil.pos")
		near(pos.x, 250)
		near(pos.y, 400 / 1.2)
		eq(frame():GetScale(), 1.2)
	end)

	it("does not move while the window is locked", function()
		mob(1, 12)
		on()
		truthy(config():Set("char.ui.locked", true))
		Mock.RunScript(frame().header, "OnDragStart", "LeftButton")
		falsy(frame().moving)
		truthy(config():Set("char.ui.locked", false))
		Mock.RunScript(frame().header, "OnDragStart", "LeftButton")
		truthy(frame().moving)
	end)
end)

describe("the rows under the pointer (PX-05)", function()
	before_boot(setup)

	it("keep their places; a plate gone leaves its row dimmed; on leaving, the panel catches up", function()
		local a = mob(1, 33)
		mob(2, 12)
		on()
		local first = lines()
		eq(#first, 2)
		Mock.mouseOver = frame()
		a.distance = 3
		Mock.Advance(1)
		eq(frame().rows[1].name:GetText(), "Grim 2", "the order does not change under the pointer")
		Mock.plates.Hide("nameplate2")
		Mock.Advance(1)
		eq(frame().rows[1].name:GetText(), "Grim 2")
		eq(frame().rows[1]:GetAlpha(), 0.45)
		Mock.mouseOver = nil
		Mock.RunScript(frame(), "OnLeave")
		eq(#lines(), 1)
		eq(frame().rows[1].name:GetText(), "Grim 1")
		eq(frame().rows[1]:GetAlpha(), 1)
	end)
end)

describe("the sound (VW-06, SPEC-09 Q131)", function()
	before_boot(setup)

	local function played() return #Mock.sound.calls end

	it("is off by default, and on rings only when a mob enters May pull, not at its first reading", function()
		local a = mob(1, 12)
		on()
		eq(played(), 0)
		set("proximity.sound", true)
		a.distance = 33
		Mock.Advance(1)
		a.distance = 12
		Mock.Advance(1)
		eq(played(), 1)
		eq(Mock.sound.calls[1].kit, Mock.ns.Alerts.SOUND_KIT)
		Mock.Advance(1)
		eq(played(), 1, "staying in May pull is silent")
	end)

	it("rings at most once every 8 s for a plate and once every 3 s in all, and never with /atw mute", function()
		set("proximity.sound", true)
		local a, b = mob(1, 33), mob(2, 33)
		on()
		local function flip(e, inside)
			e.distance = inside and 12 or 33
			Mock.Advance(0.4)
		end
		flip(a, true)
		eq(played(), 1)
		flip(b, true)
		eq(played(), 1, "3 s in all")
		flip(a, false)
		flip(a, true)
		eq(played(), 1, "8 s for the plate")
		flip(a, false)
		flip(b, false)
		Mock.Advance(8)
		flip(a, true)
		eq(played(), 2)
		Mock.Advance(4)
		Mock.ns.Alerts.ToggleMute()
		truthy(Mock.ns.Alerts.IsMuted())
		flip(b, true)
		eq(played(), 2)
	end)
end)
