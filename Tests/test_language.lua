-- The language setting (SPEC-09 Q5, SPEC-01 §10 ARC-14, ADR 0009 and its update): `account.settings.language` of
-- Core/Config.lua is the one place; Core/Locale.lua applies it at ADDON_LOADED. `auto` follows GetLocale() (enGB is
-- English, a language without a file is English), `enUS` and `itIT` force it, a change takes effect after /reload.

local function Locale() return Mock.ns.Locale end
local function L() return Mock.ns.L end
local function Config() return Mock.ns.Config end

local function language(code)
	return function(M) M.saved = { AzerothThreatwardenDB = { schema = 1, settings = { language = code } } } end
end
local function client(code)
	return function(M) M.player.locale = code end
end

-- Two strings that differ between the two tables: English and Italian.
local EN, IT = "This part is coming soon.", "Questa parte arriva presto."

describe("auto follows the client", function()
	it("English client: English", function()
		eq(Config():Get("account.settings.language"), "auto")
		eq(Locale().Active(), "enUS")
		eq(L().COMING_SOON, EN)
	end)

	it("Italian client: Italian", function()
		boot(client("itIT"))
		eq(Locale().Active(), "itIT")
		eq(L().COMING_SOON, IT)
	end)

	it("enGB is English, a client language without a file falls back to English", function()
		for _, code in ipairs({ "enGB", "xxXX", "yyYY", "zzZZ" }) do
			boot(client(code))
			eq(Locale().Active(), "enUS", code)
			eq(L().COMING_SOON, EN, code)
		end
	end)
end)

describe("enUS and itIT force the language", function()
	it("English on an Italian client", function()
		boot(function(M) client("itIT")(M); language("enUS")(M) end)
		eq(Locale().Active(), "enUS")
		eq(L().COMING_SOON, EN)
	end)

	it("Italian on an English or a client without a file", function()
		for _, code in ipairs({ "enUS", "xxXX" }) do
			boot(function(M) client(code)(M); language("itIT")(M) end)
			eq(Locale().Active(), "itIT", code)
			eq(L().COMING_SOON, IT, code)
		end
	end)

	it("a key Italian lacks still answers in English", function()
		boot(language("itIT"))
		Locale().Strings("itIT").COMING_SOON = nil
		eq(L().COMING_SOON, EN)
	end)

	it("a saved language that is not allowed goes back to auto (DAT-22)", function()
		boot(function(M) client("itIT")(M); language("xxXX")(M) end)
		eq(Config():Get("account.settings.language"), "auto")
		eq(Locale().Active(), "itIT")
		contains(table.concat(Config().issues, "\n"), "account.settings.language: reset (not an allowed value)")
	end)
end)

describe("a change in the settings", function()
	it("takes effect after /reload, not before", function()
		truthy(Config():Set("account.settings.language", "itIT"))
		eq(Locale().Active(), "enUS", "the interface does not change under the player's eyes")
		eq(L().COMING_SOON, EN)
		Mock.Reload()
		eq(Locale().Active(), "itIT")
		eq(L().COMING_SOON, IT)
		truthy(Config():Set("account.settings.language", "auto"))
		Mock.Reload()
		eq(Locale().Active(), "enUS")
	end)

	it("survives a logout too", function()
		truthy(Config():Set("account.settings.language", "itIT"))
		Mock.Relog(600)
		eq(Locale().Active(), "itIT")
	end)

	it("keeps the same L table for the modules that hold it", function()
		boot(language("itIT"))
		eq(Mock.ns.addon.L, L())
		eq(L().COMING_SOON, IT)
	end)

	it("is shown in /atw debug", function()
		boot(function(M) client("itIT")(M); language("enUS")(M) end)
		local text = Mock.ns.Diagnostics.Report()
		contains(text, "client language: itIT")
		contains(text, "language: setting enUS, active enUS")
	end)

	it("of a read-only account still picks the language it holds", function()
		boot(function(M) M.saved = { AzerothThreatwardenDB = { schema = 10, settings = { language = "itIT" } } } end)
		truthy(Config():IsReadOnly("account"))
		eq(Locale().Active(), "itIT")
	end)
end)

