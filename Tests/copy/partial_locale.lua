-- Run only inside the temporary copy that Tests/new_locale.py builds, where Locales/deDE.lua (a partial table) and its
-- one TOC line have been added to the addon (SPEC-08 LOC-01, LOC-02).

local function L() return Mock.ns.L end
local function locale() return Mock.ns.Locale end

local function card()
	local W = AzerothThreatwarden.Window
	W:OpenPage("settings")
	return AzerothThreatwarden.SettingsWindow.View().settings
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
		eq(f.language.buttons.deDE.label:GetText(), "Deutsch")
		eq(f.language.buttons.itIT.label:GetText(), "Italiano")
		f.language.buttons.enUS:Click()
		Mock.Reload()
		eq(locale().Active(), "enUS")
		card().language.buttons.deDE:Click()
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
		eq(card().language:Active(), "deDE")
	end)
end)
