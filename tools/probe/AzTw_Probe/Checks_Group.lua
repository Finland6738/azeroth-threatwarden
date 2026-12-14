-- AzTw Probe, check P20 (step M22.2): the enemy plates behind the camera, the game's range questions and the positions
-- of the group members, and the group frames that can be read, for M22. Development only, never distributed.
-- Spec: docs/specs/SPEC-08-quality-probe-release.md, section 1 (rules PRB-01 to PRB-06, P20) and
-- docs/specs/SPEC-11-vigilwarden.md, sections 11 (the camera) and 12 (the group, the table of 12.3).
-- Every API and event used here was checked against the Forever dump (build 70170) on 2026-12-14:
-- C_NamePlateManager.IsNamePlateUnitBehindCamera (unitToken; isBehindCamera), event
-- NAME_PLATE_UNIT_BEHIND_CAMERA_CHANGED (unitTarget, isBehindCamera), C_CVar.GetCVarBool (name; value nilable),
-- C_NamePlate.GetNamePlateForUnit (unitToken, includeForbidden), the frame methods IsAnchoringRestricted,
-- IsAnchoringSecret, IsForbidden, IsVisible and GetRect, C_Spell.IsSpellInRange, C_Spell.IsSpellHelpful,
-- C_Spell.GetSpellInfo, C_SpellBook.IsSpellKnown, C_Item.IsItemInRange, DoesItemExistByID, IsItemDataCachedByID and
-- RequestLoadItemDataByID, CheckInteractDistance, UnitInRange (unit; inRange, checkedRange), UnitPosition (unit;
-- positionX, positionY, positionZ, mapID), UnitIsConnected, UnitIsUnit, UnitExists, UnitAffectingCombat, IsInGroup,
-- InCombatLockdown, C_Secrets.HasSecretRestrictions; events NAME_PLATE_UNIT_ADDED and _REMOVED, SPELLS_CHANGED,
-- PLAYER_TALENT_UPDATE, PLAYER_ENTERING_WORLD, PLAYER_REGEN_DISABLED and _ENABLED, GROUP_ROSTER_UPDATE,
-- ADDON_ACTION_BLOCKED and ADDON_ACTION_FORBIDDEN (isTainted, function).
-- Not in the dump, looked up at run time (PRB-05): the option's name nameplateShowOffscreen, the group frames by name
-- and PartyFrame's MemberFrame1-4 with their field unitToken.
--
--   P20  Read only, in three parts and two helps for the owner's notes (SPEC-08 P20):
--        behind    while `/atwp watch on` (each enemy plate at most once a second, 8 a second in all, in and out of
--                  combat) and at `/atwp run P20`: is the plate's unit behind the camera (true, false, nil, secret,
--                  error, missing), apart by the game option that shows plates outside the screen; whether the plate's
--                  frame is restricted, secret or forbidden. The game's own event, and whether the question asked right
--                  after it says the same. `/atwp run P20 behind`: for 2 minutes a chat line whenever the number of
--                  plates behind the camera changes, for `/atwp note P20 behind ok` (or `wrong`).
--        group     with the watch on, every 2 s in a group, at most 10 members in turn: the character's helpful spells
--                  with a maximum range (one per range), UnitInRange, whether the member's position answers (only the
--                  kind, apart in the open world and in an instance), and out of combat every item of SPEC-11 12.3 and
--                  the interactions 3 and 4. `/atwp run P20 target`: for 2 minutes, out of combat, what those answers
--                  say about the group member you target, in chat only, for `/atwp note P20 group ok` (or `wrong`).
--                  `/atwp run P20 combat`: the 10 s trial of P19 on the group members, then `/atwp note P20 popup`.
--        frames    `/atwp run P20 frames`, out of combat: which of the game's party and raid frames exist, are visible,
--                  say whose they are and give a rectangle (only the kind of the answer).
--
-- Never here: where a nameplate sits on the screen, by any call; the position of anybody who is not in the group; a
-- coordinate or a distance saved, logged, shown or worked out; a frame of the game written; a cast, the use of an item,
-- a target, a CVar written (tools/check_probe.py fails if this file does one of these). No name and no GUID (PRB-03).
-- The item identifiers and their ranges are facts taken from LibRangeCheck-3.0 (minor version 39), MIT License,
-- Copyright (c) 2023 The WoWUIDev Community; no code of it is copied (docs/third-party.md).

local ADDON_NAME, Probe = ...

local IsSecret, Call, API = Probe.IsSecret, Probe.Call, Probe.API
local out = Probe.Print
local H = Probe.helpers
local now, store, stamp, contextKey, elapsed, inCombat = H.now, H.store, H.stamp, H.contextKey, H.elapsed, H.inCombat
local bump, sortedKeys, countsText, bumpCapped, sub = H.bump, H.sortedKeys, H.countsText, H.bumpCapped, H.sub
-- Checks_Ranges.lua (P19): one answer as text, the readable numbers, whose plate it is, the spell book.
local answer, numberField, unitGroup, eachSlot = H.answer, H.numberField, H.unitGroup, H.eachSlot

local PLATES = 40            -- nameplate1-40
local GAP = 0.9              -- seconds between two readings of one plate (the ticker runs once a second)
local PLATE_BUDGET = 8       -- plates read per second
local GROUP_STEP = 2         -- seconds between two readings of the group
local MEMBERS = 10           -- members per reading, in turn
local LOG_LINES = 80         -- lines per context in the P20 log
local MAX_KEYS = 12          -- keys of a capped table
local MAX_PAIRS = 160        -- "<question> <range> <answer>" keys
local MAX_SPELLS = 12        -- spell questions (one per range)
local TRIAL_SECONDS = 10     -- the combat trial, as P19
local TRIAL_STEP = 0.2       -- seconds between two questions of the trial, so that a block has one cause
local BLAME = 1              -- a block this long after a question of the trial is blamed on it
local FOLLOW_SECONDS = 120   -- the helps for the owner's notes
local FOLLOW_STEP = 0.25
local INTERACT = { 3, 4 }    -- duel, follow (SPEC-11 2.3)
local OFFSCREEN = "nameplateShowOffscreen"

-- SPEC-11 12.3: every item is asked, to know which ones exist and answer about a friend on Forever.
local ITEMS = {
    { range = 5, ids = { 8149, 15826, 17117 } },
    { range = 10, ids = { 17626, 17689, 21267 } },
    { range = 15, ids = { 1251, 2581, 3530 } },
    { range = 20, ids = { 17757, 21519, 12450 } },
    { range = 25, ids = { 13289 } },
    { range = 30, ids = { 954, 955, 1180 } },
    { range = 35, ids = { 18904 } },
    { range = 40, ids = { 1713, 5205, 18640 } },
    { range = 45, ids = { 221316 } },
}

