-- CoachSigns: the facts of the Coach's rules Y1-Y3 (SPEC-04 §11, YC-01-YC-06; ADR 0003, SPEC-09 Q139, Q140, Q145). Lua
-- 5.1, no frame, no words (Data/CoachRules.lua has them), no number and no name in what it says. Threatwarden's own.
--
--   Y1 `flee`        a followed humanoid mob (its creature type NUMBER is Abilities.CREATURE.humanoid, set by probe P16)
--                    with little readable health: MayFlee(key, unit, now). Switch `coachflee`
--   Y2 `pet-pulled`  the pet entered combat while the player was out of it and did nothing in the 3 s before, with the
--                    pet on aggressive; the player's combat began within 5 s: PetPulled(now). Switch `coachpet`
--   Y3 `pet-held`    a followed mob is held by the pet by threat, or, when who holds it is not known, has the pet as its
--                    target: OnPet(key, unit, now) -> false, "threat" or "target". Switch `coachpet`
--
-- Every fact rests on readable data only (YC-02): a secret, missing or wrong answer of the tool (type, flags, health,
-- holder, comparison, pet mode) takes the rule away, it never guesses. The health of a mob never leaves
-- Compat.Unit.HealthBelow as a number. Y1 and Y3 stand once per mob and fight, for HOLD seconds from the first time a
-- view shows them (Shown, YC-05); a mob whose rule holds but that nobody has seen yet does not use its time. Everything is
-- forgotten at COMBAT_ENDED. Nothing is saved, nothing recorded here (Data/Recorder.lua records the tip).
--
-- The pet's pull (Y2) is a hypothesis: an order given to a pet has no event (SPEC-04 §11.1). From the pet's entering
-- combat to the player's, with the game events registered ONLY while out of combat, with a pet, and with `coachpet` on
-- (UNIT_PET always): UNIT_FLAGS and PET_ATTACK_START say that the pet is in combat now; UNIT_SPELLCAST_SENT of the
-- player, PLAYER_ENTER_COMBAT and START_AUTOREPEAT_SPELL say that the player acted. Doubt is silence (YC-06): the player
-- already in combat (or not readable) when the pet enters, the mode of the pet not aggressive or not readable (Q145), a
-- pet already in combat when it appeared, an action within the 3 s before, the player's combat later than 5 s: no Y2.
--
-- Bus: COACH_SIGN_CHANGED() (no argument, never a key, a token or a name) when a fact is born or ends that no
-- THREAT_UPDATED would bring to the strip: Y2 (born at COMBAT_STARTED, ended after HOLD seconds shown) and the end of
-- the HOLD seconds of Y1 and Y3. Data/Coach.lua evaluates again; Data/PlateThreat.lua judges its plates again.
--
-- The player's own switches (the *Features* page, M23.4, SPEC-03 §8.5): `coachPet` and `coachFlee` (and the Coach they need)
-- are asked of FeatureToggles at CONFIG_LOADED, at login and when one of their settings changes, and the answers kept;
-- off, the game events are unregistered at once (UNIT_PET too, with the Coach off or a pet), nothing is read and no fact
-- stands. The Bus listeners stay while a developer's switch is on and leave on their first line.
--
-- Cost: the creature type once per mob; the health at most every EVERY seconds per mob, only of the humanoids that have
-- not used Y1; the comparison of Y3 at most every EVERY seconds per mob and only when who holds the mob is not known; at
-- most READS mobs read per EVERY seconds; the pet's mode one pass of PET_SLOTS calls per pull. The records come from a
-- pool made as mobs arrive, so nothing is allocated once it has been warmed up (ARC-06).
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local CoachSigns = {}
ns.CoachSigns, ns.modules.CoachSigns = CoachSigns, CoachSigns

local Compat = ns.Compat
local Unit, Pet = Compat.Unit, Compat.Pet
local type, pairs, ipairs, pcall = type, pairs, ipairs, pcall
local huge, ceil = math.huge, math.ceil

