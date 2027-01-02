-- Compat: the only door to the game API (SPEC-01 §2, §8; ARC-02, ARC-10, ARC-11, ARC-12). Lua 5.1.
-- Adapted from Azeroth Accord (Core/Compat.lua), same owner, GPL-3.0 (ADR 0012): Resolve, the guarded calls, the
-- states and the secret-value checks come from there; the API table, the capabilities, the normalized threat read
-- (SPEC-01 §8.3), the restrictions and the timers are Threatwarden's own. Accord's guild, club, chat and encoding
-- helpers are left out.
-- In files by topic since M29.3 (ADR 0045): this one has the answers, the secret values, the guarded call and the shared
-- helpers; the files of Core/Compat/ fill the same table, and no other file may name a game API.
--
-- Every path below is in the Forever API dump (../WoW-Addons/docs/api.json, build 70170, checked 2026-11-25; consulted,
-- never copied, ADR 0002) with the signature SPEC-01 §8.2 gives, except the interface code the dump does not list
-- (WOW_PROJECT_ID, WOW_PROJECT_CAMELOT, Enum, Settings, UISpecialFrames, SlashCmdList): those are looked up
-- at run time and "absent" is an answer (PRB-05).
--
-- Secret values (ARC-11): a value the client gives is checked with Compat.IsSecret **before anything else**, and the
-- check itself only hands the value to issecretvalue, canaccessvalue and issecrettable (and asks type(), which the
-- client answers for a secret too): it never compares, indexes, concatenates, formats or stores one. A secret becomes
-- nil with the reason "secret". What waits for the M0 probe is marked [probe Pn].
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local Compat = {}
ns.Compat, ns.modules.Compat = Compat, Compat

local AVAILABLE, MISSING, RESTRICTED, ERROR, UNKNOWN = "available", "missing", "restricted", "error", "unknown"
Compat.AVAILABLE, Compat.MISSING, Compat.RESTRICTED, Compat.ERROR, Compat.UNKNOWN =
	AVAILABLE, MISSING, RESTRICTED, ERROR, UNKNOWN

local _G = _G
local type, pcall, select, pairs, ipairs, tostring = type, pcall, select, pairs, ipairs, tostring
local DETAIL_LENGTH = 120

---------------------------------------------------------------------------------------------------------------------
-- Resolve, secret values, guarded calls
---------------------------------------------------------------------------------------------------------------------
local function index(value, part) return value[part] end   -- one function for every step: no closure per lookup
-- path -> its names, split once (the paths are a fixed set); true for a path of one name, which needs no table of its own
local PARTS = {}

-- "C_Secrets.HasSecretRestrictions" -> the value in the global table, or nil. Never raises. Looked up on every call:
-- a function may appear late, and tests replace them.
function Compat.Resolve(path)
	if type(path) ~= "string" or path == "" then return nil end
	local parts = PARTS[path]
	if not parts then
		if path:find(".", 1, true) then
			parts = {}
			for part in path:gmatch("[^.]+") do parts[#parts + 1] = part end
		else
			parts = true
		end
		PARTS[path] = parts
	end
	if parts == true then
		local ok, value = pcall(index, _G, path)
		if ok then return value end
		return nil
	end
	local value = _G
	for i = 1, #parts do
		if type(value) ~= "table" then return nil end
		local ok, nextValue = pcall(index, value, parts[i])
		if not ok then return nil end
		value = nextValue
	end
	return value
end
local Resolve = Compat.Resolve

-- true when the client hides `value`. Only the client's own checks look at it (ARC-11); without them nothing is
-- secret (an older client has no secret values).
function Compat.IsSecret(value)
	local isSecret = _G.issecretvalue
	if type(isSecret) == "function" then
		local ok, answer = pcall(isSecret, value)
		if ok and answer == true then return true end
	end
	local canAccess = _G.canaccessvalue
	if type(canAccess) == "function" then
		local ok, answer = pcall(canAccess, value)
		if ok and answer == false then return true end
	end
	if type(value) == "table" then
		local isSecretTable = _G.issecrettable
		if type(isSecretTable) == "function" then
			local ok, answer = pcall(isSecretTable, value)
			if ok and answer == true then return true end
		end
	end
	return false
end
local IsSecret = Compat.IsSecret

-- The value, or nil when the client hides it.
function Compat.Readable(value)
	if IsSecret(value) then return nil end
	return value
end

local function cleanText(text)
	local Diag = ns.Diagnostics
	text = (Diag and Diag.CleanError) and Diag.CleanError(text) or tostring(text):gsub("[\r\n]+", " ")
	if #text > DETAIL_LENGTH then text = text:sub(1, DETAIL_LENGTH - 3) .. "..." end
	return text
end

-- An error message made safe to show or keep: one line, no paths, cut short (Core/Diagnostics.lua when loaded).
function Compat.CleanText(text) return cleanText(text) end

-- An error that talks about restrictions is "restricted", any other "error" [probe P11: the client's wording].
local function restrictedMessage(message)
	message = message:lower()
	return message:find("restrict", 1, true) or message:find("secret", 1, true) or message:find("forbidden", 1, true)
		or message:find("blocked", 1, true) or message:find("lockdown", 1, true)
end

-- Every value with its count (a trailing nil is a value too).
local function pack(...) return { n = select("#", ...), ... } end

-- Runs fn(...) under pcall. Returns state, detail, count, values: a secret result becomes nil and the state
-- "restricted"; a failed call "restricted" or "error" with a cleaned message. Allocates a table: for the cold paths
-- (Probe, the report); the threat read below has its own allocation-free path.
local function run(fn, ...)
	if type(fn) ~= "function" then return MISSING, nil, 0, {} end
	local packed = pack(pcall(fn, ...))
	if not packed[1] then
		local message = cleanText(packed[2])
		return restrictedMessage(message) and RESTRICTED or ERROR, message, 0, {}
	end
	local state, values, count = AVAILABLE, {}, packed.n - 1
	for i = 1, count do
		local v = packed[i + 1]
		if IsSecret(v) then
			state, v = RESTRICTED, nil
		end
		values[i] = v
	end
	return state, state == RESTRICTED and "secret value" or nil, count, values
end

-- Compat.Call("GetBuildInfo") -> state, value1, value2, ... (secret values as nil).
function Compat.Call(path, ...)
	local state, _, count, values = run(Resolve(path), ...)
	return state, unpack(values, 1, count)
end
local Call = Compat.Call

-- The first value when the call worked and it is readable, else nil; the state second.
local function first(path, ...)
	local state, _, _, values = run(Resolve(path), ...)
	if state == AVAILABLE then return values[1], state end
	return nil, state
end
Compat.First = first

local function plainString(v) return type(v) == "string" and v ~= "" and v or nil end
local function plainNumber(v) return type(v) == "number" and v == v and v or nil end

-- What the files of Core/Compat/ share: a private table, which the last of them removes (ADR 0045).
local P = {}
ns.CompatParts = P
P.AVAILABLE, P.MISSING, P.RESTRICTED, P.ERROR, P.UNKNOWN, P.index, P.Resolve, P.IsSecret, P.cleanText, P.run,
	P.Call, P.first, P.plainString, P.plainNumber =
	AVAILABLE, MISSING, RESTRICTED, ERROR, UNKNOWN, index, Resolve, IsSecret, cleanText, run, Call, first,
	plainString, plainNumber
