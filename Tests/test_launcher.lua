-- UI/Launcher.lua (SPEC-03 §4.6): the minimap button (shown, hidden, saved in Config) and the Addon Compartment, with
-- the same tooltip and the same clicks.

local function W() return AzerothThreatwarden.Window end
local function icon() return LibStub("LibDBIcon-1.0") end
local function button() return icon():GetMinimapButton("AzerothThreatwarden") end
local function Config() return AzerothThreatwarden.Config end

local TIP = { "Azeroth Threatwarden", "Development build", "Threat monitor: Idle", "Left-click: show or hide",
	"Right-click: menu" }
local function Tip() return AzerothThreatwarden.Widgets.Tooltip end
-- `frame` in the middle of this point of the screen (1920 x 1080), from its bottom left corner.
local function at(frame, x, y) frame.GetCenter = function() return x, y end return frame end
-- The game's own tooltips stay untouched: the shared one and LibDBIcon's.
local function gameTipsQuiet()
	falsy(GameTooltip and GameTooltip:IsShown())
	eq(icon().tooltip:NumLines(), 0)   -- its frame is made shown in the mock, hidden by its template in the game
end
local function menu() return AzerothThreatwarden.Widgets.Menu end
-- The row of the open menu with this text.
local function entry(text)
	for _, row in ipairs(menu().frame.rows) do
		if row:IsShown() and row.label:GetText() == text then return row end
	end
end

