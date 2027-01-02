-- UI/About.lua (SPEC-03 §4.4): the Info page, opened by /atw about: logo, version, the NEBULA credits with the logo of
-- the theme, the links in copy boxes, the licence.

local function W() return AzerothThreatwarden.Window end
local function Theme() return AzerothThreatwarden.Theme end

local function open()
	W():OpenPage("about")
	local view = AzerothThreatwarden.SettingsWindow.View()
	return view.info, view
end

local ASSETS = "Interface\\AddOns\\AzerothThreatwarden\\Media\\"

describe("the Info page", function()
	it("opens with /atw about", function()
		W():Close()
		truthy(Mock.Slash("/atw about"))
		truthy(AzerothThreatwarden.SettingsWindow.IsShown())
		falsy(W():IsShown(), "the Monitor window stays closed")
		local view = AzerothThreatwarden.SettingsWindow.View()
		eq(view.pageId, "about")
		eq(view.pager:Active(), "about")
		eq(#Mock.errors, 0)
	end)

	it("shows the logo, the name and the version of the copy", function()
		local info = open()
		eq(info.logo:GetTexture(), ASSETS .. "logo_256.tga")
		eq(info.title:GetText(), "Azeroth Threatwarden")
		eq(info.version:GetText(), "Development build")
	end)

	it("names who made it and with whom", function()
		local info = open()
		eq(info.credits:GetText(), "Created and designed by Finland. Made with the Italian guild NEBULA.")
		eq(info.permission:GetText(), "The NEBULA logo is used with the guild's permission.")
	end)

	it("shows the NEBULA logo of the theme, and follows the theme", function()
		local info = open()
		eq(info.nebula:GetTexture(), ASSETS .. "nebula_dark_256.tga")
		AzerothThreatwarden.Config:Set("account.settings.theme", "aurora")
		eq(info.nebula:GetTexture(), ASSETS .. "nebula_light_256.tga")
		AzerothThreatwarden.Config:Set("account.settings.theme", "warden")
		eq(info.nebula:GetTexture(), ASSETS .. "nebula_dark_256.tga")
		eq(Theme().Current(), "warden")
	end)

	it("links the repository and Ko-fi in copy boxes", function()
		local info = open()
		eq(info.links.repo:GetText(), "https://github.com/Finland6738/azeroth-threatwarden")
		eq(info.links.kofi:GetText(), "https://ko-fi.com/finland6738")
		eq(info.labels.kofi:GetText(), "Support the project (Ko-fi)")
	end)

	it("keeps a link as it is when the player types in its box, and selects it", function()
		local info = open()
		local edit = info.links.repo.edit
		Mock.TypeInto(edit, "something else")
		eq(edit:GetText(), "https://github.com/Finland6738/azeroth-threatwarden")
		truthy(Mock.Look(edit).highlight)
	end)

	it("says the licence, where the notices are and that it is a fan project", function()
		local info = open()
		eq(info.license:GetText(), "Free software under the GPL-3.0 licence.")
		contains(info.third:GetText(), "docs/third-party.md")
		contains(info.disclaimer:GetText(), "not affiliated with")
	end)

	it("has no link or name that differs from the TOC", function()
		eq(C_AddOns.GetAddOnMetadata("AzerothThreatwarden", "X-Website"), AzerothThreatwarden.About.LINKS[1].url)
		eq(C_AddOns.GetAddOnMetadata("AzerothThreatwarden", "X-License"), AzerothThreatwarden.About.LICENSE)
		contains(C_AddOns.GetAddOnMetadata("AzerothThreatwarden", "X-Credits"),
			AzerothThreatwarden.About.Lines().credits)
	end)

	it("posts nothing in the chat", function()
		Mock.ClearOutput()
		local sent = 0
		SendChatMessage = function() sent = sent + 1 end
		open()
		eq(sent, 0)
		eq(Mock.PlainOutput(), "")
	end)
end)

describe("the Info page of a release", function()
	before_boot(function(M)
		M.OnFilesLoaded(function()
			local get = C_AddOns.GetAddOnMetadata
			C_AddOns.GetAddOnMetadata = function(name, field)
				if field == "Version" then return "0.1.0" end
				return get(name, field)
			end
		end)
	end)

	it("shows its version number", function()
		eq(open().version:GetText(), "Version 0.1.0")
	end)
end)

describe("the Info page in Italian", function()
	before_boot(function(M) M.player.locale = "itIT" end)

	it("credits in Italian", function()
		local info = open()
		eq(info.credits:GetText(), "Creato e progettato da Finland. Realizzato con la gilda italiana NEBULA.")
		eq(info.version:GetText(), "Versione di sviluppo")
	end)
end)

describe("the credits of Plateswarden's techniques (ADR 0025, M14.7)", function()
	it("are not there with the `plates` switch off", function()
		isNil(open().techniques)
	end)

	it("name ThreatPlates and Plater with the switch on", function()
		T.boot(function(M) M.features = { plates = true } end)
		local text = open().techniques:GetText()
		contains(text, "ThreatPlates")
		contains(text, "Plater")
	end)
end)

-- The What's new button (M25.6, SPEC-13 §4.3, §6.3, §6.4).
describe("the What's new button of the Info page", function()
	local MODULE = "AzerothThreatwarden_News"
	local function client(setup)
		return function(M)
			M.features = { news = true }
			if setup then setup(M) end
		end
	end
	local function calls() return (Mock.addonCalls.LoadAddOn or 0) + (Mock.addonCalls.GetAddOnMetadata or 0) end
	local function click(info)
		info.news:Click()
		Mock.Advance(0.5, 0.05)
	end
	-- The sentence under the button: nil while it says nothing.
	local function line(info) return info.newsLine:IsShown() and info.newsLine:GetText() or nil end

	it("is not there with the developer's switch off: no button, no line, and nothing asked of the game", function()
		boot(function(M) M.features = { news = false } end)
		local before = calls()
		local info = open()
		isNil(info.news)
		isNil(info.newsLine)
		eq(calls() - before, 1, "only the page's own question: the version of the addon")
	end)

	it("sits in the first card, under the version, and asks the game nothing before the click", function()
		boot(client())
		local before = calls()
		local info = open()
		truthy(info.news)
		eq(info.news:GetLabel(), "What's new")
		eq(info.news:GetParent(), info.cards[1])
		eq(info.cards[1].items[2].region, info.news, "right after the logo, the name and the version")
		falsy(info.newsLine:IsShown())
		eq(calls() - before, 1, "the page asks nothing more than the version of the addon")
		eq(Mock.addonCalls.LoadAddOn, nil)
		eq(#Mock.errors, 0)
	end)

	it("opens the popup, and clears the line", function()
		boot(client())
		local info = open()
		click(info)
		local News = Mock.moduleNs[MODULE]
		truthy(News and News.frame and News.frame:IsVisible())
		eq(Mock.addonCalls.LoadAddOn, 1)
		falsy(info.newsLine:IsShown())
		eq(#Mock.errors, 0)
	end)

	it("works with the player's own switch off, and writes nothing", function()
		boot(client(function(M) M.saved = { AzerothThreatwardenDB = { schema = 9, newsSeen = "0.23.0",
			settings = { features = { news = false } } } } end))
		local info = open()
		click(info)
		truthy(Mock.moduleNs[MODULE].frame:IsVisible())
		eq(AzerothThreatwardenDB.newsSeen, "0.23.0")
	end)

	-- Each of the sentences of SPEC-13 §6.3; the first column is the answer of WhatsNew.Open.
	local CASES = {
		{ "disabled", function(M) M.addons = { [MODULE] = false } end, "Tick \"Azeroth Threatwarden: News\" in the game's AddOns list, then type /reload." },
		{ "missing", function(M) M.toc = { [MODULE] = false } end, "The folder \"Azeroth Threatwarden: News\" is missing: install the addon again." },
		{ "version", function(M) M.toc = { [MODULE] = { Version = "v0.1.0" } } end,
			"\"Azeroth Threatwarden: News\" comes from another version of Azeroth Threatwarden. Install the folders of the same version, then type /reload." },
		{ "failed", function(M) M.world.loadAnswer = "INTERFACE_VERSION" end, "The news cannot be opened now." },
		{ "failed", function(M) M.world.loadAnswer = "error" end, "The news cannot be opened now." },
	}
	for _, case in ipairs(CASES) do
		it("says why when it fails: " .. case[1] .. " (" .. case[3]:sub(1, 24) .. "...)", function()
			boot(client(function(M)
				M.toc = { AzerothThreatwarden = { Version = "v0.24.0" }, [MODULE] = { Version = "v0.24.0" } }
				case[2](M)
			end))
			local info = open()
			click(info)
			eq(line(info), case[3])
			falsy(Mock.moduleNs[MODULE] and Mock.moduleNs[MODULE].frame and Mock.moduleNs[MODULE].frame:IsVisible())
			eq(#Mock.errors, 0)
		end)
	end

	it("says after combat in a fight, and opens after it, the sentence gone", function()
		boot(client())
		local info = open()
		AzerothThreatwarden.inCombat = true
		click(info)
		eq(line(info), "After combat.")
		eq(Mock.addonCalls.LoadAddOn, nil, "nothing is loaded in a fight")
		AzerothThreatwarden.inCombat = false
		click(info)
		isNil(line(info))
		truthy(Mock.moduleNs[MODULE].frame:IsVisible())
	end)

	it("tells every sentence in the language of the player", function()
		boot(client(function(M) M.player.locale = "itIT" end))
		local About = AzerothThreatwarden.About
		eq(About.NewsWhy("combat"), "Dopo lo scontro.")
		eq(About.NewsWhy("disabled"), "Attiva \"Azeroth Threatwarden: News\" nella lista AddOns del gioco, poi scrivi /reload.")
		eq(About.NewsWhy("missing"), "Manca la cartella \"Azeroth Threatwarden: News\": installa di nuovo l'addon.")
		eq(About.NewsWhy("failed"), "Le novità non si possono aprire ora.")
		isNil(About.NewsWhy("loading"), "a second click while it loads says nothing")
		eq(open().news:GetLabel(), "Novità")
	end)
end)
