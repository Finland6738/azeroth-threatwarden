-- The hint of an enemy behind the camera (M22.3, SPEC-11 §11, §13.4; issue #207): Data/Direction.lua (the worst state
-- among the proximity rows the game says are behind, the hold, the questions, the reasons) and UI/BehindHint.lua of
-- Vigilwarden (the two shapes, the words, the three marks modes, the tooltip line, the card's part). The client's answers
-- are the mock's (Tests/mock/57_nameplates.lua): `behind` on a unit, or Mock.plates.Answer(key, "behind", mode).

local MODULE = "AzerothThreatwarden_Vigilwarden"
local ITEMS = { { 8149, 5 }, { 17626, 10 }, { 4559, 15 }, { 10645, 20 }, { 13289, 25 }, { 835, 30 }, { 18904, 35 },
	{ 4945, 40 }, { 221316, 45 } }

local function L() return Mock.ns.L end
local function PX() return Mock.ns.Proximity end
local function D() return Mock.ns.Direction end
local function hint() return Mock.moduleNs[MODULE].behind end
local function panel() return Mock.moduleNs[MODULE].panel end
local function frame() return hint().frame end
local function config() return Mock.ns.Config end
local function set(key, value) truthy(config():Set("account.settings.vigil." .. key, value), key) end

local function setup(M)
	M.before21 = true
	M.features = { proximity = true, rangebands = true, vigilwarden = true, direction = true, accessibility = true }
	for _, row in ipairs(ITEMS) do M.ranges.Item(row[1], row[2]) end
	M.instance.Set({ type = "party" })
end

-- Level 58 mobs for a level 60 player (radius 18): at 12 yd *may*, at 22 *careful*, at 33 *far*.
local function mob(n, distance, behind, def)
	def = def or {}
	def.hostile, def.distance, def.behind = true, distance, behind == true
	def.name = def.name or ("Grim " .. n)
	def.reaction = def.reaction or 2
	def.level = def.level or 58
	Mock.units.Add("m" .. n, def)
	Mock.plates.Show("nameplate" .. n, "m" .. n)
	return Mock.units.Get("m" .. n)
end

local function on()
	set("proximity.enabled", true)
	set("direction.enabled", true)
	Mock.Advance(1.5)
end

local function shown() return frame() ~= nil and frame():IsShown() end
local function words() return frame().words.fs:GetText() end
local function stateLine() return frame().state.fs:GetText() end
local function stateText(state) return L().VIGIL_BEHIND_STATE:format(state) end
local function ticking() return Mock.ns.Scheduler.IsRunning(D().TICK) end

local function tip(i)
	Mock.RunScript(panel().frame.rows[i], "OnEnter")
	local got = Mock.ns.Widgets.Tooltip.Lines()
	Mock.RunScript(panel().frame.rows[i], "OnLeave")
	return got
end
local function has(lines, text)
	for _, line in ipairs(lines) do if line == text then return true end end
	return false
end

describe("the switch and the settings (SPEC-11 §11.5, VW-08)", function()
	before_boot(setup)

	it("is off by default: the camera is never asked and no frame is made", function()
		mob(1, 12, true)
		set("proximity.enabled", true)
		Mock.Advance(2)
		eq(Mock.plates.behindAsked, 0)
		isNil(D().consumers.hint)
		isNil(hint().frame)
		falsy(ticking())
	end)

	it("with the switch off nothing is asked, listened or shown even with the setting on", function()
		boot(function(M) setup(M); M.features.direction = false end)
		mob(1, 12, true)
		on()
		eq(Mock.plates.behindAsked, 0)
		falsy(ticking())
		isNil(D().State())
		falsy(D().Want("hint", true))
		isNil(D().consumers.hint)
		for _, part in ipairs(Mock.ns.Vigil.Available()) do ne(part.id, "direction") end
	end)

	it("works only with the proximity panel: off, the arc goes and nothing is asked", function()
		mob(1, 12, true)
		on()
		truthy(shown())
		set("proximity.enabled", false)
		falsy(shown())
		isNil(D().consumers.hint)
		falsy(ticking())
		local asked = Mock.plates.behindAsked
		Mock.Advance(2)
		eq(Mock.plates.behindAsked, asked)
		set("proximity.enabled", true)
		Mock.Advance(1.5)
		truthy(shown())
		set("direction.enabled", false)
		falsy(shown())
		isNil(D().consumers.hint)
	end)

	it("needs its switches: without the proximity's there is no part", function()
		boot(function(M) M.features = { vigilwarden = true, direction = true, rangebands = true } end)
		for _, part in ipairs(Mock.ns.Vigil.Available()) do ne(part.id, "direction") end
	end)
end)

describe("which state the arc says (SPEC-11 §11.3)", function()
	before_boot(setup)

	it("is the worst state among the mobs behind the camera", function()
		mob(1, 12, false)     -- may, ahead
		mob(2, 22, true)      -- careful, behind
		on()
		eq(D().State(), "careful")
		eq(stateLine(), stateText(L().VIGIL_STATE_CAREFUL))
		eq(words(), L().VIGIL_BEHIND)
		Mock.units.Get("m1").behind = true
		Mock.Advance(0.4)
		eq(D().State(), "may")
		eq(stateLine(), stateText(L().VIGIL_STATE_MAY))
		eq(#Mock.errors, 0)
	end)

	it("shows nothing for a mob behind that is far, or has no band", function()
		mob(1, 33, true)
		on()
		isNil(D().State())
		falsy(ticking())
		eq(Mock.plates.behindAsked, 0)
		falsy(shown())
		boot(function(M) setup(M); M.ranges.quiet = true end)
		Mock.units.Add("m1", { hostile = true, reaction = 2, level = 58, behind = true })
		Mock.plates.Show("nameplate1", "m1")
		on()
		isNil(D().State())
		eq(Mock.plates.behindAsked, 0)
	end)

	it("asks at most 12 plates a step, and stops at the first yes", function()
		for i = 1, 20 do mob(i, 22, false) end
		on()
		set("proximity.enabled", true)
		Mock.Advance(2)
		eq(select(2, PX().Rows()), 20)
		Mock.ns.Scheduler.Stop(D().TICK)
		local before = Mock.plates.behindAsked
		D().Step()
		eq(Mock.plates.behindAsked - before, 12)
		Mock.units.Get("m1").behind = true
		before = Mock.plates.behindAsked
		D().Step()
		eq(Mock.plates.behindAsked - before, 1)
		eq(D().State(), "careful")
	end)

	it("never registers the game's camera event and never writes a CVar", function()
		mob(1, 12, true)
		on()
		falsy(Mock.ns.addon.registeredEvents and Mock.ns.addon.registeredEvents.NAME_PLATE_UNIT_BEHIND_CAMERA_CHANGED)
		isNil(SetCVar)
	end)
end)

describe("the hold (SPEC-11 §11.3)", function()
	before_boot(setup)

	local function stopped()
		Mock.ns.Scheduler.Stop(D().TICK)
	end

	it("appears and gets worse at once, goes or gets milder after two equal steps", function()
		local first = mob(1, 12, false)
		local second = mob(2, 22, false)
		on()
		isNil(D().State())
		stopped()
		second.behind = true
		D().Step()
		eq(D().State(), "careful", "appears at once")
		first.behind = true
		D().Step()
		eq(D().State(), "may", "worse at once")
		first.behind = false
		D().Step()
		eq(D().State(), "may", "one step is not enough")
		D().Step()
		eq(D().State(), "careful", "milder after two")
		second.behind = false
		D().Step()
		eq(D().State(), "careful")
		D().Step()
		isNil(D().State(), "gone after two")
		falsy(shown())
	end)

	it("does not flicker while a mob is on the edge", function()
		local one = mob(1, 12, true)
		on()
		stopped()
		for _ = 1, 6 do
			one.behind = false
			D().Step()
			eq(D().State(), "may")
			one.behind = true
			D().Step()
			eq(D().State(), "may")
		end
	end)

	it("a different milder answer starts the count again", function()
		local first = mob(1, 12, true)
		local second = mob(2, 22, true)
		on()
		eq(D().State(), "may")
		stopped()
		first.behind = false
		D().Step()          -- careful, once
		second.behind = false
		D().Step()          -- none, once
		eq(D().State(), "may")
		D().Step()          -- none, twice
		isNil(D().State())
	end)
end)

describe("answers that cannot be read (DR-05)", function()
	before_boot(setup)

	it("secret, nil, failing and missing give no arc, and the tooltip says unknown with the reason", function()
		mob(1, 12, true)
		local reasons = { secret = "WHY_SECRET", ["nil"] = "VIGIL_WHY_NO_ANSWER", error = "VIGIL_WHY_NO_ANSWER" }
		on()
		for _, mode in ipairs({ "secret", "nil", "error" }) do
			Mock.plates.Answer("m1", "behind", mode)
			Mock.Advance(1)
			isNil(D().State(), mode)
			falsy(shown(), mode)
			local lines = tip(1)
			truthy(has(lines, L().VIGIL_TIP_BEHIND_UNKNOWN:format(L()[reasons[mode]])), mode)
			falsy(has(lines, L().VIGIL_TIP_BEHIND), mode)
			Mock.plates.Answer("m1", "behind", nil)
		end
		Mock.Advance(1)
		eq(D().State(), "may")
		truthy(D().stats.secret > 0)
		truthy(D().stats["nil"] > 0)
		truthy(D().stats.error > 0)
		eq(#Mock.errors, 0)
	end)

	it("a client without the question shows nothing", function()
		boot(function(M)
			setup(M)
			M.Remove("C_NamePlateManager.IsNamePlateUnitBehindCamera")
		end)
		mob(1, 12, true)
		on()
		isNil(D().State())
		falsy(shown())
		truthy(has(tip(1), L().VIGIL_TIP_BEHIND_UNKNOWN:format(L().WHY_MISSING)))
	end)
end)

describe("when it says nothing at all (DR-06)", function()
	before_boot(setup)

	it("goes at once when the fight starts, and asks nothing during it", function()
		mob(1, 12, true)
		on()
		truthy(shown())
		Mock.combat.Enter()
		falsy(shown(), "at once")
		isNil(D().State())
		local asked = Mock.plates.behindAsked
		Mock.Advance(3)
		eq(Mock.plates.behindAsked, asked)
		isNil(D().Of("nameplate1"))
		Mock.combat.Leave()
		Mock.Advance(1.5)
		truthy(shown())
	end)

	it("says nothing while the player's own flag says combat, and is back when the flag goes, with no event", function()
		mob(1, 12, true)
		on()
		Mock.units.Get("player").combat = true
		Mock.Advance(0.4)
		isNil(D().State())
		falsy(shown())
		isNil(D().Of("nameplate1"))
		Mock.units.Get("player").combat = false
		Mock.Advance(0.4)
		eq(D().State(), "may")
		truthy(shown())
	end)

	it("says nothing as a ghost or in the demo", function()
		mob(1, 12, true)
		on()
		truthy(shown())
		Mock.ns.Demo.Start()
		falsy(shown(), "demo")
		Mock.ns.Demo.Stop()
		Mock.Advance(1.5)
		truthy(shown())
		Mock.units.Get("player").ghost = true
		Mock.Advance(1.5)
		falsy(shown(), "ghost")
	end)

	it("says nothing with the game's enemy nameplates off", function()
		mob(1, 12, true)
		on()
		truthy(shown())
		Mock.world.plates.enemyShown = false
		Mock.Advance(1.5)
		falsy(shown())
	end)
end)

describe("the arc and its words (SPEC-11 §11.4, ui-style §3.14)", function()
	before_boot(setup)

	local function colour(region, fontString)
		if fontString then return region:GetTextColor() end
		return region:GetVertexColor()
	end

	it("is made at the first arc, centred below the middle of the screen, and takes no mouse", function()
		mob(1, 33, true)
		on()
		isNil(frame())
		mob(2, 22, true)
		Mock.Advance(1)
		truthy(frame())
		falsy(frame():IsMouseEnabled())
		eq(frame():GetWidth(), 160)
		eq(frame():GetHeight(), 74)
		local point, relativeTo, relativePoint, x, y = frame():GetPoint(1)
		eq(point, "TOP")
		eq(relativeTo, UIParent)
		eq(relativePoint, "CENTER")
		eq(x, 0)
		eq(y, -180)
		set("direction.y", -250)
		eq(select(5, frame():GetPoint(1)), -250)
	end)

	it("draws the thin cell of Careful and the thick one of May pull, in the dark colours of the theme", function()
		local first = mob(1, 12, false)
		mob(2, 22, true)
		on()
		local Theme, Assets = Mock.ns.Theme, Mock.ns.Assets
		truthy(frame().arc:IsShown())
		deepEq(Mock.Look(frame().arc).texCoord, { Assets.BehindCoords("careful") })
		for _, theme in ipairs({ "nebula", "aurora", "warden" }) do
			truthy(config():Set("account.settings.theme", theme))
			local r, g, b = Theme.Color("near-careful", "nebula")
			local ar, ag, ab = colour(frame().arc)
			deepEq({ ar, ag, ab }, { r, g, b }, theme)
			local tr, tg, tb = colour(frame().words.fs, true)
			local wr, wg, wb = Theme.Color("text-1", "nebula")
			deepEq({ tr, tg, tb }, { wr, wg, wb }, theme)
		end
		first.behind = true
		Mock.Advance(0.4)
		deepEq(Mock.Look(frame().arc).texCoord, { Assets.BehindCoords("may") })
		local r, g, b = Theme.Color("near-may", "nebula")
		deepEq({ colour(frame().arc) }, { r, g, b, 1 })
		-- the halo: four copies of each line, in the dark background
		eq(#frame().words.copies, 4)
		eq(#frame().state.copies, 4)
		eq(frame().words.copies[1]:GetText(), L().VIGIL_BEHIND)
		eq(#Mock.errors, 0)
	end)

	it("follows the colour palettes", function()
		mob(1, 12, true)
		on()
		truthy(config():Set("account.settings.palette", "redgreen"))
		local r, g, b = Mock.ns.Theme.Color("near-may", "nebula")
		local ar, ag, ab = frame().arc:GetVertexColor()
		deepEq({ ar, ag, ab }, { r, g, b })
		local standard = Mock.ns.Theme.NEAR_PALETTES.standard.dark["near-may"]
		truthy(ar ~= standard[1] or ag ~= standard[2] or ab ~= standard[3])
	end)

	it("in words only there is no arc and the two lines move up by its height", function()
		mob(1, 12, true)
		on()
		local function top() return select(5, frame().words.fs:GetPoint(1)) end
		local withArc = top()
		truthy(config():Set("account.settings.marks", "text"))
		falsy(frame().arc:IsShown())
		truthy(shown())
		eq(top() - withArc, 42)
		eq(words(), L().VIGIL_BEHIND)
		eq(stateLine(), stateText(L().VIGIL_STATE_MAY))
		truthy(config():Set("account.settings.marks", "icons"))
		truthy(frame().arc:IsShown())
		eq(top(), withArc)
		eq(stateLine(), stateText(L().VIGIL_STATE_MAY), "icons only keeps the words: they carry the category")
	end)

	it("never says behind you, left, right, ahead or safe", function()
		for key, value in pairs(L()) do
			if type(value) == "string" and (key:find("^VIGIL_BEHIND") or key:find("^VIGIL_DIRECTION")
				or key:find("^VIGIL_TIP_BEHIND") or key == "WHY_OFF_DIRECTION") then
				local low = value:lower()
				for _, word in ipairs({ "behind you", " left", "right", "ahead", "safe", "clear" }) do
					falsy(low:find(word, 1, true), key .. ": " .. word)
				end
			end
		end
	end)
end)

describe("the tooltip of a row (SPEC-11 §11.4)", function()
	before_boot(setup)

	it("says behind the camera now, after the margin, and nothing for a no", function()
		local one = mob(1, 12, true)
		on()
		local lines = tip(1)
		truthy(has(lines, L().VIGIL_TIP_BEHIND))
		local margin, behind
		for i, line in ipairs(lines) do
			if line == L().VIGIL_TIP_INSIDE then margin = i end
			if line == L().VIGIL_TIP_BEHIND then behind = i end
		end
		truthy(margin and behind and behind > margin)
		one.behind = false
		falsy(has(tip(1), L().VIGIL_TIP_BEHIND))
		falsy(has(tip(1), L().VIGIL_TIP_BEHIND_UNKNOWN:format(L().VIGIL_WHY_NO_ANSWER)))
	end)

	it("has no line with the part off, and asks nothing", function()
		mob(1, 12, true)
		set("proximity.enabled", true)
		Mock.Advance(1.5)
		local asked = Mock.plates.behindAsked
		falsy(has(tip(1), L().VIGIL_TIP_BEHIND))
		eq(Mock.plates.behindAsked, asked)
	end)
end)

describe("the card (SPEC-11 §11.4, §11.5)", function()
	before_boot(setup)

	local function open()
		Mock.ns.Window:OpenPage("settings")
		local view = Mock.ns.SettingsWindow.View()
		view:Refresh()
		return view.settings, view
	end

	it("has the switch off, the note of what it cannot see and the height", function()
		local f = open()
		truthy(f.vigilDirection)
		truthy(f.vigilDirectionY)
		eq(config():Get("account.settings.vigil.direction.enabled"), false)
		falsy(f.vigilOffscreen:IsShown(), "the game's option is on: nothing to say")
	end)

	it("says the game's option is off, or unknown with the reason, never off when it cannot be read", function()
		Mock.world.plates.offscreen = false
		local f, view = open()
		truthy(f.vigilOffscreen:IsShown())
		eq(f.vigilOffscreen:GetText(), L().VIGIL_DIRECTION_OFFSCREEN)
		for mode, word in pairs({ secret = "WHY_SECRET", none = "VIGIL_WHY_NO_ANSWER", error = "VIGIL_WHY_NO_ANSWER" }) do
			Mock.world.plates.offscreen = mode
			view:Refresh()
			eq(f.vigilOffscreen:GetText(), L().VIGIL_DIRECTION_OFFSCREEN_UNKNOWN:format(L()[word]), mode)
		end
		eq(#Mock.errors, 0)
	end)

	it("is not there with the switch off", function()
		boot(function(M) setup(M); M.features.direction = false end)
		local f = open()
		isNil(f.vigilDirection)
		isNil(f.vigilOffscreen)
	end)
end)

describe("diagnostics and cost", function()
	before_boot(setup)

	it("counts in /atw debug, with the reasons and the game's option, never a token", function()
		mob(1, 12, true)
		on()
		local text = table.concat(D().DebugLines(), "\n")
		contains(text, "Direction: on · behind may · asked ")
		contains(text, "offscreen plates on")
		falsy(text:find("nameplate", 1, true))
		Mock.world.plates.offscreen = false
		contains(D().DebugLines()[1], "offscreen plates off")
		for _, mode in ipairs({ "none", "secret", "error" }) do
			Mock.world.plates.offscreen = mode
			contains(D().DebugLines()[1], "offscreen plates unknown", mode)
		end
		Mock.plates.Answer("m1", "behind", "secret")
		Mock.Advance(1)
		contains(D().DebugLines()[1], "secret ")
		contains(table.concat(hint().DebugLines(), "\n"), "behind hint:")
	end)

	it("a step costs at most 10 000 instructions and allocates nothing after the warm-up", function()
		for i = 1, 20 do mob(i, 22, false) end
		on()
		Mock.Advance(2)
		Mock.ns.Scheduler.Stop(D().TICK)
		-- the client's answers constant, as for the proximity: what is measured is the addon
		C_NamePlateManager.IsNamePlateUnitBehindCamera = function() return false end
		UnitAffectingCombat = function() return false end
		D().Step()
		local cost = T.instructions(D().Step)
		T.log(("one step, 12 questions: %d instructions"):format(cost))
		truthy(cost <= 7900, "instructions: " .. cost)   -- M28.3, the mock not counted: 10 000; main 4 800 -> now 2 700
		local grown = math.huge
		for _ = 1, 3 do
			collectgarbage("collect")
			collectgarbage("stop")
			D().Step()
			local before = collectgarbage("count")
			for _ = 1, 50 do D().Step() end
			grown = math.min(grown, collectgarbage("count") - before)
			collectgarbage("restart")
		end
		truthy(grown * 1024 / 50 <= 48, "bytes a step: " .. grown * 1024 / 50)
	end)
end)