-- SPEC-04 §11.7: the one place of the constants.
CoachSigns.FLEE = 0.25        -- Y1: a share of the mob's health
CoachSigns.ACTION = 3         -- Y2: seconds without an action of the player before the pet entered combat
CoachSigns.JOIN = 5           -- Y2: seconds from the pet's combat to the player's
CoachSigns.HOLD = 8           -- Y1, Y2, Y3: seconds a rule stands from the first time it is shown
CoachSigns.EVERY = 0.5        -- seconds between two reads of the same mob
CoachSigns.READS = 8          -- mobs read in one EVERY
CoachSigns.PET_MODES = { PET_MODE_AGGRESSIVE = true }   -- the modes in which a pet pulls on its own (Q145)
CoachSigns.PET_SLOTS = 10
CoachSigns.MOBS = 128         -- mobs remembered in a fight (the pool's limit)
CoachSigns.EVENTS = { "UNIT_FLAGS", "PET_ATTACK_START", "UNIT_SPELLCAST_SENT", "PLAYER_ENTER_COMBAT",
	"START_AUTOREPEAT_SPELL" }
CoachSigns.ALWAYS = { "UNIT_PET" }
CoachSigns.BUS_EVENTS = { "COMBAT_STARTED", "COMBAT_ENDED", "ALERT_RAISED", "MOBS_UPDATED", "CONFIG_LOADED",
	"CONFIG_CHANGED", "DEMO_CHANGED" }
local EPSILON = 1e-9
local PET_PATH = "account.settings.alerts.pet"

CoachSigns.enabled = false    -- the Bus listeners are there (a switch was on at PLAYER_LOGIN)
CoachSigns.registered = {}    -- the game events registered now

-- Counters for /atw debug (numbers and fixed words only, never a name): the health reads by outcome, the pet's pulls
-- thrown away and why.
CoachSigns.stats = { below = 0, above = 0, secret = 0, other = 0, types = 0, compares = 0, modes = 0, mode = "unknown",
	action = 0, combat = 0, notAggressive = 0, late = 0, joined = 0, signals = 0 }
local stats = CoachSigns.stats

local function emit(event, ...)
	if ns.Bus then ns.Bus.Emit(event, ...) end
end

---------------------------------------------------------------------------------------------------------------------
-- The switches
---------------------------------------------------------------------------------------------------------------------
local function demo()
	local Demo = ns.Demo
	return Demo ~= nil and Demo.IsActive()
end

-- What the player wants, kept (Y1 and Y2/Y3): true until it is read, as every function is before M23.
local wantFlee, wantPet = true, true
local WATCH   -- the settings that can change them (FeatureToggles.Paths), made at the first reading

local function readWanted()
	local FT = ns.FeatureToggles
	if not FT then return false end
	local flee, pet = FT.IsOn("coachFlee"), FT.IsOn("coachPet")
	local changed = flee ~= wantFlee or pet ~= wantPet
	wantFlee, wantPet = flee, pet
	return changed
end

local function fleeOn()
	local F = ns.Features
	return F ~= nil and F.CoachFlee ~= nil and F.CoachFlee() and wantFlee and not demo()
end

local function petOn()
	local F = ns.Features
	return F ~= nil and F.CoachPet ~= nil and F.CoachPet() and wantPet and not demo()
end

-- A developer's switch of a sign is on: the Bus listeners are there, whatever the player wants now.
local function inVersion()
	local F = ns.Features
	return F ~= nil and ((F.CoachFlee ~= nil and F.CoachFlee()) or (F.CoachPet ~= nil and F.CoachPet()))
end

CoachSigns.FleeOn, CoachSigns.PetOn = fleeOn, petOn
-- Does any sign read now (the Coach asks before it fills the context)?
function CoachSigns.On() return fleeOn() or petOn() end

local petSetting = true   -- settings.alerts.pet: the player said whether the pet's alerts are wanted (Y3's exclusion)

local function readSetting()
	local Config = ns.Config
	local v = Config and Config.Get and Config.db and Config:Get(PET_PATH)
	petSetting = v ~= false
end

---------------------------------------------------------------------------------------------------------------------
-- The mobs: one reused record each, in a pool
---------------------------------------------------------------------------------------------------------------------
local byKey, used, usedCount, free, freeCount = {}, {}, 0, {}, 0
local roundAt, roundReads = -huge, 0   -- the reads of one EVERY

local function newRecord()
	return { key = false, humanoid = nil, fleeAt = -huge, fleeNow = false, fleeShown = false, petAt = -huge,
		petNow = false, petShown = false, alerted = false }
end

local function recordOf(key)
	local rec = byKey[key]
	if rec then return rec end
	if usedCount >= CoachSigns.MOBS then return nil end
	if freeCount > 0 then
		rec = free[freeCount]
		free[freeCount] = nil
		freeCount = freeCount - 1
	else
		rec = newRecord()
	end
	rec.key, rec.humanoid, rec.fleeAt, rec.fleeNow, rec.fleeShown = key, nil, -huge, false, false
	rec.petAt, rec.petNow, rec.petShown, rec.alerted = -huge, false, false, false
	byKey[key] = rec
	usedCount = usedCount + 1
	used[usedCount] = rec
	return rec
