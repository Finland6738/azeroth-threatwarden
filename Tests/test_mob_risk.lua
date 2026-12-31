-- Data/MobRisk.lua (SPEC-07 §1.8, §2.1, M7.2): every rule of the state and reason of a mob in `values` and `state`,
-- with and without designated tanks, the hysteresis and the dwell of the monitor, MOB_STATE_CHANGED only for the shown
-- state of a mob other than the monitored one, the player's own state, and the order of the Dungeon Focus. The module
-- has no game API: the rows are written by hand, as Data/MobTracker.lua and the scanner leave them.

before_boot(function(M) M.features = { monitor = true, multitarget = true, recording = false } end)

local function R() return Mock.ns.MobRisk end
local function now() return Mock.ns.Compat.Now() end
local KEY = "mob:test"

-- A row read on KEY now: { p = scaled %, g = situation, l = lead situation, tank = isTanking, role, token, mode, reason }
local function row(t)
	return {
		mode = t.mode or (t.p ~= nil and "values" or (t.g ~= nil and "state" or "none")),
		reason = t.reason, isTanking = t.tank, situation = t.g, scaledPercent = t.p, leadSituation = t.l,
		role = t.role or "DAMAGER", unitToken = t.token or "party2", unitKey = t.key or ("unit:" .. (t.token or "party2")),
		observedAt = t.at or now(), interval = 0.5, mobKey = t.mobKey or KEY,
	}
end

local function entry(extra)
	local e = { key = KEY, n = 1, monitored = false, stateSince = 0 }
	for k, v in pairs(extra or {}) do e[k] = v end
	return e
end

