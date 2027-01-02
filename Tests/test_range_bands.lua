-- Data/RangeBands.lua: the distance band from the game's yes-or-no range answers (SPEC-11 §1.1, §2, §13.4; M21.3; issue
-- #206; ADR 0031): Narrow with the answers in every order; Band with its stop at the first yes, the reserves, the 12
-- calls, every `why`; the questions from the book, the items and the interactions; the item data; the races; Text; the
-- events that only mark; no item or interaction question in combat (SPEC-09 Q148); no allocation; the Bus and /atw debug
-- without names. The ranges are LibRangeCheck's, none tried on Forever [probe P19].

local HUGE = math.huge
local function RB() return Mock.ns.RangeBands end
local function R() return Mock.ranges end

local function setup(M)
	-- without the player's switches: with them the bands stop while neither the proximity nor the group distance is on
	-- (the describe on the *Features* page, below)
	M.features = { rangebands = true, featuretoggles = false }
	M.units.Add("orc", { hostile = true, distance = 13, name = "Grimtotem" })
	M.units.SetToken("target", "orc")
end

local ITEMS = { { 8149, 5 }, { 17626, 10 }, { 4559, 15 }, { 10645, 20 }, { 13289, 25 }, { 835, 30 }, { 18904, 35 },
	{ 4945, 40 }, { 221316, 45 } }
local function allItems(M)
	for _, row in ipairs(ITEMS) do M.ranges.Item(row[1], row[2]) end
end

local function at(distance) Mock.units.Get("orc").distance = distance end
local function band(unit) return { RB().Band(unit or "target") } end

