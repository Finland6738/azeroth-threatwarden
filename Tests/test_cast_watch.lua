-- Data/CastWatch.lua (SPEC-04 §10.1, §10.6, §10.8, §10.9; TA-05, TA-07-TA-10, TA-12, TA-13; M17.3): the tactical facts
-- of the enemy plates. A cast and a channel, ended in the four ways, a plate reused for another unit; `notInterruptible`
-- false, true, secret, nil, failing or missing -> yes, no, unknown (never yes from an answer that is not readable); the
-- lock events; LOCK_READ off; the capability `tactics`; the auras only with AURAS (secret, blocked, a secret field:
-- unknown; at most once a second per plate); the creature type only with the constant set; IsOutdoors; the tank's range
-- only with TANK_RANGE; with the switch, the Coach or a setting off nothing registered or read; the casts kept for the
-- watch without drawing a bar; TACTIC_CHANGED with a token only; the *Tactics* section without a name; no allocation.
-- The mock client is Tests/mock/57_nameplates.lua (the plates and their casts) and Tests/mock/59_tactics.lua.

local function W() return Mock.ns.CastWatch end
local function R() return Mock.ns.Plates end

local function world(M)
	M.units.Add("orc", { name = "Orc Grunt", hostile = true, combat = true })
	M.units.Add("wolf", { name = "Grey Wolf", hostile = true, combat = true })
	M.units.Add("guard", { name = "Guard", isPlayer = false })
end

local function on(M)
	world(M)
	M.features = { classadvice = true, tactics = true }
end

local function show(token, key) return Mock.plates.Show(token, key) end
local function cast(token, key, kind, fields) Mock.tactics.Cast(token, key, kind, fields) end
local function stop(token, key, event) Mock.tactics.EndCast(token, key, event) end
local function fact(token) return W().Fact(token) end

