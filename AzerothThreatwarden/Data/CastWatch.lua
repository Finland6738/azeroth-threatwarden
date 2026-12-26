-- CastWatch: the tactical facts of the enemy plates (SPEC-04 §10.1, §10.6, §10.8, §10.9; TA-05, TA-07-TA-10, TA-12,
-- TA-13; ADR 0003). Lua 5.1, no frame, no OnUpdate. Behind the `tactics` switch (ADR 0014; only with `classadvice`,
-- Features.Tactics), off until M17.R and the answer of probe P16. Threatwarden's own.
--
-- A consumer of the plate registry (Data/Plates.lua: Plates.Want("tactics", true) and its casts with
-- Plates.WantCasts(true, "tactics"), also with Plateswarden off or its module removed: the registry is in the core).
-- One fact per `nameplateN` token, made the first time and then only rewritten (nothing allocated after the warm-up):
--   unit           the token
--   enemy          the registry says the plate is an enemy
--   casting        "cast", "channel" or false (a fixed word: never the spell; `castingSpellID` and the payload's
--                  spellID are never read)
--   serial         the registry's castSerial of the cast going on (a new cast on the same mob is a new advice, X1)
--   interruptible  "yes" only for a readable false of `notInterruptible`, "no" for a readable true, "unknown" for a
--                  secret, nil, an error or a missing call (TA-05: never "yes" from an answer that is not readable),
--                  asked once at PLATE_CAST_STARTED and again at each PLATE_UPDATE(unit, "lock"), never at a tick;
--                  with LOCK_READ false (P16 found it never readable) always "unknown" without asking
--   why            why it is "unknown" ("secret", "nil", "error", "missing", "off": LOCK_READ false), false otherwise
--   creature       the readable `id` of UnitCreatureType, or false: asked once per plate, only while
--                  Abilities.CREATURE is not empty (P16, TA-09); the name is never looked at
--   strippable     only with AURAS (P16): "magic", "enrage" (the kind of a helpful aura a `strip` tool removes), false
--                  (none), "unknown" (secret, blocked, a secret field, not read yet)
--   weaken         only with AURAS: "on" (one of the character's own `weaken` debuffs is on the mob), "off", "unknown"
-- The auras are read again at UNIT_AURA on an enemy plate in combat, at most once a second per plate and at most
-- AURA_PLATES plates a second; never while C_Secrets.ShouldAurasBeSecret() is true (TA-08). UNIT_AURA_BLOCKED makes
-- them "unknown" until the next reading.
-- Out of doors (TA-10): IsOutdoors at the start, PLAYER_ENTERING_WORLD and ZONE_CHANGED_INDOORS (CastWatch.outdoors).
-- The tank in range (TF2): CastWatch.TankFar(unit), only with TANK_RANGE (P16), only a readable false of UnitInRange
-- with checkedRange true; never a number, never a distance (TA-07).
--
-- Bus: TACTIC_CHANGED(unit) when a fact of a plate changes (the token only: never a name, a spell or an aura, TA-12).
-- Capability `tactics` (SPEC-01 §8.4): available at the first readable `notInterruptible`, restricted when it answers
-- secret (only from unknown), missing without UnitCastingInfo.
-- Switch off: nothing is registered (no listener, no consumer, no game event, no call, no section). Switch on but the
-- Coach, settings.advice.enabled or settings.tactics.enabled off (nil until M17.5: on): no consumer, no game event, no
-- call (TA-13). The demo never reaches it (TA-14): it reads only the registry, which the demo does not fill.
-- The Coach's judgment of a followed mob (TA-02, TA-03) is M17.4's: the watch keeps the facts of every enemy plate.
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local CastWatch = {}
ns.CastWatch, ns.modules.CastWatch = CastWatch, CastWatch

local Compat = ns.Compat
local type, ipairs, pairs, next = type, ipairs, pairs, next

-- The constants of SPEC-04 §10.9 that probe P16 decides (one place each).
CastWatch.AURAS = false       -- the helpful auras of an enemy and their kind, and the own debuffs, are read
CastWatch.LOCK_READ = true    -- `notInterruptible` is asked (false: P16 found it always secret or failing)
CastWatch.TANK_RANGE = false  -- UnitInRange answers readably on the group members in a dungeon and a raid
-- The field of AuraData that says the kind of an aura, and its values for the kinds a `strip` tool removes. AuraData has
-- no fields in the dump: an assumption until P16 names the field and its values [probe P16].
CastWatch.AURA_FIELD = "dispelName"
CastWatch.AURA_KINDS = { Magic = "magic", Enrage = "enrage" }

-- The limits of SPEC-04 §10.8.
CastWatch.AURA_EVERY = 1      -- seconds between two aura readings of a plate
CastWatch.AURA_PLATES = 8     -- plates whose auras are read in one second

CastWatch.CONSUMER = "tactics"
CastWatch.COACH_SETTING = "account.settings.coach.enabled"
CastWatch.ADVICE_SETTING = "account.settings.advice.enabled"
CastWatch.SETTING = "account.settings.tactics.enabled"
CastWatch.EVENTS = { "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_INDOORS" }
CastWatch.AURA_EVENTS = { "UNIT_AURA", "UNIT_AURA_BLOCKED" }
CastWatch.INTERRUPTIBLE = { "yes", "no", "unknown" }

CastWatch.enabled = false     -- the Bus listeners are there (switch on, PLAYER_LOGIN)
CastWatch.active = false      -- the watch reads (switch, Coach and settings on)
CastWatch.why = "off"         -- why it does not read: "switch", "coach", "setting", "tactics"; nil while active
CastWatch.registered = {}     -- game event -> true while registered
CastWatch.outdoors = nil      -- the readable answer of IsOutdoors, nil when unknown
CastWatch.outdoorsWhy = "off" -- why it is unknown

-- Counters for /atw debug (numbers and fixed words only, TA-12).
CastWatch.stats = { started = 0, ended = 0, locks = 0, changes = 0, auraReads = 0, auraSkipped = 0, blocked = 0,
	creatureReads = 0, outdoorsReads = 0 }
CastWatch.answers = { yes = 0, no = 0, unknown = 0 }   -- the readings of `notInterruptible`
-- How many times the Coach showed each tactical rule (M17.4 counts it).
CastWatch.shown = { X1 = 0, X2 = 0, X3 = 0, X4 = 0 }

local stats, answers = CastWatch.stats, CastWatch.answers
local facts = {}   -- token -> its fact (kept for good)
CastWatch.facts = facts

local function switchOn() return ns.Features ~= nil and ns.Features.Tactics ~= nil and ns.Features.Tactics() end
CastWatch.On = switchOn

local function emit(unit)
	stats.changes = stats.changes + 1
	if ns.Bus then ns.Bus.Emit("TACTIC_CHANGED", unit) end
end

local function factOf(unit)
	local f = facts[unit]
	if not f then
		f = { unit = unit, enemy = false, casting = false, serial = 0, interruptible = "unknown", why = "nil",
			creature = false, strippable = "unknown", weaken = "unknown", auraAt = false, auraDue = false }
		facts[unit] = f
	end
	return f
end

local function reset(f)
	f.enemy, f.casting, f.serial, f.interruptible, f.why = false, false, 0, "unknown", "nil"
	f.creature, f.strippable, f.weaken, f.auraAt, f.auraDue = false, "unknown", "unknown", false, false
end

---------------------------------------------------------------------------------------------------------------------
-- The readings
---------------------------------------------------------------------------------------------------------------------
-- The capability `tactics` from one reading of `notInterruptible`.
local function capability(how)
	local state = Compat.Capability("tactics")
	if how == nil then
		if state ~= "available" then Compat:SetCapability("tactics", "available", nil) end
	elseif how == "secret" and state == "unknown" then
		Compat:SetCapability("tactics", "restricted", "secret answers")
	elseif how == "missing" and state == "unknown" then
		Compat:SetCapability("tactics", "missing", "UnitCastingInfo missing")
	end
end

-- Whether the cast going on can be interrupted (TA-05). Returns whether the answer changed.
local function readLock(f)
	local value, why
	if not CastWatch.LOCK_READ then
		value, why = "unknown", "off"
	elseif not f.casting then
		value, why = "unknown", "nil"
	else
		stats.locks = stats.locks + 1
		local flag, how = Compat.Plates.Interruptible(f.unit, f.casting)
		if how then
			value, why = "unknown", how
		else
			value, why = flag and "yes" or "no", false
		end
		answers[value] = answers[value] + 1
		capability(how)
	end
	local changed = value ~= f.interruptible or why ~= f.why   -- secret or not known: X1 says it differently (M18.9)
	f.interruptible, f.why = value, why
	return changed
end

-- The creature type of a new enemy plate, only while Abilities.CREATURE is not empty (TA-09).
local function readCreature(f)
	local Abilities = ns.Abilities
	if not (Abilities and next(Abilities.CREATURE) ~= nil) then
		f.creature = false
		return
	end
	stats.creatureReads = stats.creatureReads + 1
	f.creature = Compat.Unit.CreatureType(f.unit) or false
end

local function readOutdoors()
	stats.outdoorsReads = stats.outdoorsReads + 1
	local value, why = Compat.Player.Outdoors()
	CastWatch.outdoors, CastWatch.outdoorsWhy = value, why
end

-- The identifiers of the character's known `weaken` tools (refilled before each reading, never a new table).
local weakenIds = {}
local function fillWeaken()
	for i = #weakenIds, 1, -1 do weakenIds[i] = nil end
	local Book = ns.AbilityBook
	if not Book then return 0 end
	for _, tool in ipairs(Book.For("weaken")) do
		if tool.id then weakenIds[#weakenIds + 1] = tool.id end
	end
	return #weakenIds
end

-- The auras of one plate (TA-08). Returns whether a fact changed.
local function readAuras(f)
	if not CastWatch.AURAS then return false end
	local Aura = Compat.Aura
	stats.auraReads = stats.auraReads + 1
	f.auraAt, f.auraDue = Compat.Now(), false
	local word = Aura.HelpfulKind(f.unit, CastWatch.AURA_FIELD, CastWatch.AURA_KINDS)
	local strippable = word == nil and "unknown" or word
	local weaken = "unknown"
	if fillWeaken() > 0 then
		local on = Aura.Has(f.unit, weakenIds)
		weaken = on == true and "on" or (on == false and "off" or "unknown")
	end
	local changed = strippable ~= f.strippable or weaken ~= f.weaken
	f.strippable, f.weaken = strippable, weaken
	return changed
end

---------------------------------------------------------------------------------------------------------------------
-- The plates' events (the registry's Bus events)
---------------------------------------------------------------------------------------------------------------------
local function entry(unit)
	local Plates = ns.Plates
	return Plates and Plates.Entry(unit)
end

-- A plate seen anew (PLATE_ADDED, PLATE_CHANGED "kind", the start): its fact from the registry's entry.
local function seen(unit)
	local e = entry(unit)
	local f = factOf(unit)
	local wasEnemy, wasCasting = f.enemy, f.casting
	reset(f)
	if e and e.kind == "enemy" then
		f.enemy = true
		readCreature(f)
		if e.cast then
			f.casting, f.serial = e.cast, e.castSerial
			readLock(f)
		end
	end
	if wasEnemy ~= f.enemy or wasCasting ~= f.casting then emit(unit) end
end

local function gone(unit)
	local f = facts[unit]
	if not f then return end
	local had = f.enemy
	reset(f)
	if had then emit(unit) end
end

local bus = {}

function bus.PLATE_ADDED(unit)
	if CastWatch.active then seen(unit) end
end
function bus.PLATE_REMOVED(unit)
	if CastWatch.active then gone(unit) end
end
function bus.PLATE_CHANGED(unit, what)
	if CastWatch.active and what == "kind" then seen(unit) end
end
function bus.PLATE_CAST_STARTED(unit, kind)
	if not CastWatch.active then return end
	local e = entry(unit)
	if not (e and e.kind == "enemy") then return end
	local f = factOf(unit)
	f.enemy, f.casting, f.serial = true, kind, e.castSerial
	stats.started = stats.started + 1
	readLock(f)
	emit(unit)
end
function bus.PLATE_CAST_ENDED(unit)
	if not CastWatch.active then return end
	local f = facts[unit]
	if not (f and f.casting) then return end
	f.casting, f.interruptible, f.why = false, "unknown", "nil"
	stats.ended = stats.ended + 1
	emit(unit)
end
function bus.PLATE_UPDATE(unit, part)
	if not CastWatch.active or part ~= "lock" then return end
	local f = facts[unit]
	if f and f.casting and readLock(f) then emit(unit) end
end

---------------------------------------------------------------------------------------------------------------------
-- The game's events (only while the watch reads)
---------------------------------------------------------------------------------------------------------------------
local handlers = {}

handlers.PLAYER_ENTERING_WORLD = readOutdoors
handlers.ZONE_CHANGED_INDOORS = readOutdoors

-- The auras due now, at most AURA_PLATES of them this second; the rest wait for the next second.
local auraWaiting = false
local flushAuras
local secondAt, secondReads = false, 0

local function auraBudget(now)
	if secondAt == false or now - secondAt >= 1 then secondAt, secondReads = now, 0 end
	return secondReads < CastWatch.AURA_PLATES
end

local function waitAuras(seconds)
	if auraWaiting then return end
	auraWaiting = true
	Compat.After(seconds, flushAuras)
end

local function auraTurn(f, now)
	if f.auraAt and now - f.auraAt < CastWatch.AURA_EVERY then
		f.auraDue = true
		stats.auraSkipped = stats.auraSkipped + 1
		waitAuras(CastWatch.AURA_EVERY - (now - f.auraAt))
		return
	end
	if not auraBudget(now) then
		f.auraDue = true
		stats.auraSkipped = stats.auraSkipped + 1
		waitAuras(1 - (now - secondAt))
		return
	end
	secondReads = secondReads + 1
	if readAuras(f) then emit(f.unit) end
end

flushAuras = function()
	auraWaiting = false
	if not (CastWatch.active and CastWatch.AURAS) then return end
	local now = Compat.Now()
	local Plates = ns.Plates
	for i = 1, #Plates.TOKEN_LIST do
		local f = facts[Plates.TOKEN_LIST[i]]
		if f and f.auraDue then auraTurn(f, now) end
	end
end

-- An enemy plate in combat, known to the registry (a token the registry does not hold is ignored with one lookup).
local function auraPlate(unit)
	local f = type(unit) == "string" and facts[unit]
	if not (f and f.enemy) then return nil end
	local e = entry(unit)
	if not (e and e.kind == "enemy" and e.combat == true) then return nil end
	return f
end

function handlers.UNIT_AURA(unit)
	if not (CastWatch.active and CastWatch.AURAS) then return end
	local f = auraPlate(unit)
	if f then auraTurn(f, Compat.Now()) end
end

function handlers.UNIT_AURA_BLOCKED(unit)
	if not (CastWatch.active and CastWatch.AURAS) then return end
	local f = auraPlate(unit)
	if not f then return end
	stats.blocked = stats.blocked + 1
	if f.strippable ~= "unknown" or f.weaken ~= "unknown" then
		f.strippable, f.weaken = "unknown", "unknown"
		emit(f.unit)
	end
end

local function onEvent(event, ...)
	local fn = handlers[event]
	if fn then fn(...) end
end
CastWatch.OnEvent = onEvent

local function embed()
	if CastWatch.RegisterEvent then return true end
	local AceEvent = LibStub and LibStub("AceEvent-3.0", true)
	if not AceEvent then return false end
	AceEvent:Embed(CastWatch)
	return true
end

local function register(list, on)
	for _, event in ipairs(list) do
		if on and not CastWatch.registered[event] then
			if pcall(CastWatch.RegisterEvent, CastWatch, event, onEvent) then CastWatch.registered[event] = true end
		elseif not on and CastWatch.registered[event] then
			pcall(CastWatch.UnregisterEvent, CastWatch, event)
			CastWatch.registered[event] = nil
		end
	end
end

---------------------------------------------------------------------------------------------------------------------
-- When it reads (TA-13)
---------------------------------------------------------------------------------------------------------------------
local function setting(path)
	local Config = ns.Config
	if not (Config and Config.Get) then return true end
	return Config:Get(path) ~= false   -- nil: the default (on)
end

-- Why the watch does not read now ("switch", "coach", "setting", "tactics"), or nil.
local function gate()
	if not switchOn() then return "switch" end
	if not (ns.Features and ns.Features.On("coach")) or not setting(CastWatch.COACH_SETTING) then return "coach" end
	if not setting(CastWatch.ADVICE_SETTING) then return "setting" end
	if not setting(CastWatch.SETTING) then return "tactics" end
	return nil
end

local function start()
	local Plates = ns.Plates
	if embed() then
		register(CastWatch.EVENTS, true)
		register(CastWatch.AURA_EVENTS, CastWatch.AURAS)
	end
	if type(Compat.Resolve("UnitCastingInfo")) ~= "function" then capability("missing") end
	readOutdoors()
	if Plates then
		Plates.Want(CastWatch.CONSUMER, true)
		Plates.WantCasts(true, CastWatch.CONSUMER)
		for i = 1, #Plates.TOKEN_LIST do
			local unit = Plates.TOKEN_LIST[i]
			if Plates.Entry(unit) then seen(unit) end
		end
	end
end

local function stop()
	local Plates = ns.Plates
	register(CastWatch.EVENTS, false)
	register(CastWatch.AURA_EVENTS, false)
	if Plates then
		Plates.WantCasts(false, CastWatch.CONSUMER)
		Plates.Want(CastWatch.CONSUMER, false)
	end
	for unit, f in pairs(facts) do
		local had = f.enemy
		reset(f)
		if had then emit(unit) end
	end
	CastWatch.outdoors, CastWatch.outdoorsWhy = nil, "off"
	secondAt, secondReads = false, 0
end

-- Matches the reading with the switch and the settings. Returns whether the watch reads.
function CastWatch.Refresh()
	if not CastWatch.enabled then return false end
	local why = gate()
	CastWatch.why = why
	local was = CastWatch.active
	CastWatch.active = why == nil
	if CastWatch.active and not was then
		start()
	elseif not CastWatch.active and was then
		stop()
	end
	return CastWatch.active
end

local refreshPaths = {}
for _, path in ipairs({ CastWatch.COACH_SETTING, CastWatch.ADVICE_SETTING, CastWatch.SETTING, "account.settings" }) do
	refreshPaths[path] = true
end
bus.CONFIG_LOADED = function() CastWatch.Refresh() end
bus.CONFIG_CHANGED = function(path)
	if refreshPaths[path] then CastWatch.Refresh() end
end
CastWatch.BUS_EVENTS = { "CONFIG_LOADED", "CONFIG_CHANGED", "PLATE_ADDED", "PLATE_REMOVED", "PLATE_CHANGED",
	"PLATE_UPDATE", "PLATE_CAST_STARTED", "PLATE_CAST_ENDED" }

-- PLAYER_LOGIN (Core/Init.lua). Nothing with the switch off (TA-13): no listener, no consumer, no event, no section.
function CastWatch.Enable()
	if CastWatch.enabled or not switchOn() or not ns.Bus then return false end
	CastWatch.enabled = true
	for _, event in ipairs(CastWatch.BUS_EVENTS) do ns.Bus.On(event, bus[event]) end
	if ns.addon and ns.addon.AddDebugSection then ns.addon:AddDebugSection("Tactics", CastWatch.DebugLines) end
	CastWatch.Refresh()
	return true
end
if ns.OnEnable then ns.OnEnable(CastWatch.Enable) end

---------------------------------------------------------------------------------------------------------------------
-- Reading the facts (M17.4: the Coach)
---------------------------------------------------------------------------------------------------------------------
-- The fact of a visible enemy plate, nil for any other token or while the watch does not read. The table is the
-- watch's: read it, never keep or change it.
function CastWatch.Fact(unit)
	if not CastWatch.active or type(unit) ~= "string" or Compat.IsSecret(unit) then return nil end
	local f = facts[unit]
	if not (f and f.enemy) then return nil end
	return f
end

-- How many enemy plates cast now, and of them how many are interruptible "yes", "no", "unknown".
function CastWatch.Casting()
	local n, yes, no, unknown = 0, 0, 0, 0
	if not CastWatch.active then return 0, 0, 0, 0 end
	for _, f in pairs(facts) do
		if f.enemy and f.casting then
			n = n + 1
			if f.interruptible == "yes" then yes = yes + 1
			elseif f.interruptible == "no" then no = no + 1
			else unknown = unknown + 1 end
		end
	end
	return n, yes, no, unknown
end

-- Whether the game says the tank is out of range (TF2, TA-07): true only with TANK_RANGE (P16) and a readable false of
-- UnitInRange with checkedRange true; nil otherwise (in range, not checked, secret, missing). Never a number.
function CastWatch.TankFar(unit)
	if not (CastWatch.active and CastWatch.TANK_RANGE) then return nil end
	local inRange = Compat.Unit.InRange(unit)
	if inRange == false then return true end
	return nil
end

---------------------------------------------------------------------------------------------------------------------
-- /atw debug, section *Tactics* (§10.8): switch and keys; the four constants; the casts watched now and the answers of
-- `notInterruptible`; per tactical row of the class known, not known or does not exist; the rules shown. Fixed words,
-- row codes and counts only: never a name, a spell or an aura (TA-12).
---------------------------------------------------------------------------------------------------------------------
local function onOff(v) return v and "on" or "off" end

local function rowLines(lines)
	local Book, Abilities = ns.AbilityBook, ns.Abilities
	if not (Book and Abilities) then return end
	for _, item in ipairs(Book.rows) do
		local row = item.row
		if Abilities.IsTactic(row.kind) then
			local what = item.status == "known" and ("known " .. tostring(item.tool.id))
				or (item.status == "not-readable" and ("not readable (" .. tostring(item.reason) .. ")") or nil)
			if not what then
				local exists, readable = false, false
				for _, id in ipairs(row.ids) do
					local answer = Compat.Spell.Exists(id)
					if answer == true then exists = true break end
					if answer == false then readable = true end
				end
				what = exists and "not known" or (readable and "does not exist" or "not known")
			end
			lines[#lines + 1] = ("%s %s%s: %s"):format(row.row, row.kind, row.form and (" " .. row.form) or "", what)
		end
	end
end

function CastWatch.DebugLines()
	local lines = {}
	local Abilities = ns.Abilities
	lines[1] = ("Tactics: switch %s · coach %s · advice %s · tactics %s · %s"):format(onOff(switchOn()),
		onOff(ns.Features and ns.Features.On("coach") and setting(CastWatch.COACH_SETTING)),
		onOff(setting(CastWatch.ADVICE_SETTING)), onOff(setting(CastWatch.SETTING)),
		CastWatch.active and "reading" or ("stopped (" .. tostring(CastWatch.why) .. ")"))
	lines[2] = ("constants: TANK_RANGE %s · AURAS %s · CREATURE %s · LOCK_READ %s · capability %s"):format(
		onOff(CastWatch.TANK_RANGE), onOff(CastWatch.AURAS),
		(Abilities and next(Abilities.CREATURE) ~= nil) and "set" or "empty", onOff(CastWatch.LOCK_READ),
		(Compat.Capability("tactics")))
	local n, yes, no, unknown = CastWatch.Casting()
	lines[3] = ("casting now %d (interruptible yes %d, no %d, unknown %d) · answers yes %d, no %d, unknown %d"):format(
		n, yes, no, unknown, answers.yes, answers.no, answers.unknown)
	lines[4] = ("out of doors: %s · casts started %d, ended %d · lock reads %d · changes %d"):format(
		CastWatch.outdoors == nil and ("unknown (" .. tostring(CastWatch.outdoorsWhy) .. ")") or tostring(CastWatch.outdoors),
		stats.started, stats.ended, stats.locks, stats.changes)
	lines[5] = ("auras: reads %d, waited %d, blocked %d · creature reads %d"):format(stats.auraReads,
		stats.auraSkipped, stats.blocked, stats.creatureReads)
	rowLines(lines)
	local shown = CastWatch.shown
	lines[#lines + 1] = ("shown: X1 %d, X2 %d, X3 %d, X4 %d"):format(shown.X1, shown.X2, shown.X3, shown.X4)
	return lines
end

if ns.addon then ns.addon.CastWatch = CastWatch end
