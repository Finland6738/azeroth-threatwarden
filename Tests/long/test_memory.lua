-- The memory of the addon and the size of what it saves (run_tests.py --long, SPEC-08 §8, SPEC-01 §5.1, Q8, M8.6): the
-- Lua state after loading, with 25 recordings of a raid stored, after a /reload with them, and with every window built;
-- the estimate of the SavedVariables with a full history and the profiles. Every switch of M8 is on. The libraries are
-- counted with the addon, the mock client is not (it is there before). Offline numbers on the mock client, whose frames
-- are Lua tables much larger than the game's: they compare versions; what the addon takes in the game is
-- UpdateAddOnMemoryUsage's to say (`/atw debug`, P10). That the memory does not grow with the time is the business of
-- the other long tests (a raid, the recorder, the replay, the export, the comparison, the Dungeon Focus).

-- The budgets are about 1.3 times what M8.6 measured (KB): 3 307 / 1 216 / 4 483 / 17 233.
local BUDGET = {
	loaded = 4300,        -- the libraries and the addon after the login, nothing recorded
	recordings = 1600,    -- 25 recordings, about 1.7 MB of saved strings and tables
	reload = 5900,        -- loaded with the 25 recordings saved
	windows = 22500,      -- every window built, a report and a replay open, on top: mostly the mock's frames
}
local SAVED_REST_KB = 32  -- what the account data weighs besides the recordings (settings, three profiles)

before_boot(function(M)
	M.features = { monitor = true, alerts = true, coach = true, recording = true, reports = true, timeline = true,
		replay = true, analytics = true, export = true, multitarget = true, profiles = true, heatmap = true,
		accessibility = true }
	M.world.measureMemory = true
end)

local UNITS, TICKS = 40, 200     -- a fight of 100 s of a raid: 8 000 rows

local function fight(k)
	local S = Mock.ns.Session
	local s = S.New{ id = "memory-" .. k, started = 100000 + k, group = "raid", zone = "Molten Core",
		rec = { hz = 2, warning = 80, danger = 95, mode = "values" } }
	for u = 1, UNITS do
		S.AddUnit(s, { name = "Raider" .. u, token = "raid" .. u, me = u == 1 or nil,
			role = u <= 2 and "TANK" or "DAMAGER", class = "ROGUE" }, 0)
	end
	S.AddMob(s, { name = "Boss", class = "worldboss", npc = 9001 }, 0)
	S.AddEvent(s, 0, "C", 0, 0, 0, "1")
	S.AddEvent(s, 0, "T", 1)
	for tick = 1, TICKS do
		local t = tick * 5
		for u = 1, UNITS do
			local p = u == 2 and 1000 or ((tick * 7 + u * 13 + k) % 1100)
			S.AddRow(s, t, 1, u, p, p >= 1000 and "3" or "0")
		end
		if tick % 4 == 0 then S.AddEvent(s, t, "S", 1, 3 + tick % 30, 0, "W", "S") end
	end
	for u = 1, UNITS do s.q.v[u] = TICKS end
	S.AddEvent(s, TICKS * 5 + 5, "c")
	S.Join(s)
	s.state, s.ended, s.dur, s.fight = "complete", "combat", TICKS * 5 + 5, TICKS * 5 + 5
	return s
end

local function settle()
	for _ = 1, 2000 do
		Mock.Advance(0.02, 0.02)
		if Mock.ns.Scheduler.Waiting() == 0 then return end
	end
	fail("the work never ends")
end

describe("the memory of the addon (SPEC-08 §8)", function()
	it("loads small, grows with the recordings by their size and stays inside its budgets", function()
		local loaded = Mock.memory.loaded - Mock.memory.before
		truthy(loaded > 0)

		local start = T.memoryKB()
		for k = 1, 25 do
			local s = fight(k)
			truthy(Mock.ns.Storage.Add(s))
			truthy(Mock.ns.Storage.Closed(s, true))
			settle()
		end
		Mock.ClearOutput()
		local recordings = T.memoryKB() - start
		local usage = Mock.ns.Storage.Usage()
		truthy(usage.count >= 22, "sessions kept: " .. usage.count)
		truthy(usage.bytes <= usage.maxKB * 1024, "the recordings stay under maxKB")

		-- what the client would save: the recordings under their limit, the rest small beside them
		local account = Mock.ns.Config.EstimateSize(AzerothThreatwardenDB)
		local sessions = Mock.ns.Config.EstimateSize(AzerothThreatwardenDB.sessions)
		local rest = account - sessions
		local char = Mock.ns.Config.EstimateSize(AzerothThreatwardenCharDB)
		truthy(AzerothThreatwardenDB.profiles and AzerothThreatwardenDB.profiles.tank, "the profiles are saved")
		T.log(("saved: %d recordings, %.0f KB estimated of %d; the account data %.0f KB, %.1f KB besides them; the "
			.. "character's %.1f KB"):format(usage.count, usage.bytes / 1024, usage.maxKB, account / 1024, rest / 1024,
			char / 1024))
		truthy(rest <= SAVED_REST_KB * 1024, ("besides the recordings %.1f KB"):format(rest / 1024))
		truthy(account <= usage.maxKB * 1024, ("the account data is %.0f KB"):format(account / 1024))

		-- the same recordings read back at a /reload
		Mock.Reload()
		settle()
		local reload = Mock.memory.loaded - Mock.memory.before
		eq(Mock.ns.Storage.Usage().count, usage.count)

		-- every window built, a report and a replay open
		local before = T.memoryKB()
		local ns = Mock.ns
		ns.Window:Open()
		for _, tab in ipairs({ "monitor", "reports", "settings" }) do truthy(ns.Window:SelectTab(tab)) end
		truthy(ns.Window:SelectTab("reports"))
		settle()
		local view = ns.Window:Frame().pages.reports.view
		local id = ns.Storage.Latest()
		view:Select(id)
		settle()
		view:SetPage("analytics")
		ns.ReplayWindow.Open(id)
		settle()
		ns.ExportBox.Open("fight", id)
		settle()
		eq(ns.ReplayWindow.mode, "ready")
		Mock.ClearOutput()
		local windows = T.memoryKB() - before

		T.log(("memory (KB): %.0f after loading, %.0f more with 25 recordings, %.0f after a /reload with them, %.0f "
			.. "more with every window, a report and a replay"):format(loaded, recordings, reload, windows))
		truthy(loaded <= BUDGET.loaded, ("%.0f KB after loading"):format(loaded))
		truthy(recordings <= BUDGET.recordings, ("%.0f KB with the recordings"):format(recordings))
		truthy(reload <= BUDGET.reload, ("%.0f KB after the reload"):format(reload))
		truthy(windows <= BUDGET.windows, ("%.0f KB with the windows"):format(windows))
		eq(#Mock.errors, 0)
		eq(ns.Bus.errorCount, 0)
	end)
end)
