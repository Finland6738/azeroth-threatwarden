-- Data/AbilityBook.lua (SPEC-04 §9.1, §9.5, §9.8; CA-01-CA-03, CA-09, CA-10; M16.3): the threat tools the character
-- knows. Every class of the table with its tools known and not known; the highest rank known; an unknown, missing or
-- secret answer never yields a tool (F3 false, nil, secret, error, another type, a missing call); the class secret,
-- unknown or failing; the readiness (F5 ready, not ready, secret, nil, error) and F7 false; the events of F11 with
-- their limit of once a second; nothing read with the switch, the Coach or the setting off; the capability
-- `abilities`; the *Advice* section of /atw debug with row codes and identifiers, never a name; no allocation after
-- the warm-up. The mock client is Tests/mock/58_spells.lua.

local function B() return Mock.ns.AbilityBook end
local function S() return Mock.spells end

local function on(M) M.features = { classadvice = true } end

local function as(class) return function(M) on(M); M.player.class = class end end

-- The codes and identifiers of the known tools of a kind, as "R7=11303".
local function tools(kind)
	local out = {}
	for _, tool in ipairs(B().For(kind)) do out[#out + 1] = tool.row .. "=" .. tostring(tool.id) end
	return out
end

local function allTools()
	local out = {}
	for _, kind in ipairs({ "drop", "lower", "taunt", "protect" }) do
		for _, t in ipairs(tools(kind)) do out[#out + 1] = kind .. " " .. t end
	end
	return out
end

-- The rebuild after a change of the spells: the event, then the rest of the second.
local function changed()
	Mock.Fire("SPELLS_CHANGED")
	Mock.Advance(1.1)
end

local function rowStatus(code)
	for _, entry in ipairs(B().rows) do
		if entry.row.row == code then return entry.status, entry.reason end
	end
	return nil
end

local function counter(event)
	local n = { 0 }
	Mock.ns.Bus.On(event, function() n[1] = n[1] + 1 end)
	return n
end

local function spellCalls()
	local n = 0
	for _, v in pairs(S().calls) do n = n + v end
	return n
end

describe("every class of the table (SPEC-04 §9.4, CA-01)", function()
	before_boot(on)

	-- The class, its rows (code, kind, highest identifier) as SPEC-04 §9.4 has them.
	local CLASSES = {
		WARRIOR = { { "R1", "taunt", 355 }, { "R2", "taunt", 20560 }, { "R3", "taunt", 1161 } },
		DRUID = { { "R4", "taunt", 6795 }, { "R5", "taunt", 5209 }, { "R6", "lower", 9892 } },
		ROGUE = { { "R7", "lower", 25302 }, { "R8", "drop", 1857 } },
		PRIEST = { { "R9", "lower", 10942 } },
		HUNTER = { { "R10", "drop", 5384 } },
		PALADIN = { { "R11", "protect", 1038 }, { "R12", "protect", 25895 } },
		SHAMAN = { { "R13", "lower", 25908 } },
	}

	it("has a test for every class with rows", function()
		local seen = {}
		for _, row in ipairs(Mock.ns.Abilities.ROWS) do seen[row.class] = true end
		for class in pairs(seen) do notNil(CLASSES[class], class) end
	end)

	for class, rows in pairs(CLASSES) do
		it(class .. ": its tools when it knows them, none when it does not", function()
			Mock.player.class = class
			changed()
			eq(B().class, class)
			eq(#B().rows, #rows)
			deepEq(allTools(), {}, "nothing learned: no tool")
			for _, r in ipairs(rows) do eq(rowStatus(r[1]), "not-known", r[1]) end
			for _, r in ipairs(rows) do S().Learn(r[3]) end
			changed()
			for _, r in ipairs(rows) do
				eq(rowStatus(r[1]), "known", r[1])
				local found = false
				for _, tool in ipairs(B().For(r[2])) do
					if tool.row == r[1] then
						found = true
						eq(tool.id, r[3], r[1])
						eq(tool.kind, r[2])
					end
				end
				truthy(found, r[1] .. " in For(" .. r[2] .. ")")
			end
			eq(B().Count(), #rows)
			for _, r in ipairs(rows) do S().Forget(r[3]) end
			changed()
			deepEq(allTools(), {}, "forgotten again")
		end)
	end

	for _, class in ipairs({ "MAGE", "WARLOCK" }) do
		it(class .. ": no row, no spell asked, only the general advice", function()
			S().Learn(355, 25302, 10942, 5384)
			Mock.player.class = class
			local before = S().KnownCalls()
			changed()
			eq(B().class, class)
			eq(#B().rows, 0)
			deepEq(allTools(), {})
			eq(S().KnownCalls(), before, "no known call for a class without rows")
			eq(Mock.ns.Compat.Capability("abilities"), "available", "the class read proves it")
			contains(table.concat(B().DebugLines(), "\n"), "no row for this class")
		end)
	end
end)

describe("the highest rank known (SPEC-04 §9.3)", function()
	before_boot(as("ROGUE"))

	it("takes the first identifier the client says is known, highest first", function()
		S().Learn(6768, 1966)
		changed()
		deepEq(tools("lower"), { "R7=6768" })
		S().Learn(8637)
		changed()
		deepEq(tools("lower"), { "R7=8637" })
		S().Learn(25302)
		changed()
		deepEq(tools("lower"), { "R7=25302" })
		S().Learn(1856)
		changed()
		deepEq(tools("drop"), { "R8=1856" })
	end)

	it("keeps the same tool table across rebuilds (the Coach may hold it)", function()
		S().Learn(11303)
		changed()
		local tool = B().For("lower")[1]
		S().Learn(25302)
		changed()
		eq(B().For("lower")[1], tool)
		eq(tool.id, 25302)
	end)

	it("goes on to a lower rank after an unreadable answer for a higher one", function()
		S().Learn(11303)
		S().Answer("known", "secret", 25302)
		changed()
		deepEq(tools("lower"), { "R7=11303" })
		eq(rowStatus("R7"), "known")
	end)
end)

describe("an unknown, missing or secret answer never yields a tool (CA-01)", function()
	before_boot(as("ROGUE"))

	for _, mode in ipairs({ "secret", "nil", "error", "number" }) do
		it("F3 answering " .. mode, function()
			S().Learn(25302, 1857)
			S().Answer("known", mode)
			changed()
			deepEq(allTools(), {})
			local status, reason = rowStatus("R7")
			eq(status, "not-readable")
			eq(reason, ({ secret = "secret", ["nil"] = "nil", error = "error", number = "nil" })[mode])
			eq(B().Count(), 0)
		end)
	end

	it("F3 answering false: not known", function()
		changed()
		deepEq(allTools(), {})
		eq(rowStatus("R7"), "not-known")
	end)

	it("a secret F3 makes the capability restricted (from unknown only), a readable one available", function()
		T.boot(function(M)
			as("ROGUE")(M)
			M.spells.Learn(25302)
			M.spells.Answer("known", "secret")
		end)
		eq(Mock.ns.Compat.Capability("abilities"), "restricted")
		S().Answer("known", nil)
		changed()
		eq(Mock.ns.Compat.Capability("abilities"), "available")
		deepEq(tools("lower"), { "R7=25302" })
	end)

	it("IsPlayerSpell answers when C_SpellBook.IsSpellKnown is missing", function()
		Mock.Remove("C_SpellBook.IsSpellKnown")
		S().Learn(1857)
		changed()
		deepEq(tools("drop"), { "R8=1857" })
		truthy((S().calls.IsPlayerSpell or 0) > 0)
	end)

	it("no tool and the capability missing when neither known call exists", function()
		S().Learn(25302, 1857)
		Mock.Remove("C_SpellBook.IsSpellKnown")
		Mock.Remove("IsPlayerSpell")
		changed()
		deepEq(allTools(), {})
		eq(rowStatus("R7"), "not-readable")
		eq(Mock.ns.Compat.Capability("abilities"), "missing")
	end)

	it("the capability starts missing without the known calls (SPEC-01 §8.4)", function()
		T.boot(function(M)
			on(M)
			M.Remove("C_SpellBook.IsSpellKnown")
			M.Remove("IsPlayerSpell")
		end)
		eq(Mock.ns.Compat.Capability("abilities"), "missing")
		T.boot(function(M)
			on(M)
			M.Remove("UnitClassBase")
		end)
		eq(Mock.ns.Compat.Capability("abilities"), "missing")
		eq(B().classReason, "missing")
		deepEq(allTools(), {})
	end)
end)

describe("the class (SPEC-04 §9.1 F1)", function()
	before_boot(as("ROGUE"))

	for _, mode in ipairs({ "secret", "nil", "error", "other" }) do
		it("an empty book when the class answers " .. mode, function()
			S().Learn(25302, 1857)
			changed()
			eq(B().Count(), 2)
			S().Answer("class", mode)
			local before = S().KnownCalls()
			changed()
			isNil(mode ~= "other" and B().class or nil)
			deepEq(allTools(), {})
			eq(S().KnownCalls(), before, "no known call without a class of the table")
			if mode == "secret" then
				eq(B().classReason, "secret")
			elseif mode == "other" then
				eq(B().class, "DEATHKNIGHT")
				eq(#B().rows, 0)
			else
				eq(B().classReason, mode)
			end
		end)
	end

	it("a secret class at the first reading makes the capability restricted", function()
		T.boot(function(M)
			on(M)
			M.spells.Answer("class", "secret")
		end)
		eq(Mock.ns.Compat.Capability("abilities"), "restricted")
		eq(B().classReason, "secret")
		deepEq(allTools(), {})
	end)
end)

describe("ready, not ready, not readable (SPEC-04 §9.1 F5, F7; CA-02, CA-03)", function()
	before_boot(function(M)
		as("PRIEST")(M)
		M.spells.Learn(10942)
	end)

	local function fade() return B().For("lower")[1] end

	it("reads ready and not ready only where the client answers readably", function()
		notNil(fade())
		eq(B().Check(fade()), "ready")
		eq(fade().usable, true)
		S().Cooldown(10942, 30)
		eq(B().Check(fade()), "not-ready")
		Mock.Advance(31)
		eq(B().Check(fade()), "ready")
	end)

	for _, mode in ipairs({ "secret", "values", "zero-secret", "nil", "error" }) do
		it("says not readable when the cooldown answers " .. mode, function()
			S().Cooldown(10942, 30)
			S().Answer("cooldown", mode)
			eq(B().Check(fade()), "not-readable")
			eq(fade().ready, "not-readable")
		end)
	end

	it("not readable when the cooldown call is missing", function()
		Mock.Remove("C_Spell.GetSpellCooldownDuration")
		eq(B().Check(fade()), "not-readable")
	end)

	it("keeps a readable false of F7, and nothing else, as unusable", function()
		S().Unusable(10942, true)
		B().Check(fade())
		eq(fade().usable, false)
		for _, mode in ipairs({ "secret", "nil", "error" }) do
			S().Answer("usable", mode)
			B().Check(fade())
			isNil(fade().usable, mode)
		end
	end)

	it("asks at most two game calls per check and counts the answers per kind", function()
		local before = spellCalls()
		B().Check(fade())
		eq(spellCalls() - before, 2)
		S().Answer("cooldown", "secret")
		B().Check(fade())
		local c = B().readyStats.lower
		truthy(c.ready >= 1)
		truthy(c["not-readable"] >= 1)
	end)

	it("never keeps the cooldown object", function()
		B().Watch(fade())
		B().Check(fade())
		truthy(S().objects > 0)
		local function find(t, seen)
			if seen[t] then return false end
			seen[t] = true
			if rawget(t, "__duration") then return true end
			for _, v in pairs(t) do
				if type(v) == "table" and find(v, seen) then return true end
			end
			return false
		end
		falsy(find(B(), {}), "no duration object in the book")
		falsy(find(Mock.ns.Compat, {}), "nor in Compat")
	end)

	it("refuses a tool it does not know", function()
		isNil(B().Check({ row = "R9", kind = "lower", id = false }))
		isNil(B().Check(nil))
	end)
end)

describe("the events of F11 (SPEC-04 §9.8)", function()
	before_boot(function(M)
		as("ROGUE")(M)
		M.spells.Learn(25302)
	end)

	it("registers the eight events while it reads", function()
		for _, event in ipairs(B().REBUILD_EVENTS) do truthy(B().registered[event], event) end
		for _, event in ipairs(B().READY_EVENTS) do truthy(B().registered[event], event) end
	end)

	for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "SPELLS_CHANGED", "LEARNED_SPELL_IN_SKILL_LINE", "PLAYER_LEVEL_UP",
		"PLAYER_TALENT_UPDATE" }) do
		it("rebuilds at " .. event, function()
			Mock.Advance(3)
			S().Learn(1857)
			local seen = counter("ABILITY_BOOK_CHANGED")
			Mock.Fire(event, 1857)
			deepEq(tools("drop"), { "R8=1857" })
			eq(seen[1], 1)
		end)
	end

	it("rebuilds at most once a second: a burst is one rebuild now and one at the end of the second", function()
		Mock.Advance(3)
		local before = B().stats.rebuilds
		for _ = 1, 10 do Mock.Fire("SPELLS_CHANGED") end
		eq(B().stats.rebuilds - before, 1)
		S().Learn(1857)
		Mock.Advance(1.1)
		eq(B().stats.rebuilds - before, 2)
		deepEq(tools("drop"), { "R8=1857" })
	end)

	it("emits nothing when a rebuild finds the same book", function()
		Mock.Advance(2)
		local seen = counter("ABILITY_BOOK_CHANGED")
		changed()
		eq(seen[1], 0)
	end)

	it("checks the watched tool again at the readiness events, at most once a second", function()
		local tool = B().For("lower")[1]
		eq(B().Watch(tool), "ready")
		Mock.Advance(2)
		local seen = counter("ABILITY_BOOK_CHANGED")
		S().Cooldown(25302, 10)
		Mock.Fire("SPELL_UPDATE_COOLDOWN", 25302)
		eq(tool.ready, "not-ready")
		eq(seen[1], 1)
		local checks = B().stats.checks
		for _ = 1, 5 do Mock.Fire("SPELL_UPDATE_USABLE") end
		Mock.Fire("UPDATE_SHAPESHIFT_FORM")
		eq(B().stats.checks, checks, "within the second: waits")
		Mock.Advance(1.1)
		eq(B().stats.checks, checks + 1, "one check at the end of the second")
		Mock.Advance(10)
		Mock.Fire("SPELL_UPDATE_COOLDOWN", 25302)
		eq(tool.ready, "ready")
		eq(seen[1], 2)
	end)

	it("reads nothing at the readiness events without a watched tool", function()
		B().Watch(nil)
		Mock.Advance(2)
		local before = spellCalls()
		Mock.Fire("SPELL_UPDATE_COOLDOWN", 25302)
		Mock.Fire("SPELL_UPDATE_USABLE")
		Mock.Advance(2)
		eq(spellCalls(), before)
	end)

	it("checks the tools of WatchAlso (the plates' advice, M15.7) with the readiness events, and only them", function()
		local lower = B().For("lower")[1]
		notNil(lower)
		B().Watch(nil)
		eq(B().WatchAlso({ lower }, 1), 1)
		eq(B().alsoCount, 1)
		Mock.Advance(2)
		local tool = lower
		tool.ready = false
		local before = B().stats.checks
		Mock.Fire("SPELL_UPDATE_COOLDOWN", 25302)
		Mock.Advance(1.1)
		eq(B().stats.checks, before + 1, "one check of the extra tool")
		eq(tool.ready, "ready")
		-- a tool that becomes not ready is told with ABILITY_BOOK_CHANGED
		local changes = 0
		Mock.ns.Bus.On("ABILITY_BOOK_CHANGED", function() changes = changes + 1 end)
		Mock.spells.Answer("cooldown", "values")
		Mock.Advance(2)
		Mock.Fire("SPELL_UPDATE_COOLDOWN", 25302)
		Mock.Advance(1.1)
		truthy(changes >= 1 or tool.ready ~= "ready")
		-- the list is copied: emptying it stops the checks; the book copies, never keeps the caller's table
		eq(B().WatchAlso({}, 0), 0)
		eq(B().alsoCount, 0)
		before = B().stats.checks
		Mock.Fire("SPELL_UPDATE_COOLDOWN", 25302)
		Mock.Advance(2)
		eq(B().stats.checks, before)
		eq(#Mock.errors, 0)
	end)

	it("forgets the extra tools when the book stops reading", function()
		B().WatchAlso({ B().For("lower")[1] }, 1)
		Mock.ns.Config:Set("account.settings.advice.enabled", false)
		eq(B().alsoCount, 0)
		eq(B().WatchAlso({ true }, 1), 0, "a stopped book watches nothing")
	end)
end)

describe("nothing is read with the switch off (CA-10)", function()
	-- `rangebands` off too: it listens to SPELLS_CHANGED for itself (M21.3)
	before_boot(function(M) M.features = { rangebands = false }; M.player.class = "ROGUE"; M.spells.Learn(25302, 1857) end)

	it("no listener, no event, no call, no book and no debug section", function()
		eq(Mock.ns.Features.On("classadvice"), false)
		falsy(B().enabled)
		falsy(B().active)
		for _, event in ipairs({ "SPELLS_CHANGED", "LEARNED_SPELL_IN_SKILL_LINE", "PLAYER_LEVEL_UP", "PLAYER_TALENT_UPDATE",
			"SPELL_UPDATE_COOLDOWN", "SPELL_UPDATE_USABLE", "UPDATE_SHAPESHIFT_FORM" }) do
			eq(Mock.Listeners(event), 0, event)
			Mock.Fire(event)
		end
		Mock.Advance(3)
		eq(spellCalls(), 0, "no spell call and no class call")
		isNil(S().calls.UnitClassBase)
		deepEq(allTools(), {})
		eq(B().Count(), 0)
		isNil(B().Check({ id = 25302, kind = "lower" }))
		local titles = {}
		for _, section in ipairs(AzerothThreatwarden.debugSections) do titles[section.title] = true end
		falsy(titles.Advice, "no debug section")
		eq(Mock.ns.Compat.Capability("abilities"), "unknown")
	end)
end)

describe("nothing is read with the Coach or the advice off (CA-10)", function()
	before_boot(function(M)
		as("ROGUE")(M)
		M.spells.Learn(25302)
	end)

	it("stops, empties the book and lets the events go when the Coach is turned off, and reads again after", function()
		eq(B().Count(), 1)
		local seen = counter("ABILITY_BOOK_CHANGED")
		Mock.ns.Config:Set("account.settings.coach.enabled", false)
		falsy(B().active)
		eq(B().why, "coach")
		eq(seen[1], 1)
		eq(B().Count(), 0)
		for _, event in ipairs(B().REBUILD_EVENTS) do falsy(B().registered[event], event) end
		local before = spellCalls()
		Mock.Fire("SPELLS_CHANGED")
		Mock.Advance(2)
		eq(spellCalls(), before)
		Mock.ns.Config:Set("account.settings.coach.enabled", true)
		truthy(B().active)
		eq(B().Count(), 1)
	end)

	it("stops with settings.advice.enabled off (the key of M16.5)", function()
		local settings = Mock.ns.Config.db.account.settings
		settings.advice = { enabled = false }
		Mock.ns.Bus.Emit("CONFIG_CHANGED", B().ADVICE_SETTING)
		falsy(B().active)
		eq(B().why, "setting")
		eq(B().Count(), 0)
		settings.advice = nil
		Mock.ns.Bus.Emit("CONFIG_CHANGED", B().ADVICE_SETTING)
		truthy(B().active)
	end)

	it("reads nothing when the coach switch is off", function()
		T.boot(function(M)
			M.features = { classadvice = true, coach = false }
			M.player.class = "ROGUE"
			M.spells.Learn(25302)
		end)
		truthy(B().enabled)
		falsy(B().active)
		eq(B().why, "coach")
		eq(spellCalls(), 0)
	end)
end)

describe("the Advice section of /atw debug (SPEC-04 §9.8, CA-09)", function()
	before_boot(function(M)
		as("ROGUE")(M)
		M.spells.Learn(11303)
		M.spells.Missing(1857, true)
		M.spells.Missing(1856, true)
	end)

	it("says the switch, the class, each row with its identifier or why, and the answers per kind; never a name",
		function()
		B().Check(B().For("lower")[1])
		local text = table.concat(B().DebugLines(), "\n")
		contains(text, "switch on")
		contains(text, "class: ROGUE")
		contains(text, "R7 lower: known 11303 · ready")
		contains(text, "R8 drop: does not exist")
		contains(text, "lower 1/0/0")
		contains(text, "capability available")
		falsy(text:find("Spell ", 1, true), "no name of the game")
		local report = Mock.ns.Diagnostics.Report()
		contains(report, "== Advice ==")
		contains(report, "R7 lower: known 11303")
		falsy(report:find("Spell 11303", 1, true), "no name in the report")
	end)

	it("says not known for an identifier that exists, and not readable with the reason", function()
		S().Missing(1857, false)
		S().Missing(1856, false)
		changed()
		contains(table.concat(B().DebugLines(), "\n"), "R8 drop: not known")
		S().Answer("known", "secret", 1857)
		changed()
		contains(table.concat(B().DebugLines(), "\n"), "R8 drop: not readable (secret)")
	end)

	it("puts no spell name on the Bus: ABILITY_BOOK_CHANGED has no argument", function()
		local args = {}
		Mock.ns.Bus.On("ABILITY_BOOK_CHANGED", function(...) args[#args + 1] = select("#", ...) end)
		S().Learn(25302)
		changed()
		deepEq(args, { 0 })
	end)
end)

describe("the cost (SPEC-04 §9.8, ARC-06)", function()
	before_boot(function(M)
		as("PRIEST")(M)
		M.spells.Learn(10942)
		M.spells.Answer("cooldown", "nil")   -- the mock's duration object is the mock's allocation, not the book's
	end)

	it("allocates nothing in a rebuild or a check after the warm-up", function()
		local tool = B().For("lower")[1]
		local function work()
			B().Rebuild()
			B().Check(tool)
		end
		for _ = 1, 3 do work() end
		local grown = math.huge
		for _ = 1, 3 do
			collectgarbage("collect")
			collectgarbage("stop")
			work()
			local before = collectgarbage("count")
			for _ = 1, 50 do work() end
			grown = math.min(grown, collectgarbage("count") - before)
			collectgarbage("restart")
		end
		T.log(("a rebuild and a check: %.1f bytes allocated"):format(grown * 1024 / 50))
		eq(grown, 0)
	end)

	it("asks one known call per identifier up to the known one, and the class once, per rebuild", function()
		local before = spellCalls()
		B().Rebuild()
		eq(spellCalls() - before, 2, "UnitClassBase and one known call for R9 (its highest rank is known)")
	end)
end)

describe("the tactical tools (M17.3, SPEC-04 §10.3, §10.4, §10.8; TA-09, TA-10, TA-13)", function()
	local function tactics(class)
		return function(M)
			M.features = { classadvice = true, tactics = true }
			M.player.class = class
		end
	end

	local function codes(list)
		local out = {}
		for _, tool in ipairs(list) do out[#out + 1] = tool.row .. "=" .. tostring(tool.id) end
		return out
	end

	describe("with the switch off", function()
		before_boot(function(M)
			as("WARRIOR")(M)
			M.spells.Learn(6554, 12809, 11556)
		end)

		it("keeps the book of v0.16.0: no tactical row, no tactical tool, no tactical call", function()
			falsy(B().tactics)
			for _, kind in ipairs(Mock.ns.Abilities.TACTIC_KINDS) do deepEq(B().For(kind), {}, kind) end
			deepEq(B().For("control", "stun"), {})
			for _, entry in ipairs(B().rows) do
				falsy(Mock.ns.Abilities.IsTactic(entry.row.kind), entry.row.row)
			end
			local text = table.concat(B().DebugLines(), "\n")
			falsy(text:find("R14", 1, true), "no tactical row in the Advice section")
			falsy(text:find("interrupt", 1, true))
		end)
	end)

	describe("with the switch on", function()
		before_boot(function(M)
			tactics("WARRIOR")(M)
			M.spells.Learn(6554, 1672, 12809, 7372, 11556)
		end)

		it("adds the class's tactical rows and gives the tools per kind and per form, highest rank known", function()
			truthy(B().tactics)
			deepEq(codes(B().For("interrupt")), { "R14=6554", "R15=1672" })
			deepEq(codes(B().For("control")), { "R24=12809", "R34=7372" })
			deepEq(codes(B().For("control", "stun")), { "R24=12809" })
			deepEq(codes(B().For("control", "slow")), { "R34=7372" })
			deepEq(B().For("control", "incap"), {})
			deepEq(B().For("interrupt", "stun"), {}, "a form of control only")
			deepEq(codes(B().For("weaken")), { "R41=11556" })
			deepEq(B().For("strip"), {})
			deepEq(codes(B().For("taunt")), {}, "the threat tools stay as they are")
			local tool = B().For("control", "stun")[1]
			eq(tool.kind, "control")
			eq(tool.form, "stun")
			eq(tool.target, "mob")
			eq(B().For("weaken")[1].area, true)
		end)

		it("takes the tactical rows out when settings.tactics.enabled is off, and back", function()
			local changes = counter("ABILITY_BOOK_CHANGED")
			local settings = Mock.ns.Config.db.account.settings
			settings.tactics = { enabled = false }
			Mock.ns.Bus.Emit("CONFIG_CHANGED", "account.settings.tactics.enabled")
			falsy(B().tactics)
			deepEq(B().For("interrupt"), {})
			eq(changes[1], 1)
			settings.tactics = nil
			Mock.ns.Bus.Emit("CONFIG_CHANGED", "account.settings.tactics.enabled")
			truthy(B().tactics)
			eq(#B().For("interrupt"), 2)
			eq(changes[1], 2)
		end)

		it("lists the tactical rows with their form in the Advice section", function()
			local text = table.concat(B().DebugLines(), "\n")
			contains(text, "R24 control stun: known 12809")
			contains(text, "R14 interrupt: known 6554")
			contains(text, "interrupt 0/0/0")
		end)
	end)

	describe("which tool fits a mob", function()
		before_boot(function(M)
			tactics("DRUID")(M)
			M.spells.Learn(18658, 9853)
		end)

		it("shows a row with creatures only for a readable number of Abilities.CREATURE (TA-09, Q98)", function()
			local sleep = B().For("control", "incap")[1]
			eq(sleep.row, "R28")
			deepEq(sleep.creatures, { "beast", "dragonkin" })
			falsy(B().Fits(sleep, 1, true), "the constant is empty before P16")
			falsy(B().Fits(sleep, nil, true))
			Mock.ns.Abilities.CREATURE.beast = 1
			truthy(B().Fits(sleep, 1, true))
			falsy(B().Fits(sleep, 2, true), "another type")
			falsy(B().Fits(sleep, nil, true), "unknown type")
			Mock.ns.Abilities.CREATURE.beast = nil
		end)

		it("shows a row outdoors only with a readable true of IsOutdoors (TA-10)", function()
			local roots = B().For("control", "root")[1]
			eq(roots.row, "R33")
			truthy(roots.outdoors)
			truthy(B().Fits(roots, nil, true))
			falsy(B().Fits(roots, nil, false))
			falsy(B().Fits(roots, nil, nil), "unknown: not shown")
			falsy(B().Fits(nil, nil, true))
		end)
	end)
end)
