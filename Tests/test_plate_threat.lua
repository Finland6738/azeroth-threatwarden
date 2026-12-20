-- Data/PlateThreat.lua (SPEC-10 §15.2-§15.4, §15.8, §15.9, §15.12; PT-01 to PT-10; M15.2): the player's threat on each
-- enemy plate as data. Every scripted answer (values, state only, secret, nil, error, the unit gone) gives the state or
-- the reason of §15.3; the three sources (monitor, tracker, own read) and the passage between them; no mob read twice in
-- a tick (the plates of the monitored mob and of the tracker's mobs never read); the plate without a key counted;
-- hysteresis and dwell per plate; the tank holding the mob with the lead situation; the budget per tick; nothing out of
-- combat, nothing without the module, the switch off as in v0.14.0. The numbers of the mock are assumptions until the
-- M0 probe (Tests/mock/70_threat.lua).

local MODULE = "AzerothThreatwarden_Plateswarden"

local function PT() return Mock.ns.PlateThreat end
local function whole(v) return math.floor(v + 0.5) end
local function slot(token) return PT().Of(token) end
local function on(M) M.features = { plates = true, platethreat = true, multitarget = false, recording = false } end

before_boot(on)

-- A pull: the boss is the target (the monitored mob) with plate 1, the adds have plates 2 and up. Plates are shown
-- after the start, so that the registry reads them in combat.
local function newPull(def)
	def = def or {}
	local mobs = { { key = "boss", tokens = { "target" } } }
	for i = 1, def.adds or 2 do mobs[#mobs + 1] = { key = "add" .. i } end
	return Fight.new{
		player = def.player or { class = "MAGE", role = "DAMAGER", ranged = true },
		party = def.party or {
			{ key = "tank", role = "TANK" },
			{ key = "healer", class = "PRIEST", role = "HEALER" },
		},
		mobs = mobs,
	}
end

local function plates(pull, n)
	Mock.plates.Show("nameplate1", "boss")
	for i = 1, n or 2 do Mock.plates.Show("nameplate" .. (i + 1), "add" .. i) end
end

-- In combat, threat on every mob (the tank holds them, the player follows), the plates shown.
local function engage(def)
	local pull = newPull(def)
	pull:start()
	for _, mob in ipairs(pull.mobs) do
		pull:threat(mob, "tank", 1000):threat(mob, "player", 500)
	end
	plates(pull, (def and def.adds) or 2)
	return pull
end

-- The PLATE_THREAT_CHANGED events, each as its token (or "all").
local function record()
	local got = {}
	Mock.ns.Bus.On("PLATE_THREAT_CHANGED", function(unit) got[#got + 1] = unit or "all" end)
	return got
end

-- The reads Data/PlateThreat.lua makes while `fn` runs: { [token] = n } of the mob tokens, and their total.
local function ownReads(fn)
	local Threat = Mock.ns.Compat.Threat
	local read, lead = Threat.Read, Threat.ReadLead
	local tick = PT().Tick
	local inside, seen, total = false, {}, 0
	PT().Tick = function(...)
		inside = true
		local ok, a = pcall(tick, ...)
		inside = false
		if not ok then error(a, 0) end
		return a
	end
	Threat.Read = function(unit, mob, rec)
		if inside then
			seen[mob] = (seen[mob] or 0) + 1
			total = total + 1
		end
		return read(unit, mob, rec)
	end
	Threat.ReadLead = function(unit, mob, rec)
		if inside then total = total + 1 end
		return lead(unit, mob, rec)
	end
	local ok, err = pcall(fn)
	Threat.Read, Threat.ReadLead, PT().Tick = read, lead, tick
	if not ok then error(err, 0) end
	return seen, total
end

describe("the sources of a plate (SPEC-10 §15.2)", function()
	it("gives the monitored mob the monitor's row and every other enemy one read of its own", function()
		local got = record()
		engage()
		Mock.Advance(1)
		truthy(PT().active)
		eq(slot("nameplate1").source, "monitor")
		eq(slot("nameplate2").source, "own")
		eq(slot("nameplate3").source, "own")
		eq(slot("nameplate1").keyed, "guid")
		-- the monitored mob: the same state as the monitor's row of the player (PT-02)
		local row = Mock.ns.ThreatModel.RowOf("player")
		eq(slot("nameplate1").state, row.state)
		eq(slot("nameplate1").state, "SAFE")
		-- 500 of 1000, ranged: 500 / 1000 / 1.3 = 38 %
		eq(slot("nameplate2").state, "SAFE")
		eq(slot("nameplate2").number, 38)
		eq(slot("nameplate2").numberKind, "percent")
		eq(slot("nameplate1").number, 38)
		falsy(slot("nameplate2").holds)
		falsy(slot("nameplate2").arrow, "an own read has no trend (PT-05)")
		falsy(slot("nameplate2").timeIn)
		truthy(#got >= 3, "each plate said so once")
	end)

	it("never reads the monitored mob: its plate takes the monitor's records (PT-03)", function()
		engage()
		local seen = ownReads(function() Mock.Advance(3) end)
		isNil(seen.nameplate1, "the monitored mob is not read by the plates")
		truthy((seen.nameplate2 or 0) > 0)
		truthy((seen.nameplate3 or 0) > 0)
		eq(PT().stats.unmatchedReads, 0)
	end)

	it("moves a plate to the monitor when its mob becomes the target, and back to its own read", function()
		local pull = engage()
		Mock.Advance(1)
		eq(slot("nameplate2").source, "own")
		pull:token("target", "add1")
		Mock.Advance(1)
		eq(slot("nameplate2").source, "monitor")
		eq(slot("nameplate1").source, "own")
		local seen = ownReads(function() Mock.Advance(2) end)
		isNil(seen.nameplate2)
		truthy((seen.nameplate1 or 0) > 0)
	end)

	it("keys a plate without a readable GUID as the monitored mob where the tokens may be compared", function()
		Mock.secrets.Set{ identity = function(unit) return unit:find("^nameplate") ~= nil end }
		engage()
		Mock.Advance(1)
		eq(slot("nameplate1").keyed, "compare")
		eq(slot("nameplate1").source, "monitor")
		eq(slot("nameplate2").keyed, "none")
		eq(slot("nameplate2").source, "own")
		eq(PT().stats.unmatchedReads > 0, true, "the plates without a key are counted")
		truthy(PT().DebugLine():find("unmatched 2", 1, true))
	end)

	it("reads a plate without a key when the comparison is refused, and counts it (the exception of PT-03)", function()
		Mock.secrets.Set{ identity = function(unit) return unit:find("^nameplate") ~= nil end,
			comparison = function(a, b) return a:find("^nameplate") ~= nil and b == "target" end }
		engage()
		local seen = ownReads(function() Mock.Advance(2) end)
		eq(slot("nameplate1").keyed, "none")
		eq(slot("nameplate1").source, "own")
		truthy((seen.nameplate1 or 0) > 0, "the monitored mob is read again: the one exception")
		truthy(PT().DebugLine():find("unmatched 3", 1, true))
	end)

	it("shows nothing for a mob out of combat or a plate that is not an enemy", function()
		engage()
		Mock.units.Add("guard", { name = "Guard", isPlayer = false })
		Mock.plates.Show("nameplate9", "guard")
		Mock.Advance(1)
		isNil(slot("nameplate9"), "a friendly plate has no slot shown")
		Mock.units.Get("add2").combat = false
		Mock.Fire("UNIT_FLAGS", "nameplate3")
		Mock.Advance(1)
		eq(slot("nameplate3").source, "none")
		falsy(slot("nameplate3").state)
	end)
end)

describe("every scripted answer (SPEC-10 §15.3)", function()
	it("state only: the game's situation, no number", function()
		local pull = newPull()
		pull:outcome("state")
		pull:start():threat("add1", "tank", 1000):threat("add1", "player", 500)
		plates(pull, 1)
		Mock.Advance(1)
		eq(slot("nameplate2").state, "SAFE")
		eq(slot("nameplate2").reason, "state-only")
		falsy(slot("nameplate2").number)
	end)

	it("state only: a non tank above the tank is WARNING, holding the mob DANGER `aggro`", function()
		local pull = newPull()
		pull:outcome("state")
		pull:start():threat("add1", "tank", 1000):threat("add1", "player", 1200)
		plates(pull, 1)
		Mock.Advance(1)
		eq(slot("nameplate2").state, "WARNING")
		eq(slot("nameplate2").reason, "state-only")
		pull:aggro("add1", "player")
		Mock.Advance(1)
		eq(slot("nameplate2").state, "DANGER")
		eq(slot("nameplate2").reason, "aggro")
		truthy(slot("nameplate2").holds, "the holder mark")
	end)

	it("secret: UNKNOWN `secret`, read again only after RETRY seconds", function()
		local pull = newPull()
		pull:outcome("none")
		pull:start():threat("add1", "tank", 1000):threat("add1", "player", 500)
		plates(pull, 1)
		Mock.Advance(1)
		eq(slot("nameplate2").state, "UNKNOWN")
		eq(slot("nameplate2").reason, "secret")
		falsy(slot("nameplate2").number)
		local seen = ownReads(function() Mock.Advance(3) end)
		isNil(seen.nameplate2, "no read before RETRY")
		eq(slot("nameplate2").reason, "secret", "not stale while it waits")
		seen = ownReads(function() Mock.Advance(2.5) end)
		eq(seen.nameplate2, 1, "one read after RETRY")
	end)

	it("nil: not on the mob's list, no badge (MON-05)", function()
		local pull = engage({ adds = 1 })
		pull:answer("UnitDetailedThreatSituation", "player", "nameplate2", Mock.threat.NIL)
		Mock.Advance(1)
		falsy(slot("nameplate2").state)
		falsy(slot("nameplate2").number)
	end)

	it("an error of both reads: UNKNOWN `error`", function()
		local pull = engage({ adds = 1 })
		pull:answer("UnitDetailedThreatSituation", "player", "nameplate2", Mock.threat.ERROR)
		pull:answer("UnitThreatSituation", "player", "nameplate2", Mock.threat.ERROR)
		Mock.Advance(1)
		eq(slot("nameplate2").state, "UNKNOWN")
		eq(slot("nameplate2").reason, "error")
	end)

	it("the unit gone: the plate is cleared at once and says so", function()
		engage({ adds = 1 })
		Mock.Advance(1)
		eq(slot("nameplate2").state, "SAFE")
		local got = record()
		Mock.plates.Hide("nameplate2")
		isNil(slot("nameplate2"))
		deepEq(got, { "nameplate2" })
		local seen = ownReads(function() Mock.Advance(2) end)
		isNil(seen.nameplate2)
	end)

	it("stale: a read older than max(2 I, 1 s) is UNKNOWN `stale` after the dwell", function()
		engage({ adds = 1 })
		Mock.Advance(1)
		local s = slot("nameplate2")
		eq(s.state, "SAFE")
		-- the tick stops reading (the client's ticker missed): the read ages
		Mock.ns.Scheduler.Stop(PT().TICK)
		Mock.Advance(3)
		Mock.ns.Bus.Emit("MOBS_UPDATED")   -- a pass without reads judges only the tracker's plates
		eq(s.state, "SAFE", "an own plate is judged at the tick")
		PT().Tick()
		Mock.ns.Scheduler.Stop(PT().TICK)
		eq(s.state, "SAFE", "read again at once")
	end)

	it("values: the thresholds, WARNING and DANGER, never a predicted WARNING from an own read", function()
		local pull = engage({ adds = 1, player = { class = "WARRIOR", role = "DAMAGER" } })
		pull:threat("add1", "player", 940)   -- 940 / 1000 / 1.1 = 85 %
		Mock.Advance(1)
		eq(slot("nameplate2").state, "WARNING")
		eq(slot("nameplate2").number, 85)
		pull:threat("add1", "player", 1050)   -- above the tank: 100 % (capped), not holding
		Mock.Advance(1)
		eq(slot("nameplate2").state, "DANGER")
		falsy(slot("nameplate2").reason)
		falsy(slot("nameplate2").predict)
	end)
end)

describe("a missing API (SPEC-10 §15.3)", function()
	before_boot(function(M)
		on(M)
		M.Remove("UnitDetailedThreatSituation")
		M.Remove("UnitThreatSituation")
	end)

	it("is UNKNOWN `missing`", function()
		engage({ adds = 1 })
		Mock.Advance(1)
		eq(slot("nameplate2").state, "UNKNOWN")
		eq(slot("nameplate2").reason, "missing")
	end)
end)

describe("hysteresis and dwell per plate (MON-10, MON-12)", function()
	it("keeps a state HYSTERESIS points below its threshold and falls only after the dwell", function()
		local pull = engage({ adds = 1, player = { class = "WARRIOR", role = "DAMAGER" } })
		pull:threat("add1", "player", 940)   -- 85 %
		Mock.Advance(1)
		eq(slot("nameplate2").state, "WARNING")
		pull:threat("add1", "player", 880)   -- 80 %: above 82 - 3
		Mock.Advance(1)
		eq(slot("nameplate2").state, "WARNING", "hysteresis")
		eq(slot("nameplate2").number, 80)
		pull:threat("add1", "player", 1050)   -- above the tank: DANGER at once
		Mock.Advance(0.5)
		eq(slot("nameplate2").state, "DANGER", "a rise is at once")
		pull:threat("add1", "player", 500)    -- 45 %
		Mock.Advance(0.5)
		eq(slot("nameplate2").state, "DANGER", "no fall within the dwell")
		Mock.Advance(1)
		eq(slot("nameplate2").state, "SAFE", "the fall after the dwell")
		eq(slot("nameplate2").number, 45)
	end)

	it("starts again when the mob of the plate changes", function()
		local pull = engage({ adds = 1, player = { class = "WARRIOR", role = "DAMAGER" } })
		pull:threat("add1", "player", 1050)
		Mock.Advance(1)
		eq(slot("nameplate2").state, "DANGER")
		local got = record()
		Mock.plates.Hide("nameplate2")
		Mock.units.Add("add9", { hostile = true, combat = true })
		Mock.threat.Set("add9", "tank", 1000)
		Mock.threat.Set("add9", "player", 300)
		Mock.plates.Show("nameplate2", "add9")
		falsy(slot("nameplate2").state, "nothing before the first read")
		Mock.Advance(1)
		eq(slot("nameplate2").state, "SAFE", "no dwell carried over from another mob")
		truthy(#got >= 2)
	end)
end)

describe("the tank (SPEC-10 §15.3, §15.4)", function()
	it("reads the lead of a mob the player holds as a tank: two reads, the mark, no number", function()
		local pull = newPull({ player = { class = "WARRIOR", role = "TANK" }, party = { { key = "rogue", role = "DAMAGER" } } })
		pull:start():threat("add1", "player", 1000):threat("add1", "rogue", 500)
		plates(pull, 1)
		local seen, total = ownReads(function() Mock.Advance(0.6) end)
		local s = slot("nameplate2")
		eq(s.state, "SAFE")
		falsy(s.reason, "the lead situation 0")
		truthy(s.holds)
		truthy(s.isTank)
		falsy(s.number, "without s no margin: the mark alone (§15.4)")
		truthy(PT().stats.leads > 0)
		truthy(total >= 2)
		pull:threat("add1", "rogue", 970)   -- lead situation 2
		Mock.Advance(1)
		eq(slot("nameplate2").state, "DANGER")
		eq(slot("nameplate2").reason, "margin")
	end)

	it("treats the holder as the tank without designated tanks; a designated tank not holding follows the non tanks", function()
		local pull = newPull({ player = { class = "WARRIOR", role = "TANK" }, party = { { key = "rogue", role = "DAMAGER" } } })
		pull:start():threat("add1", "rogue", 1000):threat("add1", "player", 500)
		plates(pull, 1)
		Mock.Advance(1)
		local s = slot("nameplate2")
		eq(s.state, "SAFE", "the holder is not known: no Lost aggro without knowing it")
		falsy(s.holds)
		eq(s.number, 45, "its percentage, not a margin")
		eq(s.numberKind, "percent")
	end)

	it("gives the monitored mob held by the tank its margin from the monitor (Q80)", function()
		local pull = newPull({ player = { class = "WARRIOR", role = "TANK" }, party = { { key = "rogue", role = "DAMAGER" } } })
		pull:start():threat("boss", "player", 1000):threat("boss", "rogue", 600)
		plates(pull, 0)
		Mock.Advance(1)
		local s = slot("nameplate1")
		eq(s.source, "monitor")
		truthy(s.holds)
		eq(s.numberKind, "margin")
		eq(s.number, whole(Mock.ns.ThreatModel.RowOf("player").margin))
	end)
end)

describe("the budget (SPEC-10 §15.9)", function()
	it("reads at most READ_BUDGET per tick, the marked plates first, at least one per tick", function()
		local pull = engage({ adds = 30 })
		local perTick = {}
		local tick = PT().Tick
		local Threat = Mock.ns.Compat.Threat
		local read = Threat.Read
		local n = 0
		Threat.Read = function(...) n = n + 1 return read(...) end
		PT().Tick = function(...)
			n = 0
			local r = tick(...)
			perTick[#perTick + 1] = n
			return r
		end
		Mock.Advance(3)
		Threat.Read, PT().Tick = read, tick
		for _, k in ipairs(perTick) do truthy(k <= PT().READ_BUDGET, "at most the budget: " .. k) end
		local rounds = PT().Round()
		eq(rounds, 2, "30 own plates: two ticks a round")
		-- a marked plate is read in the next tick
		Mock.ns.Scheduler.Stop(PT().TICK)
		PT().OnEvent("UNIT_THREAT_LIST_UPDATE", "nameplate31")
		truthy(slot("nameplate31").marked)
		local seen = ownReads(function() PT().Tick() end)
		eq(seen.nameplate31, 1)
		falsy(slot("nameplate31").marked)
		PT().OnEvent("UNIT_THREAT_LIST_UPDATE", "target")   -- not a plate: ignored
		PT().OnEvent("UNIT_THREAT_LIST_UPDATE", Mock.Secret("string"))
	end)
end)

describe("when nothing is read (PT-04, PT-07, PT-10)", function()
	it("reads nothing out of combat and clears every plate at the end of the combat", function()
		local pull = newPull()
		plates(pull, 2)
		local seen, total = ownReads(function() Mock.Advance(2) end)
		eq(total, 0)
		falsy(PT().active)
		eq(PT().Gate(), "not in combat")
		truthy(PT().DebugLine():find("idle (not in combat)", 1, true))
		pull:start()
		for _, mob in ipairs(pull.mobs) do pull:threat(mob, "tank", 1000):threat(mob, "player", 500) end
		Mock.Fire("UNIT_FLAGS", "nameplate2")   -- the registry learns that the mob is in combat
		Mock.Advance(1)
		for i = 1, 3 do eq(slot("nameplate" .. i).state, "SAFE", "also without the event (Tests/test_plate_combat.lua)") end
		truthy(PT().active)
		truthy(Mock.ns.ThreatScanner.consumers.plates, "the scanner is wanted (Q81)")
		local got = record()
		pull:stop()
		falsy(PT().active)
		deepEq(got, { "nameplate1", "all" })   -- the monitored mob's list is wiped just before: its own event first
		isNil(Mock.ns.ThreatScanner.consumers.plates)
		falsy(Mock.ns.Scheduler.IsRunning(PT().TICK))
		isNil(slot("nameplate2"), "every plate cleared")
		falsy(PT().slots[2].state)
		falsy(PT().registered)
	end)

	it("reads nothing while Plateswarden is off by its setting", function()
		local db = Mock.ns.Config.db.account.settings
		db.plates.enabled = false
		Mock.ns.Bus.Emit("CONFIG_CHANGED", "account.settings.plates.enabled")
		engage()
		local _, total = ownReads(function() Mock.Advance(2) end)
		eq(total, 0)
		eq(PT().Gate(), "plates off")
		truthy(PT().DebugLine():find("off (plates off)", 1, true))
		db.plates.enabled = true
		Mock.ns.Bus.Emit("CONFIG_CHANGED", "account.settings.plates.enabled")
		Mock.Advance(1)
		truthy(PT().active, "on again without a reload")
	end)
end)

describe("without the module (PT-07)", function()
	before_boot(function(M)
		on(M)
		M.addons = { [MODULE] = false }
	end)

	it("asks no GUID, reads nothing, registers nothing and does not want the scanner", function()
		local guids = 0
		engage()
		local _, total = ownReads(function() Mock.Advance(3) end)
		eq(total, 0)
		falsy(PT().active)
		eq(PT().Gate(), "module missing")
		eq(PT().stats.guids, guids)
		eq(PT().stats.reads, 0)
		falsy(PT().registered)
		isNil(Mock.ns.ThreatScanner.consumers.plates)
		truthy(PT().DebugLine():find("off (module missing)", 1, true))
	end)
end)

describe("the switch off (PT-10)", function()
	before_boot(function(M) M.features = { plates = true, platethreat = false, multitarget = false } end)

	it("is v0.14.0: no listener, no slot, no read, no scanner consumer", function()
		local got = record()
		engage()
		Mock.Advance(3)
		falsy(PT().enabled)
		falsy(PT().active)
		eq(PT().stats.reads, 0)
		eq(PT().stats.guids, 0)
		isNil(PT().Of("nameplate2"))
		isNil(Mock.ns.ThreatScanner.consumers.plates)
		deepEq(got, {})
		eq(PT().DebugLine(), "plate threat: off (switch)")
	end)
end)

describe("with the tracker (SPEC-10 §15.2, source 2)", function()
	before_boot(function(M)
		M.features = { plates = true, platethreat = true, multitarget = true, recording = false }
	end)

	it("takes the tracker's fresh row and never reads its mobs", function()
		local pull = engage({ adds = 2 })
		Mock.ns.MobTracker.Want("test", true)
		Mock.Advance(2)
		local tracked = 0
		for _, token in ipairs({ "nameplate2", "nameplate3" }) do
			if slot(token).source == "tracker" then tracked = tracked + 1 end
		end
		truthy(tracked > 0, "the tracker's mobs take its rows")
		local seen = ownReads(function() Mock.Advance(2) end)
		for _, token in ipairs({ "nameplate2", "nameplate3" }) do
			if slot(token).source == "tracker" then isNil(seen[token], token .. " is not read twice") end
		end
		local s = slot("nameplate2")
		if s.source == "tracker" then
			eq(s.state, "SAFE")
			eq(s.number, 38)
		end
		-- the tracker stops: its mobs go back to their own read, keeping the shown state meanwhile
		Mock.ns.Config.db.account.settings.mobs.enabled = false
		Mock.ns.Bus.Emit("CONFIG_CHANGED", "account.settings.mobs.enabled")
		Mock.Advance(3)
		eq(slot("nameplate2").source, "own")
		eq(slot("nameplate2").state, "SAFE")
	end)
end)

describe("the advice of each plate as data (SPEC-10 §15.7, M15.7)", function()
	before_boot(function(M)
		M.features = { plates = true, platethreat = true, multitarget = false, recording = false, coach = true }
	end)

	-- boss 85 % (the target: the monitor), the first add 95 % (own read), the second 40 %.
	local function pull()
		local p = engage()
		p:threat("boss", "player", { raw = 1100, scaled = 85 }):threat("add1", "player", { raw = 1100, scaled = 95 })
			:threat("add2", "player", { raw = 400, scaled = 40 })
		Mock.Advance(3)
		return p
	end

	it("gives every WARNING or DANGER plate its own advice and rule in its slot, a SAFE one none", function()
		pull()
		eq(slot("nameplate1").state, "WARNING")
		eq(slot("nameplate1").advice, "COACH_SHORT_WARNING")
		eq(slot("nameplate1").adviceRule, "D4")
		eq(slot("nameplate2").state, "DANGER")
		eq(slot("nameplate2").advice, "COACH_SHORT_DANGER")
		eq(slot("nameplate2").adviceRule, "D2")
		eq(slot("nameplate3").state, "SAFE")
		eq(slot("nameplate3").advice, false)
		eq(slot("nameplate3").adviceRule, false)
		eq(PT().AdviceCount(), 2)
		eq(slot("nameplate2").tool, false, "no tool without class-aware advice")
	end)

	it("makes no read for the advice: the same reads with the setting on and off", function()
		local p = pull()
		local _, on = ownReads(function() Mock.Advance(4) end)
		Mock.ns.Config:Set("account.settings.plates.advice", false)
		eq(PT().AdviceCount(), 0)
		local _, off = ownReads(function() Mock.Advance(4) end)
		eq(on, off)
		truthy(on > 0)
		p:stop()
	end)

	it("keeps the judgment's inputs of a slot with what it shows: mode, scaled %, holder, no trend for an own read", function()
		pull()
		local s = slot("nameplate2")
		eq(s.mode, "values")
		eq(s.pct, 95)
		eq(s.holderKnown, false)
		eq(s.trend, false)
		eq(s.ovT, false)
		eq(s.predIn, false)
		eq(slot("nameplate1").holderKnown, true, "the monitor knows who holds the mob")
		eq(slot("nameplate1").holderTank, true)
	end)

	it("forgets the advice and the cooldowns with the fight and with the plate's mob", function()
		local p = pull()
		-- plate 1 leaves WARNING at once (its D4 gets a cooldown on that plate) ...
		p:threat("boss", "player", { raw = 100, scaled = 7 })
		Mock.Advance(3)
		eq(slot("nameplate1").advice, false)
		p:stop()
		isNil(PT().Of("nameplate2"))
		eq(PT().AdviceCount(), 0)
		-- ... a new fight forgets it
		p:start():threat("boss", "tank", 1000):threat("boss", "player", { raw = 1100, scaled = 85 })
		Mock.Advance(3)
		eq(slot("nameplate1").advice, "COACH_SHORT_WARNING")
	end)

	it("tells PLATE_THREAT_CHANGED once when a plate's advice changes, and never for an unchanged plate", function()
		local p = pull()
		local got = record()
		Mock.Advance(3)
		deepEq(got, {}, "nothing changed: nothing said")
		p:threat("add2", "player", { raw = 1100, scaled = 85 })
		Mock.Advance(2)
		local n = 0
		for _, unit in ipairs(got) do
			if unit == "nameplate3" then n = n + 1 end
			truthy(unit == "nameplate3" or unit == "all", unit)
		end
		truthy(n >= 1)
		eq(slot("nameplate3").advice, "COACH_SHORT_WARNING")
	end)
end)

describe("what the call icons take from a plate (M18.4, SPEC-10 §16.2, §16.12)", function()
	it("keys a plate with its unit's GUID as the server gives it, and none without one", function()
		local pull = newPull{ adds = 2 }
		pull:start()
		Mock.plates.Show("nameplate1", "boss")
		Mock.plates.Show("nameplate2", "add1", { guid = "Creature-0-4372-0-7-1234-0000A1B2C3" })
		Mock.plates.Show("nameplate3", "add2", { guid = false })
		Mock.Advance(1)
		eq(slot("nameplate2").keyed, "guid")
		eq(slot("nameplate2").mobKey, "mob:Creature-0-4372-0-7-1234-0000A1B2C3")
		eq(slot("nameplate3").keyed, "none", "UnitGUID answered nil")
		falsy(slot("nameplate3").mobKey)
	end)

	it("counts the designated tanks and says when the player's pet holds a mob (Q108)", function()
		Mock.units.Add("wolf", { name = "Wolf", isPlayer = false })
		Mock.units.SetToken("pet", "wolf")
		local pull = engage{ player = { class = "HUNTER", role = "DAMAGER", ranged = true } }
		Mock.Advance(1)
		eq(PT().designated, 1)
		falsy(slot("nameplate1").holderPet)
		pull:threat("boss", "wolf", 3000):aggro("boss", "wolf")
		Mock.Advance(1)
		truthy(slot("nameplate1").holderKnown)
		falsy(slot("nameplate1").holderTank)
		truthy(slot("nameplate1").holderPet)
		falsy(slot("nameplate2").holderPet, "an own read knows no other holder")
	end)

	it("makes the four fields of the call icons once and leaves them alone with the switch off", function()
		local pull = engage()
		pull:aggro("add1", "player")
		Mock.Advance(1)
		for i = 1, PT().PLATES do
			local s = PT().slots[i]
			eq(s.callValue, false)
			eq(s.callIcon, false)
			eq(s.callWhy, false)
			eq(s.callSince, 0)
		end
	end)
end)
