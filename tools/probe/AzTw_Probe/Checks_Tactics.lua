-- AzTw Probe, check P16 (step M17.2): enemy casts, group ranges, enemy auras and creature types, for the tactical
-- advice of M17. Development only, never distributed.
-- Spec: docs/specs/SPEC-08-quality-probe-release.md, section 1 (rules PRB-01 to PRB-06, P16) and
-- docs/specs/SPEC-04-alerts-coach.md, section 10 (the feasibility table TF1-TF14, the rows of 10.4, the four constants
-- of 10.9). Every API and event used here was checked against the Forever dump (build 70170) on 2026-12-07:
-- UnitCastingInfo (unit: UnitTokenPvPRestrictedForAddOns; notInterruptible 8th, nilable), UnitChannelInfo
-- (notInterruptible 7th, nilable), C_Secrets.ShouldUnitSpellCastingBeSecret (unit), UnitCanAttack (unit, target),
-- UnitInRange (unit; inRange, checkedRange), UnitDistanceSquared (unit; distance, checkedDistance),
-- UnitGroupRolesAssigned, C_Secrets.ShouldAurasBeSecret (), C_Secrets.ShouldUnitAuraSlotBeSecret (unit, slot),
-- C_UnitAuras.GetAuraSlots (unit: UnitTokenRestrictedForAddOns, filter, maxSlots, continuationToken;
-- outContinuationToken nilable, then the slots), C_UnitAuras.GetAuraDataBySlot (unit, slot; AuraData nilable: its
-- fields are not in the dump, P16 lists them), C_UnitAuras.GetUnitAuraBySpellID (unit, spellID; AuraData nilable),
-- UnitCreatureType (unit; name, id), IsIndoors, IsOutdoors, UnitClassBase, C_Spell.DoesSpellExist,
-- C_Spell.GetSpellName (nil when not found), C_SpellBook.IsSpellKnown, C_SpellBook.IsSpellKnownOrInSpellBook, the
-- globals IsPlayerSpell, IsSpellKnown and IsSpellKnownOrOverridesKnown (looked up at run time, PRB-05),
-- C_Spell.IsSpellUsable, issecrettable; events UNIT_SPELLCAST_START, _CHANNEL_START, _STOP, _CHANNEL_STOP,
-- _INTERRUPTED, _FAILED (unitTarget first; castGUID, spellID, interruptedBy never read), _INTERRUPTIBLE and
-- _NOT_INTERRUPTIBLE (unitTarget), UNIT_AURA (unitTarget, updateInfo), UNIT_AURA_BLOCKED (unitTarget, auraInstanceID
-- never read), UNIT_AURA_BLOCK_LIST_CLEARED (unitTarget), NAME_PLATE_UNIT_ADDED and _REMOVED (unitToken),
-- ZONE_CHANGED_INDOORS, PLAYER_ENTERING_WORLD, PLAYER_REGEN_DISABLED and _ENABLED, GROUP_ROSTER_UPDATE.
--
--   P16  Read only, in four parts (SPEC-08 P16):
--        casts   from the login, per context, the eight cast events above with the kind of their unit token
--                (nameplate, other, nil, secret); at every start and every (not) interruptible event of a nameplate
--                that is not friendly: UnitCastingInfo or UnitChannelInfo with the kind of the first answer and of
--                notInterruptible, ShouldUnitSpellCastingBeSecret, and whether the player is in combat. Never the
--                spell's name, icon, duration or identifier (only the kinds).
--        ranges  while `/atwp watch on` (every 2 s, in and out of combat) and at `/atwp run P16`: UnitInRange and
--                UnitDistanceSquared on party1-4 or raid1-40, counted apart for the members with the TANK role: the
--                kinds of the answers, the two booleans of UnitInRange and checkedDistance when readable. The value
--                of UnitDistanceSquared is never kept: it goes from the call to kindOnly() and is dropped, between
--                "distance: begin" and "distance: end" below (tools/check_probe.py checks it).
--        auras   while the watch is on and the player is in combat (and at `/atwp run P16`): for each enemy nameplate,
--                at most once a second and at most 8 readings a second in all, ShouldAurasBeSecret, GetAuraSlots with
--                the HELPFUL filter (kind and number of the slots), for the first 4 slots ShouldUnitAuraSlotBeSecret
--                and GetAuraDataBySlot (table, secret, secret table; the names of the fields and the kind of each;
--                the value only of the fields that say the type of the aura: dispelName, isStealable, isHelpful,
--                isHarmful, isBossAura), and GetUnitAuraBySpellID for the character's own "weaken" identifiers (kind
--                only). UNIT_AURA, UNIT_AURA_BLOCKED and UNIT_AURA_BLOCK_LIST_CLEARED are counted. Never the name,
--                icon, identifier or source of an aura.
--        world   UnitCreatureType of each enemy nameplate once per appearance (its number and the game's word for
--                it: game words, not personal data); IsIndoors and IsOutdoors with every context stamp.
--        rows    at `/atwp run P16`: for every identifier of SPEC-04 10.4 whether it exists and its name; for those of
--                the character's class the five "known" calls of P15 and IsSpellUsable.
--        The owner's notes: `/atwp note P16 tank far` (or `tank near`; the tank's UnitInRange is read at that moment)
--        and `/atwp note P16 lock same` (or `lock differs`).
--
-- The probe never casts, uses, targets or writes anything (tools/check_probe.py fails if this file names such a
-- function, a position or an interaction distance, or creates a frame). Secret values (PRB-02): every answer goes
-- through Probe.Describe or kindOnly first; a secret is only counted as "secret". No player or mob name and no GUID is
-- read (PRB-03): units are their tokens. Everything saved is bounded: fixed keys, capped tables and lists.

local _, Probe = ...

local IsSecret, Describe, Call, API = Probe.IsSecret, Probe.Describe, Probe.Call, Probe.API
local out = Probe.Print
local H = Probe.helpers
local now, store, stamp, contextKey, elapsed, inCombat = H.now, H.store, H.stamp, H.contextKey, H.elapsed, H.inCombat
local bump, sortedKeys, countsText, bumpCapped, sub, groupUnits = H.bump, H.sortedKeys, H.countsText, H.bumpCapped,
    H.sub, H.groupUnits

