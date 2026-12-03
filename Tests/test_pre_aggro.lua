-- Data/PreAggro.lua (SPEC-07 §9.3-§9.8, PA-01-PA-10; ADR 0003, 0019; M13.3): the hostile nameplates not in combat.
-- Every answer of the mock client (Tests/mock/57_nameplates.lua: hostile, neutral, friendly, player, pet, dead, tapped,
-- in combat, secret, nil, error, a missing API, the enemy nameplates off) gives the count or the reason of §9.4, in the
-- order of the seven questions; nothing is read in combat or alone outside an instance; the events of the plate
-- registry only mark; PRE_AGGRO_UPDATED comes only when the count changes, with numbers and words; a full pass of 40
-- plates costs no more than one tick of the monitor with 40 reads (§9.7) and allocates nothing after the warm-up.

local function PA() return Mock.ns.PreAggro end
local function R() return Mock.ns.Plates end

-- The units of a little world: one of each answer of §9.4.
local function world(M)
	M.features = { preaggro = true }
	M.units.Add("orc", { name = "Orc Grunt", hostile = true })          -- counted
	M.units.Add("orc2", { name = "Orc Scout", hostile = true })         -- counted
	M.units.Add("boar", { name = "Boar", hostile = true, reaction = 4 }) -- neutral
	M.units.Add("guard", { name = "Guard", isPlayer = false })          -- friendly (not attackable)
	M.units.Add("rogue", { name = "Rogue", hostile = true })            -- player
	M.units.Get("rogue").isPlayer = true
	M.units.Add("wolf", { name = "Pet Wolf", hostile = true, playerControlled = true })   -- player (a pet)
	M.units.Add("corpse", { name = "Corpse", hostile = true, dead = true })
	M.units.Add("taken", { name = "Tapped", hostile = true, tapDenied = true })
	M.units.Add("fighter", { name = "Fighter", hostile = true, combat = true })
	M.instance.Set({ type = "party" })
end

local function show(token, key) return Mock.plates.Show(token, key) end

-- The setting of M13.4, written by hand until its key exists.
local function setting(on)
	Mock.ns.Config.db.account.settings.mobs.preAggro = on
	Mock.ns.Bus.Emit("CONFIG_CHANGED", PA().SETTING)
end