end

-- May one more mob be read in this round? (READS per EVERY.)
local function budget(now)
	if now - roundAt >= CoachSigns.EVERY - EPSILON or now < roundAt then
		roundAt, roundReads = now, 0
	end
	if roundReads >= CoachSigns.READS then return false end
	roundReads = roundReads + 1
	return true
end

-- Is a mob due for a read? At most every EVERY seconds, and every EVERY * (the mobs remembered / READS, rounded up) when
-- there are more mobs than a round reads, so that no mob waits for ever for the first READS of them to leave its place.
local function due(at, now)
	return now - at >= CoachSigns.EVERY * ceil(usedCount / CoachSigns.READS) - EPSILON or now < at
end

-- Is the rule's time over for this mob (HOLD seconds from the first time it was shown)?
local function over(shownAt, now)
	return shownAt ~= false and now - shownAt >= CoachSigns.HOLD - EPSILON
end

---------------------------------------------------------------------------------------------------------------------
-- Y1: a humanoid that may flee
---------------------------------------------------------------------------------------------------------------------
-- The creature type once (the number only, never the name); false for any other type. nil: not readable now, asked again.
local function readType(rec, unit, humanoid)
	if rec.humanoid ~= nil then return rec.humanoid end
	local id = Unit.CreatureType(unit)
	stats.types = stats.types + 1
	if id == nil then return nil end
	rec.humanoid = id == humanoid
	return rec.humanoid
end

-- A player, a creature a player controls, a boss, a dead mob: no (each must be READABLE and false, YC-02).
local function ordinary(unit)
	if Unit.IsPlayer(unit) ~= false or Unit.PlayerControlled(unit) ~= false or Unit.IsBossMob(unit) ~= false
		or Unit.IsDead(unit) ~= false then
		return false
	end
	return Unit.Classification(unit) ~= "worldboss"
end

local function readFlee(rec, unit, humanoid, now)
	rec.fleeAt, rec.fleeNow = now, false
	if readType(rec, unit, humanoid) ~= true or not ordinary(unit) then return end
	local below, why = Unit.HealthBelow(unit, CoachSigns.FLEE)
	if below == true then
		stats.below = stats.below + 1
		rec.fleeNow = true
	elseif below == false then
		stats.above = stats.above + 1
	elseif why == "secret" then
		stats.secret = stats.secret + 1
	else
		stats.other = stats.other + 1
	end
end

-- Y1 holds for the mob of `key`, read on the token `unit` (SPEC-04 §11.2). Reads at most every EVERY seconds, within the
-- budget; between two reads the last answer stands. False without the switch, without the number of *humanoid*
-- (Abilities.CREATURE, probe P16), for a mob whose HOLD seconds are over, and for anything not readable.
function CoachSigns.MayFlee(key, unit, now)
	if not fleeOn() or type(key) ~= "string" or type(unit) ~= "string" then return false end
	local Abilities = ns.Abilities
	local humanoid = Abilities and Abilities.CREATURE and Abilities.CREATURE.humanoid
	if type(humanoid) ~= "number" then return false end
	local rec = recordOf(key)
	if not rec then return false end
	now = now or Compat.Now()
	if over(rec.fleeShown, now) or rec.humanoid == false then return false end
	if due(rec.fleeAt, now) then
		if not budget(now) then return rec.fleeNow end
		readFlee(rec, unit, humanoid, now)
	end
	return rec.fleeNow
end

---------------------------------------------------------------------------------------------------------------------
-- Y3: a mob on the pet
---------------------------------------------------------------------------------------------------------------------
-- Who holds the mob of `key`: "pet", "other", or nil when it is not known. The monitored mob from the monitor's holder,
-- another mob of the tracker from its holder, a plate's mob from the plate's own record; the holder's token is the
-- scanner's ("pet": the player's pet).
local function holderToken(row)
	local record = row and row.record or row
	return record and record.unitToken
end

