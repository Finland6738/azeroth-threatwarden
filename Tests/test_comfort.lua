-- Window comfort (M8.4b, SPEC-03 §4.6-§4.8): *Auto height* of the Monitor window (it follows the rows between the fewest
-- and the player's most, grows at once, shrinks after a delay or out of combat, keeps its top edge and stays on the
-- screen, gives way to the grip), the *Last fight* button of the footer, and the menu of the minimap button and the
-- Addon Compartment (the addon's own frame: nothing that taints). Fight scripts: Tests/lib/fight.lua.

-- Written for the layout without zero-clutter (on from v0.9.0): these tests turn it off; its own groups turn it on.
before_boot(function(M) M.features = { zeroclutter = false, monitor = true, multitarget = false } end)

local function W() return Mock.ns.Window end
local function F() return W():Frame() end
local function TL() return Mock.ns.ThreatList end
local function V() return TL().view end
local function L() return Mock.ns.L end
local function Config() return Mock.ns.Config end
local function Menu() return Mock.ns.Widgets.Menu end
local function Tip() return Mock.ns.Widgets.Tooltip end
local function St() return Mock.ns.Storage end
local function ui() return AzerothThreatwardenCharDB.ui end
local function set(path, value) truthy(Config():Set(path, value)) end

-- The height of the compact window for `rows` rows with the Coach strip and no pull bar: title and tabs 52, margins 6,
-- header 34, strip 18, list header 14, footer 16, 20 a row.
local function H(rows) return 140 + 20 * rows end

local function height() return F():GetHeight() end
local function point()
	local p, _, rel, x, y = F():GetPoint(1)
	return { p, rel, x, y }
end

local function drag(pos)
	local f = F()
	Mock.RunScript(f.titles.compact, "OnDragStart", "LeftButton")
	f:ClearAllPoints()
	f:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
	Mock.RunScript(f.titles.compact, "OnDragStop")
end

-- The grip pulled to a size; without one, clicked and released where it is.
local function grip(w, h)
	local f = F()
	Mock.RunScript(f.grip, "OnMouseDown", "LeftButton")
	if w then f:SetSize(w, h) end
	Mock.RunScript(f.grip, "OnMouseUp", "LeftButton")
end

local function shownRows()
	local n = 0
	for _, w in ipairs(V().widgets) do
		if w:IsShown() and w.data then n = n + 1 end
	end
	return n
end

-- The player, a tank, a healer and a rogue on one boss: four rows.
local function partyPull()
	local pull = Fight.new{
		player = { class = "MAGE", role = "DAMAGER", ranged = true },
		party = {
			{ key = "tank", role = "TANK", name = "Bram" },
			{ key = "healer", class = "PRIEST", role = "HEALER", name = "Sela" },
			{ key = "rogue", class = "ROGUE", role = "DAMAGER", name = "Kor" },
		},
		mobs = { { key = "boss", tokens = { "target" }, name = "Gorrak" } },
	}
	pull:at(0):start():threat("boss", "tank", 1000)
		:threat("boss", "player", { raw = 500, scaled = 40 })
		:threat("boss", "rogue", { raw = 300, scaled = 20 })
		:threat("boss", "healer", { raw = 100, scaled = 8 })
	return pull
end

-- A raid of `n` members and the player on one boss: n + 1 rows.
local function raidPull(n)
	local members = { { key = "m1", role = "TANK" } }
	for i = 2, n do members[i] = { key = "m" .. i, class = "ROGUE" } end
	local pull = Fight.new{ player = { class = "MAGE", role = "DAMAGER" }, raid = true, party = members,
		mobs = { { key = "boss", tokens = { "target" }, name = "Gorrak" } } }
	pull:at(0):start():threat("boss", "m1", 1000)
	for i = 2, n do pull:threat("boss", "m" .. i, { raw = i * 20, scaled = 10 + i }) end
	pull:threat("boss", "player", { raw = 10, scaled = 1 })
	return pull
end

-- Counts the changes of the window's height, running OnSizeChanged as the client does.
local function watchHeight()
	local f, seen = F(), {}
	local setHeight = f.SetHeight
	f.SetHeight = function(self, h)
		seen[#seen + 1] = h
		setHeight(self, h)
		Mock.RunScript(self, "OnSizeChanged", self:GetWidth(), h)
	end
	return seen
end

describe("Auto height: the rows", function()
	it("is on by default, ten rows at most, per character", function()
		eq(ui().autoHeight, true)
		eq(ui().maxRows, 10)
		eq(Config().WINDOW_DEFAULTS.maxRows, 10)
		deepEq(Config().ROWS, { min = 3, max = 25 })
		truthy(W():AutoHeight())
		eq(W():AutoRows(), 10)
	end)

	it("makes room for three rows at least, also with nothing to show", function()
		eq(height(), H(3))
		eq(F():GetWidth(), 300)
		truthy(V().message:IsShown())
	end)

	it("follows the units of the list, growing at once in combat", function()
		local pull = partyPull()
		pull:to(1)
		eq(height(), H(4))
		eq(shownRows(), 4)
		falsy(V().more:IsShown())
	end)

	it("stops at the player's most and keeps +N more beyond it", function()
		raidPull(14):to(1)
		eq(height(), H(10))
		eq(shownRows(), 9)
		truthy(V().more:IsShown())
		eq(V().more:GetText(), "+6 more")
		eq(#Mock.errors, 0)
	end)

	it("applies a new most at once, in combat too", function()
		raidPull(14):to(1)
		set("char.ui.maxRows", 25)
		eq(height(), H(15))
		eq(shownRows(), 15)
		falsy(V().more:IsShown())
		set("char.ui.maxRows", 5)
		eq(height(), H(5))
		eq(shownRows(), 4)
		eq(V().more:GetText(), "+11 more")
		set("char.ui.maxRows", 3)
		eq(height(), H(3))
	end)

	it("refuses a most outside 3 to 25 and puts a wrong saved one back", function()
		falsy(Config():Set("char.ui.maxRows", 2))
		falsy(Config():Set("char.ui.maxRows", 26))
		falsy(Config():Set("char.ui.maxRows", 4.5))
		boot(function(M)
			M.saved = { AzerothThreatwardenCharDB = { schema = 3, ui = { maxRows = 99, autoHeight = "yes" } } }
		end)
		eq(ui().maxRows, 10)
		eq(ui().autoHeight, true)
	end)

	it("counts the header's notice and works without the strip", function()
		local pull = partyPull()
		pull:at(0.1):drop("boss", "player")
		pull:to(6)
		truthy(V().notice:IsShown())
		eq(height(), H(3) + TL().NOTICE_HEIGHT)
		set("account.settings.coach.enabled", false)
		set("account.settings.alerts.window", false)
		pull:to(10)
		eq(height(), H(3) + TL().NOTICE_HEIGHT - Mock.ns.CoachStrip.HEIGHT)
		truthy(V().listHead:IsShown())
	end)
end)

describe("Auto height: no jitter", function()
	it("shrinks only after two seconds in combat", function()
		eq(W().SHRINK_DELAY, 2)
		local pull = partyPull()
		pull:to(1)
		pull:at(2):drop("boss", "healer")
		pull:to(3)
		eq(shownRows(), 3)
		eq(height(), H(4), "still waiting")
		pull:to(6)
		eq(height(), H(3))
	end)

	it("does not move when a unit leaves and comes back", function()
		local pull = partyPull()
		pull:to(1)
		local seen = watchHeight()
		pull:at(2):drop("boss", "healer")
		pull:at(3):threat("boss", "healer", { raw = 100, scaled = 8 })
		pull:to(8)
		eq(shownRows(), 4)
		deepEq(seen, {})
		eq(height(), H(4))
	end)

	it("shrinks at once when the fight ends", function()
		local pull = partyPull()
		pull:to(1)
		pull:at(2):drop("boss", "healer")
		pull:to(3)
		eq(height(), H(4))
		Mock.combat.Leave()
		eq(height(), H(3))
	end)

	it("lays itself out once per change, also when the client reports every new size", function()
		local seen = watchHeight()
		local pull = raidPull(14)
		pull:to(1)
		local updates, redraws = 0, V().redraws
		Mock.ns.Bus.On("THREAT_UPDATED", function() updates = updates + 1 end)
		pull:to(3)
		eq(V().redraws - redraws, updates, "one draw per update, the size unchanged")
		deepEq(seen, { H(10) })
		eq(#Mock.errors, 0)
	end)

	it("does no layout work in the frames between two readings (M8.6)", function()
		local pull = partyPull()
		pull:to(1)
		Mock.ns.Scheduler.Stop("threat")      -- no reading comes: nothing may be laid out again
		Mock.Advance(1)
		local redraws, seen, fits = V().redraws, watchHeight(), 0
		local fit = W().FitMonitor
		W().FitMonitor = function(...) fits = fits + 1 return fit(...) end
		for _ = 1, 100 do Mock.Advance(0.02, 0.02) end
		eq(V().redraws, redraws)
		eq(fits, 0)
		deepEq(seen, {})
		isNil(F():GetScript("OnUpdate"))
		isNil(V():GetScript("OnUpdate"))
		eq(#Mock.errors, 0)
	end)

	it("fits at once when the window is shown again", function()
		local pull = partyPull()
		pull:to(1)
		W():Close()
		pull:at(2):drop("boss", "healer")
		pull:to(3)
		W():Open()
		eq(height(), H(3))
	end)
end)

describe("Auto height: the place", function()
	it("keeps the top edge and grows downward", function()
		drag({ "TOPLEFT", "BOTTOMLEFT", 100, 900 })
		raidPull(14):to(1)
		eq(height(), H(10))
		deepEq(point(), { "TOPLEFT", "BOTTOMLEFT", 100, 900 })
		deepEq(ui().pos, { point = "TOPLEFT", relativePoint = "BOTTOMLEFT", x = 100, y = 900 })
	end)

	it("stays on the screen and goes back to its place when lower again", function()
		drag({ "TOPLEFT", "BOTTOMLEFT", 100, 205 })
		deepEq(point(), { "TOPLEFT", "BOTTOMLEFT", 100, 205 })
		local pull = partyPull()
		pull:to(1)
		deepEq(point(), { "TOPLEFT", "BOTTOMLEFT", 100, H(4) }, "pushed up by the edge")
		pull:at(2):drop("boss", "healer")
		pull:to(6)
		deepEq(point(), { "TOPLEFT", "BOTTOMLEFT", 100, 205 })
		eq(ui().pos.y, 205, "never rewritten")
	end)

	it("saves a place given from another corner as the top-left one", function()
		drag({ "BOTTOMRIGHT", "BOTTOMRIGHT", -100, 300 })
		deepEq(ui().pos, { point = "TOPLEFT", relativePoint = "BOTTOMLEFT", x = 1920 - 100 - 300, y = 300 + H(3) })
		raidPull(14):to(1)
		eq(select(4, F():GetPoint(1)), 1520)
		eq(select(5, F():GetPoint(1)), math.max(300 + H(3), H(10)))
		Mock.Reload()
		eq(ui().pos.y, 300 + H(3))
	end)

	it("keeps the wide tabs at their own size and fits again on the way back", function()
		drag({ "TOPLEFT", "BOTTOMLEFT", 100, 900 })
		local pull = partyPull()
		pull:to(1)
		truthy(W():SelectTab("settings"))
		deepEq({ F():GetSize() }, { 560, 520 })
		deepEq(point(), { "TOPLEFT", "BOTTOMLEFT", 100, 900 })
		pull:to(2)
		deepEq({ F():GetSize() }, { 560, 520 })
		truthy(W():SelectTab("monitor"))
		deepEq({ F():GetSize() }, { 300, H(4) })
		deepEq(point(), { "TOPLEFT", "BOTTOMLEFT", 100, 900 })
		isNil(ui().size.compact)
	end)

	it("keeps the player's top through the wide tab when the edge had pushed it up", function()
		drag({ "TOPLEFT", "BOTTOMLEFT", 100, 700 })
		drag({ "TOPLEFT", "BOTTOMLEFT", 100, 205 })
		raidPull(14):to(1)
		eq(select(5, F():GetPoint(1)), H(10))
		truthy(W():SelectTab("settings"))
		truthy(W():SelectTab("monitor"))
		eq(height(), H(10))
	end)

	it("resizes in combat without anything that taints", function()
		raidPull(14):to(1)
		truthy(Mock.ns.addon.inCombat)
		set("char.ui.maxRows", 20)
		eq(height(), H(15))
		deepEq(Mock.taint, {})
		eq(#Mock.errors, 0)
	end)
end)

describe("Auto height: the grip, reset and the setting", function()
	it("is turned off by a resize from the grip, which keeps the size given", function()
		local pull = partyPull()
		pull:to(1)
		grip(360, 400)
		eq(ui().autoHeight, false)
		deepEq(ui().size.compact, { w = 360, h = 400 })
		falsy(W():AutoHeight())
		isNil(W():AutoRows())
		pull:to(2)
		deepEq({ F():GetSize() }, { 360, 400 })
		Mock.Reload()
		eq(ui().autoHeight, false)
		deepEq({ F():GetSize() }, { 360, 400 })
	end)

	it("stays on when the grip is only clicked", function()
		grip()
		eq(ui().autoHeight, true)
		isNil(ui().size.compact)
		eq(height(), H(3))
	end)

	it("does not draw more than its most while the grip is held", function()
		local pull = raidPull(14)
		pull:to(1)
		Mock.RunScript(F().grip, "OnMouseDown", "LeftButton")
		isNil(W():AutoRows())
		F():SetSize(300, 500)
		Mock.RunScript(F(), "OnSizeChanged", 300, 500)
		pull:to(2)
		eq(height(), 500, "the grip is not fought")
		eq(shownRows(), 15)
		Mock.RunScript(F().grip, "OnMouseUp", "LeftButton")
		eq(ui().autoHeight, false)
	end)

	it("is turned on again by /atw reset, which keeps the most", function()
		set("char.ui.maxRows", 6)
		grip(360, 400)
		Mock.ns.Commands.Run("reset")
		eq(ui().autoHeight, true)
		eq(ui().maxRows, 6)
		isNil(ui().size.compact)
		deepEq({ F():GetSize() }, { 300, H(3) })
	end)

	it("is turned on and off by the setting: the width stays, off the size given last comes back", function()
		local pull = partyPull()
		pull:to(1)
		grip(360, 400)
		set("char.ui.autoHeight", true)
		deepEq({ F():GetSize() }, { 360, H(4) })
		set("char.ui.autoHeight", false)
		deepEq({ F():GetSize() }, { 360, 400 })
		pull:to(2)
		eq(height(), 400)
	end)

	it("lasts for the session when the grip turns it off on read-only data", function()
		boot(function(M) M.saved = { AzerothThreatwardenCharDB = { schema = 9 } } end)
		eq(height(), H(3))
		grip(360, 400)
		falsy(W():AutoHeight())
		deepEq({ F():GetSize() }, { 360, 400 })
		isNil(AzerothThreatwardenCharDB.ui)
		W():Close()
		W():Open()
		falsy(W():AutoHeight())
	end)

	it("has its switch and its slider in the Window card", function()
		W():OpenPage("settings")
		local f = F().pages.settings.view.settings
		truthy(f.autoHeight.control:IsOn())
		eq(f.maxRows.value:GetText(), "10")
		f.autoHeight.control:Click()
		eq(ui().autoHeight, false)
		falsy(f.autoHeight.control:IsOn())
		deepEq({ F():GetSize() }, { 560, 520 }, "the wide tab keeps its size")
		truthy(W():SelectTab("monitor"))
		deepEq({ F():GetSize() }, { 300, 220 })
		truthy(W():SelectTab("settings"))
		Mock.RunScript(f.maxRows.slider, "OnMouseDown")
		f.maxRows.slider:SetValue(18)
		Mock.RunScript(f.maxRows.slider, "OnMouseUp")
		eq(ui().maxRows, 18)
		f.resetWindow:Click()
		eq(ui().autoHeight, true)
		truthy(f.autoHeight.control:IsOn())
	end)

	it("has no setting with the monitor switched off", function()
		boot(function(M) M.features = { zeroclutter = false, monitor = false } end)
		W():OpenPage("settings")
		isNil(F().pages.settings.view.settings.autoHeight)
		eq(height(), 520)
		truthy(W():SelectTab("monitor"))
		eq(height(), 220)
	end)
end)

describe("Auto height: the Dungeon Focus", function()
	before_boot(function(M) M.features = { zeroclutter = false, monitor = true, multitarget = true, recording = false } end)

	it("follows the mobs of the open list", function()
		local mobs = { { key = "boss", tokens = { "target" } } }
		for i = 1, 5 do mobs[#mobs + 1] = { key = "m" .. i, tokens = { "nameplate" .. i } } end
		local pull = Fight.new{ player = { class = "MAGE", role = "DAMAGER" },
			party = { { key = "tank", role = "TANK" } }, mobs = mobs }
		pull:at(0):start():threat("boss", "tank", 1000):threat("boss", "player", { raw = 300, scaled = 30 })
		for i = 1, 5 do pull:threat("m" .. i, "tank", 1000) end
		pull:to(4)
		local bar = Mock.ns.FocusList.BAR_HEIGHT
		eq(height(), H(3) + bar)
		truthy(Mock.ns.FocusList.SetOpen(true))
		-- header, strip, pull bar, six mobs and the footer: the list header's room goes to the list
		local expected = H(6) - TL().LISTHEAD_HEIGHT + bar
		eq(height(), expected)
		eq(V().focus.shownRows, 6)
		falsy(V().focus.more:IsShown())
		pull:at(5):die("m5")
		pull:to(12)
		eq(V().focus.shownRows, 5)
		eq(height(), expected - TL().ROW_HEIGHT)
		set("char.ui.maxRows", 3)
		eq(height(), H(3) - TL().LISTHEAD_HEIGHT + bar)
		truthy(V().focus.more:IsShown())
		eq(#Mock.errors, 0)
	end)
end)

---------------------------------------------------------------------------------------------------------------------
-- Last fight and the menu
---------------------------------------------------------------------------------------------------------------------
-- A recorded fight of the party, finished (closed after the recorder's delay).
local function recordedFight()
	local pull = partyPull()
	pull:at(10):stop()
	pull:finish()
	Mock.Advance(6)
	return AzerothThreatwardenDB.sessions[#AzerothThreatwardenDB.sessions]
end

local function last() return V().last end

local function hover(frame)
	Mock.RunScript(frame, "OnEnter")
	local text = table.concat(Tip().Lines(), "\n")
	Mock.RunScript(frame, "OnLeave")
	return text
end

local function requests()
	local seen = {}
	Mock.ns.Bus.On("REPORT_REQUESTED", function(id) seen[#seen + 1] = id end)
	return seen
end

describe("the Last fight button (SPEC-03 §4.8)", function()
	it("is greyed without a recording, says why, and does nothing", function()
		truthy(last():IsShown())
		falsy(last().on)
		local text = hover(last())
		contains(text, "Last fight")
		contains(text, "No finished fight recorded yet.")
		contains(text, "Recording only in a group or an instance.")
		last():Click()
		eq(W():Tab(), "monitor")
	end)

	it("says that the fight being recorded is not finished yet", function()
		partyPull():to(6)
		notNil(select(1, St().List())[1])
		falsy(last().on)
		contains(hover(last()), "The fight being recorded is not finished yet.")
	end)

	it("opens the report of the latest finished fight", function()
		local s = recordedFight()
		truthy(last().on)
		contains(hover(last()), "Open the report of the last finished fight.")
		local seen = requests()
		last():Click()
		eq(W():Tab(), "reports")
		deepEq(seen, { s.id })
		eq(F().pages.reports.view.selected, s.id)
		eq(#Mock.errors, 0)
	end)

	it("takes the newest finished fight while another one is being recorded", function()
		local first = recordedFight()
		Mock.Advance(10)
		Mock.combat.Enter()
		Mock.Advance(6)
		eq(St().Latest(), first.id)
		eq(select(2, St().Latest()), true)
		truthy(last().on)
	end)

	it("is greyed again when the recordings go", function()
		recordedFight()
		truthy(St().DeleteAll())
		falsy(last().on)
	end)

	it("reads the store on its events only, never per redraw", function()
		local pull = partyPull()
		pull:to(2)
		local calls, latest = 0, St().Latest
		St().Latest = function(...) calls = calls + 1 return latest(...) end
		pull:to(8)
		eq(calls, 0)
	end)

	it("is greyed with the reason while the reports are switched off", function()
		boot(function(M) M.features = { zeroclutter = false, monitor = true, reports = false } end)
		falsy(last().on)
		contains(hover(last()), "This arrives in v0.4.0.")
		last():Click()
		eq(W():Tab(), "monitor")
		eq(#Mock.errors, 0)
	end)

	it("shows its words where the footer has room, an icon where it does not", function()
		set("char.ui.autoHeight", false)
		recordedFight()
		V():Layout(600, 220)
		truthy(last().label:IsShown())
		falsy(last().icon:IsShown())
		eq(last().label:GetText(), "Last fight")
		falsy(V().footerCut)
	end)

	it("keeps clear of the grip", function()
		local p, rel, relPoint, x = last():GetPoint(1)
		eq(p, "RIGHT")
		eq(relPoint, "RIGHT")
		truthy(-x >= F().grip:GetWidth() + 3 - TL().PAD_X, "past the grip's corner")
		notNil(rel)
	end)
end)

describe("the Last fight button: the room of the footer", function()
	it("gives way to the text of a live fight in a narrow window, which the tooltip then says", function()
		set("char.ui.autoHeight", false)
		partyPull():to(3)
		V():Layout(220, 220)
		falsy(last().label:IsShown())
		truthy(last().icon:IsShown())
		eq(last():GetWidth(), TL().LAST_ICON_WIDTH)
		truthy(V().footerCut)
		contains(hover(V().footer), "s ago · ")
		V():Layout(600, 220)
		truthy(last().label:IsShown())
		falsy(V().footerCut)
	end)

	it("follows the marks: words only keeps the words, icons only the icon", function()
		set("char.ui.autoHeight", false)
		boot(function(M) M.features = { zeroclutter = false, monitor = true, multitarget = false, accessibility = true } end)
		set("char.ui.autoHeight", false)
		partyPull():to(3)
		V():Layout(220, 220)
		set("account.settings.marks", "text")
		Mock.Advance(1)
		truthy(last().label:IsShown())
		set("account.settings.marks", "icons")
		Mock.Advance(1)
		V():Layout(600, 220)
		truthy(last().icon:IsShown())
		falsy(last().label:IsShown())
	end)
end)

---------------------------------------------------------------------------------------------------------------------
local function icon() return LibStub("LibDBIcon-1.0") end
local function button() return icon():GetMinimapButton("AzerothThreatwarden") end

local function entries()
	local out = {}
	for _, row in ipairs(Menu().frame.rows) do
		if row:IsShown() then out[#out + 1] = row end
	end
	return out
end

local function openMenu()
	button():Click("RightButton")
	return entries()
end

describe("the menu of the minimap button (SPEC-03 §4.6)", function()
	it("has Monitor, Last report, Last replay and Settings, in the addon's own frame", function()
		local rows = openMenu()
		eq(#rows, 4)
		eq(rows[1].label:GetText(), "Monitor")
		eq(rows[2].label:GetText(), "Last report")
		eq(rows[3].label:GetText(), "Last replay")
		eq(rows[4].label:GetText(), "Settings")
		eq(Menu().frame:GetName(), "AzerothThreatwardenMenu")
		isNil(Menu().frame._template)
		deepEq(Mock.taint, {})
	end)

	it("greys what has no recording, says why on the entry and ignores its click", function()
		local rows = openMenu()
		for _, i in ipairs({ 2, 3 }) do
			truthy(rows[i].item.disabled)
			Mock.RunScript(rows[i], "OnEnter")
			local text = table.concat(Tip().Lines(), "\n")
			contains(text, "No finished fight recorded yet.")
			Mock.RunScript(rows[i], "OnLeave")
			falsy(Tip().IsShown())
			rows[i]:Click()
			truthy(Menu().IsOpen(), "a greyed entry keeps the menu")
		end
		falsy(rows[1].item.disabled)
		falsy(rows[4].item.disabled)
	end)

	it("opens the Monitor and Settings", function()
		W():Close()
		openMenu()[1]:Click()
		falsy(Menu().IsOpen())
		truthy(W():IsShown())
		eq(W():Tab(), "monitor")
		openMenu()[4]:Click()
		eq(W():Tab(), "settings")
		openMenu()[1]:Click()
		eq(W():Tab(), "monitor")
	end)

	it("opens the report and the replay of the latest finished fight", function()
		local s = recordedFight()
		local seen, replays = requests(), {}
		Mock.ns.Bus.On("REPLAY_REQUESTED", function(id) replays[#replays + 1] = id end)
		W():Close()
		openMenu()[2]:Click()
		truthy(W():IsShown())
		eq(W():Tab(), "reports")
		deepEq(seen, { s.id })
		openMenu()[3]:Click()
		deepEq(replays, { s.id })
		Mock.Advance(2)
		truthy(Mock.ns.ReplayWindow.IsShown())
		eq(Mock.ns.ReplayWindow.id, s.id)
		deepEq(Mock.taint, {})
		eq(#Mock.errors, 0)
	end)

	it("greys the report or the replay of a part switched off, with the version it arrives in", function()
		boot(function(M) M.features = { zeroclutter = false, monitor = true, reports = false, timeline = false } end)
		local rows = openMenu()
		contains(table.concat(rows[2].item.tip, "\n"), "This arrives in v0.4.0.")
		contains(table.concat(rows[3].item.tip, "\n"), "This arrives in v0.5.0.")
		falsy(Mock.ns.Shortcuts.OpenReport("x"))
		falsy(Mock.ns.Shortcuts.OpenReplay("x"))
	end)

	it("closes with a click elsewhere", function()
		openMenu()
		Menu().frame.catcher:Click()
		falsy(Menu().IsOpen())
		falsy(Tip().IsShown())
	end)

	it("opens at the pointer from the Addon Compartment", function()
		Mock.cursor.x, Mock.cursor.y = 500, 600
		AzerothThreatwarden_OnAddonCompartmentClick("AzerothThreatwarden", "RightButton")
		truthy(Menu().IsOpen())
		local scale = UIParent:GetEffectiveScale()
		local p, rel, relPoint, x, y = Menu().frame:GetPoint(1)
		eq(p, "TOPLEFT")
		eq(rel, UIParent)
		eq(relPoint, "BOTTOMLEFT")
		eq(x, 500 / scale)
		eq(y, 600 / scale)
		eq(#entries(), 4)
	end)

	it("opens in the middle when the client cannot say where the pointer is", function()
		GetCursorPosition = nil
		AzerothThreatwarden_OnAddonCompartmentClick("AzerothThreatwarden", "RightButton")
		truthy(Menu().IsOpen())
		local _, _, _, x, y = Menu().frame:GetPoint(1)
		deepEq({ x, y }, { 960, 540 })
		eq(#Mock.errors, 0)
	end)

	it("speaks Italian", function()
		boot(function(M) M.player.locale = "itIT" end)
		local rows = openMenu()
		eq(rows[2].label:GetText(), "Ultimo report")
		eq(rows[3].label:GetText(), "Ultimo replay")
		contains(table.concat(rows[2].item.tip, "\n"), "Ancora nessuno scontro registrato e finito.")
		eq(last().label:GetText(), "Ultimo scontro")
	end)
end)

-- Zero-clutter (M9.3, SPEC-03 §7.3, ZC-05): the height with the parts of the minimal combat view out, the top edge kept,
-- no wait at the start and at the end of a fight, a part that comes back growing the window at once.
describe("Auto height: the minimal combat view", function()
	before_boot(function(M) M.features = { monitor = true, multitarget = false, zeroclutter = true } end)

	-- Title 28, margins 6, header 34, strip 18, 20 a row: no tabs, list header or footer.
	local function M(rows) return 86 + 20 * rows end

	it("fits the parts shown, at once at the start and at the end of a fight", function()
		drag({ "TOPLEFT", "BOTTOMLEFT", 100, 900 })
		local seen = watchHeight()
		local pull = raidPull(6)
		pull:to(1)
		eq(height(), M(7))
		deepEq(point(), { "TOPLEFT", "BOTTOMLEFT", 100, 900 })
		falsy(V().footer:IsShown())
		falsy(V().listHead:IsShown())
		eq(shownRows(), 7)
		Mock.combat.Leave()
		eq(height(), H(7), "everything back at once")
		deepEq(point(), { "TOPLEFT", "BOTTOMLEFT", 100, 900 })
		pull:at(2):start()
		pull:to(2)
		eq(height(), M(7), "no wait to get lower")
		eq(#Mock.errors, 0)
		deepEq(Mock.taint, {})
	end)

	it("keeps the rows waiting to shrink while the parts do not", function()
		local pull = raidPull(6)
		pull:to(1)
		pull:at(2):drop("boss", "m6")
		pull:to(2.5)
		eq(height(), M(7))
		pull:to(5)
		eq(height(), M(6))
	end)

	it("grows at once when a part comes back", function()
		local pull = raidPull(6)
		pull:to(1)
		eq(height(), M(7))
		truthy(Mock.ns.Clutter.Reveal())
		eq(height(), H(7))
		truthy(V().footer:IsShown())
		truthy(V().listHead:IsShown())
		eq(#Mock.errors, 0)
	end)

	it("gives the room to the rows with Auto height off", function()
		set("char.ui.autoHeight", false)
		local pull = raidPull(14)
		local before = shownRows()
		pull:to(1)
		eq(height(), 220)
		truthy(shownRows() > before)
		local minimal = shownRows()
		Mock.ns.Clutter.Reveal()
		truthy(shownRows() < minimal)
		eq(height(), 220)
	end)

	it("keeps the footer out while the readings are good, whatever the window does", function()
		local pull = partyPull()
		pull:to(2)
		falsy(V().footer:IsShown())
		W():Close()
		pull:to(8)
		W():Open()
		pull:to(10)
		falsy(V().footer:IsShown(), "old only because nobody asked")
		eq(Mock.ns.Clutter.counts.warning, 0)
	end)

	it("brings the footer back, at once and until the end, when it warns", function()
		local pull = partyPull()
		pull:to(1)
		falsy(V().footer:IsShown())
		pull:at(2):outcome("none")
		pull:to(14)
		truthy(V().footer:IsShown())
		eq(Mock.ns.Clutter.counts.warning, 1)
		eq(V().quality.token, "warn")
		falsy(V().listHead:IsShown(), "only the footer")
		pull:at(15):outcome("values")
		pull:to(30)
		truthy(V().footer:IsShown(), "until the end of the fight")
		eq(#Mock.errors, 0)
	end)
end)
