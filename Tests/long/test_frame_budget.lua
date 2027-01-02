-- The work of one frame outside the ticks (run_tests.py --long, SPEC-08 §8, SPEC-01 §5.1, ARC-07, M8.6): a click, a
-- report, a comparison, a replay or an export opened on recordings at the limits of one session, the close of such a
-- recording, a change of theme with the charts built, a burst of events of the game. No frame may cost more than FRAME
-- Lua VM instructions (T.instructions, the same on every machine, coroutines counted): what is heavier is cut over
-- frames. Every switch of M8 is on, and `aggrolost` of M10 (the model built with every report), with the raid frames
-- of the game for the overlay. *Reset settings* has a tighter limit of its own, RESET, for the frame of the click (M24.2,
-- SPEC-12 §3.2): it grows with every setting added. Offline numbers on the mock client, whose own functions cost instructions too and
-- nothing like the game's: they compare versions, and what a frame costs in the game is the probe's P10.

before_boot(function(M) M.reports = true end)   -- the folder of the reports is loaded (ADR 0043)

local FRAME = 1000000
-- The frame of *Reset settings* (M24.2): room left for the settings of M24 and M23. M28.3, the mock not counted:
-- 880 000; main 753 000 -> now 573 000.
local RESET = 700000
-- What the old mock client counted in the worst frame of an action, in thousands of instructions (M28.3). The count
-- leaves the mock out, so the limit of an action is FRAME less that: the room above the measured value that it had on
-- main (the worst frame there less the worst frame now, measured 2027-01-02). An action not listed: TOOK_ELSE.
local TOOK_ELSE = 25
local MOCK_TOOK = {
	["Settings, every shipped switch on"] = 578, ["the Settings window, first time"] = 509,
	["a profile with everything else, on"] = 363, ["the Reports window, first time"] = 356,
	["the setting heatmap.raidFrames"] = 340, ["a copy of a profile"] = 335, ["the load of 25 recordings"] = 283,
	["the Features page, first time"] = 281, ["the closed Aggro lost cards"] = 272,
	["all but the optional turned on"] = 230, ["Reset settings, Vigilwarden on"] = 223, ["a report closed"] = 223,
	["the first events of a fight"] = 207, ["reports off, a report open"] = 194,
	["Reset settings, Vigilwarden off"] = 183, ["the demo"] = 182, ["40 situation events, round 2"] = 174,
	["the window scaled"] = 166, ["40 situation events, round 3"] = 164, ["40 situation events, round 1"] = 158,
	["the next fight"] = 152, ["Settings again"] = 149, ["a report drawn again"] = 140, ["the demo stopped"] = 136,
	["the Info page"] = 123, ["a zoom"] = 122, ["the Settings page again"] = 121, ["the Analytics page"] = 109,
	["a pointer over the selection"] = 105, ["Reset settings"] = 104, ["40 nameplates removed"] = 103,
	["40 nameplates added"] = 102, ["a fight starts, both windows open"] = 100, ["40 changes of threat list"] = 98,
	["the next event"] = 96, ["a change of the group"] = 94, ["the setting theme"] = 91,
	["a palette change with the charts"] = 89, ["a theme change with the charts"] = 89, ["the end of the fight"] = 88,
	["a marks change with the charts"] = 86, ["the setting activeColour"] = 84, ["one recording deleted"] = 82,
	["the comparison drawn again"] = 81, ["the setting marks"] = 80, ["the window resized"] = 78,
	["a profile switched"] = 75, ["the setting effects"] = 72, ["the setting palette"] = 69, ["another profile"] = 66,
	["the same switch back"] = 58, ["a switch of the page"] = 57, ["the Reports window"] = 57,
	["40 targets changing"] = 54, ["a switch that others wait for"] = 53, ["the limit of sessions lowered"] = 42,
	["the report of /atw debug"] = 38, ["the replay closed"] = 35, ["the What's new button"] = 33,
	["Reset settings with the page built"] = 28, ["the export box"] = 26,
}
-- The recordings of every size: the report, the report of the estimates, the replay, the replay of the estimates and
-- the replay again, by the rows of the recording.
local MOCK_TOOK_BY_ROWS = {
	[200] = { 208, 194, 230, 158, 133 },
	[360] = { 215, 202, 226, 200, 166 },
	[400] = { 77, 169, 152, 135, 50 },
	[1000] = { 79, 111, 88, 106, 36 },
	[2000] = { 25, 0, 75, 137, 75 },
	[3000] = { 4, 71, 3, 7, 4 },
	[4000] = { 10, 16, 23, 29, 18 },
	[5000] = { 12, 15, 3, 8, 8 },
	[8000] = { 19, 18, 20, 14, 19 },
	[15000] = { 4, 0, 13, 20, 5 },
}

