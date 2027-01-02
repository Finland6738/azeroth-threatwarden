-- A dungeon as the owner's client answers it (2026-12-20): the GUIDs of the mobs secret, most threat reads secret (the
-- party's), the player's own readable or secret too, and a client ticker that is not a Lua table (Libs/AzerothKit/Mock/timers.lua).
-- What an unreadable read shows is an UNKNOWN with its reason, never an empty plate, and the fight is recorded with it
-- (ADR 0003, SPEC-10 §15.3, SPEC-05 §1.3). Nothing secret is used: the mock raises an error if it is.

before_boot(function(M)
	M.features = { monitor = true, plates = true, platethreat = true, multitarget = true, recording = true, reports = true }
end)

local function mine(unit) return unit == "player" or unit == "tank" or unit:find("^party") ~= nil or unit:find("^dps") ~= nil end

local function dungeon(ownReadable)
	Mock.instance.Set{ type = "party", difficultyID = 1 }
	local function secret(unit) return not (ownReadable and unit == "player") end
	Mock.secrets.Set{ identity = function(unit) return not mine(unit) end, values = secret, state = secret }
	local pull = Fight.new{
		player = { class = "PRIEST", role = "HEALER" },
		party = { { key = "tank", role = "TANK" }, { key = "dps1" }, { key = "dps2" }, { key = "dps3" } },
		mobs = { { key = "boss" }, { key = "add1" }, { key = "add2" } },
	}
	pull:target("tank", "boss"):target("player", "tank")
	for i, mob in ipairs(pull.mobs) do Mock.plates.Show("nameplate" .. i, mob) end
	Mock.combat.Enter("tank", "dps1", "dps2", "dps3")
	for _, mob in ipairs(pull.mobs) do
		Mock.units.Get(mob).combat = true   -- no UNIT_FLAGS
		pull:threat(mob, "tank", 1000):threat(mob, "player", 300):threat(mob, "dps1", 400)
	end
	Mock.Advance(6)
	return pull
end

local function plate(i)
	local f = Mock.ns.PlateFrames.ForUnit("nameplate" .. i)
	local t = f and f.threat
	if not (t and t.shown and t.badge:IsShown()) then return nil end
	return t.badge:GetState(), t
end

local function kept()
	local list = Mock.ns.Config:Get("account.sessions")
	return #list, list[1]
end

describe("a dungeon with secret GUIDs and most reads secret", function()
	it("shows the player's own threat on every plate while it is readable, and keeps the recording", function()
		local pull = dungeon(true)
		local stats = Mock.ns.Compat.Threat.stats
		truthy(stats.secret > 3 * stats.values / 2, ("secret %d, values %d"):format(stats.secret, stats.values))
		for i = 1, 3 do
			local state, t = plate(i)
			eq(state, "safe", "plate " .. i)
			truthy(t.number.shown, "its percentage")
			falsy(t.why.shown)
		end
		eq(Mock.ns.PlateThreat.Of("nameplate1").keyed, "compare")
		eq(Mock.ns.PlateThreat.Of("nameplate2").keyed, "none")
		pull:stop()
		Mock.Advance(6)
		local n, s = kept()
		eq(n, 1)
		truthy(s.n >= 10, "rows of the player: " .. s.n)
		eq(Mock.ns.Recorder.stats.dropped, 0)
		eq(#Mock.errors, 0) eq(Mock.ns.Bus.errorCount, 0)
	end)

	it("shows UNKNOWN, `?` and the reason when the player's own is secret too, also between two reads", function()
		local pull = dungeon(false)
		for _ = 1, 24 do
			Mock.Advance(0.5)
			for i = 1, 3 do
				local state, t = plate(i)
				eq(state, "unknown", "plate " .. i)
				truthy(t.why.shown)
				eq(t.why.region:GetText(), "? " .. Mock.ns.L.PLATE_WHY_SECRET)
				falsy(t.number.shown, "never a number")
			end
		end
		pull:stop()
		Mock.Advance(6)
		eq((kept()), 1, "recorded, with the reason in the rows")
		eq(#Mock.errors, 0) eq(Mock.ns.Bus.errorCount, 0)
	end)
end)

describe("the client's ticker (Core/Compat.lua NewTicker)", function()
	local function C() return Mock.ns.Compat end

	it("works though what the client returns is no table, and stops when cancelled", function()
		eq(type(C_Timer.NewTicker(1, function() end, 1)), "userdata", "as the game (cbObject)")
		local n = 0
		local ticker = C().NewTicker(0.5, function() n = n + 1 end)
		eq(type(ticker), "table", "the addon's own handle")
		Mock.Advance(2)
		eq(n, 4)
		C().CancelTicker(ticker)
		C().CancelTicker(ticker)
		Mock.Advance(2)
		eq(n, 4)
	end)

	it("a tick started again or stopped leaves no callback of before running, also with a client that cannot cancel", function()
		local real = C_Timer.NewTicker
		local made = 0
		for _, cancels in ipairs({ true, false }) do
			C_Timer.NewTicker = function(...)
				made = made + 1
				local t = real(...)
				if cancels then return t end
				return newproxy()
			end
			local before, S = Mock.PendingTimers(), Mock.ns.Scheduler
			local old, new = 0, 0
			for _ = 1, 5 do truthy(S.Start("again", 2, function() old = old + 1 end)) end
			truthy(S.Start("again", 2, function() new = new + 1 end))
			if cancels then eq(Mock.PendingTimers(), before + 1, "one client ticker, no orphan") end
			Mock.Advance(2)
			eq(old, 0)
			eq(new, 4)
			truthy(S.Stop("again"))
			if cancels then eq(Mock.PendingTimers(), before) end
			Mock.Advance(2)
			eq(new, 4)
		end
		eq(made, 12)
		C_Timer.NewTicker = real
	end)

	it("/atw debug says which tick could not start", function()
		local S, real = Mock.ns.Scheduler, C_Timer.NewTicker
		eq(S.DebugLines()[1], "no tick running")
		C_Timer.NewTicker = function() error("no timers") end
		falsy(S.Start("threat", 5, function() end))
		falsy(S.Start("threat", 5, function() end))
		eq(S.DebugLines()[1], "COULD NOT START (the client gave no timer): threat 2")
		eq(S.DebugLines()[2], "no tick running")
		C_Timer.NewTicker = real
	end)

	it("a cancelled ticker does nothing even when the client's cannot be cancelled, or answers nothing", function()
		local real = C_Timer.NewTicker
		for _, answer in ipairs({ "nothing", "no Cancel" }) do
			C_Timer.NewTicker = function(...)
				real(...)
				if answer == "no Cancel" then return newproxy() end
			end
			local n = 0
			local ticker = C().NewTicker(0.5, function() n = n + 1 end)
			Mock.Advance(1)
			eq(n, 2, answer)
			C().CancelTicker(ticker)
			Mock.Advance(1)
			eq(n, 2, answer)
		end
		C_Timer.NewTicker = real
		eq(#Mock.errors, 0)
	end)
end)
