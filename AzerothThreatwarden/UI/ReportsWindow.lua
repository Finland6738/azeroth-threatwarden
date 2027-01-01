-- ReportsWindow: the Reports in a window of their own (M18.11, SPEC-03 §4.11, ADR 0040). Threatwarden's own. Lua 5.1;
-- ordinary unprotected frames, so it opens, moves and closes in combat too. A shell only: the view is UI/Reports.lua.
--
-- One frame, AzerothThreatwardenReports, on the MEDIUM strata (Settings, the dialogs and the export box stay over it),
-- with the wide title bar (gear, lock, close). Opening, closing or moving it never changes the Monitor window. Every way
-- to the reports opens it: the word *Reports* in the Monitor, *Last fight*, the notice after a fight, the minimap menu,
-- /atw reports, and a click on the minimap button with the Monitor turned off. It never opens by itself, after a /reload
-- either. Its place and size are kept per character (`char.ui.reportsPos`, `char.ui.reportsSize`); the first place is beside the
-- Monitor, on the side with more room. The lock and the scale are the Monitor window's; /atw reset puts it back without
-- opening it. Esc closes it (UI/Widgets/Escape.lua).
--
--   ReportsWindow.On()                      the reports are there: the developer's switch and the player's
--   ReportsWindow.Open(page) / Close() / Toggle() / IsShown()   Open answers nil while the reports are off; `page`:
--                                           "recordings" or "analytics", nil: the one it was on
--   ReportsWindow.View()                    the view of UI/Reports.lua, nil until the first opening
--
-- Bus: listens CONFIG_LOADED, CONFIG_CHANGED and DISPLAY_CHANGED. No game API is named (ARC-02): CreateFrame and
-- Core/Compat.lua.
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local ReportsWindow = {}
ns.ReportsWindow, ns.modules.ReportsWindow = ReportsWindow, ReportsWindow

local L, Widgets, Theme, Assets, Compat = ns.L, ns.Widgets, ns.Theme, ns.Assets, ns.Compat
local Window = ns.Window
local Geometry = Window.Geometry
local type, ipairs, max, min, floor, abs = type, ipairs, math.max, math.min, math.floor, math.abs

ReportsWindow.NAME = "AzerothThreatwardenReports"
ReportsWindow.MARGIN = 20      -- around the view
ReportsWindow.TOP = 10         -- between the title bar and the view
ReportsWindow.DEFAULT = { w = 960, h = 640 }
ReportsWindow.GAP = 12         -- beside the Monitor
local POS_PATH, SIZE_PATH = "char.ui.reportsPos", "char.ui.reportsSize"
-- The place of the replay window is converted here with ours: the core is there also when that window is not (ADR 0043).
local SCALED = { POS_PATH, "char.ui.replay.pos" }

local function config() return ns.Config end
local function get(path) return config() and config():Get(path) end
-- Writes without answering our own CONFIG_CHANGED.
local function save(path, value)
	if not config() then return false end
	ReportsWindow.saving = true
	local ok = config():Set(path, value)
	ReportsWindow.saving = false
	return ok
end

local scale = 1   -- the scale the saved positions are in

function ReportsWindow.On()
	local G = ns.ReportGates
	return ns.Features ~= nil and ns.Features.On("reports") and (G == nil or G.On("reports"))
end

---------------------------------------------------------------------------------------------------------------------
-- Geometry
---------------------------------------------------------------------------------------------------------------------
-- The saved size, else the default, never larger than the screen (what is cut to fit is not saved).
local function size(f)
	local lim = ns.Config.SIZES.reports
	local saved = get(SIZE_PATH) or ReportsWindow.DEFAULT
	local w, h = max(lim.minW, saved.w), max(lim.minH, saved.h)
	local sw, sh = Geometry.ScreenSize(f)
	if sw then w, h = min(w, floor(sw)), min(h, floor(sh)) end
	return w, h
end

-- The first place: beside the Monitor, on the side with more room, the tops aligned, as narrow as the room there if that
-- is still wide enough. nil: no Monitor on screen or no room, the centre.
local function beside(f, w, h)
	local monitor = Window.frame
	local sw, sh = Geometry.ScreenSize(f)
	if not sw or not monitor or not monitor:IsShown() then return nil end
	local mw = monitor:GetWidth()
	local left, top = Window.Rect(Geometry.CurrentPos(monitor), mw, monitor:GetHeight(), sw, sh)
	local after, before = sw - left - mw - ReportsWindow.GAP, left - ReportsWindow.GAP
	local room = max(after, before)
	if room < ns.Config.SIZES.reports.minW then return nil end
	w = min(w, floor(room))
	local x = after >= before and left + mw + ReportsWindow.GAP or before - w
	local l, t = Window.Clamp(x, top, w, h, sw, sh)
	return { point = "TOPLEFT", relativePoint = "BOTTOMLEFT", x = l, y = t }, w
end

local function layoutView(f)
	if not f.view then return end
	f.view:Layout(f:GetWidth() - 2 * ReportsWindow.MARGIN,
		f:GetHeight() - Widgets.TITLE_HEIGHT - ReportsWindow.TOP - ReportsWindow.MARGIN)
end

