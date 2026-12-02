-- AzTw Probe, check P13 (step M13.2): enemy nameplates out of combat, for the pre-aggro count of M13. Development
-- only, never distributed.
-- Spec: docs/specs/SPEC-08-quality-probe-release.md, section 1 (rules PRB-01 to PRB-06, P13) and
-- docs/specs/SPEC-07-multi-target-heatmap-profiles.md, section 9 (the count of 9.4, rules PA-01 to PA-10).
-- Every API and event used here was checked against the Forever dump (build 70170) on 2026-12-02: UnitExists,
-- UnitIsPlayer (unit, partyIndex), UnitPlayerControlled, UnitCanAttack (unit, target), UnitReaction (unit, target;
-- result a nilable luaIndex), UnitIsDead, UnitIsTapDenied, UnitAffectingCombat, UnitClassification, UnitGUID,
-- GetUnitSpeed (currentSpeed first), GetCVarBool (name; result nilable); events NAME_PLATE_UNIT_ADDED and
-- NAME_PLATE_UNIT_REMOVED (unitToken), UNIT_FLAGS (unitTarget), CVAR_UPDATE (eventName, value), PLAYER_REGEN_DISABLED,
-- PLAYER_ENTERING_WORLD. The name of the enemy nameplates CVar is not in the dump: whether it answers is part of P13
-- (SPEC-09 Q58).
--
--   P13  While `/atwp watch on` is set and the player is out of combat, every nameplate is read at
--        NAME_PLATE_UNIT_ADDED, at UNIT_FLAGS and then once a second while it stays: the kind of answer of the nine
--        questions (the reaction number only when readable), what the count of SPEC-07 9.4 would make of it (counted,
--        excluded per reason, unknown per reason) and, on the side for SPEC-09 Q59, only whether GetUnitSpeed answers
--        and is above zero. At PLAYER_REGEN_DISABLED the plates counted a moment before are followed for 5 s: whether
--        they enter combat and whether UNIT_FLAGS came before the reading that saw it. The enemy nameplates setting is
--        read (never written) every second and after CVAR_UPDATE. The nameplate events are counted from the login.
--        `/atwp run P13` reads every nameplate token now (also with the watch off) and proposes the verdict.
--
-- Never asked here: a position, a distance or an interaction range (SPEC-07 PA-03); no CVar is ever written (PRB-04).
-- tools/check_probe.py fails if the code of this file names one of those functions.
-- Secret values (PRB-02): every answer goes through Probe.Describe first; a secret is only counted as "secret", never
-- compared, formatted, stored or printed. The speed is compared with zero only when readable, and never kept.
-- Mobs are "<mob n>" with GUID type and creature id; players "<player n>"; no name or GUID is read into a saved or
-- printed text (PRB-03). Everything saved is bounded: fixed keys, capped tables and lists.

local _, Probe = ...

local IsSecret, Describe, Call = Probe.IsSecret, Probe.Describe, Probe.Call
local out = Probe.Print
local H = Probe.helpers
local now, store, stamp, contextKey, elapsed = H.now, H.store, H.stamp, H.contextKey, H.elapsed
local inCombat, median = H.inCombat, H.median
local bump, sortedKeys, countsText, bumpCapped, sub, keep = H.bump, H.sortedKeys, H.countsText, H.bumpCapped, H.sub,
    H.keep

local HOSTILE = 3       -- UnitReaction up to 3: hostile, attacks on sight (SPEC-07 9.4, question 4)
local PLATES = 40       -- nameplate1-40
local FRESH = 2.5       -- a plate counted at most this many seconds before the pull was "counted a moment before"
local FOLLOW = 5        -- seconds the counted plates are followed after the pull
local FOLLOW_STEP = 0.2 -- seconds between two readings of the followed plates
local LOG_PLATES = 60   -- plate lines in the log per context: the first reading of a mob and every change of outcome
local MAX_KEYS = 12     -- keys of a capped table (classifications, CVar names)
local CVAR = "nameplateShowEnemies"
local REQUIRED = { "solo", "party", "dungeon" }

