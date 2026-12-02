-- AzTw Probe, check P14 (step M14.2): enemy nameplates, their secrets and the game's plate frames, for Plateswarden
-- (M14). Development only, never distributed.
-- Spec: docs/specs/SPEC-08-quality-probe-release.md, section 1 (rules PRB-01 to PRB-06, P14) and
-- docs/specs/SPEC-10-nameplates.md, sections 2 (the kind of a unit and its parts) and 5 (hiding the game's frame).
-- Every API and event used here was checked against the Forever dump (build 70170) on 2026-12-02: UnitExists,
-- UnitIsUnit, UnitNameplateShowsWidgetsOnly, UnitIsGameObject (unit nilable), UnitIsPlayer, UnitPlayerControlled,
-- UnitCanAttack (unit, target), UnitReaction (unit, target; nilable luaIndex), UnitIsTapDenied, UnitClassification,
-- UnitIsBossMob, UnitLevel, UnitName, UnitGUID, UnitHealth (unit, usePredicted), UnitHealthMax, GetRaidTargetIndex
-- (nilable luaIndex), UnitAffectingCombat, UnitCastingInfo (notInterruptible 8th, nilable), UnitChannelInfo
-- (notInterruptible 7th, nilable), UnitCastingDuration, UnitChannelDuration (LuaDurationObject), IsInInstance,
-- C_Secrets.ShouldUnitIdentityBeSecret, .ShouldUnitHealthMaxBeSecret, .ShouldUnitSpellCastingBeSecret,
-- .ShouldUnitComparisonBeSecret (unit, other), .CanCompareUnitTokens, C_NamePlate.GetNamePlateForUnit (unitToken,
-- includeForbidden), C_NamePlate.GetNamePlateSize, C_RestrictedActions.InCombatLockdown, hooksecurefunc; the frame
-- methods IsForbidden, IsProtected (isProtected, isProtectedExplicitly), GetAlpha, SetAlpha, HookScript; events
-- NAME_PLATE_CREATED (namePlateFrame), NAME_PLATE_UNIT_ADDED and _REMOVED (unitToken), FORBIDDEN_NAME_PLATE_CREATED,
-- FORBIDDEN_NAME_PLATE_UNIT_ADDED and _REMOVED, PLAYER_TARGET_CHANGED, ADDON_ACTION_BLOCKED and ADDON_ACTION_FORBIDDEN
-- (isTainted, function), PLAYER_ENTERING_WORLD, PLAYER_REGEN_DISABLED and _ENABLED, GROUP_ROSTER_UPDATE.
--
--   P14  Read only. While `/atwp watch on` is set, every nameplate is read at NAME_PLATE_UNIT_ADDED and then once a
--        second while it stays, in and out of combat: the kind questions of SPEC-10 2.1 (and what kind of unit they
--        make: enemy, friendly, player, personal, widgets, object, unknown with its reason), the parts of 2.2 as kinds
--        of answer (the reaction, classification, UnitIsBossMob, level and raid marker with their value when readable,
--        never the name, the GUID, the health, a spell name or a duration), the C_Secrets predictions, and the game's
--        frames: GetNamePlateForUnit, IsForbidden and both returns of IsProtected of the base frame and of its
--        UnitFrame (read with rawget), inside and outside InCombatLockdown. The plate events, the forbidden plate
--        events (only counted) and, at PLAYER_TARGET_CHANGED, whether the target has a plate frame are counted from the
--        login. `/atwp run P14` reads every nameplate token now (also with the watch off) and proposes the verdict.
--
--   P14 hide (opt-in, written to a game frame): `/atwp run P14 hide` does on the enemy plates exactly what M14.4 will
--        do (SPEC-10 5.1-5.2) for 60 s and then undoes it by itself (`/atwp run P14 stop` ends it earlier):
--        UnitFrame:SetAlpha(0), the guard's two hooks (hooksecurefunc on the UnitFrame's SetAlpha and HookScript
--        "OnShow", once per frame), SetAlpha(1) at the end and at every NAME_PLATE_UNIT_REMOVED. It counts the calls
--        that worked or failed, ADDON_ACTION_BLOCKED/FORBIDDEN naming the probe, how often the guard had to hide a frame
--        again, the frames reused from the pool that arrived hidden, and whether a new target sits on a hidden plate.
--
-- Never done here: SetParent, ClearAllPoints, SetPoint, Hide, Show, SetShown, UnregisterAllEvents, a field written on a
-- game frame, a hook on a global function of the game, a CVar read or written (PRB-04). The only writes to a game frame
-- are SetAlpha(0)/SetAlpha(1) and the two hooks, all between "trial: begin" and "trial: end" below;
-- tools/check_probe.py fails otherwise. The game's taint log is turned on by the owner by hand (docs/spike/README.md).
-- Secret values (PRB-02): every answer goes through Probe.Describe first; a secret is only counted as "secret". Frames
-- are compared only with frames (tables), never with a value of the game. Everything saved is bounded.

local ADDON_NAME, Probe = ...

local IsSecret, Describe, Call = Probe.IsSecret, Probe.Describe, Probe.Call
local out = Probe.Print
local H = Probe.helpers
local now, store, stamp, contextKey, elapsed = H.now, H.store, H.stamp, H.contextKey, H.elapsed
local bump, sortedKeys, countsText, bumpCapped, sub, keep = H.bump, H.sortedKeys, H.countsText, H.bumpCapped, H.sub,
    H.keep

local PLATES = 40         -- nameplate1-40
local LOG_PLATES = 60     -- plate lines in the log per context: the first reading of a mob and every change of kind
local MAX_KEYS = 12       -- keys of a capped table
local TRIAL = 60          -- seconds the alpha trial lasts before it undoes itself
local LEAK = 5            -- SPEC-10 5.3, Plates.LEAK: more returns than this in LEAK_WINDOW s for one plate is a leak
local LEAK_WINDOW = 10
local HIDDEN, SHOWN = 0, 1
local REQUIRED = { "solo", "party", "dungeon" }
local WORLD = { solo = true, party = true }

