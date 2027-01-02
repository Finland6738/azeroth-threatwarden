-- UI/ReportsTable.lua (M18.12, SPEC-05 §3.6; ADR 0003): the table of the recordings: what each row says from the
-- header alone, unknown shown as unknown, the headers that sort, the four actions inside the row at every width, the
-- count of the rows on screen and the report in the same window.

before_boot(function(M) M.reports = true end)   -- the folder of the reports is loaded (ADR 0043)

local function ALL()
	return { zeroclutter = false, monitor = true, recording = true, reports = true, replay = true, timeline = true,
		analytics = true, export = true }
end
before_boot(function(M) M.features = ALL() end)

local function ns() return Mock.ns end
local function R() return AzerothThreatwarden.ReportsWindow end
local function View() return R().View() end
local function T() return View().list end
local function L() return Mock.ns.L end

local function record(id, o)
	local S, St = Mock.ns.Session, Mock.ns.Storage
	local s = S.New{ id = id, started = o.started, zone = o.zone, rec = {} }
	S.AddUnit(s, { name = "Testchar", token = "player", me = true }, 0)
	S.AddEvent(s, 0, "C", 0, 0, 0, "1")
	S.Join(s)
	s.state, s.ended, s.dur, s.fight = "complete", "combat", o.dur or 100, o.dur or 100
	St.Add(s)
	St.Closed(s, true)
	s.sum = o.sum
	return s
end

local function three()
	record("a", { started = 1000, zone = "Alpha", dur = 300, sum = { worst = "D", aggro = 2, valid = 40 } })
	record("b", { started = 2000, zone = "Beta", dur = 100, sum = { worst = "S", aggro = 0, valid = 90 } })
	record("c", { started = 3000, zone = "Gamma", dur = 200 })       -- nothing readable
end