-- TACTIC_CHANGED as "unit" strings, with the number of arguments checked (a token only, TA-12).
local function record()
	local got = {}
	Mock.ns.Bus.On("TACTIC_CHANGED", function(...)
		eq(select("#", ...), 1, "one argument")
		local unit = ...
		eq(type(unit), "string")
		matches(unit, "^nameplate%d+$")
		got[#got + 1] = unit
	end)
	return got
end

local function calls(name) return Mock.tactics.calls[name] or 0 end

-- A setting written as the card of M17.5 will (the keys settings.tactics.* have no rule before it) and announced.
local function setting(path, value)
	local parent = Mock.ns.Config.db
	local parts = {}
	for part in path:gmatch("[^.]+") do parts[#parts + 1] = part end
	for i = 1, #parts - 1 do
		parent[parts[i]] = parent[parts[i]] or {}
		parent = parent[parts[i]]
	end
	parent[parts[#parts]] = value
	Mock.ns.Bus.Emit("CONFIG_CHANGED", path)
end

local function hasSection()
	for _, section in ipairs(AzerothThreatwarden.debugSections) do
		if section.title == "Tactics" then return true end
	end
	return false
end

describe("the switch (SPEC-04 TA-13, SPEC-01 §3.4)", function()
	describe("off, with class-aware advice on", function()
		before_boot(function(M)
			world(M)
			M.features = { classadvice = true }
		end)

		it("registers nothing: no listener, no consumer, no cast event, no call, no section, no tactical row", function()
			eq(Mock.ns.Features.Tactics(), false)
			falsy(W().enabled)
			falsy(W().active)
			eq(Mock.ns.Bus.ListenerCount("TACTIC_CHANGED"), 0)
			show("nameplate1", "orc")
			cast("nameplate1", "orc", "cast", { notInterruptible = false })
			Mock.Fire("ZONE_CHANGED_INDOORS")
			falsy(R().Wanted("tactics"))
			falsy(R().running, "no consumer: the registry waits")
			eq(Mock.Listeners("UNIT_SPELLCAST_START"), 0)
			eq(Mock.Listeners("UNIT_AURA"), 0)
			eq(Mock.Listeners("ZONE_CHANGED_INDOORS"), 0)
			isNil(fact("nameplate1"))
			eq(W().stats.started, 0)
			eq(W().stats.locks, 0)
			for _, name in ipairs({ "UnitInRange", "UnitCreatureType", "IsOutdoors", "GetAuraSlots",
				"GetUnitAuraBySpellID" }) do
				eq(calls(name), 0, name)
			end
			falsy(hasSection(), "no debug section")
			falsy(Mock.ns.AbilityBook.tactics)
			eq(Mock.ns.AbilityBook.For("interrupt"), Mock.ns.AbilityBook.For("nothing"), "the empty list")
		end)
	end)

	describe("on without class-aware advice", function()
		before_boot(function(M)
			world(M)
			M.features = { tactics = true, classadvice = false }
		end)

		it("is not effective: nothing is registered", function()
			eq(Mock.ns.Features.Tactics(), false)
			falsy(W().enabled)
			show("nameplate1", "orc")
			falsy(R().Wanted("tactics"))
			eq(Mock.Listeners("UNIT_SPELLCAST_START"), 0)
			falsy(hasSection())
		end)
	end)

	describe("on, with a setting off", function()
		before_boot(on)

		it("stops for settings.tactics.enabled, the Coach or the advice, and starts again", function()
			truthy(W().active)
			truthy(R().Wanted("tactics"))
			for _, path in ipairs({ "account.settings.tactics.enabled", "account.settings.coach.enabled",
				"account.settings.advice.enabled" }) do
				show("nameplate1", "orc")
				cast("nameplate1", "orc", "cast", { notInterruptible = false })
				eq(fact("nameplate1").casting, "cast", path)
				setting(path, false)
				falsy(W().active, path)
				falsy(R().Wanted("tactics"), path)
				eq(Mock.Listeners("UNIT_SPELLCAST_START"), 0, path)
				eq(Mock.Listeners("ZONE_CHANGED_INDOORS"), 0, path)
				isNil(fact("nameplate1"), path)
				local reads = W().stats.locks
				Mock.tactics.Lock("nameplate1", "orc", true)
				eq(W().stats.locks, reads, path .. ": nothing read")
				setting(path, nil)
				truthy(W().active, path)
				eq(fact("nameplate1").casting, "cast", path .. ": the cast going on is taken again")
				stop("nameplate1", "orc")
				Mock.plates.Hide("nameplate1")
			end
		end)
	end)
end)

describe("the casts (SPEC-04 §10.8, TA-05)", function()
	before_boot(on)

	it("registers the cast events for the watch alone, without Plateswarden", function()
		falsy(Mock.ns.Features.On("plates"))
		truthy(R().running)
		truthy(R().casts)
		falsy(R().display, "no display event")
		truthy(Mock.Listeners("UNIT_SPELLCAST_START") > 0)
	end)

	it("follows a cast and a channel, and their four ends", function()
		local got = record()
		show("nameplate1", "orc")
		eq(fact("nameplate1").casting, false)
		for _, way in ipairs({ { "cast", "UNIT_SPELLCAST_STOP" }, { "cast", "UNIT_SPELLCAST_INTERRUPTED" },
			{ "cast", "UNIT_SPELLCAST_FAILED" }, { "channel", "UNIT_SPELLCAST_CHANNEL_STOP" } }) do
			local serial = R().Entry("nameplate1").castSerial
			cast("nameplate1", "orc", way[1], { notInterruptible = false })
			local f = fact("nameplate1")
			eq(f.casting, way[1], way[2])
			eq(f.serial, serial + 1, "a new cast")
			eq(f.interruptible, "yes")
			stop("nameplate1", "orc", way[2])
			eq(f.casting, false, way[2])
			eq(f.interruptible, "unknown")
		end
		eq(#got, 9, "the plate seen, then one change at each start and each end")
		cast("nameplate1", "orc", "cast", { notInterruptible = false })
		Mock.plates.Hide("nameplate1")
		isNil(fact("nameplate1"), "removed: no fact")
		eq(got[#got], "nameplate1")
		eq(W().stats.ended, 5)
	end)

	it("reads notInterruptible once per start: false yes, true no, anything else unknown, never yes", function()
		show("nameplate1", "orc")
		local cases = {
			{ fields = { notInterruptible = false }, want = "yes", why = false },
			{ fields = { notInterruptible = true }, want = "no", why = false },
			{ fields = {}, want = "unknown", why = "nil" },
			{ mode = "secret", fields = { notInterruptible = false }, want = "unknown", why = "secret" },
			{ mode = "nil", fields = { notInterruptible = false }, want = "unknown", why = "nil" },
			{ mode = "error", fields = { notInterruptible = false }, want = "unknown", why = "error" },
		}
		for i, case in ipairs(cases) do
			Mock.plates.Answer("orc", "lock", case.mode)
			local reads = W().stats.locks
			cast("nameplate1", "orc", "cast", case.fields)
			eq(fact("nameplate1").interruptible, case.want, "case " .. i)
			eq(fact("nameplate1").why, case.why, "case " .. i)
			eq(W().stats.locks, reads + 1, "one reading per start")
			stop("nameplate1", "orc")
		end
		Mock.plates.Answer("orc", "lock", nil)
		cast("nameplate1", "orc", "channel", { notInterruptible = true })
		eq(fact("nameplate1").interruptible, "no", "a channel's own flag")
		eq(W().answers.yes, 1)
		eq(W().answers.no, 2)
		eq(W().answers.unknown, 4)
	end)

	it("is unknown when the client has no UnitCastingInfo, and the capability says missing", function()
		Mock.Remove("UnitCastingInfo")
		show("nameplate1", "orc")
		cast("nameplate1", "orc", "cast", { notInterruptible = false })
		eq(fact("nameplate1").interruptible, "unknown")
		eq(fact("nameplate1").why, "missing")
		eq(Mock.ns.Compat.Capability("tactics"), "missing")
	end)

	it("reads again at each lock event and says so", function()
		local got = record()
		show("nameplate2", "wolf")
		cast("nameplate2", "wolf", "cast", { notInterruptible = false })
		local before = #got
		Mock.tactics.Lock("nameplate2", "wolf", true)
		eq(fact("nameplate2").interruptible, "no")
		eq(#got, before + 1)
		Mock.tactics.Lock("nameplate2", "wolf", false)
		eq(fact("nameplate2").interruptible, "yes")
		eq(#got, before + 2)
		Mock.tactics.Lock("nameplate2", "wolf", false)
		eq(#got, before + 2, "no change, no event")
	end)

	it("asks nothing with LOCK_READ off and says unknown", function()
		W().LOCK_READ = false
		show("nameplate1", "orc")
		local reads = W().stats.locks
		cast("nameplate1", "orc", "cast", { notInterruptible = false })
		eq(fact("nameplate1").interruptible, "unknown")
		eq(fact("nameplate1").why, "off")
		eq(W().stats.locks, reads)
		W().LOCK_READ = true
	end)

	it("takes a plate reused for another unit as a new one", function()
		show("nameplate1", "orc")
		cast("nameplate1", "orc", "cast", { notInterruptible = true })
		Mock.ns.Bus.Emit("CONFIG_CHANGED", "nothing")
		Mock.plates.Hide("nameplate1")
		show("nameplate1", "wolf")
		local f = fact("nameplate1")
		eq(f.casting, false)
		eq(f.interruptible, "unknown")
		cast("nameplate1", "wolf", "cast", { notInterruptible = false })
		eq(f.interruptible, "yes")
	end)

	it("keeps no fact for a plate that is not an enemy", function()
		show("nameplate3", "guard")
		isNil(fact("nameplate3"))
		Mock.Fire("UNIT_SPELLCAST_START", "nameplate3", "Cast-3-0-0-0-0-0", 1234, nil)
		isNil(fact("nameplate3"))
	end)

	it("counts the casts going on and their answers", function()
		show("nameplate1", "orc")
		show("nameplate2", "wolf")
		cast("nameplate1", "orc", "cast", { notInterruptible = false })
		Mock.plates.Answer("wolf", "lock", "secret")
		cast("nameplate2", "wolf", "channel", { notInterruptible = false })
		local n, yes, no, unknown = W().Casting()
		eq(n, 2); eq(yes, 1); eq(no, 0); eq(unknown, 1)
	end)
end)

describe("the capability `tactics` (SPEC-01 §8.4)", function()
	before_boot(on)

	it("is restricted at a first secret answer, available at a readable one", function()
		eq(Mock.ns.Compat.Capability("tactics"), "unknown")
		show("nameplate1", "orc")
		Mock.plates.Answer("orc", "lock", "secret")
		cast("nameplate1", "orc", "cast", { notInterruptible = false })
		eq(Mock.ns.Compat.Capability("tactics"), "restricted")
		stop("nameplate1", "orc")
		Mock.plates.Answer("orc", "lock", nil)
		cast("nameplate1", "orc", "cast", { notInterruptible = false })
		eq(Mock.ns.Compat.Capability("tactics"), "available")
	end)
end)

describe("Plateswarden's bars with the casts kept for the watch (M14.6, M17.3)", function()
	before_boot(function(M)
		on(M)
		M.features.plates = true
	end)

	it("draws no bar while plates.cast is off, and draws again when it is on", function()
		local db = Mock.ns.Config.db.account.settings
		db.plates = db.plates or {}
		db.plates.cast = false
		Mock.ns.Bus.Emit("CONFIG_CHANGED", "account.settings.plates.cast")
		truthy(R().casts, "the watch keeps the cast events")
		falsy(R().castsWanted)
		show("nameplate1", "orc")
		cast("nameplate1", "orc", "cast", { notInterruptible = false })
		eq(fact("nameplate1").casting, "cast")
		local p = Mock.ns.PlateFrames.ForUnit("nameplate1").parts
		falsy(p.cast, "no bar, none made yet")
		db.plates.cast = nil
		Mock.ns.Bus.Emit("CONFIG_CHANGED", "account.settings.plates.cast")
		truthy(p.cast:IsShown(), "the bar of the cast going on")
		db.plates.cast = false
		Mock.ns.Bus.Emit("CONFIG_CHANGED", "account.settings.plates.cast")
		falsy(p.cast:IsShown(), "taken away")
	end)
end)

describe("the auras (SPEC-04 TA-08, §10.9 AURAS)", function()
	before_boot(function(M)
		on(M)
		M.player.class = "WARRIOR"
		M.spells.Learn(11556)
		M.units.Get("orc").auras = { { dispelName = "Magic" } }
		M.units.Get("wolf").auras = { { dispelName = "Curse" } }
	end)

	local function aurasOn()
		W().AURAS = true
		setting("account.settings.tactics.enabled", false)
		setting("account.settings.tactics.enabled", nil)
	end
	local function aurasOff()
		W().AURAS = false
		setting("account.settings.tactics.enabled", false)
		setting("account.settings.tactics.enabled", nil)
	end

	it("reads nothing and registers no aura event while the constant is off", function()
		show("nameplate1", "orc")
		Mock.Fire("UNIT_AURA", "nameplate1", {})
		eq(calls("GetAuraSlots"), 0)
		eq(calls("GetUnitAuraBySpellID"), 0)
		eq(Mock.Listeners("UNIT_AURA"), 0)
		eq(fact("nameplate1").strippable, "unknown")
		eq(fact("nameplate1").weaken, "unknown")
	end)

	it("reads the kind of the helpful auras and the own weaken debuff with the constant on", function()
		aurasOn()
		show("nameplate1", "orc")
		show("nameplate2", "wolf")
		Mock.Fire("UNIT_AURA", "nameplate1", {})
		Mock.Fire("UNIT_AURA", "nameplate2", {})
		eq(fact("nameplate1").strippable, "magic")
		eq(fact("nameplate2").strippable, false, "a kind no tool removes")
		eq(fact("nameplate1").weaken, "off")
		Mock.units.Get("orc").debuffs = { [11556] = true }
		Mock.Advance(1.1)
		Mock.Fire("UNIT_AURA", "nameplate1", {})
		eq(fact("nameplate1").weaken, "on")
		aurasOff()
	end)

	it("says unknown for secret auras, a secret slot, a secret field, a failing call and a blocked aura", function()
		aurasOn()
		show("nameplate1", "orc")
		local function read(note)
			Mock.Advance(1.1)
			Mock.Fire("UNIT_AURA", "nameplate1", {})
			eq(fact("nameplate1").strippable, "unknown", note)
		end
		Mock.tactics.aurasSecret = true
		read("ShouldAurasBeSecret")
		Mock.tactics.aurasSecret = false
		for _, q in ipairs({ "slots", "slot", "field", "slotSecret" }) do
			Mock.tactics.Answer("orc", q, q == "field" and "secret" or "secret")
			read(q)
			Mock.tactics.Answer("orc", q, nil)
		end
		Mock.tactics.Answer("orc", "slots", "error")
		read("error")
		Mock.tactics.Answer("orc", "slots", nil)
		Mock.Advance(1.1)
		Mock.Fire("UNIT_AURA", "nameplate1", {})
		eq(fact("nameplate1").strippable, "magic")
		Mock.Fire("UNIT_AURA_BLOCKED", "nameplate1", 7)
		eq(fact("nameplate1").strippable, "unknown", "blocked")
		eq(fact("nameplate1").weaken, "unknown", "blocked")
		aurasOff()
	end)

	it("reads a plate at most once a second, and only in combat", function()
		aurasOn()
		show("nameplate1", "orc")
		Mock.Fire("UNIT_AURA", "nameplate1", {})
		local reads = W().stats.auraReads
		for _ = 1, 5 do Mock.Fire("UNIT_AURA", "nameplate1", {}) end
		eq(W().stats.auraReads, reads, "waits for the rest of the second")
		Mock.Advance(1.1)
		eq(W().stats.auraReads, reads + 1, "then reads once")
		Mock.units.Get("orc").combat = false
		Mock.plates.Hide("nameplate1")
		show("nameplate1", "orc")
		Mock.Advance(1.1)
		Mock.Fire("UNIT_AURA", "nameplate1", {})
		eq(W().stats.auraReads, reads + 1, "not in combat: not read")
		aurasOff()
	end)
end)

describe("the creature type and out of doors (SPEC-04 TA-09, TA-10)", function()
	before_boot(function(M)
		on(M)
		M.units.Get("orc").creature = { name = "Humanoid", id = 7 }
	end)

	it("asks no creature type while the constant is empty (before P16)", function()
		show("nameplate1", "orc")
		eq(calls("UnitCreatureType"), 0)
		eq(fact("nameplate1").creature, false)
	end)

	it("asks it once per plate with the constant set, and keeps only the id", function()
		Mock.ns.Abilities.CREATURE.humanoid = 7
		show("nameplate1", "orc")
		eq(fact("nameplate1").creature, 7)
		Mock.Fire("UNIT_FLAGS", "nameplate1")
		eq(calls("UnitCreatureType"), 1)
		Mock.tactics.Answer("wolf", "creature", "secret")
		show("nameplate2", "wolf")
		eq(fact("nameplate2").creature, false, "secret: unknown")
		Mock.ns.Abilities.CREATURE.humanoid = nil
	end)

	it("reads IsOutdoors at the start and when the zone changes indoors or out", function()
		eq(W().outdoors, true)
		Mock.tactics.outdoors = false
		Mock.Fire("ZONE_CHANGED_INDOORS")
		eq(W().outdoors, false)
		Mock.tactics.outdoors = "secret"
		Mock.Fire("PLAYER_ENTERING_WORLD", false, false)
		isNil(W().outdoors)
		eq(W().outdoorsWhy, "secret")
		Mock.tactics.outdoors = true
	end)
end)

describe("the tank's range (SPEC-04 TF2, TA-07, §10.9 TANK_RANGE)", function()
	before_boot(function(M)
		on(M)
		M.group.Set({ members = { { key = "tank", class = "WARRIOR", role = "TANK" } } })
	end)

	it("asks nothing while the constant is off", function()
		isNil(W().TankFar("party1"))
		eq(calls("UnitInRange"), 0)
	end)

	it("says far only for a readable false that the client checked", function()
		W().TANK_RANGE = true
		local tank = Mock.units.Get("tank")
		isNil(W().TankFar("party1"), "in range: nothing to say")
		tank.inRange = false
		eq(W().TankFar("party1"), true)
		tank.checkedRange = false
		isNil(W().TankFar("party1"), "not checked")
		tank.checkedRange = true
		Mock.tactics.Answer("tank", "inRange", "secret")
		isNil(W().TankFar("party1"), "secret")
		Mock.tactics.Answer("tank", "inRange", "error")
		isNil(W().TankFar("party1"), "failing")
		Mock.tactics.Answer("tank", "inRange", nil)
		W().TANK_RANGE = false
	end)
end)

describe("the *Tactics* section of /atw debug (SPEC-04 §10.8, TA-12)", function()
	before_boot(function(M)
		on(M)
		M.player.class = "ROGUE"
		M.spells.Learn(1769, 25302)
	end)

	it("says the switch, the constants, the casts and the tactical rows, never a name", function()
		truthy(hasSection())
		show("nameplate1", "orc")
		cast("nameplate1", "orc", "cast", { notInterruptible = false })
		local text = table.concat(W().DebugLines(), "\n")
		contains(text, "Tactics: switch on · coach on · advice on · tactics on · reading")
		contains(text, "constants: TANK_RANGE off · AURAS off · CREATURE empty · LOCK_READ on")
		contains(text, "casting now 1 (interruptible yes 1, no 0, unknown 0)")
		contains(text, "R16 interrupt: known 1769")
		contains(text, "R22 control stun: not known")
		contains(text, "shown: X1 0, X2 0, X3 0, X4 0")
		falsy(text:find("R7 ", 1, true), "only the tactical rows")
		for _, name in ipairs({ "Orc", "Grunt", "Test Spell", "Spell 1769" }) do
			falsy(text:find(name, 1, true), name)
		end
	end)
end)

describe("the cost (SPEC-04 §10.8, ARC-06)", function()
	before_boot(on)

	it("allocates nothing for a cast, a lock and its end after the warm-up, with at most 2 calls per cast", function()
		show("nameplate1", "orc")
		Mock.units.Get("orc").cast = { kind = "cast", notInterruptible = false }
		local onEvent = R().OnEvent
		local function work()
			onEvent("UNIT_SPELLCAST_START", "nameplate1")
			onEvent("UNIT_SPELLCAST_NOT_INTERRUPTIBLE", "nameplate1")
			onEvent("UNIT_SPELLCAST_STOP", "nameplate1")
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
		T.log(("a cast, a lock and its end: %.1f bytes allocated"):format(grown * 1024 / 50))
		eq(grown, 0)
		local reads = W().stats.locks
		work()
		eq(W().stats.locks, reads + 2, "the start and the lock: two readings")
	end)
end)
