-- Data/Abilities.lua (SPEC-04 §9.3, §9.4; M16.3): the format of the ability table and its rows. Every row has a code,
-- a known class, a known kind and whole spell identifiers; no string is anything but a word of the format; every row
-- of the first table of SPEC-04 §9.4 is there with the same identifiers, in the same order, and no other; no spell
-- name is written in the file, not even in a comment (CA-08).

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
		local words = set({ "table", "string" })   -- the type names of its two checks
		for _, list in ipairs({ AB().CLASSES, AB().KINDS, AB().TARGETS }) do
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
		local previous, rows = nil, 0
		for line in source:gmatch("[^\n]+") do
			local code = line:match('^%s*{ row = "(R%d+)"')
			if code then
				rows = rows + 1
				eq(previous, "-- §9.4 " .. code, "the comment of a row says only its row")
			end
			previous = line:match("^%s*(.-)%s*$")
		end
		eq(rows, 13)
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
		eq(n, #AB().ROWS)
	end)
end)
