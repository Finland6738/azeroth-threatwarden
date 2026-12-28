-- MobWindow: the Dungeon Focus in a window of its own (SPEC-07 §2.10; docs/specs/ui-style.md 3.7; SPEC-09 Q50).
-- Threatwarden's own. Lua 5.1; ordinary unprotected frames.
--
-- With *Mob window* on (`char.ui.mobs.window`, off by default) the list of UI/FocusList.lua lives here instead of taking
-- the place of the threat list, so that players and mobs are on screen together: one frame, AzerothThreatwardenMobs,
-- with a compact title bar (gear, lock, close), the list (FocusList.Build with `listOnly`: the same rows, order, tooltips and
-- pinning click) and a footer with the reach. It is moved by the title bar and resized from the grip; its position,
-- size and *Auto height* are its own, per character (`char.ui.mobs.pos`, `.size`, `.autoHeight`); the lock, the scale
-- and *Rows at most* are the Monitor window's. Until it is moved it stands beside the Monitor window. Esc closes it.
-- Whether the player left it open is `char.ui.mobs.shown`: turning the setting on opens it, and so do the *Mobs* button
-- of the Monitor window, the pull bar and /atw focus. The show rules of the Monitor window (SPEC-03 §5.1, §7.2) do not
-- open or close it.
-- Zero-clutter (SPEC-03 §7.4; Data/Clutter.lua decides): in combat, while the `focus` part is out the window is
-- concealed (it stays open: it comes back with the part, for the `eye` button, a group, a danger or an opening); its
-- footer follows the `footer` part and comes back when it warns. With the `zeroclutter` switch off nothing is concealed.
--
-- While it is open it wants the readings of the monitored mob and of the others (ThreatScanner.Want, MobTracker.Want),
-- so it works with the Monitor window closed. No game API is named (ARC-02): CreateFrame and Core/Compat.lua.
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local MobWindow = {}
ns.MobWindow, ns.modules.MobWindow = MobWindow, MobWindow

local L, Widgets, Theme, Assets, Compat = ns.L, ns.Widgets, ns.Theme, ns.Assets, ns.Compat
local Window, FocusList, ThreatList = ns.Window, ns.FocusList, ns.ThreatList
local Geometry = Window.Geometry
-- the real readers: the demo puts invented ones in `ns` while it runs, and the consumers belong to the real ones
local RealScanner, RealMobs = ns.ThreatScanner, ns.MobTracker
local type, max, min, abs = type, math.max, math.min, math.abs

MobWindow.NAME = "AzerothThreatwardenMobs"
MobWindow.CONSUMER = "mobwindow"
MobWindow.DEFAULT_SIZE = { w = 300, h = 180 }
MobWindow.GAP = 8                -- from the Monitor window, until the player moves it
local PATH = "char.ui.mobs."
local WINDOW_PATH, SHOWN_PATH, AUTO_PATH = PATH .. "window", PATH .. "shown", PATH .. "autoHeight"
local POS_PATH, SIZE_PATH = PATH .. "pos", PATH .. "size"

local function config() return ns.Config end
local function get(path) return config() and config():Get(path) end
-- Writes without answering our own CONFIG_CHANGED.
local function save(path, value)
	if not config() then return false end
	MobWindow.saving = true
	local ok = config():Set(path, value)
	MobWindow.saving = false
	return ok
end
local function featureOn(name) return ns.Features ~= nil and ns.Features.On(name) end
local function demoOn() return ns.Demo ~= nil and ns.Demo.IsActive() end
local function inCombat()
	local Scanner = ns.ThreatScanner
	return Scanner ~= nil and Scanner.inCombat == true
end
-- Does zero-clutter leave this part in place (SPEC-03 §7)? True with the switch off.
local function partShown(part) return ns.Clutter == nil or ns.Clutter.Shown(part) end

local choice          -- whether it is open, while that cannot be saved (nil: `char.ui.mobs.shown`)
local autoOverride    -- *Auto height* turned off by the grip while that cannot be saved
local wants = false   -- the consumers of the readers
local scale = 1       -- the scale the saved position is in

