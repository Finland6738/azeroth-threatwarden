-- GroupRange (the module's part *group*): a small label over each frame of the game's party and raid with the distance
-- band of that member (M22.4, SPEC-11 §12.4, ui-style §3.14, issue #217; ADR 0021). Lua 5.1; ordinary unprotected frames
-- of the addon only, never the mouse, no animation. Threatwarden's own.
--
-- The data are the core's (Data/GroupRange.lua: a band or unknown per member, never a number of yards as an exact
-- distance). The label says the band, or *?* when there is none; no colour judges the distance (GD-05). A member who is
-- disconnected, the player and, in combat, a character with nothing to ask have no label at all.
--
-- The game's frames are secure code and are never touched (ADR 0021): Compat.RaidFrames.Collect only reads their unit and
-- rectangle, out of combat, the classic party frames included, and this file copies the rectangles into its own detached
-- overlay, `AzerothThreatwardenGroupRange` on UIParent, with a pool of up to 40 labels made the first time they are
-- needed, each at absolute coordinates of the overlay. The positions are copied out of combat at the changes of the group
-- and of the screen, at the end of a fight and every REFRESH seconds in a group (a tick of its own); a roster or screen
-- change in combat may have moved the frames, so every label hides until the fight ends (GD-04). Never in the demo.
--
-- It works while the part is on (Vigil.PartOn: the switches `vigilwarden`, `groupdistance` and `rangebands`,
-- `settings.vigil.enabled` and `.group.enabled`): GroupRange.Want. Turning it on only marks and starts the tick: the frames
-- are read by the tick, never in the frame of the setting.
--
-- Bus: listens GROUP_RANGE_UPDATED, COMBAT_STARTED, COMBAT_ENDED, GROUP_CHANGED, DISPLAY_CHANGED, ENTERING_WORLD,
-- DEMO_CHANGED, THEME_CHANGED, only while the part works. Game events: GROUP_ROSTER_UPDATE and
-- COMPACT_UNIT_FRAME_PROFILES_LOADED, registered only while it works.
local _, mod = ...
local ns = mod and mod.ns
if not ns then return end

local L, Theme, Compat, GroupRange, RangeBands = ns.L, ns.Theme, ns.Compat, ns.GroupRange, ns.RangeBands
local pairs, max = pairs, math.max

local Labels = {}
Labels.NAME = "AzerothThreatwardenGroupRange"
Labels.CONSUMER = "labels"
Labels.TICK = "grouprange.copy"
Labels.REFRESH = 2                                   -- seconds between two copies of the positions
Labels.HEIGHT, Labels.PAD, Labels.INSET = 14, 4, 2   -- the label, inside the bottom right corner of the frame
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

-- One label says `lo`, `hi` (nil: unknown); only what changed is written.
local function say(label, lo, hi)
	if label.drawn and label.lo == lo and label.hi == hi then return end
	label.lo, label.hi, label.drawn = lo, hi, true
	stats.draws = stats.draws + 1
	label.text:SetText(lo and RangeBands.Text(lo, hi) or L.VIGIL_GROUP_UNKNOWN)
	Theme.Text(label.text, lo and "text-1" or "text-3")
	label:SetWidth(label.text:GetStringWidth() + 2 * Labels.PAD)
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
		local place = places[i]
		local label = labels[i] or newLabel(i)
		label:ClearAllPoints()
		label:SetPoint("BOTTOMRIGHT", overlay, "BOTTOMLEFT", place.left + place.width - Labels.INSET,
			place.bottom + Labels.INSET)
	end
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

local BUS = {
	GROUP_RANGE_UPDATED = Labels.Paint, DEMO_CHANGED = Labels.Paint, THEME_CHANGED = repaint,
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
	return { ("group labels: %d shown (%d made); positions copied %d times, last %s; hidden for a change in combat: %s (%d)")
		:format(shown, #labels, stats.copies, age, suspended and "yes" or "no", stats.suspensions) }
end

mod.group = Labels
mod.view.AddPart("group", Labels)
