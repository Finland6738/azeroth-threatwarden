-- The gear of the title bars and the Settings window (M11.1c, SPEC-03 §4.10, UI/SettingsWindow.lua): the button, the
-- window beside the Monitor, its size in proportion to the screen, the place and size the player gives it, the lock, the
-- scale, Esc, combat, the cards in one column or two, and every text at the narrowest widths in both languages.

local function ATW() return AzerothThreatwarden end
local function W() return ATW().Window end
local function SW() return ATW().SettingsWindow end
local function SF() return SW().frame end
local function Config() return ATW().Config end
local function ui() return AzerothThreatwardenCharDB.ui end
local function set(path, value) truthy(Config():Set(path, value)) end
local function view() return SW().View() end

local function point(f)
	local p, _, rel, x, y = f:GetPoint(1)
	return { p, rel, x, y }
end

local function size() return { SF():GetSize() } end

-- What the player does with the mouse: drag the title bar to a place, or pull the grip to a size.
local function drag(pos)
	local f = SF()
	Mock.RunScript(f.title, "OnDragStart", "LeftButton")
	local moving = Mock.Moving(f)
	if moving and pos then
		f:ClearAllPoints()
		f:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
	end
	Mock.RunScript(f.title, "OnDragStop")
	return moving
end

local function pull(w, h)
	local f = SF()
	Mock.RunScript(f.grip, "OnMouseDown", "LeftButton")
	local sizing = Mock.Sizing(f)
	if sizing and w then f:SetSize(w, h) end
	Mock.RunScript(f.grip, "OnMouseUp", "LeftButton")
	return sizing
end

local function screen(w, h)
	UIParent:SetSize(w, h)
	Mock.Fire("DISPLAY_SIZE_CHANGED")
end

local function lines(widget)
	Mock.RunScript(widget, "OnEnter")
	local out = ATW().Widgets.Tooltip.Lines()
	Mock.RunScript(widget, "OnLeave")
	return out
end

local function isGear(button)
	deepEq(Mock.Look(button.icon).texCoord, { ATW().Assets.IconCoords("gear") })
end

