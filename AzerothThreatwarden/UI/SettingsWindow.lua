-- SettingsWindow: Settings and Info in a window of their own, in proportion to the screen (M11.1c, SPEC-03 §4.10;
-- docs/specs/ui-style.md 3.10; SPEC-09 Q51). Threatwarden's own. Lua 5.1; ordinary unprotected frames.
--
-- One frame, AzerothThreatwardenSettings, with the wide title bar (gear-less: lock and close), and the view of
-- UI/Settings.lua (the page selector *Settings · Info* and the cards, in two columns where there is room). It does not
-- replace the Monitor window, which stays as it is. The title bar's gear button of the Monitor window and of the mob
-- window, /atw settings, /atw about, the minimap menu and /atw view open it.
--
-- Its size is a share of the visible screen (Config.SETTINGS_SHARE, UIParent at the current scale), within
-- Config.SIZES.settings, and it stands in the centre; a size or a place the player gives it by hand is kept per
-- character (`char.ui.settings.size`, `.pos`) and wins; /atw reset takes both away (SettingsWindow.Reset). The lock and
-- the scale are the Monitor window's. Esc closes it. It does not open by itself, after a /reload either.
--
--   SettingsWindow.Open(page)   builds, shows and raises it, on `page` ("settings" | "features" | "about"; nil: the page seen
--                               last; "features" only with the switch `featuretoggles`, else Settings)
--   SettingsWindow.Close() / Toggle() / IsShown()
--   SettingsWindow.View()       the view of UI/Settings.lua, nil until the first opening
--   SettingsWindow.DefaultSize(sw, sh)   the proportional size on a sw x sh screen (window units)
--
-- Bus: emits SETTINGS_WINDOW_SHOWN(shown); listens CONFIG_LOADED, CONFIG_CHANGED and DISPLAY_CHANGED.
-- No game API is named (ARC-02): CreateFrame and Core/Compat.lua.
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local SettingsWindow = {}
ns.SettingsWindow, ns.modules.SettingsWindow = SettingsWindow, SettingsWindow

local L, Widgets, Theme, Assets, Compat = ns.L, ns.Widgets, ns.Theme, ns.Assets, ns.Compat
local Window = ns.Window
local Geometry = Window.Geometry
local type, max, min, floor, abs = type, math.max, math.min, math.floor, math.abs

SettingsWindow.NAME = "AzerothThreatwardenSettings"
SettingsWindow.MARGIN = 20      -- around the view, as around the Reports tab
SettingsWindow.TOP = 10         -- between the title bar and the view
local POS_PATH, SIZE_PATH = "char.ui.settings.pos", "char.ui.settings.size"
local PAGE_PATH = "char.ui.lastPage"

local function config() return ns.Config end
local function get(path) return config() and config():Get(path) end
-- Writes without answering our own CONFIG_CHANGED.
local function save(path, value)
	if not config() then return false end
	SettingsWindow.saving = true
	local ok = config():Set(path, value)
	SettingsWindow.saving = false
	return ok
end
local function emit(event, ...)
	if ns.Bus then ns.Bus.Emit(event, ...) end
end

local scale = 1   -- the scale the saved position is in

---------------------------------------------------------------------------------------------------------------------
-- Geometry
---------------------------------------------------------------------------------------------------------------------
-- The share of a sw x sh screen, between the readable minimum and the maximum, never higher than the screen (the page
-- scrolls; a screen narrower than the minimum width keeps the minimum, so that every text fits).
function SettingsWindow.DefaultSize(sw, sh)
	local share, lim = ns.Config.SETTINGS_SHARE, ns.Config.SIZES.settings
	if not sw or not sh then return lim.minW, lim.minH end
	local w = max(lim.minW, min(lim.maxW, floor(sw * share.w + 0.5)))
	local h = max(lim.minH, min(lim.maxH, floor(sh * share.h + 0.5)))
	return w, min(h, floor(sh))
end

-- The size the window takes now: the saved one, else the proportional one; a saved size larger than the screen is shown
-- smaller without being rewritten.
local function size(f)
	local sw, sh = Geometry.ScreenSize(f)
	local saved = get(SIZE_PATH)
	if not saved then return SettingsWindow.DefaultSize(sw, sh) end
	local w, h = saved.w, saved.h
	if sw then
		w = max(ns.Config.SIZES.settings.minW, min(w, floor(sw)))
		h = min(h, floor(sh))
	end
	return w, h
