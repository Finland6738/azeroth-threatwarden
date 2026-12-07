-- Mock client, part: what the tactical advice reads (M17.3, SPEC-04 §10.1, §10.8). Threatwarden's own.
--
-- Imitates: UnitInRange, UnitCreatureType, IsOutdoors, IsIndoors, C_UnitAuras.GetAuraSlots, .GetAuraDataBySlot,
-- .GetUnitAuraBySpellID, C_Secrets.ShouldAurasBeSecret, .ShouldUnitAuraSlotBeSecret; the events
-- ZONE_CHANGED_INDOORS, UNIT_AURA and UNIT_AURA_BLOCKED are fired by the tests (Mock.Fire), and the casts of the plates
-- by Mock.tactics.Cast and EndCast (the answers of UnitCastingInfo and UnitChannelInfo are 57_nameplates.lua's).
-- Dump (../WoW-Addons/docs/api.json, build 70170): system Unit (UnitInRange(unit) -> inRange, checkedRange;
-- UnitCreatureType(unit) -> name, id), PlayerScript (IsIndoors, IsOutdoors -> bool), UnitAuras (GetAuraSlots(unit,
-- filter, maxSlots, continuationToken) -> outContinuationToken, slots; GetAuraDataBySlot(unit, slot) -> AuraData
-- nilable; GetUnitAuraBySpellID(unit, spellID) -> AuraData nilable), SecretUtil (ShouldAurasBeSecret() ->
-- hasSecretAuras; ShouldUnitAuraSlotBeSecret(unit, slot) -> isAuraSecret). AuraData has no fields in the dump: the
-- field `dispelName` here is an assumption [probe P16]. The creature type numbers here are made up for the tests.
--
-- A unit (50_units.lua) gets these fields:
--   inRange = true | false (default true), checkedRange (default true)
--   creature = { name, id } (default none: UnitCreatureType answers nil)
--   auras = { { dispelName = "Magic", spellId = 123 }, ... } its helpful auras, in slots 1..n
--   debuffs = { [spellId] = true } the auras GetUnitAuraBySpellID finds on it
-- Mock.tactics (kept across Mock.Reload):
--   Mock.tactics.outdoors          true (default), false, "secret", "nil" (not a boolean), "error"
--   Mock.tactics.aurasSecret       ShouldAurasBeSecret answers true
--   Mock.tactics.Answer(key, question, mode)   "secret", "nil", "error"; questions: inRange, checked, creature,
--       slots, slot (one slot's data, all of them), field (the field of every aura is secret), slotSecret (the
--       prediction says true), byId
--   Mock.tactics.Cast(token, key, kind, fields)    the unit casts (kind "cast" or "channel"; fields such as
--       notInterruptible) and the client fires UNIT_SPELLCAST_START or _CHANNEL_START on the token
--   Mock.tactics.EndCast(token, key, event)        the cast ends with `event` (default UNIT_SPELLCAST_STOP)
--   Mock.tactics.Lock(token, key, notInterruptible) the flag changes and UNIT_SPELLCAST_(NOT_)INTERRUPTIBLE fires
--   Mock.tactics.calls[name]       counts each call of the functions above
local Mock = ...
local W = Mock.world

W.tactics = W.tactics or { answers = {}, calls = {}, outdoors = true, aurasSecret = false }
local state = W.tactics
local tactics = setmetatable({ calls = state.calls }, {
	__index = function(_, k) return state[k] end,
	__newindex = function(_, k, v) state[k] = v end,
})
Mock.tactics = tactics

local units = Mock.units

local function count(name) state.calls[name] = (state.calls[name] or 0) + 1 end

local function entity(unit, name)
	if type(unit) ~= "string" then error("Usage: " .. name .. "(unit)", 3) end
	if issecretvalue(unit) then error(name .. ": a secret value is not a unit token", 3) end
	return units.Resolve(unit)
end

local function mode(e, question)
	local a = e and state.answers[e.key]
	return a and a[question]
end

local MODES = { secret = true, ["nil"] = true, error = true }
function tactics.Answer(key, question, how)
	if how ~= nil and not MODES[how] then error("Mock.tactics.Answer: unknown mode " .. tostring(how), 2) end
	state.answers[key] = state.answers[key] or {}
	state.answers[key][question] = how
end

function tactics.Reset()
	for key in pairs(state.answers) do state.answers[key] = nil end
	state.outdoors, state.aurasSecret = true, false
end

-- Units ---------------------------------------------------------------------------------------------------------
function UnitInRange(unit)
	count("UnitInRange")
	local e = entity(unit, "UnitInRange")
	if not e then return false, false end
	local inRange = e.inRange ~= false
	local checked = e.checkedRange ~= false
	local m, c = mode(e, "inRange"), mode(e, "checked")
	if m == "error" or c == "error" then error("UnitInRange: the mock client fails", 2) end
	if m == "nil" then inRange = nil end
	if c == "nil" then checked = nil end
	if m == "secret" then inRange = Mock.Secret("boolean") end
	if c == "secret" then checked = Mock.Secret("boolean") end
	return inRange, checked
end

function UnitCreatureType(unit)
	count("UnitCreatureType")
	local e = entity(unit, "UnitCreatureType")
	local c = e and e.creature
	local m = mode(e, "creature")
	if m == "error" then error("UnitCreatureType: the mock client fails", 2) end
	if not c or m == "nil" then return nil, nil end
	if m == "secret" then return Mock.Secret("string"), Mock.Secret("number") end
	return c.name, c.id
end

-- The player's place ------------------------------------------------------------------------------------------------
local function place(outdoors)
	local v = state.outdoors
	if v == "error" then error("IsOutdoors: the mock client fails", 3) end
	if v == "secret" then return Mock.Secret("boolean") end
	if v == "nil" then return nil end
	if outdoors then return v == true end
	return v ~= true
end
function IsOutdoors() count("IsOutdoors") return place(true) end
function IsIndoors() count("IsIndoors") return place(false) end

-- Auras -------------------------------------------------------------------------------------------------------------
C_UnitAuras = C_UnitAuras or {}
C_Secrets = C_Secrets or {}

function C_Secrets.ShouldAurasBeSecret()
	count("ShouldAurasBeSecret")
	return state.aurasSecret == true
end

function C_Secrets.ShouldUnitAuraSlotBeSecret(unit, slot)
	count("ShouldUnitAuraSlotBeSecret")
	local e = entity(unit, "ShouldUnitAuraSlotBeSecret")
	return mode(e, "slotSecret") == "secret"
end

function C_UnitAuras.GetAuraSlots(unit, filter, maxSlots, continuationToken)
	count("GetAuraSlots")
	local e = entity(unit, "GetAuraSlots")
	local m = mode(e, "slots")
	if m == "error" then error("GetAuraSlots: the mock client fails", 2) end
	if not e or not e.auras or m == "nil" then return nil end
	if filter ~= "HELPFUL" then return nil end
	if m == "secret" then return nil, Mock.Secret("number") end
	local out = { n = #e.auras + 1 }
	for i = 1, #e.auras do out[i + 1] = i end
	return unpack(out, 1, out.n)
end

local proxies = setmetatable({}, { __mode = "k" })
function C_UnitAuras.GetAuraDataBySlot(unit, slot)
	count("GetAuraDataBySlot")
	local e = entity(unit, "GetAuraDataBySlot")
	local m = mode(e, "slot")
	if m == "error" then error("GetAuraDataBySlot: the mock client fails", 2) end
	local aura = e and e.auras and e.auras[slot]
	if not aura or m == "nil" then return nil end
	if m == "secret" then return Mock.Secret("table") end
	if mode(e, "field") == "secret" then
		local copy = {}
		for k in pairs(aura) do copy[k] = Mock.Secret("string") end
		return copy
	end
	return aura
end

function C_UnitAuras.GetUnitAuraBySpellID(unit, spellID)
	count("GetUnitAuraBySpellID")
	local e = entity(unit, "GetUnitAuraBySpellID")
	local m = mode(e, "byId")
	if m == "error" then error("GetUnitAuraBySpellID: the mock client fails", 2) end
	if m == "secret" then return Mock.Secret("table") end
	if not e or not e.debuffs or not e.debuffs[spellID] or m == "nil" then return nil end
	local aura = proxies[e]
	if not aura then
		aura = { spellId = 0 }
		proxies[e] = aura
	end
	return aura
end

-- Casts of the plates -----------------------------------------------------------------------------------------------
local function fire(event, token) Mock.Fire(event, token, "Cast-3-0-0-0-0-0", 1234, nil) end

function tactics.Cast(token, key, kind, fields)
	local cast = { kind = kind or "cast" }
	for k, v in pairs(fields or {}) do cast[k] = v end
	units.Get(key).cast = cast
	fire(cast.kind == "channel" and "UNIT_SPELLCAST_CHANNEL_START" or "UNIT_SPELLCAST_START", token)
end

function tactics.EndCast(token, key, event)
	units.Get(key).cast = nil
	fire(event or "UNIT_SPELLCAST_STOP", token)
end

function tactics.Lock(token, key, notInterruptible)
	local cast = units.Get(key).cast
	if cast then cast.notInterruptible = notInterruptible end
	fire(notInterruptible and "UNIT_SPELLCAST_NOT_INTERRUPTIBLE" or "UNIT_SPELLCAST_INTERRUPTIBLE", token)
end
