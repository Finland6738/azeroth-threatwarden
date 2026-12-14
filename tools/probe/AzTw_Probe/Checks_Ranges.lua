-- AzTw Probe, check P19 (step M21.2): the game's range questions on the enemy nameplates, for the distance bands of
-- M21. Development only, never distributed.
-- Spec: docs/specs/SPEC-08-quality-probe-release.md, section 1 (rules PRB-01 to PRB-06, P19) and
-- docs/specs/SPEC-11-vigilwarden.md, sections 2 (the questions, the table of 2.3, combat in 2.5) and 9 (GH-02).
-- Every API and event used here was checked against the Forever dump (build 70170) on 2026-12-12:
-- C_Spell.IsSpellInRange (spellIdentifier, targetUnit; inRange nilable), C_Item.IsItemInRange (itemInfo, targetToken;
-- result nilable; the global of the same name is not in the dump and is not used), C_Item.DoesItemExistByID,
-- C_Item.IsItemDataCachedByID, C_Item.RequestLoadItemDataByID (itemInfo), CheckInteractDistance (a unit token,
-- distIndex; result), C_Spell.GetSpellInfo (SpellInfo: minRange, maxRange), C_Spell.IsSpellHarmful,
-- C_SpellBook.GetNumSpellBookSkillLines, GetSpellBookSkillLineInfo (itemIndexOffset, numSpellBookItems) and
-- GetSpellBookItemType (slot, bank; itemType, actionID, spellID nilable), C_SpellBook.IsSpellKnown,
-- UnitRace (second result), UnitReaction (unit, target; nilable), UnitCanAttack, UnitIsPlayer, UnitPlayerControlled,
-- UnitAffectingCombat, UnitIsGhost, UnitExists, InCombatLockdown; events NAME_PLATE_UNIT_ADDED and _REMOVED
-- (unitToken), SPELLS_CHANGED, PLAYER_TALENT_UPDATE, PLAYER_ENTERING_WORLD, PLAYER_REGEN_DISABLED and _ENABLED,
-- PLAYER_DEAD, PLAYER_ALIVE, PLAYER_UNGHOST, PLAYER_TARGET_CHANGED, GROUP_ROSTER_UPDATE, ADDON_ACTION_BLOCKED and
-- ADDON_ACTION_FORBIDDEN (isTainted, function).
-- Enum.SpellBookSpellBank and Enum.SpellBookItemType are not in the dump: looked up at run time (PRB-05).
--
--   P19  Read only, in four parts (SPEC-08 P19):
--        ranges    while `/atwp watch on` (each plate at most once a second, 8 plates a second in all) and at
--                  `/atwp run P19`, on every nameplate that is not friendly: the character's harmful spells with a
--                  maximum range (one per range), every item of SPEC-11 2.3 and the interaction indices 3 and 4. Only
--                  the KIND of each answer is kept: true, false, nil (no answer, never "out of range"), secret,
--                  error, missing; the answers of an item are counted apart when the client has its data and when it
--                  has not. Per context and per kind of unit (hostile, neutral, player, unknown) the pairs (range of
--                  the question, kind of the answer). In combat only the spell questions are asked.
--        combat    `/atwp run P19 combat`, typed during a fight: for 10 s one spell, one item and one interaction
--                  question per plate, then it stops by itself. The only place where item and interaction questions are
--                  asked in combat. ADDON_ACTION_BLOCKED and _FORBIDDEN that name the probe are counted per kind of
--                  question and kind of unit. The owner writes `/atwp note P19 popup seen` (or `none`).
--        interact  `/atwp run P19 interact`: for 2 minutes, out of combat, the two interaction answers on the owner's
--                  target, with a chat line at every change; the owner, walking up to the mob, writes
--                  `/atwp note P19 interact <3|4> <yards>`. The race of the character (its English file name).
--        ghost     while UnitIsGhost("player") is true the readings go to a context of their own, with the answers of
--                  UnitCanAttack and UnitReaction on every plate and whether any plate is seen.
--
-- Never here: a position, a distance, a speed, a cast, the use of an item, a target, a write (tools/check_probe.py
-- fails if this file names such a function). The game never gives a distance to these questions, and none is computed
-- from them: the only yards saved are those the owner types in a note. The log names the kinds of answer of a plate,
-- never which range gave which. No name and no GUID is read (PRB-03): units are their tokens.
-- The item identifiers and their ranges are facts taken from LibRangeCheck-3.0 (minor version 39), MIT License,
-- Copyright (c) 2023 The WoWUIDev Community; no code of it is copied (docs/third-party.md).

local ADDON_NAME, Probe = ...

local IsSecret, Describe, Call, API = Probe.IsSecret, Probe.Describe, Probe.Call, Probe.API
local out = Probe.Print
local H = Probe.helpers
local now, store, stamp, contextKey, elapsed, inCombat = H.now, H.store, H.stamp, H.contextKey, H.elapsed, H.inCombat
local bump, sortedKeys, countsText, bumpCapped, sub = H.bump, H.sortedKeys, H.countsText, H.bumpCapped, H.sub

