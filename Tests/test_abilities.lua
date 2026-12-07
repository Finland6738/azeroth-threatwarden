-- Data/Abilities.lua (SPEC-04 §9.3, §9.4; M16.3): the format of the ability table and its rows. Every row has a code,
-- a known class, a known kind and whole spell identifiers; no string is anything but a word of the format; every row
-- of the first table of SPEC-04 §9.4 is there with the same identifiers, in the same order, and no other; no spell
-- name is written in the file, not even in a comment (CA-08). M17.3: the tactical rows of SPEC-04 §10.4 (kinds, forms,
-- creatures, outdoors, removes), each with the same identifiers and in the same order; ForClass with and without
-- them; the creature check of TA-09 with the constant empty (before P16) and set.

local function AB() return Mock.ns.Abilities end

local FIELDS = { row = "string", class = "string", kind = "string", ids = "table", area = "boolean", target = "string" }

local function set(list)
	local out = {}
	for _, v in ipairs(list) do out[v] = true end
	return out
end

-- The rows of SPEC-04 §9.4: code, class, kind, area, ids, reference name.
local function specRows()
	local text = readFile("docs/specs/SPEC-04-alerts-coach.md")
	local section = text:match("### 9%.4 La prima tabella(.-)\n### 9%.5")
	notNil(section, "SPEC-04 §9.4")
	local rows = {}
	for line in section:gmatch("[^\n]+") do
		local code, class, kind, extra, ids, name =
			line:match("^| (R%d+) | `(%u+)` | `(%a+)`(.-) | ([%d, ]+) | %*(.-)%* |")
		if code then
			local list = {}
			for id in ids:gmatch("%d+") do list[#list + 1] = tonumber(id) end
			local target = extra:match("`(%a+)`")
			rows[#rows + 1] = { row = code, class = class, kind = kind, area = target == "area" or nil,
				target = target ~= "area" and target or nil, ids = list, name = name }
		end
	end
	return rows
end

-- The creature words of the notes of SPEC-04 §10.4 (in Italian) as the addon's words.
local CREATURE_WORDS = { bestie = "beast", umanoidi = "humanoid", animali = "critter", ["non morti"] = "undead",
	draghi = "dragonkin", demoni = "demon", elementali = "elemental" }
local REMOVES = { magia = "magic", furia = "enrage" }

-- The rows of SPEC-04 §10.4: code, class, kind, form, ids, reference name and the fields its note gives.
local function tacticRows()
	local text = readFile("docs/specs/SPEC-04-alerts-coach.md")
	local section = text:match("### 10%.4 Il formato e la tabella(.-)\n### 10%.5")
	notNil(section, "SPEC-04 §10.4")
	local rows = {}
	for line in section:gmatch("[^\n]+") do
		local code, class, kind, extra, ids, name, note =
			line:match("^| (R%d+) | `(%u+)` | `(%a+)`(.-) | ([%d, ]+) | %*(.-)%* | (.-) |$")
		if code then
			local list = {}
			for id in ids:gmatch("%d+") do list[#list + 1] = tonumber(id) end
			local row = { row = code, class = class, kind = kind, form = extra:match("`(%a+)`"), ids = list,
				name = name }
			if note:find("`area`", 1, true) then row.area = true end
			if note:find("`outdoors`", 1, true) then row.outdoors = true end
			local creatures = note:match("`creatures` ([^;]+)")
			if creatures then
				row.creatures = {}
				for word in creatures:gmatch("[^,]+") do
					word = word:match("^%s*(.-)%s*$")
					row.creatures[#row.creatures + 1] = CREATURE_WORDS[word] or ("? " .. word)
				end
			end
			local removes = note:match("`removes` (%a+)")
			if removes then row.removes = REMOVES[removes] or ("? " .. removes) end
			rows[#rows + 1] = row
		end
	end
	return rows
end

describe("the format of the table (SPEC-04 §9.3)", function()
	it("has a row code, a known class, a known kind and whole identifiers in every row, and nothing else", function()
		local classes, kinds, targets = set(AB().CLASSES), set(AB().KINDS), set(AB().TARGETS)
		local codes = {}
		truthy(#AB().ROWS >= 13)
		for i, row in ipairs(AB().ROWS) do
			local where = "row " .. i
			for key, value in pairs(row) do
				notNil(FIELDS[key], where .. ": a field outside the format: " .. tostring(key))
				eq(type(value), FIELDS[key], where .. "." .. key)
			end
			matches(row.row, "^R%d+$", where)
			falsy(codes[row.row], "one row per code: " .. row.row)
			codes[row.row] = true
			truthy(classes[row.class], where .. ": class " .. tostring(row.class))
			truthy(kinds[row.kind], where .. ": kind " .. tostring(row.kind))
			truthy(#row.ids >= 1, where .. ": at least one identifier")
			for k, id in pairs(row.ids) do
				eq(type(k), "number", where .. ": a list")
				eq(type(id), "number", where)
				truthy(id > 0 and id % 1 == 0, where .. ": a whole positive identifier " .. tostring(id))
			end
			if row.area ~= nil then eq(row.area, true, where .. ": area is true or absent") end
			if row.area then eq(row.kind, "taunt", where .. ": only a taunt is for an area") end
			if row.target ~= nil then truthy(targets[row.target], where .. ": target " .. row.target) end
			if row.target == "ally" then eq(row.kind, "protect", where) end
		end
	end)

	it("names no string but the words of the format, in the file itself too", function()
		local words = set({ "table", "string", "number" })   -- the type names of its checks
		for _, list in ipairs({ AB().CLASSES, AB().KINDS, AB().TARGETS, AB().TACTIC_KINDS, AB().FORMS,
			AB().CREATURE_WORDS, AB().REMOVES }) do
			for _, w in ipairs(list) do words[w] = true end
		end
		local code = Mock.ReadSource("AzerothThreatwarden/Data/Abilities.lua"):gsub("%-%-[^\n]*", "")
		for literal in code:gmatch('"([^"]*)"') do
			local ok = words[literal] or literal:match("^R%d+$") or literal == "..."
			truthy(ok, "a string that is not a word of the format: " .. literal)
		end
	end)

	it("gives the target of a row: its own, else mob for a taunt and none otherwise", function()
		eq(AB().Target({ kind = "taunt" }), "mob")
		eq(AB().Target({ kind = "lower" }), "none")
		eq(AB().Target({ kind = "protect", target = "ally" }), "ally")
		eq(AB().Target(nil), "none")
	end)

	it("lists the rows of a class in table order, and none for a class without rows", function()
		local codes = {}
		for _, row in ipairs(AB().ForClass("WARRIOR")) do codes[#codes + 1] = row.row end
		deepEq(codes, { "R1", "R2", "R3" })
		deepEq(AB().ForClass("MAGE"), {})
		deepEq(AB().ForClass("WARLOCK"), {})
		deepEq(AB().ForClass(nil), {})
		truthy(AB().IsClass("MAGE"))
		falsy(AB().IsClass("DEATHKNIGHT"))
	end)
end)

describe("the first table (SPEC-04 §9.4)", function()
	it("has every row of the specification with its identifiers, highest rank first, and no other", function()
		local spec = specRows()
		eq(#spec, 13, "R1-R13 in SPEC-04 §9.4")
		eq(#AB().ROWS, #spec)
		for i, want in ipairs(spec) do
			local row = AB().ROWS[i]
			eq(row.row, want.row)
			eq(row.class, want.class, want.row)
			eq(row.kind, want.kind, want.row)
			deepEq(row.ids, want.ids, want.row)
			eq(row.area, want.area, want.row)
			eq(row.target, want.target, want.row)
		end
	end)

	it("has a row for every class but the mage and the warlock, which get the general advice only", function()
		local with = {}
		for _, row in ipairs(AB().ROWS) do with[row.class] = true end
		for _, class in ipairs(AB().CLASSES) do
			eq(with[class] == true, class ~= "MAGE" and class ~= "WARLOCK", class)
		end
	end)

	it("never writes the name of a spell, not even in a comment (CA-08)", function()
		-- as the game writes them (capitalized): the kind `taunt` is a word of the format, the spell *Taunt* is not
		local source = Mock.ReadSource("AzerothThreatwarden/Data/Abilities.lua")
		for _, want in ipairs(specRows()) do
			falsy(source:find(want.name, 1, true), "names " .. want.name)
		end
		for _, want in ipairs(tacticRows()) do
			falsy(source:find(want.name, 1, true), "names " .. want.name)
		end
		local previous, rows = nil, 0
		for line in source:gmatch("[^\n]+") do
			local code = line:match('^%s*{ row = "(R%d+)"')
			if code then
				rows = rows + 1
				local section = tonumber(code:sub(2)) <= 13 and "§9.4 " or "§10.4 "
				eq(previous, "-- " .. section .. code, "the comment of a row says only its row")
			end
			previous = line:match("^%s*(.-)%s*$")
		end
		eq(rows, 48)
	end)
end)

describe("the tactical table (SPEC-04 §10.3, §10.4; M17.3)", function()
	local TACTIC_FIELDS = { row = "string", class = "string", kind = "string", form = "string", ids = "table",
		area = "boolean", creatures = "table", outdoors = "boolean", removes = "string" }

	it("has the kinds, the forms in the order of the rules, the creature words and the buffs of the specification",
		function()
		deepEq(AB().TACTIC_KINDS, { "control", "interrupt", "silence", "weaken", "strip" })
		deepEq(AB().FORMS, { "stun", "incap", "root", "slow" })
		deepEq(AB().CREATURE_WORDS, { "beast", "dragonkin", "demon", "elemental", "humanoid", "undead", "critter" })
		deepEq(AB().REMOVES, { "magic", "enrage" })
		for _, kind in ipairs(AB().TACTIC_KINDS) do truthy(AB().IsTactic(kind), kind) end
		for _, kind in ipairs(AB().KINDS) do falsy(AB().IsTactic(kind), kind) end
		falsy(AB().IsTactic(nil))
	end)

	it("keeps the creature numbers empty until probe P16 gives them (SPEC-04 §10.9, Q98)", function()
		deepEq(AB().CREATURE, {})
	end)

	it("has the format of §10.4 in every row: a form for control only, removes for strip only, known words", function()
		local classes, kinds, forms = set(AB().CLASSES), set(AB().TACTIC_KINDS), set(AB().FORMS)
		local creatures, removes = set(AB().CREATURE_WORDS), set(AB().REMOVES)
		local codes = {}
		for _, row in ipairs(AB().ROWS) do codes[row.row] = true end
		for i, row in ipairs(AB().TACTIC_ROWS) do
			local where = "tactical row " .. i
			for key, value in pairs(row) do
				notNil(TACTIC_FIELDS[key], where .. ": a field outside the format: " .. tostring(key))
				eq(type(value), TACTIC_FIELDS[key], where .. "." .. key)
			end
			matches(row.row, "^R%d+$", where)
			falsy(codes[row.row], "one row per code: " .. row.row)
			codes[row.row] = true
			truthy(classes[row.class], where)
			truthy(kinds[row.kind], where .. ": kind " .. tostring(row.kind))
			eq(row.form ~= nil, row.kind == "control", where .. ": a form for control only")
			if row.form then truthy(forms[row.form], where) end
			eq(row.removes ~= nil, row.kind == "strip", where .. ": removes for strip only")
			if row.removes then truthy(removes[row.removes], where) end
			for _, word in ipairs(row.creatures or {}) do truthy(creatures[word], where .. ": " .. word) end
			if row.area ~= nil then eq(row.area, true, where) end
			if row.outdoors ~= nil then eq(row.outdoors, true, where) end
			truthy(#row.ids >= 1, where)
			for _, id in ipairs(row.ids) do truthy(id > 0 and id % 1 == 0, where .. ": " .. id) end
			eq(AB().Target(row), "mob", where .. ": a tactical tool is for the mob")
		end
	end)

	it("has every row of SPEC-04 §10.4 with its identifiers and fields, in the same order, and no other", function()
		local spec = tacticRows()
		eq(#spec, 35, "R14-R48 in SPEC-04 §10.4")
		eq(#AB().TACTIC_ROWS, #spec)
		for i, want in ipairs(spec) do
			local row = AB().TACTIC_ROWS[i]
			eq(row.row, want.row)
			eq(row.class, want.class, want.row)
			eq(row.kind, want.kind, want.row)
			eq(row.form, want.form, want.row)
			deepEq(row.ids, want.ids, want.row)
			eq(row.area, want.area, want.row)
			eq(row.outdoors, want.outdoors, want.row)
			deepEq(row.creatures, want.creatures, want.row)
			eq(row.removes, want.removes, want.row)
		end
	end)

	it("adds the tactical rows of a class after the threat ones only when asked", function()
		local codes = {}
		for _, row in ipairs(AB().ForClass("WARRIOR", true)) do codes[#codes + 1] = row.row end
		deepEq(codes, { "R1", "R2", "R3", "R14", "R15", "R24", "R34", "R41", "R42" })
		codes = {}
		for _, row in ipairs(AB().ForClass("MAGE", true)) do codes[#codes + 1] = row.row end
		deepEq(codes, { "R17", "R25", "R32", "R38" })
		deepEq(AB().ForClass("MAGE", false), {})
		deepEq(AB().ForClass(nil, true), {})
	end)

	it("gives every class with a tactical row at least one", function()
		local with = {}
		for _, row in ipairs(AB().TACTIC_ROWS) do with[row.class] = true end
		for _, class in ipairs(AB().CLASSES) do truthy(with[class], class) end
	end)

	it("fits a creature only with a readable number of the constant (TA-09)", function()
		local sheep = AB().TACTIC_ROWS[12]
		eq(sheep.row, "R25")
		truthy(AB().FitsCreature(AB().TACTIC_ROWS[1], nil), "a row without creatures fits any mob")
		falsy(AB().FitsCreature(sheep, 7), "the constant is empty before P16")
		falsy(AB().FitsCreature(sheep, nil))
		AB().CREATURE.humanoid = 7
		AB().CREATURE.undead = 6
		truthy(AB().FitsCreature(sheep, 7))
		falsy(AB().FitsCreature(sheep, 6), "another type")
		falsy(AB().FitsCreature(sheep, "7"), "not a number")
		AB().CREATURE.humanoid, AB().CREATURE.undead = nil, nil
	end)
end)

describe("the per-class check list (M16.5, docs/checklists/abilities.md)", function()
	it("has one entry per row of the table, with the same identifiers, and no other", function()
		local text = readFile("docs/checklists/abilities.md")
		local listed, n = {}, 0
		for code, ids in text:gmatch("\n| (R%d+) | ([%d, ]+) |") do
			isNil(listed[code], "listed once: " .. code)
			listed[code], n = ids, n + 1
		end
		for _, row in ipairs(AB().ROWS) do
			eq(listed[row.row], table.concat(row.ids, ", "), row.row)
		end
		-- M17.5: the tactical rows R14-R48 are listed too, with the same identifiers
		for _, row in ipairs(AB().TACTIC_ROWS) do
			eq(listed[row.row], table.concat(row.ids, ", "), row.row)
		end
		eq(n, #AB().ROWS + #AB().TACTIC_ROWS)
	end)
end)
