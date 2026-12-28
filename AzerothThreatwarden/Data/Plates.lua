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
--   combat, combatReason of an enemy: true, false, or nil with the reason (UnitAffectingCombat), read when the plate
--               appears, at UNIT_FLAGS and, since that event may be missing or early, when Data/PlateThreat.lua's tick asks
--               again (Plates.CheckCombat)
--   cast        of an enemy while the cast events are registered (M14.6): "cast", "channel" or false (a fixed word:
--               never the spell), with castSerial counting the casts begun on that token (the view fills a bar once
--               per cast); both made with the entry
-- Never a name, a GUID, a health or a secret value (NP-12): Compat turns every secret answer into nil and its reason.
-- A field is written nil only when it holds a value (put), and a removed entry keeps its fields until it is read again
-- (only live entries are handed out): in Lua 5.1 writing nil to a key the table does not hold, or a value again to a key
-- a collection found nil, takes a new slot, and the reused table is rehashed, which allocates (SPEC-10 §11).
--
-- Consumers (Plates.Want(id, on), like ThreatScanner.Want): "plates" (the plates, M14.4: refused while the `plates`
-- switch is off, NP-09), "preaggro" (M13.3, SPEC-07 §9.8), "tactics" (M17.3) and "vigil" (Data/Proximity.lua, M21.4, SPEC-11
-- §6.4, only out of combat). Without a consumer no game event is registered and
-- nothing is read. The first consumer registers the base events, reads the instance type and sweeps nameplate1-40 with
-- UnitExists (events may have come while the registry was stopped); the last one unregisters them and empties the
-- registry (PLATE_REMOVED for each entry). The display events are registered only while "plates" is a consumer.
--
--   Base events:    NAME_PLATE_UNIT_ADDED, NAME_PLATE_UNIT_REMOVED, UNIT_FACTION, UNIT_FLAGS, UNIT_CLASSIFICATION_CHANGED,
--                   PLAYER_ENTERING_WORLD (sweep again, instance type again)
--   Display events: UNIT_HEALTH, UNIT_MAXHEALTH, UNIT_NAME_UPDATE, UNIT_LEVEL, RAID_TARGET_UPDATE, PLAYER_TARGET_CHANGED,
--                   NAME_PLATE_CREATED (counted, and handed to Plates.frameCreated, the view's function from M14.4).
--                   Never FORBIDDEN_NAME_PLATE_*, never NAME_PLATE_UNIT_BEHIND_CAMERA_CHANGED.
--   Cast events:    UNIT_SPELLCAST_START, _STOP, _FAILED, _INTERRUPTED, _DELAYED, _CHANNEL_START, _CHANNEL_UPDATE,
--                   _CHANNEL_STOP, _INTERRUPTIBLE, _NOT_INTERRUPTIBLE (M14.6): with the display events while the view
--                   wants casts (Plates.WantCasts, the setting `plates.cast`), or while another consumer wants them
--                   (Plates.WantCasts(on, id): "tactics", the cast watch of M17.3, also without the view; the view
--                   draws a bar only while it wants casts itself, Plates.castsWanted). Only the unit token of the
--                   payload is used. A cast already going when a plate appears (or when the casts are turned on) is asked once
--                   (Compat.Plates.Casting) and begins like any other.
--   Bus (a token and fixed words, never a name or a value): PLATE_ADDED(unit, kind), PLATE_REMOVED(unit),
--                   PLATE_CHANGED(unit, what: "kind", "colour", "class", "flags"), PLATE_UPDATE(unit or nil, part:
--                   "health", "name", "level", "marker", "target", and for a cast "cast" (delayed, channel updated) or
--                   "lock" (interruptible or not)), PLATE_CAST_STARTED(unit, kind: "cast", "channel"),
--                   PLATE_CAST_ENDED(unit, kind, why: "stop", "interrupted", "failed", "removed"): no spell data.
-- An event for a token that is not in the registry is ignored with one table lookup (no string work).
--
-- Plates.Entry(unit), Plates.Each(fn), Plates.Count(kind), Plates.Want(id, on), Plates.Wanted(id), Plates.DebugLines().
-- The frames on the plates are UI/Plates.lua's (M14.4), in the module AzerothThreatwarden_Plateswarden since M14.6b
-- (ADR 0026, SPEC-10 §4.5): the module joins the core's namespace (Core/Init.lua's JoinModule, with the version of the
-- interface Plates.MODULE_API), then its view registers here once (Plates.RegisterView) and sets Plates.frameCreated
-- and Plates.viewLines. Plates.Module() says "loaded", "missing" (unticked in the AddOns list, or not installed) or
-- "version" (a module of another version, refused). Without a view the consumer "plates" is refused: the core alone
-- never registers a display event and never touches a frame of the game.
-- What the client answers on the mobs' plates is [probe P13, P14]; the cost with 40 plates is [probe P10].
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local Plates = {}
ns.Plates, ns.modules.Plates = Plates, Plates

