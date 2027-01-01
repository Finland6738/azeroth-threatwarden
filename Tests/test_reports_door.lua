-- The door from the core to the reports (M27.1, ADR 0043): what the core says without them, and that it names none of
-- their files anywhere else.

local function ns() return Mock.ns end

-- The files of the reports, as the core would name them in its private table.
local NAMES = { "AggroLoss", "Timeline", "Metrics", "Compare", "Export", "Replay", "ReportsTable", "Reports", "Analytics", "ExportBox",
	"ReplayWindow" }
local FILES = { ["Data/AggroLoss"] = true, ["Data/Timeline"] = true, ["Data/Metrics"] = true, ["Data/Compare"] = true,
	["Data/Export"] = true, ["Data/Replay"] = true, ["UI/Timeline"] = true, ["UI/ReportsTable"] = true, ["UI/Reports"] = true,
	["UI/Analytics"] = true, ["UI/ExportBox"] = true, ["UI/ReplayWindow"] = true }
-- Where the core may name them: the door, the window that holds the view, two calls made only by a report being built, and a
-- question that takes an absent window for a closed one.
local MAY = { ["Data/ReportsDoor"] = true, ["UI/ReportsWindow"] = true, ["Data/Report"] = true, ["Data/ThreatDrop"] = true,
	["Data/WhatsNew"] = true }

describe("the door of the reports (M27.1, ADR 0043)", function()
	it("is the only place of the core that names their files", function()
		local seen = 0
		for _, name in ipairs(Mock.loadedFiles) do
			local file = name:match("^AzerothThreatwarden/(.+)%.lua$")
			if file and not file:find("^Libs/") and not file:find("^Locales/") and not FILES[file] and not MAY[file] then
				seen = seen + 1
				local code = Mock.ReadSource(name):gsub("%-%-[^\n]*", "")
				for _, module in ipairs(NAMES) do
					falsy(code:find("ns%." .. module .. "%f[^%w_]"), file .. " names " .. module)
				end
			end
		end
		truthy(seen > 50, "files read: " .. seen)
	end)

	it("keeps the two sections of /atw debug, also with the reports not there", function()
		local timeline, metrics = ns().Timeline, ns().Metrics
		ns().Timeline, ns().Metrics = nil, nil
		local text = AzerothThreatwarden.Diagnostics.Report()
		ns().Timeline, ns().Metrics = timeline, metrics
		contains(text, "== Timeline and replay ==\nnot opened since the login")
		contains(text, "== Analytics and export ==\nnot opened since the login")
	end)

	it("says the sizes and the dates as the reports do", function()
		local W, R = ns().ReportWords, ns().Reports
		eq(W.SizeText(640), R.SizeText(640))
		eq(W.DateText(1764190000), R.DateText(1764190000))
		eq(W.UsageText({ count = 1, bytes = 2048, maxKB = 2048 }), R.UsageText({ count = 1, bytes = 2048, maxKB = 2048 }))
	end)
end)