local PLATES = 40            -- nameplate1-40
local GAP = 0.9              -- seconds between two readings of one plate (the ticker runs once a second)
local BUDGET = 8             -- plates read per second, in all
local LOG_LINES = 80         -- lines per context in the P19 log
local MAX_KEYS = 12          -- keys of a capped table
local MAX_PAIRS = 160        -- "<question> <range> <answer>" keys per kind of unit
local MAX_SPELLS = 12        -- spell questions (one per range)
local MAX_SLOTS = 600        -- slots of the spell book read
local MAX_BOOK = 80          -- spells whose range is remembered, to see whether talents change it
local HOSTILE, NEUTRAL = 3, 4 -- UnitReaction: up to 3 hostile, 4 neutral, above friendly (SPEC-07 9.4)
local TRIAL_SECONDS = 10     -- the combat trial (SPEC-08 P19)
local TRIAL_STEP = 0.2       -- seconds between two questions of the trial, so that a block has one cause
local BLAME = 1              -- a block this long after a question of the trial is blamed on it
local FOLLOW_SECONDS = 120   -- the interact part
local FOLLOW_STEP = 0.25
local INTERACT = { 3, 4 }    -- duel, follow (SPEC-11 2.3: the other indices have no source)
local REQUIRED = { "solo", "dungeon" }
local GROUPS = { "hostile", "neutral", "player", "unknown" }

-- SPEC-11 2.3: every item is asked, to know which ones exist and answer on Forever.
local ITEMS = {
    { range = 5, ids = { 8149, 15826, 17117 } },
    { range = 10, ids = { 17626, 17689, 9606 } },
    { range = 15, ids = { 4559 } },
    { range = 20, ids = { 10645, 4388, 1191 } },
    { range = 25, ids = { 13289 } },
    { range = 30, ids = { 835, 1434, 7734 } },
    { range = 35, ids = { 18904 } },
    { range = 40, ids = { 4945 } },
    { range = 45, ids = { 221316 } },
}

----------------------------------------------------------------------------------------------------------------------
-- Answers
----------------------------------------------------------------------------------------------------------------------

--- One answer as text: "true", "false", "nil", "secret", "missing", "error", or the kind of anything else ("number",
--- "string"...). Only "true" and "false" are answers to a range question (SPEC-11 RB-11).
local function answer(ok, v)
    if not ok then
        return v == "API missing" and "missing" or "error"
    end
    local kind, value = Describe(v)
    if kind == "boolean" then
        return value and "true" or "false"
    end
    return kind
end

--- A readable number, or nil.
local function plainNumber(ok, v)
    if ok and not IsSecret(v) and type(v) == "number" then
        return v
    end
end

--- Field `name` of a table returned by the game, as a readable number (nil otherwise).
local function numberField(t, name)
    if IsSecret(t) or type(t) ~= "table" then
        return nil
    end
    return plainNumber(pcall(function()
        return t[name]
    end))
end

local function isPlateToken(token)
    return not IsSecret(token) and type(token) == "string" and token:find("^nameplate%d+$") ~= nil
end

local function watching()
    return Probe.DB().watch == true
end

--- Out of combat for sure: both answers readable and both false (RB-05). Anything else counts as combat.
local function calm()
    return answer(Call(rawget(_G, "InCombatLockdown"))) == "false"
        and answer(Call(rawget(_G, "UnitAffectingCombat"), "player")) == "false"
end

local function isGhost()
    return answer(Call(rawget(_G, "UnitIsGhost"), "player")) == "true"
end

--- "friendly", "player" (of the other side, or a pet), "hostile", "neutral" or "unknown". UnitCanAttack does not
--- decide: a ghost may be unable to attack anybody (SPEC-11 GH-02).
local function unitGroup(unit)
    local reaction = plainNumber(Call(rawget(_G, "UnitReaction"), unit, "player"))
    if reaction and reaction > NEUTRAL then
        return "friendly"
    end
    if answer(Call(rawget(_G, "UnitIsPlayer"), unit)) == "true"
        or answer(Call(rawget(_G, "UnitPlayerControlled"), unit)) == "true" then
        return "player"
    end
    if not reaction then
        return "unknown"
    end
    return reaction <= HOSTILE and "hostile" or "neutral"
end

--- The character's race: the English file name (only letters kept), or the kind of the answer.
local function raceOf()
    local ok, _, file = Call(rawget(_G, "UnitRace"), "player")
    if ok and not IsSecret(file) and type(file) == "string" then
        local race = file:gsub("[^%a]", ""):sub(1, 16)
        return race ~= "" and race or "other"
    end
    return answer(ok, file)
end

----------------------------------------------------------------------------------------------------------------------
-- Context and saved counters
----------------------------------------------------------------------------------------------------------------------

local ctxCache = { at = nil }
local lastLine = {}        -- context key .. subject -> last log line (memory only)
local plates = {}          -- nameplate token -> { at = time of its last reading } (memory only)
local budget = { second = nil, used = 0 }
local ticking = false
local trial                -- the combat trial while it runs: { ends, asked, pool, item, index, count }
local lastAsk              -- the last question of the trial: { kind, group, at, trial }
local follow               -- the interact part while it runs: { ends, last }

