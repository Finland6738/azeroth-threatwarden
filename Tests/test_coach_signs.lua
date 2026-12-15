-- Data/CoachSigns.lua: the facts of the Coach's rules Y1-Y3 (SPEC-04 §11, YC-01-YC-06; M20.2; SPEC-09 Q139, Q140, Q145).
-- Y1 (a humanoid with little readable health), Y2 (the pet entered combat on its own, a hypothesis) and Y3 (a mob is on
-- the pet) one by one: what each reads, what takes it away (a secret, missing or wrong answer is silence, YC-02), the
-- HOLD seconds from the first time a view shows a rule (YC-05), the reads at most every 0.5 s and 8 mobs a round, the game
-- events only out of combat, with a pet and with the switch on, and no allocation after the warm-up (ARC-06). The
-- numbers of the mock are assumptions until the game: the words of GetPetActionInfo and the order of the events are not in
-- the dump (SPEC-04 §11.9).

before_boot(function(M)
	M.features = { monitor = true, alerts = false, coach = true, recording = false, rolesignals = false,
		coachflee = true, coachpet = true }
end)

local function CS() return Mock.ns.CoachSigns end
local function now() return Mock.ns.Compat.Now() end
local function humanoid(on) Mock.ns.Abilities.CREATURE.humanoid = on and 11 or nil end

local function orc(key, def)
	local d = { hostile = true, creature = { name = "Humanoid", id = 11 }, health = 20, maxHealth = 100 }
	for k, v in pairs(def or {}) do d[k] = v end
	Mock.units.Add(key, d)
	return Mock.units.Get(key)
end

local function flee(key, unit) return CS().MayFlee(key, unit or "target", now()) end