local function place(f)
	scale = get("char.ui.scale") or 1
	f:SetScale(scale)
	local lim = ns.Config.SIZES.reports
	if f.SetResizeBounds then f:SetResizeBounds(lim.minW, lim.minH, lim.maxW, lim.maxH) end
	local w, h = size(f)
	local pos = get(POS_PATH)
	if not pos then
		local first, narrow = beside(f, w, h)
		if first then pos, w = first, narrow end
	end
	f.placing = true   -- laid out once, below
	f:SetSize(w, h)
	Geometry.Anchor(f, pos)
	Geometry.KeepOnScreen(f)
	f.placing = false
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
	-- the grip clicked and released where it was: nothing to keep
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
	local f = CreateFrame("Frame", ReportsWindow.NAME, Compat.UIParent())
	f:Hide()
	f:SetFrameStrata("MEDIUM")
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

	local bar = Widgets.TitleBar(f, { title = L.WINDOW_TITLE, subtitle = L.TAB_REPORTS, closeLabel = L.WINDOW_CLOSE,
		onClose = function() ReportsWindow.Close() end })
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
	bar.gear = Window.GearButton(bar)
	f.title = bar

	f.body = CreateFrame("Frame", nil, f)
	f.body:SetPoint("TOPLEFT", f, "TOPLEFT", ReportsWindow.MARGIN, -(Widgets.TITLE_HEIGHT + ReportsWindow.TOP))
	f.body:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -ReportsWindow.MARGIN, ReportsWindow.MARGIN)

	Window.Grip(f, stopSizing)
	Widgets.CloseOnEscape(f)

	f:SetScript("OnSizeChanged", function(self) if not self.placing then layoutView(self) end end)
	f:SetScript("OnShow", function(self) if self.view then self.view:Refresh() end end)
	f:SetScript("OnHide", function(self)
		stopMoving(self)
		stopSizing(self)
	end)
	return f
end

function ReportsWindow.Frame()
	if not ReportsWindow.frame then
		local f = build()
		ReportsWindow.frame = f
		place(f)
		refreshLock(f)
	end
	return ReportsWindow.frame
end

function ReportsWindow.View() return ReportsWindow.frame and ReportsWindow.frame.view or nil end

---------------------------------------------------------------------------------------------------------------------
-- Public functions
---------------------------------------------------------------------------------------------------------------------
function ReportsWindow.IsShown() return ReportsWindow.frame ~= nil and ReportsWindow.frame:IsShown() end

function ReportsWindow.Open(page)
	if not ReportsWindow.On() or not ns.ReportsDoor.Load() then return nil end
	if page then ns.Reports.ShowPage(page) end
	local f = ReportsWindow.Frame()
	if not f.view then
		f.view = ns.Reports.Build(f.body)
		layoutView(f)
	end
	if f:IsShown() then
		f.view:Refresh()
	else
		place(f)   -- with no place of its own yet, beside the Monitor where that is now
		f:Show()   -- draws the view
	end
	if f.Raise then f:Raise() end
	Widgets.EscapeFront(f)
	return f
end

function ReportsWindow.Close()
	if ReportsWindow.IsShown() then ReportsWindow.frame:Hide() end
end

function ReportsWindow.Toggle()
	if ReportsWindow.IsShown() then ReportsWindow.Close() return false end
	return ReportsWindow.Open() ~= nil
end

-- After /atw reset (UI/Window.lua): the default size, beside the Monitor; it is not opened.
function ReportsWindow.Reset()
	if ReportsWindow.frame then place(ReportsWindow.frame) end
end

function ReportsWindow.DebugLines()
	local f, pos, saved = ReportsWindow.frame, get(POS_PATH), get(SIZE_PATH)
	local w, h = 0, 0
	if f then w, h = f:GetWidth(), f:GetHeight() end
	return {
		("created %s, shown %s"):format(f and "yes" or "no", ReportsWindow.IsShown() and "yes" or "no"),
		("size %d x %d (%s), position %s"):format(w, h, saved and "set by hand" or "default",
			pos and ("%s %.0f %.0f"):format(pos.point, pos.x, pos.y) or "beside the monitor"),
	}
end

---------------------------------------------------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------------------------------------------------
local function onConfigChanged(path)
	local f = ReportsWindow.frame
	if ReportsWindow.saving or type(path) ~= "string" then return end
	if path == "char.ui.scale" then
		-- built or not: the saved offsets are in the units of the window, converted so that the window stays where it is
		local old, new = scale, get("char.ui.scale") or 1
		scale = new
		for _, at in ipairs(SCALED) do
			local pos = get(at)
			if pos then
				save(at, { point = pos.point, relativePoint = pos.relativePoint, x = pos.x * old / new, y = pos.y * old / new })
			end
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
		scale = get("char.ui.scale") or 1
		local f = ReportsWindow.frame
		if f then
			place(f)
			refreshLock(f)
		end
	end)
	ns.Bus.On("CONFIG_CHANGED", onConfigChanged)
	ns.Bus.On("DISPLAY_CHANGED", function()
		local f = ReportsWindow.frame
		if f then place(f) end
	end)
end
-- the player turned the reports off (M23.4b): the window goes; it does not come back by itself
if ns.ReportGates then
	ns.ReportGates.Watch(function(changes)
		if changes.reports and not ReportsWindow.On() then ReportsWindow.Close() end
	end)
end

if ns.addon then
	ns.addon.ReportsWindow = ReportsWindow
	ns.addon:AddDebugSection("Reports window", ReportsWindow.DebugLines)
end