---------------------------------------------------------------------------------------------------------------------
-- What the window is now
---------------------------------------------------------------------------------------------------------------------
-- Is the setting on, where the Dungeon Focus can be at all?
function MobWindow.Separate()
	if not (featureOn("monitor") and featureOn("multitarget")) then return false end
	if ns.addon and ns.addon.isForever == false then return false end
	return get(WINDOW_PATH) == true
end

-- Has the player left it open?
function MobWindow.Chosen()
	if choice ~= nil then return choice end
	return get(SHOWN_PATH) == true
end

-- Open: the setting on, other mobs tracked, and left open by the player.
function MobWindow.Wanted()
	return MobWindow.Separate() and FocusList.Available() and MobWindow.Chosen()
end

-- Open but out of sight for a fight, with the pull bar (zero-clutter).
function MobWindow.Concealed()
	local Clutter = ns.Clutter
	if not Clutter or not Clutter.Enabled() or not Clutter.inCombat or Clutter.Shown("focus") then return false end
	return MobWindow.Wanted()
end

function MobWindow.IsShown() return MobWindow.frame ~= nil and MobWindow.frame:IsShown() end

function MobWindow.AutoHeight()
	if autoOverride ~= nil then return autoOverride end
	return get(AUTO_PATH) ~= false
end

local asked              -- the player asked for the window: read by the next Apply

local function choose(open)
	if save(SHOWN_PATH, open) then choice = nil else choice = open end
end

local function updateWants()
	local want = MobWindow.Wanted()
	if want == wants then return end
	wants = want
	if RealScanner then RealScanner.Want(MobWindow.CONSUMER, want) end
	if RealMobs and RealMobs.Want then RealMobs.Want(MobWindow.CONSUMER, want) end
end

---------------------------------------------------------------------------------------------------------------------
-- Drawing
---------------------------------------------------------------------------------------------------------------------
local function chrome() return Widgets.TITLE_HEIGHT_COMPACT + ThreatList.PAD_TOP + ThreatList.PAD_BOTTOM end

local function setText(fs, text)
	if fs.shownText == text then return false end
	fs.shownText = text
	fs:SetText(text)
	return true
end

local function ink(fs, token)
	if fs.token ~= token then
		fs.token = token
		Theme.Text(fs, token)
	end
end

local function show(region, shown)
	if region:IsShown() ~= shown then region:SetShown(shown) end
end

-- What the footer says, its colour and, for the last fight, the shorter words of a narrow window.
local function footerState(view)
	if demoOn() then return L.MON_DEMO, "warn" end
	if not inCombat() and not FocusList.Frozen() then return L.MON_NOT_IN_COMBAT, "text-3" end
	return view.focus:Footer()
end

-- What takes the place of the list, or nil while there is a list.
local function listMessage(MT)
	if FocusList.Frozen() then return nil end
	if not inCombat() then return L.MOBWINDOW_IDLE end
	local _, n = MT.List()
	if n > 0 then return nil end
	if MT.Reach() == "unknown" then return L.FOCUS_READING end
	return L.CMD_FOCUS_NONE
end

-- Auto height (SPEC-03 §4.7): the rows of the list, from Config.ROWS.min to the player's most and to the pool.
local function fit(f, MT, footHeight)
	if not MobWindow.AutoHeight() or f.sizing or f.moving or MobWindow.placing then return end
	local count = 0
	local frozen = FocusList.Frozen()
	if frozen or inCombat() then
		local _, n = (frozen and ns.LastFight.Mobs or MT).List()
		count = n
	end
	local rows = ns.Config.ROWS
	local most = min(get("char.ui.maxRows") or ns.Config.WINDOW_DEFAULTS.maxRows, FocusList.POOL)
	local lim = ns.Config.SIZES.mobs
	local h = max(rows.min, min(count, most)) * FocusList.ROW_HEIGHT + footHeight + chrome()
	f.fitting = true      -- the new size of the frame must not draw inside this draw
	Geometry.FitHeight(f, max(lim.minH, min(lim.maxH, h)))
	f.fitting = false
end