local function stats(key, c, ghost)
    local s = store("p19")
    s.stats = s.stats or {}
    local st = s.stats[key]
    if not st then
        st = { code = c.code, combat = c.combat == "yes", ghost = ghost, reads = 0, refused = 0, logged = 0 }
        s.stats[key] = st
    end
    return st
end

--- The counters of this context (stamped in the P19 log when it changes, read at most once a second).
local function current()
    local t = now() or 0
    if not ctxCache.at or t - ctxCache.at >= 1 then
        local c, ghost = stamp("P19"), isGhost()
        ctxCache.c, ctxCache.ghost, ctxCache.at = c, ghost, t
        ctxCache.key = contextKey(c) .. (ghost and "+ghost" or "")
    end
    return stats(ctxCache.key, ctxCache.c, ctxCache.ghost), ctxCache.key
end

local function logLine(st, key, subject, text)
    local lineKey = key .. " " .. subject
    if lastLine[lineKey] ~= text and st.logged < LOG_LINES then
        lastLine[lineKey] = text
        st.logged = st.logged + 1
        Probe:Log("P19", string.format("t=%.1f [%s] %s: %s", elapsed("P19"), key, subject, text))
    end
end

----------------------------------------------------------------------------------------------------------------------
-- The questions
----------------------------------------------------------------------------------------------------------------------

local function askSpell(id, unit)
    Probe.rangeAsk = "P19" -- P20 asks the same functions: a block outside a trial belongs to the last one who asked
    return answer(Call(API("C_Spell", "IsSpellInRange"), id, unit))
end

--- One question of the trial may be asked: the trial runs, its time is not over, and this plate has not had a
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
--- The only function that asks an item or an interaction question (SPEC-08 P19, tools/check_probe.py): never in
--- combat, except one question per plate and kind for the combat trial the owner started.
local function askGuarded(kind, id, unit, inTrial)
    if not calm() and not (inTrial and trialMay(unit, kind)) then
        return "combat"
    end
    Probe.rangeAsk = "P19"
    if kind == "item" then
        return answer(Call(API("C_Item", "IsItemInRange"), id, unit))
    end
    return answer(Call(rawget(_G, "CheckInteractDistance"), unit, id))
end
-- asks: end

local itemState = {}       -- item id -> { exists, cached } now (memory only)
local requested = {}       -- item id -> true: its data were asked for in this session

--- Whether each item exists and whether the client has its data now.
local function readItems()
    local items = sub(store("p19"), "items")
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

--- Asks the client, once per session and item, for the data it does not have: the request a chat link makes (RB-10).
--- Out of combat, and after the reading, so that the answers without data are seen too.
local function requestItems()
    if not calm() then
        return
    end
    local items = sub(store("p19"), "items")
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

--- The slots of the spell book read with one bank: calls fn(itemType, spellID) for each slot, returns how many
--- answered with a spell.
local function eachSlot(bank, fn)
    local found, slots = 0, 0
    local lines = plainNumber(Call(API("C_SpellBook", "GetNumSpellBookSkillLines"))) or 0
    for line = 1, math.min(lines, 20) do
        local ok, info = Call(API("C_SpellBook", "GetSpellBookSkillLineInfo"), line)
        local offset = ok and numberField(info, "itemIndexOffset")
        local count = ok and numberField(info, "numSpellBookItems")
        for slot = (offset or 0) + 1, (offset or 0) + (offset and count or 0) do
            slots = slots + 1
            if slots > MAX_SLOTS then
                return found, lines
            end
            local okT, itemType, _, spellID = Call(API("C_SpellBook", "GetSpellBookItemType"), slot, bank)
            local id = plainNumber(okT, spellID)
            if id then
                found = found + 1
            end
            if fn then
                fn(okT and (plainNumber(true, itemType) or answer(true, itemType)) or answer(okT, itemType), id)
            end
        end
    end
    return found, lines
end