before_boot(function(M)
	M.WorkClock()      -- a slice of a job (AzerothLib-Jobs-1.0) is cut by its work
	M.features = { monitor = true, alerts = true, coach = true, recording = true, reports = true, timeline = true,
		replay = true, analytics = true, export = true, multitarget = true, profiles = true, heatmap = true,
		accessibility = true, aggrolost = true,
		-- Vigilwarden with every part it has, so that Reset settings counts its card and its parts (SPEC-11 §13.3), and
		-- Plateswarden, so that it counts its card with the plate mark of the proximity and its redraw (M21.6)
		plates = true, vigilwarden = true, explain = true, cursorthreat = true, alertflash = true, proximity = true, rangebands = true,
		restguard = true, clicktarget = true, direction = true, groupdistance = true,
		-- the crowd control announcement (M24.3) and the pool alert (M24.5): their keys are reset with the others
		ccannounce = true, poolalert = true,
		featuretoggles = true }      -- the player's switches (M23.2): their keys too
	local units = {}
	for i = 1, 40 do units[i] = "raid" .. i end
	M.raidFrames.Raid(units, true)
end)

local UNITS, TICKS = 40, 750     -- 30 000 rows (the sizes below the limit: `ticks` of full)

-- A session at the limit of rows and, nearly, of events. `step` (tenths between two ticks): 5 is the pace of a
-- recording at 2 Hz; 30 makes every segment of the chart an estimate, drawn dashed. `losses`: every other tick a
-- non-tank takes the boss (an aggro loss, SPEC-05 §11) and the tank takes it back, in place of the alerts.
local function full(k, step, ticks, losses)
	local S = Mock.ns.Session
	step, ticks = step or 5, ticks or TICKS
	local s = S.New{ id = "full-" .. k .. "-" .. step .. "-" .. ticks, started = 100000 + k, group = "raid",
		rec = { hz = 2, warning = 80, danger = 95, mode = "values" } }
	for u = 1, UNITS do
		S.AddUnit(s, { name = "Raider" .. u, token = "raid" .. u, me = u == 1 or nil,
			role = u <= 2 and "TANK" or "DAMAGER", class = "ROGUE" }, 0)
	end
	for m = 1, 5 do S.AddMob(s, { name = "Boss" .. m, class = "worldboss", npc = 9000 + m }, 0) end
	S.AddEvent(s, 0, "C", 0, 0, 0, "1")
	S.AddEvent(s, 0, "M", 0, 0, 0, "v")
	S.AddEvent(s, 0, "T", 1)
	S.AddEvent(s, 0, "A", 1, 2, 0, "1")
	for u = 1, UNITS do S.AddEvent(s, 0, "S", 1, u, 0, "S", "-") end
	local state = {}
	for tick = 1, ticks do
		local t = tick * step
		for u = 1, UNITS do
			local p = u == 2 and 1000 or ((tick * 7 + u * 13 + k) % 1100)
			S.AddRow(s, t, 1, u, p, p >= 1000 and "3" or "0")
		end
		for u = 3, 12 do
			local now = (tick + u) % 4 == 0 and "W" or ((tick + u) % 11 == 0 and "D" or "S")
			if state[u] ~= now and s.ne < 5900 then
				S.AddEvent(s, t, "S", 1, u, 0, now, state[u] or "S")
				state[u] = now
			end
		end
		if losses then
			if s.ne < 5950 then
				local taker = 3 + (tick % 38)
				if tick % 4 == 1 then S.AddEvent(s, t, "A", 1, taker, 2, "0", "1")
				elseif tick % 4 == 3 then S.AddEvent(s, t, "A", 1, 2, 3 + ((tick - 2) % 38), "1", "0") end
			end
		else
			for u = 13, 16 do
				if s.ne < tick * 7.9 and s.ne < 5900 then S.AddEvent(s, t, "L", 1, u, 3, "w", "1", "0") end
			end
			if tick % 20 == 0 and s.ne < 5950 then S.AddEvent(s, t, "A", 1, 1 + tick % 2, 2 - tick % 2, "1", "1") end
		end
		if tick % 50 == 0 then S.AddEvent(s, t, "D", 0, 1 + tick % UNITS) end
	end
	for u = 1, UNITS do s.q.v[u] = ticks end
	S.AddEvent(s, ticks * step + 5, "c")
	S.Join(s)
	s.state, s.ended, s.dur, s.fight = "complete", "combat", ticks * step + 5, ticks * step + 5
	eq(s.n, ticks * UNITS)
	if ticks == TICKS then
		eq(s.n, S.LIMITS.rows)
		if not losses then truthy(s.ne > 5500, "events: " .. s.ne) end
	end
	return s
end

local function frame(fn) return T.instructions(fn, 1000) end
local function nextFrame() Mock.Advance(0.02, 0.02) end

