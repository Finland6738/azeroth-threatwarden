-- LastFight: the last valid readings of a fight, kept for the windows until the next one starts (SPEC-03 §1.7, SPEC-07
-- §2.11, ADR 0037). Lua 5.1, no frame. Threatwarden's own.
--
-- A frozen copy, for UI/ThreatList.lua, UI/FocusList.lua and UI/MobWindow.lua only. The model, the states and the mob
-- tracker keep their rules (DAT-12: old readings go stale, a gone mob is let go), so the alerts, the Coach, the plates,
-- the call icons, the recorder and the raid marks never see it: nothing here may be read by them.
--
--   LastFight       rows, count, mobKey, name, tank, tankReason, holderName, self: as ThreatModel and ThreatState have them
--                   (row.record is the row itself). Copied after each full scan that read somebody (never after the read
--                   of one unit: a mob that dies empties its list unit by unit). Shown(): out of combat, or in combat
--                   while the mob it was read on is gone and no other is followed.
--   LastFight.Mobs  the same questions as Data/MobTracker.lua (List, Get, NameOf, TargetName, Rows, Reach, Max), copied at
--                   each MOBS_UPDATED with a readable mob. Shown(): out of combat, or in combat once no mob is left.
--   LastFight.Footer()  the words of the footer, long and short: how long ago the fight ended, or that the mob died.
--   LastFight.Age()     asks for one LAST_FIGHT_AGED on the Bus when the words change (a second, then a minute): only a
--                       view on screen asks, so nothing runs while nobody looks.
--
-- A row that could not be read stays UNKNOWN with its reason; nothing is saved; the tables are reused (ARC-06).
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local LastFight = { rows = {}, count = 0 }
ns.LastFight, ns.modules.LastFight = LastFight, LastFight

-- the real modules: the demo puts invented ones in ns (Core/Demo.lua)
local Compat, L, Model, State = ns.Compat, ns.L, ns.ThreatModel, ns.ThreatState
local Tracker, Scanner, RealMobs = ns.TargetTracker, ns.ThreatScanner, ns.MobTracker
local ipairs, floor = ipairs, math.floor

local ROW = { "stale", "reason", "isHolder", "isTank", "ward", "margin", "marginReason", "trend", "state",
	"stateReason" }
local RECORD = { "unitToken", "unitKey", "unitName", "classFile", "role", "mode", "observedAt", "scaledPercent",
	"rawPercent", "rawThreat", "situation", "leadPercent", "leadSituation", "leadReason" }
local ENTRY = { "key", "n", "state", "ward", "reason", "mode", "margin", "topPercent", "topSituation", "selfState", "selfTank",
	"designated", "observedAt", "source", "monitored" }
local UNIT = { "unitToken", "unitName", "role" }
local GONE = { died = "MON_DIED", none = "MON_NO_TARGET" }
local MONITOR_PATH = "account.settings.features.monitor"

local rows = LastFight.rows
local fresh, scans, seen, how = false, 0, nil, nil   -- read in this fight; the last scan copied; its mob; why it went
local endedAt, waiting = nil, false
local wanted = true                                  -- the player has the Monitor window (the Features page)

local function copy(to, from, fields)
	for i = 1, #fields do
		local field = fields[i]
		to[field] = from[field]
	end
	return to
end

local function demoOn() return ns.Demo ~= nil and ns.Demo.IsActive() end

---------------------------------------------------------------------------------------------------------------------
-- The monitored mob
---------------------------------------------------------------------------------------------------------------------
local function readable()
	for i = 1, Model.count do
		local row = Model.rows[i]
		if row.present and not row.stale and row.record.mode ~= "none" then return true end
	end
	return false
end

local function keepRows()
	if not wanted or not Scanner.inCombat or Scanner.scans == scans then return end
	scans, seen = Scanner.scans, Model.mobKey
	if not readable() then return end
	local n = 0
	LastFight.tank, LastFight.self = nil, nil
	for i = 1, Model.count do
		local row = Model.rows[i]
		if row.present and row.state then
			n = n + 1
			local kept = rows[n]
			if not kept then
				kept = { present = true, frozen = true }
				kept.record = kept
				rows[n] = kept
			end
			copy(copy(kept, row.record, RECORD), row, ROW)
			if row == State.tank then LastFight.tank = kept end
			if kept.unitToken == "player" then LastFight.self = kept end
		end
	end
	if LastFight.mobKey ~= seen then LastFight.mobKey, LastFight.name = seen, nil end
	LastFight.name = LastFight.name or Tracker.MobName()
	LastFight.tankReason = State.tankReason
	LastFight.holderName = State.tankReason == "not-watched" and Tracker.HolderName() or nil
	LastFight.count, fresh, how = n, true, nil
end

function LastFight.Shown()
	if LastFight.count == 0 or demoOn() then return false end
	if not Scanner.inCombat then return true end
	return fresh and Tracker.mobKey == nil and seen == LastFight.mobKey
