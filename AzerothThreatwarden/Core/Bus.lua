-- Bus: the internal publish/subscribe of the addon (SPEC-01 §3, ARC-03). Lua 5.1, no game API.
-- Adapted from Azeroth Accord (Core/Bus.lua), same owner, GPL-3.0 (ADR 0012). Changes: the functions are called with a
-- dot (Bus.Emit(event, ...), as Core/Init.lua does); an emit allocates nothing (a listener removed while its event is
-- delivered is marked and the list compacted afterwards, ARC-06), because THREAT_UPDATED is emitted on every tick from
-- M2; an argument that is a secret value is refused (SPEC-01 §3.3); a listener error goes into the error ring of
-- Core/Diagnostics.lua too.
--
-- A listener that raises never stops the others: the error is caught with pcall, kept for /atw debug and never shown to
-- the player (ARC-10). Event arguments never hold a secret value or a player name: threat events pass keys.
--
-- Events (arguments in order; the table is SPEC-01 §3.3):
--   ADDON_READY()                   Core/Init.lua, after Config, Locale and Compat at ADDON_LOADED.
--   CONFIG_LOADED()                 Core/Config.lua (M1.5); the saved data are loaded, migrated and cleaned.
--   CONFIG_CHANGED(path)            Core/Config.lua (M1.5); Config:Set stored a value ("account.settings.theme").
--                                   One per value; in a batch (a reset, a role profile) all the values are stored before
--                                   the first one, and Config.more is true until the last: what draws waits for it.
--   SETTINGS_CHANGED(key)           UI/Settings.lua (M1.8); the player changed an option.
--   THEME_CHANGED(themeId)          UI/Theme.lua (M1.6); the theme was applied.
--   CAPABILITY_CHANGED(id, state)   Core/Compat.lua; Compat:SetCapability or a client restriction changed a capability.
--   COMBAT_STARTED(), COMBAT_ENDED() Core/Init.lua, from PLAYER_REGEN_DISABLED / PLAYER_REGEN_ENABLED.
--   DISPLAY_CHANGED()               Core/Init.lua (M1.7), from DISPLAY_SIZE_CHANGED / UI_SCALE_CHANGED.
--   WINDOW_SHOWN(shown)             UI/Window.lua (M1.7).
--   TAB_CHANGED(tabId)              UI/Window.lua (M1.7).
--   GROUP_CHANGED(inGroup)          Core/Init.lua (M2.6), from GROUP_ROSTER_UPDATE (monitor switch on).
--   DEMO_CHANGED(active)            Core/Demo.lua (M2.6); demo mode started or ended.
--   TARGET_CHANGED, THREAT_SCANNED, THREAT_UPDATED, STATE_CHANGED, THREAT_MODE_CHANGED     Data/ (M2)
--   AGGRO_CHANGED(mobKey, unitKey, oldUnitKey)                                             Data/ThreatState.lua (M3.2)
--   ALERT_RAISED(alert), MUTE_CHANGED(muted)                                               Data/Alerts.lua (M3.2)
--   COACH_TIP(tip)                                                                         Data/Coach.lua (M3.3)
--   ENTERING_WORLD(isInitialLogin, isReloadingUi)  Core/Init.lua, from PLAYER_ENTERING_WORLD (the flags from M4.2; nil
--                                   when the client gives none).
--   SESSION_STARTED(id), SESSION_ENDED(id, state)                                          Data/Recorder.lua (M4.2)
--   SESSIONS_CHANGED()                                                                     Data/Storage.lua (M4.3)
--   MOBS_UPDATED()                  Data/MobTracker.lua (M7.2), after each tick of the other mobs and at COMBAT_ENDED.
--   MOB_STATE_CHANGED(mobKey, old, new, reason)  Data/MobRisk.lua (M7.2), a mob other than the monitored one.
--   LAST_FIGHT_AGED()               Data/LastFight.lua, asked by a view on screen: the age its footer says has changed.
--   PIN_CHANGED(mobKey)             Data/TargetTracker.lua (M7.2), a mob pinned (nil: released).
--   PROFILE_CHANGED(id, old, why)   Data/Profiles.lua (M8.2), a role profile applied ("role", "manual", "copy", "reset").
--   PROFILE_ROLE_READ(role, reason) Data/Profiles.lua (M8.2), the player's assigned role read differs from the last read.
--   RAID_FRAMES_READ(count, state)  UI/RaidOverlay.lua (M8.3), a copy of the game's raid frames found another number or
--                                   capability state, or the marks hid after a roster change in combat.
--   CLUTTER_CHANGED()               Data/Clutter.lua (M9.2, `zeroclutter` switch), a part of the compact view was shown,
--                                   put out or set waiting (Clutter.State(part)), or something for the `eye` button
--                                   appeared or went (a fight or a demo with parts out starting or ending).
--   PLATE_ADDED(unit, kind), PLATE_REMOVED(unit), PLATE_CHANGED(unit, what), PLATE_UPDATE(unit, part)
--                                   Data/Plates.lua (M14.3, SPEC-10 §4.1), with a consumer: a nameplate token and fixed
--                                   words, never a name, a GUID or a value.
--   ABILITY_BOOK_CHANGED()          Data/AbilityBook.lua (M16.3, `classadvice` switch, SPEC-04 §9.8): the class, a known
--                                   tool or the readiness of the watched tool changed; no argument (never a spell name).
--   ABILITY_TOOL_CHECKED()          Data/AbilityBook.lua (M16.4): the watched tool was checked again at an event (<= 1/s)
--   COACH_SIGN_CHANGED()            Data/CoachSigns.lua (M20.2, `coachflee` and `coachpet` switches, SPEC-04 §11.7): a fact
--                                   of the Coach's rules Y1-Y3 was born or ended that no THREAT_UPDATED brings (the pet's
--                                   pull, the end of a rule's 8 s, a mob of the tracker held by the pet with no monitored
--                                   mob); no argument, never a key, a token or a name.
--   TACTIC_CHANGED(unit)            Data/CastWatch.lua (M17.3, `tactics` switch, SPEC-04 §10.8): a tactical fact of an
--                                   enemy plate changed (cast, interruptible, buff to remove, own debuff); the token only.
--   CALL_ICONS_CHANGED(unit)        Data/CallIcons.lua (M18.4, `callicons` switch, SPEC-10 §16.11): the call icon of a
--                                   plate was given, changed or taken back (nil: all of them); the token only, never a
--                                   GUID, a key or a value (CallIcons.Of(unit) gives the glossary index).
--   CALL_ICONS_WHY_CHANGED()        Data/CallIcons.lua (M18.6, SPEC-10 §16.10): why there is no icon at all changed
--                                   (CallIcons.Why(): "no-tank", "no-identity" or false), for the *Plateswarden* card.
--   RANGE_BOOK_CHANGED()            Data/RangeBands.lua (M21.3, `rangebands` switch, SPEC-11 §2.2): the range questions
--                                   rebuilt differ from the ones before; no argument. It may come from inside a band: a
--                                   listener only marks.
--   POOL_WINDOW_CHANGED(unlocked)   UI/PoolAlert.lua of Vigilwarden (M24.6): the pool alert's window was unlocked to be
--                                   moved, or locked again (the card's button says it)
--   POOL_ALERT_CHANGED(state, school, hits)  Data/PoolWatch.lua (M24.5, `poolalert` switch, SPEC-12 §2.3): "up", "calm" or
--                                   nil, a school word, at most 6 hits (nil: nil, nil, 0); never an amount or a name.
--   LEVEL_COLOURS_CHANGED()         Data/LevelColour.lua (fix `level-colours`, SPEC-11 §6.3): the player's level or the limit
--                                   below which a mob is grey was read and is another: the plates colour the levels again.
--   PROXIMITY_UPDATED(count, worst, reason)   Data/Proximity.lua (M21.4, `proximity` switch, SPEC-11 §6.4, §13.2): the rows
--                                   changed (at most once a step), or why nothing is read; how many rows, the first row's
--                                   state ("may", "careful", "far", "unknown", nil without a row) and Proximity.Reason():
--                                   never a name, a GUID or a token.
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local Bus = {}
ns.Bus, ns.modules.Bus = Bus, Bus

local pcall, type, tostring, select, pairs = pcall, type, tostring, select, pairs

Bus.MAX_ERRORS = 10
Bus.MAX_LENGTH = 160

local listeners = {}   -- event -> array of functions (false: removed while the event was being delivered)
local emitting = {}    -- event -> how many Emit calls of it are running (nested emits)
local dirty = {}       -- event -> true when its list has removed entries to compact
Bus.errors = {}        -- the last MAX_ERRORS: { event = , message = }
Bus.errorCount = 0

local function compact(event)
	local list = listeners[event]
	dirty[event] = nil
	if not list then return end
	local j = 0
	for i = 1, #list do
		local fn = list[i]
		if fn then
			j = j + 1
			list[j] = fn
		end
	end
	for i = #list, j + 1, -1 do list[i] = nil end
	if j == 0 then listeners[event] = nil end
end

-- Subscribes `fn` to `event`; the same function is registered once per event. Returns true when added. A listener
-- added while its event is delivered runs from the next Emit.
function Bus.On(event, fn)
	if type(event) ~= "string" or type(fn) ~= "function" then return false end
	local list = listeners[event]
	if not list then
		list = {}
		listeners[event] = list
	end
	for i = 1, #list do
		if list[i] == fn then return false end
	end
	list[#list + 1] = fn
	return true
end

-- Unsubscribes `fn`, or every listener of `event` when `fn` is nil. Returns true when something was removed. A
-- listener removed while its event is delivered does not run any more, in this Emit either.
function Bus.Off(event, fn)
	local list = listeners[event]
	if not list then return false end
	local removed = false
	for i = 1, #list do
		if list[i] and (fn == nil or list[i] == fn) then
			list[i] = false
			removed = true
			if fn ~= nil then break end
		end
	end
	if removed then
		if emitting[event] then dirty[event] = true else compact(event) end
	end
	return removed
end

local function record(event, message)
	local Diag = ns.Diagnostics
	local text = Diag and Diag.CleanError and Diag.CleanError(message) or tostring(message)
	if #text > Bus.MAX_LENGTH then text = text:sub(1, Bus.MAX_LENGTH - 3) .. "..." end
	Bus.errorCount = Bus.errorCount + 1
	local errors = Bus.errors
	errors[#errors + 1] = { event = event, message = text }
	if #errors > Bus.MAX_ERRORS then table.remove(errors, 1) end
	if Diag and Diag.Record then Diag.Record("Bus " .. tostring(event) .. ": " .. text) end
end

local function hasSecret(...)
	local Compat = ns.Compat
	if not (Compat and Compat.IsSecret) then return false end
	for i = 1, select("#", ...) do
		if Compat.IsSecret((select(i, ...))) then return true end
	end
	return false
end

-- Calls every listener of `event` in subscription order; returns how many ran without an error. Nothing is delivered
-- when an argument is a secret value (it is a bug of the emitter, recorded for /atw debug).
function Bus.Emit(event, ...)
	local list = listeners[event]
	if not list then return 0 end
	if hasSecret(...) then
		record(event, "a secret value was passed as an event argument; the event was not delivered")
		return 0
	end
	emitting[event] = (emitting[event] or 0) + 1
	local ok, n = 0, #list
	for i = 1, n do
		local fn = list[i]
		if fn then
			local success, err = pcall(fn, ...)
			if success then ok = ok + 1 else record(event, err) end
		end
	end
	local depth = emitting[event] - 1
	emitting[event] = depth > 0 and depth or nil
	if depth == 0 and dirty[event] then compact(event) end
	return ok
end

-- True while `event` is being delivered: a listener of another event that the same delivery raised can leave its work to
-- a later listener of `event` (UI/Settings.lua: one redraw of the page for a change of the look, M24.2).
function Bus.Emitting(event) return emitting[event] ~= nil end

function Bus.ListenerCount(event)
	local list = listeners[event]
	if not list then return 0 end
	local n = 0
	for i = 1, #list do
		if list[i] then n = n + 1 end
	end
	return n
end

-- The /atw debug lines: the events with listeners and the last listener errors.
function Bus.DebugLines()
	local lines, events = {}, 0
	for event in pairs(listeners) do
		local n = Bus.ListenerCount(event)
		if n > 0 then
			events = events + 1
			lines[#lines + 1] = ("%s: %d listener(s)"):format(event, n)
		end
	end
	table.sort(lines)
	table.insert(lines, 1, ("events with listeners: %d, listener errors: %d"):format(events, Bus.errorCount))
	for _, e in ipairs(Bus.errors) do lines[#lines + 1] = ("error in %s: %s"):format(e.event, e.message) end
	return lines
end
