-- AzTw Probe, check P17 (step M18.2): the mob's identity on the enemy nameplates, for the call icons of M18.
-- Development only, never distributed.
-- Spec: docs/specs/SPEC-08-quality-probe-release.md, section 1 (rules PRB-01 to PRB-06, P17) and
-- docs/specs/SPEC-10-nameplates.md, section 16 (16.3 the stable value, 16.4 the glossary order, 16.5 the rule of the
-- clash); ADR 0027. Every API and event used here was checked against the Forever dump (build 70170) on 2026-12-07:
-- UnitGUID (unit: UnitTokenPvPRestrictedForAddOns; WOWGUID, nilable), C_Secrets.ShouldUnitIdentityBeSecret (unit:
-- UnitToken; bool), UnitCanAttack (unit, target), UnitAffectingCombat (unit), UnitExists (unit); events
-- NAME_PLATE_UNIT_ADDED and NAME_PLATE_UNIT_REMOVED (unitToken), PLAYER_REGEN_DISABLED and _ENABLED,
-- PLAYER_ENTERING_WORLD, GROUP_ROSTER_UPDATE.
--
--   P17  Read only, in three parts (SPEC-08 P17):
--        identity  while `/atwp watch on`: at every NAME_PLATE_UNIT_ADDED of a plate that is not friendly, and every
--                  second for the enemy plates while the player is in combat (at most 8 readings a second in all):
--                  ShouldUnitIdentityBeSecret (kind and value) and the kind of the GUID's answer (string, nil, secret,
--                  error, missing); when readable, its type (Creature, Vehicle, other), its form (the number of
--                  fields, the length of the spawn and whether it is hexadecimal) and the npc number (sixth field);
--                  whether the prediction agreed with the answer.
--        stable    the GUID of each plate stays in memory until the token goes (NAME_PLATE_UNIT_REMOVED) and is
--                  compared at every reading: how many times one token gave another GUID without being removed.
--        icons     for each plate with a readable creature GUID, the probe's copy of CallIcons.Value and Prefer of
--                  SPEC-10 16.3 (the constants and the 12 icons of the Q102 proposal) gives the preferred icon,
--                  counted per pull; at `/atwp run P17` during a pull, the rule of the clash of 16.5 on the set of the
--                  enemy plates in combat (the probe does not know who holds a mob: it takes them all as loose, to
--                  try the rule). Saved as pairs (npc number, icon), never the GUID.
--        The owner's notes: `/atwp note P17 pair <letter>` (labels the last run, written by both players after a run
--        in the same pull) and `/atwp note P17 pair <letter> same|differs` (after comparing the two exports).
--
-- The GUID never leaves memory: it is read, shaped, compared and ordered only between the "guid: begin" and
-- "guid: end" lines below, which never save, log or print anything, and the code outside never names it
-- (tools/check_probe.py checks both). Never a GUID, a stable value, a player or mob name is saved, logged, exported or
-- printed. The probe sends nothing and targets nothing. Secret values (PRB-02): every answer goes through
-- Probe.Describe or IsSecret first. Everything saved is bounded: fixed keys, capped tables and lists.

local _, Probe = ...

local IsSecret, Describe, Call, API = Probe.IsSecret, Probe.Describe, Probe.Call, Probe.API
local out = Probe.Print
local H = Probe.helpers
local now, store, stamp, contextKey, elapsed, inCombat = H.now, H.store, H.stamp, H.contextKey, H.elapsed, H.inCombat
local bump, sortedKeys, countsText, bumpCapped, sub = H.bump, H.sortedKeys, H.countsText, H.bumpCapped, H.sub

local PLATES = 40          -- nameplate1-40
local LOG_LINES = 80       -- lines per context in the P17 log: the first reading of each plate and every change
local MAX_KEYS = 12        -- keys of a capped table
local MAX_PULLS = 20       -- pull summaries kept (the last ones)
local MAX_RUNS = 12        -- runs kept (the last ones)
local MAX_PAIRS = 40       -- pairs kept per run
local BUDGET = 8           -- identity readings per second, in all, while watching
local PRIME = 65521        -- CallIcons.PRIME of SPEC-10 16.3: part of the pact between clients
local MIX = 40503          -- CallIcons.MIX of SPEC-10 16.3
-- The glossary order of the Q102 proposal (SPEC-10 16.4): the index travels, the name is for the export only.
local ICONS = { "Flame", "Wave", "Leaf", "Bolt", "Bell", "Key", "Feather", "Hammer", "Tower", "Horn", "Rose", "Snow" }
local N = #ICONS

