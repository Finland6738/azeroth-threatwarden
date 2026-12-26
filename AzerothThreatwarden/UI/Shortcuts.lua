-- Shortcuts: the monitor, the latest report, the latest replay and Settings with a click, without a command (M8.4b,
-- SPEC-03 §4.6, §4.8). Lua 5.1; no game API is named here (ARC-02). Threatwarden's own.
--
-- The menu is the addon's own (Widgets.Menu: no UIDropDownMenu or any other menu of the game, which would taint). The
-- minimap button and the Addon Compartment entry open it with a right click (UI/Launcher.lua); the *Last fight* button
-- of the Monitor tab (UI/ThreatList.lua) and the end-of-fight notice (UI/CoachStrip.lua) open a report through it.
--
--   Shortcuts.Report()        the id of the latest finished recording, or nil and why (a text, and a second line)
--   Shortcuts.Replay()        the same for the replay (`replay` and `timeline` switches)
--   Shortcuts.OpenMonitor() / OpenReport(id) / OpenReplay(id) / OpenSettings()
--   Shortcuts.MenuItems()     the four entries (three without the Monitor window, M23.4); an entry without data is disabled and its tooltip says why
--   Shortcuts.ShowMenu(anchor)  under `anchor`; without one (the Addon Compartment) where the pointer is
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local Shortcuts = {}
ns.Shortcuts, ns.modules.Shortcuts = Shortcuts, Shortcuts

local L, Widgets, Compat = ns.L, ns.Widgets, ns.Compat

-- The version that brought each part: what a part switched off says (as its command does).
Shortcuts.REPORTS_VERSION, Shortcuts.REPLAY_VERSION = "v0.4.0", "v0.5.0"

local function on(name) return ns.Features ~= nil and ns.Features.On(name) end

-- The function the player turned off in the Features page that stops `id`, as CMD_FEATURE_OFF says it, or nil (M23.4b).
local function offByPlayer(id)
	local G = ns.ReportGates
	local off = G and G.PlayerOff(id)
	if not off then return nil end
	return L.CMD_FEATURE_OFF:format(L[ns.FeatureToggles.Get(off).labelKey])
end
Shortcuts.OffText = offByPlayer

local function sayOff(id)
	local text = offByPlayer(id)
	if text and ns.addon then ns.addon:Print(text) end
	return text ~= nil
end

-- The latest finished recording, or nil, the reason and, where there is one, why nothing is recorded.
local function latest()
	local Storage = ns.Storage
	local id, recording
	if Storage then id, recording = Storage.Latest() end
	if id then return id end
	if recording then return nil, L.SHORTCUT_RECORDING end
	return nil, L.SHORTCUT_NONE, ns.Reports and ns.Reports.EmptyReason() or nil
end

function Shortcuts.Report()
	if not on("reports") then return nil, L.CMD_LATER:format(Shortcuts.REPORTS_VERSION) end
	local off = offByPlayer("reports")
	if off then return nil, off end
	return latest()
end

function Shortcuts.Replay()
	if not on("replay") or not on("timeline") then return nil, L.CMD_LATER:format(Shortcuts.REPLAY_VERSION) end
	local off = offByPlayer("replay")
	if off then return nil, off end
	return latest()
end

function Shortcuts.OpenMonitor()
	if not ns.Window then return false end
	ns.Window:Open()
	ns.Window:SelectTab("monitor")
	return true
end

-- The Reports tab on the recording `id` (nil: the latest finished one).
function Shortcuts.OpenReport(id)
	if sayOff("reports") then return false end
	id = id or Shortcuts.Report()
	if not id or not on("reports") or not ns.Window then return false end
	ns.Window:Open()
	if ns.Reports then ns.Reports.ShowPage("recordings") end
	ns.Window:SelectTab("reports")
	if ns.Bus then ns.Bus.Emit("REPORT_REQUESTED", id) end
	return true
end

-- The replay window on the recording `id` (nil: the latest finished one).
function Shortcuts.OpenReplay(id)
	if sayOff("replay") then return false end
	id = id or Shortcuts.Replay()
	if not id or not on("replay") or not on("timeline") then return false end
	if ns.Bus then ns.Bus.Emit("REPLAY_REQUESTED", id, nil) end
	return true
end

-- The Settings window; the Monitor window stays as it is (M11.1c).
function Shortcuts.OpenSettings()
	if not ns.SettingsWindow then return false end
	return ns.SettingsWindow.Open("settings") ~= nil
end

-- An entry that needs a recording: disabled without one, with the reason in its tooltip.
local function recorded(label, find, open)
	local id, why, more = find()
	if id then return { text = label, onClick = function() open(id) end } end
	return { text = label, disabled = true, tip = { label, why, more, tokens = { [3] = "text-2" } } }
end

-- The entry of a function the player turned off is not there (M23.4, M23.4b, SPEC-03 §8.5): with the Monitor window off a
-- click on the button itself opens Reports, or the Features page.
function Shortcuts.MenuItems()
	local W = ns.Window
	local items = {}
	if not (W and W.MonitorWanted and not W.MonitorWanted()) then
		items[1] = { text = L.TAB_MONITOR, onClick = Shortcuts.OpenMonitor }
	end
	if not offByPlayer("reports") then
		items[#items + 1] = recorded(L.MENU_LAST_REPORT, Shortcuts.Report, Shortcuts.OpenReport)
	end
	if not offByPlayer("replay") then
		items[#items + 1] = recorded(L.MENU_LAST_REPLAY, Shortcuts.Replay, Shortcuts.OpenReplay)
	end
	items[#items + 1] = { text = L.TAB_SETTINGS, onClick = Shortcuts.OpenSettings }
	return items
end

function Shortcuts.ShowMenu(anchor)
	local items = Shortcuts.MenuItems()
	if anchor then return Widgets.Menu.Show(anchor, items) end
	-- no frame to hang it on (the compartment's list closes with the click): at the pointer, else in the middle
	local parent = Compat.UIParent()
	local x, y = Compat.CursorPosition()
	local scale = parent and parent.GetEffectiveScale and parent:GetEffectiveScale()
	if not x or not scale or scale <= 0 then
		x, y, scale = (parent:GetWidth() or 0) / 2, (parent:GetHeight() or 0) / 2, 1
	end
	return Widgets.Menu.Show(parent, items, x / scale, y / scale)
end

if ns.addon then ns.addon.Shortcuts = Shortcuts end
