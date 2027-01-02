-- UI/PreAggroLine.lua (SPEC-07 §9.6, PA-01-PA-05; ADR 0003; M13.4): the line of the pre-aggro hint in the Monitor tab
-- in every state of the count, its tooltip, its place in the view, where there is none (switch or setting off, combat,
-- solo, demo, the window closed with *In combat only*), the setting in the Dungeon Focus card, the words in both
-- languages. The count itself is tested in test_pre_aggro.lua.

before_boot(function(M)
	M.features = { preaggro = true, monitor = true, multitarget = true, recording = false }
	M.units.Add("orc", { name = "Orc Grunt", hostile = true })
	M.units.Add("orc2", { name = "Orc Scout", hostile = true })
	M.instance.Set({ type = "party" })
end)

local function ns() return Mock.ns end
local function V() return ns().ThreatList.view end
local function line() return V().preaggro end
local function W() return ns().Window end
local PATH = "account.settings.mobs.preAggro"

local function show(token, key) return Mock.plates.Show(token, key) end

local function on(value)
	ns().Config:Set(PATH, value ~= false)
	Mock.Advance(1)
end

local function open()
	W():Open()
	on()
end

local function shown() return line():IsShown() end
local function text() return line().text:GetText() end
local function tag() return line().tag:IsShown() and line().tag:GetText() or nil end

local function wide()
	V():Layout(900, 320)
end

local function tooltip()
	Mock.RunScript(line(), "OnEnter")
	return table.concat(ns().Widgets.Tooltip.Lines(), "\n")
end