describe("Y1: a humanoid with little readable health (SPEC-04 §11.2, Q139)", function()
	it("holds under a quarter of the health and not at a quarter", function()
		humanoid(true)
		local e = orc("orc")
		Mock.units.SetToken("target", "orc")
		e.health = 25
		falsy(flee("mob:a"), "exactly 25 %")
		Mock.Advance(1)
		e.health = 24
		truthy(flee("mob:a"), "just under")
		Mock.Advance(1)
		e.health = 60
		falsy(flee("mob:a"), "healed")
		eq(#Mock.errors, 0)
	end)

	it("never holds without the number of humanoid (probe P16), and reads no health then", function()
		local e = orc("orc")
		Mock.units.SetToken("target", "orc")
		local reads = 0
		local plain = UnitHealth
		UnitHealth = function(...) reads = reads + 1 return plain(...) end
		humanoid(false)
		falsy(flee("mob:a"))
		eq(reads, 0)
		humanoid(true)
		truthy(flee("mob:a"))
		eq(reads, 1)
		humanoid(false)
		Mock.Advance(1)
		falsy(flee("mob:a"))
		humanoid(nil)
		UnitHealth = plain
		e.health = 1
	end)

	it("does not hold for another type, a boss, a player, a pet of a player, a dead mob or a world boss", function()
		humanoid(true)
		local cases = {
			beast = { creature = { name = "Beast", id = 1 } },
			boss = { bossMob = true },
			rival = { isPlayer = true, hostile = false },
			controlled = { playerControlled = true },
			dead = { dead = true },
			world = { classification = "worldboss" },
			untyped = { creature = false },
		}
		for name, def in pairs(cases) do
			orc(name, def)
			Mock.units.SetToken("target", name)
			falsy(flee("mob:" .. name), name)
		end
		eq(#Mock.errors, 0)
	end)

	it("is silent for a secret, missing or wrong type, health or maximum, and for a maximum of 0", function()
		humanoid(true)
		local n = 0
		local function mob(def)
			n = n + 1
			local key = "m" .. n
			orc(key, def)
			Mock.units.SetToken("target", key)
			return key
		end
		local key = mob()
		Mock.tactics.Answer(key, "creature", "secret")
		falsy(flee("mob:" .. key), "secret type")
		key = mob()
		Mock.tactics.Answer(key, "creature", "error")
		falsy(flee("mob:" .. key), "type raises")
		key = mob()
		Mock.tactics.Answer(key, "creature", "nil")
		falsy(flee("mob:" .. key), "no type")
		key = mob()
		Mock.plates.Answer(key, "health", "secret")
		falsy(flee("mob:" .. key), "secret health")
		key = mob()
		Mock.plates.Answer(key, "maxHealth", "secret")
		falsy(flee("mob:" .. key), "secret maximum (the prediction says so too)")
		key = mob()
		Mock.plates.Answer(key, "health", "error")
		falsy(flee("mob:" .. key), "health raises")
		key = mob()
		Mock.plates.Answer(key, "health", "nil")
		falsy(flee("mob:" .. key), "no health")
		key = mob({ maxHealth = 0 })
		falsy(flee("mob:" .. key), "a maximum of 0")
		key = mob({ dead = false })
		Mock.plates.Answer(key, "dead", "secret")
		falsy(flee("mob:" .. key), "dead or not is secret")
		key = mob()
		Mock.plates.Answer(key, "bossMob", "secret")
		falsy(flee("mob:" .. key), "boss or not is secret")
		eq(#Mock.errors, 0)
		local stats = CS().stats
		truthy(stats.secret >= 2)
	end)

	it("stands 8 s from the first time it is shown, once per mob and fight, and does not use its time unseen", function()
		humanoid(true)
		orc("orc")
		Mock.units.SetToken("target", "orc")
		truthy(flee("mob:a"))
		Mock.Advance(20)
		truthy(flee("mob:a"), "nobody has shown it: its time has not started")
		CS().Shown("Y1", "mob:a", now())
		Mock.Advance(7.9)
		truthy(flee("mob:a"))
		Mock.Advance(0.2)
		falsy(flee("mob:a"), "the 8 s are over")
		Mock.Advance(5)
		falsy(flee("mob:a"), "and never again in this fight")
		truthy(flee("mob:b"), "another mob has its own time")
		Mock.combat.Enter("player", "orc")
		Mock.combat.Leave()
		truthy(flee("mob:a"), "the end of the fight forgets it")
	end)

	it("reads a mob at most every half second and eight mobs in a round", function()
		humanoid(true)
		orc("orc")
		Mock.units.SetToken("target", "orc")
		local reads = 0
		local plain = UnitHealth
		UnitHealth = function(...) reads = reads + 1 return plain(...) end
		for _ = 1, 10 do flee("mob:a") end
		eq(reads, 1, "one read for ten asks within the same instant")
		Mock.Advance(0.4)
		flee("mob:a")
		eq(reads, 1)
		Mock.Advance(0.1)
		flee("mob:a")
		eq(reads, 2)
		Mock.Advance(1)
		reads = 0
		for i = 1, 12 do flee("mob:b" .. i) end
		eq(reads, CS().READS, "eight mobs read in a round")
		Mock.Advance(0.5)
		for i = 1, 12 do flee("mob:b" .. i) end
		eq(reads, 12, "the four others in the next round; the first eight wait for their turn, none starves")
		Mock.Advance(0.5)
		for i = 1, 12 do flee("mob:b" .. i) end
		eq(reads, 20, "and the first eight come back after a second")
		UnitHealth = plain
	end)

	it("allocates nothing after the warm-up (ARC-06)", function()
		humanoid(true)
		orc("orc")
		Mock.units.SetToken("target", "orc")
		local Compat = Mock.ns.Compat
		local t = Compat.Now()
		Compat.Now = function() t = t + 0.6 return t end
		local keys = { "mob:k0", "mob:k1", "mob:k2" }
		local function round()
			t = t + 0.6
			for i = 1, 6 do CS().MayFlee(keys[i % 3 + 1], "target", t) end
		end
		for _ = 1, 20 do round() end
		local grown = math.huge
		for _ = 1, 3 do
			collectgarbage("collect")
			collectgarbage("stop")
			local before = collectgarbage("count")
			for _ = 1, 300 do round() end
			grown = math.min(grown, collectgarbage("count") - before)
			collectgarbage("restart")
		end
		truthy(grown < 8, "grew by " .. grown .. " KB")
	end)
end)

describe("Y1 with the switch off", function()
	before_boot(function(M) M.features = { monitor = true, coach = true, coachflee = false, coachpet = true } end)

	it("reads nothing and holds never", function()
		humanoid(true)
		orc("orc")
		Mock.units.SetToken("target", "orc")
		local reads = 0
		local plain = UnitHealth
		UnitHealth = function(...) reads = reads + 1 return plain(...) end
		falsy(flee("mob:a"))
		eq(reads, 0)
		falsy(Mock.ns.Features.CoachFlee())
		UnitHealth = plain
	end)
end)

-- The pet ---------------------------------------------------------------------------------------------------------
local function setup()
	orc("orc")
	Mock.units.SetToken("target", "orc")
	Mock.pet.Summon{ key = "wolf" }
	Mock.Advance(20)   -- a quiet while: no action of the player in the 3 s before
end

-- The pet enters combat; the player acts `ago` seconds before (a kind, or nil); the player's combat starts `join` seconds
-- later. Returns whether Y2 holds. Out of combat again at the end.
local function pull(kind, ago, join)
	if kind then
		Mock.pet.PlayerActs(kind)
		Mock.Advance(ago)
	end
	Mock.pet.EnterCombat()
	Mock.Advance(join)
	Mock.combat.Enter("player", "orc")
	local held = CS().PetPulled(now())
	Mock.combat.Leave()
	Mock.Advance(10)
	return held
end

describe("Y2: the pet may have pulled on its own (SPEC-04 §11.2, Q140, Q145)", function()
	it("holds when the pet enters combat on aggressive with no action of the player and the player follows", function()
		setup()
		local changed = 0
		Mock.ns.Bus.On("COACH_SIGN_CHANGED", function() changed = changed + 1 end)
		Mock.pet.EnterCombat()
		falsy(CS().PetPulled(now()), "not before the player's combat")
		Mock.Advance(2)
		Mock.combat.Enter("player", "orc")
		truthy(CS().PetPulled(now()))
		eq(changed, 0, "told on the next frame, when every listener of the combat's start has run")
		Mock.Advance(0.1)
		eq(changed, 1, "the Coach is told once")
		eq(CS().stats.joined, 1)
		falsy(Mock.ns.CoachRules.Y2.test({ petPulled = false }, Mock.ns.CoachRules.NewCandidate()))
	end)

	for _, kind in ipairs({ "cast", "melee", "auto" }) do
		it("does not hold after an action of the player within 3 s, and holds after 3.1 s (" .. kind .. ")", function()
			setup()
			falsy(pull(kind, 2.9, 1), "2.9 s")
			truthy(pull(kind, 3.1, 1), "3.1 s")
			eq(CS().stats.action, 1)
		end)
	end

	it("ignores another unit casting and a name in the event", function()
		setup()
		Mock.Fire("UNIT_SPELLCAST_SENT", "party1", "target", "Cast-0-1", 1234)
		Mock.Advance(1)
		truthy(pull(nil, 0, 1))
	end)

	it("is silent when the player is in combat already, also in the same instant (YC-06)", function()
		setup()
		Mock.combat.Enter("player", "orc")
		Mock.pet.EnterCombat()
		Mock.Advance(1)
		falsy(CS().PetPulled(now()), "the player entered combat first")
		Mock.combat.Leave()
		Mock.Advance(10)
		-- the player's flag is already up when the pet's event arrives, the player's own event comes after it
		Mock.units.Get("player").combat = true
		Mock.pet.EnterCombat()
		Mock.combat.Enter("player", "orc")
		falsy(CS().PetPulled(now()), "the same instant")
		eq(CS().stats.combat, 1)
		Mock.combat.Leave()
	end)

	it("is silent when the pet is not on aggressive or its mode cannot be read (Q145)", function()
		setup()
		for _, mode in ipairs({ "PET_MODE_PASSIVE", "PET_MODE_DEFENSIVE", "PET_MODE_ASSIST" }) do
			Mock.pet.SetMode(mode)
			falsy(pull(nil, 0, 1), mode)
		end
		Mock.pet.SetMode(nil)
		falsy(pull(nil, 0, 1), "no mode active")
		Mock.pet.SetMode("PET_MODE_AGGRESSIVE")
		for _, how in ipairs({ "secret", "nil", "error" }) do
			Mock.pet.Answer("mode", how)
			falsy(pull(nil, 0, 1), how)
		end
		Mock.pet.Answer("mode", nil)
		truthy(pull(nil, 0, 1), "readable again")
		eq(CS().stats.notAggressive, 7)
		eq(#Mock.errors, 0)
	end)

	it("needs the player's combat within 5 s of the pet's", function()
		setup()
		truthy(pull(nil, 0, 4.9), "4.9 s")
		falsy(pull(nil, 0, 5.1), "5.1 s")
		eq(CS().stats.late, 1)
	end)

	it("is silent without a pet, and for a pet that was in combat when it appeared", function()
		orc("orc")
		Mock.units.SetToken("target", "orc")
		Mock.Advance(20)
		Mock.combat.Enter("player", "orc")
		falsy(CS().PetPulled(now()), "no pet")
		Mock.combat.Leave()
		Mock.pet.Summon{ key = "wolf", combat = true }
		Mock.Advance(10)
		Mock.pet.Attack()
		Mock.Fire("UNIT_FLAGS", "pet")
		Mock.Advance(1)
		Mock.combat.Enter("player", "orc")
		falsy(CS().PetPulled(now()), "it was in combat when it appeared")
		Mock.combat.Leave()
	end)

	it("stands 8 s from the first time it is shown, once per fight, and COACH_SIGN_CHANGED tells when it ends", function()
		setup()
		Mock.ns.Coach.Evaluate = function() end   -- no view of the Coach shows it before the test does (a Coach turned off stops the signs, M23.4)
		local changed = 0
		Mock.ns.Bus.On("COACH_SIGN_CHANGED", function() changed = changed + 1 end)
		Mock.pet.EnterCombat()
		Mock.combat.Enter("player", "orc")
		Mock.Advance(0.1)
		eq(changed, 1)
		Mock.Advance(30)
		truthy(CS().PetPulled(now()), "unseen: its time has not started")
		CS().Shown("Y2", nil, now())
		Mock.Advance(7.9)
		truthy(CS().PetPulled(now()))
		eq(changed, 1)
		Mock.Advance(0.3)
		falsy(CS().PetPulled(now()))
		eq(changed, 2, "told when the 8 s end")
		Mock.combat.Leave()
		falsy(CS().PetPulled(now()), "forgotten with the fight")
	end)

	it("registers its game events only out of combat, with a pet, and UNIT_PET always (with the switch on)", function()
		local events = { "UNIT_FLAGS", "PET_ATTACK_START", "UNIT_SPELLCAST_SENT", "PLAYER_ENTER_COMBAT",
			"START_AUTOREPEAT_SPELL" }
		local function count()
			local n = 0
			for _, event in ipairs(events) do n = n + Mock.Listeners(event) end
			return n
		end
		truthy(CS().registered.UNIT_PET, "UNIT_PET is always registered")
		eq(count(), 0, "no pet")
		orc("orc")
		Mock.pet.Summon{ key = "wolf" }
		eq(count(), #events, "a pet, out of combat")
		Mock.combat.Enter("player", "orc")
		eq(count(), 0, "in combat")
		Mock.combat.Leave()
		eq(count(), #events, "out of combat again")
		Mock.pet.Dismiss()
		eq(count(), 0, "the pet is gone")
	end)
end)

describe("the signs with the switches off", function()
	before_boot(function(M) M.features = { monitor = true, coach = true, coachflee = false, coachpet = false } end)

	it("register no game event, read nothing and hold never", function()
		for _, event in ipairs({ "UNIT_FLAGS", "PET_ATTACK_START", "UNIT_SPELLCAST_SENT", "PLAYER_ENTER_COMBAT",
			"START_AUTOREPEAT_SPELL" }) do
			eq(Mock.Listeners(event), 0, event)
		end
		isNil(next(CS().registered), "nothing registered by the signs")
		falsy(CS().enabled)
		falsy(CS().On())
		orc("orc")
		Mock.units.SetToken("target", "orc")
		Mock.pet.Summon{ key = "wolf" }
		humanoid(true)
		falsy(flee("mob:a"))
		falsy(CS().OnPet("mob:a", "target", now()))
		falsy(CS().PetPulled(now()))
		eq(Mock.pet.calls, 0, "the pet's bar is never asked")
		falsy(Mock.ns.Features.CoachPet())
	end)

	it("count on only together with the Coach", function()
		local F = Mock.ns.Features
		F.coachflee, F.coachpet = true, true
		truthy(F.CoachFlee() and F.CoachPet())
		F.coach = false
		falsy(F.CoachFlee() or F.CoachPet())
	end)
end)

-- Y3 -------------------------------------------------------------------------------------------------------------
local function value(scaled, raw) return { raw = raw or 500, scaled = scaled } end

-- A hunter in a group with a tank: the pet's entity is the wolf; the boss is the monitored mob.
local function groupPull(outcome)
	local pull = Fight.new{
		player = { class = "HUNTER", role = "DAMAGER", ranged = true },
		party = { { key = "tank", class = "WARRIOR", role = "TANK" } },
		mobs = { { key = "boss", tokens = { "target" } } },
	}
	if outcome then pull:outcome(outcome) end
	Mock.pet.Summon{ key = "wolf" }
	return pull
end

local function bossKey() return Mock.ns.ThreatModel.mobKey end
local function onPet() return CS().OnPet(bossKey(), "target", now()) end

describe("Y3: a mob is on the pet (SPEC-04 §11.2)", function()
	it("holds from the threat list when the pet is at the top of it, and not when a tank is", function()
		local pull = groupPull()
		pull:at(0):start():threat("boss", "tank", 1000):threat("boss", "wolf", value(40, 300))
		pull:to(2)
		falsy(onPet(), "the tank holds it")
		pull:at(2.5):threat("boss", "wolf", 1500):aggro("boss", "wolf")
		pull:to(4)
		Mock.Advance(1)
		eq(onPet(), "threat")
		pull:at(4.5):threat("boss", "tank", 3000):aggro("boss", "tank")
		pull:to(6)
		Mock.Advance(1)
		falsy(onPet(), "a tank holds it again")
		eq(#Mock.errors, 0)
	end)

	it("falls back to the mob's target when who holds the mob is not known, if the client allows the comparison", function()
		local pull = groupPull("none")
		pull:at(0):start():threat("boss", "tank", 1000):threat("boss", "wolf", 500)
		pull:to(2)
		Mock.units.Target("boss", "wolf")
		Mock.Advance(1)
		eq(onPet(), "target")
		Mock.units.Target("boss", "tank")
		Mock.Advance(1)
		falsy(onPet(), "its target is someone else")
		Mock.units.Target("boss", "wolf")
		Mock.secrets.Set{ comparison = true }
		Mock.Advance(1)
		falsy(onPet(), "the comparison is forbidden or secret")
		eq(#Mock.errors, 0)
	end)

	it("is silent for the player alone with the monitored mob, the pet holding it being the norm", function()
		local pull = Fight.new{ player = { class = "HUNTER", role = "NONE", ranged = true },
			mobs = { { key = "boss", tokens = { "target" } } } }
		Mock.pet.Summon{ key = "wolf" }
		pull:at(0):start():threat("boss", "wolf", 1000):threat("boss", "player", value(50, 300)):aggro("boss", "wolf")
		pull:to(2)
		falsy(onPet(), "alone")
		Mock.group.Set{ members = { { key = "mate", class = "MAGE" } } }
		Mock.Advance(1)
		eq(onPet(), "threat", "in a group")
	end)

	it("is silent for a mob that had an alert about the pet in this fight, even a muted one", function()
		local pull = groupPull()
		pull:at(0):start():threat("boss", "wolf", 1500):threat("boss", "tank", 1000):aggro("boss", "wolf")
		pull:to(2)
		eq(onPet(), "threat")
		local key = bossKey()
		Mock.ns.Bus.Emit("ALERT_RAISED", { kind = "aggro", severity = 3, subject = "other", mobKey = key, demo = false })
		Mock.Advance(1)
		eq(onPet(), "threat", "an alert about another unit changes nothing")
		Mock.ns.Bus.Emit("ALERT_RAISED", { kind = "aggro", severity = 2, subject = "pet", mobKey = key, demo = false,
			muted = true })
		Mock.Advance(1)
		falsy(onPet())
		Mock.ns.Bus.Emit("COMBAT_ENDED")
		Mock.Advance(1)
		eq(CS().OnPet(key, "target", now()), "threat", "forgotten with the fight")
	end)

	it("is silent with settings.alerts.pet off", function()
		local pull = groupPull()
		pull:at(0):start():threat("boss", "wolf", 1500):threat("boss", "tank", 1000):aggro("boss", "wolf")
		pull:to(2)
		eq(onPet(), "threat")
		truthy(Mock.ns.Config:Set("account.settings.alerts.pet", false))
		Mock.Advance(1)
		falsy(onPet())
		truthy(Mock.ns.Config:Set("account.settings.alerts.pet", true))
		Mock.Advance(1)
		eq(onPet(), "threat")
	end)

	it("stands 8 s from the first time it is shown, once per mob and fight", function()
		local pull = groupPull()
		pull:at(0):start():threat("boss", "wolf", 1500):threat("boss", "tank", 1000):aggro("boss", "wolf")
		pull:to(2)
		Mock.ns.Coach.Evaluate = function() end   -- no view of the Coach shows it before the test does (a Coach turned off stops the signs, M23.4)
		eq(onPet(), "threat")
		CS().Shown("Y3", bossKey(), now())
		Mock.Advance(7.9)
		eq(onPet(), "threat")
		Mock.Advance(0.3)
		falsy(onPet())
		Mock.Advance(10)
		falsy(onPet(), "never again for that mob")
	end)

	it("compares at most every half second and never hands a secret to the comparison", function()
		local pull = groupPull("none")
		pull:at(0):start():threat("boss", "tank", 1000):threat("boss", "wolf", 500)
		pull:to(2)
		Mock.units.Target("boss", "wolf")
		local plain = UnitIsUnit
		local calls = 0
		UnitIsUnit = function(...) calls = calls + 1 return plain(...) end
		local t, key = now() + 5, bossKey()
		for _ = 1, 10 do CS().OnPet(key, "target", t) end
		eq(calls, 1)
		CS().OnPet(key, "target", t + 0.4)
		eq(calls, 1)
		CS().OnPet(key, "target", t + 0.5)
		eq(calls, 2)
		UnitIsUnit = plain
		eq(#Mock.errors, 0)
	end)

	it("allocates nothing after the warm-up (ARC-06)", function()
		local pull = groupPull()
		pull:at(0):start():threat("boss", "wolf", 1500):threat("boss", "tank", 1000):aggro("boss", "wolf")
		pull:to(2)
		local Compat = Mock.ns.Compat
		local t = Compat.Now()
		Compat.Now = function() t = t + 0.6 return t end
		local key = bossKey()
		local function round()
			t = t + 0.6
			for _ = 1, 6 do CS().OnPet(key, "target", t) end
		end
		for _ = 1, 20 do round() end
		local grown = math.huge
		for _ = 1, 3 do
			collectgarbage("collect")
			collectgarbage("stop")
			local before = collectgarbage("count")
			for _ = 1, 300 do round() end
			grown = math.min(grown, collectgarbage("count") - before)
			collectgarbage("restart")
		end
		truthy(grown < 8, "grew by " .. grown .. " KB")
	end)
end)

describe("the signs in /atw debug", function()
	it("gives counts and fixed words, never a name", function()
		humanoid(true)
		orc("orc")
		Mock.units.SetToken("target", "orc")
		flee("mob:a")
		local line = CS().DebugLine()
		matches(line, "^coach signs: flee on, pet on · health reads: below 1, above 0, secret 0, other 0 · humanoid number set")
		matches(line, "pet mode unknown · pulls thrown away: action 0, combat 0, mode 0, late 0 · kept 0$")
		falsy(line:find("Humanoid") or line:find("orc"))
		local text = Mock.ns.Diagnostics.Report()
		contains(text, "coach signs: flee on, pet on")
	end)
end)