local function holderOf(key, slot)
	local Model = ns.ThreatModel
	if Model and key == Model.mobKey then
		local State = ns.ThreatState
		local tank = State and State.tank
		if not tank then return nil end
		return holderToken(tank) == "pet" and "pet" or "other"
	end
	local Tracker = ns.MobTracker
	local entry = Tracker and Tracker.Get(key)
	if entry and entry.holder then
		return holderToken(entry.holder) == "pet" and "pet" or "other"
	end
	slot = slot or (ns.PlateThreat and ns.PlateThreat.SlotOfKey and ns.PlateThreat.SlotOfKey(key))
	if slot and slot.live then
		if slot.holderPet then return "pet" end
		if slot.holds or slot.holderKnown then return "other" end
	end
	return nil
end

local TARGET_OF = {}   -- unit token -> its target token, each string made once
local function targetOf(token)
	local t = TARGET_OF[token]
	if not t then
		t = token .. "target"
		TARGET_OF[token] = t
	end
	return t
end

-- The token to ask about the mob now: the one the view gave, the monitor's own for the monitored mob, the tracker's.
local function tokenOf(key, unit)
	if type(unit) == "string" then return unit end
	local Model = ns.ThreatModel
	if Model and key == Model.mobKey then
		local Tracker = ns.TargetTracker
		return Tracker and Tracker.mobToken or nil
	end
	local Tracker = ns.MobTracker
	return Tracker and Tracker.TokenOf and (Tracker.TokenOf(key)) or nil
end

-- Does the mob have the pet as its target (the client must allow the comparison, true and readable)?
local function targetsPet(key, unit)
	local token = tokenOf(key, unit)
	if not token then return false end
	local target = targetOf(token)
	stats.compares = stats.compares + 1
	return Unit.CanCompare(target, "pet") == true and Unit.IsUnit(target, "pet") == true
end

-- The player alone with the mob they monitor: the pet holding the target of a solo player is the norm (SPEC-04 §11.2).
local function aloneOnMonitored(key)
	local Model = ns.ThreatModel
	return Model ~= nil and key == Model.mobKey and Compat.Group.InGroup() ~= true
end

local function readPet(rec, key, unit, slot, now)
	rec.petAt, rec.petNow = now, false
	local holder = holderOf(key, slot)
	local how = false
	if holder == "pet" then
		how = "threat"
	elseif holder == nil and targetsPet(key, unit) then
		how = "target"
	end
	if how and not aloneOnMonitored(key) then rec.petNow = how end
end

-- Y3 holds for the mob of `key` (`unit`: its token, when the view has it; `slot`: its plate): false, "threat" (the pet
-- is at the top of its threat list) or "target" (who holds it is not known, its target is the pet). Not for a mob that
-- already had an alert about the pet in this fight, not with settings.alerts.pet off, not for a mob whose HOLD seconds are
-- over.
function CoachSigns.OnPet(key, unit, now, slot)
	if not petOn() or not petSetting or type(key) ~= "string" then return false end
	local rec = recordOf(key)
	if not rec or rec.alerted then return false end
	now = now or Compat.Now()
	if over(rec.petShown, now) then return false end
	if due(rec.petAt, now) then
		if not budget(now) then return rec.petNow end
		readPet(rec, key, unit, slot, now)
	end
	return rec.petNow
end

---------------------------------------------------------------------------------------------------------------------
-- Y2: the pet pulled
---------------------------------------------------------------------------------------------------------------------

local pet = { exists = false, combat = false, pendingAt = false, pulledAt = false, shownAt = false, actionAt = -huge }

-- Is the player in combat now, or not known to be out of it?
local function playerBusy()
	if ns.addon and ns.addon.inCombat == true then return true end
	return Unit.AffectingCombat("player") ~= false
end

local function discard(why)
	stats[why] = stats[why] + 1
end

-- The pet is in combat now and was not before: does it qualify as a pull of its own (SPEC-04 §11.2)?
local function petEnteredCombat(now)
	if playerBusy() then return discard("combat") end
	if now - pet.actionAt <= CoachSigns.ACTION then return discard("action") end
	local mode = Pet.Mode(CoachSigns.PET_SLOTS)
	stats.modes = stats.modes + 1
	stats.mode = mode == nil and "unknown" or (CoachSigns.PET_MODES[mode] and "aggressive" or "other")
	if not (mode and CoachSigns.PET_MODES[mode]) then return discard("notAggressive") end
	pet.pendingAt = now
end

local function checkPet(now)
	local combat = Unit.AffectingCombat("pet")
	if combat ~= true then
		if combat == false then pet.combat, pet.pendingAt = false, false end
		return
	end
	if pet.combat then return end   -- counted already
	pet.combat = true
	petEnteredCombat(now)
