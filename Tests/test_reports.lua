-- UI/Reports.lua (SPEC-05 §3.6, §7 M4.5; ADR 0003): the view of the Reports window. The list (newest first, badges, the player's worst
-- state), the selection and the report with a category marker and a reason for every metric, the empty list with each
-- reason, deletion behind its dialog (M18.11) that survives a /reload, read-only data, combat, and nothing with the switch off.

local function ALL()
	return { monitor = true, alerts = true, coach = true, recording = true, reports = true, analytics = false,
		export = false, rolesignals = false }
end

before_boot(function(M) M.features = ALL() end)

local function R() return Mock.ns.Reports end
local function W() return AzerothThreatwarden.Window end
local function L() return Mock.ns.L end
local function St() return Mock.ns.Storage end
local function S() return Mock.ns.Session end
local function Config() return Mock.ns.Config end
local function bus() return Mock.ns.Bus end
local function sessions() return AzerothThreatwardenDB.sessions end

local counter = 0

-- A recording added to the store: spec.dur, started, state, ended, trunc, after, zone, mob (name), player states.
local function add(spec)
	spec = spec or {}
	counter = counter + 1
	local s = S().New{ id = spec.id or ("r-" .. counter), started = spec.started or (1767225600 + counter * 100),
		group = "party", zone = spec.zone, rec = { hz = 2, warning = 80, danger = 95 }, after = spec.after }
	S().AddUnit(s, { name = "Testchar", role = "DAMAGER", token = "player", me = true }, 0)
	S().AddUnit(s, { name = "Bram", class = "WARRIOR", role = "TANK", token = "party1" }, 0)
	S().AddMob(s, { name = spec.mob or "Gorrak", class = "elite", npc = 448 }, 0)
	local events = spec.events or {
		{ 0, "C", 0, 0, 0, "1" }, { 0, "M", 0, 0, 0, "v" }, { 0, "T", 1 }, { 0, "A", 1, 2, 0, "1" },
		{ 0, "S", 1, 1, 0, "S", "-" }, { 100, "S", 1, 1, 0, "W", "S" }, { 300, "S", 1, 1, 0, "S", "W" },
		{ 400, "c" },
	}
	for _, e in ipairs(events) do S().AddEvent(s, e[1], e[2], e[3], e[4], e[5], e[6], e[7], e[8], e[9]) end
	local rows = spec.rows or {
		{ 10, 1, 1, 400, "0" }, { 10, 1, 2, 1000, "3" }, { 100, 1, 1, 820, "0" }, { 200, 1, 1, 850, "0" },
		{ 300, 1, 1, 500, "0" }, { 300, 1, 2, 1000, "3" },
	}
	for _, r in ipairs(rows) do S().AddRow(s, r[1], r[2], r[3], r[4], r[5]) end
	for i, v in ipairs({ 80, 80 }) do s.q.v[i] = v end
	S().Join(s)
	s.state, s.ended = spec.state or "complete", spec.ended or "combat"
	s.dur, s.fight, s.trunc = spec.dur or 400, spec.dur or 400, spec.trunc
	truthy(St().Add(s))
	St().Closed(s, true)
	return s
end

local function openTab()
	Mock.Advance(0.02)      -- a frame after the login, so that the clock of the client has moved for Jobs
	W():Open()
	notNil(Mock.ns.ReportsWindow.Open())
	return Mock.ns.ReportsWindow.View()
end

