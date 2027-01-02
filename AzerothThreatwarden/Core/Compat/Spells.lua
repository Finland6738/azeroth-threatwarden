-- Compat, the character's spells (SPEC-04 §9, ADR 0024). A part of Core/Compat.lua (ADR 0045).
local _, ns = ...
local Compat, P = ns.Compat, ns.CompatParts

local type, pcall = type, pcall
local Resolve, IsSecret, plainString, plainNumber, unitArg =
	P.Resolve, P.IsSecret, P.plainString, P.plainNumber, P.unitArg

---------------------------------------------------------------------------------------------------------------------
-- The character's spells (M16.3, SPEC-04 §9.1 F2-F8, §9.8; ADR 0024 point 3). Used by Data/AbilityBook.lua only, for
-- the identifiers of Data/Abilities.lua, and only while the `classadvice` switch is on (CA-10). Allocation-free: each
-- answers the value, or nil and why ("no-spell": not a whole positive number or a secret, never handed to the client;
-- "no-unit", "missing", "error", "secret", "nil": no answer of the expected type). A secret answer is never kept,
-- compared or returned (ARC-11), and nothing is guessed: only a readable `true` of F3 makes a tool (CA-01).
---------------------------------------------------------------------------------------------------------------------
local Spell = {}
Compat.Spell = Spell