end

local function layoutView(f)
	local view = f.view
	if not view then return end
	view.width = f:GetWidth() - 2 * SettingsWindow.MARGIN
	view:Layout()
end

local function place(f)
	scale = get("char.ui.scale") or 1
	f:SetScale(scale)
	local lim = ns.Config.SIZES.settings
	if f.SetResizeBounds then f:SetResizeBounds(lim.minW, lim.minH, lim.maxW, lim.maxH) end
	f:SetSize(size(f))
	Geometry.Anchor(f, get(POS_PATH))   -- nil: the centre
	Geometry.KeepOnScreen(f)
	layoutView(f)
end

local function stopMoving(f)
	if not f.moving then return end
	f.moving = false
	f:StopMovingOrSizing()
	local pos = Geometry.CurrentPos(f)
	if pos then save(POS_PATH, pos) end
end

local function stopSizing(f)
	if not f.sizing then return end
	f.sizing = false
	f:StopMovingOrSizing()
	-- the grip clicked and released where it was: the size goes on following the screen
	if abs(f:GetWidth() - (f.sizingW or 0)) < 0.5 and abs(f:GetHeight() - (f.sizingH or 0)) < 0.5 then return end
	local pos = Geometry.CurrentPos(f)
	save(SIZE_PATH, { w = f:GetWidth(), h = f:GetHeight() })
	-- Config brings the size within the limits; a read-only character keeps the size just given
	local saved = get(SIZE_PATH)
	if saved and not (config() and config():IsReadOnly("char")) then f:SetSize(saved.w, saved.h) end
	if pos then save(POS_PATH, pos) end
	layoutView(f)
end

local function refreshLock(f)
	local locked = Window:IsLocked()
	f.title.lock.icon:SetTexCoord(Assets.IconCoords(locked and "lock" or "unlock"))
	f.grip:SetShown(not locked)
end

---------------------------------------------------------------------------------------------------------------------
-- Building
---------------------------------------------------------------------------------------------------------------------
local function build()
	local f = CreateFrame("Frame", SettingsWindow.NAME, Compat.UIParent())
	f:Hide()
	f:SetFrameStrata("HIGH")   -- over the Monitor and the mob window; menus, dialogs and tooltips are higher
	f:SetToplevel(true)
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:SetResizable(true)
	if f.SetDontSavePosition then f:SetDontSavePosition(true) end   -- the place is kept in char.ui, not by the client
	f:EnableMouse(true)

	local skin = CreateFrame("Frame", nil, f)
	skin:SetAllPoints(f)
	skin:SetFrameLevel(f:GetFrameLevel() or 1)
	skin.parts = Theme.Panel(skin, { radius = Window.RADIUS.wide, fill = "bg", border = "border", shadow = true,
		shadowAlpha = 0.6, highlight = true })
	f.skin = skin

	local bar = Widgets.TitleBar(f, { title = L.WINDOW_TITLE, subtitle = L.TAB_SETTINGS, closeLabel = L.WINDOW_CLOSE,
		onClose = function() SettingsWindow.Close() end })
	bar:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
	bar:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
	bar:EnableMouse(true)
	bar:RegisterForDrag("LeftButton")
	bar:SetScript("OnDragStart", function()
		if Window:IsLocked() then return end
		f.moving = true
		f:StartMoving()
	end)
	bar:SetScript("OnDragStop", function() stopMoving(f) end)
	bar.lock = Window.LockButton(bar)
	f.title = bar

	f.body = CreateFrame("Frame", nil, f)
	f.body:SetPoint("TOPLEFT", f, "TOPLEFT", SettingsWindow.MARGIN, -(Widgets.TITLE_HEIGHT + SettingsWindow.TOP))
	f.body:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -SettingsWindow.MARGIN, SettingsWindow.MARGIN)

	Window.Grip(f, stopSizing)
	Widgets.CloseOnEscape(SettingsWindow.NAME)

	f:SetScript("OnSizeChanged", function(self) layoutView(self) end)
	f:SetScript("OnShow", function() emit("SETTINGS_WINDOW_SHOWN", true) end)
	f:SetScript("OnHide", function(self)
		stopMoving(self)
		stopSizing(self)
		-- hidden with the whole interface (Alt+Z, a cinematic) the window is still "shown"
		if not self:IsShown() then emit("SETTINGS_WINDOW_SHOWN", false) end
	end)
	return f