local function order()
	local out = {}
	for _, row in ipairs(T().rows) do
		if row:IsShown() then out[#out + 1] = row.id end
	end
	return table.concat(out, " ")
end

local function open(width, height)
	R().Open()
	if width then
		R().frame:SetSize(width, height or 640)
		Mock.RunScript(R().frame, "OnSizeChanged", width, height or 640)
	end
	Mock.Advance(0.5)
end

local function head(key) return T().cols[key] end

describe("the table of the recordings", function()
	it("says what a recording holds, and unknown where it holds nothing", function()
		three()
		open()
		eq(order(), "c b a", "the newest first")
		local c, a = T().rows[1], T().rows[3]
		eq(c.aggro:GetText(), "–")
		eq(c.valid:GetText(), "–")
		eq(c.badge:GetState(), "unknown")
		truthy(c.badge.muted, "Unknown is quiet")
		eq(a.aggro:GetText(), "2")
		eq(a.valid:GetText(), "40 %")
		eq(a.badge:GetState(), "danger")
		falsy(a.badge.muted)
		eq(#Mock.errors, 0)
	end)

	it("says None where nothing was readable", function()
		record("z", { started = 1000, sum = { valid = 0 } })
		open()
		eq(T().rows[1].valid:GetText(), L().REPORTS_NONE)
	end)

	it("sorts by a header, again to reverse, with the unknown last", function()
		three()
		open()
		head("length"):Click()
		eq(order(), "a c b")
		head("length"):Click()
		eq(order(), "b c a")
		head("worst"):Click()
		eq(order(), "a b c")
		head("worst"):Click()
		eq(order(), "b a c", "unknown is last in both directions")
		head("aggro"):Click()
		eq(order(), "a b c")
		head("valid"):Click()
		eq(order(), "b a c")
		head("when"):Click()
		eq(order(), "c b a")
	end)

	it("deletes from the trash of a row, after the question", function()
		three()
		open()
		T().rows[1].actions.delete:Click()
		truthy(ns().DeleteBox.Frame(R().frame):IsShown())
		eq(#AzerothThreatwardenDB.sessions, 3)
	end)

	it("opens the report in the same window and goes back to the same place", function()
		for i = 1, 20 do record("s" .. i, { started = i * 100 }) end
		open(960, 420)
		T().bar:SetValue(3)
		local first = T().count:GetText()
		eq(T().rows[1].id, "s17")
		T().rows[2].actions.open:Click()
		Mock.Advance(2)
		falsy(T():IsShown())
		truthy(View().report:IsShown())
		truthy(View().back:IsShown())
		View().back:Click()
		truthy(T():IsShown())
		eq(T().count:GetText(), first)
	end)

	it("says which rows are on screen", function()
		for i = 1, 22 do record("s" .. i, { started = i * 100 }) end
		open(960, 640)
		truthy(T().count:GetText():match("^1.-%d+ of 22$"))
		truthy(T().bar:IsShown())
		T().bar:SetValue(100)
		truthy(T().count:GetText():match("22 of 22$"), "the last rows")
		eq(T().rows[1].id, "s" .. T().visible, "newest first, so the last page starts at this one")
	end)

	it("makes frames only for the rows on screen, whatever the number of recordings", function()
		for i = 1, 60 do record("s" .. i, { started = i * 100 }) end
		open(960, 640)
		truthy(#T().rows <= 14, "rows made: " .. #T().rows)
		eq(T().rows[1].id, "s60")
	end)

	it("shows the badges of a recording inside the first column", function()
		local s = record("a", { started = 1000, zone = "Alpha" })
		s.state = "interrupted"
		open(960, 640)
		local row = T().rows[1]
		truthy(row.pills[1]:IsShown())
		local _, _, _, x = row.pills[1]:GetPoint(1)
		local _, _, _, place = row.place:GetPoint(1)
		truthy(x + row.pills[1]:GetWidth() <= place, "over the place")
	end)

	-- the texts on screen under `w`, the title bar apart (it is the chrome every window shares): none under 12 pt
	local function small(w, out)
		if w == R().frame.title then return out end
		for _, r in ipairs({ w:GetRegions() }) do
			if r:GetObjectType() == "FontString" and r:IsVisible() and (r:GetText() or "") ~= "" then
				local _, size = r:GetFont()
				if not size and r:GetFontObject() then _, size = r:GetFontObject():GetFont() end
				if size and size < 12 then out[#out + 1] = ("%s (%d)"):format(r:GetText(), size) end
			end
		end
		for _, child in ipairs({ w:GetChildren() }) do small(child, out) end
		return out
	end

	it("has no text under 12 pt, in the table and in a report", function()
		record("a", { started = 1000, zone = "Alpha", sum = { worst = "D", aggro = 2, valid = 40 } })
		open()
		eq(table.concat(small(R().frame, {}), ", "), "")
		T().rows[1].actions.open:Click()
		Mock.Advance(2)
		eq(table.concat(small(R().frame, {}), ", "), "")
	end)

	-- nothing of a row reaches under the actions, and the actions fit the row
	local function inside(width, scale)
		open(width, 500)
		local t = T()
		local actions = ns().ReportsTable.ActionsWidth()
		for key, c in pairs(t.cols) do
			if c:IsShown() then
				local _, _, _, x = c:GetPoint(1)
				truthy(x + c:GetWidth() <= t.head:GetWidth() - 14 - actions, key .. " header over the actions at " .. width)
			end
		end
		for _, row in ipairs(t.rows) do
			if row:IsShown() then
				local rowWidth = row:GetWidth()
				truthy(rowWidth <= width, "row wider than the window")
				truthy(rowWidth >= actions, "no room for the actions at " .. width)
				for _, name in ipairs({ "when", "date", "place", "enemy", "length", "badge", "aggro", "valid" }) do
					local part = row[name]
					if part:IsShown() then
						local _, _, _, x = part:GetPoint(1)
						local w = part:GetWidth()
						truthy(x + w <= rowWidth - actions,
							("%s reaches the actions at %d, scale %s: %d + %d > %d"):format(name, width, tostring(scale), x, w,
								rowWidth - actions))
					end
				end
				for _, p in ipairs(row.pills) do
					if p:IsShown() then
						local _, _, _, x = p:GetPoint(1)
						local _, _, _, first = row.when:GetPoint(1)
						truthy(x + p:GetWidth() <= first + row.when:GetWidth(), "a badge of the recording outside its column")
					end
				end
			end
		end
	end

	for _, locale in ipairs({ "enUS", "deDE", "ruRU", "elGR", "huHU", "plPL", "frFR", "fiFI", "esES", "jaJP" }) do
		it("keeps the four actions inside the row at every width and scale, " .. locale, function()
			boot(function(M) M.features = ALL(); M.player.locale = locale end)
			record("a", { started = 1000, zone = "A very long zone name that goes on and on", dur = 36000,
				sum = { worst = "U", aggro = 123, valid = 100 } })
			record("b", { started = 2000, sum = { worst = "D", aggro = 0, valid = 0 } })
			for _, scale in ipairs({ 0.5, 1, 2 }) do
				truthy(ns().Config:Set("char.ui.scale", scale))
				for _, width in ipairs({ 480, 640, 960 }) do inside(width, scale) end
			end
			eq(#Mock.errors, 0)
		end)
	end
end)