----------------------------------------------------------------------------------------------------------------------
-- Who and when
----------------------------------------------------------------------------------------------------------------------

local function watching()
    return Probe.DB().watch == true
end

--- Out of combat for sure: both answers readable and both false (RB-05). Anything else counts as combat.
local function calm()
    return answer(Call(rawget(_G, "InCombatLockdown"))) == "false"
        and answer(Call(rawget(_G, "UnitAffectingCombat"), "player")) == "false"
end

--- A token that always means someone of the player's own group (or the player). Never a target, a nameplate or a mob.
local function isMember(unit)
    if IsSecret(unit) or type(unit) ~= "string" then
        return false
    end
    return unit == "player" or unit:find("^party[1-4]$") ~= nil or unit:find("^raid%d%d?$") ~= nil
end

local function isPlateToken(token)
    return not IsSecret(token) and type(token) == "string" and token:find("^nameplate%d+$") ~= nil
end

--- The other members of the group who exist and are online, and how many are offline.
local function members()
    local list, offline = {}, 0
    if answer(Call(rawget(_G, "IsInGroup"))) ~= "true" then
        return list, offline
    end
    for _, unit in ipairs(H.groupUnits()) do
        if answer(Call(rawget(_G, "UnitIsConnected"), unit)) == "false" then
            offline = offline + 1
        else
            list[#list + 1] = unit
        end
    end
    return list, offline
end

--- A method of a game frame called with the frame, inside pcall: ok, ...results.
local function method(frame, name)
    local found, fn = pcall(function()
        return frame[name]
    end)
    if not found or IsSecret(fn) or type(fn) ~= "function" then
        return false, "API missing"
    end
    return Call(fn, frame)
end

----------------------------------------------------------------------------------------------------------------------
-- Context and saved counters
----------------------------------------------------------------------------------------------------------------------

local ctxCache = { at = nil }
local lastLine = {}        -- context key .. subject -> last log line (memory only)
local plates = {}          -- nameplate token -> { at = time of its last reading } (memory only)
local budget = { second = nil, used = 0 }
local turn = 0             -- the member read last, for the next turn
local groupAt              -- the time of the last group reading
local ticking = false
local trial                -- the combat trial while it runs: { ends, asked, pool, item, index, count, st }
local lastAsk              -- the last question of the trial: { kind, at, trial }
local follow               -- a help for a note while it runs: { what, ends, last }

local function stats(key, c)
    local s = store("p20")
    s.stats = s.stats or {}
    local st = s.stats[key]
    if not st then
        st = { code = c.code, combat = c.combat ~= "no", logged = 0 }
        s.stats[key] = st
    end
    return st
end

--- The counters of this context (stamped in the P20 log when it changes, read at most once a second), its key and
--- where the player is: "world", "instance" or "unknown place".
local function current()
    local t = now() or 0
    if not ctxCache.at or t - ctxCache.at >= 1 then
        local c = stamp("P20")
        ctxCache.c, ctxCache.at, ctxCache.key = c, t, contextKey(c)
        ctxCache.place = c.inInstance == "no" and "world" or (c.inInstance == "yes" and "instance" or "unknown place")
    end
    return stats(ctxCache.key, ctxCache.c), ctxCache.key, ctxCache.place
end

local function logLine(st, key, subject, text)
    local lineKey = key .. " " .. subject
    if lastLine[lineKey] ~= text and st.logged < LOG_LINES then
        lastLine[lineKey] = text
        st.logged = st.logged + 1
        Probe:Log("P20", string.format("t=%.1f [%s] %s: %s", elapsed("P20"), key, subject, text))
    end
end

local function count(t, ...)
    local n = 0
    for i = 1, select("#", ...) do
        n = n + ((t or {})[select(i, ...)] or 0)
    end
    return n
end

local function add(to, from)
    for k, n in pairs(from or {}) do
        bump(to, k, n)
    end
end

local function sum(t)
    local n = 0
    for _, v in pairs(t or {}) do
        n = n + v
    end
    return n
end

----------------------------------------------------------------------------------------------------------------------
-- Part behind
----------------------------------------------------------------------------------------------------------------------

local function askBehind(unit)
    return answer(Call(API("C_NamePlateManager", "IsNamePlateUnitBehindCamera"), unit))
end

--- The game option that keeps the plates of mobs outside the screen: "on", "off" or "unreadable". Only read.
local function offscreen()
    local a = answer(Call(API("C_CVar", "GetCVarBool"), OFFSCREEN))
    return a == "true" and "on" or (a == "false" and "off" or "unreadable")
end

--- What the game says about the frame of a plate, never where it is: restricted, secret, forbidden.
local function readRestriction(st, unit)
    local b = sub(st, "behind")
    local ok, frame = Call(API("C_NamePlate", "GetNamePlateForUnit"), unit, false)
    if not ok or IsSecret(frame) or type(frame) ~= "table" then
        bump(sub(b, "frame"), answer(ok, frame))
        return
    end
    bump(sub(b, "frame"), "frame")
    bump(sub(b, "restricted"), (answer(method(frame, "IsAnchoringRestricted"))))
    bump(sub(b, "secret"), (answer(method(frame, "IsAnchoringSecret"))))
    bump(sub(b, "forbidden"), (answer(method(frame, "IsForbidden"))))
end

--- One plate reading may be spent now (at most PLATE_BUDGET a second).
local function spend()
    local second = math.floor(now() or 0)
    if budget.second ~= second then
        budget.second, budget.used = second, 0
    end
    if budget.used >= PLATE_BUDGET then
        return false
    end
    budget.used = budget.used + 1
    return true
end

--- Reads one plate when it is there, due and not friendly. Returns true when it was asked.
local function maybePlate(unit, trigger)
    local p, t = plates[unit], now() or 0
    if not p or (p.at and t - p.at < GAP) then
        return false
    end
    if answer(Call(rawget(_G, "UnitExists"), unit)) ~= "true" then
        plates[unit] = nil
        return false
    end
    local who = unitGroup(unit)
    if who ~= "friendly" and not spend() then
        return false
    end
    p.at = t
    if who == "friendly" then
        return false
    end
    local st, key = current()
    local b = sub(st, "behind")
    local a, option = askBehind(unit), offscreen()
    b.reads = (b.reads or 0) + 1
    bump(sub(b, who), option .. " " .. a)
    readRestriction(st, unit)
    logLine(st, key, unit, string.format("%s: %s, behind the camera %s, option %s", trigger, who, a, option))
    return true
end

local function scanPlates()
    for i = 1, PLATES do
        local unit = "nameplate" .. i
        if answer(Call(rawget(_G, "UnitExists"), unit)) == "true" then
            plates[unit] = plates[unit] or {}
        end
    end
end

--- Reads the plates that are due, the one read longest ago first. Returns how many were read.
local function readPlates(trigger)
    local list, at = sortedKeys(plates), {}
    for _, unit in ipairs(list) do
        at[unit] = plates[unit].at or -1
    end
    table.sort(list, function(a, b)
        if at[a] ~= at[b] then
            return at[a] < at[b]
        end
        return a < b
    end)
    local read = 0
    for _, unit in ipairs(list) do
        if maybePlate(unit, trigger) then
            read = read + 1
        end
    end
    return read
end

--- How many enemy plates there are, how many the game says are behind the camera and how many give no answer, now.
local function countBehind()
    local seen, behind, unread = 0, 0, 0
    for i = 1, PLATES do
        local unit = "nameplate" .. i
        if answer(Call(rawget(_G, "UnitExists"), unit)) == "true" and unitGroup(unit) ~= "friendly" then
            local a = askBehind(unit)
            seen = seen + 1
            if a == "true" then
                behind = behind + 1
            elseif a ~= "false" then
                unread = unread + 1
            end
        end
    end
    return seen, behind, unread
end

-- The event: how often it comes, the kinds of its two arguments, and whether the question asked now says the same.
Probe:On("NAME_PLATE_UNIT_BEHIND_CAMERA_CHANGED", function(unitTarget, isBehindCamera)
    if not watching() then
        return
    end
    local plate = isPlateToken(unitTarget)
    if plate and unitGroup(unitTarget) == "friendly" then
        return
    end
    local e = sub(sub(current(), "behind"), "events")
    local token, said = answer(true, unitTarget), answer(true, isBehindCamera)
    if plate then
        token = "plate"
    elseif token == "string" then
        token = "another token"
    end
    bumpCapped(e, "unit " .. token .. ", value " .. said, MAX_KEYS)
    if plate and (said == "true" or said == "false") then
        local a = askBehind(unitTarget)
        if a ~= "true" and a ~= "false" then
            bump(e, "question unread")
        else
            bump(e, a == said and "question agrees" or "question differs")
        end
    end
end)

----------------------------------------------------------------------------------------------------------------------
-- Part group: the questions
----------------------------------------------------------------------------------------------------------------------

local function askSpell(id, unit)
    Probe.rangeAsk = "P20"
    return answer(Call(API("C_Spell", "IsSpellInRange"), id, unit))
end

--- One question of the trial may be asked: the trial runs, its time is not over, and this member has not had a
--- question of this kind yet.
local function trialMay(unit, kind)
    local t = now()
    if not trial or not t or t >= trial.ends or trial.asked[unit .. " " .. kind] then
        return false
    end
    trial.asked[unit .. " " .. kind] = true
    return true
end

-- asks: begin
--- The only function that asks an item or an interaction question (SPEC-08 P20, tools/check_probe.py): never in
--- combat, except one question per member and kind for the combat trial the owner started.
local function askGuarded(kind, id, unit, inTrial)
    if not calm() and not (inTrial and trialMay(unit, kind)) then
        return "combat"
    end
    Probe.rangeAsk = "P20"
    if kind == "item" then
        return answer(Call(API("C_Item", "IsItemInRange"), id, unit))
    end
    return answer(Call(rawget(_G, "CheckInteractDistance"), unit, id))
end
-- asks: end

-- position: begin
-- Whether the game says where a group member is (SPEC-09 Q134). The numbers go from the call to pointKind() and are
-- dropped: never subtracted, rounded, logged, saved or shown. Only the kind of the answer comes out, for the member and
-- for the player, and whether both are on the same map.
local function pointKind(ok, x, y, map)
    if not ok then
        return answer(ok, x)
    end
    if IsSecret(x) or IsSecret(y) or IsSecret(map) then
        return "secret"
    end
    if type(x) == "number" and type(y) == "number" and type(map) == "number" then
        return "readable"
    end
    return x == nil and "nil" or "not numbers"
end

local function readPosition(unit)
    if not isMember(unit) then
        return "not a member", "not a member", "map unknown"
    end
    local kinds, maps = {}, {}
    for i, token in ipairs({ unit, "player" }) do
        local ok, x, y, _, map = Call(rawget(_G, "UnitPosition"), token)
        kinds[i] = pointKind(ok, x, y, map)
        maps[i] = kinds[i] == "readable" and map or nil
        x, y = nil, nil
    end
    local same = "map unknown"
    if maps[1] and maps[2] then
        same = maps[1] == maps[2] and "same map" or "another map"
    end
    return kinds[1], kinds[2], same
end
-- position: end

local itemState = {}       -- item id -> { exists, cached } now (memory only)
local requested = {}       -- item id -> true: its data were asked for in this session

--- Whether each item exists and whether the client has its data now.
local function readItems()
    local items = sub(store("p20"), "items")
    for _, row in ipairs(ITEMS) do
        for _, id in ipairs(row.ids) do
            local state = { exists = answer(Call(API("C_Item", "DoesItemExistByID"), id)),
                cached = answer(Call(API("C_Item", "IsItemDataCachedByID"), id)) }
            itemState[id] = state
            local e = sub(items, id)
            e.range, e.exists, e.cached = row.range, state.exists, state.cached
            e.cachedFirst = e.cachedFirst or state.cached
        end
    end
end

--- Asks the client, once per session and item, for the data it does not have (RB-10): out of combat, after the reading.
local function requestItems()
    if not calm() then
        return
    end
    local items = sub(store("p20"), "items")
    for id, state in pairs(itemState) do
        if not requested[id] and state.exists ~= "false" and state.cached ~= "true" then
            requested[id] = true
            local ok, err = Call(API("C_Item", "RequestLoadItemDataByID"), id)
            sub(items, id).request = ok and "asked" or (err == "API missing" and "missing" or "error")
        end
    end
end

--- How the answers of an item are counted: "item data", "item no data" or "item data unknown".
local function itemKind(id)
    local cached = itemState[id] and itemState[id].cached
    if cached == "true" then
        return "item data"
    end
    return cached == "false" and "item no data" or "item data unknown"
end

local spells = {}          -- the spell questions: { id, range, min }, one per range, the smallest first
local bookDirty = true

--- Builds the spell questions from the character's book, as SPEC-11 2.2 but helpful: one per maximum range, a spell the
--- character knows first, then one without a minimum range.
local function buildSpells()
    bookDirty = false
    local book = sub(store("p20"), "book")
    local playerBank = numberField(API("Enum", "SpellBookSpellBank"), "Player")
    local spellType = numberField(API("Enum", "SpellBookItemType"), "Spell")
    local bank = 0
    if eachSlot(0) == 0 and playerBank and playerBank ~= 0 then
        bank = playerBank
    end
    book.helpful, book.ranged = 0, 0
    local byRange = {}
    eachSlot(bank, function(itemType, id)
        if not id or (spellType and itemType ~= spellType)
            or answer(Call(API("C_Spell", "IsSpellHelpful"), id)) ~= "true" then
            return
        end
        book.helpful = book.helpful + 1
        local ok, info = Call(API("C_Spell", "GetSpellInfo"), id)
        local max, min = ok and numberField(info, "maxRange"), ok and numberField(info, "minRange") or 0
        if not max or max <= 0 then
            return
        end
        book.ranged = book.ranged + 1
        local worth = (answer(Call(API("C_SpellBook", "IsSpellKnown"), id)) == "true" and 2 or 0) +
            (min <= 0 and 1 or 0)
        if not byRange[max] or worth > byRange[max].worth then
            byRange[max] = { id = id, range = max, min = min, worth = worth }
        end
    end)
    spells = {}
    for _, q in pairs(byRange) do
        spells[#spells + 1] = q
    end
    table.sort(spells, function(a, b)
        return a.range < b.range
    end)
    while #spells > MAX_SPELLS do
        table.remove(spells)
    end
    local ranges = {}
    for i, q in ipairs(spells) do
        ranges[i] = string.format("%g%s", q.range, q.min > 0 and string.format(" (min %g)", q.min) or "")
    end
    book.questions = #ranges > 0 and table.concat(ranges, ", ") or "none"
end

local function refreshSpells()
    if bookDirty and (calm() or #spells == 0) then
        buildSpells()
    end
end

local function kindsText(kinds, name)
    local list = sortedKeys(kinds[name])
    return #list > 0 and (name .. " " .. table.concat(list, "/")) or nil
end

--- Asks every question about one member and counts the kinds of the answers.
local function readMember(unit, trigger)
    local st, key, place = current()
    local g, pairsOf = sub(st, "group"), sub(st, "pairs")
    g.reads = (g.reads or 0) + 1
    local kinds = { spell = {}, item = {}, interact = {} }
    local function note(short, kind, question, a)
        kinds[short][a] = true
        bump(sub(g, kind), a)
        bumpCapped(pairsOf, question .. " " .. a, MAX_PAIRS)
    end
    for _, q in ipairs(spells) do
        note("spell", "spell", string.format("spell %g", q.range), askSpell(q.id, unit))
    end
    if calm() then
        local items = sub(store("p20"), "items")
        for _, row in ipairs(ITEMS) do
            for _, id in ipairs(row.ids) do
                local a = askGuarded("item", id, unit)
                if a ~= "combat" then
                    local kind = itemKind(id)
                    note("item", kind, "item " .. row.range, a)
                    bump(sub(sub(items, id), "answers"), kind:gsub("^item ", "") .. " " .. a)
                end
            end
        end
        for _, index in ipairs(INTERACT) do
            local a = askGuarded("interact", index, unit)
            if a ~= "combat" then
                note("interact", "interact", "index " .. index, a)
            end
        end
    else
        g.refused = (g.refused or 0) + 1
    end
    local okR, inRange, checked = Call(rawget(_G, "UnitInRange"), unit)
    local near = answer(okR, inRange)
    bump(sub(g, "UnitInRange"), near)
    bump(sub(g, "checkedRange"), okR and answer(true, checked) or near)
    local where, own, same = readPosition(unit)
    local p = sub(sub(st, "position"), place)
    bump(sub(p, "member"), where)
    bump(sub(p, "player"), own)
    bump(sub(p, "map"), same)
    -- Only which kinds of answer came, never which range gave which.
    local parts = {}
    for _, name in ipairs({ "spell", "item", "interact" }) do
        parts[#parts + 1] = kindsText(kinds, name)
    end
    logLine(st, key, unit, string.format("%s: %s; UnitInRange %s; position (%s) %s, yours %s, %s", trigger,
        #parts > 0 and table.concat(parts, "; ") or "nothing asked", near, place, where, own, same))
end

--- Reads the next members of the group, at most MEMBERS. Returns how many were read.
local function readGroup(trigger)
    local list, offline = members()
    if #list == 0 then
        return 0
    end
    groupAt = now() or 0
    refreshSpells()
    if calm() then
        readItems()
    end
    if offline > 0 then
        local g = sub(current(), "group")
        g.offline = math.max(g.offline or 0, offline)
    end
    local n = math.min(#list, MEMBERS)
    for _ = 1, n do
        turn = turn % #list + 1
        readMember(list[turn], trigger)
    end
    requestItems()
    return n
end

local function tick()
    if not watching() then
        Probe.Cancel("P20")
        ticking = false
        return
    end
    if Probe.rangeTrial then -- while a trial runs (here or in P19) only its own questions are asked
        return
    end
    readPlates("tick")
    if not groupAt or (now() or 0) - groupAt >= GROUP_STEP - 0.1 then
        readGroup("tick")
    end
end

local function startTicks()
    if not ticking and watching() then
        ticking = Probe.Every("P20", 1, tick) and true or false
    end
end

----------------------------------------------------------------------------------------------------------------------
-- Part frames
----------------------------------------------------------------------------------------------------------------------

local FAMILIES = { "party", "raid", "raid groups", "member" }

-- frames: begin
-- The game's group frames (SPEC-07 3.3, SPEC-11 12.1 rows 6 and 7), looked up by name and only read, out of combat.
-- The rectangle is asked here only, and only the kind of the answer is kept. No enemy plate here.

--- Counts one frame: whether it is there and visible, whose it says it is, and whether it gives a rectangle.
local function readFrame(result, frame, fields)
    if not IsSecret(frame) and frame == nil then
        return
    end
    if IsSecret(frame) or type(frame) ~= "table" then
        bump(result, "not a frame")
        return
    end
    bump(result, "exist")
    local visible = answer(method(frame, "IsVisible"))
    bump(result, "visible " .. visible)
    if visible ~= "true" then
        return
    end
    local whose = "nil"
    for _, field in ipairs(fields) do
        local ok, token = pcall(rawget, frame, field)
        local kind = answer(ok, token)
        if kind ~= "nil" then
            if kind == "string" then
                kind = isMember(token) and "member" or "other"
            end
            whose = kind
            break
        end
    end
    local rectangle = answer(method(frame, "GetRect"))
    bump(result, "unit " .. whose)
    bump(result, "rectangle " .. rectangle)
    if whose == "member" and rectangle == "number" then
        bump(result, "read")
    end
end

local function readFrames()
    if not calm() then
        out("P20: the frames are read out of combat only")
        return
    end
    local _, key = current()
    local result = {}
    for _, family in ipairs(FAMILIES) do
        result[family] = {}
    end
    local plain = { "unit", "displayedUnit" }
    for i = 1, 5 do
        readFrame(result.party, rawget(_G, "CompactPartyFrameMember" .. i), plain)
    end
    for i = 1, 40 do
        readFrame(result.raid, rawget(_G, "CompactRaidFrame" .. i), plain)
    end
    for g = 1, 8 do
        for m = 1, 5 do
            readFrame(result["raid groups"], rawget(_G, "CompactRaidGroup" .. g .. "Member" .. m), plain)
        end
    end
    local holder = rawget(_G, "PartyFrame")
    if not IsSecret(holder) and type(holder) == "table" then
        bump(result.member, "PartyFrame")
        for i = 1, 4 do
            local ok, frame = pcall(rawget, holder, "MemberFrame" .. i)
            if ok then
                readFrame(result.member, frame, { "unitToken", "unit" })
            end
        end
    end
    sub(store("p20"), "frames")[key] = result
    local parts = {}
    for _, family in ipairs(FAMILIES) do
        parts[#parts + 1] = family .. " " .. countsText(result[family])
    end
    Probe:Log("P20", string.format("t=%.1f [%s] frames: %s", elapsed("P20"), key, table.concat(parts, "; ")))
    out("P20 frames [" .. key .. "]: " .. table.concat(parts, "; "))
end
-- frames: end

----------------------------------------------------------------------------------------------------------------------
-- The verdict, one per part (SPEC-08 P20)
----------------------------------------------------------------------------------------------------------------------

local ITEM_KINDS = { "item data", "item no data", "item data unknown" }

--- The counts of every context, put together as the verdicts read them.
local function totals()
    local function tally()
        return { reads = 0, spell = 0, other = 0 }
    end
    local all = {
        behind = { idle = {}, dungeon = {}, combat = {}, restricted = {}, secret = {}, forbidden = {}, events = {} },
        group = { idle = tally(), combat = tally(), dungeon = tally(), dungeonCombat = tally(), kinds = {}, near = {} },
        position = { idle = {}, combat = {}, own = {}, map = {}, instance = {} },
        trials = 0, asked = {}, trialAnswers = {}, trialBlocks = {}, blocks = {},
    }
    for _, st in pairs(store("p20").stats or {}) do
        local b, g, p = st.behind or {}, st.group or {}, st.position or {}
        for _, who in ipairs({ "hostile", "neutral" }) do
            add(st.combat and all.behind.combat or all.behind.idle, b[who])
            if st.code == "dungeon" and not st.combat then
                add(all.behind.dungeon, b[who])
            end
        end
        for _, name in ipairs({ "restricted", "secret", "forbidden", "events" }) do
            add(all.behind[name], b[name])
        end

        local spell, other = count(g.spell, "true", "false"), count(g.interact, "true", "false")
        for _, kind in ipairs(ITEM_KINDS) do
            other = other + count(g[kind], "true", "false")
            for a, n in pairs(g[kind] or {}) do
                bump(all.group.kinds, "item " .. a, n)
            end
        end
        for _, kind in ipairs({ "spell", "interact" }) do
            for a, n in pairs(g[kind] or {}) do
                bump(all.group.kinds, kind .. " " .. a, n)
            end
        end
        local to = { st.combat and all.group.combat or all.group.idle }
        if st.code == "dungeon" then
            to[2] = st.combat and all.group.dungeonCombat or all.group.dungeon
        end
        for _, t in ipairs(to) do
            t.reads, t.spell, t.other = t.reads + (g.reads or 0), t.spell + spell, t.other + other
        end
        add(all.group.near, g.UnitInRange)

        local world = p.world or {}
        add(st.combat and all.position.combat or all.position.idle, world.member)
        add(all.position.own, world.player)
        add(all.position.map, world.map)
        add(all.position.instance, (p.instance or {}).member)

        add(all.blocks, st.blocks)
        if st.trial then
            all.trials = all.trials + (st.trial.runs or 0)
            add(all.asked, st.trial.asked)
            add(all.trialAnswers, st.trial.answers)
            add(all.trialBlocks, st.trial.blocks)
        end
    end
    return all
end

--- How many answers `a` ("true", "false", "secret") a table of "<option> <answer>" keys holds.
local function said(t, a)
    return count(t, "on " .. a, "off " .. a, "unreadable " .. a)
end

local function judgeBehind(all, owner)
    local b = all.behind
    local every = {}
    add(every, b.idle)
    add(every, b.combat)
    if sum(b.dungeon) == 0 then
        return "todo", "an enemy plate out of combat in a dungeon is still needed"
    end
    if said(every, "true") + said(every, "false") == 0 then
        return "not supported", "never readable"
    end
    if said(every, "true") == 0 then
        local on = 0
        for key, n in pairs(every) do
            if key:find("^on ") then
                on = on + n
            end
        end
        if on == 0 then
            return "todo", "no plate was behind the camera yet: turn on the game's option for plates outside the screen"
        end
        return "not supported", "never true, with the option for plates outside the screen on"
    end
    if owner.behind == "wrong" then
        return "not supported", "the owner says the answer is wrong"
    elseif owner.behind ~= "ok" then
        return "todo", "the note behind ok or wrong is still needed (/atwp run P20 behind helps)"
    end
    if said(b.dungeon, "true") + said(b.dungeon, "false") == 0 then
        return "partial", "readable only outside a dungeon"
    elseif said(every, "secret") > 0 then
        return "partial", "sometimes secret"
    elseif said(b.dungeon, "true") == 0 or said(b.dungeon, "false") == 0 then
        return "partial", "in a dungeon only one of true and false was seen"
    end
    return "supported", "true and false in a dungeon, and the owner agrees"
end

--- How many group frames were read in all, or nil when the part frames never ran.
local function framesRead()
    local frames = store("p20").frames
    if type(frames) ~= "table" or not next(frames) then
        return nil
    end
    local n = 0
    for _, result in pairs(frames) do
        for _, family in ipairs(FAMILIES) do
            n = n + count(result[family], "read")
        end
    end
    return n
end

local function judgeGroup(all, owner)
    local g = all.group
    if g.dungeon.reads == 0 then
        return "todo", "a group member out of combat in a dungeon is still needed"
    end
    if g.idle.spell + g.idle.other + g.combat.spell + g.combat.other == 0 then
        return "not supported", "no question ever answered about a group member"
    end
    local frames = framesRead()
    if not frames then
        return "todo", "/atwp run P20 frames in a group is still needed"
    elseif frames == 0 then
        return "not supported", "no group frame could be read"
    end
    if g.dungeonCombat.reads == 0 then
        return "todo", "a fight in a dungeon with the watch on is still needed"
    end
    local partial = {}
    if g.dungeon.spell + g.dungeon.other == 0 then
        partial[#partial + 1] = "answers only in the open world"
    elseif g.dungeon.spell == 0 then
        partial[#partial + 1] = (store("p20").book or {}).questions == "none" and
            "no spell was asked (the character has no helpful spell with a range: play P20 with one that has)" or
            "helpful spells never answer in a dungeon"
    elseif g.dungeon.other == 0 then
        partial[#partial + 1] = "items and interactions never answer in a dungeon"
    end
    if g.dungeon.spell > 0 and g.dungeonCombat.spell == 0 then
        partial[#partial + 1] = "spells answer only out of combat"
    end
    if next(all.blocks) then
        partial[#partial + 1] = "a question was blocked outside the trial"
    end
    if owner.group == "wrong" then
        partial[#partial + 1] = "the owner says the answers are wrong"
    end
    if #partial > 0 then
        return "partial", table.concat(partial, "; ")
    end
    return "supported", "spells and other questions answer in a dungeon, spells in a fight too, and frames are read"
end

--- The first source of the group's ranges (SPEC-09 Q134): the open world only. What an instance says is in the details.
local function judgePosition(all)
    local p = all.position
    if sum(p.idle) == 0 then
        return "todo", "a group member out of combat in the open world is still needed"
    end
    if count(p.idle, "readable") == 0 or count(p.own, "readable") == 0 then
        return "not supported", "never readable in the open world: the range answers are the only source"
    end
    if sum(p.combat) == 0 then
        return "todo", "a fight with a group member in the open world is still needed"
    end
    if count(p.combat, "readable") == 0 then
        return "partial", "readable only out of combat"
    elseif count(p.idle, "secret") + count(p.combat, "secret") + count(p.own, "secret") > 0 then
        return "partial", "sometimes secret"
    end
    return "supported", "readable in the open world, in a fight too"
end

local function judge()
    local s = store("p20")
    local all, owner, book = totals(), s.owner or {}, s.book or {}
    local verdicts, parts = {}, {}
    local function part(name, verdict, why)
        verdicts[verdict] = (verdicts[verdict] or 0) + 1
        parts[#parts + 1] = name .. " [" .. verdict .. "]: " .. why
    end
    part("behind", judgeBehind(all, owner))
    part("group", judgeGroup(all, owner))
    part("position", judgePosition(all))
    local b, g, p = all.behind, all.group, all.position
    local details = {
        table.concat(parts, ". "),
        string.format("Behind the camera (option, answer): out of combat %s; in a dungeon %s; in combat %s; plates " ..
            "restricted %s, secret %s, forbidden %s; events %s; note %s", countsText(b.idle), countsText(b.dungeon),
            countsText(b.combat), countsText(b.restricted), countsText(b.secret), countsText(b.forbidden),
            countsText(b.events), owner.behind or "not given"),
        string.format("Group: answers %s; UnitInRange %s; spell ranges asked: %s; frames read %s; note %s; trial: %s, " ..
            "asked %s, blocks %s, popup %s; blocks outside the trial %s", countsText(g.kinds), countsText(g.near),
            tostring(book.questions or "not read"), tostring(framesRead() or "not run"), owner.group or "not given",
            all.trials > 0 and (all.trials .. " runs") or "not run", countsText(all.asked),
            countsText(all.trialBlocks), owner.popup or "not noted", countsText(all.blocks)),
        string.format("Positions in the open world: out of combat %s; in combat %s; yours %s; %s; in an instance %s; " ..
            "secret values in this client: %s", countsText(p.idle), countsText(p.combat), countsText(p.own),
            countsText(p.map), countsText(p.instance), tostring(s.secrets or "not read")),
    }
    -- The check has one verdict: todo while a part is, the same when the parts agree, partial otherwise.
    local verdict = "partial"
    if verdicts.todo then
        verdict = "todo"
    elseif verdicts.supported == #parts then
        verdict = "supported"
    elseif verdicts["not supported"] == #parts then
        verdict = "not supported"
    end
    return verdict, table.concat(details, ". ")
end

----------------------------------------------------------------------------------------------------------------------
-- Part group: the opt-in combat trial, as P19's but on the group members
----------------------------------------------------------------------------------------------------------------------

-- combat: begin
-- Item and interaction questions in combat are asked here only, for TRIAL_SECONDS after `/atwp run P20 combat`.

local function endTrial(reason)
    if not trial then
        return
    end
    local done, st = trial, trial.st
    trial, Probe.rangeTrial = nil, nil
    Probe.Cancel("P20-trial")
    local t = sub(st, "trial")
    Probe:Log("P20", string.format("trial ended (%s): %d questions; asked %s; blocks %s", reason, done.count,
        countsText(t.asked), countsText(t.blocks)))
    out(string.format("P20 trial ended (%s): %d questions; blocks in this context %s. Did a window about a blocked " ..
        "action appear? /atwp note P20 popup seen (or none)", reason, done.count, countsText(t.blocks)))
    Probe:Record("P20", judge())
end

--- The items the trial asks: those the client has the data of, else those that exist, else all.
local function trialItems()
    local withData, existing, every = {}, {}, {}
    for _, row in ipairs(ITEMS) do
        for _, id in ipairs(row.ids) do
            local state = itemState[id] or {}
            every[#every + 1] = id
            if state.exists ~= "false" and state.cached == "true" then
                withData[#withData + 1] = id
            end
            if state.exists == "true" then
                existing[#existing + 1] = id
            end
        end
    end
    return #withData > 0 and withData or (#existing > 0 and existing or every)
end

--- One question: the next kind of the next member who has not had it yet.
local function trialStep()
    local t = now()
    if not trial or not t or t >= trial.ends then
        return endTrial("10 s")
    end
    if calm() then
        return endTrial("the fight ended")
    end
    for _, unit in ipairs((members())) do
        for _, kind in ipairs({ "spell", "item", "interact" }) do
            if not trial.asked[unit .. " " .. kind] and (kind ~= "spell" or #spells > 0) then
                local result = sub(trial.st, "trial")
                lastAsk = { kind = kind, at = t, trial = result }
                trial.count = trial.count + 1
                local a
                if kind == "spell" then
                    trial.asked[unit .. " " .. kind] = true
                    a = askSpell(spells[#spells].id, unit)
                elseif kind == "item" then
                    trial.item = trial.item % #trial.pool + 1
                    a = askGuarded(kind, trial.pool[trial.item], unit, true)
                else
                    trial.index = trial.index % #INTERACT + 1
                    a = askGuarded(kind, INTERACT[trial.index], unit, true)
                end
                bump(sub(result, "asked"), kind)
                bump(sub(result, "answers"), kind .. " " .. a)
                Probe:Log("P20", string.format("t=%.1f trial %s: %s -> %s", elapsed("P20"), unit, kind, a))
                return
            end
        end
    end
end

local function startTrial()
    if Probe.rangeTrial then
        out("P20: a trial is already running")
        return
    end
    if not inCombat() then
        out("P20: the trial works only in a fight: pull a mob, then type /atwp run P20 combat (a macro helps)")
        return
    end
    if #members() == 0 then
        out("P20: the trial asks about your group: join one first")
        return
    end
    refreshSpells()
    readItems()
    local st = current()
    local result = sub(st, "trial")
    result.runs = (result.runs or 0) + 1
    trial = { ends = (now() or 0) + TRIAL_SECONDS, asked = {}, pool = trialItems(), item = 0, index = 0, count = 0,
        st = st }
    if not Probe.Every("P20-trial", TRIAL_STEP, trialStep) then
        trial = nil
        out("P20: no timer, the trial cannot run")
        return
    end
    Probe.rangeTrial = "P20"
    out("P20 trial: one spell, item and interaction question per group member for 10 s. If the game opens a window " ..
        "that offers to disable the probe, choose Ignore")
end
-- combat: end

--- The kind of question a blocked function belongs to, from its name, or nil.
local function blockedKind(name)
    if IsSecret(name) or type(name) ~= "string" then
        return nil
    end
    if name:find("ItemInRange", 1, true) then
        return "item"
    elseif name:find("InteractDist", 1, true) then
        return "interact"
    elseif name:find("SpellInRange", 1, true) then
        return "spell"
    elseif name:find("UnitPos", 1, true) then
        return "position"
    end
end

-- ADDON_ACTION_BLOCKED / ADDON_ACTION_FORBIDDEN that name the probe: in the trial per kind of question, outside it only
-- the questions P20 asked last (P19 counts its own). Another addon's name is never kept.
local function onAction(short, isTainted, fnName)
    if IsSecret(isTainted) or isTainted ~= ADDON_NAME then
        return
    end
    local kind = blockedKind(fnName)
    local t = now() or 0
    local text
    if lastAsk and t - lastAsk.at <= BLAME then
        local named = not IsSecret(fnName) and type(fnName) == "string" and fnName ~= "" and fnName ~= "UNKNOWN()"
        text = (kind or not named) and (short .. " " .. (kind or lastAsk.kind)) or (short .. " another function")
        bumpCapped(sub(lastAsk.trial, "blocks"), text, MAX_KEYS)
    elseif kind == "position" or (kind and Probe.rangeAsk == "P20") then
        text = short .. " " .. kind
        bumpCapped(sub(current(), "blocks"), text, MAX_KEYS)
    else
        return
    end
    Probe:Log("P20", string.format("t=%.1f %s (%s)", elapsed("P20"), text, trial and "trial" or "no trial"))
end
Probe:On("ADDON_ACTION_BLOCKED", function(isTainted, fnName)
    onAction("blocked", isTainted, fnName)
end)
Probe:On("ADDON_ACTION_FORBIDDEN", function(isTainted, fnName)
    onAction("forbidden", isTainted, fnName)
end)

----------------------------------------------------------------------------------------------------------------------
-- The helps for the owner's notes: what the game says now, in chat only (nothing of it is saved)
----------------------------------------------------------------------------------------------------------------------

local function endFollow(reason)
    if follow then
        local what = follow.what
        follow = nil
        Probe.Cancel("P20-follow")
        out("P20 " .. what .. " ended (" .. reason .. ")")
    end
end

--- The group member the player targets, as a party or raid token: nothing is asked about the target itself.
local function targetedMember()
    for _, unit in ipairs((members())) do
        if answer(Call(rawget(_G, "UnitIsUnit"), "target", unit)) == "true" then
            return unit
        end
    end
end

--- "in range of 30 yd, not of 25 yd": the shortest question that says yes and the longest one that says no.
local function rangesText(unit)
    local yes, no
    local function take(range, a)
        if a == "true" and (not yes or range < yes) then
            yes = range
        elseif a == "false" and (not no or range > no) then
            no = range
        end
    end
    for _, q in ipairs(spells) do
        if q.min <= 0 then
            take(q.range, askSpell(q.id, unit))
        end
    end
    for _, row in ipairs(ITEMS) do
        for _, id in ipairs(row.ids) do
            take(row.range, askGuarded("item", id, unit))
        end
    end
    if not yes and not no then
        return "no readable answer"
    end
    return (yes and string.format("in range of %g yd", yes) or "in range of none") ..
        (no and string.format(", not of %g yd", no) or "")
end

local function followStep()
    local t = now()
    if not follow or not t or t >= follow.ends then
        return endFollow("2 minutes")
    end
    local text
    if follow.what == "behind" then
        local seen, behind, unread = countBehind()
        text = string.format("%d of %d enemy plates behind the camera%s (option %s)", behind, seen,
            unread > 0 and (", " .. unread .. " without an answer") or "", offscreen())
    else
        if not calm() then
            return endFollow("combat")
        end
        local unit = targetedMember()
        text = unit and ("your target: " .. rangesText(unit)) or "target a member of your group"
    end
    if follow.last ~= text then
        follow.last = text
        out("P20 " .. text)
    end
end

local function startFollow(what)
    if what == "target" then
        if not calm() then
            out("P20: out of combat only")
            return
        end
        refreshSpells()
        readItems()
        requestItems()
    end
    follow = { what = what, ends = (now() or 0) + FOLLOW_SECONDS }
    if not Probe.Every("P20-follow", FOLLOW_STEP, followStep) then
        follow = nil
        out("P20: no timer")
        return
    end
    if what == "behind" then
        out("P20 behind, 2 minutes: turn the camera so that a mob goes behind it and back; when you are sure, " ..
            "/atwp note P20 behind ok (or wrong)")
    else
        out("P20 target, 2 minutes: target a member of your group and walk away and back; when you are sure, " ..
            "/atwp note P20 group ok (or wrong)")
    end
end

-- note: begin
-- /atwp note P20 behind ok|wrong, group ok|wrong, popup seen|none: what the owner saw. The last word counts, but a
-- popup once seen stays seen. This section asks the game nothing (tools/check_probe.py).
local function onNote(id, text)
    if id ~= "P20" or IsSecret(text) or type(text) ~= "string" then
        return
    end
    local owner = sub(store("p20"), "owner")
    local what, word = text:lower():match("^%s*(%a+)%s+(%a+)")
    if (what == "behind" or what == "group") and (word == "ok" or word == "wrong") then
        owner[what] = word
    elseif what == "popup" and (word == "seen" or word == "none") then
        owner.popup = owner.popup == "seen" and "seen" or word
        if totals().trials == 0 then
            out("P20: the popup note is about the trial, which has not run yet (/atwp run P20 combat in a fight)")
        end
    else
        if what == "behind" or what == "group" or what == "popup" then
            out("P20: usage: /atwp note P20 behind ok|wrong, group ok|wrong, popup seen|none")
        end
        return
    end
    bump(sub(owner, "notes"), what .. " " .. word)
end
-- note: end
table.insert(Probe.noteHooks, onNote)

----------------------------------------------------------------------------------------------------------------------
-- Events, the watch and `/atwp run P20 [combat|frames|behind|target]`
----------------------------------------------------------------------------------------------------------------------

local function newContext()
    ctxCache.at = nil
end

Probe:On("NAME_PLATE_UNIT_ADDED", function(unit)
    if isPlateToken(unit) then
        plates[unit] = {}
        startTicks()
    end
end)
Probe:On("NAME_PLATE_UNIT_REMOVED", function(unit)
    if isPlateToken(unit) then
        plates[unit] = nil
    end
end)
for _, event in ipairs({ "SPELLS_CHANGED", "PLAYER_TALENT_UPDATE" }) do
    Probe:On(event, function()
        bookDirty = true
    end)
end
for _, event in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED" }) do
    Probe:On(event, newContext)
end
Probe:On("GROUP_ROSTER_UPDATE", function()
    newContext()
    startTicks()
end)
Probe:On("PLAYER_ENTERING_WORLD", function()
    endTrial("loading screen")
    endFollow("loading screen")
    newContext()
    bookDirty = true
    plates = {}
    scanPlates()
    startTicks()
end)

-- `/atwp watch on|off` also starts the P20 ticker (Checks_ThreatAPI.lua owns the command and the saved switch).
local plainWatch = Probe.commands.watch
if plainWatch then
    Probe.commands.watch = function(arg, rest)
        plainWatch(arg, rest)
        startTicks()
    end
end

Probe:Register("P20", "Plates behind the camera, ranges and positions of the group, group frames", function(_, rest)
    elapsed("P20")
    local what = rest:lower()
    store("p20").secrets = answer(Call(API("C_Secrets", "HasSecretRestrictions")))
    if what == "combat" then
        startTrial()
        return judge()
    elseif what == "frames" then
        newContext()
        readFrames()
        return judge()
    elseif what == "behind" or what == "target" then
        startFollow(what)
        return judge()
    end
    newContext()
    scanPlates()
    local quiet = Probe.rangeTrial ~= nil
    local read = quiet and 0 or readPlates("run")
    local asked = quiet and 0 or readGroup("run")
    startTicks()
    local _, key, place = current()
    out(string.format("P20 now [%s], %s: %d enemy plates and %d group members read%s; helpful spell ranges %s%s",
        key, place, read, asked, calm() and "" or " (in combat only the spells are asked)",
        tostring((store("p20").book or {}).questions or "not read"),
        watching() and "" or "; /atwp watch on for readings as you play"))
    return judge()
end)

----------------------------------------------------------------------------------------------------------------------
-- Export and reset
----------------------------------------------------------------------------------------------------------------------

local function nested(t)
    local parts = {}
    for _, k in ipairs(sortedKeys(t)) do
        if type(t[k]) == "table" then
            parts[#parts + 1] = k .. ": " .. countsText(t[k])
        end
    end
    return #parts > 0 and table.concat(parts, "; ") or "-"
end

table.insert(Probe.exportHooks, function()
    local s = store("p20")
    local items, book, owner = s.items or {}, s.book or {}, s.owner or {}
    local lines = { "-- P20 items asked about the group (exists, data at first and now, request, answers out of combat)" }
    for _, row in ipairs(ITEMS) do
        for _, id in ipairs(row.ids) do
            local e = items[id]
            lines[#lines + 1] = string.format("%d yd friend item %d: %s", row.range, id, e and string.format(
                "exists %s, data %s then %s, request %s; %s", tostring(e.exists), tostring(e.cachedFirst),
                tostring(e.cached), e.request or "not needed", countsText(e.answers)) or "not read")
        end
    end
    lines[#lines + 1] = string.format("P20 spell book: helpful %s, with a range %s; asked: %s", tostring(book.helpful),
        tostring(book.ranged), tostring(book.questions or "not read"))
    lines[#lines + 1] = "-- P20 per context (kinds of answer; nil is no answer, never out of range)"
    for _, key in ipairs(sortedKeys(s.stats)) do
        local st = s.stats[key]
        local b, g = st.behind, st.group
        if b then
            lines[#lines + 1] = string.format("%s behind: %d plate readings; %s", key, b.reads or 0, nested(b))
        end
        if g then
            lines[#lines + 1] = string.format("%s group: %d member readings, %d without items and interactions " ..
                "(combat), offline at most %d; %s", key, g.reads or 0, g.refused or 0, g.offline or 0, nested(g))
            lines[#lines + 1] = string.format("%s group by range of the question: %s", key, countsText(st.pairs))
        end
        for _, place in ipairs(sortedKeys(st.position or {})) do
            lines[#lines + 1] = string.format("%s position answers, %s: %s", key, place, nested(st.position[place]))
        end
        if st.trial then
            lines[#lines + 1] = string.format("%s group trial: %d runs; asked %s; answers %s; blocks %s", key,
                st.trial.runs or 0, countsText(st.trial.asked), countsText(st.trial.answers),
                countsText(st.trial.blocks))
        end
        if st.blocks then
            lines[#lines + 1] = key .. " blocks outside the trial: " .. countsText(st.blocks)
        end
    end
    for _, key in ipairs(sortedKeys(s.frames or {})) do
        lines[#lines + 1] = key .. " group frames: " .. nested(s.frames[key])
    end
    lines[#lines + 1] = string.format("P20 owner: behind %s; group %s; popup %s (%s)", owner.behind or "not noted",
        owner.group or "not noted", owner.popup or "not noted", countsText(owner.notes))
    return lines
end)

table.insert(Probe.resetHooks, function()
    if trial then
        Probe.rangeTrial = nil
    end
    trial, follow, lastAsk, groupAt = nil, nil, nil, nil
    Probe.Cancel("P20-trial")
    Probe.Cancel("P20-follow")
    Probe.DB().p20 = nil
    lastLine, budget, itemState, requested, turn = {}, { second = nil, used = 0 }, {}, {}, 0
    for _, p in pairs(plates) do
        p.at = nil
    end
    bookDirty = true
    newContext()
end)
