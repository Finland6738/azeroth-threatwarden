-- The pool alert, data only (M24.5, SPEC-12 §2, ADR 0003): Data/PoolWatch.lua. A HYPOTHESIS from the kind and the school
-- of each hit, never more: most of this file is about what must not count and about silence. The client is the mock's
-- UNIT_COMBAT (Tests/mock/60_combat.lua): by default the amount is a secret, and any use of it raises an error.

local ON = "account.settings.vigil.pool.enabled"
local VIGIL = "account.settings.vigil.enabled"
local HOLY, FIRE, NATURE, FROST, SHADOW, ARCANE, PHYSICAL = 2, 4, 8, 16, 32, 64, 1

local function PW() return Mock.ns.PoolWatch end
local function set(path, value) truthy(Mock.ns.Config:Set(path, value), path) end
local function state() return (PW().State()) end
local function hit(def) Mock.combat.Hit(def) end
local function fire() hit({ school = FIRE }) end
-- What is visible (the Bus event, the tick) comes on the next frame: a frame first.
local function ticking()
	Mock.Advance(0.02)
	return Mock.ns.Scheduler.IsRunning(PW().TICK)
end
-- Whether this module asked the game for PLAYER_DEAD (other parts of the addon listen to it too).
local function deadListening()
	local list = rawget(LibStub("AceEvent-3.0").events.events, "PLAYER_DEAD")
	return list ~= nil and list[PW()] ~= nil
end
local function player() return Mock.units.Get("player") end
-- `n` hits, `every` seconds apart, of one kind.
local function hits(n, every, def)
	for i = 1, n do
		if i > 1 then Mock.Advance(every) end
		hit(def)
	end
end
-- A clean slate: a change of world forgets every run.
local function forget() Mock.Fire("PLAYER_ENTERING_WORLD", false, false) end

