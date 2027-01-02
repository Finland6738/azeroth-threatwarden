-- The keyboard on the *Features* page (M23.3b, SPEC-03 §8.7; UI/FeaturesPage.lua): Tab and Shift+Tab move through the button
-- and the rows (left column, then right), Space or Enter uses the control, a ring shows where it is and the page scrolls to
-- it. Heard only out of combat, with the pointer over the window and the page shown; every other key is the game's.

local ALL = { monitor = true, alerts = true, coach = true, recording = true, reports = true, timeline = true, replay = true,
	analytics = true, export = true, multitarget = true, profiles = true, heatmap = true, accessibility = true, zeroclutter = true,
	aggrolost = true, timetopull = true, rolesignals = true, plates = true, preaggro = true, platethreat = true, classadvice = true,
	tactics = true, callicons = true, coachflee = true, coachpet = true, vigilwarden = true, explain = true, cursorthreat = true,
	alertflash = true, rangebands = true, proximity = true, restguard = true, clicktarget = true, direction = true,
	groupdistance = true, ccannounce = true, poolalert = true, featuretoggles = true, news = true }
local function on(M) M.features = ALL end

local function ATW() return AzerothThreatwarden end
local function FT() return ATW().FeatureToggles end
local function Config() return ATW().Config end
local function L(key) return ATW().L[key] end
local function SW() return ATW().SettingsWindow end
local function get(id) return Config():Get(FT().Get(id).path) end
local function set(id, value) truthy(Config():Set(FT().Get(id).path, value), id) end
local function frame() Mock.Advance(0.02, 0.02) end

-- Opens the page with the pointer over the window; returns the page's state, the view and the frame that listens.
local function open(width)
	SW().Open("features")
	local win = SW().frame
	if width then
		win:SetSize(width, 700)
		Mock.RunScript(win, "OnSizeChanged", width, 700)
	end
	local view = SW().View()
	view:Refresh()
	Mock.mouseOver = win
	return view.features, view, view.features.keys
end

local function press(k, key) return Mock.PressKey(k, key) end
local function tab(k) return press(k, "TAB") end

