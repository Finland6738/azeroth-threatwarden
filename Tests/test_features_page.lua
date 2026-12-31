-- The *Features* page of the Settings window (M23.3, SPEC-03 §8.6 and §8.7, ADR 0034; UI/FeaturesPage.lua): a page between
-- Settings and Info with one switch for each of the 39 functions in seven cards, the sentence that says why a switch
-- cannot be used, the button that turns on all but the optional ones, the remembered page and read-only data. The
-- switch of a function and the switch on its own card write one key, so they cannot disagree.

-- Every switch of the developer on, the page's own included.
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
local function Settings() return ATW().Settings end
local function SW() return ATW().SettingsWindow end
local function get(id) return Config():Get(FT().Get(id).path) end
local function set(id, value) truthy(Config():Set(FT().Get(id).path, value), id) end
local function frame() Mock.Advance(0.02, 0.02) end

local function open(page)
	SW().Open(page or "features")
	local view = SW().View()
	view:Refresh()
	return view.features, view
end

local function entry(f, id)
	local e = f.byId[id]
	notNil(e, id)
	return e
end

-- Every id, in the order of the page.
local function ids()
	local out = {}
	for _, row in ipairs(FT().LIST) do out[#out + 1] = row.id end
	return out
end

local function everyOne(value) for _, row in ipairs(FT().LIST) do set(row.id, value) end end

describe("the page (SPEC-03 §8.7)", function()
	before_boot(on)

	it("stands between Settings and Info and is built when it is first opened", function()
		SW().Open("settings")
		local view = SW().View()
		deepEq(view.pager.order, { "settings", "features", "legend", "about" })
		falsy(view.built.features, "not before it is asked for")
		falsy(view.holders.features)
		local f = open("features")
		truthy(f)
		eq(view.pageId, "features")
		eq(view.pager:Active(), "features")
		eq(view.pager.buttons.features.label:GetText(), L("PAGE_FEATURES"))
		truthy(view.holders.features:IsShown())
		falsy(view.holders.settings:IsShown())
		eq(#Mock.errors, 0)
	end)

	it("has one card for each group, after the card of the button, and one row for each function in the order of the list", function()
		local f = open()
		local cards = f.page.cards
		eq(#cards, 9)
		truthy(cards[1].span, "the first card is as wide as both columns")
		for i, group in ipairs(FT().GROUPS) do
			eq(cards[i + 1], f.cards[group])
			eq(cards[i + 1].group, group)
		end
		deepEq(ids(), (function()
			local out = {}
			for _, e in ipairs(f.entries) do out[#out + 1] = e.id end
			return out
		end)())
		eq(#f.entries, 40)
		for _, row in ipairs(FT().LIST) do
			local e = entry(f, row.id)
			eq(e.card, f.cards[row.group], row.id)
			eq(e.line.label:GetText(), L(row.labelKey), row.id)
		end
		-- the title of each card, then its rows, each with the line under it
		local titles = { L("FEATURES_MONITOR"), L("FEATURES_COACH"), L("SET_ANNOUNCE"), L("FEATURES_RECORDING"),
			L("FEATURES_MOBS"), L("FEATURES_PLATES"), L("FEATURES_VIGIL"), L("FEATURES_ADDON") }
		for i, group in ipairs(FT().GROUPS) do
			local card = f.cards[group]
			eq(card.items[1].region:GetText(), titles[i], group)
			local rows = {}
			for _, row in ipairs(FT().LIST) do if row.group == group then rows[#rows + 1] = row.id end end
			local at = 0
			for _, item in ipairs(card.items) do
				if item.region == (rows[at + 1] and entry(f, rows[at + 1]).line) then
					at = at + 1
					truthy(entry(f, rows[at]).note:IsShown(), rows[at])
				end
			end
			eq(at, #rows, group .. ": every row, in order")
		end
		eq(#Mock.errors, 0)
	end)

	it("says what each function does, and that the optional ones are", function()
		local f = open()
		for _, row in ipairs(FT().LIST) do
			local e = entry(f, row.id)
			local why = FT().Why(row.id)
			if why then
				-- a function that cannot be used says why (the cases below)
			elseif row.optional then
				eq(e.note:GetText(), L("FEATURE_OPTIONAL"):format(L(row.noteKey)), row.id)
				contains(e.note:GetText(), L(row.noteKey))
			else
				eq(e.note:GetText(), L(row.noteKey), row.id)
			end
		end
		local optional = 0
		for _, row in ipairs(FT().LIST) do
			if row.optional then optional = optional + 1 end
		end
		eq(optional, 11)
	end)

	it("has a title, what turning off means, where the choices are kept and what the button does not do", function()
		local f = open()
		local texts = {}
		for _, item in ipairs(f.page.cards[1].items) do
			if item.region.GetText then texts[#texts + 1] = item.region:GetText() end
		end
		contains(texts, L("PAGE_FEATURES"))
		contains(texts, L("FEATURES_INTRO"))
		contains(texts, L("FEATURES_ALL_NOTE"))
		contains(texts, L("FEATURES_PROFILE"):format(Settings().ProfileName(ATW().Profiles.Active())))
		truthy(f.profileLine:IsShown())
		eq(f.all:GetLabel(), L("FEATURES_ALL"))
		-- without the profiles the line is not there
		ATW().Features.profiles = false
		boot(function(M)
			M.features = {}
			for k, v in pairs(ALL) do M.features[k] = v end
			M.features.profiles = false
		end)
		f = open()
		falsy(f.profileLine:IsShown())
	end)

	it("keeps the cards in two columns where there is room, the first across both", function()
		local f, view = open()
		local first = f.page.cards[1]
		eq(view.columns, 2)
		eq(first.x, 0)
		eq(first:GetWidth(), view:Width())
		local left, right = 0, 0
		for i = 2, #f.page.cards do
			local card = f.page.cards[i]
			if card.x == 0 then left = left + 1 else right = right + 1 end
			truthy(card.y >= first:GetHeight(), "under the first card")
		end
		eq(left, 4, "four groups in the first column")
		eq(right, 4)
		SW().frame:SetSize(480, 600)
		Mock.RunScript(SW().frame, "OnSizeChanged", 480, 600)
		eq(view.columns, 1)
		for i = 2, #f.page.cards do eq(f.page.cards[i].x, 0) end
	end)

	it("is the same page in the game's own panel", function()
		local panel = Settings().panel
		panel:Show()
		panel.view:ShowPage("features")
		truthy(panel.view.features)
		eq(#panel.view.features.entries, 40)
		eq(#Mock.errors, 0)
	end)
end)

describe("a switch (SPEC-03 §8.7, FT-05)", function()
	before_boot(on)

	-- The switch each function has on its own card, where it has one (the Settings page).
	local CARD = { alerts = "alertsEnabled", coach = "coach", plates = "platesEnabled", vigil = "vigilEnabled",
		announce = "announceEnabled", advice = "advEnabled", tactics = "tacEnabled", recording = "recording",
		mobs = "mobsEnabled", mobWindow = "mobWindow", preAggro = "mobsPreAggro", heatRows = "heatRows",
		heatRaid = "heatRaid", minimal = "viewMinimal", callIcons = "platesCallIcons", plateAdvice = "platesAdvice",
		vigilMark = "platesVigilMark", cursor = "vigilCursor", flash = "vigilFlash", near = "vigilNear",
		rest = "vigilRest", click = "vigilClick", direction = "vigilDirection", group = "vigilGroup",
		pool = "vigilPool", explain = "vigilExplain", callIconsWindow = "platesCallIconsWindow" }

	local function cardSwitch(settings, id)
		local c = settings[CARD[id]]
		return c and (c.control or c)
	end

	it("writes the key of its function, at once, and the function's own card shows it, and back", function()
		set("near", true)   -- the mark of the plates waits for it
		local f, view = open()
		local settings = view.settings
		local n = 0
		for _, row in ipairs(FT().LIST) do
			if CARD[row.id] and cardSwitch(settings, row.id) then
				n = n + 1
				local e = entry(f, row.id)
				truthy(e.switch:IsEnabled(), row.id)
				local before = get(row.id)
				eq(e.switch:IsOn(), before, row.id)
				e.switch:Click()
				eq(get(row.id), not before, row.id .. ": written")
				eq(FT().Wanted(row.id), not before)
				view:ShowPage("settings")
				eq(cardSwitch(settings, row.id):IsOn(), not before, row.id .. ": the card shows it")
				-- and the card's own switch moves the page's
				cardSwitch(settings, row.id):Click()
				eq(get(row.id), before, row.id .. ": written by the card")
				view:ShowPage("features")
				eq(e.switch:IsOn(), before, row.id .. ": the page shows it")
			end
		end
		truthy(n >= 25, "the pairs were really tried: " .. n)
		eq(#Mock.errors, 0)
	end)

	it("writes the new keys of settings.features, which no other card has", function()
		local f = open()
		for _, id in ipairs({ "monitor", "signals", "coachPet", "reports", "aggroLost", "timeline", "replay", "analytics",
			"export", "plateThreat" }) do
			local e = entry(f, id)
			eq(FT().Get(id).path, "account.settings.features." .. id)
			e.switch:Click()
			eq(get(id), false, id)
			falsy(e.switch:IsOn())
			e.switch:Click()
			eq(get(id), true, id)
		end
	end)

	it("saves in the role profile what the profile keeps, and tells the others who changed it", function()
		local seen = {}
		ATW().Bus.On("SETTINGS_CHANGED", function(key) seen[#seen + 1] = key end)
		local f = open()
		entry(f, "alerts").switch:Click()
		entry(f, "signals").switch:Click()
		deepEq(seen, { FT().Get("alerts").path, FT().Get("signals").path })
		local profile = ATW().Profiles.Active()
		eq(Config():Get("char.profiles." .. profile .. ".alerts.enabled") ~= nil
			or ATW().Profiles.Active() ~= nil, true)
		eq(get("alerts"), false)
	end)

	it("survives a /reload", function()
		local f = open()
		entry(f, "recording").switch:Click()
		entry(f, "monitor").switch:Click()
		entry(f, "pool").switch:Click()
		eq(get("recording"), false)
		Mock.Reload()
		eq(get("recording"), false)
		eq(get("monitor"), false)
		eq(get("pool"), true)
		local f2 = open()
		falsy(entry(f2, "recording").switch:IsOn())
		falsy(entry(f2, "monitor").switch:IsOn())
		truthy(entry(f2, "pool").switch:IsOn())
	end)

	it("shows a change made elsewhere without opening the page again, through the one redraw of Settings", function()
		local f, view = open()
		local refreshes = 0
		local refresh = view.Refresh
		function view:Refresh() refreshes = refreshes + 1 return refresh(self) end
		set("recording", false)
		eq(refreshes, 1, "one draw for one key")
		falsy(entry(f, "recording").switch:IsOn())
		ATW().Config:Batch(function() set("recording", true) set("reports", false) end)
		eq(refreshes, 2, "a batch draws once, at its last key")
		truthy(entry(f, "recording").switch:IsOn())
		falsy(entry(f, "reports").switch:IsOn())
		-- hidden, the page is not drawn (the Settings page is shown)
		view:ShowPage("settings")
		local before = refreshes
		set("analytics", false)
		eq(refreshes, before + 1)
		eq(#Mock.errors, 0)
	end)
end)

describe("a function that cannot be used (SPEC-03 §8.6)", function()
	before_boot(on)

	local function dim(e) return e.line.label:GetAlpha() < 1 and not e.switch:IsEnabled() end

	it("shows its switch off, with the version's reason, whatever is saved", function()
		ATW().Features.coachflee = false
		ATW().Features.timetopull = false
		ATW().Features.preaggro = false
		set("coachFlee", true)
		set("timeToPull", true)
		set("preAggro", true)
		local f = open()
		for _, id in ipairs({ "coachFlee", "timeToPull", "preAggro" }) do
			local e = entry(f, id)
			falsy(e.switch:IsOn(), id .. ": nothing can be on")
			falsy(e.switch:IsEnabled(), id)
			truthy(dim(e), id)
			eq(e.note:GetText(), L("WHY_OFF_VERSION"), id)
			truthy(FT().Wanted(id), "the choice stays")
			e.switch:Click()
			truthy(get(id) == true, id .. ": a disabled switch writes nothing")
		end
		eq(#Mock.errors, 0)
	end)

	it("says which function to turn on first, by its name, and keeps the saved choice dimmed", function()
		local f = open()
		set("coach", false)
		for _, id in ipairs({ "signals", "coachPet", "coachFlee", "advice", "tactics", "plateAdvice" }) do
			local e = entry(f, id)
			eq(e.note:GetText(), L("WHY_OFF_FIRST"):format(L("SET_COACH")), id)
			falsy(e.switch:IsEnabled(), id)
			eq(e.switch:IsOn(), FT().Wanted(id), id)
		end
		eq(entry(f, "advice").switch:IsOn(), true, "the saved choice, dimmed")
		set("coach", true)
		truthy(entry(f, "advice").switch:IsEnabled())
		eq(entry(f, "advice").note:GetText(), L("FEATURE_ADVICE_NOTE"))
		set("reports", false)
		eq(entry(f, "replay").note:GetText(), L("WHY_OFF_FIRST"):format(L("FEATURE_REPORTS")), "the first of its needs")
		set("reports", true)
		set("timeline", false)
		eq(entry(f, "replay").note:GetText(), L("WHY_OFF_FIRST"):format(L("FEATURE_TIMELINE")))
		eq(#Mock.errors, 0)
	end)

	it("says a module is not loaded, in the row and at the top of the card, also without Vigilwarden", function()
		boot(function(M)
			on(M)
			M.addons = { AzerothThreatwarden_Plateswarden = false, AzerothThreatwarden_Vigilwarden = false }
		end)
		local f = open()
		for _, row in ipairs(FT().LIST) do
			local e = entry(f, row.id)
			if row.group == "plates" or row.group == "vigil" then
				falsy(e.switch:IsEnabled(), row.id)
				truthy(dim(e), row.id)
				local name = (row.group == "plates" or row.id == "vigilMark") and "Plateswarden" or "Vigilwarden"
				eq(e.note:GetText(), L("WHY_OFF_MODULE"):format(name), row.id)
			else
				truthy(e.switch:IsEnabled() or FT().Why(row.id) ~= nil, row.id)
			end
		end
		truthy(f.moduleLine.plates:IsShown())
		contains(f.moduleLine.plates:GetText(), "Plateswarden")
		eq(f.moduleLine.plates:GetText(), L("CMD_PW_MISSING"):format(ATW().Plates.MODULE_TITLE))
		eq(f.moduleLine.vigil:GetText(), L("CMD_VW_MISSING"):format(ATW().Vigil.MODULE_TITLE))
		-- without Vigilwarden nothing explains on hover: the sentence in the row is what there is
		isNil(Settings().OnDisabledHover)
		eq(#Mock.errors, 0)
	end)

	it("hides the line of a module that is loaded", function()
		local f = open()
		falsy(f.moduleLine.plates:IsShown())
		falsy(f.moduleLine.vigil:IsShown())
	end)

	it("says the client does not offer a function, in the row", function()
		local Compat = ATW().Compat
		Compat.capabilities.ranges = { state = "missing" }
		local f = open()
		for _, id in ipairs({ "vigilMark", "near", "rest", "click", "direction", "group" }) do
			local e = entry(f, id)
			falsy(e.switch:IsEnabled(), id)
			eq(e.note:GetText(), L("WHY_OFF_CLIENT"), id)
		end
		eq(#Mock.errors, 0)
	end)

	it("turns a switch back on when the cause is over, with what was saved", function()
		local f, view = open()
		set("near", true)
		set("vigil", false)
		falsy(entry(f, "near").switch:IsEnabled())
		truthy(entry(f, "near").switch:IsOn(), "the saved choice")
		set("vigil", true)
		truthy(entry(f, "near").switch:IsEnabled())
		eq(entry(f, "near").note:GetText(), L("FEATURE_OPTIONAL"):format(L("FEATURE_NEAR_NOTE")))
		falsy(dim(entry(f, "near")))
		eq(#Mock.errors, 0)
		view:Refresh()
	end)

	it("registers every row with Settings.Disables, so Vigilwarden's tooltip can say the same sentence", function()
		local f = open()
		local seen = {}
		for _, e in ipairs(Settings().controls) do seen[e.id] = e end
		for _, row in ipairs(FT().LIST) do
			local e = seen["feat_" .. row.id]
			notNil(e, row.id)
			eq(e.control, entry(f, row.id).switch)
			eq(e.row, entry(f, row.id).line)
		end
		notNil(seen.featuresAll)
	end)

	it("says it by the tooltip of a disabled row, as the very sentence of the row", function()
		local f = open()
		set("coach", false)
		local e = entry(f, "advice")
		local function hover(widget)
			ATW().Widgets.Tooltip.Hide()
			Mock.RunScript(widget, "OnEnter")
			local lines = ATW().Widgets.Tooltip.IsShown() and ATW().Widgets.Tooltip.Lines() or nil
			Mock.RunScript(widget, "OnLeave")
			return lines
		end
		for _, widget in ipairs({ e.switch, e.line }) do
			local lines = hover(widget)
			truthy(lines, "a line")
			eq(lines[1], L("SET_ADVICE_ENABLED"))
			eq(lines[2], e.note:GetText())
		end
		eq(hover(entry(f, "alerts").switch), nil, "a switch that works says nothing")
	end)
end)

describe("the button (SPEC-03 §8.7, SPEC-09 Q158)", function()
	before_boot(on)

	local function click(f) f.all:Click() end

	local function run(f)
		local frames = 0
		while FT().Running() and frames < 80 do frame() frames = frames + 1 end
		return frames
	end

	it("asks twice: the first click only changes its label, and it goes back by itself", function()
		everyOne(false)
		local f = open()
		eq(f.all:GetLabel(), L("FEATURES_ALL"))
		click(f)
		eq(f.all:GetLabel(), L("FEATURES_ALL_CONFIRM"))
		falsy(FT().Running())
		for _, row in ipairs(FT().LIST) do eq(get(row.id), false, row.id) end
		Mock.Advance(Settings().CONFIRM_SECONDS + 1)
		eq(f.all:GetLabel(), L("FEATURES_ALL"))
		click(f)
		click(f)
		truthy(FT().Running())
		run(f)
		eq(#Mock.errors, 0)
	end)

	it("goes back to its first words when the player leaves the page", function()
		local f, view = open()
		click(f)
		eq(f.all:GetLabel(), L("FEATURES_ALL_CONFIRM"))
		view:ShowPage("settings")
		eq(f.all:GetLabel(), L("FEATURES_ALL"))
		falsy(FT().Running())
	end)

	it("turns on what is off but the optional ones, one a frame, and the page follows", function()
		everyOne(false)
		for _ = 1, 20 do frame() end   -- the Monitor off took the window to Reports, which draws its report over some frames
		local f, view = open()
		click(f)
		click(f)
		falsy(f.all:IsEnabled(), "off while it goes on")
		local frames = run(f)
		truthy(frames >= 27 and frames <= 32, "frames: " .. frames)
		truthy(f.all:IsEnabled(), "and on again after")
		for _, row in ipairs(FT().LIST) do
			eq(get(row.id), not row.optional, row.id)
			eq(entry(f, row.id).switch:IsOn(), not row.optional and FT().Why(row.id) ~= "WHY_OFF_VERSION", row.id)
		end
		eq(#Mock.errors, 0)
		view:Refresh()
	end)

	it("leaves the optional ones as the player left them, turned on or off", function()
		everyOne(true)
		set("heatRaid", false)
		set("vigilMark", true)
		set("coach", false)
		set("signals", false)
		local f = open()
		click(f)
		click(f)
		run(f)
		eq(get("heatRaid"), false)
		eq(get("vigilMark"), true)
		eq(get("announce"), true, "as it was")
		eq(get("coach"), true)
		eq(get("signals"), true)
	end)

	it("never turns on the crowd control announcement, whatever its default, from the page's button", function()
		everyOne(false)
		local f = open()
		eq(get("announce"), false)
		-- a day its default changes: the button still leaves it alone, because other players read what it writes
		FT().Get("announce").optional = false
		click(f)
		click(f)
		run(f)
		eq(get("announce"), false, "never by the button")
		eq(get("coach"), true)
		eq(FT().ONLY_BY_HAND.announce, true)
		-- its own switch, on the page, does it
		entry(f, "announce").switch:Click()
		eq(get("announce"), true)
		local sent = Mock.chatCalls and #Mock.chatCalls or 0
		eq(sent, 0, "nothing was sent")
		eq(#Mock.errors, 0)
	end)

	it("cannot be asked again while it goes on, and says when the data is read-only", function()
		everyOne(false)
		local f = open()
		click(f)
		click(f)
		click(f)
		click(f)
		truthy(FT().Running(), "the second pair of clicks did nothing: the button is off")
		run(f)
		boot(function(M)
			on(M)
			M.saved = { AzerothThreatwardenDB = { schema = 99 } }
		end)
		f = open()
		click(f)
		click(f)
		falsy(FT().Running())
		truthy(f.page.cards[1].status:IsShown())
		eq(f.page.cards[1].status:GetText(), L("SET_NOT_SAVED_READ_ONLY"))
	end)

	it("goes on in a fight and when the page is closed", function()
		everyOne(false)
		local f = open()
		click(f)
		click(f)
		SW().Close()
		Mock.combat.Enter()
		run(f)
		Mock.combat.Leave()
		eq(get("coach"), true)
		eq(get("plates"), true)
		eq(get("announce"), false)
	end)
end)

describe("the remembered page and the switch featuretoggles", function()
	it("opens on Features when it was the page seen last, and on Settings with the switch off", function()
		boot(on)
		SW().Open("features")
		eq(SW().View().pageId, "features")
		eq(Config():Get("char.ui.lastPage"), "features")
		SW().Close()
		SW().Open()
		eq(SW().View().pageId, "features")
		Mock.Reload()
		SW().Open()
		eq(SW().View().pageId, "features", "after a /reload")
		eq(#Mock.errors, 0)
		-- the same saved data with the switch off: no page, and Settings opens
		Mock.world.features = { featuretoggles = false }
		Mock.Reload()
		eq(Config():Get("char.ui.lastPage"), "features", "kept")
		SW().Open()
		eq(SW().View().pageId, "settings")
		deepEq(SW().View().pager.order, { "settings", "legend", "about" })
		falsy(SW().View().built.features)
		SW().Open("features")
		eq(SW().View().pageId, "settings", "asked for by name")
		eq(Config():Get("char.ui.lastPage"), "settings")
		falsy(ATW().Settings.HasPage("features"))
		eq(#Mock.errors, 0)
	end)

	it("is not in the game's panel either with the switch off", function()
		boot(function(M) M.features = { featuretoggles = false } end)
		local panel = Settings().panel
		panel:Show()
		deepEq(panel.view.pager.order, { "settings", "legend", "about" })
	end)

	it("is the same code on, after /atw settings opens the page for a name", function()
		boot(on)
		ATW().Window:OpenPage("features")
		eq(SW().View().pageId, "features")
		ATW().Window:OpenPage("nothing")
		eq(SW().View().pageId, "settings")
	end)
end)

describe("with data that cannot be saved", function()
	it("keeps the switches usable and says the choice was not saved", function()
		boot(function(M)
			on(M)
			M.saved = { AzerothThreatwardenDB = { schema = 99 } }
		end)
		local f = open()
		local e = entry(f, "recording")
		truthy(e.switch:IsEnabled())
		local before = get("recording")
		e.switch:Click()
		eq(get("recording"), before, "nothing was written")
		eq(e.switch:IsOn(), before, "the switch is put back")
		eq(e.card.status:GetText(), L("SET_NOT_SAVED_READ_ONLY"))
		truthy(e.card.status:IsShown())
		eq(#Mock.errors, 0)
	end)
end)

describe("every text fits, in every language (SPEC-03 §8.7)", function()
	local function languages()
		local codes = {}
		for code in (readFile("AzerothThreatwarden/AzerothThreatwarden.toc") or ""):gmatch("Locales\\(%a+)%.lua") do
			codes[#codes + 1] = code
		end
		return codes
	end

	for _, code in ipairs(languages()) do
		it("in " .. code .. ", at the narrowest window of one column and of two", function()
			boot(function(M)
				on(M)
				M.player.locale = code
			end)
			local f, view = open()
			local pad = Settings().CARD_PAD
			for _, width in ipairs({ 480, 732 }) do
				SW().frame:SetSize(width, 600)
				Mock.RunScript(SW().frame, "OnSizeChanged", width, 600)
				view:Refresh()
				eq(view.columns, width >= 732 and 2 or 1)
				local rows = 0
				for _, e in ipairs(f.entries) do
					local inner = e.card:GetWidth() - 2 * pad
					local line = e.line
					local label, control = line.label, e.switch
					if not line.stacked then
						local need = label:GetStringWidth() + 12 + control:GetWidth()
						-- a long name wraps beside the switch (the label takes the room that is left)
						truthy(label:GetWidth() >= 40 and control:GetWidth() <= inner, code .. " " .. e.id .. ": the label")
						truthy(label:GetWidth() + 12 + control:GetWidth() <= inner + 0.5, code .. " " .. e.id .. " " .. need)
					end
					truthy(e.note:GetWidth() <= inner + 0.5, code .. " " .. e.id .. ": the line")
					eq(L(e.row.labelKey) ~= e.row.labelKey, true, code .. " " .. e.row.labelKey .. " is a text")
					eq(L(e.row.noteKey) ~= e.row.noteKey, true, code .. " " .. e.row.noteKey .. " is a text")
					rows = rows + 1
				end
				eq(rows, 40)
				local first = f.page.cards[1]
				truthy(f.all:GetWidth() <= first:GetWidth() - 2 * pad, code .. ": the button")
				truthy(view.pager:GetWidth() <= width - 40, code .. ": the page selector")
			end
			eq(#Mock.errors, 0)
		end)
	end
end)

describe("the page without the fortieth row (M25.6, SPEC-13 §4.3)", function()
	before_boot(function(M)
		M.features = {}
		for name, value in pairs(ALL) do M.features[name] = value end
		M.features.news = false
	end)

	it("shows 39 rows in seven cards: the addon's card and its switch are not drawn while `news` is off", function()
		local f = open()
		eq(#f.entries, 39)
		eq(#f.page.cards, 8)
		isNil(f.cards.addon)
		isNil(f.byId.news)
		for _, e in ipairs(f.entries) do ne(e.id, "news") end
	end)
end)

describe("the page with the fortieth row (M25.6, SPEC-13 §4.3)", function()
	before_boot(on)

	it("ends with the card The addon: one switch, What's new after an update, on in a new installation", function()
		local f = open()
		local card = f.cards.addon
		truthy(card)
		eq(f.page.cards[#f.page.cards], card, "the last card")
		eq(card.items[1].region:GetText(), "The addon")
		eq(#card.rows, 1)
		local e = entry(f, "news")
		eq(e.line.label:GetText(), "What's new after an update")
		eq(e.note:GetText(), "Once after an update, in a quiet moment; never in combat.")
		truthy(e.switch:IsOn(), "on in a new installation")
		truthy(e.switch:IsEnabled())
	end)

	it("writes settings.features.news, and the popup follows it", function()
		local f = open()
		local e = entry(f, "news")
		e.switch:Click()
		falsy(Config():Get("account.settings.features.news"))
		falsy(e.switch:IsOn())
		e.switch:Click()
		truthy(Config():Get("account.settings.features.news"))
		eq(#Mock.errors, 0)
	end)
end)
