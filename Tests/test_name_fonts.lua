-- UI/Theme.lua, the fonts of names (ADR 0035, SPEC-08 §11.2 LOC-12): the font follows the text. Theme.TextFont / NameFont give
-- the font object of a script at the role and size of the one asked for, Theme.SetNameText writes a text and picks it,
-- a row reused for another name goes back, and it all holds with the interface in another script, with *Font: game*, on a
-- client of another script, after a theme change and when a font file does not load. The names are invented.

local function Th() return Mock.ns.Theme end
local function Lc() return Mock.ns.Locale end
local function C() return Mock.ns.Config end

local function path(obj) return (obj:GetFont()) end
local function file(obj) return (obj:GetFont():match("([^\\]+)$")) end
local function size(obj) return select(2, obj:GetFont()) end

-- applies `code` as the active language and builds the fonts again
local function use(code, source)
	if not Lc().Strings(code) then Lc().Register(code, { LANGUAGE_NAME = code }) end
	Lc().Apply(code)
	Th().SetupFonts(source or "addon")
end

local function newText(id)
	return Th().NewText(CreateFrame("Frame"), id or "Row", "text-1")
end

local NAMES = {
	ascii = "Gorrak", forever = "Bram-Kessel-Thornwick", polish = "Łukasz Żółć", romanian = "Ștefan Țepeș",
	vietnamese = "Nguyễn Văn", greek = "Αλέξανδρος", cyrillic = "Игорь-Иванов-Аргент", ukrainian = "Ґалина",
	kana = "ヴァリアン", han = "雷霆之王", hangul = "김철수-박-서버",
}

