-- UI/VigilTarget.lua of Vigilwarden and Compat.Secure: a click on a row of the proximity panel targets the mob (M21.8,
-- SPEC-11 §10, CK-01-CK-08, §13.4; issue #213): the macro and the names it refuses, one click one target, nothing written
-- in lockdown (a blocked call of the mock client fails the test: mock/76_secure.lua), the buttons hidden by the game in
-- combat and back after it, no button without its row, and no window of the addon made protected.

local MODULE = "AzerothThreatwarden_Vigilwarden"
local ITEMS = { { 8149, 5 }, { 17626, 10 }, { 4559, 15 }, { 10645, 20 }, { 13289, 25 }, { 835, 30 }, { 18904, 35 },
	{ 4945, 40 }, { 221316, 45 } }

local function L() return Mock.ns.L end
local function panel() return Mock.moduleNs[MODULE].panel end
local function target() return Mock.moduleNs[MODULE].target end
local function frame() return panel().frame end
local function config() return Mock.ns.Config end
local function set(key, value) truthy(config():Set("account.settings.vigil." .. key, value), key) end
local function Secure() return Mock.ns.Compat.Secure end

local function setup(M)
	M.features = { proximity = true, rangebands = true, vigilwarden = true, restguard = true, clicktarget = true,
		accessibility = true }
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

local function button(i) return target().buttons[i] end
-- What a click on row `i` runs: the macro lines, nothing without a button that can be seen.
local function click(i, ...)
	if not button(i) then return {} end
	return Mock.secure.Click(button(i), ...)
end
local function shownButtons()
	local n = 0
	for i = 1, 5 do if button(i) and button(i):IsVisible() then n = n + 1 end end
	return n
end
-- Nothing was refused by the client and nothing raised.
local function clean()
	deepEq(Mock.secure.blocked, {})
	deepEq(Mock.taint, {})
	eq(#Mock.errors, 0)
end

describe("the macro of a name (CK-01, CK-06)", function()
	it("is one line with one command and the whole name", function()
		for _, name in ipairs({ "Ashfang Raider", "Kel'Thuzad", "Mr. Smite", "Ol' Sooty", "Crushridge-Ogre", "Ädler, der Große",
			"Старый волк", "狼人", "Target Dummy", "Party Crasher", "Boss Gnoll", "100% Wolf" }) do
			local macro, why = Secure().TargetMacro(name)
			eq(macro, "/targetexact " .. name)
			isNil(why)
		end
	end)

	it("refuses a name that is secret or not there", function()
		local macro, why = Secure().TargetMacro(Mock.Secret("string"))
		isNil(macro)
		eq(why, "secret")
		for _, value in ipairs({ "", 12, true, {} }) do
			macro, why = Secure().TargetMacro(value)
			isNil(macro)
			eq(why, "nil")
		end
		eq(select(2, Secure().TargetMacro(nil)), "nil")
	end)

	it("refuses a name that could add a line, an option or a condition, be cut, or be read as a unit", function()
		for _, name in ipairs({ "Wolf\n/say hi", "Wolf\r/say hi", "Wolf\0", "Wolf\tx", "Wolf\127", "Wolf; Bear", "[@player] Wolf",
			"Wolf]", "|cffff0000Wolf|r", " Wolf", "Wolf ", (" "), ("x"):rep(201), "target", "Target", "PLAYER", "pet", "focus", "none",
			"mouseover", "party1", "Raid12", "boss1", "arena3", "nameplate7", "targettarget", "raid3target", "party1-target",
			"focustargettarget" }) do
			local macro, why = Secure().TargetMacro(name)
			isNil(macro, ("%q"):format(name))
			eq(why, "unsafe", ("%q"):format(name))
		end
		notNil(Secure().TargetMacro(("x"):rep(200)))
	end)
end)

describe("a click on a row (CK-01, CK-07, CK-08)", function()
	before_boot(setup)

	it("targets the mob written in that row, once for each click of the left button and never by itself", function()
		mob(1, 12, { name = "Ashfang Raider" })
		mob(2, 33, { name = "Gloomtide Warden" })
		on()
		eq(shownButtons(), 2)
		for i = 1, 2 do
			deepEq(click(i), { "/targetexact " .. frame().rows[i].name:GetText() })
		end
		deepEq(Mock.secure.targets, { frame().rows[1].name:GetText(), frame().rows[2].name:GetText() })
		Mock.Advance(5)
		eq(#Mock.secure.targets, 2, "nothing happens without a click")
		deepEq(click(1, "LeftButton", "down"), {})
		deepEq(click(1, "RightButton"), {})
		eq(button(1):GetAttribute("type"), "macro")
		eq(button(1):GetAttribute("unit"), nil)
		eq(button(1):GetAttribute("useOnKeyDown"), false)
		clean()
	end)

	it("lies exactly over its row and over it only: the header stays free to drag", function()
		mob(1, 12)
		mob(2, 33)
		on()
		truthy(config():Set("char.ui.scale", 1.2))
		Mock.Advance(1)
		local _, _, _, left, top = frame():GetPoint(1)
		for i = 1, 2 do
			local b, line = button(i), frame().rows[i]
			local _, _, _, dx, dy = line:GetPoint(1)
			local point, rel, relPoint, x, y = b:GetPoint(1)
			eq(point, "TOPLEFT")
			truthy(rel == UIParent)
			eq(relPoint, "BOTTOMLEFT")
			near(x, left + dx)
			near(y, top + dy)
			eq(b:GetWidth(), line:GetWidth())
			eq(b:GetHeight(), line:GetHeight())
			eq(b:GetScale(), frame():GetScale())
			eq(b:GetNumPoints(), 1)
			truthy(b:GetFrameLevel() > line:GetFrameLevel())
			eq(b:GetFrameStrata(), frame():GetFrameStrata())
			truthy(y <= top - frame().header:GetHeight(), "under the header")
		end
		clean()
	end)

	it("follows its row: another mob, another place, fewer rows", function()
		local a = mob(1, 33, { name = "Ashfang Raider" })
		mob(2, 12, { name = "Gloomtide Warden" })
		on()
		deepEq(click(1), { "/targetexact Gloomtide Warden" })
		a.distance = 3
		Mock.units.Get("m2").distance = 33
		Mock.Advance(1)
		deepEq(click(1), { "/targetexact Ashfang Raider" })
		truthy(config():Set("char.ui.vigil.pos", { point = "TOPLEFT", relativePoint = "BOTTOMLEFT", x = 300, y = 400 }))
		Mock.Advance(1)
		local _, _, _, x, y = button(1):GetPoint(1)
		eq(x, 308)
		eq(y, 376)
		Mock.plates.Hide("nameplate2")
		Mock.Advance(1)
		eq(shownButtons(), 1)
		deepEq(click(2), {})
		eq(button(2):GetAttribute("macrotext"), "", "a hidden button targets nobody")
		clean()
	end)

	it("a plate that goes takes the target away at once, even when its token names another mob (CK-05)", function()
		mob(1, 12, { name = "Ashfang Raider" })
		on()
		Mock.mouseOver = frame()
		Mock.plates.Hide("nameplate1")
		deepEq(click(1), {}, "before any new step")
		falsy(button(1):IsShown())
		Mock.units.Add("another", { hostile = true, distance = 12, reaction = 2, name = "Gloomtide Warden" })
		Mock.plates.Show("nameplate1", "another")
		Mock.Advance(1)
		eq(frame().rows[1]:GetAlpha(), 0.45, "the row under the pointer does not become another mob")
		eq(frame().rows[1].name:GetText(), "Ashfang Raider")
		deepEq(click(1), {})
		Mock.mouseOver = nil
		Mock.RunScript(frame(), "OnLeave")
		deepEq(click(1), { "/targetexact Gloomtide Warden" })
		clean()
	end)

	it("a row without a name that can be used has no button, and says so; the others keep theirs", function()
		mob(1, 12, { name = "Ashfang Raider" })
		mob(2, 14, { name = "[PH] Wolf; Bear" })
		mob(3, 16, { name = "Wolf\n/say hi" })
		on()
		eq(shownButtons(), 1)
		for i = 1, 3 do
			panel().EnterRow(i)
			local lines = Mock.ns.Widgets.Tooltip.Lines()
			local usable = frame().rows[i].name:GetText() == "Ashfang Raider"
			eq(lines[#lines], usable and L().VIGIL_TIP_CLICK or L().VIGIL_TIP_NO_CLICK)
			eq(lines[#lines - 1], L().VIGIL_TIP_LIMIT)
			panel().LeaveRow(i)
		end
		Mock.plates.Answer("m1", "name", "secret")
		mob(4, 10)
		Mock.Advance(1)
		for i = 1, 4 do
			if frame().rows[i].name:GetText() == L().MON_UNKNOWN_MOB then
				falsy(button(i) and button(i):IsShown())
				panel().EnterRow(i)
				local lines = Mock.ns.Widgets.Tooltip.Lines()
				eq(lines[#lines], L().VIGIL_TIP_NO_CLICK)
			end
		end
		clean()
	end)

	it("says in the tooltip that another mob of the same name may be picked", function()
		contains(L().VIGIL_TIP_CLICK, "Click to target")
		contains(L().VIGIL_TIP_CLICK, "the game may pick another one")
		contains(L().VIGIL_CLICK_NOTE, "Only out of combat")
		contains(L().VIGIL_CLICK_NOTE, "may pick another one")
	end)
end)

describe("the mouse over a button", function()
	before_boot(setup)

	it("does what it does over the row: tooltip, highlight, rows that stay still, dragging by the header", function()
		mob(1, 12, { name = "Ashfang Raider" })
		on()
		local line = frame().rows[1]
		Mock.RunScript(button(1), "OnEnter")
		truthy(Mock.ns.Widgets.Tooltip.Owner() == line)
		eq(Mock.ns.Widgets.Tooltip.Lines()[1], "Ashfang Raider, 60")
		local level = Mock.units.Get("m1")
		level.level = 58
		Mock.Advance(3)
		truthy(Mock.ns.Widgets.Tooltip.Owner() == line)
		Mock.RunScript(button(1), "OnLeave")
		isNil(Mock.ns.Widgets.Tooltip.Owner())
		Mock.RunScript(frame().header, "OnDragStart", "LeftButton")
		truthy(frame().moving)
		eq(shownButtons(), 0, "no button stays behind")
		Mock.Advance(1)
		eq(shownButtons(), 0)
		frame():ClearAllPoints()
		frame():SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", 300, 400)
		Mock.RunScript(frame().header, "OnDragStop")
		eq(shownButtons(), 1)
		local _, _, _, x = button(1):GetPoint(1)
		eq(x, 308)
		clean()
	end)
end)

describe("in combat (CK-02, CK-04)", function()
	before_boot(setup)

	for _, first in ipairs({ true, false }) do
		it("no button can be clicked and nothing is written, then they come back: the " .. (first and "event" or "lockdown")
			.. " comes first", function()
			mob(1, 12, { name = "Ashfang Raider" })
			mob(2, 14, { name = "Gloomtide Warden" })
			on()
			eq(shownButtons(), 2)
			Mock.combat.eventFirst = first
			Mock.combat.Enter()
			eq(shownButtons(), 0)
			deepEq(click(1), {})
			Mock.Advance(1)
			Mock.plates.Hide("nameplate1")
			Mock.units.Get("m2").name = "Dustplain Strider"
			truthy(config():Set("char.ui.scale", 1.1))
			truthy(config():Set("char.ui.vigil.pos", { point = "TOPLEFT", relativePoint = "BOTTOMLEFT", x = 300, y = 400 }))
			Mock.Advance(2)
			eq(shownButtons(), 0)
			clean()
			Mock.combat.Leave()
			eq(shownButtons(), 0, "nothing stale while the data are read again")
			Mock.Advance(2)
			eq(shownButtons(), 1)
			deepEq(click(1), { "/targetexact Dustplain Strider" })
			eq(button(1):GetScale(), 1.1)
			clean()
		end)
	end

	it("a part, a panel or a module turned off in combat leaves no button after it", function()
		for _, key in ipairs({ "click.enabled", "proximity.enabled", "enabled" }) do
			for _, first in ipairs({ true, false }) do
				boot(setup)
				mob(1, 12)
				on()
				eq(shownButtons(), 1)
				Mock.combat.eventFirst = first
				Mock.combat.Enter()
				set(key, false)
				Mock.Advance(1)
				Mock.combat.Leave()
				Mock.Advance(2)
				eq(shownButtons(), 0, key)
				eq(button(1):GetAttribute("macrotext"), "", key)
				clean()
				set(key, true)
				Mock.Advance(2)
				eq(shownButtons(), 1, key)
			end
		end
	end)

	it("an unreadable lockdown counts as combat: nothing is made or written", function()
		mob(1, 12)
		InCombatLockdown = function() return Mock.Secret("boolean") end
		C_RestrictedActions.InCombatLockdown = InCombatLockdown
		on()
		isNil(button(1))
		eq(select(2, Secure().TargetButton()), "combat")
		eq(select(2, Secure().SetTarget({}, "Wolf")), "combat")
		eq(select(2, Secure().Place({}, 1, 1, 1, 1, 1, 1)), "combat")
		eq(select(2, Secure().Show({}, true)), "combat")
		contains(table.concat(target().DebugLines(), "\n"), "waiting for the end of the fight")
		InCombatLockdown = function() return false end
		C_RestrictedActions.InCombatLockdown = InCombatLockdown
		Mock.units.Get("m1").distance = 33
		Mock.Advance(1)
		eq(shownButtons(), 1)
		clean()
	end)
end)

describe("no button without its row (CK-05)", function()
	before_boot(setup)

	it("as a ghost, with the nameplates off, in a resting place without rows", function()
		mob(1, 12)
		on()
		eq(shownButtons(), 1)
		Mock.units.Get("player").ghost = true
		Mock.Fire("PLAYER_ALIVE")
		Mock.Advance(1)
		truthy(frame().ghost and frame().ghost:IsShown(), "the line of the ghost is there")
		eq(shownButtons(), 0)
		Mock.units.Get("player").ghost = false
		Mock.Fire("PLAYER_UNGHOST")
		Mock.Advance(1)
		eq(shownButtons(), 1)
		GetCVarBool = function() return false end
		Mock.Advance(1)
		eq(shownButtons(), 0)
		clean()
	end)

	it("with the part, the panel or the module turned off, and back on", function()
		mob(1, 12)
		on()
		for _, key in ipairs({ "click.enabled", "proximity.enabled", "enabled" }) do
			set(key, false)
			eq(shownButtons(), 0, key)
			Mock.Advance(1)
			eq(shownButtons(), 0, key)
			set(key, true)
			Mock.Advance(1)
			eq(shownButtons(), 1, key)
		end
		eq(target().stats.made, 1, "the same button again")
		clean()
	end)

	it("the part off: no button is made and the tooltip says nothing of a click", function()
		set("click.enabled", false)
		mob(1, 12)
		on()
		isNil(button(1))
		panel().EnterRow(1)
		local lines = Mock.ns.Widgets.Tooltip.Lines()
		eq(lines[#lines], L().VIGIL_TIP_LIMIT)
	end)

	it("the switch off: the part is not there", function()
		boot(function(M) setup(M); M.features.clicktarget = false end)
		mob(1, 12)
		on()
		truthy(frame():IsShown())
		isNil(button(1))
		falsy(Mock.ns.Vigil.PartOn("click"))
		falsy(Mock.ns.Features.clicktarget, "switched off")
	end)

	it("a client without the template or the drivers: the panel as before, no button, no line", function()
		for _, take in ipairs({ function(M) M.secure.missing = true end, function(M) M.Remove("RegisterStateDriver") end,
			function(M) M.Remove("UnregisterStateDriver") end }) do
			boot(function(M) setup(M); take(M) end)
			mob(1, 12)
			on()
			truthy(frame():IsShown())
			isNil(button(1))
			panel().EnterRow(1)
			local lines = Mock.ns.Widgets.Tooltip.Lines()
			eq(lines[#lines], L().VIGIL_TIP_LIMIT)
			contains(table.concat(target().DebugLines(), "\n"), "not possible (missing)")
			clean()
		end
	end)
end)

describe("what stays unprotected (CK-03)", function()
	before_boot(setup)

	it("the panel, its rows and every window of the addon; only the buttons are protected", function()
		truthy(config():Set("char.ui.shown", true))
		Mock.ns.Window:Open()
		mob(1, 12)
		mob(2, 14)
		on()
		eq(shownButtons(), 2)
		local count = 0
		for _, f in ipairs(Mock.frames) do
			if f:IsProtected() then
				count = count + 1
				truthy(f == UIParent or f == button(1) or f == button(2), f:GetName() or "a frame without a name")
			end
		end
		eq(count, 3)
		falsy(frame():IsProtected())
		falsy(Mock.ns.Window.frame:IsProtected())
	end)

	it("writes only what changed", function()
		mob(1, 12)
		on()
		local written = target().stats.written
		Mock.Advance(5)
		panel().Redraw()
		eq(target().stats.written, written)
		local real, calls = Mock.ns.Compat.Secure.Show, 0
		Mock.ns.Compat.Secure.Show = function(...) calls = calls + 1 return real(...) end
		panel().Redraw()
		eq(calls, 0)
	end)
end)