-- The calls of F3, in the order they are tried: the first that exists answers. Which one says "known" for a lower
-- rank of a known spell is [probe P15]: this list changes here only. C_SpellBook.IsSpellKnown gets the spell bank of
-- the book (nil: the client's default, Player; SPEC-09 Q88), IsPlayerSpell the identifier only.
Spell.KNOWN = { "C_SpellBook.IsSpellKnown", "IsPlayerSpell" }
-- How many spell calls reached the client (the cost of SPEC-04 §9.8, at most 8 per tip change; numbers only).
Spell.stats = { calls = 0 }
local spellStats = Spell.stats

local function spellArg(id)
	return not IsSecret(id) and type(id) == "number" and id > 0 and id % 1 == 0
end

-- The first value of path(a, b) under pcall, counted, checked for secrecy.
local function spellOne(path, a, b)
	local fn = Resolve(path)
	if type(fn) ~= "function" then return nil, "missing" end
	spellStats.calls = spellStats.calls + 1
	local ok, value = pcall(fn, a, b)
	if not ok then return nil, "error" end
	if IsSecret(value) then return nil, "secret" end
	return value, nil
end

-- A boolean answer about a spell: true, false, or nil and why.
local function spellFlag(path, id, b)
	if not spellArg(id) then return nil, "no-spell" end
	local value, reason = spellOne(path, id, b)
	if reason then return nil, reason end
	if type(value) ~= "boolean" then return nil, "nil" end
	return value, nil
end

-- F2: whether the identifier exists on this client (C_Spell.DoesSpellExist). For /atw debug only.
function Spell.Exists(id) return spellFlag("C_Spell.DoesSpellExist", id) end

-- F3: whether the character knows the spell: true, false, or nil and why. The first call of Spell.KNOWN that exists
-- answers; "missing" when none does. `bank` goes to C_SpellBook.IsSpellKnown only (nil: the client's default).
function Spell.Known(id, bank)
	local known = Spell.KNOWN
	for i = 1, #known do
		local path = known[i]
		if type(Resolve(path)) == "function" then
			if path == "C_SpellBook.IsSpellKnown" then return spellFlag(path, id, bank) end
			return spellFlag(path, id)
		end
	end
	if not spellArg(id) then return nil, "no-spell" end
	return nil, "missing"
end

-- F4: the name the game gives the spell, in the client's language (C_Spell.GetSpellName), or nil and why. Shown,
-- never kept, saved or put on the Bus (CA-08, CA-09); a secret name is no name (it is not handed to a text).
function Spell.Name(id)
	if not spellArg(id) then return nil, "no-spell" end
	local name, reason = spellOne("C_Spell.GetSpellName", id)
	if reason then return nil, reason end
	name = plainString(name)
	if name == nil then return nil, "nil" end
	return name, nil
end

-- F4: the icon of the spell (C_Spell.GetSpellTexture, a fileID), or nil and why.
function Spell.Icon(id)
	if not spellArg(id) then return nil, "no-spell" end
	local icon, reason = spellOne("C_Spell.GetSpellTexture", id)
	if reason then return nil, reason end
	if plainNumber(icon) == nil and plainString(icon) == nil then return nil, "nil" end
	return icon, nil
end

-- The state of the cooldown object of fn(id, true): "ready", "not-ready", "secret" (the object, or a value in it, is
-- secret) or "nil" (no object, or an answer of another type). The object stays in this function: never kept,
-- compared, returned or saved; only its two methods of the dump are asked (LuaDurationObjectAPI).
local function durationState(fn, id)
	local duration = fn(id, true)
	if IsSecret(duration) then return "secret" end
	local kind = type(duration)
	if kind ~= "table" and kind ~= "userdata" then return "nil" end
	local hasSecret = duration:HasSecretValues()
	if IsSecret(hasSecret) or hasSecret == true then return "secret" end
	local zero = duration:IsZero()
	if IsSecret(zero) then return "secret" end
	if zero == true then return "ready" end
	if zero == false then return "not-ready" end
	return "nil"
end

-- F5: whether the spell is ready (its cooldown, the global cooldown ignored): true (ready), false (not ready), or nil
-- and why ("secret": the game draws it, F6; "nil", "error", "missing", "no-spell"). CA-02: only a readable answer
-- says ready or not ready.
function Spell.Ready(id)
	if not spellArg(id) then return nil, "no-spell" end
	local fn = Resolve("C_Spell.GetSpellCooldownDuration")
	if type(fn) ~= "function" then return nil, "missing" end
	spellStats.calls = spellStats.calls + 1
	local ok, how = pcall(durationState, fn, id)
	if not ok then return nil, "error" end
	if how == "ready" then return true, nil end
	if how == "not-ready" then return false, nil end
	return nil, how
end

-- How long the cooldown of F5 still lasts (M18.9: a cast bar changes when the interrupt comes back, and no event is
-- promised for that moment): seconds, or nil when a value is secret or the client does not say.
local function durationLeft(fn, id)
	local duration = fn(id, true)
	if IsSecret(duration) then return nil end
	local hasSecret = duration:HasSecretValues()
	if IsSecret(hasSecret) or hasSecret == true then return nil end
	local left = duration:GetRemainingDuration()
	if IsSecret(left) then return nil end
	return plainNumber(left)
end

function Spell.Left(id)
	local fn = Resolve("C_Spell.GetSpellCooldownDuration")
	if type(fn) ~= "function" or not spellArg(id) then return nil end
	spellStats.calls = spellStats.calls + 1
	local ok, left = pcall(durationLeft, fn, id)
	return ok and left or nil
end

-- F7: whether the spell is usable now (C_Spell.IsSpellUsable, the first value): true, false, or nil and why. Only a
-- readable false sets a tool aside (CA-03).
function Spell.Usable(id) return spellFlag("C_Spell.IsSpellUsable", id) end

-- F8: whether `unit` is in range of the spell (C_Spell.IsSpellInRange): true, false, or nil and why ("nil": the
-- client could not check). Only for the tool shown, only the tooltip's *Out of range now* (CA-11).
function Spell.InRange(id, unit)
	if not unitArg(unit) then return nil, "no-unit" end
	return spellFlag("C_Spell.IsSpellInRange", id, unit)
end

local function handCooldown(cooldown, fn, id)
	cooldown:SetCooldownFromDurationObject(fn(id, true), true)
end

-- F6: the cooldown of the spell drawn by the game on a Cooldown widget of the addon (ADR 0024 point 3): the object of
-- C_Spell.GetSpellCooldownDuration goes to SetCooldownFromDurationObject in the same statement, never read, kept or
-- compared; this is the only place that hands it over. Returns ok and why not ("no-widget", "no-spell", "missing",
-- "error"). Used from M16.4 (the Coach strip and the plate's advice line).
function Spell.FillCooldown(cooldown, id)
	if IsSecret(cooldown) or type(cooldown) ~= "table" then return false, "no-widget" end
	if not spellArg(id) then return false, "no-spell" end
	local fn = Resolve("C_Spell.GetSpellCooldownDuration")
	if type(fn) ~= "function" then return false, "missing" end
	spellStats.calls = spellStats.calls + 1
	if not pcall(handCooldown, cooldown, fn, id) then return false, "error" end
	return true, nil
end

-- For the files of Core/Compat/ that load after this one.
P.Spell, P.spellArg = Spell, spellArg
