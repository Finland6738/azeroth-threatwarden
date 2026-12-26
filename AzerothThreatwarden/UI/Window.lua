-- Window: the Monitor window of the addon (SPEC-03 §4, ui-style 3.1). One frame, AzerothThreatwardenWindow, with two
-- layouts that remember their own size: compact (the Monitor tab, over the game) and wide (Reports). Title bar with the
-- logo, the module state, the gear (Settings, in the window of UI/SettingsWindow.lua since M11.1c), the lock and the
-- close button; tabs; moved by the title bar, resized from the grip in the corner, scaled, locked; position, size,
-- scale, lock, tab and visibility per character in `char.ui`; Esc closes it. Lua 5.1.
-- With *Auto height* on (`char.ui.autoHeight`, M8.4b, SPEC-03 §4.7) the compact window is as high as the rows of the
-- monitor ask (UI/ThreatList.lua calls :FitMonitor), its top-left corner kept where the player put it ("home") unless
-- the screen's edge pushes it up; it grows at once and shrinks SHRINK_DELAY seconds later, or at once out of combat and
-- out of the demo. A resize from the grip turns it off and keeps the size given.
-- The compact title bar has a *Mobs* button (M11.1b, SPEC-07 §2.10, only with the `multitarget` switch and
-- `mobs.enabled`): with the mob window on (UI/MobWindow.lua) it shows and hides that window, else it opens and closes
-- the Dungeon Focus list in the Monitor tab, as the pull bar does. Window.Geometry, Window.LockButton,
-- Window.GearButton and Window.Grip are shared with the mob window and the Settings window.
-- In a title bar too narrow, the title gives way first, then the logo, and only then the word of the module state.
-- Adapted from Azeroth Accord (UI/Window.lua and the tab handling of UI/Shell.lua), same owner, GPL-3.0 (ADR 0012).
-- Changes: two layouts with the top-left corner kept still between them; the position is checked against the screen
-- with plain arithmetic (Window.Rect, Window.Clamp); the lock and the module state are Threatwarden's own.
--
-- Nothing here is protected: ordinary frames, no secure template, no Blizzard frame touched, so showing, hiding, moving
-- and resizing work in combat too. No game API is named (ARC-02): CreateFrame and Core/Compat.lua.
--
-- When it shows itself (SPEC-03 §5.1, §7.2, `account.settings.monitor.show`, only while the `monitor` switch is on):
-- "auto" opens it at a fight's start and on joining a group, and closes it after a fight outside a group; "combat" (*In
-- combat only*, `zeroclutter` switch; off, it counts as "auto") opens it at a fight's start and closes it after the
-- fight, also in a group, only when the rule opened it, and not at login; "always" opens it at login; "manual" leaves it
-- as the player left it. The delay before closing is `monitor.hideDelay` (AUTO_CLOSE with the switch off). Showing or
-- hiding by itself never writes `char.ui.shown` or the tab, which stay the player's choice. While the Settings window is
-- open it does not close by itself.
--
-- Zero-clutter (SPEC-03 §7.3, §7.5; Data/Clutter.lua decides): in the minimal combat view the tabs are out and the
-- monitor page starts under the title bar; the `eye` button of the compact title bar, there only while a part is out,
-- brings every part back until the end of the fight and its tooltip says which and why. With the switch off Clutter
-- answers "shown" for everything and the button is never made.
--
-- The player's switch *Threat Monitor window* (settings.features.monitor, the Features page, M23.4, SPEC-03 §8.5) is the window,
-- not the reading of the threat (the developer's `monitor` switch is that): off, the Monitor tab is not there, no rule shows
-- the window by itself, the window left open on the Monitor tab goes to Reports (or closes) and nothing saved is touched.
-- `/atw`, the minimap button and the Compartment open the window on Reports, or the Settings on the Features page when the
-- reports are off too: a click never does nothing. Recording, the Coach on the plates, the sound of the alerts and the mob
-- window go on. Window.MonitorWanted() says it; it is asked at CONFIG_LOADED and when the setting changes, never at a
-- tick.
--
-- Bus: emits WINDOW_SHOWN(shown) and TAB_CHANGED(tabId); listens CONFIG_LOADED, CONFIG_CHANGED, DISPLAY_CHANGED,
-- COMBAT_STARTED, COMBAT_ENDED, GROUP_CHANGED, CAPABILITY_CHANGED, THREAT_MODE_CHANGED, TARGET_CHANGED and DEMO_CHANGED
-- (the pill), ALERT_RAISED (the effect on the border) and CLUTTER_CHANGED (the parts of zero-clutter).
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local Window = {}
ns.Window, ns.modules.Window = Window, Window

local L, Widgets, Theme, Assets, Compat = ns.L, ns.Widgets, ns.Theme, ns.Assets, ns.Compat
local type, ipairs, max, min, abs = type, ipairs, math.max, math.min, math.abs

Window.NAME = "AzerothThreatwardenWindow"
Window.DEFAULT_SIZE = { compact = { w = 300, h = 220 }, wide = { w = 560, h = 520 } }
Window.RADIUS = { compact = 8, wide = 12 }
Window.GRIP = 14
Window.PAGE_MARGIN = 20   -- around the Reports tab
Window.AUTO_CLOSE = 10    -- seconds after a fight before the window closes itself, with the `zeroclutter` switch off
Window.EFFECT_HOLD = 1.5  -- seconds the border keeps the colour of an alert (SPEC-04 §3.2)
Window.SHRINK_DELAY = 2   -- seconds in combat before an auto-height window gets lower (SPEC-09 Q34)
local AUTO_PATH, ROWS_PATH = "char.ui.autoHeight", "char.ui.maxRows"
local SHOW_PATH = "account.settings.monitor.show"
local DELAY_PATH = "account.settings.monitor.hideDelay"
local scale = 1   -- the scale the saved position is in

-- The tabs, in order. `feature`: shown only while that switch of Core/Features.lua is on (ADR 0014).
Window.TABS = {
	{ id = "monitor", labelKey = "TAB_MONITOR", layout = "compact" },
	{ id = "reports", labelKey = "TAB_REPORTS", layout = "wide", feature = "reports" },   -- M4
}
local tabById = {}
for _, t in ipairs(Window.TABS) do tabById[t.id] = t end

local note = Widgets.Tooltip.Note   -- a secondary line of a tooltip

-- The module state of the title bar (SPEC-03 §4.3): always an icon and a word, never a colour alone.
Window.STATES = {
	off         = { labelKey = "MODULE_OFF",         tipKey = "MODULE_TIP_OFF",         icon = "minus", token = "text-3" },
	idle        = { labelKey = "MODULE_IDLE",        tipKey = "MODULE_TIP_IDLE",        icon = "clock", token = "text-3" },
	live        = { labelKey = "MODULE_LIVE",        tipKey = "MODULE_TIP_LIVE",        icon = "check", token = "ok" },
	state       = { labelKey = "MODULE_STATE",       tipKey = "MODULE_TIP_STATE",       icon = "warn",  token = "warn" },
	unavailable = { labelKey = "MODULE_UNAVAILABLE", tipKey = "MODULE_TIP_UNAVAILABLE", icon = "cross", token = "err" },
	unsupported = { labelKey = "MODULE_UNSUPPORTED", tipKey = "MODULE_TIP_UNSUPPORTED", icon = "warn",  token = "err" },
	demo        = { labelKey = "MODULE_DEMO",        tipKey = "MODULE_TIP_DEMO",        icon = "predict", token = "warn" },
}

local function config() return ns.Config end
local function get(path) return config() and config():Get(path) end
local function set(path, value)
	if not config() then return false, "not loaded" end
	return config():Set(path, value)
end
local function emit(event, ...)
	if ns.Bus then ns.Bus.Emit(event, ...) end
end
local function featureOn(name) return ns.Features ~= nil and ns.Features.On(name) end

-- The player's choice of the Monitor window, kept (true until it is read). With `featuretoggles` off it does not count.
local playerMonitor = true
function Window.MonitorWanted() return playerMonitor end
local function readMonitor()
	local FT = ns.FeatureToggles
	if not FT then return false end
	local want = not FT.Active() or FT.Wanted("monitor")
	if want == playerMonitor then return false end
	playerMonitor = want
	return true
end

-- Does the player want the Reports tab (and it is in this version)? The other place the window can go to (M23.4b,
-- Data/ReportGates.lua).
local function reportsOn()
	local G = ns.ReportGates
	return featureOn("reports") and (G == nil or G.On("reports"))
end
-- What the tabs were last made with.
local applied = { monitor = true, reports = true }
local function demoOn() return ns.Demo ~= nil and ns.Demo.IsActive() end
local function inCombat() return ns.addon ~= nil and ns.addon.inCombat == true end
local function inGroup() return Compat.Group.InGroup() == true end
-- Does zero-clutter leave this part of the compact view in place (SPEC-03 §7)? True with the switch off.
local function partShown(part) return ns.Clutter == nil or ns.Clutter.Shown(part) end
local function tabsHeight(f) return f.tabsOut and 0 or Widgets.TAB_HEIGHT_COMPACT end

---------------------------------------------------------------------------------------------------------------------
-- Module state
---------------------------------------------------------------------------------------------------------------------
local function hidden(capability)
	local state = Compat.Capability(capability)
	return state == Compat.MISSING or state == Compat.RESTRICTED
end

-- "off", "demo", "idle", "live", "state", "unavailable" or "unsupported".
function Window.ModuleState()
	if ns.addon and ns.addon.isForever == false then return "unsupported" end
	if not featureOn("monitor") then return "off" end
	if demoOn() then return "demo" end
	if not (ns.addon and ns.addon.inCombat) then return "idle" end
	local Tracker, Scanner = ns.TargetTracker, ns.ThreatScanner
	if Tracker and Tracker.enabled and not Tracker.mobKey then return "idle" end
	-- the mode of the last scan says it, once a scan has answered something about somebody
	if Scanner and Scanner.active then
		local mode, reason = Scanner.mode, Scanner.modeReason
		if mode == "values" then return "live" end
		if mode == "state" then return "state" end
		if reason and reason ~= "nil" then return "unavailable" end
	end
	if hidden("threatValues") then
		if hidden("threatState") then return "unavailable" end
		return "state"
	end
	if Compat.Capability("threatValues") == Compat.AVAILABLE then return "live" end
	return "idle"
end

-- The lines of the pill's tooltip: the word and the reason; in the minimal combat view also the data quality of the
-- footer, which is out of sight (SPEC-03 §7.3).
function Window.ModuleTip()
	local def = Window.STATES[Window.ModuleState()]
	local lines = { L[def.labelKey], L[def.tipKey] }
	local view = ns.ThreatList and ns.ThreatList.view
	if view and ns.Clutter and ns.Clutter.Minimal() then
		local quality = view.quality.shownText
		if quality and quality ~= "" then note(lines, quality) end
	end
	return lines
end

---------------------------------------------------------------------------------------------------------------------
-- The tooltip of the `eye` button (SPEC-03 §7.5): what is out and why
---------------------------------------------------------------------------------------------------------------------
local REACH_WHY = {
	["no-guid"] = "FOCUS_REASON_NO_GUID", ["no-compare"] = "FOCUS_REASON_NO_COMPARE", secret = "FOCUS_REASON_SECRET",
	["nameplates-off"] = "FOCUS_REASON_NAMEPLATES", ["no-answer"] = "FOCUS_REASON_NO_ANSWER",
}

-- One line per part out (the three of the minimal view share one), nil when nothing is. A strip that does not exist is
-- not said to be out.
function Window.ClutterTip()
	local Clutter = ns.Clutter
	if not Clutter or not Clutter.Enabled() then return nil end
	local lines = { L.CLUTTER_TIP_TITLE }
	local minimal, footer = false, false
	for _, h in ipairs(Clutter.Hidden()) do
		if h.reason == "minimal" then
			if not minimal then
				minimal = #lines + 1
				lines[minimal] = ""
			end
			if h.part == "footer" then footer = true end
		elseif h.reason == "solo" then
			lines[#lines + 1] = L.CLUTTER_TIP_SOLO
		elseif h.reason == "reach" then
			lines[#lines + 1] = L.CLUTTER_TIP_REACH
			if REACH_WHY[h.reachReason or ""] then lines[#lines + 1] = L[REACH_WHY[h.reachReason]] end
		elseif h.reason == "raid-role" then
			lines[#lines + 1] = L.CLUTTER_TIP_RAID_ROLE:format(L["ROLE_" .. h.role], L.CAT_DETECTED)
		elseif h.reason == "quiet" and ns.CoachStrip and ns.CoachStrip.Present() then
			lines[#lines + 1] = L.CLUTTER_TIP_STRIP
		end
		if h.part == "focus" and ns.MobWindow and ns.MobWindow.Concealed() then
			lines[#lines + 1] = L.CLUTTER_TIP_MOBS
		end
	end
	if minimal then lines[minimal] = L[footer and "CLUTTER_TIP_MINIMAL" or "CLUTTER_TIP_MINIMAL_NO_FOOTER"] end
	if #lines == 1 then return nil end
	note(lines, L.CLUTTER_TIP_CLICK)
	note(lines, L.CLUTTER_TIP_SETTINGS)
	return lines
end

---------------------------------------------------------------------------------------------------------------------
-- Geometry: positions are { point, relativePoint, x, y } in the units of the window (before its scale)
---------------------------------------------------------------------------------------------------------------------
local function fractionX(point)
	if point:find("LEFT", 1, true) then return 0 end
	if point:find("RIGHT", 1, true) then return 1 end
	return 0.5
end
local function fractionY(point)   -- from the bottom of the screen
	if point:find("TOP", 1, true) then return 1 end
	if point:find("BOTTOM", 1, true) then return 0 end
	return 0.5
end

-- left, top (from the bottom left of the screen) of a w x h window at `pos` (nil: the centre) on a sw x sh screen.
function Window.Rect(pos, w, h, sw, sh)
	local point, rel, x, y = "CENTER", "CENTER", 0, 0
	if pos then point, rel, x, y = pos.point, pos.relativePoint, pos.x, pos.y end
	local left = fractionX(rel) * sw + x - fractionX(point) * w
	local top = fractionY(rel) * sh + y + (1 - fractionY(point)) * h
	return left, top
end

-- left, top brought inside the screen; a window larger than the screen keeps its top-left corner visible.
function Window.Clamp(left, top, w, h, sw, sh)
	left = max(0, min(left, sw - w))
	top = min(sh, max(top, h))
	return left, top
end

-- The size of the screen in the units of the window, nil when the client cannot say.
local function screenSize(f)
	local parent = Compat.UIParent()
	if not parent then return nil end
	local w, h, scale = parent:GetWidth(), parent:GetHeight(), f:GetScale()
	if not w or not h or w <= 0 or h <= 0 then return nil end
	if not scale or scale <= 0 then scale = 1 end
	return w / scale, h / scale
end

local function currentPos(f)
	local point, _, rel, x, y = f:GetPoint(1)
	if type(point) ~= "string" or type(x) ~= "number" or type(y) ~= "number" then return nil end
	return { point = point, relativePoint = type(rel) == "string" and rel or point, x = x, y = y }
end

local function anchor(f, pos)
	local parent = Compat.UIParent()
	f:ClearAllPoints()
	if pos then f:SetPoint(pos.point, parent, pos.relativePoint, pos.x, pos.y)
	else f:SetPoint("CENTER", parent, "CENTER", 0, 0) end
end

-- Writes without answering our own CONFIG_CHANGED.
local function save(path, value)
	Window.saving = true
	local ok, why = set(path, value)
	Window.saving = false
	return ok, why
end

-- Anchors the window by its top-left corner when it is not entirely on the screen. Returns true when it moved.
local function keepOnScreen(f)
	local sw, sh = screenSize(f)
	if not sw then return false end
	local w, h = f:GetWidth(), f:GetHeight()
	local left, top = Window.Rect(currentPos(f), w, h, sw, sh)
	local l, t = Window.Clamp(left, top, w, h, sw, sh)
	if abs(l - left) < 0.5 and abs(t - top) < 0.5 then return false end
	anchor(f, { point = "TOPLEFT", relativePoint = "BOTTOMLEFT", x = l, y = t })
	return true
end

-- The size of a layout: the saved one, else the default (Config keeps a saved one within the limits).
function Window.Size(layout)
	local saved = get("char.ui.size." .. layout)
	local size = saved or Window.DEFAULT_SIZE[layout]
	return size.w, size.h
end

-- Forgets the height the rows asked for: the next request applies at once (a new size, place or setting, a hidden
-- window).
local function forgetHeight(f)
	f.autoH, f.shrinkTo = nil, nil
	f.shrinkToken = (f.shrinkToken or 0) + 1
end

local function applySize(f)
	local layout = f.layout
	local lim = ns.Config.SIZES[layout]
	forgetHeight(f)
	if f.SetResizeBounds then f:SetResizeBounds(lim.minW, lim.minH, lim.maxW, lim.maxH) end
	f:SetSize(Window.Size(layout))
end

---------------------------------------------------------------------------------------------------------------------
-- Auto height (M8.4b, SPEC-03 §4.7)
---------------------------------------------------------------------------------------------------------------------
-- On unless the player turned it off; on read-only data a turn by the grip lasts for the session.
function Window:AutoHeight()
	if self.autoOverride ~= nil then return self.autoOverride end
	return get(AUTO_PATH) ~= false
end

-- The most rows the list may take while the height follows them, nil while it does not (the setting off, a resize in
-- progress, another tab).
function Window:AutoRows()
	local f = self.frame
	if not f or f.tab ~= "monitor" or f.sizing or not self:AutoHeight() then return nil end
	return get(ROWS_PATH) or ns.Config.WINDOW_DEFAULTS.maxRows
end

-- The player's top-left corner, from where the window is now.
local function rememberHome(f)
	local sw, sh = screenSize(f)
	if not sw then f.homeLeft, f.homeTop = nil, nil return end
	f.homeLeft, f.homeTop = Window.Rect(currentPos(f), f:GetWidth(), f:GetHeight(), sw, sh)
end

-- The new height, the top-left corner at home and the window on the screen.
local function applyHeight(f, h)
	f.autoH = h
	if abs(f:GetHeight() - h) < 0.5 then return end
	local sw, sh = screenSize(f)
	if not sw or not f.homeTop then f:SetHeight(h) return end
	local left, top = Window.Clamp(f.homeLeft, f.homeTop, f:GetWidth(), h, sw, sh)
	f:SetHeight(h)
	anchor(f, { point = "TOPLEFT", relativePoint = "BOTTOMLEFT", x = left, y = top })
end

local function redrawMonitor(f)
	local view = f.pages.monitor.view
	if view and f.tab == "monitor" then view:Redraw() end
end

-- A lower height wanted during a fight: applied SHRINK_DELAY seconds later, as the highest asked meanwhile, so that a
-- unit that leaves and comes back does not make the window bounce. A request for the height in force cancels it. The
-- frame says whether it still follows its rows (f.follows) and draws itself again (f.redraw), which asks again.
local function shrinkLater(f, h)
	if f.shrinkTo then
		f.shrinkTo = max(f.shrinkTo, h)
		return
	end
	f.shrinkTo = h
	f.shrinkToken = (f.shrinkToken or 0) + 1
	local mine = f.shrinkToken
	Compat.After(Window.SHRINK_DELAY, function()
		if mine ~= f.shrinkToken or not f.shrinkTo then return end
		local to = f.shrinkTo
		f.shrinkTo = nil
		if f.sizing or f.moving or not f:IsShown() or not f.follows() then return end
		applyHeight(f, to)
		f.redraw()       -- asks again: lower still, it waits again
	end)
end

-- A height the rows ask for: at once when it grows, and out of combat and out of the demo; else later. Returns the
-- height the frame has now.
local function fitHeight(f, h)
	local current = f.autoH
	if not current or h >= current - 0.5 or not (inCombat() or demoOn()) then
		f.shrinkTo = nil
		if not current or abs(h - current) >= 0.5 then applyHeight(f, h) end
	else
		shrinkLater(f, h)
	end
	return f.autoH
end

-- The Monitor view asks for `content` points of height. Returns the height the view has now (more than asked while a
-- shrink waits), or nil when the window does not follow the rows.
function Window:FitMonitor(content)
	local f = self.frame
	if not f or f.tab ~= "monitor" or self.selecting or self.placing or f.sizing or f.moving
		or not self:AutoHeight() then
		return nil
	end
	local chrome = Widgets.TITLE_HEIGHT_COMPACT + tabsHeight(f) + ns.ThreatList.PAD_TOP + ns.ThreatList.PAD_BOTTOM
	local lim = ns.Config.SIZES.compact
	local h = max(lim.minH, min(lim.maxH, content + chrome))
	return fitHeight(f, h) - chrome
end

-- The monitor view given the size of the window.
local function layoutMonitor(f)
	local view = f.pages.monitor.view
	if view and f.layout == "compact" and featureOn("monitor") then
		view:Layout(f:GetWidth(), f:GetHeight() - Widgets.TITLE_HEIGHT_COMPACT - tabsHeight(f))
	end
end

---------------------------------------------------------------------------------------------------------------------
-- Building
---------------------------------------------------------------------------------------------------------------------
local function icon(parent, name, size, token)
	local tex = parent:CreateTexture(nil, "OVERLAY")
	tex:SetTexture(Assets.textures.icons.path)
	tex:SetTexCoord(Assets.IconCoords(name))
	tex:SetSize(size, size)
	Theme.Tint(tex, token)
	return tex
end

-- The pill of the module state: icon and word. `filled` (compact bar) adds a soft background.
local function stateChip(parent, filled)
	local chip = CreateFrame("Frame", nil, parent)
	chip:SetHeight(filled and 18 or 14)
	if filled then
		chip.fill = Theme.Slice(chip, "rr_fill_8", "text-3", "BACKGROUND", 0.16)
		chip.fill:SetAllPoints(chip)
	end
	chip.pad = filled and 5 or 0
	chip.icon = icon(chip, "minus", 10, "text-3")
	chip.icon:SetPoint("LEFT", chip, "LEFT", chip.pad, 0)
	chip.label = Theme.NewText(chip, filled and "Th" or "MonoSmall", "text-3")
	chip.label:SetPoint("LEFT", chip.icon, "RIGHT", 4, 0)
	-- the icon alone until the first state gives the word: the title bar may be laid out before it (place())
	chip.shortWidth = chip.pad * 2 + 10
	chip.fullWidth = chip.pad * 2 + 14
	function chip:SetModuleState(id)
		local def = Window.STATES[id]
		self.state = id
		-- during the effect of an alert without a message in the window, the icon is the alert's state (SPEC-04 §3.2)
		local alert = self.alert and Theme.State(self.alert)
		self.icon:SetTexCoord(Assets.IconCoords(alert and alert.icon or def.icon))
		Theme.Tint(self.icon, alert and alert.token or def.token)
		Theme.Text(self.label, def.token)
		if self.fill then Theme.Tint(self.fill, def.token, 0.16) end
		self.label:SetText(L[def.labelKey])
		local word = self.label:GetStringWidth()
		if type(word) ~= "number" or word ~= word or word < 0 then word = 0 end
		self.fullWidth = self.pad * 2 + 14 + word
		self:SetShort(self.short)
	end
	-- `short`: the icon alone, the word in the tooltip (a title bar with no room left)
	function chip:SetShort(short)
		self.short = short == true
		self.label:SetShown(not self.short)
		self:SetWidth(self.short and self.shortWidth or self.fullWidth)
	end
	function chip:SetAlert(id)
		self.alert = id
		if self.state then self:SetModuleState(self.state) end
	end
	chip:EnableMouse(true)
	Widgets.Tooltip.Attach(chip, function() return Window.ModuleTip() end, "BOTTOM")
	return chip
end

-- A square button of a title bar with the icon `name`, left of `beside`.
local function titleButton(bar, name, beside)
	local size = bar.compact and 18 or 28
	local b = CreateFrame("Button", nil, bar)
	b:SetSize(size, size)
	b:SetPoint("RIGHT", beside, "LEFT", bar.compact and -4 or -6, 0)
	b.bg = Theme.Slice(b, "rr_fill_8", "surface-3", "BACKGROUND", 0)
	b.bg:SetAllPoints(b)
	b.icon = icon(b, name, bar.compact and 12 or 16, "text-2")
	b.icon:SetPoint("CENTER")
	b:SetScript("OnEnter", function(self) Theme.Tint(self.bg, "surface-3", 1) end)
	b:SetScript("OnLeave", function(self) Theme.Tint(self.bg, "surface-3", 0) end)
	return b
end

-- The gear of a title bar, left of the lock (`bar.lock`): opens the Settings window, or closes it (M11.1c).
local function gearButton(bar)
	local b = titleButton(bar, "gear", bar.lock)
	b:SetScript("OnClick", function()
		Widgets.Tooltip.Hide()
		if ns.SettingsWindow then ns.SettingsWindow.Toggle() end
	end)
	Widgets.Tooltip.Attach(b, function()
		local open = ns.SettingsWindow ~= nil and ns.SettingsWindow.IsShown()
		return L[open and "WINDOW_SETTINGS_CLOSE" or "WINDOW_SETTINGS_OPEN"]
	end, "BOTTOM")
	return b
end

local function lockButton(bar)
	local size = bar.compact and 18 or 28
	local b = CreateFrame("Button", nil, bar)
	b:SetSize(size, size)
	b:SetPoint("RIGHT", bar.close, "LEFT", bar.compact and -4 or -6, 0)
	b.bg = Theme.Slice(b, "rr_fill_8", "surface-3", "BACKGROUND", 0)
	b.bg:SetAllPoints(b)
	b.icon = icon(b, "unlock", bar.compact and 12 or 16, "text-2")
	b.icon:SetPoint("CENTER")
	b:SetScript("OnEnter", function(self) Theme.Tint(self.bg, "surface-3", 1) end)
	b:SetScript("OnLeave", function(self) Theme.Tint(self.bg, "surface-3", 0) end)
	b:SetScript("OnClick", function() Window:SetLocked(not Window:IsLocked()) end)
	Widgets.Tooltip.Attach(b, function() return L[Window:IsLocked() and "WINDOW_UNLOCK" or "WINDOW_LOCK"] end, "BOTTOM")
	return b
end

-- The `eye` button of the compact title bar (SPEC-03 §7.5): made the first time a part is out.
local function eyeButton(bar)
	local b = CreateFrame("Button", nil, bar)
	b:SetSize(18, 18)
	b:SetPoint("RIGHT", bar.gear, "LEFT", -4, 0)   -- anchorTitle moves it beside *Mobs*
	b.bg = Theme.Slice(b, "rr_fill_8", "surface-3", "BACKGROUND", 0)
	b.bg:SetAllPoints(b)
	b.icon = icon(b, "eye", 16, "text-2")
	b.icon:SetPoint("CENTER")
	b:SetScript("OnEnter", function(self)
		Theme.Tint(self.bg, "surface-3", 1)
		Theme.Tint(self.icon, "text-1")
	end)
	b:SetScript("OnLeave", function(self)
		Theme.Tint(self.bg, "surface-3", 0)
		Theme.Tint(self.icon, "text-2")
	end)
	b:SetScript("OnClick", function()
		Widgets.Tooltip.Hide()
		ns.Clutter.Reveal()
	end)
	Widgets.Tooltip.Attach(b, function() return Window.ClutterTip() end, "BOTTOM")
	return b
end

---------------------------------------------------------------------------------------------------------------------
-- The *Mobs* button of the compact title bar (M11.1b, SPEC-07 §2.10)
---------------------------------------------------------------------------------------------------------------------
local function separateMobs() return ns.MobWindow ~= nil and ns.MobWindow.Separate() end

-- nil: no button (the Dungeon Focus does not exist). Else "on" (its list is on screen: the mob window, or the list in
-- the Monitor tab), "off" (a click shows it) or "idle" (the list has nothing to show here now).
function Window.MobsState()
	local FocusList = ns.FocusList
	if not featureOn("monitor") or not playerMonitor or not FocusList or not FocusList.Available() then return nil end
	if separateMobs() then return ns.MobWindow.IsShown() and "on" or "off" end
	if FocusList.IsOpen() then return "on" end
	return FocusList.Present() and "off" or "idle"
end

function Window.MobsTip()
	local state = Window.MobsState()
	if not state then return nil end
	local lines = { L.MOBS_BUTTON_TITLE }
	if separateMobs() then
		note(lines, L[state == "on" and "MOBS_BUTTON_HIDE" or "MOBS_BUTTON_SHOW"])
		return lines
	end
	if state == "on" then note(lines, L.FOCUS_BAR_CLOSE)
	elseif state == "off" then note(lines, L.FOCUS_BAR_OPEN)
	else lines[#lines + 1] = L.CMD_FOCUS_NONE end
	note(lines, L.MOBS_BUTTON_HINT)
	return lines
end

function Window:ClickMobs()
	Widgets.Tooltip.Hide()
	if not Window.MobsState() then return end
	if separateMobs() then
		ns.MobWindow.Toggle()
	else
		ns.FocusList.SetOpen(not ns.FocusList.IsOpen())
	end
	self:RefreshMobs()
end

local MOBS_INK = { on = "accent-text", off = "text-2", idle = "text-3" }

local function mobsButton(bar)
	local b = CreateFrame("Button", nil, bar)
	b:SetSize(18, 18)
	b:SetPoint("RIGHT", bar.gear, "LEFT", -4, 0)
	b.bg = Theme.Slice(b, "rr_fill_8", "surface-3", "BACKGROUND", 0)
	b.bg:SetAllPoints(b)
	b.icon = icon(b, "pull", 14, "text-2")
	b.icon:SetPoint("CENTER")
	b:SetScript("OnEnter", function(self) Theme.Tint(self.bg, "surface-3", 1) end)
	b:SetScript("OnLeave", function(self) Theme.Tint(self.bg, "surface-3", 0) end)
	b:SetScript("OnClick", function() Window:ClickMobs() end)
	Widgets.Tooltip.Attach(b, function() return Window.MobsTip() end, "BOTTOM")
	return b
end

-- The right end of the compact bar, from the lock: the gear, then *Mobs*, `eye` and the pill, each there or not.
local function anchorTitle(bar)
	local last = bar.gear
	if bar.mobs and bar.mobs:IsShown() then last = bar.mobs end
	if bar.eye and bar.eye:IsShown() then
		bar.eye:ClearAllPoints()
		bar.eye:SetPoint("RIGHT", last, "LEFT", -4, 0)
		last = bar.eye
	end
	bar.chip:ClearAllPoints()
	bar.chip:SetPoint("RIGHT", last, "LEFT", -6, 0)
end

local function stopMoving(f)
	if not f.moving then return end
	f.moving = false
	f:StopMovingOrSizing()
	local pos = currentPos(f)
	rememberHome(f)
	if pos then
		-- with auto height the saved place is the top-left corner: a place from another point would move with the height
		if f.layout == "compact" and f.homeTop and Window:AutoHeight() and not pos.point:find("TOP", 1, true) then
			pos = { point = "TOPLEFT", relativePoint = "BOTTOMLEFT", x = f.homeLeft, y = f.homeTop }
			anchor(f, pos)
		end
		save("char.ui.pos", pos)
	end
	redrawMonitor(f)   -- the rows may have changed during the drag
end

local function stopSizing(f)
	if not f.sizing then return end
	f.sizing = false
	f:StopMovingOrSizing()
	local pos = currentPos(f)
	if f.layout == "compact" and Window:AutoHeight() then
		-- the grip clicked and released where it was: the height goes on following the rows
		if abs(f:GetWidth() - (f.sizingW or 0)) < 0.5 and abs(f:GetHeight() - (f.sizingH or 0)) < 0.5 then
			redrawMonitor(f)
			return
		end
		-- a size given by hand: auto height off, on read-only data for the session
		forgetHeight(f)
		if not save(AUTO_PATH, false) then Window.autoOverride = false end
	end
	save("char.ui.size." .. f.layout, { w = f:GetWidth(), h = f:GetHeight() })
	-- Config brings the size within the limits; a read-only character keeps the size just given
	local saved = get("char.ui.size." .. f.layout)
	if saved and not (config() and config():IsReadOnly("char")) then f:SetSize(saved.w, saved.h) end
	if pos then save("char.ui.pos", pos) end
	rememberHome(f)
	Window:LayoutTitle()
	redrawMonitor(f)
end

local function titleBar(f, compact)
	local bar = Widgets.TitleBar(f, { compact = compact, title = L[compact and "WINDOW_TITLE_COMPACT" or "WINDOW_TITLE"],
		closeLabel = L["WINDOW_CLOSE"], onClose = function() Window:Close() end })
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
	bar.lock = lockButton(bar)
	bar.gear = gearButton(bar)
	bar.chip = stateChip(bar, compact)
	if compact then
		bar.chip:SetPoint("RIGHT", bar.gear, "LEFT", -6, 0)
	else
		bar.subtitle:SetText("")
		bar.chip:SetPoint("TOPLEFT", bar.title, "BOTTOMLEFT", 0, -3)
	end
	return bar
end

-- A centred line of text and, above it, the dimmed logo (the Monitor tab while the monitor is off).
local function placeholder(page, key)
	page.logo = page:CreateTexture(nil, "ARTWORK")
	page.logo:SetTexture(Assets.logos.logo_64.path)
	page.logo:SetSize(32, 32)
	page.logo:SetPoint("CENTER", page, "CENTER", 0, 16)
	page.logo:SetAlpha(0.35)
	if page.logo.SetMaskTexture then page.logo:SetMaskTexture(Assets.textures.circle.path) end
	page.text = Theme.NewText(page, "BodyMedium", "text-2")
	page.text:SetJustifyH("CENTER")
	if page.text.SetWordWrap then page.text:SetWordWrap(true) end
	page.text:SetPoint("TOP", page.logo, "BOTTOM", 0, -8)
	page.text:SetPoint("LEFT", page, "LEFT", 12, 0)
	page.text:SetPoint("RIGHT", page, "RIGHT", -12, 0)
	page.text:SetText(L[key])
end

local function buildPages(f)
	f.pages = {}
	for _, t in ipairs(Window.TABS) do
		local page = CreateFrame("Frame", nil, f)
		local top = t.layout == "compact" and (Widgets.TITLE_HEIGHT_COMPACT + Widgets.TAB_HEIGHT_COMPACT)
			or (Widgets.TITLE_HEIGHT + Widgets.TAB_HEIGHT)
		page:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -top)
		page:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
		page:Hide()
		f.pages[t.id] = page
	end
	placeholder(f.pages.monitor, "MONITOR_COMING")   -- shown while the `monitor` switch is off (paintMonitor)
end

-- The resize grip of an addon window; `stop(f)` ends a resize.
local function buildGrip(f, stop)
	local grip = CreateFrame("Button", nil, f)
	grip:SetSize(Window.GRIP, Window.GRIP)
	grip:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -3, 3)
	grip:SetFrameLevel((f:GetFrameLevel() or 1) + 30)   -- over the views in the body
	grip.icon = icon(grip, "dashed", Window.GRIP, "text-3")
	grip.icon:SetAllPoints(grip)
	-- with the footer out the grip would lie over the last row: its picture shows only under the pointer
	grip:SetScript("OnEnter", function(self)
		Theme.Tint(self.icon, "accent-text")
		if f.gripQuiet then self.icon:SetAlpha(1) end
	end)
	grip:SetScript("OnLeave", function(self)
		Theme.Tint(self.icon, "text-3")
		if f.gripQuiet then self.icon:SetAlpha(0) end
	end)
	Widgets.Tooltip.Attach(grip, L["WINDOW_RESIZE"], "TOP")
	grip:SetScript("OnMouseDown", function()
		if Window:IsLocked() then return end
		f.sizing = true
		f.sizingW, f.sizingH = f:GetWidth(), f:GetHeight()
		f:StartSizing("BOTTOMRIGHT")
	end)
	grip:SetScript("OnMouseUp", function() stop(f) end)
	f.grip = grip
end

-- The ring over the window that takes the colour of an alert's state, one per layout (the radius differs).
local function buildEffect(f)
	local flash = CreateFrame("Frame", nil, f)
	flash:SetAllPoints(f)
	flash:SetFrameLevel((f:GetFrameLevel() or 1) + 40)
	flash:EnableMouse(false)
	flash.rings = {}
	for layout, radius in pairs(Window.RADIUS) do
		local ring = Theme.Slice(flash, "rr_ring_" .. radius, "state-warning", "OVERLAY")
		ring:SetAllPoints(flash)
		ring:Hide()
		flash.rings[layout] = ring
	end
	flash:Hide()
	f.flash = flash
end

-- The size of the Reports tab inside the window. Declared before build(), whose OnSizeChanged calls it.
local function layoutReports(f)
	local view = f.pages.reports.view
	if not view then return end
	view:Layout(f:GetWidth() - 2 * Window.PAGE_MARGIN,
		f:GetHeight() - Widgets.TITLE_HEIGHT - Widgets.TAB_HEIGHT - 10 - Window.PAGE_MARGIN)
end

-- The title bar, the Reports tab and the monitor at the window's size.
local function layoutAll(f)
	Window:LayoutTitle()
	if f.layout == "wide" then layoutReports(f) end
	layoutMonitor(f)
end

local function build()
	local f = CreateFrame("Frame", Window.NAME, Compat.UIParent())
	f:Hide()
	f:SetFrameStrata("MEDIUM")
	f:SetToplevel(true)
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:SetResizable(true)
	if f.SetDontSavePosition then f:SetDontSavePosition(true) end   -- the place is kept in char.ui, not by the client
	f:EnableMouse(true)   -- clicks on the window do not fall through to the world

	-- one background per layout (radius and shadow differ), behind everything else
	f.skins = {}
	for layout, radius in pairs(Window.RADIUS) do
		local skin = CreateFrame("Frame", nil, f)
		skin:SetAllPoints(f)
		skin:SetFrameLevel(f:GetFrameLevel() or 1)
		skin.parts = Theme.Panel(skin, { radius = radius, fill = layout == "wide" and "bg" or "surface-1",
			border = "border", shadow = true, shadowAlpha = layout == "wide" and 0.6 or 0.35, highlight = true })
		skin:Hide()
		f.skins[layout] = skin
	end

	f.titles = { compact = titleBar(f, true), wide = titleBar(f, false) }

	local items = {}
	for _, t in ipairs(Window.TABS) do items[#items + 1] = { id = t.id, text = L[t.labelKey] } end
	f.tabs = {}
	for layout, bar in pairs(f.titles) do
		local tabs = Widgets.Tabs(f, items, function(id) Window:SelectTab(id, Window.quietTabs) end,
			{ compact = layout == "compact" })
		tabs:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", 0, 0)
		tabs:SetPoint("TOPRIGHT", bar, "BOTTOMRIGHT", 0, 0)
		f.tabs[layout] = tabs
	end

	f.tabsOut = false
	buildPages(f)
	f.follows = function() return f.tab == "monitor" and Window:AutoHeight() end
	f.redraw = function() redrawMonitor(f) end
	buildGrip(f, stopSizing)
	buildEffect(f)
	Widgets.CloseOnEscape(Window.NAME)

	-- The client runs this inside a GetWidth/GetHeight that resolves a pending size: while place() is at work it lays
	-- everything out itself once the window is in its place.
	f:SetScript("OnSizeChanged", function()
		if Window.placing then return end
		layoutAll(f)
	end)
	f:SetScript("OnShow", function() Window:Refresh() emit("WINDOW_SHOWN", true) end)
	f:SetScript("OnHide", function(self)
		stopMoving(self)
		stopSizing(self)
		Window:EndEffect()
		forgetHeight(self)
		-- hidden with the whole interface (Alt+Z, a cinematic) the window is still "shown": nothing to remember
		if not self:IsShown() then
			Window:CancelAutoClose()
			Window.openedByRule = false
			if not Window.autoHiding then
				-- closed by the player: during a fight it stays closed until the next one (SPEC-03 §5.1)
				if inCombat() then Window.dismissed = true end
				save("char.ui.shown", false)
			end
			emit("WINDOW_SHOWN", false)
		end
	end)
	return f
end

---------------------------------------------------------------------------------------------------------------------
-- State of the frame
---------------------------------------------------------------------------------------------------------------------
-- What zero-clutter takes out of the frame itself (SPEC-03 §7.3): the tabs of the compact layout, and then the monitor
-- page starts under the title bar; the grip's picture while the footer is out.
local function applyParts(f)
	local compact = f.layout == "compact"
	local out = compact and not partShown("tabs")
	f.tabs.compact:SetShown(compact and not out)
	if f.tabsOut ~= out then
		f.tabsOut = out
		f.pages.monitor:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -(Widgets.TITLE_HEIGHT_COMPACT + tabsHeight(f)))
	end
	local quiet = compact and not partShown("footer")
	if quiet ~= (f.gripQuiet == true) then
		f.gripQuiet = quiet
		f.grip.icon:SetAlpha(quiet and 0 or 1)
	end
end

-- Shows the parts of the layout of tab `id`.
local function showTab(f, id)
	local layout = tabById[id].layout
	f.tab, f.layout = id, layout
	for name, skin in pairs(f.skins) do skin:SetShown(name == layout) end
	for name, bar in pairs(f.titles) do bar:SetShown(name == layout) end
	for name, tabs in pairs(f.tabs) do tabs:SetShown(name == layout) end
	for pageId, page in pairs(f.pages) do page:SetShown(pageId == id) end
	for name, ring in pairs(f.flash.rings) do ring:SetShown(name == layout) end
	for _, tabs in pairs(f.tabs) do tabs:Select(id) end
	applyParts(f)
end

-- Is the tab there? The Reports tab with its switch and the player's, the Monitor tab with the player's (the developer's
-- switch of the monitor leaves its placeholder).
local function tabShown(t)
	if t.id == "monitor" then return playerMonitor end
	if t.id == "reports" then return reportsOn() end
	return t.feature == nil or featureOn(t.feature)
end

local function tabAvailable(id)
	local t = tabById[id]
	return t ~= nil and tabShown(t)
end

-- A tab that goes takes the selection to another one: the window does it by itself, so nothing is saved (`quiet`).
local function applyTabSwitches(f)
	Window.quietTabs = true
	for _, t in ipairs(Window.TABS) do
		if t.feature or t.id == "monitor" then
			for _, tabs in pairs(f.tabs) do tabs:SetTabShown(t.id, tabShown(t)) end
		end
	end
	Window.quietTabs = nil
end

-- The Monitor tab (UI/ThreatList.lua) while the `monitor` switch is on; the M1 placeholder while it is off.
local function paintMonitor(f)
	local page = f.pages.monitor
	local here = featureOn("monitor") and ns.ThreatList ~= nil and not (ns.addon and ns.addon.isForever == false)
	local on = here and playerMonitor   -- the view is not even made while the player has the window off
	page.logo:SetShown(not here)
	page.text:SetShown(not here)
	if on and not page.view then page.view = ns.ThreatList.Build(page) end
	if page.view then
		page.view:SetShown(on)
		if on then layoutMonitor(f) end
	end
end

-- The Reports tab (UI/Reports.lua), built the first time it is shown, only while the `reports` switch is on (the tab
-- cannot be selected without it).
local function paintReports(f)
	if f.tab ~= "reports" or not reportsOn() or not ns.Reports then return end
	local page = f.pages.reports
	if not page.view then
		local holder = CreateFrame("Frame", nil, page)
		holder:SetPoint("TOPLEFT", page, "TOPLEFT", Window.PAGE_MARGIN, -10)
		holder:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -Window.PAGE_MARGIN, Window.PAGE_MARGIN)
		page.view = ns.Reports.Build(holder)
	end
	layoutReports(f)
	page.view:Refresh()
end

-- The compact bar gives up its title first, then its logo, so that the state keeps its word; only with no room even
-- then does the pill keep its icon alone.
function Window:LayoutTitle()
	local f = self.frame
	if not f then return end
	local bar = f.titles.compact
	-- the logo on the left; the gear, the lock and the close button on the right
	local free = f:GetWidth() - 32 - 76
	if bar.mobs and bar.mobs:IsShown() then free = free - 22 end
	if bar.eye and bar.eye:IsShown() then free = free - 22 end
	local pill = bar.chip.fullWidth
	bar.title:SetShown(bar.title:GetStringWidth() + 8 + pill <= free)
	bar.logo:SetShown(pill <= free + 4)
	bar.chip:SetShort(pill > free + 26)   -- what the logo's place gives
end

-- The `eye` button, there only while a part is out (in combat or during a demo); the pill makes room for it.
function Window:RefreshEye()
	local f = self.frame
	if not f then return end
	local bar = f.titles.compact
	local out = Window.ClutterTip() ~= nil
	if out and not bar.eye then bar.eye = eyeButton(bar) end
	if not bar.eye then return end
	bar.eye:SetShown(out)
	anchorTitle(bar)
	self:LayoutTitle()
end

-- The *Mobs* button as the Dungeon Focus is now; nothing is written while it does not change.
function Window:RefreshMobs()
	local f = self.frame
	if not f then return end
	local bar = f.titles.compact
	local state = Window.MobsState()
	local b = bar.mobs
	if not b then
		if not state then return end
		b = mobsButton(bar)
		bar.mobs, b.there = b, false
	end
	if b.there ~= (state ~= nil) then
		b.there = state ~= nil
		b:SetShown(b.there)
		anchorTitle(bar)
		self:LayoutTitle()
	end
	if state and b.state ~= state then
		b.state = state
		Theme.Tint(b.icon, MOBS_INK[state])
	end
end

function Window:RefreshState()
	local f = self.frame
	if not f then return end
	local id = Window.ModuleState()
	for _, bar in pairs(f.titles) do bar.chip:SetModuleState(id) end
	self:LayoutTitle()
end

local function refreshLock(f)
	local locked = Window:IsLocked()
	for _, bar in pairs(f.titles) do bar.lock.icon:SetTexCoord(Assets.IconCoords(locked and "lock" or "unlock")) end
	f.grip:SetShown(not locked)
end

function Window:Refresh()
	local f = self.frame
	if not f then return end
	applyTabSwitches(f)
	refreshLock(f)
	paintReports(f)
	paintMonitor(f)
	self:RefreshState()
	self:RefreshEye()
	self:RefreshMobs()
end

-- Scale, size and position from `char.ui`.
local function place(f)
	scale = get("char.ui.scale") or 1
	Window.placing = true   -- the rows ask for their height once the window is in its place
	f:SetScale(scale)
	applySize(f)
	anchor(f, get("char.ui.pos"))
	rememberHome(f)
	keepOnScreen(f)
	Window.placing = false
	layoutAll(f)
	redrawMonitor(f)
end

function Window:Frame()
	if not self.frame then
		local f = build()
		self.frame = f
		self.locked = nil
		local saved = get("char.ui.lastTab")
		local tab = saved
		if not tabAvailable(tab) then tab = tabAvailable("monitor") and "monitor" or "reports" end
		applyTabSwitches(f)
		showTab(f, tab)
		place(f)
		self:Refresh()
		-- the tab that shows is not the one that was left (the Monitor tab is off): the readers are told, they ask the saved one
		if tab ~= saved then emit("TAB_CHANGED", tab) end
	end
	return self.frame
end

---------------------------------------------------------------------------------------------------------------------
-- Public functions (commands, launcher, Settings)
---------------------------------------------------------------------------------------------------------------------
function Window:IsShown() return self.frame ~= nil and self.frame:IsShown() end
function Window:Tab() return self.frame and self.frame.tab or nil end
function Window:Layout() return self.frame and self.frame.layout or nil end
function Window:IsLocked() return get("char.ui.locked") == true end

-- A click on the window while the Monitor is off (SPEC-03 §8.5): the Reports tab, or the Features page when the reports are
-- off too. Returns the window, or nil when the Settings opened instead.
function Window:OpenWithoutMonitor()
	if not reportsOn() then
		self:OpenPage("features")
		return nil
	end
	self.dismissed = false
	self.openedByRule = false
	self.leftHidden = nil
	self:CancelAutoClose()
	local f = self:Frame()
	if f.tab ~= "reports" then self:SelectTab("reports", true) end
	if not f:IsShown() then f:Show() end
	if f.Raise then f:Raise() end
	save("char.ui.shown", true)
	return f
end

function Window:Open()
	if not playerMonitor then return self:OpenWithoutMonitor() end
	self.dismissed = false
	self.openedByRule = false     -- the player's window stays until the player closes it
	self.leftHidden = nil
	self:CancelAutoClose()
	local f = self:Frame()
	if not f:IsShown() then f:Show() end
	if f.Raise then f:Raise() end
	save("char.ui.shown", true)
	return f
end

function Window:Close()
	if self:IsShown() then self.frame:Hide()
	else save("char.ui.shown", false) end
end

function Window:Toggle()
	if self:IsShown() then self:Close() return false end
	self:Open()
	return true
end

-- Switches tab; between the two layouts the top-left corner stays where it is and the window stays on the screen.
-- `quiet`: the window does it by itself, so neither the tab nor the place is saved. Returns true when the tab exists
-- and its part is on.
function Window:SelectTab(id, quiet)
	local f = self:Frame()
	if not tabAvailable(id) then return false end
	if not quiet then self.homeTab = nil end       -- the player chose: there is no tab to go back to
	if f.tab == id or self.selecting then return true end
	self.selecting = true
	local oldLayout, sw, sh = f.layout, screenSize(f)
	local left, top
	if sw then left, top = Window.Rect(currentPos(f), f:GetWidth(), f:GetHeight(), sw, sh) end
	-- a monitor that grew with its rows may have been pushed up by the edge: the corner kept is the player's
	if left and oldLayout == "compact" and f.autoH and f.homeTop then left, top = f.homeLeft, f.homeTop end
	stopMoving(f)
	stopSizing(f)
	showTab(f, id)
	if f.layout ~= oldLayout then
		applySize(f)
		if left then
			if f.layout == "compact" then f.homeLeft, f.homeTop = left, top end
			left, top = Window.Clamp(left, top, f:GetWidth(), f:GetHeight(), sw, sh)
			local pos = { point = "TOPLEFT", relativePoint = "BOTTOMLEFT", x = left, y = top }
			anchor(f, pos)
			if not quiet then save("char.ui.pos", pos) end
		end
	end
	if not quiet then
		self.openedByRule = false
		save("char.ui.lastTab", id)
	end
	self.selecting = false
	self:Refresh()
	redrawMonitor(f)
	emit("TAB_CHANGED", id)
	return true
end

-- Shows the window on the Monitor tab without saving anything (the window's own rules, the demo).
function Window:ShowMonitor()
	if not playerMonitor then return nil end
	self:CancelAutoClose()
	local f = self:Frame()
	self:SelectTab("monitor", true)
	if not f:IsShown() then f:Show() end
	if f.Raise then f:Raise() end
	return f
end

-- When the window shows itself: "auto", "combat", "always" or "manual" (always "manual" while the monitor is off). The
-- value "combat" (*In combat only*, SPEC-03 §7.2) counts as "auto" while the `zeroclutter` switch is off (ZC-07).
function Window.ShowMode()
	if not featureOn("monitor") or not playerMonitor or (ns.addon and ns.addon.isForever == false) then return "manual" end
	local mode = get(SHOW_PATH) or "manual"
	if mode == "combat" and not featureOn("zeroclutter") then return "auto" end
	return mode
end

-- Seconds after a fight before the window closes itself (SPEC-03 §7.2): 0 closes at once.
function Window.HideDelay()
	if featureOn("zeroclutter") then
		local delay = get(DELAY_PATH)
		if type(delay) == "number" then return delay end
	end
	return Window.AUTO_CLOSE
end

local function openByItself()
	if not Window:IsShown() then Window:ShowMonitor() end
end

function Window:CancelAutoClose()
	self.closeToken = (self.closeToken or 0) + 1
end

-- The window closed by its own rule, if it still may: no fight, no demo, still on the Monitor tab; "auto" only outside a
-- group, "combat" only a window the rule opened.
local function closeByItself()
	local mode = Window.ShowMode()
	if (mode ~= "auto" and mode ~= "combat") or not Window:IsShown() then return end
	if inCombat() or demoOn() or Window:Tab() ~= "monitor" then return end
	if ns.SettingsWindow and ns.SettingsWindow.IsShown() then return end   -- the player is configuring it
	if mode == "auto" and inGroup() then return end
	if mode == "combat" and not Window.openedByRule then return end
	Window.autoHiding = true
	Window.frame:Hide()
	Window.autoHiding = false
	if mode == "combat" and ns.Clutter then ns.Clutter.NoteWindow("closed") end
end

-- After a fight: HideDelay seconds later, unless by then another fight started, the player opened the window again or
-- the option changed (and, for "auto", a group was joined).
local function closeLater()
	Window:CancelAutoClose()
	local delay = Window.HideDelay()
	if delay <= 0 then return closeByItself() end
	local mine = Window.closeToken
	Compat.After(delay, function()
		if mine == Window.closeToken then closeByItself() end
	end)
end

-- Opens the Settings window on a page: "settings" or "about". The Monitor window stays as it is; when it is shown, a
-- pending closing of its show rule is cancelled.
function Window:OpenPage(page)
	if not ns.SettingsWindow then return end
	ns.SettingsWindow.Open((page == "about" or page == "features") and page or "settings")
end

-- Returns true, or false and the reason ("read-only").
function Window:SetLocked(locked)
	local f = self.frame
	if f and locked then stopMoving(f) stopSizing(f) end
	local ok, why = set("char.ui.locked", locked and true or false)
	if f then refreshLock(f) end
	return ok, why
end

-- Position, sizes and scale back to the defaults, the window shown in the centre; the mob window and the Settings
-- window too. Returns true, or false and the reason; the window is shown either way.
function Window:Reset()
	local ok, why
	if config() then
		self.saving = true
		ok, why = config():ResetWindow()
		self.saving = false
	end
	local f = self:Frame()
	if ok then
		self.autoOverride = nil
		place(f)
		if ns.MobWindow then ns.MobWindow.Reset() end
		if ns.SettingsWindow then ns.SettingsWindow.Reset() end
		local pool = ns.Vigil and ns.Vigil.PoolWindow()
		if pool then pool.Forget() end      -- a place moved to and not saved goes too
	end
	self:Open()
	return ok, why
end

function Window:DebugLines()
	local f = self.frame
	local pos = get("char.ui.pos")
	local w, h = 0, 0
	if f then w, h = f:GetWidth(), f:GetHeight() end
	local lines = {
		("created %s, shown %s, tab %s, module state %s"):format(f and "yes" or "no", self:IsShown() and "yes" or "no",
			(f and f.tab) or tostring(get("char.ui.lastTab")), Window.ModuleState()),
		("layout %s, size %d x %d, scale %.2f, locked %s, position %s"):format((f and f.layout) or "-", w, h,
			get("char.ui.scale") or 1, self:IsLocked() and "yes" or "no",
			pos and ("%s %.0f %.0f"):format(pos.point, pos.x, pos.y) or "centre"),
		("auto height %s, rows at most %s"):format(self:AutoHeight() and "on" or "off", tostring(get(ROWS_PATH))),
	}
	-- the first line to read when somebody writes that the Monitor tab is gone (SPEC-03 §8.9, risk R27)
	if not playerMonitor then lines[#lines + 1] = "the Monitor window is turned off in the Features page: no Monitor tab, no rule opens it" end
	return lines
end

---------------------------------------------------------------------------------------------------------------------
-- The effect of an alert on the border (SPEC-04 §3.2): once per alert, never flashing, never a glow
---------------------------------------------------------------------------------------------------------------------
local function setChipAlert(f, id)
	for _, bar in pairs(f.titles) do bar.chip:SetAlert(id) end
	Window:LayoutTitle()
end

function Window:EndEffect()
	local f = self.frame
	self.effectToken = (self.effectToken or 0) + 1
	if not self.effect then return end
	self.effect = nil
	if f then
		f.flash:Hide()
		setChipAlert(f, nil)
	end
end

-- The border takes the colour of the alert's state: it fades in (120 ms), stays EFFECT_HOLD seconds and fades out
-- (320 ms); with the animations off it only stays. An alert of a higher severity restarts it, another one does not.
-- Without a message in the window the title bar's pill shows the state's icon too (never a colour alone, ST-02).
function Window:AlertEffect(alert)
	if not alert.visual or not self:IsShown() then return end
	if self.effect and alert.severity <= self.effect then return end
	local f = self.frame
	self:EndEffect()
	self.effect = alert.severity
	local id = alert.state == "DANGER" and "danger" or "warning"
	for _, ring in pairs(f.flash.rings) do Theme.Tint(ring, Theme.State(id).token) end
	if not alert.window then setChipAlert(f, id) end
	f.flash:Show()
	f.flash:SetAlpha(0)
	local Motion = ns.Motion
	Motion.Fade(f.flash, 1, Motion.FAST)
	local mine = self.effectToken
	local lead = Motion.On() and Motion.FAST or 0
	local tail = Motion.On() and Motion.SLOW or 0
	Compat.After(lead + Window.EFFECT_HOLD, function()
		if mine ~= self.effectToken then return end
		if tail == 0 then self:EndEffect() return end
		Motion.Fade(f.flash, 0, Motion.SLOW)
		Compat.After(tail, function()
			if mine == self.effectToken then self:EndEffect() end
		end)
	end)
end

---------------------------------------------------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------------------------------------------------
-- The rule of the show setting at the start of a fight (also when the Monitor comes back in the middle of one).
local function fightRule()
	Window.dismissed = false
	Window:CancelAutoClose()
	local mode = Window.ShowMode()
	if mode == "auto" then
		openByItself()
	elseif mode == "combat" and not demoOn() and not Window:IsShown() then
		Window:ShowMonitor()
		Window.openedByRule = true
		if ns.Clutter then ns.Clutter.NoteWindow("opened") end
	end
end

-- The tabs as they are now wanted. The window stays on a tab that is there; a tab that was taken from under it is kept in
-- `homeTab` and comes back with it; with none there the window is hidden (`leftHidden`) and shown again with the first
-- that returns. Nothing saved is written.
local function placeTabs(f)
	local current, target, home = f.tab, nil, Window.homeTab
	if home and tabAvailable(home) then
		target, Window.homeTab = home, nil
	elseif tabAvailable(current) then
		target = current
	else
		Window.homeTab = home or current
		local other = current == "monitor" and "reports" or "monitor"
		if tabAvailable(other) then target = other end
	end
	-- the buttons first: a tab whose button is hidden cannot be chosen (the bar may choose another by itself, quietly)
	if not target and f:IsShown() then
		Window.autoHiding = true   -- not the player closing it: `char.ui.shown` stays
		f:Hide()
		Window.autoHiding = false
		Window.leftHidden = true
	end
	applyTabSwitches(f)
	if not target then return end
	if f.tab ~= target then Window:SelectTab(target, true) end
	if Window.leftHidden then
		Window.leftHidden = nil
		f:Show()
	end
end

-- The player turned the Monitor window or the reports off or on (M23.4, M23.4b). Each caller may find the other's change
-- made too (a *Reset settings*): the work is done once.
local function tabsChanged()
	readMonitor()
	local reports = reportsOn()
	local monitorMoved = playerMonitor ~= applied.monitor
	if not monitorMoved and reports == applied.reports then return end
	-- before the Reports tab comes back: its view is drawn in the next frame, not in this one
	local page = Window.frame and Window.frame.pages.reports
	if reports ~= applied.reports and page and page.view then
		page.view:Outdate(reports and (Window.homeTab or Window.frame.tab) == "reports")
	end
	applied.monitor, applied.reports = playerMonitor, reports
	if monitorMoved and not playerMonitor then
		Window:CancelAutoClose()
		Window.openedByRule = false
	end
	local f = Window.frame
	if f then placeTabs(f)
	elseif Window.leftHidden and (playerMonitor or reports) then
		Window.leftHidden = nil
		Window:Open()
	end
	if monitorMoved and playerMonitor then
		if inCombat() then fightRule()
		elseif Window.ShowMode() == "always" then openByItself() end
	end
	-- only the page that is on show is drawn: what comes on show (a tab chosen) is drawn by SelectTab, and a *Reset settings*
	-- that turns the Monitor on again, with the window on Reports, does not draw the report once more (SPEC-03 §8.8)
	f = Window.frame
	if f and f.tab == "monitor" then paintMonitor(f) end
	Window:RefreshState()
end
if ns.ReportGates then
	ns.ReportGates.Watch(function(changes)
		if changes.reports then tabsChanged() end
	end)
end

local function onConfigChanged(path)
	if path == "account.settings.features.monitor" then
		tabsChanged()
		return
	end
	if path == "account.settings.mobs.enabled" or path == "char.ui.mobs.window" then
		Window:RefreshMobs()
		return
	end
	if path == SHOW_PATH then
		Window:CancelAutoClose()
		Window.openedByRule = false
		if Window.ShowMode() == "always" then openByItself() end
		return
	end
	if path == DELAY_PATH then
		if featureOn("zeroclutter") then Window:CancelAutoClose() end
		return
	end
	local f = Window.frame
	if path == "char.ui.scale" then
		-- the saved offsets are in the units of the window: converted, so that the window stays where it is, also
		-- while it is not built yet
		local old, new = scale, get("char.ui.scale") or 1
		scale = new
		if Window.saving then return end   -- Reset: the position was put back first, nothing to convert
		local pos = get("char.ui.pos")
		if pos then
			save("char.ui.pos", { point = pos.point, relativePoint = pos.relativePoint, x = pos.x * old / new,
				y = pos.y * old / new })
		end
		if f then place(f) end
		return
	end
	if not f or Window.saving or type(path) ~= "string" then return end
	if path == "char.ui.locked" then
		refreshLock(f)
	elseif path == AUTO_PATH then
		Window.autoOverride = nil
		-- off: the size given last, or the default; a wide tab takes it up on the way back to the monitor
		if f.layout == "compact" then place(f) end
	elseif path == ROWS_PATH then
		forgetHeight(f)    -- the player's choice: at once, in combat too
		redrawMonitor(f)
	elseif path == "char.ui.pos" or path:find("^char%.ui%.size%.") then
		place(f)
	end
end

-- Data/Clutter.lua took a part out or brought one back. A part that goes lowers an auto-height window at once; one that
-- comes back grows it at once anyway (SPEC-03 ZC-05).
local function onClutter()
	local f = Window.frame
	if not f then return end
	local out, gone = f.outParts or {}, false
	f.outParts = out
	for _, part in ipairs(ns.Clutter.PARTS) do
		local isOut = not partShown(part)
		if isOut and not out[part] then gone = true end
		out[part] = isOut
	end
	if gone then forgetHeight(f) end
	applyParts(f)
	Window:RefreshEye()
	layoutMonitor(f)
	redrawMonitor(f)
end

-- Shared with UI/MobWindow.lua: the geometry of an addon window (the screen, the anchor, auto height).
Window.Geometry = {
	ScreenSize = screenSize, CurrentPos = currentPos, Anchor = anchor, KeepOnScreen = keepOnScreen,
	RememberHome = rememberHome, ForgetHeight = forgetHeight, FitHeight = fitHeight,
}
Window.LockButton, Window.GearButton, Window.Grip = lockButton, gearButton, buildGrip

if ns.Bus then
	ns.Bus.On("CLUTTER_CHANGED", onClutter)
	-- the *Mobs* button; UI/MobWindow.lua refreshes it at the fights' starts and ends and at the demo's
	ns.Bus.On("MOBS_UPDATED", function() Window:RefreshMobs() end)
	ns.Bus.On("CONFIG_LOADED", function()
		scale = get("char.ui.scale") or 1
		readMonitor()
		applied.monitor, applied.reports = playerMonitor, reportsOn()
		if Window.frame then place(Window.frame) Window:Refresh() end
	end)
	ns.Bus.On("CONFIG_CHANGED", onConfigChanged)
	ns.Bus.On("ALERT_RAISED", function(alert) Window:AlertEffect(alert) end)
	-- the Monitor stays while the player changes its settings: a closing pending since the fight is off
	ns.Bus.On("SETTINGS_WINDOW_SHOWN", function(shown)
		if not shown then return end
		Window:CancelAutoClose()
		Window.openedByRule = false
	end)
	ns.Bus.On("DISPLAY_CHANGED", function()
		local f = Window.frame
		if not f then return end
		-- following the rows, the window is anchored by absolute numbers: placed again from the saved position
		if f.layout == "compact" and f.autoH then place(f) else keepOnScreen(f) end
	end)
	local function state() Window:RefreshState() end
	ns.Bus.On("COMBAT_STARTED", function()
		fightRule()
		state()
	end)
	ns.Bus.On("COMBAT_ENDED", function()
		local mode = Window.ShowMode()
		if Window:IsShown() and ((mode == "auto" and not inGroup()) or (mode == "combat" and Window.openedByRule)) then
			closeLater()
		end
		local f = Window.frame
		if f and f.shrinkTo then redrawMonitor(f) end   -- out of combat a shrink does not wait
		state()
	end)
	ns.Bus.On("GROUP_CHANGED", function(grouped)
		local was = Window.grouped
		Window.grouped = grouped
		if not grouped then return end
		local mode = Window.ShowMode()
		if mode ~= "combat" then Window:CancelAutoClose() end
		if not was and not Window.dismissed and mode == "auto" then openByItself() end
	end)
	ns.Bus.On("DEMO_CHANGED", function(active)
		if active then Window.openedByRule = false end
		state()
	end)
	ns.Bus.On("CAPABILITY_CHANGED", state)
	ns.Bus.On("THREAT_MODE_CHANGED", state)
	ns.Bus.On("TARGET_CHANGED", state)
end

-- At login the window is shown as the character left it (shown the first time); "always" shows it anyway, "auto" also
-- in a group; "combat" leaves it closed (a fight at login arrives as COMBAT_STARTED).
if ns.OnEnable then
	ns.OnEnable(function()
		readMonitor()
		local mode = Window.ShowMode()
		Window.grouped = mode ~= "manual" and inGroup()
		if mode ~= "combat" then
			if get("char.ui.shown") then
				-- the window the player left open comes back; with the Monitor off only if it has Reports to show (never the Settings)
				if playerMonitor or reportsOn() then Window:Open()
				else Window.leftHidden = true end      -- it comes back with the first of the two that does
			elseif mode == "always" or (mode == "auto" and Window.grouped) then openByItself() end
		end
	end)
end

if ns.addon then
	ns.addon.Window = Window
	ns.addon:AddDebugSection("Window", function() return Window:DebugLines() end)
end
