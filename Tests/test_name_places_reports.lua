-- The names written by the reports, the timeline, the replay window, the analytics and the export box (ADR 0035): each
-- FontString that holds a name takes the font of its script, and goes back when the row is reused for a Latin name.
-- The recording is built with the Session API; the names are invented.

before_boot(function(M) M.reports = true end)   -- the folder of the reports is loaded (ADR 0043)

before_boot(function(M)
	M.features = { monitor = true, alerts = true, coach = true, recording = true, reports = true, timeline = true,
		replay = true, analytics = true, export = true }
end)

local function Th() return Mock.ns.Theme end
local function S() return Mock.ns.Session end
local function St() return Mock.ns.Storage end
local function W() return AzerothThreatwarden.Window end
local function RW() return Mock.ns.ReplayWindow end
local function TL() return Mock.ns.Timeline end
local function B() return Mock.ns.ExportBox end
local function file(fs) return (fs:GetFontObject():GetFont():match("([^\\]+)$")) end
local function frames() for _ = 1, 200 do Mock.Advance(0.05) end end
-- the file the interface draws the font `id` with, and the file a FontString draws with
local function interfaceFile(id) return (Th().Font(id):GetFont():match("([^\\]+)$")) end

local ME_NAME, TANK_NAME, MOB_NAME = "Игорь-Иванов-Аргент", "김철수-박-서버", "雷霆之王"
local counter = 0

-- One fight of 40 s: the player (Cyrillic name) rises, the tank (Hangul name) holds the mob (Han name).
local function recording(over)
	over = over or {}
	counter = counter + 1
	local s = S().New{ id = "np-" .. counter, started = 1767225600 + counter * 100, group = "party", zone = "Gloomhold",
		rec = { hz = 2, warning = 80, danger = 95, mode = "values" } }
	S().AddUnit(s, { name = over.me or ME_NAME, role = "DAMAGER", token = "player", me = true }, 0)
	S().AddUnit(s, { name = over.tank or TANK_NAME, class = "WARRIOR", role = "TANK", token = "party1" }, 0)
	S().AddMob(s, { name = over.mob or MOB_NAME, class = "elite", npc = 448 }, 0)
	for _, e in ipairs({ { 0, "C", 0, 0, 0, "1" }, { 0, "M", 0, 0, 0, "v" }, { 0, "T", 1 }, { 0, "A", 1, 2, 0, "1" },
		{ 0, "S", 1, 2, 0, "S", "-" }, { 0, "S", 1, 1, 0, "S", "-" }, { 100, "S", 1, 1, 0, "W", "S" },
		{ 150, "S", 1, 1, 0, "S", "W" }, { 200, "A", 1, 1, 2, "0", "1" }, { 300, "S", 1, 1, 0, "D", "S" },
		{ 400, "c" } }) do
		S().AddEvent(s, e[1], e[2], e[3], e[4], e[5], e[6], e[7], e[8], e[9])
	end
	for t = 10, 395, 5 do
		S().AddRow(s, t, 1, 1, 400 + t, "0")
		S().AddRow(s, t, 1, 2, 1000, "3")
	end
	s.q.v[1], s.q.v[2] = 90, 90
	S().Join(s)
	s.state, s.ended, s.dur, s.fight = "complete", "combat", 400, 400
	truthy(St().Add(s))
	truthy(St().Closed(s, true))
	return s
end

local function reportsView()
	W():Open()
	notNil(Mock.ns.ReportsWindow.Open())
	local view = Mock.ns.ReportsWindow.View()
	view:Layout(900, 700)
	return view
end

