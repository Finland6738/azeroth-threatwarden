-- Mock client, part: the character's spells and their cooldowns (M16.3, SPEC-04 §9.1 F1-F8). Threatwarden's own.
--
-- Imitates: UnitClassBase, C_SpellBook.IsSpellKnown, IsPlayerSpell, C_Spell.DoesSpellExist, C_Spell.GetSpellName,
-- C_Spell.GetSpellTexture, C_Spell.GetSpellCooldownDuration (a duration object with HasSecretValues, IsZero and GetRemainingDuration),
-- C_Spell.IsSpellUsable, C_Spell.IsSpellInRange; the events SPELLS_CHANGED, LEARNED_SPELL_IN_SKILL_LINE,
-- PLAYER_LEVEL_UP, PLAYER_TALENT_UPDATE, SPELL_UPDATE_COOLDOWN, SPELL_UPDATE_USABLE, UPDATE_SHAPESHIFT_FORM are fired by
-- the tests (Mock.Fire).
-- Dump (../WoW-Addons/docs/api.json, build 70170): system Unit (UnitClassBase(unit) -> classFilename, classID), Spell
-- (DoesSpellExist -> spellExists; GetSpellName -> name, nil when not found; GetSpellTexture -> iconID, originalIconID,
-- conditionalIconID; GetSpellCooldownDuration(spellIdentifier, ignoreGCD = false) -> LuaDurationObject;
-- IsSpellUsable -> isUsable, insufficientPower; IsSpellInRange(spellIdentifier, targetUnit) -> inRange nilable),
-- SpellBook (IsSpellKnown(spellID, spellBank = Player) -> isKnown), LuaDurationObjectAPI (HasSecretValues, IsZero, GetRemainingDuration);
-- IsPlayerSpell among the globals. Which call says "known" for a lower rank, and what is secret where, is [probe P15].
--
-- The class is Mock.player.class (40_client.lua). The spells (kept across Mock.Reload):
--   Mock.spells.Learn(id, ...)          the character knows these identifiers (no rank logic: each id on its own)
--   Mock.spells.Forget(id, ...)
--   Mock.spells.Cooldown(id, seconds)   the spell is on cooldown for `seconds` of the mock clock (0: ready)
--   Mock.spells.Unusable(id, true)      IsSpellUsable answers false (a wrong stance or form, no resource)
--   Mock.spells.Missing(id, true)       the identifier does not exist on this client (DoesSpellExist false, no name)
--   Mock.spells.range                   IsSpellInRange: true (default), false, or "nil"
--   Mock.spells.Answer(question, mode [, id])   a question answers otherwise, for every id or for one; mode nil goes
--       back to the plain answer. Questions and modes:
--         class      "secret", "nil", "error", "other" (a class the table does not know)
--         known      "secret", "nil", "error", "number" (1, not a boolean)
--         exists, usable, range   "secret", "nil", "error"
--         name, icon "secret", "nil", "error"
--         cooldown   "secret" (the object itself is secret), "values" (HasSecretValues true; IsZero answers a
--                    secret), "zero-secret" (IsZero alone answers a secret), "left-secret" (GetRemainingDuration alone
--                    does), "nil" (no object), "error"
-- A missing API: Mock.Remove("C_SpellBook.IsSpellKnown") before the boot (or after: Compat resolves on every call).
-- Mock.spells.calls[name] counts each call; Mock.spells.objects counts the duration objects made, and every one is a
-- table with the field __duration (a test can look for one in the saved data or on the Bus).
-- Mock.spells.KnownCalls() is the number of known questions asked (both paths).
-- The game's Cooldown widget (M16.4; dump FrameAPICooldown: SetCooldownFromDurationObject, Clear): Mock.Look of a
-- Cooldown has in `fills` how many durations it was handed and in `cooldown` what it draws now ("secret", "cooldown",
-- nil after Clear or for a spell off cooldown).
local Mock = ...
local W = Mock.world

W.spells = W.spells or { known = {}, cooldown = {}, unusable = {}, missing = {}, answers = {}, calls = {},
	objects = 0, range = true }
local state = W.spells
local spells = {}
Mock.spells = spells
spells.calls = state.calls

local CLASS_IDS = { WARRIOR = 1, PALADIN = 2, HUNTER = 3, ROGUE = 4, PRIEST = 5, SHAMAN = 7, MAGE = 8, WARLOCK = 9,
	DRUID = 11 }

function spells.Learn(...)
	for i = 1, select("#", ...) do state.known[(select(i, ...))] = true end
end
function spells.Forget(...)
	for i = 1, select("#", ...) do state.known[(select(i, ...))] = nil end
end
function spells.Cooldown(id, seconds)
	state.cooldown[id] = (seconds and seconds > 0) and (GetTime() + seconds) or nil
end
function spells.Unusable(id, on) state.unusable[id] = on and true or nil end
function spells.Missing(id, on) state.missing[id] = on and true or nil end
function spells.Answer(question, mode, id)
	state.answers[question] = state.answers[question] or {}
	state.answers[question][id or "all"] = mode
end
function spells.Reset()
	for _, key in ipairs({ "known", "cooldown", "unusable", "missing", "answers" }) do
		for k in pairs(state[key]) do state[key][k] = nil end
	end
	state.range = true
end
setmetatable(spells, {
	__index = function(_, key) if key == "range" or key == "objects" then return state[key] end end,
	__newindex = function(t, key, value)
		if key == "range" then state.range = value else rawset(t, key, value) end
	end,
})