local worstOfAll = {}       -- name -> the worst frame, for the log

-- Does `click` in one frame and then the frames after it, until `done()` says the work is over (and ten frames more
-- for what was left for later). Every frame is measured against FRAME less what the mock took (`took`, or MOCK_TOOK
-- by the name), and the one of `click` against `limit` too.
local function act(name, click, done, limit, took)
	local budget = FRAME - 1000 * (took or MOCK_TOOK[name] or TOOK_ELSE)
	local worst, frames = frame(click), 1
	local first = worst
	if done then
		while not done() do
			worst = math.max(worst, frame(nextFrame))
			frames = frames + 1
			truthy(frames < 5000, name .. " never ends")
		end
	end
	for _ = 1, 40 do worst = math.max(worst, frame(nextFrame)) end
	worstOfAll[#worstOfAll + 1] = { name, worst }
	T.log(("%-34s the click %8d, the worst frame %8d, %d frames of work"):format(name, first, worst, frames))
	truthy(worst <= budget, ("%s: %d instructions in one frame, budget %d"):format(name, worst, budget))
	truthy(not limit or first <= limit, ("%s: %d instructions in the click's frame, budget %d"):format(name, first,
		limit or 0))
	eq(#Mock.errors, 0, Mock.errors[1] and Mock.errors[1].message)
	eq(Mock.ns.Bus.errorCount, 0, Mock.ns.Bus.errors[1] and Mock.ns.Bus.errors[1].message)
end

-- Stores `sessions` (their summaries already made, but for the last one when `summarize`).
local function store(sessions)
	local ns = Mock.ns
	truthy(ns.Config:Set("account.settings.recording.maxKB", ns.Config.RECORDING.maxKB.max))
	for _, s in ipairs(sessions) do
		truthy(ns.Storage.Add(s))
		truthy(ns.Storage.Closed(s, true))
		for _ = 1, 400 do
			if s.sum then break end
			nextFrame()
		end
		notNil(s.sum, "the summary")
	end
end

describe("one frame outside the ticks, with recordings at the limits", function()
	it("keeps the close of a recording, the reports, the analytics and the exports inside the budget", function()
		local ns = Mock.ns
		local St = ns.Storage
		local sessions = {}
		for k = 1, 25 do sessions[k] = full(k) end
		store(sessions)
		eq(St.Usage().count, 25)
		for _ = 1, 100 do nextFrame() end

		act("the load of 25 recordings", function() St.Load() end)
		local s = sessions[3]
		s.sum = nil
		act("the close, with the summary", function() St.Closed(s, true) end, function() return s.sum ~= nil end)
		eq(s.sum.mob, 1)

		act("the window opened", function() ns.Window:Open() end)
		act("the Reports window, first time", function() ns.ReportsWindow.Open() end)
		local view = ns.ReportsWindow.View()
		local function built() return view.data and view.model and view.metrics end
		act("a click on a report", function() view:Select(sessions[1].id) end, built)
		eq(view.data.id, sessions[1].id)
		act("a click on another report", function() view:Select(sessions[2].id) end, built)
		act("a report drawn again", function() view:Refresh() end)
		act("the Reports view resized", function() view:Layout(700, 600) end)
		act("a report closed", function() view:Select(nil) end)

		act("the Analytics page", function() view:SetPage("analytics") end)
		local page = view.analyticsPage
		local key = ns.Compare.Overview()[1].key
		act("a comparison of 20 fights", function()
			ns.Analytics.key = key
			page:Start()
			page:Paint()
		end, function() return page.job == nil end)
		notNil(ns.Compare.Current())
		act("the comparison drawn again", function() page:Paint() end)
		view:SetPage("recordings")

		local n = 4
		for _, case in ipairs({ { "fight", "text" }, { "fight", "csv" }, { "events", "csv" }, { "readings", "csv" } }) do
			local got
			n = n + 1
			act(("the export, %s %s"):format(case[1], case[2]), function()
				ns.Export.Build({ kind = case[1], format = case[2], id = sessions[n].id }, function(a) got = a or false end)
			end, function() return got ~= nil end)
			truthy(got, "a text")
		end
		act("the export box", function() ns.ExportBox.Open("readings", sessions[10].id) end,
			function() return not ns.Export.Building() end)
		act("the export box closed", function() ns.ExportBox.frame:Hide() end)

		act("one recording deleted", function() truthy(St.Delete(sessions[11].id)) end)
		act("the limit of sessions lowered", function()
			truthy(ns.Config:Set("account.settings.recording.maxSessions", 5))
		end)
		eq(St.Usage().count, 5)
		act("every recording deleted", function() truthy(St.DeleteAll()) end)
	end)

	it("keeps the summaries of recordings saved without one inside the budget, paused in combat", function()
		local ns = Mock.ns
		local St = ns.Storage
		local sessions = {}
		for k = 1, 3 do sessions[k] = full(k) end
		store(sessions)
		for _, s in ipairs(sessions) do s.sum = nil end
		local function all()
			for _, s in ipairs(sessions) do
				if s.sum == nil then return false end
			end
			return true
		end
		act("a load without summaries", function() St.Load() end, all)
		for _, s in ipairs(sessions) do s.sum = nil end
		St.Load()
		nextFrame()
		Mock.combat.Enter()
		for _ = 1, 200 do nextFrame() end
		isNil(sessions[1].sum, "nothing is summarized in combat")
		act("the end of a fight, summaries waiting", function() Mock.combat.Leave() end, all)
		truthy(all())
	end)

	for _, case in ipairs({ { step = 5, name = "read at the recording's pace" },
		{ step = 30, name = "with every segment an estimate" } }) do
		it("keeps the replay of a recording " .. case.name .. " inside the budget", function()
			local ns = Mock.ns
			local sessions = { full(1, case.step), full(2, case.step) }
			store(sessions)
			local RW, Rp = ns.ReplayWindow, ns.Replay
			local function ready() return RW.mode == "ready" and RW.frame.chart.job == nil end
			local function drawn() return RW.frame.chart.job == nil end

			act("the replay opened", function() RW.Open(sessions[1].id) end, ready)
			local chart = RW.frame.chart
			truthy(chart.model.rows + chart.model.ne > ns.Timeline.SPREAD, "drawn over frames")
			truthy(chart.lines.used > 100, "lines drawn: " .. chart.lines.used)
			local dur = Rp.state.model.dur
			act("a seek", function() Rp.Seek(math.floor(dur / 3)) end, drawn)
			act("a zoom", function() Rp.SetView(100, 900) end, drawn)
			act("the whole fight", function() Rp.WholeFight() end, drawn)
			act("a selection of the whole fight", function() Rp.SetSelection(100, dur - 100) end, drawn)
			act("a pointer over the selection", function()
				Mock.cursor.x, Mock.cursor.y = ns.Timeline.X(dur / 2, chart.a, chart.b, chart.plot.width), 10
				Mock.RunScript(chart.hit, "OnEnter")
			end)
			Mock.RunScript(chart.hit, "OnLeave")
			act("the events filtered", function() Rp.SetFilter(Rp.FILTERS[2]) end, drawn)
			act("a series shown or hidden", function() Rp.ToggleSeries(12) end, drawn)
			act("the next event", function() Rp.NextEvent(1) end, drawn)
			act("a step", function() Rp.Step(1) end, drawn)
			act("the window resized", function()
				RW.frame:SetSize(700, 500)
				Mock.RunScript(RW.frame, "OnSizeChanged", 700, 500)
			end, drawn)
			act("playing at the highest speed", function()
				Rp.SetSpeed(Rp.SPEEDS[#Rp.SPEEDS])
				truthy(Rp.Play())
			end)
			Rp.Pause()
			act("the replay closed", function() RW.Close() end)
			act("the same replay again", function() RW.Open(sessions[1].id) end, ready)
			act("another replay over it", function() RW.Open(sessions[2].id) end, ready)

			-- with a report's chart and the replay's built, a theme change repaints every region of both
			ns.Window:Open()
			ns.ReportsWindow.Open()
			local view = ns.ReportsWindow.View()
			act("a report beside the replay", function() view:Select(sessions[1].id) end,
				function() return view.data and view.model and view.metrics end)
			-- the parts of the Reports family turned off and on with that report open (M23.4b): the change itself and the
			-- frames of the report drawn again
			for _, id in ipairs({ "reports", "aggroLost", "timeline", "analytics" }) do
				act(id .. " off, a report open", function() ns.Config:Set("account.settings.features." .. id, false) end)
				for _ = 1, 20 do nextFrame() end
				act(id .. " on again", function()
					ns.Config:Set("account.settings.features." .. id, true)
					if id == "reports" then ns.ReportsWindow.Open() end      -- it never opens by itself
				end, function() return view.data and (id == "aggroLost" or (view.model and view.metrics)) end)
			end
			act("a theme change with the charts", function()
				truthy(ns.Config:Set("account.settings.theme", "aurora"))
			end)
			act("a palette change with the charts", function()
				truthy(ns.Config:Set("account.settings.palette", "redgreen"))
			end)
			act("a marks change with the charts", function()
				truthy(ns.Config:Set("account.settings.marks", "text"))
			end)
			act("the colour of what is on, with the charts", function()
				truthy(ns.Config:Set("account.settings.activeColour", "teal"))
			end)
			act("Reset settings", function() ns.Config:ResetSettings() end, nil, RESET)
			eq(ns.Theme.Current and ns.Theme.Current() or ns.Config:Get("account.settings.theme"),
				ns.Theme.DEFAULT)
			-- every key of settings.vigil changed, with the Settings window open on the whole card (SPEC-11 §13.3): the
			-- parts run, then stop together; then with the module itself off
			truthy(ns.SettingsWindow.Open("settings"))
			local changes = { { "explain.enabled", false }, { "cursor.enabled", true }, { "cursor.x", 20 }, { "cursor.y", 20 },
				{ "cursor.size", 16 }, { "cursor.opacity", 50 }, { "flash.enabled", true }, { "proximity.enabled", true },
				{ "proximity.solo", true }, { "proximity.offset", 3 }, { "proximity.sound", true }, { "proximity.ghost", false },
				{ "rest.enabled", false }, { "rest.inns", true }, { "click.enabled", false }, { "direction.enabled", true },
				{ "direction.y", -250 }, { "group.enabled", true }, { "group.dps", true }, { "pool.enabled", true },
				{ "pool.size", "large" } }
			-- and once more from the button itself, which saves through the profiles and draws the page again
			for _, case in ipairs({ { false }, { true }, { false, true }, { true, true } }) do
				local moduleOff, button = case[1], case[2]
				for _, change in ipairs(changes) do
					truthy(ns.Config:Set("account.settings.vigil." .. change[1], change[2]), change[1])
				end
				truthy(ns.Config:Set("account.settings.plates.vigilMark", true))
				truthy(ns.Config:Set("account.settings.announce.enabled", true))
				truthy(ns.Config:Set("account.settings.announce.channel", "say"))
				truthy(ns.ControlNotice.Listening())
				-- the twelve keys of the functions (M23.2): 745 000 is the aim of that step (SPEC-03 §8.8)
				for id in pairs(ns.Config.FEATURE_DEFAULTS) do
					truthy(ns.Config:Set("account.settings.features." .. id, false), id)
				end
				if moduleOff then truthy(ns.Config:Set("account.settings.vigil.enabled", false)) end
				-- the look too, so that the repaint of every chart is in the same frame: the worst case
				for _, look in ipairs({ { "theme", "aurora" }, { "palette", "redgreen" }, { "marks", "text" },
					{ "activeColour", "teal" } }) do
					truthy(ns.Config:Set("account.settings." .. look[1], look[2]))
				end
				for _ = 1, 20 do nextFrame() end
				local click = function() ns.Config:ResetSettings() end
				if button then
					local reset = ns.SettingsWindow.View().settings.reset
					reset:Click()                                   -- the first click only arms it
					click = function() reset:Click() end
				end
				act(("Reset settings, Vigilwarden %s%s"):format(moduleOff and "off" or "on", button and ", button" or ""),
					click, nil, RESET)
				eq(ns.Config:Get("account.settings.vigil.proximity.enabled"), false)
				falsy(ns.ControlNotice.Listening(), "the reset turns the announcement off")
				for id in pairs(ns.Config.FEATURE_DEFAULTS) do truthy(ns.Config:Get("account.settings.features." .. id), id) end
			end
		end)
	end
end)

-- The Aggro lost model (SPEC-05 §11.10, M10.2) of a recording at the limit of rows with an aggro loss every 2 s: built
-- with the report, in its slices.
describe("one frame outside the ticks, the aggro losses of a recording at the limits", function()
	it("keeps the report with many aggro losses inside the budget", function()
		local ns = Mock.ns
		local s = full(7, 5, TICKS, true)
		eq(s.n, ns.Session.LIMITS.rows)
		store({ s })
		ns.Window:Open()
		ns.ReportsWindow.Open()
		for _ = 1, 10 do nextFrame() end
		local view = ns.ReportsWindow.View()
		local function built()
			return view.data and view.model and view.metrics and (not view.timeline or view.timeline.chart.job == nil)
		end
		act(("report, %d rows, aggro losses"):format(s.n), function() view:Select(s.id) end, built)
		local report = ns.Report.Cached()
		notNil(report.aggroLost)
		truthy(report.aggroLost.count >= 150, "losses: " .. tostring(report.aggroLost.count))
		eq(report.aggroLost.count, #report.rows.aggroLosses.value)
		eq(#report.aggroLost.list, report.aggroLost.count)
		local l = report.aggroLost.list[10]
		eq(l.outcome, "values")
		eq(l.cells.peak.status, "ok")
		eq(l.cells.cause.reason, "no-combat-log")
		-- the model alone, measured: one pass, then the same in the report's slices
		local d = assert(ns.Storage.Decode(s.id))
		local whole = T.instructions(function()
			local r, acc = ns.Report.Compute(s, d, nil, ns.AggroLoss.Hooks())
			ns.AggroLoss.Compute(s, d, r, nil, acc)
		end, 1000)
		T.log(("the report with %d aggro losses in one pass: %d instructions"):format(report.aggroLost.count, whole))
		-- the cards of M10.3: the closed ones opened, a landing on a loss in the replay, the tooltip of its marker
		act("the closed Aggro lost cards", function() view.lossMore.button:Click() end,
			function() return view.lossOpen[s.id] end)
		eq(#view.losses, ns.AggroLoss.MAX_CARDS)
		act("a report with its 20 cards drawn again", function() view:Refresh() end)
		act("the replay on an aggro loss", function() view.losses[10].open:Click() end, function()
			local f = ns.ReplayWindow.frame
			return f and ns.ReplayWindow.report ~= nil and ns.Replay.state and ns.Replay.state.focus ~= nil
				and f.chart.job == nil
		end)
		local loss = view.losses[10].loss
		act("the tooltip on its marker", function()
			ns.Timeline.Info(view.model, { t = loss.t, a = loss.t - 50, b = loss.t + 50, width = 500,
				series = ns.Replay.state.series, losses = report })
		end)
	end)
end)

-- Analytics and the export of the same kind of recording (M10.4, SPEC-05 §11.12): the metrics with the median peak,
-- and the export of a fight whose CSV has thousands of loss rows, in slices; the text with MAX_CARDS blocks.
describe("one frame outside the ticks, the aggro losses in Analytics and the export", function()
	it("keeps the metrics and both exports of a fight with many aggro losses inside the budget", function()
		local ns = Mock.ns
		local s = full(8, 5, TICKS, true)
		store({ s })
		for _ = 1, 100 do nextFrame() end
		for _, format in ipairs({ "csv", "text" }) do
			ns.Storage.Decode(s.id)
			local text, info
			act("export fight " .. format .. ", aggro losses", function()
				ns.Export.Build({ kind = "fight", format = format, id = s.id }, function(a, b) text, info = a, b end)
			end, function() return info ~= nil end)
			notNil(text)
			T.log(("export fight %s: %d bytes, %d rows, %d left out"):format(format, info.bytes, info.rows, info.left))
			truthy(info.bytes <= ns.Export.MAX_TEXT)
			-- far more losses than 256 KB hold: whole rows, the rest said (EXP-07); the text stops at MAX_CARDS blocks
			if format == "csv" then truthy(info.left > 0 and info.rows > 60 * 26, "rows: " .. info.rows)
			else eq(info.left, 0) end
		end
		notNil(ns.Metrics.Cached(s.id).cells.lossPeak)
		eq(ns.Metrics.Cached(s.id).cells.lossPeak.status, "ok")
	end)
end)

-- The Reports window beside the Monitor (M18.11): a fight starts while both are on screen, the list full.
describe("one frame outside the ticks, the Monitor and the Reports window both open", function()
	it("keeps the start of a fight inside the budget", function()
		local ns = Mock.ns
		local sessions = {}
		for k = 1, 25 do sessions[k] = full(k, 5, 25) end
		store(sessions)
		ns.Window:Open()
		ns.ReportsWindow.Open()
		for _ = 1, 100 do nextFrame() end
		act("a fight starts, both windows open", function()
			Mock.combat.Enter()
			local s = ns.Session.New{ id = "live", started = 200000, rec = {} }
			ns.Session.AddUnit(s, { name = "Raider1", token = "raid1", me = true }, 0)
			truthy(ns.Storage.Add(s))
			ns.Bus.Emit("SESSION_STARTED", s.id)
		end)
		Mock.combat.Leave()
	end)
end)

-- Around the sizes where a build or a drawing starts to take frames: nothing small is heavy in one frame either.
describe("one frame outside the ticks, recordings of every size", function()
	for _, ticks in ipairs({ 5, 9, 10, 25, 50, 75, 100, 125, 200, 375 }) do
		it(("keeps the report and the replay of %d rows inside the budget"):format(ticks * UNITS), function()
			local ns = Mock.ns
			local s = full(1, 5, ticks)
			local other = full(2, 30, ticks)
			store({ s, other })
			truthy(ns.Config:Set("account.settings.recording.maxSessions", 25))
			ns.Window:Open()
			ns.ReportsWindow.Open()
			for _ = 1, 10 do nextFrame() end   -- no click comes in the frame the tab opens: the spare cards are made
			local view = ns.ReportsWindow.View()
			local function built()
				return view.data and view.model and view.metrics
					and (not view.timeline or view.timeline.chart.job == nil)
			end
			local took = MOCK_TOOK_BY_ROWS[ticks * UNITS] or {}
			act(("report, %d rows %d events"):format(s.n, s.ne), function() view:Select(s.id) end, built, nil, took[1])
			act("report of the estimates", function() view:Select(other.id) end, built, nil, took[2])
			local RW = ns.ReplayWindow
			local function ready() return RW.mode == "ready" and RW.frame.chart.job == nil end
			act("replay", function() RW.Open(s.id) end, ready, nil, took[3])
			act("replay of the estimates", function() RW.Open(other.id) end, ready, nil, took[4])
			act("replay again", function() RW.Open(s.id) end, ready, nil, took[5])
		end)
	end
end)

describe("one frame outside the ticks, the window and the settings", function()
	it("keeps every tab, setting and command inside the budget", function()
		local ns = Mock.ns
		local W, Config = ns.Window, ns.Config
		act("the window, first time", function() W:Open() end)
		act("the Settings window, first time", function() truthy(ns.SettingsWindow.Open("settings")) end)
		act("the Info page", function() truthy(ns.SettingsWindow.Open("about")) end)
		act("the Features page, first time", function() truthy(ns.SettingsWindow.Open("features")) end)
		act("the Settings page again", function() truthy(ns.SettingsWindow.Open("settings")) end)
		act("the Reports window", function() notNil(ns.ReportsWindow.Open()) end)
		act("the Reports window closed", function() ns.ReportsWindow.Close() end)
		for _, set in ipairs({ { "theme", "aurora" }, { "theme", "warden" }, { "palette", "redgreen" }, { "marks", "text" },
			{ "activeColour", "teal" }, { "effects", false }, { "heatmap.rows", true }, { "heatmap.raidFrames", true } }) do
			act("the setting " .. set[1], function() truthy(Config:Set("account.settings." .. set[1], set[2])) end)
		end
		act("the window scaled", function() truthy(Config:Set("char.ui.scale", 1.2)) end)
		act("a profile switched", function() ns.Profiles.Switch("tank") end)
		act("another profile", function() ns.Profiles.Switch("healer") end)
		act("Reset settings", function() ns.Config:ResetSettings() end, nil, RESET)
		act("the demo", function() ns.Demo.Start() end)
		act("the demo stopped", function() ns.Demo.Stop() end)
		act("the report of /atw debug", function() ns.Diagnostics.Report() end)
	end)
end)

-- The Settings window with every switch of the shipped version on (M23.3, SPEC-03 §8.8): the page of Settings with all
-- its cards, then the Features page. The other test of the window leaves out the switches that were not in v0.22.0 or are
-- off in `v0.23.0`, and measured 755 000 for Settings where this one measures nearly 900 000. Since v1.0.0 every switch is on,
-- `coachflee`, `timetopull` and `preaggro` too (until then they were kept off here, as they shipped).
describe("one frame outside the ticks, Settings with every shipped switch on and the Features page", function()
	before_boot(function(M)
		M.shipped = true
		for _, name in ipairs({ "zeroclutter", "rolesignals", "coachpet", "classadvice", "tactics", "platethreat", "callicons",
			"coachflee", "timetopull", "preaggro", "ccannounce", "poolalert", "featuretoggles", "accessibility", "news" }) do
			M.features[name] = true
		end
		M.player.class = "ROGUE"
		M.spells.Learn(1769, 8643, 1966, 1856)
	end)

	it("opens each of them, draws the page again and moves a switch inside the budget", function()
		local ns = Mock.ns
		ns.Window:Open()
		act("Settings, every shipped switch on", function() truthy(ns.SettingsWindow.Open("settings")) end)
		act("the Features page, first time", function() truthy(ns.SettingsWindow.Open("features")) end)
		local view = ns.SettingsWindow.View()
		eq(#view.features.entries, 40, "the fortieth row too (M25.6)")
		act("the Features page redrawn", function() view:Refresh() end)
		act("a switch of the page", function() view.features.byId.advice.switch:Click() end)
		act("the same switch back", function() view.features.byId.advice.switch:Click() end)
		act("a switch that others wait for", function() view.features.byId.coach.switch:Click() end)
		act("Settings again", function() truthy(ns.SettingsWindow.Open("settings")) end)
		act("the Info page", function() truthy(ns.SettingsWindow.Open("about")) end)
		-- the click loads the folder, the next frame builds and opens its window (two frames, each inside the budget)
		act("the What's new button", function() ns.SettingsWindow.View().info.news:Click() end)
		act("Reset settings with the page built", function() ns.Config:ResetSettings() end, nil, RESET)
	end)
end)

describe("one frame outside the ticks, bursts of events in a raid", function()
	it("keeps 40 events of one frame inside the budget", function()
		local ns = Mock.ns
		truthy(ns.Config:Set("account.settings.monitor.show", "manual"))
		truthy(ns.Config:Set("account.settings.heatmap.rows", true))
		truthy(ns.Config:Set("account.settings.heatmap.raidFrames", true))
		ns.Window:Open()
		local raid = Raid.new{ adds = 4 }
		act("the first events of a fight", function()
			raid:step(1)
			raid:events()
		end)
		for round = 1, 3 do
			act("40 situation events, round " .. round, function()
				raid:step(7)
				for i = 1, 39 do Mock.Fire("UNIT_THREAT_SITUATION_UPDATE", "raid" .. i) end
				Mock.Fire("UNIT_THREAT_SITUATION_UPDATE", "player")
			end)
		end
		eq(ns.ThreatModel.count, 40)
		act("40 changes of threat list", function()
			for _ = 1, 40 do Mock.Fire("UNIT_THREAT_LIST_UPDATE", "target") end
		end)
		act("40 targets changing", function()
			for i = 1, 39 do Mock.Fire("UNIT_TARGET", "raid" .. i) end
		end)
		act("40 nameplates added", function()
			for i = 1, 40 do Mock.Fire("NAME_PLATE_UNIT_ADDED", "nameplate" .. i) end
		end)
		act("40 nameplates removed", function()
			for i = 1, 40 do Mock.Fire("NAME_PLATE_UNIT_REMOVED", "nameplate" .. i) end
		end)
		act("a change of the group", function() Mock.Fire("GROUP_ROSTER_UPDATE") end)
		act("the end of the fight", function() raid.pull:stop() end)
		act("the next fight", function() raid.pull:start() end)
		raid.pull:stop()
	end)
end)

-- A profile whose every setting differs from the live one, with the Settings window open and 40 plates (M23.2, SPEC-03 §8.8).
-- Until v0.22.0 each setting drew the page again: 1 499 200 instructions with ten of them changed.
describe("one frame outside the ticks, a change of profile", function()
	before_boot(function(M)
		for name, on in pairs({ zeroclutter = true, rolesignals = true, coachpet = true, coachflee = true, timetopull = true,
			preaggro = true, classadvice = true, tactics = true, platethreat = true, callicons = true }) do
			M.features[name] = on
		end
		M.player.class = "ROGUE"
		M.spells.Learn(1769, 8643, 1966, 1856)
	end)

	-- Every setting of profile `id` becomes another one than the live setting.
	local function opposite(id)
		local Config = Mock.ns.Config
		local values = {}
		for _, key in ipairs(Config.PROFILE_KEYS) do
			local path = "account.settings." .. key
			local rule, was = Config.rules[path], Config:Get(path)
			if rule.type == "boolean" then values[key] = not was
			elseif rule.enum then values[key] = rule.enum[1] == was and rule.enum[2] or rule.enum[1]
			else values[key] = was == rule.min and was + 1 or was - 1 end
		end
		truthy(Config:SetProfileValues(id, values))
	end

	it("keeps it inside the budget, at rest and when it waited for the end of a fight", function()
		local ns = Mock.ns
		local raid = Raid.new{ adds = 4 }
		for i = 5, 40 do
			Mock.units.Add("x" .. i, { hostile = true })
			Mock.plates.Show("nameplate" .. i, "x" .. i)
		end
		Mock.plates.Quiet(true)
		ns.Window:Open()
		truthy(ns.SettingsWindow.Open("settings"))
		truthy(ns.Config:Set("char.ui.mobs.window", true))
		raid:advance(1)
		Mock.combat.Leave()
		for _ = 1, 60 do nextFrame() end
		for round, id in ipairs({ "tank", "healer", "tank", "healer" }) do
			opposite(id)
			act(("a profile with everything else, %s"):format(round % 2 == 1 and "off" or "on"),
				function() truthy(ns.Profiles.Switch(id)) end)
			eq(ns.Profiles.Active(), id)
		end
		for _, id in ipairs({ "tank", "healer" }) do
			opposite(id)
			Mock.combat.Enter()
			for _ = 1, 4 do raid:advance(0.5) end
			falsy(ns.Profiles.Switch(id))     -- applied in the frame after the end (both together: 1 279 000)
			act("the end of a fight, a profile waiting", function() Mock.combat.Leave() end)
			eq(ns.Profiles.Active(), id)
		end
		opposite("tank")
		act("a copy of a profile", function() truthy(ns.Profiles.CopyFrom("tank")) end)

		-- all the functions off, then the button of the *Features* page in a fight: one function a frame (all together it was
		-- 2 390 000, SPEC-03 §8.8)
		local FT = ns.FeatureToggles
		for _, row in ipairs(FT.LIST) do truthy(ns.Config:Set(row.path, false), row.id) end
		for _ = 1, 60 do nextFrame() end
		Mock.combat.Enter()
		raid:advance(0.5)
		local count
		act("all but the optional turned on", function()
			truthy(FT.TurnOnStandard(function(n) count = n end))
		end, function() return not FT.Running() end)
		eq(count, 29)   -- 28 until `news` (the fortieth function, a standard one) came on in v0.24.0
	end)
end)
