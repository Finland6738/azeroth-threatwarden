-- The window of the What's new popup (M25.5, SPEC-13 §2, §8, §9; ui-style §3.16; ADR 0036, Q164): the summary and the details, every
-- transition of §2.3, a piece without a detail that does not click, a version without details, the *skipped* and the *other*
-- versions, no key taken, closed by Esc and by a fight, the scale (0.5, 0.75, 1, 2 and a small screen), the 25 languages inside
-- the window, and no token of state. The contrast over the texture that ships is in test_theme.lua.

local MODULE = "AzerothThreatwarden_News"

before_boot(function(M) M.features = { news = true, featuretoggles = true } end)

local function Folder()
	C_AddOns.LoadAddOn(MODULE)
	return Mock.moduleNs[MODULE]
end

-- A release as the folder keeps them: `pieces` is a list of "detail" or "plain".
local function release(version, pieces)
	local items = {}
	for i, kind in ipairs(pieces) do
		items[i] = { id = "P" .. i, icon = i % 2 == 1 and "bell" or "user" }
		if kind == "detail" then items[i].steps, items[i].open = 2 + i % 2, i % 2 == 1 and "features" or "settings:announce" end
	end
	return { version = version, items = items }
end

-- Texts for the made-up releases, in English only (the folder falls back to it).
local function texts(News, list)
	local English = News.Strings("enUS")
	for _, r in ipairs(list) do
		for _, item in ipairs(r.items) do
			local base = "N" .. r.version:gsub("%.", "_") .. "_" .. item.id .. "_"
			English[base .. "T"], English[base .. "L"] = "Title " .. item.id, "Line " .. item.id
			if item.steps then
				English[base .. "W"] = "What " .. item.id .. " is"
				for n = 1, item.steps do English[base .. n] = "Step " .. n .. " of " .. item.id end
			end
		end
	end
end

-- A version with two details and a plain piece, the shape 0.23.0 had in the real data until v1.0.0 took its place (the
-- data keep the three newest versions, and none of them has two details): its texts are made up, in English.
local SAMPLE = { version = "0.23.0", items = {
	{ id = "FEATURES", icon = "gear", steps = 3, open = "features" },
	{ id = "ANNOUNCE", icon = "users", steps = 3, open = "settings:announce" },
	{ id = "POOL", icon = "school-nature" },
} }

local function Sample(News)
	texts(News, { SAMPLE })
	return SAMPLE
end

local function open(list, skipped)
	local News = Folder()
	if list then texts(News, list) end
	truthy(News.Show(list or { Sample(News) }, skipped))
	Mock.Advance(0.5, 0.05)
	return News, News.frame
end

local function shown(f) return f:IsVisible() end

