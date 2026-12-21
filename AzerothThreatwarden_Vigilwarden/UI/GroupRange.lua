-- GroupRange (the module's part *group*): a small label over each frame of the game's party and raid with the distance
-- band of that member (M22.4, SPEC-11 §12.4, ui-style §3.14, issue #217; ADR 0021). Lua 5.1; ordinary unprotected frames
-- of the addon only, never the mouse, no animation. Threatwarden's own.
--
-- The data are the core's (Data/GroupRange.lua: a band or unknown per member, never a number of yards as an exact
-- distance). The label says the band, or *?* when there is none; no colour judges the distance (GD-05). A member who is
-- disconnected, the player and, in combat, a character with nothing to ask have no label at all.
--
-- Where the label goes is the player's choice (`settings.vigil.group.place`, SPEC-11 §12.4): *bar* (the default), the text
-- alone, white with a black outline, over the power bar of the game's frame, vertically centred in it and no taller; *below*,
-- the small dark label under the frame's bottom edge (where another frame lies directly under it, that label takes *bar*
-- instead); *corner*, the small dark label inside the frame's top right corner, below the heatmap's badge.
--
-- The game's frames are secure code and are never touched (ADR 0021): Compat.RaidFrames.Collect only reads their unit,
-- rectangle and power bar, out of combat, the classic party frames included, and this file copies the rectangles into its own
-- detached overlay, `AzerothThreatwardenGroupRange` on UIParent, with a pool of up to 40 labels made the first time they are
-- needed, each at absolute coordinates of the overlay. A frame whose power bar could not be read gets a fixed strip of STRIP
-- points at its bottom, scaled as the frame is. The positions are copied out of combat at the changes of the group
-- and of the screen, at the end of a fight and every REFRESH seconds in a group (a tick of its own); a roster or screen
-- change in combat may have moved the frames, so every label hides until the fight ends (GD-04). Never in the demo.
--
-- It works while the part is on (Vigil.PartOn: the switches `vigilwarden`, `groupdistance` and `rangebands`,
-- `settings.vigil.enabled` and `.group.enabled`): GroupRange.Want. Turning it on only marks and starts the tick: the frames
-- are read by the tick, never in the frame of the setting.
--
-- Bus: listens GROUP_RANGE_UPDATED, COMBAT_STARTED, COMBAT_ENDED, GROUP_CHANGED, DISPLAY_CHANGED, ENTERING_WORLD,
-- DEMO_CHANGED, THEME_CHANGED, CONFIG_CHANGED (the place: it applies at once, in combat to the positions already copied),
-- only while the part works. Game events: GROUP_ROSTER_UPDATE and
-- COMPACT_UNIT_FRAME_PROFILES_LOADED, registered only while it works.
local _, mod = ...
local ns = mod and mod.ns
if not ns then return end

local L, Theme, Compat, GroupRange, RangeBands = ns.L, ns.Theme, ns.Compat, ns.GroupRange, ns.RangeBands
local pairs, max, min = pairs, math.max, math.min

local Labels = {}
Labels.NAME = "AzerothThreatwardenGroupRange"
Labels.CONSUMER = "labels"
Labels.TICK = "grouprange.copy"
Labels.REFRESH = 2                                   -- seconds between two copies of the positions
Labels.HEIGHT, Labels.PAD, Labels.INSET = 14, 4, 2   -- the dark label (*below*, *corner*), 2 points in from the right edge
Labels.BAR_PAD = 4                                   -- *bar*: the text, from the frame's right edge
Labels.STRIP = 8                                     -- *bar* without a bar to read: this tall at the frame's bottom (the game's own)
Labels.CORNER_DROP = 7                               -- *corner*: from the frame's top edge down, clear of the heatmap's badge
Labels.PLACE_PATH = "account.settings.vigil.group.place"
Labels.MIN_WIDTH, Labels.MIN_HEIGHT = 60, 24         -- a smaller frame has no label
Labels.ALPHA = 0.85                                  -- of its `bg`
Labels.MAX = Compat.RaidFrames.MAX

