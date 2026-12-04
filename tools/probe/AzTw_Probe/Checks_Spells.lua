-- AzTw Probe, check P15 (step M16.2): known spells and cooldowns, for the class-aware advice of M16. Development only,
-- never distributed.
-- Spec: docs/specs/SPEC-08-quality-probe-release.md, section 1 (rules PRB-01 to PRB-06, P15) and
-- docs/specs/SPEC-04-alerts-coach.md, section 9 (the feasibility table F1-F11, the first ability table of 9.4).
-- Every API and event used here was checked against the Forever dump (build 70170) on 2026-12-04: UnitClassBase (unit;
-- classFilename, classID), C_Spell.DoesSpellExist, C_Spell.GetSpellName (nil when not found), C_Spell.GetSpellTexture
-- (iconID first), C_SpellBook.IsSpellKnown (spellID, spellBank = Player), C_SpellBook.IsSpellKnownOrInSpellBook
-- (spellID, spellBank = Player, includeOverrides = true), the globals IsPlayerSpell, IsSpellKnown,
-- IsSpellKnownOrOverridesKnown and GetShapeshiftForm (no signature in the dump: looked up at run time, PRB-05),
-- C_Secrets.ShouldCooldownsBeSecret, .ShouldSpellCooldownBeSecret, .GetSpellCooldownSecrecy (SecrecyLevel, values not
-- in the dump), C_Spell.GetSpellCooldown (SpellCooldownInfo: its fields are not in the dump, P15 lists them),
-- C_Spell.GetSpellCooldownDuration (spellIdentifier, ignoreGCD; LuaDurationObject with HasSecretValues and IsZero),
-- C_Spell.IsSpellUsable (isUsable, insufficientPower), C_Spell.IsSpellInRange (spellIdentifier, targetUnit; nilable),
-- issecrettable, CreateFrame and the Cooldown method SetCooldownFromDurationObject (duration, clearIfZero) and Clear;
-- events SPELLS_CHANGED, LEARNED_SPELL_IN_SKILL_LINE (spellID), SPELL_UPDATE_COOLDOWN (spellID nilable, ...),
-- SPELL_UPDATE_USABLE, UPDATE_SHAPESHIFT_FORM, PLAYER_TALENT_UPDATE, PLAYER_ENTERING_WORLD, PLAYER_REGEN_DISABLED and
-- _ENABLED, GROUP_ROSTER_UPDATE.
--
--   P15  Read only. `/atwp run P15` reads, now: the class (UnitClassBase("player")); for every identifier of SPEC-04
--        9.4, of every class, whether it exists and its name (a spell name is not personal data, and it says whether
--        the row is right on Forever); for the identifiers of the character's own class, the five "known" calls, the
--        icon (kind only), the three cooldown predictions, the fields of GetSpellCooldown and their kinds, the
--        cooldown object of GetSpellCooldownDuration (secret, ready, not ready), IsSpellUsable (both values) and
--        IsSpellInRange on the target; and which "known" call says yes for a lower rank of a known one. After the
--        first run of the session it also reads at SPELL_UPDATE_COOLDOWN (at most once a second); `/atwp run P15
--        watch` reads once a second for 20 s, in and out of combat. The six spell events are counted from the login.
--
--   P15 draw (opt-in, a frame of the probe only): `/atwp run P15 draw` hands the cooldown object of one known tool to
--        a Cooldown widget of the probe's own (SetCooldownFromDurationObject, ADR 0024 point 3) above that tool's
--        icon, for 30 s, and records whether the call worked with a secret object. The owner compares the swirl with
--        the action bar and writes `/atwp note P15 swirl same` (or `swirl differs`, `swirl none`).
--
-- The probe never casts a spell, uses an action, changes a form or a setting (tools/check_probe.py fails if this file
-- names such a function); the abilities are used by the owner. SetCooldownFromDurationObject is named only between
-- "draw: begin" and "draw: end" below, on the probe's own widget; the cooldown object is never kept, compared or saved.
-- Secret values (PRB-02): every answer goes through Probe.Describe first; a secret is only counted as "secret". No
-- player name or GUID is read (PRB-03). Everything saved is bounded: fixed keys, capped tables and lists.

local _, Probe = ...