end

-- Y2 holds now (HOLD seconds from the first time it is shown, once per fight).
function CoachSigns.PetPulled(now)
	if not petOn() or not pet.pulledAt then return false end
	return not over(pet.shownAt, now or Compat.Now())
end

---------------------------------------------------------------------------------------------------------------------
-- The end of the HOLD seconds
---------------------------------------------------------------------------------------------------------------------
local function signChanged()
	if CoachSigns.On() then
		stats.signals = stats.signals + 1
		emit("COACH_SIGN_CHANGED")
	end
end

local function startHold(now)
	return Compat.After(CoachSigns.HOLD + 0.05, signChanged)
end

-- A view showed the rule Y1, Y2 or Y3 (for the mob `key` of Y1 and Y3): its HOLD seconds start, once per mob and fight.
function CoachSigns.Shown(rule, key, now)
	now = now or Compat.Now()
	if rule == "Y2" then
		if pet.pulledAt and pet.shownAt == false then
			pet.shownAt = now
			startHold(now)
		end
		return
	end
	local rec = type(key) == "string" and byKey[key]
	if not rec then return end
	if rule == "Y1" and rec.fleeShown == false then
		rec.fleeShown = now
		startHold(now)
	elseif rule == "Y3" and rec.petShown == false then
		rec.petShown = now
		startHold(now)
	end
end

---------------------------------------------------------------------------------------------------------------------
-- The game events (only out of combat, with a pet, with `coachpet`)
---------------------------------------------------------------------------------------------------------------------
local handlers = {}

local function playerToken(unit)
	return type(unit) == "string" and not Compat.IsSecret(unit) and unit == "player"
end

local function acted() pet.actionAt = Compat.Now() end

function handlers.UNIT_FLAGS(unit)
	if type(unit) == "string" and not Compat.IsSecret(unit) and unit == "pet" and petOn() then checkPet(Compat.Now()) end
end
function handlers.PET_ATTACK_START()
	if petOn() then checkPet(Compat.Now()) end
end
function handlers.UNIT_SPELLCAST_SENT(unit)   -- the other arguments (a name) are never read
	if playerToken(unit) then acted() end
end
handlers.PLAYER_ENTER_COMBAT = acted
handlers.START_AUTOREPEAT_SPELL = acted

local function inCombat() return ns.addon ~= nil and ns.addon.inCombat == true end

-- The pet's combat as it is now, from nothing: a pet that is already in combat when it appears did not pull.
local function readPet0()
	pet.exists = Unit.Exists("pet") == true
	pet.combat = pet.exists and Unit.AffectingCombat("pet") == true
	pet.pendingAt = false
end

function handlers.UNIT_PET(unit)
	if not petOn() then return end
	if playerToken(unit) or unit == nil then
		readPet0()
		CoachSigns.Refresh()
	end
end

local function onEvent(event, ...)
	local fn = handlers[event]
	if fn then fn(...) end
end
CoachSigns.OnEvent = onEvent

local function embed()
	if CoachSigns.RegisterEvent then return true end
	local AceEvent = LibStub and LibStub("AceEvent-3.0", true)
	if not AceEvent then return false end
	AceEvent:Embed(CoachSigns)
	return true
end

local function register(list, on)
	local registered = CoachSigns.registered
	for _, event in ipairs(list) do
		if on and not registered[event] then
			if pcall(CoachSigns.RegisterEvent, CoachSigns, event, onEvent) then registered[event] = true end
		elseif not on and registered[event] then
			pcall(CoachSigns.UnregisterEvent, CoachSigns, event)
			registered[event] = nil
		end
	end
end

-- The game events match the switches, the pet and the combat: UNIT_PET with `coachpet`; the others only while out of
-- combat with a pet.
function CoachSigns.Refresh()
	if not CoachSigns.enabled or not embed() then return false end
	local on = petOn()
	register(CoachSigns.ALWAYS, on)
	register(CoachSigns.EVENTS, on and pet.exists and not inCombat())
	return on
end

---------------------------------------------------------------------------------------------------------------------
-- The fight
---------------------------------------------------------------------------------------------------------------------
-- Everything is forgotten (the end of a fight, the demo): the facts, the times, the records go back to the pool.
function CoachSigns.Reset()
	for i = 1, usedCount do
		local rec = used[i]
		byKey[rec.key] = nil
		rec.key = false
		freeCount = freeCount + 1
		free[freeCount] = rec
		used[i] = nil
	end
	usedCount = 0
	pet.pendingAt, pet.pulledAt, pet.shownAt = false, false, false
	roundAt, roundReads = -huge, 0
