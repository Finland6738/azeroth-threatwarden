-- UI/MobWindow.lua (M11.1b, SPEC-07 §2.10, SPEC-09 Q50): the Dungeon Focus in a window of its own. With the setting
-- off nothing of it; with it on the list is in AzerothThreatwardenMobs while the Monitor tab keeps the threat list and
-- the pull bar; the *Mobs* button, the pull bar and /atw focus; the pinning click; position, size, lock, scale, auto
-- height and /atw reset per character through a /reload; Esc; combat without taint; zero-clutter; the demo; the Settings
-- card; both languages. Fight scripts: Tests/lib/fight.lua.

-- Written for the layout without zero-clutter: these tests turn it off; its own group turns it on.
before_boot(function(M) M.features = { zeroclutter = false, monitor = true, multitarget = true, recording = false } end)

local function W() return Mock.ns.Window end
local function MW() return Mock.ns.MobWindow end
local function MF() return MW().frame end
local function MV() return MF().view end
local function ML() return MV().focus end
local function V() return Mock.ns.ThreatList.view end
local function FL() return Mock.ns.FocusList end
local function MT() return Mock.ns.MobTracker end
local function TT() return Mock.ns.TargetTracker end
local function Scanner() return Mock.ns.ThreatScanner end
local function L() return Mock.ns.L end
local function Config() return Mock.ns.Config end
local function Tip() return Mock.ns.Widgets.Tooltip end
local function ui() return AzerothThreatwardenCharDB.ui end
local function set(path, value) truthy(Config():Set(path, value)) end
local function on() set("char.ui.mobs.window", true) end
local function keyOf(unit) return "mob:" .. Mock.units.Get(unit).guid end
local function click(w) Mock.RunScript(w, "OnMouseUp", "LeftButton") end
local function press(button) Mock.RunScript(button, "OnClick", "LeftButton") end
local function button() return W():Frame().titles.compact.mobs end

local PARTY = {
	{ key = "tank", class = "WARRIOR", role = "TANK", name = "Bram" },
	{ key = "rogue", class = "ROGUE", role = "DAMAGER", name = "Kor" },
	{ key = "healer", class = "PRIEST", role = "HEALER", name = "Sela" },
}

local function newPull(def)
	def = def or {}
	return Fight.new{
		player = def.player or { class = "MAGE", role = "DAMAGER" },
		party = def.party or PARTY,
		mobs = def.mobs or {
			{ key = "boss", tokens = { "target" }, name = "Gorrak" },
			{ key = "loose", tokens = { "nameplate1" }, name = "Loose imp" },
			{ key = "close", tokens = { "nameplate2" }, name = "Close brute" },
			{ key = "calm", tokens = { "nameplate3" }, name = "Calm rat" },
		},
	}
end

local function play(pull)
	pull:at(0):start()
		:threat("boss", "tank", 1000):threat("boss", "player", { raw = 300, scaled = 30 })
		:threat("loose", "rogue", 500):threat("loose", "tank", { raw = 100, scaled = 20 })
		:threat("close", "tank", 1000):threat("close", "rogue", { raw = 950, scaled = 95 })
		:threat("calm", "tank", 1000):threat("calm", "healer", { raw = 100, scaled = 8 })
	pull:to(4)
	return pull
end

local function standard() return play(newPull()) end