-- The nine questions, in the order of SPEC-07 9.4 (classification last). `self` first: UnitCanAttack("player", t);
-- `other` second: UnitReaction(t, "player").
local QUESTIONS = {
    { key = "exists", name = "UnitExists" },
    { key = "player", name = "UnitIsPlayer" },
    { key = "controlled", name = "UnitPlayerControlled" },
    { key = "attack", name = "UnitCanAttack", self = "player" },
    { key = "reaction", name = "UnitReaction", other = "player" },
    { key = "dead", name = "UnitIsDead" },
    { key = "tapped", name = "UnitIsTapDenied" },
    { key = "combat", name = "UnitAffectingCombat" },
    { key = "class", name = "UnitClassification" },
}
-- Questions 3, 4 and 7 of SPEC-07 9.4: the verdict needs them readable on the plates of mobs.
local DECISIVE = { "attack", "reaction", "combat" }
local CLASSES = { normal = true, elite = true, rare = true, rareelite = true, worldboss = true, trivial = true,
    minus = true }

local function watching()
    return Probe.DB().watch == true
end

----------------------------------------------------------------------------------------------------------------------
-- Answers and the count of SPEC-07 9.4
----------------------------------------------------------------------------------------------------------------------

--- Kind of what a call returned ("missing", "error", "secret", "nil", "boolean", "number", "string"...) and the
--- readable value of a boolean or a number (rounded to 0.1 by Probe.Describe).
local function kindOf(ok, v)
    if not ok then
        return v == "API missing" and "missing" or "error"
    end
    return Describe(v)
end

local function ask(q, unit)
    local fn = rawget(_G, q.name)
    if q.self then
        return Call(fn, q.self, unit)
    elseif q.other then
        return Call(fn, unit, q.other)
    end
    return Call(fn, unit)
end

--- Why an answer leaves the plate unknown: "secret", "missing" or "no-answer" (nil, error, another kind).
local function unknownReason(kind)
    if kind == "secret" or kind == "missing" then
        return kind
    end
    return "no-answer"
end

local EXCLUDED_BY = { dead = "dead", tapped = "tapped", combat = "combat" }

--- What the count of SPEC-07 9.4 makes of one reading: "counted", or "excluded"/"unknown" with the reason. The
--- questions go in order: the first exclusion or the first unknown answer decides.
local function outcome(kinds, values)
    if kinds.exists ~= "boolean" then
        return "unknown", unknownReason(kinds.exists)
    end
    if not values.exists then
        return "excluded", "gone"
    end
    local p, c = kinds.player, kinds.controlled
    if (p == "boolean" and values.player) or (c == "boolean" and values.controlled) then
        return "excluded", "player"
    end
    if p ~= "boolean" then
        return "unknown", unknownReason(p)
    end
    if c ~= "boolean" then
        return "unknown", unknownReason(c)
    end
    if kinds.attack ~= "boolean" then
        return "unknown", unknownReason(kinds.attack)
    end
    if not values.attack then
        return "excluded", "friendly"
    end
    if kinds.reaction ~= "number" then
        return "unknown", unknownReason(kinds.reaction)
    end
    if values.reaction > HOSTILE then
        return "excluded", "neutral"
    end
    for _, key in ipairs({ "dead", "tapped", "combat" }) do
        if kinds[key] ~= "boolean" then
            return "unknown", unknownReason(kinds[key])
        end
        if values[key] then
            return "excluded", EXCLUDED_BY[key]
        end
    end
    return "counted"
end

--- The kind of GetUnitSpeed and whether the unit moves ("yes"/"no"; nil when not readable). The value is not kept.
local function speedOf(unit)
    local ok, speed = Call(rawget(_G, "GetUnitSpeed"), unit)
    local kind = kindOf(ok, speed)
    if kind == "number" then
        return kind, speed > 0 and "yes" or "no"
    end
    return kind
end

--- The enemy nameplates setting: "on", "off", or the kind of the answer (secret, nil, error, missing).
local function readCVar()
    local ok, v = Call(rawget(_G, "GetCVarBool"), CVAR)
    local kind, value = kindOf(ok, v)
    if kind == "boolean" then
        return value and "on" or "off"
    end
    return kind
end

----------------------------------------------------------------------------------------------------------------------
-- Plates, context and saved counters
----------------------------------------------------------------------------------------------------------------------

