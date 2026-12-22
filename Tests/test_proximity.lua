-- Data/Proximity.lua: the mobs near their estimated aggro radius, out of combat (SPEC-11 §6.1-§6.4, §13.4; M21.4; issue
-- #207; ADR 0031): which plates have a row and why the others have none; the radius at its ends; the states with every
-- step; the difficulty; the order; 40 plates in a second, 8 a step, and the rows that grow old; every Reason(); nothing
-- read in combat, alone, without a consumer or with a switch off; PROXIMITY_UPDATED only on a change and without a name.

local function PX() return Mock.ns.Proximity end
local function R() return Mock.ns.Plates end
local function show(n, key) return Mock.plates.Show("nameplate" .. n, key) end
local function hide(n) return Mock.plates.Hide("nameplate" .. n) end
local function setting(key, value) truthy(Mock.ns.Config:Set(PX().SETTINGS .. "." .. key, value), key) end

local ITEMS = { { 8149, 5 }, { 17626, 10 }, { 4559, 15 }, { 10645, 20 }, { 13289, 25 }, { 835, 30 }, { 18904, 35 },
	{ 4945, 40 }, { 221316, 45 } }

local function setup(M)
	-- without the player's switches: the data is asked here with the setting of the panel off (test_feature_off.lua has them)
	M.features = { proximity = true, rangebands = true, vigilwarden = true, featuretoggles = false }
	for _, row in ipairs(ITEMS) do M.ranges.Item(row[1], row[2]) end
	M.instance.Set({ type = "party" })
end

-- A hostile mob of level 60 (the player's) at `distance`, with other fields.
local function mob(key, distance, def)
	def = def or {}
	def.hostile, def.distance, def.name = true, distance, def.name or ("Grim " .. key)
	if def.reaction == nil then def.reaction = 2 end
	return Mock.units.Add(key, def)
end

local function start() truthy(PX().Want("panel", true)) end

-- "nameplate2 may", one per row, in order.
local function list()
	local out, rows, n = {}, PX().Rows()
	for k = 1, n do out[k] = rows[k].unit .. " " .. rows[k].state end
	return out
end
local function row(n)
	local rows, count = PX().Rows()
	for k = 1, count do
		if rows[k].unit == "nameplate" .. n then return rows[k] end
	end
end
local function tally() return table.concat(PX().DebugLines(), "\n") end

local function record()
	local got = {}
	Mock.ns.Bus.On("PROXIMITY_UPDATED", function(...)
		eq(select("#", ...), 3)
		local count, worst, reason = ...
		got[#got + 1] = tostring(count) .. " " .. tostring(worst) .. " " .. tostring(reason)
	end)
	return got
end
local function clear(t) for i = #t, 1, -1 do t[i] = nil end end

describe("the estimate, pure (SPEC-11 §6.2, §6.3; SPEC-09 Q132)", function()
	before_boot(setup)

	it("the radius: 20 plus the levels, from 5 to 45, 45 for a hidden level, then the correction, never under 1", function()
		local cases = { { 60, 60, 0, 20 }, { 63, 60, 0, 23 }, { 45, 60, 0, 5 }, { 46, 60, 0, 6 }, { 10, 60, 0, 5 }, { 85, 60, 0, 45 },
			{ 84, 60, 0, 44 }, { 100, 60, 0, 45 }, { -1, 60, 0, 45 }, { -1, false, 0, 45 }, { 60, 60, 10, 30 }, { 60, 60, -10, 10 },
			{ 10, 60, -10, 1 }, { 10, 60, -4, 1 }, { 10, 60, -3, 2 }, { -1, 60, 10, 55 }, { -1, 60, -10, 35 } }
		for _, c in ipairs(cases) do
			eq(PX().Radius(c[1], c[2], c[3]), c[4], c[1] .. " " .. tostring(c[2]) .. " " .. c[3])
		end
	end)

	it("the difficulty: from the levels, grey only past the limit the game gives", function()
		local cases = { { 70, "purple" }, { 67, "purple" }, { 66, "red" }, { 65, "red" }, { 64, "orange" }, { 63, "orange" },
			{ 62, "yellow" }, { 58, "yellow" }, { 57, "green" }, { 52, "green" }, { 51, "grey" }, { -1, "purple" } }
		for _, c in ipairs(cases) do eq(PX().Difficulty(c[1], 60, 8), c[2], c[1]) end
		eq(PX().Difficulty(10, 60, false), "green", "the limit is not known")
		eq(PX().Difficulty(58, 60, 0), "yellow", "never grey above a low level")
	end)

	it("the state: the margin, then the steps, which stop at the ends and cancel each other", function()
		local cases = {   -- margin, low, elite, base, state
			{ -12, false, false, "may", "may" }, { 0, false, false, "may", "may" }, { 0.5, false, false, "careful", "careful" },
			{ 4.9, false, false, "careful", "careful" }, { 5, false, false, "far", "far" }, { 30, false, false, "far", "far" },
			{ 0, true, false, "may", "careful" }, { 3, true, false, "careful", "far" }, { 9, true, false, "far", "far" },
			{ 0, false, true, "may", "may" }, { 3, false, true, "careful", "may" }, { 9, false, true, "far", "careful" },
			{ 0, true, true, "may", "may" }, { 3, true, true, "careful", "careful" }, { 9, true, true, "far", "far" } }
		for _, c in ipairs(cases) do
			deepEq({ PX().Judge(c[1], c[2], c[3]) }, { c[4], c[5] }, c[1] .. " " .. tostring(c[2]) .. " " .. tostring(c[3]))
		end
	end)
end)

describe("what the panel asks of the data (M21.5)", function()
	before_boot(setup)

	it("has five rows and the sound's two waits, one place each", function()
		eq(PX().ROWS, 5)
		deepEq(PX().SOUND, { mob = 8, any = 3 })
	end)

	it("says whether the character rests, and a change is a PROXIMITY_UPDATED", function()
		local got = record()
		start()
		Mock.Advance(1)
		eq(PX().Resting(), false)
		clear(got)
		Mock.resting = true
		Mock.Advance(0.4)
		eq(PX().Resting(), true)
		eq(#got, 1)
		Mock.Advance(1)
		eq(#got, 1, "no change, no message")
		Mock.resting = false
		Mock.Advance(0.4)
		eq(PX().Resting(), false)
		eq(#got, 2)
	end)
end)

describe("which plates have a row (SPEC-11 §6.1, SPEC-09 Q129)", function()
	before_boot(setup)

	it("makes no row at the login and one per plate the first time it counts, kept for the next mobs of that plate", function()
		-- the memory after loading (SPEC-08 §8, M25.2): 40 rows made at the login weighed 58 KB with the setting off
		eq(PX().stats.made, 0, "nothing at the login")
		mob("orc", 22)
		mob("boar", 1, { reaction = 4 })
		show(1, "orc")
		show(2, "boar")
		Mock.Advance(1)
		eq(PX().stats.made, 0, "nothing without a consumer")
		start()
		Mock.Advance(1)
		deepEq(list(), { "nameplate1 may" })
		eq(PX().stats.made, 1, "only the plate that counts, not the neutral one")
		local first = row(1)
		hide(1)
		Mock.Advance(1)
		deepEq(list(), {})
		mob("troll", 3)
		show(1, "troll")
		Mock.Advance(1)
		deepEq(list(), { "nameplate1 may" })
		eq(row(1), first, "the same row for the next mob of the plate")
		eq(PX().stats.made, 1)
		for n = 3, 7 do
			mob("wolf" .. n, 30)
			show(n, "wolf" .. n)
		end
		Mock.Advance(2)
		eq(#list(), 6)
		eq(PX().stats.made, 6, "one each for the five new plates that count")
	end)

	it("the hostile ones not in combat; every exclusion is counted and has no row", function()
		mob("orc", 22)
		mob("boar", 1, { reaction = 4 })
		Mock.units.Add("guard", { distance = 1, isPlayer = false })
		mob("rogue", 1).isPlayer = true
		mob("wolf", 1, { playerControlled = true })
		mob("corpse", 1, { dead = true })
		mob("taken", 1, { tapDenied = true })
		mob("fighter", 1, { combat = true })
		for n, key in ipairs({ "orc", "boar", "guard", "rogue", "wolf", "corpse", "taken", "fighter" }) do show(n, key) end
		start()
		Mock.Advance(1)
		deepEq(list(), { "nameplate1 may" })
		contains(tally(), "excluded: player 2, friendly 1, neutral 1, dead 1, tapped 1, combat 1")
		eq(PX().Unreadable(), 0)
		truthy(PX().Complete())
		eq(PX().stats.bands, PX().stats.reads / 8, "only the one that counts is asked its band")
		-- each of them becomes a mob that counts
		for _, key in ipairs({ "boar", "corpse", "taken", "fighter" }) do
			local e = Mock.units.Get(key)
			e.reaction, e.dead, e.tapDenied, e.combat = 2, false, false, false
		end
		Mock.Advance(1)
		eq(#list(), 5)
		Mock.units.Get("orc").combat = true
		Mock.Advance(0.4)
		isNil(row(1), "a mob that entered combat, without an event")
	end)

	it("an answer that is secret, nil or failing gives no row and makes the plate unreadable, for each question", function()
		mob("orc", 22)
		mob("troll", 22)
		show(1, "orc")
		show(2, "troll")
		start()
		Mock.Advance(1)
		local WORD = { secret = "secret", ["nil"] = "no-answer", error = "no-answer" }
		for _, q in ipairs({ "exists", "isPlayer", "playerControlled", "canAttack", "reaction", "dead", "tapDenied", "combat" }) do
			for _, mode in ipairs({ "secret", "nil", "error" }) do
				Mock.plates.Answer("orc", q, mode)
				Mock.Advance(0.4)
				local what = q .. " " .. mode
				deepEq(list(), { "nameplate2 may" }, what)
				eq(PX().Unreadable(), 1, what)
				contains(tally(), WORD[mode] .. " 1", what)
				Mock.plates.ResetAnswers()
				Mock.Advance(0.4)
				eq(#list(), 2, what)
				eq(PX().Unreadable(), 0, what)
			end
		end
	end)

	it("asks in order: the first exclusion decides before a missing answer", function()
		mob("rogue", 1).isPlayer = true
		mob("wolf", 1, { playerControlled = true })
		mob("boar", 1, { reaction = 4 })
		Mock.plates.Answer("rogue", "playerControlled", "secret")
		Mock.plates.Answer("wolf", "isPlayer", "secret")
		Mock.plates.Answer("boar", "dead", "secret")
		for n, key in ipairs({ "rogue", "wolf", "boar" }) do show(n, key) end
		start()
		Mock.Advance(1)
		eq(PX().Unreadable(), 0)
		contains(tally(), "player 2, friendly 0, neutral 1")
	end)

	it("a question without its function, not one of 3, 4 and 7, makes the plates unreadable", function()
		Mock.Remove("UnitIsDead")
		mob("orc", 22)
		show(1, "orc")
		start()
		Mock.Advance(1)
		eq(#list(), 0)
		eq(PX().Unreadable(), 1)
		contains(tally(), "missing 1")
		eq(#Mock.errors, 0)
	end)
end)

describe("a row (SPEC-11 §6.2-§6.4)", function()
	before_boot(setup)

	it("holds the band, what it comes from, the estimate and the state, and no name or GUID", function()
		mob("orc", 27, { level = 62, name = "Grimtotem" })
		show(3, "orc")
		start()
		Mock.Advance(0.4)
		local r = row(3)
		local at = r.at
		r.at = nil
		deepEq(r, { unit = "nameplate3", state = "careful", judged = "careful", base = "careful", lo = 25, hi = 28, why = false, spells = 0, items = 5,
			interacts = 2, radius = 22, radiusWhy = false, margin = 3, level = 62, own = 60, diff = "yellow", classification = "normal",
			boss = false })
		r.at = at
		for key, value in pairs(r) do
			falsy(value == "Grimtotem" or value == UnitGUID("nameplate3"), key)
		end
	end)

	it("judges the worst case of the band: its lower bound", function()
		mob("orc", 24)
		show(1, "orc")
		start()
		Mock.Advance(0.4)
		eq(row(1).lo, 20)
		eq(row(1).state, "may", "beyond 20 yd, the radius is 20")
		Mock.units.Get("orc").distance = 300
		Mock.Advance(0.2)
		deepEq({ row(1).lo, row(1).hi, row(1).state }, { 45, math.huge, "far" })
	end)

	it("steps: low one lower, elite, rare elite and boss one higher, a rare none, an unreadable one none", function()
		local e = mob("orc", 27, { level = 62 })   -- careful: 25 - 22
		show(1, "orc")
		start()
		Mock.Advance(0.2)
		local function state() Mock.Advance(0.2) return row(1).state end
		eq(state(), "careful")
		for word, want in pairs({ elite = "may", rareelite = "may", worldboss = "may", rare = "careful", minus = "careful" }) do
			e.classification = word
			eq(state(), want, word)
			eq(row(1).base, "careful", word)
		end
		e.classification, e.bossMob = "normal", true
		eq(state(), "may")
		eq(row(1).boss, true)
		Mock.plates.Answer("orc", "bossMob", "secret")
		eq(state(), "careful")
		e.classification = "elite"
		Mock.plates.Answer("orc", "classification", "secret")
		eq(state(), "careful")
		eq(row(1).classification, false)
		Mock.plates.ResetAnswers()
		e.bossMob, e.classification, e.level, e.distance = false, "normal", 57, 17   -- radius 17, beyond 15
		eq(state(), "careful", "may pull, one step lower")
		eq(row(1).base, "may")
		eq(row(1).diff, "green")
		e.classification = "elite"
		eq(state(), "may", "both: none")
	end)

	it("a hidden level is 45 yards and purple, also without the player's level", function()
		mob("boss", 46, { level = -1 })
		show(1, "boss")
		start()
		Mock.Advance(0.4)
		deepEq({ row(1).radius, row(1).diff, row(1).state, row(1).level }, { 45, "purple", "may", -1 })
		Mock.plates.Answer("player", "level", "secret")
		Mock.Advance(0.2)
		deepEq({ row(1).radius, row(1).diff, row(1).own }, { 45, "purple", false })
	end)

	it("without a level of the mob or of the player the radius and the state are unknown, with the reason and no step", function()
		mob("orc", 3, { classification = "elite" })
		show(1, "orc")
		start()
		for _, who in ipairs({ "orc", "player" }) do
			for mode, why in pairs({ secret = "secret", ["nil"] = "no-answer", error = "no-answer" }) do
				Mock.plates.Answer(who, "level", mode)
				Mock.Advance(0.4)
				local r = row(1)
				deepEq({ r.radius, r.radiusWhy, r.state, r.base, r.margin, r.diff }, { false, why, "unknown", "unknown", false, false },
					who .. " " .. mode)
				eq(r.lo, 0, "the band stays")
				Mock.plates.ResetAnswers()
			end
		end
		Mock.units.Get("orc").level = 0
		Mock.Advance(0.4)
		eq(row(1).radiusWhy, "no-answer", "0 is the answer about nobody")
	end)

	it("without a band it is unknown, with the band's reason", function()
		mob("orc", 3, { classification = "elite" })
		show(1, "orc")
		Mock.ranges.Answer("item", "secret")
		Mock.ranges.Answer("interact", "secret")
		start()
		Mock.Advance(0.4)
		local r = row(1)
		deepEq({ r.state, r.base, r.why, r.lo, r.hi, r.margin, r.radius, r.items }, { "unknown", "unknown", "secret", false, false,
			false, 20, 0 })
	end)

	it("the correction of the player moves the radius within a turn, and the game's limit tells grey from green", function()
		mob("orc", 27)
		show(1, "orc")
		mob("rat", 27, { level = 50 })
		show(2, "rat")
		start()
		Mock.Advance(0.4)
		eq(row(1).state, "far")
		eq(row(2).diff, "grey", "ten levels below, the limit is 8")
		setting("offset", 10)
		Mock.Advance(0.4)
		deepEq({ row(1).radius, row(1).state }, { 30, "may" })
		Mock.units.Get("player").trivialRange = 12
		Mock.Advance(0.4)
		eq(row(2).diff, "green")
		Mock.plates.Answer("player", "trivial", "secret")
		Mock.units.Get("player").trivialRange = nil
		Mock.Advance(0.4)
		eq(row(2).diff, "green", "not readable: green")
	end)
end)

describe("the order and the step (SPEC-11 §6.4, SPEC-09 Q128)", function()
	before_boot(setup)

	it("may, careful, far, unknown; then the margin; then the plate's number", function()
		mob("far", 300)
		mob("careful", 27, { level = 62 })
		mob("may", 22)
		mob("near", 1)
		mob("unknown", 1)
		Mock.plates.Answer("unknown", "level", "secret")
		mob("twin", 22)
		for n, key in ipairs({ "far", "unknown", "twin", "careful", "may", "near" }) do show(n, key) end
		start()
		Mock.Advance(0.4)
		deepEq(list(), { "nameplate6 may", "nameplate3 may", "nameplate5 may", "nameplate4 careful", "nameplate1 far",
			"nameplate2 unknown" })
		Mock.units.Get("far").distance = 0
		Mock.Advance(0.2)
		deepEq(list(), { "nameplate1 may", "nameplate6 may", "nameplate3 may", "nameplate5 may", "nameplate4 careful",
			"nameplate2 unknown" })
		hide(6)
		deepEq(list(), { "nameplate1 may", "nameplate3 may", "nameplate5 may", "nameplate4 careful", "nameplate2 unknown" },
			"at once, before the next step")
		local rows, n = PX().Rows()
		eq(n, 5)
		for k = n + 1, 40 do eq(rows[k], false) end
	end)

	local function forty()
		for i = 1, 40 do
			mob("m" .. i, 100)
			show(i, "m" .. i)
		end
		start()
	end

	it("40 plates in a second, 8 a step, and the list says when it is not complete", function()
		forty()
		Mock.Advance(0.2)
		eq(PX().stats.reads, 0, "the first step only opens the registry")
		falsy(PX().Complete())
		for step = 1, 5 do
			Mock.Advance(0.2)
			eq(PX().stats.reads, 8 * step)
			eq(PX().stats.bands, 8 * step)
			eq(select(2, PX().Rows()), 8 * step)
			eq(PX().Complete(), step == 5)
		end
		Mock.Advance(10)
		eq(PX().stats.reads, 8 * 55)
		eq(PX().stats.stale, 0)
	end)

	it("a new plate goes first, and a storm of events makes no row old", function()
		forty()
		Mock.Advance(1.2)
		hide(40)
		Mock.units.Get("m40").distance = 1
		show(40, "m40")
		Mock.Advance(0.2)
		eq(list()[1], "nameplate40 may")
		for _ = 1, 25 do
			for i = 1, 20 do Mock.Fire("UNIT_FLAGS", "nameplate" .. i) end
			Mock.Advance(0.2)
		end
		eq(PX().stats.stale, 0)
		local now = Mock.ns.Compat.Now()
		local rows, n = PX().Rows()
		for k = 1, n do truthy(now - rows[k].at <= 1.21, rows[k].unit .. " " .. (now - rows[k].at)) end
	end)

	it("an event marks a plate and reads nothing; the marked plate is read at the next step", function()
		for i = 1, 20 do
			mob("m" .. i, 100)
			show(i, "m" .. i)
		end
		start()
		Mock.Advance(3)
		for i = 1, 20 do
			local reads, marks = PX().stats.reads, PX().stats.marked
			Mock.units.Get("m" .. i).classification = "elite"
			Mock.Fire("UNIT_CLASSIFICATION_CHANGED", "nameplate" .. i)
			eq(PX().stats.reads, reads)
			eq(PX().stats.marked, marks + 1)
			eq(row(i).state, "far")
			Mock.Advance(0.2)
			eq(PX().stats.reads, reads + 8)
			eq(row(i).state, "careful", i)
		end
	end)

	it("a row not read again in time is unknown, with the reason, until it is read", function()
		mob("orc", 22)
		show(1, "orc")
		start()
		Mock.Advance(0.4)
		eq(row(1).state, "may")
		Mock.units.Get("player").combat = true   -- the flag came before COMBAT_STARTED: nothing is read any more
		local reads, log = PX().stats.reads, #Mock.ranges.log
		Mock.Advance(1.4)
		eq(row(1).state, "may")
		Mock.Advance(0.2)
		deepEq({ row(1).state, row(1).why, row(1).lo, row(1).margin, row(1).radius }, { "unknown", "stale", false, false, 20 })
		eq(PX().stats.reads, reads)
		eq(#Mock.ranges.log, log)
		Mock.units.Get("player").combat = false
		Mock.Advance(0.2)
		deepEq({ row(1).state, row(1).why }, { "may", false })
	end)

	it("takes the plates another consumer already had, and leaves it the registry", function()
		mob("orc", 22)
		show(1, "orc")
		R().Want("preaggro", true)
		start()
		Mock.Advance(0.4)
		eq(#list(), 1)
		PX().Want("panel", false)
		truthy(R().running)
		falsy(R().Wanted("vigil"))
	end)
end)

describe("when it reads (PX-01)", function()
	before_boot(function(M)
		setup(M)
		M.units.Add("orc", { hostile = true, distance = 22 })
	end)

	local function nothing(why)
		eq(PX().Reason(), why)
		eq(select(2, PX().Rows()), 0)
		falsy(PX().active)
		falsy(PX().Complete())
		falsy(R().Wanted("vigil"))
		falsy(Mock.ns.Scheduler.IsRunning(PX().TICK))
		local reads, log = PX().stats.reads, #Mock.ranges.log
		Mock.Advance(2)
		eq(PX().stats.reads, reads)
		eq(#Mock.ranges.log, log)
	end

	it("off without a consumer: no game event, no tick, no registry, nothing read", function()
		show(1, "orc")
		nothing("off")
		for _, event in ipairs(PX().EVENTS) do falsy(PX().registered[event], event) end
		eq(PX().stats.steps, 0)
		falsy(R().running)
		start()
		for _, event in ipairs(PX().EVENTS) do truthy(PX().registered[event], event) end
		truthy(PX().Want("guard", true))
		truthy(PX().Want("panel", false), "the other one still wants it")
		Mock.Advance(0.4)
		eq(#list(), 1)
		isNil(PX().Reason())
		falsy(PX().Want("guard", false))
		nothing("off")
		for _, event in ipairs(PX().EVENTS) do falsy(PX().registered[event], event) end
		falsy(PX().Want(nil, true))
		falsy(PX().Want(Mock.Secret("string"), true))
	end)

	it("stops at COMBAT_STARTED with an empty list, and starts again after", function()
		show(1, "orc")
		start()
		Mock.Advance(0.4)
		eq(#list(), 1)
		local got = record()
		Mock.combat.Enter("orc")
		nothing("combat")
		deepEq(got, { "0 nil combat" })
		deepEq(Mock.ranges.inCombat, {})
		Mock.combat.Leave()
		Mock.units.Get("orc").combat = false
		Mock.Advance(0.4)
		eq(#list(), 1)
		eq(got[#got], "1 may nil")
	end)

	it("wanted in combat it waits for the end", function()
		Mock.combat.Enter()
		falsy(PX().Want("panel", true))
		nothing("combat")
		Mock.combat.Leave()
		truthy(PX().active)
	end)

	it("alone outside an instance only with `solo`", function()
		Mock.instance.Set(nil)
		show(1, "orc")
		falsy(PX().Want("panel", true))
		nothing("solo")
		setting("solo", true)
		Mock.Advance(0.4)
		eq(#list(), 1)
		setting("solo", false)
		nothing("solo")
		Mock.group.Set({ members = { { key = "mate", class = "PRIEST" } } })
		truthy(PX().active, "GROUP_ROSTER_UPDATE")
		Mock.group.Leave()
		falsy(PX().active)
		Mock.instance.Set({ type = "raid" })
		Mock.Fire("PLAYER_ENTERING_WORLD", false, false)
		truthy(PX().active)
	end)

	it("says plates-off while the game's enemy nameplates are off, asking nothing about the units", function()
		show(1, "orc")
		start()
		Mock.Advance(0.4)
		local got = record()
		Mock.world.plates.enemyShown = false
		Mock.Advance(0.2)
		eq(PX().Reason(), "plates-off")
		eq(#list(), 0)
		local reads = PX().stats.reads
		Mock.Advance(2)
		eq(PX().stats.reads, reads)
		deepEq(got, { "0 nil plates-off" })
		Mock.world.plates.enemyShown = "secret"
		Mock.Advance(0.2)
		isNil(PX().Reason(), "only a readable `off` is off")
		eq(#list(), 1)
		Mock.world.plates.enemyShown = true
	end)
end)

describe("without a function it needs: `missing` (SPEC-11 §6.4)", function()
	for _, api in ipairs({ "UnitCanAttack", "UnitReaction", "UnitAffectingCombat", "every range question" }) do
		it(api, function()
			boot(function(M)
				setup(M)
				M.units.Add("orc", { hostile = true, distance = 1 })
				if api == "every range question" then
					M.Remove("C_Spell.IsSpellInRange")
					M.Remove("C_Item.IsItemInRange")
					M.Remove("CheckInteractDistance")
				else
					M.Remove(api)
				end
			end)
			show(1, "orc")
			falsy(PX().Want("panel", true))
			eq(PX().Reason(), "missing")
			Mock.Advance(2)
			eq(PX().stats.reads, 0)
			eq(#Mock.errors, 0)
		end)
	end

	it("a registry that cannot run", function()
		boot(setup)
		AzerothThreatwarden.isForever = false
		start()
		Mock.Advance(0.2)
		eq(PX().Reason(), "missing")
		falsy(PX().active)
		eq(#Mock.errors, 0)
	end)
end)

describe("PROXIMITY_UPDATED (SPEC-11 §13.2)", function()
	before_boot(setup)

	it("comes only when something shown changed, at most once a step, with numbers and fixed words", function()
		local got = record()
		mob("orc", 27)
		show(1, "orc")
		start()
		deepEq(got, {}, "the first step says it")
		Mock.Advance(0.2)
		deepEq(got, { "0 nil nil" })
		Mock.Advance(0.2)
		deepEq(got, { "0 nil nil", "1 far nil" })
		clear(got)
		Mock.Advance(3)
		deepEq(got, {}, "nothing changed")
		Mock.units.Get("orc").distance = 26   -- the same band
		Mock.Advance(1)
		deepEq(got, {})
		Mock.units.Get("orc").distance = 29
		Mock.Advance(1)
		deepEq(got, { "1 far nil" }, "another band, the same state")
		clear(got)
		mob("troll", 3)
		show(2, "troll")
		hide(1)
		deepEq(got, {}, "not inside an event")
		Mock.Advance(0.2)
		deepEq(got, { "1 may nil" })
		clear(got)
		Mock.plates.Answer("troll", "reaction", "secret")
		Mock.Advance(0.2)
		deepEq(got, { "0 nil nil" })
		clear(got)
		mob("ogre", 3)
		Mock.plates.Answer("ogre", "reaction", "secret")
		show(3, "ogre")
		Mock.Advance(0.4)
		deepEq(got, { "0 nil nil" }, "one more plate that cannot be read: the panel says how many")
		eq(PX().Unreadable(), 2)
		clear(got)
		PX().Want("panel", false)
		deepEq(got, { "0 nil off" })
	end)
end)

describe("RANGE_BOOK_CHANGED (SPEC-11 §13.2)", function()
	before_boot(setup)

	it("marks every plate and asks no band from inside it", function()
		for i = 1, 20 do
			mob("m" .. i, 100)
			show(i, "m" .. i)
		end
		start()
		Mock.Advance(1)
		local bands, marks = PX().stats.bands, PX().stats.marked
		Mock.ns.Bus.Emit("RANGE_BOOK_CHANGED")
		eq(PX().stats.bands, bands)
		eq(PX().stats.marked - marks, 20)
		Mock.ranges.Learn(101, { max = 50 })
		Mock.Fire("SPELLS_CHANGED")
		Mock.Advance(0.8)
		for i = 1, 20 do eq(row(i).lo, 50, i) end
		eq(#Mock.errors, 0)
	end)
end)