-- The kind questions of SPEC-10 2.1, in order. `self` first: UnitCanAttack("player", t); `other` second.
local KIND_QUESTIONS = {
    { key = "exists", name = "UnitExists", n = 1 },
    { key = "self", name = "UnitIsUnit", other = "player", n = 2 },
    { key = "widgets", name = "UnitNameplateShowsWidgetsOnly", n = 3 },
    { key = "object", name = "UnitIsGameObject", n = 4 },
    { key = "player", name = "UnitIsPlayer", n = 5 },
    { key = "controlled", name = "UnitPlayerControlled", n = 5 },
    { key = "attack", name = "UnitCanAttack", self = "player", n = 6 },
    { key = "reaction", name = "UnitReaction", other = "player", n = 7 },
}
-- The parts of SPEC-10 2.2 (only the kind of their answer is kept; `value` marks those kept with their value).
local PARTS = {
    { key = "tapped", name = "UnitIsTapDenied" },
    { key = "class", name = "UnitClassification", value = true },
    { key = "boss", name = "UnitIsBossMob", value = true },
    { key = "level", name = "UnitLevel", value = true },
    { key = "name", name = "UnitName" },
    { key = "guid", name = "UnitGUID" },
    { key = "health", name = "UnitHealth", extra = false },
    { key = "healthMax", name = "UnitHealthMax" },
    { key = "marker", name = "GetRaidTargetIndex", value = true },
    { key = "combat", name = "UnitAffectingCombat" },
    { key = "castDuration", name = "UnitCastingDuration" },
    { key = "channelDuration", name = "UnitChannelDuration" },
}
-- UnitCastingInfo / UnitChannelInfo: the kind of the name (is there a cast?) and of notInterruptible (8th / 7th).
local CASTS = {
    { key = "cast", name = "UnitCastingInfo", lock = 8 },
    { key = "channel", name = "UnitChannelInfo", lock = 7 },
}
local PREDICTIONS = {
    { key = "identity", name = "ShouldUnitIdentityBeSecret" },
    { key = "healthMax", name = "ShouldUnitHealthMaxBeSecret" },
    { key = "casting", name = "ShouldUnitSpellCastingBeSecret" },
    { key = "comparison", name = "ShouldUnitComparisonBeSecret", other = "player" },
    { key = "compareTarget", name = "CanCompareUnitTokens", other = "target" },
}
local CLASSES = { normal = true, elite = true, rare = true, rareelite = true, worldboss = true, trivial = true,
    minus = true }

local function watching()
    return Probe.DB().watch == true
end

----------------------------------------------------------------------------------------------------------------------
-- Answers
----------------------------------------------------------------------------------------------------------------------

--- Kind of what a call returned ("missing", "error", "secret", "nil", "boolean", "number", "string", "table"...) and
--- the readable value of a boolean or a number (Probe.Describe). Texts are never returned.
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
    elseif q.extra ~= nil then
        return Call(fn, unit, q.extra)
    end
    return Call(fn, unit)
end

--- "yes"/"no" for a readable boolean, otherwise the kind.
local function yesNo(kind, value)
    if kind == "boolean" then
        return value and "yes" or "no"
    end
    return kind
end

--- Why an answer leaves the unit unknown: "secret", "missing" or "no-answer" (nil, error, another kind).
local function unknownReason(kind)
    if kind == "secret" or kind == "missing" then
        return kind
    end
    return "no-answer"
end

--- The kind questions of SPEC-10 2.1 for one token: the kinds and readable values of the answers.
local function askKind(token)
    local kinds, values = {}, {}
    for _, q in ipairs(KIND_QUESTIONS) do
        local kind, value = kindOf(ask(q, token))
        kinds[q.key], values[q.key] = kind, value
    end
    return kinds, values
end

--- What SPEC-10 2.1 makes of the answers: the coarse kind ("enemy", "friendly", "player", "personal", "widgets",
--- "object", "unknown", "gone") and the detailed one ("enemy hostile", "unknown secret q2"...). The first known answer
--- that decides closes the question; the first unknown one makes the unit unknown.
local function unitKind(kinds, values)
    if kinds.exists ~= "boolean" then
        return "unknown", "unknown " .. unknownReason(kinds.exists) .. " q1"
    end
    if not values.exists then
        return "gone", "gone"
    end
    for _, step in ipairs({ { "self", "personal", 2 }, { "widgets", "widgets", 3 }, { "object", "object", 4 } }) do
        local key, kind, n = step[1], step[2], step[3]
        if kinds[key] ~= "boolean" then
            return "unknown", "unknown " .. unknownReason(kinds[key]) .. " q" .. n
        end
        if values[key] then
            return kind, kind
        end
    end
    local p, c = kinds.player, kinds.controlled
    if (p == "boolean" and values.player) or (c == "boolean" and values.controlled) then
        return "player", "player"
    end
    if p ~= "boolean" or c ~= "boolean" then
        return "unknown", "unknown " .. unknownReason(p ~= "boolean" and p or c) .. " q5"
    end
    if kinds.attack ~= "boolean" then
        return "unknown", "unknown " .. unknownReason(kinds.attack) .. " q6"
    end
    if not values.attack then
        return "friendly", "friendly"
    end
    if kinds.reaction ~= "number" then
        return "enemy", "enemy reaction " .. kinds.reaction
    end
    if values.reaction >= 5 then
        return "friendly", "friendly"
    elseif values.reaction == 4 then
        return "enemy", "enemy neutral"
    end
    return "enemy", "enemy hostile"
end