-- Evaluates a fresh entry on `rows` with `designated` tanks: state, reason, entry.
local function judge(rows, designated, e)
	e = e or entry()
	R().Evaluate(e, rows, #rows, now(), nil, designated or 0, 1)
	return e.state, e.reason, e
end

-- Records MOB_STATE_CHANGED as "key old>new reason".
local function watch()
	local seen = {}
	Mock.ns.Bus.On("MOB_STATE_CHANGED", function(key, old, new, reason)
		seen[#seen + 1] = ("%s %s>%s %s"):format(key, tostring(old), tostring(new), tostring(reason))
	end)
	return seen
end

local TANK = { token = "party1", role = "TANK" }
local function tank(t) t.token, t.role = "party1", "TANK" return row(t) end

describe("the rules in values (SPEC-07 §1.8)", function()
	it("DANGER aggro: designated tanks and a holder that is not one of them", function()
		eq(select(2, judge({ tank{ p = 60 }, row{ p = 100, tank = true, g = 3 } }, 1)), "aggro")
		eq(judge({ tank{ p = 60 }, row{ p = 100, tank = true, g = 3 } }, 1), "DANGER")
	end)

	it("DANGER close: one that does not hold it reaches DANGER", function()
		local state, reason, e = judge({ tank{ p = 100, tank = true, g = 3 }, row{ p = 95 } }, 1)
		eq(state, "DANGER")
		eq(reason, "close")
		eq(e.margin, 5)
		eq(e.topPercent, 95)
		eq(e.mode, "values")
	end)

	it("WARNING no-tank: designated tanks, none on its list, and no watched unit holds it", function()
		local state, reason = judge({ tank{ mode = "none", reason = "nil" }, row{ p = 40 } }, 1)
		eq(state, "WARNING")
		eq(reason, "no-tank")
	end)

	it("WARNING near: one that does not hold it between WARNING and DANGER", function()
		local state, reason = judge({ tank{ p = 100, tank = true, g = 3 }, row{ p = 85 } }, 1)
		eq(state, "WARNING")
		eq(reason, "near")
	end)

	it("SAFE: the holder known and nobody else at WARNING; not-watched when no watched unit holds it", function()
		local state, reason = judge({ tank{ p = 100, tank = true, g = 3 }, row{ p = 40 } }, 1)
		eq(state, "SAFE")
		isNil(reason)
		state, reason = judge({ row{ p = 40 }, row{ token = "party3", p = 20 } }, 0)
		eq(state, "SAFE")
		eq(reason, "not-watched")
	end)

	it("without designated tanks only the own pet may hold it: aggro on anyone else, never no-tank (M18.14)", function()
		local function pet(t) t.token = "pet" return row(t) end
		eq(select(2, judge({ row{ p = 100, tank = true, g = 3 }, row{ token = "party3", p = 30 } }, 0)), "aggro")
		eq(judge({ pet{ p = 100, tank = true, g = 3 }, row{ token = "party3", p = 30 } }, 0), "SAFE")
		local state, reason = judge({ pet{ p = 100, tank = true, g = 3 }, row{ token = "party3", p = 93 } }, 0)
		eq(state, "DANGER")
		eq(reason, "close")
	end)

	it("the higher state wins, and on a tie the reason in the order of the table", function()
		eq(select(2, judge({ tank{ p = 70 }, row{ p = 100, tank = true, g = 3 }, row{ token = "party3", p = 95 } }, 1)),
			"aggro")
		local state, reason = judge({ tank{ mode = "none", reason = "nil" }, row{ p = 95 } }, 1)
		eq(state, "DANGER", "close beats no-tank")
		eq(reason, "close")
		eq(select(2, judge({ tank{ mode = "none", reason = "nil" }, row{ p = 85 } }, 1)), "no-tank", "no-tank before near")
	end)
end)

describe("the rules in state only (SPEC-07 §1.8)", function()
	it("DANGER aggro: a non tank with situation 2-3, with designated tanks", function()
		eq(select(2, judge({ tank{ g = 0 }, row{ g = 3 } }, 1)), "aggro")
	end)

	it("DANGER close: the holder at situation 2, or its lead 2-3", function()
		local state, reason, e = judge({ tank{ g = 2 }, row{ g = 1 } }, 1)
		eq(state, "DANGER")
		eq(reason, "close")
		eq(e.mode, "state")
		eq(select(2, judge({ tank{ g = 3, l = 2 }, row{ g = 0 } }, 1)), "close")
	end)

	it("WARNING near: another at situation 1, or the lead 1; WARNING no-tank as in values", function()
		eq(select(2, judge({ tank{ g = 3, l = 0 }, row{ g = 1 } }, 1)), "near")
		eq(select(2, judge({ tank{ g = 3, l = 1 }, row{ g = 0 } }, 1)), "near")
		eq(select(2, judge({ tank{ mode = "none", reason = "nil" }, row{ g = 0 } }, 1)), "no-tank")
	end)

	it("SAFE: the holder at 3 and lead 0; Margin unknown without a lead; not-watched without a holder", function()
		local state, reason = judge({ tank{ g = 3, l = 0 }, row{ g = 0 } }, 1)
		eq(state, "SAFE")
		isNil(reason)
		eq(select(2, judge({ tank{ g = 3 }, row{ g = 0 } }, 1)), "margin-unknown")
		eq(select(2, judge({ row{ g = 0 } }, 0)), "not-watched")
	end)
end)

describe("an unknown mob (SPEC-07 §1.5)", function()
	it("is UNKNOWN with the reason the tracker gives, or with the reason of its rows", function()
		local e = entry()
		R().Evaluate(e, { row{ p = 50 } }, 1, now(), "no-token", 1, 1)
		eq(e.state, "UNKNOWN")
		eq(e.reason, "no-token")
		eq(e.mode, "none")
		local state, reason = judge({ row{ mode = "none", reason = "secret" }, tank{ mode = "none", reason = "secret" } }, 1)
		eq(state, "UNKNOWN")
		eq(reason, "secret")
		eq(select(2, judge({}, 1)), "pending", "no row read yet")
		eq(select(2, judge({ row{ p = 50, mobKey = "mob:other" } }, 1)), "pending", "rows read on another mob do not count")
	end)

	it("does not use a row older than max(2 * interval, 1 s)", function()
		local old = now() - 1.5
		eq(select(2, judge({ row{ p = 95, at = old }, tank{ p = 100, tank = true, g = 3 } }, 1)), nil, "the old 95 % is gone")
		eq(judge({ row{ p = 95, at = now() - 0.9 }, tank{ p = 100, tank = true, g = 3 } }, 1), "DANGER")
	end)
end)

describe("hysteresis and dwell (MON-10, MON-12)", function()
	it("rise at once, fall only after the dwell and below the hysteresis", function()
		local e = entry()
		local holder = tank{ p = 100, tank = true, g = 3 }
		judge({ holder, row{ p = 40 } }, 1, e)
		eq(e.state, "SAFE")
		judge({ holder, row{ p = 92 } }, 1, e)
		eq(e.state, "DANGER", "a rise is immediate")
		Mock.Advance(0.3)
		holder.observedAt = now()
		judge({ holder, row{ p = 70 } }, 1, e)
		eq(e.state, "DANGER", "a fall waits for the dwell")
		Mock.Advance(1)
		holder.observedAt = now()
		judge({ holder, row{ p = 89 } }, 1, e)
		eq(e.state, "DANGER", "89 >= 91 - 3: still DANGER")
		judge({ holder, row{ p = 87 } }, 1, e)
		eq(e.state, "WARNING")
		eq(e.reason, "near")
		Mock.Advance(1.1)
		holder.observedAt = now()
		judge({ holder, row{ p = 80 } }, 1, e)
		eq(e.state, "WARNING", "80 >= 82 - 3")
		judge({ holder, row{ p = 78 } }, 1, e)
		eq(e.state, "SAFE")
	end)

	it("UNKNOWN is a fall: it waits for the dwell too; leaving it is a rise", function()
		local e = entry()
		judge({ tank{ p = 100, tank = true, g = 3 }, row{ p = 85 } }, 1, e)
		eq(e.state, "WARNING")
		R().Evaluate(e, {}, 0, now(), "stale", 1, 1)
		eq(e.state, "WARNING")
		Mock.Advance(1.05)
		R().Evaluate(e, {}, 0, now(), "stale", 1, 1)
		eq(e.state, "UNKNOWN")
		eq(e.reason, "stale")
		judge({ tank{ p = 100, tank = true, g = 3 }, row{ p = 10 } }, 1, e)
		eq(e.state, "SAFE", "out of UNKNOWN at once")
	end)
end)

describe("MOB_STATE_CHANGED (SPEC-07 §1.8)", function()
	it("is emitted for the shown state only, entering and leaving, never for the monitored mob", function()
		local seen = watch()
		local e = entry()
		local holder = tank{ p = 100, tank = true, g = 3 }
		judge({ holder, row{ p = 40 } }, 1, e)
		judge({ holder, row{ p = 45 } }, 1, e)
		judge({ holder, row{ p = 95 } }, 1, e)
		judge({ holder, row{ p = 60 } }, 1, e)   -- held by the dwell: nothing
		R().Leave(e)
		deepEq(seen, { "mob:test nil>SAFE nil", "mob:test SAFE>DANGER close", "mob:test DANGER>nil nil" })
		isNil(e.state)
		local mon = entry{ monitored = true }
		judge({ holder, row{ p = 95 } }, 1, mon)
		R().Leave(mon)
		eq(#seen, 3, "the monitored mob has the monitor's events")
		eq(R().changes, 3)
	end)
end)

describe("the player's own state on a mob (selfState, SPEC-07 §2.5)", function()
	it("follows the rules of a non tank", function()
		local holder = tank{ p = 100, tank = true, g = 3 }
		local _, _, e = judge({ holder, row{ token = "player", p = 93 } }, 1)
		eq(e.selfState, "DANGER")
		_, _, e = judge({ holder, row{ token = "player", p = 84 } }, 1)
		eq(e.selfState, "WARNING")
		_, _, e = judge({ row{ token = "player", p = 100, tank = true, g = 3 } }, 1)
		eq(e.selfState, "DANGER", "holding it")
		_, _, e = judge({ tank{ g = 3 }, row{ token = "player", g = 1 } }, 1)
		eq(e.selfState, "WARNING")
		_, _, e = judge({ holder }, 1)
		isNil(e.selfState, "not on its list")
		_, _, e = judge({ holder, row{ token = "player", mode = "none", reason = "secret" } }, 1)
		eq(e.selfState, "UNKNOWN")
	end)
end)

describe("the order of the Dungeon Focus (SPEC-07 §2.1, Q27)", function()
	it("REASON_ORDER is aggro, close, no-tank, near", function()
		deepEq(R().REASON_ORDER, { "aggro", "close", "no-tank", "near" })
		eq(R().ReasonRank("aggro"), 1)
		eq(R().ReasonRank("near"), 4)
		eq(R().ReasonRank("secret"), 5)
	end)

	it("state, reason, the smaller margin or the higher situation, the player's state, then discovery", function()
		local function e(name, n, state, reason, margin, topSituation, selfState)
			return { name = name, n = n, state = state, reason = reason, margin = margin, topSituation = topSituation,
				selfState = selfState }
		end
		local list = {
			e("unknown", 1, "UNKNOWN", "secret"),
			e("safe", 2, "SAFE", nil, 60),
			e("near", 3, "WARNING", "near", 15),
			e("noTank", 4, "WARNING", "no-tank", 50),
			e("close8", 5, "DANGER", "close", 8),
			e("close5", 6, "DANGER", "close", 5),
			e("aggro", 7, "DANGER", "aggro", 40),
			e("stateClose", 8, "DANGER", "close", nil, 2),
			e("safeSelfWarn", 9, "SAFE", nil, 60, nil, "WARNING"),
			e("safeLater", 10, "SAFE", nil, 60),
		}
		R().Order(list, #list)
		local names = {}
		for i, item in ipairs(list) do names[i] = item.name end
		deepEq(names, { "aggro", "close5", "close8", "stateClose", "noTank", "near", "safeSelfWarn", "safe", "safeLater",
			"unknown" })
	end)

	it("never looks at a name", function()
		local a = { n = 2, state = "SAFE", name = "A" }
		local b = { n = 1, state = "SAFE", name = "Z" }
		truthy(R().Before(b, a))
		falsy(R().Before(a, b))
	end)
end)

-- Time-to-pull per mob (SPEC-07 §8.3-§8.8, M11.2): MobRisk.Pull on rings written by hand, as Data/MobTracker.lua fills
-- them; the rows of the read at `now`.
local function C() return Mock.ns.ThreatCalc end
local W, AHEAD = 82, 20

-- A ring of `unit` (its row) on `holderKey`: p(t) and d(t) at every 0.5 s from `from` to now.
local function ring(rowOf, holderKey, from, pfn, dfn, step)
	local r = C().NewMobRing()
	C().ResetMobRing(r, rowOf.unitKey)
	r.row = rowOf
	local t0 = now()
	step = step or 0.5
	local t = t0 - from
	while t <= t0 + 1e-9 do
		C().PushMob(r, t, pfn(t - t0), dfn and dfn(t - t0) or nil, step)
		t = t + step
	end
	r.holderKey = holderKey
	return r
end

-- A mob held by the tank, with a mage rising: the entry evaluated on its rows, then Pull. `p` the mage's last %, the
-- ring from `p(x)` with x the seconds before now (x <= 0).
local function pullOf(t)
	local holder = t.mode == "state" and tank{ tank = true, g = 3, reason = t.reason } or tank{ p = 100, tank = true, g = 3 }
	holder.rawThreat = 10000
	local mage = row{ token = "party3", key = "unit:mage", p = t.p and t.p(0) or nil, g = t.g, mode = t.mode,
		reason = t.reason }
	mage.rawThreat = t.raw
	local rows = { holder, mage }
	local e = entry()
	R().Evaluate(e, rows, #rows, now(), t.unknown, t.designated or 1, 1)
	e.observedAt = now()
	local rings = { ring(mage, t.holderKey or holder.unitKey, t.span or 4, t.p or function() return 0 end, t.d) }
	if t.empty then C().ResetMobRing(rings[1], false) end
	R().Pull(e, rings, #rings, now(), now(), W, AHEAD)
	return e
end

describe("the time to pull of a mob (SPEC-07 §8.3)", function()
	it("a straight rise: the seconds to 100 %, rounded up, predicted with its confidence", function()
		local e = pullOf{ p = function(x) return 70 + 6 * x end }
		eq(e.pullIn, 5, "(100 - 70) / 6 = 5")
		isNil(e.pullReason)
		near(e.pullTrend, 6, 1e-9)
		eq(e.pullConfidence, "high")
		eq(e.pullSamples, 9)
		near(e.pullSpan, 4, 1e-9)
		eq(e.pullUnit.unitKey, "unit:mage")
		eq(e.pullAt, now())
		truthy(e.hot)
		e = pullOf{ p = function(x) return 76 + 7 * x end }
		eq(e.pullIn, 4, "24 / 7 = 3.4: about 4 s")
	end)

	it("never with fewer than 5 readings over 2 s: insufficient, and only medium or high confidence", function()
		local e = pullOf{ p = function(x) return 70 + 6 * x end, span = 1.5 }
		isNil(e.pullIn)
		eq(e.pullReason, "insufficient")
		truthy(e.hot, "the rough trend already makes it hot")
		local noisy = { 0, 9, -8, 7, -9, 8, -7, 9, 0 }
		local i = 0
		e = pullOf{ p = function(x) i = i + 1 return 80 + 1.5 * x + (noisy[i] or 0) end }
		isNil(e.pullIn)
		eq(e.pullReason, "low-confidence")
	end)

	it("flat, falling, beyond 10 s, already at 100 %", function()
		eq(pullOf{ p = function() return 60 end }.pullReason, "not-rising")
		eq(pullOf{ p = function(x) return 60 - 3 * x end }.pullReason, "not-rising")
		local e = pullOf{ p = function(x) return 40 + 3 * x end }
		eq(e.pullReason, "beyond")
		truthy(e.hot, "60 / 3 = 20 s: within HOT_AHEAD, hot")
		e = pullOf{ p = function(x) return 30 + 3 * x end }
		falsy(e.hot, "70 / 3 = 23 s: not hot")
		eq(pullOf{ p = function(x) return 100 end }.pullReason, "has-aggro")
	end)

	it("a mob state only, UNKNOWN, stale or without a holder never has a time", function()
		local e = pullOf{ g = 1, mode = "state", p = nil }
		isNil(e.pullIn)
		eq(e.pullReason, "state-only")
		eq(e.netReason, "state-only")
		e = pullOf{ g = 1, mode = "state", reason = "secret", p = nil }
		eq(e.netReason, "secret", "the values were secret")
		e = pullOf{ p = function(x) return 70 + 6 * x end, unknown = "stale" }
		isNil(e.pullIn)
		eq(e.pullReason, "stale")
		falsy(e.hot)
		e = pullOf{ p = function(x) return 70 + 6 * x end, unknown = "secret" }
		eq(e.pullReason, "secret")
		-- no watched unit holds it
		local mage = row{ token = "party3", key = "unit:mage", p = 90 }
		local x = entry()
		R().Evaluate(x, { mage }, 1, now(), nil, 0, 1)
		x.observedAt = now()
		R().Pull(x, { ring(mage, "unit:party1", 4, function(s) return 70 + 6 * s end) }, 1, now(), now(), W, AHEAD)
		isNil(x.pullIn)
		eq(x.pullReason, "no-holder")
		eq(x.netReason, "no-holder")
	end)

	it("alone: no unit to follow; a ring on another holder or from an older read does not count", function()
		eq(pullOf{ p = function(x) return 70 + 6 * x end, empty = true }.pullReason, "alone")
		local e = pullOf{ p = function(x) return 70 + 6 * x end, holderKey = "unit:other" }
		eq(e.pullReason, "insufficient")
	end)

	it("the shortest of the followed units, with its unit", function()
		local holder = tank{ p = 100, tank = true, g = 3 }
		local a = row{ token = "party2", key = "unit:a", p = 70 }
		local b = row{ token = "party3", key = "unit:b", p = 88 }
		local e = entry()
		R().Evaluate(e, { holder, a, b }, 3, now(), nil, 1, 1)
		e.observedAt = now()
		local rings = { ring(a, holder.unitKey, 4, function(x) return 70 + 6 * x end),
			ring(b, holder.unitKey, 4, function(x) return 88 + 4 * x end) }
		R().Pull(e, rings, 2, now(), now(), W, AHEAD)
		eq(e.pullIn, 3, "12 / 4 = 3 before 30 / 6 = 5")
		eq(e.pullUnit.unitKey, "unit:b")
		near(e.hotAhead, 3, 1e-9)
		eq(e.hotP, 88)
	end)
end)

describe("the net threat per second of a mob (SPEC-07 §8.6)", function()
	it("comes from the readable raw threat only, with its confidence even low", function()
		local e = pullOf{ p = function(x) return 70 + 6 * x end, raw = 9000, d = function(x) return -1000 + 1240 * x end }
		near(e.netTps, 1240, 1e-6)
		eq(e.netConfidence, "high")
		eq(e.netSamples, 9)
		isNil(e.netReason)
		local wob = { 300, -400, 500, -300, 200, -500, 400, -200, 0 }
		local i = 0
		e = pullOf{ p = function(x) return 70 + 6 * x end, raw = 9000,
			d = function(x) i = i + 1 return -1000 + 60 * x + wob[i] end }
		notNil(e.netTps)
		eq(e.netConfidence, "low", "shown, attenuated")
	end)

	it("missing without raw threat, insufficient with too few samples", function()
		local e = pullOf{ p = function(x) return 70 + 6 * x end }
		isNil(e.netTps)
		eq(e.netReason, "missing")
		eq(e.pullIn, 5, "the time does not need it")
		e = pullOf{ p = function(x) return 70 + 6 * x end, raw = 9000, d = function(x) return 100 * x end, span = 1 }
		eq(e.netReason, "insufficient")
	end)

	it("follows NET_SCALE, the one place of probe P2", function()
		eq(R().NET_SCALE, 1)
		R().NET_SCALE = 100
		local e = pullOf{ p = function(x) return 70 + 6 * x end, raw = 9000, d = function(x) return 124000 * x end }
		near(e.netTps, 1240, 1e-6)
		R().NET_SCALE = 1
	end)
end)

describe("the order with the timetopull switch (SPEC-07 §8.8)", function()
	before_boot(function(M) M.features = { monitor = true, multitarget = true, recording = false, timetopull = true } end)

	it("compares the margin in whole points, then a mob with a time first, the shortest", function()
		local function e(name, n, margin, pullIn)
			return { name = name, n = n, state = "WARNING", reason = "near", margin = margin, pullIn = pullIn }
		end
		local list = { e("m13none", 1, 13.2), e("m13t6", 2, 12.8, 6), e("m13t3", 3, 13.4, 3), e("m10", 4, 10.4) }
		R().Order(list, #list)
		local names = {}
		for i, item in ipairs(list) do names[i] = item.name end
		deepEq(names, { "m10", "m13t3", "m13t6", "m13none" })
	end)
end)

describe("the order without the switch (TP-07)", function()
	it("compares the exact margin and never looks at a time", function()
		local a = { n = 1, state = "WARNING", reason = "near", margin = 13.4, pullIn = 2 }
		local b = { n = 2, state = "WARNING", reason = "near", margin = 12.8 }
		truthy(R().Before(b, a))
		eq(Mock.ns.Features.On("timetopull"), false)
	end)
end)
