-- The pool alert's window (M24.6, SPEC-12 §2.4-§2.6, ui-style §3.16): UI/PoolAlert.lua of Vigilwarden and its group in
-- the *Vigilwarden* card. The data are tested in test_pool_watch.lua; here: what the window says (always *may* and
-- *hypothesis*, never a state colour, never *safe*), the chevrons and the animations, moving it with the mouse and the
-- keys, its sizes and place, combat, /atw reset, the word in every language and the card.

local ON = "account.settings.vigil.pool.enabled"
local SIZE = "account.settings.vigil.pool.size"
local POS = "char.ui.vigil.pool.pos"
local MODULE = "AzerothThreatwarden_Vigilwarden"
local HOLY, FIRE, NATURE, FROST, SHADOW, ARCANE = 2, 4, 8, 16, 32, 64

local function L() return Mock.ns.L end
local function cfg() return Mock.ns.Config end
local function set(path, value) truthy(cfg():Set(path, value), path) end
local function pool() return Mock.moduleNs[MODULE].pool end
local function frame() return pool().frame end
local function shown() return frame() ~= nil and frame():IsShown() end
local function text(fs) return fs:GetText() end
local function filled()
	local n = 0
	for _, seg in ipairs(frame().segments) do
		if seg.full:IsShown() then n = n + 1 end
	end
	return n
end
local function lit()
	local n = 0
	for _, chevron in ipairs(frame().left) do
		if chevron:GetAlpha() == 1 then n = n + 1 end
	end
	return n
end

-- `n` fire hits a second apart, then a frame so that the event of the Bus arrives.
local function hits(n, school)
	for i = 1, n do
		if i > 1 then Mock.Advance(1) end
		Mock.combat.Hit({ school = school or FIRE })
	end
	Mock.Advance(0.02)
end

local function on()
	set(ON, true)
	Mock.Advance(0.02)
end

local function point()
	local p, rel, relPoint, x, y = frame():GetPoint(1)
	return p, relPoint, x, y
end
-- The centre in UIParent's units.
local function centre()
	local _, _, x, y = point()
	return x * frame():GetScale(), y * frame():GetScale()
end
-- The whole window inside the screen.
local function inside()
	local x, y = centre()
	local s = frame():GetScale()
	local w, h = frame():GetWidth() * s, frame():GetHeight() * s
	truthy(x - w / 2 >= -0.01 and x + w / 2 <= UIParent:GetWidth() + 0.01, "inside, across: " .. x)
	truthy(y - h / 2 >= -0.01 and y + h / 2 <= UIParent:GetHeight() + 0.01, "inside, up and down: " .. y)
end

local function unlock()
	truthy(pool().Unlock())
	Mock.Advance(0.02)
end
local function press(key) return Mock.PressKey(frame(), key) end

before_boot(function(M) M.features = { poolalert = true } end)

describe("the part and its switches (SPEC-12 §2.6, §3.1)", function()
	it("is off by default: no frame, no consumer, nothing registered", function()
		isNil(frame())
		isNil(Mock.ns.PoolWatch.consumers.alert)
		eq(Mock.Listeners("UNIT_COMBAT"), 0)
		hits(4)
		isNil(frame())
	end)

	it("asks for the alert while on, with no frame before the first alert; off, it lets it go and hides", function()
		on()
		truthy(Mock.ns.PoolWatch.consumers.alert)
		truthy(Mock.ns.PoolWatch.Listening())
		isNil(frame(), "never at startup")
		hits(3)
		truthy(shown())
		set(ON, false)
		falsy(shown())
		isNil(Mock.ns.PoolWatch.consumers.alert)
		falsy(Mock.ns.PoolWatch.Listening())
	end)

	it("stops with Vigilwarden's own setting and starts again", function()
		on()
		hits(3)
		set("account.settings.vigil.enabled", false)
		falsy(shown())
		falsy(Mock.ns.PoolWatch.Listening())
		set("account.settings.vigil.enabled", true)
		truthy(Mock.ns.PoolWatch.Listening())
	end)

	it("is not there with the switch off", function()
		boot(function(M) M.features = { poolalert = false }
			M.saved = { AzerothThreatwardenDB = { schema = 9, settings = { vigil = { pool = { enabled = true } } } } }
		end)
		hits(4)
		isNil(pool().frame)
		eq(Mock.Listeners("UNIT_COMBAT"), 0)
		falsy(pool().Unlock())
	end)
end)