--- Field `name` of a game frame and a call of it with the frame, both inside pcall. ok, ...results.
local function method(frame, name, ...)
    local found, fn = pcall(function()
        return frame[name]
    end)
    if not found or type(fn) ~= "function" then
        return false, "API missing"
    end
    return Call(fn, frame, ...)
end

--- "frame", "nil", "secret", "error", "missing" or another type for what should be a frame.
local function frameKind(ok, f)
    if not ok then
        return f == "API missing" and "missing" or "error"
    end
    if IsSecret(f) then
        return "secret"
    end
    if f == nil then
        return "nil"
    end
    return type(f) == "table" and "frame" or type(f)
end

--- The base plate frame of a token (never a forbidden one) and its UnitFrame, read with rawget: kinds and frames.
local function plateFrames(token)
    local ok, frame = Call(Probe.API("C_NamePlate", "GetNamePlateForUnit"), token, false)
    local baseKind = frameKind(ok, frame)
    if baseKind ~= "frame" then
        return baseKind
    end
    local okField, unitFrame = pcall(rawget, frame, "UnitFrame")
    local unitKind = frameKind(okField, unitFrame)
    return baseKind, frame, unitKind, unitKind == "frame" and unitFrame or nil
end

local function lockdown()
    local kind, value = kindOf(Call(Probe.API("C_RestrictedActions", "InCombatLockdown")))
    return yesNo(kind, value)
end

----------------------------------------------------------------------------------------------------------------------
-- Context and saved counters
----------------------------------------------------------------------------------------------------------------------

local plates = {}          -- token -> { mob, detail } (memory only)
local seenMobs = {}        -- context key -> { ["<mob n>"] = true } (memory only)
local ticking = false
local ctxCache = { at = nil }

local function isPlateToken(token)
    return not IsSecret(token) and type(token) == "string" and token:find("^nameplate%d+$") ~= nil
end

--- The context of the readings, stamped in the P14 log when it changes (at most once a second).
local function context()
    local t = now() or 0
    if not ctxCache.at or t - ctxCache.at >= 1 then
        local c = stamp("P14")
        ctxCache.key, ctxCache.code, ctxCache.at = contextKey(c), c.code, t
        ctxCache.combat = c.combat == "yes"
    end
    return ctxCache.key, ctxCache.code, ctxCache.combat
end

local function stats(key, code, combat)
    local s = store("p14")
    s.stats = s.stats or {}
    local st = s.stats[key]
    if not st then
        st = { code = code, combat = combat and true or false, reads = 0, mobs = 0, logged = 0 }
        s.stats[key] = st
    end
    return st
end

local function current()
    local key, code, combat = context()
    return stats(key, code, combat), key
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

----------------------------------------------------------------------------------------------------------------------
-- Reading a plate
----------------------------------------------------------------------------------------------------------------------

--- The frames of a reading, counted per coarse kind of unit: found or not, forbidden, protected, with lockdown.
local function noteFrames(fr, token, lock)
    local baseKind, frame, unitFrameKind, unitFrame = plateFrames(token)
    bump(fr, "plate " .. baseKind)
    if not frame then
        return baseKind
    end
    local suffix = " (lockdown " .. lock .. ")"
    bump(fr, "base forbidden " .. yesNo(kindOf(method(frame, "IsForbidden"))))
    local ok, protected, explicit = method(frame, "IsProtected")
    bump(fr, "base protected " .. yesNo(kindOf(ok, protected)) .. "/" .. yesNo(kindOf(ok, explicit)) .. suffix)
    bump(fr, "UnitFrame " .. unitFrameKind)
    if unitFrame then
        bump(fr, "UnitFrame forbidden " .. yesNo(kindOf(method(unitFrame, "IsForbidden"))))
        ok, protected, explicit = method(unitFrame, "IsProtected")
        bump(fr, "UnitFrame protected " .. yesNo(kindOf(ok, protected)) .. "/" .. yesNo(kindOf(ok, explicit)) ..
            suffix)
    end
    return baseKind
end

local function answerValue(part, kind, value, raw)
    if kind == "string" and part == "class" then
        return CLASSES[raw] and raw or "other"
    elseif kind == "number" and part == "level" then
        return value == -1 and "-1" or "number"
    elseif kind == "number" and part == "marker" then
        return tostring(value)
    elseif kind == "boolean" then
        return value and "yes" or "no"
    end
    return kind
end