end

local function onCombatStarted()
	if not CoachSigns.On() then return end
	local now = Compat.Now()
	if pet.pendingAt then
		if now - pet.pendingAt <= CoachSigns.JOIN then
			pet.pulledAt = now
			stats.joined = stats.joined + 1
			-- on the next frame: the listeners of COMBAT_STARTED (the recorder opens its session) have all run by then
			if not Compat.After(0, signChanged) then signChanged() end
		else
			stats.late = stats.late + 1
		end
		pet.pendingAt = false
	end
	CoachSigns.Refresh()   -- no game event in combat
end

local function onCombatEnded()
	CoachSigns.Reset()
	if petOn() then readPet0() end
	CoachSigns.Refresh()
end

-- A setting that decides what the player wants changed (M23.4): the game events and the facts follow at once, the Coach
-- looks again (a tip of a sign that is off goes), also in a fight.
local function onWantedChanged()
	local hadPet = wantPet
	if not readWanted() then return end
	if hadPet and not wantPet then
		CoachSigns.Reset()
		pet.exists, pet.combat = false, false
	elseif wantPet and not hadPet then
		readPet0()
	end
	CoachSigns.Refresh()
	emit("COACH_SIGN_CHANGED")
end

local function onAlert(alert)
	if type(alert) ~= "table" or alert.subject ~= "pet" or type(alert.mobKey) ~= "string" or alert.demo then return end
	if not petOn() then return end
	local rec = recordOf(alert.mobKey)
	if rec then rec.alerted = true end
end

-- Y3 on a mob of the tracker while no mob is monitored: no THREAT_UPDATED comes then, so the tracker's own tick
-- (MOBS_UPDATED, at most twice a second) has the Coach look again (SPEC-04 §11.7).
local function onMobs()
	local Model = ns.ThreatModel
	if petOn() and inCombat() and not (Model and Model.mobKey) then signChanged() end
end

local bus = {
	COMBAT_STARTED = onCombatStarted,
	MOBS_UPDATED = onMobs,
	COMBAT_ENDED = onCombatEnded,
	ALERT_RAISED = onAlert,
	CONFIG_LOADED = function()
		readSetting()
		readWanted()
	end,
	CONFIG_CHANGED = function(path)
		if path == PET_PATH then readSetting() end
		local FT = ns.FeatureToggles
		if FT then
			WATCH = WATCH or FT.Paths({ "coachPet", "coachFlee" })
			if WATCH[path] then onWantedChanged() end
		end
	end,
	DEMO_CHANGED = function()
		CoachSigns.Reset()
		CoachSigns.Refresh()
	end,
}
CoachSigns.Handle = function(event, ...)
	local fn = bus[event]
	if fn then fn(...) end
end

-- PLAYER_LOGIN (Core/Init.lua). Nothing with both developer's switches off: no listener, no game event, no read. With one
-- on, the listeners are there and the game events follow what the player wants.
function CoachSigns.Enable()
	if CoachSigns.enabled or not ns.Bus or not inVersion() then return false end
	CoachSigns.enabled = true
	readSetting()
	readWanted()
	for _, event in ipairs(CoachSigns.BUS_EVENTS) do ns.Bus.On(event, bus[event]) end
	if petOn() then readPet0() end
	CoachSigns.Refresh()
	return true
end
if ns.OnEnable then ns.OnEnable(CoachSigns.Enable) end

---------------------------------------------------------------------------------------------------------------------
-- /atw debug: counts and fixed words, never a name
---------------------------------------------------------------------------------------------------------------------
function CoachSigns.DebugLine()
	local Abilities = ns.Abilities
	local number = Abilities and Abilities.CREATURE and type(Abilities.CREATURE.humanoid) == "number"
	return ("coach signs: flee %s, pet %s · health reads: below %d, above %d, secret %d, other %d · humanoid number %s · "
		.. "pet mode %s · pulls thrown away: action %d, combat %d, mode %d, late %d · kept %d"):format(
		fleeOn() and "on" or "off", petOn() and "on" or "off", stats.below, stats.above, stats.secret, stats.other,
		number and "set" or "empty", stats.mode, stats.action, stats.combat, stats.notAggressive, stats.late, stats.joined)
end

if ns.addon then ns.addon.CoachSigns = CoachSigns end