describe("what the window says (SPEC-12 §2.4, PW-01, PW-02)", function()
	it("says MOVE!, that it may be a pool, the school, the hits in a row and 'hypothesis'", function()
		on()
		hits(3)
		truthy(shown())
		eq(text(frame().word), "MOVE!")
		eq(text(frame().why), "You may be standing in a pool")
		eq(text(frame().foot), "Fire · 3 hits in a row")
		eq(text(frame().category), "hypothesis")
		eq(filled(), 3)
		truthy(frame().icon:IsShown())
		deepEq(Mock.Look(frame().icon).texCoord, { Mock.ns.Assets.IconCoords("school-fire") })
		eq(frame():GetWidth(), 320)
		truthy(math.abs(frame():GetHeight() - 124) <= 6, "about 124: " .. frame():GetHeight())
		eq(frame():GetFrameStrata(), "HIGH")
		eq(frame():GetParent(), UIParent)
	end)

	it("names each school with its own icon", function()
		for _, case in ipairs({ { HOLY, "Holy", "school-holy" }, { NATURE, "Nature", "school-nature" },
			{ FROST, "Frost", "school-frost" }, { SHADOW, "Shadow", "school-shadow" }, { ARCANE, "Arcane", "school-arcane" },
			{ FIRE + FROST, "Magic", "school-mixed" } }) do
			boot(function(M) M.features = { poolalert = true } end)
			on()
			hits(3, case[1])
			eq(text(frame().foot), case[2] .. " · 3 hits in a row")
			deepEq(Mock.Look(frame().icon).texCoord, { Mock.ns.Assets.IconCoords(case[3]) })
		end
	end)

	it("fills one segment a hit and says 6+ beyond six", function()
		on()
		hits(3)
		for n = 4, 6 do
			Mock.Advance(1)
			hits(1)
			eq(filled(), n)
			eq(text(frame().foot), ("Fire · %d hits in a row"):format(n))
		end
		Mock.Advance(1)
		hits(1)
		eq(filled(), 6)
		eq(text(frame().foot), "Fire · 6+ hits in a row")
	end)

	it("turns quiet when the hits stop, and then goes", function()
		on()
		hits(3)
		Mock.Advance(2.6)
		eq(text(frame().word), "Hits stopped")
		eq(text(frame().why), "No new hit for 2 seconds")
		eq(text(frame().category), "hypothesis")
		eq(filled(), 3)
		eq(frame().edge.token, "text-3")
		eq(lit(), 0)
		Mock.Advance(2)
		Mock.FinishAnimations()
		falsy(shown())
	end)

	it("says 'hypothesis' and *may* with every value of Marks; *Words only* has no chevron and no school icon", function()
		boot(function(M) M.features = { poolalert = true, accessibility = true } end)
		on()
		hits(3)
		for _, marks in ipairs({ "both", "icons", "text" }) do
			set("account.settings.marks", marks)
			eq(text(frame().why), "You may be standing in a pool", marks)
			eq(text(frame().category), "hypothesis", marks)
			local bare = marks == "text"
			eq(frame().left[1]:IsShown(), not bare, marks)
			eq(frame().right[3]:IsShown(), not bare, marks)
			eq(frame().icon:IsShown(), not bare, marks)
			eq(text(frame().foot), "Fire · 3 hits in a row", marks)
		end
	end)

	it("never takes a state colour and never says safe", function()
		local used = {}
		local Theme = Mock.ns.Theme
		for _, name in ipairs({ "Tint", "Fill", "Text", "Paint" }) do
			local real = Theme[name]
			Theme[name] = function(region, a, b, ...)
				used[#used + 1] = name == "Paint" and b or a
				return real(region, a, b, ...)
			end
		end
		on()
		hits(5)
		Mock.Advance(2.6)
		unlock()
		truthy(#used > 10)
		for _, token in ipairs(used) do falsy(tostring(token):find("state", 1, true), token) end
		for _, key in ipairs({ "POOL_MOVE", "POOL_WHY", "POOL_OVER", "POOL_OVER_WHY", "VIGIL_POOL", "VIGIL_POOL_NOTE" }) do
			for _, word in ipairs({ "safe", "clear", "sicuro", "salvo" }) do
				falsy(L()[key]:lower():find(word, 1, true), key)
			end
		end
	end)

	it("takes no click and no key while locked", function()
		on()
		hits(3)
		falsy(frame():IsMouseEnabled())
		falsy(frame():IsKeyboardEnabled())
		truthy(Mock.PressKey(frame(), "LEFT"), "the key reaches the game")
		isNil(frame().handle, "no handle before the first unlock")
	end)

	it("is drawn again with the new colours of a theme", function()
		on()
		hits(3)
		Mock.ns.Theme.Apply("aurora")
		local r, g, b = Mock.ns.Theme.Color("warn", "aurora")
		near((frame().edge:GetVertexColor()), r, 1e-6)
		near(select(2, frame().word:GetTextColor()), g, 1e-6)
	end)
end)

describe("the movement (SPEC-12 §2.4)", function()
	it("lights the chevrons one after the other in 260 ms, at most twice a second, and never blinks", function()
		on()
		hits(2)
		Mock.Advance(1)
		Mock.combat.Hit({ school = FIRE })
		Mock.Advance(0.02)
		eq(lit(), 1, "the inner one first")
		Mock.Advance(0.13)
		eq(lit(), 2)
		Mock.Advance(0.13)
		eq(lit(), 3)
		isNil(frame().waver:GetScript("OnUpdate"), "nothing runs once lit")
		local waves = pool().stats.waves
		Mock.Advance(0.15)
		Mock.combat.Hit({ school = FIRE })
		Mock.Advance(0.02)
		eq(pool().stats.waves, waves, "under half a second since the last one")
		eq(lit(), 3)
		Mock.Advance(0.6)
		Mock.combat.Hit({ school = FIRE })
		Mock.Advance(0.02)
		eq(pool().stats.waves, waves + 1)
	end)

	it("stands still with the animations off: all lit, no update, comes and goes at once", function()
		set("account.settings.animations", false)
		on()
		hits(3)
		truthy(shown())
		eq(lit(), 3)
		isNil(frame().waver:GetScript("OnUpdate"))
		Mock.Advance(1)
		hits(1)
		eq(lit(), 3)
		Mock.Advance(2.4)
		truthy(shown(), "hits stopped")
		Mock.Advance(2)
		falsy(shown(), "gone with no fade")
		eq(pool().stats.waves, 0)
	end)

	it("fades away with the animations on, and a new alert stops the fade", function()
		on()
		hits(3)
		Mock.Advance(2.6)
		Mock.Advance(1.6)
		truthy(shown(), "still fading")
		truthy(frame().going)
		hits(3)
		truthy(shown())
		falsy(frame().going)
		eq(frame():GetAlpha(), 1)
		Mock.FinishAnimations()
		truthy(shown(), "the old fade does not hide it")
	end)
end)

describe("the place and the size (SPEC-12 §2.4)", function()
	it("starts 200 points above the middle, over the character", function()
		on()
		hits(3)
		local x, y = centre()
		near(x, UIParent:GetWidth() / 2, 1e-6)
		near(y, UIParent:GetHeight() / 2 + 200, 1e-6)
		local p, relPoint = point()
		eq(p, "CENTER")
		eq(relPoint, "BOTTOMLEFT")
	end)

	it("has three sizes; a change of size does not move the centre", function()
		on()
		hits(3)
		local x, y = centre()
		for id, scale in pairs({ small = 0.8, medium = 1, large = 1.25 }) do
			set(SIZE, id)
			eq(frame():GetScale(), scale, id)
			local nx, ny = centre()
			near(nx, x, 1e-6)
			near(ny, y, 1e-6)
		end
	end)

	it("stays on the screen in the three sizes at two interface scales", function()
		on()
		hits(3)
		for _, screen in ipairs({ { 1920, 1080 }, { 1024, 576 } }) do
			UIParent:SetSize(screen[1], screen[2])
			for _, corner in ipairs({ { -500, -500 }, { 5000, 5000 }, { -500, 5000 }, { 5000, -500 } }) do
				set(POS, { point = "CENTER", relativePoint = "BOTTOMLEFT", x = corner[1], y = corner[2] })
				for _, id in ipairs({ "small", "medium", "large" }) do
					set(SIZE, id)
					Mock.ns.Bus.Emit("DISPLAY_CHANGED")
					inside()
				end
			end
		end
	end)
end)

describe("moving it (SPEC-12 §2.4)", function()
	before_boot(function(M) M.features = { poolalert = true } end)

	it("unlocks only out of combat: a dashed edge, a handle, a sample with 'hypothesis', the mouse and the keys", function()
		on()
		Mock.combat.Enter()
		falsy(pool().Unlock())
		isNil(frame())
		Mock.combat.Leave()
		unlock()
		truthy(shown())
		truthy(frame():IsMouseEnabled())
		truthy(frame():IsKeyboardEnabled())
		truthy(frame().dashes:IsShown())
		truthy(frame().handle:IsShown())
		eq(text(frame().handle.text), "Drag me where you want")
		eq(text(frame().word), "MOVE!")
		eq(text(frame().why), "You may be standing in a pool")
		eq(text(frame().foot), "Fire · 4 hits in a row")
		eq(text(frame().category), "hypothesis")
		eq(filled(), 4)
		eq(lit(), 3)
	end)

	it("moves with the arrows, 8 points or 1 with Shift, and Enter locks it and saves it", function()
		on()
		unlock()
		local x, y = centre()
		falsy(press("LEFT"), "the key does not reach the game")
		falsy(press("UP"))
		local nx, ny = centre()
		near(nx, x - 8, 1e-6)
		near(ny, y + 8, 1e-6)
		Mock.modifiers.shift = true
		falsy(press("RIGHT"))
		falsy(press("DOWN"))
		Mock.modifiers.shift = false
		nx, ny = centre()
		near(nx, x - 7, 1e-6)
		near(ny, y + 7, 1e-6)
		truthy(press("W"), "any other key reaches the game")
		isNil(cfg():Get(POS), "not saved until it is locked")
		falsy(press("ENTER"))
		falsy(pool().Unlocked())
		falsy(frame():IsMouseEnabled())
		falsy(frame():IsKeyboardEnabled())
		falsy(shown(), "no alert: it goes")
		local pos = cfg():Get(POS)
		eq(pos.point, "CENTER")
		near(pos.x, x - 7, 1e-6)
		near(pos.y, y + 7, 1e-6)
		hits(3)
		local ax, ay = centre()
		near(ax, pos.x, 1e-6)
		near(ay, pos.y, 1e-6)
	end)

	it("locks with Esc too", function()
		on()
		unlock()
		press("LEFT")
		falsy(press("ESCAPE"), "Esc does not close the window under it")
		falsy(pool().Unlocked())
		notNil(cfg():Get(POS))
	end)

	it("is dragged with the mouse, by the window or by its handle, and kept on the screen", function()
		on()
		unlock()
		for _, grip in ipairs({ frame(), frame().handle }) do
			Mock.RunScript(grip, "OnDragStart", "LeftButton")
			truthy(frame().moving)
			frame():ClearAllPoints()
			frame():SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", 100, 500)
			Mock.RunScript(grip, "OnDragStop")
			falsy(frame().moving)
			local x, y = centre()
			near(x, 100 + 160, 1e-6)
			near(y, 500 - frame():GetHeight() / 2, 1e-6)
		end
		Mock.RunScript(frame(), "OnDragStart", "LeftButton")
		frame():ClearAllPoints()
		frame():SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", -900, 5000)
		Mock.RunScript(frame(), "OnDragStop")
		inside()
		truthy(pool().Lock())
		inside()
		notNil(cfg():Get(POS))
	end)

	it("locks and saves when a fight starts, also in the frame of PLAYER_REGEN_DISABLED", function()
		on()
		unlock()
		press("LEFT")
		Mock.combat.eventFirst = true
		Mock.combat.Enter()
		falsy(pool().Unlocked())
		falsy(frame():IsMouseEnabled())
		falsy(frame():IsKeyboardEnabled())
		falsy(shown())
		notNil(cfg():Get(POS))
		eq(Mock.blocked, 0, "no protected call in the fight")
		falsy(pool().Unlock())
	end)

	it("puts the handle under the window at the top of the screen", function()
		on()
		unlock()
		eq(frame().handle.below, false)
		for _ = 1, 100 do press("UP") end
		eq(frame().handle.below, true)
		inside()
	end)

	it("shows a real alert in place of the sample while unlocked", function()
		on()
		unlock()
		hits(3, FROST)
		eq(text(frame().foot), "Frost · 3 hits in a row")
		truthy(pool().Unlocked())
		truthy(frame().dashes:IsShown())
		Mock.Advance(5)
		Mock.FinishAnimations()
		truthy(shown(), "back to the sample")
		eq(text(frame().foot), "Fire · 4 hits in a row")
	end)

	it("locks when the part stops", function()
		on()
		unlock()
		press("LEFT")
		set(ON, false)
		falsy(pool().Unlocked())
		falsy(shown())
		notNil(cfg():Get(POS))
		falsy(pool().Unlock())
	end)

	it("goes back with /atw reset and with Starting position", function()
		on()
		unlock()
		press("LEFT")
		press("ENTER")
		notNil(cfg():Get(POS))
		Mock.Slash("/atw reset")
		Mock.Advance(0.1)
		isNil(cfg():Get(POS))
		hits(3)
		local x = centre()
		near(x, UIParent:GetWidth() / 2, 1e-6)
		unlock()
		press("LEFT")
		press("LEFT")
		pool().ResetPosition()
		near((centre()), UIParent:GetWidth() / 2, 1e-6)
		pool().Lock()
		isNil(cfg():Get(POS))
		-- a place moved to and not saved goes with /atw reset too
		unlock()
		press("LEFT")
		Mock.Slash("/atw reset")
		Mock.Advance(0.1)
		near((centre()), UIParent:GetWidth() / 2, 1e-6)
		pool().Lock()
		isNil(cfg():Get(POS))
	end)
end)

describe("the word in every language (SPEC-12 §2.4)", function()
	-- The mock measures 6 points a character whatever the font: here the width follows the font's size, as if a
	-- character were half an em (tools/check_fonts.py measures with the real fonts).
	local function measure()
		local strings = Mock.ui.kinds.FontString.methods
		local real = strings.GetStringWidth
		strings.GetStringWidth = function(self)
			local font = self:GetFontObject()
			if font and font:GetFont() then return Mock.TextWidth(self:GetText() or "") * select(2, font:GetFont()) / 12 end
			return real(self)
		end
	end

	local CODES = { "csCZ", "daDK", "deDE", "elGR", "enUS", "esES", "fiFI", "frFR", "huHU", "idID", "itIT", "jaJP", "koKR",
		"nbNO", "nlNL", "plPL", "ptBR", "roRO", "ruRU", "svSE", "trTR", "ukUA", "viVN", "zhCN", "zhTW" }

	it("takes the largest font that fits between the chevrons, in all 25", function()
		local sizes = {}
		for _, code in ipairs(CODES) do
			boot(function(M)
				M.features = { poolalert = true }
				M.saved = { AzerothThreatwardenDB = { schema = 9, settings = { language = code } } }
				-- a client whose game fonts draw the languages the addon has none for
				if code == "koKR" or code == "zhCN" or code == "zhTW" then M.player.locale = code end
			end)
			eq(Mock.ns.Locale.Active(), code)
			measure()
			on()
			unlock()
			local word = frame().word
			local room = pool().WORD_ROOM
			truthy(word:GetStringWidth() <= room, code .. ": " .. word:GetText() .. " " .. word:GetStringWidth())
			sizes[code] = select(2, word:GetFontObject():GetFont())
			-- the word it takes is the largest that fits
			local larger = { [28] = 34, [24] = 28 }
			local up = larger[sizes[code]]
			if up then truthy(Mock.TextWidth(word:GetText()) * up / 12 > room, code .. ": " .. up .. " would fit") end
		end
		eq(sizes.enUS, 34)
	end)
end)

describe("the card (SPEC-12 §2.6)", function()
	local function open()
		Mock.ns.addon.Window:OpenPage("settings")
		local view = Mock.ns.addon.SettingsWindow.View()
		view:Refresh()
		return view.settings, view
	end

	it("is the last group of Vigilwarden's card: the alert, its size, moving it, and what it is", function()
		local f = open()
		eq(f.vigilPool.label:GetText(), "Alert: damage under your feet")
		falsy(f.vigilPool.control:IsOn(), "off by default")
		falsy(f.vigilPoolSize.control.buttons.small:IsEnabled())
		falsy(f.vigilPoolMove:IsEnabled())
		falsy(f.vigilPoolReset:IsEnabled())
		falsy(f.vigilPoolWarn:IsShown())
		f.vigilPool.control:Click()
		truthy(cfg():Get(ON))
		f = open()
		truthy(f.vigilPoolMove:IsEnabled())
		truthy(f.vigilPoolReset:IsEnabled())
		f.vigilPoolSize.control:Select("large")
		eq(cfg():Get(SIZE), "large")
	end)

	it("moves the window and locks it from the same button", function()
		on()
		local f = open()
		eq(f.vigilPoolMove:GetLabel(), "Move the window")
		f.vigilPoolMove:Click()
		truthy(pool().Unlocked())
		eq(f.vigilPoolMove:GetLabel(), "Lock here")
		press("ENTER")
		eq(f.vigilPoolMove:GetLabel(), "Move the window", "the keyboard locks it, the button says so")
		f.vigilPoolMove:Click()
		f.vigilPoolMove:Click()
		falsy(pool().Unlocked())
		set(POS, { point = "CENTER", relativePoint = "BOTTOMLEFT", x = 400, y = 400 })
		f.vigilPoolReset:Click()
		isNil(cfg():Get(POS))
	end)

	it("says the client gives no hit, or hides them after twenty", function()
		on()
		for _ = 1, 20 do
			Mock.combat.Hit({ school = "nil" })
		end
		local f = open()
		truthy(f.vigilPoolWarn:IsShown())
		eq(f.vigilPoolWarn.text:GetText(), L().VIGIL_POOL_UNREAD)
		Mock.ns.Compat.api["event.Unit"] = { state = "missing" }
		f = open()
		eq(f.vigilPoolWarn.text:GetText(), L().WHY_OFF_CLIENT)
		falsy(f.vigilPool.control:IsEnabled())
	end)

	it("is not there without the switch", function()
		boot(function(M) M.features = { poolalert = false } end)
		local f = open()
		isNil(f.vigilPool)
		eq(#Mock.ns.addon.Settings.poolGroups, 0)
	end)
end)

describe("/atw debug", function()
	it("counts the window's draws and waves, never a school or a value", function()
		on()
		hits(3)
		local report = Mock.ns.Diagnostics.Report()
		contains(report, "pool window: shown,")
		contains(report, "part pool: on")
	end)
end)

describe("the cost of a draw (SPEC-12 §2.3)", function()
	-- As in test_pool_watch, what is measured is the addon: the client's widgets, which cost no Lua instruction in the
	-- game, are written in Lua in the mock, so only the instructions of the addon's own files are counted.
	before_boot(function() type = getfenv(0).type end)

	local function cost(fn)
		local debug = getfenv(0).debug
		local n = 0
		local debug = Mock.debug
		debug.sethook(function()
			local info = debug.getinfo(2, "S")
			if info and info.source:find("^@AzerothThreatwarden") then n = n + 1 end
		end, "", 1)
		fn()
		debug.sethook()
		return n
	end

	it("is at most 6000 instructions for every event, the one that builds the window too", function()
		local Bus, listener = Mock.ns.Bus, nil
		local real = Bus.On
		Bus.On = function(event, fn)
			if event == "POOL_ALERT_CHANGED" then listener = fn end
			return real(event, fn)
		end
		on()
		Bus.On = real
		Bus.Off("POOL_ALERT_CHANGED", listener)     -- the events are delivered here, by hand, one at a time
		hits(3)
		isNil(frame())
		local build = cost(function() listener("up", "fire", 3) end)
		truthy(shown())
		local worst, what = build, "building the window"
		local function measure(label)
			local state, school, n = Mock.ns.PoolWatch.State()
			local got = cost(function() listener(state, school, n) end)
			T.log(("  %s: %d"):format(label, got))
			if got > worst then worst, what = got, label end
		end
		for n = 4, 8 do
			Mock.Advance(1)
			Mock.combat.Hit({ school = FIRE })
			Mock.Advance(0.02)
			measure("hit " .. n)
		end
		Mock.Advance(2.6)
		measure("hits stopped")
		Mock.Advance(1.6)
		measure("gone")
		T.log(("building the window and its first draw: %d; the most: %d instructions (%s)"):format(build, worst, what))
		truthy(worst <= 6000, what .. ": " .. worst)
	end)
end)

---------------------------------------------------------------------------------------------------------------------
-- It always goes, and it is moved with Shift (SPEC-12 §2.4-§2.5, SPEC-09 Q160)
---------------------------------------------------------------------------------------------------------------------
local function shift(down)
	Mock.modifiers.shift = down
	Mock.Fire("MODIFIER_STATE_CHANGED", "LSHIFT", down and 1 or 0)
end
-- The window dragged to `x`, `y` (its top left corner) by `grip`, as the client does it.
local function dragTo(x, y, grip)
	Mock.RunScript(grip or frame(), "OnDragStart", "LeftButton")
	frame():ClearAllPoints()
	frame():SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
end

describe("it always goes (SPEC-12 §2.4, Q160)", function()
	it("is hidden at the deadline of its fade when the animation never says it finished", function()
		on()
		Mock.holdAnimations = true
		hits(3)
		Mock.Advance(2.6)                  -- hits stopped
		Mock.Advance(1.6)                  -- the alert ends: the fade begins
		truthy(shown())
		truthy(frame().going)
		-- the animation's OnFinished never comes (the interface hidden with Alt-Z, a cinematic): no FinishAnimations
		Mock.Advance(0.7)
		falsy(shown(), "hidden by the deadline")
		falsy(frame().going)
		eq(frame():GetAlpha(), 1)
		eq(pool().stats.deadlines, 1)
		hits(3, FROST)
		truthy(shown(), "and the next alert is shown")
		eq(text(frame().foot), "Frost · 3 hits in a row")
	end)

	it("is hidden by the next end even if the timer of the deadline was lost", function()
		on()
		hits(3)
		truthy(shown())
		-- a fade that began long ago whose animation and timer both never came
		frame().going, frame().goingAt = true, Mock.ns.Compat.Now() - 5
		set(ON, true)
		pool().Redraw()                    -- nothing to show now: the end finds the fade late
		Mock.Advance(2.6)
		Mock.Advance(2.6)
		falsy(shown())
		falsy(frame().going)
	end)

	it("goes at once with the animations off, and a hidden interface does not keep it", function()
		on()
		hits(3)
		UIParent:Hide()
		Mock.Advance(2.6)
		Mock.Advance(2)
		Mock.Advance(1)
		falsy(frame():IsShown(), "its own state is hidden too")
		UIParent:Show()
		falsy(shown())
	end)

	it("goes with the setting turned off while it is up, in the fade too", function()
		on()
		hits(3)
		set(ON, false)
		falsy(shown())
		on()
		hits(3)
		Mock.Advance(2.6)
		Mock.Advance(1.6)
		truthy(frame().going)
		set(ON, false)
		falsy(shown())
	end)

	it("goes with a death and with the end of the combat that raised it", function()
		on()
		Mock.combat.Enter()
		hits(3)
		truthy(shown())
		Mock.units.Get("player").dead = true
		Mock.Fire("PLAYER_DEAD")
		Mock.Advance(0.5)
		Mock.FinishAnimations()
		Mock.Advance(1)
		falsy(shown())
		Mock.units.Get("player").dead = false
		Mock.combat.Leave()
		hits(3)
		truthy(shown())
		Mock.Advance(3)
		Mock.Advance(3)
		falsy(shown())
	end)

	it("goes with a change of zone, and with a /reload", function()
		on()
		hits(3)
		Mock.Fire("PLAYER_ENTERING_WORLD", false, false)
		Mock.Advance(1)
		falsy(shown())
		hits(3)
		truthy(shown())
		Mock.Reload()
		isNil(pool().frame, "nothing at start")
	end)

	it("goes when a listener of the event fails before it", function()
		on()
		Mock.ns.Bus.On("POOL_ALERT_CHANGED", function() error("a listener that fails") end)
		hits(3)
		truthy(shown())
		Mock.Advance(6)
		Mock.Advance(1)
		falsy(shown())
		Mock.errors = {}
	end)

	it("goes though the window of the card is unlocked only when it is locked, and then at once", function()
		on()
		unlock()
		truthy(shown())
		Mock.Advance(10)
		truthy(shown(), "the sample stays while it is unlocked")
		pool().Lock()
		falsy(shown())
	end)
end)

describe("moving it with Shift whenever it is shown (SPEC-12 §2.4)", function()
	it("takes no mouse without Shift, and takes it only while Shift is down", function()
		on()
		hits(3)
		falsy(frame():IsMouseEnabled())
		shift(true)
		truthy(frame():IsMouseEnabled())
		shift(false)
		falsy(frame():IsMouseEnabled())
		eq(frame():GetFrameStrata(), "HIGH")
	end)

	it("takes the mouse at once when Shift is already down as it appears", function()
		on()
		Mock.modifiers.shift = true
		hits(3)
		truthy(frame():IsMouseEnabled())
		shift(false)
		falsy(frame():IsMouseEnabled())
	end)

	it("starts no drag without Shift, and moves and saves with it", function()
		on()
		hits(3)
		Mock.RunScript(frame(), "OnDragStart", "LeftButton")
		falsy(frame().moving, "no Shift, no drag")
		shift(true)
		dragTo(100, 500)
		truthy(frame().moving)
		Mock.RunScript(frame(), "OnDragStop")
		falsy(frame().moving)
		local x, y = centre()
		near(x, 100 + 160, 1e-6)
		near(y, 500 - frame():GetHeight() / 2, 1e-6)
		local pos = cfg():Get(POS)
		near(pos.x, x, 1e-6)
		near(pos.y, y, 1e-6)
		truthy(frame():IsMouseEnabled(), "Shift is still down")
		shift(false)
		falsy(frame():IsMouseEnabled())
		inside()
		hits(3)
		local nx, ny = centre()
		near(nx, x, 1e-6)
		near(ny, y, 1e-6)
	end)

	it("works in a fight, with nothing protected called", function()
		on()
		Mock.combat.Enter()
		hits(3)
		truthy(shown())
		shift(true)
		dragTo(300, 700)
		truthy(frame().moving)
		Mock.RunScript(frame(), "OnDragStop")
		falsy(frame().moving)
		notNil(cfg():Get(POS))
		eq(Mock.blocked, 0)
		shift(false)
		falsy(frame():IsMouseEnabled())
		eq(#Mock.errors, 0)
	end)

	it("lets it go when Shift is released in the middle of a drag: it stops where it is and saves", function()
		on()
		hits(3)
		shift(true)
		dragTo(400, 600)
		truthy(frame().moving)
		shift(false)
		falsy(frame().moving, "the drag ended")
		falsy(frame():IsMouseEnabled())
		local pos = cfg():Get(POS)
		notNil(pos)
		near(pos.x, 400 + 160, 1e-6)
		-- the button comes up afterwards: nothing more happens
		Mock.RunScript(frame(), "OnDragStop")
		falsy(frame().moving)
		-- and Shift pressed again in the same drag does not begin another
		shift(true)
		falsy(frame().moving)
		shift(false)
	end)

	it("lets it go when the window hides in the middle of a drag, and when the alert ends", function()
		on()
		hits(3)
		shift(true)
		dragTo(200, 400)
		truthy(frame().moving)
		set(ON, false)
		falsy(shown())
		falsy(frame().moving)
		falsy(frame():IsMouseEnabled(), "no mouse on a hidden window")
		notNil(cfg():Get(POS), "saved where it was")
		shift(false)
		-- a drag over the fade that hides it
		cfg():Set(POS, nil)
		on()
		hits(3)
		shift(true)
		dragTo(220, 420)
		Mock.Advance(2.6)
		Mock.Advance(1.6)
		Mock.Advance(1)
		falsy(shown())
		falsy(frame().moving)
		falsy(frame():IsMouseEnabled())
	end)

	it("hears Shift only while the window is shown", function()
		on()
		hits(3)
		eq(Mock.Listeners("MODIFIER_STATE_CHANGED"), 1)
		Mock.Advance(5)
		Mock.Advance(1)
		falsy(shown())
		eq(Mock.Listeners("MODIFIER_STATE_CHANGED"), 0)
		set(ON, false)
		eq(Mock.Listeners("MODIFIER_STATE_CHANGED"), 0)
	end)

	it("keeps the place through a change of size, of interface scale and of resolution, and through a /reload", function()
		on()
		hits(3)
		shift(true)
		dragTo(700, 500)
		Mock.RunScript(frame(), "OnDragStop")
		shift(false)
		local x, y = centre()
		for _, id in ipairs({ "small", "large", "medium" }) do
			set(SIZE, id)
			inside()
			near((centre()), x, 1e-6, id)
		end
		UIParent:SetSize(1024, 576)
		Mock.ns.Bus.Emit("DISPLAY_CHANGED")
		inside()
		UIParent:SetSize(1920, 1080)
		Mock.ns.Bus.Emit("DISPLAY_CHANGED")
		near((centre()), x, 1e-6)
		near(select(2, centre()), y, 1e-6)
		Mock.Reload()
		on()
		hits(3)
		near((centre()), x, 1e-6, "after a /reload")
		near(select(2, centre()), y, 1e-6)
	end)

	it("never eats a click of play: locked, with no Shift, the window takes none, in a fight too", function()
		on()
		Mock.combat.Enter()
		hits(3)
		falsy(frame():IsMouseEnabled())
		shift(true)
		shift(false)
		falsy(frame():IsMouseEnabled())
		falsy(frame():IsKeyboardEnabled())
	end)

	it("does not confuse the card's unlock: Shift released there leaves the mouse on, and the drag goes on", function()
		on()
		unlock()
		shift(true)
		shift(false)
		truthy(frame():IsMouseEnabled(), "unlocked: the mouse stays")
		Mock.RunScript(frame(), "OnDragStart", "LeftButton")
		truthy(frame().moving)
		shift(true)
		shift(false)
		truthy(frame().moving, "a drag begun without Shift is not ended by it")
		frame():ClearAllPoints()
		frame():SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", 100, 500)
		Mock.RunScript(frame(), "OnDragStop")
		isNil(cfg():Get(POS), "waits for the lock")
		pool().Lock()
		notNil(cfg():Get(POS))
		falsy(frame():IsMouseEnabled())
	end)
end)

describe("the card's unlock, end to end (SPEC-12 §2.6)", function()
	local function open()
		Mock.ns.addon.Window:OpenPage("settings")
		local view = Mock.ns.addon.SettingsWindow.View()
		view:Refresh()
		return view.settings, view
	end

	it("locks and saves when the Settings window is closed, and the sample goes", function()
		on()
		local f = open()
		f.vigilPoolMove:Click()
		truthy(pool().Unlocked())
		press("LEFT")
		Mock.ns.SettingsWindow.frame:Hide()
		falsy(pool().Unlocked())
		falsy(shown(), "no alert: the sample goes")
		falsy(frame():IsMouseEnabled())
		falsy(frame():IsKeyboardEnabled())
		notNil(cfg():Get(POS))
	end)

	it("takes the arrows, Enter and Esc, and locks when a fight starts", function()
		on()
		unlock()
		local x = centre()
		falsy(press("RIGHT"))
		near((centre()), x + 8, 1e-6)
		falsy(press("ENTER"))
		falsy(pool().Unlocked())
		unlock()
		falsy(press("ESCAPE"))
		falsy(pool().Unlocked())
		unlock()
		Mock.combat.Enter()
		falsy(pool().Unlocked())
		falsy(frame():IsMouseEnabled())
		Mock.combat.Leave()
		unlock()
		truthy(pool().Unlocked(), "works again after the fight")
	end)

	it("never keeps 'fighting' for good: a COMBAT_STARTED with no COMBAT_ENDED lets the unlock work again", function()
		on()
		Mock.ns.Bus.Emit("COMBAT_STARTED")      -- the end of that fight never comes, and the client is out of combat
		falsy(pool().Unlock())
		Mock.Advance(1.5)
		truthy(pool().Unlock())
	end)

	it("has its button first in the card, as the card's main button, and a note about Shift", function()
		on()
		local f = open()
		eq(f.vigilPoolMove.style, "primary")
		truthy(f.vigilPoolMove:IsEnabled())
		local _, _, _, _, moveY = f.vigilPoolButtons:GetPoint(1)
		local _, _, _, _, sizeY = f.vigilPoolSize:GetPoint(1)
		truthy(moveY and sizeY and moveY > sizeY, "the buttons are above the size")
		eq(L().VIGIL_POOL_SHIFT_NOTE, "Hold Shift and drag the alert with the left button whenever it is on screen, even in a fight.")
	end)
end)

describe("/atw debug: the window", function()
	it("says whether it is shown, how many times the deadline hid it and how many it was moved with Shift", function()
		on()
		Mock.holdAnimations = true   -- the fade's end never comes: the deadline hides it
		hits(3)
		contains(Mock.ns.Diagnostics.Report(), "pool window: shown, ")
		contains(Mock.ns.Diagnostics.Report(), "(0 with Shift), 0 hidden by the deadline")
		Mock.Advance(2.6)
		Mock.Advance(2.6)
		Mock.Advance(1)
		contains(Mock.ns.Diagnostics.Report(), "pool window: hidden, ")
		contains(Mock.ns.Diagnostics.Report(), "1 hidden by the deadline")
	end)
end)
