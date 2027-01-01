-- The data of v1.1.0 (M26, docs/roadmap/M26-azeroth-lib.md "The saved data"): two saved texts written by the code of the
-- tag itself, with three fights of invented characters (small, large, interrupted), changed settings and one changed
-- profile, and what v1.1.0 gives for each fight. The addon of today loads them and must give the same: settings,
-- recordings and summaries, report, timeline, metrics, comparison and exports, the saved text after a logout, and
-- *Reset settings*. tools/make_fixtures.py makes the files; Tests/fixtures/v1_1_0/common.lua is shared with it.
before_boot(function(M) M.reports = true end)   -- the folder of the reports is loaded (ADR 0043)

before_boot(function(M) M.shipped = true end)

local env = getfenv(1)

local function common()
	local chunk = assert(loadstring(T.readFile("Tests/fixtures/v1_1_0/common.lua"), "@common.lua"))
	setfenv(chunk, env)
	return chunk()
end

local function file(C, name)
	local text = T.readFile(C.DIR .. name .. ".txt")
	truthy(text, name .. ".txt is missing")
	return text
end

-- Equal texts, or a failure naming the first line that differs.
local function same(C, name, actual)
	local expected = file(C, name)
	if actual == expected then return end
	local line, at = 1, 1
	while true do
		local a, aEnd = actual:match("([^\n]*)()", at)
		local b, bEnd = expected:match("([^\n]*)()", at)
		if a ~= b or not aEnd or aEnd > #actual or bEnd > #expected then
			local col = 1
			while a:byte(col) == b:byte(col) and col <= #a do col = col + 1 end
			fail(("%s differs from v1.1.0 at line %d, column %d: expected %q, got %q"):format(name, line, col,
				b:sub(math.max(1, col - 60), col + 60), a:sub(math.max(1, col - 60), col + 60)))
		end
		line, at = line + 1, aEnd + 1
	end
end

local function saved(C)
	return { account = file(C, "saved_account"):sub(1, -2), char = file(C, "saved_char"):sub(1, -2) }
end

local function sameTexts(C, prefix, texts)
	same(C, prefix .. "_account", texts.account .. "\n")
	same(C, prefix .. "_char", texts.char .. "\n")
end

describe("the data saved by v1.1.0 (M26.2)", function()
	it("loads the settings, the profile and the recordings with their summaries", function()
		local C = common()
		C.Load(saved(C))
		local config = Mock.ns.Config
		eq(config:Get("account.settings.monitor.rate"), 4)
		eq(config:Get("account.settings.monitor.hideDelay"), 6)
		eq(config:Get("account.settings.monitor.warning"), 65, "the chosen profile's threshold")
		eq(config:Get("account.settings.recording.notice"), false)
		eq(AzerothThreatwardenDB.profiles.healer.monitor.danger, 90)
		eq(AzerothThreatwardenCharDB.profile.auto, false)
		local sessions = AzerothThreatwardenDB.sessions
		eq(#sessions, 3)
		for _, s in ipairs(sessions) do truthy(s.sum, s.id .. " keeps its summary") end
		eq(sessions[3].state, "interrupted")
		eq(#Mock.errors, 0)
		eq(Mock.ns.Bus.errorCount, 0)
	end)

	it("saves the same text after a logout", function()
		local C = common()
		C.Load(saved(C))
		sameTexts(C, "resaved", C.Logout())
	end)

	it("gives the same report, timeline, metrics, comparison and exports", function()
		local C = common()
		C.Load(saved(C))
		local results = C.Results()
		eq(#results, 3 * 7 + 3, "results of three fights and their comparison")
		for _, result in ipairs(results) do same(C, result.name, result.text) end
		eq(Mock.ns.Bus.errorCount, 0)
	end)

	it("gives the same report with the Aggro lost card or the role signals off", function()
		local C = common()
		same(C, "report_parts", C.ReportParts(saved(C)))
		eq(Mock.ns.Bus.errorCount, 0)
	end)

	it("resets the settings as v1.1.0 did", function()
		local C = common()
		C.Load(saved(C))
		C.ResetSettings()
		sameTexts(C, "reset", C.Logout())
	end)
end)