local IsSecret, Describe, Call, API = Probe.IsSecret, Probe.Describe, Probe.Call, Probe.API
local out = Probe.Print
local H = Probe.helpers
local now, store, stamp, contextKey, elapsed, inCombat = H.now, H.store, H.stamp, H.contextKey, H.elapsed, H.inCombat
local bump, sortedKeys, countsText, bumpCapped, sub, keep = H.bump, H.sortedKeys, H.countsText, H.bumpCapped, H.sub,
    H.keep

local WATCH = 20        -- seconds of once-a-second readings after `/atwp run P15 watch`
local DRAW = 30         -- seconds the probe's own icon shows the game's swirl
local EVENT_GAP = 1     -- at most one reading a second at SPELL_UPDATE_COOLDOWN
local LOG_LINES = 80    -- reading lines in the log per context: the first of each identifier and every change
local MAX_KEYS = 12     -- keys of a capped table
local NAME_MAX = 48     -- characters kept of a spell name
local REQUIRED = { "solo", "party", "dungeon" }
local QUESTION_MARK = "Interface\\Icons\\INV_Misc_QuestionMark"

-- The probe's own copy of SPEC-04 9.4 (rows R1-R13), highest rank first. Never a name here (SPEC-04 9.3): the game
-- gives it. MAGE and WARLOCK have no row.
local ROWS = {
    { row = "R1", class = "WARRIOR", kind = "taunt", ids = { 355 } },
    { row = "R2", class = "WARRIOR", kind = "taunt", ids = { 20560, 20559, 7402, 7400, 694 } },
    { row = "R3", class = "WARRIOR", kind = "taunt", ids = { 1161 }, area = true },
    { row = "R4", class = "DRUID", kind = "taunt", ids = { 6795 } },
    { row = "R5", class = "DRUID", kind = "taunt", ids = { 5209 }, area = true },
    { row = "R6", class = "DRUID", kind = "lower", ids = { 9892, 9000, 8998 } },
    { row = "R7", class = "ROGUE", kind = "lower", ids = { 25302, 11303, 8637, 6768, 1966 } },
    { row = "R8", class = "ROGUE", kind = "drop", ids = { 1857, 1856 } },
    { row = "R9", class = "PRIEST", kind = "lower", ids = { 10942, 10941, 9592, 9579, 9578, 586 } },
    { row = "R10", class = "HUNTER", kind = "drop", ids = { 5384 } },
    { row = "R11", class = "PALADIN", kind = "protect", ids = { 1038 }, target = "ally" },
    { row = "R12", class = "PALADIN", kind = "protect", ids = { 25895 }, target = "ally" },
    { row = "R13", class = "SHAMAN", kind = "lower", ids = { 25908 } },
}
local ROW_OF = {} -- identifier -> row code
for _, r in ipairs(ROWS) do
    for _, id in ipairs(r.ids) do
        ROW_OF[id] = r.row
    end
end

-- The five "known" calls of SPEC-04 9.1 F3 (namespace nil: a global, looked up at run time).
local KNOWN = {
    { key = "SB.IsSpellKnown", ns = "C_SpellBook", name = "IsSpellKnown" },
    { key = "SB.KnownOrInBook", ns = "C_SpellBook", name = "IsSpellKnownOrInSpellBook" },
    { key = "IsPlayerSpell", name = "IsPlayerSpell" },
    { key = "IsSpellKnown", name = "IsSpellKnown" },
    { key = "KnownOrOverrides", name = "IsSpellKnownOrOverridesKnown" },
}
-- Answers of the cooldown object: readable ones, the secret one, and the rest (no answer).
local CD_READABLE = { ["ready"] = true, ["not ready"] = true }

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

--- obj[name] read inside pcall (a userdata of the game may refuse to be indexed); nil when it cannot be read.
local function method(obj, name)
    local ok, fn = pcall(function()
        return obj[name]
    end)
    if ok and type(fn) == "function" then
        return fn
    end
end