end

---------------------------------------------------------------------------------------------------------------------
-- The other mobs of the pull
---------------------------------------------------------------------------------------------------------------------
local Mobs = { list = {}, count = 0, Max = RealMobs.Max }
LastFight.Mobs = Mobs
local mobsFresh = false

local function keepUnit(entry, field, unit)
	if not unit then
		entry[field] = nil
		return
	end
	local held = field .. "Kept"
	entry[held] = entry[held] or {}
	entry[field] = copy(entry[held], unit, UNIT)
end

local function keepMobs()
	if not Scanner.inCombat then return end
	local list, n = RealMobs.List()
	local known = false
	for i = 1, n do known = known or (list[i].state or "UNKNOWN") ~= "UNKNOWN" end
	if not known then return end
	for i = 1, n do
		local entry, kept = list[i], Mobs.list[i] or { frozen = true }
		Mobs.list[i] = kept
		copy(kept, entry, ENTRY)
		keepUnit(kept, "holder", entry.holder)
		keepUnit(kept, "top", entry.top)
		kept.name, kept.classification = entry.name, entry.classification
	end
	-- asked after the copy: a question may drop a mob from the tracker's list
	for i = 1, n do
		local kept = Mobs.list[i]
		if kept.name == nil then kept.name, kept.classification = RealMobs.NameOf(kept.key) end
		kept.targetName = not kept.holder and kept.state ~= "UNKNOWN" and RealMobs.TargetName(kept.key) or nil
	end
	Mobs.count, mobsFresh = n, true
	Mobs.reach, Mobs.reachReason = RealMobs.Reach()
	Mobs.out = ns.Clutter ~= nil and not ns.Clutter.Shown("focus")   -- the pull bar was not in the view of this fight
end

function Mobs.Shown()
	if Mobs.count == 0 or demoOn() then return false end
	return not Scanner.inCombat or (mobsFresh and RealMobs.listCount == 0)
end

function Mobs.List() return Mobs.list, Mobs.count end
function Mobs.Reach() return Mobs.reach, Mobs.reachReason end
function Mobs.Rows() return nil, 0 end

function Mobs.Get(key)
	for i = 1, Mobs.count do
		if Mobs.list[i].key == key then return Mobs.list[i] end
	end
	return nil
end

function Mobs.NameOf(key)
	local entry = Mobs.Get(key)
	if entry then return entry.name, entry.classification end
end

function Mobs.TargetName(key)
	local entry = Mobs.Get(key)
	return entry and entry.targetName
end

---------------------------------------------------------------------------------------------------------------------
-- The words
---------------------------------------------------------------------------------------------------------------------
function LastFight.Footer()
	local head
	if Scanner.inCombat then
		head = L[GONE[how or Tracker.status] or "MON_LOST"]
	else
		local now = Compat.Now()
		local age = floor(now - (endedAt or now))
		if age < 60 then head = L.MON_LAST_ENDED:format(age) else head = L.MON_LAST_ENDED_MIN:format(floor(age / 60)) end
	end
	return head .. " · " .. L.MON_LAST_NOTE, head
end

local function aged()
	waiting = false
	ns.Bus.Emit("LAST_FIGHT_AGED")
end

function LastFight.Age()
	if waiting or not endedAt or Scanner.inCombat then return end
	local age = Compat.Now() - endedAt
	local step = age < 60 and 1 or 60
	waiting = Compat.After(step - age % step + 0.01, aged) and true or false
end

---------------------------------------------------------------------------------------------------------------------
-- Events (after the model, the states and the tracker, before the views: TOC order)
---------------------------------------------------------------------------------------------------------------------
local Bus = ns.Bus
Bus.On("THREAT_UPDATED", keepRows)
Bus.On("MOBS_UPDATED", keepMobs)
Bus.On("TARGET_CHANGED", function(key)
	if not key and Scanner.inCombat then how = Tracker.status end
end)
Bus.On("COMBAT_ENDED", function()
	endedAt, fresh, mobsFresh = Compat.Now(), false, false
	-- the views have drawn already (the model answers this event first): their footer starts to count
	if LastFight.count > 0 or Mobs.count > 0 then Bus.Emit("LAST_FIGHT_AGED") end
end)
-- the readings of the fight before go; one made already by the first scan of this one stays (it ran in this event)
Bus.On("COMBAT_STARTED", function()
	endedAt = nil
	if not fresh then LastFight.count, LastFight.mobKey, LastFight.name = 0, nil, nil end
	if not mobsFresh then Mobs.count = 0 end
end)

local function readWanted()
	local FT = ns.FeatureToggles
	wanted = FT == nil or not FT.Active() or FT.Wanted("monitor")
end
Bus.On("CONFIG_LOADED", readWanted)
Bus.On("CONFIG_CHANGED", function(path) if path == MONITOR_PATH then readWanted() end end)

if ns.addon then ns.addon.LastFight = LastFight end