-- The controls in the order the specification gives: the button, then the left column from the top, then the right.
local function expected(f)
	local list = { f.all }
	local cards = {}
	for _, card in ipairs(f.page.cards) do if card.rows then cards[#cards + 1] = card end end
	table.sort(cards, function(a, b)
		if a.x ~= b.x then return a.x < b.x end
		return a.y < b.y
	end)
	for _, card in ipairs(cards) do
		for _, e in ipairs(card.rows) do list[#list + 1] = e.line end
	end
	return list
end

local function entryAt(f, frame)
	for _, e in ipairs(f.entries) do if e.line == frame then return e end end
end

describe("Tab and Shift+Tab (SPEC-03 §8.7)", function()
	before_boot(on)

	for _, width in ipairs({ 900, 480 }) do
		local name = width == 900 and "two columns" or "one column"

		it("reach the button and every row once, in the order of the page, in " .. name, function()
			local f, view, k = open(width)
			eq(view.columns, width == 900 and 2 or 1)
			truthy(k:IsKeyboardEnabled())
			local want = expected(f)
			eq(#want, 41, "the button and 40 rows")
			isNil(k.at, "nothing is chosen before the first Tab")
			falsy(f.ring:IsShown())
			for i, frame in ipairs(want) do
				falsy(tab(k), "Tab is taken")
				eq(k.at, frame, "step " .. i)
				truthy(f.ring:IsShown())
			end
			falsy(tab(k))
			eq(k.at, f.all, "after the last one it is the first again")
			Mock.modifiers.shift = true
			falsy(tab(k))
			eq(k.at, want[#want], "Shift+Tab goes back round")
			falsy(tab(k))
			eq(k.at, want[#want - 1])
			Mock.modifiers.shift = nil
			eq(#Mock.errors, 0)
		end)

		it("go down the left column before the right one, in " .. name, function()
			local f = open(width)
			local want = expected(f)
			local seen = {}
			for _, frame in ipairs(want) do
				local e = entryAt(f, frame)
				if e then seen[#seen + 1] = e.card.group end
			end
			local groups, last = {}, nil
			for _, g in ipairs(seen) do
				if g ~= last then groups[#groups + 1] = g last = g end
			end
			if width == 900 then
				-- four cards on the left, four on the right (the addon's last) (SPEC-03 §8.7)
				deepEq(groups, { "monitor", "coach", "announce", "recording", "mobs", "plates", "vigil", "addon" })
			else
				deepEq(groups, FT().GROUPS)
			end
		end)
	end

	it("start from the last row with Shift+Tab", function()
		local f, _, k = open()
		local want = expected(f)
		Mock.modifiers.shift = true
		falsy(tab(k))
		Mock.modifiers.shift = nil
		eq(k.at, want[#want])
	end)

	it("pass over a row that cannot be used, to read why, and Space there does nothing", function()
		ATW().Features.coachflee = false
		set("coachFlee", true)
		set("coach", false)
		local f, _, k = open()
		local e = f.byId.advice
		falsy(e.switch:IsEnabled())
		local before = get("advice")
		repeat falsy(tab(k)) until k.at == e.line
		truthy(f.ring:IsShown())
		truthy(e.note:GetText() ~= "", "the reason is on the row")
		falsy(press(k, "SPACE"), "taken, not given to the game")
		falsy(press(k, "ENTER"))
		eq(get("advice"), before)
		local version = f.byId.coachFlee
		repeat falsy(tab(k)) until k.at == version.line
		falsy(press(k, "SPACE"))
		eq(get("coachFlee"), true, "a function the version does not have writes nothing")
		eq(#Mock.errors, 0)
	end)
end)

describe("Space and Enter", function()
	before_boot(on)

	it("turn the switch of the row over, as a click does", function()
		local f, _, k = open()
		local e = f.byId.heatRows
		repeat tab(k) until k.at == e.line
		local was = get("heatRows")
		falsy(press(k, "SPACE"))
		eq(get("heatRows"), not was)
		eq(e.switch:IsOn(), not was)
		falsy(press(k, "ENTER"))
		eq(get("heatRows"), was)
		eq(e.switch:IsOn(), was)
		eq(#Mock.errors, 0)
	end)

	it("do nothing, and are the game's, while no control is chosen", function()
		local _, _, k = open()
		truthy(press(k, "SPACE"))
		truthy(press(k, "ENTER"))
	end)

	it("are the game's with Shift, Ctrl or Alt held, and so is Tab with Ctrl or Alt", function()
		local f, _, k = open()
		tab(k)
		for _, mod in ipairs({ "shift", "ctrl", "alt" }) do
			Mock.modifiers[mod] = true
			truthy(press(k, "SPACE"), mod)
			truthy(press(k, "ENTER"), mod)
			Mock.modifiers[mod] = nil
		end
		for _, mod in ipairs({ "ctrl", "alt" }) do
			Mock.modifiers[mod] = true
			truthy(press(k, "TAB"), mod)
			Mock.modifiers[mod] = nil
		end
		eq(k.at, f.all, "nothing moved")
	end)

	it("work the button as the mouse does: the first asks, the second goes, and a move of the focus takes the first back", function()
		for _, row in ipairs(FT().LIST) do set(row.id, false) end
		local f, _, k = open()
		falsy(tab(k))
		eq(k.at, f.all)
		eq(f.all:GetLabel(), L("FEATURES_ALL"))
		falsy(press(k, "SPACE"))
		eq(f.all:GetLabel(), L("FEATURES_ALL_CONFIRM"))
		falsy(FT().Running())
		falsy(tab(k))
		eq(f.all:GetLabel(), L("FEATURES_ALL"), "the focus moved away: disarmed")
		Mock.modifiers.shift = true
		tab(k)
		Mock.modifiers.shift = nil
		eq(k.at, f.all)
		falsy(press(k, "ENTER"))
		falsy(press(k, "SPACE"))
		truthy(FT().Running())
		falsy(f.all:IsEnabled())
		falsy(press(k, "SPACE"), "taken, and nothing while it works")
		local frames = 0
		while FT().Running() and frames < 80 do frame() frames = frames + 1 end
		for _, row in ipairs(FT().LIST) do
			if not row.optional then eq(get(row.id), true, row.id) end
		end
		eq(#Mock.errors, 0)
	end)

	it("never turn the crowd control announcement on but by the key of its own row", function()
		set("announce", false)
		for _, row in ipairs(FT().LIST) do if row.id ~= "announce" then set(row.id, false) end end
		local f, _, k = open()
		-- every Tab, a full round and back
		for _ = 1, 45 do tab(k) end
		Mock.modifiers.shift = true
		for _ = 1, 45 do tab(k) end
		Mock.modifiers.shift = nil
		eq(get("announce"), false)
		-- the button, both clicks, by key
		repeat tab(k) until k.at == f.all
		press(k, "SPACE")
		press(k, "SPACE")
		local frames = 0
		while FT().Running() and frames < 80 do frame() frames = frames + 1 end
		eq(get("announce"), false, "the button leaves it")
		-- its own row
		repeat tab(k) until k.at == f.byId.announce.line
		falsy(press(k, "SPACE"))
		eq(get("announce"), true, "the player's own key on its own row")
		eq(#Mock.errors, 0)
	end)
end)

describe("the ring and the scrolling", function()
	before_boot(on)

	it("goes round the chosen row, 2 points wide and 2 off it, in four edges", function()
		local f, _, k = open()
		tab(k)
		tab(k)
		local line = f.byId[f.cards.monitor.rows[1].id].line
		eq(k.at, line)
		eq(f.ring:GetParent(), f.page.frame, "in the page, so that it scrolls with it")
		eq(#f.ring.edges, 4)
		for _, edge in ipairs(f.ring.edges) do
			truthy(edge:IsShown())
			local point, rel, _, x, y = edge:GetPoint(1)
			eq(rel, line)
			eq(math.abs(x), 4, "2 for the gap and 2 for the line")
			eq(math.abs(y), 4)
		end
		local px = ATW().Theme.Px(2, f.ring)
		eq(f.ring.edges[1]:GetHeight(), px)
		eq(f.ring.edges[3]:GetWidth(), px)
		-- and it moves with the focus
		tab(k)
		eq(f.ring.edges[1]:GetPoint(1), "TOPLEFT")
		local _, rel = f.ring.edges[1]:GetPoint(1)
		eq(rel, k.at)
		truthy(rel ~= line)
	end)

	it("goes with a click, with the pointer leaving the page and with the page", function()
		local f, view, k = open()
		tab(k)
		truthy(f.ring:IsShown())
		Mock.RunScript(f.entries[1].switch, "OnMouseDown", "LeftButton")
		falsy(f.ring:IsShown())
		isNil(k.at)
		tab(k)
		truthy(f.ring:IsShown())
		Mock.mouseOver = nil
		Mock.RunScript(f.page.scroll, "OnLeave")
		falsy(f.ring:IsShown())
		isNil(k.at)
		Mock.mouseOver = SW().frame
		tab(k)
		truthy(f.ring:IsShown())
		view:ShowPage("settings")
		falsy(f.ring:IsShown())
		isNil(k.at)
		eq(#Mock.errors, 0)
	end)

	it("goes when a key comes with the pointer away, and the key is the game's", function()
		local f, _, k = open()
		tab(k)
		Mock.mouseOver = nil
		truthy(press(k, "TAB"))
		falsy(f.ring:IsShown())
		isNil(k.at)
	end)

	it("makes the page scroll so that the row is seen, from the first to the last and back", function()
		local f, view, k = open(900)
		-- held by one point, so that the height is the one given: two points would give it from the window
		local scroll = f.page.scroll
		local width, point, to, toPoint, x, y = scroll:GetWidth(), scroll:GetPoint(1)
		scroll:ClearAllPoints()
		scroll:SetPoint(point, to, toPoint, x, y)
		scroll:SetSize(width, 200)
		view:Layout()
		eq(scroll:GetHeight(), 200)
		local range = math.max(0, f.page.height - 200)
		truthy(range > 0, "the page is taller than the window")
		local want = expected(f)
		eq(f.page.scroll:GetVerticalScroll(), 0)
		local function seen(frame)
			local down = -select(5, frame:GetPoint(1))
			local top = f.byId and entryAt(f, frame) and entryAt(f, frame).card.y + down or 0
			local now = f.page.scroll:GetVerticalScroll()
			return top >= now and top + frame:GetHeight() <= now + 200
		end
		for i = 1, #want do
			tab(k)
			truthy(seen(want[i]), "row " .. i .. " is in view")
		end
		tab(k)
		eq(k.at, f.all)
		eq(f.page.scroll:GetVerticalScroll(), 0, "the button is at the top")
		Mock.modifiers.shift = true
		tab(k)
		Mock.modifiers.shift = nil
		truthy(f.page.scroll:GetVerticalScroll() > 0, "the last row is at the end")
		truthy(f.page.scroll:GetVerticalScroll() <= range)
		eq(#Mock.errors, 0)
	end)

	it("has no frame of its own that runs: the keyboard costs nothing while idle", function()
		local f, _, k = open()
		isNil(k:GetScript("OnUpdate"))
		isNil(f.ring:GetScript("OnUpdate"))
		tab(k)
		isNil(f.ring:GetScript("OnUpdate"))
	end)
end)

describe("when the keys are not heard (SPEC-05 §5.5)", function()
	before_boot(on)

	it("leave every other key to the game, Esc and the movement keys included", function()
		local f, _, k = open()
		tab(k)
		for _, key in ipairs({ "W", "A", "S", "D", "Q", "E", "UP", "DOWN", "LEFT", "RIGHT", "ESCAPE", "F1", "1", "5",
			"BACKSPACE", "LSHIFT" }) do
			truthy(press(k, key), key)
		end
		eq(k.at and true, true, "the choice is still there")
	end)

	it("hear nothing with the pointer away from the window", function()
		local f, _, k = open()
		Mock.mouseOver = nil
		for _, key in ipairs({ "TAB", "SPACE", "ENTER" }) do truthy(press(k, key), key) end
		isNil(k.at)
		eq(Mock.errors and #Mock.errors, 0)
	end)

	it("hear nothing in combat, never call the keyboard functions in lockdown and come back after it", function()
		local f, _, k = open()
		tab(k)
		Mock.combat.Enter()
		falsy(k:IsKeyboardEnabled(), "released at once")
		falsy(f.ring:IsShown())
		for _, key in ipairs({ "TAB", "SPACE", "ENTER" }) do truthy(press(k, key), key) end
		-- the page opened or redrawn in the fight: no keys either
		SW().Close()
		SW().Open("features")
		Mock.mouseOver = SW().frame
		falsy(k:IsKeyboardEnabled())
		f.page:Refresh()
		falsy(k:IsKeyboardEnabled())
		eq(Mock.blocked, 0)
		Mock.combat.Leave()
		truthy(k:IsKeyboardEnabled())
		falsy(tab(k))
		truthy(f.ring:IsShown())
		eq(Mock.blocked, 0)
		eq(#Mock.errors, 0)
	end)

	it("let go of a key that comes in a fight the event has not yet been heard", function()
		local f, _, k = open()
		tab(k)
		-- the listener has not run: the frame still has its keys, the game says the fight is on
		Mock.combat.Enter()
		k:EnableKeyboard(true)
		k.on = true
		press(k, "TAB")
		falsy(k:IsKeyboardEnabled())
		falsy(f.ring:IsShown())
		eq(Mock.blocked, 0, "and it does not call the keyboard function in the fight")
	end)

	it("hear nothing while another page is shown, and hear again when the page comes back", function()
		local f, view, k = open()
		truthy(k:IsKeyboardEnabled())
		view:ShowPage("settings")
		falsy(k:IsKeyboardEnabled())
		truthy(press(k, "TAB"))
		view:ShowPage("features")
		truthy(k:IsKeyboardEnabled())
		falsy(tab(k))
		SW().Close()
		falsy(k:IsKeyboardEnabled(), "and with the window closed")
		SW().Open("features")
		truthy(k:IsKeyboardEnabled())
		eq(#Mock.errors, 0)
	end)

	it("hear nothing on a client without SetPropagateKeyboardInput", function()
		boot(function(M)
			M.features = ALL
			M.OnFilesLoaded(function() M.RemoveMethod("SetPropagateKeyboardInput") end)
		end)
		local f, _, k = open()
		falsy(k:IsKeyboardEnabled())
		truthy(press(k, "TAB"))
		isNil(k.at)
		eq(#Mock.errors, 0)
	end)

	it("are also heard on the page in the game's own panel, with the pointer over it", function()
		local panel = ATW().Settings.panel
		panel:Show()
		panel.view:ShowPage("features")
		local f = panel.view.features
		local k = f.keys
		truthy(k:IsKeyboardEnabled())
		Mock.mouseOver = panel
		falsy(tab(k))
		eq(k.at, f.all)
		Mock.mouseOver = nil
		truthy(tab(k))
	end)

	it("do not exist with the developer's switch off: no page, no keys", function()
		boot(function(M) M.features = { monitor = true, alerts = true, featuretoggles = false } end)
		SW().Open("features")
		isNil(SW().View().features)
	end)
end)
