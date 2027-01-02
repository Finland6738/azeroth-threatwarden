-- How the addon loads a font file (ADR 0035, point 5; issue 339). In the client the SetFont of a FONT OBJECT answers
-- nothing and raises for a file that is not there, and that of a FontString answers `false` for a file of the addon that
-- an object then draws (azeroth-kit docs/client-facts.md, X1, X2, X10). So a file goes straight on a font object and
-- only an error refuses it. The mock answers the same way: these tests fail with the old trial on a FontString, which in
-- the game left every font object on the game's font (the owner's /atw debug on 2026-12-28).

local function Th() return Mock.ns.Theme end
local function C() return Mock.ns.Config end
local function file(obj) return (obj:GetFont():match("([^\\]+)$")) end
local OUTFIT = "Interface\\AddOns\\AzerothThreatwarden\\Media\\Fonts\\Outfit-Medium.ttf"

describe("the mock answers as the client did", function()
	it("a font object answers nothing and keeps a file of the addon", function()
		local obj = CreateFont("TestFontAnswer")
		eq(select("#", obj:SetFont(OUTFIT, 12, "")), 0)
		eq(file(obj), "Outfit-Medium.ttf")
	end)

	it("a FontString refuses a file of the addon that no font object has had, and keeps its own", function()
		local fs = CreateFrame("Frame"):CreateFontString()
		eq(fs:SetFont("Fonts\\FRIZQT__.TTF", 12, ""), true)
		local path = "Interface\\AddOns\\AzerothThreatwarden\\Media\\Fonts\\NeverOnAnObject.ttf"
		eq(fs:SetFont(path, 12, ""), false)
		eq(file(fs), "FRIZQT__.TTF")
		CreateFont("TestFontHad"):SetFont(path, 12, "")
		eq(fs:SetFont(path, 12, ""), true)
	end)

	it("a file that is not there raises on both, and a font object keeps what it had", function()
		local obj = CreateFont("TestFontKeeps")
		obj:SetFont(OUTFIT, 12, "")
		Mock.missingFonts["Fonts\\Gone.TTF"] = true
		raises(function() obj:SetFont("Fonts\\Gone.TTF", 12, "") end)
		eq(file(obj), "Outfit-Medium.ttf")
		raises(function() CreateFrame("Frame"):CreateFontString():SetFont("Fonts\\Gone.TTF", 12, "") end)
	end)
end)

