-- Nothing on screen without a locale key (ADR 0009, SPEC-01 §12): before the interface is built, every string of the
-- language table is replaced by a marker that keeps its placeholders. Whatever a widget of the addon then shows must
-- be made of markers; the only other texts are the proper names, numbers and addresses listed here. The same screens
-- are walked in Italian, where no English sentence may remain.

local MARK = "\194\171"   -- « opens a marker, » closes it
local END = "\194\187"

before_boot(function(M) M.before21 = true end)

-- Texts that are not language: addresses and what the theme or the client gives.
local PLAIN = {
	["https://github.com/Finland6738/azeroth-threatwarden"] = true,
	["https://ko-fi.com/finland6738"] = true,
}

-- The languages of the files the TOC loads, read before the tests run so that a group can be made per language: English,
-- Italian and every translation M19 adds (SPEC-08 LOC-10).
local function shippedLanguages()
	local codes = {}
	for code in (readFile("AzerothThreatwarden/AzerothThreatwarden.toc") or ""):gmatch("Locales\\(%a+)%.lua") do
		codes[#codes + 1] = code
	end
	return codes
end

-- Replaces each string of `code` by «KEY», followed by its placeholders so that string.format still works.
local function mark(code)
	-- the Language card shows each language's own name, read from that language's table
	for _, other in ipairs(AzerothThreatwarden.Config.LANGUAGES) do
		local strings = AzerothThreatwarden.Locale.Strings(other)
		if other ~= code and strings then PLAIN[AzerothThreatwarden.Locale.Name(other)] = true end
	end
	local function markAll(strings)
		for key, text in pairs(strings) do
			local holders = {}
			for p in text:gsub("%%%%", ""):gmatch("%%[%-%+ #0]*%d*%.?%d*[cdiouxXeEfgGqs]") do holders[#holders + 1] = " " .. p end
			strings[key] = MARK .. key .. table.concat(holders) .. END
		end
		return strings
	end
	markAll(AzerothThreatwarden.Locale.Strings(code))
	-- the texts of the reports join them when their folder is loaded (ADR 0043): marked too
	local add = AzerothThreatwarden.Locale.Add
	AzerothThreatwarden.Locale.Add = function(other, builder)
		return add(other, other == code and function() return markAll(builder()) end or builder)
	end
end

-- Every window of the addon, opened on every page.
local function build()
	local ATW = AzerothThreatwarden
	local W = ATW.Window
	W:Open()
	W:OpenPage("about")
	W:OpenPage("settings")
	ATW.Settings.panel:Show()
	ATW.Settings.panel.view:ShowPage("about")
	ATW.Settings.panel.view:ShowPage("settings")
	ATW.Diagnostics.Show()
	-- the states a click brings on
	local f = ATW.SettingsWindow.View().settings
	f.reset:Click()
	ATW.ReportsWindow.Open()
	return { W:Frame(), ATW.SettingsWindow.frame, ATW.Settings.panel, ATW.ReportsWindow.frame }
end

-- Every widget under `root`: its children and regions.
local function walk(root, out)
	out[#out + 1] = root
	for _, child in ipairs({ root:GetChildren() }) do walk(child, out) end
	for _, region in ipairs({ root:GetRegions() }) do walk(region, out) end
	return out
end

-- The texts shown by the widgets under the roots, and by the diagnostic box's own parts (not its report).
local function texts(roots)
	local out = {}
	for _, root in ipairs(roots) do
		for _, widget in ipairs(walk(root, {})) do
			local kind = widget:GetObjectType()
			if (kind == "FontString" or kind == "EditBox") and type(widget:GetText()) == "string" then
				local text = widget:GetText()
				if text ~= "" then out[#out + 1] = text end
			end
		end
	end
	return out
end

-- What is left of a text once markers, numbers, punctuation and game codes are taken out.
local function leftover(text)
	if PLAIN[text] then return "" end
	local rest = text:gsub("|T.-|t", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
	rest = rest:gsub(MARK, "{"):gsub(END, "}")
	local removed = 1   -- a marker may hold another (a state inside "Threat monitor: %s"): innermost first
	while removed > 0 do rest, removed = rest:gsub("{[^{}]*}", "") end
	return (rest:gsub("[%d%p%s]", ""))
end

describe("nothing on screen without a locale key", function()
	before_boot(function(M) M.OnFilesLoaded(function() mark("enUS") end) end)

	it("in the window, its pages and the game's panel", function()
		local roots = build()
		local shown, bad = texts(roots), {}
		for _, text in ipairs(shown) do
			if leftover(text) ~= "" then bad[#bad + 1] = text end
		end
		deepEq(bad, {})
		truthy(#shown > 40, "the screens were really read: " .. #shown)
		eq(#Mock.errors, 0)
	end)

	it("in the diagnostic box, besides the report (English by rule)", function()
		AzerothThreatwarden.Diagnostics.Show()
		local box = AzerothThreatwarden.DiagnosticsBox
		local shown = 0
		for _, widget in ipairs(walk(box.frame, {})) do
			if widget:GetObjectType() == "FontString" and widget:GetText() ~= "" then
				shown = shown + 1
				eq(leftover(widget:GetText()), "", widget:GetText())
			end
		end
		truthy(shown >= 3)
	end)

	it("in the tooltips of the minimap button", function()
		AzerothThreatwarden_OnAddonCompartmentEnter("AzerothThreatwarden")
		local lines = AzerothThreatwarden.Widgets.Tooltip.Lines()
		truthy(#lines >= 5)
		for _, line in ipairs(lines) do eq(leftover(line), "", line) end
	end)

	it("and the check itself finds a literal text", function()
		eq(leftover("Hello"), "Hello")
		eq(leftover(MARK .. "KEY" .. END .. " 100%"), "")
	end)
end)

describe("nothing on screen without a locale key, with Analytics on", function()
	before_boot(function(M)
		M.features = { monitor = true, recording = true, reports = true, analytics = true, replay = true,
			timeline = true, export = true }
		M.OnFilesLoaded(function() mark("enUS") end)
	end)

	it("in the Analytics page, the report's card and the export box", function()
		local S, St = Mock.ns.Session, Mock.ns.Storage
		for i = 1, 2 do
			local s = S.New{ id = "txt-" .. i, started = 1767225600 + i, group = "party", diff = 1,
				rec = { hz = 2, warning = 80, danger = 95 } }
			S.AddUnit(s, { name = "Testchar", role = "DAMAGER", token = "player", me = true }, 0)
			S.AddMob(s, { name = "Gorrak", class = "elite", npc = 448 }, 0)
			for _, e in ipairs({ { 0, "C", 0, 0, 0, "1" }, { 0, "M", 0, 0, 0, "v" }, { 0, "T", 1 },
				{ 0, "S", 1, 1, 0, "S", "-" }, { 400, "c" } }) do
				S.AddEvent(s, e[1], e[2], e[3], e[4], e[5], e[6], e[7])
			end
			S.AddRow(s, 50, 1, 1, 400, "0")
			s.q.v[1] = 100
			S.Join(s)
			s.state, s.ended, s.dur, s.fight = "complete", "combat", 400, 400
			St.Add(s)
			St.Closed(s, true)
		end
		local W = AzerothThreatwarden.Window
		W:Open()
		Mock.ns.ReportsWindow.Open()
		local view = Mock.ns.ReportsWindow.View()
		view:Layout(900, 600)
		view:Select("txt-1")
		for _ = 1, 100 do Mock.Advance(0.05) end
		view.head.delete:Click()      -- the dialog of a deletion is a part of the window
		local roots = { W:Frame(), Mock.ns.ReportsWindow.Frame() }
		local function check()
			local shown, bad = texts(roots), {}
			for _, text in ipairs(shown) do
				-- invented names of the fight, dates and numbers are not language
				local plain = text:gsub("Gorrak", ""):gsub("Testchar", ""):gsub("·", ""):gsub("–", ""):gsub("…", "")
				local rest = leftover(plain)
				if rest ~= "" then bad[#bad + 1] = text end
			end
			deepEq(bad, {})
		end
		check()
		view.segmented.buttons.analytics:Click()
		view.analyticsPage.rows[1]:Click()
		for _ = 1, 100 do Mock.Advance(0.05) end
		truthy(view.analyticsPage.compare.table:IsShown())
		check()
		-- the export box: every label of it (the field holds the export itself, in the words of the keys)
		for _, open in ipairs({ view.analyticsPage.compare.buttons.export, "txt-1" }) do
			if type(open) == "string" then truthy(Mock.ns.ExportBox.Open("fight", open)) else open:Click() end
			for _ = 1, 100 do Mock.Advance(0.05) end
			local box = Mock.ns.ExportBox.frame
			local shown = 0
			for _, widget in ipairs(walk(box, {})) do
				if widget:GetObjectType() == "FontString" and (widget:GetText() or "") ~= "" then
					local plain = widget:GetText():gsub("Gorrak", ""):gsub("·", ""):gsub("…", "")
					shown = shown + 1
					eq(leftover(plain), "", widget:GetText())
				end
			end
			truthy(shown >= 8, "the box was really read: " .. shown)
		end
		eq(#Mock.errors, 0)
	end)
end)

describe("the screens in Italian", function()
	before_boot(function(M) M.player.locale = "itIT" end)

	it("show no English text that has an Italian one", function()
		local ATW = AzerothThreatwarden
		Mock.WholeLocales()
		local en, it_ = ATW.Locale.Strings("enUS"), ATW.Locale.Strings("itIT")
		local translated = {}
		for key, text in pairs(en) do
			if it_[key] ~= text and not key:find("^LANGUAGE_NAME") then translated[text] = key end
		end
		local found = {}
		for _, text in ipairs(texts(build())) do
			if translated[text] then found[#found + 1] = translated[text] .. ": " .. text end
		end
		deepEq(found, {})
	end)
end)

-- The Features page (M23.3): every text of it, in a client with none of the modules (the sentences of the cards that say
-- so) and with everything off (the reasons in the rows), then in Italian.
local FEATURES_ON = { monitor = true, alerts = true, coach = true, recording = true, reports = true, timeline = true,
	replay = true, analytics = true, export = true, multitarget = true, profiles = true, heatmap = true, aggrolost = true,
	rolesignals = true, plates = true, platethreat = true, classadvice = true, tactics = true, callicons = true,
	coachpet = true, vigilwarden = true, explain = true, cursorthreat = true, alertflash = true, rangebands = true,
	proximity = true, restguard = true, clicktarget = true, direction = true, groupdistance = true, ccannounce = true,
	poolalert = true, featuretoggles = true }

local function featuresPage()
	local ATW = AzerothThreatwarden
	ATW.Window:OpenPage("features")
	local view = ATW.SettingsWindow.View()
	view:Refresh()
	return view
end

describe("nothing on screen without a locale key, on the Features page (M23.3)", function()
	before_boot(function(M)
		M.features = FEATURES_ON
		M.OnFilesLoaded(function() mark("enUS") end)
	end)

	it("with the reasons of the rows, the button armed and the game's panel", function()
		local ATW = AzerothThreatwarden
		local view = featuresPage()
		ATW.Config:Set("account.settings.coach.enabled", false)
		ATW.Features.coachflee = false
		ATW.Config:Set("account.settings.vigil.proximity.enabled", true)
		view:Refresh()
		view.features.all:Click()
		ATW.Settings.panel:Show()
		ATW.Settings.panel.view:ShowPage("features")
		local shown = texts({ ATW.SettingsWindow.frame, ATW.Settings.panel })
		local bad = {}
		for _, text in ipairs(shown) do
			if leftover(text) ~= "" then bad[#bad + 1] = text end
		end
		deepEq(bad, {})
		truthy(#shown > 100, "the page was really read: " .. #shown)
		eq(#Mock.errors, 0)
	end)
end)

describe("nothing on screen without a locale key, on the Features page without the modules (M23.3)", function()
	before_boot(function(M)
		M.features = FEATURES_ON
		M.addons = { AzerothThreatwarden_Plateswarden = false, AzerothThreatwarden_Vigilwarden = false }
		M.OnFilesLoaded(function() mark("enUS") end)
	end)

	it("says which module is missing", function()
		local view = featuresPage()
		local bad = {}
		for _, text in ipairs(texts({ AzerothThreatwarden.SettingsWindow.frame })) do
			if leftover(text) ~= "" then bad[#bad + 1] = text end
		end
		deepEq(bad, {})
		eq(#Mock.errors, 0)
		truthy(view.features.moduleLine.plates:IsShown())
	end)
end)

describe("the Features page in Italian (M23.3)", function()
	before_boot(function(M)
		M.features = FEATURES_ON
		M.player.locale = "itIT"
	end)

	it("shows no English text that has an Italian one", function()
		local ATW = AzerothThreatwarden
		Mock.WholeLocales()
		local en, it_ = ATW.Locale.Strings("enUS"), ATW.Locale.Strings("itIT")
		local translated = {}
		for key, text in pairs(en) do
			if it_[key] ~= text and not key:find("^LANGUAGE_NAME") then translated[text] = key end
		end
		local view = featuresPage()
		ATW.Config:Set("account.settings.coach.enabled", false)
		view:Refresh()
		local found = {}
		for _, text in ipairs(texts({ ATW.SettingsWindow.frame })) do
			if translated[text] then found[#found + 1] = translated[text] .. ": " .. text end
		end
		deepEq(found, {})
		eq(view.features.byId.coach.line.label:GetText(), "Threat Coach")
		eq(view.features.byId.advice.note:GetText(), "Prima accendi: Threat Coach.")
		eq(#Mock.errors, 0)
	end)
end)

describe("nothing on screen without a locale key, with the Dungeon Focus", function()
	before_boot(function(M)
		M.features = { monitor = true, multitarget = true, recording = false }
		M.OnFilesLoaded(function() mark("enUS") end)
	end)

	it("in the pull bar, the list, their tooltips and the Settings card", function()
		local ATW = AzerothThreatwarden
		ATW.Window:Open()
		ATW.Demo.Start()
		Mock.Advance(0.3)
		truthy(ATW.FocusList.SetOpen(true))
		local view = ATW.ThreatList.view
		view:Layout(420, 320)
		local shown = texts({ view })
		local function tooltipOf(widget)
			Mock.RunScript(widget, "OnEnter")
			for _, line in ipairs(ATW.Widgets.Tooltip.Lines()) do shown[#shown + 1] = line end
		end
		tooltipOf(view.focus.bar)
		for _, w in ipairs(view.focus.rows) do
			if w:IsShown() then tooltipOf(w) end
		end
		ATW.SettingsWindow.Open("settings")
		for _, text in ipairs(texts({ ATW.SettingsWindow.frame })) do shown[#shown + 1] = text end
		local bad = {}
		for _, text in ipairs(shown) do
			-- the invented names of the demo's units are not language
			local plain = text:gsub("Brannok", ""):gsub("Sela", ""):gsub("Kor", ""):gsub("·", ""):gsub("—", "")
				:gsub("…", "")
			if leftover(plain) ~= "" then bad[#bad + 1] = text end
		end
		deepEq(bad, {})
		truthy(#shown > 40, "the screens were really read: " .. #shown)
		eq(#Mock.errors, 0)
	end)
end)

describe("nothing on screen without a locale key, with the time to pull (M11.3)", function()
	before_boot(function(M)
		M.features = { monitor = true, multitarget = true, recording = false, timetopull = true }
		M.OnFilesLoaded(function() mark("enUS") end)
	end)

	it("in the pull bar, the column, their tooltips and the Settings card", function()
		local ATW = AzerothThreatwarden
		ATW.Window:Open()
		ATW.Demo.Start()
		Mock.Advance(0.3)
		truthy(ATW.FocusList.SetOpen(true))
		local view = ATW.ThreatList.view
		view:Layout(420, 320)
		local shown = texts({ view })
		local function tooltipOf(widget)
			Mock.RunScript(widget, "OnEnter")
			for _, line in ipairs(ATW.Widgets.Tooltip.Lines()) do shown[#shown + 1] = line end
		end
		tooltipOf(view.focus.bar)
		for _, w in ipairs(view.focus.rows) do
			if w:IsShown() then tooltipOf(w) end
		end
		ATW.SettingsWindow.Open("settings")
		for _, text in ipairs(texts({ ATW.SettingsWindow.frame })) do shown[#shown + 1] = text end
		local bad = {}
		for _, text in ipairs(shown) do
			-- the invented names of the demo's units are not language
			local plain = text:gsub("Brannok", ""):gsub("Sela", ""):gsub("Kor", ""):gsub("·", ""):gsub("—", "")
				:gsub("…", "")
			if leftover(plain) ~= "" then bad[#bad + 1] = text end
		end
		deepEq(bad, {})
		truthy(#shown > 40, "the screens were really read: " .. #shown)
		eq(#Mock.errors, 0)
	end)
end)

describe("nothing on screen without a locale key, with the profiles (M8.2)", function()
	before_boot(function(M)
		M.features = { profiles = true }
		M.OnFilesLoaded(function() mark("enUS") end)
	end)

	it("in the Profile card, in every state it can show, and in the Reset card", function()
		local ATW = AzerothThreatwarden
		local shown = {}
		local function read()
			ATW.SettingsWindow.View():Refresh()
			for _, text in ipairs(texts({ ATW.Window:Frame(), ATW.SettingsWindow.frame })) do shown[#shown + 1] = text end
		end
		build()
		read()
		Mock.player.role = "TANK"
		Mock.Fire("PLAYER_ROLES_ASSIGNED")
		read()
		Mock.player.role = "NONE"
		Mock.Fire("PLAYER_ROLES_ASSIGNED")
		read()
		UnitGroupRolesAssigned = function() return Mock.Secret("string") end
		Mock.Fire("PLAYER_ROLES_ASSIGNED")
		read()
		local f = ATW.SettingsWindow.View().settings
		f.profileCopy:Click()
		ATW.Widgets.Menu.frame.rows[1]:Click()
		f.profileReset:Click()
		read()
		local pull = Fight.new{ mobs = { { key = "boss", tokens = { "target" } } } }
		pull:at(0):start()
		pull:at(1):call(function()
			f.profile.buttons.healer:Click()
			read()
		end)
		pull:at(2):stop()
		pull:finish()
		local bad = {}
		for _, text in ipairs(shown) do
			-- the Monitor beside Settings shows the invented mob's name, which is not language
			if leftover((text:gsub("…", ""):gsub("Boss", ""))) ~= "" then bad[#bad + 1] = text end
		end
		deepEq(bad, {})
		local all = table.concat(shown, "\n")
		for _, key in ipairs({ "PROFILE_TITLE", "PROFILE_AUTO", "PROFILE_ROLE_DETECTED", "PROFILE_ROLE_NONE",
			"PROFILE_ROLE_UNREADABLE", "PROFILE_COPY_CONFIRM", "PROFILE_RESET_CONFIRM", "PROFILE_NOTE", "PROFILE_PENDING",
			"SET_RESET_TEXT_PROFILES", "ROLE_TANK" }) do
			contains(all, key, key .. " was on screen")
		end
		eq(#Mock.errors, 0)
	end)
end)

describe("the Profile card in Italian", function()
	before_boot(function(M)
		M.features = { profiles = true }
		M.player.locale = "itIT"
	end)

	it("shows no English text that has an Italian one, and its words fit their places", function()
		local ATW = AzerothThreatwarden
		Mock.WholeLocales()
		local en, it_ = ATW.Locale.Strings("enUS"), ATW.Locale.Strings("itIT")
		local translated = {}
		for key, text in pairs(en) do
			if it_[key] ~= text and not key:find("^LANGUAGE_NAME") then translated[text] = key end
		end
		build()
		local f = ATW.SettingsWindow.View().settings
		Mock.player.role = "HEALER"
		Mock.Fire("PLAYER_ROLES_ASSIGNED")
		local found = {}
		for _, text in ipairs(texts({ ATW.Window:Frame(), ATW.SettingsWindow.frame })) do
			if translated[text] then found[#found + 1] = translated[text] .. ": " .. text end
		end
		deepEq(found, {})
		eq(f.profileRole:GetText(), "Ruolo nel gruppo: Guaritore (rilevato)")
		f.profileCopy:Click()
		ATW.Widgets.Menu.frame.rows[1]:Click()
		eq(f.profileCopy:GetLabel(), "Clicca ancora per copiare da Tank")
		truthy(f.profileCopy.label:GetStringWidth() <= f.profileCopy:GetWidth() - 16, "the longest label fits its button")
	end)
end)

describe("nothing on screen without a locale key, with accessibility (M8.4)", function()
	before_boot(function(M)
		M.features = { monitor = true, alerts = true, coach = true, multitarget = true, accessibility = true }
		M.OnFilesLoaded(function() mark("enUS") end)
	end)

	it("in the Appearance card and in the monitor, with every kind of marks", function()
		local ATW = AzerothThreatwarden
		local shown = {}
		local function read()
			ATW.SettingsWindow.View():Refresh()
			for _, text in ipairs(texts({ ATW.Window:Frame(), ATW.SettingsWindow.frame })) do shown[#shown + 1] = text end
		end
		build()
		local pull = Fight.new{ mobs = { { key = "boss", tokens = { "target" } },
			{ key = "add", tokens = { "nameplate1" } } } }
		pull:at(0):start():threat("boss", "player", 500):threat("add", "player", 400)
		pull:to(3)
		ATW.ThreatList.view:Layout(380, 320)
		for _, mode in ipairs({ "text", "icons", "both" }) do
			ATW.Config:Set("account.settings.marks", mode)
			ATW.Alerts.ToggleMute()
			read()
			ATW.Alerts.ToggleMute()
			read()
		end
		local names = { Boss = true, Add = true, Testchar = true }   -- the units of the invented pull
		local bad = {}
		for _, text in ipairs(shown) do
			if not names[text] and leftover(text) ~= "" then bad[#bad + 1] = text end
		end
		deepEq(bad, {})
		local all = table.concat(shown, "\n")
		for _, key in ipairs({ "SET_COLOURS", "PALETTE_REDGREEN", "SET_MARKS", "MARK_MODE_TEXT", "MARK_MUTE" }) do
			contains(all, key, key .. " was on screen")
		end
		eq(#Mock.errors, 0)
	end)
end)

-- LOC-04 (SPEC-08 §7): in every language present, the words of the state badges, of the compact tabs and of the marks
-- fit at the minimum size. A key a partial language lacks shows in English. The mock's width: 6 pt a glyph, 12 for a
-- wide one (LOC-10).
local BADGE_MAX = 96   -- the state column of a row: the icon, the paddings (25 pt) and the word

local function fitProblems(words, base, trendWidth, minWidth)
	local problems = {}
	local function width(key)
		return Mock.TextWidth(words[key] or base[key])
	end
	local function limit(keys, extra, most)
		for _, key in ipairs(keys) do
			if width(key) + extra > most then problems[#problems + 1] = key end
		end
	end
	limit({ "STATE_SAFE", "STATE_WARNING", "STATE_DANGER", "STATE_UNKNOWN" }, 25, BADGE_MAX)
	limit({ "MARK_UP", "MARK_DOWN", "MARK_FLAT", "MARK_OLD" }, 0, trendWidth)
	limit({ "MARK_TANK", "MARK_HEALER", "MARK_DPS", "MARK_HOLDER", "MARK_PIN", "MARK_COACH", "MARK_MUTE" }, 0, 48)
	-- the compact tabs side by side: each its word and 8 pt on both sides, at least 48, 4 pt apart
	local tabs = -4
	for _, key in ipairs({ "TAB_MONITOR", "TAB_REPORTS", "TAB_SETTINGS" }) do
		tabs = tabs + math.max(48, width(key) + 16) + 4
	end
	if tabs > minWidth then problems[#problems + 1] = "the compact tabs: " .. tabs end
	return problems
end

describe("the short words fit their places in every language (SPEC-07 §5.3, SPEC-08 LOC-04)", function()
	before_boot(function(M) M.features = { monitor = true, multitarget = true, accessibility = true } end)

	local function limits()
		local ATW = AzerothThreatwarden
		return ATW.ThreatList.TREND_WIDTH, ATW.Config.SIZES.compact.minW
	end

	it("state badges, compact tabs and marks", function()
		local ATW = AzerothThreatwarden
		Mock.WholeLocales()
		local base, trend, minWidth = ATW.Locale.Strings("enUS"), limits()
		local seen = 0
		for _, code in ipairs(ATW.Config.LANGUAGES) do
			if code ~= "auto" then
				seen = seen + 1
				deepEq(fitProblems(ATW.Locale.Strings(code), base, trend, minWidth), {}, code)
			end
		end
		truthy(seen >= 2)
	end)

	it("and the check itself finds words too long", function()
		local base, trend, minWidth = AzerothThreatwarden.Locale.Strings("enUS"), limits()
		local long = string.rep("x", 40)
		deepEq(fitProblems({ STATE_DANGER = long, MARK_UP = long, MARK_PIN = long, TAB_SETTINGS = long }, base, trend,
			minWidth), { "STATE_DANGER", "MARK_UP", "MARK_PIN", "the compact tabs: 380" })
	end)
end)

describe("nothing on screen without a locale key, with the Combat view card (M9.4)", function()
	before_boot(function(M)
		M.features = { monitor = true, alerts = true, coach = true, multitarget = true, profiles = true, zeroclutter = true }
		M.OnFilesLoaded(function() mark("enUS") end)
	end)

	it("in every state the card can show", function()
		local ATW = AzerothThreatwarden
		local shown, used = {}, {}
		local function read()
			ATW.SettingsWindow.View():Refresh()
			for _, text in ipairs(texts({ ATW.Window:Frame(), ATW.SettingsWindow.frame })) do shown[#shown + 1] = text end
		end
		build()
		local f = ATW.SettingsWindow.View().settings
		read()
		for _, mode in ipairs({ "combat", "always", "manual", "auto" }) do
			f.viewShow:Select(mode)
			read()
		end
		Mock.units.Add("tank", { class = "WARRIOR", role = "TANK" })
		Mock.group.Set{ members = { "tank" } }
		read()
		Mock.group.Set{ raid = true, members = { "tank" } }
		for _, r in ipairs({ "HEALER", "NONE" }) do
			Mock.player.role = r
			Mock.Fire("PLAYER_ROLES_ASSIGNED")
			read()
		end
		UnitGroupRolesAssigned = function() return Mock.Secret("string") end
		Mock.Fire("PLAYER_ROLES_ASSIGNED")
		read()
		ATW.Config:Set("account.settings.mobs.enabled", false)
		ATW.Config:Set("account.settings.coach.enabled", false)
		ATW.Config:Set("account.settings.alerts.window", false)
		read()
		for _, region in ipairs({ f.viewFocus.row, f.viewStrip.row }) do
			Mock.RunScript(region, "OnEnter")
			for _, line in ipairs(ATW.Widgets.Tooltip.Lines()) do shown[#shown + 1] = line end
			Mock.RunScript(region, "OnLeave")
		end
		Mock.combat.Enter()
		ATW.SettingsWindow.Open("settings")
		read()
		local bad = {}
		for _, text in ipairs(shown) do
			if leftover((text:gsub("…", ""))) ~= "" then bad[#bad + 1] = text end
		end
		deepEq(bad, {})
		local all = table.concat(shown, "\n")
		for _, key in ipairs({ "SET_VIEW", "SET_VIEW_SHOW_NOTE_AUTO", "SET_VIEW_SHOW_NOTE_COMBAT",
			"SET_VIEW_SHOW_NOTE_ALWAYS", "SET_VIEW_SHOW_NOTE_MANUAL", "SET_VIEW_DELAY", "SET_VIEW_MINIMAL_NOTE",
			"SET_VIEW_PROFILE_NOTE", "SET_VIEW_COMBAT", "VIEW_NOW", "VIEW_NOW_SOLO", "VIEW_NOW_PARTY", "VIEW_NOW_RAID",
			"VIEW_NOW_RAID_NO_ROLE", "VIEW_NOW_RAID_UNREAD", "VIEW_NOW_BAR_OFF", "VIEW_NOW_STRIP_OFF", "VIEW_STRIP_OFF",
			"CMD_FOCUS_OFF" }) do
			contains(all, key, key .. " was on screen")
		end
		eq(#Mock.errors, 0)
	end)
end)

describe("the Combat view card in Italian (M9.4)", function()
	before_boot(function(M)
		M.features = { monitor = true, alerts = true, coach = true, multitarget = true, profiles = true, zeroclutter = true }
		M.player.locale = "itIT"
	end)

	it("shows no English text that has an Italian one", function()
		local ATW = AzerothThreatwarden
		Mock.WholeLocales()
		local en, it_ = ATW.Locale.Strings("enUS"), ATW.Locale.Strings("itIT")
		local translated = {}
		for key, text in pairs(en) do
			if it_[key] ~= text and not key:find("^LANGUAGE_NAME") then translated[text] = key end
		end
		build()
		ATW.SettingsWindow.View():Refresh()
		local found = {}
		for _, text in ipairs(texts({ ATW.Window:Frame(), ATW.SettingsWindow.frame })) do
			if translated[text] then found[#found + 1] = translated[text] .. ": " .. text end
		end
		deepEq(found, {})
		eq(#Mock.errors, 0)
	end)

	-- At the narrowest column (the window at its minimum width) every label and its control share a row without
	-- running over each other, in every language.
	for _, code in ipairs(shippedLanguages()) do
		it("fits its rows at the minimum size in " .. code, function()
			boot(function(M)
				M.features = { monitor = true, alerts = true, coach = true, multitarget = true, profiles = true,
					zeroclutter = true }
				M.player.locale = code
			end)
			local ATW = AzerothThreatwarden
			ATW.Window:OpenPage("settings")
			local view = ATW.SettingsWindow.View()
			local width = ATW.Config.SIZES.settings.minW - 2 * ATW.SettingsWindow.MARGIN
			Mock.RunScript(view, "OnSizeChanged", width, 400)
			local f = view.settings
			local inner = f.combatCard:GetWidth() - 2 * ATW.Settings.CARD_PAD
			for _, row in ipairs({ f.viewShow:GetParent(), f.hideDelay:GetParent(), f.viewMinimal, f.viewFocus.row,
				f.viewStrip.row }) do
				local need = row.label:GetStringWidth() + 12 + row.control:GetWidth()
				if row.stacked then need = row.control:GetWidth() end   -- the control under its label
				truthy(need <= inner, code .. ": " .. tostring(row.label:GetText()) .. " needs " .. need .. " of " .. inner)
			end
			for _, mode in ipairs({ "auto", "combat", "always", "manual" }) do
				f.viewShow:Select(mode)
				truthy(f.viewShow.label:GetStringWidth() <= f.viewShow:GetWidth() - 36, code .. " " .. mode)
			end
		end)
	end
end)

-- The Aggro lost cards (SPEC-05 §11.11, M10.3): nothing without a key, and the words fit at the minimum size.
describe("nothing on screen without a locale key, with the Aggro lost cards (M10.3)", function()
	local function ON()
		return { monitor = true, recording = true, reports = true, timeline = true, replay = true, aggrolost = true }
	end
	before_boot(function(M) M.features = ON() end)

	local function S() return Mock.ns.Session end
	local function St() return Mock.ns.Storage end
	local counter = 0
-- n aggro losses, one every 10 s: Kor rises from 60 % and takes Gorrak from Bram (tank) at 6.0, 16.0...; Bram takes
-- it back one second later.
local function lossFight(n, over)
	counter = counter + 1
	local spec = over or {}
	local s = S().New{ id = spec.id or ("loss-" .. counter), started = 1767225600 + counter * 100, group = "party",
		zone = "Gloomhold", rec = { hz = 2, warning = 80, danger = 95 }, after = spec.after }
	S().AddUnit(s, { name = "Testchar", role = "DAMAGER", token = "player", me = true }, 0)
	S().AddUnit(s, { name = "Bram", class = "WARRIOR", role = "TANK", token = "party1" }, 0)
	S().AddUnit(s, { name = "Kor", class = "ROGUE", role = "DAMAGER", token = "party2" }, 0)
	for u = 4, spec.units or 3 do S().AddUnit(s, { name = "Raider" .. u, token = "raid" .. u }, 0) end
	S().AddMob(s, { name = "Gorrak", class = "elite", npc = 448 }, 0)
	local state = spec.mode == "state"
	S().AddEvent(s, 0, "C", 0, 0, 0, spec.first and "r" or "1")
	S().AddEvent(s, 0, "M", 0, 0, 0, state and "s" or "v")
	S().AddEvent(s, 0, "T", 1)
	if not spec.first then S().AddEvent(s, 0, "A", 1, 2, 0, "1") end
	for u = 1, 3 do S().AddEvent(s, 0, "S", 1, u, 0, "S", "-") end
	for k = 1, n do
		local base = (k - 1) * 100
		for t = base + 10, base + 95, 5 do
			local holds = t >= base + 60 and t < base + 70
			local kor = holds and 1000 or (t < base + 60 and 600 + (t - base - 10) * 7 or 500)
			if state then
				S().AddRow(s, t, 1, 2, -1, holds and "b" or "d")
				S().AddRow(s, t, 1, 3, -1, holds and "d" or "b")
			else
				S().AddRow(s, t, 1, 1, 300, "0")
				S().AddRow(s, t, 1, 2, holds and 900 or 1000, holds and "0" or "3")
				S().AddRow(s, t, 1, 3, kor, holds and "3" or "0")
			end
			if t == base + 60 then S().AddEvent(s, t, "A", 1, 3, (spec.first and k == 1) and 0 or 2, "0", "1") end
			if t == base + 70 then S().AddEvent(s, t, "A", 1, 2, 3, "1", "0") end
		end
	end
	local dur = n * 100 + 20
	if spec.cut then S().AddEvent(s, dur, "Z", 0, 0, 0, "e") end
	S().AddEvent(s, dur, "c")
	for u = 1, #s.units do s.q.v[u], s.q.s[u], s.q.x[u] = 10, 0, 0 end
	S().Join(s)
	s.state, s.ended, s.dur, s.fight = "complete", "combat", dur, dur
	truthy(St().Add(s))
	truthy(St().Closed(s, true))
	return s
end
	local function settle() for _ = 1, 100 do Mock.Advance(0.05) end end

	it("in the cards, their tooltips, the marker's tooltip and the replay's detail", function()
		mark("enUS")
		local ATW = AzerothThreatwarden
		local s = lossFight(5, { cut = true })
		ATW.Window:Open()
		ATW.ReportsWindow.Open()
		local view = ATW.ReportsWindow.View()
		view:Layout(900, 600)
		view:Select(s.id)
		settle()
		view.lossMore.button:Click()
		settle()
		local shown = {}
		local function read(root)
			for _, text in ipairs(texts({ root })) do shown[#shown + 1] = text end
		end
		local function tooltipOf(widget)
			Mock.RunScript(widget, "OnEnter")
			for _, line in ipairs(ATW.Widgets.Tooltip.Lines()) do shown[#shown + 1] = line end
			Mock.RunScript(widget, "OnLeave")
		end
		read(view)
		for _, card in ipairs(view.losses) do
			for _, row in ipairs(card.rows) do tooltipOf(row) end
			tooltipOf(card.open)
		end
		for _, line in ipairs(Mock.ns.Timeline.Info(view.model, { t = 60, a = 0, b = view.model.dur, width = 500,
			series = { 3 }, losses = view.data })) do shown[#shown + 1] = line end
		view.losses[1].open:Click()
		settle()
		local replay = Mock.ns.ReplayWindow.frame
		truthy(replay:IsShown())
		read(replay.detail)
		local bad = {}
		for _, text in ipairs(shown) do
			local plain = text:gsub("Gorrak", ""):gsub("Testchar", ""):gsub("Bram", ""):gsub("Kor", "")
				:gsub("Gloomhold", ""):gsub("·", ""):gsub("–", ""):gsub("→", ""):gsub("…", "")
			if leftover(plain) ~= "" then bad[#bad + 1] = text end
		end
		deepEq(bad, {})
		local all = table.concat(shown, "\n")
		for _, key in ipairs({ "AGGROLOST_HEADING", "AGGROLOST_TITLE_PULL", "AGGROLOST_CAUSE", "AGGROLOST_RELATIVE",
			"AGGROLOST_OPEN", "AGGROLOST_EVENTS_CUT", "AGGROLOST_PEAK", "AGGROLOST_MARKER_PEAK" }) do
			contains(all, key, key .. " was on screen")
		end
		eq(#Mock.errors, 0)
	end)

	-- At the minimum size of the window (and of the replay), in both languages: the button and the category marker with
	-- its label fit the card's width; every longer text wraps.
	for _, code in ipairs(shippedLanguages()) do
		it("fit the smallest window in " .. code, function()
			boot(function(M)
				M.features = ON()
				M.player.locale = code
			end)
			local ATW = AzerothThreatwarden
			local before = lossFight(0)
			local s = lossFight(5, { first = true, after = before.id })
			ATW.Window:Open()
			ATW.ReportsWindow.Open()
			local view = ATW.ReportsWindow.View()
			local width = ATW.Config.SIZES.reports.minW - 2 * ATW.ReportsWindow.MARGIN
			view:Layout(width, 400)
			view:Select(s.id)
			settle()
			local card = view.losses[1]
			local inner = card:GetWidth() - 2 * ATW.Settings.CARD_PAD
			truthy(card:GetWidth() <= width, "the card in the view")
			for _, c in ipairs({ card, view.losses[2] }) do
				for _, button in ipairs({ c.open, c.previous }) do
					truthy(button:GetWidth() <= inner, code .. ": " .. button:GetLabel())
				end
				truthy(c.open.label:GetStringWidth() <= c.open:GetWidth() - 32, code .. " the icon and the words")
				for _, row in ipairs(c.rows) do
					local need = row.label:GetStringWidth() + 8 + row.marker:GetWidth()
					truthy(need <= inner, code .. ": " .. row.label:GetText() .. " needs " .. need .. " of " .. inner)
				end
			end
			truthy(view.lossMore.button:GetWidth() <= inner, code .. " " .. view.lossMore.button:GetLabel())
		end)
	end
end)

describe("nothing on screen without a locale key, with the role signals (M12.4)", function()
	before_boot(function(M)
		M.features = { monitor = true, alerts = true, coach = true, multitarget = true, timetopull = false, recording = false,
			rolesignals = true, profiles = false, heatmap = false, zeroclutter = false }
		M.OnFilesLoaded(function() mark("enUS") end)
	end)

	it("in the Signals card, in the Coach strip and its tooltip during the demo", function()
		local ATW = AzerothThreatwarden
		ATW.Demo.Start()
		local shown = {}
		for _ = 1, 22 * 5 do
			Mock.Advance(0.2)
			local tip = ATW.Coach.Current()
			if tip and tip.rule == "D7" and #shown == 0 then
				for _, text in ipairs(texts({ ATW.CoachStrip.Frame and ATW.CoachStrip.Frame() or ATW.Window:Frame() })) do
					shown[#shown + 1] = text
				end
				local message, reason = ATW.Coach.Text(tip)
				shown[#shown + 1] = message
				shown[#shown + 1] = reason
			end
		end
		truthy(#shown > 0, "D7 was on screen")
		ATW.SettingsWindow.Open("settings")
		local card = ATW.SettingsWindow.View().settings.signalsCard
		notNil(card)
		for _, text in ipairs(texts({ card })) do shown[#shown + 1] = text end
		local bad = {}
		for _, text in ipairs(shown) do
			local plain = text:gsub("Brannok", ""):gsub("Sela", ""):gsub("Kor", ""):gsub("·", ""):gsub("—", ""):gsub("…", "")
			if leftover(plain) ~= "" then bad[#bad + 1] = text end
		end
		deepEq(bad, {})
		eq(#Mock.errors, 0)
	end)
end)

describe("the Signals card in Italian, narrow (M12.4)", function()
	before_boot(function(M)
		M.features = { monitor = true, alerts = true, coach = true, multitarget = false, timetopull = false, recording = false,
			rolesignals = true, profiles = false, heatmap = false, zeroclutter = false }
		M.player.locale = "itIT"
	end)

	it("shows no English text that has an Italian one, and every text fits its place at the narrowest size", function()
		local ATW = AzerothThreatwarden
		Mock.WholeLocales()
		local en, it_ = ATW.Locale.Strings("enUS"), ATW.Locale.Strings("itIT")
		local translated = {}
		for key, text in pairs(en) do
			if it_[key] ~= text and not key:find("^LANGUAGE_NAME") then translated[text] = key end
		end
		ATW.SettingsWindow.Open("settings")
		local view = ATW.SettingsWindow.View()
		Mock.RunScript(view, "OnSizeChanged", 300, 400)   -- one narrow column
		local f = view.settings
		local found = {}
		for _, text in ipairs(texts({ f.signalsCard })) do
			if translated[text] then found[#found + 1] = translated[text] .. ": " .. text end
		end
		deepEq(found, {})
		for _, row in ipairs({ f.sigOtherMob, f.sigSpread, f.sigDrop }) do
			local used = row.label:GetStringHeight() + (row.stacked and row.control:GetHeight() or 0)
			truthy(row:GetHeight() >= used - 0.5, row.label:GetText() .. ": " .. row:GetHeight() .. " < " .. used)
		end
		eq(#Mock.errors, 0)
	end)
end)

describe("nothing on screen without a locale key, on the plates (M14.5)", function()
	before_boot(function(M)
		M.features = { plates = true }
		M.units.Add("a", { name = "Brannok", hostile = true, level = -1, marker = 3, classification = "elite" })
		M.units.Add("b", { name = "Sela", hostile = true, level = 12 })
	end)

	it("in the name, the level and the unknown forms", function()
		mark("enUS")
		Mock.plates.Answer("b", "name", "nil")
		Mock.plates.Answer("b", "health", "error")
		local roots = {}
		for token, key in pairs({ nameplate1 = "a", nameplate2 = "b" }) do
			roots[#roots + 1] = Mock.ns.PlateFrames.FrameOf(Mock.plates.Show(token, key))
		end
		local bad, seen = {}, {}
		for _, text in ipairs(texts(roots)) do
			seen[text] = true
			if leftover((text:gsub("Brannok", ""))) ~= "" then bad[#bad + 1] = text end
		end
		deepEq(bad, {})
		for _, key in ipairs({ "PLATE_NAME_UNKNOWN", "PLATE_LEVEL_SKULL", "PLATE_UNKNOWN_MARK" }) do
			truthy(seen[MARK .. key .. END], key)
		end
		eq(#Mock.errors, 0)
	end)
end)

describe("nothing on screen without a locale key, on the Plateswarden card (M14.7)", function()
	before_boot(function(M) M.features = { plates = true } end)

	it("in the card, with the note of the enemy nameplates off and the addon that stops them", function()
		mark("enUS")
		Mock.world.plates.enemyShown = false
		Mock.ns.Plates.stoppedBy = "Plater"
		local ATW = AzerothThreatwarden
		ATW.SettingsWindow.Open("settings")
		local f = ATW.SettingsWindow.View().settings
		local bad, seen = {}, {}
		for _, text in ipairs(texts({ f.platesCard })) do
			seen[text] = true
			if leftover((text:gsub("Plater", ""))) ~= "" then bad[#bad + 1] = text end
		end
		deepEq(bad, {})
		for _, key in ipairs({ "PLATES_TITLE", "PLATES_ENABLED", "PLATES_OFF_NOTE", "PLATES_LIMITS" }) do
			truthy(seen[MARK .. key .. END], key)
		end
		eq(#Mock.errors, 0)
	end)
end)

describe("nothing on screen without a locale key, on the Vigilwarden card (M20.3)", function()
	local MODULE = "AzerothThreatwarden_Vigilwarden"
	local function card(setup, keys)
		boot(function(M)
			M.features = { vigilwarden = true, poolalert = false }      -- no part at all
			if setup then setup(M) end
		end)
		mark("enUS")
		AzerothThreatwarden.SettingsWindow.Open("settings")
		local f = AzerothThreatwarden.SettingsWindow.View().settings
		local bad, seen = {}, {}
		for _, text in ipairs(texts({ f.vigilCard })) do
			seen[text] = true
			if leftover(text) ~= "" then bad[#bad + 1] = text end
		end
		deepEq(bad, {})
		for _, key in ipairs(keys) do
			local found = false
			for text in pairs(seen) do found = found or text:find(MARK .. key, 1, true) == 1 end
			truthy(found, key)
		end
		eq(#Mock.errors, 0)
	end

	it("loaded, missing and of another version", function()
		card(nil, { "VIGIL_TITLE", "VIGIL_ENABLED", "VIGIL_NONE" })
		card(function(M) M.addons = { [MODULE] = false } end, { "VIGIL_TITLE", "CMD_VW_MISSING" })
		card(function(M) M.OnFilesLoaded(function() Mock.ns.MODULES[MODULE] = 9 end) end,
			{ "VIGIL_TITLE", "CMD_VW_VERSION" })
	end)
end)

describe("nothing on screen without a locale key, on Vigilwarden's proximity (M21.5)", function()
	local MODULE = "AzerothThreatwarden_Vigilwarden"
	local function setup(M)
		M.features = { vigilwarden = true, proximity = true, rangebands = true }
		M.instance.Set({ type = "party" })
		M.ranges.Item(8149, 5)
		M.ranges.Item(13289, 25)
	end

	it("the panel, its tooltip and its group of the card", function()
		boot(setup)
		mark("enUS")
		truthy(Mock.ns.Config:Set("account.settings.vigil.proximity.enabled", true))
		for n = 1, 7 do
			Mock.units.Add("m" .. n, { hostile = true, distance = 12, name = "Grim", reaction = 2 })
			Mock.plates.Show("nameplate" .. n, "m" .. n)
		end
		Mock.Advance(1)
		local panel = Mock.moduleNs[MODULE].panel
		local all = texts({ panel.frame })
		for _, line in ipairs(panel.TipLines("nameplate1")) do all[#all + 1] = line end
		AzerothThreatwarden.SettingsWindow.Open("settings")
		for _, text in ipairs(texts({ AzerothThreatwarden.SettingsWindow.View().settings.vigilCard })) do all[#all + 1] = text end
		local bad = {}
		for _, text in ipairs(all) do
			-- names are the game's, the units' word and the yards are part of a marked text or a number
			if leftover((text:gsub("Grim", ""):gsub("\194\183", ""))) ~= "" then bad[#bad + 1] = text end
		end
		deepEq(bad, {})
		eq(#Mock.errors, 0)
	end)

	it("keeps the state's word within 140 points in every shipped language", function()
		boot(setup)
		Mock.WholeLocales()
		local fs = CreateFrame("Frame"):CreateFontString()
		for _, code in ipairs(AzerothThreatwarden.Config.LANGUAGES) do
			local strings = AzerothThreatwarden.Locale.Strings(code)
			if strings then
				for _, key in ipairs({ "VIGIL_STATE_FAR", "VIGIL_STATE_CAREFUL", "VIGIL_STATE_MAY", "REPORT_UNKNOWN" }) do
					fs:SetText(strings[key])
					truthy(fs:GetStringWidth() <= 140, code .. " " .. key .. ": " .. fs:GetStringWidth())
				end
			end
		end
	end)
end)

describe("the Plateswarden card in Italian, narrow (M14.7)", function()
	before_boot(function(M)
		M.features = { plates = true }
		M.player.locale = "itIT"
	end)

	it("shows no English text that has an Italian one, and every row fits at the narrowest size", function()
		local ATW = AzerothThreatwarden
		Mock.WholeLocales()
		local en, it_ = ATW.Locale.Strings("enUS"), ATW.Locale.Strings("itIT")
		local translated = {}
		for key, text in pairs(en) do
			if it_[key] ~= text and not key:find("^LANGUAGE_NAME") then translated[text] = key end
		end
		ATW.SettingsWindow.Open("settings")
		local view = ATW.SettingsWindow.View()
		Mock.RunScript(view, "OnSizeChanged", 300, 400)
		local f = view.settings
		local found = {}
		for _, text in ipairs(texts({ f.platesCard })) do
			if translated[text] then found[#found + 1] = translated[text] .. ": " .. text end
		end
		deepEq(found, {})
		for _, row in ipairs({ f.platesEnabled, f.platesCast, f.platesScaleRow, f.platesLevel }) do
			local used = row.label:GetStringHeight() + (row.stacked and row.control:GetHeight() or 0)
			truthy(row:GetHeight() >= used - 0.5, row.label:GetText() .. ": " .. row:GetHeight() .. " < " .. used)
		end
		eq(#Mock.errors, 0)
	end)
end)

describe("the threat on the plates, in English and Italian (M15.3, SPEC-10 §15.4, §15.5)", function()
	for _, code in ipairs(shippedLanguages()) do
		describe(code, function()
			before_boot(function(M)
				M.features = { plates = true, platethreat = true, multitarget = false }
				M.player.locale = code
			end)

			it("fits the five state words in the badge and every reason at the right", function()
				local L, PT = Mock.ns.L, Mock.ns.PlateThreat
				Mock.units.Add("a", { name = "Brannok", hostile = true })
				Mock.plates.Show("nameplate1", "a")
				local slot = { state = false, reason = false, holds = false, number = false, numberKind = false,
					arrow = false, low = false, timeIn = false, predict = false, ward = false }
				PT.Of = function() return slot end
				local function draw(state, reason)
					slot.state, slot.reason = state, reason or false
					Mock.ns.Bus.Emit("PLATE_THREAT_CHANGED", "nameplate1")
					return Mock.ns.PlateFrames.ForUnit("nameplate1").threat
				end
				for _, state in ipairs({ "SAFE", "WARD", "WARNING", "DANGER", "UNKNOWN" }) do
					slot.ward = state == "WARD"
					local t = draw(state == "WARD" and "SAFE" or state)
					eq(t.badge.label:GetText(), L["STATE_" .. state])
					truthy(t.badge.label:GetStringWidth() + t.badge.pad <= PT.BADGE_MAX, code .. " " .. L["STATE_" .. state])
					-- the word as the addon's own font measures it, when it is one of the addon's (the game's are not here)
					local real = Mock.FontWidth(Mock.ns.Theme.fontPaths.Badge or "", 9, L["STATE_" .. state])
					if real then truthy(real + t.badge.pad <= PT.BADGE_MAX, code .. " (font) " .. L["STATE_" .. state]) end
				end
				for _, reason in ipairs({ "secret", "stale", "missing", "error", "no-unit" }) do
					local t = draw("UNKNOWN", reason)
					truthy(t.why.region:GetStringWidth() <= PT.RIGHT_MAX, code .. " " .. t.why.region:GetText())
				end
				eq(#Mock.errors, 0)
			end)
		end)
	end
end)

describe("the Advice card in Italian, narrow (M16.5)", function()
	before_boot(function(M)
		M.features = { classadvice = true, tactics = true, monitor = true, alerts = true, coach = true, multitarget = false,
			timetopull = false, recording = false, rolesignals = false, profiles = false, heatmap = false, zeroclutter = false }
		M.player.locale = "itIT"
		M.player.class = "ROGUE"
	end)

	it("shows no English text that has an Italian one, and every text fits its place at the narrowest size", function()
		local ATW = AzerothThreatwarden
		Mock.WholeLocales()
		local en, it_ = ATW.Locale.Strings("enUS"), ATW.Locale.Strings("itIT")
		local translated = {}
		for key, text in pairs(en) do
			if it_[key] ~= text and not key:find("^LANGUAGE_NAME") then translated[text] = key end
		end
		ATW.SettingsWindow.Open("settings")
		local view = ATW.SettingsWindow.View()
		Mock.RunScript(view, "OnSizeChanged", 300, 400)
		local f = view.settings
		notNil(f.adviceCard)
		notNil(f.tacEnabled)
		local found = {}
		for _, text in ipairs(texts({ f.adviceCard })) do
			if translated[text] then found[#found + 1] = translated[text] .. ": " .. text end
		end
		deepEq(found, {})
		for _, row in ipairs({ f.advEnabled, f.adv_drop, f.adv_lower, f.adv_taunt, f.adv_protect, f.tacEnabled, f.tac_interrupt,
			f.tac_control, f.tac_weaken, f.tac_strip, f.tac_toTank }) do
			local used = row.label:GetStringHeight() + (row.stacked and row.control:GetHeight() or 0)
			truthy(row:GetHeight() >= used - 0.5, row.label:GetText() .. ": " .. row:GetHeight() .. " < " .. used)
		end
		eq(#Mock.errors, 0)
	end)
end)

describe("the call icons of the Plateswarden card, in Italian, narrow (M18.6)", function()
	before_boot(function(M)
		M.features = { plates = true, platethreat = true, callicons = true }
		M.player.locale = "itIT"
	end)

	it("shows the glossary in Italian, inside the card, and both switches fit", function()
		local ATW = AzerothThreatwarden
		Mock.WholeLocales()
		local en, it_ = ATW.Locale.Strings("enUS"), ATW.Locale.Strings("itIT")
		local translated = {}
		for key, text in pairs(en) do
			if it_[key] ~= text and not key:find("^LANGUAGE_NAME") then translated[text] = key end
		end
		ATW.SettingsWindow.Open("settings")
		local view = ATW.SettingsWindow.View()
		Mock.RunScript(view, "OnSizeChanged", 300, 400)
		local f = view.settings
		Mock.ns.CallIcons.Why = function() return "no-tank" end
		view:Refresh()
		local found = {}
		for _, text in ipairs(texts({ f.platesCard })) do
			if translated[text] then found[#found + 1] = translated[text] .. ": " .. text end
		end
		deepEq(found, {})
		eq(f.platesCallWhy:GetText(), it_.PLATES_CALL_WHY_NO_TANK)
		local glossary = f.platesGlossary
		truthy(glossary.columns >= 1)
		local inner = glossary:GetWidth()
		for i, entry in ipairs(glossary.entries) do
			eq(entry.name:GetText(), it_["CALL_ICON_" .. entry.id:upper()])
			local _, _, _, x, y = entry.icon:GetPoint(1)
			truthy(x + 14 + 6 + entry.name:GetStringWidth() <= inner + 0.5, "inside the card: " .. entry.id)
			truthy(-y + 14 <= glossary:GetHeight() + 0.5, "inside the glossary: " .. i)
		end
		for _, row in ipairs({ f.platesCallIcons, f.platesCallIconsWindow }) do
			local used = row.label:GetStringHeight() + (row.stacked and row.control:GetHeight() or 0)
			truthy(row:GetHeight() >= used - 0.5, row.label:GetText())
		end
		eq(#Mock.errors, 0)
	end)
end)

describe("the names of the call icons fit the plate (M18.3, SPEC-10 §16.8, §16.9)", function()
	-- with *Words only* the plate shows the glossary's word in PlateName, at most 60 points wide
	local MOST = 60

	for _, code in ipairs(shippedLanguages()) do
		it("in " .. code, function()
			local fs = CreateFrame("Frame"):CreateFontString()
			fs:SetFontObject(Mock.ns.Theme.Font("PlateName"))
			for _, id in ipairs(AzerothThreatwarden.CallIcons.ORDER) do
				-- a key a partial language lacks shows in English
				local name = AzerothThreatwarden.Locale.Text(code, "CALL_ICON_" .. id:upper())
				ne(name, "CALL_ICON_" .. id:upper(), id)
				fs:SetText(name)
				truthy(fs:GetStringWidth() > 0 and fs:GetStringWidth() <= MOST, code .. " " .. name)
			end
		end)
	end
end)

describe("the narrow places of the plates and the Dungeon Focus rows, in every language (SPEC-08 LOC-10, M19.2)", function()
	-- the mock's width: 6 pt a character, 12 for a wide one (han, kana, hangul, full-width)
	local NAME_MAX, WORD_MAX = 140, 60   -- Plateswarden: PlateParts.NAME_MAX, CallIcon.WORD_MAX
	local ADVICE_MAX = 24 * 6             -- a short form of the Coach on a plate: at most 24 characters (the game cuts it)

	local function problems(code, strings, base)
		local out = {}
		local ATW = AzerothThreatwarden
		local PT, Focus = ATW.PlateThreat, ATW.FocusList
		local function text(key) return strings[key] or base[key] end
		local function most(key, limit, shown)
			local width = Mock.TextWidth(shown or text(key))
			if width > limit then out[#out + 1] = ("%s %s: %d > %d"):format(code, key, width, limit) end
		end
		for _, state in ipairs({ "SAFE", "WARNING", "DANGER", "UNKNOWN" }) do
			most("STATE_" .. state, PT.BADGE_MAX - 23)                       -- the badge of a plate (the small pill's pad)
		end
		for _, why in ipairs({ "SECRET", "STALE", "MISSING", "ERROR", "NO_UNIT" }) do
			most("PLATE_WHY_" .. why, PT.RIGHT_MAX)                         -- the reason at the right of a plate
		end
		most("MON_TIME", PT.RIGHT_MAX, text("MON_TIME"):format(99))
		most("PLATE_NAME_UNKNOWN", NAME_MAX)                               -- the name of a plate
		most("MON_UNKNOWN_MOB", NAME_MAX)
		for _, id in ipairs(ATW.CallIcons.ORDER) do most("CALL_ICON_" .. id:upper(), WORD_MAX) end
		for key in pairs(base) do
			if key:find("^COACH_SHORT_") then most(key, ADVICE_MAX) end      -- the advice of a plate
		end
		most("MON_TIME", Focus.PULL_WIDTH, text("MON_TIME"):format(99))    -- the Pull in cell of a Focus row
		most("MON_DASH", Focus.PULL_WIDTH)
		most("FOCUS_PULL_ONLY", Focus.PULL_WIDTH)
		table.sort(out)
		return out
	end

	it("fit for every language the TOC loads", function()
		local ATW = AzerothThreatwarden
		Mock.WholeLocales()
		local base, seen = ATW.Locale.Strings("enUS"), 0
		for _, code in ipairs(shippedLanguages()) do
			seen = seen + 1
			deepEq(problems(code, ATW.Locale.Strings(code), base), {}, code)
		end
		truthy(seen >= 2)
	end)

	it("count a wide character as two, so the check finds an East Asian text too long", function()
		eq(Mock.TextWidth("Aé"), 12)
		eq(Mock.TextWidth("危険"), 24)
		eq(Mock.TextWidth("위협"), 24)
		local base = AzerothThreatwarden.Locale.Strings("enUS")
		local found = problems("xx", { STATE_DANGER = "危険危険危険", CALL_ICON_FLAME = "炎炎炎炎炎炎", MON_DASH = "ーーー" }, base)
		eq(#found, 3, table.concat(found, "; "))
		contains(found[1], "CALL_ICON_FLAME"); contains(found[2], "MON_DASH"); contains(found[3], "STATE_DANGER")
	end)
end)
