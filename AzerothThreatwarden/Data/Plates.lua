-- Plates: the registry of the visible nameplates (SPEC-10 §2.1, §4.1, §4.2, §6, §12; ADR 0003, 0023). Lua 5.1.
-- Threatwarden's own. No frame: the plates of M14.4-M14.6 draw from it, the pre-aggro count of M13.3 counts from it.
--
-- One entry per `nameplateN` token now visible (N from 1 to Plates.TOKENS), reused for that token for good (made the
-- first time, then only rewritten: nothing is allocated after the warm-up):
--   unit        the token ("nameplate7")
--   kind        "enemy", "friendly", "player", "personal", "widgets", "object" or "unknown" (§2.1)
--   reason, at  why the kind is "unknown" ("secret", "no-answer", "missing", "error") and the question that said so (2-7)
--   reaction    of an enemy: "hostile", "neutral" or "unknown" (question 7 secret, nil, failing or missing)
--   colour      of an enemy: "hostile", "neutral", "tapped", "unknown" or "secret-tapped" (UnitIsTapDenied secret: the
--               widget picks tapped or the reaction's colour, SPEC-09 Q70)
--   class, classReason   of an enemy: "dragon", "skull", "star", "eye", "crown", "none" or "unknown" with the reason (§6)
--   combat, combatReason of an enemy: true, false, or nil with the reason (UnitAffectingCombat)
-- Never a name, a GUID, a health or a secret value (NP-12): Compat turns every secret answer into nil and its reason.
-- A field is written nil only when it holds a value (put), and a removed entry keeps its fields until it is read again
-- (only live entries are handed out): in Lua 5.1 writing nil to a key the table does not hold, or a value again to a key
-- a collection found nil, takes a new slot, and the reused table is rehashed, which allocates (SPEC-10 §11).
--
-- Consumers (Plates.Want(id, on), like ThreatScanner.Want): "plates" (the plates, M14.4: refused while the `plates`
-- switch is off, NP-09) and "preaggro" (M13.3, SPEC-07 §9.8). Without a consumer no game event is registered and
-- nothing is read. The first consumer registers the base events, reads the instance type and sweeps nameplate1-40 with
-- UnitExists (events may have come while the registry was stopped); the last one unregisters them and empties the
-- registry (PLATE_REMOVED for each entry). The display events are registered only while "plates" is a consumer.
--
--   Base events:    NAME_PLATE_UNIT_ADDED, NAME_PLATE_UNIT_REMOVED, UNIT_FACTION, UNIT_FLAGS, UNIT_CLASSIFICATION_CHANGED,
--                   PLAYER_ENTERING_WORLD (sweep again, instance type again)
--   Display events: UNIT_HEALTH, UNIT_MAXHEALTH, UNIT_NAME_UPDATE, UNIT_LEVEL, RAID_TARGET_UPDATE, PLAYER_TARGET_CHANGED,
--                   NAME_PLATE_CREATED (counted, and handed to Plates.frameCreated, the view's function from M14.4); the
--                   cast events come with M14.6. Never FORBIDDEN_NAME_PLATE_*, never NAME_PLATE_UNIT_BEHIND_CAMERA_CHANGED.
--   Bus (a token and fixed words, never a name or a value): PLATE_ADDED(unit, kind), PLATE_REMOVED(unit),
--                   PLATE_CHANGED(unit, what: "kind", "colour", "class", "flags"), PLATE_UPDATE(unit or nil, part:
--                   "health", "name", "level", "marker", "target").
-- An event for a token that is not in the registry is ignored with one table lookup (no string work).
--
-- Plates.Entry(unit), Plates.Each(fn), Plates.Count(kind), Plates.Want(id, on), Plates.Wanted(id), Plates.DebugLines().
-- The frames on the plates are UI/Plates.lua's (M14.4): it sets Plates.frameCreated and Plates.viewLines.
-- What the client answers on the mobs' plates is [probe P13, P14]; the cost with 40 plates is [probe P10].
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local Plates = {}
ns.Plates, ns.modules.Plates = Plates, Plates

local Compat = ns.Compat
local Unit = Compat.Unit
local type, pairs, pcall = type, pairs, pcall

-- The constants of SPEC-10 §11 that the registry owns (one place each; P10 and P14 may change them).
Plates.TOKENS = 40   -- nameplate1 .. nameplate40: the sweep
Plates.LEAK = 5      -- the game's frame back on screen more than this many times in 10 s: the plate goes back (M14.4)
Plates.LEAK_WINDOW = 10   -- the seconds of that count (SPEC-10 §5.3)
Plates.SIZES = { small = 0.8, medium = 1, large = 1.25 }   -- the scale of the addon's plate per `plates.size` (§10)

Plates.KINDS = { "enemy", "friendly", "player", "personal", "widgets", "object", "unknown" }
Plates.COLOURS = { "hostile", "neutral", "tapped", "unknown", "secret-tapped" }
Plates.CLASSES = { "dragon", "skull", "star", "eye", "crown", "none", "unknown" }

Plates.BASE_EVENTS = { "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "UNIT_FACTION", "UNIT_FLAGS",
	"UNIT_CLASSIFICATION_CHANGED", "PLAYER_ENTERING_WORLD" }
Plates.DISPLAY_EVENTS = { "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_NAME_UPDATE", "UNIT_LEVEL", "RAID_TARGET_UPDATE",
	"PLAYER_TARGET_CHANGED", "NAME_PLATE_CREATED" }

local TOKENS, TOKEN_INDEX = {}, {}
for i = 1, Plates.TOKENS do
	TOKENS[i] = "nameplate" .. i
	TOKEN_INDEX[TOKENS[i]] = i
end
Plates.TOKEN_LIST = TOKENS

local entries = {}    -- token -> its entry (kept for good, `live` while the token is visible)
Plates.consumers = {} -- id -> true
Plates.running = false    -- the base events are registered
Plates.display = false    -- the display events are registered
Plates.instanceType = nil -- "raid", "party", "none"... (a fixed word of the client), nil when unknown
Plates.frameCreated = nil -- function(plateFrame) of the view (M14.4), called at NAME_PLATE_CREATED
Plates.viewLines = nil    -- function() -> lines of the view (UI/Plates.lua, M14.4) for the *Nameplates* section

-- Counters for /atw debug (numbers only).
Plates.stats = { added = 0, removed = 0, changed = 0, updates = 0, sweeps = 0, ignored = 0, gone = 0, created = 0,
	refused = 0, reads = 0 }
local stats = Plates.stats

local function emit(event, ...)
	if ns.Bus then ns.Bus.Emit(event, ...) end
end

---------------------------------------------------------------------------------------------------------------------
-- The questions (§2.1), the colour and the classification (§6)
---------------------------------------------------------------------------------------------------------------------
-- Compat's reasons as the registry names them (§4.1): "nil" and "no-unit" are no answer.
local REASONS = { secret = "secret", missing = "missing", error = "error", ["nil"] = "no-answer",
	["no-unit"] = "no-answer" }

-- e[key] = value, without writing nil to a key the entry does not hold (no new slot, no rehash: see the top).
local function put(e, key, value)
	if value ~= nil or e[key] ~= nil then e[key] = value end
end

local function unknown(e, reason, at)
	e.kind, e.reason, e.at = "unknown", REASONS[reason] or "no-answer", at
	return "unknown"
end

local function settle(e, kind)
	e.kind = kind
	if e.reason ~= nil then e.reason, e.at = nil, nil end   -- set together (unknown): no nil to a key not held
	return kind
end

-- The class of an enemy (§6): the classification first, a boss in a raid a dragon, elsewhere a skull.
local function classify(e)
	local unit = e.unit
	local c, reason = Unit.Classification(unit)
	stats.reads = stats.reads + 1
	if reason then
		e.class, e.classReason = "unknown", REASONS[reason] or "no-answer"
		return
	end
	local boss = c == "worldboss"
	if not boss then
		local isBoss = Unit.IsBossMob(unit)   -- secret, nil or failing: not a boss, the classification decides
		stats.reads = stats.reads + 1
		boss = isBoss == true
	end
	if e.classReason ~= nil then e.classReason = nil end
	if boss then
		e.class = Plates.instanceType == "raid" and "dragon" or "skull"   -- an unknown instance: never a dragon
	elseif c == "rareelite" then
		e.class = "crown"
	elseif c == "elite" then
		e.class = "star"
	elseif c == "rare" then
		e.class = "eye"
	else
		e.class = "none"
	end
end

-- The colour of an enemy: tapped first, then the reaction.
local function colourOf(e)
	local tapped, reason = Unit.IsTapDenied(e.unit)
	stats.reads = stats.reads + 1
	if tapped == true then
		e.colour = "tapped"
	elseif reason == "secret" then
		e.colour = "secret-tapped"
	else
		e.colour = e.reaction   -- not tapped, or tapped not known: the reaction's colour (§2.2)
	end
end

local function readCombat(e)
	local combat, reason = Unit.AffectingCombat(e.unit)
	stats.reads = stats.reads + 1
	if combat ~= nil or e.combat ~= nil then e.combat = combat end
	if reason then
		e.combatReason = REASONS[reason] or "no-answer"
	elseif e.combatReason ~= nil then
		e.combatReason = nil
	end
end

-- One question: the answer, or nil after marking the entry unknown.
local function question(e, fn, at, a, b)
	local value, reason = fn(a, b)
	stats.reads = stats.reads + 1
	if reason then
		unknown(e, reason, at)
		return nil
	end
	return value
end

-- The questions of §2.1 in order, from question `from` (5 after a change of faction or flags, when the kind was
-- decided past question 4). Returns the kind, or "gone" when the unit no longer exists.
local function questions(e, from)
	local unit = e.unit
	if from <= 1 then
		local exists = Unit.Exists(unit)
		stats.reads = stats.reads + 1
		if exists ~= true then return "gone" end
	end
	local v
	if from <= 2 then
		v = question(e, Unit.IsUnit, 2, unit, "player")
		if v == nil then return "unknown" end
		if v then return settle(e, "personal") end
	end
	if from <= 3 then
		v = question(e, Unit.WidgetsOnly, 3, unit)
		if v == nil then return "unknown" end
		if v then return settle(e, "widgets") end
	end
	if from <= 4 then
		v = question(e, Unit.IsGameObject, 4, unit)
		if v == nil then return "unknown" end
		if v then return settle(e, "object") end
	end
	v = question(e, Unit.IsPlayer, 5, unit)
	if v == nil then return "unknown" end
	if not v then
		v = question(e, Unit.PlayerControlled, 5, unit)
		if v == nil then return "unknown" end
	end
	if v then return settle(e, "player") end
	v = question(e, Unit.CanAttack, 6, "player", unit)
	if v == nil then return "unknown" end
	if not v then return settle(e, "friendly") end
	local reaction, reason = Unit.Reaction(unit, "player")
	stats.reads = stats.reads + 1
	if reason then
		e.reaction = "unknown"           -- an enemy with its reaction unknown: the colour `unknown` (§8)
	elseif reaction >= 5 then
		return settle(e, "friendly")
	elseif reaction == 4 then
		e.reaction = "neutral"
	else
		e.reaction = "hostile"
	end
	return settle(e, "enemy")
end

-- Asks everything of an entry; the enemy's parts are cleared for any other kind.
local function read(e, from)
	local kind = questions(e, from)
	if kind == "gone" then return kind end
	if kind == "enemy" then
		colourOf(e)
		classify(e)
		readCombat(e)
	else
		put(e, "reaction", nil)
		put(e, "colour", nil)
		put(e, "class", nil)
		put(e, "classReason", nil)
		put(e, "combat", nil)
		put(e, "combatReason", nil)
	end
	-- secret kind questions on a plate: `restricted` (SPEC-10 §12), once; never over `off` or `missing`
	if kind == "unknown" and e.reason == "secret" and Compat.Capability("plates") == Compat.UNKNOWN then
		Compat:SetCapability("plates", Compat.RESTRICTED, "kind questions secret")
	end
	return kind
end

---------------------------------------------------------------------------------------------------------------------
-- Entries
---------------------------------------------------------------------------------------------------------------------
local function entryOf(unit)
	local e = entries[unit]
	if not e then
		e = { unit = unit, live = false }
		entries[unit] = e
	end
	return e
end

-- The fields stay until the entry is read again (it is not handed out meanwhile): clearing them would rehash it.
local function drop(e)
	e.live = false
	stats.removed = stats.removed + 1
	emit("PLATE_REMOVED", e.unit)
end

-- A token that appeared: a new entry and PLATE_ADDED, or nothing when the unit is already gone. `exists`: the sweep has
-- just asked UnitExists (the questions start at 2: one read less per token, SPEC-10 §11).
local function add(unit, exists)
	local e = entryOf(unit)
	if e.live then drop(e) end   -- a second ADDED without REMOVED: the unit may be another one
	if read(e, exists and 2 or 1) == "gone" then
		stats.gone = stats.gone + 1
		return
	end
	e.live = true
	stats.added = stats.added + 1
	emit("PLATE_ADDED", unit, e.kind)
end

-- The live entry of a token of an event, nil for any other (one lookup, no string work).
local function live(unit)
	local e = entries[unit]
	if e and e.live then return e end
	return nil
end

-- Questions 5-7 again (a change of faction or flags): PLATE_CHANGED for what changed, PLATE_REMOVED when it is gone.
local function recheck(e)
	local kind, colour, class, reaction = e.kind, e.colour, e.class, e.reaction
	local from = (kind == "unknown" and (e.at or 1) < 5) and 1 or 5
	if kind == "personal" or kind == "widgets" or kind == "object" then return true end   -- a faction changes none
	if read(e, from) == "gone" then
		drop(e)
		return false
	end
	if e.kind ~= kind then
		stats.changed = stats.changed + 1
		emit("PLATE_CHANGED", e.unit, "kind")
	elseif e.colour ~= colour or e.reaction ~= reaction then   -- a secret-tapped colour hides the reaction (M14.5)
		stats.changed = stats.changed + 1
		emit("PLATE_CHANGED", e.unit, "colour")
	elseif e.class ~= class then
		stats.changed = stats.changed + 1
		emit("PLATE_CHANGED", e.unit, "class")
	end
	return true
end

-- The classes again (the instance type changed): PLATE_CHANGED(class) for each enemy whose icon changed.
local function reclassAll()
	for i = 1, #TOKENS do
		local e = entries[TOKENS[i]]
		if e and e.live and e.kind == "enemy" then
			local class = e.class
			classify(e)
			if e.class ~= class then
				stats.changed = stats.changed + 1
				emit("PLATE_CHANGED", e.unit, "class")
			end
		end
	end
end

local function readInstance()
	local old = Plates.instanceType
	Plates.instanceType = Compat.InstanceType()
	return Plates.instanceType ~= old
end

-- nameplate1-40 with UnitExists: new tokens added, vanished ones removed.
local function sweep()
	stats.sweeps = stats.sweeps + 1
	for i = 1, #TOKENS do
		local unit = TOKENS[i]
		local exists = Unit.Exists(unit)
		stats.reads = stats.reads + 1
		local e = entries[unit]
		if exists == true then
			if not (e and e.live) then add(unit, true) end
		elseif e and e.live then
			drop(e)
		end
	end
end

---------------------------------------------------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------------------------------------------------
local handlers = {}

function handlers.NAME_PLATE_UNIT_ADDED(_, unit)
	if TOKEN_INDEX[unit] == nil then   -- a secret, a missing or another token: one lookup
		stats.ignored = stats.ignored + 1
		return
	end
	add(unit)
end

function handlers.NAME_PLATE_UNIT_REMOVED(_, unit)
	local e = live(unit)
	if e then drop(e) end
end

function handlers.UNIT_FACTION(_, unit)
	local e = live(unit)
	if e then recheck(e) end
end

function handlers.UNIT_FLAGS(_, unit)
	local e = live(unit)
	if e and recheck(e) then
		if e.kind == "enemy" then readCombat(e) end
		stats.changed = stats.changed + 1
		emit("PLATE_CHANGED", e.unit, "flags")   -- every UNIT_FLAGS (the pre-aggro asks its question 7 again)
	end
end

function handlers.UNIT_CLASSIFICATION_CHANGED(_, unit)
	local e = live(unit)
	if not e or e.kind ~= "enemy" then return end
	local class = e.class
	classify(e)
	if e.class ~= class then
		stats.changed = stats.changed + 1
		emit("PLATE_CHANGED", e.unit, "class")
	end
end

function handlers.PLAYER_ENTERING_WORLD()
	local changed = readInstance()
	sweep()
	if changed then reclassAll() end
end

local function update(unit, part)
	stats.updates = stats.updates + 1
	emit("PLATE_UPDATE", unit, part)
end

function handlers.UNIT_HEALTH(_, unit) if live(unit) then update(unit, "health") end end
function handlers.UNIT_MAXHEALTH(_, unit) if live(unit) then update(unit, "health") end end
function handlers.UNIT_NAME_UPDATE(_, unit) if live(unit) then update(unit, "name") end end
function handlers.UNIT_LEVEL(_, unit) if live(unit) then update(unit, "level") end end
function handlers.RAID_TARGET_UPDATE() update(nil, "marker") end
function handlers.PLAYER_TARGET_CHANGED() update(nil, "target") end

function handlers.NAME_PLATE_CREATED(_, frame)
	stats.created = stats.created + 1
	local fn = Plates.frameCreated
	if type(fn) == "function" then
		local ok, err = pcall(fn, frame)
		if not ok and ns.Diagnostics then ns.Diagnostics.Record(err) end
	end
end

-- Every game event of the registry comes through here (AceEvent calls it with the event's name first).
function Plates.OnEvent(event, ...)
	local fn = handlers[event]
	if fn then fn(event, ...) end
end

---------------------------------------------------------------------------------------------------------------------
-- Consumers
---------------------------------------------------------------------------------------------------------------------
Plates.registered = {}   -- event -> true while the registry has it registered

local function embed()
	if Plates.RegisterEvent then return true end
	local AceEvent = LibStub and LibStub("AceEvent-3.0", true)
	if not AceEvent then return false end
	AceEvent:Embed(Plates)
	return true
end

-- Registers `list`; a refused event is counted and unregistered again. Returns false when one was refused.
local function register(list)
	local all = true
	for i = 1, #list do
		local event = list[i]
		if pcall(Plates.RegisterEvent, Plates, event, Plates.OnEvent) then
			Plates.registered[event] = true
		else
			all = false
			stats.refused = stats.refused + 1
			pcall(Plates.UnregisterEvent, Plates, event)
			if event == "NAME_PLATE_UNIT_ADDED" then
				Compat:SetCapability("plates", Compat.MISSING, "NAME_PLATE_UNIT_ADDED refused")
			end
		end
	end
	return all
end

local function unregister(list)
	for i = 1, #list do
		pcall(Plates.UnregisterEvent, Plates, list[i])
		Plates.registered[list[i]] = nil
	end
end

local function hasConsumer()
	for _ in pairs(Plates.consumers) do return true end
	return false
end

local function start()
	if not embed() then return false end
	Plates.running = true
	register(Plates.BASE_EVENTS)
	readInstance()
	sweep()
	return true
end

local function stop()
	unregister(Plates.BASE_EVENTS)
	Plates.running = false
	for i = 1, #TOKENS do
		local e = entries[TOKENS[i]]
		if e and e.live then drop(e) end
	end
end

-- Matches the registered events with the consumers. Returns whether the registry runs.
function Plates.Refresh()
	local want = hasConsumer() and not (ns.addon and ns.addon.isForever == false)
	local display = want and Plates.consumers.plates == true
	if want and not Plates.running then start() end
	if display and not Plates.display and Plates.running then
		Plates.display = true
		register(Plates.DISPLAY_EVENTS)
	elseif not display and Plates.display then
		Plates.display = false
		unregister(Plates.DISPLAY_EVENTS)
	end
	if not want and Plates.running then stop() end
	return Plates.running
end

-- A consumer wants the registry (on) or no longer (off): "plates" (refused while the `plates` switch is off) or
-- "preaggro". Returns whether the registry runs.
function Plates.Want(id, on)
	if type(id) ~= "string" or Compat.IsSecret(id) then return false end
	if on and id == "plates" and not (ns.Features and ns.Features.On("plates")) then return Plates.running end
	Plates.consumers[id] = on and true or nil
	return Plates.Refresh()
end

function Plates.Wanted(id) return Plates.consumers[id] == true end

---------------------------------------------------------------------------------------------------------------------
-- Reading the registry
---------------------------------------------------------------------------------------------------------------------
-- The entry of a visible token, nil for any other. The table is the registry's: read it, never keep or change it.
function Plates.Entry(unit)
	if type(unit) ~= "string" or Compat.IsSecret(unit) then return nil end
	return live(unit)
end

-- fn(entry) for each visible entry in token order; nothing allocated.
function Plates.Each(fn)
	for i = 1, #TOKENS do
		local e = entries[TOKENS[i]]
		if e and e.live then fn(e) end
	end
end

-- How many visible entries are of `kind` (every entry when kind is nil).
function Plates.Count(kind)
	local n = 0
	for i = 1, #TOKENS do
		local e = entries[TOKENS[i]]
		if e and e.live and (kind == nil or e.kind == kind) then n = n + 1 end
	end
	return n
end

---------------------------------------------------------------------------------------------------------------------
-- /atw debug, section *Nameplates* (§12): counts and fixed words only (NP-12)
---------------------------------------------------------------------------------------------------------------------
local function consumerList()
	local list = {}
	for _, id in ipairs({ "plates", "preaggro" }) do
		if Plates.consumers[id] then list[#list + 1] = id end
	end
	for id in pairs(Plates.consumers) do
		if id ~= "plates" and id ~= "preaggro" then list[#list + 1] = id end
	end
	return #list > 0 and table.concat(list, ", ") or "none"
end

local function counts(field, words)
	local n = {}
	for i = 1, #words do n[words[i]] = 0 end
	for i = 1, #TOKENS do
		local e = entries[TOKENS[i]]
		local value = e and e.live and e[field]
		if value and n[value] then n[value] = n[value] + 1 end
	end
	local parts = {}
	for i = 1, #words do parts[i] = words[i] .. " " .. n[words[i]] end
	return table.concat(parts, ", ")
end

function Plates.DebugLines()
	local on = ns.Features and ns.Features.On("plates")
	local others = Plates.stoppedBy
	local state = on and (others and ("off (" .. others .. ")") or "on") or "off (switch)"
	local lines = { "Nameplates: " .. state .. " · consumers " .. consumerList() }
	if not Plates.running then
		lines[#lines + 1] = "registry: stopped"
	else
		lines[#lines + 1] = ("units %d (%s)"):format(Plates.Count(), counts("kind", Plates.KINDS))
		lines[#lines + 1] = "colour: " .. counts("colour", Plates.COLOURS)
		lines[#lines + 1] = "class: " .. counts("class", Plates.CLASSES)
		local unknown = {}
		for _, why in ipairs({ "secret", "no-answer", "missing", "error" }) do
			local n = 0
			Plates.Each(function(e) if e.kind == "unknown" and e.reason == why then n = n + 1 end end)
			unknown[#unknown + 1] = why .. " " .. n
		end
		lines[#lines + 1] = "unknown: " .. table.concat(unknown, ", ")
		lines[#lines + 1] = ("instance: %s · display events: %s"):format(Plates.instanceType or "unknown",
			Plates.display and "on" or "off")
	end
	lines[#lines + 1] = ("events: added %d, removed %d, changed %d, updates %d, sweeps %d, gone %d, ignored %d, "
		.. "created %d, refused %d · reads %d"):format(stats.added, stats.removed, stats.changed, stats.updates,
		stats.sweeps, stats.gone, stats.ignored, stats.created, stats.refused, stats.reads)
	local view = Plates.viewLines
	if type(view) == "function" then
		local ok, more = pcall(view)
		if ok and type(more) == "table" then
			for i = 1, #more do lines[#lines + 1] = more[i] end
		end
	end
	lines[#lines + 1] = "stopped by: " .. (others or "none")
	return lines
end

---------------------------------------------------------------------------------------------------------------------
-- PLAYER_LOGIN
---------------------------------------------------------------------------------------------------------------------
Plates.stoppedBy = nil   -- the folder of a nameplate addon of Compat.Plates.OTHERS loaded at login (§9), or nil

function Plates.Enable()
	Plates.stoppedBy = (Compat.Plates.OthersLoaded())
	if Plates.stoppedBy then Compat:SetCapability("plates", "off", Plates.stoppedBy) end
	if ns.addon and ns.addon.AddDebugSection then ns.addon:AddDebugSection("Nameplates", Plates.DebugLines) end
	return true
end
if ns.OnEnable then ns.OnEnable(Plates.Enable) end

if ns.addon then ns.addon.Plates = Plates end
