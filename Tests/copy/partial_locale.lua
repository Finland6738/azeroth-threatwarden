-- Run only inside the temporary copy that Tests/new_locale.py builds, where Locales/deDE.lua and Locales/ruRU.lua (two
-- partial tables, one Latin and one Cyrillic) and their TOC lines have been added to the addon (SPEC-08 LOC-01, LOC-02;
-- M19.2: a language of another script needs nothing else either, its row of UI/Theme.lua is already there).

local function L() return Mock.ns.L end
local function locale() return Mock.ns.Locale end
local function theme() return Mock.ns.Theme end

local function card()
	local W = AzerothThreatwarden.Window
	W:OpenPage("settings")
	return AzerothThreatwarden.SettingsWindow.View().settings
end

-- The row of the Language list that shows `id` (scrolled into view first).
local function row(list, id)
	list:ScrollTo(id)
	for _, r in ipairs(list.rows) do
		if r:IsShown() and r.choice and r.choice.id == id then return r end
	end
end

describe("a partial deDE file on a German client", function()
	before_boot(function(M) M.player.locale = "deDE" end)

	it("loads, answers in German and falls back to English for the missing keys", function()
		eq(locale().Active(), "deDE")
		eq(L().COMING_SOON, "Dieser Teil kommt bald.")
		eq(L().SET_LANGUAGE, "Language")
		deepEq(locale().MissingKeys(), {})
		eq(#Mock.errors, 0)
	end)

	it("is listed in the Language card under its own name, and can be left and chosen", function()
		contains(Mock.ns.Config.LANGUAGES, "deDE")
		local f = card()
		eq(row(f.language, "deDE").label:GetText(), "Deutsch")
		eq(row(f.language, "itIT").label:GetText(), "Italiano")
		row(f.language, "enUS"):Click()
		Mock.Reload()
		eq(locale().Active(), "enUS")
		row(card().language, "deDE"):Click()
		Mock.Reload()
		eq(locale().Active(), "deDE")
		eq(#Mock.errors, 0)
	end)
end)

describe("a partial deDE file on an English client", function()
	before_boot(function(M) M.saved = { AzerothThreatwardenDB = { schema = 1, settings = { language = "deDE" } } } end)

	it("can be forced by the saved setting", function()
		eq(Mock.ns.Config:Get("account.settings.language"), "deDE")
		eq(L().COMING_SOON, "Dieser Teil kommt bald.")
		eq(card().language:Selected(), "deDE")
	end)
end)

describe("a partial ruRU file, of another script (M19.2)", function()
	before_boot(function(M) M.player.locale = "ruRU" end)

	it("answers in Russian on a Russian client and draws with the addon's Noto Sans", function()
		eq(locale().Active(), "ruRU")
		eq(L().COMING_SOON, "Эта часть скоро появится.")
		eq(theme().fontScript, "cyrillic")
		contains(theme().Font("Body"):GetFont(), "NotoSans-Regular.ttf")
		eq(#Mock.errors, 0)
	end)

	it("is listed under its own name in its own font, from an English interface too", function()
		row(card().language, "enUS"):Click()
		Mock.Reload()
		local r = row(card().language, "ruRU")
		eq(r.label:GetText(), "Русский")
		eq(r.choice.font, theme().Font("Body"), "the client is Russian: the interface already draws Cyrillic")
		row(card().language, "ruRU"):Click()
		Mock.Reload()
		eq(locale().Active(), "ruRU")
		eq(#Mock.errors, 0)
	end)
end)
