-- Abilities: the table of the threat tools per class (SPEC-04 §9.3, §9.4; M16.3) and of the tactical tools (SPEC-04
-- §10.3, §10.4; M17.3). Lua 5.1. Data only: no frame, no call, no event. Threatwarden's own.
--
-- One row per tool, in the order of preference inside its kind:
--   row     the code of the row of SPEC-04 §9.4 (for /atw debug, the per-class list of M16.5 and the tests)
--   class   the classFilename of UnitClassBase (SPEC-04 §9.1 F1)
--   kind    one of KINDS (SPEC-04 §9.2)
--   ids     the spell identifiers, the highest rank first (the book takes the first one known)
--   area    true for a taunt on every mob around (only rule T1, after the single-mob ones)
--   target  "mob" (the default of `taunt` and of the tactical kinds), "ally" (a `protect` cast on another) or "none"
--           (the default otherwise)
-- The tactical rows (TACTIC_ROWS, SPEC-04 §10.4; only with the `tactics` switch) add four optional fields:
--   form       of a `control` row only: one of FORMS
--   creatures  the creature types the tool works on, as words of CREATURE_WORDS; their numbers (the `id` of
--              UnitCreatureType) are in CREATURE, empty until probe P16 gives them (TA-09: such a row is not shown)
--   outdoors   true: only out of doors (TA-10)
--   removes    of a `strip` row only: the kind of buff it removes, one of REMOVES
-- `area` of a tactical row: the tool works on the enemies around the character (for the tooltip only).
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
-- The tactical kinds of SPEC-04 §10.3 (switch `tactics`), the forms of `control` in the order rule X1/X2 tries them,
-- the creature types and the buffs a `strip` tool removes, as the addon's own words.
Abilities.TACTIC_KINDS = { "control", "interrupt", "silence", "weaken", "strip" }
Abilities.FORMS = { "stun", "incap", "root", "slow" }
Abilities.CREATURE_WORDS = { "beast", "dragonkin", "demon", "elemental", "humanoid", "undead", "critter" }
Abilities.REMOVES = { "magic", "enrage" }
-- The `id` of UnitCreatureType for each word of CREATURE_WORDS (SPEC-04 §10.9): empty until probe P16 gives the
-- numbers; until then no row with `creatures` is shown (TA-09, SPEC-09 Q98). The one place to change.
Abilities.CREATURE = {}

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

