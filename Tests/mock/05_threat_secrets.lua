-- Mock client, part 2: secret values as this addon's tests want them, and the predictions of C_Secrets (SPEC-01 §2 and
-- ARC-11, SPEC-08 §1 P3). Threatwarden's own, on the secrets of the kit (Mock/secrets.lua).
--
-- Imitates: C_Secrets.HasSecretRestrictions, ShouldUnitThreatValuesBeSecret, ShouldUnitThreatStateBeSecret,
-- ShouldUnitIdentityBeSecret, ShouldUnitComparisonBeSecret, CanCompareUnitTokens.
-- Dump (../WoW-Addons/docs/api.json, build 70170): system SecretUtil, with
-- `ShouldUnitThreatStateBeSecret(unit [, mobUnit])` and `ShouldUnitThreatValuesBeSecret(unit, mobUnit)`.
--
-- **Stricter than the client**, and than the kit: any operation on a secret raises ("secret value used: ..."), also a
-- concatenation, `tostring` and `format`, which the client allows and answers with a secret (facts S2 and S3 of the
-- kit). The addon must never compare, add, format, concatenate, print or save one (ARC-11, ADR 0003), so a test fails
-- where the game would go on. Two things plain Lua cannot catch: `==` against an ordinary value answers false silently,
-- and a secret is "true" in a condition; the SavedVariables serializer of the harness refuses a saved secret.
--
-- Configure (kept across Mock.Reload), each field a boolean or a function(unit, mob) -> boolean:
--   Mock.secrets.Set{ values = true }             threat values are secret (percentages, raw threat)
--   Mock.secrets.Set{ state = true }              the threat state is secret too (everything)
--   Mock.secrets.Set{ identity = true }           GUIDs, names and classes of other units are secret
--   Mock.secrets.Set{ comparison = true }         UnitIsUnit answers a secret
--   predictValues, predictState                   what C_Secrets predicts when it must differ from what the client
--                                                 returns (a prediction that lies)
--   restrictions = false                          HasSecretRestrictions (default: true when anything is secret)
--   Mock.secrets.Reset()
-- Mock.Secret("number") makes a secret by hand (an event payload, a spell id): the kind it stands for. Mock.SecretOf(v)
-- hides the value v, which Mock.Reveal gives back.
local Mock, H = ...
local W = Mock.world

local make = Mock.Secret
local isKitSecret, kitType = issecretvalue, type

-- Every secret made here, by the kind it stands for: one made before a /reload is still a secret after it.
W.secretKinds = W.secretKinds or setmetatable({}, { __mode = "k" })
local kinds = W.secretKinds

local HIDDEN = { number = function() return 0 end, string = function() return "secret" end,
	boolean = function() return true end, table = function() return {} end, userdata = function() return {} end }

local function register(secret, kind)
	kinds[secret] = kind
	return secret
end

local function wrapNil() return register(secretwrap(nil), "nil") end

function Mock.SecretOf(value)
	if isKitSecret(value) then return value end   -- already hidden (G.type of the kit would give the hidden kind)
	local kind = kitType(value)
	if value == nil then return wrapNil() end
	if not HIDDEN[kind] or kind == "userdata" then return register(make({}), kind) end
	return register(make(value), kind)
end

-- The parts of the kit call Mock.Secret with the value they hide; our tests call it with the name of a kind.
function Mock.Secret(what)
	if what == nil then what = "number" end
	if what == "nil" then return wrapNil() end
	if HIDDEN[what] then return register(make(HIDDEN[what]()), what) end
	return make(what)
end

-- A secret is a userdata: anything else is answered by Lua's own functions at once. The addon asks both at every turn,
-- and the budgets of the tests count the instructions of the mock too.
local rawType, select, error = H.type, select, error
function type(...)
	local value = ...
	local kind = rawType(value)
	if kind == "userdata" then return kinds[value] or kitType(value) end
	if value == nil and select("#", ...) == 0 then error("bad argument #1 to 'type' (value expected)", 2) end
	return kind
end
function issecretvalue(value)
	if rawType(value) ~= "userdata" then return false end
	return kinds[value] ~= nil or isKitSecret(value)
end
function canaccessvalue(value) return not issecretvalue(value) end