local function frames(f, into)
	into = into or {}
	into[#into + 1] = f
	for _, child in ipairs({ f:GetChildren() }) do frames(child, into) end
	return into
end

describe("the window (SPEC-13 §2.4, ui-style §3.16)", function()
	it("is a dialog without a veil, in the middle, that can be dragged, with the name of Esc", function()
		local News, f = open()
		eq(f:GetName(), "AzerothThreatwardenNews")
		eq(News.NAME, "AzerothThreatwardenNews")
		contains(UISpecialFrames, "AzerothThreatwardenNews")
		isNil(f.veil, "no veil: the game behind stays clickable (Q164)")
		eq(f:GetFrameStrata(), "DIALOG")
		eq(f:GetWidth(), 560)
		eq(f:GetHeight(), 520)
		eq(f:GetPoint(1), "CENTER")
		truthy(f._scripts.OnDragStart, "it is dragged")
		truthy(shown(f))
		eq(#Mock.errors, 0)
	end)

	it("draws the logo of its own folder at 18 % between the fill and the texts, cut by the card, in its own colours", function()
		local News, f = open()
		eq(f.logo._texture, "Interface\\AddOns\\AzerothThreatwarden_News\\Media\\logo_news_256.tga")
		near(f.logo:GetAlpha(), 0.18, 0.0001)
		eq(f.logo._layer, "BORDER")
		eq(f.logo._sublevel, 2, "an explicit sublevel, over the fill and the ring and under every text")
		isNil(f.logo._vertex, "no colour is put over the picture: it has its own and no theme changes it")
		eq(f.logo:GetWidth(), 560)
		eq(f.logo:GetHeight(), 520)   -- the card is lower than the picture: cut at the top and at the bottom
		near(f.logo._texCoord[3], 20 / 560, 0.0001)
		near(f.logo._texCoord[4], 1 - 20 / 560, 0.0001)
		for _, page in ipairs({ f.summary, f.detail, f.chrome }) do
			truthy(page:GetFrameLevel() > f:GetFrameLevel(), "the texts are in child frames, which draw over the logo")
		end
		eq(#Mock.errors, 0)
		eq(News.METRICS.opacity, 0.18)
	end)

	it("makes the five font objects when the folder loads, and not before", function()
		local Theme = Mock.ns.Theme
		for _, id in ipairs({ "NewsTitle", "NewsHead", "NewsText", "NewsLine", "NewsLabel" }) do isNil(Theme.fontObjects[id], id) end
		local News = open()
		local wanted = { NewsTitle = 28, NewsHead = 21, NewsText = 15, NewsLine = 14, NewsLabel = 12 }
		for id, size in pairs(wanted) do
			local font = Theme.fontObjects[id]
			truthy(font, id)
			eq(font._font[2], size, id)
			matches(font._font[1], "Outfit%-", id)   -- the addon's own face, not the game's: it was never loaded in v0.23.0
			eq(Theme.fontStatus[id], "addon", id)
		end
		eq(Theme.fontSpecs.NewsTitle[1], "textSemiBold")
		-- a later setup of the fonts keeps them (a change of the setting *Font*)
		Theme.SetupFonts("addon")
		truthy(Theme.fontObjects.NewsHead._font)
		truthy(News)
	end)

	it("says the addon and the version over the title, in the words of the window", function()
		local News, f = open()
		eq(f.summary.eyebrow:GetText(), "AZEROTH THREATWARDEN · 0.23.0")
		eq(f.summary.title:GetText(), News.L.NEWS_TITLE)
		eq(f.summary.title:GetText(), "What's new")
	end)
end)

describe("the summary (SPEC-13 §2.1)", function()
	it("has a row for each piece: its title and line, an arrow only where there is a detail, and only those click", function()
		local News, f = open()
		local rows = f.summary.rows
		local release = Sample(News)
		for i, item in ipairs(release.items) do
			local row = rows[i]
			truthy(row:IsShown())
			eq(row.title:GetText(), News.L["N0_23_0_" .. item.id .. "_T"])
			eq(row.line:GetText(), News.L["N0_23_0_" .. item.id .. "_L"])
			eq(row.arrow:IsShown(), item.steps ~= nil, item.id)
			eq(row:IsMouseEnabled(), item.steps ~= nil, item.id)
		end
		falsy(rows[4]:IsShown())
		eq(rows[1].title.fontId, "H1")
		eq(rows[1].line.fontId, "NewsLine")
		eq(#Mock.errors, 0)
	end)

	it("lets a piece without a detail do nothing: no hover, no click, no page", function()
		local News, f = open()
		local plain = f.summary.rows[3]
		isNil(plain.target)
		plain:Click()
		eq(News.state.page, 0)
		truthy(f.summary:IsShown())
		Mock.RunScript(plain, "OnEnter")   -- it would not receive it, but if it did nothing lights up
		eq(plain.hover._texture[4], 0)
	end)

	it("lights a piece with a detail under the pointer", function()
		local _, f = open()
		local row = f.summary.rows[1]
		Mock.RunScript(row, "OnEnter")
		eq(row.hover._texture[4], 1)
		Mock.RunScript(row, "OnLeave")
		eq(row.hover._texture[4], 0)
	end)

	it("has the four pieces at most, the cross and the dots of the version", function()
		local News, f = open({ release("9.0.0", { "detail", "plain", "detail", "plain" }) })
		for i = 1, 4 do truthy(f.summary.rows[i]:IsShown()) end
		truthy(f.close:IsShown())
		eq(f.close:GetWidth(), 28)
		eq(f.close:GetHeight(), 28)
		local dots = 0
		for _, dot in ipairs(f.dots) do if dot:IsShown() then dots = dots + 1 end end
		eq(dots, 3, "the summary and one for each detail")
		truthy(News)
	end)
end)

describe("the passages of SPEC-13 §2.3", function()
	local function currentTitle(f) return f.detail.title:GetText() end

	it("summary -> the detail of a piece -> the next detail -> back -> the summary", function()
		local News, f = open()
		local first, second = f.summary.rows[1], f.summary.rows[2]
		first:Click()
		eq(News.state.page, 1)
		truthy(f.detail:IsShown())
		falsy(f.summary:IsShown())
		eq(currentTitle(f), News.L.N0_23_0_FEATURES_T)
		eq(f.detail.what:GetText(), News.L.N0_23_0_FEATURES_W)
		for n = 1, 3 do
			truthy(f.detail.steps[n]:IsShown())
			eq(f.detail.steps[n].text:GetText(), News.L["N0_23_0_FEATURES_" .. n])
			eq(f.detail.steps[n].number:GetText(), tostring(n))
		end
		f.next:Click()   -- the arrow goes on, in the order of the pieces
		eq(News.state.page, 2)
		eq(currentTitle(f), News.L.N0_23_0_ANNOUNCE_T)
		falsy(f.detail.steps[4] and f.detail.steps[4]:IsShown())
		f.back:Click()
		eq(News.state.page, 1)
		f.back:Click()   -- from the first detail: the summary
		eq(News.state.page, 0)
		truthy(f.summary:IsShown())
		falsy(f.detail:IsShown())
		second:Click()   -- a click on the second piece goes straight to its detail
		eq(News.state.page, 2)
		eq(currentTitle(f), News.L.N0_23_0_ANNOUNCE_T)
		eq(#Mock.errors, 0)
	end)

	it("*Summary* goes back to page 0 from any detail", function()
		local News, f = open()
		f.summary.rows[2]:Click()
		f.detail.back:Click()
		eq(News.state.page, 0)
		eq(f.detail.back.label:GetText(), News.L.NEWS_SUMMARY)
	end)

	it("ends on the tick: the last page has no forward arrow, the tick closes, and it comes back to the summary the next time", function()
		local News, f = open()
		f.summary.rows[1]:Click()
		f.next:Click()
		eq(News.state.page, 2)
		deepEq(f.next.icon._texCoord, { Mock.ns.Assets.IconCoords("check") })
		eq(f.next.tipKey, "NEWS_TIP_DONE")
		truthy(f.next:IsShown())
		f.next:Click()
		falsy(shown(f))
		truthy(News.Show({ Sample(News) }), "opened again: the page is not remembered")
		eq(News.state.page, 0)
		truthy(f.summary:IsShown())
		deepEq(f.next.icon._texCoord, { Mock.ns.Assets.IconCoords("chevron") })
	end)

	it("the foot: dots with the open one larger and in the accent, the back arrow mirrored and only after the summary", function()
		local News, f = open()
		local function sizes()
			local out = {}
			for _, dot in ipairs(f.dots) do if dot:IsShown() then out[#out + 1] = dot:GetWidth() end end
			return out
		end
		deepEq(sizes(), { 10, 8, 8 })
		falsy(f.back:IsShown())
		f.summary.rows[2]:Click()
		deepEq(sizes(), { 8, 8, 10 })
		truthy(f.back:IsShown())
		local l, r, t, b = Mock.ns.Assets.IconCoords("chevron")
		deepEq(f.back.icon._texCoord, { r, l, t, b })
		eq(f.back:GetWidth(), 38)
		eq(f.next:GetHeight(), 38)
		truthy(News)
	end)

	it("closes with the cross, with Esc and with the game closing its windows, and the setting button closes it too", function()
		local News, f = open()
		f.close:Click()
		falsy(shown(f))
		open()
		contains(UISpecialFrames, "AzerothThreatwardenNews")
		f:Hide()   -- what the game does for a name of UISpecialFrames
		falsy(shown(f))
		News = open()
		f.summary.rows[1]:Click()
		truthy(f.detail.button:IsShown())
		f.detail.button:Click()
		falsy(shown(f))
		eq(#Mock.errors, 0)
		truthy(News)
	end)

	it("the button opens the Features page while the card is not there (or the core has no View.ShowCard), and the card when it is", function()
		local ns = Mock.ns
		local News, f = open()
		local opened = {}
		local open0 = ns.SettingsWindow.Open
		ns.SettingsWindow.Open = function(page) opened[#opened + 1] = page; return true end
		local show0 = ns.Settings.ShowCard
		ns.Settings.ShowCard = nil   -- an older core without it: the button must still not fail
		f.summary.rows[1]:Click()   -- FEATURES: open = "features"
		f.detail.button:Click()
		deepEq(opened, { "features" })
		-- the second detail goes to a card, which View.ShowCard opens (M25.6)
		open()
		News.frame.summary.rows[2]:Click()
		eq(News.frame.detail.button.destination, "settings:announce")
		local asked
		ns.Settings.ShowCard = function(name) asked = name; return true end
		News.frame.detail.button:Click()
		eq(asked, "announce")
		eq(#opened, 1, "the card opened: not the page too")
		-- a card that is not there: the Features page says why
		open()
		News.frame.summary.rows[2]:Click()
		ns.Settings.ShowCard = function() return false end
		News.frame.detail.button:Click()
		deepEq(opened, { "features", "features" })
		ns.Settings.ShowCard, ns.SettingsWindow.Open = show0, open0
		eq(#Mock.errors, 0)
	end)

	it("changes no setting: the button only opens", function()
		local ns = Mock.ns
		local before = ns.Config.EstimateSize(AzerothThreatwardenDB)
		local sets = 0
		local set, window = ns.Config.Set, ns.SettingsWindow.Open
		ns.Config.Set = function(...) sets = sets + 1; return set(...) end
		ns.SettingsWindow.Open = function() return true end   -- the Settings window remembers its page: not the popup's doing
		local _, f = open()
		f.summary.rows[2]:Click()
		f.detail.button:Click()
		ns.Config.Set, ns.SettingsWindow.Open = set, window
		eq(sets, 0)
		eq(ns.Config.EstimateSize(AzerothThreatwardenDB), before)
	end)
end)

describe("the other versions (SPEC-13 §2.1)", function()
	local function all(News) return { News.RELEASES[2], News.RELEASES[3], Sample(News) } end

	it("has no line when this opening has one version", function()
		local _, f = open()
		falsy(f.summary.word:IsShown())
		falsy(f.summary.versions[1]:IsShown())
	end)

	it("says *Skipped versions:* when it opened by itself on the newest, and each number opens that version's summary", function()
		local News = Folder()
		local list = all(News)
		local _, f = open(nil, true)
		News.Show(list, true)
		eq(f.summary.word:GetText(), News.L.NEWS_SKIPPED)
		eq(f.summary.versions[1].label:GetText(), "0.23.1")
		eq(f.summary.versions[2].label:GetText(), "0.23.0")
		truthy(f.summary.dots[2]:IsShown())
		eq(f.summary.dots[2]:GetText(), "·")
		eq(f.summary.eyebrow:GetText(), "AZEROTH THREATWARDEN · 0.24.0")
		f.summary.versions[2]:Click()
		eq(News.state.at, 3)
		eq(News.state.page, 0, "the summary of that version")
		eq(f.summary.eyebrow:GetText(), "AZEROTH THREATWARDEN · 0.23.0")
		-- on an older version the word is *Other versions:* and the numbers are all the others, the newer ones too
		eq(f.summary.word:GetText(), News.L.NEWS_OTHERS)
		eq(f.summary.versions[1].label:GetText(), "0.24.0")
		eq(f.summary.versions[2].label:GetText(), "0.23.1")
		f.summary.versions[1]:Click()
		eq(News.state.at, 1)
		eq(f.summary.word:GetText(), News.L.NEWS_SKIPPED, "back on the newest, as it opened")
	end)

	it("says *Other versions:* when it was opened by hand, or when it is not known what was seen", function()
		local News = Folder()
		News.Show(all(News), false)
		eq(News.frame.summary.word:GetText(), News.L.NEWS_OTHERS)
	end)

	it("keeps the frames and the arrows inside the version on screen", function()
		local News = Folder()
		News.Show(all(News), true)
		local f = News.frame
		eq(#News.state.details, 1, "0.24.0 has one detail")
		f.summary.rows[1]:Click()
		eq(News.state.at, 1)
		f.next:Click()   -- the tick: it ends, it does not go to 0.23.1
		falsy(shown(f))
		News.Show(all(News), true)
		eq(News.state.at, 1, "opened again on the newest")
	end)

	it("sizes the window for the highest page of the version on screen and not of the others", function()
		local News = Folder()
		local long = release("8.0.0", { "detail" })
		texts(News, { long })
		News.Strings("enUS")["N8_0_0_P1_W"] = ("a long text "):rep(50)
		Mock.wrapText = true
		News.Show({ long, News.RELEASES[1] }, true)
		local f = News.frame
		truthy(News.state.need > 520, "the detail asks for more than the lowest window: " .. News.state.need)
		eq(f:GetHeight(), math.min(News.state.need, 600))
		News.Show({ News.RELEASES[1], long }, true)   -- the version on screen has the short pages
		eq(News.frame:GetHeight(), 520)
		Mock.wrapText = false
	end)
end)

describe("a version without details (SPEC-13 §2.1)", function()
	it("has no dots and no arrows: only the tick, which closes", function()
		local News, f = open({ release("9.0.0", { "plain", "plain" }) })
		eq(#News.state.details, 0)
		for _, dot in ipairs(f.dots) do falsy(dot:IsShown()) end
		falsy(f.back:IsShown())
		truthy(f.next:IsShown())
		deepEq(f.next.icon._texCoord, { Mock.ns.Assets.IconCoords("check") })
		for _, row in ipairs({ f.summary.rows[1], f.summary.rows[2] }) do
			falsy(row.arrow:IsShown())
			falsy(row:IsMouseEnabled())
		end
		f.next:Click()
		falsy(shown(f))
	end)

	it("is the shape of 0.23.1 and 1.0.0 of the real data: four pieces, none clicks", function()
		local News = Folder()
		eq(News.RELEASES[3].version, "0.23.1")
		News.Show({ News.RELEASES[3] }, false)
		local f = News.frame
		for i = 1, 4 do falsy(f.summary.rows[i]:IsMouseEnabled()) end
		for _, dot in ipairs(f.dots) do falsy(dot:IsShown()) end
		eq(News.RELEASES[1].version, "1.0.0")
		News.Show({ News.RELEASES[1] }, false)
		for i = 1, 4 do falsy(f.summary.rows[i]:IsMouseEnabled()) end
		for _, dot in ipairs(f.dots) do falsy(dot:IsShown()) end
	end)
end)

describe("no key is taken (WN-06)", function()
	it("has no frame with the keyboard: Esc is the game's, arrows, Enter, Tab and letters stay with the game", function()
		local _, f = open()
		for _, page in ipairs({ 0, 1 }) do
			if page == 1 then f.summary.rows[1]:Click() end
			for _, frame in ipairs(frames(f)) do
				falsy(frame:IsKeyboardEnabled(), tostring(frame:GetName() or frame:GetObjectType()))
			end
		end
		for _, key in ipairs({ "ESCAPE", "ENTER", "TAB", "LEFT", "RIGHT", "A", "MOUSEWHEELUP" }) do
			truthy(Mock.PressKey(f, key), key .. " reaches the game")
		end
		local source = Mock.ReadSource(MODULE .. "/UI/News.lua")
		falsy(source:find("EnableKeyboard", 1, true))
		falsy(source:find("SetPropagateKeyboardInput", 1, true))
		falsy(source:find("OnKeyDown", 1, true))
		falsy(source:find("EnableMouseWheel", 1, true))
	end)
end)

describe("a fight closes it (WN-08)", function()
	it("hides it when a fight starts, and it does not come back by itself", function()
		local ns = Mock.ns
		local News, f = open()
		f.summary.rows[1]:Click()
		truthy(shown(f))
		ns.Bus.Emit("COMBAT_STARTED")
		falsy(shown(f))
		ns.Bus.Emit("COMBAT_ENDED")
		Mock.Advance(5, 0.5)
		falsy(shown(f))
		eq(News.state.page, 1, "nothing was reset by the fight: the next opening starts from the summary")
		truthy(News.Show({ Sample(News) }))
		eq(News.state.page, 0)
		eq(#Mock.errors, 0)
	end)

	it("the listener goes out at its first line when the window is not there", function()
		local ns = Mock.ns
		Folder()
		ns.Bus.Emit("COMBAT_STARTED")   -- the window was never built
		local _, f = open()
		f:Hide()
		ns.Bus.Emit("COMBAT_STARTED")
		eq(#Mock.errors, 0)
		eq(ns.Bus.errorCount, 0)
	end)

	it("a real fight of the client closes it", function()
		local _, f = open()
		Mock.Fire("PLAYER_REGEN_DISABLED")
		falsy(shown(f))
	end)
end)

describe("the scale (SPEC-13 §2.4)", function()
	local function scaleOf(userScale, screen)
		local ns = Mock.ns
		UIParent:SetSize(screen and screen[1] or 1920, screen and screen[2] or 1080)
		truthy(ns.Config:Set("char.ui.scale", userScale))
		local _, f = open()
		return f:GetScale(), f
	end

	it("follows the scale of the windows, never under 0.75", function()
		eq(select(1, scaleOf(0.5)), 0.75)
		eq(select(1, scaleOf(0.75)), 0.75)
		eq(select(1, scaleOf(1)), 1)
		eq(select(1, scaleOf(1.5)), 1.5)
		eq(select(1, scaleOf(2)), 2)
	end)

	it("does not go out of the screen: the room is the screen over the window, in both directions", function()
		near(scaleOf(2, { 1024, 576 }), 576 / 520, 0.001)    -- the height is the narrow one
		near(scaleOf(2, { 700, 1080 }), 700 / 560, 0.001)    -- the width is
		near(scaleOf(1, { 400, 300 }), 300 / 520, 0.001)     -- under 0.75 when the screen has no more room
	end)

	it("is seen again when the setting or the screen changes while it is open", function()
		local ns = Mock.ns
		local _, f = open()
		eq(f:GetScale(), 1)
		truthy(ns.Config:Set("char.ui.scale", 1.5))
		eq(f:GetScale(), 1.5)
		UIParent:SetSize(700, 1080)
		Mock.Fire("DISPLAY_SIZE_CHANGED")
		near(f:GetScale(), 700 / 560, 0.001)
		f:Hide()
		UIParent:SetSize(1920, 1080)
		Mock.Fire("DISPLAY_SIZE_CHANGED")
		near(f:GetScale(), 700 / 560, 0.001, "hidden: nothing is done")
		eq(#Mock.errors, 0)
	end)
end)

describe("the 25 languages inside the window (SPEC-13 §5.2)", function()
	local function inLanguage(News, code)
		local ns = Mock.ns
		ns.Locale.Active = function() return code end
		ns.Theme.SetupFonts("addon")
	end

	it("gives every language its titles in one line, its lines in two, what it is in three and its steps in two, and fits 600 points", function()
		local ns = Mock.ns
		local News = Folder()
		local active = ns.Locale.Active
		local M = News.METRICS
		local codes = News.Languages()
		eq(#codes, 25)
		Mock.wrapText, Mock.realWidths = true, true
		local widest = 0
		for _, code in ipairs(codes) do
			inLanguage(News, code)
			News.Show({ News.RELEASES[1], News.RELEASES[2], News.RELEASES[3] }, true)
			local f = News.frame
			local function lines(fs, height) return math.floor(fs:GetStringHeight() / height + 0.5) end
			for index = 1, 3 do
				News.Show({ News.RELEASES[1], News.RELEASES[2], News.RELEASES[3] }, true)
				local r = News.RELEASES[index]
				-- the summary of this version is the one on screen after a click on its number
				if index > 1 then f.summary.versions[index - 1]:Click() end
				truthy(News.state.need <= M.maxHeight, ("%s %s needs %d points"):format(code, r.version, News.state.need))
				widest = math.max(widest, News.state.need)
				for i, item in ipairs(r.items) do
					local row = f.summary.rows[i]
					truthy(row.title:GetText() ~= nil and row.title:GetText() ~= "", code)
					truthy(lines(row.title, M.lineT) <= 1, ("%s %s title takes %d lines"):format(code, item.id, lines(row.title, M.lineT)))
					truthy(lines(row.line, M.lineL) <= (code == "enUS" and 1 or 2), code .. " " .. item.id .. " line")
					if item.steps then
						row:Click()
						local d = f.detail
						truthy(lines(d.title, M.lineH) <= 2, code .. " " .. item.id .. " head")
						truthy(lines(d.what, M.lineW) <= 3, code .. " " .. item.id .. " what it is")
						for n = 1, item.steps do
							truthy(lines(d.steps[n].text, M.lineS) <= 2, code .. " " .. item.id .. " step " .. n)
						end
						truthy(d.button:GetWidth() <= M.width - 2 * M.pad, code .. " the button")
						News.Show({ News.RELEASES[1], News.RELEASES[2], News.RELEASES[3] }, true)
						if index > 1 then f.summary.versions[index - 1]:Click() end
					end
				end
			end
			truthy(f.summary.title:GetStringWidth() <= 360, code .. " the title of the window")
		end
		T.log(("the highest page of the 25 languages: %d points of %d"):format(widest, M.maxHeight))
		Mock.wrapText, Mock.realWidths = false, false
		ns.Locale.Active = active
		eq(#Mock.errors, 0)
	end)

	it("writes each text in the language of the interface, English where one is missing", function()
		local ns = Mock.ns
		local News = Folder()
		inLanguage(News, "itIT")
		News.Show({ News.RELEASES[3] }, false)
		eq(News.frame.summary.title:GetText(), News.Strings("itIT").NEWS_TITLE)
		ne(News.frame.summary.title:GetText(), News.Strings("enUS").NEWS_TITLE)
		News.Strings("itIT").NEWS_TITLE = nil
		News.Show({ News.RELEASES[3] }, false)
		eq(News.frame.summary.title:GetText(), News.Strings("enUS").NEWS_TITLE)
		truthy(ns)
	end)
end)

describe("what the window is made of (ADR 0015, ADR 0013, ARC-02)", function()
	it("has no token of state and no colour of its own: only the theme's tokens of the text, the surfaces and the accent", function()
		Folder()
		local source = Mock.ReadSource(MODULE .. "/UI/News.lua")
		local code = source:gsub("%-%-[^\n]*", "")
		for _, token in ipairs({ '"ok"', '"warn"', '"err"', 'state%-', 'danger', 'safe', 'warning', 'neon' }) do
			falsy(code:find(token), token)
		end
		falsy(code:find("#%x%x%x%x%x%x"))
		falsy(code:find("SetColorTexture", 1, true))
		falsy(code:find("SetTextColor", 1, true))
		falsy(code:find("|c%x%x%x%x%x%x%x%x"))
		-- the only vertex colour is the white of the pointer layer, marked theme-ok as the core's buttons do
		local count = 0
		for line in source:gmatch("[^\n]+") do
			if line:find("SetVertexColor", 1, true) then
				count = count + 1
				contains(line, "theme-ok")
			end
		end
		eq(count, 2)
	end)

	it("takes everything visible from the folder's own words and calls no game API", function()
		Folder()
		local source = Mock.ReadSource(MODULE .. "/UI/News.lua")
		local code = source:gsub("%-%-[^\n]*", ""):gsub("Compat%.UIParent", "Compat.Screen")   -- the one way to the screen
		falsy(code:find("[\"'][%w ]*[A-Za-z]+ [a-z]+ [a-z]+[\"']"), "no sentence in the code")
		for _, name in ipairs({ "UIParent", "GetTime", "C_Timer", "CreateFrame%(\"Frame\", \"", "SetFont%(", "PlaySound", "IsShiftKeyDown" }) do
			falsy(code:find(name), name)
		end
	end)

	it("lets go of nothing the player would see twice: a page change makes no frame", function()
		local News, f = open()
		local count = #frames(f)
		f.summary.rows[1]:Click()
		f.next:Click()
		f.back:Click()
		f.detail.back:Click()
		eq(#frames(f), count, "the same frames are drawn again")
		truthy(News)
	end)

	it("changes page within 50 000 instructions", function()
		local News, f = open()
		local cost = T.instructions(function() f.summary.rows[1]:Click() end, 1)
		T.log("a click on a piece:", cost, "instructions")
		truthy(cost <= 50000, tostring(cost))
		cost = T.instructions(function() f.next:Click() end, 1)
		truthy(cost <= 50000, tostring(cost))
		cost = T.instructions(function() f.detail.back:Click() end, 1)
		truthy(cost <= 50000, tostring(cost))
		truthy(News)
	end)

	it("builds and opens within 1 000 000 instructions each, in two frames of the game", function()
		local News = Folder()
		local list = { Sample(News) }
		local built = T.instructions(function() News.Show(list, false) end, 100)
		T.log("the first opening (built and drawn):", built, "instructions")
		truthy(built <= 1000000, tostring(built))
		News.frame:Hide()
		local again = T.instructions(function() News.Show(list, false) end, 100)
		truthy(again <= 1000000, tostring(again))
	end)
end)

describe("the view the core opens (SPEC-13 §6.3)", function()
	it("answers true only once the window is on the screen, and nothing for a version that has nothing to show", function()
		local News = Folder()
		eq(News.view.Open({ running = "1.0.0", seen = "0.23.0", byHand = false }), true)
		truthy(shown(News.frame))
		News.frame:Hide()
		eq(News.view.Open({ running = "1.0.0", seen = "1.0.0", byHand = false }), false)
		falsy(shown(News.frame))
		eq(News.Show({}, false), false)
		eq(News.Show(nil, false), false)
	end)

	it("offers the versions the core asked for: skipped ones when it opened by itself after a version seen", function()
		local News = Folder()
		News.view.Open({ running = "1.0.0", seen = "0.22.0", byHand = false })
		eq(News.state.list[1].version, "1.0.0")
		eq(#News.state.list, 3)
		truthy(News.state.skipped)
		eq(News.frame.summary.word:GetText(), News.L.NEWS_SKIPPED)
		News.view.Open({ running = "1.0.0", seen = "", byHand = false })
		falsy(News.state.skipped)
		eq(News.frame.summary.word:GetText(), News.L.NEWS_OTHERS)
	end)
end)
