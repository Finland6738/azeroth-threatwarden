-- UI/ReportsWindow.lua (M18.11, SPEC-03 §4.11, ADR 0040): the Reports in a window of their own. The Monitor stays as it
-- is; the first place is beside it; place and size are kept per character; it never opens by itself.

before_boot(function(M)
	M.features = { zeroclutter = false, monitor = true, recording = true, reports = true }
end)

local function W() return AzerothThreatwarden.Window end
local function R() return AzerothThreatwarden.ReportsWindow end
local function Config() return AzerothThreatwarden.Config end
local function ui() return AzerothThreatwardenCharDB.ui end

local function place(f)
	local p, _, rel, x, y = f:GetPoint(1)
	return { p, rel, x, y }
end

-- left and top edge, from the top-left anchor the window uses
local function corner(f)
	local p = Mock.ns.Window.Geometry.CurrentPos(f)
	local sw, sh = Mock.ns.Window.Geometry.ScreenSize(f)
	return Mock.ns.Window.Rect(p, f:GetWidth(), f:GetHeight(), sw, sh)
end

local function monitorAt(x, y)
	truthy(Config():Set("char.ui.pos", { point = "TOPLEFT", relativePoint = "BOTTOMLEFT", x = x, y = y }))
end

local function monitor()
	local f = W():Frame()
	return { shown = W():IsShown(), size = { f:GetSize() }, place = place(f), pos = ui().pos, saved = ui().shown,
		height = ui().size.compact }
end

local function drag(f, x, y)
	Mock.RunScript(f.title, "OnDragStart", "LeftButton")
	if Mock.Moving(f) then
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
	end
	Mock.RunScript(f.title, "OnDragStop")
end

local function resize(f, w, h)
	Mock.RunScript(f.grip, "OnMouseDown", "LeftButton")
	if Mock.Sizing(f) then f:SetSize(w, h) end
	Mock.RunScript(f.grip, "OnMouseUp", "LeftButton")
end

describe("what deletes recordings (M18.11)", function()
	it("is written and edged in the red of the theme: Delete all, and the button of the question; Cancel is not", function()
		local ns = Mock.ns
		local St, S = ns.Storage, ns.Session
		local s = S.New{ id = "red-1", started = 1767225600, rec = {} }
		S.AddUnit(s, { name = "Testchar", token = "player", me = true }, 0)
		S.AddEvent(s, 0, "C", 0, 0, 0, "1")
		S.Join(s)
		s.state, s.ended, s.dur, s.fight = "complete", "combat", 100, 100
		St.Add(s)
		St.Closed(s, true)
		local R = AzerothThreatwarden.ReportsWindow
		R.Open()
		eq(R.View().deleteAll.style, "danger")
		R.View().deleteAll:Click()
		local d = ns.DeleteBox.Frame(R.frame)
		eq(d.confirm.style, "danger")
		eq(d.cancel.style, "ghost")
		local danger = ns.Widgets.BUTTON_STYLES.danger
		eq(danger.ink, "err")
		eq(danger.ring, "err")
	end)
end)

