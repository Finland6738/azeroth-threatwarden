-- The memory of the addon and the size of what it saves (run_tests.py --long, SPEC-08 §8, SPEC-01 §5.1, Q8, M8.6): the
-- Lua state after loading, with 25 recordings of a raid stored, after a /reload with them, and with every window built;
-- the estimate of the SavedVariables with a full history and the profiles. Every switch of M8 is on, and `timetopull` (M11.4): the rings
-- of the time to pull are made at the warm-up, weigh about 25 KB (SPEC-07 §8.2) and a long pull adds none. The libraries are
-- counted with the addon, the mock client is not (it is there before). Offline numbers on the mock client, whose frames
-- are Lua tables much larger than the game's: they compare versions; what the addon takes in the game is
-- UpdateAddOnMemoryUsage's to say (`/atw debug`, P10). That the memory does not grow with the time is the business of
-- the other long tests (a raid, the recorder, the replay, the export, the comparison, the Dungeon Focus).

-- The budgets are about 1.3 times what was measured (KB, loaded / recordings / reload / windows), as SPEC-08 §8 says:
--   M8.6 (2026-11-29): 3 307 / 1 216 / 4 483 / 17 233, budgets 4 300 / 1 600 / 5 900 / 22 500.
--   2026-12-04, after M15.5: 4 129 / 1 216 / 5 304 / 18 912, budgets 5 400 / 1 600 / 6 900 / 24 600.
-- Since 2026-12-04 T.memoryKB leaves out the buckets of Lua's string table (Tests/lib/harness.lua): they jump by 32 to
-- 256 KB with every other string of the state, so the old measure gave 4 321 KB after loading where run_tests.py finds
-- the API dump (its 1 700 event names) and 4 193 in CI, which has none, for the same addon. Measured the new way the
-- loaded state grew with the milestones, not by a leak: 3 245 at M8.6, 3 461 at v0.9.0, 3 551 at v0.10.0, 3 716 at
-- v0.11.0, 3 785 at v0.12.0, 4 031 at v0.14.0, 4 129 after M15.5 (the Plateswarden module, loaded here, about 240).
-- Mostly code; the two biggest tables are meant: Session's 3 844 codes of two characters (M4.6, so that packing a
-- recording makes no garbage; since 2026-12-20 made by the first pack, so counted with the recordings) and both language tables (Core/Locale.lua, about 150 KB for Italian).
-- 2026-12-09 (SPEC-08 LOC-11, SPEC-09 Q124, the owner's decision): only English and the active language are built,
-- every locale file loaded as in the game: 4 371 / 1 216 / 5 546 / 19 013 where six built languages gave 5 117 after
-- loading; the budgets unchanged, and the loaded state no longer grows with the number of languages.
-- 2026-12-20: 5 270 / 1 374 / 6 443 / 21 901 with Data/LastFight.lua and the codes of Session made when first needed
-- (5 394 / 1 216 / 6 569 / 21 900 before); the budgets unchanged.
local BUDGET = {
	loaded = 5400,        -- the libraries and the addon after the login, nothing recorded
	recordings = 1600,    -- 25 recordings, about 1.7 MB of saved strings and tables
	reload = 6900,        -- loaded with the 25 recordings saved
	windows = 24600,      -- every window built, a report and a replay open, on top: mostly the mock's frames
}
-- M25.2: since/probe of the API table are comments, not fields: 5 261 KB after loading before, at most 5 245 now, so that
-- the popup of M25 fits under the budget above. It only goes down. M25.3: the popup's part in the core weighs about 27 KB, and
-- the catalogue of Core/Compat.lua gave nearly all of them back: 5 241 KB. M25.6: the keys, the row of the Features page, the
-- button of Info and View.ShowCard weigh about 6 KB, and the rules of Core/Config.lua, which were one table each, are two shared
-- tables (about 18 KB): 5 206 KB in the whole long suite. After v0.24.0 the group label place, the plate scale and the level
-- colours added about 29 KB (5 235 KB), and Vigilwarden's proximity, which made its 40 rows (58 KB) at the login with the setting
-- off too, makes each the first time its plate counts.
-- v1.0.0 (2026-12-22): `preaggro` and `coachflee` on here too, as they ship (listeners at the login, nothing read with the option
-- off or without the humanoid number): 5 196 KB after loading; the budget unchanged.
-- v1.1.0 (2026-12-26): 5 210 KB with M18.8 and M18.9; the rows of Data/FeatureToggles.lua share one empty list: 5 206 KB.
-- M26.9 (2026-12-28): with Jobs of azeroth-lib and without our own loops 5 206 KB, 5 208 with no API dump: the limit
-- went from 5 210 to that.
-- M18.11 to M18.13 (the Reports window, its table, *By place*): 5 205 KB, 5 207 with no API dump: the limit went down to that.
-- M18.15 (the legend): its page is in a folder loaded on demand, but its door in the core (UI/LegendPage.lua, the command and
-- the texts of its name) weighs about 10 KB at the login: 5 216 KB with no API dump, and the limit went up to 5 218.
-- M18.16 (name and surname): 5 210 KB; the names weigh about 3 KB, and the entries of Compat.APIS, by position, gave back 7.
-- azeroth-lib v0.7.1 (2027-01-01): its Jobs weighs 11 KB more than in v0.5.0: 5 221 KB, 5 222 with no API dump. The owner
-- chose to raise the limit to 5 225.
-- M27.2 (ADR 0043): the reports, the replay and the charts are in a folder loaded when one is opened: 4 312 KB, and the limit
-- went down to 4 315. M27.3 (the build and the words of the report, the drops of a report, in
-- that folder too): 4 279 KB, 4 281 with no API dump, limit 4 282. M27.4 (the texts only
-- the reports say): 4 230 KB, limit 4 233; 77 to 84 less in the languages measured besides English. It does not go up again without the owner. What they weigh is counted with "every window" below.
--- M28.3 (2027-01-02): the mock client is azeroth-kit's, with no change of the addon: 4 213 KB, 4 215 with no API dump
--- (what the mock makes while the addon loads is counted, and weighs less than before), and the limit went down to 4 216.
local LOADED_LIMIT = 4216
local SAVED_REST_KB = 32  -- what the account data weighs besides the recordings (settings, three profiles)
local RINGS_KB = 32       -- the rings of the time to pull, full: 25 KB measured by M11.4 (SPEC-07 §8.2)
local GROWTH_KB = 16      -- how much the Lua state may grow over a long pull of twelve mobs after its warm-up
-- The warm-up and the time measured (s): the tables of the mock client grow for some twenty minutes of such a pull
-- (the same with the switch off), then stay.
local WARM, MEASURED = 1200, 600

before_boot(function(M)
	M.features = { monitor = true, alerts = true, coach = true, recording = true, reports = true, timeline = true,
		replay = true, analytics = true, export = true, multitarget = true, profiles = true, heatmap = true,
		accessibility = true, timetopull = true,
		preaggro = true, coachflee = true,   -- on since v1.0.0: a few listeners at the login, nothing read with the option off
		featuretoggles = true }      -- the Features page is built with the windows (M23.3)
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
		if Mock.ns.Work.Jobs():Count() == 0 then return end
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
		notNil(ns.ReportsWindow.Open())
		ns.SettingsWindow.Open("settings")
		ns.SettingsWindow.Open("features")
		settle()
		local view = ns.ReportsWindow.View()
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
		truthy(loaded <= LOADED_LIMIT, ("%.0f KB after loading, the limit is %d"):format(loaded, LOADED_LIMIT))
		truthy(recordings <= BUDGET.recordings, ("%.0f KB with the recordings"):format(recordings))
		truthy(reload <= BUDGET.reload, ("%.0f KB after the reload"):format(reload))
		truthy(windows <= BUDGET.windows, ("%.0f KB with the windows"):format(windows))
		eq(#Mock.errors, 0)
		eq(ns.Bus.errorCount, 0)
	end)
end)

-- A raid of 20 on twelve mobs: the tanks swap the mobs, a damage dealer of each comes close, mobs lose their nameplate
-- for longer than FORGET and come back. Played second by second on the mock client, with no list of the harness growing
-- with it.
local MOBS, MEMBERS = 12, 19

local function pullOf()
	local members = { { key = "r1", class = "WARRIOR", role = "TANK" }, { key = "r2", class = "DRUID", role = "TANK" } }
	for i = 3, MEMBERS do members[i] = { key = "r" .. i, class = "ROGUE", role = "DAMAGER" } end
	local mobs = {}
	for m = 1, MOBS do mobs[m] = { key = "m" .. m, tokens = { "nameplate" .. m } } end
	local pull = Fight.new{ raid = true, party = members, mobs = mobs }
	pull:start()
	for m = 1, MOBS do
		pull:threat("m" .. m, "r1", 100000):threat("m" .. m, "r2", 90000)
		for u = 3, MEMBERS do pull:threat("m" .. m, "r" .. u, 20000 + 100 * u) end
	end
	pull:target("player", "m1")
	return pull
end

local function play(pull, from, to)
	for second = from, to do
		for m = 1, MOBS do
			local riser = "r" .. (3 + (m + math.floor(second / 20)) % (MEMBERS - 2))
			pull:threat("m" .. m, riser, 60000 + (second % 20) * 2500)
			if second % 37 == m then pull:aggro("m" .. m, second % 74 < 37 and "r1" or "r2") end
		end
		if second % 45 == 0 then pull:token("nameplate" .. (second / 45 % MOBS + 1), nil) end
		if second % 45 == 15 then
			local m = math.floor(second / 45) % MOBS + 1
			pull:token("nameplate" .. m, "m" .. m):event("NAME_PLATE_UNIT_ADDED", "nameplate" .. m)
		end
		Mock.Advance(1, 0.1)
	end
end

describe("the memory of the time to pull (M11.4, SPEC-07 §8.2, §8.10)", function()
	it("is the rings made at the warm-up, within their budget, and a long pull of twelve mobs adds nothing", function()
		local ns = Mock.ns
		local MT, Calc = ns.MobTracker, ns.ThreatCalc
		truthy(MT.TimeToPullOn())

		-- what the rings weigh once full: the twelve places and the monitored mob
		local count = MT.FOLLOW * 13
		local keep = {}
		for i = 1, count do keep[i] = false end
		local before = T.memoryKB()
		for i = 1, count do
			local ring = Calc.NewMobRing()
			for k = 1, 40 do Calc.PushMob(ring, k * 0.5, 50, 10, 0.5) end
			keep[i] = ring
		end
		local weight = T.memoryKB() - before
		eq(keep[count].count, Calc.MOB.size)
		truthy(weight <= RINGS_KB, ("%d full rings weigh %.1f KB"):format(count, weight))

		truthy(ns.Config:Set("account.settings.mobs.max", MOBS))
		truthy(ns.Config:Set("account.settings.monitor.show", "manual"))
		ns.Window:Open()
		local pull = pullOf()
		play(pull, 1, 5)
		truthy(ns.FocusList.SetOpen(true))
		play(pull, 6, WARM)
		local rings, made = {}, 0
		local function note()
			local new = 0
			local function each(list)
				for k = 1, #list do
					if not rings[list[k]] then
						rings[list[k]] = true
						made, new = made + 1, new + 1
					end
				end
			end
			for _, slot in ipairs(MT.Slots()) do each(slot.rings) end
			each(MT.MonitorRings())
			return new
		end
		note()
		truthy(made >= MT.FOLLOW * MOBS and made <= count, "rings at the warm-up: " .. made)
		local times = 0
		ns.Bus.On("MOBS_UPDATED", function()
			local list, n = MT.List()
			for i = 1, n do if list[i].pullIn then times = times + 1 end end
		end)
		Mock.ClearOutput()
		local warm = T.memoryKB()
		play(pull, WARM + 1, WARM + MEASURED)
		eq(note(), 0, "no ring made after the warm-up")
		Mock.ClearOutput()
		local grown = T.memoryKB() - warm
		truthy(times > 0, "times were shown: " .. times)
		T.log(("time to pull: %d full rings weigh %.1f KB; %d made in the pull, none after the warm-up; the memory grew "
			.. "by %.1f KB over %d s after it; %d times"):format(count, weight, made, grown, MEASURED, times))
		truthy(grown <= GROWTH_KB, ("the memory grew by %.1f KB"):format(grown))
		eq(#Mock.errors, 0)
		eq(ns.Bus.errorCount, 0)
	end)
end)