-- PRE_AGGRO_UPDATED, each as "count unknown reason".
local function record()
	local got = {}
	Mock.ns.Bus.On("PRE_AGGRO_UPDATED", function(count, unknown, reason)
		got[#got + 1] = tostring(count) .. " " .. tostring(unknown) .. " " .. tostring(reason)
	end)
	return got
end

local function clear(list) for i = #list, 1, -1 do list[i] = nil end end

local function state() return PA().state end

describe("the count (SPEC-07 §9.4)", function()
	before_boot(world)

	it("counts the hostile plates not in combat and names why every other plate is out", function()
		local got = record()
		local plates = { orc = 1, orc2 = 2, boar = 3, guard = 4, rogue = 5, wolf = 6, corpse = 7, taken = 8, fighter = 9 }
		for key, n in pairs(plates) do show("nameplate" .. n, key) end
		setting(true)
		truthy(PA().active)
		Mock.Advance(1)
		eq(state().count, 2)
		eq(state().unknown, 0)
		eq(state().plates, 9)
		isNil(state().reason)
		local t = PA().tally
		eq(t.counted, 2)
		for _, word in ipairs({ "neutral", "friendly", "dead", "tapped", "combat" }) do eq(t[word], 1, word) end
		eq(t.player, 2, "a player and a pet")
		deepEq(got, { "2 0 nil" })
		Mock.Advance(3)
		deepEq(got, { "2 0 nil" }, "nothing again while nothing changes")
	end)

	it("makes a plate unknown for a secret, nil or failing answer to any of the seven questions", function()
		show("nameplate1", "orc")
		show("nameplate2", "orc2")
		setting(true)
		Mock.Advance(1)
		eq(state().count, 2)
		local WORD = { secret = "secret", ["nil"] = "no-answer", error = "no-answer" }
		for _, q in ipairs({ "exists", "isPlayer", "playerControlled", "canAttack", "reaction", "dead", "tapDenied",
			"combat" }) do
			for _, mode in ipairs({ "secret", "nil", "error" }) do
				Mock.plates.Answer("orc", q, mode)
				Mock.Advance(1)
				local what = q .. " " .. mode
				eq(state().count, 1, what)
				eq(state().unknown, 1, what)
				eq(state().plates, 2, what)
				isNil(state().reason, what .. ": at least one, not a reason")
				eq(PA().tally[WORD[mode]], 1, what)
				Mock.plates.ResetAnswers()
				Mock.Advance(1)
				eq(state().count, 2, what .. " again")
			end
		end
	end)

	it("asks in order: the first exclusion or the first missing answer decides", function()
		show("nameplate1", "rogue")
		show("nameplate2", "wolf")
		show("nameplate3", "boar")
		show("nameplate4", "corpse")
		show("nameplate5", "taken")
		show("nameplate6", "orc")
		Mock.plates.Answer("rogue", "canAttack", "secret")        -- after question 2: the player decides
		Mock.plates.Answer("rogue", "playerControlled", "secret") -- a true of IsPlayer wins over it (as P13)
		Mock.plates.Answer("wolf", "isPlayer", "secret")          -- a true of PlayerControlled wins over it
		Mock.plates.Answer("boar", "dead", "secret")              -- after question 4: neutral
		Mock.plates.Answer("corpse", "tapDenied", "error")        -- after question 5: dead
		Mock.plates.Answer("taken", "combat", "nil")              -- after question 6: tapped
		Mock.plates.Answer("orc", "reaction", "secret")           -- before question 5: unknown, not dead or counted
		Mock.units.Get("orc").dead = true
		setting(true)
		Mock.Advance(1)
		local t = PA().tally
		eq(t.player, 2)
		eq(t.neutral, 1)
		eq(t.dead, 1)
		eq(t.tapped, 1)
		eq(t.secret, 1)
		eq(state().count, 0)
		eq(state().unknown, 1)
		isNil(state().reason)
	end)

	it("says `secret`, `no-answer` or `missing` when every plate seen is unknown, never a count", function()
		local got = record()
		show("nameplate1", "orc")
		show("nameplate2", "orc2")
		Mock.plates.Answer("orc", "combat", "secret")
		Mock.plates.Answer("orc2", "combat", "secret")
		setting(true)
		Mock.Advance(1)
		isNil(state().count)
		eq(state().unknown, 2)
		eq(state().reason, "secret")
		Mock.plates.Answer("orc", "combat", "nil")
		Mock.Advance(1)
		eq(state().reason, "secret", "one secret among them: secret")
		Mock.plates.Answer("orc2", "combat", "error")
		Mock.Advance(1)
		eq(state().reason, "no-answer")
		isNil(state().count)
		Mock.plates.ResetAnswers()
		Mock.Advance(1)
		eq(state().count, 2)
		deepEq(got, { "nil 2 secret", "nil 2 no-answer", "2 0 nil" })
	end)

	it("gives zero with no plate on screen, and zero is a count (no reason)", function()
		setting(true)
		Mock.Advance(1)
		eq(state().count, 0)
		eq(state().plates, 0)
		isNil(state().reason)
		show("nameplate1", "guard")
		Mock.Advance(1)
		eq(state().count, 0)
		eq(state().plates, 1)
	end)

	it("says `plates-off` while the game's enemy nameplates read as off, and counts when they come back", function()
		local got = record()
		show("nameplate1", "orc")
		Mock.world.plates.enemyShown = false
		setting(true)
		Mock.Advance(1)
		eq(state().reason, "plates-off")
		isNil(state().count)
		eq(PA().enemyPlates, "off")
		local reads = PA().stats.reads
		Mock.Advance(2)
		eq(PA().stats.reads - reads, 2, "only the setting, once a second")
		Mock.world.plates.enemyShown = true
		PA().OnEvent("CVAR_UPDATE", "nameplateShowEnemies", "1")
		Mock.Advance(0.5)
		eq(state().count, 1)
		eq(PA().enemyPlates, "shown")
		Mock.world.plates.enemyShown = "secret"
		Mock.Advance(1)
		eq(state().count, 1, "a secret setting is not `off`: the plates still count")
		eq(PA().enemyPlates, "unknown (secret)")
		Mock.world.plates.enemyShown = true
		deepEq(got, { "nil 0 plates-off", "1 0 nil" })
	end)

	it("sets the capability preAggro: available after a plate with all seven answers", function()
		eq(Mock.ns.Compat.Capability("preAggro"), "unknown")
		show("nameplate1", "orc")
		setting(true)
		Mock.Advance(1)
		eq(Mock.ns.Compat.Capability("preAggro"), "available")
	end)

	it("sets the capability preAggro restricted when the answers are secret", function()
		show("nameplate1", "orc")
		Mock.plates.Answer("orc", "reaction", "secret")
		setting(true)
		Mock.Advance(1)
		eq(Mock.ns.Compat.Capability("preAggro"), "restricted")
		Mock.plates.ResetAnswers()
		Mock.Advance(1)
		eq(Mock.ns.Compat.Capability("preAggro"), "available", "a reading proved it")
	end)
end)

describe("a missing API (SPEC-07 §9.4, §9.8)", function()
	for _, api in ipairs({ "UnitCanAttack", "UnitReaction", "UnitAffectingCombat" }) do
		it("without " .. api .. " (question 3, 4 or 7): `missing`, nothing read", function()
			boot(function(M)
				world(M)
				M.Remove(api)
			end)
			eq(Mock.ns.Compat.Capability("preAggro"), "missing")
			show("nameplate1", "orc")
			setting(true)
			Mock.Advance(2)
			eq(state().reason, "missing")
			isNil(state().count)
			eq(PA().stats.reads, PA().stats.full, "only the enemy plates' setting")
		end)
	end

	it("without UnitIsDead (question 5): every plate unknown, `missing`", function()
		boot(function(M)
			world(M)
			M.Remove("UnitIsDead")
		end)
		eq(Mock.ns.Compat.Capability("preAggro"), "unknown")
		show("nameplate1", "orc")
		show("nameplate2", "guard")
		setting(true)
		Mock.Advance(1)
		eq(PA().tally.missing, 1)
		eq(PA().tally.friendly, 1, "excluded before question 5")
		eq(state().count, 0)
		eq(state().unknown, 1)
		show("nameplate3", "fighter")
		Mock.plates.Hide("nameplate2")
		Mock.Advance(1)
		eq(state().reason, "missing")
	end)

	it("without GetCVarBool: the plates count (the setting is unknown, never `off`)", function()
		boot(function(M)
			world(M)
			M.Remove("GetCVarBool")
		end)
		show("nameplate1", "orc")
		setting(true)
		Mock.Advance(1)
		eq(state().count, 1)
		eq(PA().enemyPlates, "unknown (missing)")
	end)
end)

describe("when it reads (SPEC-07 §9.5, PA-04, PA-05)", function()
	before_boot(world)

	it("reads nothing with the setting missing or off: no event, no registry, no tick", function()
		local got = record()
		isNil(Mock.ns.Config.db.account.settings.mobs.preAggro, "the key comes in M13.4")
		show("nameplate1", "orc")
		Mock.Advance(2)
		falsy(PA().active)
		eq(state().reason, "off")
		isNil(state().count)
		eq(PA().stats.reads, 0)
		falsy(R().Wanted("preaggro"))
		falsy(R().running)
		falsy(Mock.ns.Scheduler.IsRunning(PA().TICK))
		for _, event in ipairs(PA().EVENTS) do falsy(PA().registered[event], event) end
		setting(true)
		for _, event in ipairs(PA().EVENTS) do truthy(PA().registered[event], event) end
		Mock.Advance(1)
		eq(state().count, 1)
		setting(false)
		falsy(PA().active)
		falsy(R().Wanted("preaggro"))
		for _, event in ipairs(PA().EVENTS) do falsy(PA().registered[event], event) end
		deepEq(got, { "1 0 nil", "nil 0 off" })
	end)

	it("reads nothing alone outside an instance, and starts when a group forms", function()
		Mock.instance.Set(nil)
		show("nameplate1", "orc")
		setting(true)
		Mock.Advance(2)
		eq(state().reason, "solo")
		falsy(PA().active)
		eq(PA().stats.reads, 0)
		falsy(R().Wanted("preaggro"))
		Mock.group.Set({ members = { { key = "mate", class = "PRIEST" } } })
		truthy(PA().active)
		Mock.Advance(1)
		eq(state().count, 1)
		Mock.group.Leave()
		eq(state().reason, "solo")
		Mock.instance.Set({ type = "raid" })
		Mock.Fire("PLAYER_ENTERING_WORLD", false, false)
		truthy(PA().active, "in an instance alone")
	end)

	it("stops at COMBAT_STARTED and reads nothing until COMBAT_ENDED", function()
		local got = record()
		show("nameplate1", "orc")
		setting(true)
		Mock.Advance(1)
		eq(state().count, 1)
		Mock.combat.Enter()
		falsy(PA().active)
		eq(state().reason, "combat")
		falsy(Mock.ns.Scheduler.IsRunning(PA().TICK))
		falsy(R().Wanted("preaggro"))
		local reads, passes = PA().stats.reads, PA().stats.passes
		show("nameplate2", "orc2")
		Mock.Fire("GROUP_ROSTER_UPDATE")
		Mock.Fire("CVAR_UPDATE", "nameplateShowEnemies", "0")
		Mock.Advance(3)
		eq(PA().stats.reads, reads, "nothing read in combat")
		eq(PA().stats.passes, passes)
		Mock.combat.Leave()
		truthy(PA().active)
		Mock.Advance(1)
		eq(state().count, 2)
		deepEq(got, { "1 0 nil", "nil 0 combat", "2 0 nil" })
	end)

	it("takes the plates already on screen at activation (the registry's sweep)", function()
		show("nameplate3", "orc")
		show("nameplate7", "orc2")
		falsy(R().running)
		setting(true)
		truthy(R().Wanted("preaggro"))
		Mock.Advance(1)
		eq(state().count, 2)
		eq(state().plates, 2)
	end)

	it("only marks at the registry's events and reads the marked plates at the next tick", function()
		show("nameplate1", "orc")
		setting(true)
		Mock.Advance(1.5)   -- full passes at 0.5 and 1.5 s: the tick at 2 s reads only what is marked
		local reads, marked = PA().stats.reads, PA().stats.marked
		show("nameplate2", "orc2")                 -- PLATE_ADDED
		Mock.Fire("UNIT_FLAGS", "nameplate1")       -- PLATE_CHANGED flags
		Mock.Fire("UNIT_FLAGS", "nameplate1")       -- marked once
		eq(PA().stats.reads, reads, "nothing read inside an event")
		eq(PA().stats.marked - marked, 2)
		Mock.Advance(0.5)
		eq(PA().stats.reads - reads, 16, "the two marked plates, eight questions each")
		eq(state().count, 2)
		Mock.plates.Hide("nameplate2")              -- PLATE_REMOVED
		eq(state().count, 2, "not before the tick")
		Mock.Advance(0.5)
		eq(state().count, 1)
		eq(state().plates, 1)
	end)

	it("reads every plate again each FULL second: a mob entering combat without UNIT_FLAGS", function()
		show("nameplate1", "orc")
		show("nameplate2", "orc2")
		setting(true)
		Mock.Advance(1)
		eq(state().count, 2)
		Mock.units.Get("orc").combat = true
		Mock.Advance(1)
		eq(state().count, 1)
		eq(PA().tally.combat, 1)
		local full, passes = PA().stats.full, PA().stats.passes
		Mock.Advance(5)
		eq(PA().stats.passes - passes, 5 * PA().RATE)
		eq(PA().stats.full - full, 5 / PA().FULL)
	end)

	it("registers no nameplate event of its own and works without the Plateswarden module", function()
		setting(true)
		for event in pairs(PA().registered) do
			falsy(event:find("NAME_PLATE", 1, true), event)
			falsy(event == "UNIT_FLAGS", event)
		end
		eq(Mock.ns.Features.On("plates"), false)
		falsy(R().Wanted("plates"), "the module's consumer is not needed")
		truthy(R().running)
	end)

	it("emits numbers and fixed words only: no name, no GUID, no token", function()
		local raw = {}
		Mock.ns.Bus.On("PRE_AGGRO_UPDATED", function(...)
			for i = 1, select("#", ...) do raw[#raw + 1] = (select(i, ...)) end
		end)
		show("nameplate1", "orc")
		show("nameplate2", "boar")
		setting(true)
		Mock.Advance(1)
		Mock.combat.Enter()
		Mock.combat.Leave()
		Mock.Advance(1)
		truthy(#raw > 0)
		local words = {}
		for _, w in ipairs(PA().REASONS) do words[w] = true end
		for _, v in ipairs(raw) do
			truthy(type(v) == "number" or words[v], tostring(v))
		end
	end)
end)

describe("the cost (SPEC-07 §9.7, PA-10)", function()
	-- One tick of the monitor with 40 reads may cost 220 000 instructions and 48 bytes
	-- (Tests/long/test_monitor_budget.lua, SPEC-01 §5.1): a full pass of the count over 40 plates must not cost more (§9.7). The 40 mobs are hostile and out
	-- of combat, so each plate is asked all eight questions (320 reads), the most a pass can ask.
	local BUDGET = { instructions = 220000, bytes = 48 }
	local PASSES = 20

	before_boot(function(M)
		M.features = { preaggro = true }
		for i = 1, 40 do M.units.Add("m" .. i, { hostile = true }) end
		M.instance.Set({ type = "party" })
	end)

	local function forty()
		for i = 1, 40 do show("nameplate" .. i, "m" .. i) end
		setting(true)
		Mock.Advance(1)
		eq(state().count, 40)
	end

	local function pass()
		PA().OnEvent("CVAR_UPDATE")   -- the next tick is a full pass
		PA().Tick()
	end

	it("costs no more than one tick of the monitor with 40 reads", function()
		forty()
		pass()
		local reads = PA().stats.reads
		local work = T.instructions(function() for _ = 1, PASSES do pass() end end) / PASSES
		T.log(("a full pass of 40 plates: %.0f instructions (budget %d)"):format(work, BUDGET.instructions))
		eq((PA().stats.reads - reads) / PASSES, 321, "eight questions for each of 40 plates, and the setting")
		truthy(work <= BUDGET.instructions, "instructions: " .. work)
		eq(state().count, 40)
	end)

	it("allocates nothing after the warm-up", function()
		forty()
		for _ = 1, 3 do pass() end
		local grown = math.huge
		for _ = 1, 3 do
			collectgarbage("collect")
			collectgarbage("stop")
			pass()
			local before = collectgarbage("count")
			for _ = 1, PASSES do pass() end
			grown = math.min(grown, collectgarbage("count") - before)
			collectgarbage("restart")
		end
		grown = grown * 1024 / PASSES
		T.log(("a full pass of 40 plates: %.1f bytes allocated (budget %d)"):format(grown, BUDGET.bytes))
		truthy(grown <= BUDGET.bytes, "bytes per pass: " .. grown)
	end)

	it("keeps the registry's events cheap: a mark is one lookup, and the memory does not grow", function()
		forty()
		local On, list = R().OnEvent, R().TOKEN_LIST
		local function second()
			for k = 1, 40 do On("UNIT_FLAGS", list[k]) end
			for k = 31, 40 do On("NAME_PLATE_UNIT_REMOVED", list[k]) end
			for k = 31, 40 do On("NAME_PLATE_UNIT_ADDED", list[k]) end
			PA().Tick()
			PA().Tick()
		end
		for _ = 1, 3 do second() end
		collectgarbage("collect")
		local before = collectgarbage("count")
		for _ = 1, 50 do second() end
		collectgarbage("collect")
		truthy(collectgarbage("count") - before < 1, "the memory does not grow")
		eq(state().count, 40)
	end)
end)

describe("the cost with Plateswarden too (SPEC-07 §9.7, SPEC-10 §11)", function()
	-- Both consumers of the registry: the plates' second of SPEC-10 §11 (440 000 instructions, Tests/test_plate_frame.lua)
	-- out of combat, with the count marking at each PLATE_* and its two ticks (one full pass) in the same second.
	local BUDGET = 440000 + 220000
	local SECONDS = 10

	before_boot(function(M)
		M.features = { plates = true, preaggro = true }
		for i = 1, 50 do M.units.Add("m" .. i, { hostile = true }) end
		M.instance.Set({ type = "party" })
	end)

	it("stays within the plates' budget and the count's", function()
		for i = 1, 40 do show("nameplate" .. i, "m" .. i) end
		setting(true)
		truthy(R().Wanted("plates"))
		truthy(R().Wanted("preaggro"))
		Mock.plates.Quiet(true)
		Mock.Advance(1)
		eq(state().count, 40)
		local On, list = R().OnEvent, R().TOKEN_LIST
		local function second()
			for k = 1, 200 do On("UNIT_HEALTH", list[k % 40 + 1]) end
			for k = 1, 20 do On("UNIT_MAXHEALTH", list[k * 2 - 1]) end
			for _ = 1, 4 do On("PLAYER_TARGET_CHANGED") end
			for k = 31, 40 do On("NAME_PLATE_UNIT_REMOVED", list[k]) end
			for k = 31, 40 do On("NAME_PLATE_UNIT_ADDED", list[k]) end
			PA().OnEvent("CVAR_UPDATE")
			PA().Tick()
			PA().Tick()
		end
		second()
		local work = T.instructions(function() for _ = 1, SECONDS do second() end end) / SECONDS
		T.log(("one second of 40 plates with the count: %.0f instructions (budget %d)"):format(work, BUDGET))
		truthy(work <= BUDGET, "instructions: " .. work)
		eq(state().count, 40)
		Mock.plates.Quiet(false)
	end)
end)