-- The tactical tools (SPEC-04 §10.4), read by the book only with the `tactics` switch.
Abilities.TACTIC_ROWS = {
	-- §10.4 R14
	{ row = "R14", class = "WARRIOR", kind = "interrupt", ids = { 6554, 6552 } },
	-- §10.4 R15
	{ row = "R15", class = "WARRIOR", kind = "interrupt", ids = { 1672, 1671, 72 } },
	-- §10.4 R16
	{ row = "R16", class = "ROGUE", kind = "interrupt", ids = { 1769, 1768, 1767, 1766 } },
	-- §10.4 R17
	{ row = "R17", class = "MAGE", kind = "interrupt", ids = { 2139 } },
	-- §10.4 R18
	{ row = "R18", class = "SHAMAN", kind = "interrupt", ids = { 10414, 10413, 10412, 8046, 8045, 8044, 8042 } },
	-- §10.4 R19
	{ row = "R19", class = "DRUID", kind = "interrupt", ids = { 16979 } },
	-- §10.4 R20
	{ row = "R20", class = "PRIEST", kind = "silence", ids = { 15487 } },
	-- §10.4 R21
	{ row = "R21", class = "PALADIN", kind = "control", form = "stun", ids = { 10308, 5589, 5588, 853 } },
	-- §10.4 R22
	{ row = "R22", class = "ROGUE", kind = "control", form = "stun", ids = { 8643, 408 } },
	-- §10.4 R23
	{ row = "R23", class = "DRUID", kind = "control", form = "stun", ids = { 8983, 6798, 5211 } },
	-- §10.4 R24
	{ row = "R24", class = "WARRIOR", kind = "control", form = "stun", ids = { 12809 } },
	-- §10.4 R25
	{ row = "R25", class = "MAGE", kind = "control", form = "incap", ids = { 12826, 12825, 12824, 118 },
		creatures = { "beast", "humanoid", "critter" } },
	-- §10.4 R26
	{ row = "R26", class = "ROGUE", kind = "control", form = "incap", ids = { 11286, 11285, 8629, 1777, 1776 } },
	-- §10.4 R27
	{ row = "R27", class = "PRIEST", kind = "control", form = "incap", ids = { 10955, 9485, 9484 },
		creatures = { "undead" } },
	-- §10.4 R28
	{ row = "R28", class = "DRUID", kind = "control", form = "incap", ids = { 18658, 18657, 2637 },
		creatures = { "beast", "dragonkin" } },
	-- §10.4 R29
	{ row = "R29", class = "PALADIN", kind = "control", form = "incap", ids = { 20066 }, creatures = { "humanoid" } },
	-- §10.4 R30
	{ row = "R30", class = "HUNTER", kind = "control", form = "incap", ids = { 19503 } },
	-- §10.4 R31
	{ row = "R31", class = "WARLOCK", kind = "control", form = "incap", ids = { 18647, 710 },
		creatures = { "demon", "elemental" } },
	-- §10.4 R32
	{ row = "R32", class = "MAGE", kind = "control", form = "root", ids = { 10230, 6131, 865, 122 }, area = true },
	-- §10.4 R33
	{ row = "R33", class = "DRUID", kind = "control", form = "root", ids = { 9853, 9852, 5196, 5195, 1062, 339 },
		outdoors = true },
	-- §10.4 R34
	{ row = "R34", class = "WARRIOR", kind = "control", form = "slow", ids = { 7373, 7372, 1715 } },
	-- §10.4 R35
	{ row = "R35", class = "HUNTER", kind = "control", form = "slow", ids = { 14268, 14267, 2974 } },
	-- §10.4 R36
	{ row = "R36", class = "HUNTER", kind = "control", form = "slow", ids = { 5116 } },
	-- §10.4 R37
	{ row = "R37", class = "SHAMAN", kind = "control", form = "slow", ids = { 10473, 10472, 8058, 8056 } },
	-- §10.4 R38
	{ row = "R38", class = "MAGE", kind = "control", form = "slow", ids = { 10161, 10160, 10159, 8492, 120 },
		area = true },
	-- §10.4 R39
	{ row = "R39", class = "WARLOCK", kind = "control", form = "slow", ids = { 18223 } },
	-- §10.4 R40
	{ row = "R40", class = "SHAMAN", kind = "control", form = "slow", ids = { 2484 }, area = true },
	-- §10.4 R41
	{ row = "R41", class = "WARRIOR", kind = "weaken", ids = { 11556, 11555, 11554, 6190, 1160 }, area = true },
	-- §10.4 R42
	{ row = "R42", class = "WARRIOR", kind = "weaken", ids = { 11581, 11580, 8205, 8204, 8198, 6343 }, area = true },
	-- §10.4 R43
	{ row = "R43", class = "DRUID", kind = "weaken", ids = { 9898, 9747, 9490, 1735, 99 }, area = true },
	-- §10.4 R44
	{ row = "R44", class = "WARLOCK", kind = "weaken", ids = { 11708, 11707, 7646, 6205, 1108, 702 } },
	-- §10.4 R45
	{ row = "R45", class = "HUNTER", kind = "weaken", ids = { 14277, 14276, 14275, 3043 } },
	-- §10.4 R46
	{ row = "R46", class = "SHAMAN", kind = "strip", ids = { 8012, 370 }, removes = "magic" },
	-- §10.4 R47
	{ row = "R47", class = "PRIEST", kind = "strip", ids = { 988, 527 }, removes = "magic" },
	-- §10.4 R48
	{ row = "R48", class = "HUNTER", kind = "strip", ids = { 19801 }, removes = "enrage" },
}

local TACTIC = {}
for _, kind in ipairs(Abilities.TACTIC_KINDS) do TACTIC[kind] = true end

-- true for a kind of SPEC-04 §10.3 (a tactical kind).
function Abilities.IsTactic(kind) return TACTIC[kind] == true end

-- The target of a row: its own, else "mob" for a taunt and "none" for the other kinds.
function Abilities.Target(row)
	if type(row) ~= "table" then return "none" end
	if row.target then return row.target end
	return (row.kind == "taunt" or TACTIC[row.kind]) and "mob" or "none"
end

-- The rows of a class, in table order (a new list; the book makes it once per class change); with `tactics`, its
-- tactical rows after the threat ones.
function Abilities.ForClass(class, tactics)
	local out = {}
	if type(class) ~= "string" then return out end
	for _, row in ipairs(Abilities.ROWS) do
		if row.class == class then out[#out + 1] = row end
	end
	if tactics then
		for _, row in ipairs(Abilities.TACTIC_ROWS) do
			if row.class == class then out[#out + 1] = row end
		end
	end
	return out
end

-- Whether a creature type `id` (the readable `id` of UnitCreatureType) is one of the row's `creatures` (TA-09): true
-- for a row without `creatures`; false for an unknown id, an empty CREATURE (before P16) or another type.
function Abilities.FitsCreature(row, id)
	local words = type(row) == "table" and row.creatures
	if not words then return true end
	if type(id) ~= "number" then return false end
	for i = 1, #words do
		if Abilities.CREATURE[words[i]] == id then return true end
	end
	return false
end

-- true for a classFilename the table knows (with rows or without).
function Abilities.IsClass(class)
	for _, name in ipairs(Abilities.CLASSES) do
		if name == class then return true end
	end
	return false
end

if ns.addon then ns.addon.Abilities = Abilities end