local function shownRows(view)
	local out = {}
	for _, row in ipairs(view.rows) do if row:IsShown() then out[#out + 1] = row end end
	return out
end

local function pillTexts(row)
	local out = {}
	for _, p in ipairs(row.pills) do if p:IsShown() then out[#out + 1] = p.label:GetText() end end
	return table.concat(out, "|")
end

local function metrics(card)
	local out = {}
	for _, row in ipairs(card.rows) do if row:IsShown() then out[row.cell.key] = row end end
	if card.drops and card.drops:IsShown() then out.drops = card.drops end
	return out
end

local function tooltip(widget)
	Mock.RunScript(widget, "OnEnter")
	local lines = table.concat(Mock.ns.Widgets.Tooltip.Lines(), "\n")
	Mock.RunScript(widget, "OnLeave")
	return lines
end

describe("the list", function()
	it("shows the recordings newest first, with the use of the store as an estimate", function()
		add{ zone = "Gloomhold", mob = "Gorrak" }
		add{ zone = "Frostpeak", mob = "Pup", dur = 1020 }
		local view = openTab()
		local rows = shownRows(view)
		eq(#rows, 2)
		contains(rows[1].title:GetText(), "Frostpeak")
		contains(rows[1].title:GetText(), "2026-01-01")
		eq(rows[1].mob:GetText(), "Pup")
		eq(rows[1].duration:GetText(), "1:42")
		eq(rows[2].mob:GetText(), "Gorrak")
		eq(rows[1].badge:GetState(), "warning")
		matches(view.usage:GetText(), "^2 recordings · about %d+ KB of 2 MB$")
		eq(view.usageMarker.label:GetText(), L().CAT_ESTIMATED)
		contains(tooltip(view.usageHit), L().REPORTS_USAGE_NOTE)
		falsy(view.empty:IsShown())
		falsy(view.report:IsShown(), "no report until one is clicked")
		eq(#Mock.errors, 0)
	end)

	it("marks an interrupted, a truncated and a continuing recording, with at least for the length", function()
		add{ id = "old", state = "interrupted", ended = "reload", dur = 400 }
		add{ id = "cut", trunc = 300 }
		add{ id = "next", after = "old" }
		local rows = shownRows(openTab())
		eq(pillTexts(rows[1]), L().REPORTS_BADGE_CONTINUES)
		eq(pillTexts(rows[2]), L().REPORTS_BADGE_LIMIT)
		eq(pillTexts(rows[3]), L().REPORTS_BADGE_INTERRUPTED)
		eq(rows[3].duration:GetText(), "at least 0:40")
	end)

	it("gives every value of a row with its category and reason in the tooltip", function()
		add{}
		local tip = tooltip(shownRows(openTab())[1])
		contains(tip, "Duration: 0:40 (" .. L().CAT_DETECTED .. ")")
		contains(tip, "Main enemy: Gorrak (" .. L().CAT_DETECTED .. ")")
		contains(tip, "Your worst state: " .. L().STATE_WARNING .. " (" .. L().CAT_CALCULATED .. ")")
	end)

	it("says Unknown, with the reason, when no state of the player was recorded", function()
		add{ events = { { 0, "C", 0, 0, 0, "1" }, { 400, "c" } }, rows = { { 10, 1, 2, 1000, "3" } } }
		local row = shownRows(openTab())[1]
		eq(row.badge:GetState(), "unknown")
		contains(tooltip(row), L().REPORTS_NO_WORST)
	end)

	it("follows the store while it is open", function()
		add{}
		local view = openTab()
		eq(#shownRows(view), 1)
		add{}
		Mock.Advance(0.5)
		eq(#shownRows(view), 2)
		St().DeleteAll()
		Mock.Advance(0.5)
		eq(#shownRows(view), 0)
		truthy(view.empty:IsShown())
	end)
end)

describe("the report", function()
	it("shows which row is chosen in every theme: its own fill and a bar, with the words in the ink of that fill", function()
		local first, second = add{}, add{ state = "interrupted" }
		local view = openTab()
		local function rowOf(id) for _, row in ipairs(shownRows(view)) do if row.id == id then return row end end end
		view:Select(second.id)
		local Theme = Mock.ns.Theme
		for _, theme in ipairs({ "nebula", "aurora", "warden" }) do
			Theme.Apply(theme)
			local row, other = rowOf(second.id), rowOf(first.id)
			deepEq(row.selected._texture, { Theme.Color("secondary-container") }, theme)
			deepEq(row.accent._texture, { Theme.Color("accent") }, theme)
			eq(other.selected._texture[4], 0); eq(other.accent._texture[4], 0)
			for _, p in ipairs(row.pills) do
				deepEq({ p.label:GetTextColor() }, { Theme.Color("on-secondary-container") }, theme)
			end
		end
		view:Select(first.id)
		local row = rowOf(second.id)
		eq(row.selected._texture[4], 0); eq(row.accent._texture[4], 0)
		for _, p in ipairs(row.pills) do
			near((p.label:GetTextColor()), (Theme.Color(p.token)), 1e-6)
		end
	end)

	it("opens under the list with every metric, its category marker and its tooltip", function()
		local s = add{ zone = "Gloomhold" }
		local view = openTab()
		shownRows(view)[1]:Click()
		eq(view.selected, s.id)
		notNil(view.data)
		truthy(view.report:IsShown())
		contains(view.head.title:GetText(), "Gorrak")
		contains(view.head.meta:GetText(), "Gloomhold")
		falsy(view.head.message:IsShown())
		local fight = metrics(view.fight)
		for _, key in ipairs(Mock.ns.Report.SESSION_ROWS) do
			local row = fight[key]
			notNil(row, key)
			truthy(row.marker.label:GetText() ~= "", key .. " has a marker")
			contains(tooltip(row), L().REPORTS_TIP_CATEGORY:format(row.marker.label:GetText()))
		end
		eq(fight.duration.marker.label:GetText(), L().CAT_DETECTED)
		eq(fight.quality.marker.label:GetText(), L().CAT_CALCULATED)
		local me = view.units[1]
		eq(me.name:GetText(), L().UNIT_YOU)
		local mine = metrics(me)
		for _, key in ipairs(Mock.ns.Report.UNIT_CELLS) do notNil(mine[key], key) end
		eq(mine.warningTime.value:GetText(), "20.0 s")
		contains(tooltip(mine.warningTime), "Warning from 80 %, Danger from 95 %")
		eq(view.units[2].name:GetText(), "Bram")
		eq(#Mock.errors, 0)
	end)

	it("says why a value is not there, with an unknown marker", function()
		add{ events = { { 0, "C", 0, 0, 0, "1" }, { 0, "M", 0, 0, 0, "n", "S" }, { 400, "c" } },
			rows = { { 10, 1, 1, nil, "S" } } }
		Mock.Reload()
		local s = sessions()[1]
		s.q.v = { 0, 0 }
		s.q.x = { 80, 80 }
		local view = openTab()
		view:Select(s.id)
		local fight = metrics(view.fight)
		eq(fight.tanks.marker.label:GetText(), L().CAT_UNKNOWN)
		eq(fight.tanks.value:GetText(), L().REPORT_NA_TANKS)
		contains(tooltip(fight.tanks), L().REPORT_WHY_SECRET)
		local me = view.units[1]
		truthy(me.note:IsShown())
		contains(me.note:GetText(), L().REPORT_NA)
	end)

	it("shows Building report while the slices run, in combat too", function()
		local rows = {}
		for i = 1, 40 do rows[i] = { i * 10, 1, 1, 500, "0" } end
		local s = add{ rows = rows }
		Mock.ns.Report.AT_ONCE = 1      -- the build does not end in the frame that asks for it
		local view = openTab()
		AzerothThreatwarden.inCombat = true
		view:Select(s.id)
		truthy(view.head.message:IsShown())
		eq(view.head.message:GetText(), "Building report…")
		isNil(view.data)
		Mock.Advance(5)
		notNil(view.data)
		falsy(view.head.message:IsShown())
		eq(#Mock.errors, 0)
	end)

	it("lets a later selection win over a build still running", function()
		local rows = {}
		for i = 1, 40 do rows[i] = { i * 10, 1, 1, 500, "0" } end
		local slow = add{ rows = rows }
		local quick = add{ mob = "Pup", rows = { { 10, 1, 1, 500, "0" } } }
		Mock.ns.Report.AT_ONCE = 1      -- no build ends in the frame that asks for it
		local view = openTab()
		view:Select(slow.id)
		view:Select(quick.id)
		Mock.Advance(5)
		eq(view.data.id, quick.id)
	end)

	it("shows that a recording is damaged", function()
		local s = add{}
		s.mobs = { { name = "x" } }
		s.cols.m = string.rep("z", #s.cols.m)
		local view = openTab()
		view:Select(s.id)
		eq(view.head.message:GetText(), L().REPORT_DAMAGED)
		truthy(view.report:IsShown())
	end)

	it("does not build the recording still open", function()
		local pull = Fight.new{ player = { class = "MAGE" }, mobs = { { key = "boss", tokens = { "target" } } },
			party = { { key = "tank", role = "TANK" } } }
		pull:at(0):start():threat("boss", "tank", 1000):threat("boss", "player", 10)
		pull:to(2)
		eq(#sessions(), 1)
		local view = openTab()
		local row = shownRows(view)[1]
		contains(pillTexts(row), L().REPORTS_BADGE_RECORDING)
		eq(row.duration:GetText(), L().REPORTS_RECORDING_NOW)
		row:Click()
		eq(view.head.message:GetText(), L().REPORTS_RECORDING)
		falsy(view.head.delete:IsEnabled())
		pull:at(6):stop()
		pull:finish()
		Mock.Advance(7)
		notNil(view.data, "built once it ended")
	end)

	it("closes with Close report and opens from REPORT_REQUESTED", function()
		local s = add{}
		local view = openTab()
		bus().Emit("REPORT_REQUESTED", s.id)
		eq(view.selected, s.id)
		view.head.close:Click()
		isNil(view.selected)
		falsy(view.report:IsShown())
		bus().Emit("REPORT_REQUESTED", "not-there")
		isNil(view.selected)
		eq(#Mock.errors, 0)
	end)
end)

describe("deleting", function()
	local function dialog() return Mock.ns.DeleteBox.Frame(Mock.ns.ReportsWindow.frame) end
	-- the confirm button wakes after half a second
	local function confirm()
		Mock.Advance(0.6)
		dialog().confirm:Click()
		Mock.Advance(0.1)
	end

	it("asks in a dialog, deletes only that one, and it stays deleted after a /reload", function()
		local first = add{}
		local second = add{}
		local view = openTab()
		view:Select(first.id)
		view.head.delete:Click()
		truthy(dialog():IsShown())
		matches(dialog().title:GetText(), "^Delete the fight of .+ %(0:40%)%?$")
		eq(dialog().confirm:GetLabel(), "Delete this fight")
		eq(#sessions(), 2)
		confirm()
		falsy(dialog():IsShown())
		eq(#sessions(), 1)
		eq(sessions()[1].id, second.id)
		isNil(view.selected)
		eq(#shownRows(view), 1)
		eq(view.gone:GetText(), "1 recording deleted")
		Mock.Reload()
		eq(#sessions(), 1)
		eq(sessions()[1].id, second.id)
	end)

	it("deletes nothing with two quick clicks, nor with Cancel", function()
		local a = add{}
		local view = openTab()
		view:Select(a.id)
		view.head.delete:Click()
		dialog().confirm:Click()   -- the second click of a double click
		eq(#sessions(), 1)
		dialog().cancel:Click()
		falsy(dialog():IsShown())
		view:Select(nil)
		view.deleteAll:Click()
		dialog().confirm:Click()
		eq(#sessions(), 1)
		-- opened again, it waits again
		dialog().cancel:Click()
		Mock.Advance(1)
		view.deleteAll:Click()
		dialog().confirm:Click()
		eq(#sessions(), 1)
	end)

	it("keeps a recording that ends while the dialog is open", function()
		add{}
		local view = openTab()
		view.deleteAll:Click()
		local late = add{}
		confirm()
		eq(#sessions(), 1)
		eq(sessions()[1].id, late.id)
		eq(view.gone:GetText(), "1 recording deleted")
	end)

	it("has Delete all only with something to delete, and says how many went", function()
		local view = openTab()
		falsy(view.deleteAll:IsShown())
		add{}
		add{}
		Mock.Advance(0.5)
		truthy(view.deleteAll:IsShown())
		view.deleteAll:Click()
		eq(dialog().title:GetText(), "Delete all 2 recordings?")
		matches(dialog().note:GetText(), "^About ")
		eq(dialog().confirm:GetLabel(), "Delete 2 recordings")
		confirm()
		eq(#sessions(), 0)
		eq(view.gone:GetText(), "2 recordings deleted")
		falsy(view.deleteAll:IsShown())
		truthy(view.empty:IsShown())
	end)

	it("closes the dialog with the window, and it does not come back with it", function()
		add{}
		local view = openTab()
		view.deleteAll:Click()
		Mock.ns.ReportsWindow.Close()
		Mock.ns.ReportsWindow.Open()
		falsy(dialog():IsShown())
		eq(#sessions(), 1)
	end)
end)

describe("an empty list", function()
	local function reason(setup)
		if setup then setup() end
		local view = openTab()
		truthy(view.empty:IsShown())
		eq(view.empty:GetText(), "No recordings yet")
		falsy(view.list:IsShown())
		return view.emptyReason:GetText()
	end
	local function set(path, value) truthy(Config():Set("account.settings.recording." .. path, value)) end

	it("says recording only in a group or an instance (the default)", function()
		eq(reason(), "Recording only in a group or an instance.")
	end)
	it("says recording only in an instance", function()
		eq(reason(function() set("when", "instance") end), "Recording only in an instance.")
	end)
	it("says recording is off", function()
		eq(reason(function() set("enabled", false) end), "Recording is off.")
	end)
	it("says that the next recorded fight appears here when nothing stops it", function()
		eq(reason(function() set("when", "always") end), L().REPORTS_EMPTY_NEXT)
	end)
	it("follows the setting while open", function()
		local view = openTab()
		set("enabled", false)
		eq(view.emptyReason:GetText(), "Recording is off.")
	end)
	it("says recording is off with the recording switch off", function()
		T.boot(function(M) M.features = { monitor = true, recording = false, reports = true } end)
		eq(reason(), "Recording is off.")
	end)
end)

describe("read-only data", function()
	it("shows the recordings, says they are read-only and changes nothing", function()
		add{}
		local saved = sessions()[1]
		T.boot(function(M)
			M.features = ALL()
			M.saved = { AzerothThreatwardenDB = { schema = 99, sessions = { saved } } }
		end)
		local view = openTab()
		eq(#shownRows(view), 1)
		truthy(view.notice:IsShown())
		contains(view.notice:GetText(), L().REPORTS_READ_ONLY_NEWER)
		view:Select(saved.id)
		notNil(view.data)
		falsy(view.head.delete:IsEnabled())
		view.head.delete:Click()
		view.head.delete:Click()
		eq(#sessions(), 1)
	end)

	it("says why an empty list stays empty", function()
		T.boot(function(M)
			M.features = ALL()
			M.saved = { AzerothThreatwardenDB = { schema = 99, sessions = {} } }
		end)
		local view = openTab()
		eq(view.emptyReason:GetText(), L().REPORTS_EMPTY_READ_ONLY)
	end)
end)

describe("the layouts", function()
	it("fit the smallest and the default window, with the list above the report", function()
		for i = 1, 8 do add{} end
		local view = openTab()
		view:Select(sessions()[1].id)
		for _, size in ipairs({ { 440, 300 }, { 520, 400 } }) do
			view:Layout(size[1], size[2])
			truthy(view.list:GetHeight() <= 3 * (R().ROW_HEIGHT + R().ROW_GAP), "three rows over the report")
			truthy(view.report:GetHeight() >= 40)
		end
		view:Select(nil)
		truthy(view.list:GetHeight() > 3 * (R().ROW_HEIGHT + R().ROW_GAP))
	end)
end)

describe("in Italian", function()
	before_boot(function(M) M.features = ALL() M.player.locale = "itIT" end)
	it("writes the tab, the report and the date in Italian", function()
		add{}
		local view = openTab()
		contains(shownRows(view)[1].title:GetText(), "01/01/2026")
		view:Select(sessions()[1].id)
		eq(view.head.delete:GetLabel(), "Elimina registrazione")
		eq(metrics(view.fight).duration.marker.label:GetText(), "rilevato")
		eq(#Mock.errors, 0)
	end)
end)

describe("with the `reports` switch off", function()
	before_boot(function(M) M.features = { monitor = true, recording = true, reports = false } end)
	it("has no tab, no view and no listener", function()
		W():Open()
		falsy(Mock.ns.ReportsWindow.Open())
		isNil(Mock.ns.ReportsWindow.View())
		isNil(R().view)
	end)
end)

describe("the Timeline card (SPEC-05 §4.8, M5.3)", function()
	before_boot(function(M)
		local on = ALL()
		on.timeline, on.replay = true, false
		M.features = on
	end)

	local function replayAsked()
		local asked = {}
		bus().On("REPLAY_REQUESTED", function(id, t) asked[#asked + 1] = { id, t } end)
		return asked
	end

	local function click(chart, t)
		Mock.cursor.x = Mock.ns.Timeline.X(t, chart.a, chart.b, chart.plot.width)
		Mock.RunScript(chart.hit, "OnEnter")
		Mock.RunScript(chart.hit, "OnMouseDown", "LeftButton")
		Mock.RunScript(chart.hit, "OnMouseUp", "LeftButton")
		Mock.RunScript(chart.hit, "OnLeave")
	end

	it("follows the head card with the whole fight, the holder lane and the events, without a legend", function()
		local s = add{}
		local view = openTab()
		isNil(view.timeline, "no card before a recording is opened")
		view:Select(s.id)
		local card = view.timeline
		truthy(card:IsShown())
		eq(view.report.cards[1], view.head)
		eq(view.report.cards[2], card)
		eq(view.report.cards[3], view.fight)
		falsy(card.message:IsShown())
		truthy(card.chart:IsShown())
		eq(card.chart.model.id, s.id)
		deepEq({ card.chart:View() }, { 0, 400 })
		eq(card.chart:GetHeight(), Mock.ns.Timeline.CARD_HEIGHT)
		local kinds = {}
		for i = 1, card.chart.textures.used do kinds[card.chart.textures.list[i].kind] = true end
		truthy(kinds.holder and kinds.marker and kinds.grid)
		falsy(kinds["legend-mark"] or kinds.lane)
		falsy(card.chart.hit:IsMouseWheelEnabled(), "the wheel scrolls the report")
		truthy(card:GetHeight() > Mock.ns.Timeline.CARD_HEIGHT)
		eq(#Mock.errors, 0)
	end)

	-- The report at once, the timeline over some frames.
	local function overFrames()
		local TL, R = Mock.ns.Timeline, Mock.ns.Report
		local build = TL.Build
		TL.Build = function(id, done)
			local atOnce = R.AT_ONCE
			R.AT_ONCE = 1
			build(id, done)
			R.AT_ONCE = atOnce
		end
	end

	it("is built after the report, in slices, and says so meanwhile", function()
		local rows = {}
		for i = 1, 40 do rows[i] = { i * 10, 1, 1, 500, "0" } end
		local s = add{ rows = rows }
		overFrames()
		local view = openTab()
		view:Select(s.id)
		notNil(view.data, "the report first")
		isNil(view.model)
		eq(view.timeline.message:GetText(), L().TIMELINE_BUILDING)
		falsy(view.timeline.chart:IsShown())
		Mock.Advance(5)
		eq(view.model.id, s.id)
		truthy(view.timeline.chart:IsShown())
		falsy(view.timeline.message:IsShown())
	end)

	it("lets a later selection win, and closes with the report", function()
		local rows = {}
		for i = 1, 40 do rows[i] = { i * 10, 1, 1, 500, "0" } end
		local slow = add{ rows = rows }
		local quick = add{ mob = "Pup", rows = { { 10, 1, 1, 500, "0" } } }
		overFrames()
		local view = openTab()
		view:Select(slow.id)
		view:Select(quick.id)
		Mock.Advance(5)
		eq(view.model.id, quick.id)
		eq(view.timeline.chart.model.id, quick.id)
		view:Select(nil)
		falsy(view.report:IsShown())
		view:Select(slow.id)
		Mock.Advance(5)
		eq(view.timeline.chart.model.id, slow.id)
		eq(#Mock.errors, 0)
	end)

	it("says when the timeline cannot be built", function()
		local s = add{}
		Mock.ns.Timeline.Compute = function() error("boom") end
		local view = openTab()
		view:Select(s.id)
		eq(view.timeline.message:GetText(), L().TIMELINE_FAILED)
		falsy(view.timeline.chart:IsShown())
		notNil(view.data, "the report stays")
	end)

	it("is not shown for a damaged or an open recording", function()
		local s = add{}
		s.mobs = { { name = "x" } }
		s.cols.m = string.rep("z", #s.cols.m)
		local view = openTab()
		view:Select(s.id)
		falsy(view.timeline and view.timeline:IsShown())
		eq(#view.report.cards, 1)
	end)

	it("asks for nothing on a click while the replay is off", function()
		local s = add{}
		local view = openTab()
		view:Select(s.id)
		local asked = replayAsked()
		click(view.timeline.chart, 200)
		eq(#asked, 0)
		falsy(view.timeline.hint:IsShown())
	end)

	it("asks for the replay at that time on a click, with the `replay` switch", function()
		T.boot(function(M)
			local on = ALL()
			on.timeline, on.replay = true, true
			M.features = on
		end)
		local s = add{}
		local view = openTab()
		view:Select(s.id)
		local asked = replayAsked()
		eq(view.timeline.hint:GetText(), L().TIMELINE_CARD_HINT)
		truthy(view.timeline.hint:IsShown())
		click(view.timeline.chart, 200)
		deepEq(asked, { { s.id, 200 } })
	end)

	it("has no card with the switch off", function()
		T.boot(function(M)
			local off = ALL()
			off.timeline, off.replay = false, false
			M.features = off
		end)
		local s = add{}
		local view = openTab()
		view:Select(s.id)
		isNil(view.timeline)
		eq(view.report.cards[2], view.fight)
		eq(Mock.ns.Timeline.regions.textures, 0)
		isNil(Mock.ns.Timeline.Cached())
	end)
end)

describe("the Analytics selector and card (SPEC-06 §3.1, §3.3, M6.4)", function()
	before_boot(function(M)
		local on = ALL()
		on.analytics, on.timeline = true, false
		M.features = on
	end)

	it("puts Recordings and Analytics at the top, Recordings first, as it was", function()
		add{}
		local view = openTab()
		eq(view.segmented:Active(), "recordings")
		eq(#shownRows(view), 1)
		truthy(view.usageMarker:IsShown())
		view:Layout(520, 400)
		eq(view.segmented.buttons.analytics.label:GetText(), L().ANALYTICS_PAGE)
	end)

	it("adds the Analytics card after the head card, built after the report", function()
		local s = add{}
		local view = openTab()
		view:Select(s.id)
		Mock.Advance(5)
		eq(view.report.cards[1], view.head)
		eq(view.report.cards[2], view.analytics)
		eq(view.report.cards[3], view.fight)
		eq(view.metrics.id, s.id)
		truthy(view.analytics:IsShown())
	end)

	it("has no selector and no card with the switch off", function()
		T.boot(function(M)
			local off = ALL()
			off.analytics, off.timeline = false, false
			M.features = off
		end)
		local s = add{}
		local view = openTab()
		view:Select(s.id)
		isNil(view.segmented)
		isNil(view.analytics)
		eq(view.report.cards[2], view.fight)
	end)
end)

describe("the Aggro lost cards (SPEC-05 §11.11, M10.3)", function()
	local function ON()
		local on = ALL()
		on.timeline, on.replay, on.aggrolost = true, true, true
		return on
	end
	before_boot(function(M) M.features = ON() end)

-- n aggro losses, one every 10 s: Kor rises from 60 % and takes Gorrak from Bram (tank) at 6.0, 16.0...; Bram takes
-- it back one second later.
local function lossFight(n, over)
	counter = counter + 1
	local spec = over or {}
	local s = S().New{ id = spec.id or ("loss-" .. counter), started = 1767225600 + counter * 100, group = "party",
		zone = "Gloomhold", rec = { hz = 2, warning = 80, danger = 95 }, after = spec.after }
	S().AddUnit(s, { name = "Testchar", role = "DAMAGER", token = "player", me = true }, 0)
	S().AddUnit(s, { name = "Bram", class = "WARRIOR", role = "TANK", token = "party1" }, 0)
	S().AddUnit(s, { name = "Kor", class = "ROGUE", role = "DAMAGER", token = "party2" }, 0)
	for u = 4, spec.units or 3 do S().AddUnit(s, { name = "Raider" .. u, token = "raid" .. u }, 0) end
	S().AddMob(s, { name = "Gorrak", class = "elite", npc = 448 }, 0)
	local state = spec.mode == "state"
	S().AddEvent(s, 0, "C", 0, 0, 0, spec.first and "r" or "1")
	S().AddEvent(s, 0, "M", 0, 0, 0, state and "s" or "v")
	S().AddEvent(s, 0, "T", 1)
	if not spec.first then S().AddEvent(s, 0, "A", 1, 2, 0, "1") end
	for u = 1, 3 do S().AddEvent(s, 0, "S", 1, u, 0, "S", "-") end
	for k = 1, n do
		local base = (k - 1) * 100
		for t = base + 10, base + 95, 5 do
			local holds = t >= base + 60 and t < base + 70
			local kor = holds and 1000 or (t < base + 60 and 600 + (t - base - 10) * 7 or 500)
			if state then
				S().AddRow(s, t, 1, 2, -1, holds and "b" or "d")
				S().AddRow(s, t, 1, 3, -1, holds and "d" or "b")
			else
				S().AddRow(s, t, 1, 1, 300, "0")
				S().AddRow(s, t, 1, 2, holds and 900 or 1000, holds and "0" or "3")
				S().AddRow(s, t, 1, 3, kor, holds and "3" or "0")
			end
			if t == base + 60 then S().AddEvent(s, t, "A", 1, 3, (spec.first and k == 1) and 0 or 2, "0", "1") end
			if t == base + 70 then S().AddEvent(s, t, "A", 1, 2, 3, "1", "0") end
		end
	end
	local dur = n * 100 + 20
	if spec.cut then S().AddEvent(s, dur, "Z", 0, 0, 0, "e") end
	S().AddEvent(s, dur, "c")
	for u = 1, #s.units do s.q.v[u], s.q.s[u], s.q.x[u] = 10, 0, 0 end
	S().Join(s)
	s.state, s.ended, s.dur, s.fight = "complete", "combat", dur, dur
	truthy(St().Add(s))
	truthy(St().Closed(s, true))
	return s
end

	local function select(s)
		local view = openTab()
		view:Select(s.id)
		Mock.Advance(2, 0.05)
		eq(#Mock.errors, 0)
		notNil(view.data)
		return view
	end

	local function lossCards(view)
		local out = {}
		for _, card in ipairs(view.report.cards) do
			if card.loss and card:IsShown() then
				for _, own in ipairs(view.losses) do
					if own == card then out[#out + 1] = card end
				end
			end
		end
		return out
	end

	local function rowsOf(card)
		local out = {}
		for _, row in ipairs(card.rows) do out[row.cell.key] = row end
		return out
	end

	local function position(view, card)
		for i, c in ipairs(view.report.cards) do
			if c == card then return i end
		end
		return nil
	end

	it("follows the Fight card with one card per loss, before the units, each value with its category", function()
		local view = select(lossFight(1))
		local cards = lossCards(view)
		eq(#cards, 1)
		local card = cards[1]
		eq(position(view, card), position(view, view.fight) + 1)
		eq(position(view, view.units[1]), position(view, card) + 1)
		eq(card.title:GetText(), "Aggro lost · 0:06.0 · Gorrak · pull 1")
		eq(card.headline:GetText(), "Kor took the enemy from Bram (tank)")
		eq(card.window:GetText(), "In the 5.0 s before (0:01.0–0:06.0)")
		falsy(card.note:IsShown())
		falsy(card.previous:IsShown())
		local rows = rowsOf(card)
		for _, spec in ipairs(Mock.ns.AggroLoss.ROWS) do
			local row = rows[spec[1]]
			notNil(row, spec[1])
			truthy(row:IsShown(), spec[1])
			truthy(row.marker.label:GetText() ~= "", spec[1] .. " has its category word")
			contains(tooltip(row), L().REPORTS_TIP_CATEGORY:format(row.marker.label:GetText()))
			contains(tooltip(row), "0:01.0–0:06.0")
		end
		eq(rows.after.value:GetText(), "Kor held it for 1.0 s, then Bram (tank) again")
		eq(rows.peak.value:GetText(), "91.5 % at 0:05.5 (0.5 s before)")
		eq(rows.peak.marker.label:GetText(), L().CAT_DETECTED)
		eq(rows.readings.label:GetText(), "Readings of Kor")
		eq(rows.readings.value:GetText(), "60.0 % at 0:01.0 → 91.5 % at 0:05.5")
		eq(rows.change.value:GetText(), "+31.5 points in 4.5 s")
		eq(rows.change.marker.label:GetText(), L().CAT_CALCULATED)
		eq(rows.margin.value:GetText(), "40.0 → 8.5")
		eq(rows.trend.value:GetText(), "~+7.0 points/s · high confidence (10 readings)")
		eq(rows.trend.marker.label:GetText(), L().CAT_ESTIMATED)
		eq(rows.states.value:GetText(), "Kor: Safe during the window")
		contains(tooltip(rows.states), "Warning from 80 %, Danger from 95 %")
		eq(rows.holder.value:GetText(), "Bram (tank) held it from 0:00.0")
		eq(rows.others.value:GetText(), "No other unit above Warning recorded")
		contains(rows.events.value:GetText(), L().AGGROLOST_NO_ALERTS)
		contains(rows.events.value:GetText(), L().AGGROLOST_NO_DEATHS)
		eq(rows.missing.value:GetText(), L().REPLAY_MISSING_NONE)
		eq(card.cause:GetText(), "The cause is not known.")
		eq(card.relative:GetText(),
			"Percentages are relative to the holder: a rise may come from the threat of Kor or of Bram.")
	end)

	it("opens the first three in time order and the others at a click, remembered in memory", function()
		local s = lossFight(5)
		local other = lossFight(4)
		local view = select(s)
		local cards = lossCards(view)
		eq(#cards, 3)
		for i, card in ipairs(cards) do eq(card.loss.t, 60 + (i - 1) * 100) end
		truthy(view.lossMore:IsShown())
		eq(view.lossMore.button:GetLabel(), "and 2 more aggro losses")
		view.lossMore.button:Click()
		Mock.Advance(1, 0.05)
		cards = lossCards(view)
		eq(#cards, 5)
		eq(cards[5].loss.t, 460)
		falsy(view.lossMore:IsShown())
		view:Select(other.id)
		Mock.Advance(1, 0.05)
		eq(#lossCards(view), 3, "another recording starts closed")
		eq(view.lossMore.button:GetLabel(), L().AGGROLOST_MORE_ONE)
		view:Select(nil)
		view:Select(s.id)
		Mock.Advance(1, 0.05)
		eq(#lossCards(view), 5)
		eq(#Mock.errors, 0)
	end)

	it("draws at most 20 cards and says where the others are", function()
		local view = select(lossFight(25))
		eq(view.lossMore.button:GetLabel(), "and 22 more aggro losses")
		view.lossMore.button:Click()
		Mock.Advance(2, 0.05)
		eq(#lossCards(view), 20)
		eq(#view.losses, 20)
		truthy(view.lossMore.text:IsShown())
		falsy(view.lossMore.holder:IsShown())
		eq(view.lossMore.text:GetText(), "5 more: see the export or the replay's event list")
	end)

	it("says that none was recorded, and that later ones were not when the events stopped", function()
		local view = select(lossFight(0))
		eq(#lossCards(view), 0)
		truthy(view.lossNote:IsShown())
		eq(view.lossNote.text:GetText(), L().AGGROLOST_NONE)
		view:Select(lossFight(1, { cut = true }).id)
		Mock.Advance(1, 0.05)
		eq(#lossCards(view), 1)
		contains(view.lossNote.text:GetText(), "Events stopped at 0:12.0 (limit reached)")
	end)

	it("says state only, with no percentage and no note on them, and keeps the cause", function()
		local view = select(lossFight(1, { mode = "state" }))
		local card = lossCards(view)[1]
		truthy(card.note:IsShown())
		eq(card.note:GetText(), L().AGGROLOST_NOTE_STATE)
		local rows = rowsOf(card)
		eq(rows.peak.value:GetText():sub(1, #L().REPORT_NA), L().REPORT_NA)
		eq(rows.peak.marker.label:GetText(), L().CAT_UNKNOWN)
		eq(rows.states.marker.label:GetText(), L().CAT_DETECTED)
		for _, row in pairs(rows) do falsy(row.value:GetText():find("%%"), row.value:GetText()) end
		eq(card.cause:GetText(), L().AGGROLOST_CAUSE)
		falsy(card.relative:IsShown())
	end)

	it("links the recording before a /reload for a loss with no earlier holder", function()
		local before = lossFight(0)
		local view = select(lossFight(1, { first = true, after = before.id }))
		local card = lossCards(view)[1]
		eq(card.headline:GetText(), "Kor held the enemy when the recording continued after a reload")
		eq(rowsOf(card).holder.value:GetText(), L().AGGROLOST_HOLDER_RELOAD)
		eq(card.relative:GetText(), L().AGGROLOST_RELATIVE_UNKNOWN:format("Kor"))
		truthy(card.previous:IsShown())
		card.previous:Click()
		eq(view.selected, before.id)
	end)

	it("asks for the replay at the start of the window, with the loss", function()
		local s = lossFight(2)
		local view = select(s)
		local asked = {}
		bus().On("REPLAY_REQUESTED", function(id, t, lossT, lossU) asked[#asked + 1] = { id, t, lossT, lossU } end)
		local card = lossCards(view)[2]
		eq(card.open:GetLabel(), L().AGGROLOST_OPEN)
		truthy(card.open:IsEnabled())
		contains(tooltip(card.open), L().AGGROLOST_OPEN_TIP)
		card.open:Click()
		deepEq(asked, { { s.id, 110, 160, 3 } })
	end)

	it("is the same in read-only data and in combat", function()
		lossFight(1)
		local saved = sessions()[1]
		T.boot(function(M)
			M.features = ON()
			M.saved = { AzerothThreatwardenDB = { schema = 99, sessions = { saved } } }
		end)
		truthy(Config():IsReadOnly("account"))
		Mock.combat.Enter()
		local view = select(saved)
		local card = lossCards(view)[1]
		eq(card.cause:GetText(), L().AGGROLOST_CAUSE)
		truthy(card.open:IsEnabled())
	end)

	it("has no card without the replay's button, nor for a recording that is open", function()
		T.boot(function(M)
			local on = ON()
			on.replay = false
			M.features = on
		end)
		local view = select(lossFight(1))
		local card = lossCards(view)[1]
		isNil(card.open)
		falsy(card.buttons:IsShown())
		local live = S().New{ id = "live-loss", started = 1767229999, group = "party", rec = {} }
		truthy(St().Add(live))
		Mock.ns.Recorder.current = live
		view:Select(live.id)
		eq(#lossCards(view), 0)
		falsy(view.lossNote and view.lossNote:IsShown())
		Mock.ns.Recorder.current = nil
	end)

	it("shows the tab as in v0.9.0 with the `aggrolost` switch off", function()
		T.boot(function(M)
			local on = ON()
			on.aggrolost = false
			M.features = on
		end)
		local view = select(lossFight(5))
		isNil(view.data.aggroLost)
		eq(#view.losses, 0)
		isNil(view.lossNote)
		isNil(view.lossMore)
		isNil(view.timeline.chart.losses)
		local expected = { view.head, view.timeline, view.fight }
		for i, card in ipairs(expected) do eq(view.report.cards[i], card) end
		eq(view.report.cards[4], view.units[1])
		eq(#view.report.cards, 3 + #view.data.units)
	end)
end)

describe("the percentage drops of the report (M12.4, SPEC-04 §8.7)", function()
	local function ON()
		local on = ALL()
		on.rolesignals = true
		return on
	end
	before_boot(function(M) M.features = ON() end)

	-- 20 s at 2 Hz: Bram (tank) holds Gorrak; the player is at 90 % and falls to 40 % at 6.5 s (and `again` at 16 s).
	local function dropFight(falls)
		local rows = {}
		for t = 0, 195, 5 do
			local p = 900
			for _, at in ipairs(falls) do if t >= at then p = (t >= at + 30) and 900 or 400 end end
			rows[#rows + 1] = { t, 1, 1, p, "0" }
			rows[#rows + 1] = { t, 1, 2, 1000, "3" }
		end
		return add{ dur = 200, rows = rows, events = {
			{ 0, "C", 0, 0, 0, "1" }, { 0, "M", 0, 0, 0, "v" }, { 0, "T", 1 }, { 0, "A", 1, 2, 0, "1" },
			{ 0, "S", 1, 1, 0, "S", "-" }, { 200, "c" } } }
	end

	local function select_(s)
		local view = openTab()
		view:Select(s.id)
		return view
	end

	it("has a row in the Fight card and one in each unit's card, calculated, never a hypothesis", function()
		local view = select_(dropFight({ 65 }))
		local fight = metrics(view.fight)
		notNil(fight.drops)
		eq(fight.drops.marker.label:GetText(), L().CAT_CALCULATED)
		eq(fight.drops.label:GetText(), "Percentage drops")
		local lines = {}
		for line in fight.drops.value:GetText():gmatch("[^\n]+") do lines[#lines + 1] = line end
		eq(lines[1], "1 recorded")
		eq(lines[2], "0:06  Testchar on Gorrak: from 90 % to 40 % in 0.5 s")
		local mine = metrics(view.units[1])
		eq(mine.drops.value:GetText(), "1 recorded\n0:06  Gorrak: from 90 % to 40 % in 0.5 s")
		eq(mine.drops.marker.label:GetText(), L().CAT_CALCULATED)
		contains(tooltip(mine.drops), L().REPORTS_TIP_CATEGORY:format(L().CAT_CALCULATED))
		for _, text in ipairs({ fight.drops.value:GetText(), mine.drops.value:GetText() }) do
			falsy(text:lower():find("probabl") or text:lower():find("hypothes"))
		end
		eq(#Mock.errors, 0)
	end)

	it("says No drop recorded for a unit without one, and the tank's row never drops", function()
		local view = select_(dropFight({ 65 }))
		local bram = metrics(view.units[2])
		eq(bram.drops.value:GetText(), "No drop recorded")
		select_(dropFight({}))
		eq(metrics(Mock.ns.ReportsWindow.View().fight).drops.value:GetText(), "No drop recorded")
	end)

	it("shows at most Report.DROPS_SHOWN lines and says how many more", function()
		eq(Mock.ns.Report.DROPS_SHOWN, 6)
		Mock.ns.Report.DROPS_SHOWN = 2
		local view = select_(dropFight({ 65, 105, 145, 185 }))
		local mine = metrics(view.units[1]).drops.value:GetText()
		local lines = {}
		for line in mine:gmatch("[^\n]+") do lines[#lines + 1] = line end
		eq(#lines, 4, mine)
		eq(lines[1], "4 recorded")
		eq(lines[4], "and 2 more")
	end)

	it("says Not available when nothing is readable, with an unknown marker and the reason", function()
		add{ events = { { 0, "C", 0, 0, 0, "1" }, { 0, "M", 0, 0, 0, "n", "S" }, { 400, "c" } },
			rows = { { 10, 1, 1, nil, "S" } } }
		Mock.Reload()
		local s = sessions()[1]
		s.q.v = { 0, 0 }
		s.q.x = { 80, 80 }
		local view = select_(s)
		local fight = metrics(view.fight)
		eq(fight.drops.value:GetText(), L().REPORT_NA)
		eq(fight.drops.marker.label:GetText(), L().CAT_UNKNOWN)
		contains(tooltip(fight.drops), L().REPORT_WHY_SECRET)
		eq(#Mock.errors, 0)
	end)

	it("is the report of v0.11.0 with the switch off: no row, nothing computed", function()
		boot(function(M) M.features = ALL() end)
		local view = select_(dropFight({ 65 }))
		isNil(view.fight.drops)
		isNil(view.data.drops)
		isNil(view.units[1].drops)
	end)

	it("says it in Italian", function()
		boot(function(M) M.features = ON(); M.player.locale = "itIT" end)
		local view = select_(dropFight({ 65 }))
		local mine = metrics(view.units[1])
		eq(mine.drops.label:GetText(), "Cali della percentuale")
		eq(mine.drops.value:GetText(), "1 registrati\n0:06  Gorrak: da 90 % a 40 % in 0.5 secondi")
	end)
end)

---------------------------------------------------------------------------------------------------------------------
-- The parts the player turned off in the Features page (M23.4b, SPEC-03 §8.5)
---------------------------------------------------------------------------------------------------------------------
local A = "account.settings.features."

describe("the parts turned off in the Features page", function()
	before_boot(function(M)
		M.shipped = true
		M.features = { featuretoggles = true }
	end)

	local function set(id, on) truthy(Config():Set(A .. id, on), id) end
	local function wait() Mock.Advance(0.5, 0.05) end

	-- A recording with an aggro loss: the enemy goes from the tank to the player.
	local function lost(id)
		return add{ id = id, events = {
			{ 0, "C", 0, 0, 0, "1" }, { 0, "M", 0, 0, 0, "v" }, { 0, "T", 1 }, { 0, "A", 1, 2, 0, "1" },
			{ 0, "S", 1, 1, 0, "S", "-" }, { 100, "S", 1, 1, 0, "W", "S" }, { 200, "A", 1, 1, 2, "0", "1" },
			{ 400, "c" },
		} }
	end

	local function open(s)
		local view = openTab()
		view:Select(s.id)
		wait()
		return view
	end

	local function saved() return Config().Copy(sessions()) end

	it("starts with every part there", function()
		local view = open(lost("one"))
		truthy(view.segmented:IsShown())
		truthy(view.head.replay:IsShown())
		truthy(view.head.export:IsShown())
		truthy(view.timeline:IsShown())
		truthy(view.analytics:IsShown())
		truthy(view.losses[1]:IsShown(), "the Aggro lost card")
		truthy(view.losses[1].open:IsShown())
		eq(#Mock.errors, 0)
	end)

	it("takes each part out of the open report and brings it back, the report staying open", function()
		local view = open(lost("one"))
		local before = saved()
		local function parts()
			return { replay = view.head.replay:IsShown(), export = view.head.export:IsShown(),
				timeline = view.timeline:IsShown(), analytics = view.analytics:IsShown(),
				selector = view.segmented:IsShown(), loss = view.losses[1] ~= nil and view.losses[1]:IsShown() }
		end
		local all = parts()
		local expected = {
			replay = { replay = false },
			export = { export = false },
			aggroLost = { loss = false },
			analytics = { analytics = false, selector = false, export = false },
			timeline = { timeline = false, replay = false },
		}
		for _, id in ipairs({ "replay", "export", "aggroLost", "analytics", "timeline" }) do
			set(id, false)
			wait()
			local want = {}
			for k, v in pairs(all) do want[k] = v end
			for k, v in pairs(expected[id]) do want[k] = v end
			deepEq(parts(), want, id .. " off")
			eq(view.selected, "one", id .. ": the report stays")
			notNil(view.data, id)
			set(id, true)
			wait()
			deepEq(parts(), all, id .. " on again")
		end
		deepEq(sessions(), before, "no recording is touched")
		eq(#Mock.errors, 0)
	end)

	it("builds the report again with or without the losses of Aggro lost", function()
		local view = open(lost("one"))
		notNil(view.data.aggroLost)
		set("aggroLost", false)
		wait()
		isNil(view.data.aggroLost)
		falsy(Mock.ns.AggroLoss.On())
		set("aggroLost", true)
		wait()
		notNil(view.data.aggroLost)
		truthy(view.losses[1]:IsShown())
	end)

	it("closes the window with the reports off, never opens it by itself again, and saves nothing", function()
		local view = open(lost("one"))
		local before = saved()
		set("reports", false)
		wait()
		falsy(Mock.ns.ReportsWindow.IsShown())
		truthy(W():IsShown(), "the Monitor stays")
		truthy(W():Frame().tabs.compact.hidden.reports)
		falsy(view:IsVisible())
		falsy(Mock.ns.ReportsWindow.Open())
		bus().Emit("REPORT_REQUESTED", "one")
		wait()
		isNil(view.data, "nothing is built")
		local got, why
		Mock.ns.Report.Build("one", function(report, reason) got, why = report, reason end)
		eq(why, "off")
		isNil(got)
		set("reports", true)
		wait()
		falsy(Mock.ns.ReportsWindow.IsShown(), "it never opens by itself")
		falsy(W():Frame().tabs.compact.hidden.reports)
		Mock.ns.ReportsWindow.Open()
		wait()
		truthy(view:IsVisible())
		eq(view.selected, "one")
		notNil(view.data)
		deepEq(sessions(), before)
		eq(#Mock.errors, 0)
	end)

	it("opens nothing back when both switches return, but the Monitor the player left open", function()
		open(lost("one"))
		truthy(Config():Set(A .. "monitor", false))
		wait()
		falsy(W():IsShown())
		truthy(Mock.ns.ReportsWindow.IsShown(), "the Reports window stays")
		set("reports", false)
		wait()
		falsy(Mock.ns.ReportsWindow.IsShown())
		truthy(AzerothThreatwardenCharDB.ui.shown, "closed by the switches, not by the player")
		set("reports", true)
		wait()
		falsy(W():IsShown())
		falsy(Mock.ns.ReportsWindow.IsShown())
		truthy(Config():Set(A .. "monitor", true))
		wait()
		truthy(W():IsShown())
		falsy(Mock.ns.ReportsWindow.IsShown())
	end)

	it("cancels a build of the report that is running", function()
		lost("one")
		local AT = Mock.ns.Report.AT_ONCE
		Mock.ns.Report.AT_ONCE = 1
		local done, why
		Mock.ns.Report.Build("one", function(_, reason) done, why = true, reason end)
		isNil(done, "over several frames")
		set("reports", false)
		wait()
		truthy(done)
		eq(why, "off")
		Mock.ns.Report.AT_ONCE = AT
	end)

	it("closes the export box and drops what it was building", function()
		local view = open(lost("one"))
		Mock.RunScript(view.head.export, "OnClick")
		truthy(Mock.ns.ExportBox.frame:IsShown())
		set("export", false)
		falsy(Mock.ns.ExportBox.frame:IsShown())
		falsy(Mock.ns.Export.Building())
		falsy(Mock.ns.ExportBox.Open("fight", "one"))
		set("export", true)
		truthy(Mock.ns.ExportBox.Open("fight", "one"))
		wait()
		notNil(Mock.ns.ExportBox.text)
		eq(#Mock.errors, 0)
	end)

	it("leaves the columns of Aggro lost out of an export", function()
		lost("one")
		local with = #Mock.ns.Export.Columns("fight")
		set("aggroLost", false)
		eq(#Mock.ns.Export.Columns("fight"), with - 1)
	end)

	it("cancels a comparison and forgets the last one with Analytics off", function()
		lost("one")
		lost("two")
		local Compare = Mock.ns.Compare
		local key = Compare.HeaderKey(St().List()[1])
		local result
		Compare.Build(key, {}, nil, function(r) result = r end)
		wait()
		notNil(result)
		notNil(Compare.Current())
		set("analytics", false)
		isNil(Compare.Current())
		falsy(Mock.ns.Analytics.On())
		local got, why
		Compare.Build(key, {}, nil, function(r, reason) got, why = r, reason end)
		eq(why, "off")
		isNil(got)
		set("analytics", true)
		Compare.Build(key, {}, nil, function(r) result = r end)
		wait()
		notNil(Compare.Current())
		eq(#Mock.errors, 0)
	end)

	it("makes no summary while the reports are off, and makes the missing ones when they are back", function()
		local before = add{ id = "old" }
		wait()
		notNil(before.sum)
		set("reports", false)
		local s = add{ id = "new" }
		wait()
		isNil(s.sum)
		set("reports", true)
		wait()
		notNil(s.sum)
		eq(#Mock.errors, 0)
	end)

	it("says why Notice after a fight is off, and takes Last fight from the monitor", function()
		lost("one")
		W():Open()
		local last = Mock.ns.ThreatList.view.last
		truthy(last:IsShown())
		Mock.ns.SettingsWindow.Open("settings")
		local view = Mock.ns.SettingsWindow.View()
		view:Refresh()
		local f = view.settings
		truthy(f.notice.control:IsEnabled())
		set("reports", false)
		view:Refresh()
		falsy(f.notice.control:IsEnabled())
		eq(Mock.ns.Settings.OnDisabledHover("notice"), L().WHY_OFF_FEATURE:format(L().FEATURE_REPORTS))
		falsy(last:IsShown())
		set("reports", true)
		view:Refresh()
		truthy(f.notice.control:IsEnabled())
		truthy(last:IsShown())
		eq(#Mock.errors, 0)
	end)
end)