--- What a cooldown object says, without keeping it: "secret" (the object, or HasSecretValues says so), "ready"
--- (IsZero), "not ready", or "nil", "error", "missing", "no-method".
local function objectState(ok, dur)
    if not ok then
        return dur == "API missing" and "missing" or "error"
    end
    if IsSecret(dur) then
        return "secret"
    end
    if dur == nil then
        return "nil"
    end
    local has, zero = method(dur, "HasSecretValues"), method(dur, "IsZero")
    if not has or not zero then
        return "no-method"
    end
    local okH, secret = Call(has, dur)
    if not okH then
        return "error"
    end
    if IsSecret(secret) or secret then
        return "secret"
    end
    local okZ, isZero = Call(zero, dur)
    if not okZ then
        return "error"
    end
    if IsSecret(isZero) then
        return "secret"
    end
    return isZero and "ready" or "not ready"
end

--- The fields of GetSpellCooldown(id): "table" with a list of "<field> <kind>" (never a value), or the kind of the
--- answer ("nil", "secret", "secret table", "error", "missing"...).
local function cooldownInfo(id)
    local ok, info = Call(API("C_Spell", "GetSpellCooldown"), id)
    local kind = answer(ok, info)
    if kind ~= "table" then
        return kind
    end
    local test = rawget(_G, "issecrettable")
    if type(test) == "function" then
        local okT, secret = pcall(test, info)
        if not okT or IsSecret(secret) or secret then
            return "secret table"
        end
    end
    local fields = {}
    local okP = pcall(function()
        for k, v in pairs(info) do
            if not IsSecret(k) and type(k) == "string" and k:find("^[%a_][%w_]*$") and #k <= 32 then
                fields[#fields + 1] = k .. " " .. (Describe(v))
            else
                fields[#fields + 1] = "? " .. (Describe(v))
            end
            if #fields >= MAX_KEYS then
                break
            end
        end
    end)
    if not okP then
        return "table error"
    end
    table.sort(fields)
    return "table", fields
end

--- The class of the character: classFilename (only capital letters kept) or the kind of the answer, and classID.
local function classOf()
    local ok, file, classID = Call(rawget(_G, "UnitClassBase"), "player")
    local kind, value = answer(ok, file, true)
    local class = kind
    if kind == "string" then
        class = value:gsub("[^%u_]", ""):sub(1, 16)
        if class == "" then
            class = "other"
        end
    end
    local idKind, idValue = answer(ok, classID)
    return class, idKind == "number" and tostring(idValue) or idKind
end

--- A spell name for the log: the game's text without control characters, or the kind of the answer.
local function nameOf(id)
    local ok, name = Call(API("C_Spell", "GetSpellName"), id)
    local kind, value = answer(ok, name, true)
    if kind == "string" then
        local clean = value:gsub("[%c|]", ""):sub(1, NAME_MAX)
        return clean ~= "" and clean or "empty", true
    end
    return kind, false
end

----------------------------------------------------------------------------------------------------------------------
-- Context and saved counters
----------------------------------------------------------------------------------------------------------------------

local ctxCache = { at = nil }
local lastLine = {}     -- context key .. identifier -> last reading line (memory only)
local armed = false     -- after the first `/atwp run P15` of the session: readings at SPELL_UPDATE_COOLDOWN too
local lastEventRead
local watchLeft = 0

--- The context of the readings, stamped in the P15 log when it changes (at most once a second).
local function context()
    local t = now() or 0
    if not ctxCache.at or t - ctxCache.at >= 1 then
        local c = stamp("P15")
        ctxCache.key, ctxCache.code, ctxCache.combat, ctxCache.at = contextKey(c), c.code, c.combat == "yes", t
    end
    return ctxCache.key, ctxCache.code, ctxCache.combat
end

local function stats(key, code, combat)
    local s = store("p15")
    s.stats = s.stats or {}
    local st = s.stats[key]
    if not st then
        st = { code = code, combat = combat and true or false, reads = 0, idReads = 0, logged = 0 }
        s.stats[key] = st
    end
    return st
end

local function rowsOf(class)
    local list = {}
    for _, r in ipairs(ROWS) do
        if r.class == class then
            list[#list + 1] = r
        end
    end
    return list
end

----------------------------------------------------------------------------------------------------------------------
-- Readings
----------------------------------------------------------------------------------------------------------------------

--- Whether every identifier of the table exists and its name: per identifier, the last answers and their counts.
local function sweepExistence()
    local spells = sub(store("p15"), "spells")
    local existing = 0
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
        end
    end
    return existing
end

--- Reads one identifier of the character's class. Returns the readings (a table of texts) and whether it is known.
local function readId(id, cdAll)
    local r = {}
    local known = false
    for _, c in ipairs(KNOWN) do
        r[c.key] = answer(Call(fnOf(c.ns, c.name), id))
        if r[c.key] == "true" then
            known = true
        end
    end
    r.texture = answer(Call(API("C_Spell", "GetSpellTexture"), id))
    r.predSpell = answer(Call(API("C_Secrets", "ShouldSpellCooldownBeSecret"), id))
    local secrecy, level = answer(Call(API("C_Secrets", "GetSpellCooldownSecrecy"), id))
    r.secrecy = secrecy == "number" and tostring(level) or secrecy
    r.info, r.fields = cooldownInfo(id)
    r.cd = objectState(Call(API("C_Spell", "GetSpellCooldownDuration"), id, true))
    local okU, usable, power = Call(API("C_Spell", "IsSpellUsable"), id)
    r.usable, r.power = answer(okU, usable), answer(okU, power)
    r.range = answer(Call(API("C_Spell", "IsSpellInRange"), id, "target"))
    r.predAll = cdAll
    return r, known
end

local function readingText(id, r, trigger, form)
    local known = {}
    for _, c in ipairs(KNOWN) do
        known[#known + 1] = c.key .. " " .. r[c.key]
    end
    return string.format("%s %d [%s]: %s; icon %s; pred all %s, spell %s, secrecy %s; info %s%s; cd %s; usable %s " ..
        "power %s; range %s; form %s", ROW_OF[id] or "?", id, trigger, table.concat(known, ", "), r.texture, r.predAll,
        r.predSpell, r.secrecy, r.info, r.fields and (" (" .. table.concat(r.fields, ", ") .. ")") or "", r.cd,
        r.usable, r.power, r.range, form)
end

--- One reading of the character's tools: every identifier of its class's rows. Returns the number of identifiers read
--- and the class.
local function readAll(trigger)
    local key, code, combat = context()
    combat = combat or inCombat()
    local st = stats(key, code, combat)
    st.reads = st.reads + 1
    local class, classID = classOf()
    bumpCapped(sub(st, "class"), class .. " " .. classID, MAX_KEYS)
    local cdAll = answer(Call(API("C_Secrets", "ShouldCooldownsBeSecret")))
    bump(sub(st, "predAll"), cdAll)
    local formKind, formValue = answer(Call(rawget(_G, "GetShapeshiftForm")))
    local form = formKind == "number" and tostring(formValue) or formKind
    bumpCapped(sub(st, "form"), form, MAX_KEYS)

    local n = 0
    for _, row in ipairs(rowsOf(class)) do
        local higherKnown = false
        for _, id in ipairs(row.ids) do
            local r, known = readId(id, cdAll)
            n = n + 1
            st.idReads = st.idReads + 1
            local kn = sub(st, "known")
            local any = false
            for _, c in ipairs(KNOWN) do
                bump(sub(kn, c.key), r[c.key])
                if r[c.key] == "true" or r[c.key] == "false" then
                    any = true
                end
            end
            bump(sub(st, "knownAny"), any and "readable" or "not readable")
            if higherKnown then
                -- A lower rank of a rank already known: which call still says yes (SPEC-04 9.1 F3, the constant of
                -- M16.3).
                local lower = sub(st, "lower")
                for _, c in ipairs(KNOWN) do
                    bump(sub(lower, c.key), r[c.key])
                end
            end
            if known and not higherKnown then
                -- The highest known rank of the row: the tool the ability book of M16.3 would show.
                higherKnown = true
                bump(sub(st, "cdKnown"), r.cd)
                bump(sub(st, "usable"), r.usable .. " (form " .. form .. ")")
            end
            bump(sub(st, "cd"), r.cd)
            bump(sub(st, "texture"), r.texture)
            bump(sub(st, "predSpell"), r.predSpell)
            bumpCapped(sub(st, "secrecy"), r.secrecy, MAX_KEYS)
            bump(sub(st, "info"), r.info)
            for _, f in ipairs(r.fields or {}) do
                bumpCapped(sub(st, "fields"), f, MAX_KEYS)
            end
            bump(sub(st, "power"), r.power)
            bump(sub(st, "range"), r.range)

            local text = readingText(id, r, trigger, form)
            local lineKey = key .. " " .. id
            local compare = text:gsub("%[%a+%]", "")
            if lastLine[lineKey] ~= compare and st.logged < LOG_LINES then
                lastLine[lineKey] = compare
                st.logged = st.logged + 1
                Probe:Log("P15", string.format("t=%.1f %s", elapsed("P15"), text))
            end
        end
    end
    return n, class, key
end

local function watchTick()
    watchLeft = watchLeft - 1
    readAll("watch")
    if watchLeft <= 0 then
        Probe.Cancel("P15-watch")
        out("P15 watch: 20 s of readings done; /atwp run P15 for the verdict")
    end
end

----------------------------------------------------------------------------------------------------------------------
-- The swirl trial: the game's cooldown drawn on the probe's own widget
----------------------------------------------------------------------------------------------------------------------

local widget -- { frame, icon, cooldown }: frames of the probe, created once, never a frame of the game

local function ownWidget()
    if widget then
        return widget
    end
    local okF, f = pcall(CreateFrame, "Frame", nil, UIParent)
    if not okF or not f then
        return nil
    end
    pcall(f.SetSize, f, 48, 48)
    pcall(f.SetPoint, f, "CENTER", UIParent, "CENTER", 0, 160)
    local okI, icon = pcall(f.CreateTexture, f, nil, "ARTWORK")
    if okI and icon then
        pcall(icon.SetAllPoints, icon, f)
    else
        icon = nil
    end
    local okC, cd = pcall(CreateFrame, "Cooldown", nil, f, "CooldownFrameTemplate")
    if not okC or not cd then
        okC, cd = pcall(CreateFrame, "Cooldown", nil, f)
    end
    if okC and cd then
        pcall(cd.SetAllPoints, cd, f)
    else
        cd = nil
    end
    local okL, label = pcall(f.CreateFontString, f, nil, "OVERLAY", "GameFontNormalSmall")
    if okL and label then
        pcall(label.SetPoint, label, "TOP", f, "BOTTOM", 0, -4)
        pcall(label.SetText, label, "AzTw Probe P15: compare this swirl with your action bar")
    end
    pcall(f.Hide, f)
    widget = { frame = f, icon = icon, cooldown = cd }
    return widget
end

--- The tool to draw: a known identifier of the character's class, preferring one whose cooldown is not "ready".
local function toolToDraw()
    local class = classOf()
    local first, best
    for _, row in ipairs(rowsOf(class)) do
        for _, id in ipairs(row.ids) do
            local known = false
            for _, c in ipairs(KNOWN) do
                if answer(Call(fnOf(c.ns, c.name), id)) == "true" then
                    known = true
                end
            end
            if known then
                first = first or id
                if not best and objectState(Call(API("C_Spell", "GetSpellCooldownDuration"), id, true)) ~= "ready" then
                    best = id
                end
                break -- the highest known rank of the row
            end
        end
    end
    return best or first, best ~= nil, class
end

local function drawLine(text)
    local s = store("p15")
    s.draws = s.draws or {}
    keep(s.draws, string.format("[%s] %s", (context()), text), 10)
    Probe:Log("P15", string.format("t=%.1f draw: %s", elapsed("P15"), text))
end

local function stopDraw(reason)
    Probe.Cancel("P15-draw")
    if widget then
        if widget.cooldown then
            Call(method(widget.cooldown, "Clear"), widget.cooldown)
        end
        pcall(widget.frame.Hide, widget.frame)
    end
    if reason then
        out("P15 draw: ended (" .. reason .. ")")
    end
end

-- draw: begin
--- Hands the cooldown object of one known tool to the probe's own Cooldown widget (ADR 0024 point 3). The object goes
--- from the call to the widget and is dropped: never kept, compared or saved.
local function startDraw()
    local id, onCooldown, class = toolToDraw()
    local st = stats(context())
    local draws = sub(st, "draws")
    if not id then
        bump(draws, "no known tool")
        drawLine("no known tool of SPEC-04 9.4 for class " .. class)
        out("P15 draw: this character knows no tool of the table (class " .. class .. ")")
        return
    end
    local w = ownWidget()
    if not w or not w.cooldown then
        bump(draws, "no widget")
        drawLine("the probe could not create its Cooldown widget")
        out("P15 draw: the probe could not create its Cooldown widget")
        return
    end
    local kind, icon = answer(Call(API("C_Spell", "GetSpellTexture"), id))
    if w.icon then
        pcall(w.icon.SetTexture, w.icon, kind == "number" and icon or QUESTION_MARK)
    end
    local ok, dur = Call(API("C_Spell", "GetSpellCooldownDuration"), id, true)
    local state = objectState(ok, dur) -- tests IsSecret before anything else
    local result
    if not ok or state == "nil" then
        result = "no object (" .. state .. ")"
        bump(draws, result)
        drawLine(string.format("%s %d: %s", ROW_OF[id] or "?", id, result))
        out("P15 draw: the game gave no cooldown object for " .. (ROW_OF[id] or "?") .. " " .. id .. " (" .. state .. ")")
        return
    else
        -- A secret object is handed over as it is: the widget draws it, the probe never reads it (ADR 0024 point 3).
        local set = method(w.cooldown, "SetCooldownFromDurationObject")
        local done = Call(set, w.cooldown, dur, true)
        result = state .. (done and " drawn" or (set and " error" or " no method"))
    end
    dur = nil -- dropped here: never kept, compared or saved
    bump(draws, result)
    drawLine(string.format("%s %d: %s", ROW_OF[id] or "?", id, result))
    pcall(w.frame.Show, w.frame)
    Probe.After("P15-draw", DRAW, function()
        stopDraw("30 s")
    end)
    out(string.format("P15 draw: %s %d (%s) for 30 s above the middle of the screen; compare it with your action " ..
        "bar, then /atwp note P15 swirl same|differs|none%s", ROW_OF[id] or "?", id, result,
        onCooldown and "" or " (it was ready: use the ability, then draw again)"))
end
-- draw: end

----------------------------------------------------------------------------------------------------------------------
-- Events
----------------------------------------------------------------------------------------------------------------------

--- Kind of a spell identifier in a payload: "table id" (one of SPEC-04 9.4), "other id", "nil" or "secret".
local function idKind(id)
    if IsSecret(id) then
        return "secret"
    end
    if id == nil then
        return "nil"
    end
    if type(id) ~= "number" then
        return type(id)
    end
    return ROW_OF[id] and "table id" or "other id"
end

local function countEvent(name, id, hasPayload)
    local key, code, combat = context()
    local st = stats(key, code, combat)
    bump(sub(st, "events"), name)
    if hasPayload then
        bump(sub(st, "payload"), name .. " " .. idKind(id))
    end
    return st
end

Probe:On("SPELLS_CHANGED", function()
    countEvent("SPELLS_CHANGED")
end)
Probe:On("LEARNED_SPELL_IN_SKILL_LINE", function(spellID)
    countEvent("LEARNED_SPELL_IN_SKILL_LINE", spellID, true)
end)
Probe:On("SPELL_UPDATE_COOLDOWN", function(spellID)
    countEvent("SPELL_UPDATE_COOLDOWN", spellID, true)
    if not armed then
        return
    end
    local t = now()
    if t and (not lastEventRead or t - lastEventRead >= EVENT_GAP) then
        lastEventRead = t
        readAll("cooldown")
    end
end)
Probe:On("SPELL_UPDATE_USABLE", function()
    countEvent("SPELL_UPDATE_USABLE")
end)
Probe:On("UPDATE_SHAPESHIFT_FORM", function()
    countEvent("UPDATE_SHAPESHIFT_FORM")
end)
Probe:On("PLAYER_TALENT_UPDATE", function()
    countEvent("PLAYER_TALENT_UPDATE")
end)
Probe:On("PLAYER_ENTERING_WORLD", function()
    ctxCache.at = nil
    stopDraw()
end)
Probe:On("PLAYER_REGEN_DISABLED", function()
    ctxCache.at = nil
end)
Probe:On("PLAYER_REGEN_ENABLED", function()
    ctxCache.at = nil
end)
Probe:On("GROUP_ROSTER_UPDATE", function()
    ctxCache.at = nil
end)

-- /atwp note P15 swirl same | swirl differs | swirl none: what the owner saw on the probe's icon.
table.insert(Probe.noteHooks, function(id, text)
    if id ~= "P15" or IsSecret(text) or type(text) ~= "string" then
        return
    end
    local word = text:lower():match("^%s*swirl%s+(%a+)")
    if word == "same" or word == "differs" or word == "none" then
        local owner = sub(store("p15"), "owner")
        owner.swirl = word
        bump(sub(owner, "notes"), "swirl " .. word)
    end
end)

----------------------------------------------------------------------------------------------------------------------
-- The verdict
----------------------------------------------------------------------------------------------------------------------

--- Per context code: readings of the class's identifiers, known readable or not, cooldown of the known tools.
local function byCode()
    local codes = {}
    for _, st in pairs(store("p15").stats or {}) do
        if (st.idReads or 0) > 0 then
            local c = codes[st.code] or { idReads = 0, knownAny = {}, cdKnown = {}, combatCooldown = 0 }
            codes[st.code] = c
            c.idReads = c.idReads + st.idReads
            for k, n in pairs(st.knownAny or {}) do
                bump(c.knownAny, k, n)
            end
            for k, n in pairs(st.cdKnown or {}) do
                bump(c.cdKnown, k, n)
                if st.combat and (k == "not ready" or k == "secret") then
                    c.combatCooldown = c.combatCooldown + n
                end
            end
        end
    end
    return codes
end

local function everTrue()
    for _, st in pairs(store("p15").stats or {}) do
        for _, kinds in pairs(st.known or {}) do
            if (kinds["true"] or 0) > 0 then
                return true
            end
        end
    end
    return false
end

--- Rows with no existing identifier, identifiers that do not exist, identifiers never answered.
local function existence()
    local spells = store("p15").spells or {}
    local missingIds, deadRows, existing, answered = {}, {}, 0, 0
    for _, r in ipairs(ROWS) do
        local rowExists, rowAnswered = false, true
        for _, id in ipairs(r.ids) do
            local e = spells[id]
            local kinds = e and e.kinds or {}
            if (kinds["exists true"] or 0) > 0 then
                rowExists = true
                existing = existing + 1
                answered = answered + 1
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
    local s = store("p15")
    local existing, answered, missingIds, deadRows = existence()
    local codes = byCode()
    local swirl = (s.owner or {}).swirl
    local parts = {}
    for _, code in ipairs(sortedKeys(codes)) do
        local c = codes[code]
        parts[#parts + 1] = string.format("%s (id reads %d; known %s; cooldown of known tools %s)", code, c.idReads,
            countsText(c.knownAny), countsText(c.cdKnown))
    end
    local details = string.format("class %s; identifiers existing %d of %d answered%s; %s; swirl %s.", tostring(class),
        existing, answered, #missingIds > 0 and (" (not existing: " .. table.concat(missingIds, ", ") .. ")") or "",
        #parts > 0 and table.concat(parts, " | ") or "no reading of a tool yet", swirl or "not noted")
    if answered > 0 and existing == 0 then
        return "not supported", "no identifier of SPEC-04 9.4 exists on this client. " .. details
    end
    if next(codes) == nil then
        return "todo", "no tool of SPEC-04 9.4 read yet (Mage and Warlock have none: play P15 on another class). " ..
            details
    end
    if not everTrue() then
        return "not supported", "no known call ever answered a readable true (a character that has learned a tool " ..
            "of its row says no to every call). " .. details
    end
    local partial = {}
    local draws = {}
    for _, st in pairs(s.stats or {}) do
        for k, n in pairs(st.draws or {}) do
            bump(draws, k, n)
        end
    end
    for _, code in ipairs(sortedKeys(codes)) do
        local c = codes[code]
        if (c.knownAny["not readable"] or 0) > 0 then
            partial[#partial + 1] = "known not readable in " .. code
        end
        local bad = 0
        for k, n in pairs(c.cdKnown) do
            if not CD_READABLE[k] and k ~= "secret" then
                bad = bad + n
            end
        end
        if bad > 0 then
            partial[#partial + 1] = "cooldown not readable in " .. code
        end
    end
    if swirl == "differs" or swirl == "none" then
        partial[#partial + 1] = "the swirl " .. (swirl == "none" and "was not drawn" or "differs from the action bar")
    end
    if (draws["secret error"] or 0) + (draws["secret no method"] or 0) > 0 then
        partial[#partial + 1] = "the widget refused a secret cooldown object"
    end
    if #deadRows > 0 then
        partial[#partial + 1] = "rows with no existing identifier: " .. table.concat(deadRows, ", ")
    end
    if #partial > 0 then
        return "partial", table.concat(partial, "; ") .. ". " .. details
    end
    local todo = {}
    local missing = {}
    for _, code in ipairs(REQUIRED) do
        if not codes[code] then
            missing[#missing + 1] = code
        end
    end
    if #missing > 0 then
        todo[#todo + 1] = "readings in " .. table.concat(missing, ", ")
    end
    local combatCooldown = 0
    for _, c in pairs(codes) do
        combatCooldown = combatCooldown + c.combatCooldown
    end
    if combatCooldown == 0 then
        todo[#todo + 1] = "a reading in combat with a tool on cooldown (/atwp run P15 watch, then use it)"
    end
    if not swirl then
        todo[#todo + 1] = "the swirl note (/atwp run P15 draw, then /atwp note P15 swirl same|differs|none)"
    end
    if #todo > 0 then
        return "todo", "readable so far; still needed: " .. table.concat(todo, "; ") .. ". " .. details
    end
    return "supported", "known and cooldown readable (or drawn by the game) in every context. " .. details
end

Probe:Register("P15", "Known spells and cooldowns (class-aware advice)", function(_, arg)
    elapsed("P15")
    local word = (not IsSecret(arg) and type(arg) == "string") and arg:lower():match("^%s*(%a*)") or ""
    if word == "draw" then
        startDraw()
    elseif word == "watch" then
        armed = true
        watchLeft = WATCH
        readAll("watch")
        Probe.Every("P15-watch", 1, watchTick)
        out("P15 watch: one reading a second for 20 s; use a tool of the table now")
    else
        armed = true
        local existing = sweepExistence()
        local n, class, key = readAll("run")
        out(string.format("P15 now: class %s, %d identifiers of its rows read [%s], %d identifiers of the table exist",
            class, n, key, existing))
    end
    return judge((classOf()))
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
    local lines = { "-- P15 identifiers of SPEC-04 9.4 (exists, the game's name)" }
    local s = store("p15")
    local spells = s.spells or {}
    for _, r in ipairs(ROWS) do
        local parts = {}
        for _, id in ipairs(r.ids) do
            local e = spells[id]
            parts[#parts + 1] = e and string.format("%d %s %s", id, tostring(e.exists), tostring(e.name)) or
                (id .. " not read")
        end
        lines[#lines + 1] = string.format("%s %s %s: %s", r.row, r.class, r.kind, table.concat(parts, "; "))
    end
    lines[#lines + 1] = "-- P15 per context"
    for _, key in ipairs(sortedKeys(s.stats)) do
        local st = s.stats[key]
        lines[#lines + 1] = string.format("%s: reads %d, identifier reads %d; class %s; events %s; payload %s", key,
            st.reads or 0, st.idReads or 0, countsText(st.class), countsText(st.events), countsText(st.payload))
        if (st.idReads or 0) > 0 then
            lines[#lines + 1] = key .. " known: " .. nested(st.known) .. "; any readable " .. countsText(st.knownAny)
            lines[#lines + 1] = key .. " lower ranks of a known one: " .. nested(st.lower)
            lines[#lines + 1] = string.format("%s cooldown: known tools %s, all %s; predictions all %s, spell %s, " ..
                "secrecy %s; info %s; fields %s", key, countsText(st.cdKnown), countsText(st.cd),
                countsText(st.predAll), countsText(st.predSpell), countsText(st.secrecy), countsText(st.info),
                countsText(st.fields))
            lines[#lines + 1] = string.format("%s usable (known tools) %s; insufficient power %s; range %s; " ..
                "icon %s; form %s", key, countsText(st.usable), countsText(st.power), countsText(st.range),
                countsText(st.texture), countsText(st.form))
        end
        if st.draws then
            lines[#lines + 1] = key .. " draws: " .. countsText(st.draws)
        end
    end
    lines[#lines + 1] = "P15 owner: " .. countsText((s.owner or {}).notes)
    for _, text in ipairs(s.draws or {}) do
        lines[#lines + 1] = "    " .. text
    end
    return lines
end)

table.insert(Probe.resetHooks, function()
    stopDraw()
    Probe.Cancel("P15-watch")
    Probe.DB().p15 = nil
    lastLine, lastEventRead, watchLeft = {}, nil, 0
    ctxCache.at = nil
end)