-- Reasons of GroupRange.Of that show no label at all; any other one without a band is *?*.
local HIDE = { none = true, offline = true, pending = true, ["no-spells"] = true, combat = true, off = true,
	solo = true, role = true }

Labels.stats = { copies = 0, draws = 0, suspensions = 0 }
local stats = Labels.stats

local running = false
local overlay = nil
local labels = {}                 -- the pool, one per place
local places = { count = 0 }      -- Compat.RaidFrames.Collect's output, reused
local suspended = false           -- the frames may have moved in combat: hidden until they are copied again
local copiedAt = nil
local events = nil                -- the AceEvent object, made at the first start

local function inCombat() return (ns.addon ~= nil and ns.addon.inCombat == true) or Compat.InCombatLockdown() end

local function demoing()
	local Demo = ns.Demo
	return Demo ~= nil and Demo.IsActive ~= nil and Demo.IsActive() == true
end

local function newLabel(i)
	local label = CreateFrame("Frame", nil, overlay)
	label:EnableMouse(false)
	label:SetHeight(Labels.HEIGHT)
	label.fill = Theme.Slice(label, "rr_fill_4", "bg", "BACKGROUND", Labels.ALPHA)
	label.fill:SetAllPoints(label)
	label.text = Theme.NewText(label, "Small", "text-1", "OVERLAY")
	label.text:SetPoint("CENTER", label, "CENTER", 0, 0)
	label.style, label.pad = "box", Labels.PAD   -- "box": the dark label; "bar": the text alone over the power bar
	label:Hide()
	labels[i] = label
	return label
end

local function ensureOverlay()
	if overlay then return overlay end
	local parent = Compat.UIParent()
	if not parent then return nil end
	overlay = CreateFrame("Frame", Labels.NAME, parent)
	overlay:SetAllPoints(parent)
	overlay:SetFrameStrata("MEDIUM")
	overlay:EnableMouse(false)
	Labels.frame = overlay
	return overlay
end

local function hideLabel(label)
	if label:IsShown() then label:Hide() end
end

local function hideAll()
	for i = 1, #labels do hideLabel(labels[i]) end
end

local function sized(label)
	label:SetWidth(label.text:GetStringWidth() + 2 * label.pad)
end

-- The two looks of a label, written only when the label changes from one to the other: the dark box with `Small` in
-- `text-1` (`text-3` for *?*), or the text alone in white with the font's black outline (no box, no token).
local function dress(label, style)
	label.style = style
	if style == "bar" then
		label.fill:Hide()
		label.pad = 0
		label.text:SetFontObject(Theme.Font("SmallOutline"))
		label.text.fontId = "SmallOutline"
		Theme.TextWhite(label.text)
	else
		label.fill:Show()
		label.pad = Labels.PAD
		label.text:SetFontObject(Theme.Font("Small"))
		label.text.fontId = "Small"
		Theme.Text(label.text, label.lo and "text-1" or "text-3")
	end
	if label.drawn then sized(label) end
end

-- One label says `lo`, `hi` (nil: unknown); only what changed is written.
local function say(label, lo, hi)
	if label.drawn and label.lo == lo and label.hi == hi then return end
	label.lo, label.hi, label.drawn = lo, hi, true
	stats.draws = stats.draws + 1
	label.text:SetText(lo and RangeBands.Text(lo, hi) or L.VIGIL_GROUP_UNKNOWN)
	if label.style == "box" then Theme.Text(label.text, lo and "text-1" or "text-3") end
	sized(label)
end

-- The place the player chose, the default when the saved value is none of the three.
local function chosen()
	local value = ns.Config and ns.Config:Get(Labels.PLACE_PATH)
	if value == "bar" or value == "below" or value == "corner" then return value end
	return ns.Config.VIGIL_DEFAULTS.group.place
end

