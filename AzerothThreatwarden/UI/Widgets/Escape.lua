-- Escape: one press closes one window of the addon (M18.11, ADR 0040). The game hides every shown frame named in
-- UISpecialFrames at once (azeroth-kit client-facts I8, seen in the game), so only one frame of ours is in that list: a
-- stand-in that shows nothing, there while a window of ours is open. When the game hides it, the top window closes, and
-- the stand-in comes back on the next frame. The idea is that of azeroth-kit ADR 0007 (its `Keys`), written small here:
-- the kit replaces it. Lua 5.1; no game API is named (ARC-02): CreateFrame and Core/Compat.lua.
--
--   Widgets.CloseOnEscape(frame, level)  follows `frame`: while shown it is one of those Escape closes. `level`: 1 a window
--                                        (default), 2 Settings (it lies over the windows), 3 a dialog or a box, 4 a menu
--   Widgets.EscapeFront(frame)           asked for again while open: the first to close in its level
--   Widgets.EscapeUnder(frame)           it opened by itself: the last to close in its level
--
-- The higher level goes first; in a level, the window opened last. A small child frame of each window hears it show and
-- hide, so no SetScript of the window's owner takes that away.
local _, ns = ...

local Widgets, Compat = ns.Widgets, ns.Compat
local pairs = pairs

local NAME = "AzerothThreatwardenEscape"
local open = {}                  -- window -> { n, level, closed }
local newest, oldest = 0, 0
local standIn, own, waiting

local function top()
	local best, found
	for frame, e in pairs(open) do
		if frame:IsVisible() and (not found or e.level > found.level or e.level == found.level and e.n > found.n) then
			best, found = frame, e
		end
	end
	return best
end

local function refresh()
	if waiting then return end   -- not shown again inside the game's own loop: a second pass would close a second window
	if top() then
		if not standIn:IsShown() then standIn:Show() end
	elseif standIn:IsShown() then
		own = true
		standIn:Hide()
		own = false
	end
end

-- The stand-in went: by the game (Escape), unless we hid it or the whole interface did (it is then still "shown").
local function pressed()
	if own or waiting or standIn:IsShown() then return end
	local frame = top()
	if not frame then return end
	waiting = true
	frame:Hide()
	local function back()
		waiting = false
		refresh()
	end
	if not Compat.After(0, back) then back() end
end

local function makeStandIn()
	standIn = CreateFrame("Frame", NAME, Compat.UIParent())
	standIn:Hide()
	standIn:SetScript("OnHide", pressed)
	Compat.CloseOnEscape(NAME)
end

function Widgets.CloseOnEscape(frame, level)
	if not standIn then makeStandIn() end
	local entry = { n = 0, level = level or 1, closed = true }
	open[frame] = entry
	local function shown()
		if entry.closed then
			newest, entry.closed = newest + 1, false
			entry.n = newest
		end
		refresh()
	end
	local watch = CreateFrame("Frame", nil, frame)
	watch:SetScript("OnShow", shown)
	watch:SetScript("OnHide", function()
		if not frame:IsShown() then entry.closed = true end   -- hidden with the interface, it keeps its place
		refresh()
	end)
	if frame:IsVisible() then shown() end
end

function Widgets.EscapeFront(frame)
	local entry = open[frame]
	if not entry then return end
	newest = newest + 1
	entry.n = newest
end

function Widgets.EscapeUnder(frame)
	local entry = open[frame]
	if not entry then return end
	oldest = oldest - 1
	entry.n = oldest
end
