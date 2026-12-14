-- Mock client, part: the yes-or-no range questions and the character's spell book (M21.3, SPEC-11 §2.1). Threatwarden's
-- own.
--
-- Imitates: C_Item.IsItemInRange, .DoesItemExistByID, .IsItemDataCachedByID, .RequestLoadItemDataByID,
-- CheckInteractDistance, UnitPosition (M22.4), C_SpellBook.GetNumSpellBookSkillLines, .GetSpellBookSkillLineInfo, .GetSpellBookItemType,
-- C_Spell.GetSpellInfo, .IsSpellHarmful, .IsSpellHelpful, UnitRace; C_Spell.IsSpellInRange (58_spells.lua) also answers
-- for a spell of this book.
-- Dump (../WoW-Addons/docs/api.json, build 70170): system Item (IsItemInRange(itemInfo, targetToken) -> result nilable;
-- DoesItemExistByID(itemInfo) -> bool; IsItemDataCachedByID(itemInfo) -> bool; RequestLoadItemDataByID(itemInfo)),
-- PlayerScript (CheckInteractDistance(unit, distIndex) -> bool), SpellBook (GetNumSpellBookSkillLines() -> number;
-- GetSpellBookSkillLineInfo(index) -> { itemIndexOffset, numSpellBookItems, ... }; GetSpellBookItemType(slot, bank) ->
-- itemType, actionID, spellID nilable), Spell (GetSpellInfo(id) -> { minRange, maxRange, spellID, ... }), Unit
-- (UnitRace(unit) -> localizedRaceName, englishRaceName, raceID; UnitPosition(unit) -> positionX, positionY, positionZ,
-- mapID, none of them marked secret in Forever's own API documentation). The global IsItemInRange is NOT in the dump and not
-- here. What the questions answer in combat on Forever is [probe P19]: here they answer, and the log keeps them.
--
-- A unit (50_units.lua) gets `distance` (yards, default none: every question about it answers nil, the interaction
-- false). Then each question answers whether the distance is within its range (and beyond a spell's shortest range).
--   Mock.ranges.Learn(id, { min =, max =, harmful = true, helpful = false, line = 1, future = false })   a spell of the book
--       (kind = the first answer of GetSpellBookItemType, when the slot is neither a spell nor one to learn)
--   Mock.ranges.Forget(id)
--   Mock.ranges.Item(id, range [, cached = true])   the item exists; cached false: its data arrive with Mock.ranges.Deliver()
--   Mock.ranges.Deliver()                           the data asked for with RequestLoadItemDataByID arrive
--   Mock.ranges.race                                "Human" (the fixed English name)
--   Mock.units.Get(key).position = { x, y, map }    where UnitPosition says the unit is (none: nil); Mock.ranges.positions
--       lists the units asked; Mock.ranges.Answer("position", mode, unit) with "secret", "nil" or "error"
--   Mock.ranges.interact = { [3] = 8, [4] = 28 }
--   Mock.ranges.Answer(question, mode [, id])       "secret", "nil", "error", "yes", "no" (or nil: plain) for every id or
--       one; questions: spell, item, interact, exists, cached, race, book (the number of lines), info (GetSpellInfo)
-- Mock.ranges.calls[name] counts the calls that reach the client; Mock.ranges.log lists the range questions as "spell 5",
-- "item 8149", "interact 3"; Mock.ranges.inCombat lists every item or interaction question that reached the client while
-- the player was in combat (RB-05: it must stay empty).
local Mock = ...
local W = Mock.world

W.ranges = W.ranges or { spells = {}, order = {}, items = {}, requested = {}, answers = {}, calls = {}, log = {},
	inCombat = {}, race = "Human", interact = { [3] = 8, [4] = 28 }, positions = {} }
local state = W.ranges
local ranges = setmetatable({}, {
	__index = function(_, k) return state[k] end,
	__newindex = function(_, k, v) state[k] = v end,
})
Mock.ranges = ranges

local units = Mock.units

Enum.SpellBookItemType = { None = 0, Spell = 1, FutureSpell = 2, PetAction = 3, Flyout = 4 }

function ranges.Learn(id, def)
	def = def or {}
	if not state.spells[id] then state.order[#state.order + 1] = id end
	state.spells[id] = { min = def.min or 0, max = def.max or 0, harmful = def.harmful ~= false,
		helpful = def.helpful == true, line = def.line or 1, kind = def.kind or (def.future and 2) or 1 }
end
function ranges.Forget(id)
	state.spells[id] = nil
	for i = #state.order, 1, -1 do
		if state.order[i] == id then table.remove(state.order, i) end
	end
end
function ranges.Item(id, range, cached) state.items[id] = { range = range, cached = cached ~= false } end
function ranges.Deliver()
	for id in pairs(state.requested) do
		if state.items[id] then state.items[id].cached = true end
	end
end
local MODES = { secret = true, ["nil"] = true, error = true, yes = true, no = true }
function ranges.Answer(question, how, id)
	if how ~= nil and not MODES[how] then error("Mock.ranges.Answer: unknown mode " .. tostring(how), 2) end
	state.answers[question] = state.answers[question] or {}
	state.answers[question][id or "all"] = how
end
function ranges.ClearLog()
	for i = #state.log, 1, -1 do state.log[i] = nil end
	for i = #state.positions, 1, -1 do state.positions[i] = nil end
	for k in pairs(state.calls) do state.calls[k] = nil end
end

local function count(name) state.calls[name] = (state.calls[name] or 0) + 1 end

local function answer(question, id, plain, kind)
	local a = state.answers[question]
	local m = a and (a[id] or a.all)
	if m == "secret" then return Mock.Secret(kind or "boolean") end
	if m == "nil" then return nil end
	if m == "error" then error("mock: " .. question .. " failed", 0) end
	if m == "yes" then return true end
	if m == "no" then return false end
	return plain
end

local function checkNumber(v, name)
	if issecretvalue(v) then error(name .. ": a secret value was handed to the client", 3) end
	if type(v) ~= "number" then error("Usage: " .. name, 3) end
end

local function distanceOf(unit, name)
	if issecretvalue(unit) then error(name .. ": a secret value is not a unit token", 3) end
	if type(unit) ~= "string" then error("Usage: " .. name, 3) end
	local e = units.Resolve(unit)
	return e and e.distance or nil
end

local function within(d, min, max)
	if d == nil then return nil end
	return d >= min and d <= max
end

-- The log and its combat part. Switched off by a test that measures allocations (Mock.ranges.quiet = true).
local function asked(kind, id)
	if state.quiet then return end
	state.log[#state.log + 1] = kind .. " " .. id
	if kind ~= "spell" and (InCombatLockdown() or units.Get("player").combat) then
		state.inCombat[#state.inCombat + 1] = kind .. " " .. id
	end
end

-- Items and interactions ------------------------------------------------------------------------------------------
C_Item = C_Item or {}
function C_Item.DoesItemExistByID(id)
	count("DoesItemExistByID")
	checkNumber(id, "DoesItemExistByID")
	return answer("exists", id, state.items[id] ~= nil)
end
function C_Item.IsItemDataCachedByID(id)
	count("IsItemDataCachedByID")
	checkNumber(id, "IsItemDataCachedByID")
	return answer("cached", id, state.items[id] ~= nil and state.items[id].cached)
end
function C_Item.RequestLoadItemDataByID(id)
	count("RequestLoadItemDataByID")
	checkNumber(id, "RequestLoadItemDataByID")
	state.requested[id] = (state.requested[id] or 0) + 1
end
function C_Item.IsItemInRange(id, unit)
	count("IsItemInRange")
	checkNumber(id, "IsItemInRange")
	asked("item", id)
	local item, plain = state.items[id], nil
	local d = distanceOf(unit, "IsItemInRange")
	if item and item.cached then plain = within(d, 0, item.range) end
	return answer("item", id, plain)
end

function CheckInteractDistance(unit, index)
	count("CheckInteractDistance")
	checkNumber(index, "CheckInteractDistance")
	asked("interact", index)
	return answer("interact", index, within(distanceOf(unit, "CheckInteractDistance"), 0, state.interact[index] or 0) or false)
end

-- The book --------------------------------------------------------------------------------------------------------
-- The lines that hold spells, 1..n, and the spells of one in the order they were learned.
local function lineCount()
	local n = 0
	for _, id in ipairs(state.order) do n = math.max(n, state.spells[id].line) end
	return n
end
local function slotsBefore(line)
	local before, inside = 0, 0
	for _, id in ipairs(state.order) do
		local l = state.spells[id].line
		if l < line then before = before + 1 elseif l == line then inside = inside + 1 end
	end
	return before, inside
end
local function spellAt(slot)
	local n = 0
	for line = 1, lineCount() do
		for _, id in ipairs(state.order) do
			if state.spells[id].line == line then
				n = n + 1
				if n == slot then return id end
			end
		end
	end
	return nil
end

C_SpellBook = C_SpellBook or {}
function C_SpellBook.GetNumSpellBookSkillLines()
	count("GetNumSpellBookSkillLines")
	return answer("book", 0, lineCount(), "number")
end
function C_SpellBook.GetSpellBookSkillLineInfo(index)
	count("GetSpellBookSkillLineInfo")
	checkNumber(index, "GetSpellBookSkillLineInfo")
	if index < 1 or index > lineCount() then return nil end
	local before, inside = slotsBefore(index)
	return { name = "Line " .. index, iconID = 1, itemIndexOffset = before, numSpellBookItems = inside, isGuild = false,
		shouldHide = false }
end
function C_SpellBook.GetSpellBookItemType(slot, bank)
	count("GetSpellBookItemType")
	checkNumber(slot, "GetSpellBookItemType")
	if bank ~= 0 then error("mock: the player's bank is 0", 2) end
	local id = spellAt(slot)
	if not id then return nil end
	return state.spells[id].kind, id, id
end

C_Spell = C_Spell or {}
function C_Spell.GetSpellInfo(id)
	count("GetSpellInfo")
	checkNumber(id, "GetSpellInfo")
	local s = state.spells[id]
	if not s then return nil end
	local max = answer("info", id, s.max, "number")
	return { name = "Spell " .. id, iconID = 1, originalIconID = 1, castTime = 0, minRange = s.min, maxRange = max,
		spellID = id }
end
function C_Spell.IsSpellHarmful(id)
	checkNumber(id, "IsSpellHarmful")
	return state.spells[id] ~= nil and state.spells[id].harmful
end
function C_Spell.IsSpellHelpful(id)
	checkNumber(id, "IsSpellHelpful")
	return state.spells[id] ~= nil and state.spells[id].helpful
end

local plainInRange = C_Spell.IsSpellInRange   -- the answer of 58_spells.lua for a spell outside this book
function C_Spell.IsSpellInRange(id, unit)
	local s = not issecretvalue(id) and state.spells[id]
	if not s then return plainInRange(id, unit) end
	count("IsSpellInRange")
	asked("spell", id)
	return answer("spell", id, within(distanceOf(unit, "IsSpellInRange"), s.min, s.max))
end

-- The position of a unit: no flag of the dump says it is ever secret, the addon tests it anyway.
function UnitPosition(unit)
	count("UnitPosition")
	if type(unit) ~= "string" or issecretvalue(unit) then error("Usage: UnitPosition(unit)", 2) end
	if not state.quiet then state.positions[#state.positions + 1] = unit end
	local a = state.answers.position
	local mode = a and (a[unit] or a.all)
	if mode == "secret" then return Mock.Secret("number"), Mock.Secret("number"), Mock.Secret("number"), Mock.Secret("number") end
	if mode == "nil" then return nil end
	if mode == "error" then error("mock: UnitPosition failed", 0) end
	local e = units.Resolve(unit)
	local p = e and e.position
	if not p then return nil end
	return p[1], p[2], 0, p[3] or 0
end

function UnitRace(unit)
	count("UnitRace")
	if type(unit) ~= "string" or issecretvalue(unit) then error("Usage: UnitRace(unit)", 2) end
	local a = state.answers.race and state.answers.race.all
	if a == "secret" then return Mock.Secret("string"), Mock.Secret("string"), Mock.Secret("number") end
	if a == "nil" then return nil end
	if a == "error" then error("mock: UnitRace failed", 0) end
	return "The " .. state.race, state.race, 1
end
