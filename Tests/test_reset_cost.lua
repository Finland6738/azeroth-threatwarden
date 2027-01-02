-- The cheaper *Reset settings* (M24.2, SPEC-12 §3.2; SPEC-01 ARC-07). The frame budget itself is in
-- Tests/long/test_frame_budget.lua; here is what must not change with it: a repaint answers like a registration, the
-- look after a reset is the one of before the change in every theme, the Settings page is drawn once for one change of
-- the look and once for a reset, the Reports page redraws only what the recording settings show there, and a view that is
-- not on screen is never drawn.

before_boot(function(M)
	M.features = { monitor = true, alerts = true, coach = true, recording = true, reports = true, analytics = true,
		accessibility = true, profiles = true, rolesignals = false, zeroclutter = false }
	M.before21 = true
end)

local function A() return AzerothThreatwarden end
local function Th() return A().Theme end
local function C() return Mock.ns.Config end
local function W() return A().Window end
local function SW() return A().SettingsWindow end
local function L() return Mock.ns.L end

local function set(path, value) truthy(C():Set("account.settings." .. path, value), path) end

-- A closed recording of one pull, added to the store.
local function record(id)
	local S, St = Mock.ns.Session, Mock.ns.Storage
	local s = S.New{ id = id, started = 1767225600, group = "party", rec = { hz = 2, warning = 80, danger = 95 } }
	S.AddUnit(s, { name = "Testchar", role = "DAMAGER", token = "player", me = true }, 0)
	S.AddMob(s, { name = "Gorrak", class = "elite", npc = 448 }, 0)
	S.AddEvent(s, 0, "T", 1)
	S.AddRow(s, 10, 1, 1, 400, "0")
	s.q.v[1], s.q.v[2] = 80, 80
	S.Join(s)
	s.state, s.ended, s.dur, s.fight = "complete", "combat", 400, 400
	truthy(St.Add(s))
	St.Closed(s, true)
end

local function reportsTab()
	W():Open()
	notNil(Mock.ns.ReportsWindow.Open())
	return Mock.ns.ReportsWindow.View()
end

local function settingsView()
	truthy(SW().Open("settings"))
	return SW().View()
end

-- How many times `name` of `view` runs from now on.
local function counting(view, name)
	local count = { n = 0 }
	local original = view[name]
	view[name] = function(...)
		count.n = count.n + 1
		return original(...)
	end
	return count
end

---------------------------------------------------------------------------------------------------------------------
-- The look
---------------------------------------------------------------------------------------------------------------------
-- Every colour of every widget under UIParent, by widget.
local function colours()
	local out = {}
	local function text(colour)
		return type(colour) == "table" and table.concat(colour, " ") or tostring(colour)
	end
	local function walk(w)
		out[w] = { text(Mock.Fill(w)), text(Mock.Look(w).vertexColor), text(Mock.Look(w).textColor) }
		for _, child in ipairs(Mock.Parts(w)) do walk(child) end
	end
	walk(UIParent)
	return out
end

-- `skip`: widgets whose colour says something new after a reset (the status line of a card, "Settings reset.").
local function sameColours(before, after, skip)
	local compared = 0
	for w, was in pairs(before) do
		local now = after[w]
		if now and not skip[w] then
			compared = compared + 1
			deepEq(now, was, "the colours of " .. tostring(w:GetObjectType()))
		end
	end
	truthy(compared > 200, "widgets compared: " .. compared)
end

local function rgba(r, g, b, a) return ("%.6f %.6f %.6f %.6f"):format(r, g, b, a) end