describe("the minimap button", function()
	it("is on the minimap at login, with the logo", function()
		notNil(button())
		truthy(button():IsShown())
		eq(button().dataObject.type, "launcher")
		eq(button().icon:GetTexture(), "Interface\\AddOns\\AzerothThreatwarden\\Media\\logo_64.tga")
		eq(button():GetParent(), Minimap)
	end)

	it("shows or hides the window with the left button and opens the menu with the right one", function()
		button():Click("LeftButton")
		falsy(W():IsShown())
		button():Click("LeftButton")
		truthy(W():IsShown())
		eq(W():Tab(), "monitor")
		W():Close()
		button():Click("RightButton")
		falsy(W():IsShown(), "the menu only")
		truthy(menu().IsOpen())
		local _, anchor = menu().frame:GetPoint(1)
		eq(anchor, button(), "under the button")
		entry("Settings"):Click()
		falsy(menu().IsOpen())
		truthy(AzerothThreatwarden.SettingsWindow.IsShown())
		falsy(W():IsShown(), "the Monitor window stays closed")
		eq(AzerothThreatwardenCharDB.ui.lastPage, "settings")
	end)

	it("keeps its settings in the account's saved data", function()
		eq(button().db, AzerothThreatwardenDB.settings.minimap)
	end)

	it("hides and comes back with account.settings.minimap.hide, also after a /reload", function()
		truthy(Config():Set("account.settings.minimap.hide", true))
		falsy(button():IsShown())
		Mock.Reload()
		eq(#Mock.errors, 0)
		isNil(button(), "a hidden button is not even made")
		Config():Set("account.settings.minimap.hide", false)
		truthy(button():IsShown())
		Mock.Reload()
		truthy(button():IsShown())
	end)

	it("comes back when the settings are reset", function()
		Config():Set("account.settings.minimap.hide", true)
		Config():ResetSettings()
		truthy(button():IsShown())
	end)

	it("keeps its place on the ring across a /reload", function()
		Config():Set("account.settings.minimap.minimapPos", 45)
		Mock.Reload()
		eq(button().db.minimapPos, 45)
	end)

	it("shows the addon's own tooltip with the version, the module state and the clicks", function()
		Mock.RunScript(button(), "OnEnter")
		deepEq(Tip().Lines(), TIP)
		eq(Tip().Owner(), button())
		local content = Mock.ns.Launcher.TooltipLines()
		deepEq(content.tokens, { [2] = "text-2", [4] = "text-2", [5] = "text-2" })
		gameTipsQuiet()
		Mock.RunScript(button(), "OnLeave")
		falsy(Tip().IsShown())
	end)

	it("gives the state line its icon when the state has a kind", function()
		local W = Mock.ns.Window
		for id, kind in pairs({ live = "ok", state = "warn", unavailable = "err", unsupported = "err" }) do
			W.ModuleState = function() return id end
			eq(Mock.ns.Launcher.TooltipLines().tokens[3], kind, id)
		end
		for _, id in ipairs({ "off", "idle" }) do
			W.ModuleState = function() return id end
			isNil(Mock.ns.Launcher.TooltipLines().tokens[3], id)
		end
	end)

	it("opens it on the side of the button where the screen has room", function()
		at(button(), 1800, 950)
		Mock.RunScript(button(), "OnEnter")
		eq((Tip().Frame():GetPoint(1)), "TOP", "a minimap at the top: under the button")
		Mock.RunScript(button(), "OnLeave")
		at(button(), 1800, 100)
		Mock.RunScript(button(), "OnEnter")
		eq((Tip().Frame():GetPoint(1)), "BOTTOM", "a minimap at the bottom: over it")
		truthy(Tip().Frame():IsClampedToScreen())
	end)

	it("hides it when the menu opens, a drag starts or the button goes", function()
		Mock.RunScript(button(), "OnEnter")
		button():Click("RightButton")
		truthy(menu().IsOpen()); falsy(Tip().IsShown())
		menu().Hide()
		for _ = 1, 2 do   -- the second time too, with one hook only
			Mock.RunScript(button(), "OnEnter"); truthy(Tip().IsShown())
			Mock.RunScript(button(), "OnDragStart"); falsy(Tip().IsShown())
			Mock.RunScript(button(), "OnDragStop")
		end
		Mock.RunScript(button(), "OnEnter")
		Config():Set("account.settings.minimap.hide", true)
		Mock.Advance(0.1)
		falsy(Tip().IsShown())
	end)

	it("leaves alone a tooltip of another part of the addon", function()
		Mock.RunScript(button(), "OnEnter")
		local other = CreateFrame("Frame")
		Tip().Show(other, "mine")
		Mock.Advance(0.1)
		Mock.RunScript(button(), "OnLeave")
		eq(Tip().Owner(), other); truthy(Tip().IsShown())
		isNil(Tip().Frame():GetScript("OnUpdate"), "nothing is watched any more")
	end)

	it("shows the version of a packaged build", function()
		C_AddOns.GetAddOnMetadata = function() return "0.1.0" end
		Mock.RunScript(button(), "OnEnter")
		eq(Tip().Lines()[2], "Version 0.1.0")
	end)
end)

describe("the Addon Compartment (TOC functions)", function()
	it("shows or hides the window with a click and opens the menu with the right button", function()
		AzerothThreatwarden_OnAddonCompartmentClick("AzerothThreatwarden", "LeftButton")
		falsy(W():IsShown())
		AzerothThreatwarden_OnAddonCompartmentClick("AzerothThreatwarden")
		truthy(W():IsShown())
		AzerothThreatwarden_OnAddonCompartmentClick("AzerothThreatwarden", "RightButton")
		truthy(menu().IsOpen())
		entry("Settings"):Click()
		truthy(AzerothThreatwarden.SettingsWindow.IsShown())
		eq(W():Tab(), "monitor")
		eq(#Mock.output, 0)
	end)

	it("shows the same tooltip as the minimap on enter, beside the entry, and hides it on leave", function()
		local entry = at(CreateFrame("Button"), 1800, 900)
		AzerothThreatwarden_OnAddonCompartmentEnter("AzerothThreatwarden", entry)
		deepEq(Tip().Lines(), TIP); eq(Tip().Owner(), entry)
		eq((Tip().Frame():GetPoint(1)), "RIGHT", "on its left: the list is at the right of the screen")
		gameTipsQuiet()
		AzerothThreatwarden_OnAddonCompartmentLeave("AzerothThreatwarden", entry)
		falsy(Tip().IsShown())
		at(entry, 100, 900)
		AzerothThreatwarden_OnAddonCompartmentEnter("AzerothThreatwarden", entry)
		eq((Tip().Frame():GetPoint(1)), "LEFT", "on its right at the left of the screen")
	end)

	it("the tooltip goes with the list, closed under the pointer or by a click", function()
		local entry = CreateFrame("Button")
		AzerothThreatwarden_OnAddonCompartmentEnter("AzerothThreatwarden", entry)
		Mock.Advance(0.1); truthy(Tip().IsShown())
		entry:Hide()
		Mock.Advance(0.1); falsy(Tip().IsShown())
		entry:Show()
		AzerothThreatwarden_OnAddonCompartmentEnter("AzerothThreatwarden", entry)
		AzerothThreatwarden_OnAddonCompartmentClick("AzerothThreatwarden", "LeftButton")
		falsy(Tip().IsShown())
	end)

	it("without the entry's frame it is at the pointer, or in the corner when the client does not say where that is", function()
		GetCursorPosition = function() return 1700, 800 end
		AzerothThreatwarden_OnAddonCompartmentEnter("AzerothThreatwarden")
		deepEq(Tip().Lines(), TIP)
		deepEq({ Tip().Frame():GetPoint(1) }, { "TOPRIGHT", UIParent, "BOTTOMLEFT", 1688, 800 })
		AzerothThreatwarden_OnAddonCompartmentLeave("AzerothThreatwarden")
		falsy(Tip().IsShown())
		GetCursorPosition = nil
		AzerothThreatwarden_OnAddonCompartmentEnter("AzerothThreatwarden", "not a frame")
		eq((Tip().Frame():GetPoint(1)), "TOPRIGHT"); truthy(Tip().Frame():IsClampedToScreen())
		AzerothThreatwarden_OnAddonCompartmentLeave()
		falsy(Tip().IsShown())
	end)

	it("needs no GameTooltip", function()
		GameTooltip = nil
		AzerothThreatwarden_OnAddonCompartmentEnter("AzerothThreatwarden")
		truthy(Tip().IsShown())
		AzerothThreatwarden_OnAddonCompartmentLeave()
		falsy(Tip().IsShown())
	end)
end)

describe("an Italian client", function()
	before_boot(function(M) M.player.locale = "itIT" end)

	it("shows the tooltip in Italian", function()
		AzerothThreatwarden_OnAddonCompartmentEnter("AzerothThreatwarden")
		deepEq(Tip().Lines(), { "Azeroth Threatwarden", "Versione di sviluppo", "Monitor della threat: In attesa",
			"Clic sinistro: mostra o nascondi", "Clic destro: menu" })
	end)
end)