describe("the Reports window and the Monitor", function()
	it("leaves the Monitor as it is while it opens, moves, changes size and closes", function()
		monitorAt(100, 900)
		local before = monitor()
		local f = R().Open()
		notNil(f)
		deepEq(monitor(), before)
		drag(f, 500, 800)
		resize(f, 700, 600)
		deepEq(monitor(), before)
		f.title.close:Click()
		falsy(R().IsShown())
		deepEq(monitor(), before)
		truthy(AzerothThreatwarden.ThreatList.view:IsVisible())
		eq(#Mock.errors, 0)
	end)

	it("is not closed with the Monitor, nor by the Monitor's rules", function()
		R().Open()
		W():Close()
		truthy(R().IsShown())
		Mock.combat.Enter()
		truthy(R().IsShown(), "in combat it stays")
		Mock.combat.Leave()
		Mock.Advance(30)
		truthy(R().IsShown())
	end)

	it("is over the game at the Monitor's strata, with the Settings window above it", function()
		local f = R().Open()
		eq(f:GetName(), "AzerothThreatwardenReports")
		eq(f:GetFrameStrata(), "MEDIUM")
		f.title.gear:Click()
		truthy(AzerothThreatwarden.SettingsWindow.IsShown())
		ne(AzerothThreatwarden.SettingsWindow.frame:GetFrameStrata(), "MEDIUM")
		truthy(R().IsShown())
	end)

	it("opens and moves in a fight with nothing that taints", function()
		Mock.combat.Enter()
		local f = R().Open()
		drag(f, 40, 900)
		resize(f, 800, 500)
		R().Close()
		Mock.combat.Leave()
		deepEq(Mock.taint, {})
		eq(#Mock.errors, 0)
	end)
end)

describe("its first place", function()
	it("is beside the Monitor, on the right when the room is there, the tops aligned", function()
		monitorAt(100, 900)
		local f = R().Open()
		local left, top = corner(f)
		eq(left, 100 + 300 + 12)
		eq(top, 900)
		deepEq({ f:GetSize() }, { 960, 640 })
	end)

	it("is on the left when the Monitor is at the right", function()
		monitorAt(1600, 900)
		local f = R().Open()
		local left, top = corner(f)
		eq(left + f:GetWidth(), 1600 - 12)
		eq(top, 900)
	end)

	it("is as narrow as the room there, down to 480, and keeps that width unsaved", function()
		monitorAt(810, 900)        -- 798 points on each side
		local f = R().Open()
		eq(f:GetWidth(), 798)
		local left = corner(f)
		eq(left, 810 + 300 + 12)
		isNil(ui().reportsSize)
		isNil(ui().reportsPos)
	end)

	it("is in the middle when neither side has 480 points", function()
		UIParent:SetSize(1200, 800)
		monitorAt(450, 700)
		local f = R().Open()
		local left = corner(f)
		eq(left, (1200 - f:GetWidth()) / 2)
		UIParent:SetSize(1920, 1080)
	end)

	it("is in the middle with no Monitor on screen", function()
		W():Close()
		local f = R().Open()
		local left = corner(f)
		eq(left, (1920 - 960) / 2)
	end)

	it("is never larger than the screen, without saving what was cut", function()
		truthy(Config():Set("char.ui.reportsSize", { w = 1400, h = 900 }))
		W():Close()
		UIParent:SetSize(1024, 768)
		local f = R().Open()
		deepEq({ f:GetSize() }, { 1024, 768 })
		deepEq(ui().reportsSize, { w = 1400, h = 900 })
		UIParent:SetSize(1920, 1080)
	end)
end)

describe("its own place and size", function()
	it("are kept per character, within 480 x 420 and the largest size", function()
		local f = R().Open()
		drag(f, 40, 1000)
		resize(f, 700, 500)
		deepEq(ui().reportsSize, { w = 700, h = 500 })
		resize(f, 100, 100)
		deepEq(ui().reportsSize, { w = 480, h = 420 })
		resize(f, 9000, 9000)
		deepEq(ui().reportsSize, { w = 1600, h = 1200 })
		resize(f, 700, 500)
		local saved = ui().reportsPos
		notNil(saved)
		Mock.Reload()
		falsy(R().IsShown(), "never opens by itself")
		local again = R().Open()
		deepEq({ again:GetSize() }, { 700, 500 })
		deepEq(ui().reportsPos, saved)
		eq(#Mock.errors, 0)
	end)

	it("stays where it is at the next opening, wherever the Monitor went", function()
		local f = R().Open()
		drag(f, 40, 1000)
		R().Close()
		monitorAt(1000, 600)
		R().Open()
		local left, top = corner(f)
		eq(left, 40)
		eq(top, 1000)
	end)

	it("takes the lock and the scale of the Monitor", function()
		local f = R().Open()
		f.title.lock:Click()
		eq(ui().locked, true)
		truthy(W():IsLocked())
		falsy(f.grip:IsShown())
		local before = place(f)
		drag(f, 40, 1000)
		deepEq(place(f), before)
		f.title.lock:Click()
		truthy(Config():Set("char.ui.scale", 1.25))
		eq(f:GetScale(), 1.25)
	end)

	it("goes back with /atw reset, without opening", function()
		local f = R().Open()
		drag(f, 40, 1000)
		resize(f, 700, 500)
		R().Close()
		truthy(W():Reset())
		falsy(R().IsShown())
		isNil(ui().reportsPos)
		isNil(ui().reportsSize)
		R().Open()
		eq(f:GetHeight(), 640)
	end)

	it("never writes on read-only data", function()
		boot(function(M)
			M.features = { zeroclutter = false, monitor = true, recording = true, reports = true }
			M.saved = { AzerothThreatwardenCharDB = { schema = 99, ui = { shown = true } } }
		end)
		local f = R().Open()
		drag(f, 40, 1000)
		resize(f, 700, 500)
		deepEq(AzerothThreatwardenCharDB, { schema = 99, ui = { shown = true } })
		eq(#Mock.errors, 0)
	end)
end)

describe("a character that left the old Reports tab", function()
	before_boot(function(M)
		M.features = { zeroclutter = false, monitor = true, recording = true, reports = true }
		M.saved = { AzerothThreatwardenCharDB = { schema = 3, ui = { shown = true, lastTab = "reports" } } }
	end)

	it("finds the Monitor, and no Reports window until asked", function()
		truthy(W():IsShown())
		falsy(R().IsShown())
		isNil(R().frame)
		truthy(AzerothThreatwarden.ThreatList.view:IsVisible())
		eq(ui().lastTab, "reports", "the saved value stays")
		eq(#Mock.errors, 0)
	end)
end)

describe("with the reports off", function()
	before_boot(function(M) M.features = { zeroclutter = false, monitor = true, reports = false } end)

	it("is never built", function()
		isNil(R().Open())
		falsy(R().Toggle())
		isNil(R().frame)
		eq(#Mock.errors, 0)
	end)
end)

describe("Reports and the Monitor open when a fight starts", function()
	it("draws the rows of the list once, not once for every message of the store", function()
		R().Open()
		Mock.Advance(1)
		local view = R().View()
		local drawn, refresh = 0, view.Refresh
		view.Refresh = function(self) drawn = drawn + 1 return refresh(self) end
		local bus = Mock.ns.Bus
		bus.Emit("SESSIONS_CHANGED")
		bus.Emit("SESSION_STARTED")
		eq(drawn, 0, "not inside the message")
		Mock.Advance(1)
		eq(drawn, 1)
		view.Refresh = refresh
	end)
end)