----------------------------------------------------------------------------------------------------------------------
-- Answers
----------------------------------------------------------------------------------------------------------------------

--- One answer as text: "true", "false", "nil", "secret", "missing", "error", or the kind of anything else.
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

local function isPlateToken(token)
    return not IsSecret(token) and type(token) == "string" and token:find("^nameplate%d+$") ~= nil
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

--- An icon as "<index> <name>" (the index of the glossary order, the name of the Q102 proposal).
local function iconText(index)
    return tostring(index) .. " " .. tostring(ICONS[index] or "?")
end

----------------------------------------------------------------------------------------------------------------------
-- guid: begin
-- The only place where a GUID exists. Nothing here saves, logs, prints or returns a GUID: the functions return
-- kinds, forms, npc numbers and icon indexes. GUIDs are kept in the two memory tables below until the token goes or
-- the pull ends, and compared or ordered only here (tools/check_probe.py: no saving, logging or printing call and no
-- `return` of a guid name inside this section, no guid name and no UnitGUID outside it).
----------------------------------------------------------------------------------------------------------------------

local guidByToken = {}     -- nameplate token -> the GUID read last (memory only)
local guidPull = {}        -- GUID -> preferred icon, for the mobs seen in this pull (memory only)
local guidPullOn = false

--- The value of one hexadecimal digit (a byte), or nil.
local function hexDigit(b)
    if b >= 48 and b <= 57 then
        return b - 48
    elseif b >= 65 and b <= 70 then
        return b - 55
    elseif b >= 97 and b <= 102 then
        return b - 87
    end
end