function spells.KnownCalls()
	return (state.calls.IsSpellKnown or 0) + (state.calls.IsPlayerSpell or 0)
end

local function count(name) state.calls[name] = (state.calls[name] or 0) + 1 end

local function mode(question, id)
	local a = state.answers[question]
	if not a then return nil end
	if id ~= nil and not issecretvalue(id) and a[id] ~= nil then return a[id] end
	return a.all
end

-- A question's answer after its mode: secret, nil, error, or the plain value.
local function answer(question, id, plain, kind)
	local m = mode(question, id)
	if m == "secret" then return Mock.Secret(kind or type(plain)) end
	if m == "nil" then return nil end
	if m == "error" then error("mock: " .. question .. " failed") end
	if m == "number" then return 1 end
	return plain
end

local function checkId(id)
	if issecretvalue(id) then error("mock: a secret spell id was handed to the client") end
	if type(id) ~= "number" then error("mock: spell id " .. tostring(id) .. " is not a number") end
end

function UnitClassBase(unit)
	count("UnitClassBase")
	local m = mode("class")
	if m == "secret" then return Mock.Secret("string"), Mock.Secret("number") end
	if m == "nil" then return nil, nil end
	if m == "error" then error("mock: UnitClassBase failed") end
	local entity = Mock.units and Mock.units.Resolve(unit) or (unit == "player" and Mock.player or nil)
	if not entity then return nil, nil end
	if m == "other" then return "DEATHKNIGHT", 6 end
	return entity.class, CLASS_IDS[entity.class] or 0
end

local function known(id)
	checkId(id)
	if state.missing[id] then return answer("known", id, false) end
	return answer("known", id, state.known[id] == true)
end

C_SpellBook = C_SpellBook or {}
function C_SpellBook.IsSpellKnown(id, bank)
	count("IsSpellKnown")
	if bank ~= nil then error("mock: the book asks the default bank (Player) only") end
	return known(id)
end
function IsPlayerSpell(id)
	count("IsPlayerSpell")
	return known(id)
end

local Duration = {}
Duration.__index = Duration
function Duration:HasSecretValues()
	if self.mode == "values" then return true end
	return false
end
function Duration:IsZero()
	if self.mode == "values" or self.mode == "zero-secret" then return Mock.Secret("boolean") end
	return self.left <= 0
end
function Duration:GetRemainingDuration()
	if self.mode == "values" or self.mode == "left-secret" then return Mock.Secret("number") end
	return self.left
end

local function left(id)
	local untilTime = state.cooldown[id]
	if not untilTime then return 0 end
	return math.max(0, untilTime - GetTime())
end

C_Spell = C_Spell or {}
function C_Spell.DoesSpellExist(id)
	count("DoesSpellExist")
	checkId(id)
	return answer("exists", id, not state.missing[id])
end
function C_Spell.GetSpellName(id)
	count("GetSpellName")
	checkId(id)
	if state.missing[id] then return nil end
	return answer("name", id, "Spell " .. id)
end
function C_Spell.GetSpellTexture(id)
	count("GetSpellTexture")
	checkId(id)
	if state.missing[id] then return nil end
	local icon = answer("icon", id, 130000 + id % 1000, "number")
	return icon, icon, nil
end
function C_Spell.GetSpellCooldownDuration(id, ignoreGCD)
	count("GetSpellCooldownDuration")
	checkId(id)
	if ignoreGCD ~= true then error("mock: the cooldown is asked without the global cooldown (ignoreGCD true)") end
	local m = mode("cooldown", id)
	if m == "secret" then return Mock.Secret("userdata") end
	if m == "nil" then return nil end
	if m == "error" then error("mock: GetSpellCooldownDuration failed") end
	state.objects = state.objects + 1
	return setmetatable({ __duration = true, mode = m, left = left(id) }, Duration)
end
function C_Spell.IsSpellUsable(id)
	count("IsSpellUsable")
	checkId(id)
	local usable = state.known[id] == true and not state.unusable[id]
	return answer("usable", id, usable), false
end
function C_Spell.IsSpellInRange(id, unit)
	count("IsSpellInRange")
	checkId(id)
	if issecretvalue(unit) or type(unit) ~= "string" then error("mock: IsSpellInRange needs a unit token") end
	local r = state.range
	if r == "nil" then r = nil end
	return answer("range", id, r, "boolean")
end

-- The Cooldown widget is the kit's (its look.duration); it keeps here what it draws and how often it was handed one.
local ui = Mock.ui
local cooldown = ui.kinds.Cooldown.methods
local set, clear = cooldown.SetCooldownFromDurationObject, cooldown.Clear
function cooldown.SetCooldownFromDurationObject(self, duration, clearIfZero)
	if clearIfZero ~= true then error("mock: the cooldown is drawn with clearIfZero") end
	set(self, duration, clearIfZero)
	local look = ui.rec(self, "SetCooldownFromDurationObject").look
	look.fills = (look.fills or 0) + 1
	if issecretvalue(duration) or duration.mode == "values" or duration.mode == "zero-secret" then
		look.cooldown = "secret"
	else
		look.cooldown = duration.left > 0 and "cooldown" or nil
	end
end
function cooldown.Clear(self)
	clear(self)
	ui.rec(self, "Clear").look.cooldown = nil
end