describe("the pre-aggro line (SPEC-07 §9.6)", function()
	it("is off by default: no line until the player asks", function()
		W():Open()
		show("nameplate1", "orc")
		Mock.Advance(2)
		eq(ns().Config:Get(PATH), false)
		falsy(shown())
	end)

	it("counts the plates, says may and hypothesis, and never a name", function()
		show("nameplate1", "orc")
		show("nameplate2", "orc2")
		open()
		wide()
		truthy(shown())
		eq(text(), "2 hostile not in combat · may join a pull")
		eq(tag(), "· hypothesis")
		eq(line():GetHeight(), 20)
		falsy(text():find("Orc", 1, true))
		falsy(tooltip():find("Orc", 1, true))
		eq(#Mock.errors, 0)
	end)

	it("has a singular, and `at least` with unreadable plates", function()
		show("nameplate1", "orc")
		open()
		wide()
		eq(text(), "1 hostile not in combat · may join a pull")
		show("nameplate2", "orc2")
		Mock.plates.Answer("orc2", "combat", "secret")
		Mock.Advance(1)
		eq(text(), "At least 1 hostile not in combat (1 unreadable) · may join a pull")
		eq(tag(), "· hypothesis")
	end)

	it("keeps the line at zero and says it is not a guarantee", function()
		open()
		wide()
		truthy(shown())
		eq(text(), "No hostile out of combat on nameplates · not a guarantee")
		isNil(tag())
		show("nameplate1", "orc")
		show("nameplate2", "orc2")
		Mock.units.Get("orc").combat = true
		Mock.plates.Answer("orc2", "combat", "secret")
		Mock.Advance(1)
		eq(text(), "None counted (1 unreadable) · not a guarantee")
	end)

	it("says the enemy nameplates are off, or why the count is unknown, never a number", function()
		show("nameplate1", "orc")
		Mock.world.plates.enemyShown = false
		open()
		wide()
		eq(text(), "Enemy nameplates are off · nothing to count")
		isNil(tag())
		contains(tooltip(), ns().L.PLATES_KEY_NOTE)
		Mock.world.plates.enemyShown = true
		Mock.plates.Answer("orc", "combat", "secret")
		Mock.Advance(2)
		eq(text(), "Pre-pull: Unknown · Secret value")
		Mock.plates.Answer("orc", "combat", "error")
		Mock.Advance(1)
		eq(text(), "Pre-pull: Unknown · Not available")
		isNil(tag())
	end)

	it("takes the short form in a narrow window, the tooltip keeping the full sentence", function()
		show("nameplate1", "orc")
		show("nameplate2", "orc2")
		open()
		V():Layout(300, 220)
		eq(text(), "2 hostile · may join a pull")
		eq(tag(), "· hypothesis")
		truthy(line().text:GetStringWidth() <= line().text:GetWidth())
		contains(tooltip(), "2 hostile not in combat · may join a pull · hypothesis")
		contains(tooltip(), "Zero does not mean it is safe.")
		contains(tooltip(), "aggro radius")
	end)

	it("chooses the short form again at every draw, not only the first (#182)", function()
		show("nameplate1", "orc")
		show("nameplate2", "orc2")
		open()
		-- the client bounds GetStringWidth by a width set before; the mock's ignores it
		line().text.GetStringWidth = function(self)
			local n = #(self:GetText() or "") * 6
			local width = Mock.GivenWidth(self)
			if width and width > 0 then return math.min(n, width) end
			return n
		end
		V():Layout(300, 220)
		eq(text(), "2 hostile · may join a pull")
		Mock.units.Add("orc3", { name = "Orc Seer", hostile = true })
		show("nameplate3", "orc3")
		Mock.Advance(1)
		eq(text(), "3 hostile · may join a pull")
		wide()
		eq(text(), "3 hostile not in combat · may join a pull", "the full sentence comes back with the room")
		eq(#Mock.errors, 0)
	end)

	it("goes at COMBAT_STARTED and comes back after the fight", function()
		show("nameplate1", "orc")
		open()
		truthy(shown())
		tooltip()
		Mock.combat.Enter()
		falsy(shown())
		falsy(ns().Widgets.Tooltip.IsShown(), "its tooltip goes with it")
		Mock.combat.Leave()
		Mock.Advance(1)
		truthy(shown())
		eq(#Mock.errors, 0)
	end)

	it("is not there solo in the open world, nor in the demo, nor with the setting off", function()
		show("nameplate1", "orc")
		open()
		truthy(shown())
		Mock.instance.Set({ type = "none" })
		ns().PreAggro.OnEvent("PLAYER_ENTERING_WORLD")
		falsy(shown(), "solo outside an instance")
		Mock.instance.Set({ type = "party" })
		ns().PreAggro.OnEvent("PLAYER_ENTERING_WORLD")
		Mock.Advance(1)
		truthy(shown())
		ns().Demo.Start()
		falsy(shown(), "the demo is a fight")
		ns().Demo.Stop()
		Mock.Advance(1)
		truthy(shown())
		ns().Config:Set(PATH, false)
		falsy(shown())
	end)

	it("opens no window of its own with `In combat only`", function()
		ns().Config:Set("account.settings.monitor.show", "combat")
		show("nameplate1", "orc")
		W():Close()
		on()
		Mock.combat.Enter()
		Mock.combat.Leave()
		Mock.Advance(15)
		falsy(W():IsShown(), "closed again after the fight, and the count does not open it")
		eq(#Mock.errors, 0)
	end)

	it("is not even built with the switch off", function()
		boot(function(M) M.features = { preaggro = false, monitor = true, multitarget = true } end)
		W():Open()
		ns().Config:Set(PATH, true)
		Mock.Advance(2)
		isNil(line())
		eq(#Mock.errors, 0)
	end)

	it("has a checkbox in the Dungeon Focus card, only with the switch on", function()
		ns().SettingsWindow.Open()
		local f = ns().SettingsWindow.View().settings
		notNil(f.mobsPreAggro)
		eq(f.mobsPreAggro.label:GetText(), "Count hostile nameplates before a pull")
		falsy(f.mobsPreAggro.control:IsOn())
		f.mobsPreAggro.control:Click()
		eq(ns().Config:Get(PATH), true)
		truthy(ns().PreAggro.active)
		boot(function(M) M.features = { preaggro = false, monitor = true, multitarget = true } end)
		ns().SettingsWindow.Open()
		isNil(ns().SettingsWindow.View().settings.mobsPreAggro)
	end)

	it("speaks Italian", function()
		truthy(ns().Config:Set("account.settings.language", "itIT"))
		ns().Config:Set(PATH, true)
		Mock.Reload()
		show("nameplate1", "orc")
		show("nameplate2", "orc2")
		W():Open()
		Mock.Advance(1)
		wide()
		eq(text(), "2 ostili non in combattimento · potrebbero unirsi a un pull")
		eq(tag(), "· ipotesi")
	end)
end)

describe("the words of the pre-aggro line (PA-02, PA-03)", function()
	local NEVER = {
		enUS = { "will", "safe to", "clear", "nearby", "metre", "meter", "yard" },
		itIT = { "sicuramente", "via libera", "vicin", "metri", "iarde" },
	}
	local MAY = { enUS = "may", itIT = "potre" }

	it("says may, at least and not a guarantee; no certainty and no distance", function()
		for code, never in pairs(NEVER) do
			Mock.WholeLocales()
			local strings = ns().Locale.Strings(code)
			local n = 0
			for key, value in pairs(strings) do
				if key:find("^PREAGGRO_") or key:find("^SET_FOCUS_PREAGGRO") then
					n = n + 1
					for _, word in ipairs(never) do falsy(value:lower():find(word, 1, true), code .. " " .. key .. ": " .. word) end
				end
			end
			truthy(n >= 20, "keys: " .. n)
			for _, key in ipairs({ "PREAGGRO_COUNT", "PREAGGRO_COUNT_ONE", "PREAGGRO_SHORT", "PREAGGRO_SHORT_ONE",
				"PREAGGRO_ATLEAST", "PREAGGRO_ATLEAST_ONE", "PREAGGRO_ATLEAST_SHORT", "PREAGGRO_ATLEAST_SHORT_ONE" }) do
				truthy(strings[key]:lower():find(MAY[code], 1, true), code .. " " .. key)
			end
		end
		contains(ns().Locale.Strings("enUS").PREAGGRO_ATLEAST, "At least")
		contains(ns().Locale.Strings("enUS").PREAGGRO_ZERO, "not a guarantee")
		Mock.WholeLocales()
		contains(ns().Locale.Strings("itIT").PREAGGRO_ATLEAST, "Almeno")
		contains(ns().Locale.Strings("itIT").PREAGGRO_ZERO, "non è una garanzia")
	end)
end)