-- "5 item 8149", with the reserves after " > ".
local function shape()
	local out = {}
	for i, q in ipairs(RB().questions) do
		local text = {}
		while q do
			text[#text + 1] = ("%g%s %s %s"):format(q.range, q.min > 0 and ("/" .. q.min) or "", q.source, q.id)
			q = q.reserve
		end
		out[i] = table.concat(text, " > ")
	end
	return out
end

local function rangesOf()
	local out = {}
	for i, q in ipairs(RB().questions) do out[i] = q.range end
	return out
end

-- Every order of the list.
local function permutations(list, n, fn)
	n = n or #list
	if n == 1 then return fn(list) end
	for i = 1, n do
		list[i], list[n] = list[n], list[i]
		permutations(list, n - 1, fn)
		list[i], list[n] = list[n], list[i]
	end
end

describe("Narrow, one answer at a time (SPEC-11 §2.4)", function()
	before_boot(setup)

	it("gives the same band in every order of answers that agree", function()
		local cases = {
			{ { { 5, 0, false }, { 10, 0, false }, { 20, 0, true }, { 30, 0, true } }, 10, 20 },
			{ { { 5, 0, true }, { 10, 0, true }, { 20, 0, true } }, 0, 5 },
			{ { { 5, 0, false }, { 30, 0, false }, { 45, 0, false } }, 45, HUGE },
			{ { { 10, 0, nil }, { 20, 0, false }, { 35, 8, true }, { 30, 0, nil } }, 20, 35 },
			{ { { 35, 8, true }, { 5, 0, false }, { 25, 8, true }, { 40, 8, false } }, 8, 25 },
		}
		for i, case in ipairs(cases) do
			permutations(case[1], nil, function(list)
				local lo, hi = 0, HUGE
				for _, a in pairs(list) do lo, hi = RB().Narrow(lo, hi, a[1], a[2], a[3]) end
				deepEq({ lo, hi }, { case[2], case[3] }, "case " .. i)
			end)
		end
	end)

	it("swaps bounds that cross, in either order, and never leaves an empty band (RB-07)", function()
		local lo, hi = RB().Narrow(0, HUGE, 8, 0, true)
		deepEq({ RB().Narrow(lo, hi, 10, 0, false) }, { 8, 10 })
		lo, hi = RB().Narrow(0, HUGE, 10, 0, false)
		deepEq({ RB().Narrow(lo, hi, 8, 0, true) }, { 8, 10 })
		deepEq({ RB().Narrow(10, HUGE, 10, 0, true) }, { 10, HUGE }, "the same range answered both ways says nothing more")
		deepEq({ RB().Narrow(0, 10, 10, 0, false) }, { 0, 10 })
	end)

	it("uses a shortest range only from an in range (RB-06), and no answer not at all (RB-11)", function()
		deepEq({ RB().Narrow(0, HUGE, 35, 8, true) }, { 8, 35 })
		deepEq({ RB().Narrow(0, HUGE, 35, 8, false) }, { 0, HUGE })
		deepEq({ RB().Narrow(5, 30, 20, 0, nil) }, { 5, 30 })
		deepEq({ RB().Narrow(5, 30, 20, 0, 1) }, { 5, 30 }, "1 is not true")
		deepEq({ RB().Narrow(5, 30, 20, 0, Mock.Secret("boolean")) }, { 5, 30 }, "a secret is never read")
	end)
end)

describe("the band (SPEC-11 §2.4)", function()
	before_boot(function(M)
		setup(M)
		allItems(M)
	end)

	it("is the tightest the answers give at every distance, never a distance", function()
		local cases = { { 0, 0, 5 }, { 5, 0, 5 }, { 6, 5, 8 }, { 9, 8, 10 }, { 13, 10, 15 }, { 18, 15, 20 }, { 27, 25, 28 },
			{ 29, 28, 30 }, { 44, 40, 45 }, { 46, 45, HUGE }, { 300, 45, HUGE } }
		for _, case in ipairs(cases) do
			at(case[1])
			deepEq(band(), { case[2], case[3] }, "at " .. case[1])
		end
		eq(#Mock.errors, 0)
	end)

	it("stops at the first in range, from the nearest question", function()
		band()
		R().ClearLog()
		deepEq(band(), { 10, 15 })
		deepEq(R().log, { "item 8149", "interact 3", "item 17626", "item 4559" })
		deepEq(RB().last, { spell = 0, item = 3, interact = 1 })
	end)

	it("says the reason without a band: secret, missing, no answer, nobody", function()
		R().Answer("item", "secret")
		R().Answer("interact", "secret")
		deepEq(band(), { nil, nil, "secret" })
		deepEq(RB().last, { spell = 0, item = 0, interact = 0 })
		R().Answer("interact", "nil")
		deepEq(band(), { nil, nil, "secret" }, "one secret among no answers")
		R().Answer("item", "nil")
		deepEq(band(), { nil, nil, "no-answer" })
		R().Answer("item", "error")
		R().Answer("interact", "error")
		deepEq(band(), { nil, nil, "no-answer" })
		deepEq(band("focus"), { nil, nil, "no-answer" })
		deepEq({ RB().Band(nil) }, { nil, nil, "no-answer" })
		deepEq({ RB().Band(Mock.Secret("string")) }, { nil, nil, "no-answer" })
		Mock.Remove("C_Item.IsItemInRange")
		Mock.Remove("CheckInteractDistance")
		deepEq(band(), { nil, nil, "missing" })
		eq(#Mock.errors, 0)
	end)

	it("makes the band from the others when one answer is missing, and only wider (RB-04)", function()
		for _, how in ipairs({ "nil", "secret", "error" }) do
			R().Answer("item", how, 4559)
			deepEq(band(), { 10, 20 }, how)
			R().Answer("item", nil, 4559)
			R().Answer("item", how, 17626)
			deepEq(band(), { 8, 15 }, how)
			R().Answer("item", nil, 17626)
		end
	end)

	it("has no band of a unit that does not exist, though the interaction answers false", function()
		eq(CheckInteractDistance("focus", 3), false)
		R().ClearLog()
		deepEq(band("focus"), { nil, nil, "no-answer" })
		eq(#R().log, 0, "nothing is asked")
	end)

	it("is made from the interactions alone when no item answers", function()
		R().Answer("item", "nil")
		deepEq(band(), { 8, 28 })
	end)
end)

describe("the questions (SPEC-11 §2.2, §2.3)", function()
	before_boot(setup)

	it("takes the harmful spells, the first of each longest range, one without a shortest range before one with it",
		function()
		R().Learn(101, { max = 30 })
		R().Learn(102, { max = 30 })
		R().Learn(103, { max = 40, harmful = false, helpful = true })
		R().Learn(104, { max = 0 })
		R().Learn(105, { min = 8, max = 35, line = 2 })
		R().Learn(106, { min = 8, max = 20, line = 2 })
		R().Learn(107, { max = 20, line = 3 })
		R().Learn(108, { max = 36, future = true })
		RB().Rebuild()
		deepEq(shape(), { "8 interact 3", "20 spell 107", "28 interact 4", "30 spell 101", "35/8 spell 105" })
		eq(R().calls.UnitRace, 1)
	end)

	it("prefers a spell the character knows, then one without a shortest range, where the client names no type of slot",
		function()
		Mock.Remove("Enum.SpellBookItemType")
		R().Learn(101, { max = 30, future = true })
		R().Learn(102, { min = 8, max = 30 })
		R().Learn(103, { max = 30 })
		R().Learn(104, { max = 30 })
		R().Learn(105, { max = 40, future = true })
		R().Learn(106, { min = 8, max = 40 })
		RB().Rebuild()
		deepEq(shape(), { "8 interact 3", "28 interact 4", "30 spell 101", "40 spell 105" })
		Mock.spells.Learn(102, 103, 104, 106)
		RB().Rebuild()
		deepEq(shape(), { "8 interact 3", "28 interact 4", "30 spell 103", "40/8 spell 106" })
	end)

	it("keeps one question for two sources less than 2 yards apart: spell, then item, then interaction", function()
		R().race = "Tauren"
		R().Learn(201, { max = 29 })
		R().Learn(202, { max = 5 })
		R().Item(8149, 5)
		R().Item(13289, 25)
		R().Item(835, 30)
		RB().Rebuild()
		deepEq(shape(), { "5 spell 202 > 5 item 8149 > 6 interact 3", "25 item 13289 > 25 interact 4", "29 spell 201 > 30 item 835" })
	end)

	it("asks a reserve only when the one before does not bound the band", function()
		R().Learn(301, { max = 30 })
		R().Learn(302, { min = 8, max = 35 })
		R().Item(835, 30)
		R().Item(18904, 35)
		at(33)
		band()
		R().ClearLog()
		deepEq(band(), { 30, 35 })
		deepEq(R().log, { "interact 3", "interact 4", "spell 301", "spell 302" }, "no reserve asked")
		R().Answer("spell", "nil", 301)
		R().ClearLog()
		deepEq(band(), { 30, 35 })
		deepEq(R().log, { "interact 3", "interact 4", "spell 301", "item 835", "spell 302" })
		at(50)
		R().ClearLog()
		deepEq(band(), { 35, HUGE }, "the out of range of a spell with a shortest range says nothing: its reserve does (RB-06)")
		deepEq(R().log, { "interact 3", "interact 4", "spell 301", "item 835", "spell 302", "item 18904" })
	end)

	it("takes the first item of a range that exists, and none without one", function()
		R().Item(17117, 5)
		R().Item(17689, 10)
		R().Item(9606, 10)
		RB().Rebuild()
		deepEq(shape(), { "5 item 17117", "8 interact 3", "10 item 17689", "28 interact 4" })
		R().Answer("exists", "secret")
		RB().Rebuild()
		deepEq(shape(), { "8 interact 3", "28 interact 4" }, "existence not readable: no item")
	end)

	it("uses the interaction distances of the race, the common ones for an unknown or unreadable race", function()
		local function pair() return rangesOf() end
		for race, want in pairs({ Human = { 8, 28 }, Tauren = { 6, 25 }, Scourge = { 7, 27 }, Goblin = { 8, 28 } }) do
			R().race = race
			RB().Rebuild()
			deepEq(pair(), want, race)
		end
		R().race = "Tauren"
		for _, how in ipairs({ "secret", "nil", "error" }) do
			R().Answer("race", how)
			RB().Rebuild()
			deepEq(pair(), { 8, 28 }, how)
		end
	end)

	it("keeps at most 12: the interactions go first, then the items with the closest neighbour, then spells", function()
		allItems(Mock)
		RB().Rebuild()
		eq(#RB().questions, 11)
		for i, max in ipairs({ 12, 17, 33 }) do R().Learn(400 + i, { max = max }) end
		RB().Rebuild()
		deepEq(rangesOf(), { 5, 10, 12, 15, 17, 20, 25, 30, 33, 35, 40, 45 }, "both interactions out")
		R().Learn(404, { max = 23 })
		RB().Rebuild()
		deepEq(rangesOf(), { 5, 12, 15, 17, 20, 23, 25, 30, 33, 35, 40, 45 }, "then the item at 10, two yards from a spell")
		for i = 1, 14 do R().Learn(500 + i, { max = 50 + 3 * i }) end
		RB().Rebuild()
		eq(#RB().questions, 12)
		for _, q in ipairs(RB().questions) do eq(q.source, "spell") end
	end)

	it("makes at most 12 calls for a band, the reserves included", function()
		for i = 1, 12 do R().Learn(600 + i, { max = 3 * i }) end
		for _, row in ipairs(ITEMS) do R().Item(row[1], row[2]) end
		R().Answer("spell", "nil")
		R().Answer("item", "nil")
		at(100)
		band()
		R().ClearLog()
		band()
		eq(#R().log, 12)
		local sources = {}
		for _, entry in ipairs(R().log) do sources[entry:match("^%a+")] = true end
		truthy(sources.spell and sources.item, "reserves among them")
	end)

	it("without a readable book uses the items and the interactions", function()
		R().Learn(101, { max = 30 })
		R().Item(8149, 5)
		for _, how in ipairs({ "secret", "nil", "error" }) do
			R().Answer("book", how)
			RB().Rebuild()
			deepEq(shape(), { "5 item 8149", "8 interact 3", "28 interact 4" }, how)
		end
		R().Answer("book", nil)
		R().Answer("info", "secret", 101)
		RB().Rebuild()
		deepEq(shape(), { "5 item 8149", "8 interact 3", "28 interact 4" }, "a secret range is no range")
		Mock.Remove("C_SpellBook.GetSpellBookItemType")
		RB().Rebuild()
		eq(#RB().questions, 3)
		eq(#Mock.errors, 0)
	end)
end)

describe("the data of an item (RB-10)", function()
	before_boot(function(M)
		setup(M)
		M.ranges.Item(17626, 10, false)
		M.ranges.Item(10645, 20)
	end)

	it("are asked for once; until they come the question is skipped, never read as out of range", function()
		R().Answer("item", "no", 17626)   -- what the client might say without the data
		at(9)
		deepEq(band(), { 8, 20 })
		eq(R().requested[17626], 1)
		isNil(R().requested[10645], "the client has them")
		RB().Rebuild()
		RB().Rebuild()
		band()
		eq(R().requested[17626], 1)
		eq(R().calls.RequestLoadItemDataByID, 1)
		eq(RB().stats.answers.item["no-data"], 2)
		for _, entry in ipairs(R().log) do ne(entry, "item 17626") end
		R().Answer("item", nil, 17626)
		R().Deliver()
		deepEq(band(), { 8, 10 }, "the data came")
	end)

	it("not readable as present are not there", function()
		R().Answer("cached", "secret")
		Mock.Reload()
		at(9)
		deepEq(band(), { 8, 28 })
	end)
end)

describe("when the questions are built again (SPEC-11 §2.2)", function()
	before_boot(setup)

	it("an event only marks; the next band out of combat builds them, once, and the Bus says a change", function()
		local changes = 0
		Mock.ns.Bus.On("RANGE_BOOK_CHANGED", function(...) changes = changes + 1 eq(select("#", ...), 0) end)
		eq(RB().stats.rebuilds, 0, "nothing is built before a band is asked")
		eq(#R().log, 0)
		band()
		eq(RB().stats.rebuilds, 1)
		eq(changes, 1)
		for _, event in ipairs({ "SPELLS_CHANGED", "PLAYER_TALENT_UPDATE", "PLAYER_ENTERING_WORLD", "SPELLS_CHANGED" }) do
			Mock.Fire(event)
		end
		eq(RB().stats.rebuilds, 1)
		band()
		band()
		eq(RB().stats.rebuilds, 2, "one rebuild for four events")
		eq(changes, 1, "the same questions")
		R().Learn(101, { max = 20 })
		band()
		eq(#RB().questions, 2, "no event yet")
		Mock.Fire("SPELLS_CHANGED")
		band()
		eq(#RB().questions, 3)
		eq(changes, 2)
	end)

	it("never in combat: the questions before stay, and the mark waits", function()
		band()
		R().Learn(101, { max = 20 })
		Mock.combat.Enter("orc")
		Mock.Fire("SPELLS_CHANGED")
		band()
		falsy(RB().Rebuild())
		eq(RB().stats.rebuilds, 1)
		eq(#RB().questions, 2)
		Mock.combat.Leave()
		band()
		eq(RB().stats.rebuilds, 2)
		eq(#RB().questions, 3)
	end)

	it("says combat when nothing was built before the fight", function()
		Mock.combat.Enter("orc")
		deepEq(band(), { nil, nil, "combat" })
		eq(RB().stats.rebuilds, 0)
	end)
end)

describe("in combat (RB-05, SPEC-09 Q148)", function()
	before_boot(function(M)
		setup(M)
		allItems(M)
		M.ranges.Learn(101, { max = 20 })
		M.ranges.Learn(102, { max = 35 })
		M.group.Set({ members = { { key = "mate", class = "PRIEST" } } })
	end)

	it("asks only the spells, of an enemy and of a group member alike", function()
		Mock.units.Get("mate").distance = 13
		band()
		Mock.combat.Enter("orc")
		R().ClearLog()
		deepEq(band(), { 0, 20 })
		deepEq(band("party1"), { 0, 20 })
		deepEq(R().log, { "spell 101", "spell 101" })
		at(30)
		deepEq(band(), { 20, 35 })
		deepEq(R().inCombat, {}, "no item or interaction question reached the game in combat")
		truthy(RB().stats.answers.item.combat > 0)
		truthy(RB().stats.answers.interact.combat > 0)
		Mock.combat.Leave()
		deepEq(band(), { 28, 30 }, "all of them again")
	end)

	it("says combat only when the refused questions were the only ones left", function()
		band()
		Mock.ranges.Answer("spell", "nil")
		Mock.combat.Enter("orc")
		deepEq(band(), { nil, nil, "no-answer" })
		Mock.ranges.Answer("spell", "secret")
		deepEq(band(), { nil, nil, "secret" })
		Mock.combat.Leave()
		R().Forget(101)
		R().Forget(102)
		Mock.Fire("SPELLS_CHANGED")
		band()
		Mock.combat.Enter("orc")
		deepEq(band(), { nil, nil, "combat" })
		deepEq(R().inCombat, {})
	end)

	it("asks whether the player is in combat once for each band, again for the next (M21.4)", function()
		band()
		local Range, calls = Mock.ns.Compat.Range, 0
		local plain = Range.InCombat
		Range.InCombat = function() calls = calls + 1 return plain() end
		band()
		eq(calls, 1)
		Mock.combat.Enter("orc")
		R().ClearLog()
		band()
		truthy(calls > 1, "refused: each question looks by itself")
		deepEq(R().inCombat, {})
		Range.InCombat = plain
	end)

	it("refuses them too when only one of the two says combat, or cannot say", function()
		band()
		R().ClearLog()
		Mock.units.Get("player").combat = true
		band()
		Mock.units.Get("player").combat = false
		local plain = UnitAffectingCombat
		UnitAffectingCombat = function() return Mock.Secret("boolean") end
		band()
		UnitAffectingCombat = plain
		Mock.Remove("C_RestrictedActions.InCombatLockdown")
		Mock.Remove("InCombatLockdown")
		InCombatLockdown = nil
		band()
		for _, entry in ipairs(R().log) do matches(entry, "^spell ") end
		eq(#R().log, 3)
	end)
end)

describe("the band in words (RB-03, SPEC-09 Q137)", function()
	before_boot(setup)

	it("every case of the table, in English", function()
		local T2 = RB().Text
		eq(T2(0, 5), "< 5 yd")
		eq(T2(45, HUGE), "> 45 yd")
		eq(T2(10, 20), "11–20 yd")
		eq(T2(9, 10), "9–10 yd", "neighbours")
		eq(T2(8, 10), "9–10 yd")
		eq(T2(nil, nil), "distance unknown")
		eq(T2(0, HUGE), "distance unknown")
		eq(T2(10.5, 19.5), "11–20 yd", "rounded away from the band")
	end)

	it("in the word of the language, with the same numbers", function()
		local want = { itIT = { "< 5 m", "> 45 m", "11–20 m", "distanza sconosciuta" },
			ruRU = { "< 5 м", "> 45 м", "11–20 м", "расстояние неизвестно" },
			koKR = { "< 5미터", "> 45미터", "11–20미터", "거리를 알 수 없음" },
			zhCN = { "< 5码", "> 45码", "11–20码", "距离未知" }, zhTW = { "< 5碼", "> 45碼", "11–20碼", "距離未知" },
			plPL = { "< 5 yd", "> 45 yd", "11–20 yd", "odległość nieznana" } }
		Mock.WholeLocales()
		for code, texts in pairs(want) do
			local strings = AzerothThreatwarden.Locale.Strings(code)
			local unit = strings.UNIT_DISTANCE
			deepEq({ strings.RANGE_BELOW:format(5, unit), strings.RANGE_ABOVE:format(45, unit),
				strings.RANGE_BETWEEN:format(11, 20, unit), strings.VIGIL_BAND_UNKNOWN }, texts, code)
		end
	end)
end)

describe("the capability `ranges` (SPEC-01 §8.4)", function()
	before_boot(setup)
	local function state() return (Mock.ns.Compat.Capability("ranges")) end

	it("is proved by a band on a hostile, not on a friend", function()
		eq(state(), "unknown")
		Mock.units.Add("mate", { distance = 5 })
		Mock.units.SetToken("focus", "mate")
		band("focus")
		eq(state(), "unknown")
		band()
		eq(state(), "available")
		R().Answer("interact", "secret")
		band()
		eq(state(), "available", "proved once")
	end)

	it("is restricted when every answer is secret, and available again at the first band", function()
		R().Answer("interact", "secret")
		band()
		eq(state(), "restricted")
		R().Answer("interact", nil)
		band()
		eq(state(), "available")
	end)
end)

describe("the cost and the switch (RB-09, ARC-06)", function()
	before_boot(function(M)
		setup(M)
		allItems(M)
		M.ranges.Learn(101, { max = 20 })
	end)

	it("allocates nothing for a band after the warm-up", function()
		R().quiet = true
		at(46)
		local function work()
			RB().Band("target")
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
		R().quiet = nil
		eq(grown, 0)
	end)

	it("rebuilds a long book within 300 000 instructions (SPEC-11 §2.6)", function()
		for i = 1, 200 do R().Learn(1000 + i, { max = 5 * (i % 9), line = 1 + i % 4 }) end
		-- the mock's own walk over the book is not the addon's cost: the slots answer from a list
		local ids = {}
		for i = 1, 200 do ids[i] = 1000 + i end
		C_SpellBook.GetNumSpellBookSkillLines = function() return 1 end
		C_SpellBook.GetSpellBookSkillLineInfo = function() return { itemIndexOffset = 0, numSpellBookItems = 200 } end
		C_SpellBook.GetSpellBookItemType = function(slot) return 1, ids[slot], ids[slot] end
		local spent = T.instructions(function() RB().Rebuild() end)
		T.log(("a rebuild with 200 spells: about %d instructions"):format(spent))
		truthy(spent <= 138200, tostring(spent))   -- M28.3: 300 000; main 273 500 -> now 111 700
		-- without the types of the slots the game is asked about each spell too: the same limit
		Mock.Remove("Enum.SpellBookItemType")
		C_SpellBook.IsSpellKnown = function() return true end
		spent = T.instructions(function() RB().Rebuild() end)
		T.log(("the same without the types of the slots: about %d instructions"):format(spent))
		truthy(spent <= 134900, tostring(spent))   -- M28.3: 300 000; main 278 800 -> now 113 700
	end)

	it("off: nothing is asked, and the band says off", function()
		band()
		Mock.ns.Features.rangebands = false
		R().ClearLog()
		deepEq(band(), { nil, nil, "off" })
		falsy(RB().Rebuild())
		isNil(next(R().calls))
		eq(#R().log, 0)
		Mock.ns.Features.rangebands = true
	end)
end)

describe("with the Features page, only while the proximity or the group distance works (M23.5, SPEC-03 §8.5)", function()
	local VIGIL = "account.settings.vigil."
	local function with(M)
		setup(M)
		allItems(M)
		M.features = { featuretoggles = true, rangebands = true, vigilwarden = true, proximity = true, groupdistance = true }
	end
	before_boot(with)

	local function set(key, value) truthy(Mock.ns.Config:Set(VIGIL .. key, value), key) end
	local function listened() return Mock.Listeners("SPELLS_CHANGED"), Mock.Listeners("PLAYER_TALENT_UPDATE") end
	local function stopped(when)
		falsy(RB().working, when)
		deepEq({ listened() }, { 0, 0 }, "no event, " .. when)
		isNil(next(RB().registered), when)
		R().ClearLog()
		deepEq(band(), { nil, nil, "off" }, when)
		isNil(RB().FriendSpells(), when)
		eq(#R().log, 0, "nothing asked, " .. when)
	end
	local function working(when)
		truthy(RB().working, when)
		deepEq({ listened() }, { 1, 1 }, "the events, " .. when)
		truthy(band()[1], "a band, " .. when)
	end

	it("is stopped with both off: no event, no question, no book, and /atw debug says it", function()
		stopped("at login")
		eq(RB().stats.rebuilds, 0)
		contains(table.concat(RB().DebugLines(), "\n"), "on, stopped (neither proximity nor group distance)")
		eq(#Mock.errors, 0)
	end)

	it("works with either of the two, and stops with the last one", function()
		set("proximity.enabled", true)
		working("the proximity")
		set("group.enabled", true)
		set("proximity.enabled", false)
		working("the group distance")
		set("group.enabled", false)
		stopped("both off")
		set("group.enabled", true)
		working("back with the first")
		eq(#Mock.errors, 0)
	end)

	it("stops with Vigilwarden off and starts again with it", function()
		set("proximity.enabled", true)
		set("enabled", false)
		stopped("Vigilwarden off")
		set("enabled", true)
		working("Vigilwarden on")
	end)

	it("builds its questions again when it starts: what changed while it was stopped counts", function()
		set("proximity.enabled", true)
		band()
		local before = #RB().questions
		set("proximity.enabled", false)
		R().Learn(101, { max = 12 })   -- a range of its own
		set("proximity.enabled", true)
		band()
		eq(#RB().questions, before + 1)
	end)

	it("is stopped without Vigilwarden's module, whatever is saved", function()
		boot(function(M)
			allItems(M)
			M.features = { featuretoggles = true, rangebands = true, vigilwarden = true, proximity = true, groupdistance = true }
			M.addons = { AzerothThreatwarden_Vigilwarden = false }
		end)
		set("proximity.enabled", true)
		stopped("no module")
		eq(#Mock.errors, 0)
	end)

	it("without the page works as before, with both off", function()
		boot(function(M)
			allItems(M)
			M.features = { rangebands = true, featuretoggles = false }
		end)
		working("no page")
		contains(table.concat(RB().DebugLines(), "\n"), "switch on ·")
	end)
end)
