-- *By place* (M18.13, SPEC-06 §2.3; ADR 0003): with no recording of a readable enemy, Analytics groups the fights by where
-- they were instead of showing "0 enemies" and an empty comparison.
local function ALL()
	return { zeroclutter = false, monitor = true, recording = true, reports = true, replay = true, timeline = true,
		analytics = true, export = true }
end
before_boot(function(M) M.features = ALL() end)

local function ns() return Mock.ns end
local function L() return Mock.ns.L end
local function View() return AzerothThreatwarden.ReportsWindow.View() end

local function record(id, o)
	local S, St = Mock.ns.Session, Mock.ns.Storage
	local s = S.New{ id = id, started = o.started, zone = o.zone, rec = {} }
	S.AddUnit(s, { name = "Testchar", token = "player", me = true }, 0)
	if o.enemy then s.mobs = { { name = o.enemy, key = "npc:1" } } end
	S.AddEvent(s, 0, "C", 0, 0, 0, "1")
	S.Join(s)
	s.state, s.ended, s.dur, s.fight = "complete", "combat", o.dur or 100, o.dur or 100
	St.Add(s)
	St.Closed(s, true)
	s.sum = o.sum
	return s
end

local function analytics()
	AzerothThreatwarden.ReportsWindow.Open()
	View():SetPage("analytics")
	Mock.Advance(1)
	return View().analyticsPage
end

local function shown(page)
	local out = {}
	for _, row in ipairs(page.places.rows) do
		if row:IsShown() then out[#out + 1] = row end
	end
	return out
end

describe("the places of the fights", function()
	it("replace the enemies and the comparison when no enemy has a readable name", function()
		record("a", { started = 1000, zone = "Alpha", dur = 600, sum = { worst = "D" } })
		record("b", { started = 2000, zone = "Alpha", dur = 400 })
		record("c", { started = 3000, zone = "Beta", dur = 1000, sum = { worst = "S" } })
		local page = analytics()
		truthy(page.places:IsShown())
		local rows = shown(page)
		eq(#rows, 2)
		eq(rows[1].name:GetText(), "Beta", "the most recent place first")
		eq(rows[2].name:GetText(), "Alpha")
		contains(rows[2].states:GetText(), L().STATE_DANGER .. ": 1")
		contains(rows[2].states:GetText(), L().STATE_UNKNOWN .. ": 1")
		contains(View().usage:GetText(), L().ANALYTICS_PLACES_COUNT:format(2))
		eq(#Mock.errors, 0)
	end)

	it("says unknown for a fight with no zone", function()
		record("a", { started = 1000 })
		eq(shown(analytics())[1].name:GetText(), L().REPORTS_ZONE_UNKNOWN)
	end)

	it("gives the enemies back as soon as one has a readable name", function()
		record("a", { started = 1000, zone = "Alpha" })
		local page = analytics()
		truthy(page.places:IsShown())
		record("b", { started = 2000, zone = "Alpha", enemy = "Gorrak", sum = { mob = 1, worst = "S" } })
		page:Refresh()
		falsy(page.places:IsShown())
		eq(#Mock.errors, 0)
	end)
end)