describe("the font object of a name", function()
	it("is the interface's own for a plain ASCII text, whatever the role", function()
		for _, id in ipairs({ "Row", "Body", "Small", "H1", "MonoSmall", "Display" }) do
			eq(Th().TextFont(id, NAMES.ascii), Th().Font(id), id)
			eq(Th().TextFont(id, NAMES.forever), Th().Font(id), id)
			eq(Th().TextFont(id, ""), Th().Font(id), id)
		end
	end)

	it("is the interface's own for the Latin Outfit draws, when the interface is drawn with Outfit", function()
		local obj = Th().TextFont("Row", NAMES.polish)
		eq(obj, Th().Font("Row")); eq(file(obj), "Outfit-Medium.ttf"); eq(size(obj), 11)
		eq(Th().TextFont("Body", "Zoë"), Th().Font("Body"))
		eq(file(Th().TextFont("H1", "Zoë")), "Outfit-SemiBold.ttf")
	end)

	it("is an Outfit object of its own for a title (Orbitron has no letter outside ASCII)", function()
		eq(file(Th().Font("Display")), "Orbitron-Bold.ttf")
		eq(file(Th().TextFont("Display", NAMES.polish)), "Outfit-SemiBold.ttf")
	end)

	it("is an Outfit object of its own for the Latin Outfit draws in an interface of another script", function()
		use("koKR")
		local obj = Th().TextFont("Row", NAMES.polish)
		ne(obj, Th().Font("Row"))
		eq(file(obj), "Outfit-Medium.ttf"); eq(size(obj), 11)
	end)

	it("is Noto Sans for what Outfit lacks: Romanian, Vietnamese, Greek, Cyrillic", function()
		for _, key in ipairs({ "romanian", "vietnamese", "greek", "cyrillic", "ukrainian" }) do
			local obj = Th().TextFont("Row", NAMES[key])
			eq(file(obj), "NotoSans-Medium.ttf", key); eq(size(obj), 11, key)
		end
		eq(file(Th().TextFont("Body", NAMES.cyrillic)), "NotoSans-Regular.ttf")
		eq(file(Th().TextFont("H1", NAMES.cyrillic)), "NotoSans-SemiBold.ttf")
		eq(size(Th().TextFont("H1", NAMES.cyrillic)), 16)
	end)

	it("is Noto Sans JP for kana, Noto Sans KR for Hangul, Noto Sans SC for Han", function()
		eq(file(Th().TextFont("Row", NAMES.kana)), "NotoSansJP-Regular.ttf")
		eq(file(Th().TextFont("Row", NAMES.hangul)), "NotoSansKR-Regular.ttf")
		eq(file(Th().TextFont("Row", NAMES.han)), "NotoSansSC-Regular.ttf")
		eq(size(Th().TextFont("Row", NAMES.han)), 11)
		eq(file(Th().TextFont("H1", NAMES.hangul)), "NotoSansKR-Regular.ttf", "one weight for the CJK fonts")
		eq(size(Th().TextFont("H1", NAMES.hangul)), 16)
	end)

	it("is never the display face: a title with a name is SemiBold in the script's font", function()
		eq(file(Th().TextFont("Display", NAMES.polish)), "Outfit-SemiBold.ttf")
		eq(size(Th().TextFont("Display", NAMES.polish)), 22)
		eq(file(Th().TextFont("DisplaySmall", NAMES.cyrillic)), "NotoSans-SemiBold.ttf")
	end)

	it("is the same object each time for a role and a script", function()
		eq(Th().TextFont("Row", NAMES.cyrillic), Th().TextFont("Row", NAMES.greek))
		eq(Th().NameFont("Row", "noto"), Th().TextFont("Row", NAMES.vietnamese))
		ne(Th().TextFont("Row", NAMES.cyrillic), Th().TextFont("Body", NAMES.cyrillic))
		ne(Th().TextFont("Row", NAMES.cyrillic), Th().TextFont("Row", NAMES.hangul))
	end)

	it("takes the mono face to Noto Sans for a name in the export box", function()
		eq(file(Th().TextFont("MonoSmall", NAMES.cyrillic)), "NotoSans-Regular.ttf")
		eq(file(Th().TextFont("MonoSmall", NAMES.hangul)), "NotoSansKR-Regular.ttf")
	end)

	it("sends kana with Han to Noto Sans SC, and to Noto Sans JP when the interface is Japanese", function()
		eq(file(Th().TextFont("Row", "田中ヴ")), "NotoSansSC-Regular.ttf")
		use("jaJP")
		eq(file(Th().TextFont("Row", "田中ヴ")), "NotoSansJP-Regular.ttf")
		eq(file(Th().TextFont("Row", NAMES.han)), "NotoSansSC-Regular.ttf", "Han alone: the font with most of them")
	end)

	it("answers nothing for a secret value and for what is not a text", function()
		isNil(Th().TextFont("Row", Mock.Secret("string")))
		isNil(Th().TextFont("Row", nil)); isNil(Th().TextFont("Row", 12))
		eq(#Mock.errors, 0)
	end)

	it("reads the whole of a long text when it is given its length", function()
		local far = string.rep("a", 2000) .. "Игорь"
		eq(file(Th().TextFont("MonoSmall", far)), "JetBrainsMono-Regular.ttf", "READ_MAX bytes only: nothing seen")
		eq(file(Th().TextFont("MonoSmall", far, #far)), "NotoSans-Regular.ttf")
	end)
end)

describe("a FontString that writes a name", function()
	it("takes the font of the script and goes back to the interface's font for an ordinary name", function()
		local fs = newText("Row")
		eq(fs:GetFontObject(), Th().Font("Row"))
		Th().SetNameText(fs, NAMES.cyrillic)
		eq(fs:GetText(), NAMES.cyrillic); eq(file(fs:GetFontObject()), "NotoSans-Medium.ttf")
		Th().SetNameText(fs, NAMES.ascii)
		eq(fs:GetText(), NAMES.ascii); eq(fs:GetFontObject(), Th().Font("Row"))
		Th().SetNameText(fs, NAMES.hangul)
		eq(file(fs:GetFontObject()), "NotoSansKR-Regular.ttf")
		Th().SetNameText(fs, NAMES.han)
		eq(file(fs:GetFontObject()), "NotoSansSC-Regular.ttf")
		Th().SetNameText(fs, NAMES.polish)
		eq(fs:GetFontObject(), Th().Font("Row"))
		Th().SetNameText(fs, NAMES.ascii)
		eq(fs:GetFontObject(), Th().Font("Row"))
		Th().SetNameText(fs, NAMES.cyrillic)
		eq(file(fs:GetFontObject()), "NotoSans-Medium.ttf")
	end)

	it("keeps the role and size it was made with", function()
		for id, want in pairs({ Row = 11, Body = 13, Small = 11, H1 = 16, Th = 10, Badge = 9 }) do
			local fs = newText(id)
			Th().SetNameText(fs, NAMES.hangul)
			eq(size(fs:GetFontObject()), want, id)
		end
	end)

	it("takes the role of the id it is given when it has none of its own", function()
		local fs = CreateFrame("Frame"):CreateFontString()
		Th().SetNameText(fs, NAMES.cyrillic, "H1")
		eq(file(fs:GetFontObject()), "NotoSans-SemiBold.ttf")
		Th().SetNameText(fs, NAMES.cyrillic)
		eq(file(fs:GetFontObject()), "NotoSans-Regular.ttf", "no id: the body")
	end)

	it("handles the empty text, a malformed text and a secret value without an error", function()
		local fs = newText("Row")
		Th().SetNameText(fs, NAMES.cyrillic)
		Th().SetNameText(fs, "")
		eq(fs:GetText(), ""); eq(fs:GetFontObject(), Th().Font("Row"))
		Th().SetNameText(fs, "\255\254 Игорь \195")
		eq(file(fs:GetFontObject()), "NotoSans-Medium.ttf")
		Th().SetNameText(fs, "\255\254\128")
		eq(fs:GetFontObject(), Th().Font("Row"), "no letter at all: the interface's font")
		Th().SetNameText(fs, NAMES.hangul)
		local before = fs:GetFontObject()
		Th().SetNameText(fs, Mock.Secret("string"))
		eq(fs:GetFontObject(), before, "a secret value is never read: the present font stays")
		eq(#Mock.errors, 0)
	end)

	it("sets the font object only when it changes", function()
		local fs = newText("Row")
		local calls = 0
		local set = fs.SetFontObject
		fs.SetFontObject = function(self, obj) calls = calls + 1; return set(self, obj) end
		Th().SetNameText(fs, NAMES.cyrillic); eq(calls, 1)
		Th().SetNameText(fs, NAMES.greek); eq(calls, 1)
		Th().SetNameText(fs, NAMES.ascii); eq(calls, 2)
		Th().SetNameText(fs, "Kor"); eq(calls, 2)
	end)

	it("allocates nothing once the fonts and the texts are known", function()
		local fs = newText("Row")
		local texts = { NAMES.ascii, NAMES.cyrillic, NAMES.hangul, NAMES.han, NAMES.polish, NAMES.forever }
		for _ = 1, 3 do for _, t in ipairs(texts) do Th().SetNameText(fs, t) end end
		local grown = math.huge
		for _ = 1, 3 do
			collectgarbage("collect")
			collectgarbage("stop")
			local before = collectgarbage("count")
			for _ = 1, 500 do for i = 1, #texts do Th().SetNameText(fs, texts[i]) end end
			grown = math.min(grown, collectgarbage("count") - before)
			collectgarbage("restart")
		end
		truthy(grown < 4, "grew by " .. grown .. " KB")
	end)
end)

describe("with the interface in another script", function()
	it("keeps Outfit for a Latin name in an interface in Korean, Chinese or Japanese, and draws every name", function()
		for _, code in ipairs({ "koKR", "zhCN", "jaJP", "ruRU", "elGR" }) do
			use(code)
			local polish = Th().TextFont("Row", NAMES.polish)
			eq(file(polish), "Outfit-Medium.ttf", code)
			eq(file(Th().TextFont("Row", NAMES.cyrillic)), "NotoSans-Medium.ttf", code)
			eq(file(Th().TextFont("Row", NAMES.hangul)), "NotoSansKR-Regular.ttf", code)
			eq(file(Th().TextFont("Row", NAMES.han)), "NotoSansSC-Regular.ttf", code)
			eq(file(Th().TextFont("Row", NAMES.kana)), "NotoSansJP-Regular.ttf", code)
		end
	end)

	it("leaves a plain name in the font of the interface", function()
		for _, code in ipairs({ "koKR", "zhCN", "jaJP", "ruRU" }) do
			use(code)
			eq(Th().TextFont("Row", NAMES.ascii), Th().Font("Row"), code)
		end
	end)

	it("gives Korean and simplified Chinese their file on a Latin client (SPEC-09 Q117)", function()
		use("koKR")
		eq(file(Th().Font("Row")), "NotoSansKR-Regular.ttf"); eq(Th().fontStatus.Row, "addon")
		use("zhCN")
		eq(file(Th().Font("Row")), "NotoSansSC-Regular.ttf"); eq(Th().fontStatus.Row, "addon")
		use("zhTW")
		eq(file(Th().Font("Row")), "blei00d.TTF"); eq(Th().fontStatus.Row, "game", "traditional: the game's font alone")
	end)

	it("makes Korean and simplified Chinese usable on a Latin client, and Korean unusable only with no font at all", function()
		Mock.missingFonts["Fonts\\2002.TTF"] = true
		Th().ForgetScripts()
		truthy(Th().LanguageUsable("koKR"), "the bundled font")
		Mock.missingFonts[Mock.ns.Assets.fonts.notoKR.path] = true
		Th().ForgetScripts()
		local ok, why = Th().LanguageUsable("koKR")
		falsy(ok); eq(why, "LANGUAGE_NO_FONT")
		truthy(Th().LanguageUsable("zhCN"))
	end)
end)

describe("with the setting Font: game", function()
	it("keeps the game's font for an ordinary name and the addon's for what the game has no font for", function()
		C():Set("account.settings.font", "game")
		eq(Th().fontStatus.Row, "game")
		eq(Th().TextFont("Row", NAMES.ascii), Th().Font("Row"))
		eq(file(Th().TextFont("Row", NAMES.polish)), "FRIZQT__.TTF")
		eq(Th().TextFont("Row", NAMES.polish), Th().Font("Row"))
		eq(file(Th().TextFont("Row", NAMES.greek)), "NotoSans-Medium.ttf", "the game has no Greek font")
		eq(file(Th().TextFont("Row", NAMES.cyrillic)), "NotoSans-Medium.ttf", "a name is Noto Sans whatever the setting")
	end)

	it("takes Korean and Chinese names to the addon's file on a Latin client: the game's may load and draw boxes", function()
		C():Set("account.settings.font", "game")
		eq(file(Th().TextFont("Row", NAMES.hangul)), "NotoSansKR-Regular.ttf")
		eq(file(Th().TextFont("Row", NAMES.han)), "NotoSansSC-Regular.ttf")
	end)

	it("follows a change of the setting in place, on the objects already made", function()
		use("koKR")   -- an interface that is not drawn with Outfit: the Latin name has an Outfit object of its own
		local obj = Th().TextFont("Row", NAMES.polish)
		eq(file(obj), "Outfit-Medium.ttf")
		C():Set("account.settings.font", "game")
		eq(Th().TextFont("Row", NAMES.polish), obj)
		eq(file(obj), "FRIZQT__.TTF")
		C():Set("account.settings.font", "addon")
		eq(file(obj), "Outfit-Medium.ttf")
		local fs = newText("Row")
		Th().SetNameText(fs, NAMES.polish)
		C():Set("account.settings.font", "game")
		eq(file(fs:GetFontObject()), "FRIZQT__.TTF", "the FontString needs no call")
	end)
end)

describe("on a client of another script (SPEC-09 Q119)", function()
	local function client(locale, saved)
		boot(function(M)
			M.player.locale = locale
			M.saved = { AzerothThreatwardenDB = { schema = 1, settings = saved or { language = "enUS" } } }
		end)
	end

	it("draws the Hangul of a Korean client with the game's own font, and the rest with the addon's", function()
		client("koKR")
		eq(Th().fontScript, "hangul")
		eq(path(Th().TextFont("Row", NAMES.hangul)), "Fonts\\2002.TTF")
		eq(file(Th().TextFont("Row", NAMES.cyrillic)), "NotoSans-Medium.ttf")
		eq(file(Th().TextFont("Row", NAMES.polish)), "Outfit-Medium.ttf")
		eq(file(Th().TextFont("Row", NAMES.han)), "NotoSansSC-Regular.ttf")
	end)

	it("draws the Han of a Chinese client with the game's own font", function()
		client("zhCN")
		eq(path(Th().TextFont("Row", NAMES.han)), "Fonts\\ARKai_T.ttf")
		eq(file(Th().TextFont("Row", NAMES.hangul)), "NotoSansKR-Regular.ttf")
	end)

	it("draws the traditional Han of a Taiwanese client with the game's own font", function()
		client("zhTW")
		eq(path(Th().TextFont("Row", NAMES.han)), "Fonts\\blei00d.TTF")
	end)

	it("draws the Cyrillic of a Russian client with Noto Sans, and the rest the same", function()
		client("ruRU")
		eq(file(Th().TextFont("Row", NAMES.cyrillic)), "NotoSans-Medium.ttf")
		eq(file(Th().TextFont("Row", NAMES.hangul)), "NotoSansKR-Regular.ttf")
	end)

	it("keeps a Latin client with Latin names on Outfit", function()
		client("enUS")
		eq(file(Th().TextFont("Row", NAMES.polish)), "Outfit-Medium.ttf")
		eq(Th().TextFont("Row", NAMES.ascii), Th().Font("Row"))
	end)
end)

describe("a theme change", function()
	it("leaves the fonts of the names as they are", function()
		local obj = Th().TextFont("Row", NAMES.hangul)
		local fs = newText("Row")
		Th().SetNameText(fs, NAMES.hangul)
		for _, id in ipairs({ "aurora", "warden", "nebula" }) do
			Th().Apply(id)
			eq(Th().TextFont("Row", NAMES.hangul), obj, id)
			eq(fs:GetFontObject(), obj, id)
			eq(file(obj), "NotoSansKR-Regular.ttf", id)
		end
	end)
end)

describe("a font file that does not load", function()
	it("falls back to the next candidate and the game's font, with no error (an update without a restart)", function()
		Mock.missingFonts[Mock.ns.Assets.fonts.notoKR.path] = true
		local obj = Th().TextFont("Row", NAMES.hangul)
		eq(path(obj), "Fonts\\2002.TTF", "the game's Korean file after the bundled one")
		Mock.missingFonts["Fonts\\2002.TTF"] = true
		Th().SetupFonts("addon")
		eq(file(Th().TextFont("Row", NAMES.hangul)), "FRIZQT__.TTF", "at last the game's own font")
		local fs = newText("Row")
		Th().SetNameText(fs, NAMES.hangul)
		eq(fs:GetText(), NAMES.hangul)
		eq(#Mock.errors, 0)
	end)

	it("falls back for Noto Sans, Noto Sans JP and Noto Sans SC too", function()
		Mock.missingFonts[Mock.ns.Assets.fonts.noto.path] = true
		Mock.missingFonts[Mock.ns.Assets.fonts.notoMedium.path] = true
		Mock.missingFonts[Mock.ns.Assets.fonts.notoJP.path] = true
		Mock.missingFonts[Mock.ns.Assets.fonts.notoSC.path] = true
		eq(file(Th().TextFont("Row", NAMES.cyrillic)), "FRIZQT__.TTF")
		eq(file(Th().TextFont("Row", NAMES.kana)), "FRIZQT__.TTF")
		eq(file(Th().TextFont("Row", NAMES.han)), "ARKai_T.ttf", "the game's Chinese file")
		eq(#Mock.errors, 0)
	end)

	it("takes the file at the next setup once it loads", function()
		Mock.missingFonts[Mock.ns.Assets.fonts.notoKR.path] = true
		Mock.missingFonts["Fonts\\2002.TTF"] = true
		local obj = Th().TextFont("Row", NAMES.hangul)
		eq(file(obj), "FRIZQT__.TTF")
		for key in pairs(Mock.missingFonts) do Mock.missingFonts[key] = nil end
		Th().SetupFonts("addon")
		eq(file(obj), "NotoSansKR-Regular.ttf")
	end)
end)

describe("/atw debug", function()
	it("says how many fonts of names it built and how many use the game's font", function()
		contains(Mock.ns.Diagnostics.Report(), "name fonts: 0 built (none), 0 using the game's font; script cache 0 texts")
		Th().TextFont("Row", NAMES.cyrillic); Th().TextFont("Body", NAMES.cyrillic); Th().TextFont("Row", NAMES.hangul)
		local report = Mock.ns.Diagnostics.Report()
		contains(report, "name fonts: 3 built (hangul 1, noto 2), 0 using the game's font; script cache 2 texts")
		C():Set("account.settings.font", "game")
		contains(Mock.ns.Diagnostics.Report(), "hangul 1, noto 2), 0 using the game's font")
		use("koKR", "game")   -- an interface drawn with the game's Korean font: a Polish name has an Outfit object of its own
		Th().TextFont("Row", NAMES.polish)
		contains(Mock.ns.Diagnostics.Report(), "1 using the game's font")
	end)
end)

describe("an id that is not a font object", function()
	it("takes the body's, and never makes the same font object twice", function()
		eq(Th().NameFont("Nonsense", "noto"), Th().NameFont("Body", "noto"))
		eq(Th().TextFont("Nonsense", NAMES.cyrillic), Th().TextFont("Body", NAMES.cyrillic))
		local fs = CreateFrame("Frame"):CreateFontString()
		Th().SetNameText(fs, NAMES.hangul, "Nonsense")
		eq(fs:GetFontObject(), Th().NameFont("Body", "hangul"))
	end)
end)