local seen
local function frame() Mock.Advance(0.02) end
local function watch()
	seen = {}
	Mock.ns.Bus.On("POOL_ALERT_CHANGED", function(s, school, n) seen[#seen + 1] = tostring(s) .. " " .. tostring(school) .. " " .. n end)
end

-- The setting on and the consumer of the window asking: what M24.6 does.
local function on()
	set(ON, true)
	truthy(PW().Want("alert", true))
	truthy(PW().Listening())
	truthy(deadListening())
	watch()
end

-- The listener of the addon, to call it with what the mock would not deliver.
local function listener()
	local Compat, real, got = Mock.ns.Compat, nil, nil
	real = Compat.UnitEvent
	Compat.UnitEvent = function(event, unit, fn)
		if fn then got = fn end
		return real(event, unit, fn)
	end
	on()
	Compat.UnitEvent = real
	return got
end

-- Data only: the window of the module (M24.6) would be the consumer by itself, so its part is left out of the list here.
before_boot(function(M)
	M.features = { poolalert = true }
	M.OnFilesLoaded(function()
		local parts = Mock.ns.Vigil.PARTS
		assert(parts[#parts].id == "pool")
		parts[#parts] = nil
	end)
end)

describe("the table of SPEC-12 §2.2: the alert rises with the third hit of one school", function()
	-- { what hits, the school, the seconds between the hits, the seconds after the first at which the alert rises (nil:
	-- never) }
	local ROWS = {
		{ "a fire pool", FIRE, { 1, 1, 1, 1, 1 }, 2 },
		{ "a rain of fire", FIRE, { 2, 2, 2, 2 }, 4 },
		{ "a slow poison", NATURE, { 3, 3, 3, 3, 3 }, nil },
		{ "a fast poison: a false alarm the addon cannot tell", NATURE, { 2, 2, 2, 2 }, 4 },
		{ "two mages casting fire together: a false alarm", FIRE, { 0.9, 1.7, 1.2, 1.9 }, 2.6 },
		{ "one mage", FIRE, { 2.5, 3, 2.7, 2.5 }, nil },
		{ "a mob that bites", PHYSICAL, { 2, 2, 2, 2 }, nil },
		{ "a slow pool, missed", SHADOW, { 3, 3, 3 }, nil },
	}

	for _, row in ipairs(ROWS) do
		it(row[1], function()
			on()
			local at, rose = 0, nil
			hit({ school = row[2] })
			for _, wait in ipairs(row[3]) do
				Mock.Advance(wait)
				at = at + wait
				hit({ school = row[2] })
				if not rose and state() == "up" then rose = at end
			end
			if row[4] == nil then
				isNil(rose)
				isNil(state())
				deepEq(seen, {})
				falsy(ticking())
			else
				near(rose, row[4], 0.01)
			end
		end)
	end
end)

describe("the edges of the two times (Q156)", function()
	it("counts a hit 2.3 s after the one before, and starts again at 2.31 s", function()
		on()
		hits(3, 2.3, { school = FIRE })
		eq(state(), "up")
		forget()
		hits(2, 2.3, { school = FIRE })
		Mock.Advance(2.31)
		fire()
		isNil(state())
		Mock.Advance(2.3)
		fire()
		isNil(state(), "the run started again at the hit before")
		Mock.Advance(2.3)
		fire()
		eq(state(), "up")
	end)

	it("takes two hits 0.24 s apart as one, and 0.26 s apart as two", function()
		on()
		fire()
		Mock.Advance(1)
		fire()
		Mock.Advance(0.24)
		fire()
		isNil(state())
		forget()
		fire()
		Mock.Advance(1)
		fire()
		Mock.Advance(0.26)
		fire()
		eq(state(), "up")
	end)

	it("measures from the first of two hits taken as one, so a stream of fast ticks still adds up", function()
		on()
		hits(5, 0.2, { school = FIRE })   -- 0, 0.2 (one with 0), 0.4, 0.6 (one with 0.4), 0.8
		eq(state(), "up")
		eq(select(3, PW().State()), 3)
	end)

	it("never adds up when the client gives no clock", function()
		on()
		local real = GetTime
		GetTime = function() return Mock.Secret("number") end
		hits(6, 1, { school = FIRE })
		GetTime = real
		isNil(state())
	end)
end)

describe("which hits count (PW-03)", function()
	it("has one run for each school, with its word, and 'mixed' for several", function()
		on()
		local WORDS = { [HOLY] = "holy", [FIRE] = "fire", [NATURE] = "nature", [FROST] = "frost", [SHADOW] = "shadow",
			[ARCANE] = "arcane", [HOLY + FIRE] = "mixed", [ARCANE + SHADOW + FROST] = "mixed", [126] = "mixed" }
		for mask, word in pairs(WORDS) do
			forget()
			hits(3, 1, { school = mask })
			eq(state(), "up", mask)
			eq(select(2, PW().State()), word, mask)
		end
	end)

	it("shares the run of 'mixed' between masks", function()
		on()
		hit({ school = FIRE + NATURE })
		Mock.Advance(1)
		hit({ school = FIRE + FROST })
		Mock.Advance(1)
		hit({ school = HOLY + ARCANE })
		eq(select(2, PW().State()), "mixed")
	end)

	it("never counts the physical school, also mixed with another", function()
		on()
		for _, mask in ipairs({ PHYSICAL, PHYSICAL + FIRE, PHYSICAL + SHADOW + FROST, 127 }) do
			forget()
			hits(6, 1, { school = mask })
			isNil(state(), mask)
		end
		eq(PW().stats.physical, 24)
		eq(PW().Unread(), 0)
	end)

	it("never counts a heal, a dodge, a miss, a resist, an immunity or any other kind", function()
		on()
		for _, kind in ipairs({ "HEAL", "DODGE", "PARRY", "BLOCK", "MISS", "RESIST", "IMMUNE", "ENERGIZE", "DEFLECT",
			"REFLECT", "ABSORB", "wound", "WOUND ", "SOMETHING" }) do
			hits(3, 1, { event = kind, school = FIRE })
			isNil(state(), kind)
		end
		eq(PW().stats.other, 42)
		eq(PW().Unread(), 0, "a kind that does not count is not unread")
	end)

	it("counts a hit the shield absorbed, whatever the flag says: a shield does not take the pool away", function()
		on()
		for _, flag in ipairs({ "ABSORB", "RESIST", "BLOCK", "CRITICAL", "secret", "nil" }) do
			forget()
			hits(3, 1, { flag = flag })
			eq(state(), "up", flag)
		end
	end)

	it("does not mix the runs: two schools interleaved", function()
		on()
		for _, mask in ipairs({ FIRE, SHADOW, FIRE, SHADOW }) do
			hit({ school = mask })
			Mock.Advance(0.5)
		end
		isNil(state(), "two of each")
		fire()
		eq(select(2, PW().State()), "fire", "the first that rises is shown")
		Mock.Advance(0.5)
		hit({ school = SHADOW })
		eq(select(2, PW().State()), "fire", "and kept until it ends")
		eq(select(3, PW().State()), 3)
	end)

	it("hands over to the next run that is still alive, without 'hits stopped' between them", function()
		on()
		hits(3, 1, { school = FIRE })
		hits(3, 0.5, { school = SHADOW })   -- shadow has its third hit while fire is shown
		eq(select(2, PW().State()), "fire")
		for _ = 1, 3 do
			Mock.Advance(0.8)
			hit({ school = SHADOW })
		end
		local s, school, n = PW().State()
		deepEq({ s, school, n }, { "up", "shadow", 6 })
		for _, line in ipairs(seen) do falsy(line:find("calm", 1, true), line) end
		Mock.Advance(3)
		eq(state(), "calm")
		eq(select(2, PW().State()), "shadow")
	end)

	it("hands over in the order the runs rose", function()
		on()
		for _ = 1, 3 do
			for _, mask in ipairs({ FIRE, ARCANE, FROST }) do
				hit({ school = mask })
				Mock.Advance(0.3)
			end
		end
		eq(select(2, PW().State()), "fire")
		for _ = 1, 3 do
			Mock.Advance(0.6)
			hit({ school = ARCANE })
			Mock.Advance(0.3)
			hit({ school = FROST })
		end
		eq(select(2, PW().State()), "arcane")
	end)
end)

describe("the end (PW-06)", function()
	it("says 'hits stopped' after GAP without a hit, for CALM seconds, then nothing", function()
		on()
		hits(3, 1, { school = FIRE })
		Mock.Advance(2.2)
		eq(state(), "up")
		Mock.Advance(0.3)
		eq(state(), "calm")
		truthy(ticking())
		deepEq({ PW().State() }, { "calm", "fire", 3 })
		Mock.Advance(1.2)
		eq(state(), "calm")
		Mock.Advance(0.5)
		isNil(state())
		falsy(ticking())
		deepEq({ PW().State() }, { nil, nil, 0 })
		deepEq(seen, { "up fire 3", "calm fire 3", "nil nil 0" })
	end)

	it("takes 'hits stopped' away at a new hit: 'no new hit' would be false", function()
		for _, mask in ipairs({ FIRE, SHADOW }) do
			boot()
			on()
			hits(3, 1, { school = FIRE })
			Mock.Advance(2.5)
			eq(state(), "calm")
			hit({ school = mask })
			isNil(state(), mask)
			falsy(ticking())
			eq(seen[#seen], "nil nil 0")
		end
	end)

	it("does not say 'hits stopped' when a hit of another school came a moment before the end", function()
		on()
		hits(3, 1, { school = FIRE })
		Mock.Advance(1.5)
		hit({ school = SHADOW })
		Mock.Advance(1.2)
		isNil(state())
		falsy(ticking())
		deepEq(seen, { "up fire 3", "nil nil 0" })
	end)

	it("keeps 'hits stopped' through a physical hit, a heal and a hit it cannot read", function()
		on()
		hits(3, 1, { school = FIRE })
		Mock.Advance(2.5)
		hit({ school = PHYSICAL })
		hit({ event = "HEAL" })
		hit({ school = "secret" })
		eq(state(), "calm")
	end)

	it("rises again at once when the run is back to three", function()
		on()
		hits(3, 1, { school = FIRE })
		Mock.Advance(2.5)
		hits(3, 1, { school = FIRE })
		eq(state(), "up")
		truthy(ticking())
		Mock.Advance(10)
		isNil(state())
		falsy(ticking())
	end)

	it("ends on the hit itself when the step has not come yet", function()
		on()
		hits(3, 1, { school = FIRE })
		Mock.ns.Scheduler.Stop(PW().TICK)
		Mock.Advance(2.35)
		fire()
		isNil(state(), "a run that had ended is not carried on")
		frame()
		eq(seen[#seen], "nil nil 0")
	end)
end)

describe("secret, nil and strange arguments are no hit (PW-04)", function()
	it("takes a kind or a school it cannot read as no hit and counts it as unread", function()
		on()
		local n = 0
		for _, def in ipairs({ { event = "secret" }, { event = "nil" }, { event = 5 }, { event = "" }, { event = false },
			{ school = "secret" }, { school = "nil" }, { school = "4" }, { school = 0 }, { school = -4 }, { school = 2.5 },
			{ school = 128 }, { school = 1 / 0 }, { school = 0 / 0 }, { school = false }, { school = {} } }) do
			forget()
			local before = PW().stats.unread
			hits(3, 1, def)
			isNil(state(), n)
			eq(PW().stats.unread, before + 3, n)
			eq(PW().Unread(), 3, n)
			n = n + 1
		end
		eq(#Mock.errors, 0)
	end)

	it("never looks at the amount or the flag: a value that raises at any use reaches the listener untouched", function()
		on()
		-- Mock.Secret raises when compared, added, formatted or concatenated; the harness fails a test that leaves an error
		for _, amount in ipairs({ "secret", "nil", 0, 250000 }) do
			forget()
			hits(3, 1, { amount = amount, flag = "secret" })
			eq(state(), "up", tostring(amount))
		end
		eq(#Mock.errors, 0)
	end)

	it("ignores another unit and a hidden unit", function()
		local fn = listener()
		for _, unit in ipairs({ "party1", "target", Mock.Secret("string") }) do
			for _ = 1, 3 do
				fn(unit, "WOUND", "", Mock.Secret("number"), FIRE)
				Mock.Advance(1)
			end
		end
		isNil(state())
		eq(PW().stats.hits, 0)
		hits(3, 1, { unit = "party1" })
		eq(PW().stats.hits, 0)
		for _ = 1, 3 do
			fn("player", "WOUND", "", Mock.Secret("number"), FIRE)
			Mock.Advance(1)
		end
		eq(state(), "up")
	end)

	it("counts the hits it could not read in a row: a readable wound starts again, a heal does not", function()
		on()
		local P = PW()
		hits(P.UNREAD - 1, 0.1, { school = "secret" })
		eq(P.Unread(), 19)
		hit({ event = "HEAL" })
		eq(P.Unread(), 19)
		hit({ school = "secret" })
		eq(P.Unread(), 20)
		eq(P.UNREAD, 20)
		hit({ school = PHYSICAL })
		eq(P.Unread(), 0)
		hit({ school = "secret" })
		hit({ school = FIRE })
		eq(P.Unread(), 0)
	end)
end)

describe("forgotten (SPEC-12 §2.3)", function()
	it("at death: nothing of the runs stays", function()
		on()
		hits(3, 1, { school = FIRE })
		hits(2, 0.5, { school = SHADOW })
		Mock.Fire("PLAYER_DEAD")
		isNil(state())
		falsy(ticking())
		eq(seen[#seen], "nil nil 0")
		hit({ school = SHADOW })
		isNil(state())
	end)

	it("as a ghost, at the step", function()
		on()
		hits(3, 1, { school = FIRE })
		player().ghost = true
		Mock.Advance(0.3)
		isNil(state())
		falsy(ticking())
		player().ghost = false
		hits(2, 1, { school = FIRE })
		isNil(state())
	end)

	it("is not raised for a player who is dead at the third hit", function()
		on()
		hits(2, 1, { school = FIRE })
		player().dead = true
		Mock.Advance(1)
		fire()
		frame()
		isNil(state())
		deepEq(seen, {})
		falsy(ticking())
	end)

	it("when the client does not say whether the player is dead, the alert is still shown", function()
		on()
		local real = UnitIsDeadOrGhost
		UnitIsDeadOrGhost = function() return Mock.Secret("boolean") end
		hits(3, 1, { school = FIRE })
		Mock.Advance(0.5)
		eq(state(), "up")
		UnitIsDeadOrGhost = real
	end)

	it("at a change of world, the unread hits too", function()
		on()
		hits(3, 1, { school = FIRE })
		hits(5, 0.1, { school = "secret" })
		forget()
		isNil(state())
		eq(PW().Unread(), 0)
		falsy(ticking())
		hits(2, 1, { school = FIRE })
		isNil(state())
	end)

	it("when the setting, Vigilwarden or the consumer goes off, and with Reset settings", function()
		local offs = {
			function() set(ON, false) end,
			function() set(VIGIL, false) end,
			function() PW().Want("alert", false) end,
			function() truthy(Mock.ns.Config:ResetSettings()) end,
		}
		for i, off in ipairs(offs) do
			boot()
			on()
			hits(3, 1, { school = FIRE })
			frame()
			off()
			falsy(PW().Listening(), i)
			isNil(state(), i)
			falsy(ticking(), i)
			eq(seen[#seen], "nil nil 0", i)
			eq(Mock.Listeners("UNIT_COMBAT"), 0, i)
			falsy(deadListening(), i)
			hits(3, 1, { school = FIRE })
			isNil(state(), i)
		end
	end)

	it("comes back when they are on again, with nothing remembered", function()
		on()
		hits(2, 1, { school = FIRE })
		set(VIGIL, false)
		set(VIGIL, true)
		truthy(PW().Listening())
		fire()
		isNil(state())
	end)

	it("in the demo: it does not listen, and starts again after it", function()
		on()
		hits(3, 1, { school = FIRE })
		truthy(Mock.ns.Demo.Start())
		falsy(PW().Listening())
		isNil(state())
		falsy(ticking())
		eq(Mock.Listeners("UNIT_COMBAT"), 0)
		hits(3, 1, { school = FIRE })
		isNil(state())
		contains(Mock.ns.Diagnostics.Report(), "off (demo)")
		Mock.ns.Demo.Stop()
		truthy(PW().Listening())
		hits(3, 1, { school = FIRE })
		eq(state(), "up")
	end)

	it("works in a fight and out of it: the tick is not bound to combat", function()
		on()
		Mock.combat.Enter()
		hits(3, 1, { school = FIRE })
		Mock.combat.Leave()
		truthy(ticking())
		eq(state(), "up")
		Mock.Advance(1)
		fire()
		eq(select(3, PW().State()), 4)
	end)
end)

describe("on and off (SPEC-12 §3.1)", function()
	it("is off by default: nothing registered, no tick, whatever hits", function()
		eq(Mock.ns.Config:Get(ON), false)
		truthy(PW().Want("alert", true))
		falsy(PW().Listening())
		eq(Mock.Listeners("UNIT_COMBAT"), 0)
		falsy(deadListening())
		hits(4, 1, { school = FIRE })
		isNil(state())
		eq(PW().stats.hits, 0)
		falsy(ticking())
		contains(Mock.ns.Diagnostics.Report(), "== Pool alert ==\noff (setting)")
	end)

	it("listens to nothing with no consumer, the setting on", function()
		set(ON, true)
		falsy(PW().Listening())
		eq(Mock.Listeners("UNIT_COMBAT"), 0)
		contains(Mock.ns.Diagnostics.Report(), "off (no consumer)")
	end)

	it("with the switch off refuses the consumer and has no listener and no section, the keys there anyway", function()
		for _, features in ipairs({ { poolalert = false }, { poolalert = true, vigilwarden = false } }) do
			boot(function(M)
				M.features = features
				M.saved = { AzerothThreatwardenDB = { schema = 9, settings = { vigil = { pool = { enabled = true } } } } }
			end)
			eq(Mock.ns.Config:Get(ON), true)
			falsy(Mock.ns.Features.PoolAlert())
			falsy(PW().Want("alert", true))
			falsy(PW().Listening())
			eq(Mock.Listeners("UNIT_COMBAT"), 0)
			falsy(deadListening())
			hits(4, 1, { school = FIRE })
			eq(PW().stats.hits, 0)
			falsy(Mock.ns.Diagnostics.Report():find("== Pool alert ==", 1, true))
		end
	end)

	it("listens to nothing without the module Vigilwarden", function()
		boot(function(M)
			M.features = { poolalert = true }
			M.addons = { AzerothThreatwarden_Vigilwarden = false }
		end)
		set(ON, true)
		truthy(PW().Want("alert", true), "the consumer is kept")
		falsy(PW().Listening())
		eq(Mock.Listeners("UNIT_COMBAT"), 0)
		contains(Mock.ns.Diagnostics.Report(), "off (vigilwarden)")
	end)

	it("says 'client' when the game does not register the event, and stays off", function()
		isNil(PW().Reason())
		local real = Mock.ns.Compat.UnitEvent
		Mock.ns.Compat.UnitEvent = function() return nil, "error" end
		set(ON, true)
		PW().Want("alert", true)
		falsy(PW().Listening())
		eq(PW().Reason(), "client")
		Mock.ns.Compat.UnitEvent = real
		set(ON, false)
		set(ON, true)
		falsy(PW().Listening(), "not tried again until a /reload")
		contains(Mock.ns.Diagnostics.Report(), "off (client)")
	end)

	it("refuses a consumer that is no word", function()
		set(ON, true)
		for _, id in ipairs({ 5, false, {}, Mock.Secret("string") }) do falsy(PW().Want(id, true)) end
		falsy(PW().Want(nil, true))
		falsy(PW().Listening())
	end)

	it("keeps listening while one consumer asks", function()
		on()
		PW().Want("other", true)
		PW().Want("alert", false)
		truthy(PW().Listening())
		PW().Want("other", false)
		falsy(PW().Listening())
	end)
end)

describe("the event of the Bus (SPEC-12 §2.3)", function()
	it("comes on the next frame, never inside the combat event, and takes back nothing it never told", function()
		on()
		hits(2, 1, { school = FIRE })
		Mock.Advance(1)
		fire()
		eq(state(), "up")
		deepEq(seen, {}, "not inside the event")
		falsy(Mock.ns.Scheduler.IsRunning(PW().TICK))
		frame()
		deepEq(seen, { "up fire 3" })
		truthy(Mock.ns.Scheduler.IsRunning(PW().TICK))
		-- raised and taken away within one frame: nobody hears of either
		forget()
		deepEq(seen, { "up fire 3", "nil nil 0" })
		for i = #seen, 1, -1 do seen[i] = nil end
		hits(2, 1, { school = FIRE })
		Mock.Advance(1)
		fire()
		forget()
		frame()
		deepEq(seen, {})
		falsy(Mock.ns.Scheduler.IsRunning(PW().TICK))
	end)

	it("comes at each change of state and at each counted hit of the school shown, at most 6 hits", function()
		on()
		hits(2, 1, { school = FIRE })
		deepEq(seen, {}, "below three, nothing")
		for _ = 1, 6 do
			Mock.Advance(1)
			fire()
		end
		frame()
		deepEq(seen, { "up fire 3", "up fire 4", "up fire 5", "up fire 6", "up fire 6", "up fire 6" })
		eq(select(3, PW().State()), 8, "the state keeps the true count")
		local n = #seen
		Mock.Advance(0.08)
		fire()                          -- the same hit
		hit({ school = SHADOW })        -- another school
		hit({ school = PHYSICAL })
		hit({ event = "HEAL" })
		hit({ school = "secret" })
		frame()
		eq(#seen, n)
		for _, line in ipairs(seen) do
			truthy(line:match("^up %a+ %d$") or line:match("^calm %a+ %d$") or line == "nil nil 0", line)
		end
	end)

	it("says only a state, a school word and a count: no hit becomes a DANGER state or an alert", function()
		on()
		local raised = 0
		Mock.ns.Bus.On("ALERT_RAISED", function() raised = raised + 1 end)
		Mock.ns.Bus.On("STATE_CHANGED", function() raised = raised + 1 end)
		hits(8, 1, { school = FIRE })
		eq(raised, 0)
		eq(Mock.chat.calls, 0)
		eq(#Mock.sound.calls, 0)
	end)
end)

describe("/atw debug, section Pool alert", function()
	it("counts the hits, the alerts, the school and the longest run", function()
		on()
		hits(2, 1, { school = PHYSICAL })
		hit({ event = "HEAL" })
		hit({ school = "secret" })
		hits(9, 1, { school = FIRE })
		contains(Mock.ns.Diagnostics.Report(), "== Pool alert ==\non · hits 13 (physical 2, other kind 1, unread 1) · alerts 1 "
			.. "· school fire · longest run 9\n")
	end)

	it("says 'none' before any alert", function()
		on()
		contains(Mock.ns.Diagnostics.Report(), "on · hits 0 (physical 0, other kind 0, unread 0) · alerts 0 · school none · "
			.. "longest run 0")
	end)
end)

describe("the cost (SPEC-12 §2.3)", function()
	-- What is measured is the addon: the client's own functions, which cost no Lua instruction in the game, are stubs
	-- (the mock's `type`, written in Lua, gives way to the real one before the addon loads), and the listener is called as
	-- Compat's frame calls it (its OnEvent adds a dozen instructions).
	before_boot(function() type = getfenv(0).type end)

	it("is at most 400 instructions and 0 bytes for an event, and 300 for a step", function()
		local listen = listener()
		Mock.ns.Bus.Off("POOL_ALERT_CHANGED")   -- the test's own recorder is not the addon's work
		local amount = Mock.Secret("number")
		local now = GetTime() + 100
		local real = { GetTime, issecretvalue, canaccessvalue, UnitIsDeadOrGhost, C_Timer.After }
		GetTime = function() return now end
		issecretvalue = function() return false end
		canaccessvalue = function() return true end
		UnitIsDeadOrGhost = function() return false end
		C_Timer.After = function() end

		local worst, what = 0, nil
		local function measure(label, mask, kind)
			local cost = T.instructions(function() listen("player", kind or "WOUND", "", amount, mask) end, 1)
			T.log(("  %s: %d"):format(label, cost))
			if cost > worst then worst, what = cost, label end
		end
		measure("the first hit", FIRE)
		now = now + 1
		measure("the second", FIRE)
		now = now + 1
		measure("the one that raises", FIRE)
		now = now + 1
		measure("a hit while up", FIRE)
		measure("another school", SHADOW)
		measure("physical", PHYSICAL)
		measure("mixed", FIRE + FROST)
		measure("a heal", FIRE, "HEAL")
		now = now + 2.5
		measure("the hit that ends the alert", ARCANE)   -- "hits stopped", then taken away
		T.log(("one event: %d instructions at most (%s)"):format(worst, what))

		forget()
		for _ = 1, 5 do
			now = now + 1
			listen("player", "WOUND", "", amount, FIRE)
		end
		now = now + 0.1
		local step = T.instructions(PW().Step, 1)
		-- and the heaviest ones: the step that ends the alert, then the one that ends "hits stopped"
		for _ = 1, 2 do
			now = now + 10
			step = math.max(step, T.instructions(PW().Step, 1))
		end
		T.log(("one step: %d instructions at most"):format(step))

		-- bytes: 200 events and the two steps that end an alert
		local function run()
			for _ = 1, 50 do
				now = now + 1
				listen("player", "WOUND", "", amount, FIRE)        -- counted, up from the third
				listen("player", "WOUND", "", amount, PHYSICAL)
				listen("player", "HEAL", "", amount, FIRE)
				listen("player", "WOUND", "", amount, nil)         -- unread
			end
			now = now + 10
			PW().Step()                                            -- "hits stopped"
			now = now + 10
			PW().Step()                                            -- nothing
		end
		run()
		local grown = math.huge
		for _ = 1, 3 do
			collectgarbage("collect")
			collectgarbage("stop")
			run()
			local before = collectgarbage("count")
			run()
			grown = math.min(grown, collectgarbage("count") - before)
			collectgarbage("restart")
		end
		GetTime, issecretvalue, canaccessvalue, UnitIsDeadOrGhost, C_Timer.After = unpack(real)
		truthy(worst <= 400, worst .. " " .. tostring(what))
		truthy(step <= 300, step)
		truthy(grown * 1024 <= 48, "bytes for 200 events: " .. grown * 1024)
	end)
end)

---------------------------------------------------------------------------------------------------------------------
-- It always ends (SPEC-12 §2.3, SPEC-09 Q160): a periodic damage, a tick that is gone, a step that fails
---------------------------------------------------------------------------------------------------------------------
describe("a run without a pause is a periodic damage, not a pool (Q160)", function()
	local function ups() local n = 0 for _, e in ipairs(seen) do if e:find("^up") then n = n + 1 end end return n end

	it("goes away 8 seconds after it rose and does not come back, a poison every 2 seconds for 30 seconds", function()
		on()
		hits(4, 2, { school = NATURE })           -- 0, 2, 4, 6: it rose with the third, at 4
		frame()
		eq(state(), "up")
		for _ = 1, 2 do                           -- 8, 10: still up
			Mock.Advance(2)
			hit({ school = NATURE })
		end
		eq(state(), "up")
		Mock.Advance(2)
		hit({ school = NATURE })                  -- 12: 8 seconds after it rose
		frame()
		isNil(state(), "gone, and not as 'hits stopped'")
		local n = #seen
		eq(seen[n], "nil nil 0")
		hits(9, 2, { school = NATURE })           -- up to 28 and a little more
		Mock.Advance(2)
		hit({ school = NATURE })
		frame()
		isNil(state())
		eq(#seen, n, "no event more: it never comes back")
		eq(PW().stats.limited, 1)
		truthy(PW().stats.longestUp >= 7.9 and PW().stats.longestUp <= 8.6, PW().stats.longestUp)
	end)

	it("is cut by the clock alone, with no hit to find the end: the step", function()
		on()
		hits(3, 1, { school = NATURE })           -- up at 2
		frame()
		for _ = 1, 12 do
			Mock.Advance(1)
			hit({ school = NATURE })
		end
		isNil(state(), "gone at 10 at the latest")
		eq(PW().stats.limited, 1)
	end)

	it("goes the same with two poisons at once, and neither comes back", function()
		on()
		for i = 1, 14 do
			hit({ school = NATURE })
			Mock.Advance(0.5)
			hit({ school = SHADOW })
			Mock.Advance(1.5)
			if i == 14 then frame() end
		end
		isNil(state(), "28 seconds in")
		local n = #seen
		for _ = 1, 6 do
			hit({ school = NATURE })
			Mock.Advance(0.5)
			hit({ school = SHADOW })
			Mock.Advance(1.5)
		end
		frame()
		eq(#seen, n, "no new alert")
		eq(PW().stats.limited, 2)
		truthy(PW().stats.longestUp <= 9.5, "up for " .. PW().stats.longestUp)
	end)

	it("lets a real pool come again after a pause: the player leaves it and enters it again", function()
		on()
		hits(5, 1, { school = FIRE })             -- in the pool for 4 seconds
		frame()
		eq(state(), "up")
		Mock.Advance(4.5)                         -- out: a pause longer than 2.3 seconds, and "hits stopped" shown
		frame()
		isNil(state())
		hits(3, 1, { school = FIRE })             -- in again
		frame()
		eq(state(), "up")
	end)

	it("lets a poison come again after a pause: the limit is a pause away from raising it again", function()
		on()
		hits(8, 2, { school = NATURE })           -- cut at 12... (0, 2, ..., 14)
		frame()
		isNil(state())
		Mock.Advance(3)                           -- the poison ends
		hits(3, 2, { school = NATURE })           -- a new one
		frame()
		eq(state(), "up")
	end)

	it("lets another school raise it while the first is cut", function()
		on()
		hits(8, 2, { school = NATURE })
		frame()
		isNil(state())
		hits(3, 1, { school = FIRE })
		frame()
		local st, school = PW().State()
		eq(st, "up")
		eq(school, "fire")
		hit({ school = NATURE })                  -- the poison goes on: nothing changes
		frame()
		eq(select(2, PW().State()), "fire")
	end)

	it("does not call it a pool when 8 seconds pass with hits 1 second apart: it is the proposal, written down", function()
		on()
		hits(11, 1, { school = FIRE })            -- 10 seconds, raised at 2
		frame()
		isNil(state())
		eq(PW().LIMIT, 8)
	end)

	it("is forgotten with the rest: death, a change of world", function()
		on()
		hits(8, 2, { school = NATURE })
		frame()
		forget()
		hits(3, 2, { school = NATURE })
		frame()
		eq(state(), "up", "a new world, a new run")
	end)
end)

describe("it always ends: the tick, the step and the timer of its own (SPEC-12 §2.3)", function()
	it("starts its tick again when the Scheduler no longer has it", function()
		on()
		hits(3, 1, { school = FIRE })
		truthy(ticking())
		Mock.ns.Scheduler.Stop(PW().TICK)             -- gone, as when a tick ends in an error
		falsy(Mock.ns.Scheduler.IsRunning(PW().TICK))
		eq(state(), "up")
		Mock.Advance(1.1)
		truthy(Mock.ns.Scheduler.IsRunning(PW().TICK), "started again")
		eq(PW().stats.restarts, 1)
		Mock.Advance(3)
		isNil(state(), "and it ended")
		falsy(Mock.ns.Scheduler.IsRunning(PW().TICK))
	end)

	it("ends the alert with no tick at all, by its own timer", function()
		on()
		hits(3, 1, { school = FIRE })
		frame()
		local real = Mock.ns.Scheduler.Start
		Mock.ns.Scheduler.Start = function() return false end   -- no tick can be had
		Mock.ns.Scheduler.Stop(PW().TICK)
		Mock.Advance(6)
		Mock.ns.Scheduler.Start = real
		isNil(state(), "the timer settled it by itself")
	end)

	it("ends the alert when the client gives no ticker at all, as on the first v0.23.0 (Scheduler.Start answers false)", function()
		on()
		local real = Mock.ns.Scheduler.Start
		Mock.ns.Scheduler.Start = function() return false end
		hits(3, 1, { school = FIRE })
		frame()
		eq(state(), "up")
		falsy(Mock.ns.Scheduler.IsRunning(PW().TICK))
		Mock.Advance(3.2)
		eq(state(), "calm", "the timer of its own found that the hits stopped")
		Mock.Advance(2)
		isNil(state(), "and then that it was over")
		Mock.ns.Scheduler.Start = real
		-- a poison with no ticker: the limit holds by the timer too
		hits(5, 2, { school = NATURE })
		Mock.Advance(9)
		isNil(state())
	end)

	it("never lets a failing step end the tick: it ends the alert, tells nothing to the player, and goes on", function()
		on()
		hits(3, 1, { school = FIRE })
		frame()
		local Player = Mock.ns.Compat.Player
		local real = Player.DeadOrGhost
		Player.DeadOrGhost = function() error("boom") end
		Mock.Advance(0.5)
		Player.DeadOrGhost = real
		isNil(state(), "the alert ended")
		eq(PW().stats.errors >= 1, true)
		falsy(Mock.ns.Scheduler.IsRunning(PW().TICK), "nothing to say: no tick")
		hits(3, 1, { school = FROST })
		frame()
		eq(state(), "up", "and the next alert works")
		truthy(Mock.ns.Scheduler.IsRunning(PW().TICK))
		eq(Mock.chat.calls, 0)
	end)

	it("ends the alert when the setting is turned off while it is up, and when the part is let go", function()
		on()
		hits(3, 1, { school = FIRE })
		frame()
		set(ON, false)
		isNil(state())
		falsy(Mock.ns.Scheduler.IsRunning(PW().TICK))
		set(ON, true)
		hits(3, 1, { school = FIRE })
		frame()
		eq(state(), "up")
		PW().Want("alert", false)
		isNil(state())
		falsy(Mock.ns.Scheduler.IsRunning(PW().TICK))
	end)

	it("ends the alert with a death and with a resurrection that follows", function()
		on()
		hits(3, 1, { school = FIRE })
		frame()
		player().dead = true
		Mock.Fire("PLAYER_DEAD")
		isNil(state())
		player().dead = false
		hits(3, 1, { school = FIRE })
		frame()
		eq(state(), "up")
		Mock.Advance(5)
		isNil(state())
	end)
end)

describe("/atw debug, section Pool alert: what tells the causes apart", function()
	it("says the state, the time up, the longest, the cuts, the restarts, the failed steps and the last hit", function()
		on()
		contains(Mock.ns.Diagnostics.Report(), "state none · up now none · longest up 0.0 s · limit 8 s, runs cut by it 0 "
			.. "· ticks restarted 0 · steps failed 0 · last counted hit none")
		hits(3, 1, { school = FIRE })
		frame()
		Mock.Advance(1)
		contains(Mock.ns.Diagnostics.Report(), "state up · up now ")
		contains(Mock.ns.Diagnostics.Report(), "last counted hit 1.0 s ago")
		hits(8, 2, { school = NATURE })
		Mock.Advance(1)
		local report = Mock.ns.Diagnostics.Report()
		contains(report, "runs cut by it 1")
		falsy(report:find("longest up 0.0", 1, true))
	end)
end)
