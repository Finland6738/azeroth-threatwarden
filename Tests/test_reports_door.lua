-- The door from the core to the reports (M27, ADR 0043): nothing of them at the login, the folder loaded at the first opening
-- and once, in a fight too, a sentence when it cannot be, the fights recorded all the same, and what the core says without it.

local MODULE = "AzerothThreatwarden_Reports"
local NAMES = { "AggroLoss", "Timeline", "Metrics", "Compare", "Export", "Replay", "ReportsTable", "Reports", "Analytics", "ExportBox",
	"ReplayWindow" }
-- Where the core may name them: the door, the window that holds the view, and a question that takes an absent window for
-- a closed one.
local MAY = { ["Data/ReportsDoor"] = true, ["UI/ReportsWindow"] = true, ["Data/WhatsNew"] = true }

local function ns() return Mock.ns end
local function loads()
	local n = 0
	for _, name in ipairs(Mock.addonCalls.loaded) do if name == MODULE then n = n + 1 end end
	return n
end

-- A finished recording of ten seconds, built with the Session API.
local function add(id)
	local S = ns().Session
	local s = S.New{ id = id, started = 1767225600, group = "party", rec = { hz = 2, warning = 82, danger = 91, mode = "values" } }
	S.AddUnit(s, { name = "Testchar", token = "player", me = true }, 0)
	S.AddMob(s, { name = "Gorrak" }, 0)
	S.AddEvent(s, 0, "C", 0, 0, 0, "1")
	S.AddEvent(s, 0, "M", 0, 0, 0, "v")
	S.AddEvent(s, 0, "T", 1)
	for t = 5, 95, 5 do S.AddRow(s, t, 1, 1, 400 + t, "0") end
	S.AddEvent(s, 100, "c")
	S.Join(s)
	s.state, s.ended, s.dur, s.fight = "complete", "combat", 100, 100
	truthy(ns().Storage.Add(s))
	truthy(ns().Storage.Closed(s, true))
end

describe("the door of the reports (M27, ADR 0043)", function()
	before_boot(function(M) M.shipped = true end)

	it("is the only place of the core that names their files", function()
		local seen = 0
		for _, name in ipairs(Mock.loadedFiles) do
			local file = name:match("^AzerothThreatwarden/(.+)%.lua$")
			if file and not file:find("^Libs/") and not file:find("^Locales/") and not MAY[file] then
				seen = seen + 1
				local code = Mock.ReadSource(name):gsub("%-%-[^\n]*", "")
				for _, module in ipairs(NAMES) do
					falsy(code:find("ns%." .. module .. "%f[^%w_]"), file .. " names " .. module)
				end
			end
		end
		truthy(seen > 50, "files read: " .. seen)
	end)

	it("loads nothing at the login, nor in a fight, nor for the menu, the settings and /atw debug", function()
		add("a")
		Mock.combat.Enter()
		Mock.Advance(3)
		Mock.combat.Leave()
		ns().Shortcuts.MenuItems()
		Mock.Slash("/atw settings")
		local text = AzerothThreatwarden.Diagnostics.Report()
		contains(text, "== Timeline and replay ==\nnot opened since the login")
		contains(text, "== Analytics and export ==\nnot opened since the login")
		eq(loads(), 0)
		for _, name in ipairs(NAMES) do isNil(ns()[name], name) end
		isNil(ns().Report.Build, "the whole report is the folder's")
		isNil(ns().ThreatDrop.ReportHooks)
		notNil(ns().Storage.List()[1].sum, "the summary is the core's")
	end)

	it("loads them once, at the first report, and the sections of /atw debug fill", function()
		add("a")
		truthy(ns().Shortcuts.OpenReport())
		truthy(ns().ReportsWindow.IsShown())
		eq(ns().ReportsWindow.frame.view.selected, "a")
		ns().ReportsWindow.Close()
		Mock.Slash("/atw reports")
		truthy(ns().ReportsWindow.IsShown())
		eq(loads(), 1)
		eq(ns().moduleState[MODULE], "joined")
		falsy(AzerothThreatwarden.Diagnostics.Report():find("not opened since the login", 1, true))
		deepEq(Mock.output, {})
	end)

	it("loads them at the first replay too, in a fight, and the window hears the end of it", function()
		add("a")
		Mock.combat.Enter()
		truthy(ns().Shortcuts.OpenReplay())
		eq(loads(), 1)
		truthy(ns().ReplayWindow.IsShown())
		truthy(ns().ReplayWindow.Listening())
		falsy(ns().ReplayWindow.frame:IsKeyboardEnabled())
		Mock.combat.Leave()
		truthy(ns().ReplayWindow.frame:IsKeyboardEnabled())
	end)

	it("keeps the place of the replay window at a new scale, without the window", function()
		ns().Config:Set("char.ui.replay.pos", { point = "CENTER", relativePoint = "CENTER", x = 120, y = -60 })
		ns().Config:Set("char.ui.scale", 1.2)
		local pos = ns().Config:Get("char.ui.replay.pos")
		near(pos.x, 100, 0.01)
		near(pos.y, -50, 0.01)
		eq(loads(), 0)
	end)

	it("does not load them for a function the player turned off", function()
		add("a")
		ns().Config:Set("account.settings.features.replay", false)
		ns().Bus.Emit("REPLAY_REQUESTED", "a", nil)
		eq(loads(), 0)
	end)

	it("says the sizes and the dates as the reports do", function()
		local W = ns().ReportWords
		truthy(ns().ReportsDoor.Load())
		local R = ns().Reports
		eq(W.SizeText(640), R.SizeText(640))
		eq(W.DateText(1764190000), R.DateText(1764190000))
		eq(W.UsageText({ count = 1, bytes = 2048, maxKB = 2048 }), R.UsageText({ count = 1, bytes = 2048, maxKB = 2048 }))
	end)
end)

describe("the folder of the reports that cannot be opened (M27.2, ADR 0043)", function()
	-- `why`: what the player reads. Each way in says it, opens nothing and leaves the recordings.
	local function refused(setup, why)
		boot(function(M) M.shipped = true if setup then setup(M) end end)
		if why == "version" then ns().MODULES[MODULE] = 2 why = "comes from another version" end
		add("a")
		for _, open in ipairs({ function() return ns().Shortcuts.OpenReport() end,
			function() return ns().ReportsWindow.Toggle() end,
			function() Mock.Slash("/atw replay") end }) do
			Mock.ClearOutput()
			falsy(open())
			eq(#Mock.output, 1)
			contains(Mock.output[1], why)
		end
		falsy(ns().ReportsWindow.IsShown())
		eq(#ns().Storage.List(), 1)
		deepEq(Mock.errors or {}, {})
	end

	it("says to tick it when it is unticked", function()
		refused(function(M) M.addons = { [MODULE] = false } end, 'Tick "Azeroth Threatwarden: Reports"')
	end)
	it("says it is missing", function()
		refused(function(M) M.toc = { [MODULE] = false } end, 'The folder "Azeroth Threatwarden: Reports" is missing')
	end)
	it("says it is of another version", function() refused(nil, "version") end)
	it("says it cannot be opened now when the client fails", function()
		refused(function(M) M.world.loadAnswer = "error" end, "The reports cannot be opened now.")
	end)
end)
