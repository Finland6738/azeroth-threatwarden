-- PlateFrames: Threatwarden's own frame on each enemy nameplate, with the game's unit frame hidden under it (M14.4,
-- SPEC-10 §4.3, §4.4, §5, §11, §12; ADR 0023, 0025; SPEC-09 Q68). Threatwarden's own. Lua 5.1.
--
-- Technique: the life of the frame (made at NAME_PLATE_CREATED, a child of the game's base plate frame, reused with the
-- game's pool) and the way the game's unit frame is hidden with its alpha and kept hidden by a guard follow what
-- ThreatPlates and Plater do on this client, read on 2026-12-02 for their technique only (ADR 0025). No code, table or
-- asset of theirs is copied; where they move the game's frame (a new parent, new anchors) this file does not.
--
--   * one frame of the addon per game plate frame (NamePlateFrame), never more: made the first time that plate frame
--     serves an enemy or at NAME_PLATE_CREATED, a child of the base plate frame (never of its UnitFrame), centred on it
--     (SetPoint on our own frame), kept in a table with weak keys. Scale and alpha come from the parent (NP-07): never
--     read or copied from the game; the scale of §10 (`plates.scale`, 50-200 %) is the SetScale of our frame. No mouse (NP-06): the game's plate
--     under it takes the clicks;
--   * an enemy (Data/Plates.lua's PLATE_ADDED or PLATE_CHANGED "kind") gets the frame of its plate: the game's unit
--     frame hidden through Core/Compat.lua (Compat.Plates.HideGameFrame: SetAlpha(0) and the guard's two hooks, the
--     only touches), then our frame shown. Not there yet (the game's handler has not run): one more try at the next
--     frame, then at each PLATE_UPDATE of the unit. Forbidden or failing: the plate stays the game's, counted;
--   * PLATE_REMOVED, an enemy that becomes something else, the plates turned off, PLAYER_LOGOUT: our frame hidden and
--     the game's unit frame given back (SetAlpha(1)) at once, so the frame goes back to the game's pool clean (NP-03);
--   * the guard (Compat) puts the alpha back when the game raises it and tells this file, which only counts it: it
--     is put back within the same call, so the game's frame is never drawn, and the game does it at every UNIT_FLAGS of
--     the unit: however often it happens the plate stays ours (SPEC-10 §5.3);
--   * the fallback of §5.3: a blocked SetAlpha that names the addon in combat while the plates are on (or a blocked
--     action the client does not name) means the alpha cannot be set in combat on this client
--     (Compat.Plates.alphaInCombat false): from then on a new enemy in combat keeps the game's plate until the fight
--     ends, and a frame the game shows again in combat is given up (one image per unit, NP-13);
--   * the player's threat on the plate (badge, number, change; M15.3) is UI/PlateThreat.lua's: this file tells it when
--     our frame is shown or hidden and at PLATE_THREAT_CHANGED (Data/PlateThreat.lua, `nil` for every plate);
--   * the call icon of a loose mob (M18.5) is UI/CallIcon.lua's: told at the same moments, since the advice line says
--     where the icon sits, and at CALL_ICONS_CHANGED (Data/CallIcons.lua, `nil` for every plate);
--   * the mark of the nearest aggro risk (M21.6, SPEC-10 §17) is UI/NearMark.lua's: told when our frame is shown or
--     hidden and, with the proximity switches, at VIGIL_MARK_CHANGED (Data/Proximity.lua);
--   * the parts of the plate (health, name, level, icon, marker, target) are UI/PlateParts.lua's (M14.5): this file
--     tells it when our frame is shown, hidden or has a part to refill, the cast bar (M14.6) included: the registry's
--     PLATE_CAST_STARTED and PLATE_CAST_ENDED, and its cast events only while `account.settings.plates.cast` is not
--     false (a missing key is on; the card of M14.7 writes it; Registry.WantCasts).
--
-- Active only while the `plates` switch (Core/Features.lua) was on at login and is on, `account.settings.plates.enabled`
-- is not false (a missing key is on, SPEC-09 Q71) and no nameplate addon of Compat.Plates.OTHERS is loaded (§9; the
-- registry keeps its name in Plates.stoppedBy for the card of M14.7). Otherwise no frame is made, no display event is
-- registered and no game frame is touched (NP-08, NP-09).
-- The counters go to the *Nameplates* section of /atw debug (counts only, NP-12); the blocked and forbidden actions are
-- counted by Core/Diagnostics.lua while the plates are on.
-- Since M14.6b this file is part of the module AzerothThreatwarden_Plateswarden (ADR 0026): at load it hands this view
-- to the registry (Plates.RegisterView), which is how the core knows the module is there. Unticked in the AddOns list,
-- the file never runs, the registry never takes the `plates` consumer and the game's plates are never touched.
local _, mod = ...
local ns = mod and mod.ns   -- the core's private namespace (Module.lua, ADR 0026)
if not ns then return end   -- the core refused the module: nothing of it runs

local PlateFrames = {}
ns.PlateFrames, ns.modules.PlateFrames = PlateFrames, PlateFrames

local Compat, Registry, Parts, Badges, Call = ns.Compat, ns.Plates, ns.PlateParts, ns.PlateBadges, ns.PlateCall
local Near = ns.NearMark
local LevelColour = ns.LevelColour
local CPlates = Compat.Plates
local type, pairs, floor = type, pairs, math.floor

-- The measures of SPEC-10 §7.1 this step needs: the health bar of a medium plate is the frame's size.
PlateFrames.WIDTH = 120
PlateFrames.HEIGHT = 10
local SETTINGS = "account.settings.plates"
PlateFrames.SETTINGS = SETTINGS

PlateFrames.enabled = false   -- the switch was on at login
PlateFrames.active = false    -- switch, setting, no other addon: the plates are on

-- Counters for /atw debug (numbers only).
PlateFrames.stats = { made = 0, hides = 0, given = 0, returned = 0, lost = 0, ["no-frame"] = 0,
	forbidden = 0, error = 0, waiting = 0, blocked = 0, fallback = 0, retries = 0 }
local stats = PlateFrames.stats

local frames = setmetatable({}, { __mode = "k" })   -- game plate frame -> our frame
-- nameplate token -> our frame bound to it now, false when none: a key is never set back to nil, and f.unit is false
-- when the frame serves no unit (Lua 5.1 rehashes a reused table when a key a collection found nil gets a value again,
-- which allocates: SPEC-10 §11)
local byUnit = {}
local TOKENS = Registry.TOKEN_LIST

local function switchOn() return ns.Features ~= nil and ns.Features.On("plates") end
local function setting(key)
	local Config = ns.Config
	if not (Config and Config.db) then return nil end
	return Config:Get(SETTINGS .. "." .. key)
end
local function settingOn() return setting("enabled") ~= false end
local function castOn() return setting("cast") ~= false end
-- The scale of our frame: `plates.scale` (§10), 50-200 %, what the window's scale is; 1 for anything else.
local function scale()
	local value = setting("scale")
	local limits = ns.Config.SCALE
	if type(value) ~= "number" or value ~= value or value < limits.min or value > limits.max then return 1 end
	return value
end
local function lockdown() return Compat.InCombatLockdown() end

-- What the threat puts on our frame (the badge and the advice, then the call icon above them), with the mark of the
-- proximity, which takes the threat text's place out of combat; and their removal.
local function drawThreat(f)
	Badges.Update(f)
	Call.Update(f)
	Near.Update(f)
end
local function clearThreat(f)
	Badges.Clear(f)
	Call.Clear(f)
	Near.Clear(f)
end

function PlateFrames.Active() return PlateFrames.active end
-- Our frame of a game plate frame (nil when none was made), and the one bound to a token now.
function PlateFrames.FrameOf(plateFrame) return frames[plateFrame] end
function PlateFrames.ForUnit(unit) return byUnit[unit] or nil end

---------------------------------------------------------------------------------------------------------------------
-- Our frame
---------------------------------------------------------------------------------------------------------------------
local function make(plate)
	local f = CreateFrame("Frame", nil, plate)
	f:SetSize(PlateFrames.WIDTH, PlateFrames.HEIGHT)
	f:SetPoint("CENTER", plate, "CENTER", 0, 0)
	f:EnableMouse(false)
	f:SetScale(scale())
	f:Hide()
	f.plate = plate
	f.unit, f.pending, f.waiting, f.restore = false, false, false, false
	frames[plate] = f
	stats.made = stats.made + 1
	return f
end

-- The capability `plates` (SPEC-10 §12): available after the first enemy plate hidden without an error (asked once).
local provenOnce = false
local function proven()
	if provenOnce then return end
	provenOnce = true
	if Compat.Capability("plates") == Compat.UNKNOWN then
		Compat:SetCapability("plates", Compat.AVAILABLE, nil)
	end
end

local retryQueued = false
local retryAll

local function queueRetry()
	if retryQueued then return end
	retryQueued = Compat.After(0, retryAll)
end

-- Hides the game's unit frame of our frame's plate and shows ours. Returns whether the plate is ours now.
local function hide(f)
	local ok, why = CPlates.HideGameFrame(f.plate)
	if ok then
		f.pending, f.waiting = false, false
		f:Show()
		Parts.Fill(f)
		drawThreat(f)
		stats.hides = stats.hides + 1
		proven()
		return true
	end
	f:Hide()
	if why == "no-frame" then
		if not f.pending then
			f.pending = true
			queueRetry()
		end
	elseif why == "combat" or why == "blocked" then
		f.waiting = true   -- the game's plate until the fight ends (§5.3)
		stats.waiting = stats.waiting + 1
	else
		stats[why] = (stats[why] or 0) + 1
	end
	return false
end

-- The one more try of SPEC-10 §4.2, at the next frame: a plate still without its unit frame is counted and keeps
-- waiting for a PLATE_UPDATE of its unit.
retryAll = function()
	retryQueued = false
	if not PlateFrames.active then return end
	for i = 1, #TOKENS do
		local f = byUnit[TOKENS[i]]
		if f and f.pending then
			stats.retries = stats.retries + 1
			if not hide(f) and f.pending then stats["no-frame"] = stats["no-frame"] + 1 end
		end
	end
end

-- Gives the game's unit frame back and hides ours. In combat with the fallback of §5.3 the game's frame cannot get its
-- alpha back yet: ours stays on screen (one image, NP-13) unless the plate is gone, and the fight's end gives it back.
local function giveBack(f, gone)
	f.pending, f.waiting = false, false
	local ok = CPlates.ShowGameFrame(f.plate)
	if ok then
		f.restore = false
		f:Hide()
		Parts.Clear(f)
		clearThreat(f)
		stats.given = stats.given + 1
		return true
	end
	f.restore = true
	if gone then
		f:Hide()
		Parts.Clear(f)
		clearThreat(f)
	end
	return false
end

local function unbind(unit, keep)
	local f = byUnit[unit]
	if not f then return end
	byUnit[unit] = false
	giveBack(f, not keep)
	f.unit = false
end

-- An enemy's plate becomes ours.
local function claim(unit)
	local plate, why = CPlates.FrameFor(unit)
	if not plate then
		stats[why] = (stats[why] or 0) + 1
		return false
	end
	local f = frames[plate] or make(plate)
	local old = f.unit
	if old and old ~= unit and byUnit[old] == f then byUnit[old] = false end   -- the frame went to another unit
	local before = byUnit[unit]
	if before and before ~= f then unbind(unit) end                          -- the unit came on another frame
	byUnit[unit] = f
	f.unit = unit
	f.restore = false   -- a frame not given back in the fight (§5.3) now carries a live enemy: kept, not restored (#177)
	return hide(f)
end

-- An entry of the registry already on screen (Registry.Each): its plate becomes ours unless it already is.
local function claimEntry(e)
	if e.kind == "enemy" and not byUnit[e.unit] then claim(e.unit) end
end

---------------------------------------------------------------------------------------------------------------------
-- The registry's events (Bus) and the guard
---------------------------------------------------------------------------------------------------------------------
local function onAdded(unit, kind)
	if not PlateFrames.active then return end
	if kind == "enemy" then claim(unit) elseif byUnit[unit] then unbind(unit) end
end

local function onRemoved(unit)
	if PlateFrames.active and byUnit[unit] then unbind(unit) end
end

local function onChanged(unit, what)
	if not PlateFrames.active then return end
	if what ~= "kind" then
		local f = byUnit[unit]
		if f and f:IsShown() then Parts.Changed(f, what) end
		return
	end
	local e = Registry.Entry(unit)
	local enemy = e ~= nil and e.kind == "enemy"
	if enemy and not byUnit[unit] then
		claim(unit)
	elseif not enemy and byUnit[unit] then
		unbind(unit)
	end
end

-- A display event: one unit (health, name, level) or every plate (marker, target). A plate still waiting for the
-- game's unit frame is tried again.
local function onUpdate(unit, part)
	if not PlateFrames.active then return end
	if unit == nil then
		if part == "target" then
			Parts.Target(frames)
		elseif part == "marker" then
			for i = 1, #TOKENS do
				local f = byUnit[TOKENS[i]]
				if f and f:IsShown() then Parts.Marker(f) end
			end
		end
		return
	end
	local f = byUnit[unit]
	if not f then return end
	if f.pending then
		hide(f)
	elseif f:IsShown() then
		Parts.Update(f, part)
		if part == "lock" then Badges.Cast(f) end
	end
end

-- A cast began or ended on the unit (the registry's PLATE_CAST_STARTED, PLATE_CAST_ENDED): its bar.
local function onCast(unit)
	if not PlateFrames.active then return end
	local f = byUnit[unit]
	if f and f:IsShown() then
		Parts.Cast(f)
		Badges.Cast(f)
	end
end

-- Every tool that stops a cast is on cooldown, or one is back (Data/AbilityBook.lua): the look of the casts going on.
function Parts.onStop()
	for i = 1, #TOKENS do
		local f = byUnit[TOKENS[i]]
		if f and f:IsShown() then Parts.Update(f, "lock") end
	end
end

-- The cast bars again after `plates.cast` changed: the casts may stay registered for another consumer (M17.3, the
-- cast watch), so no PLATE_CAST_ENDED takes a bar away.
local function castBars()
	for i = 1, #TOKENS do
		local f = byUnit[TOKENS[i]]
		if f and f:IsShown() then Parts.Cast(f) end
	end
end

-- The player's threat on a plate changed (Data/PlateThreat.lua), or on every plate (unit nil).
local function onThreat(unit)
	if not PlateFrames.active then return end
	if unit == nil then
		for i = 1, #TOKENS do
			local f = byUnit[TOKENS[i]]
			if f and f:IsShown() then
				Parts.Threat(f)
				drawThreat(f)
			end
		end
		return
	end
	local f = byUnit[unit]
	if f and f:IsShown() then
		Parts.Threat(f)
		drawThreat(f)
	end
end

-- The call icon of a plate changed (Data/CallIcons.lua), or of every plate (unit nil).
local function onCall(unit)
	if not PlateFrames.active then return end
	if unit == nil then
		for i = 1, #TOKENS do
			local f = byUnit[TOKENS[i]]
			if f and f:IsShown() then Call.Update(f) end
		end
		return
	end
	local f = byUnit[unit]
	if f and f:IsShown() then Call.Update(f) end
end

-- The mark of the nearest aggro risk moved (Data/Proximity.lua, through NearMark.Listen): off the frame that had it, on
-- the one of its token. A token with no frame of ours on screen has no mark.
local function onMark(unit)
	if not PlateFrames.active then return end
	local old = Near.Owner()
	if old then Near.Clear(old) end
	local f = unit and byUnit[unit]
	if f and f:IsShown() then Near.Update(f) end
end

-- Every plate of ours on screen again: a theme, palette or marks change, or a setting of the parts.
local function repaint()
	for i = 1, #TOKENS do
		local f = byUnit[TOKENS[i]]
		if f and f:IsShown() then
			Parts.Fill(f)
			drawThreat(f)
		end
	end
end

-- Compat's guard: the game raised the alpha of a frame the addon keeps hidden ("returned": already put back to 0 in
-- the same call, so never drawn), or put it on screen where the alpha cannot be set now ("lost").
local function onGuard(plate, how)
	local f = frames[plate]
	if not f or not f.unit then return end
	if how == "lost" then
		stats.lost = stats.lost + 1
		f:Hide()
		Parts.Clear(f)
		clearThreat(f)
		f.waiting = true
		return
	end
	stats.returned = stats.returned + 1
end

-- After a fight: the plates that waited (§5.3) become ours, the frames that could not be given back are.
local function afterCombat()
	for plate, f in pairs(frames) do
		if f.restore and not (PlateFrames.active and f.unit) then giveBack(f, true) end
	end
	if not PlateFrames.active then return end
	for i = 1, #TOKENS do
		local f = byUnit[TOKENS[i]]
		if f then
			if f.restore then giveBack(f, false) end
			if f.waiting then
				local e = Registry.Entry(f.unit)
				if e and e.kind == "enemy" then hide(f) else unbind(f.unit) end
			end
		end
	end
end

-- Whether a blocked function may be the alpha of the game's frame: its name says SetAlpha, or the client gives no name
-- (nil when it hides it, "UNKNOWN()" when it cannot tell), where the fallback is the side that never draws two images.
local function mayBeAlpha(name)
	return name == nil or name == "UNKNOWN()" or name:find("SetAlpha", 1, true) ~= nil
end

-- A blocked or forbidden action that names the addon while the plates are on (Core/Diagnostics.lua): counted; in
-- combat, when it may be the alpha, it turns the fallback of §5.3 on.
local function onAction(_, ours, name)
	if not (ours and PlateFrames.active) then return end
	stats.blocked = stats.blocked + 1
	if mayBeAlpha(name) and CPlates.alphaInCombat and lockdown() then
		CPlates.alphaInCombat = false
		stats.fallback = stats.fallback + 1
	end
end

local function onCreated(plate)
	if not PlateFrames.active or frames[plate] then return end
	if CPlates.Usable(plate) then make(plate) end
end

---------------------------------------------------------------------------------------------------------------------
-- On and off (SPEC-10 §4.4)
---------------------------------------------------------------------------------------------------------------------
local gameEvents = {}

-- Every frame of the game given back now (also in combat, but for the fallback of §5.3), every frame of ours hidden.
local function giveAllBack(keep)
	for i = 1, #TOKENS do
		if byUnit[TOKENS[i]] then unbind(TOKENS[i], keep) end
	end
	CPlates.ShowAllGameFrames()
end

function gameEvents.PLAYER_LOGOUT() giveAllBack(false) end

-- A nameplate addon of §9 loaded after the login stops the plates (the registry keeps its name for the card).
function gameEvents.ADDON_LOADED()
	local other = CPlates.OthersLoaded()
	if not other then return end
	Registry.stoppedBy = other
	Compat:SetCapability("plates", "off", other)
	PlateFrames.Refresh()
end

local function onGameEvent(event, ...)
	local fn = gameEvents[event]
	if fn then fn(event, ...) end
end

local function activate()
	local AceEvent = LibStub and LibStub("AceEvent-3.0", true)
	if not AceEvent then return false end
	if not PlateFrames.embedded then
		AceEvent:Embed(PlateFrames)
		PlateFrames.embedded = true
	end
	PlateFrames.active = true
	Parts.ReadSettings()
	Badges.ReadSettings()
	Call.ReadSettings()
	Near.ReadSettings()
	Registry.frameCreated = onCreated
	PlateFrames:RegisterEvent("PLAYER_LOGOUT", onGameEvent)
	PlateFrames:RegisterEvent("ADDON_LOADED", onGameEvent)
	if ns.Diagnostics then ns.Diagnostics.WatchActions(true, "plates") end
	local running = Registry.running   -- another consumer (the cast watch, the pre-aggro hint): no sweep below
	Registry.WantCasts(castOn())    -- registered with the display events below
	LevelColour.Want("plates", true)   -- the two level events, only while the plates are on
	Registry.Want("plates", true)   -- the sweep: a PLATE_ADDED for each plate already on screen
	if not Registry.Wanted("plates") then   -- refused (the switch): nothing is on
		PlateFrames.active = false
		return false
	end
	if running then Registry.Each(claimEntry) end   -- the plates already on screen, without a sweep (#176)
	return true
end

local function deactivate()
	giveAllBack(true)
	PlateFrames.active = false
	Registry.frameCreated = nil
	Registry.WantCasts(false)
	Registry.Want("plates", false)
	LevelColour.Want("plates", false)
	if PlateFrames.embedded then
		PlateFrames:UnregisterEvent("PLAYER_LOGOUT")
		PlateFrames:UnregisterEvent("ADDON_LOADED")
	end
	if ns.Diagnostics then ns.Diagnostics.WatchActions(false, "plates") end
end

local function want()
	return PlateFrames.enabled and switchOn() and settingOn() and not Registry.stoppedBy
		and not (ns.addon and ns.addon.isForever == false)
end

-- Turns the plates on or off to match the switch, the setting and the other addons; off gives the game's plates back
-- at once, in combat too. Returns whether they are on.
function PlateFrames.Refresh()
	local w = want()
	if w and not PlateFrames.active then activate()
	elseif not w and PlateFrames.active then deactivate() end
	return PlateFrames.active
end

-- The scale of §10 changed: every frame of ours gets it, and the hairlines of its parts the width of one pixel again.
local function rescale()
	local s = scale()
	for _, f in pairs(frames) do
		f:SetScale(s)
		Parts.Rescale(f)
	end
end

-- PLAYER_LOGIN (Core/Init.lua). Nothing with the switch off.
function PlateFrames.Enable()
	if PlateFrames.enabled or not switchOn() then return false end
	PlateFrames.enabled = true
	if ns.Features.Proximity() then Near.Listen(onMark) end
	PlateFrames.Refresh()
	return true
end

---------------------------------------------------------------------------------------------------------------------
-- /atw debug (the *Nameplates* section of Data/Plates.lua): counts and fixed words only (NP-12)
---------------------------------------------------------------------------------------------------------------------
function PlateFrames.DebugLines()
	local why = "on"
	if not PlateFrames.active then
		why = not switchOn() and "off (switch)" or (Registry.stoppedBy and ("off (" .. Registry.stoppedBy .. ")"))
			or (not settingOn() and "off (setting)") or "off"
	end
	local shown, badges, marks = 0, 0, 0
	for _, f in pairs(byUnit) do
		if f and f:IsShown() then
			shown = shown + 1
			if f.threat and f.threat.shown then badges = badges + 1 end
			if f.parts and f.parts.markerShown then marks = marks + 1 end
		end
	end
	local made = 0
	for _ in pairs(frames) do made = made + 1 end
	local g, m = CPlates.guardStats, Parts.markers
	return {
		("plates: %s · frames %d (made %d) · shown %d · scale %d %%"):format(why, made, stats.made, shown,
			floor(scale() * 100 + 0.5)),
		("game frames hidden %d (hides %d, given back %d), re-hidden %d, lost %d, no-frame %d, forbidden %d, "
			.. "error %d, waiting %d, retries %d"):format(CPlates.HiddenCount(), stats.hides, stats.given,
			stats.returned, stats.lost, stats["no-frame"], stats.forbidden, stats.error, stats.waiting,
			stats.retries),
		("guard: hooked %d, failed %d · blocked %d · alpha in combat: %s"):format(g.hooked, g.hookFailed,
			stats.blocked, CPlates.alphaInCombat and "yes" or "no (fallback)"),
		("threat badges: on screen %d, appeared %d"):format(badges, Badges.stats.appeared),
		("raid markers: on screen %d · readings: readable %d, secret %d, none %d, failed %d (missing %d, error %d, "
			.. "refused %d)"):format(marks, m.readable, m.secret, m["nil"], m.missing + m.error + m.refused, m.missing,
			m.error, m.refused),
	}
end

---------------------------------------------------------------------------------------------------------------------
-- Wiring
---------------------------------------------------------------------------------------------------------------------
if not Registry.RegisterView(PlateFrames) then return end   -- another view is there already: this one stays out
CPlates.onGuard = onGuard
Registry.viewLines = PlateFrames.DebugLines
if ns.Diagnostics and ns.Diagnostics.OnAction then ns.Diagnostics.OnAction(onAction) end

if ns.Bus then
	local Bus = ns.Bus
	Bus.On("PLATE_ADDED", onAdded)
	Bus.On("PLATE_REMOVED", onRemoved)
	Bus.On("PLATE_CHANGED", onChanged)
	Bus.On("PLATE_UPDATE", onUpdate)
	Bus.On("PLATE_CAST_STARTED", onCast)
	Bus.On("PLATE_CAST_ENDED", onCast)
	Bus.On("PLATE_THREAT_CHANGED", onThreat)
	ns.CallIcons.Listen(onCall)
	Bus.On("COMBAT_ENDED", afterCombat)
	Bus.On("THEME_CHANGED", function()
		Parts.Repaint()
		repaint()
	end)
	-- the player's level changed (or was read at last): the numbers of the levels are coloured again
	Bus.On("LEVEL_COLOURS_CHANGED", repaint)
	-- a new screen size or UI scale: a pixel is another length, so the hairlines are drawn again
	Bus.On("DISPLAY_CHANGED", function()
		Parts.ForgetDisplay()
		rescale()
	end)
	Bus.On("CONFIG_LOADED", function()
		if not PlateFrames.enabled then return end
		Parts.ReadSettings()
		Badges.ReadSettings()
		Call.ReadSettings()
		Near.ReadSettings()
		rescale()
		PlateFrames.Refresh()
		if PlateFrames.active then Registry.WantCasts(castOn()) end
		repaint()
	end)
	-- a batch of changes (Reset settings) is taken once, at its last one, whichever key that is (SPEC-11 §13.3)
	local stale = false
	Bus.On("CONFIG_CHANGED", function(path)
		if not PlateFrames.enabled or type(path) ~= "string" then return end
		if path == "account.settings" or path:sub(1, #SETTINGS) == SETTINGS then stale = true end   -- a reset, or ours
		if not stale or (ns.Config and ns.Config.more) then return end
		stale = false
		rescale()
		Parts.ReadSettings()
		Badges.ReadSettings()
		Call.ReadSettings()
		Near.ReadSettings()
		repaint()   -- before Refresh: plates turned on here are filled once, by the sweep (the budget of §11)
		PlateFrames.Refresh()
		if PlateFrames.active then
			Registry.WantCasts(castOn())
			castBars()
		end
	end)
end
if ns.OnEnable then ns.OnEnable(PlateFrames.Enable) end

if ns.addon then ns.addon.PlateFrames = PlateFrames end