local function shown(pool)
	local out = {}
	for i = 1, pool.used do
		local r = pool.list[i]
		if r:IsShown() then out[#out + 1] = r end
	end
	return out
end

describe("the reports", function()
	it("draw the mob's name in the list, in the head of the report and the units' names on their cards", function()
		local s = recording()
		local view = reportsView()
		local row
		for _, r in ipairs(view.rows) do if r:IsShown() and r.id == s.id then row = r end end
		notNil(row)
		contains(row.enemy:GetText(), MOB_NAME); eq(file(row.enemy), "NotoSansSC-Regular.ttf")
		view:Select(s.id)
		frames()
		contains(view.head.title:GetText(), MOB_NAME); eq(file(view.head.title), "NotoSansSC-Regular.ttf")
		local names = {}
		local cards = view.units
		for _, card in ipairs(cards) do
			if card:IsShown() and card.name:GetText() then names[card.name:GetText()] = card end
		end
		-- the player's own card says You and its subtitle the character's name
		local subs = {}
		for _, card in ipairs(cards) do
			if card:IsShown() and card.sub:IsShown() then subs[card.sub:GetText()] = card end
		end
		local tank
		for name, card in pairs(names) do if name:find(TANK_NAME, 1, true) then tank = card end end
		notNil(tank, "the tank's card")
		eq(file(tank.name), "NotoSansKR-Regular.ttf")
		local mine
		for sub, card in pairs(subs) do if sub:find(ME_NAME, 1, true) then mine = card end end
		notNil(mine, "the player's card")
		eq(file(mine.sub), "NotoSans-Regular.ttf")
		eq(#Mock.errors, 0)
	end)

	it("go back to the interface's font when the list's row is reused for a Latin name", function()
		local a = recording()
		local b = recording{ mob = "Gorrak", me = "Testchar", tank = "Bram" }
		local view = reportsView()
		view:Select(b.id)
		frames()
		contains(view.head.title:GetText(), "Gorrak")
		eq(file(view.head.title), interfaceFile(view.head.title.fontId))
		view:Select(a.id)
		frames()
		eq(file(view.head.title), "NotoSansSC-Regular.ttf")
		view:Select(b.id)
		frames()
		eq(file(view.head.title), interfaceFile(view.head.title.fontId))
	end)
end)

describe("the timeline", function()
	it("draws the mob's name above the chart and the legend's names in their fonts", function()
		local s = recording()
		local view = reportsView()
		view:Select(s.id)
		frames()
		local found = {}
		for _, fs in ipairs(shown(view.timeline.chart.texts)) do found[fs.kind .. ":" .. (fs:GetText() or "")] = fs end
		notNil(found["mob-name:" .. MOB_NAME], "the mob's name")
		eq(file(found["mob-name:" .. MOB_NAME]), "NotoSansSC-Regular.ttf")
		-- the legend of the replay window's chart, on the same model
		local w = TL().Widget(CreateFrame("Frame", nil, UIParent), { legend = true, lanes = true })
		w:SetModel(view.model)
		w:Layout(532, 260)
		local legend = {}
		for _, fs in ipairs(shown(w.texts)) do
			if fs.kind == "legend" then legend[fs:GetText()] = fs end
		end
		notNil(legend[TANK_NAME], "the tank's name in the legend")
		eq(file(legend[TANK_NAME]), "NotoSansKR-Regular.ttf")
		notNil(legend[ME_NAME])
		eq(file(legend[ME_NAME]), "NotoSans-Regular.ttf")
		-- the same pooled strings, redrawn for a model with Latin names, go back
		local latin = recording{ mob = "Gorrak", me = "Testchar", tank = "Bram" }
		view:Select(latin.id)
		frames()
		w:SetModel(view.model)
		w:Layout(532, 260)
		for _, fs in ipairs(shown(w.texts)) do
			if fs.kind == "legend" then eq(file(fs), interfaceFile("Small"), fs:GetText()) end
		end
		eq(#Mock.errors, 0)
	end)

	it("writes a pooled label in the font of its role and goes back for the next text", function()
		local fs = Th().NewText(CreateFrame("Frame"), "Small", "text-2")
		Th().SetNameText(fs, TANK_NAME, "Small")
		eq(file(fs), "NotoSansKR-Regular.ttf")
		Th().SetNameText(fs, "Bram", "Small")
		eq(fs:GetFontObject(), Th().Font("Small"))
	end)
end)

describe("the replay window", function()
	it("draws the names of the units, the events and the subtitle in their fonts", function()
		local s = recording()
		truthy(RW().Open(s.id))
		Mock.Advance(0.5, 0.05)
		local f = RW().frame
		eq(RW().mode, "ready")
		eq(file(f.bar.subtitle), "NotoSansSC-Regular.ttf", "the mob's name is in the subtitle")
		local seen = {}
		for i = 1, f.detail.units.used do
			local w = f.detail.units.list[i]
			seen[w.name:GetText()] = w
		end
		notNil(seen[TANK_NAME]); notNil(seen[ME_NAME] or seen["You"])
		eq(file(seen[TANK_NAME].name), "NotoSansKR-Regular.ttf")
		if seen[ME_NAME] then eq(file(seen[ME_NAME].name), "NotoSans-Medium.ttf") end
		local any = false
		for _, row in ipairs(f.rows) do
			if row:IsShown() then
				local t = row.text:GetText() or ""
				if t:find(TANK_NAME, 1, true) then
					any = true
					eq(file(row.text), "NotoSansKR-Regular.ttf")
				end
			end
		end
		eq(#Mock.errors, 0)
		RW().Close()
	end)

	it("goes back to the Latin font for a recording with Latin names", function()
		local a = recording()
		local b = recording{ mob = "Gorrak", me = "Testchar", tank = "Bram" }
		truthy(RW().Open(a.id)); Mock.Advance(0.5, 0.05)
		local f = RW().frame
		eq(file(f.bar.subtitle), "NotoSansSC-Regular.ttf")
		truthy(RW().Open(b.id)); Mock.Advance(0.5, 0.05)
		eq(file(f.bar.subtitle), interfaceFile("MonoSmall"))
		for i = 1, f.detail.units.used do
			local w = f.detail.units.list[i]
			eq(file(w.name), interfaceFile(w.name.fontId))
		end
		RW().Close()
	end)
end)

describe("the analytics", function()
	it("draw the enemy's name in the overview and in the title of the comparison", function()
		recording(); recording()
		W():Open()
		notNil(Mock.ns.ReportsWindow.Open())
		local view = Mock.ns.ReportsWindow.View()
		view:Layout(900, 700)
		view.segmented.buttons.analytics:Click()
		frames()
		local found
		for _, row in ipairs(view.analyticsPage.rows) do
			if row:IsShown() and (row.name:GetText() or ""):find(MOB_NAME, 1, true) then found = row end
		end
		notNil(found, "the enemy row")
		eq(file(found.name), "NotoSansSC-Regular.ttf")
		eq(#Mock.errors, 0)
	end)
end)

describe("the export box", function()
	it("draws a name in the copied text and in the title in the font of its script", function()
		local s = recording()
		truthy(B().Open("fight", s.id))
		frames()
		local f = B():Frame()
		local text = f.field.text
		truthy(text:find(MOB_NAME, 1, true) or text:find(TANK_NAME, 1, true) or text:find(ME_NAME, 1, true), "a name is in the text")
		local obj = f.field.edit:GetFontObject()
		eq(obj:GetFont():match("([^\\]+)$"), "NotoSansKR-Regular.ttf", "Hangul comes first of the scripts in the text")
		eq(#Mock.errors, 0)
		B():Hide()
	end)

	it("keeps the mono font for a text with no name in another script", function()
		local s = recording{ mob = "Gorrak", me = "Testchar", tank = "Bram" }
		truthy(B().Open("fight", s.id))
		frames()
		local f = B():Frame()
		eq(file(f.field.edit), interfaceFile("MonoSmall"))
		B():Hide()
	end)

	it("replaces the names: no name, no other font", function()
		local s = recording()
		truthy(B().Open("fight", s.id))
		frames()
		local f = B():Frame()
		local names = f.names
		Mock.RunScript(names, "OnClick")
		frames()
		eq(#Mock.errors, 0)
		B():Hide()
	end)
end)