local function readPlate(token, trigger, key, code, inst, lock)
    local st = stats(key, code, ctxCache.combat)
    local kinds, values = askKind(token)
    local coarse, detail = unitKind(kinds, values)
    st.reads = st.reads + 1
    bump(sub(st, "units"), detail)

    local byKind = sub(sub(st, "kinds"), coarse)
    for _, q in ipairs(KIND_QUESTIONS) do
        local text = kinds[q.key]
        if q.key == "reaction" and text == "number" then
            text = tostring(values.reaction)
        end
        bump(sub(byKind, q.key), text)
    end
    -- The plates of mobs that reach question 6 (questions 2-5 answered "no"): the verdict reads their questions 6, 7.
    local reached = values.exists == true
    for _, k in ipairs({ "self", "widgets", "object", "player", "controlled" }) do
        reached = reached and kinds[k] == "boolean" and not values[k]
    end
    if reached then
        local npc = sub(st, "npc")
        bump(sub(npc, "attack"), kinds.attack)
        bump(sub(npc, "reaction"), kinds.reaction)
    end
    if coarse == "gone" then
        plates[token] = nil
        return coarse
    end

    local answers = {}
    for _, q in ipairs(PARTS) do
        local ok, v = ask(q, token)
        local kind, value = kindOf(ok, v)
        local text = q.value and answerValue(q.key, kind, value, kind == "string" and v or nil) or kind
        answers[q.key] = text
        bumpCapped(sub(byKind, q.key), text, MAX_KEYS)
    end
    for _, q in ipairs(CASTS) do
        local results = { Call(rawget(_G, q.name), token) }
        local kind = kindOf(results[1], results[2])
        bump(sub(byKind, q.key), kind)
        if kind == "string" or kind == "secret" then
            bump(sub(byKind, q.key .. "Lock"), yesNo(Describe(results[q.lock + 1])))
        end
    end
    for _, q in ipairs(PREDICTIONS) do
        local ok, v = Call(Probe.API("C_Secrets", q.name), token, q.other)
        bump(sub(sub(st, "predictions"), q.key), yesNo(kindOf(ok, v)))
    end
    if coarse == "enemy" or coarse == "unknown" then
        bumpCapped(sub(st, "pairs"), answers.class .. " boss " .. answers.boss .. " in " .. inst, MAX_KEYS)
    end
    local frameAnswer = noteFrames(sub(sub(st, "frames"), coarse), token, lock)

    local mob = Probe.Mob(token)
    if mob ~= "<mob ?>" and not mob:find("^<player") then
        seenMobs[key] = seenMobs[key] or {}
        if not seenMobs[key][mob] then
            seenMobs[key][mob] = true
            st.mobs = st.mobs + 1
        end
    end
    local plate = plates[token] or {}
    plates[token] = plate
    local changed = plate.mob ~= mob or plate.detail ~= detail
    plate.mob, plate.detail = mob, detail
    if changed and st.logged < LOG_PLATES then
        st.logged = st.logged + 1
        Probe:Log("P14", string.format("t=%.1f %s %s [%s] %s; class %s, boss %s, level %s, marker %s, tapped %s, " ..
            "combat %s; name %s, health %s; plate %s, lockdown %s", elapsed("P14"), token, mob, trigger, detail,
            answers.class, answers.boss, answers.level, answers.marker, answers.tapped, answers.combat, answers.name,
            answers.health, frameAnswer, lock))
    end
    return coarse
end

local function instanceType()
    local ok, _, kind = Call(rawget(_G, "IsInInstance"))
    if ok and not IsSecret(kind) and type(kind) == "string" and kind:find("^%a+$") then
        return kind:sub(1, 12)
    end
    return ok and Describe(kind) or "error"
end