describe("the fonts of the interface in a client that answers like that", function()
	it("every object uses the addon's own file, none falls back to the game's font", function()
		eq(Th().SetupFonts("addon"), 0)
		for id in pairs(Th().fontSpecs) do eq(Th().fontStatus[id], "addon", id) end
		eq(file(Th().Font("Body")), "Outfit-Regular.ttf")
		eq(file(Th().Font("Display")), "Orbitron-Bold.ttf")
		eq(file(Th().Font("MonoSmall")), "JetBrainsMono-Regular.ttf")
		contains(Mock.ns.Diagnostics.Report(), "font objects: 29, using the game's font: 0; script latin")
	end)

	it("the setting Font: game still gives the game's font", function()
		eq(C():Set("account.settings.font", "game"), true)
		for id in pairs(Th().fontSpecs) do
			eq(Th().fontStatus[id], "game", id)
			contains(Th().fontPaths[id], "Fonts\\")
			falsy(Th().fontPaths[id]:find("Media", 1, true), id)
		end
		contains(Mock.ns.Diagnostics.Report(), "font objects: 29, using the game's font: 29; script latin")
		eq(C():Set("account.settings.font", "addon"), true)
		eq(Th().fontStatus.Body, "addon")
	end)

	it("a file that does not load falls to the next candidate and at last to the game's font", function()
		Mock.missingFonts[Mock.ns.Assets.fonts.display.path] = true
		eq(Th().SetupFonts("addon"), 2, "Display and DisplaySmall")
		eq(Th().fontStatus.Display, "game"); eq(Th().fontStatus.Body, "addon")
		falsy(Th().Font("Display"):GetFont():find("Media", 1, true))
	end)

	it("a font object that was set once keeps its file when the next candidate is tried", function()
		Mock.missingFonts[Mock.ns.Assets.fonts.noto.path] = true
		Th().SetupFonts("addon")
		local obj = Th().NameFont("Body", "noto")
		-- Noto Sans Regular is missing: the game's font, never an object without a font
		notNil(obj:GetFont())
		falsy(file(obj) == "NotoSans-Regular.ttf")
		eq(#Mock.errors, 0)
	end)

	it("asks the client once for each file until the next setup", function()
		Th().SetupFonts("addon")
		local row = Th().NameFont("Row", "noto")
		eq(file(row), "NotoSans-Medium.ttf")
		-- the file goes (an update that took it away): what was asked is not asked again until the next setup
		Mock.missingFonts[Mock.ns.Assets.fonts.notoMedium.path] = true
		local other = Th().NameFont("Th", "noto")
		eq(file(other), "NotoSans-SemiBold.ttf", "its own file, not asked yet")
		Th().NameFont("Row", "noto")
		Th().SetupFonts("addon")
		falsy(file(row) == "NotoSans-Medium.ttf", "asked again at the setup: the file is gone")
	end)
end)

describe("what /atw debug says of the file that is drawn", function()
	it("the file of the body's object and the width of a sample, beside the game's font", function()
		Mock.realWidths = true
		Th().SetupFonts("addon")
		local report = Mock.ns.Diagnostics.Report()
		Mock.realWidths = false
		local name, own, game = report:match("drawn: (%S+), a sample ([%d%.]+) wide %(([%d%.]+) in the game's font%)")
		eq(name, "Outfit-Regular.ttf")
		truthy(tonumber(own) > 0)
		truthy(own ~= game, "the two widths differ: " .. tostring(own))
	end)

	it("with Font: game the two widths are the same", function()
		eq(C():Set("account.settings.font", "game"), true)
		Mock.realWidths = true
		local report = Mock.ns.Diagnostics.Report()
		Mock.realWidths = false
		local own, game = report:match("a sample ([%d%.]+) wide %(([%d%.]+) in the game's font%)")
		eq(own, game)
		eq(C():Set("account.settings.font", "addon"), true)
	end)
end)

describe("which languages can be drawn (SPEC-09 Q117) in such a client", function()
	local function usable(code)
		Th().ForgetScripts()
		return Th().LanguageUsable(code)
	end

	it("Russian, Korean and simplified Chinese can be chosen on a Latin client: the addon's files load", function()
		truthy(usable("ruRU")); truthy(usable("koKR")); truthy(usable("zhCN")); truthy(usable("jaJP"))
		truthy(usable("elGR")); truthy(usable("enUS"))
	end)

	it("Korean and Chinese are not offered when neither the addon's file nor the game's loads", function()
		for _, path in ipairs({ "Fonts\\2002.TTF", "Fonts\\2002B.TTF", "Fonts\\ARKai_T.ttf", "Fonts\\ARKai_C.ttf" }) do
			Mock.missingFonts[path] = true
		end
		Mock.missingFonts[Mock.ns.Assets.fonts.notoKR.path] = true
		Mock.missingFonts[Mock.ns.Assets.fonts.notoSC.path] = true
		local ok, why = usable("koKR")
		falsy(ok); eq(why, "LANGUAGE_NO_FONT")
		falsy(usable("zhCN"))
		truthy(usable("ruRU"), "Russian has Noto Sans")
	end)

	it("Russian falls to the game's Cyrillic file when Noto Sans is missing, and is not offered with neither", function()
		Mock.missingFonts[Mock.ns.Assets.fonts.noto.path] = true
		Mock.missingFonts[Mock.ns.Assets.fonts.notoMedium.path] = true
		Mock.missingFonts[Mock.ns.Assets.fonts.notoSemiBold.path] = true
		truthy(usable("ruRU"), "the game's Cyrillic file")
		Mock.missingFonts["Fonts\\FRIZQT___CYR.TTF"] = true
		falsy(usable("ruRU"))
	end)
end)