local function drawFooter(view, text, token, width, short)
	local quality = view.quality
	-- the second mark of a footer that warns, and "icons only": as the footer of the monitor (UI/ThreatList.lua)
	local mode, demo = Theme.MarksMode(), demoOn()
	local iconsOnly = mode == "icons" and not demo
	local warning = token == "warn" and not demo
	local warn = warning and mode ~= "text"
	if warning and not warn then text = "! " .. text end
	local changed = setText(quality, text)
	ink(quality, token)
	show(quality, not iconsOnly)
	show(view.staleIcon, warn)
	-- the grip keeps the corner; the footer's font is monospaced, so its room changes with the length of the text
	local inset = warn and not iconsOnly and ThreatList.WARN_INSET or 0
	if view.footerInset ~= inset then
		view.footerInset = inset
		quality:ClearAllPoints()
		quality:SetPoint("LEFT", view.footer, "LEFT", inset, 0)
	end
	local room = max(20, width - Window.GRIP - inset)
	if changed and (view.footerLength ~= #text or view.footerRoom ~= room) then
		view.footerLength, view.footerRoom = #text, room
		quality:SetWidth(0)
		view.footerCut = quality:GetStringWidth() > room
		quality:SetWidth(room)
	elseif view.footerRoom ~= room then
		view.footerRoom = room
		quality:SetWidth(room)
	end
	view.aging, view.footerFull = short ~= nil, nil
	if not short then return end
	ns.LastFight.Age()
	if view.footerCut then   -- the first half, the whole sentence in the tooltip
		setText(quality, short)
		view.footerFull, view.footerLength = text, false
	end
end

-- Draws the window from the Data modules. Nothing while it is out of sight.
function MobWindow.Redraw()
	local f = MobWindow.frame
	if not f or not f:IsVisible() or f.fitting or f.deciding then return end
	local MT = ns.MobTracker
	if not MT or not FocusList.Available() then return end
	local view = f.view
	view.redraws = view.redraws + 1
	local text, token, short = footerState(view)
	-- a footer that is out and warns comes back until the end of the fight (SPEC-03 §7.3)
	if token == "warn" and not partShown("footer") then
		f.deciding = true
		ns.Clutter.Return("footer", "warning")
		f.deciding = false
	end
	local foot = partShown("footer")
	local footHeight = foot and ThreatList.FOOTER_HEIGHT or 0
	if f.gripQuiet ~= not foot then
		f.gripQuiet = not foot
		f.grip.icon:SetAlpha(foot and 1 or 0)
	end
	fit(f, MT, footHeight)
	local width = f:GetWidth() - 2 * ThreatList.PAD_X
	local list = view.focus
	list:Layout(width, f:GetHeight() - chrome() - footHeight)
	show(view.footer, foot)
	if view.footHeight ~= footHeight then
		view.footHeight = footHeight
		list.list:ClearAllPoints()
		list.list:SetPoint("TOPLEFT", view, "TOPLEFT", 0, 0)
		list.list:SetPoint("BOTTOMRIGHT", view, "BOTTOMRIGHT", 0, footHeight)
	end
	local message = listMessage(MT)
	show(list.list, message == nil)
	show(view.message, message ~= nil)
	if message then
		view.message:SetWidth(width - 8)
		setText(view.message, message)
	else
		list:Draw()
	end
	if foot then drawFooter(view, text, token, width, short) end
end

---------------------------------------------------------------------------------------------------------------------
-- Geometry (as the Monitor window's, UI/Window.lua)
---------------------------------------------------------------------------------------------------------------------
local function size()
	local saved = get(SIZE_PATH) or MobWindow.DEFAULT_SIZE
	return saved.w, saved.h
end

-- Beside the Monitor window: on its right, or on its left where the screen ends.
local function besideMonitor(f)
	local sw, sh = Geometry.ScreenSize(f)
	if not sw then return nil end
	local mw, mh = Window.Size("compact")
	local left, top = Window.Rect(get("char.ui.pos"), mw, mh, sw, sh)
	local w = f:GetWidth()
	local x = left + mw + MobWindow.GAP
	if x + w > sw then x = left - w - MobWindow.GAP end
	x, top = Window.Clamp(x, top, w, f:GetHeight(), sw, sh)
	return { point = "TOPLEFT", relativePoint = "BOTTOMLEFT", x = x, y = top }
end

local function place(f)
	MobWindow.placing = true
	scale = get("char.ui.scale") or 1
	f:SetScale(scale)
	Geometry.ForgetHeight(f)
	local lim = ns.Config.SIZES.mobs
	if f.SetResizeBounds then f:SetResizeBounds(lim.minW, lim.minH, lim.maxW, lim.maxH) end
	f:SetSize(size())
	Geometry.Anchor(f, get(POS_PATH) or besideMonitor(f))
	Geometry.RememberHome(f)
	Geometry.KeepOnScreen(f)
	MobWindow.placing = false
end

local function stopMoving(f)
	if not f.moving then return end
	f.moving = false
	f:StopMovingOrSizing()
	local pos = Geometry.CurrentPos(f)
	Geometry.RememberHome(f)
	if pos then
		-- with auto height the saved place is the top-left corner (as UI/Window.lua)
		if f.homeTop and MobWindow.AutoHeight() and not pos.point:find("TOP", 1, true) then
			pos = { point = "TOPLEFT", relativePoint = "BOTTOMLEFT", x = f.homeLeft, y = f.homeTop }
			Geometry.Anchor(f, pos)
		end
		save(POS_PATH, pos)
	end
	MobWindow.Redraw()
end

local function stopSizing(f)
	if not f.sizing then return end
	f.sizing = false
	f:StopMovingOrSizing()
	local pos = Geometry.CurrentPos(f)
	if MobWindow.AutoHeight() then
		-- the grip clicked and released where it was: the height goes on following the rows
		if abs(f:GetWidth() - (f.sizingW or 0)) < 0.5 and abs(f:GetHeight() - (f.sizingH or 0)) < 0.5 then
			MobWindow.Redraw()
			return
		end
		Geometry.ForgetHeight(f)
		if not save(AUTO_PATH, false) then autoOverride = false end
	end
	save(SIZE_PATH, { w = f:GetWidth(), h = f:GetHeight() })
	local saved = get(SIZE_PATH)
	if saved and not (config() and config():IsReadOnly("char")) then f:SetSize(saved.w, saved.h) end
	if pos then save(POS_PATH, pos) end
	Geometry.RememberHome(f)
	MobWindow.Redraw()
end

local function refreshLock(f)
	local locked = Window:IsLocked()
	f.title.lock.icon:SetTexCoord(Assets.IconCoords(locked and "lock" or "unlock"))
	f.grip:SetShown(not locked)
end

---------------------------------------------------------------------------------------------------------------------
-- Building
---------------------------------------------------------------------------------------------------------------------
local function footerTip(view)
	if demoOn() then return L.MON_DEMO_TIP end
	local lines = { title = false }   -- sentences, all alike
	local text = view.footerFull or view.quality.shownText
	if text and (view.footerFull or view.footerCut or Theme.MarksMode() == "icons") then lines[1] = text end
	if inCombat() then FocusList.ReachLines(lines) end
	if #lines > 0 then return lines end
	return nil
end

local function buildView(f)
	local view = CreateFrame("Frame", nil, f)
	view:SetPoint("TOPLEFT", f, "TOPLEFT", ThreatList.PAD_X,
		-(Widgets.TITLE_HEIGHT_COMPACT + ThreatList.PAD_TOP))
	view:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -ThreatList.PAD_X, ThreatList.PAD_BOTTOM)
	view.redraws = 0
	view.Redraw = function() MobWindow.Redraw() end   -- the list asks after a click
	view.focus = FocusList.Build(view, { listOnly = true })

	view.message = Theme.NewText(view, "BodyMedium", "text-2")
	view.message:SetJustifyH("CENTER")
	if view.message.SetWordWrap then view.message:SetWordWrap(true) end
	view.message:SetPoint("CENTER", view, "CENTER", 0, 8)

	local footer = CreateFrame("Frame", nil, view)
	footer:SetHeight(ThreatList.FOOTER_HEIGHT)
	footer:SetPoint("BOTTOMLEFT", view, "BOTTOMLEFT", 0, 0)
	footer:SetPoint("BOTTOMRIGHT", view, "BOTTOMRIGHT", 0, 0)
	footer:EnableMouse(true)
	view.footer = footer
	view.quality = Theme.NewText(footer, "RowMono", "text-3")
	view.quality.token = "text-3"
	view.quality:SetJustifyH("LEFT")
	if view.quality.SetWordWrap then view.quality:SetWordWrap(false) end
	view.quality:SetPoint("LEFT", footer, "LEFT", 0, 0)
	local stale = footer:CreateTexture(nil, "ARTWORK")   -- made with the view: nothing is made in a fight
	stale:SetTexture(Assets.textures.icons.path)
	stale:SetTexCoord(Assets.IconCoords("stale"))
	stale:SetSize(10, 10)
	Theme.Tint(stale, "warn")
	stale:SetPoint("LEFT", footer, "LEFT", 0, 0)
	stale:Hide()
	view.staleIcon = stale
	Widgets.Tooltip.Attach(footer, function() return footerTip(view) end, "TOP")
	return view
end

local function build()
	local f = CreateFrame("Frame", MobWindow.NAME, Compat.UIParent())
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
	skin.parts = Theme.Panel(skin, { radius = Window.RADIUS.compact, fill = "surface-1", border = "border",
		shadow = true, shadowAlpha = 0.35, highlight = true })
	f.skin = skin

	local bar = Widgets.TitleBar(f, { compact = true, title = L.WINDOW_TITLE_MOBS, closeLabel = L.WINDOW_CLOSE,
		onClose = function() MobWindow.Close() end })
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

	f.view = buildView(f)
	f.follows = function() return MobWindow.AutoHeight() end
	f.redraw = function() MobWindow.Redraw() end
	Window.Grip(f, stopSizing)
	Widgets.CloseOnEscape(f)

	f:SetScript("OnSizeChanged", function() MobWindow.Redraw() end)
	f:SetScript("OnShow", function() MobWindow.Redraw() end)
	f:SetScript("OnHide", function(self)
		stopMoving(self)
		stopSizing(self)
		Geometry.ForgetHeight(self)
		-- hidden with the whole interface it is still "shown"; hidden by us the player's choice is not touched
		if not self:IsShown() and not MobWindow.hiding then
			choose(false)           -- Esc
			updateWants()
			Window:RefreshMobs()
		end
	end)
	return f
end

function MobWindow.Frame()
	if not MobWindow.frame then
		local f = build()
		MobWindow.frame = f
		place(f)
		refreshLock(f)
	end
	return MobWindow.frame
end

---------------------------------------------------------------------------------------------------------------------
-- Public functions (the *Mobs* button, the pull bar, /atw focus)
---------------------------------------------------------------------------------------------------------------------
-- Shows or hides the window as it should be now, and draws it.
function MobWindow.Apply()
	updateWants()
	local f = MobWindow.frame
	if MobWindow.Wanted() and not MobWindow.Concealed() then
		f = MobWindow.Frame()
		if f:IsShown() then
			MobWindow.Redraw()
		else
			f:Show()
			-- shown by itself, not asked for: the player's windows close first (M18.11)
			if not asked then Widgets.EscapeUnder(f) end
		end
	elseif f and f:IsShown() then
		MobWindow.hiding = true
		f:Hide()
		MobWindow.hiding = false
	end
	asked = nil
	Window:RefreshMobs()
end

-- The player asks for the window: left open, and in a fight what zero-clutter had taken out comes back.
local function ask()
	asked = true
	choose(true)
	if ns.Clutter and ns.Clutter.inCombat and FocusList.Available() then ns.Clutter.Return("focus", "click") end
end

-- Opens the window, or brings it to the front. Returns false when the setting is off or other mobs are not tracked.
function MobWindow.Open()
	if not MobWindow.Separate() or not FocusList.Available() then return false end
	ask()
	MobWindow.Apply()
	local f = MobWindow.frame
	if f and f:IsShown() then
		if f.Raise then f:Raise() end
		Widgets.EscapeFront(f)
	end
	return true
end

function MobWindow.Close()
	choose(false)
	MobWindow.Apply()
end

function MobWindow.Toggle()
	if MobWindow.IsShown() then MobWindow.Close() return false end
	return MobWindow.Open()
end

-- After /atw reset (UI/Window.lua): the place and the size of the defaults.
function MobWindow.Reset()
	autoOverride = nil
	if MobWindow.frame then
		place(MobWindow.frame)
		MobWindow.Redraw()
	end
end

function MobWindow.DebugLines()
	local f, pos = MobWindow.frame, get(POS_PATH)
	local w, h = 0, 0
	if f then w, h = f:GetWidth(), f:GetHeight() end
	return {
		("setting %s, left open %s, shown %s, concealed %s"):format(MobWindow.Separate() and "on" or "off",
			MobWindow.Chosen() and "yes" or "no", MobWindow.IsShown() and "yes" or "no",
			MobWindow.Concealed() and "yes" or "no"),
		("size %d x %d, auto height %s, position %s"):format(w, h, MobWindow.AutoHeight() and "on" or "off",
			pos and ("%s %.0f %.0f"):format(pos.point, pos.x, pos.y) or "beside the monitor"),
	}
end

---------------------------------------------------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------------------------------------------------
local function onConfigChanged(path)
	if type(path) ~= "string" then return end
	if path == WINDOW_PATH then
		autoOverride = nil
		if MobWindow.Separate() then ask() end   -- turned on: the window is there to be seen
		MobWindow.Apply()
		return
	end
	if MobWindow.saving then return end
	local f = MobWindow.frame
	if path == SHOWN_PATH then
		choice = nil
		MobWindow.Apply()
	elseif path == AUTO_PATH or path == POS_PATH or path == SIZE_PATH then
		if path == AUTO_PATH then autoOverride = nil end
		if f then
			place(f)
			MobWindow.Redraw()
		end
	elseif path == "char.ui.locked" then
		if f then
			stopMoving(f)
			stopSizing(f)
			refreshLock(f)
		end
	elseif path == "char.ui.scale" then
		-- the saved offsets are in the units of the window: converted, so that the window stays where it is
		local old, new = scale, get("char.ui.scale") or 1
		local pos = get(POS_PATH)
		if pos then
			save(POS_PATH, { point = pos.point, relativePoint = pos.relativePoint, x = pos.x * old / new,
				y = pos.y * old / new })
		end
		scale = new
		if f then
			place(f)
			MobWindow.Redraw()
		end
	elseif path == "char.ui.maxRows" then
		if f then Geometry.ForgetHeight(f) end
		MobWindow.Redraw()
	elseif path == "account.settings.mobs.enabled" then
		MobWindow.Apply()
	elseif path:find("^account%.settings%.") then
		MobWindow.Redraw()
	end
end

if ns.Bus then
	local Bus = ns.Bus
	Bus.On("CONFIG_LOADED", function()
		choice, autoOverride = nil, nil
		scale = get("char.ui.scale") or 1
		if MobWindow.frame then
			place(MobWindow.frame)
			refreshLock(MobWindow.frame)
			MobWindow.Apply()
		end
	end)
	Bus.On("CONFIG_CHANGED", onConfigChanged)
	-- the Data modules have run already, and so has UI/FocusList.lua (TOC order); Data/Clutter.lua listens from login,
	-- so what it decides for a fight arrives as CLUTTER_CHANGED
	for _, event in ipairs({ "COMBAT_STARTED", "COMBAT_ENDED", "DEMO_CHANGED", "CLUTTER_CHANGED" }) do
		Bus.On(event, MobWindow.Apply)
	end
	Bus.On("LAST_FIGHT_AGED", function()
		local f = MobWindow.frame
		if f and f.view.aging and f:IsVisible() then MobWindow.Redraw() end
	end)
	for _, event in ipairs({ "MOBS_UPDATED", "PIN_CHANGED", "THEME_CHANGED" }) do
		Bus.On(event, MobWindow.Redraw)
	end
	Bus.On("DISPLAY_CHANGED", function()
		local f = MobWindow.frame
		if not f then return end
		if f.autoH then place(f) MobWindow.Redraw() else Geometry.KeepOnScreen(f) end
	end)
end

-- At login the window is as the character left it (after the Monitor window, TOC order).
if ns.OnEnable then
	ns.OnEnable(function()
		if ns.addon and featureOn("multitarget") then
			ns.addon:AddDebugSection("Mob window", MobWindow.DebugLines)
		end
		MobWindow.Apply()
	end)
end

if ns.addon then ns.addon.MobWindow = MobWindow end