-- Whether the label *below* the place `i` would cover nothing: no other collected frame meets the strip of HEIGHT points
-- under its bottom edge, and the strip is on the screen. Judged on the frame's whole width, so that it does not depend on
-- the words, and with half a point of room for the rounding of the scaled rectangles.
local function roomBelow(i)
	local p = places[i]
	local floor = p.bottom - Labels.HEIGHT
	if floor < 0 then return false end
	local right = p.left + p.width
	for j = 1, places.count do
		if j ~= i then
			local q = places[j]
			if q.left < right - 0.5 and q.left + q.width > p.left + 0.5 and q.bottom < p.bottom - 0.5
				and q.bottom + q.height > floor then
				return false
			end
		end
	end
	return true
end

-- Puts the label `i` at its place for the copied rectangle: the chosen place, or *bar* for a *below* label that would
-- cover another frame (SPEC-11 §12.4).
local function fit(label, i, place, want)
	local mode = want
	if mode == "below" and not roomBelow(i) then mode = "bar" end
	local style = mode == "bar" and "bar" or "box"
	if label.style ~= style then dress(label, style) end
	label:ClearAllPoints()
	local right = place.left + place.width
	if mode == "bar" then
		-- over the power bar read out of combat, or the fixed strip at the bottom of the frame, scaled as the frame is
		local bottom, height = place.barBottom, place.barHeight
		if not bottom then bottom, height = place.bottom, Labels.STRIP * (place.scale or 1) end
		local high = min(Labels.HEIGHT, height)
		label:SetHeight(high)
		label:SetPoint("BOTTOMRIGHT", overlay, "BOTTOMLEFT", right - Labels.BAR_PAD, bottom + (height - high) / 2)
	elseif mode == "below" then
		label:SetHeight(Labels.HEIGHT)
		label:SetPoint("TOPRIGHT", overlay, "BOTTOMLEFT", right - Labels.INSET, place.bottom)
	else
		label:SetHeight(Labels.HEIGHT)
		label:SetPoint("TOPRIGHT", overlay, "BOTTOMLEFT", right - Labels.INSET,
			place.bottom + place.height - Labels.CORNER_DROP)
	end
	label.mode = mode
end

-- Lays every label out again on the rectangles already copied (a change of the place needs no new read).
function Labels.Arrange()
	if not overlay then return end
	local want = chosen()
	for i = 1, places.count do
		local label = labels[i]
		if label then fit(label, i, places[i], want) end
	end
end

-- Brings every label up to date with the data.
function Labels.Paint()
	if not running or not overlay then return end
	if suspended or demoing() or GroupRange.Reason() then
		hideAll()
		return
	end
	for i = 1, places.count do
		local label, place = labels[i], places[i]
		if label then
			local shown = false
			if place.width >= Labels.MIN_WIDTH and place.height >= Labels.MIN_HEIGHT then
				local lo, hi, why = GroupRange.Of(place.unit)
				if lo or not HIDE[why] then
					say(label, lo, hi)
					shown = true
				end
			end
			if shown then
				if not label:IsShown() then label:Show() end
			else
				hideLabel(label)
			end
		end
	end
end

-- Copies the rectangles of the game's frames into the labels. Returns true when it copied (false in combat).
function Labels.Copy()
	if not running or inCombat() then return false end
	local count, state = Compat.RaidFrames.Collect(places, true)
	if state == "combat" then return false end
	stats.copies = stats.copies + 1
	copiedAt, suspended = Compat.Now(), false
	GroupRange.SetFrames(state)
	if not ensureOverlay() then return false end
	overlay:Show()
	for i = 1, count do
		if not labels[i] then newLabel(i) end
	end
	Labels.Arrange()
	for i = count + 1, #labels do hideLabel(labels[i]) end
	Labels.Paint()
	return true
end

-- A change that moves the frames: copied again at once out of combat, hidden until the end in combat.
local function moved()
	if not running then return end
	if inCombat() then
		if not suspended then
			suspended = true
			stats.suspensions = stats.suspensions + 1
		end
		hideAll()
	else
		Labels.Copy()
	end
end