-- The one metatable of the kit's secrets of this client: every operation refuses.
do
	local meta = H.debug.getmetatable(make(0))
	local function refuse(operation)
		return function() error("secret value used: " .. operation, 2) end
	end
	for name, operation in pairs({ __index = "indexed", __newindex = "assigned", __call = "called",
		__concat = "concatenated", __tostring = "turned into text", __len = "measured", __eq = "compared",
		__lt = "compared", __le = "compared", __add = "added", __sub = "subtracted", __mul = "multiplied",
		__div = "divided", __mod = "taken modulo", __pow = "raised to a power", __unm = "negated" }) do
		meta[name] = refuse(operation)
	end
end

-- The kit answers tostring and format of a secret with a secret: here both refuse (the metamethod does it for tostring).
tostring = H.tostring
local function refusingSecrets(fn, operation)
	return function(...)
		for i = 1, select("#", ...) do
			if issecretvalue((select(i, ...))) then error("secret value used: " .. operation, 2) end
		end
		return fn(...)
	end
end
-- The kit's wrappers of these two make a table of their arguments at every call, also with no secret, which a budget would
-- count. A secret is refused before: what is under the wrapper is called (asked of the kit, M28).
local function under(wrapper)
	local i = 1
	while true do
		local name, value = H.debug.getupvalue(wrapper, i)
		if name == "plain" then return value end
		assert(name, "the kit's wrapper of the string functions has changed")
		i = i + 1
	end
end
string.format = refusingSecrets(under(string.format), "formatted")
string.join = refusingSecrets(under(string.join), "joined")
format, strjoin = string.format, string.join

-- C_Secrets ---------------------------------------------------------------------------------------------------------
W.secrets = W.secrets or {}
local config = W.secrets

local secrets = {}
Mock.secrets = secrets

local FIELDS = { values = true, state = true, identity = true, comparison = true, predictValues = true,
	predictState = true, restrictions = true }

function secrets.Set(changes)
	for key, value in pairs(changes) do
		if not FIELDS[key] then error("Mock.secrets.Set: unknown field " .. tostring(key), 2) end
		config[key] = value
	end
end

function secrets.Reset()
	for key in pairs(FIELDS) do config[key] = nil end
end

local function answer(field, a, b)
	local value = config[field]
	if kitType(value) == "function" then value = value(a, b) end
	return value
end

-- What the client really returns: values are secret when the values or the whole state are.
function secrets.StateSecret(unit, mob) return answer("state", unit, mob) == true end
function secrets.ValuesSecret(unit, mob) return answer("values", unit, mob) == true or secrets.StateSecret(unit, mob) end
function secrets.IdentitySecret(unit) return unit ~= "player" and answer("identity", unit) == true end
function secrets.ComparisonSecret(a, b) return answer("comparison", a, b) == true end

local function predicted(field, real, unit, mob)
	local value = answer(field, unit, mob)
	if value == nil then return real(unit, mob) end
	return value == true
end

local function needUnit(value, name)
	if kitType(value) ~= "string" then error("Usage: " .. name .. "(unit)", 3) end
end

C_Secrets = {}

function C_Secrets.HasSecretRestrictions()
	if config.restrictions ~= nil then return config.restrictions == true end
	return (config.values or config.state or config.identity or config.comparison or config.predictValues
		or config.predictState) and true or false
end

function C_Secrets.ShouldUnitThreatStateBeSecret(unit, mob)
	needUnit(unit, "ShouldUnitThreatStateBeSecret")
	return predicted("predictState", secrets.StateSecret, unit, mob)
end

function C_Secrets.ShouldUnitThreatValuesBeSecret(unit, mob)
	needUnit(unit, "ShouldUnitThreatValuesBeSecret")
	needUnit(mob, "ShouldUnitThreatValuesBeSecret")
	local value = answer("predictValues", unit, mob)
	if value ~= nil then return value == true end
	return secrets.ValuesSecret(unit, mob)
end

function C_Secrets.ShouldUnitIdentityBeSecret(unit)
	needUnit(unit, "ShouldUnitIdentityBeSecret")
	return secrets.IdentitySecret(unit)
end

function C_Secrets.ShouldUnitComparisonBeSecret(a, b)
	needUnit(a, "ShouldUnitComparisonBeSecret")
	needUnit(b, "ShouldUnitComparisonBeSecret")
	return secrets.ComparisonSecret(a, b)
end

function C_Secrets.CanCompareUnitTokens(a, b)
	needUnit(a, "CanCompareUnitTokens")
	needUnit(b, "CanCompareUnitTokens")
	return not secrets.ComparisonSecret(a, b)
end
