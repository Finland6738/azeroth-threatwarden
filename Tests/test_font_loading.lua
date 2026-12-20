-- How the addon decides that a font file loads (ADR 0035, point 5). In the client the SetFont of a FONT OBJECT answers
-- nothing and that of a FontString answers `success` (api.json: SimpleFontAPI, SimpleFontStringAPI, SimpleEditBoxAPI);
-- the owner's /atw debug on v0.23.0 said "font objects: 25, using the game's font: 25" because the answer of the object
-- was tested. The mock now answers as the dump says; these tests fail with the old test of the object's answer.

local function Th() return Mock.ns.Theme end
local function C() return Mock.ns.Config end
local function file(obj) return (obj:GetFont():match("([^\\]+)$")) end
local OUTFIT = "Interface\\AddOns\\AzerothThreatwarden\\Media\\Fonts\\Outfit-Medium.ttf"

describe("the mock answers as the dump says", function()
	it("a font object answers nothing, a FontString and an EditBox answer success", function()
		local obj = CreateFont("TestFontAnswer")
		isNil(obj:SetFont(OUTFIT, 12, ""))
		eq(select("#", obj:SetFont(OUTFIT, 12, "")), 0)
		local frame = CreateFrame("Frame")
		eq(frame:CreateFontString():SetFont(OUTFIT, 12, ""), true)
		eq(CreateFrame("EditBox"):SetFont(OUTFIT, 12, ""), true)
	end)

	it("a file that is not there: false for a FontString, and a font object keeps what it had", function()
		local obj = CreateFont("TestFontKeeps")
		obj:SetFont(OUTFIT, 12, "")
		Mock.missingFonts["Fonts\\Gone.TTF"] = true
		obj:SetFont("Fonts\\Gone.TTF", 12, "")
		eq(file(obj), "Outfit-Medium.ttf")
		eq(CreateFrame("Frame"):CreateFontString():SetFont("Fonts\\Gone.TTF", 12, ""), false)
	end)
end)

describe("the fonts of the interface in a client that answers like that", function()
	it("every object uses the addon's own file, none falls back to the game's font", function()
		eq(Th().SetupFonts("addon"), 0)
		for id in pairs(Th().fontSpecs) do eq(Th().fontStatus[id], "addon", id) end
		eq(file(Th().Font("Body")), "Outfit-Regular.ttf")
		eq(file(Th().Font("Display")), "Orbitron-Bold.ttf")
		eq(file(Th().Font("MonoSmall")), "JetBrainsMono-Regular.ttf")
		contains(Mock.ns.Diagnostics.Report(), "font objects: 25, using the game's font: 0; script latin")
	end)

	it("the setting Font: game still gives the game's font", function()
		eq(C():Set("account.settings.font", "game"), true)
		for id in pairs(Th().fontSpecs) do
			eq(Th().fontStatus[id], "game", id)
			contains(Th().fontPaths[id], "Fonts\\")
			falsy(Th().fontPaths[id]:find("Media", 1, true), id)
		end
		contains(Mock.ns.Diagnostics.Report(), "font objects: 25, using the game's font: 25; script latin")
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

describe("a client that answers nothing at all", function()
	local function silentProbe()
		local probe = Mock.ns.Compat.UIParent():CreateFontString()
		local real = probe.SetFont
		probe.SetFont = function(self, path, size, flags) real(self, path, size, flags) end   -- no answer
		Th().fileProbe = probe
		return probe
	end

	it("reads the file back with GetFont: the one that is there is used, the one that is not is not", function()
		silentProbe()
		Mock.missingFonts[Mock.ns.Assets.fonts.display.path] = true
		Th().SetupFonts("addon")
		eq(Th().fontStatus.Body, "addon")
		eq(Th().fontStatus.Display, "game", "the probe still reads the file before it: not what was asked")
		eq(#Mock.errors, 0)
	end)

	it("trusts the file when GetFont tells nothing either", function()
		local probe = silentProbe()
		probe.GetFont = function() return nil end
		Mock.missingFonts[Mock.ns.Assets.fonts.display.path] = true
		Th().SetupFonts("addon")
		eq(Th().fontStatus.Display, "addon", "nothing says it is missing: the file is trusted")
		eq(#Mock.errors, 0)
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
