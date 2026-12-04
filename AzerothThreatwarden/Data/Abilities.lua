-- Abilities: the table of the threat tools per class (SPEC-04 §9.3, §9.4; M16.3). Lua 5.1. Data only: no frame, no
-- call, no event. Threatwarden's own.
--
-- One row per tool, in the order of preference inside its kind:
--   row     the code of the row of SPEC-04 §9.4 (for /atw debug, the per-class list of M16.5 and the tests)
--   class   the classFilename of UnitClassBase (SPEC-04 §9.1 F1)
--   kind    one of KINDS (SPEC-04 §9.2)
--   ids     the spell identifiers, the highest rank first (the book takes the first one known)
--   area    true for a taunt on every mob around (only rule T1, after the single-mob ones)
--   target  "mob" (the default of `taunt`), "ally" (a `protect` cast on another) or "none" (the default otherwise)
-- Never a name written by hand, not even in a comment: the comment of a row says only its row of SPEC-04 §9.4. The name
-- and the icon come from the game for the known identifier (Compat.Spell.Name, Icon), in the client's language and of
-- the known rank; a wrong identifier is never known and shows nothing. A row is added, removed or corrected only here
-- and in SPEC-04 §9.4, with its source. A class without rows (MAGE, WARLOCK) gets the general advice only.
-- Whether each identifier exists on Forever and is known by the right call is [probe P15].
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local Abilities = {}
ns.Abilities, ns.modules.Abilities = Abilities, Abilities

-- The kinds of SPEC-04 §9.2, in the order the debug section and the card list them.
Abilities.KINDS = { "drop", "lower", "taunt", "protect" }
-- The classFilename values of the client (UnitClassBase), the classes of this table and those without a row.
Abilities.CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }
Abilities.TARGETS = { "mob", "ally", "none" }

Abilities.ROWS = {
	-- §9.4 R1
	{ row = "R1", class = "WARRIOR", kind = "taunt", ids = { 355 } },
	-- §9.4 R2
	{ row = "R2", class = "WARRIOR", kind = "taunt", ids = { 20560, 20559, 7402, 7400, 694 } },
	-- §9.4 R3
	{ row = "R3", class = "WARRIOR", kind = "taunt", ids = { 1161 }, area = true },
	-- §9.4 R4
	{ row = "R4", class = "DRUID", kind = "taunt", ids = { 6795 } },
	-- §9.4 R5
	{ row = "R5", class = "DRUID", kind = "taunt", ids = { 5209 }, area = true },
	-- §9.4 R6
	{ row = "R6", class = "DRUID", kind = "lower", ids = { 9892, 9000, 8998 } },
	-- §9.4 R7
	{ row = "R7", class = "ROGUE", kind = "lower", ids = { 25302, 11303, 8637, 6768, 1966 } },
	-- §9.4 R8
	{ row = "R8", class = "ROGUE", kind = "drop", ids = { 1857, 1856 } },
	-- §9.4 R9
	{ row = "R9", class = "PRIEST", kind = "lower", ids = { 10942, 10941, 9592, 9579, 9578, 586 } },
	-- §9.4 R10
	{ row = "R10", class = "HUNTER", kind = "drop", ids = { 5384 } },
	-- §9.4 R11
	{ row = "R11", class = "PALADIN", kind = "protect", ids = { 1038 }, target = "ally" },
	-- §9.4 R12
	{ row = "R12", class = "PALADIN", kind = "protect", ids = { 25895 }, target = "ally" },
	-- §9.4 R13
	{ row = "R13", class = "SHAMAN", kind = "lower", ids = { 25908 } },
}

-- The target of a row: its own, else "mob" for a taunt and "none" for the other kinds.
function Abilities.Target(row)
	if type(row) ~= "table" then return "none" end
	if row.target then return row.target end
	return row.kind == "taunt" and "mob" or "none"
end

-- The rows of a class, in table order (a new list; the book makes it once per class change).
function Abilities.ForClass(class)
	local out = {}
	if type(class) ~= "string" then return out end
	for _, row in ipairs(Abilities.ROWS) do
		if row.class == class then out[#out + 1] = row end
	end
	return out
end

-- true for a classFilename the table knows (with rows or without).
function Abilities.IsClass(class)
	for _, name in ipairs(Abilities.CLASSES) do
		if name == class then return true end
	end
	return false
end

if ns.addon then ns.addon.Abilities = Abilities end