local Compat = ns.Compat
local Scanner = ns.ThreatScanner   -- the real one: demo mode puts an invented one in ns.ThreatScanner (Core/Demo.lua)
-- The questions about the registry's own tokens (TOKEN_LIST and "player": never a token of an event), M14.6
local Unit = Compat.OwnUnit
local type, pairs, pcall = type, pairs, pcall

-- The constants of SPEC-10 §11 that the registry owns (one place each; P10 and P14 may change them).
Plates.TOKENS = 40   -- nameplate1 .. nameplate40: the sweep
Plates.LEAK = 5      -- the game's frame back on screen more than this many times in 10 s: the plate goes back (M14.4)
Plates.LEAK_WINDOW = 10   -- the seconds of that count (SPEC-10 §5.3)

Plates.KINDS = { "enemy", "friendly", "player", "personal", "widgets", "object", "unknown" }
Plates.COLOURS = { "hostile", "neutral", "tapped", "unknown", "secret-tapped" }
Plates.CLASSES = { "dragon", "skull", "star", "eye", "crown", "none", "unknown" }

Plates.BASE_EVENTS = { "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "UNIT_FACTION", "UNIT_FLAGS",
	"UNIT_CLASSIFICATION_CHANGED", "PLAYER_ENTERING_WORLD" }
Plates.DISPLAY_EVENTS = { "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_NAME_UPDATE", "UNIT_LEVEL", "RAID_TARGET_UPDATE",
	"PLAYER_TARGET_CHANGED", "NAME_PLATE_CREATED" }
Plates.CAST_EVENTS = { "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED",
	"UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_DELAYED", "UNIT_SPELLCAST_CHANNEL_START",
	"UNIT_SPELLCAST_CHANNEL_UPDATE", "UNIT_SPELLCAST_CHANNEL_STOP", "UNIT_SPELLCAST_INTERRUPTIBLE",
	"UNIT_SPELLCAST_NOT_INTERRUPTIBLE" }
Plates.CAST_ENDS = { "stop", "interrupted", "failed", "removed" }

local TOKENS, TOKEN_INDEX = {}, {}
for i = 1, Plates.TOKENS do
	TOKENS[i] = "nameplate" .. i
	TOKEN_INDEX[TOKENS[i]] = i
end
-- One table each for every part that asks about the plates (Data/Proximity.lua too): read, never written into.
Plates.TOKEN_LIST, Plates.TOKEN_INDEX = TOKENS, TOKEN_INDEX

local entries = {}    -- token -> its entry (kept for good, `live` while the token is visible)
Plates.consumers = {} -- id -> true
Plates.running = false    -- the base events are registered
Plates.display = false    -- the display events are registered
Plates.casts = false      -- the cast events are registered (M14.6)
Plates.castsWanted = false   -- the view wants casts (Plates.WantCasts: the setting `plates.cast`)
Plates.castUsers = {}        -- id -> true: another consumer wants the casts (M17.3: "tactics")
Plates.instanceType = nil -- "raid", "party", "none"... (a fixed word of the client), nil when unknown
Plates.frameCreated = nil -- function(plateFrame) of the view (M14.4), called at NAME_PLATE_CREATED
Plates.viewLines = nil    -- function() -> lines of the view (UI/Plates.lua, M14.4) for the *Nameplates* section