--- Builds the spell questions from the character's book, as SPEC-11 2.2: harmful, with a maximum range, the first per
--- range, one with a minimum range only when no other has that maximum. Notes the bank that answers, the types of the
--- slots, and whether the range of a spell changed since the last time (talents).
local function buildSpells()
    bookDirty = false
    local s = store("p19")
    local book, known = sub(s, "book"), sub(s, "spells")
    book.builds = (book.builds or 0) + 1
    local banks, types = API("Enum", "SpellBookSpellBank"), API("Enum", "SpellBookItemType")
    local playerBank = numberField(banks, "Player")
    local spellType = numberField(types, "Spell")
    local bank = 0
    book.bankZero, book.lines = eachSlot(0)
    book.bankEnum = playerBank and tostring(playerBank) or "absent"
    if book.bankZero == 0 and playerBank and playerBank ~= 0 then
        bank = playerBank
    end
    book.bank = bank
    book.types, book.spellType, book.harmful, book.ranged = {}, spellType and tostring(spellType) or "absent", 0, 0
    local byRange = {}
    eachSlot(bank, function(itemType, id)
        bumpCapped(book.types, "type " .. tostring(itemType), MAX_KEYS)
        -- A slot of another type (a spell not learned yet, a flyout) is no question.
        if not id or (spellType and itemType ~= spellType)
            or answer(Call(API("C_Spell", "IsSpellHarmful"), id)) ~= "true" then
            return
        end
        book.harmful = book.harmful + 1
        local ok, info = Call(API("C_Spell", "GetSpellInfo"), id)
        local max, min = ok and numberField(info, "maxRange"), ok and numberField(info, "minRange") or 0
        if not max or max <= 0 then
            return
        end
        book.ranged = book.ranged + 1
        local e = known[id]
        if not e and #sortedKeys(known) < MAX_BOOK then
            e = { max = max, min = min }
            known[id] = e
        end
        if e and (e.max ~= max or e.min ~= min) then
            e.changes = (e.changes or 0) + 1
            Probe:Log("P19", string.format("spell %d: range %g-%g, was %g-%g", id, min, max, e.min, e.max))
            e.max, e.min = max, min
        end
        -- A spell the character knows first, then one without a minimum range; on a tie the first of the book.
        local worth = (answer(Call(API("C_SpellBook", "IsSpellKnown"), id)) == "true" and 2 or 0) +
            (min <= 0 and 1 or 0)
        local old = byRange[max]
        if not old or worth > old.worth then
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

----------------------------------------------------------------------------------------------------------------------
-- Part ranges (and ghost)
----------------------------------------------------------------------------------------------------------------------

--- One plate reading may be spent now (at most BUDGET a second, in all).
local function spend()
    local second = math.floor(now() or 0)
    if budget.second ~= second then
        budget.second, budget.used = second, 0
    end
    if budget.used >= BUDGET then
        return false
    end
    budget.used = budget.used + 1
    return true
end

local function kindsText(kinds, name)
    local list = sortedKeys(kinds[name])
    return #list > 0 and (name .. " " .. table.concat(list, "/")) or nil
end

--- Asks every question about one plate and counts the kinds of the answers.
local function readPlate(unit, group, trigger)
    local st, key = current()
    local g = sub(sub(st, "groups"), group)
    local pairsOf = sub(sub(st, "pairs"), group)
    st.reads, g.reads = st.reads + 1, (g.reads or 0) + 1
    local mob = answer(Call(rawget(_G, "UnitAffectingCombat"), unit))
    bump(sub(st, "mob"), mob)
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
        local items = sub(store("p19"), "items")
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
        st.refused = st.refused + 1
    end
    -- Only which kinds of answer came, never which range gave which: no line says how near a mob was.
    local parts = {}
    for _, name in ipairs({ "spell", "item", "interact" }) do
        parts[#parts + 1] = kindsText(kinds, name)
    end
    logLine(st, key, unit, string.format("%s: %s, mob in combat %s; %s", trigger, group, mob,
        #parts > 0 and table.concat(parts, "; ") or "nothing asked"))
end

--- Reads one plate when it is there, due and not friendly. Returns true when its questions were asked.
local function maybeRead(unit, trigger)
    local p, t = plates[unit], now() or 0
    if not p or (p.at and t - p.at < GAP) then
        return false
    end
    if answer(Call(rawget(_G, "UnitExists"), unit)) ~= "true" then
        plates[unit] = nil
        return false
    end
    local group = unitGroup(unit)
    local st = current()
    if group ~= "friendly" and not spend() then
        return false
    end
    p.at = t
    if st.ghost then
        -- Every plate, friendly ones too: what a ghost is told about them is the question (GH-02).
        bump(sub(st, "ghostAttack"), (answer(Call(rawget(_G, "UnitCanAttack"), "player", unit))))
        local ok, reaction = Call(rawget(_G, "UnitReaction"), unit, "player")
        bumpCapped(sub(st, "ghostReaction"), tostring(plainNumber(ok, reaction) or answer(ok, reaction)), MAX_KEYS)
    end
    if group == "friendly" then
        return false
    end
    readPlate(unit, group, trigger)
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
    local st = current()
    if st.ghost then
        bump(sub(st, "ghostPlates"), next(plates) and "plates seen" or "no plate")
    end
    local list = sortedKeys(plates)
    if #list == 0 then
        return 0
    end
    local at = {}
    for _, unit in ipairs(list) do
        at[unit] = plates[unit].at or -1
    end
    table.sort(list, function(a, b)
        if at[a] ~= at[b] then
            return at[a] < at[b]
        end
        return a < b
    end)
    refreshSpells()
    if calm() then
        readItems()
    end
    local read = 0
    for _, unit in ipairs(list) do
        if maybeRead(unit, trigger) then
            read = read + 1
        end
    end
    requestItems()
    return read
end

local function tick()
    if not watching() then
        Probe.Cancel("P19")
        ticking = false
        return
    end
    if not Probe.rangeTrial then -- while a trial runs (P20's too) only its own questions are asked: one cause a block
        readPlates("tick")
    end
end

local function startTicks()
    if not ticking and watching() then
        ticking = Probe.Every("P19", 1, tick) and true or false
    end
end

----------------------------------------------------------------------------------------------------------------------
-- The verdict (SPEC-08 P19)
----------------------------------------------------------------------------------------------------------------------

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

--- The answers on hostile plates out of combat, not as a ghost: per context code and in all. Plus the trials, the
--- blocks outside them and the ghost readings.
local function totals()
    local all = { codes = {}, spell = {}, item = {}, itemNoData = {}, interact = {}, answers = 0, secret = 0,
        readable = 0, asked = {}, trialAnswers = {}, trialBlocks = {}, trials = 0, blocks = {}, ghostReads = 0,
        ghostAttack = {}, ghostReaction = {}, unknown = 0 }
    for _, st in pairs(store("p19").stats or {}) do
        local groups = st.groups or {}
        add(all.blocks, st.blocks)
        if st.trial then
            all.trials = all.trials + (st.trial.runs or 0)
            add(all.asked, st.trial.asked)
            add(all.trialAnswers, st.trial.answers)
            add(all.trialBlocks, st.trial.blocks)
        end
        if st.ghost then
            all.ghostReads = all.ghostReads + (st.reads or 0)
            add(all.ghostAttack, st.ghostAttack)
            add(all.ghostReaction, st.ghostReaction)
        elseif not st.combat then
            all.unknown = all.unknown + ((groups.unknown or {}).reads or 0)
            local g = groups.hostile
            if g then
                local code = all.codes[st.code] or { reads = 0, spell = 0, item = 0, interact = 0 }
                all.codes[st.code] = code
                code.reads = code.reads + (g.reads or 0)
                add(all.spell, g.spell)
                add(all.item, g["item data"])
                add(all.itemNoData, g["item no data"])
                add(all.itemNoData, g["item data unknown"])
                add(all.interact, g.interact)
                for kind, short in pairs({ spell = "spell", ["item data"] = "item", ["item no data"] = "item",
                    ["item data unknown"] = "item", interact = "interact" }) do
                    local n = count(g[kind], "true", "false")
                    code[short] = code[short] + n
                    all.readable = all.readable + n
                    for a, times in pairs(g[kind] or {}) do
                        if a ~= "missing" then
                            all.answers = all.answers + times
                        end
                    end
                    all.secret = all.secret + count(g[kind], "secret")
                end
            end
        end
    end
    return all
end

local function sum(t)
    local n = 0
    for _, v in pairs(t or {}) do
        n = n + v
    end
    return n
end

--- Which items of the table exist and which ones answered at least once, for the details and the export.
local function itemsText()
    local items = store("p19").items or {}
    local total, existing, absent, answered = 0, 0, {}, 0
    for _, row in ipairs(ITEMS) do
        for _, id in ipairs(row.ids) do
            total = total + 1
            local e = items[id] or {}
            if e.exists == "true" then
                existing = existing + 1
            elseif e.exists == "false" then
                absent[#absent + 1] = tostring(id)
            end
            if count(e.answers, "data true", "data false", "no data true", "no data false", "data unknown true",
                "data unknown false") > 0 then
                answered = answered + 1
            end
        end
    end
    return string.format("%d of %d exist%s, %d answered", existing, total,
        #absent > 0 and (" (not existing: " .. table.concat(absent, ", ") .. ")") or "", answered)
end

local function judge()
    local s = store("p19")
    local all, owner, book = totals(), s.owner or {}, s.book or {}
    local codes = {}
    for _, code in ipairs(sortedKeys(all.codes)) do
        local c = all.codes[code]
        codes[#codes + 1] = string.format("%s %d plates (readable: spell %d, item %d, interact %d)", code, c.reads,
            c.spell, c.item, c.interact)
    end
    local details = string.format("hostile plates out of combat: %s; spells %s; items with data %s; items without " ..
        "data %s; interactions %s; items: %s; spell ranges asked: %s; race %s; trial: %s, asked %s, blocks %s, " ..
        "popup %s; blocks outside the trial %s; ghost: %d plates, UnitCanAttack %s, UnitReaction %s",
        #codes > 0 and table.concat(codes, ", ") or "none", countsText(all.spell), countsText(all.item),
        countsText(all.itemNoData), countsText(all.interact), itemsText(), tostring(book.questions or "not read"),
        tostring(s.race or "not read"), all.trials > 0 and (all.trials .. " runs") or "not run",
        countsText(all.asked), countsText(all.trialBlocks), owner.popup or "not noted", countsText(all.blocks),
        all.ghostReads, countsText(all.ghostAttack), countsText(all.ghostReaction))
    if all.unknown > 0 then
        details = details .. "; plates whose reaction was not readable " .. all.unknown
    end
    local todo = {}
    for _, code in ipairs(REQUIRED) do
        if not all.codes[code] then
            todo[#todo + 1] = "a hostile plate out of combat in " .. code
        end
    end
    if #todo > 0 then
        return "todo", "still needed: " .. table.concat(todo, "; ") .. ". " .. details
    end
    if all.readable == 0 then
        return "not supported", "no range question ever answered true or false on a hostile plate out of combat. " ..
            details
    end
    local dungeon, partial = all.codes.dungeon, {}
    if dungeon.spell + dungeon.item + dungeon.interact == 0 then
        partial[#partial + 1] = "readable only outside a dungeon"
    else
        if dungeon.item == 0 then
            partial[#partial + 1] = "items never answer in a dungeon"
        end
        if dungeon.spell == 0 then
            partial[#partial + 1] = sum(all.spell) > 0 and "spells never answer in a dungeon" or
                "no spell was asked (the character has no harmful spell with a range: play P19 with one that has)"
        end
    end
    if all.answers > 0 and all.secret * 3 >= all.answers then
        partial[#partial + 1] = string.format("%d of %d answers secret", all.secret, all.answers)
    end
    if next(all.blocks) then
        partial[#partial + 1] = "a range question was blocked outside the trial"
    end
    if #partial > 0 then
        return "partial", table.concat(partial, "; ") .. ". " .. details
    end
    return "supported", "spells and items answer on hostile plates out of combat, in a dungeon too. " .. details
end

----------------------------------------------------------------------------------------------------------------------
-- Part combat: the opt-in trial
----------------------------------------------------------------------------------------------------------------------

-- combat: begin
-- Item and interaction questions in combat are asked here only, for TRIAL_SECONDS after `/atwp run P19 combat`.

local function endTrial(reason)
    if not trial then
        return
    end
    local done, st = trial, trial.st
    trial, Probe.rangeTrial = nil, nil
    Probe.Cancel("P19-trial")
    local t = sub(st, "trial")
    Probe:Log("P19", string.format("trial ended (%s): %d questions; asked %s; blocks %s", reason, done.count,
        countsText(t.asked), countsText(t.blocks)))
    out(string.format("P19 trial ended (%s): %d questions; blocks in this context %s. Did a window about a blocked " ..
        "action appear? /atwp note P19 popup seen (or none)", reason, done.count, countsText(t.blocks)))
    Probe:Record("P19", judge())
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

--- One question: the next kind of the next hostile or neutral plate that has not had it yet.
local function trialStep()
    local t = now()
    if not trial or not t or t >= trial.ends then
        return endTrial("10 s")
    end
    if calm() then
        return endTrial("the fight ended")
    end
    scanPlates()
    for _, unit in ipairs(sortedKeys(plates)) do
        local group = answer(Call(rawget(_G, "UnitExists"), unit)) == "true" and unitGroup(unit)
        if group == "hostile" or group == "neutral" then
            for _, kind in ipairs({ "spell", "item", "interact" }) do
                if not trial.asked[unit .. " " .. kind] and (kind ~= "spell" or #spells > 0) then
                    local result = sub(trial.st, "trial")
                    lastAsk = { kind = kind, group = group, at = t, trial = result }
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
                    bump(sub(result, "asked"), kind .. " " .. group)
                    bump(sub(result, "answers"), kind .. " " .. group .. " " .. a)
                    Probe:Log("P19", string.format("t=%.1f trial %s: %s %s -> %s", elapsed("P19"), unit, kind, group,
                        a))
                    return
                end
            end
        end
    end
end

local function startTrial()
    if Probe.rangeTrial then
        out("P19: a trial is already running")
        return
    end
    if not inCombat() then
        out("P19: the trial works only in a fight: pull a mob, then type /atwp run P19 combat (a macro helps)")
        return
    end
    refreshSpells()
    readItems()
    local st = current()
    local result = sub(st, "trial")
    result.runs = (result.runs or 0) + 1
    trial = { ends = (now() or 0) + TRIAL_SECONDS, asked = {}, pool = trialItems(), item = 0, index = 0, count = 0,
        st = st }
    if not Probe.Every("P19-trial", TRIAL_STEP, trialStep) then
        trial = nil
        out("P19: no timer, the trial cannot run")
        return
    end
    Probe.rangeTrial = "P19"
    out("P19 trial: one spell, item and interaction question per enemy plate for 10 s. If the game opens a window " ..
        "that offers to disable the probe, choose Ignore")
end
-- combat: end

--- The kind of question a blocked function belongs to, from its name ("item", "interact", "spell"), or nil.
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
    end
end

-- ADDON_ACTION_BLOCKED / ADDON_ACTION_FORBIDDEN that name the probe: in the trial per kind of question and of unit,
-- outside it only the range questions. Another addon's name is never kept.
local function onAction(short, isTainted, fnName)
    if IsSecret(isTainted) or isTainted ~= ADDON_NAME then
        return
    end
    local kind = blockedKind(fnName)
    local t = now() or 0
    local text
    if lastAsk and t - lastAsk.at <= BLAME then
        local named = not IsSecret(fnName) and type(fnName) == "string" and fnName ~= "" and fnName ~= "UNKNOWN()"
        text = (kind or not named) and string.format("%s %s %s", short, kind or lastAsk.kind, lastAsk.group) or
            (short .. " another function")
        bumpCapped(sub(lastAsk.trial, "blocks"), text, MAX_KEYS)
    elseif kind and Probe.rangeAsk ~= "P20" then
        text = short .. " " .. kind
        bumpCapped(sub(current(), "blocks"), text, MAX_KEYS)
    else
        return -- another check of the probe: P7, P11, P14 and P20 count those
    end
    Probe:Log("P19", string.format("t=%.1f %s (%s)", elapsed("P19"), text, trial and "trial" or "no trial"))
end
Probe:On("ADDON_ACTION_BLOCKED", function(isTainted, fnName)
    onAction("blocked", isTainted, fnName)
end)
Probe:On("ADDON_ACTION_FORBIDDEN", function(isTainted, fnName)
    onAction("forbidden", isTainted, fnName)
end)

----------------------------------------------------------------------------------------------------------------------
-- Part interact: the two interaction answers on the owner's target
----------------------------------------------------------------------------------------------------------------------

local function endFollow(reason)
    if follow then
        follow = nil
        Probe.Cancel("P19-interact")
        out("P19 interact ended (" .. reason .. ")")
    end
end

local function followStep()
    local t = now()
    if not follow or not t or t >= follow.ends then
        return endFollow("2 minutes")
    end
    if not calm() then
        return endFollow("combat")
    end
    if answer(Call(rawget(_G, "UnitExists"), "target")) ~= "true" or unitGroup("target") == "friendly" then
        follow.last = {}
        return
    end
    local st, key = current()
    for _, index in ipairs(INTERACT) do
        local a = askGuarded("interact", index, "target")
        bump(sub(st, "interact"), "index " .. index .. " " .. a)
        local before = follow.last[index]
        follow.last[index] = a
        if before ~= a then
            local text = "index " .. index .. " " .. (before and (before .. " -> " .. a) or a)
            logLine(st, key, "target", text)
            out("P19 " .. text .. (before and ("; write what you see: /atwp note P19 interact " .. index ..
                " <yd>") or ""))
        end
    end
end

local function startFollow()
    if not calm() then
        out("P19: out of combat only")
        return
    end
    local race = raceOf()
    store("p19").race = race
    follow = { ends = (now() or 0) + FOLLOW_SECONDS, last = {} }
    if not Probe.Every("P19-interact", FOLLOW_STEP, followStep) then
        follow = nil
        out("P19: no timer")
        return
    end
    out("P19 interact (race " .. race .. "), 2 minutes: target a neutral mob from far away and walk (do not run) " ..
        "towards it; a line here says when an answer changes")
end
Probe:On("PLAYER_TARGET_CHANGED", function()
    if follow then
        follow.last = {}
    end
end)

-- note: begin
-- /atwp note P19 popup seen | popup none, and /atwp note P19 interact <3|4> <yards>: what the owner saw. The yards
-- come from the owner's text only: this section asks the game nothing (tools/check_probe.py).
local function onNote(id, text)
    if id ~= "P19" or IsSecret(text) or type(text) ~= "string" then
        return
    end
    local lower = text:lower()
    local owner = sub(store("p19"), "owner")
    local popup = lower:match("^%s*popup%s+(%a+)")
    if popup == "seen" or popup == "none" then
        owner.popup = owner.popup == "seen" and "seen" or popup
        bump(sub(owner, "notes"), "popup " .. popup)
        if totals().trials == 0 then
            out("P19: the popup note is about the trial, which has not run yet (/atwp run P19 combat in a fight)")
        end
        return
    end
    local index, yards = lower:match("^%s*interact%s+(%d+)%s+(%d+%.?%d*)")
    index, yards = tonumber(index), tonumber(yards)
    if index and yards and (index == 3 or index == 4) and yards > 0 and yards <= 100 then
        local race = raceOf()
        bumpCapped(sub(sub(owner, "interact"), race .. " index " .. index), yards .. " yd", MAX_KEYS)
        out(string.format("P19: index %d noted at about %g yd for %s", index, yards, race))
    elseif lower:find("^%s*interact") or lower:find("^%s*popup") then
        out("P19: usage: /atwp note P19 interact 3 8 (index 3 or 4, then the yards), /atwp note P19 popup seen|none")
    end
end
-- note: end
table.insert(Probe.noteHooks, onNote)

----------------------------------------------------------------------------------------------------------------------
-- Events, the watch and `/atwp run P19 [combat|interact]`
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
for _, event in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_DEAD", "PLAYER_ALIVE",
    "PLAYER_UNGHOST", "GROUP_ROSTER_UPDATE" }) do
    Probe:On(event, newContext)
end
Probe:On("PLAYER_ENTERING_WORLD", function()
    endTrial("loading screen")
    endFollow("loading screen")
    newContext()
    bookDirty = true
    plates = {}
    scanPlates()
    startTicks()
end)

-- `/atwp watch on|off` also starts the P19 ticker (Checks_ThreatAPI.lua owns the command and the saved switch).
local plainWatch = Probe.commands.watch
if plainWatch then
    Probe.commands.watch = function(arg, rest)
        plainWatch(arg, rest)
        startTicks()
    end
end

Probe:Register("P19", "Range answers on enemy nameplates (range bands)", function(_, rest)
    elapsed("P19")
    local what = rest:lower()
    if what == "combat" then
        startTrial()
        return judge()
    elseif what == "interact" then
        startFollow()
        return judge()
    end
    newContext()
    store("p19").race = raceOf()
    refreshSpells()
    readItems()
    scanPlates()
    local read = Probe.rangeTrial and 0 or readPlates("run")
    requestItems()
    startTicks()
    local st, key = current()
    out(string.format("P19 now [%s]: %d plates read%s; spell ranges %s; items %s%s%s", key, read,
        calm() and "" or " (in combat only the spells are asked)", store("p19").book.questions, itemsText(),
        st.ghost and "; you are a ghost" or "", watching() and "" or "; /atwp watch on for readings as you play"))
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
    local s = store("p19")
    local items, book = s.items or {}, s.book or {}
    local lines = { "-- P19 items of SPEC-11 2.3 (exists, data at first and now, request, answers out of combat)" }
    for _, row in ipairs(ITEMS) do
        for _, id in ipairs(row.ids) do
            local e = items[id]
            lines[#lines + 1] = string.format("%d yd item %d: %s", row.range, id, e and string.format(
                "exists %s, data %s then %s, request %s; %s", tostring(e.exists), tostring(e.cachedFirst),
                tostring(e.cached), e.request or "not needed", countsText(e.answers)) or "not read")
        end
    end
    lines[#lines + 1] = string.format("P19 spell book: %d reads; %s lines; bank 0 gives %s spells, " ..
        "Enum.SpellBookSpellBank.Player %s, bank used %s; slots %s (Enum.SpellBookItemType.Spell %s); harmful %s, " ..
        "with a range %s; asked: %s", book.builds or 0, tostring(book.lines), tostring(book.bankZero),
        tostring(book.bankEnum), tostring(book.bank), countsText(book.types), tostring(book.spellType),
        tostring(book.harmful), tostring(book.ranged), tostring(book.questions))
    local changed = {}
    for _, id in ipairs(sortedKeys(s.spells)) do
        local e = s.spells[id]
        if e.changes then
            changed[#changed + 1] = string.format("%s now %g-%g (%d changes)", tostring(id), e.min, e.max, e.changes)
        end
    end
    lines[#lines + 1] = "P19 spells whose range changed: " .. (#changed > 0 and table.concat(changed, "; ") or "none")
    lines[#lines + 1] = "-- P19 per context (kinds of answer; nil is no answer, never out of range)"
    for _, key in ipairs(sortedKeys(s.stats)) do
        local st = s.stats[key]
        lines[#lines + 1] = string.format("%s: %d plate readings, %d without items and interactions (combat); " ..
            "mob in combat %s; blocks %s", key, st.reads or 0, st.refused or 0, countsText(st.mob), countsText(st.blocks))
        for _, group in ipairs(GROUPS) do
            local g = (st.groups or {})[group]
            if g then
                lines[#lines + 1] = string.format("%s %s: %d readings; %s", key, group, g.reads or 0, nested(g))
                lines[#lines + 1] = string.format("%s %s by range of the question: %s", key, group,
                    countsText((st.pairs or {})[group]))
            end
        end
        if st.trial then
            lines[#lines + 1] = string.format("%s trial: %d runs; asked %s; answers %s; blocks %s", key,
                st.trial.runs or 0, countsText(st.trial.asked), countsText(st.trial.answers),
                countsText(st.trial.blocks))
        end
        if st.interact then
            lines[#lines + 1] = key .. " interact on the target: " .. countsText(st.interact)
        end
        if st.ghost then
            lines[#lines + 1] = string.format("%s: UnitCanAttack %s; UnitReaction %s; %s", key,
                countsText(st.ghostAttack), countsText(st.ghostReaction), countsText(st.ghostPlates))
        end
    end
    local owner = s.owner or {}
    lines[#lines + 1] = string.format("P19 owner: race %s; popup %s (%s); interactions noted by eye: %s",
        tostring(s.race or "not read"), owner.popup or "not noted", countsText(owner.notes),
        nested(owner.interact or {}))
    return lines
end)

-- Helpers shared with Checks_Group.lua (P20, M22.2).
for name, fn in pairs({ answer = answer, numberField = numberField, unitGroup = unitGroup, eachSlot = eachSlot }) do
    H[name] = fn
end

table.insert(Probe.resetHooks, function()
    if trial then
        Probe.rangeTrial = nil
    end
    trial, follow, lastAsk = nil, nil, nil
    Probe.Cancel("P19-trial")
    Probe.Cancel("P19-interact")
    Probe.DB().p19 = nil
    lastLine, budget, itemState, requested = {}, { second = nil, used = 0 }, {}, {}
    for _, p in pairs(plates) do
        p.at = nil
    end
    bookDirty = true
    newContext()
end)