--- Reads the plates known now (in and out of combat) and the size the game gives its plates.
local function readAll(trigger)
    local key, code = context()
    local st = stats(key, code, ctxCache.combat)
    local inst, lock = instanceType(), lockdown()
    local tokens = {}
    for token in pairs(plates) do
        tokens[#tokens + 1] = token
    end
    table.sort(tokens)
    for _, token in ipairs(tokens) do
        readPlate(token, trigger, key, code, inst, lock)
    end
    local ok, w, h = Call(Probe.API("C_NamePlate", "GetNamePlateSize"))
    local wk, wv = kindOf(ok, w)
    local hk, hv = kindOf(ok, h)
    bumpCapped(sub(st, "size"), (wk == "number" and hk == "number") and (math.floor(wv + 0.5) .. "x" ..
        math.floor(hv + 0.5)) or (wk .. "x" .. hk), 4)
    return #tokens
end

----------------------------------------------------------------------------------------------------------------------
-- trial: begin. The only code of the probe that writes to a game frame: SetAlpha(0)/SetAlpha(1) on the UnitFrame of
-- an enemy plate and the guard's two hooks (SPEC-10 5.1-5.2). tools/check_probe.py keeps them inside this section.
----------------------------------------------------------------------------------------------------------------------

local owned = setmetatable({}, { __mode = "k" })   -- UnitFrame -> { token, returns = {times}, leaked } while hidden
local hooked = setmetatable({}, { __mode = "k" })  -- UnitFrame -> true once its two hooks are in place
local touched = setmetatable({}, { __mode = "k" }) -- UnitFrame -> true once the trial hid it (for the pool check)
local byToken = {}                                 -- token -> UnitFrame hidden for it
local reentry = false
local trial                                        -- { at, key, code, hidden, ended } while the trial runs
local maxReturns = 0

local function trialStats()
    local st = current()
    return sub(st, "trial")
end

--- The one place that writes the alpha of a game frame: 0 (HIDDEN) or 1 (SHOWN), counted with the lockdown.
local function setAlpha(unitFrame, alpha, why)
    reentry = true
    local ok = method(unitFrame, "SetAlpha", alpha == HIDDEN and HIDDEN or SHOWN)
    reentry = false
    bump(trialStats(), string.format("%s %s (lockdown %s)", why, ok and "ok" or "error", lockdown()))
    return ok
end

local function noteReturn(unitFrame, how)
    local rec = owned[unitFrame]
    if not rec then
        return
    end
    bump(trialStats(), "returns " .. how)
    local t = now() or 0
    local list = rec.returns
    list[#list + 1] = t
    while list[1] and t - list[1] > LEAK_WINDOW do
        table.remove(list, 1)
    end
    if #list > maxReturns then
        maxReturns = #list
        store("p14").maxReturns = maxReturns
    end
    if #list > LEAK and not rec.leaked then
        rec.leaked = true
        bump(trialStats(), "leaks")
        Probe:Log("P14", string.format("t=%.1f trial: %s returned %d times in %d s (leak)", elapsed("P14"), rec.token,
            #list, LEAK_WINDOW))
    end
    setAlpha(unitFrame, HIDDEN, "rehide")
end

-- The guard (SPEC-10 5.2): a game call of SetAlpha or an OnShow on a frame the trial holds hidden hides it again.
local function guardAlpha(unitFrame, alpha)
    if reentry or not owned[unitFrame] then
        return
    end
    if not IsSecret(alpha) and alpha == HIDDEN then
        return
    end
    noteReturn(unitFrame, "SetAlpha")
end

local function guardShow(unitFrame)
    if reentry or not owned[unitFrame] then
        return
    end
    noteReturn(unitFrame, "OnShow")
end

--- Hides the game's UnitFrame of an enemy plate; the reason it was skipped otherwise.
local function hide(token)
    if byToken[token] then
        return "already"
    end
    local baseKind, frame, unitFrameKind, unitFrame = plateFrames(token)
    if not frame then
        return "no-frame " .. baseKind
    end
    if not unitFrame then
        return "no-frame UnitFrame " .. unitFrameKind
    end
    local f1, forbidden1 = method(frame, "IsForbidden")
    local f2, forbidden2 = method(unitFrame, "IsForbidden")
    if not f1 or not f2 or IsSecret(forbidden1) or IsSecret(forbidden2) then
        return "error"
    end
    if forbidden1 or forbidden2 then
        return "forbidden"
    end
    if not hooked[unitFrame] then
        hooked[unitFrame] = true
        local okHook = Call(rawget(_G, "hooksecurefunc"), unitFrame, "SetAlpha", guardAlpha)
        local okScript = method(unitFrame, "HookScript", "OnShow", guardShow)
        bump(trialStats(), "hooks " .. (okHook and "ok" or "error") .. "/" .. (okScript and "ok" or "error"))
    end
    owned[unitFrame] = { token = token, returns = {} }
    byToken[token] = unitFrame
    touched[unitFrame] = true
    if setAlpha(unitFrame, HIDDEN, "hide") then
        trial.hidden = trial.hidden + 1
        return "hidden"
    end
    owned[unitFrame], byToken[token] = nil, nil
    return "error"
end

local function restore(token, why)
    local unitFrame = byToken[token]
    if not unitFrame then
        return
    end
    byToken[token] = nil
    owned[unitFrame] = nil -- first: the guard leaves the frame alone from now on
    setAlpha(unitFrame, SHOWN, why)
end

local function tryHide(token)
    local kinds, values = askKind(token)
    local coarse = unitKind(kinds, values)
    local result = coarse == "enemy" and hide(token) or ("not enemy (" .. coarse .. ")")
    bumpCapped(trialStats(), "plate " .. result, MAX_KEYS + 8)
    return result
end

local function stopTrial(why)
    Probe.Cancel("P14-trial")
    if not trial then
        return
    end
    local tokens = {}
    for token in pairs(byToken) do
        tokens[#tokens + 1] = token
    end
    table.sort(tokens)
    for _, token in ipairs(tokens) do
        restore(token, "restore")
    end
    local t = now() or trial.at
    local text = string.format("trial ended (%s) after %.0f s in %s: %d plates hidden, %d restored now, " ..
        "most returns of one plate in %d s %d", why, t - trial.at, trial.key, trial.hidden, #tokens, LEAK_WINDOW,
        maxReturns)
    local s = store("p14")
    s.trials = s.trials or {}
    keep(s.trials, text, 20)
    Probe:Log("P14", text)
    out("P14 " .. text)
    trial = nil
end

--- Every second during the trial: does each hidden frame still have alpha 0? (An animation changes the alpha
--- without calling SetAlpha, so the hook would not see it.)
local function checkHeld()
    for unitFrame, rec in pairs(owned) do
        local kind, value = kindOf(method(unitFrame, "GetAlpha"))
        if kind == "number" and value == HIDDEN then
            bump(trialStats(), "tick held")
        elseif kind == "number" then
            bump(trialStats(), "tick lost")
            noteReturn(unitFrame, "tick")
        else
            bump(trialStats(), "tick alpha " .. kind)
        end
        bump(trialStats(), rec.leaked and "tick on a leaked plate" or "tick on a hidden plate")
    end
end

local function startTrial()
    if trial then
        out(string.format("P14 trial already running: %.0f s left (/atwp run P14 stop ends it)",
            trial.ends - (now() or trial.ends)))
        return
    end
    local key, code = context()
    local t = now() or 0
    trial = { at = t, ends = t + TRIAL, key = key, code = code, hidden = 0 }
    maxReturns = 0
    bump(trialStats(), "started")
    Probe.After("P14-trial", TRIAL, function()
        stopTrial("time")
    end)
    local n = 0
    for i = 1, PLATES do
        local token = "nameplate" .. i
        local ok, exists = Call(rawget(_G, "UnitExists"), token)
        if ok and not IsSecret(exists) and exists then
            plates[token] = plates[token] or {}
            if tryHide(token) == "hidden" then
                n = n + 1
            end
        end
    end
    Probe:Log("P14", string.format("t=%.1f trial started in %s: %d enemy plates hidden for %d s", elapsed("P14"),
        key, n, TRIAL))
    out(string.format("P14 trial: %d enemy plates hidden for %d s. Click a hidden plate, pull, look for game plates; " ..
        "/atwp run P14 stop ends it", n, TRIAL))
end

--- At NAME_PLATE_UNIT_ADDED: a frame the trial hid before, reused by the game's pool, arrives with which alpha?
local function poolCheck(st, token)
    local _, _, _, unitFrame = plateFrames(token)
    if not unitFrame or not touched[unitFrame] or owned[unitFrame] then
        return
    end
    local kind, value = kindOf(method(unitFrame, "GetAlpha"))
    if kind == "number" then
        bump(sub(st, "pool"), value == HIDDEN and "arrived hidden" or "arrived shown")
    else
        bump(sub(st, "pool"), "alpha " .. kind)
    end
end

----------------------------------------------------------------------------------------------------------------------
-- trial: end
----------------------------------------------------------------------------------------------------------------------

local function tick()
    local reading = watching()
    if not reading and not trial then
        Probe.Cancel("P14")
        ticking = false
        return
    end
    if reading then
        readAll("tick")
    end
    if trial then
        checkHeld()
    end
end

local function startTicks()
    if not ticking and (watching() or trial) then
        ticking = Probe.Every("P14", 1, tick) and true or false
    end
end

----------------------------------------------------------------------------------------------------------------------
-- Events
----------------------------------------------------------------------------------------------------------------------

local function countEvent(name, token)
    local st, key = current()
    bump(sub(st, "events"), name)
    if token ~= false then
        bump(sub(st, "payload"), name .. " " .. payloadKind(token))
    end
    return st, key
end

Probe:On("NAME_PLATE_UNIT_ADDED", function(token)
    local st, key = countEvent("added", token)
    if not isPlateToken(token) then
        return
    end
    plates[token] = {}
    local baseKind, _, unitFrameKind = plateFrames(token)
    bump(sub(st, "atAdd"), baseKind == "frame" and ("UnitFrame " .. unitFrameKind) or ("plate " .. baseKind))
    poolCheck(st, token)
    if watching() then
        readPlate(token, "added", key, ctxCache.code, instanceType(), lockdown())
    end
    if trial then
        tryHide(token)
    end
    startTicks()
end)

Probe:On("NAME_PLATE_UNIT_REMOVED", function(token)
    countEvent("removed", token)
    if isPlateToken(token) then
        plates[token] = nil
        restore(token, "restore at removal")
    end
end)

Probe:On("NAME_PLATE_CREATED", function(frame)
    local st = countEvent("created", false)
    local kind = frameKind(true, frame)
    local text = "frame " .. kind
    if kind == "frame" then
        local ok, unitFrame = pcall(rawget, frame, "UnitFrame")
        text = "UnitFrame " .. frameKind(ok, unitFrame)
    end
    bump(sub(st, "created"), text)
end)

-- The forbidden plates (friendly plates in instances, for example) are only counted.
for _, event in ipairs({ "FORBIDDEN_NAME_PLATE_CREATED", "FORBIDDEN_NAME_PLATE_UNIT_ADDED",
    "FORBIDDEN_NAME_PLATE_UNIT_REMOVED" }) do
    local name = "forbidden " .. event:match("_([%a]+)$"):lower()
    Probe:On(event, function()
        countEvent(name, false)
    end)
end

Probe:On("PLAYER_TARGET_CHANGED", function()
    local st = countEvent("target", false)
    local baseKind, _, _, unitFrame = plateFrames("target")
    local text = "plate " .. baseKind
    if trial then
        if unitFrame and owned[unitFrame] then
            text = text .. ", hidden by the trial"
            bump(sub(st, "trial"), "target on a hidden plate")
        else
            text = text .. ", not hidden"
        end
    end
    bump(sub(st, "target"), text)
end)

-- ADDON_ACTION_BLOCKED / ADDON_ACTION_FORBIDDEN: who was blamed and the function; never another name.
local function onAction(short, isTainted, fnName)
    local who
    if IsSecret(isTainted) then
        who = "secret"
    elseif isTainted == ADDON_NAME then
        who = "probe"
    elseif type(isTainted) == "string" and isTainted ~= "" then
        who = "other addon"
    else
        who = "none"
    end
    local name = "secret"
    if not IsSecret(fnName) then
        name = (type(fnName) == "string" and fnName:match("^[%w_%.:]+$")) and fnName:sub(1, 64) or "other"
    end
    local st = current()
    local entry = string.format("%s %s %s (lockdown %s, %s)", short, who, name, lockdown(),
        trial and "trial" or "no trial")
    bumpCapped(sub(st, "actions"), entry, MAX_KEYS)
    if who == "probe" then
        Probe:Log("P14", string.format("t=%.1f %s", elapsed("P14"), entry))
    end
end
Probe:On("ADDON_ACTION_BLOCKED", function(isTainted, fnName)
    onAction("blocked", isTainted, fnName)
end)
Probe:On("ADDON_ACTION_FORBIDDEN", function(isTainted, fnName)
    onAction("forbidden", isTainted, fnName)
end)

Probe:On("PLAYER_REGEN_DISABLED", function()
    ctxCache.at = nil
    if trial then
        bump(trialStats(), "pulls during the trial")
    end
end)
Probe:On("PLAYER_REGEN_ENABLED", function()
    ctxCache.at = nil
end)
Probe:On("PLAYER_ENTERING_WORLD", function()
    stopTrial("loading screen")
    plates = {}
    ctxCache.at = nil
    startTicks()
end)
Probe:On("GROUP_ROSTER_UPDATE", function()
    ctxCache.at = nil
end)

-- /atwp note P14 taint none | taint seen | click no: what the owner saw (the taint log, a click on a hidden plate).
table.insert(Probe.noteHooks, function(id, text)
    if id ~= "P14" or IsSecret(text) or type(text) ~= "string" then
        return
    end
    local lower = text:lower()
    local owner = sub(store("p14"), "owner")
    if lower:find("^%s*taint%s+none") then
        owner.taint = "none"
    elseif lower:find("^%s*taint") then
        owner.taint = "seen"
    elseif lower:find("^%s*click%s+no") then
        owner.click = "no"
    elseif lower:find("^%s*click") then
        owner.click = "yes"
    end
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

local function codeOf(st)
    return st.code == "solo-combat" and "solo" or tostring(st.code)
end

local function lockOf(text)
    return text:find("%(lockdown yes") and "in" or "out"
end

--- Per context code: readings, questions 6 and 7 on mobs, enemy frames, and the trial counters.
local function byCode()
    local codes = {}
    for _, st in pairs(store("p14").stats or {}) do
        local code = codeOf(st)
        local c = codes[code] or { reads = 0, npc = {}, units = {}, enemyFrames = {}, trial = {}, actions = {},
            hides = { out = 0, ["in"] = 0 }, hideErrors = { out = 0, ["in"] = 0 }, probeBlocks = { out = 0, ["in"] = 0 } }
        codes[code] = c
        c.reads = c.reads + (st.reads or 0)
        for _, k in ipairs({ "attack", "reaction" }) do
            local into = sub(c.npc, k)
            for kind, count in pairs((st.npc or {})[k] or {}) do
                bump(into, kind, count)
            end
        end
        for unit, count in pairs(st.units or {}) do
            bump(c.units, unit:match("^(%S+)"), count)
        end
        for text, count in pairs(((st.frames or {}).enemy) or {}) do
            if text:find("^plate ") then
                bump(c.enemyFrames, text:sub(7), count)
            end
        end
        for text, count in pairs(st.trial or {}) do
            bump(c.trial, text, count)
            if text:find("^hide ok") then
                c.hides[lockOf(text)] = c.hides[lockOf(text)] + count
            elseif text:find("^hide error") or text:find("^rehide error") then
                c.hideErrors[lockOf(text)] = c.hideErrors[lockOf(text)] + count
            end
        end
        for text, count in pairs(st.actions or {}) do
            if text:find("^%a+ probe ") and text:find(", trial%)$") then
                c.probeBlocks[lockOf(text)] = c.probeBlocks[lockOf(text)] + count
            end
        end
    end
    return codes
end

--- "good", "broken" (question 6 or 7 never readable on mobs) or "mixed" (readable, but not always).
local function judgeAnswers(c)
    local notes, broken, mixed = {}, false, false
    for _, k in ipairs({ "attack", "reaction" }) do
        local ok, bad = readable(c.npc[k], k)
        if ok == 0 then
            broken = true
            notes[#notes + 1] = k .. " never readable"
        elseif bad > 0 then
            mixed = true
            notes[#notes + 1] = string.format("%s not readable %d of %d", k, bad, ok + bad)
        end
    end
    return broken and "broken" or (mixed and "mixed" or "good"), table.concat(notes, ", ")
end

local function judge()
    local codes = byCode()
    local reads, seen = 0, {}
    for code, c in pairs(codes) do
        reads = reads + c.reads
        if c.reads > 0 then
            seen[#seen + 1] = code
        end
    end
    table.sort(seen)
    local s = store("p14")
    local owner = s.owner or {}
    local total = { hides = { out = 0, ["in"] = 0 }, errors = { out = 0, ["in"] = 0 }, blocks = { out = 0, ["in"] = 0 },
        hidden = 0, leaks = 0, clicks = 0, found = 0, missing = 0, returns = 0 }
    local trialCodes = {}
    for code, c in pairs(codes) do
        for _, side in ipairs({ "out", "in" }) do
            total.hides[side] = total.hides[side] + c.hides[side]
            total.errors[side] = total.errors[side] + c.hideErrors[side]
            total.blocks[side] = total.blocks[side] + c.probeBlocks[side]
        end
        if c.hides.out + c.hides["in"] > 0 then
            trialCodes[code] = true
        end
        total.hidden = total.hidden + (c.trial["plate hidden"] or 0)
        total.leaks = total.leaks + (c.trial.leaks or 0)
        total.clicks = total.clicks + (c.trial["target on a hidden plate"] or 0)
        for text, count in pairs(c.trial) do
            if text:find("^returns ") then
                total.returns = total.returns + count
            end
        end
        total.found = total.found + (c.enemyFrames.frame or 0)
        for kind, count in pairs(c.enemyFrames) do
            if kind ~= "frame" then
                total.missing = total.missing + count
            end
        end
    end
    if reads == 0 and total.hidden == 0 then
        return "todo", "no nameplate read yet: /atwp watch on, stand near mobs with the enemy nameplates shown, " ..
            "then /atwp run P14; then /atwp run P14 hide"
    end

    local parts, states = {}, {}
    for _, code in ipairs(seen) do
        local c = codes[code]
        local state, notes = judgeAnswers(c)
        states[code] = state
        parts[#parts + 1] = string.format("%s %s (reads %d; %s; enemy plate frames %s%s)", code, state, c.reads,
            countsText(c.units), countsText(c.enemyFrames), notes ~= "" and ("; " .. notes) or "")
    end
    local details = table.concat(parts, " | ") .. string.format(". Trial: hidden %d, alpha 0 ok %d out of / %d in " ..
        "lockdown, errors %d/%d, blocked or forbidden by the probe %d/%d, guard returns %d, leaks %d, most returns of " ..
        "one plate in %d s %d, target on a hidden plate %d; taint log %s; click %s.", total.hidden, total.hides.out,
        total.hides["in"], total.errors.out, total.errors["in"], total.blocks.out, total.blocks["in"], total.returns,
        total.leaks, LEAK_WINDOW, s.maxReturns or 0, total.clicks, owner.taint or "not noted", owner.click or "not noted")

    local allBroken = #seen > 0
    local anyBad = false
    for _, code in ipairs(seen) do
        if states[code] ~= "broken" then
            allBroken = false
        end
        if states[code] ~= "good" then
            anyBad = true
        end
    end
    -- Not supported (ADR 0023 point 6): no frame for the enemies, SetAlpha blocked or tainting, or leaks everywhere.
    local fatal = {}
    if total.found == 0 and total.missing > 0 then
        fatal[#fatal + 1] = "GetNamePlateForUnit never found an enemy plate frame"
    end
    if total.blocks.out > 0 or total.errors.out > 0 then
        fatal[#fatal + 1] = "hiding blocked or failed out of combat"
    end
    if owner.taint == "seen" then
        fatal[#fatal + 1] = "the taint log names the probe"
    end
    if total.hidden > 0 and total.leaks * 2 >= total.hidden then
        fatal[#fatal + 1] = "the game puts the alpha back on half or more of the hidden plates"
    end
    if allBroken then
        fatal[#fatal + 1] = "questions 6 or 7 never readable on mobs"
    end
    if #fatal > 0 then
        return "not supported", table.concat(fatal, "; ") .. ". " .. details
    end
    local partial = {}
    if anyBad then
        partial[#partial + 1] = "questions 6 or 7 not readable in some contexts"
    end
    if total.missing > 0 then
        partial[#partial + 1] = "some enemy plates without a frame"
    end
    if total.blocks["in"] > 0 or total.errors["in"] > 0 then
        partial[#partial + 1] = "hiding blocked or failed in combat only"
    end
    if total.leaks > 0 then
        partial[#partial + 1] = "some hidden plates leaked"
    end
    if owner.click == "no" then
        partial[#partial + 1] = "a click on a hidden plate did not select"
    end
    if #partial > 0 then
        return "partial", table.concat(partial, "; ") .. ". " .. details
    end
    local todo = {}
    local missing = {}
    for _, code in ipairs(REQUIRED) do
        if not states[code] then
            missing[#missing + 1] = code
        end
    end
    if #missing > 0 then
        todo[#todo + 1] = "readings in " .. table.concat(missing, ", ")
    end
    local world = false
    for code in pairs(WORLD) do
        world = world or trialCodes[code] == true
    end
    if not world then
        todo[#todo + 1] = "the trial in the open world"
    end
    if not trialCodes.dungeon then
        todo[#todo + 1] = "the trial in a dungeon"
    end
    if total.hides["in"] == 0 then
        todo[#todo + 1] = "a plate hidden in combat (pull during the trial)"
    end
    if total.clicks == 0 and owner.click ~= "yes" then
        todo[#todo + 1] = "a click on a hidden plate"
    end
    if not owner.taint then
        todo[#todo + 1] = "the taint log (/atwp note P14 taint none, or taint seen)"
    end
    if #todo > 0 then
        return "todo", "fine so far; still needed: " .. table.concat(todo, "; ") .. ". " .. details
    end
    return "supported", "kind questions readable, frames found, the alpha holds in and out of combat. " .. details
end

Probe:Register("P14", "Enemy nameplates: units, secrets and the game's plate frames", function(_, arg)
    elapsed("P14")
    local word = (not IsSecret(arg) and type(arg) == "string") and arg:lower():match("^%s*(%a*)") or ""
    if word == "hide" then
        startTrial()
        startTicks()
    elseif word == "stop" then
        if trial then
            stopTrial("stop")
        else
            out("P14: no trial running")
        end
    else
        -- A sweep of every token, as the registry of M14.3 does when it starts: plates may have come before the watch.
        for i = 1, PLATES do
            local token = "nameplate" .. i
            local ok, exists = Call(rawget(_G, "UnitExists"), token)
            if ok and not IsSecret(exists) and exists and not plates[token] then
                plates[token] = {}
            end
        end
        local n = readAll("run")
        out(string.format("P14 now: %d nameplates read [%s]%s", n, (context()),
            trial and string.format(", trial running (%d hidden)", trial.hidden) or ""))
        startTicks()
    end
    return judge()
end)

----------------------------------------------------------------------------------------------------------------------
-- Export and reset
----------------------------------------------------------------------------------------------------------------------

local function kindsLine(t)
    local parts = {}
    for _, k in ipairs(sortedKeys(t)) do
        parts[#parts + 1] = k .. " " .. countsText(t[k])
    end
    return table.concat(parts, "; ")
end

table.insert(Probe.exportHooks, function()
    local lines = { "-- P14 per context" }
    local s = store("p14")
    for _, key in ipairs(sortedKeys(s.stats)) do
        local st = s.stats[key]
        lines[#lines + 1] = string.format("%s: reads %d, mobs %d; events %s; payload %s; units %s", key, st.reads or 0,
            st.mobs or 0, countsText(st.events), countsText(st.payload), countsText(st.units))
        for _, kind in ipairs(sortedKeys(st.kinds)) do
            lines[#lines + 1] = string.format("%s answers, %s: %s", key, kind, kindsLine(st.kinds[kind]))
        end
        if st.npc then
            lines[#lines + 1] = key .. " answers, plates of mobs: " .. kindsLine(st.npc)
        end
        if st.predictions then
            lines[#lines + 1] = key .. " predictions: " .. kindsLine(st.predictions)
        end
        if st.pairs then
            lines[#lines + 1] = key .. " classification, boss, instance: " .. countsText(st.pairs)
        end
        for _, kind in ipairs(sortedKeys(st.frames)) do
            lines[#lines + 1] = string.format("%s frames, %s: %s", key, kind, countsText(st.frames[kind]))
        end
        if st.atAdd or st.created or st.size or st.pool then
            lines[#lines + 1] = string.format("%s at added %s; created %s; plate size %s; pool %s", key,
                countsText(st.atAdd), countsText(st.created), countsText(st.size), countsText(st.pool))
        end
        if st.target then
            lines[#lines + 1] = key .. " target: " .. countsText(st.target)
        end
        if st.trial then
            lines[#lines + 1] = key .. " trial: " .. countsText(st.trial)
        end
        if st.actions then
            lines[#lines + 1] = key .. " actions: " .. countsText(st.actions)
        end
    end
    lines[#lines + 1] = string.format("P14 trials (most returns of one plate in %d s: %s); owner: %s", LEAK_WINDOW,
        tostring(s.maxReturns or 0), countsText(s.owner))
    for _, text in ipairs(s.trials or {}) do
        lines[#lines + 1] = "    " .. text
    end
    return lines
end)

table.insert(Probe.resetHooks, function()
    stopTrial("reset") -- the frames are given back before the counters go
    Probe.DB().p14 = nil
    seenMobs, maxReturns = {}, 0
    ctxCache.at = nil
    for _, p in pairs(plates) do
        p.mob, p.detail = nil, nil
    end
end)