-- The module of the drawn plates (ADR 0026). Its folder and its title in the AddOns list are the owner's to confirm
-- (SPEC-09 Q76): they change here, in the module's folder and .toc, and nowhere else in the code.
Plates.MODULE = "AzerothThreatwarden_Plateswarden"
Plates.MODULE_TITLE = "Azeroth Threatwarden: Plateswarden"
Plates.MODULE_API = 3     -- the version of the interface between the core and the module (Module.lua's API; 2: M15.3,
                          -- the module draws from ns.PlateThreat; 3: M21.6, it listens to VIGIL_MARK_CHANGED)
Plates.view = nil         -- the module's view once registered: Refresh(), Active(), DebugLines()
if ns.MODULES then ns.MODULES[Plates.MODULE] = Plates.MODULE_API end

-- Counters for /atw debug (numbers only).
Plates.stats = { added = 0, removed = 0, changed = 0, updates = 0, sweeps = 0, ignored = 0, gone = 0, created = 0,
	refused = 0, reads = 0, castStarted = 0, castEnded = 0, castUpdates = 0 }
local stats = Plates.stats
-- The casts ended, per why (M14.6).
Plates.castEnds = { stop = 0, interrupted = 0, failed = 0, removed = 0 }
local castEnds = Plates.castEnds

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