end

function SettingsWindow.Frame()
	if not SettingsWindow.frame then
		local f = build()
		SettingsWindow.frame = f
		place(f)
		refreshLock(f)
	end
	return SettingsWindow.frame
end

function SettingsWindow.View() return SettingsWindow.frame and SettingsWindow.frame.view or nil end

---------------------------------------------------------------------------------------------------------------------
-- Public functions
---------------------------------------------------------------------------------------------------------------------
function SettingsWindow.IsShown() return SettingsWindow.frame ~= nil and SettingsWindow.frame:IsShown() end

function SettingsWindow.Open(page)
	if not ns.Settings then return nil end
	if page ~= nil then
		-- "features" only while the page is there (the switch `featuretoggles`); any other word is Settings
		page = (page == "about" or (page == "features" and ns.Settings.HasPage("features"))) and page or "settings"
		SettingsWindow.page = page      -- shown also when the character's data cannot be written
		save(PAGE_PATH, page)
	end
	local f = SettingsWindow.Frame()
	if not f.view then
		f.view = ns.Settings.Build(f.body, { onPage = function(id)
			SettingsWindow.page = id
			save(PAGE_PATH, id)
		end })
	end
	if not f:IsShown() then f:Show() end
	if f.Raise then f:Raise() end
	f.view.width = f:GetWidth() - 2 * SettingsWindow.MARGIN
	-- a remembered page that is not there (Features with its switch off) opens Settings
	if not f.view:ShowPage(SettingsWindow.page or get(PAGE_PATH) or "settings") then f.view:ShowPage("settings") end
	return f
end

function SettingsWindow.Close()
	if SettingsWindow.IsShown() then SettingsWindow.frame:Hide() end
end

function SettingsWindow.Toggle()
	if SettingsWindow.IsShown() then SettingsWindow.Close() return false end
	SettingsWindow.Open()
	return true
end

-- After /atw reset (UI/Window.lua): the proportional size, in the centre.
function SettingsWindow.Reset()
	if SettingsWindow.frame then place(SettingsWindow.frame) end
end

function SettingsWindow.DebugLines()
	local f, pos, saved = SettingsWindow.frame, get(POS_PATH), get(SIZE_PATH)
	local w, h = 0, 0
	if f then w, h = f:GetWidth(), f:GetHeight() end
	return {
		("created %s, shown %s, page %s"):format(f and "yes" or "no", SettingsWindow.IsShown() and "yes" or "no",
			(f and f.view and f.view.pageId) or "-"),
		("size %d x %d (%s), columns %s, position %s"):format(w, h, saved and "set by hand" or "from the screen",
			(f and f.view and f.view.columns) or "-",
			pos and ("%s %.0f %.0f"):format(pos.point, pos.x, pos.y) or "centre"),
	}
end

---------------------------------------------------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------------------------------------------------
local function onConfigChanged(path)
	local f = SettingsWindow.frame
	if SettingsWindow.saving or type(path) ~= "string" then return end
	if path == "char.ui.scale" then
		-- built or not (the game's own options panel): the saved offsets are in the units of the window, converted so
		-- that the window stays where it is
		local old, new = scale, get("char.ui.scale") or 1
		scale = new
		local pos = get(POS_PATH)
		if pos then
			save(POS_PATH, { point = pos.point, relativePoint = pos.relativePoint, x = pos.x * old / new,
				y = pos.y * old / new })
		end
		if f then place(f) end
	elseif not f then
		return
	elseif path == "char.ui.locked" then
		stopMoving(f)
		stopSizing(f)
		refreshLock(f)
	elseif path == POS_PATH or path == SIZE_PATH then
		place(f)
	end
end

if ns.Bus then
	ns.Bus.On("CONFIG_LOADED", function()
		SettingsWindow.page = nil
		scale = get("char.ui.scale") or 1
		local f = SettingsWindow.frame
		if f then
			place(f)
			refreshLock(f)
		end
	end)
	ns.Bus.On("CONFIG_CHANGED", onConfigChanged)
	ns.Bus.On("DISPLAY_CHANGED", function()
		local f = SettingsWindow.frame
		if f then place(f) end   -- the share of the new screen, or the saved place kept on it
	end)
end

if ns.addon then
	ns.addon.SettingsWindow = SettingsWindow
	ns.addon:AddDebugSection("Settings window", SettingsWindow.DebugLines)
end
