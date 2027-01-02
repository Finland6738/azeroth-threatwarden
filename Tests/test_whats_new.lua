-- Data/WhatsNew.lua and the folder AzerothThreatwarden_News (M25.3, SPEC-13 §3, §4, §6, §7; ADR 0036): every question of
-- the login, every reason to wait alone and when the game does not say, the ten seconds, the three quiet ticks and the five
-- minutes; what is offered; never twice for a version; written as seen only once the window is on the screen; every way the
-- folder can fail; nothing left running with nothing to show; the costs. The window is M25.5 (test_news_window.lua): here a
-- made-up one takes its place, and the versions are made up too.

local MODULE = "AzerothThreatwarden_News"
local SETTING, SEEN = "account.settings.features.news", "account.newsSeen"

local function W() return Mock.ns.WhatsNew end
local function Config() return Mock.ns.Config end
local function seen() return AzerothThreatwardenDB.newsSeen end
-- How many times the popup's own folder was asked for (the reports have one too, ADR 0043).
local function loads()
	local n = 0
	for _, name in ipairs(Mock.addonCalls.loaded) do if name == MODULE then n = n + 1 end end
	return n
end
local function ticking() return Mock.ns.Scheduler.IsRunning("news") end
local function frame() Mock.Advance(0.02, 0.02) end

-- Three versions as the folder will hold them, the newest first; the middle one with nothing to say.
local function release(version, count)
	local items = {}
	for i = 1, count do items[i] = { id = "ITEM" .. i, icon = "user" } end
	return { version = version, items = items }
end
local RELEASES = { release("0.24.0", 2), release("0.23.1", 0), release("0.23.0", 1) }

-- A client whose addon and folder have these versions. saved: the account's data (nil: a new installation).
local function client(options)
	return function(M)
		M.features = { news = true }
		local own = options.version or "v0.24.0"
		local latest = options.latest
		if latest == nil then latest = "0.24.0" end
		M.toc = { AzerothThreatwarden = { Version = own }, [MODULE] = { Version = options.folder or own, ["X-News-Latest"] = latest } }
		if options.saved then M.saved = { AzerothThreatwardenDB = options.saved } end
		if options.setup then options.setup(M) end
	end
end
local function account(newsSeen, extra)
	local data = { schema = 9, newsSeen = newsSeen }
	for k, v in pairs(extra or {}) do data[k] = v end
	return data
end