-- Asks the combat of a live enemy entry again without an event (Data/PlateThreat.lua's tick, SPEC-10 §15.9). When the
-- answer changed: PLATE_CHANGED(unit, "flags"), as UNIT_FLAGS says it, and true.
function Plates.CheckCombat(e)
	local was = e.combat
	readCombat(e)
	if e.combat == was then return false end
	stats.changed = stats.changed + 1
	emit("PLATE_CHANGED", e.unit, "flags")
	return true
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
		e = { unit = unit, live = false, cast = false, castSerial = 0 }
		entries[unit] = e
	end
	return e
end

-- The cast of an entry ends (why: "stop", "interrupted", "failed", "removed").
local function endCast(e, why)
	local kind = e.cast
	if not kind then return end
	e.cast = false   -- never nil again (see the top)
	stats.castEnded = stats.castEnded + 1
	castEnds[why] = castEnds[why] + 1
	emit("PLATE_CAST_ENDED", e.unit, kind, why)
end

-- A cast of `kind` begins on an entry; one still going ends first (no STOP came for it).
local function startCast(e, kind)
	if e.cast then endCast(e, "stop") end
	e.cast = kind
	e.castSerial = e.castSerial + 1
	stats.castStarted = stats.castStarted + 1
	emit("PLATE_CAST_STARTED", e.unit, kind)
end

-- A cast already going on an enemy (the plate appeared, or the casts were turned on): asked once.
local function readCast(e)
	if not Plates.casts or e.kind ~= "enemy" or e.cast then return end
	local kind = Compat.Plates.Casting(e.unit)
	stats.reads = stats.reads + 1
	if kind then startCast(e, kind) end
end

-- The fields stay until the entry is read again (it is not handed out meanwhile): clearing them would rehash it.
local function drop(e)
	endCast(e, "removed")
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
	if Plates.casts and e.kind == "enemy" then readCast(e) end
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
		if e.kind ~= "enemy" then endCast(e, "removed") end
		stats.changed = stats.changed + 1
		emit("PLATE_CHANGED", e.unit, "kind")
		if e.kind == "enemy" then readCast(e) end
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
	local index = TOKEN_INDEX[unit]
	if index == nil then   -- a secret, a missing or another token: one lookup
		stats.ignored = stats.ignored + 1
		return
	end
	add(TOKENS[index])   -- the registry's own string from now on (Compat.OwnUnit)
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

-- The casts (M14.6): only an enemy's; the first event that ends a cast says why (SPEC-09 Q75).
local function caster(unit)
	local e = live(unit)
	if e and e.kind == "enemy" then return e end
	return nil
end

local function castUpdate(e, part)
	stats.castUpdates = stats.castUpdates + 1
	update(e.unit, part)
end

function handlers.UNIT_SPELLCAST_START(_, unit)
	local e = caster(unit)
	if e then startCast(e, "cast") end
end
function handlers.UNIT_SPELLCAST_CHANNEL_START(_, unit)
	local e = caster(unit)
	if e then startCast(e, "channel") end
end
function handlers.UNIT_SPELLCAST_STOP(_, unit)
	local e = caster(unit)
	if e and e.cast == "cast" then endCast(e, "stop") end
end
function handlers.UNIT_SPELLCAST_CHANNEL_STOP(_, unit)
	local e = caster(unit)
	if e and e.cast == "channel" then endCast(e, "stop") end
end
function handlers.UNIT_SPELLCAST_FAILED(_, unit)
	local e = caster(unit)
	if e and e.cast == "cast" then endCast(e, "failed") end
end
function handlers.UNIT_SPELLCAST_INTERRUPTED(_, unit)
	local e = caster(unit)
	if e and e.cast then endCast(e, "interrupted") end
end
function handlers.UNIT_SPELLCAST_DELAYED(_, unit)
	local e = caster(unit)
	if e and e.cast == "cast" then castUpdate(e, "cast") end
end
function handlers.UNIT_SPELLCAST_CHANNEL_UPDATE(_, unit)
	local e = caster(unit)
	if e and e.cast == "channel" then castUpdate(e, "cast") end
end
function handlers.UNIT_SPELLCAST_INTERRUPTIBLE(_, unit)
	local e = caster(unit)
	if e and e.cast then castUpdate(e, "lock") end
end
handlers.UNIT_SPELLCAST_NOT_INTERRUPTIBLE = handlers.UNIT_SPELLCAST_INTERRUPTIBLE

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

-- The casts turned on (each enemy already casting begins its cast) or off (each cast ends, "removed").
local function castsOn(on)
	if on then
		Plates.casts = true
		register(Plates.CAST_EVENTS)
		for i = 1, #TOKENS do
			local e = entries[TOKENS[i]]
			if e and e.live then readCast(e) end
		end
	else
		Plates.casts = false
		unregister(Plates.CAST_EVENTS)
		for i = 1, #TOKENS do
			local e = entries[TOKENS[i]]
			if e and e.cast then endCast(e, "removed") end
		end
	end
end

-- Matches the registered events with the consumers. Returns whether the registry runs.
function Plates.Refresh()
	local want = hasConsumer() and not (ns.addon and ns.addon.isForever == false)
	local display = want and Plates.consumers.plates == true
	local casts = want and ((display and Plates.castsWanted) or next(Plates.castUsers) ~= nil)
	if want and not Plates.running then start() end
	if not casts and Plates.casts then castsOn(false) end
	if display and not Plates.display and Plates.running then
		Plates.display = true
		register(Plates.DISPLAY_EVENTS)
	elseif not display and Plates.display then
		Plates.display = false
		unregister(Plates.DISPLAY_EVENTS)
	end
	if casts and not Plates.casts and Plates.running then castsOn(true) end
	if not want and Plates.running then stop() end
	return Plates.running
end

-- The view wants the casts of the enemies (the setting `plates.cast`, M14.6) or no longer: registered only while the
-- "plates" consumer is there too. With `id` another consumer wants them (M17.3: "tactics"), registered while it is a
-- consumer of the registry (Plates.Want). Returns whether they are registered.
function Plates.WantCasts(on, id)
	if id ~= nil then
		if type(id) ~= "string" or Compat.IsSecret(id) then return Plates.casts end
		Plates.castUsers[id] = on and true or nil
	else
		Plates.castsWanted = on and true or false
	end
	Plates.Refresh()
	return Plates.casts
end

-- A consumer wants the registry (on) or no longer (off): "plates" (refused while the `plates` switch is off),
-- "preaggro", "tactics" or "vigil". Returns whether the registry runs.
function Plates.Want(id, on)
	if type(id) ~= "string" or Compat.IsSecret(id) then return false end
	if on and id == "plates" and not (ns.Features and ns.Features.On("plates") and Plates.view) then
		return Plates.running   -- the switch is off, or the module is not loaded (ADR 0026)
	end
	Plates.consumers[id] = on and true or nil
	-- The threat on the plates keeps the scanner's shared readings only while the plates are wanted (M23.5, SPEC-03 §8.5):
	-- they follow the plates here, without a listener on `plates.enabled`, whose turn-on has no work to spare (§8.8), so
	-- they are asked again when the plates go, and when they come back only if they had stopped.
	if id == "plates" and Scanner and (not on or not Scanner.enabled) then Scanner.SyncReaders() end
	return Plates.Refresh()
end

function Plates.Wanted(id) return Plates.consumers[id] == true end

-- The module's view registers itself (UI/Plates.lua, at load): once, a table with Refresh, Active and DebugLines.
-- Returns whether it was taken.
function Plates.RegisterView(view)
	if Plates.view ~= nil or type(view) ~= "table" then return false end
	if type(view.Refresh) ~= "function" or type(view.Active) ~= "function" then return false end
	Plates.view = view
	return true
end

-- The module of the drawn plates: "loaded" (its view registered), "version" (written for another version of the
-- interface: refused by Core/Init.lua) or "missing" (unticked in the AddOns list, not installed, or failed to load).
function Plates.Module()
	if Plates.view ~= nil then return "loaded" end
	if ns.moduleState and ns.moduleState[Plates.MODULE] == "version" then return "version" end
	return "missing"
end

---------------------------------------------------------------------------------------------------------------------
-- Reading the registry
---------------------------------------------------------------------------------------------------------------------
-- The entry of a visible token, nil for any other. The table is the registry's: read it, never keep or change it.
function Plates.Entry(unit)
	if type(unit) ~= "string" or Compat.IsSecret(unit) then return nil end
	return live(unit)
end

-- The same for a string of Plates.TOKEN_LIST only (never a token of an event): its type and secrecy are not checked again,
-- as in Compat.OwnUnit. Data/PlateThreat.lua asks it for 40 plates at every pass.
Plates.OwnEntry = live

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
	local lines = { "Nameplates: " .. state .. " · module " .. Plates.Module() .. " · consumers " .. consumerList() }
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
		local casting, secret = 0, 0
		Plates.Each(function(e)
			if e.cast then
				casting = casting + 1
				if Compat.Plates.CastSecret(e.unit) == true then secret = secret + 1 end
			end
		end)
		lines[#lines + 1] = ("casts: %s · casting %d (answers secret %d) · started %d, ended %d (stop %d, interrupted %d, "
			.. "failed %d, removed %d), updates %d"):format(Plates.casts and "on" or "off", casting, secret,
			stats.castStarted, stats.castEnded, castEnds.stop, castEnds.interrupted, castEnds.failed, castEnds.removed,
			stats.castUpdates)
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
	local threat = ns.PlateThreat   -- the threat on the plates (M15.2, SPEC-10 §15.12)
	if threat and threat.DebugLine then
		lines[#lines + 1] = threat.DebugLine()
		if threat.enabled then lines[#lines + 1] = threat.FightLine() end
	end
	-- the call icons (M18.4, SPEC-10 §16.11): only with their switch, so that the section stays that of v0.17.0 (CI-09);
	-- `off (switch)` then means `plates` or `platethreat` is off
	local calls = ns.CallIcons
	if calls and calls.DebugLine and ns.Features and ns.Features.On("callicons") then
		lines[#lines + 1] = calls.DebugLine()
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