describe("the gear of the title bar", function()
	it("is in the compact and in the wide bar of the Monitor window, left of the lock", function()
		local f = W():Frame()
		for _, bar in pairs(f.titles) do
			truthy(bar.gear:IsShown() ~= false)
			isGear(bar.gear)
			local _, rel = bar.gear:GetPoint(1)
			eq(rel, bar.lock)
		end
		local bar = f.titles.compact
		local _, rel = bar.mobs:GetPoint(1)
		eq(rel, bar.gear, "Mobs left of the gear")
		_, rel = bar.chip:GetPoint(1)
		eq(rel, bar.mobs)
		set("account.settings.mobs.enabled", false)
		_, rel = bar.chip:GetPoint(1)
		eq(rel, bar.gear, "without the Mobs button the pill is next to the gear")
	end)

	it("opens Settings beside the Monitor, which stays as it is, and closes it again", function()
		local f = W():Frame()
		local before = point(f)
		isNil(SW().frame, "nothing built before it is asked for")
		f.titles.compact.gear:Click()
		truthy(SW().IsShown())
		truthy(W():IsShown())
		deepEq(point(f), before)
		truthy(ATW().ThreatList.view:IsVisible())
		eq(view().pageId, "settings")
		eq(ui().lastTab, "monitor")
		f.titles.compact.gear:Click()
		falsy(SW().IsShown())
		truthy(W():IsShown())
		eq(#Mock.errors, 0)
	end)

	it("says in its tooltip what a click does", function()
		local gear = W():Frame().titles.compact.gear
		deepEq(lines(gear), { "Open settings" })
		gear:Click()
		deepEq(lines(gear), { "Close settings" })
		notNil(Mock.ns.ReportsWindow.Open())
		deepEq(lines(Mock.ns.ReportsWindow.frame.title.gear), { "Close settings" }, "the same words in the Reports window")
	end)

	it("works from the Reports window", function()
		notNil(Mock.ns.ReportsWindow.Open())
		Mock.ns.ReportsWindow.frame.title.gear:Click()
		truthy(SW().IsShown())
		truthy(Mock.ns.ReportsWindow.IsShown())
	end)

	it("opens on the page seen last", function()
		W():OpenPage("about")
		SW().Close()
		W():Frame().titles.compact.gear:Click()
		eq(view().pageId, "about")
		view().pager.buttons.settings:Click()
		SW().Close()
		Mock.Reload()
		W():Frame().titles.compact.gear:Click()
		eq(view().pageId, "settings")
	end)

	it("is in the mob window's title bar too", function()
		set("char.ui.mobs.window", true)
		local mobs = ATW().MobWindow.frame
		isGear(mobs.title.gear)
		local _, rel = mobs.title.gear:GetPoint(1)
		eq(rel, mobs.title.lock)
		mobs.title.gear:Click()
		truthy(SW().IsShown())
		truthy(ATW().MobWindow.IsShown())
	end)

	it("stays in the minimal combat view", function()
		Mock.combat.Enter()
		local f = W():Frame()
		falsy(f.tabs.compact:IsShown())
		truthy(f.titles.compact.gear:IsShown() ~= false)
		f.titles.compact.gear:Click()
		truthy(SW().IsShown())
		Mock.combat.Leave()
		deepEq(Mock.taint, {})
		eq(#Mock.errors, 0)
	end)

	it("speaks Italian", function()
		boot(function(M) M.player.locale = "itIT" end)
		local gear = W():Frame().titles.compact.gear
		deepEq(lines(gear), { "Apri le impostazioni" })
		gear:Click()
		deepEq(lines(gear), { "Chiudi le impostazioni" })
		eq(SF().title.subtitle:GetText(), "Impostazioni")
	end)
end)

-- The compact bar: the title gives way, then the logo, and only then the word of the module state.
describe("the compact title bar with the gear", function()
	local function bar() return W():Frame().titles.compact end
	local function width(w)
		local f = W():Frame()
		f:SetSize(w, 220)
		Mock.RunScript(f, "OnSizeChanged", w, 220)
	end
	-- the left edge of the pill, from the buttons that are there
	local function pillLeft(w)
		local extra = bar().mobs and bar().mobs:IsShown() and 1 or 0
		if bar().eye and bar().eye:IsShown() then extra = extra + 1 end
		return w - 74 - 22 * extra - bar().chip:GetWidth()
	end

	it("shows title, logo and word where there is room", function()
		width(400)
		truthy(bar().title:IsShown())
		truthy(bar().logo:IsShown())
		truthy(bar().chip.label:IsShown())
	end)

	for _, code in ipairs({ "enUS", "itIT" }) do
		it("never lays the pill over the logo or out of the window, at any width, in " .. code, function()
			boot(function(M) M.player.locale = code end)
			local Window = W()
			for _, state in ipairs({ "off", "idle", "live", "state", "unavailable", "unsupported", "demo" }) do
				Window.ModuleState = function() return state end
				Window:RefreshState()
				for w = Config().SIZES.compact.minW, 420, 10 do
					width(w)
					local left = pillLeft(w)
					truthy(left >= 8, ("%s %s at %d: pill from %d"):format(code, state, w, left))
					if bar().logo:IsShown() then
						truthy(left >= 30, ("%s %s at %d: pill over the logo"):format(code, state, w))
						truthy(bar().chip.label:IsShown())
					else
						falsy(bar().title:IsShown(), "the title goes first")
					end
				end
			end
		end)
	end

	it("gives up the logo before the word, and keeps the word in the tooltip when there is no room at all", function()
		local Window = W()
		Window.ModuleState = function() return "unsupported" end
		Window:RefreshState()
		width(250)
		falsy(bar().title:IsShown())
		falsy(bar().logo:IsShown())
		truthy(bar().chip.label:IsShown())
		width(220)
		falsy(bar().chip.label:IsShown())
		eq(bar().chip:GetWidth(), 20)
		eq(lines(bar().chip)[1], "Unsupported client")
		width(400)
		truthy(bar().chip.label:IsShown())
		truthy(bar().logo:IsShown())
	end)
end)

describe("the Settings window: a share of the screen", function()
	it("is 55 % of the width and 70 % of the height, in the centre, in two columns", function()
		SW().Open()
		deepEq(size(), { 1056, 756 })
		deepEq(point(SF()), { "CENTER", "CENTER", 0, 0 })
		eq(view().columns, 2)
		deepEq(Config().SETTINGS_SHARE, { w = 0.55, h = 0.70 })
		eq(SF():GetFrameStrata(), "HIGH")
		isNil(ui().settings.size)
		isNil(ui().settings.pos)
		eq(#Mock.errors, 0)
	end)

	it("stays between the readable minimum and the maximum, and on the screen", function()
		deepEq({ SW().DefaultSize(1365, 768) }, { 751, 538 })
		deepEq({ SW().DefaultSize(1280, 720) }, { 704, 504 })
		deepEq({ SW().DefaultSize(800, 640) }, { 480, 448 })
		deepEq({ SW().DefaultSize(700, 500) }, { 480, 420 })
		deepEq({ SW().DefaultSize(682, 384) }, { 480, 384 }, "never higher than the screen")
		deepEq({ SW().DefaultSize(3840, 2160) }, { 1092, 1000 })
		deepEq({ SW().DefaultSize() }, { 480, 420 })
	end)

	it("follows the screen while the player has not sized it, in one column where it is narrow", function()
		SW().Open()
		screen(1365, 768)
		deepEq(size(), { 751, 538 })
		eq(view().columns, 2)
		screen(1280, 720)
		deepEq(size(), { 704, 504 })
		eq(view().columns, 1)
		screen(1920, 1080)
		deepEq(size(), { 1056, 756 })
		eq(view().columns, 2)
	end)

	it("keeps its share of the screen at another scale of the addon", function()
		set("char.ui.scale", 1.5)
		SW().Open()
		eq(SF():GetScale(), 1.5)
		deepEq(size(), { 704, 504 })
		set("char.ui.scale", 1)
		deepEq(size(), { 1056, 756 })
	end)
end)

describe("the Settings window: the player's place and size", function()
	it("keeps them per character through a /reload, over the share of the screen", function()
		SW().Open()
		truthy(drag({ "TOPLEFT", "BOTTOMLEFT", 40, 900 }))
		truthy(pull(600, 600))
		deepEq(ui().settings.size, { w = 600, h = 600 })
		eq(ui().settings.pos.x, 40)
		isNil(ui().pos, "the Monitor window keeps its own place")
		isNil(ui().size.wide)
		eq(view().columns, 1)
		Mock.Reload()
		falsy(SW().IsShown(), "it does not open by itself")
		SW().Open()
		deepEq(size(), { 600, 600 })
		deepEq(point(SF()), { "TOPLEFT", "BOTTOMLEFT", 40, 900 })
		screen(1600, 900)
		deepEq(size(), { 600, 600 })
	end)

	it("keeps a size given by hand within the limits", function()
		SW().Open()
		pull(5000, 10)
		deepEq(ui().settings.size, { w = 1092, h = 420 })
		deepEq(size(), { 1092, 420 })
		pull(100, 3000)
		deepEq(ui().settings.size, { w = 480, h = 1000 })
	end)

	it("does not pin the size when the grip is only clicked, or the place when only moved", function()
		SW().Open()
		truthy(pull())
		isNil(ui().settings.size)
		isNil(ui().settings.pos)
		drag({ "TOPLEFT", "BOTTOMLEFT", 40, 900 })
		isNil(ui().settings.size)
		screen(1365, 768)
		deepEq(size(), { 751, 538 }, "a moved window still follows the screen in size")
	end)

	it("is shown whole on a smaller screen without forgetting its size and place", function()
		SW().Open()
		drag({ "TOPLEFT", "BOTTOMLEFT", 1000, 1080 })
		pull(900, 900)
		screen(800, 600)
		deepEq(size(), { 800, 600 })
		deepEq(point(SF()), { "TOPLEFT", "BOTTOMLEFT", 0, 600 })
		deepEq(ui().settings.size, { w = 900, h = 900 })
		screen(1920, 1080)
		deepEq(size(), { 900, 900 })
		eq(ui().settings.pos.x, 1000)
	end)

	it("goes back to the share of the screen, in the centre, with /atw reset", function()
		SW().Open()
		drag({ "TOPLEFT", "BOTTOMLEFT", 40, 900 })
		pull(600, 600)
		Mock.ns.Commands.Run("reset")
		isNil(ui().settings.pos)
		isNil(ui().settings.size)
		deepEq(size(), { 1056, 756 })
		deepEq(point(SF()), { "CENTER", "CENTER", 0, 0 })
		truthy(SW().IsShown())
	end)

	it("is reset without being opened by /atw reset while closed", function()
		set("char.ui.settings.size", { w = 600, h = 600 })
		Mock.ns.Commands.Run("reset")
		isNil(ui().settings.size)
		falsy(SW().IsShown())
	end)

	it("shares the lock of the Monitor window", function()
		SW().Open()
		SF().title.lock:Click()
		eq(ui().locked, true)
		falsy(SF().grip:IsShown())
		falsy(W():Frame().grip:IsShown())
		falsy(drag({ "TOPLEFT", "BOTTOMLEFT", 40, 900 }))
		falsy(pull(600, 600))
		isNil(ui().settings.pos)
		isNil(ui().settings.size)
		W():Frame().titles.compact.lock:Click()
		truthy(SF().grip:IsShown())
		truthy(drag({ "TOPLEFT", "BOTTOMLEFT", 40, 900 }))
	end)

	it("shares the scale, staying where it is", function()
		SW().Open()
		drag({ "TOPLEFT", "BOTTOMLEFT", 200, 800 })
		set("char.ui.scale", 2)
		eq(SF():GetScale(), 2)
		deepEq(ui().settings.pos, { point = "TOPLEFT", relativePoint = "BOTTOMLEFT", x = 100, y = 400 })
	end)

	it("converts its place when the scale changes before it is built", function()
		boot(function(M)
			M.saved = { AzerothThreatwardenCharDB = { schema = 3, ui = { shown = true, scale = 2,
				settings = { pos = { point = "TOPLEFT", relativePoint = "BOTTOMLEFT", x = 100, y = 400 } } } } }
		end)
		isNil(SF())
		set("char.ui.scale", 1)   -- what the game's own options panel does
		deepEq(ui().settings.pos, { point = "TOPLEFT", relativePoint = "BOTTOMLEFT", x = 200, y = 800 })
		SW().Open()
		deepEq(point(SF()), { "TOPLEFT", "BOTTOMLEFT", 200, 800 })
	end)

	it("ends a drag or a resize when it is closed in the middle of it", function()
		SW().Open()
		Mock.RunScript(SF().title, "OnDragStart")
		SW().Close()
		falsy(Mock.Moving(SF()))
		SW().Open()
		Mock.RunScript(SF().grip, "OnMouseDown")
		SW().Close()
		falsy(Mock.Sizing(SF()))
	end)
end)

describe("the Settings window: Esc, combat and read-only data", function()
	it("closes with Esc alone, and stays shown when the whole interface is hidden", function()
		local seen = {}
		Mock.ns.Bus.On("SETTINGS_WINDOW_SHOWN", function(shown) seen[#seen + 1] = shown end)
		SW().Open()
		UIParent:Hide()
		deepEq(seen, { true })
		UIParent:Show()
		truthy(SW().IsShown())
		Mock.PressEscape()
		falsy(SW().IsShown())
		eq(seen[#seen], false)
		truthy(W():IsShown())
	end)

	it("opens, moves, resizes and closes in a fight with nothing that taints", function()
		Mock.combat.Enter()
		W():Frame().titles.compact.gear:Click()
		truthy(drag({ "TOPLEFT", "BOTTOMLEFT", 40, 900 }))
		truthy(pull(600, 600))
		view().pager.buttons.about:Click()
		view().pager.buttons.settings:Click()
		view().settings.theme.control.buttons.aurora:Click()
		SW().Close()
		SW().Open()
		truthy(SW().IsShown())
		Mock.combat.Leave()
		deepEq(Mock.taint, {})
		eq(#Mock.errors, 0)
	end)

	it("is made of ordinary frames only, with no template", function()
		SW().Open()
		local function walk(frame)
			isNil(Mock.Template(frame))
			for _, child in ipairs({ frame:GetChildren() }) do walk(child) end
		end
		walk(SF())
	end)

	it("writes nothing on data of a newer version, and still opens, moves and sizes", function()
		boot(function(M) M.saved = { AzerothThreatwardenCharDB = { schema = 99, ui = { shown = true } } } end)
		W():OpenPage("about")
		eq(view().pageId, "about")
		truthy(drag({ "TOPLEFT", "BOTTOMLEFT", 40, 900 }))
		truthy(pull(600, 600))
		deepEq(size(), { 600, 600 })
		SW().Close()
		deepEq(AzerothThreatwardenCharDB, { schema = 99, ui = { shown = true } })
		eq(#Mock.errors, 0)
	end)

	it("adds its keys to the saved data of a character, changing nothing there", function()
		boot(function(M)
			M.saved = { AzerothThreatwardenCharDB = { schema = 3, ui = { shown = true, lastTab = "settings", scale = 1.25,
				size = { wide = { w = 700, h = 600 } } } } }
		end)
		deepEq(ui().settings, {})
		eq(ui().lastTab, "settings", "the saved tab stays")
		truthy(W():IsShown(), "and the Monitor is what shows")
		deepEq(ui().size.wide, { w = 700, h = 600 })
		eq(ui().scale, 1.25)
		falsy(SW().IsShown())
		eq(#Mock.errors, 0)
	end)

	it("reads the monitor of a character that left the Settings tab before any tab change", function()
		boot(function(M)
			M.saved = { AzerothThreatwardenCharDB = { schema = 3, ui = { shown = true, lastTab = "settings" } } }
		end)
		local fight = Fight.new{ mobs = { { key = "boss", tokens = { "target" } } } }
		fight:at(0):start():threat("boss", "player", 500)
		fight:to(1)
		truthy(Mock.ns.ThreatScanner.active, "the Monitor tab is read")
		truthy(Mock.ns.Clutter.Minimal(), "zero-clutter counts it as the Monitor too")
	end)

	it("drops a damaged size and keeps the rest", function()
		boot(function(M)
			M.saved = { AzerothThreatwardenCharDB = { schema = 3, ui = { settings = { size = { w = "wide" },
				pos = { point = "TOP", relativePoint = "TOP", x = 0, y = -10 } } } } }
		end)
		isNil(ui().settings.size)
		eq(ui().settings.pos.point, "TOP")
	end)

	it("says what it is in /atw debug", function()
		contains(Mock.ns.Diagnostics.Report(), "created no, shown no, page -")
		SW().Open()
		local report = Mock.ns.Diagnostics.Report()
		contains(report, "created yes, shown yes, page settings")
		contains(report, "size 1056 x 756 (from the screen), columns 2, position centre")
	end)
end)

describe("the Settings window and the show rules of the Monitor", function()
	before_boot(function(M) M.features = { monitor = true, zeroclutter = false } end)

	it("keeps the Monitor open while it is shown, and cancels a pending closing", function()
		Mock.combat.Enter()
		Mock.combat.Leave()
		Mock.Advance(5)
		W():Frame().titles.compact.gear:Click()
		Mock.Advance(30)
		truthy(W():IsShown())
		Mock.combat.Enter()
		Mock.combat.Leave()
		Mock.Advance(30)
		truthy(W():IsShown(), "a fight ending with Settings open")
		SW().Close()
		Mock.combat.Enter()
		Mock.combat.Leave()
		Mock.Advance(10.1)
		falsy(W():IsShown(), "closed: the rule is back")
	end)
end)

describe("the cards in one column or two", function()
	local function cards()
		local out = {}
		for _, card in ipairs(view().settings.page.cards) do
			if card:IsShown() then out[#out + 1] = card end
		end
		return out
	end

	it("takes two columns from 2 x 340 points and a gap", function()
		local Settings = Mock.ns.Settings
		eq(Settings.Columns(691), 1)
		eq(Settings.Columns(692), 2)
		eq(Settings.MaxWidth(), Config().SIZES.settings.maxW - 2 * SW().MARGIN, "the widest window holds two full columns")
	end)

	it("reads down the first column and then down the second, as even as the order allows", function()
		SW().Open()
		local list = cards()
		local column = (1016 - 12) / 2
		local second, bottoms = false, { 0, 0 }
		for _, card in ipairs(list) do
			eq(card:GetWidth(), column)
			local which = card.x == 0 and 1 or 2
			if which == 2 then
				second = true
				eq(card.x, column + 12)
			else
				falsy(second, "no card of the first column after the second one began")
			end
			eq(card.y, bottoms[which], "under the one before it")
			bottoms[which] = card.y + card:GetHeight() + 12
		end
		truthy(second)
		local tallest = 0
		for _, card in ipairs(list) do tallest = math.max(tallest, card:GetHeight()) end
		truthy(math.abs(bottoms[1] - bottoms[2]) <= tallest + 12, "balanced")
		eq(view().settings.page.height, math.max(bottoms[1], bottoms[2]) - 12 + 8)
	end)

	it("keeps each card in its column while only the contents change", function()
		SW().Open()
		local before = {}
		for i, card in ipairs(cards()) do before[i] = card.x end
		view().settings.alertsCard.status:SetText("x")
		view().settings.alertsCard.status:Show()
		view().settings.alertsCard:Add(Mock.ns.Widgets.Button(view().settings.alertsCard, { text = "x", height = 600 }))
		view():Refresh()
		for i, card in ipairs(cards()) do eq(card.x, before[i]) end
	end)

	it("puts the warning of read-only data over both columns", function()
		boot(function(M) M.saved = { AzerothThreatwardenDB = { schema = 99 } } end)
		SW().Open()
		local warning = view().settings.readOnlyCard
		truthy(warning:IsShown())
		eq(warning:GetWidth(), 1016)
		eq(warning.y, 0)
		eq(cards()[2].y, warning:GetHeight() + 12)
	end)

	it("stacks every card in one column in a narrow window", function()
		SW().Open()
		pull(480, 600)
		eq(view().columns, 1)
		local y = 0
		for _, card in ipairs(cards()) do
			eq(card.x, 0)
			eq(card.y, y)
			eq(card:GetWidth(), 440)
			y = y + card:GetHeight() + 12
		end
	end)

	it("scrolls to a card in either column", function()
		SW().Open()
		pull(900, 420)
		local f = view().settings
		-- held by one point, so that the height is the one given: two points would give it from the window
		local scroll = f.page.scroll
		local width, point, to, toPoint, x, y = scroll:GetWidth(), scroll:GetPoint(1)
		scroll:ClearAllPoints()
		scroll:SetPoint(point, to, toPoint, x, y)
		scroll:SetSize(width, 348)
		eq(scroll:GetHeight(), 348)
		f.page:ScrollTo(f.combatCard)
		eq(f.page.scroll:GetVerticalScroll(), math.min(f.page.height - 348, f.combatCard.y))
	end)

	it("lays Info out in two columns too", function()
		SW().Open("about")
		eq(view().columns, 2)
		eq(view().info.cards[1]:GetWidth(), 502)
	end)
end)

-- Every row, pill selector, button and preview of every card fits its card, at the narrowest window (one column), at
-- the narrowest two columns and at the proportional size, in every language.
describe("every card fits its column", function()
	-- The width of a pill selector whose words start with an icon: the mock client measures the icon's code as text,
	-- the game draws 14 points.
	local function withIcons(seg)
		local total = 4
		for _, id in ipairs(seg.order) do
			local word = seg.buttons[id].label:GetText():gsub("|T.-|t", "")
			total = total + math.max(48, 14 + #word * 6 + 24) + 2
		end
		return total
	end

	local function check(code, width)
		local checked = 0
		for _, page in ipairs({ "settings", "about" }) do
			SW().Open(page)
			local pager = view().pager
			truthy(pager:GetWidth() <= width, "the page selector")
			for _, card in ipairs(view().built[page].cards) do
				local inner = card:GetWidth() - 2 * Mock.ns.Settings.CARD_PAD
				for _, item in ipairs(card:IsShown() and card.items or {}) do
					local r = item.region
					if r:IsShown() then
						local where = ("%s %s at %d: "):format(code, page, width)
						if r.control then
							local c = r.control
							checked = checked + 1
							truthy(c:GetWidth() <= inner, where .. r.label:GetText() .. " control " .. c:GetWidth())
							if not r.stacked and c:GetWidth() > 60 then
								local need = r.label:GetStringWidth() + 12 + c:GetWidth()
								truthy(need <= inner, where .. r.label:GetText() .. " needs " .. need .. " of " .. inner)
							end
						elseif r:GetObjectType() ~= "FontString" and not item.stretch then
							checked = checked + 1
							local wide = r:GetWidth()
							if page == "settings" and r == view().settings.profile then wide = withIcons(r) end
							truthy(wide <= inner, where .. "a part of " .. wide .. " in " .. inner)
							if r.style and r.label then
								truthy(r.label:GetStringWidth() <= r:GetWidth() - 8, where .. r.label:GetText())
							end
						end
					end
				end
			end
		end
		truthy(checked > 20, "the cards were really read: " .. checked)
	end

	for _, code in ipairs({ "enUS", "itIT" }) do
		it("in " .. code, function()
			boot(function(M) M.player.locale = code end)
			SW().Open()
			for _, w in ipairs({ 480, 732, 1056 }) do
				SF():SetSize(w, 600)
				Mock.RunScript(SF(), "OnSizeChanged", w, 600)
				eq(view().columns, w >= 732 and 2 or 1)
				check(code, w - 40)
			end
			eq(#Mock.errors, 0)
		end)
	end

	it("puts a control under its label where they do not fit side by side, never a switch", function()
		SW().Open()
		pull(732, 600)
		local f = view().settings
		local slider = f.scaleBox:GetParent()
		truthy(slider.stacked)
		eq(slider:GetHeight(), 12 + 4 + 24)
		falsy(f.lock.stacked)
		falsy(f.minimap.stacked)
		pull(480, 600)
		falsy(f.scaleBox:GetParent().stacked)
	end)
end)

-- View.ShowCard (M25.6, SPEC-13 §5.5): the one door for every destination of the What's new popup and of /atw view.
describe("View.ShowCard", function()
	local CARDS = { "profile", "combat", "monitor", "focus", "heatmap", "plates", "vigil", "alerts", "signals", "announce",
		"advice", "recording" }
	before_boot(function(M)
		M.features = { zeroclutter = true, profiles = true, heatmap = true, rolesignals = true, plates = true, vigilwarden = true,
			ccannounce = true, classadvice = true, news = true }
	end)

	it("opens the Settings window at each of the twelve cards the page has", function()
		for _, name in ipairs(CARDS) do
			SW().Close()
			truthy(ATW().Settings.ShowCard(name), name)
			truthy(SW().IsShown(), name)
			eq(view().pageId, "settings", name)
			truthy(view().settings[name .. "Card"], name)
			eq(#Mock.errors, 0, name)
		end
	end)

	it("scrolls to the card", function()
		SW().Close()
		truthy(ATW().Settings.ShowCard("recording"))
		local page = view().settings.page
		local card = view().settings.recordingCard
		truthy(page.scroll:GetVerticalScroll() > 0, "the last cards are below the top")
		truthy(card:IsShown())
		SW().Close()
		truthy(ATW().Settings.ShowCard("profile"))
		eq(view().settings.page.scroll:GetVerticalScroll() <= page.scroll:GetVerticalScroll(), true)
	end)

	it("answers false for a card that is not there, and for a name it does not know", function()
		SW().Close()
		falsy(ATW().Settings.ShowCard("nothing"))
		falsy(ATW().Settings.ShowCard(""))
	end)

	it("answers false for a card of a function that is off", function()
		boot(function(M) M.features = { ccannounce = false, classadvice = false, news = true } end)
		falsy(ATW().Settings.ShowCard("announce"))
		falsy(ATW().Settings.ShowCard("advice"))
	end)

	it("is what /atw view uses for the Combat view card", function()
		SW().Close()
		eq(ATW().Settings.ShowCombatView(), ATW().Settings.ShowCard("combat"))
	end)
end)