local PLATES = 40          -- nameplate1-40
local LOG_LINES = 80       -- lines per context in the P16 log: the first of each kind of reading and every change
local MAX_KEYS = 12        -- keys of a capped table
local MAX_FIELDS = 32      -- "<field> <kind>" keys of the AuraData fields
local MAX_TYPES = 24       -- creature type pairs kept
local NAME_MAX = 48        -- characters kept of a spell name
local WORD_MAX = 24        -- characters kept of a game word (creature type, dispel type)
local AURA_SLOTS = 4       -- slots read per plate
local AURA_GAP = 1         -- seconds between two aura readings of one plate
local AURA_BUDGET = 8      -- aura readings per second, in all
local RANGE_EVERY = 2      -- seconds between two range readings while the watch is on
local REQUIRED = { "party", "dungeon" }

-- The probe's own copy of SPEC-04 10.4 (rows R14-R48), highest rank first. Never a name here: the game gives it.
local ROWS = {
    { row = "R14", class = "WARRIOR", kind = "interrupt", ids = { 6554, 6552 } },
    { row = "R15", class = "WARRIOR", kind = "interrupt", ids = { 1672, 1671, 72 } },
    { row = "R16", class = "ROGUE", kind = "interrupt", ids = { 1769, 1768, 1767, 1766 } },
    { row = "R17", class = "MAGE", kind = "interrupt", ids = { 2139 } },
    { row = "R18", class = "SHAMAN", kind = "interrupt", ids = { 10414, 10413, 10412, 8046, 8045, 8044, 8042 } },
    { row = "R19", class = "DRUID", kind = "interrupt", ids = { 16979 } },
    { row = "R20", class = "PRIEST", kind = "silence", ids = { 15487 } },
    { row = "R21", class = "PALADIN", kind = "control stun", ids = { 10308, 5589, 5588, 853 } },
    { row = "R22", class = "ROGUE", kind = "control stun", ids = { 8643, 408 } },
    { row = "R23", class = "DRUID", kind = "control stun", ids = { 8983, 6798, 5211 } },
    { row = "R24", class = "WARRIOR", kind = "control stun", ids = { 12809 } },
    { row = "R25", class = "MAGE", kind = "control incap", ids = { 12826, 12825, 12824, 118 } },
    { row = "R26", class = "ROGUE", kind = "control incap", ids = { 11286, 11285, 8629, 1777, 1776 } },
    { row = "R27", class = "PRIEST", kind = "control incap", ids = { 10955, 9485, 9484 } },
    { row = "R28", class = "DRUID", kind = "control incap", ids = { 18658, 18657, 2637 } },
    { row = "R29", class = "PALADIN", kind = "control incap", ids = { 20066 } },
    { row = "R30", class = "HUNTER", kind = "control incap", ids = { 19503 } },
    { row = "R31", class = "WARLOCK", kind = "control incap", ids = { 18647, 710 } },
    { row = "R32", class = "MAGE", kind = "control root", ids = { 10230, 6131, 865, 122 } },
    { row = "R33", class = "DRUID", kind = "control root", ids = { 9853, 9852, 5196, 5195, 1062, 339 } },
    { row = "R34", class = "WARRIOR", kind = "control slow", ids = { 7373, 7372, 1715 } },
    { row = "R35", class = "HUNTER", kind = "control slow", ids = { 14268, 14267, 2974 } },
    { row = "R36", class = "HUNTER", kind = "control slow", ids = { 5116 } },
    { row = "R37", class = "SHAMAN", kind = "control slow", ids = { 10473, 10472, 8058, 8056 } },
    { row = "R38", class = "MAGE", kind = "control slow", ids = { 10161, 10160, 10159, 8492, 120 } },
    { row = "R39", class = "WARLOCK", kind = "control slow", ids = { 18223 } },
    { row = "R40", class = "SHAMAN", kind = "control slow", ids = { 2484 } },
    { row = "R41", class = "WARRIOR", kind = "weaken", ids = { 11556, 11555, 11554, 6190, 1160 } },
    { row = "R42", class = "WARRIOR", kind = "weaken", ids = { 11581, 11580, 8205, 8204, 8198, 6343 } },
    { row = "R43", class = "DRUID", kind = "weaken", ids = { 9898, 9747, 9490, 1735, 99 } },
    { row = "R44", class = "WARLOCK", kind = "weaken", ids = { 11708, 11707, 7646, 6205, 1108, 702 } },
    { row = "R45", class = "HUNTER", kind = "weaken", ids = { 14277, 14276, 14275, 3043 } },
    { row = "R46", class = "SHAMAN", kind = "strip", ids = { 8012, 370 } },
    { row = "R47", class = "PRIEST", kind = "strip", ids = { 988, 527 } },
    { row = "R48", class = "HUNTER", kind = "strip", ids = { 19801 } },
}

-- The five "known" calls of SPEC-04 9.1 F3, as P15 reads them (namespace nil: a global, looked up at run time).
local KNOWN = {
    { key = "SB.IsSpellKnown", ns = "C_SpellBook", name = "IsSpellKnown" },
    { key = "SB.KnownOrInBook", ns = "C_SpellBook", name = "IsSpellKnownOrInSpellBook" },
    { key = "IsPlayerSpell", name = "IsPlayerSpell" },
    { key = "IsSpellKnown", name = "IsSpellKnown" },
    { key = "KnownOrOverrides", name = "IsSpellKnownOrOverridesKnown" },
}
-- The cast events: `start` marks a start (the not supported verdict counts them), `read` those that read the cast.
local CAST_EVENTS = {
    { event = "UNIT_SPELLCAST_START", short = "start", start = true, read = "cast" },
    { event = "UNIT_SPELLCAST_CHANNEL_START", short = "channel start", start = true, read = "channel" },
    { event = "UNIT_SPELLCAST_STOP", short = "stop" },
    { event = "UNIT_SPELLCAST_CHANNEL_STOP", short = "channel stop" },
    { event = "UNIT_SPELLCAST_INTERRUPTED", short = "interrupted" },
    { event = "UNIT_SPELLCAST_FAILED", short = "failed" },
    { event = "UNIT_SPELLCAST_INTERRUPTIBLE", short = "interruptible", read = "either" },
    { event = "UNIT_SPELLCAST_NOT_INTERRUPTIBLE", short = "not interruptible", read = "either" },
}
-- UnitCastingInfo / UnitChannelInfo: the position of notInterruptible among the answers.
local CAST_CALLS = {
    cast = { name = "UnitCastingInfo", lock = 8 },
    channel = { name = "UnitChannelInfo", lock = 7 },
}
-- The AuraData fields whose value is kept: they say the type of the aura (game words and booleans, SPEC-08 P16).
local TYPE_FIELDS = { dispelName = "word", isStealable = "boolean", isHelpful = "boolean", isHarmful = "boolean",
    isBossAura = "boolean" }