local function shownRows()
	local out = {}
	if MF() then
		for _, w in ipairs(ML().rows) do
			if w:IsShown() and w.key then out[#out + 1] = w end
		end
	end
	return out
end

local function row(unit)
	local key = keyOf(unit)
	for _, w in ipairs(shownRows()) do if w.key == key then return w end end
end

local function hover(frame)
	Mock.RunScript(frame, "OnEnter")
	local lines = table.concat(Tip().Lines(), "\n")
	Mock.RunScript(frame, "OnLeave")
	return lines
end

local function playerRows()
	local n = 0
	for _, w in ipairs(V().widgets) do
		if w:IsShown() and w.data then n = n + 1 end
	end
	return n
end

local function point(f)
	local p, _, rel, x, y = f:GetPoint(1)
	return { p, rel, x, y }
end

local function drag(pos)
	local f = MF()
	Mock.RunScript(f.title, "OnDragStart", "LeftButton")
	local moving = Mock.Moving(f)
	if moving then
		f:ClearAllPoints()
		f:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
	end
	Mock.RunScript(f.title, "OnDragStop")
	return moving
end

local function grip(w, h)
	local f = MF()
	Mock.RunScript(f.grip, "OnMouseDown", "LeftButton")
	local sizing = Mock.Sizing(f)
	if w and sizing then f:SetSize(w, h) end
	Mock.RunScript(f.grip, "OnMouseUp", "LeftButton")
	return sizing
end

-- The height of the mob window for `n` rows: title 28, margins 6, footer 16, 20 a row.
local function H(n) return 50 + 20 * n end

describe("the mob window is off by default", function()
	it("keeps the list in the Monitor tab: no second window, the same clicks and command", function()
		eq(Config():Get("char.ui.mobs.window"), false)
		eq(Config():Get("char.ui.mobs.shown"), false)
		eq(Config():Get("char.ui.mobs.autoHeight"), true)
		standard()
		isNil(MF())
		isNil(_G.AzerothThreatwardenMobs)
		falsy(MW().Separate())
		falsy(Scanner().consumers.mobwindow)
		falsy(MT().consumers.mobwindow)
		click(V().focus.bar)
		truthy(V().focus.open)
		truthy(V().focus.list:IsShown())
		falsy(V().list:IsShown())
		contains(hover(V().focus.bar), L().FOCUS_BAR_CLOSE)
		click(V().focus.bar)
		falsy(V().focus.open)
		Mock.Slash("/atw focus")
		truthy(V().focus.open)
		Mock.Slash("/atw focus")
		falsy(V().focus.open)
		isNil(MF())
		eq(#Mock.errors, 0)
		deepEq(Mock.taint, {})
	end)

	it("has a Mobs button in the title bar that swaps to the list, and says when there is nothing", function()
		truthy(button():IsShown())
		eq(button().state, "idle")
		contains(hover(button()), L().CMD_FOCUS_NONE)
		contains(hover(button()), L().MOBS_BUTTON_HINT)
		press(button())
		falsy(V().focus.open)
		standard()
		eq(button().state, "off")
		contains(hover(button()), L().FOCUS_BAR_OPEN)
		press(button())
		truthy(V().focus.open)
		eq(button().state, "on")
		contains(hover(button()), L().FOCUS_BAR_CLOSE)
		press(button())
		falsy(V().focus.open)
		eq(button().state, "off")
		isNil(MF())
	end)

	it("follows a click on the pull bar", function()
		standard()
		click(V().focus.bar)
		eq(button().state, "on")
	end)

	it("lists /atw focus in the help as before", function()
		Mock.ClearOutput()
		Mock.Slash("/atw help")
		contains(Mock.PlainOutput(), L().HELP_FOCUS)
	end)
end)

describe("the mob window turned on", function()
	it("opens at once, beside the Monitor window, and is remembered per character", function()
		on()
		truthy(MF():IsShown())
		eq(MF():GetName(), "AzerothThreatwardenMobs")
		eq(ui().mobs.window, true)
		eq(ui().mobs.shown, true)
		isNil(ui().mobs.pos)
		local main = W():Frame()
		local mainLeft, mainTop = W().Rect({ point = point(main)[1], relativePoint = point(main)[2], x = point(main)[3],
			y = point(main)[4] }, main:GetWidth(), main:GetHeight(), 1920, 1080)
		eq(point(MF())[1], "TOPLEFT")
		eq(point(MF())[3], mainLeft + main:GetWidth() + MW().GAP)
		eq(point(MF())[4], mainTop)
		eq(MF():GetFrameStrata(), "MEDIUM")
		eq(MF().title.title:GetText(), "MOBS")
		Mock.Reload()
		truthy(MF():IsShown())
	end)

	it("says what it will show out of combat", function()
		on()
		eq(MV().message:GetText(), "The mobs of a fight appear here.")
		truthy(MV().message:IsShown())
		falsy(ML().list:IsShown())
		eq(MV().quality:GetText(), "Not in combat")
		eq(MF():GetHeight(), H(3))
	end)

	it("shows players and mobs at once: the threat list stays in the Monitor window", function()
		on()
		standard()
		truthy(V().list:IsShown())
		eq(playerRows(), 2)
		falsy(V().focus.list:IsShown())
		falsy(V().focus.open)
		truthy(V().focus.bar:IsShown(), "the pull bar stays")
		eq(#shownRows(), 4)
		eq(shownRows()[1].name:GetText(), "Loose imp", "the order of risk")
		truthy(row("boss").ring:IsShown())
		contains(MV().quality:GetText(), "Reach: all · 4 of 8")
		falsy(MV().message:IsShown())
		eq(#Mock.errors, 0)
		deepEq(Mock.taint, {})
	end)

	it("is opened, or brought to the front, by the pull bar, which never swaps the list", function()
		on()
		standard()
		MW().Close()
		falsy(MF():IsShown())
		contains(hover(V().focus.bar), L().FOCUS_BAR_WINDOW)
		click(V().focus.bar)
		truthy(MF():IsShown())
		falsy(V().focus.open)
		truthy(V().list:IsShown())
		click(V().focus.bar)
		truthy(MF():IsShown(), "a second click leaves it there")
		falsy(FL().SetOpen(true))
		falsy(V().focus.open)
	end)

	it("is opened by /atw focus, with the Monitor window closed too, and says so in the help", function()
		on()
		MW().Close()
		W():Close()
		Mock.ClearOutput()
		Mock.Slash("/atw focus")
		truthy(MF():IsShown())
		falsy(W():IsShown())
		eq(#Mock.PlainOutput(), 0)
		Mock.Slash("/atw focus")
		truthy(MF():IsShown())
		Mock.Slash("/atw help")
		contains(Mock.PlainOutput(), L().HELP_FOCUS_WINDOW)
	end)

	it("says that other mobs are off, and stays closed", function()
		on()
		set("account.settings.mobs.enabled", false)
		falsy(MF():IsShown())
		falsy(button():IsShown())
		Mock.ClearOutput()
		Mock.Slash("/atw focus")
		contains(Mock.PlainOutput(), L().CMD_FOCUS_OFF)
		falsy(MF():IsShown())
		set("account.settings.mobs.enabled", true)
		truthy(MF():IsShown(), "left open, it comes back")
		truthy(button():IsShown())
	end)

	it("is opened and closed by the Mobs button, which says which", function()
		on()
		eq(button().state, "on")
		contains(hover(button()), L().MOBS_BUTTON_HIDE)
		press(button())
		falsy(MF():IsShown())
		eq(ui().mobs.shown, false)
		eq(button().state, "off")
		contains(hover(button()), L().MOBS_BUTTON_SHOW)
		standard()
		press(button())
		truthy(MF():IsShown())
		falsy(V().focus.open)
		eq(#shownRows(), 4)
		deepEq(Mock.taint, {})
	end)

	it("closes from its own cross, and stays closed at the next login", function()
		on()
		press(MF().title.close)
		falsy(MF():IsShown())
		eq(ui().mobs.shown, false)
		Mock.Reload()
		isNil(MF())
		eq(ui().mobs.window, true)
	end)

	it("closes with Esc, but not with the whole interface hidden (Alt+Z)", function()
		on()
		UIParent:Hide()
		eq(ui().mobs.shown, true)
		UIParent:Show()
		truthy(MF():IsShown())
		Mock.PressEscape()
		falsy(MF():IsShown())
		eq(ui().mobs.shown, false)
		falsy(MT().consumers.mobwindow)
		eq(button().state, "off")
	end)

	it("opens and closes in combat without anything that taints", function()
		on()
		standard()
		press(MF().title.close)
		press(button())
		MF():Hide()
		click(V().focus.bar)
		truthy(MF():IsShown())
		eq(#Mock.errors, 0)
		deepEq(Mock.taint, {})
	end)

	it("goes away with the setting, and the list takes the threat list's place again", function()
		on()
		standard()
		set("char.ui.mobs.window", false)
		falsy(MF():IsShown())
		falsy(MT().consumers.mobwindow)
		falsy(Scanner().consumers.mobwindow)
		click(V().focus.bar)
		truthy(V().focus.open)
		set("char.ui.mobs.window", true)
		falsy(V().focus.open, "the list leaves the Monitor tab")
		truthy(V().list:IsShown())
		truthy(MF():IsShown())
	end)

	it("keeps its list open through another fight", function()
		on()
		local pull = standard()
		pull:stop()
		truthy(ML().list:IsShown(), "the last fight stays (Tests/test_last_fight.lua)")
		pull:start():threat("boss", "tank", 1000):threat("loose", "rogue", 500):threat("close", "tank", 1000)
			:threat("calm", "tank", 1000)
		pull:to(8)
		truthy(ML().open)
		truthy(ML().list:IsShown())
		eq(#shownRows(), 4)
	end)

	it("reads for itself with the Monitor window closed, and nothing once both are closed", function()
		on()
		standard()
		W():Close()            -- opened by its own rule at the start of the fight
		Mock.Advance(1)
		truthy(Scanner().active)
		truthy(MT().ticking)
		eq(#shownRows(), 4)
		MW().Close()
		falsy(Scanner().active)
		falsy(MT().ticking)
		MW().Open()
		truthy(MT().ticking)
	end)

	it("draws nothing while it is closed", function()
		on()
		local pull = standard()
		MW().Close()
		local redraws = MV().redraws
		pull:to(8)
		eq(MV().redraws, redraws)
	end)

	it("writes a text only when it changes", function()
		on()
		standard()
		local writes = ML().writes
		Mock.ns.Bus.Emit("PIN_CHANGED")
		eq(ML().writes, writes)
	end)
end)

describe("the list in the mob window", function()
	it("pins a mob with a click and releases it, and stays open", function()
		on()
		local pull = standard()
		contains(hover(row("loose")), L().FOCUS_CLICK_PIN)
		click(row("loose"))
		eq(TT().Pinned(), keyOf("loose"))
		pull:to(6)
		truthy(MF():IsShown())
		truthy(ML().open)
		eq(#shownRows(), 4)
		truthy(row("loose").ring:IsShown())
		truthy(V().unpin:IsShown(), "the pin icon of the Monitor header")
		contains(hover(row("loose")), L().FOCUS_CLICK_UNPIN)
		click(row("loose"))
		isNil(TT().Pinned())
		truthy(ML().open)
		pull:to(8)
		truthy(row("boss").ring:IsShown())
		eq(#Mock.errors, 0)
	end)

	it("does nothing on a click on the monitored mob, and says so", function()
		on()
		standard()
		local tip = hover(row("boss"))
		contains(tip, L().FOCUS_TIP_MONITORED)
		falsy(tip:find(L().FOCUS_CLICK_MONITORED, 1, true))
		click(row("boss"))
		isNil(TT().Pinned())
		eq(#shownRows(), 4)
	end)

	it("says a reduced reach in the footer, with the reason in its tooltip", function()
		on()
		local pull = newPull{ mobs = { { key = "boss", tokens = { "target" } } } }
		pull:at(0):start():threat("boss", "tank", 100)
		pull:to(3)
		contains(MV().quality:GetText(), "Reach: target only")
		eq(MV().quality.token, "warn")
		local tip = hover(MV().footer)
		contains(tip, L().FOCUS_REACH_TARGET)
		contains(tip, "Enemy nameplates are off")
	end)

	it("follows the marks: in icons only the footer's words go to its tooltip, with a warning icon", function()
		on()
		local pull = newPull{ mobs = { { key = "boss", tokens = { "target" } } } }
		pull:at(0):start():threat("boss", "tank", 100)
		set("account.settings.marks", "icons")
		pull:to(3)
		falsy(MV().quality:IsShown())
		truthy(MV().staleIcon:IsShown())
		contains(hover(MV().footer), "Reach: target only")
		set("account.settings.marks", "text")
		truthy(MV().quality:IsShown())
		falsy(MV().staleIcon:IsShown())
		set("account.settings.theme", "aurora")
		set("account.settings.palette", "redgreen")
		eq(#Mock.errors, 0)
	end)

	it("shows the demo's invented pull, which cannot be pinned", function()
		on()
		truthy(Mock.ns.Demo.Start())
		Mock.Advance(2)
		truthy(#shownRows() >= 3)
		eq(MV().quality:GetText(), L().MON_DEMO)
		contains(hover(shownRows()[1]), L().MON_DEMO_TIP)
		Mock.ns.Demo.Stop()
		falsy(ML().list:IsShown())
		eq(MV().message:GetText(), L().MOBWINDOW_IDLE)
		eq(#Mock.errors, 0)
	end)

	it("is in Italian for an Italian player", function()
		boot(function(M)
			M.features = { zeroclutter = false, monitor = true, multitarget = true, recording = false }
			M.player.locale = "itIT"
		end)
		on()
		eq(MF().title.title:GetText(), "MOB")
		eq(MV().message:GetText(), "Qui compaiono i mob di uno scontro.")
		contains(hover(button()), "Clic per nascondere la finestra dei mob")
	end)
end)

describe("the place and the size of the mob window", function()
	it("is moved by its title bar, saved, and found again after /reload", function()
		on()
		local main = { point(W():Frame()) }
		truthy(drag({ "TOPLEFT", "BOTTOMLEFT", 100, 900 }))
		deepEq(ui().mobs.pos, { point = "TOPLEFT", relativePoint = "BOTTOMLEFT", x = 100, y = 900 })
		deepEq({ point(W():Frame()) }, main, "the Monitor window has not moved")
		isNil(ui().pos)
		Mock.Reload()
		deepEq(point(MF()), { "TOPLEFT", "BOTTOMLEFT", 100, 900 })
	end)

	it("keeps its top edge: a place from another point is saved from the top-left corner", function()
		on()
		drag({ "BOTTOMLEFT", "BOTTOMLEFT", 100, 500 })
		eq(ui().mobs.pos.point, "TOPLEFT")
		eq(ui().mobs.pos.y, 500 + H(3))
	end)

	it("grows with its mobs and gets lower after the delay in combat", function()
		on()
		local pull = standard()
		eq(MF():GetHeight(), H(4))
		pull:die("loose"):die("close")
		pull:to(6)
		eq(MF():GetHeight(), H(4), "not at once in combat")
		pull:to(10)
		eq(MF():GetHeight(), H(3), "never fewer than three rows")
		pull:stop()
		eq(MF():GetHeight(), H(3))
		eq(W():Frame():GetHeight() > 0, true)
	end)

	it("shows at most Rows at most, with +N more", function()
		on()
		set("char.ui.maxRows", 3)
		standard()
		eq(MF():GetHeight(), H(3))
		eq(#shownRows(), 2)
		eq(ML().more:GetText(), "+2 more")
		set("char.ui.maxRows", 10)
		eq(MF():GetHeight(), H(4))
		eq(#shownRows(), 4)
	end)

	it("a resize by hand turns off its own auto height only, and saves its size", function()
		on()
		truthy(grip(360, 300))
		eq(ui().mobs.autoHeight, false)
		eq(ui().autoHeight, true, "the Monitor window keeps its own")
		deepEq(ui().mobs.size, { w = 360, h = 300 })
		isNil(ui().size.compact)
		standard()
		eq(MF():GetHeight(), 300)
		Mock.Reload()
		deepEq({ MF():GetSize() }, { 360, 300 })
		set("char.ui.mobs.autoHeight", true)
		eq(MF():GetHeight(), H(4), "still in the fight after the /reload")
		eq(MF():GetWidth(), 360)
	end)

	it("a click on the grip without moving it changes nothing", function()
		on()
		grip()
		eq(ui().mobs.autoHeight, true)
		isNil(ui().mobs.size)
	end)

	it("keeps a saved size within its limits", function()
		boot(function(M)
			M.features = { zeroclutter = false, monitor = true, multitarget = true, recording = false }
			M.saved = { AzerothThreatwardenCharDB = { schema = 3,
				ui = { mobs = { window = true, shown = true, autoHeight = false, size = { w = 50, h = 5000 } } } } }
		end)
		deepEq({ MF():GetSize() }, { 220, 800 })
	end)

	it("shares the lock with the Monitor window", function()
		on()
		press(MF().title.lock)
		eq(ui().locked, true)
		falsy(drag({ "TOPLEFT", "BOTTOMLEFT", 100, 900 }))
		falsy(MF().grip:IsShown())
		falsy(W():Frame().grip:IsShown())
		press(MF().title.lock)
		eq(ui().locked, false)
		truthy(drag({ "TOPLEFT", "BOTTOMLEFT", 100, 900 }))
		truthy(MF().grip:IsShown())
	end)

	it("takes the scale of the Monitor window and stays where it is", function()
		on()
		drag({ "TOPLEFT", "BOTTOMLEFT", 100, 900 })
		set("char.ui.scale", 2)
		eq(MF():GetScale(), 2)
		eq(ui().mobs.pos.x, 50)
		eq(ui().mobs.pos.y, 450)
	end)

	it("goes back to its default place and size with /atw reset, and stays on", function()
		on()
		drag({ "TOPLEFT", "BOTTOMLEFT", 100, 900 })
		grip(360, 300)
		Mock.Slash("/atw reset")
		isNil(ui().mobs.pos)
		isNil(ui().mobs.size)
		eq(ui().mobs.autoHeight, true)
		eq(ui().mobs.window, true)
		eq(ui().mobs.shown, true)
		deepEq({ MF():GetSize() }, { 300, H(3) })
		eq(point(MF())[1], "TOPLEFT")
		eq(#Mock.errors, 0)
	end)

	it("opens on read-only character data for the session, writing nothing", function()
		boot(function(M)
			M.features = { zeroclutter = false, monitor = true, multitarget = true, recording = false }
			M.saved = { AzerothThreatwardenCharDB = { schema = 9, ui = { mobs = { window = true } } } }
		end)
		truthy(Config():IsReadOnly("char"))
		truthy(MW().Open())
		truthy(MF():IsShown())
		MW().Close()
		falsy(MF():IsShown())
		MW().Open()
		MF():Hide()
		falsy(MW().Chosen())
		isNil(AzerothThreatwardenCharDB.ui.mobs.shown)
		eq(#Mock.errors, 0)
	end)

	it("turned on while other mobs are off, appears when they are tracked again", function()
		set("account.settings.mobs.enabled", false)
		on()
		falsy(MW().IsShown())
		set("account.settings.mobs.enabled", true)
		truthy(MF():IsShown())
	end)

	it("says what it is in /atw debug", function()
		on()
		local report = Mock.ns.Diagnostics.Report()
		contains(report, "Mob window")
		contains(report, "setting on, left open yes, shown yes, concealed no")
	end)
end)

describe("the Settings card", function()
	local function settings()
		W():OpenPage("settings")
		return Mock.ns.SettingsWindow.View().settings
	end

	it("has the switch, off, and the auto height that waits for it", function()
		local f = settings()
		falsy(f.mobWindow.control:IsOn())
		falsy(f.mobWindowAuto.control:IsEnabled())
		f.mobWindow.control:Click()
		eq(ui().mobs.window, true)
		truthy(MF():IsShown())
		truthy(f.mobWindowAuto.control:IsEnabled())
		truthy(f.mobWindowAuto.control:IsOn())
		grip(360, 300)
		falsy(f.mobWindowAuto.control:IsOn())
	end)
end)

describe("with the multitarget switch off", function()
	before_boot(function(M) M.features = { zeroclutter = false, monitor = true, multitarget = false } end)

	it("there is no window and no button, whatever the setting says", function()
		on()
		isNil(MF())
		isNil(button())
		falsy(MW().Open())
		falsy(Scanner().consumers.mobwindow)
		eq(#Mock.errors, 0)
	end)
end)

describe("zero-clutter: the mob window", function()
	before_boot(function(M) M.features = { monitor = true, multitarget = true, recording = false, zeroclutter = true } end)

	local function Z() return Mock.ns.Clutter end
	local function solo() return newPull{ party = {} } end
	local function fightAlone()
		local pull = solo()
		pull:at(0):start():threat("boss", "player", 1000):threat("loose", "player", 500)
		pull:to(3)
		return pull
	end

	it("stays out of combat, steps aside for a fight alone and comes back after it", function()
		on()
		truthy(MF():IsShown(), "out of combat the player's window is there")
		local pull = fightAlone()
		falsy(MF():IsShown())
		truthy(MW().Concealed())
		eq(ui().mobs.shown, true, "left open")
		truthy(MT().consumers.mobwindow)
		eq(button().state, "off")
		contains(table.concat(W().ClutterTip(), "\n"), L().CLUTTER_TIP_MOBS)
		pull:stop()
		truthy(MF():IsShown())
		deepEq(Mock.taint, {})
		eq(#Mock.errors, 0)
	end)

	it("comes back with the eye button", function()
		on()
		fightAlone()
		truthy(Z().Reveal())
		truthy(MF():IsShown())
	end)

	it("comes back with the Mobs button, the pull bar's part with it", function()
		on()
		fightAlone()
		press(button())
		truthy(MF():IsShown())
		truthy(Z().Shown("focus"))
		eq(Z().counts.click, 1)
	end)

	it("comes back with /atw focus", function()
		on()
		fightAlone()
		Mock.Slash("/atw focus")
		truthy(MF():IsShown())
	end)

	it("stays with view.focus always, and in a party", function()
		set("account.settings.view.focus", "always")
		on()
		fightAlone()
		truthy(MF():IsShown())
	end)

	it("stays in a party, with the footer out in the minimal view until it warns", function()
		on()
		local pull = standard()
		truthy(MF():IsShown())
		falsy(Z().Shown("footer"))
		falsy(MV().footer:IsShown())
		eq(MF():GetHeight(), H(4) - 16)
		eq(#shownRows(), 4)
		pull:stop()
		truthy(MV().footer:IsShown())
	end)

	it("brings the footer back when the reach is reduced", function()
		on()
		local pull = newPull{ mobs = { { key = "boss", tokens = { "target" } } } }
		pull:at(0):start():threat("boss", "tank", 100)
		pull:to(3)
		truthy(MF():IsShown())
		truthy(MV().footer:IsShown())
		eq(MV().quality.token, "warn")
		eq(#Mock.errors, 0)
	end)

	it("is seen at once when it is turned on in a fight alone", function()
		fightAlone()
		on()
		truthy(MF():IsShown())
		truthy(Z().Shown("focus"))
	end)

	it("does not mention the mob window in the eye tooltip while it is closed", function()
		on()
		MW().Close()
		fightAlone()
		falsy(table.concat(W().ClutterTip(), "\n"):find(L().CLUTTER_TIP_MOBS, 1, true))
	end)
end)

describe("the mob window and Escape (M18.11)", function()
	it("goes under the player's windows when it opens by itself, and first when asked for", function()
		on()
		set("char.ui.mobs.shown", false)
		W():Open()
		set("char.ui.mobs.shown", true)   -- not asked for: as at a login or after a fight alone
		truthy(MW().IsShown())
		Mock.PressEscape()
		falsy(W():IsShown(), "the player's window goes first")
		truthy(MW().IsShown())
		W():Open()
		MW().Open()
		Mock.PressEscape()
		falsy(MW().IsShown(), "asked for again, it goes first")
		truthy(W():IsShown())
		eq(#Mock.errors, 0)
	end)
end)