-- The made-up window: what the core asked the view to draw. `answer` is what the window says (true: on the screen).
local window
local function withWindow(answer, releases)
	window = { shows = {} }
	if answer == nil then answer = true end
	local load = C_AddOns.LoadAddOn
	if not load then return end
	C_AddOns.LoadAddOn = function(name)
		local a, b = load(name)
		local News = Mock.moduleNs[MODULE]
		if News and News.ns then
			News.RELEASES = releases or RELEASES
			News.Show = function(list, skipped)
				local versions = {}
				for i, r in ipairs(list) do versions[i] = r.version end
				window.shows[#window.shows + 1] = { versions = versions, skipped = skipped, frame = GetTime(), seen = seen() }
				if answer == "error" then error("the window fails") end
				return answer
			end
		end
		return a, b
	end
end
local function login(options, answer, releases)
	boot(client(options))
	withWindow(answer, releases)
end

describe("versions as numbers (SPEC-13 §4.2)", function()
	it("reads a version without the v and without the suffix of a pre-release, and nothing else", function()
		local V = W().Version
		eq(V("v0.24.0"), "0.24.0")
		eq(V("0.24.0"), "0.24.0")
		eq(V("v0.24.0-rc.1"), "0.24.0")
		eq(V("v1.0.0-3-gabc1234"), "1.0.0")
		for _, bad in ipairs({ "@project-version@", "", "none", "v1", "1.2", "1.2.3.4", "1.2.3 beta", "1.2.x", "v" }) do
			isNil(V(bad), bad)
		end
		isNil(V(nil))
		isNil(V(24))
	end)

	it("compares them part by part, and what is not known comes first", function()
		local C = W().Compare
		eq(C("0.24.0", "0.24.0"), 0)
		truthy(C("0.9.0", "0.24.0") < 0)
		truthy(C("0.24.10", "0.24.9") > 0)
		truthy(C("1.0.0", "0.99.99") > 0)
		truthy(C("", "0.0.1") < 0)
		truthy(C("0.0.1", "") > 0)
		eq(C("", ""), 0)
	end)
end)

describe("the questions of the login (SPEC-13 §3.1)", function()
	-- The state, what is saved after it, and that nothing was loaded and nothing runs.
	local function ends(state, saved)
		eq(W().state, state)
		eq(seen(), saved, state)
		falsy(ticking(), state)
		Mock.Advance(20)
		eq(loads(), 0, state)
		eq(W().state, state)
		eq(seen(), saved, state)
		eq(#Mock.errors, 0)
	end

	it("1: the switch of the version off: nothing is asked and nothing is written, not even the version seen", function()
		login({ saved = account("0.23.0"), setup = function(M) M.features = { news = false } end })
		ends("off", "0.23.0")
		eq(Mock.addonCalls.GetAddOnMetadata, 1, "the one question of the probe of Compat")
	end)

	it("1: the player's switch off: the same, and turned on again the news come at the next login", function()
		login({ saved = account("0.23.0", { settings = { features = { news = false } } }) })
		ends("off", "0.23.0")
		eq(Mock.addonCalls.GetAddOnMetadata, 1)
		truthy(Config():Set(SETTING, true))
		Mock.Advance(20)
		eq(loads(), 0, "not in this session")
		Mock.Reload()
		eq(W().state, "waiting")
	end)

	it("1: the player's switch counts only while the Features page is in the version (SPEC-03 §8.9)", function()
		login({ saved = account("0.23.0", { settings = { features = { news = false } } }),
			setup = function(M) M.features = { news = true, featuretoggles = false } end })
		eq(W().state, "waiting")
	end)

	it("2: a development copy says no version", function()
		login({ version = "@project-version@", saved = account("0.23.0") })
		ends("dev", "0.23.0")
		login({ version = "@project-version@" })
		ends("dev", "")
	end)

	it("3: an account that cannot be written would ask at every login", function()
		login({ saved = { schema = 10, newsSeen = "0.23.0" } })
		truthy(Config():IsReadOnly("account"))
		ends("read-only", "0.23.0")
	end)

	it("4: a new installation has seen everything", function()
		login({})
		ends("first", "0.24.0")
		Mock.Reload()
		ends("seen", "0.24.0")
	end)

	it("5: the version that runs is the one seen, or lower: the saved value never goes down", function()
		login({ saved = account("0.24.0") })
		ends("seen", "0.24.0")
		login({ saved = account("0.25.1") })
		ends("seen", "0.25.1")
		login({ version = "v0.24.0-rc.1", saved = account("0.24.0") })
		ends("seen", "0.24.0")
	end)

	it("6: the folder is not there, or is of another version: not written, the news come when it is right again", function()
		login({ saved = account("0.23.0"), setup = function(M) M.toc[MODULE] = false end })
		ends("missing", "0.23.0")
		login({ saved = account("0.23.0"), folder = "v0.23.1" })
		ends("version", "0.23.0")
		Mock.world.toc[MODULE].Version = "v0.24.0"
		Mock.Reload()
		eq(W().state, "waiting")
	end)

	it("6: a game that fails or answers an empty text about the folder: it counts as missing", function()
		for _, answer in ipairs({ function() error("no such addon") end, function() return "" end,
			function() return Mock.Secret("string") end }) do
			login({ saved = account("0.23.0"), setup = function(M)
				local get = C_AddOns.GetAddOnMetadata
				C_AddOns.GetAddOnMetadata = function(name, field)
					if name == MODULE then return answer() end
					return get(name, field)
				end
			end })
			ends("missing", "0.23.0")
		end
	end)

	it("7: nothing newer to say than what was seen: written as seen, nothing loaded", function()
		login({ saved = account("0.23.0"), latest = "none" })
		ends("nothing", "0.24.0")
		login({ saved = account("0.23.1"), latest = "0.23.1" })
		ends("nothing", "0.24.0")
		login({ saved = account(""), latest = "none" })
		ends("nothing", "0.24.0")
		login({ saved = account("0.23.1"), latest = "0.25.0" })
		ends("nothing", "0.24.0")
	end)

	it("7: a folder that does not say its latest news, or says it badly, is no answer: nothing is written", function()
		for _, latest in ipairs({ false, "", "soon" }) do
			login({ saved = account("0.23.0"), latest = latest })
			ends("unknown", "0.23.0")
		end
	end)

	it("after seven yes only the tick runs, at 1 Hz", function()
		login({ saved = account("0.23.0") })
		eq(W().state, "waiting")
		truthy(ticking())
		eq(Mock.ns.Scheduler.Rate("news"), 1)
		eq(loads(), 0)
		eq(seen(), "0.23.0")
	end)
end)

describe("the quiet moment (SPEC-13 §3.2)", function()
	before_boot(client({ saved = account("0.23.0") }))
	local function shown() return #window.shows end

	it("opens ten seconds after the login, not before, in the frame after the one that loads the folder", function()
		withWindow()
		Mock.Advance(9.5)
		eq(loads(), 0)
		local loadedAt
		local load = C_AddOns.LoadAddOn
		C_AddOns.LoadAddOn = function(name)
			loadedAt = GetTime()
			local a, b = load(name)
			eq(shown(), 0, "not in the frame that loads")
			eq(seen(), "0.23.0", "not written yet")
			return a, b
		end
		Mock.Advance(1)
		eq(loads(), 1)
		deepEq(Mock.addonCalls.loaded, { MODULE }, "that folder and no other")
		eq(shown(), 1)
		truthy(window.shows[1].frame > loadedAt)
		eq(window.shows[1].seen, "0.23.0", "written after the window is on the screen")
		eq(seen(), "0.24.0")
		eq(W().state, "open")
		falsy(ticking())
	end)

	-- Each reason: its word, what it is, how it begins, how it ends, and which window.
	local WINDOW = { IsShown = function() return true end }
	local function answers(...)
		local values = { ... }
		return function() return unpack(values) end
	end
	local REASONS = {
		{ "combat", "the fight of the addon", function() AzerothThreatwarden.inCombat = true end,
			function() AzerothThreatwarden.inCombat = false end },
		{ "combat", "the lockdown of the game", function() C_RestrictedActions.InCombatLockdown = answers(true) end,
			function() C_RestrictedActions.InCombatLockdown = answers(false) end },
		{ "instance", "a dungeon", function() IsInInstance = answers(true, "party") end, function() IsInInstance = answers(false, "none") end },
		{ "instance", "a battleground", function() IsInInstance = answers(true, "pvp") end, function() IsInInstance = answers(false, "none") end },
		{ "instance", "an arena", function() IsInInstance = answers(true, "arena") end, function() IsInInstance = answers(false, "none") end },
		{ "cinematic", "a cinematic", function() Mock.screen.cinematic = true end, function() Mock.screen.cinematic = false end },
		{ "cinematic", "a scene", function() Mock.screen.scene = true end, function() Mock.screen.scene = false end },
		{ "hidden", "the hidden interface", function() UIParent:Hide() end, function() UIParent:Show() end },
		{ "own", "Settings", function() AzerothThreatwarden.SettingsWindow.Open("settings") end,
			function() AzerothThreatwarden.SettingsWindow.Close() end },
		{ "own", "/atw debug", function() Mock.ns.DiagnosticsBox:Open("x") end, function() Mock.ns.DiagnosticsBox:Hide() end },
		{ "own", "the replay", function() Mock.ns.ReportsDoor.Load() Mock.ns.ReplayWindow.frame = CreateFrame("Frame") end,
			function() Mock.ns.ReplayWindow.frame:Hide() end },
		{ "own", "the export", function() Mock.ns.ReportsDoor.Load() Mock.ns.ExportBox.frame = CreateFrame("Frame") end,
			function() Mock.ns.ExportBox.frame:Hide() end },
		{ "demo", "the demo", function() Mock.ns.Demo.Start() end, function() Mock.ns.Demo.Stop() end },
	}
	for _, place in ipairs({ "left", "center", "right", "doublewide", "fullscreen" }) do
		REASONS[#REASONS + 1] = { "window", "a window of the game, " .. place, function() Mock.screen.panels[place] = WINDOW end,
			function() Mock.screen.panels[place] = nil end, place }
	end
	for _, name in ipairs({ "WorldMapFrame", "GameMenuFrame", "SettingsPanel" }) do
		REASONS[#REASONS + 1] = { "window", name, function() _G[name] = CreateFrame("Frame", name, UIParent) end,
			function() _G[name]:Hide() end, name }
	end
	for _, case in ipairs(REASONS) do
		it("waits for " .. case[2] .. ", alone", function()
			withWindow()
			isNil(W().Reason(), "a quiet client")
			case[3]()
			local why, which = W().Reason()
			eq(why, case[1])
			eq(which, case[5])
			Mock.Advance(30)
			eq(loads(), 0)
			eq(seen(), "0.23.0")
			truthy(ticking())
			case[4]()
			isNil(W().Reason())
			Mock.Advance(1.9)
			eq(loads(), 0, "three quiet ticks in a row")
			Mock.Advance(1.3)
			eq(shown(), 1)
			eq(seen(), "0.24.0")
			eq(#Mock.errors, 0)
		end)
	end

	it("waits when the game does not say about the combat, the instance and the interface", function()
		local lockdown, older, instance, parent = C_RestrictedActions.InCombatLockdown, InCombatLockdown, IsInInstance, UIParent
		for _, answer in ipairs({ function() error("no answer") end, function() return nil end,
			function() return Mock.Secret("boolean") end }) do
			C_RestrictedActions.InCombatLockdown, InCombatLockdown = answer, answer
			eq(W().Reason(), "combat")
			C_RestrictedActions.InCombatLockdown, InCombatLockdown = lockdown, older
			IsInInstance = answer
			eq(W().Reason(), "instance")
			IsInInstance = instance
			UIParent = { IsShown = answer }
			eq(W().Reason(), "hidden")
			UIParent = parent
			isNil(W().Reason())
		end
		C_RestrictedActions.InCombatLockdown = nil
		isNil(W().Reason(), "the older function answers")
		InCombatLockdown = nil
		eq(W().Reason(), "combat", "neither")
		InCombatLockdown, IsInInstance = older, nil
		eq(W().Reason(), "instance")
		IsInInstance, UIParent = instance, nil
		eq(W().Reason(), "hidden")
		UIParent = parent
		isNil(W().Reason())
	end)

	it("goes on as if they were not there when the game does not say about films and windows, and /atw debug says so", function()
		withWindow()
		local LINE = "the game does not say which windows are open (GetUIPanel)"
		falsy(Mock.ns.Diagnostics.Report():find(LINE, 1, true))
		for _, answer in ipairs({ "error", "secret" }) do
			Mock.screen.cinematic, Mock.screen.scene, Mock.screen.panels.center = answer, answer, answer
			isNil(W().Reason())
			contains(Mock.ns.Diagnostics.Report(), LINE)
		end
		WorldMapFrame = { IsShown = function() return Mock.Secret("boolean") end }
		isNil(W().Reason())
		WorldMapFrame = Mock.Secret("table")
		isNil(W().Reason())
		GetUIPanel, InCinematic, IsInCinematicScene, WorldMapFrame = nil, nil, nil, nil
		isNil(W().Reason())
		contains(Mock.ns.Diagnostics.Report(), LINE)
		Mock.Advance(11)
		eq(shown(), 1)
	end)

	it("does not take a hidden frame left in a place for a window", function()
		Mock.screen.panels.left = { IsShown = function() return false end }
		isNil(W().Reason())
	end)

	it("does not wait for the Monitor's window and the mob window: they are overlays", function()
		AzerothThreatwarden.Window:Open()
		Mock.ns.MobWindow.Open()
		isNil(W().Reason())
	end)

	it("counts the three ticks again after every reason", function()
		withWindow()
		Mock.Advance(8.5)
		for _ = 1, 4 do
			Mock.screen.cinematic = true
			Mock.Advance(1)
			Mock.screen.cinematic = false
			Mock.Advance(2)
			eq(loads(), 0)
		end
		Mock.Advance(1.2)
		eq(shown(), 1)
	end)

	it("gives up after five minutes without writing the version, and asks again at the next login", function()
		withWindow()
		Mock.screen.panels.center = WINDOW
		Mock.Advance(299)
		eq(W().state, "waiting")
		Mock.Advance(1.5)
		eq(W().state, "late")
		falsy(ticking())
		Mock.screen.panels.center = nil
		Mock.Advance(30)
		eq(loads(), 0)
		eq(seen(), "0.23.0")
		Mock.Reload()
		withWindow()
		Mock.Advance(11)
		eq(shown(), 1)
	end)

	it("stops at once when the player turns it off while it waits", function()
		withWindow()
		Mock.Advance(5)
		truthy(Config():Set(SETTING, false))
		Mock.Advance(1.1)
		falsy(ticking())
		eq(W().state, "off")
		Mock.Advance(20)
		eq(loads(), 0)
		eq(seen(), "0.23.0")
	end)

	it("waits again when a fight begins between the load and the window; the folder is not asked for twice", function()
		withWindow()
		local load = C_AddOns.LoadAddOn
		C_AddOns.LoadAddOn = function(name)
			local a, b = load(name)
			AzerothThreatwarden.inCombat = true
			return a, b
		end
		Mock.Advance(12)
		eq(loads(), 1)
		eq(shown(), 0)
		eq(seen(), "0.23.0")
		eq(W().state, "waiting")
		truthy(ticking())
		AzerothThreatwarden.inCombat = false
		Mock.Advance(4)
		eq(shown(), 1)
		eq(loads(), 1)
		eq(seen(), "0.24.0")
	end)

	it("does not start without timers, and says it", function()
		boot(client({ saved = account("0.23.0"), setup = function(M) M.Remove("C_Timer.NewTicker") end }))
		eq(W().state, "failed")
		falsy(ticking())
		eq(seen(), "0.23.0")
	end)
end)

describe("once for each version and account (WN-01, SPEC-13 §4.2)", function()
	it("never opens twice: after a while, a fight, a /reload and a new login", function()
		login({ saved = account("0.23.0") })
		Mock.Advance(12)
		eq(#window.shows, 1)
		Mock.Advance(400)
		eq(#window.shows, 1)
		Mock.Fire("PLAYER_REGEN_DISABLED")
		Mock.Advance(2)
		Mock.Fire("PLAYER_REGEN_ENABLED")
		Mock.Advance(20)
		eq(#window.shows, 1, "a fight that closed it does not bring it back")
		for _ = 1, 2 do
			Mock.Reload()
			withWindow()
			eq(W().state, "seen")
			Mock.Advance(30)
			eq(#window.shows, 0)
			eq(loads(), 0)
		end
		Mock.Relog(60)
		withWindow()
		Mock.Advance(30)
		eq(#window.shows, 0)
	end)

	it("offers what each saved value asks for", function()
		local function offered(newsSeen, releases)
			login({ saved = account(newsSeen) }, true, releases)
			Mock.Advance(12)
			eq(#window.shows, 1, tostring(newsSeen))
			return window.shows[1]
		end
		local all = { "0.24.0", "0.23.0" }
		local first = offered(nil)
		deepEq(first.versions, all, "from a version without the popup: all with something to say")
		eq(first.skipped, false, "it is not known what the player had")
		deepEq(offered("").versions, all)
		local one = offered("0.23.0")
		deepEq(one.versions, { "0.24.0" }, "only the newer ones")
		eq(one.skipped, false)
		local skipped = offered("0.22.0")
		deepEq(skipped.versions, all)
		eq(skipped.skipped, true)
		local above = offered("0.22.0", { release("0.25.0", 1), release("0.24.0", 1), release("0.23.0", 1) })
		deepEq(above.versions, all, "a version above the one that runs is ignored")
	end)

	it("opens for an update whose own version has nothing to say, when a skipped one does", function()
		login({ version = "v0.24.1", latest = "0.24.0", saved = account("0.23.1") }, true,
			{ release("0.24.1", 0), release("0.24.0", 2), release("0.23.1", 0) })
		Mock.Advance(12)
		deepEq(window.shows[1].versions, { "0.24.0" })
		eq(seen(), "0.24.1", "the version that runs, not the one shown")
	end)

	it("puts a damaged value back to not known, says so, and shows at most once more", function()
		login({ saved = account("yesterday") })
		eq(seen(), "")
		contains(table.concat(Config().issues, "\n"), "account.newsSeen: reset (not an allowed value)")
		Mock.Advance(12)
		eq(#window.shows, 1)
		eq(seen(), "0.24.0")
	end)

	it("is not written when the window did not come: it is not on the screen, it fails, there is nothing to draw", function()
		for _, case in ipairs({ { false }, { "error" }, { true, {} } }) do
			login({ saved = account("0.23.0") }, case[1], case[2])
			Mock.Advance(12)
			eq(seen(), "0.23.0", tostring(case[1]))
			eq(W().state, "failed")
			falsy(ticking())
			eq(#Mock.errors, 0, "the error is kept for /atw debug, the player sees nothing")
		end
	end)
end)

describe("the folder (SPEC-13 §6.1)", function()
	it("is not loaded at the login, joins the core once when it is, and leaves no global", function()
		login({ saved = account("0.23.0") })
		isNil(Mock.moduleNs[MODULE])
		falsy(C_AddOns.IsAddOnLoaded(MODULE))
		local globals = Mock.NewGlobals()
		Mock.Advance(12)
		local News = Mock.moduleNs[MODULE]
		truthy(C_AddOns.IsAddOnLoaded(MODULE))
		truthy(News.ns == Mock.ns)
		eq(Mock.ns.moduleState[MODULE], "joined")
		truthy(W().view == News.view)
		deepEq(Mock.NewGlobals(), globals)
		falsy(W().RegisterView({ Open = function() end }), "one view only")
		contains(Mock.ReadSource(MODULE .. "/Module.lua"), "local API = " .. W().MODULE_API)
	end)

	it("has the TOC of ADR 0036: on demand, the core first, the core's version, no saved data", function()
		local toc = readFile(MODULE .. "/" .. MODULE .. ".toc")
		for _, line in ipairs({ "## LoadOnDemand: 1", "## Dependencies: AzerothThreatwarden", "## Version: @project-version@",
			"## Title: " .. W().MODULE_TITLE }) do
			contains(toc, line .. "\n")
		end
		-- the newest version with news, or none (M25.4: tools/check_news.py keeps it equal to the data)
		matches(toc, "\n## X%-News%-Latest: %d+%.%d+%.%d+\n")
		falsy(toc:find("## SavedVariables", 1, true))
		eq(W().MODULE, MODULE)
	end)

	it("is refused by the core while the switch is off: none of its files does anything", function()
		boot(client({ setup = function(M) M.features = { news = false } end }))
		C_AddOns.LoadAddOn(MODULE)
		isNil(Mock.moduleNs[MODULE].ns)
		isNil(Mock.moduleNs[MODULE].view)
		eq(Mock.ns.moduleState[MODULE], "off")
		isNil(W().view)
		eq(#Mock.errors, 0)
	end)
end)

describe("when the folder does not come (SPEC-13 §6.3)", function()
	-- By itself: nothing is seen, nothing is written, one attempt for the session. By hand: the word of the reason.
	local function byHand()
		local answers = {}
		W().Open(function(ok, why) answers[#answers + 1] = ok and "open" or why end)
		frame()
		frame()
		eq(#answers, 1)
		return answers[1]
	end
	local function fails(state, tried, setup)
		login({ saved = account("0.23.0"), setup = setup })
		Mock.Advance(12)
		eq(W().state, state)
		eq(loads(), tried, state)
		eq(seen(), "0.23.0", state)
		falsy(ticking(), state)
		eq(#window.shows, 0)
		eq(byHand(), state)
		Mock.Advance(400)
		eq(loads(), tried, state .. ": one attempt for each session")
		eq(#Mock.errors, 0)
		eq(Mock.PlainOutput(), "", "nothing in the chat")
	end

	it("unticked in the AddOns list: DISABLED", function()
		fails("disabled", 1, function(M) M.addons = { [MODULE] = false } end)
		contains(Mock.ns.Diagnostics.Report(), "news: disabled (DISABLED)")
	end)

	it("not installed: no metadata, nothing is asked to load", function()
		fails("missing", 0, function(M) M.toc[MODULE] = false end)
	end)

	it("not installed, and only LoadAddOn says so", function()
		fails("missing", 1, function(M) M.world.loadAnswer = "MISSING" end)
	end)

	it("of another version, read before it is loaded", function()
		fails("version", 0, function(M) M.toc[MODULE].Version = "v0.23.0" end)
	end)

	it("of another version of the interface: the core refuses the join", function()
		fails("version", 1, function(M) M.OnFilesLoaded(function() Mock.ns.MODULES[MODULE] = 9 end) end)
	end)

	it("another reason of the game", function()
		fails("failed", 1, function(M) M.world.loadAnswer = "INTERFACE_VERSION" end)
		contains(Mock.ns.Diagnostics.Report(), "news: failed (INTERFACE_VERSION)")
	end)

	it("an error of the function, kept for /atw debug", function()
		fails("failed", 1, function(M) M.world.loadAnswer = "error" end)
		contains(Mock.ns.Diagnostics.Report(), "LoadAddOn: ")
	end)

	it("no answer at all, and nothing loaded", function()
		fails("failed", 1, function(M) M.world.loadAnswer = "refused" end)
	end)

	it("no such function in this client", function()
		fails("failed", 0, function(M) M.Remove("C_AddOns.LoadAddOn") end)
		contains(Mock.ns.Diagnostics.Report(), "news: failed (missing function)")
	end)

	it("a file of the folder with an error: the game shows it, the popup does not come", function()
		login({ saved = account("0.23.0") })
		C_AddOns.LoadAddOn = function()
			Mock.safecall(function() error("a broken file") end)
			return true
		end
		Mock.Advance(12)
		eq(W().state, "failed")
		eq(seen(), "0.23.0")
		eq(#Mock.errors, 1)
		Mock.ClearErrors()
	end)

	it("believes the folder and not the answer: loaded without a word, or with a hidden one", function()
		for _, answer in ipairs({ "silent", "secret" }) do
			login({ saved = account("0.23.0"), setup = function(M) M.world.loadAnswer = answer end })
			Mock.Advance(12)
			eq(#window.shows, 1, answer)
			eq(seen(), "0.24.0")
		end
	end)

	it("in combat: by itself it waits, by hand it says after the fight, and it is no attempt", function()
		login({ saved = account("0.23.0") })
		AzerothThreatwarden.inCombat = true
		Mock.Advance(12)
		eq(byHand(), "combat")
		eq(W().state, "waiting")
		eq(loads(), 0)
		AzerothThreatwarden.inCombat = false
		eq(byHand(), "open")
	end)

	it("never touches the AddOns list and asks for no folder but its own, the legend's and the reports'", function()
		login({ saved = account("0.23.0") })
		Mock.Advance(12)
		local asks = 0
		for _, file in ipairs(Mock.loadedFiles) do
			if not file:find("/Libs/") then
				local code = Mock.ReadSource(file) and Mock.ReadSource(file):gsub("%-%-[^\n]*", "") or ""
				for _, name in ipairs({ "EnableAddOn", "DisableAddOn", "EnableAllAddOns", "DisableAllAddOns", "SaveAddOns", "ResetAddOns" }) do
					isNil(Mock.addonCalls[name], name)
					falsy(code:find(name, 1, true), file .. " names " .. name)
				end
				for argument in code:gmatch("Compat%.LoadAddon(%b())") do
					asks = asks + 1
					truthy(argument == "(folder)" or argument == "(WhatsNew.MODULE)" or argument == "(LegendPage.MODULE)"
						or argument == "(Door.MODULE)",
						file .. argument)
				end
			end
		end
		eq(asks, 4, "the function and its three calls: this popup's, the legend's and the reports'")
	end)
end)

describe("opened by hand (SPEC-13 §4.2, §4.3)", function()
	local function open()
		local result
		truthy(W().Open(function(ok, why) result = ok or why end))
		isNil(result, "not in the frame of the click")
		frame()
		frame()
		return result
	end

	it("shows every version with something to say, also the ones seen, as other versions", function()
		login({ saved = account("0.24.0") })
		eq(open(), true)
		deepEq(window.shows[1].versions, { "0.24.0", "0.23.0" })
		eq(window.shows[1].skipped, false)
		eq(open(), true)
		eq(loads(), 1, "loaded once")
		eq(#window.shows, 2)
	end)

	it("works with the player's switch off, and then writes nothing", function()
		login({ saved = account("0.23.0", { settings = { features = { news = false } } }) })
		eq(open(), true)
		eq(seen(), "0.23.0")
	end)

	it("while it waits, takes the place of the popup that was to come", function()
		login({ saved = account("0.23.0") })
		Mock.Advance(3)
		eq(open(), true)
		eq(seen(), "0.24.0")
		falsy(ticking())
		Mock.Advance(30)
		eq(#window.shows, 1)
	end)

	it("a second click in the same frame, and the popup's own moment, do not open it twice", function()
		login({ saved = account("0.23.0") })
		Mock.Advance(9.95, 0.05)
		local second
		truthy(W().Open())
		falsy(W().Open(function(_, why) second = why end))
		eq(second, "loading")
		Mock.Advance(3)
		eq(#window.shows, 1)
		eq(loads(), 1)
	end)

	it("in a fight that begins in between it does not open, and the popup goes on waiting", function()
		login({ saved = account("0.23.0") })
		local result
		W().Open(function(_, why) result = why end)
		AzerothThreatwarden.inCombat = true
		frame()
		frame()
		eq(result, "combat")
		eq(W().state, "waiting")
		truthy(ticking())
		eq(#window.shows, 0)
	end)

	it("works in a development copy, whose folder is one too", function()
		login({ version = "@project-version@", saved = account("0.23.0") })
		eq(open(), true)
		eq(seen(), "0.23.0")
	end)

	it("says off without the switch of the version", function()
		login({ setup = function(M) M.features = { news = false } end })
		local why
		falsy(W().Open(function(_, reason) why = reason end))
		eq(why, "off")
		eq(loads(), 0)
	end)
end)

describe("nothing to show leaves nothing (WN-03, SPEC-13 §7)", function()
	-- What runs or is registered after the login.
	local EVENTS = { "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD", "ADDON_LOADED", "PLAYER_LOGIN",
		"CINEMATIC_START", "CINEMATIC_STOP", "ZONE_CHANGED_NEW_AREA" }
	local function state()
		local bus, events = {}, {}
		for _, line in ipairs(Mock.ns.Bus.DebugLines()) do
			if line:find("listener(s)", 1, true) then bus[#bus + 1] = line end
		end
		for i, name in ipairs(EVENTS) do events[i] = Mock.Listeners(name) end
		return { bus = bus, events = events, ticks = Mock.ns.Scheduler.Active(), timers = Mock.PendingTimers(), frames = Mock.madeFrames }
	end
	local function counted(options)
		return function(M)
			local plain = CreateFrame
			M.madeFrames = 0
			CreateFrame = function(...)
				M.madeFrames = M.madeFrames + 1
				return plain(...)
			end
			client(options)(M)
		end
	end
	local CASES = {
		{ "the version seen", { saved = account("0.24.0") } },
		{ "a new installation", {} },
		{ "nothing newer to say", { saved = account("0.23.0"), latest = "none" } },
		{ "a development copy", { version = "@project-version@", saved = account("0.23.0") } },
		{ "a folder that is not there", { saved = account("0.23.0"), setup = function(M) M.toc[MODULE] = false end } },
	}
	for _, case in ipairs(CASES) do
		it(case[1] .. ": the frames, events, ticks, timers and listeners of the switch off, and no load", function()
			boot(counted(case[2]))
			local on, questions = state(), Mock.addonCalls.GetAddOnMetadata
			eq(loads(), 0)
			local off = {}
			for k, v in pairs(case[2]) do off[k] = v end
			off.setup = function(M)
				if case[2].setup then case[2].setup(M) end
				M.features = { news = false }
			end
			boot(counted(off))
			deepEq(on, state())
			truthy(on.frames > 0, "the frames are counted")
			truthy(questions - Mock.addonCalls.GetAddOnMetadata <= 3, "at most three questions about the addons")
		end)
	end

	it("costs at most 5 000 instructions at the login", function()
		for _, case in ipairs(CASES) do
			boot(client(case[2]))
			-- the same login again: what it wrote is taken back
			AzerothThreatwardenDB.newsSeen = case[2].saved and case[2].saved.newsSeen or ""
			local cost = T.instructions(function() W().Enable() end, 1)
			T.log(("%s: %d instructions"):format(case[1], cost))
			-- M28.3, the mock not counted: 5 000; main 2 664 -> now 1 770
			truthy(cost <= 4100, case[1] .. ": " .. cost)
		end
	end)

	it("reads the settings twice", function()
		login({ saved = account("0.24.0") })
		local reads, get = 0, Config().Get
		Config().Get = function(...)
			reads = reads + 1
			return get(...)
		end
		W().Enable()
		Config().Get = get
		eq(reads, 2)
	end)
end)

describe("the cost of waiting and of opening (SPEC-13 §7)", function()
	before_boot(client({ saved = account("0.23.0") }))

	local function grownBy(fn)
		local grown = math.huge
		for _ = 1, 3 do
			collectgarbage("collect")
			collectgarbage("stop")
			local before = collectgarbage("count")
			for _ = 1, 50 do fn() end
			grown = math.min(grown, collectgarbage("count") - before)
			collectgarbage("restart")
		end
		return grown
	end

	it("a tick takes at most 2 000 instructions and allocates nothing", function()
		-- the function of the tick, called as the client does
		local tick
		local start = Mock.ns.Scheduler.Start
		Mock.ns.Scheduler.Start = function(name, hz, fn)
			tick = fn
			return start(name, hz, fn)
		end
		W().Enable()
		Mock.ns.Scheduler.Start = start
		for _, name in ipairs({ "WorldMapFrame", "GameMenuFrame", "SettingsPanel" }) do
			_G[name] = CreateFrame("Frame", name, UIParent)
			_G[name]:Hide()
		end
		tick()
		local cost = T.instructions(tick, 1)
		T.log("a tick: " .. cost .. " instructions")
		truthy(cost <= 1110, cost)   -- M28.3: 2 000; main 1 702 -> now 812
		eq(grownBy(W().Reason), 0, "KB in 50 looks at a quiet client, every question asked")
		Mock.screen.panels.fullscreen = SettingsPanel
		SettingsPanel:Show()
		eq(grownBy(tick), 0, "KB in 50 ticks")
	end)

	it("loading the folder and opening it are two frames, each within 1 000 000 instructions", function()
		withWindow()
		Mock.Advance(9)
		local costs = {}
		for _ = 1, 40 do
			local loaded, shown = loads(), #window.shows
			local cost = T.instructions(function() Mock.Advance(0.05, 0.05) end)
			if loads() > loaded then costs.load = cost end
			if #window.shows > shown then
				eq(loads(), loaded, "not the frame that loads")
				costs.open = cost
			end
			truthy(cost <= 996800, cost)   -- M28.3: 1 000 000; main 8 800 -> now 5 600
		end
		notNil(costs.load)
		notNil(costs.open)
		T.log(("the load: %d, the opening: %d instructions"):format(costs.load, costs.open))
	end)
end)

describe("the News section of /atw debug (SPEC-13 §6.3)", function()
	local function section()
		return Mock.ns.Diagnostics.Report():match("\n== News ==\n(.-)\n\n")
	end

	it("is there only with the switch of the version on, and says off with the player's", function()
		boot(client({ setup = function(M) M.features = { news = false } end }))
		isNil(section())
		boot(client({ saved = account("0.23.0", { settings = { features = { news = false } } }) }))
		eq(section(), "news: off (setting)")
	end)

	it("says the versions, where it stands, the reason to wait and the seconds", function()
		boot(client({ saved = account("0.23.0") }))
		eq(section(), "news: waiting\nrunning 0.24.0 · seen 0.23.0\nfolder: 0.24.0 · latest news 0.24.0 · not loaded\n"
			.. "waited 0 s · now: quiet")
		Mock.screen.panels.center = { IsShown = function() return true end }
		Mock.Advance(4.05)
		contains(section(), "\nwaited 4 s · now: window (center)")
		Mock.screen.panels.center = nil
		contains(section(), "now: quiet")
	end)

	it("says what is missing", function()
		boot(client({ saved = account(""), setup = function(M) M.toc[MODULE] = false end }))
		eq(section(), "news: missing\nrunning 0.24.0 · seen not known\nfolder: missing · latest news not said · not loaded\n"
			.. "waited 0 s · now: quiet")
		boot(function(M) M.features = { news = true } end)
		eq(section(), "news: dev\nrunning development copy · seen not known\nfolder: development copy · latest news "
			.. readFile(MODULE .. "/" .. MODULE .. ".toc"):match("## X%-News%-Latest: (%S+)") .. " · not loaded\n"
			.. "waited 0 s · now: quiet")
	end)
end)