describe("the list of languages", function()
	it("is the same in Config and in Locales/: every choice but auto has its file, every file is a choice", function()
		local choices = {}
		for _, code in ipairs(Config().LANGUAGES) do
			choices[code] = true
			if code ~= "auto" then notNil(Locale().Strings(code), code) end
		end
		eq(Config().LANGUAGES[1], "auto")
		local files = 0
		for _, name in ipairs(Mock.loadedFiles) do
			local code = name:match("^AzerothThreatwarden/Locales/(%a+)%.lua$")
			if code then
				files = files + 1
				truthy(choices[code], code .. " is in Config.LANGUAGES")
			end
		end
		eq(files, #Config().LANGUAGES - 1)
	end)

	it("is derived from the registered tables: auto, English, then the others by code (LOC-01)", function()
		local L_ = Locale()
		deepEq(Config().LANGUAGES, L_.Choices())
		L_.Register("zzZZ", { LANGUAGE_NAME = "Zed" })
		L_.Register("aaAA", {})
		local choices = L_.Choices()
		deepEq({ choices[1], choices[2], choices[3], choices[#choices] }, { "auto", "enUS", "aaAA", "zzZZ" })
		eq(L_.Name("zzZZ"), "Zed")
		eq(L_.Name("aaAA"), "aaAA", "a file without a name shows its code, not the English name")
		eq(L_.Name("itIT"), "Italiano")
	end)
end)

-- M19.2 (SPEC-08 §11, ADR 0029, SPEC-09 Q113-Q120): aliases, the machine mark, the languages without a font, the list.

-- Registers more languages before Config reads its choices (as files of Locales/ would), and refills Config.LANGUAGES.
local function extra(languages)
	return function(M)
		M.OnFilesLoaded(function()
			local Lc = M.ns.Locale
			for code, strings in pairs(languages) do Lc.Register(code, strings) end
			local list = M.ns.Config.LANGUAGES
			for i = #list, 1, -1 do list[i] = nil end
			for i, code in ipairs(Lc.Choices()) do list[i] = code end
		end)
	end
end
-- the game's Korean files and, since ADR 0035, the addon's own Noto Sans KR
local KOREAN_FONTS = { "Fonts\\2002.TTF", "Fonts\\2002B.TTF",
	"Interface\\AddOns\\AzerothThreatwarden\\Media\\Fonts\\NotoSansKR-Regular.ttf" }
local function noKoreanFont(M)
	for _, path in ipairs(KOREAN_FONTS) do M.missingFonts[path] = true end
end
local MORE = {
	esES = { LANGUAGE_NAME = "Español", LANGUAGE_NAME_EN = "Spanish", LANGUAGE_REVIEW = "machine",
		COMING_SOON = "Esta parte llegará pronto.",
		LANGUAGE_MACHINE_NOTE = "Traducción automática, pendiente de revisión por un hablante nativo." },
	ptBR = { LANGUAGE_NAME = "Português", LANGUAGE_NAME_EN = "Portuguese", LANGUAGE_REVIEW = "machine" },
	ruRU = { LANGUAGE_NAME = "Русский", LANGUAGE_NAME_EN = "Russian", LANGUAGE_REVIEW = "machine" },
	koKR = { LANGUAGE_NAME = "한국어", LANGUAGE_NAME_EN = "Korean", LANGUAGE_REVIEW = "machine" },
	plPL = { LANGUAGE_NAME = "Polski", LANGUAGE_NAME_EN = "Polish", LANGUAGE_REVIEW = "machine" },
}

describe("the variants of a language (SPEC-09 Q115)", function()
	before_boot(extra(MORE))

	it("esMX is Spanish, ptPT is Brazilian Portuguese, and neither is a choice of its own", function()
		eq(Locale().Resolve("esMX"), "esES")
		eq(Locale().Resolve("ptPT"), "ptBR")
		eq(Locale().ALIASES.esMX, "esES")
		local choices = table.concat(Config().LANGUAGES, " ")
		falsy(choices:find("esMX")); falsy(choices:find("ptPT"))
	end)

	it("a Mexican client picks the Spanish file by itself", function()
		boot(function(M) M.player.locale = "esMX"; extra(MORE)(M) end)
		eq(Locale().Active(), "esES")
		eq(L().COMING_SOON, "Esta parte llegará pronto.")
	end)
end)

describe("automatic (SPEC-09 Q113, Q117, Q120)", function()
	it("picks a machine translation of the client's language (Q113)", function()
		boot(function(M) M.player.locale = "esES"; extra(MORE)(M) end)
		eq(Locale().Review("esES"), "machine")
		eq(Locale().Active(), "esES")
	end)

	it("follows the client's language only, never the system's (Q120)", function()
		boot(function(M)
			extra(MORE)(M)
			GetOSLocale = function() return "plPL" end
		end)
		eq(Locale().Active(), "enUS")
	end)

	it("is English on a client where the language's font does not load (Q117)", function()
		boot(function(M) M.player.locale = "koKR"; noKoreanFont(M); extra(MORE)(M) end)
		eq(Locale().Active(), "enUS")
		local ok, why = Locale().Usable("koKR")
		falsy(ok); eq(why, "LANGUAGE_NO_FONT")
	end)

	it("is the language itself where its font loads", function()
		boot(function(M) M.player.locale = "koKR"; extra(MORE)(M) end)
		eq(Locale().Active(), "koKR")
		truthy(Locale().Usable("koKR"))
		truthy(Locale().Usable("enUS"))
	end)

	it("a saved language without a font falls back to English too", function()
		boot(function(M)
			noKoreanFont(M); extra(MORE)(M)
			M.saved = { AzerothThreatwardenDB = { schema = 1, settings = { language = "koKR" } } }
		end)
		eq(Config():Get("account.settings.language"), "koKR", "the choice is kept for a client that has the font")
		eq(Locale().Active(), "enUS")
	end)
end)

describe("the Language card (SPEC-08 §11.2, LOC-08, SPEC-09 Q117)", function()
	before_boot(function(M) noKoreanFont(M); extra(MORE)(M) end)

	local function card()
		AzerothThreatwarden.Window:OpenPage("settings")
		return AzerothThreatwarden.SettingsWindow.View().settings
	end
	local function rowOf(list, id)
		list:ScrollTo(id)
		for _, r in ipairs(list.rows) do
			if r:IsShown() and r.choice and r.choice.id == id then return r end
		end
	end

	it("is a list: Automatic, English, then every language by code, each under its own name", function()
		local f = card()
		eq(f.language:Count(), #Config().LANGUAGES)
		eq(#f.language.rows, 8, "eight rows show, the wheel scrolls the rest")
		eq(rowOf(f.language, "auto").label:GetText(), L().LANGUAGE_AUTO)
		eq(rowOf(f.language, "enUS").label:GetText(), "English")
		eq(rowOf(f.language, "esES").label:GetText(), "Español")
		eq(rowOf(f.language, "ruRU").label:GetText(), "Русский")
	end)

	it("writes each language in a font of its own script", function()
		local f = card()
		local Th = Mock.ns.Theme
		eq(rowOf(f.language, "esES").choice.font, Th.Font("Body"), "a Latin language: the interface's font")
		local ru = rowOf(f.language, "ruRU")
		ne(ru.choice.font, Th.Font("Body"))
		contains(ru.choice.font:GetFont(), "NotoSans-Regular.ttf")
		eq(ru.label:GetFontObject(), ru.choice.font)
	end)

	it("shows a language whose font does not load, in English, and does not let it be chosen", function()
		local f = card()
		local ko = rowOf(f.language, "koKR")
		eq(ko.label:GetText(), "Korean")
		truthy(ko.choice.disabled)
		eq(ko.note:GetText(), L().LANGUAGE_NO_FONT)
		ko:Click()
		eq(f.language:Selected(), "auto")
		eq(Config():Get("account.settings.language"), "auto")
		truthy(f.languageNoFont:IsShown())
	end)

	it("says Machine-translated in the chosen language, and nothing for English or Italian", function()
		local f = card()
		falsy(f.languageMachine:IsShown())
		rowOf(f.language, "esES"):Click()
		eq(Config():Get("account.settings.language"), "esES")
		truthy(f.languageMachine:IsShown())
		eq(f.languageMachine:GetText(), MORE.esES.LANGUAGE_MACHINE_NOTE)
		rowOf(f.language, "ruRU"):Click()
		eq(f.languageMachine:GetText(), "Machine-translated, needs review by a native speaker.",
			"a file without its own note says it in English")
		contains(f.languageMachine:GetFontObject():GetFont(), "NotoSans-Regular.ttf")
		rowOf(f.language, "itIT"):Click()
		falsy(f.languageMachine:IsShown())
	end)
end)

describe("the Language card on a client with every font", function()
	before_boot(extra(MORE))

	it("lets every language be chosen and says nothing about fonts", function()
		AzerothThreatwarden.Window:OpenPage("settings")
		local f = AzerothThreatwarden.SettingsWindow.View().settings
		for _, choice in ipairs(f.language.choices) do falsy(choice.disabled, choice.id) end
		falsy(f.languageNoFont:IsShown())
	end)
end)

-- The owner, 2026-12-09 (SPEC-09 Q124): the default is the client's language, English where it has no file; the player
-- can choose another by hand, the choice is saved and applies after a reload. Only the chosen language is built.
describe("a language chosen by hand over the client's (SPEC-09 Q124, LOC-11)", function()
	before_boot(client("itIT"))

	local function card()
		AzerothThreatwarden.Window:OpenPage("settings")
		return AzerothThreatwarden.SettingsWindow.View().settings
	end
	local function choose(id)
		local list = card().language
		list:ScrollTo(id)
		for _, r in ipairs(list.rows) do
			if r:IsShown() and r.choice and r.choice.id == id then return r:Click() end
		end
		fail("no row " .. id)
	end
	local function onlyMarks(code)
		local n = 0
		for key in pairs(Locale().Strings(code)) do contains(Locale().HEADER, key, code .. " " .. key); n = n + 1 end
		return n
	end

	it("overrides the client's language after a reload, and stays through another", function()
		eq(Locale().Active(), "itIT", "by default the client's language")
		choose("deDE")
		eq(Locale().Active(), "itIT", "nothing changes before the reload")
		Mock.Reload()
		eq(Locale().Active(), "deDE")
		-- the German text, or English where a translator's partial file lacks it (Tests/new_locale.py)
		eq(L().WINDOW_CLOSE, Locale().Text("deDE", "WINDOW_CLOSE"))
		eq(Config():Get("account.settings.language"), "deDE")
		truthy(onlyMarks("itIT") > 0, "the client's language is not built")
		Mock.Reload()
		eq(Locale().Active(), "deDE")
	end)

	it("goes back to the client's language when Automatic is chosen again", function()
		choose("deDE")
		Mock.Reload()
		eq(Locale().Active(), "deDE")
		choose("auto")
		Mock.Reload()
		eq(Locale().Active(), "itIT")
		eq(L().WINDOW_CLOSE, "Chiudi")
		eq(Config():Get("account.settings.language"), "auto")
		onlyMarks("deDE")
	end)
end)