local plates = {}       -- token -> { mob, guidType, creatureId, outcome, reason, at } (memory only)
local flagsAt = {}      -- token -> GetTime of its last UNIT_FLAGS
local seenMobs = {}     -- context key -> { ["<mob n>"] = true } (memory only)
local lastCVar, lastPlates = nil, 0
local lastKey, lastCode -- context of the last reading out of combat (the pull is counted there)
local follow            -- the plates followed after a pull
local ticking = false
local ctxCache = { at = nil }

local function plateCount()
    local n = 0
    for _ in pairs(plates) do
        n = n + 1
    end
    return n
end

local function isPlateToken(token)
    return not IsSecret(token) and type(token) == "string" and token:find("^nameplate%d+$") ~= nil
end

--- The context of the readings, stamped in the P13 log when it changes (at most once a second).
local function context()
    local t = now() or 0
    if not ctxCache.at or t - ctxCache.at >= 1 then
        local c = stamp("P13")
        ctxCache.key, ctxCache.code, ctxCache.combat, ctxCache.at = contextKey(c), c.code, c.combat == "yes", t
    end
    return ctxCache.key, ctxCache.code, ctxCache.combat
end

local function stats(key, code, combat)
    local s = store("p13")
    s.stats = s.stats or {}
    local st = s.stats[key]
    if not st then
        st = { code = code, combat = combat and true or false, reads = 0, mobs = 0, logged = 0 }
        s.stats[key] = st
    end
    return st
end

--- Kind of an event payload: "nameplate", "other", "nil" or "secret". The token itself is never saved here.
local function payloadKind(token)
    if IsSecret(token) then
        return "secret"
    end
    if token == nil then
        return "nil"
    end
    return isPlateToken(token) and "nameplate" or "other"
end

local function answerText(kind, value, key)
    if kind == "boolean" then
        return value and "yes" or "no"
    elseif kind == "number" and key == "reaction" then
        return tostring(value)
    end
    return kind
end

----------------------------------------------------------------------------------------------------------------------
-- Reading a plate
----------------------------------------------------------------------------------------------------------------------