describe("a repaint", function()
	-- Theme.Apply keeps each answer for the whole repaint: it must answer as the registration of a region does, the alpha
	-- of each region included, and keep nothing for the next repaint.
	it("colours every region like a new one, in every theme and palette", function()
		local holder = CreateFrame("Frame", nil, UIParent)
		local cases = {}
		local function add(kind, token, alpha)
			local region = holder:CreateTexture(nil, "ARTWORK")
			local call = kind == "fill" and Th().Fill or Th().Tint
			call(region, token, alpha)
			cases[#cases + 1] = { region = region, kind = kind, token = token, alpha = alpha }
		end
		for _, token in ipairs({ "bg", "text-1", "accent", "state-danger", "nope" }) do
			add("fill", token)
			add("fill", token, 0.25)
			add("tint", token, 0.5)
			add("tint", token)
		end
		add("fill", nil)                 -- a typo that names nothing is magenta, in a repaint too
		local function check(theme)
			for _, case in ipairs(cases) do
				local r, g, b, a = Th().Color(case.token, theme)
				local want = rgba(r, g, b, (a or 1) * (case.alpha or 1))
				local got
				if case.kind == "fill" then got = Mock.Fill(case.region) else got = Mock.Look(case.region).vertexColor end
				eq(rgba(unpack(got)), want, theme .. " " .. case.kind .. " " .. tostring(case.token) .. " " .. tostring(case.alpha))
			end
		end
		for _, palette in ipairs({ "standard", "redgreen" }) do
			set("palette", palette)
			for _, theme in ipairs({ "aurora", "warden", "nebula", "aurora" }) do
				truthy(Th().Apply(theme))
				check(theme)
			end
		end
		eq(Th().applyFailures or 0, 0)
	end)
end)

describe("the look after Reset settings", function()
	for _, theme in ipairs({ "nebula", "aurora", "warden" }) do
		it("is the one of before the change, from " .. theme, function()
			record("r-1")
			local reports = reportsTab()
			reports:Select("r-1")
			local f = settingsView().settings
			local before = colours()

			set("theme", theme)
			set("palette", "redgreen")
			set("marks", "text")
			set("activeColour", "teal")
			set("recording.maxKB", 8192)
			f.reset:Click()
			f.reset:Click()

			eq(Th().Current(), "nebula")
			local skip = {}
			for _, card in ipairs(f.cards) do
				if card.status then skip[card.status] = true end
			end
			sameColours(before, colours(), skip)
			-- and after one more repaint, which starts from what the registrations say
			truthy(Th().Apply())
			sameColours(before, colours(), skip)
		end)
	end
end)

---------------------------------------------------------------------------------------------------------------------
-- The Settings page
---------------------------------------------------------------------------------------------------------------------
describe("the Settings page", function()
	it("is drawn once for one change of the look, and once without a change of a setting", function()
		local view = settingsView()
		local drawn = counting(view, "Refresh")
		set("theme", "aurora")
		eq(drawn.n, 1)
		eq(view.settings.theme.control:Active(), "aurora")
		set("palette", "redgreen")
		eq(drawn.n, 2)
		truthy(Th().Apply())
		eq(drawn.n, 3, "a repaint that no setting asked for draws the page too")
	end)

	it("is drawn once when the settings are reset, from the button and from the call", function()
		set("theme", "aurora")
		set("monitor.warning", 60)
		set("recording.maxKB", 8192)
		local view = settingsView()
		local f = view.settings
		local drawn = counting(view, "Refresh")
		f.reset:Click()
		f.reset:Click()
		eq(drawn.n, 1)
		eq(f.theme.control:Active(), "nebula")
		eq(f.reset:GetLabel(), L().SET_RESET_BUTTON)
		truthy(f.reset.armed == false)
		eq(C():Get("account.settings.recording.maxKB"), 2048)

		-- a second reset, with nothing left to change, still says so and leaves the same page
		f.reset:Click()
		f.reset:Click()
		eq(drawn.n, 2)
		eq(f.theme.control:Active(), "nebula")

		set("theme", "warden")
		drawn.n = 0
		truthy(C():ResetSettings())
		eq(drawn.n, 1)
		eq(f.theme.control:Active(), "nebula")
	end)

	it("is not drawn when it is not on screen", function()
		local view = settingsView()
		set("theme", "aurora")
		SW().Close()
		local drawn = counting(view, "Refresh")
		set("theme", "warden")
		truthy(C():ResetSettings())
		eq(drawn.n, 0)
		truthy(SW().Open("settings"))
		eq(view.settings.theme.control:Active(), "nebula")
	end)

	it("is drawn again after a reset that failed", function()
		local view = settingsView()
		local f = view.settings
		local real = Mock.ns.Profiles.ResetSettings
		Mock.ns.Profiles.ResetSettings = function() error("boom") end
		f.reset:Click()
		f.reset:Click()
		contains(Mock.errors[1].message, "boom")
		for i = #Mock.errors, 1, -1 do Mock.errors[i] = nil end
		Mock.ns.Profiles.ResetSettings = real
		falsy(Mock.ns.Settings.holding)
		local drawn = counting(view, "Refresh")
		set("theme", "aurora")
		eq(drawn.n, 1)
	end)
end)

---------------------------------------------------------------------------------------------------------------------
-- The Reports page
---------------------------------------------------------------------------------------------------------------------
describe("the Reports page after a change of the recording settings", function()
	it("updates the use of the store without drawing the report again", function()
		record("r-1")
		local view = reportsTab()
		view:Select("r-1")
		set("recording.maxKB", 8192)
		matches(view.usage:GetText(), "of 8 MB$")
		local drawn = counting(view, "Refresh")
		truthy(C():ResetSettings())
		eq(drawn.n, 0, "the list and the report do not read the recording settings")
		matches(view.usage:GetText(), "^1 recording · about %d+ KB of 2 MB$")
		eq(view.usage:GetText(), Mock.ns.Reports.UsageText(Mock.ns.Storage.Usage()))
		truthy(view.report:IsShown())
		truthy(C():ResetSettings())
		matches(view.usage:GetText(), "of 2 MB$")
	end)

	it("updates why an empty list is empty", function()
		set("recording.enabled", false)
		local view = reportsTab()
		eq(view.emptyReason:GetText(), L().REPORTS_EMPTY_OFF)
		truthy(C():ResetSettings())
		eq(view.emptyReason:GetText(), L().REPORTS_EMPTY_GROUP)
	end)

	it("moves the use of the store under the selector when it no longer fits beside it", function()
		record("r-1")
		local view = reportsTab()
		local w = view.segmented:GetWidth() + 12 + view.usage:GetStringWidth() + 8 + view.usageMarker:GetWidth() + 2
			+ view:ButtonWidth()      -- *Delete all...* shares the row
		view:Layout(w, 600)
		falsy(view.usageBelow)
		local beside = select(5, view.usage:GetPoint(1))
		set("recording.maxKB", 512)                       -- "512 KB" is longer than "2 MB"
		truthy(view.usageBelow)
		truthy(select(5, view.usage:GetPoint(1)) < beside, "under the selector")
		truthy(C():ResetSettings())
		falsy(view.usageBelow)
		eq(select(5, view.usage:GetPoint(1)), beside)
	end)

	it("keeps the line of the Analytics page", function()
		record("r-1")
		local view = reportsTab()
		view:SetPage("analytics")
		local line = view.usage:GetText()
		set("recording.maxKB", 8192)
		eq(view.usage:GetText(), line)
		truthy(C():ResetSettings())
		eq(view.usage:GetText(), line)
		view:SetPage("recordings")
		matches(view.usage:GetText(), "of 2 MB$")
	end)

	it("is not drawn when it is not on screen, and is right when it is again", function()
		record("r-1")
		local view = reportsTab()
		set("recording.maxKB", 8192)
		Mock.ns.ReportsWindow.Close()
		local drawn, settings = counting(view, "Refresh"), counting(view, "RefreshSettings")
		truthy(C():ResetSettings())
		eq(drawn.n, 0)
		eq(settings.n, 0)
		Mock.ns.ReportsWindow.Open()
		matches(view.usage:GetText(), "of 2 MB$")
	end)
end)