--- The shape of a readable GUID string, byte by byte (SPEC-10 16.3): type, fields, spawn length and hexadecimal,
--- npc number, and the stable value with its reason when there is none. The value stays in this section.
local function guidShape(guid)
    local field, firstEnd, h, digits, hex, npc, npcDigits, npcOk = 1, nil, 0, 0, true, 0, 0, true
    for i = 1, #guid do
        local b = string.byte(guid, i)
        if b == 45 then -- "-"
            if field == 1 then
                firstEnd = i - 1
            end
            field = field + 1
        elseif field == 6 then
            if b >= 48 and b <= 57 then
                npc, npcDigits = npc * 10 + (b - 48), npcDigits + 1
            else
                npcOk = false
            end
        elseif field == 7 then
            digits = digits + 1
            local d = hexDigit(b)
            if d then
                h = (h * 16 + d) % PRIME
            else
                hex = false
            end
        end
    end
    local shape = { fields = field }
    firstEnd = firstEnd or #guid
    local creature = (firstEnd == 8 and guid:find("^Creature") ~= nil) or
        (firstEnd == 7 and guid:find("^Vehicle") ~= nil)
    if creature then
        shape.type = firstEnd == 8 and "Creature" or "Vehicle"
    else
        local word = guid:match("^(%a+)%-")
        shape.type = (word and #word <= 16) and word or "other"
    end
    if field >= 6 and npcOk and npcDigits > 0 and npcDigits <= 9 then
        shape.npc = npc
    end
    local value
    if not creature or field ~= 7 then
        shape.reason = "not-creature"
    else
        shape.spawn = digits .. (hex and " hex" or " not hex")
        if digits >= 1 and digits <= 16 and hex then
            value = (h * MIX) % PRIME
            shape.prefer = value % N + 1
        else
            shape.reason = "form"
        end
    end
    return shape, value
end

--- CallIcons.Value of SPEC-10 16.3 on a GUID string: the value, or nil and the reason (for the offline check only).
local function callValue(guidText)
    if IsSecret(guidText) or type(guidText) ~= "string" then
        return nil, "no-identity"
    end
    local shape, value = guidShape(guidText)
    if value then
        return value
    end
    return nil, shape.reason
end

--- Reads the GUID of one plate: { kind, type, fields, spawn, npc, prefer, reason, stable }. Never the GUID itself.
local function readIdentity(token)
    local ok, guid = Call(UnitGUID, token)
    local r
    if not ok then
        r = { kind = guid == "API missing" and "missing" or "error" }
    elseif IsSecret(guid) then
        r = { kind = "secret" }
    elseif guid == nil then
        r = { kind = "nil" }
    elseif type(guid) ~= "string" then
        r = { kind = type(guid) }
    elseif guid == "" then
        r = { kind = "empty" }
    else
        r = guidShape(guid)
        r.kind = "string"
        local before = guidByToken[token]
        if before == nil then
            r.stable = "first"
        elseif before == guid then
            r.stable = "same"
        else
            r.stable = "changed"
        end
        guidByToken[token] = guid
        if guidPullOn and r.prefer then
            guidPull[guid] = r.prefer
        end
    end
    if r.kind ~= "string" and guidByToken[token] then
        r.stable = "lost " .. r.kind -- readable before, not now: the memory keeps the last readable GUID
    end
    guid = nil
    return r
end

--- The token is gone (or shows another unit from now on): its GUID is forgotten.
local function forgetToken(token)
    guidByToken[token] = nil
end

local function forgetAll()
    guidByToken, guidPull, guidPullOn = {}, {}, false
end

--- A pull starts (PLAYER_REGEN_DISABLED) or ends: the mobs of the pull are counted by their preferred icon.
local function pullStart()
    guidPull, guidPullOn = {}, true
end

--- At the end of a pull: preferred icon -> number of distinct mobs, and the number of mobs.
local function pullEnd()
    local counts, mobs = {}, 0
    for _, prefer in pairs(guidPull) do
        counts[prefer] = (counts[prefer] or 0) + 1
        mobs = mobs + 1
    end
    guidPull, guidPullOn = {}, false
    return counts, mobs
end

--- `a` before `b` in byte order (never the locale's order: two clients must agree).
local function bytesBefore(a, b)
    local la, lb = #a, #b
    for i = 1, math.min(la, lb) do
        local x, y = string.byte(a, i), string.byte(b, i)
        if x ~= y then
            return x < y
        end
    end
    return la < lb
end

--- CallIcons.Assign of SPEC-10 16.5 on the plates given (read just before): every distinct mob with a value gets an
--- icon index or none. Returns a list of { npc, icon, second } (second: taken in the second pass) and the number
--- of mobs left without an icon (full). Ordered by value, ties by the key "mob:" .. GUID in byte order.
local function assignIcons(tokens)
    local guidItems, guidSeen = {}, {}
    for _, token in ipairs(tokens) do
        local guidNow = guidByToken[token]
        if guidNow and not guidSeen[guidNow] then
            guidSeen[guidNow] = true
            local shape, value = guidShape(guidNow)
            if value then
                guidItems[#guidItems + 1] = { value = value, key = "mob:" .. guidNow, npc = shape.npc,
                    prefer = shape.prefer }
            end
        end
    end
    table.sort(guidItems, function(a, b)
        if a.value ~= b.value then
            return a.value < b.value
        end
        return bytesBefore(a.key, b.key)
    end)
    local taken, result, full = {}, {}, 0
    for _, item in ipairs(guidItems) do
        if not taken[item.prefer] then
            taken[item.prefer] = true
            item.icon = item.prefer
        end
    end
    for _, item in ipairs(guidItems) do
        if not item.icon then
            for step = 1, N - 1 do
                local index = (item.prefer - 1 + step) % N + 1
                if not taken[index] then
                    taken[index] = true
                    item.icon, item.second = index, true
                    break
                end
            end
        end
        if item.icon then
            result[#result + 1] = { npc = item.npc, icon = item.icon, second = item.second == true }
        else
            full = full + 1
        end
    end
    guidItems, guidSeen = nil, nil
    return result, full
end

----------------------------------------------------------------------------------------------------------------------
-- guid: end
----------------------------------------------------------------------------------------------------------------------

-- For the offline check of the vectors of SPEC-10 16.3 (the mock run): pure functions on a string given to them.
Probe.CallIcons = { Value = callValue, Prefer = function(value, n)
    return value % (n or N) + 1
end, ICONS = ICONS }

----------------------------------------------------------------------------------------------------------------------
-- Context and saved counters
----------------------------------------------------------------------------------------------------------------------

local ctxCache = { at = nil }
local lastLine = {}     -- context key .. subject -> last log line (memory only)
local plates = {}       -- nameplate token -> { read = bool } (memory only)
local budget = { second = nil, used = 0 }
local ticking = false
local rotate = 0        -- where the per-second sweep starts, so that every plate gets its turn under the budget
local pullKey           -- the context key at the start of the pull

local function watching()
    return Probe.DB().watch == true
end

local function stats(key, code, combat)
    local s = store("p17")
    s.stats = s.stats or {}
    local st = s.stats[key]
    if not st then
        st = { code = code, combat = combat and true or false, reads = 0, logged = 0 }
        s.stats[key] = st
    end
    return st
end

--- The context of the readings, stamped in the P17 log when it changes (at most once a second).
local function context()
    local t = now() or 0
    if not ctxCache.at or t - ctxCache.at >= 1 then
        local c = stamp("P17")
        ctxCache.key, ctxCache.code, ctxCache.combat, ctxCache.at = contextKey(c), c.code, c.combat == "yes", t
    end
    return ctxCache.key, ctxCache.code, ctxCache.combat
end

local function current()
    local key, code, combat = context()
    return stats(key, code, combat), key
end

--- A line of the P17 log, written when it differs from the last one of the same subject in the same context, at most
--- LOG_LINES per context.
local function logLine(st, key, subject, text)
    local lineKey = key .. " " .. subject
    if lastLine[lineKey] ~= text and st.logged < LOG_LINES then
        lastLine[lineKey] = text
        st.logged = st.logged + 1
        Probe:Log("P17", string.format("t=%.1f [%s] %s: %s", elapsed("P17"), key, subject, text))
    end
end

--- One identity reading may be spent now (at most BUDGET a second, in all).
local function spend()
    local t = now() or 0
    local second = math.floor(t)
    if budget.second ~= second then
        budget.second, budget.used = second, 0
    end
    if budget.used >= BUDGET then
        return false
    end
    budget.used = budget.used + 1
    return true
end

----------------------------------------------------------------------------------------------------------------------
-- Parts identity, stable and icons
----------------------------------------------------------------------------------------------------------------------

--- Whether the prediction agreed with the answer: "agree", "wrong: said secret, readable", "wrong: said readable,
--- secret", or "prediction <kind>, GUID <kind>" when one of the two says nothing about secrecy (nil, error, missing).
local function agreement(pred, kind)
    if (pred == "true" and kind == "secret") or (pred == "false" and kind == "string") then
        return "agree"
    elseif pred == "true" and kind == "string" then
        return "wrong: said secret, readable"
    elseif pred == "false" and kind == "secret" then
        return "wrong: said readable, secret"
    end
    return "prediction " .. pred .. ", GUID " .. kind
end

--- Reads one plate that is not friendly and counts what it said.
local function readPlate(token, trigger)
    local st, key = current()
    local pred = answer(Call(API("C_Secrets", "ShouldUnitIdentityBeSecret"), token))
    local r = readIdentity(token)
    local identity = sub(st, "identity")
    identity.reads = (identity.reads or 0) + 1
    bump(sub(identity, "answers"), r.kind)
    bump(sub(identity, "pred"), pred)
    local agree = agreement(pred, r.kind)
    bump(sub(identity, "agree"), agree)
    local detail = ""
    if r.kind == "string" then
        bumpCapped(sub(identity, "types"), r.type, MAX_KEYS)
        local form = r.spawn and ("spawn " .. r.spawn) or ("fields " .. r.fields)
        bumpCapped(sub(identity, "forms"), r.type .. " " .. form, MAX_KEYS)
        if r.reason then
            bump(sub(identity, "reasons"), r.reason)
        end
        if r.npc then
            identity.npc = (identity.npc or 0) + 1
        end
        detail = string.format(", %s %s, npc %s, preferred %s", r.type, form, tostring(r.npc or "?"),
            r.prefer and iconText(r.prefer) or ("none (" .. tostring(r.reason) .. ")"))
    end
    if r.stable then
        bump(sub(st, "stable"), r.stable)
    end
    if plates[token] then
        plates[token].read = true
    end
    logLine(st, key, "plate " .. token, string.format("%s: GUID %s, prediction %s (%s)%s%s", trigger, r.kind, pred,
        agree, detail, (r.stable == "changed" or (r.stable or ""):find("^lost")) and (", " .. r.stable) or ""))
    return r
end

--- Reads one plate if it is not friendly and the budget allows it. Returns true when it was read. UnitCanAttack is
--- asked once per appearance of the plate.
local function maybeRead(token, trigger)
    local p = plates[token]
    if not p then
        return false
    end
    p.enemy = p.enemy or enemyKind(token)
    if p.enemy == "friendly" or not spend() then
        return false
    end
    readPlate(token, trigger)
    return true
end

local function scanPlates()
    for i = 1, PLATES do
        local token = "nameplate" .. i
        local ok, exists = Call(rawget(_G, "UnitExists"), token)
        if answer(ok, exists) == "true" then
            plates[token] = plates[token] or {}
        end
    end
end

--- "yes", "no" or "unknown <kind>" from UnitAffectingCombat(token).
local function plateCombat(token)
    local kind = answer(Call(rawget(_G, "UnitAffectingCombat"), token))
    if kind == "true" then
        return "yes"
    elseif kind == "false" then
        return "no"
    end
    return "unknown " .. kind
end

----------------------------------------------------------------------------------------------------------------------
-- Readings: the watch's own ticker, the pulls and `/atwp run P17`
----------------------------------------------------------------------------------------------------------------------

local function tick()
    if not watching() then
        Probe.Cancel("P17")
        ticking = false
        return
    end
    local tokens = sortedKeys(plates)
    local count = #tokens
    if count == 0 then
        return
    end
    local fighting = inCombat()
    rotate = rotate % count
    for i = 1, count do
        local token = tokens[(rotate + i - 1) % count + 1]
        -- In combat every enemy plate each second; out of combat only the plates never read (a budget left over).
        if fighting or not plates[token].read then
            maybeRead(token, fighting and "tick" or "added")
        end
    end
    rotate = rotate + BUDGET
end

local function startTicks()
    if not ticking and watching() then
        ticking = Probe.Every("P17", 1, tick) and true or false
    end
end

Probe:On("NAME_PLATE_UNIT_ADDED", function(token)
    if isPlateToken(token) then
        forgetToken(token)
        plates[token] = {}
        if watching() then
            maybeRead(token, "added")
            startTicks()
        end
    end
end)
Probe:On("NAME_PLATE_UNIT_REMOVED", function(token)
    if isPlateToken(token) then
        forgetToken(token)
        plates[token] = nil
    end
end)
Probe:On("PLAYER_REGEN_DISABLED", function()
    ctxCache.at = nil
    local key, code = context()
    local s = store("p17")
    if code == "dungeon" and watching() then
        s.dungeonPulls = (s.dungeonPulls or 0) + 1
    end
    pullKey = key
    pullStart()
    startTicks()
end)
Probe:On("PLAYER_REGEN_ENABLED", function()
    ctxCache.at = nil
    local counts, mobs = pullEnd()
    if not pullKey then
        return
    end
    local key = pullKey
    pullKey = nil
    if mobs == 0 then
        return
    end
    local s = store("p17")
    local st = stats(key, (key:match("^[%a%-]+")), true)
    local preferred = sub(st, "preferred")
    local parts, clashes = {}, 0
    for index = 1, N do
        local n = counts[index]
        if n then
            bump(preferred, iconText(index), n)
            parts[#parts + 1] = iconText(index) .. " " .. n
            clashes = clashes + n - 1
        end
    end
    st.pulls = (st.pulls or 0) + 1
    st.pullMobs = (st.pullMobs or 0) + mobs
    st.pullClashes = (st.pullClashes or 0) + clashes
    s.pullCount = (s.pullCount or 0) + 1
    local list = sub(s, "pulls")
    list[#list + 1] = string.format("pull %d [%s]: %d mobs, preferred %s; same preferred %d", s.pullCount, key, mobs,
        table.concat(parts, ", "), clashes)
    while #list > MAX_PULLS do
        table.remove(list, 1)
    end
end)
Probe:On("GROUP_ROSTER_UPDATE", function()
    ctxCache.at = nil
end)
Probe:On("PLAYER_ENTERING_WORLD", function()
    ctxCache.at = nil
    plates = {}
    forgetAll()
    pullKey = nil
    scanPlates()
    startTicks()
end)

-- `/atwp watch on|off` also starts the P17 ticker (Checks_ThreatAPI.lua owns the command and the saved switch).
local plainWatch = Probe.commands.watch
if plainWatch then
    Probe.commands.watch = function(arg, rest)
        plainWatch(arg, rest)
        startTicks()
    end
end

--- A label for a pair note: one word of letters and digits, at most 4, in capitals; nil when there is none.
local function pairLabel(text)
    local label = text:match("^%s*[Pp][Aa][Ii][Rr]%s+(%w+)")
    if label and #label <= 4 then
        return label:upper()
    end
end

-- /atwp note P17 pair <letter> (labels the last run) | pair <letter> same | pair <letter> differs (the comparison).
table.insert(Probe.noteHooks, function(id, text)
    if id ~= "P17" or IsSecret(text) or type(text) ~= "string" then
        return
    end
    local label = pairLabel(text)
    if not label then
        return
    end
    local s = store("p17")
    local owner = sub(s, "owner")
    local verdict = text:lower():match("^%s*pair%s+%w+%s+(%a+)")
    if verdict == "same" or verdict == "differs" then
        local results = sub(owner, "pairs")
        if results[label] == nil and #sortedKeys(results) >= MAX_KEYS then
            return
        end
        results[label] = results[label] == "differs" and "differs" or verdict
        out("P17: pair " .. label .. " noted as " .. verdict)
        return
    end
    local runs = s.runs or {}
    local last = runs[#runs]
    if last then
        last.pair = label
        out("P17: the last run (" .. tostring(last.key) .. ") is pair " .. label)
    else
        out("P17: no run to label yet: /atwp run P17 during the pull first")
    end
end)

--- The run: every plate read once, then the rule of the clash on the enemy plates in combat.
local function runRule()
    local st, key = current()
    scanPlates()
    local fighting = inCombat()
    local set, enemies, unknownCombat, noIdentity, notCreature = {}, 0, 0, 0, 0
    for _, token in ipairs(sortedKeys(plates)) do
        if enemyKind(token) ~= "friendly" then
            enemies = enemies + 1
            local r = readPlate(token, "run")
            local combat = plateCombat(token)
            if combat:find("^unknown") then
                unknownCombat = unknownCombat + 1
            end
            if combat == "yes" or (fighting and combat ~= "no") then
                set[#set + 1] = token
                if r.kind ~= "string" then
                    noIdentity = noIdentity + 1
                elseif not r.prefer then
                    notCreature = notCreature + 1
                end
            end
        end
    end
    local result, full = assignIcons(set)
    table.sort(result, function(a, b)
        if (a.npc or -1) ~= (b.npc or -1) then
            return (a.npc or -1) < (b.npc or -1)
        end
        return a.icon < b.icon
    end)
    local pairsText, second = {}, 0
    for i, item in ipairs(result) do
        if i <= MAX_PAIRS then
            pairsText[#pairsText + 1] = tostring(item.npc or "?") .. " " .. iconText(item.icon)
        end
        if item.second then
            second = second + 1
        end
    end
    local s = store("p17")
    local runs = sub(s, "runs")
    runs[#runs + 1] = { key = key, combat = fighting, set = #set, icons = #result, noIdentity = noIdentity,
        notCreature = notCreature, unknownCombat = unknownCombat, second = second, full = full,
        pairs = table.concat(pairsText, ", ") }
    while #runs > MAX_RUNS do
        table.remove(runs, 1)
    end
    st.runs = (st.runs or 0) + 1
    return enemies, #set, #result, second, full, noIdentity + notCreature
end

----------------------------------------------------------------------------------------------------------------------
-- The verdict
----------------------------------------------------------------------------------------------------------------------

local function count(t, ...)
    local n = 0
    for i = 1, select("#", ...) do
        n = n + ((t or {})[select(i, ...)] or 0)
    end
    return n
end

--- Totals per context code and in all.
local function totals()
    local all = { codes = {}, wrong = 0, changed = 0, badForms = 0, dungeonCombat = 0, dungeonReadable = 0 }
    for key, st in pairs(store("p17").stats or {}) do
        local identity = st.identity or {}
        local reads = identity.reads or 0
        if reads > 0 then
            local c = all.codes[st.code] or { reads = 0, readable = 0 }
            all.codes[st.code] = c
            c.reads = c.reads + reads
            c.readable = c.readable + count(identity.answers, "string")
        end
        for agree, n in pairs(identity.agree or {}) do
            if agree:find("^wrong") then
                all.wrong = all.wrong + n
            end
        end
        all.changed = all.changed + count(st.stable, "changed")
        -- A creature GUID has the known form when its spawn has 1 to 16 hexadecimal digits (SPEC-10 16.3).
        for form, n in pairs(identity.forms or {}) do
            if form:find("^Creature ") or form:find("^Vehicle ") then
                local digits = tonumber(form:match("^%a+ spawn (%d+) hex$"))
                if not digits or digits < 1 or digits > 16 then
                    all.badForms = all.badForms + n
                end
            end
        end
        if st.code == "dungeon" and key:find(":combat") then
            all.dungeonCombat = all.dungeonCombat + reads
            all.dungeonReadable = all.dungeonReadable + count(identity.answers, "string")
        end
    end
    return all
end

local function judge()
    local s = store("p17")
    local all = totals()
    local owner = s.owner or {}
    local codes = {}
    for _, code in ipairs(sortedKeys(all.codes)) do
        local c = all.codes[code]
        codes[#codes + 1] = string.format("%s %d of %d", code, c.readable, c.reads)
    end
    local runs = s.runs or {}
    local last -- the last run that had a set (a run out of a pull has none)
    for i = #runs, 1, -1 do
        if (runs[i].set or 0) > 0 then
            last = runs[i]
            break
        end
    end
    local details = string.format("GUID readable on enemy plates: %s; in a dungeon fight %d of %d; prediction wrong " ..
        "%d; token changes %d; creature GUID readings with another form %d; dungeon pulls %d; pulls counted %d; " ..
        "runs %d%s; pair notes %s.", #codes > 0 and table.concat(codes, ", ") or "none", all.dungeonReadable,
        all.dungeonCombat, all.wrong, all.changed, all.badForms, s.dungeonPulls or 0, s.pullCount or 0, #runs,
        last and string.format(" (last [%s]%s: %s)", tostring(last.key), last.pair and (" pair " .. last.pair) or "",
            last.pairs ~= "" and last.pairs or "no icon") or "", countsText(owner.pairs))
    local differs = {}
    for _, label in ipairs(sortedKeys(owner.pairs)) do
        if owner.pairs[label] == "differs" then
            differs[#differs + 1] = label
        end
    end
    if all.dungeonCombat > 0 and all.dungeonReadable == 0 then
        return "not supported", "the GUID of an enemy plate was never readable in a dungeon fight. " .. details
    end
    if #differs > 0 then
        return "not supported", "two players got different icons in the same pull (pair " ..
            table.concat(differs, ", ") .. "). " .. details
    end
    local partial = {}
    for _, code in ipairs(sortedKeys(all.codes)) do
        local c = all.codes[code]
        if c.readable < c.reads then
            partial[#partial + 1] = string.format("%s: readable %d of %d", code, c.readable, c.reads)
        end
    end
    if all.wrong > 0 then
        partial[#partial + 1] = "the prediction disagreed " .. all.wrong .. " times"
    end
    if all.changed > 0 then
        partial[#partial + 1] = "a token gave another GUID without being removed " .. all.changed .. " times"
    end
    if all.badForms > 0 then
        partial[#partial + 1] = all.badForms .. " readings of a creature GUID with another form"
    end
    if #partial > 0 then
        return "partial", table.concat(partial, "; ") .. ". " .. details
    end
    local todo = {}
    if all.dungeonCombat == 0 then
        todo[#todo + 1] = "readings in a dungeon fight (/atwp watch on, enemy nameplates shown)"
    end
    local same = 0
    for _, v in pairs(owner.pairs or {}) do
        if v == "same" then
            same = same + 1
        end
    end
    if same == 0 then
        todo[#todo + 1] = "the pair note (two players: /atwp run P17 in the same pull, /atwp note P17 pair A, then " ..
            "/atwp note P17 pair A same|differs)"
    end
    if #todo > 0 then
        return "todo", "readable so far; still needed: " .. table.concat(todo, "; ") .. ". " .. details
    end
    return "supported", "the GUID of the enemy plates is readable and the icons match. " .. details
end

Probe:Register("P17", "Mob identity on the enemy nameplates (call icons)", function()
    elapsed("P17")
    local st = current()
    st.reads = st.reads + 1
    local enemies, set, icons, second, full, without = runRule()
    startTicks()
    out(string.format("P17 now [%s]: %d enemy plates read, %d in combat in the rule's set: %d with an icon (%d in " ..
        "the second pass, %d left without: full), %d without an icon of their own (identity or form)%s",
        (context()), enemies, set, icons, second, full, without,
        watching() and "" or "; /atwp watch on for the readings in a fight"))
    if set == 0 then
        out("P17: no enemy plate in combat: run it during a pull, enemy nameplates shown")
    end
    return judge()
end)

----------------------------------------------------------------------------------------------------------------------
-- Export and reset
----------------------------------------------------------------------------------------------------------------------

table.insert(Probe.exportHooks, function()
    local s = store("p17")
    local icons = {}
    for index = 1, N do
        icons[#icons + 1] = iconText(index)
    end
    local lines = { string.format("-- P17 icons (n %d, the Q102 proposal; PRIME %d, MIX %d): %s", N, PRIME, MIX,
        table.concat(icons, ", ")), "-- P17 per context" }
    for _, key in ipairs(sortedKeys(s.stats)) do
        local st = s.stats[key]
        local identity = st.identity or {}
        lines[#lines + 1] = string.format("%s: runs %d; GUID readings %d: answers %s; prediction %s; agreement %s; " ..
            "types %s; forms %s; no value %s; npc read %d; tokens %s", key, st.runs or 0, identity.reads or 0,
            countsText(identity.answers), countsText(identity.pred), countsText(identity.agree),
            countsText(identity.types), countsText(identity.forms), countsText(identity.reasons), identity.npc or 0,
            countsText(st.stable))
        if st.pulls then
            lines[#lines + 1] = string.format("%s pulls %d: %d mobs, same preferred %d; preferred %s", key, st.pulls,
                st.pullMobs or 0, st.pullClashes or 0, countsText(st.preferred))
        end
    end
    lines[#lines + 1] = string.format("-- P17 pulls (preferred icon of each mob seen; dungeon pulls with the watch " ..
        "on %d)", s.dungeonPulls or 0)
    for _, line in ipairs(s.pulls or {}) do
        lines[#lines + 1] = line
    end
    lines[#lines + 1] = "-- P17 runs (pairs npc number and icon, sorted; compare them with the other player's export)"
    for i, run in ipairs(s.runs or {}) do
        lines[#lines + 1] = string.format("run %d%s [%s]%s: set %d, icons %d (second pass %d, full %d), without an " ..
            "identity %d, other form %d, plate combat unknown %d: %s", i, run.pair and (" pair " .. run.pair) or "",
            tostring(run.key), run.combat and "" or " (player not in combat)", run.set or 0, run.icons or 0,
            run.second or 0, run.full or 0, run.noIdentity or 0, run.notCreature or 0, run.unknownCombat or 0,
            run.pairs ~= "" and run.pairs or "no icon")
    end
    lines[#lines + 1] = "P17 pair notes: " .. countsText((s.owner or {}).pairs)
    return lines
end)

table.insert(Probe.resetHooks, function()
    Probe.DB().p17 = nil
    lastLine, budget = {}, { second = nil, used = 0 }
    for _, p in pairs(plates) do
        p.read = false
    end
    pullKey = nil
    ctxCache.at = nil
end)