local function tick()
	if not running or inCombat() or GroupRange.Reason() then return end
	local now = Compat.Now()
	if copiedAt == nil or now - copiedAt >= Labels.REFRESH - 1e-6 then Labels.Copy() end
end

-- The copy tick runs while the part works, out of combat and in a group.
local function schedule()
	local Scheduler = ns.Scheduler
	local want = running and not inCombat() and Compat.Group.InGroup()
	if want then
		if not Scheduler.IsRunning(Labels.TICK) then Scheduler.Start(Labels.TICK, 1, tick) end
	elseif Scheduler.IsRunning(Labels.TICK) then
		Scheduler.Stop(Labels.TICK)
	end
end

local function fought()
	if ns.Scheduler.IsRunning(Labels.TICK) then ns.Scheduler.Stop(Labels.TICK) end
	Labels.Paint()
end

local function ended()
	Labels.Copy()
	schedule()
end

local function regrouped()
	moved()
	schedule()
end

local function repaint()
	for i = 1, #labels do labels[i].drawn = false end
	Labels.Paint()
end

-- The place changed (or every setting did: a reset, another profile): at once, on the positions already copied.
local function configured(path)
	if path == Labels.PLACE_PATH or path == "account.settings" or path == "account.settings.vigil"
		or path == "account.settings.vigil.group" then
		Labels.Arrange()
		Labels.Paint()
	end
end

local BUS = {
	GROUP_RANGE_UPDATED = Labels.Paint, DEMO_CHANGED = Labels.Paint, THEME_CHANGED = repaint, CONFIG_CHANGED = configured,
	COMBAT_STARTED = fought, COMBAT_ENDED = ended,
	GROUP_CHANGED = regrouped, DISPLAY_CHANGED = moved, ENTERING_WORLD = moved,
}

local function onGameEvent() regrouped() end

local function watch(on)
	if not events then
		local AceEvent = LibStub and LibStub("AceEvent-3.0", true)
		if not AceEvent then return end
		events = {}
		AceEvent:Embed(events)
	end
	if on then
		events:RegisterEvent("GROUP_ROSTER_UPDATE", onGameEvent)                 -- PartyInfo in the dump
		events:RegisterEvent("COMPACT_UNIT_FRAME_PROFILES_LOADED", onGameEvent)  -- CompactUnitFrames in the dump
	else
		events:UnregisterEvent("GROUP_ROSTER_UPDATE")
		events:UnregisterEvent("COMPACT_UNIT_FRAME_PROFILES_LOADED")
	end
	if ns.Diagnostics then ns.Diagnostics.WatchActions(on, "grouprange") end
end

function Labels.Start()
	if running then return end
	running, suspended, copiedAt = true, false, nil
	for event, fn in pairs(BUS) do ns.Bus.On(event, fn) end
	watch(true)
	GroupRange.Want(Labels.CONSUMER, true)
	schedule()
end

function Labels.Stop()
	if not running then return end
	running = false
	for event, fn in pairs(BUS) do ns.Bus.Off(event, fn) end
	watch(false)
	GroupRange.Want(Labels.CONSUMER, false)
	schedule()
	hideAll()
	if overlay then overlay:Hide() end
	places.count = 0
end

-- Words and counts only (SPEC-11 §3.7).
function Labels.DebugLines()
	local shown = 0
	for i = 1, #labels do if labels[i]:IsShown() then shown = shown + 1 end end
	local age = copiedAt and ("%.1f s ago"):format(max(Compat.Now() - copiedAt, 0)) or "not yet"
	local bars = Compat.RaidFrames.memberStats
	return { ("group labels: %d shown (%d made); positions copied %d times, last %s; hidden for a change in combat: %s (%d)")
		:format(shown, #labels, stats.copies, age, suspended and "yes" or "no", stats.suspensions),
		("group labels: place %s; power bars read %d, fixed strips %d"):format(chosen(), bars.bars, bars.strips) }
end

mod.group = Labels
mod.view.AddPart("group", Labels)