local function readPlate(token, trigger, key, code)
    local st = stats(key, code, false)
    local plate = plates[token]
    if not plate then
        plate = {}
        plates[token] = plate
    end
    local kinds, values = {}, {}
    for _, q in ipairs(QUESTIONS) do
        local ok, v = ask(q, token)
        local kind, value = kindOf(ok, v)
        if kind == "string" then
            value = v -- not secret: Probe.Describe said so
        end
        kinds[q.key], values[q.key] = kind, value
    end
    local result, reason = outcome(kinds, values)
    local speedKind, moving = speedOf(token)
    local mob, guidType, creatureId = Probe.Mob(token)

    st.reads = st.reads + 1
    local all = sub(st, "kinds")
    for _, q in ipairs(QUESTIONS) do
        bump(sub(all, q.key), kinds[q.key])
    end
    -- The plates of mobs (neither a player nor player-controlled): the verdict reads their questions 3, 4 and 7.
    if kinds.player == "boolean" and kinds.controlled == "boolean" and not values.player and not values.controlled
        and values.exists then
        local npc = sub(st, "npc")
        for _, k in ipairs(DECISIVE) do
            bump(sub(npc, k), kinds[k])
        end
    end
    bump(sub(st, "outcomes"), reason and (result .. " " .. reason) or result)
    if kinds.reaction == "number" then
        bumpCapped(sub(st, "reactions"), tostring(values.reaction), MAX_KEYS)
    else
        bump(sub(st, "reactions"), kinds.reaction)
    end
    local class = kinds.class
    if class == "string" then
        class = CLASSES[values.class] and values.class or "other"
    end
    bumpCapped(sub(st, "classes"), class, MAX_KEYS)
    bump(sub(st, "speed"), moving and (speedKind .. " moving " .. moving) or speedKind)
    if mob ~= "<mob ?>" and not mob:find("^<player") then
        seenMobs[key] = seenMobs[key] or {}
        if not seenMobs[key][mob] then
            seenMobs[key][mob] = true
            st.mobs = st.mobs + 1
        end
    end

    local changed = plate.mob ~= mob or plate.outcome ~= result or plate.reason ~= reason
    plate.mob, plate.guidType, plate.creatureId = mob, guidType, creatureId
    plate.outcome, plate.reason, plate.at = result, reason, now()
    if changed and st.logged < LOG_PLATES then
        st.logged = st.logged + 1
        local parts = {}
        for _, q in ipairs(QUESTIONS) do
            if q.key ~= "class" then
                parts[#parts + 1] = q.key .. " " .. answerText(kinds[q.key], values[q.key], q.key)
            end
        end
        Probe:Log("P13", string.format("t=%.1f %s %s %s %s %s [%s]: %s -> %s%s; speed %s", elapsed("P13"), token, mob,
            tostring(guidType or "?"), tostring(creatureId or "?"), class, trigger, table.concat(parts, ", "), result,
            reason and (" " .. reason) or "", moving and (speedKind .. ", moving " .. moving) or speedKind))
    end
    if result == "excluded" and reason == "gone" then
        plates[token] = nil
    end
    return result, reason
end

--- Notes the enemy nameplates setting read now: per context, and a change since the last reading (with the plates
--- seen then and one second later: did the plates follow the key?).
local function noteCVar(st, origin)
    local state = readCVar()
    bump(sub(st, "cvar"), state)
    local before = lastCVar
    lastCVar = state
    if before and before ~= state and (before == "on" or before == "off") and (state == "on" or state == "off") then
        local flip = before .. "->" .. state
        bump(sub(st, "flips"), flip .. " (" .. origin .. ")")
        local platesBefore = lastPlates
        Probe.After("P13-flip", 1.5, function()
            local text = string.format("%s via %s: plates %d before, %d 1.5 s after", flip, origin, platesBefore,
                plateCount())
            st.flipLines = st.flipLines or {}
            keep(st.flipLines, text, 10)
            Probe:Log("P13", "cvar " .. text)
        end)
    end
    lastPlates = plateCount()
    return state
end

local function readAll(trigger)
    local key, code, combat = context()
    if combat or inCombat() then
        return 0
    end
    lastKey, lastCode = key, code
    local n = 0
    local tokens = {}
    for token in pairs(plates) do
        tokens[#tokens + 1] = token
    end
    table.sort(tokens)
    for _, token in ipairs(tokens) do
        readPlate(token, trigger, key, code)
        n = n + 1
    end
    local st = stats(key, code, false)
    local state = noteCVar(st, trigger)
    bump(sub(st, "ticks"), "cvar " .. state .. ", plates " .. (n > 0 and "1+" or "0"))
    return n
end

local function tick()
    if not watching() then
        Probe.Cancel("P13")
        ticking = false
        return
    end
    readAll("tick")
end

local function startTicks()
    if not ticking and watching() then
        ticking = Probe.Every("P13", 1, tick) and true or false
    end
end

----------------------------------------------------------------------------------------------------------------------
-- After the pull: do the counted plates enter combat, and does UNIT_FLAGS come first?
----------------------------------------------------------------------------------------------------------------------

local function finishFollow()
    Probe.Cancel("P13-follow")
    local f = follow
    follow = nil
    if not f then
        return
    end
    local e = sub(stats(f.key, f.code, false), "engage")
    local delays = sub(e, "delays")
    local entered, first = 0, 0
    for _, p in pairs(f.plates) do
        if p.entered then
            entered = entered + 1
            bump(e, "entered")
            bump(e, p.flagsFirst and "flags first" or "no flags first")
            if p.flagsFirst then
                first = first + 1
            end
            keep(delays, math.floor(p.delay * 1000 + 0.5), 30)
        elseif p.lost then
            bump(e, "lost")
        else
            bump(e, "not entered")
        end
    end
    Probe:Log("P13", string.format("t=%.1f pull: %d counted, %d entered combat within %d s, UNIT_FLAGS first %d",
        elapsed("P13"), f.n, entered, FOLLOW, first))
end

local function followStep()
    local f = follow
    if not f then
        Probe.Cancel("P13-follow")
        return
    end
    local t = now() or f.at
    local e = sub(stats(f.key, f.code, false), "engage")
    for token, p in pairs(f.plates) do
        if not p.entered and not p.lost then
            if Probe.Mob(token) ~= p.mob then
                p.lost = true -- the token went away or now shows another unit
            else
                local kind, value = kindOf(Call(rawget(_G, "UnitAffectingCombat"), token))
                bump(sub(e, "kinds"), kind)
                if kind == "boolean" and value then
                    p.entered, p.delay = true, t - f.at
                    p.flagsFirst = flagsAt[token] ~= nil and flagsAt[token] >= f.at
                end
            end
        end
    end
    if t - f.at >= FOLLOW then
        finishFollow()
    end
end

Probe:On("PLAYER_REGEN_ENABLED", function()
    ctxCache.at = nil
end)

Probe:On("PLAYER_REGEN_DISABLED", function()
    ctxCache.at = nil -- the events of the pull belong to the fight
    if not watching() or not lastKey then
        return
    end
    finishFollow()
    local t = now()
    if not t then
        return
    end
    local list, n = {}, 0
    for token, p in pairs(plates) do
        if p.outcome == "counted" and p.at and t - p.at <= FRESH then
            list[token] = { mob = p.mob }
            n = n + 1
        end
    end
    local e = sub(stats(lastKey, lastCode, false), "engage")
    bump(e, "pulls")
    bump(e, "counted", n)
    if n == 0 then
        return
    end
    follow = { at = t, key = lastKey, code = lastCode, plates = list, n = n }
    followStep()
    if follow then
        Probe.Every("P13-follow", FOLLOW_STEP, followStep)
    end
end)

----------------------------------------------------------------------------------------------------------------------
-- Events
----------------------------------------------------------------------------------------------------------------------

local function countEvent(name, token)
    local key, code, combat = context()
    local st = stats(key, code, combat)
    bump(sub(st, "events"), name)
    bump(sub(st, "payload"), name .. " " .. payloadKind(token))
    return key, code, combat
end

Probe:On("NAME_PLATE_UNIT_ADDED", function(token)
    local key, code, combat = countEvent("added", token)
    if not isPlateToken(token) then
        return
    end
    plates[token] = {}
    if watching() and not combat and not inCombat() then
        lastKey, lastCode = key, code
        readPlate(token, "added", key, code)
        startTicks()
    end
end)

Probe:On("NAME_PLATE_UNIT_REMOVED", function(token)
    countEvent("removed", token)
    if isPlateToken(token) then
        plates[token] = nil
        flagsAt[token] = nil
    end
end)

Probe:On("UNIT_FLAGS", function(token)
    if IsSecret(token) then
        countEvent("flags", token)
        return
    end
    if not isPlateToken(token) then
        return -- only the nameplate tokens matter here
    end
    local key, code, combat = countEvent("flags", token)
    flagsAt[token] = now()
    if plates[token] and watching() and not combat and not inCombat() then
        readPlate(token, "flags", key, code)
    end
end)

Probe:On("CVAR_UPDATE", function(name, value)
    if not watching() then
        return
    end
    local key, code, combat = context()
    local st = stats(key, code, combat)
    local named = "other"
    if IsSecret(name) then
        named = "secret"
    elseif type(name) == "string" and name:lower():find("nameplate", 1, true) then
        -- CVar names are game identifiers, not personal data; only those about nameplates are kept, and only letters.
        named = name:gsub("[^%w_]", ""):sub(1, 40)
    end
    bumpCapped(sub(st, "cvarEvents"), named .. " value " .. (Describe(value)), MAX_KEYS)
    if named ~= "other" then
        noteCVar(st, "event")
    end
end)

Probe:On("PLAYER_ENTERING_WORLD", function()
    plates, flagsAt = {}, {}
    ctxCache.at = nil
    finishFollow()
    startTicks()
end)
-- Joining or leaving a group changes the context at once: the plates added right after belong to the new one.
Probe:On("GROUP_ROSTER_UPDATE", function()
    ctxCache.at = nil
end)

----------------------------------------------------------------------------------------------------------------------
-- The verdict
----------------------------------------------------------------------------------------------------------------------

--- How many answers of question `key` were readable (a boolean; a number for the reaction) and how many were not.
local function readable(kinds, key)
    local good, bad = 0, 0
    for kind, count in pairs(kinds or {}) do
        if kind == (key == "reaction" and "number" or "boolean") then
            good = good + count
        else
            bad = bad + count
        end
    end
    return good, bad
end

--- Per context code (solo, party, dungeon, raid...): readings, events out of combat and questions 3, 4 and 7.
local function byCode()
    local codes = {}
    for _, st in pairs(store("p13").stats or {}) do
        if not st.combat then
            local c = codes[st.code] or { reads = 0, added = 0, npc = {}, cvar = {}, outcomes = {} }
            codes[st.code] = c
            c.reads = c.reads + (st.reads or 0)
            c.added = c.added + ((st.events or {}).added or 0)
            for _, k in ipairs(DECISIVE) do
                local into = sub(c.npc, k)
                for kind, count in pairs((st.npc or {})[k] or {}) do
                    bump(into, kind, count)
                end
            end
            for state, count in pairs(st.cvar or {}) do
                bump(c.cvar, state, count)
            end
            for o, count in pairs(st.outcomes or {}) do
                bump(c.outcomes, o, count)
            end
        end
    end
    return codes
end

--- "good", "broken" (no event, or a decisive question never readable) or "mixed" (readable, but not always).
local function judgeCode(c)
    if c.added == 0 then
        return "broken", "no NAME_PLATE_UNIT_ADDED out of combat"
    end
    local notes, broken, mixed = {}, false, false
    for _, k in ipairs(DECISIVE) do
        local ok, bad = readable(c.npc[k], k)
        if ok == 0 then
            broken = true
            notes[#notes + 1] = k .. " never readable"
        elseif bad > 0 then
            mixed = true
            notes[#notes + 1] = string.format("%s not readable %d of %d", k, bad, ok + bad)
        end
    end
    if broken then
        return "broken", table.concat(notes, ", ")
    end
    return mixed and "mixed" or "good", table.concat(notes, ", ")
end

local function summary(codes)
    local parts = {}
    for _, code in ipairs(sortedKeys(codes)) do
        local c = codes[code]
        local state, notes = judgeCode(c)
        parts[#parts + 1] = string.format("%s %s (reads %d, added %d; %s; cvar %s%s)", code, state, c.reads, c.added,
            countsText(c.outcomes), countsText(c.cvar), notes ~= "" and ("; " .. notes) or "")
    end
    return table.concat(parts, " | ")
end

local function engagementText()
    local pulls, counted, entered, first = 0, 0, 0, 0
    for _, st in pairs(store("p13").stats or {}) do
        local e = st.engage or {}
        pulls, counted = pulls + (e.pulls or 0), counted + (e.counted or 0)
        entered, first = entered + (e.entered or 0), first + (e["flags first"] or 0)
    end
    return string.format("pulls %d: %d counted plates, %d entered combat within %d s, UNIT_FLAGS first %d", pulls,
        counted, entered, FOLLOW, first), pulls
end

local function judge()
    local codes = byCode()
    local reads = 0
    for _, c in pairs(codes) do
        reads = reads + c.reads
    end
    if reads == 0 then
        return "todo", "no nameplate read out of combat yet: /atwp watch on, stand near mobs with the enemy nameplates " ..
            "shown, then /atwp run P13"
    end
    local engage, pulls = engagementText()
    local cvarReadable, cvarOff = false, false
    local states, seenCodes = {}, {}
    for code, c in pairs(codes) do
        if c.reads > 0 then
            states[code] = judgeCode(c)
            seenCodes[#seenCodes + 1] = code
        end
        if (c.cvar.on or 0) + (c.cvar.off or 0) > 0 then
            cvarReadable = true
        end
        if (c.cvar.off or 0) > 0 then
            cvarOff = true
        end
    end
    local details = summary(codes) .. ". " .. engage .. ". enemy nameplates setting " ..
        (cvarReadable and "readable" or "never readable") .. "."
    local allBroken, anyBad = true, false
    for _, code in ipairs(seenCodes) do
        if states[code] ~= "broken" then
            allBroken = false
        end
        if states[code] ~= "good" then
            anyBad = true
        end
    end
    if states.dungeon == "broken" or allBroken then
        return "not supported", "no event out of combat, or questions 3, 4 or 7 never readable where it matters. " ..
            details
    end
    if anyBad then
        return "partial", "readable only in some contexts or not always. " .. details
    end
    local missing = {}
    for _, code in ipairs(REQUIRED) do
        if not states[code] then
            missing[#missing + 1] = code
        end
    end
    local todo = {}
    if #missing > 0 then
        todo[#todo + 1] = "contexts " .. table.concat(missing, ", ")
    end
    if pulls == 0 then
        todo[#todo + 1] = "a pull with counted plates"
    end
    if not cvarOff then
        todo[#todo + 1] = "a run with the enemy nameplates hidden"
    end
    if #missing > 0 then
        return "todo", "readable so far; still needed: " .. table.concat(todo, "; ") .. ". " .. details
    end
    if not cvarReadable then
        return "partial", "readable in every context, but the enemy nameplates setting never answered. " .. details
    end
    local tail = #todo > 0 and (" still to see: " .. table.concat(todo, "; ") .. ".") or ""
    return "supported", "readable out of combat in every context." .. tail .. " " .. details
end

Probe:Register("P13", "Enemy nameplates out of combat (pre-aggro)", function()
    elapsed("P13")
    if inCombat() then
        out("P13 reads nameplates out of combat only: run it again after the fight")
    else
        -- A sweep of every token, as the count of M13.3 does when it starts: events may have come before the watch.
        for i = 1, PLATES do
            local token = "nameplate" .. i
            local ok, exists = Call(rawget(_G, "UnitExists"), token)
            if ok and not IsSecret(exists) and exists and not plates[token] then
                plates[token] = {}
            end
        end
        local n = readAll("run")
        local key = context()
        out(string.format("P13 now: %d nameplates read [%s], enemy nameplates %s", n, key, tostring(lastCVar)))
        startTicks()
    end
    return judge()
end)

----------------------------------------------------------------------------------------------------------------------
-- Export and reset
----------------------------------------------------------------------------------------------------------------------

local function kindsLine(t, keys)
    local parts = {}
    for _, k in ipairs(keys) do
        parts[#parts + 1] = k .. " " .. countsText((t or {})[k])
    end
    return table.concat(parts, "; ")
end

table.insert(Probe.exportHooks, function()
    local lines = { "-- P13 per context" }
    local keys = {}
    for _, q in ipairs(QUESTIONS) do
        keys[#keys + 1] = q.key
    end
    local s = store("p13")
    for _, key in ipairs(sortedKeys(s.stats)) do
        local st = s.stats[key]
        lines[#lines + 1] = string.format("%s: reads %d, mobs %d; events %s; payload %s; outcomes %s", key,
            st.reads or 0, st.mobs or 0, countsText(st.events), countsText(st.payload), countsText(st.outcomes))
        if (st.reads or 0) > 0 then
            lines[#lines + 1] = key .. " answers, all plates: " .. kindsLine(st.kinds, keys)
            lines[#lines + 1] = key .. " answers, plates of mobs: " .. kindsLine(st.npc, DECISIVE)
            lines[#lines + 1] = string.format("%s reactions %s; classifications %s; speed %s", key,
                countsText(st.reactions), countsText(st.classes), countsText(st.speed))
        end
        if st.cvar or st.cvarEvents then
            lines[#lines + 1] = string.format("%s enemy nameplates setting: reads %s; ticks %s; events %s; changes %s",
                key, countsText(st.cvar), countsText(st.ticks), countsText(st.cvarEvents), countsText(st.flips))
            for _, text in ipairs(st.flipLines or {}) do
                lines[#lines + 1] = "    " .. text
            end
        end
        local e = st.engage
        if e then
            local delays = {}
            for i, d in ipairs(e.delays or {}) do
                delays[i] = d
            end
            local med = median(delays)
            lines[#lines + 1] = string.format("%s pulls %d: counted %d, entered %d (UNIT_FLAGS first %d, not first " ..
                "%d), not entered %d, lost %d; median delay %s ms; combat answers %s", key, e.pulls or 0,
                e.counted or 0, e.entered or 0, e["flags first"] or 0, e["no flags first"] or 0, e["not entered"] or 0,
                e.lost or 0, med and tostring(med) or "-", countsText(e.kinds))
        end
    end
    return lines
end)

table.insert(Probe.resetHooks, function()
    Probe.DB().p13 = nil
    seenMobs, lastKey, lastCode, lastCVar, lastPlates = {}, nil, nil, nil, 0
    follow = nil
    Probe.Cancel("P13-follow")
    Probe.Cancel("P13-flip")
    ctxCache.at = nil
    for _, p in pairs(plates) do
        p.outcome, p.reason, p.at, p.mob = nil, nil, nil, nil
    end
end)