local function fnOf(ns, name)
    if ns then
        return API(ns, name)
    end
    return rawget(_G, name)
end

----------------------------------------------------------------------------------------------------------------------
-- Answers
----------------------------------------------------------------------------------------------------------------------

--- One answer as text: "true", "false", "nil", "secret", "missing", "error", or the kind of anything else; the second
--- result is the readable value of a number (rounded to 0.1 by Probe.Describe) or of a string (only when asked).
local function answer(ok, v, keepString)
    if not ok then
        return v == "API missing" and "missing" or "error"
    end
    local kind, value = Describe(v)
    if kind == "boolean" then
        return value and "true" or "false"
    elseif kind == "number" then
        return kind, value
    elseif kind == "string" and keepString then
        return kind, v -- not secret: Probe.Describe said so
    end
    return kind
end

--- The number of values and the values in a table (which may have holes: never use # on it).
local function packed(...)
    return select("#", ...), { ... }
end

--- The kind of a value and nothing else: "secret", "nil" or its Lua type. Never the value: the answer of
--- UnitDistanceSquared goes only here (the distance rule of tools/check_probe.py).
local function kindOnly(v)
    if IsSecret(v) then
        return "secret"
    end
    return type(v)
end

--- A game word for the log: letters, digits and spaces only, at most WORD_MAX characters; "empty" when nothing stays.
local function word(text)
    local clean = text:gsub("[^%w ]", ""):sub(1, WORD_MAX)
    return clean ~= "" and clean or "empty"
end

--- Kind of a table returned by the game: "table", "secret table" (issecrettable), or the kind of anything else.
local function tableKind(ok, t)
    local kind = answer(ok, t)
    if kind ~= "table" then
        return kind
    end
    local test = rawget(_G, "issecrettable")
    if type(test) == "function" then
        local okT, secret = pcall(test, t)
        if not okT or IsSecret(secret) or secret then
            return "secret table"
        end
    end
    return "table"
end

--- The class of the character: classFilename (only capital letters kept) or the kind of the answer.
local function classOf()
    local ok, file = Call(rawget(_G, "UnitClassBase"), "player")
    local kind, value = answer(ok, file, true)
    if kind == "string" then
        local class = value:gsub("[^%u_]", ""):sub(1, 16)
        return class ~= "" and class or "other"
    end
    return kind
end

--- A spell name for the export: the game's text without control characters, or the kind of the answer.
local function nameOf(id)
    local ok, name = Call(API("C_Spell", "GetSpellName"), id)
    local kind, value = answer(ok, name, true)
    if kind == "string" then
        local clean = value:gsub("[%c|]", ""):sub(1, NAME_MAX)
        return clean ~= "" and clean or "empty", true
    end
    return kind, false
end

local function isPlateToken(token)
    return not IsSecret(token) and type(token) == "string" and token:find("^nameplate%d+$") ~= nil
end

--- Kind of the unit of an event: "nameplate", "other", "nil" or "secret". The token itself is never saved here.
local function tokenKind(token)
    if IsSecret(token) then
        return "secret"
    end
    if token == nil then
        return "nil"
    end
    return isPlateToken(token) and "nameplate" or "other"
end

--- "enemy", "friendly" or "unknown <kind>" from UnitCanAttack("player", token).
local function enemyKind(token)
    local kind = answer(Call(rawget(_G, "UnitCanAttack"), "player", token))
    if kind == "true" then
        return "enemy"
    elseif kind == "false" then
        return "friendly"
    end
    return "unknown " .. kind
end

----------------------------------------------------------------------------------------------------------------------
-- Context and saved counters
----------------------------------------------------------------------------------------------------------------------

local ctxCache = { at = nil }
local lastLine = {}     -- context key .. subject -> last log line (memory only)
local plates = {}       -- nameplate token -> { typed = bool, auraAt = time } (memory only)
local budget = { second = nil, used = 0 }
local ticking, tickCount = false, 0

local function watching()
    return Probe.DB().watch == true
end

local function stats(key, code, combat)
    local s = store("p16")
    s.stats = s.stats or {}
    local st = s.stats[key]
    if not st then
        st = { code = code, combat = combat and true or false, reads = 0, logged = 0 }
        s.stats[key] = st
    end
    return st
end

--- The context of the readings, stamped in the P16 log when it changes (at most once a second). With each new stamp
--- IsIndoors and IsOutdoors are read (part world).
local function context()
    local t = now() or 0
    if not ctxCache.at or t - ctxCache.at >= 1 then
        local c = stamp("P16")
        ctxCache.key, ctxCache.code, ctxCache.combat, ctxCache.at = contextKey(c), c.code, c.combat == "yes", t
        local st = stats(ctxCache.key, ctxCache.code, ctxCache.combat)
        local world = sub(st, "world")
        bump(sub(world, "indoors"), (answer(Call(rawget(_G, "IsIndoors")))))
        bump(sub(world, "outdoors"), (answer(Call(rawget(_G, "IsOutdoors")))))
    end
    return ctxCache.key, ctxCache.code, ctxCache.combat
end

local function current()
    local key, code, combat = context()
    return stats(key, code, combat), key
end

--- A line of the P16 log, written when it differs from the last one of the same subject in the same context, at most
--- LOG_LINES per context.
local function logLine(st, key, subject, text)
    local lineKey = key .. " " .. subject
    if lastLine[lineKey] ~= text and st.logged < LOG_LINES then
        lastLine[lineKey] = text
        st.logged = st.logged + 1
        Probe:Log("P16", string.format("t=%.1f [%s] %s: %s", elapsed("P16"), key, subject, text))
    end
end

local function rowsOf(class, kind)
    local list = {}
    for _, r in ipairs(ROWS) do
        if r.class == class and (not kind or r.kind == kind) then
            list[#list + 1] = r
        end
    end
    return list
end

----------------------------------------------------------------------------------------------------------------------
-- Part casts
----------------------------------------------------------------------------------------------------------------------

--- Reads the cast of one enemy plate: which = "cast", "channel" or "either" (the cast first, then the channel).
local function readCast(token, which, trigger)
    local st, key = current()
    local casts = sub(st, "casts")
    local call = CAST_CALLS[which] or CAST_CALLS.cast
    local first, lock
    local function ask(c)
        local _, results = packed(Call(rawget(_G, c.name), token))
        local ok = results[1]
        first = answer(ok, results[2])
        lock = ok and answer(true, results[c.lock + 1]) or first
    end
    ask(call)
    if which == "either" and first == "nil" then
        call = CAST_CALLS.channel
        ask(call)
    end
    local pred = answer(Call(API("C_Secrets", "ShouldUnitSpellCastingBeSecret"), token))
    local combat = inCombat() and "combat" or "idle"
    casts.reads = (casts.reads or 0) + 1
    bump(sub(casts, "first"), call.name .. " " .. first)
    bump(sub(casts, "pred"), pred)
    if first ~= "nil" and first ~= "error" and first ~= "missing" then
        -- A cast is there (readable or secret): its notInterruptible counts (SPEC-08 P16: false, true, secret, nil).
        bump(sub(casts, "lock"), lock)
        bump(sub(casts, "lockBy"), combat .. " " .. lock)
        if combat == "combat" then
            casts.combatReads = (casts.combatReads or 0) + 1
        end
    end
    logLine(st, key, "cast " .. token, string.format("%s: %s %s, notInterruptible %s, prediction %s, %s", trigger,
        call.name, first, lock, pred, combat))
end

local function onCastEvent(spec, token)
    local st = current()
    local casts = sub(st, "casts")
    local kind = tokenKind(token)
    bump(sub(casts, "events"), spec.short .. " " .. kind)
    if kind ~= "nameplate" or not spec.read then
        return
    end
    local enemy = enemyKind(token)
    bump(sub(casts, "units"), spec.short .. " " .. enemy)
    if enemy == "friendly" then
        return
    end
    if spec.start then
        casts.starts = (casts.starts or 0) + 1
    end
    readCast(token, spec.read, spec.short)
end

for _, spec in ipairs(CAST_EVENTS) do
    local s = spec
    -- Only the unit token is taken from the payload: castGUID, spellID and interruptedBy are never read (PRB-03).
    Probe:On(s.event, function(unitTarget)
        onCastEvent(s, unitTarget)
    end)
end

----------------------------------------------------------------------------------------------------------------------
-- Part ranges
----------------------------------------------------------------------------------------------------------------------

--- The role of a member: "TANK", "HEALER", "DAMAGER", "NONE" or the kind of the answer.
local function roleOf(unit)
    local okR, role = Call(rawget(_G, "UnitGroupRolesAssigned"), unit)
    local kind, value = answer(okR, role, true)
    if kind == "string" then
        return word(value):upper()
    end
    return kind
end

--- UnitInRange and UnitDistanceSquared of one member: a table of texts, never the distance.
local function rangeOf(unit)
    local r = {}
    local okR, inRange, checked = Call(rawget(_G, "UnitInRange"), unit)
    r.inRange = answer(okR, inRange)
    r.checked = okR and answer(true, checked) or r.inRange
    -- distance: begin
    -- The distance goes from the call to kindOnly() and is dropped: never compared, rounded, logged or saved.
    local squared = rawget(_G, "UnitDistanceSquared")
    local okD, distance, checkedDistance = Call(squared, unit)
    r.dist = okD and kindOnly(distance) or (type(squared) == "function" and "error" or "missing")
    distance = nil
    -- distance: end
    r.distChecked = okD and answer(true, checkedDistance) or r.dist
    return r
end

--- One reading of every other member of the group. Returns the number of members read.
local function readRanges(trigger)
    if answer(Call(rawget(_G, "IsInGroup"))) ~= "true" then
        return 0
    end
    local units = groupUnits()
    if #units == 0 then
        return 0
    end
    local st, key = current()
    local ranges = sub(st, "ranges")
    ranges.reads = (ranges.reads or 0) + 1
    for _, unit in ipairs(units) do
        local role = roleOf(unit)
        bumpCapped(sub(ranges, "roles"), role, MAX_KEYS)
        local r = rangeOf(unit)
        local who = role == "TANK" and "tank" or "others"
        local w = sub(ranges, who)
        bump(sub(w, "inRange"), r.inRange)
        bump(sub(w, "checked"), r.checked)
        bump(sub(w, "dist"), r.dist)
        bump(sub(w, "distChecked"), r.distChecked)
        logLine(st, key, "range " .. unit, string.format("%s: role %s, UnitInRange %s checked %s, " ..
            "squared dist kind %s checked %s", trigger, role, r.inRange, r.checked, r.dist, r.distChecked))
    end
    return #units
end

--- The tank's UnitInRange now, for the owner's note `tank far|near`: "inRange <answer>", or "no tank".
local function tankNow()
    for _, unit in ipairs(groupUnits()) do
        if roleOf(unit) == "TANK" then
            local r = rangeOf(unit)
            return "inRange " .. r.inRange .. ", checked " .. r.checked
        end
    end
    return "no tank"
end

----------------------------------------------------------------------------------------------------------------------
-- Part auras
----------------------------------------------------------------------------------------------------------------------

--- One aura reading may be spent now (at most AURA_BUDGET a second, in all).
local function spend()
    local t = now() or 0
    local second = math.floor(t)
    if budget.second ~= second then
        budget.second, budget.used = second, 0
    end
    if budget.used >= AURA_BUDGET then
        return false
    end
    budget.used = budget.used + 1
    return true
end

--- The fields of one AuraData table: "<field> <kind>" keys, and the values of the type fields. Never a name, an icon,
--- an identifier or a source: their kind only.
local function auraFields(auras, data)
    local fields, types = sub(auras, "fields"), sub(auras, "types")
    local found = {}
    local ok = pcall(function()
        local n = 0
        for k, v in pairs(data) do
            n = n + 1
            if n > MAX_FIELDS then
                break
            end
            if not IsSecret(k) and type(k) == "string" and k:find("^[%a_][%w_]*$") and #k <= 32 then
                local kind, value = Describe(v)
                bumpCapped(fields, k .. " " .. kind, MAX_FIELDS)
                local typeField = TYPE_FIELDS[k]
                if typeField == "boolean" and kind == "boolean" then
                    local text = k .. " " .. tostring(value)
                    bumpCapped(types, text, MAX_KEYS * 2)
                    found[#found + 1] = text
                elseif typeField == "word" and kind == "string" then
                    local text = k .. " " .. word(v) -- not secret: Probe.Describe said so
                    bumpCapped(types, text, MAX_KEYS * 2)
                    found[#found + 1] = text
                elseif typeField then
                    bumpCapped(types, k .. " " .. kind, MAX_KEYS * 2)
                    found[#found + 1] = k .. " " .. kind
                end
            else
                bumpCapped(fields, "? " .. (Describe(v)), MAX_FIELDS)
            end
        end
    end)
    if not ok then
        bump(sub(auras, "data"), "table error")
    end
    if #found > 0 then
        auras.typeRead = (auras.typeRead or 0) + 1
    end
    table.sort(found)
    return found
end

--- Reads the helpful auras of one enemy plate and the character's own weaken debuffs on it.
local function readAuras(token, trigger, class)
    local st, key = current()
    local auras = sub(st, "auras")
    auras.reads = (auras.reads or 0) + 1
    bump(sub(auras, "pred"), (answer(Call(API("C_Secrets", "ShouldAurasBeSecret")))))
    -- ok, the continuation token (nilable), then the slots: counted with select("#"), the list may have holes.
    local n, results = packed(Call(API("C_UnitAuras", "GetAuraSlots"), token, "HELPFUL"))
    local okS = results[1]
    local slots, slotsText = {}, nil
    if not okS then
        slotsText = results[2] == "API missing" and "missing" or "error"
    else
        local kinds = {}
        for i = 3, n do
            local kind, value = Describe(results[i])
            kinds[#kinds + 1] = kind
            if kind == "number" and #slots < AURA_SLOTS then
                slots[#slots + 1] = value
            end
        end
        local count = math.max(n - 2, 0)
        if count == 0 then
            slotsText = "0 slots"
        else
            table.sort(kinds)
            slotsText = count .. " slots " .. table.concat(kinds, " ", 1, math.min(#kinds, 3))
        end
        bump(sub(auras, "slotKinds"), count == 0 and "none" or (kinds[1] == kinds[#kinds] and kinds[1] or "mixed"))
    end
    bump(sub(auras, "slots"), okS and "answered" or slotsText)
    local dataText = {}
    for _, slot in ipairs(slots) do
        bump(sub(auras, "slotPred"), (answer(Call(API("C_Secrets", "ShouldUnitAuraSlotBeSecret"), token, slot))))
        local okD, data = Call(API("C_UnitAuras", "GetAuraDataBySlot"), token, slot)
        local kind = tableKind(okD, data)
        bump(sub(auras, "data"), kind)
        if kind == "table" then
            local found = auraFields(auras, data)
            dataText[#dataText + 1] = "table (" .. (#found > 0 and table.concat(found, ", ") or "no type field") .. ")"
        else
            dataText[#dataText + 1] = kind
        end
        data = nil
    end
    -- The character's own weaken debuffs on the mob (SPEC-04 TF11): the kind of the answer only.
    local own = {}
    for _, row in ipairs(rowsOf(class, "weaken")) do
        for _, id in ipairs(row.ids) do
            local okO, aura = Call(API("C_UnitAuras", "GetUnitAuraBySpellID"), token, id)
            local kind = tableKind(okO, aura)
            bump(sub(auras, "own"), kind)
            own[kind] = (own[kind] or 0) + 1
            aura = nil
        end
    end
    logLine(st, key, "aura " .. token, string.format("%s: %s; data %s; own weaken %s", trigger, slotsText,
        #dataText > 0 and table.concat(dataText, "; ") or "-", countsText(own)))
end

local function maybeAuras(token, trigger, class)
    local p = plates[token]
    local t = now() or 0
    if not p or (p.auraAt and t - p.auraAt < AURA_GAP) then
        return false
    end
    if enemyKind(token) == "friendly" or not spend() then
        return false
    end
    p.auraAt = t
    readAuras(token, trigger, class)
    return true
end

----------------------------------------------------------------------------------------------------------------------
-- Part world
----------------------------------------------------------------------------------------------------------------------

--- UnitCreatureType of one enemy plate, once per appearance: the number and the game's word, or the kinds.
local function readType(token)
    local p = plates[token]
    if not p or p.typed or enemyKind(token) == "friendly" then
        return
    end
    p.typed = true
    local st, key = current()
    local world = sub(st, "world")
    local ok, name, id = Call(rawget(_G, "UnitCreatureType"), token)
    local nameKind, nameValue = answer(ok, name, true)
    local idKind, idValue = answer(ok, id)
    bump(sub(world, "creatureId"), idKind)
    bump(sub(world, "creatureName"), nameKind)
    local pair = (idKind == "number" and tostring(idValue) or idKind) .. " " ..
        (nameKind == "string" and word(nameValue) or nameKind)
    local s = store("p16")
    local before = s.creatures and s.creatures[pair]
    bumpCapped(sub(s, "creatures"), pair, MAX_TYPES)
    if not before then
        logLine(st, key, "type " .. pair, "UnitCreatureType " .. pair)
    end
end

----------------------------------------------------------------------------------------------------------------------
-- Part rows
----------------------------------------------------------------------------------------------------------------------

--- Whether every identifier of SPEC-04 10.4 exists and its name; for the class's identifiers the known calls and
--- IsSpellUsable. Returns the number of identifiers that exist and the number of the class's identifiers read.
local function readRows(class)
    local s = store("p16")
    local spells = sub(s, "spells")
    local st = current()
    local rows = sub(st, "rows")
    local existing, read = 0, 0
    for _, r in ipairs(ROWS) do
        for _, id in ipairs(r.ids) do
            local e = spells[id] or {}
            spells[id] = e
            e.row = r.row
            e.exists = answer(Call(API("C_Spell", "DoesSpellExist"), id))
            local name, readable = nameOf(id)
            if readable or not e.name then
                e.name = name
            end
            bumpCapped(sub(e, "kinds"), "exists " .. e.exists, MAX_KEYS)
            if e.exists == "true" then
                existing = existing + 1
            end
            if r.class == class then
                read = read + 1
                local yes = 0
                for _, c in ipairs(KNOWN) do
                    local a = answer(Call(fnOf(c.ns, c.name), id))
                    bump(sub(sub(rows, "known"), c.key), a)
                    if a == "true" then
                        yes = yes + 1
                    end
                end
                e.known = yes
                bump(sub(rows, "usable"), (answer(Call(API("C_Spell", "IsSpellUsable"), id))))
            end
        end
    end
    rows.reads = (rows.reads or 0) + read
    return existing, read
end

----------------------------------------------------------------------------------------------------------------------
-- Readings: the watch's own ticker and `/atwp run P16`
----------------------------------------------------------------------------------------------------------------------

local function scanPlates()
    for i = 1, PLATES do
        local token = "nameplate" .. i
        local ok, exists = Call(rawget(_G, "UnitExists"), token)
        if answer(ok, exists) == "true" then
            plates[token] = plates[token] or {}
        end
    end
end

local function tick()
    if not watching() then
        Probe.Cancel("P16")
        ticking = false
        return
    end
    tickCount = tickCount + 1
    for _, token in ipairs(sortedKeys(plates)) do
        readType(token)
    end
    if inCombat() then
        local class = classOf()
        for _, token in ipairs(sortedKeys(plates)) do
            maybeAuras(token, "tick", class)
        end
    end
    if tickCount % RANGE_EVERY == 0 then
        readRanges("tick")
    end
end

local function startTicks()
    if not ticking and watching() then
        ticking = Probe.Every("P16", 1, tick) and true or false
    end
end

Probe:On("NAME_PLATE_UNIT_ADDED", function(token)
    if isPlateToken(token) then
        plates[token] = {}
        if watching() then
            readType(token)
            startTicks()
        end
    end
end)
Probe:On("NAME_PLATE_UNIT_REMOVED", function(token)
    if isPlateToken(token) then
        plates[token] = nil
    end
end)
Probe:On("UNIT_AURA", function(unitTarget, updateInfo)
    local st = current()
    local auras = sub(st, "auras")
    local kind = tokenKind(unitTarget)
    -- updateInfo: only its kind (a table, nil, secret), never what is in it.
    bump(sub(auras, "events"), "UNIT_AURA " .. kind .. " " .. kindOnly(updateInfo))
    if kind == "nameplate" and watching() and inCombat() then
        maybeAuras(unitTarget, "event", classOf())
    end
end)
Probe:On("UNIT_AURA_BLOCKED", function(unitTarget)
    bump(sub(sub(current(), "auras"), "events"), "UNIT_AURA_BLOCKED " .. tokenKind(unitTarget))
end)
Probe:On("UNIT_AURA_BLOCK_LIST_CLEARED", function(unitTarget)
    bump(sub(sub(current(), "auras"), "events"), "UNIT_AURA_BLOCK_LIST_CLEARED " .. tokenKind(unitTarget))
end)
Probe:On("PLAYER_REGEN_DISABLED", function()
    ctxCache.at = nil
    local _, code = context()
    local s = store("p16")
    if code == "dungeon" and s.dungeonRun then
        s.dungeonPulls = (s.dungeonPulls or 0) + 1
    end
    startTicks()
end)
Probe:On("PLAYER_REGEN_ENABLED", function()
    ctxCache.at = nil
end)
Probe:On("GROUP_ROSTER_UPDATE", function()
    ctxCache.at = nil
    startTicks()
end)
Probe:On("ZONE_CHANGED_INDOORS", function()
    ctxCache.at = nil
end)
Probe:On("PLAYER_ENTERING_WORLD", function()
    ctxCache.at = nil
    plates = {}
    scanPlates()
    startTicks()
end)

-- `/atwp watch on|off` also starts the P16 ticker (Checks_ThreatAPI.lua owns the command and the saved switch).
local plainWatch = Probe.commands.watch
if plainWatch then
    Probe.commands.watch = function(arg, rest)
        plainWatch(arg, rest)
        startTicks()
    end
end

-- /atwp note P16 tank far | tank near | lock same | lock differs: what the owner saw.
table.insert(Probe.noteHooks, function(id, text)
    if id ~= "P16" or IsSecret(text) or type(text) ~= "string" then
        return
    end
    local lower = text:lower()
    local owner = sub(store("p16"), "owner")
    local tank = lower:match("^%s*tank%s+(%a+)")
    if tank == "far" or tank == "near" then
        owner.tank = owner.tank == "far" and "far" or tank
        bump(sub(owner, "notes"), "tank " .. tank)
        bumpCapped(sub(owner, "tankRange"), tank .. ": " .. tankNow(), MAX_KEYS)
    end
    local lock = lower:match("^%s*lock%s+(%a+)")
    if lock == "same" or lock == "differs" then
        owner.lock = lock
        bump(sub(owner, "notes"), "lock " .. lock)
    end
end)

----------------------------------------------------------------------------------------------------------------------
-- The verdict
----------------------------------------------------------------------------------------------------------------------

local function sum(t)
    local n = 0
    for _, v in pairs(t or {}) do
        n = n + v
    end
    return n
end

local function count(t, ...)
    local n = 0
    for i = 1, select("#", ...) do
        n = n + ((t or {})[select(i, ...)] or 0)
    end
    return n
end

--- Totals per context code and in all: what each part read and what was readable.
local function totals()
    local all = { codes = {}, starts = {}, castReads = 0, combatCasts = 0, lockReads = 0, lockReadable = 0,
        lock = {}, rangeReads = 0, rangeReadable = 0, rangeCodes = {}, auraReads = 0, auraReadable = 0,
        typeRead = 0, auraDungeon = 0, ownFound = 0, typeReads = 0, typeReadable = 0, outReads = 0,
        outReadable = 0 }
    for _, st in pairs(store("p16").stats or {}) do
        local code = st.code
        local casts, ranges, auras, world = st.casts or {}, st.ranges or {}, st.auras or {}, st.world or {}
        local did = (st.reads or 0) + (casts.reads or 0) + (ranges.reads or 0) + (auras.reads or 0) +
            ((st.rows or {}).reads or 0)
        if did > 0 then
            all.codes[code] = (all.codes[code] or 0) + did
        end
        all.starts[code] = (all.starts[code] or 0) + (casts.starts or 0)
        all.castReads = all.castReads + (casts.reads or 0)
        all.combatCasts = all.combatCasts + (casts.combatReads or 0)
        all.lockReads = all.lockReads + sum(casts.lock)
        all.lockReadable = all.lockReadable + count(casts.lock, "true", "false")
        for k, n in pairs(casts.lock or {}) do
            bump(all.lock, k, n)
        end
        for _, who in ipairs({ "tank", "others" }) do
            local w = ranges[who] or {}
            all.rangeReads = all.rangeReads + sum(w.inRange)
            local readable = count(w.inRange, "true", "false")
            all.rangeReadable = all.rangeReadable + readable
            local rc = all.rangeCodes[code] or { reads = 0, readable = 0 }
            all.rangeCodes[code] = rc
            rc.reads, rc.readable = rc.reads + sum(w.inRange), rc.readable + readable
        end
        all.auraReads = all.auraReads + (auras.reads or 0)
        -- Readable: GetAuraSlots answered with readable slots (or none), or a readable AuraData table.
        all.auraReadable = all.auraReadable + count(auras.slotKinds, "number", "none") + count(auras.data, "table")
        all.typeRead = all.typeRead + (auras.typeRead or 0)
        if code == "dungeon" then
            all.auraDungeon = all.auraDungeon + (auras.typeRead or 0)
        end
        all.ownFound = all.ownFound + count(auras.own, "table")
        all.typeReads = all.typeReads + sum(world.creatureId)
        all.typeReadable = all.typeReadable + count(world.creatureId, "number")
        all.outReads = all.outReads + sum(world.outdoors)
        all.outReadable = all.outReadable + count(world.outdoors, "true", "false")
    end
    return all
end

--- The four constants of SPEC-04 10.9 as the readings so far would set them.
local function constants(all)
    local function rangeIn(code)
        local rc = all.rangeCodes[code]
        if not rc or rc.reads == 0 then
            return "not read in " .. code
        end
        return rc.readable > 0 and ("readable in " .. code) or ("not readable in " .. code)
    end
    local d, r = rangeIn("dungeon"), rangeIn("raid")
    local tankRange = (d:find("^readable") and r:find("^readable")) and "on" or ("off (" .. d .. ", " .. r .. ")")
    local auras = (all.auraDungeon > 0 and all.ownFound > 0) and "on" or
        string.format("off (enemy buff type read in a dungeon %d, own debuff found %d)", all.auraDungeon,
            all.ownFound)
    local pairsSeen = {}
    for _, pair in ipairs(sortedKeys(store("p16").creatures)) do
        if pair:find("^%d") then
            pairsSeen[#pairsSeen + 1] = pair
        end
    end
    local creature = #pairsSeen > 0 and table.concat(pairsSeen, ", ") or "empty"
    local lockRead = (all.lockReads > 0 and all.lockReadable == 0) and "false" or "true"
    return string.format("TANK_RANGE %s; AURAS %s; CREATURE %s; LOCK_READ %s", tankRange, auras, creature, lockRead)
end

--- Identifiers that do not exist and rows with no existing identifier.
local function existence()
    local spells = store("p16").spells or {}
    local missingIds, deadRows, existing, answered = {}, {}, 0, 0
    for _, r in ipairs(ROWS) do
        local rowExists, rowAnswered = false, true
        for _, id in ipairs(r.ids) do
            local kinds = spells[id] and spells[id].kinds or {}
            if (kinds["exists true"] or 0) > 0 then
                rowExists, existing, answered = true, existing + 1, answered + 1
            elseif (kinds["exists false"] or 0) > 0 then
                missingIds[#missingIds + 1] = r.row .. " " .. id
                answered = answered + 1
            else
                rowAnswered = false
            end
        end
        if not rowExists and rowAnswered then
            deadRows[#deadRows + 1] = r.row
        end
    end
    return existing, answered, missingIds, deadRows
end

local function judge(class)
    local s = store("p16")
    local all = totals()
    local owner = s.owner or {}
    local existing, answered, missingIds, deadRows = existence()
    local codes = {}
    for _, code in ipairs(sortedKeys(all.codes)) do
        codes[#codes + 1] = code .. " " .. all.codes[code]
    end
    local details = string.format("class %s; readings %s; casts: enemy plate starts %s, reads %d, in combat %d, " ..
        "notInterruptible %s; ranges: %d member readings, UnitInRange readable %d; auras: %d plate readings, " ..
        "readable %d, type field read %d, own weaken found %d; world: creature type %d of %d readable, " ..
        "IsOutdoors %d of %d readable; rows: %d of %d answered identifiers exist%s%s; notes: tank %s, lock %s; " ..
        "constants: %s.", tostring(class), #codes > 0 and table.concat(codes, ", ") or "none", countsText(all.starts),
        all.castReads, all.combatCasts, countsText(all.lock), all.rangeReads, all.rangeReadable, all.auraReads,
        all.auraReadable, all.typeRead, all.ownFound, all.typeReadable, all.typeReads, all.outReadable,
        all.outReads, existing, answered,
        #missingIds > 0 and (" (not existing: " .. table.concat(missingIds, ", ") .. ")") or "",
        #deadRows > 0 and (" (rows with none: " .. table.concat(deadRows, ", ") .. ")") or "",
        owner.tank or "not noted", owner.lock or "not noted", constants(all))
    if (s.dungeonPulls or 0) > 0 and (all.starts.dungeon or 0) == 0 then
        return "not supported", "no cast start of an enemy plate arrived in a dungeon after a pull (" ..
            s.dungeonPulls .. " pulls after /atwp run P16 there). " .. details
    end
    local partial = {}
    if all.rangeReads > 0 and all.rangeReadable == 0 then
        partial[#partial + 1] = "ranges: UnitInRange never readable"
    end
    if all.auraReads > 0 and all.auraReadable == 0 then
        partial[#partial + 1] = "auras: never readable"
    end
    if all.typeReads > 0 and all.typeReadable == 0 then
        partial[#partial + 1] = "world: UnitCreatureType never readable"
    end
    if all.outReads > 0 and all.outReadable == 0 then
        partial[#partial + 1] = "world: IsOutdoors never readable"
    end
    if all.lockReads > 0 and all.lockReadable == 0 then
        partial[#partial + 1] = "casts: notInterruptible never readable"
    end
    if #partial > 0 then
        return "partial", table.concat(partial, "; ") .. ". " .. details
    end
    local todo = {}
    local missing = {}
    for _, code in ipairs(REQUIRED) do
        if not all.codes[code] then
            missing[#missing + 1] = code
        end
    end
    if #missing > 0 then
        todo[#todo + 1] = "readings in " .. table.concat(missing, ", ")
    end
    if all.combatCasts == 0 then
        todo[#todo + 1] = "an enemy cast read in combat (a pull with casters, enemy nameplates shown)"
    end
    if all.rangeReads == 0 then
        todo[#todo + 1] = "range readings (/atwp watch on in a group)"
    end
    if all.auraReads == 0 then
        todo[#todo + 1] = "aura readings (/atwp watch on, a fight with enemy nameplates)"
    end
    if all.typeReads == 0 then
        todo[#todo + 1] = "a creature type (/atwp watch on near enemy nameplates)"
    end
    if owner.tank ~= "far" then
        todo[#todo + 1] = "the note tank far (/atwp note P16 tank far, away from the tank)"
    end
    if not owner.lock then
        todo[#todo + 1] = "the lock note (/atwp note P16 lock same|differs)"
    end
    if #todo > 0 then
        return "todo", "readable so far; still needed: " .. table.concat(todo, "; ") .. ". " .. details
    end
    return "supported", "casts, ranges, auras and creature types readable. " .. details
end

Probe:Register("P16", "Enemy casts, group ranges, enemy auras, creature types (tactical advice)", function()
    elapsed("P16")
    local _, code = context()
    local s = store("p16")
    if code == "dungeon" then
        s.dungeonRun = true
    end
    local st = current()
    st.reads = st.reads + 1
    local class = classOf()
    local existing, read = readRows(class)
    scanPlates()
    local enemies, auraReads = 0, 0
    for _, token in ipairs(sortedKeys(plates)) do
        if enemyKind(token) ~= "friendly" then
            enemies = enemies + 1
            readType(token)
            if maybeAuras(token, "run", class) then
                auraReads = auraReads + 1
            end
        end
    end
    local members = readRanges("run")
    startTicks()
    out(string.format("P16 now [%s]: class %s, %d identifiers of the table exist, %d of its rows read; %d enemy " ..
        "plates (%d aura readings); %d group members read%s", (context()), class, existing, read, enemies, auraReads,
        members, watching() and "" or "; /atwp watch on for the readings in a fight"))
    return judge(class)
end)

----------------------------------------------------------------------------------------------------------------------
-- Export and reset
----------------------------------------------------------------------------------------------------------------------

local function nested(t)
    local parts = {}
    for _, k in ipairs(sortedKeys(t)) do
        parts[#parts + 1] = k .. " " .. countsText(t[k])
    end
    return #parts > 0 and table.concat(parts, "; ") or "-"
end

table.insert(Probe.exportHooks, function()
    local lines = { "-- P16 identifiers of SPEC-04 10.4 (exists, the game's name, known calls saying yes)" }
    local s = store("p16")
    local spells = s.spells or {}
    for _, r in ipairs(ROWS) do
        local parts = {}
        for _, id in ipairs(r.ids) do
            local e = spells[id]
            parts[#parts + 1] = e and string.format("%d %s %s%s", id, tostring(e.exists), tostring(e.name),
                e.known and (" known " .. e.known) or "") or (id .. " not read")
        end
        lines[#lines + 1] = string.format("%s %s %s: %s", r.row, r.class, r.kind, table.concat(parts, "; "))
    end
    lines[#lines + 1] = "-- P16 per context"
    for _, key in ipairs(sortedKeys(s.stats)) do
        local st = s.stats[key]
        local casts, ranges, auras, world = st.casts or {}, st.ranges or {}, st.auras or {}, st.world or {}
        lines[#lines + 1] = string.format("%s: readings %d; casts: events %s; units %s; starts %d, reads %d, in " ..
            "combat %d; answers %s; notInterruptible %s (%s); prediction %s", key, st.reads or 0,
            countsText(casts.events), countsText(casts.units), casts.starts or 0, casts.reads or 0,
            casts.combatReads or 0, countsText(casts.first), countsText(casts.lock), countsText(casts.lockBy),
            countsText(casts.pred))
        if ranges.reads then
            lines[#lines + 1] = string.format("%s ranges: %d readings; roles %s; tank %s; others %s", key, ranges.reads,
                countsText(ranges.roles), nested(ranges.tank or {}), nested(ranges.others or {}))
        end
        if auras.reads or auras.events then
            lines[#lines + 1] = string.format("%s auras: %d readings; events %s; prediction %s; GetAuraSlots %s, " ..
                "slot kinds %s; slot prediction %s; data %s; type fields read %d; own weaken %s", key,
                auras.reads or 0, countsText(auras.events), countsText(auras.pred), countsText(auras.slots),
                countsText(auras.slotKinds), countsText(auras.slotPred), countsText(auras.data), auras.typeRead or 0,
                countsText(auras.own))
            if auras.fields then
                lines[#lines + 1] = key .. " aura fields: " .. countsText(auras.fields)
                lines[#lines + 1] = key .. " aura type values: " .. countsText(auras.types)
            end
        end
        lines[#lines + 1] = string.format("%s world: creature id %s, name %s; IsIndoors %s; IsOutdoors %s", key,
            countsText(world.creatureId), countsText(world.creatureName), countsText(world.indoors),
            countsText(world.outdoors))
        if st.rows then
            lines[#lines + 1] = string.format("%s rows: %d identifier reads; known %s; usable %s", key,
                st.rows.reads or 0, nested(st.rows.known or {}), countsText(st.rows.usable))
        end
    end
    lines[#lines + 1] = "P16 creature types (id, the game's word): " .. countsText(s.creatures)
    lines[#lines + 1] = string.format("P16 dungeon pulls after a run there: %d", s.dungeonPulls or 0)
    local owner = s.owner or {}
    lines[#lines + 1] = "P16 owner: " .. countsText(owner.notes) .. "; tank at the note: " ..
        countsText(owner.tankRange)
    lines[#lines + 1] = "P16 proposed constants (SPEC-04 10.9): " .. constants(totals())
    return lines
end)

table.insert(Probe.resetHooks, function()
    Probe.DB().p16 = nil
    lastLine, budget = {}, { second = nil, used = 0 }
    for _, p in pairs(plates) do
        p.typed, p.auraAt = false, nil
    end
    ctxCache.at = nil
end)
