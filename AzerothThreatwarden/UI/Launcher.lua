-- Launcher: the minimap button (LibDataBroker + LibDBIcon, hideable) and the Addon Compartment entry (the three global
-- functions named by the TOC), with the same tooltip, the addon's own (M18.8), and the same clicks (SPEC-03 §4.6). Lua 5.1.
-- Adapted from Azeroth Accord (the Compartment functions of Core/Init.lua), same owner, GPL-3.0 (ADR 0012); the minimap
-- button is Threatwarden's own (Accord has none).
--
-- Left click shows or hides the window, right click opens the addon's own menu (monitor, last report, last replay,
-- settings; UI/Shortcuts.lua, M8.4b): under the minimap button, or at the pointer for the compartment. The button's
-- place and visibility are `account.settings.minimap`, the table handed to LibDBIcon. No game API is named here (ARC-02).
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local Launcher = {}
ns.Launcher, ns.modules.Launcher = Launcher, Launcher

local L, Assets, Compat, Widgets = ns.L, ns.Assets, ns.Compat, ns.Widgets

Launcher.NAME = ADDON_NAME   -- the name of the data object and of the button (LibDBIcon10_AzerothThreatwarden)

-- "Version 0.1.0"; a copy from the repository has no packaged version.
local function versionLine()
	local version = Compat.AddonVersion()
	if not version or version:find("@", 1, true) then return L["TOOLTIP_DEV"] end
	return L["TOOLTIP_VERSION"]:format(version)
end

-- The tooltip of both entries: name, version, module state and what the clicks do.
function Launcher.TooltipLines()
	local Tooltip = Widgets.Tooltip
	local lines = { L["ADDON_TITLE"] }
	Tooltip.Note(lines, versionLine())
	if ns.Window then
		local state = ns.Window.STATES[ns.Window.ModuleState()]
		Tooltip.Add(lines, L["TOOLTIP_STATE"]:format(L[state.labelKey]), Tooltip.KINDS[state.token] and state.token or nil)
	end
	Tooltip.Note(lines, L["TOOLTIP_LEFT"])
	Tooltip.Note(lines, L["TOOLTIP_RIGHT"])
	return lines
end

-- The middle of `frame` as a share of the screen, from its bottom left corner; nil when the client does not say.
local function placeOf(frame)
	local parent = Compat.UIParent()
	local x, y = frame:GetCenter()
	local mine, scale = frame:GetEffectiveScale(), parent:GetEffectiveScale()
	local w, h = parent:GetWidth(), parent:GetHeight()
	if not (x and y and mine and scale and w and h) or scale <= 0 or w <= 0 or h <= 0 then return nil end
	return x * mine / scale / w, y * mine / scale / h
end

local tipOwner   -- the frame our tooltip is on for one of the two entries

local function hideTip()
	if tipOwner and Widgets.Tooltip.Owner() == tipOwner then Widgets.Tooltip.Hide() end
	tipOwner = nil
end

-- The addon's own tooltip on `owner`. It goes with its owner: the compartment's list may close under the pointer, and
-- nothing is hooked on a frame of the game.
local function showTip(owner, anchor)
	local tip = Widgets.Tooltip.Show(owner, Launcher.TooltipLines(), anchor)
	tipOwner = owner
	tip:SetScript("OnUpdate", function(self)
		if tipOwner == owner and Widgets.Tooltip.Owner() == owner and owner:IsVisible() then return end
		self:SetScript("OnUpdate", nil)
		if Widgets.Tooltip.Owner() == owner then hideTip() end
	end)
end

-- The minimap button: the tooltip on the side where the screen has room (the frame is clamped to the screen, so on the
-- other side it would slide over the button).
local hooked
local function enterMinimap(button)
	-- LibDBIcon hides only its own tooltip when a drag starts (another LDB display may call this with its own frame)
	if hooked ~= button and Launcher.icon and Launcher.icon:GetMinimapButton(Launcher.NAME) == button then
		hooked = button
		button:HookScript("OnDragStart", hideTip)
	end
	local _, y = placeOf(button)
	showTip(button, y and y < 0.5 and "TOP" or "BOTTOM")
end

-- `anchor`: the frame the menu hangs from (the minimap button); nil for the compartment.
function Launcher.Click(button, anchor)
	if not ns.Window then return end
	if button == "RightButton" then
		hideTip()   -- the menu takes its place
		ns.Shortcuts.ShowMenu(anchor)
	else
		ns.Window:Toggle()
	end
end

local function minimapSettings()
	return ns.Config and ns.Config:Get("account.settings.minimap")
end

-- Creates the data object and the button once (PLAYER_LOGIN). False when the libraries are not there.
function Launcher:Register()
	local ldb = LibStub("LibDataBroker-1.1", true)
	local dbicon = LibStub("LibDBIcon-1.0", true)
	local db = minimapSettings()
	if not ldb or not dbicon or not db then return false end
	self.object = self.object or ldb:GetDataObjectByName(Launcher.NAME) or ldb:NewDataObject(Launcher.NAME, {
		type = "launcher",
		label = L["ADDON_TITLE"],
		icon = Assets.logos.logo_64.path,
		OnClick = function(frame, button) Launcher.Click(button, frame) end,
		-- no OnTooltipShow: with it LibDBIcon would show a tooltip of the game's look; without, it calls these two
		OnEnter = enterMinimap,
		OnLeave = hideTip,
	})
	if not dbicon:IsRegistered(Launcher.NAME) then dbicon:Register(Launcher.NAME, self.object, db) end
	self.icon = dbicon
	return true
end

-- Applies `account.settings.minimap` to the button (shown or hidden, its place on the ring).
function Launcher:Refresh()
	local db = minimapSettings()
	if self.icon and db then self.icon:Refresh(Launcher.NAME, db) end
end

-- Addon Compartment entry points (globals named in the TOC).
function AzerothThreatwarden_OnAddonCompartmentClick(_, button)
	hideTip()   -- the list closes with the click
	Launcher.Click(button)
end

-- Beside the entry, on the side where the screen has room. Called without the entry's frame (the compartment is not in the
-- API dump), the tooltip is at the pointer, else in the top right corner, where the compartment is.
function AzerothThreatwarden_OnAddonCompartmentEnter(_, entry)
	local parent = Compat.UIParent()
	if type(entry) == "table" and entry.GetCenter and entry.IsVisible then
		local x = placeOf(entry)
		showTip(entry, x and x < 0.5 and "RIGHT" or "LEFT")
		return
	end
	local x, y = Compat.CursorPosition()
	local scale = parent:GetEffectiveScale()
	if x and scale and scale > 0 then
		showTip(parent, { "TOPRIGHT", parent, "BOTTOMLEFT", x / scale - 12, y / scale })
	else
		showTip(parent, { "TOPRIGHT", parent, "TOPRIGHT", -12, -12 })
	end
end

function AzerothThreatwarden_OnAddonCompartmentLeave() hideTip() end

if ns.Bus then
	ns.Bus.On("CONFIG_CHANGED", function(path)
		if type(path) == "string" and path:find("^account%.settings%.minimap%.") then Launcher:Refresh() end
	end)
end
if ns.OnEnable then ns.OnEnable(function() Launcher:Register() end) end
if ns.addon then ns.addon.Launcher = Launcher end
