-- Data/LastFight.lua with the windows that draw it (SPEC-03 §1.7, SPEC-07 §2.11, ADR 0037): the last valid readings stay
-- after a fight, and after the death of the only mob followed, until the next fight starts. The words and marks that say
-- they are not live, the mobs of the pull in the Monitor tab and in their own window, the cases that must not keep
-- anything, who may read the copy, its cost and its timer. Fight scripts: Tests/lib/fight.lua.

local FEATURES = { zeroclutter = false, monitor = true, multitarget = true, alerts = true, coach = true, recording = false,
	timetopull = true, callicons = false, preaggro = true }
before_boot(function(M) M.features = FEATURES end)

local function LF() return Mock.ns.LastFight end
local function TL() return Mock.ns.ThreatList end
local function V() return TL().view end
local function F() return V().focus end
local function FL() return Mock.ns.FocusList end
local function MW() return Mock.ns.MobWindow end
local function L() return Mock.ns.L end
local function Tip() return Mock.ns.Widgets.Tooltip end
local function set(path, value) truthy(Mock.ns.Config:Set(path, value)) end

local KOR = "\208\154\208\190\209\128"   -- a name in Cyrillic
local PARTY = {
	{ key = "tank", class = "WARRIOR", role = "TANK", name = "Bram" },
	{ key = "rogue", class = "ROGUE", role = "DAMAGER", name = "Kor" },
	{ key = "healer", class = "PRIEST", role = "HEALER", name = "Sela" },
}

local function newPull(def)
	def = def or {}
	set("account.settings.monitor.show", "manual")
	return Fight.new{
		player = { class = "MAGE", role = "DAMAGER" },
		party = def.party or PARTY,
		mobs = def.mobs or {
			{ key = "boss", tokens = { "target" }, name = "Gorrak", classification = "elite" },
			{ key = "loose", tokens = { "nameplate1" }, name = "Loose imp" },
			{ key = "close", tokens = { "nameplate2" }, name = "Close brute" },
		},
	}
end

local function threats(pull)
	return pull:threat("boss", "tank", 1000):threat("boss", "player", { raw = 800, scaled = 84 })
		:threat("boss", "rogue", { raw = 950, scaled = 95 }):threat("boss", "healer", { raw = 80, scaled = 8 })
		:threat("loose", "rogue", 500):threat("loose", "tank", { raw = 100, scaled = 20 })
		:threat("close", "tank", 1000):threat("close", "rogue", { raw = 950, scaled = 95 })
end

-- A fight of 4 s on the boss, with two more mobs.
local function fought(def)
	local pull = newPull(def)
	if def and def.outcome then pull:outcome(def.outcome) end
	if def and def.change then def.change(pull) end
	threats(pull:at(0):start())
	pull:to(4)
	return pull
end

local ONE = { { key = "boss", tokens = { "target" }, name = "Gorrak", classification = "elite" },
	{ key = "wolf", name = "Wolf" } }
local function alone(def)
	def = def or {}
	def.mobs = def.mobs or ONE
	local pull = newPull(def)
	if def.outcome then pull:outcome(def.outcome) end
	pull:at(0):start():threat("boss", "tank", 1000):threat("boss", "player", { raw = 800, scaled = 84 })
		:threat("boss", "rogue", { raw = 950, scaled = 95 }):threat("boss", "healer", { raw = 80, scaled = 8 })
	pull:to(4)
	return pull
end

local function text(fs) return fs:IsShown() and fs:GetText() or nil end
local function hover(frame)
	Mock.RunScript(frame, "OnEnter")
	local lines = table.concat(Tip().Lines() or {}, "\n")
	Mock.RunScript(frame, "OnLeave")
	return lines
end

-- The rows on screen as "token name state number", top to bottom.
local function drawn()
	local out = {}
	for _, w in ipairs(V().widgets) do
		if w:IsShown() and w.data then
			out[#out + 1] = ("%s %s %s %s"):format(w.data.record.unitToken, w.name:GetText(), w.badge:GetState(),
				w.bar:IsShown() and w.bar.number:GetText() or w.dash:GetText())
		end
	end
	return out
end

local function widget(token)
	for _, w in ipairs(V().widgets) do
		if w:IsShown() and w.data and w.data.record.unitToken == token then return w end
	end
end

local function mobRows(focus)
	local out = {}
	for _, w in ipairs(focus.rows) do
		if w:IsShown() and w.key then out[#out + 1] = w.name:GetText() .. " " .. w.badge:GetState() end
	end
	return out
end

local function retarget(key)
	Mock.units.SetToken("target", key)
	Mock.Fire("PLAYER_TARGET_CHANGED")
end

describe("the Monitor after a fight", function()
	it("keeps the rows of the last good read: names, states, numbers, order, the mob and who held it", function()
		local pull = fought()
		V():Layout(420, 320)
		local live = drawn()
		eq(#live, 4)
		local margin = widget("player").margin:GetText()
		pull:stop()
		eq(V().situation, "last")
		deepEq(drawn(), live)
		eq(widget("player").margin:GetText(), margin)
		Mock.Advance(21)
		deepEq(drawn(), live, "whatever the time")
		eq(text(V().mob), "Gorrak")
		eq(text(V().tank), "Tank: Bram")
		truthy(V().tankIcon:IsShown())
		eq(#Mock.errors, 0)
		eq(Mock.ns.Bus.errorCount, 0)
	end)

	it("says that it is not live: the tag, the footer, no state colour, no class colour, the words and icons kept", function()
		local pull = fought()
		pull:stop()
		Mock.Advance(25.5)
		eq(text(V().class), "Last fight")
		truthy(V().tag:IsShown())
		falsy(V().badge:IsShown(), "no state of now in the header")
		eq(text(V().quality), "Ended 25 s ago · last readings, not live")
		local w = widget("player")
		truthy(w.badge.muted)
		eq(w.badge.label:GetText(), "WARNING")
		truthy(w.badge.icon:IsShown())
		eq(w.stripe:GetAlpha(), TL().FROZEN_ALPHA)
		eq(w.bar.track:GetAlpha(), TL().FROZEN_ALPHA)
		isNil(w.classColor)
		local tip = hover(w)
		contains(tip, "Last fight · last readings, not live")
		contains(tip, "84 % (detected)")
		contains(tip, "Last read 25.")
		contains(hover(V().header), "Ended 25 s ago")
	end)

	it("has no trend, no prediction and no flash, and a live fight has its colours back", function()
		local pull = newPull()
		pull:at(0):start():threat("boss", "tank", 1000)
		for s = 0, 8 do pull:at(s * 0.5):threat("boss", "rogue", { raw = 400 + 40 * s, scaled = 50 + 4 * s }) end
		pull:to(4.2)
		local live = widget("party2")
		truthy(live.trend:IsShown() or live.time:IsShown(), "the fight had a trend")
		pull:stop()
		local w = widget("party2")
		falsy(w.trend:IsShown())
		falsy(w.time:IsShown())
		falsy(w.bar.predict:IsShown())
		local tip = hover(w)
		falsy(tip:find("Trend", 1, true))
		falsy(tip:find("redict", 1, true))
		threats(pull:start())
		pull:to(6)
		eq(V().situation, "list")
		falsy(widget("party2").badge.muted)
		eq(widget("party2").stripe:GetAlpha(), 1)
		falsy(V().tag:IsShown())
		eq(text(V().class), "Elite")
	end)

	it("stays whatever happens to the target", function()
		local pull = fought()
		pull:stop()
		local kept = drawn()
		for _, key in ipairs({ "loose", "healer", "boss" }) do
			retarget(key)
			Mock.Advance(1)
			deepEq(drawn(), kept, key)
			eq(text(V().mob), "Gorrak")
		end
		retarget(nil)
		deepEq(drawn(), kept, "no target")
		pull:vanish("boss")
		Mock.Advance(1)
		deepEq(drawn(), kept)
		contains(text(V().quality), "Ended")
	end)

	it("stays with its names and places when the group changes or ends", function()
		local pull = fought()
		pull:stop()
		local kept = drawn()
		Mock.group.Set{ members = { "healer", { key = "new", class = "HUNTER", name = "Zed" } } }
		Mock.Advance(1)
		deepEq(drawn(), kept, "party1 is another unit now")
		Mock.group.Set{ members = {} }
		Mock.Advance(1)
		deepEq(drawn(), kept)
	end)

	it("draws a name in another script with its font", function()
		local pull = fought({ party = { { key = "tank", class = "WARRIOR", role = "TANK", name = KOR .. "-" .. KOR .. "-Realm" },
			PARTY[2], PARTY[3] } })
		pull:stop()
		contains(widget("party1").name:GetText(), KOR)
		contains((widget("party1").name:GetFontObject():GetFont()), "NotoSans-")
		contains((V().tank:GetFontObject():GetFont()), "NotoSans-")
	end)

	it("sorts and pins on request, and a right click offers nothing", function()
		local pull = fought()
		pull:stop()
		isNil(TL().RowMenu(widget("party2").data))
		Mock.RunScript(widget("party2"), "OnMouseUp", "RightButton")
		falsy(Mock.ns.Widgets.Menu.IsShown and Mock.ns.Widgets.Menu.IsShown())
		TL().SetPinSelf(true)
		eq(drawn()[1]:match("^%S+"), "player")
		eq(#drawn(), 4)
	end)

	it("keeps the order by recent change it had", function()
		TL().SetSort("change")
		local pull = newPull()
		pull:at(0):start():threat("boss", "tank", 1000)
		for s = 0, 8 do
			pull:at(s * 0.5):threat("boss", "rogue", { raw = 100, scaled = 40 })
				:threat("boss", "healer", { raw = 100, scaled = 10 + 3 * s })
		end
		pull:to(4.1)
		local live = drawn()
		eq(live[1]:match("^%S+"), "party3")
		pull:stop()
		deepEq(drawn(), live)
	end)

	it("keeps the window's height", function()
		local pull = fought()
		Mock.Advance(3)
		local height = Mock.ns.Window.frame:GetHeight()
		pull:stop()
		Mock.Advance(5)
		eq(Mock.ns.Window.frame:GetHeight(), height)
	end)

	it("is there when the window was closed at the end of the fight, or closed itself after it", function()
		local pull = fought()
		local kept = drawn()
		Mock.ns.Window:Close()
		pull:to(5):stop()
		Mock.Advance(30.5)
		Mock.ns.Window:Open()
		deepEq(drawn(), kept)
		contains(text(V().quality), "Ended 30 s ago")
	end)
end)

describe("the mob followed goes during the fight", function()
	it("keeps its last readings when no other is followed, and says that it died", function()
		local pull = alone()
		local live = drawn()
		pull:die("boss"):to(5)
		eq(V().situation, "last")
		deepEq(drawn(), live)
		eq(text(V().mob), "Gorrak")
		eq(text(V().quality), "Target died · last readings, not live")
		retarget(nil)
		pull:to(7)
		deepEq(drawn(), live, "the corpse deselected")
		eq(text(V().quality), "Target died · last readings, not live", "and still died")
		pull:stop()
		contains(text(V().quality), "Ended 0 s ago")
		deepEq(drawn(), live)
	end)

	it("keeps the whole list when the client empties it unit by unit before saying the mob is dead", function()
		local pull = alone()
		local live = drawn()
		Mock.threat.Wipe("boss")
		for _, token in ipairs({ "player", "party1", "party2", "party3" }) do
			Mock.Fire("UNIT_THREAT_SITUATION_UPDATE", token)
		end
		Mock.Fire("UNIT_THREAT_LIST_UPDATE", "target")
		pull:to(4.5):die("boss"):to(5)
		deepEq(drawn(), live)
	end)

	it("says it was lost when it vanished", function()
		local pull = alone()
		pull:vanish("boss"):to(5)
		eq(V().situation, "last")
		eq(text(V().quality), "Target lost · last readings, not live")
	end)

	it("is live again with the next mob, at once, and never shows the old rows for it", function()
		local pull = alone()
		pull:die("boss"):to(5)
		Mock.units.Get("wolf").combat = true
		retarget("wolf")
		eq(V().situation, "empty", "nobody on its list yet")
		eq(text(V().mob), "Wolf")
		eq(#drawn(), 0)
		pull:threat("wolf", "tank", 100):to(5.5)
		eq(V().situation, "list")
		deepEq(drawn(), { "party1 Bram safe 100 %" })
		pull:die("wolf"):to(6)
		eq(text(V().mob), "Wolf", "the last one followed")
		deepEq(drawn(), { "party1 Bram safe 100 %" })
	end)

	it("changes nothing while another mob is followed", function()
		local pull = fought()
		pull:die("boss")
		retarget("loose")
		pull:to(5)
		eq(V().situation, "list")
		eq(text(V().mob), "Loose imp")
		falsy(V().tag:IsShown())
	end)

	it("shows today's message for a last mob nobody could read, then the one that could at the end", function()
		local pull = alone()
		pull:outcome("none")
		Mock.units.Get("wolf").combat = true
		pull:threat("wolf", "tank", 100)
		retarget("wolf")
		pull:to(6):die("wolf"):to(7)
		eq(V().situation, "died")
		eq(text(V().mob), "Target died")
		pull:stop()
		eq(text(V().mob), "Gorrak")
	end)
end)

describe("the next fight", function()
	it("starts clean: no drawing of it ever shows a row of the one before", function()
		local pull = fought()
		pull:stop()
		Mock.Advance(2)
		Mock.units.Add("second", { name = "Second", hostile = true, combat = true })
		retarget("second")
		local seen = {}
		local redraw = V().Redraw
		V().Redraw = function(self)
			redraw(self)
			if Mock.combat.In == nil or Mock.ns.ThreatScanner.inCombat then
				seen[#seen + 1] = self.situation .. " " .. tostring(self.mob:GetText()) .. " " .. self.shownRows
			end
		end
		pull:start()
		Mock.Advance(0.1)
		truthy(#seen > 0)
		for _, s in ipairs(seen) do
			falsy(s:find("last", 1, true), s)
			truthy(s:find("Second 0", 1, true), s)
		end
		eq(LF().count, 0)
		pull:threat("second", "player", 100)
		Mock.Advance(1)
		eq(#drawn(), 1)
	end)

	it("without a mob forgets too, in the list of the mobs as well", function()
		local pull = fought()
		retarget(nil)
		for i = 1, 2 do pull:token("nameplate" .. i, nil) end
		pull:stop()
		eq(V().situation, "last")
		pull:start()
		ne(V().situation, "last")
		eq(#drawn(), 0)
		falsy(F().bar:IsShown())
		pull:to(9):stop()
		Mock.Advance(1)
		eq(LF().count, 0, "and a fight with no reading keeps nothing")
		eq(LF().Mobs.count, 0)
		ne(V().situation, "last")
	end)
end)

describe("what could not be read", function()
	it("state only: the states stay, the numbers stay a dash", function()
		local pull = fought({ outcome = "state" })
		local live = drawn()
		eq(#live, 4)
		pull:stop()
		eq(V().situation, "last")
		deepEq(drawn(), live)
		contains(live[1], L().MON_DASH)
		contains(hover(widget("party1")), "State only")
	end)

	it("nothing: today's messages, no copy", function()
		local pull = fought({ outcome = "none" })
		pull:stop()
		Mock.Advance(2)
		eq(V().situation, "ended")
		eq(LF().count, 0)
		falsy(F().bar:IsShown())
		eq(text(V().mob), "Combat ended")
	end)

	it("a secret row among the others stays Unknown with its reason, and no secret value is kept", function()
		local pull = alone()
		pull:secrets{ values = function(unit) return unit == "party2" end, state = function(unit) return unit == "party2" end }
		pull:to(7):stop()
		eq(V().situation, "last")
		local w = widget("party2")
		eq(w.badge:GetState(), "unknown")
		eq(w.bar.number:GetText(), "?")
		contains(hover(w), "Secret value")
		for i = 1, LF().count do
			for key, value in pairs(LF().rows[i]) do falsy(Mock.ns.Compat.IsSecret(value), key) end
		end
	end)

	it("a mob with a secret name is Unknown mob", function()
		local pull = fought({ change = function(p) p:secrets{ identity = true } end })
		pull:stop()
		eq(V().situation, "last")
		eq(text(V().mob), "Unknown mob")
	end)
end)

describe("the other mobs of the pull", function()
	it("the bar and the open list stay after the fight, as they were, and say so", function()
		local pull = fought()
		truthy(FL().SetOpen(true))
		V():Layout(380, 320)
		local live = mobRows(F())
		eq(#live, 3)
		pull:stop()
		Mock.Advance(3.5)
		truthy(F().bar:IsShown())
		truthy(F().list:IsShown())
		deepEq(mobRows(F()), live)
		eq(text(F().barWord), "Last fight")
		truthy(F().barBadge.muted)
		eq(text(V().quality), "Ended 3 s ago · last readings, not live")
		local w = F().rows[1]
		truthy(w.badge.muted)
		contains(hover(w), "last readings, not live")
		falsy(hover(w):find("Click", 1, true), "nothing to click")
		contains(hover(F().bar), "last readings, not live")
		falsy(w.pull and w.pull:IsShown(), "no time to pull")
		eq(#Mock.errors, 0)
	end)

	it("a click on a kept row pins nothing", function()
		local pull = fought()
		truthy(FL().SetOpen(true))
		V():Layout(380, 320)
		pull:stop()
		for _, w in ipairs(F().rows) do
			if w:IsShown() then Mock.RunScript(w, "OnMouseUp", "LeftButton") end
		end
		isNil(Mock.ns.TargetTracker.Pinned())
		truthy(F().list:IsShown(), "and the list stays")
		Mock.RunScript(F().bar, "OnMouseUp", "LeftButton")
		falsy(F().list:IsShown(), "the bar still closes it")
		eq(#drawn(), 4)
		truthy(FL().SetOpen(true))
	end)

	it("keeps who held a mob when the group changes", function()
		local pull = fought()
		truthy(FL().SetOpen(true))
		V():Layout(380, 320)
		pull:stop()
		local function holders()
			local out = {}
			for _, w in ipairs(F().rows) do if w:IsShown() then out[#out + 1] = w.holder:GetText() .. "|" .. w.closest:GetText() end end
			return table.concat(out, " ")
		end
		local kept = holders()
		contains(kept, "Bram")
		Mock.group.Set{ members = { { key = "new", class = "HUNTER", name = "Zed" } } }
		Mock.Advance(1)
		V():Redraw()
		eq(holders(), kept)
	end)

	it("in their own window the list stays, and the next fight starts it again", function()
		set("char.ui.mobs.window", true)
		local pull = fought()
		local view = MW().frame.view
		local live = mobRows(view.focus)
		eq(#live, 3)
		pull:stop()
		Mock.Advance(2.5)
		truthy(view.focus.list:IsShown())
		deepEq(mobRows(view.focus), live)
		contains(view.quality:GetText(), "Ended 2 s ago")
		pull:start()
		local now = mobRows(view.focus)
		for _, r in ipairs(now) do contains(r, "unknown", "read again from nothing") end
		threats(pull):to(9)
		deepEq(mobRows(view.focus), live)
		falsy(view.focus.rows[1].badge.muted)
	end)

	it("in combat the list stays once no mob is left, and is live with the next one", function()
		set("char.ui.mobs.window", true)
		local pull = fought()
		local view = MW().frame.view
		local live = mobRows(view.focus)
		pull:die("boss"):die("loose"):die("close")
		pull:to(6)
		eq(select(2, Mock.ns.MobTracker.List()), 0)
		deepEq(mobRows(view.focus), live)
		contains(view.quality:GetText(), "Target died")
		Mock.units.Add("add", { name = "Add", hostile = true, combat = true })
		Mock.plates.Show("nameplate5", "add")
		pull:threat("add", "tank", 100):to(8)
		deepEq(mobRows(view.focus), { "Add safe" })
		falsy(view.focus.frozen)
	end)

	it("the pre-aggro line has its place under the kept bar", function()
		Mock.instance.Set({ type = "party" })
		set("account.settings.mobs.preAggro", true)
		local pull = fought()
		pull:stop()
		Mock.units.Add("orc", { name = "Orc", hostile = true })
		Mock.plates.Show("nameplate7", "orc")
		Mock.Advance(2)
		truthy(V().preaggro:IsShown())
		truthy(F().bar:IsShown())
		local _, above = V().preaggro:GetPoint(1)
		eq(above, F().bar)
		eq(#drawn(), 4)
	end)
end)

describe("who reads the kept readings", function()
	it("the model, the states and the tracker keep their rules", function()
		local pull = fought()
		pull:stop()
		Mock.Advance(2)
		for i = 1, Mock.ns.ThreatModel.count do
			truthy(Mock.ns.ThreatModel.rows[i].stale)
			eq(Mock.ns.ThreatModel.rows[i].state, "UNKNOWN")
		end
		eq(Mock.ns.MobTracker.count, 0)
	end)

	it("no alert and no tip comes from them", function()
		local pull = alone()
		pull:die("boss"):to(6)
		local raised = 0
		Mock.ns.Bus.On("ALERT_RAISED", function() raised = raised + 1 end)
		Mock.ns.Bus.On("COACH_TIP", function(tip) if tip then raised = raised + 1 end end)
		pull:to(12)
		eq(raised, 0)
		isNil(Mock.ns.Coach.Current())
		pull:stop()
		Mock.Advance(5)
		eq(raised, 0)
	end)

	it("no module but the two lists and the mob window names them", function()
		local toc = T.readFile("AzerothThreatwarden/AzerothThreatwarden.toc")
		local users = {}
		for file in toc:gmatch("[^\r\n]+") do
			if file:find("%.lua$") and not file:find("^Locales") and not file:find("^#") then
				local source = T.readFile("AzerothThreatwarden/" .. file:gsub("\\", "/"))
				if source and source:find("ns%.LastFight") then users[#users + 1] = file end
			end
		end
		deepEq(users, { "Data\\LastFight.lua", "UI\\FocusList.lua", "UI\\ThreatList.lua", "UI\\MobWindow.lua" })
	end)

	it("the demo hides them, and they are back after it", function()
		local pull = fought()
		pull:stop()
		local kept = drawn()
		truthy(Mock.ns.Demo.Start())
		Mock.Advance(1)
		eq(V().situation, "list")
		falsy(V().tag:IsShown())
		falsy(LF().Shown())
		Mock.ns.Demo.Stop()
		deepEq(drawn(), kept)
	end)

	it("nothing is saved, and a /reload loses them", function()
		local pull = fought()
		pull:stop()
		Mock.Reload()
		eq(LF().count, 0)
		falsy(LF().Shown())
	end)
end)

describe("the age in the footer", function()
	it("changes once a second, then once a minute, with one timer, only while the window is shown", function()
		local pull = fought()
		pull:stop()
		local aged = 0
		Mock.ns.Bus.On("LAST_FIGHT_AGED", function() aged = aged + 1 end)
		Mock.Advance(30)
		truthy(aged >= 28 and aged <= 30, "once a second: " .. aged)
		Mock.Advance(30.5)
		contains(text(V().quality), "Ended 1 min ago")
		aged = 0
		Mock.Advance(300)
		eq(aged, 5)
		contains(text(V().quality), "Ended 6 min ago")
		Mock.ns.Window:Close()
		Mock.Advance(61)
		aged = 0
		Mock.Advance(300)
		eq(aged, 0, "closed: nothing runs")
		Mock.ns.Window:Open()
		contains(text(V().quality), "Ended 12 min ago")
		Mock.Advance(60)
		eq(aged, 1)
	end)

	it("is one clock only: a new fight does not leave a second one, and the next end counts once a second again", function()
		local pull = fought()
		pull:stop()
		Mock.Advance(3)
		local again = threats(pull:start())
		again:to(5)                      -- COMBAT_STARTED with the clock of the fight before still armed
		Mock.Advance(2)
		local aged = 0
		Mock.ns.Bus.On("LAST_FIGHT_AGED", function() aged = aged + 1 end)
		again:to(20)
		eq(aged, 0, "no clock in combat")
		again:stop()
		aged = 0
		Mock.Advance(30)
		truthy(aged >= 28 and aged <= 30, "once a second, not twice: " .. aged)
	end)

	it("draws the footer only", function()
		local pull = fought()
		pull:stop()
		Mock.Advance(3)
		local redraws = V().redraws
		Mock.Advance(10)
		eq(V().redraws, redraws)
	end)

	it("has no timer in combat", function()
		local pull = alone()
		pull:die("boss"):to(5)
		local aged = 0
		Mock.ns.Bus.On("LAST_FIGHT_AGED", function() aged = aged + 1 end)
		pull:to(15)
		eq(aged, 0)
	end)

	it("in the narrowest window says its first half, with the rest in the tooltip, beside the report's button", function()
		for _, locale in ipairs({ "enUS", "itIT", "elGR", "nlNL", "viVN" }) do
			boot(function(M) M.features, M.player.locale = FEATURES, locale end)
			local pull = fought()
			pull:stop()
			V():Layout(220, 260)
			local quality, last = V().quality, V().last
			local words = quality:GetText()
			falsy(words:find(L().MON_LAST_NOTE, 1, true), locale)
			falsy(V().footerCut, locale .. ": the half fits")
			truthy(last:IsShown(), locale)
			contains(hover(V().footer), L().MON_LAST_NOTE, locale)
			eq(text(V().class), L().MON_LAST_TAG, locale)
			-- the name gives way to the tag, and both stay inside
			local used = V().mob:GetWidth() + 8 + V().class:GetStringWidth() + 4
			truthy(used <= V().contentWidth + 0.5, ("%s: %.0f of %.0f"):format(locale, used, V().contentWidth))
			truthy(V().mob:GetWidth() >= 24, locale .. ": the name is still there")
		end
	end)

	it("is in Italian", function()
		boot(function(M) M.features, M.player.locale = FEATURES, "itIT" end)
		local pull = fought()
		pull:stop()
		V():Layout(420, 320)
		Mock.Advance(25.5)
		eq(text(V().class), "Ultimo combattimento")
		eq(text(V().quality), "Finito 25 s fa · ultime letture, non in diretta")
	end)
end)

describe("the cost of the copy (ARC-06)", function()
	it("allocates nothing per scan and per tick of the mobs after the warm-up", function()
		local pull = fought()
		local Scanner, Bus = Mock.ns.ThreatScanner, Mock.ns.Bus
		Mock.ns.Window:Close()
		local kept = 0
		local function step()
			Scanner.scans = Scanner.scans + 1
			Bus.Emit("THREAT_UPDATED", Mock.ns.ThreatModel.mobKey)
			kept = kept + LF().count
		end
		for _ = 1, 50 do step() end
		local grown = math.huge
		for _ = 1, 3 do
			collectgarbage("collect")
			collectgarbage("stop")
			local before = collectgarbage("count")
			for _ = 1, 300 do step() end
			grown = math.min(grown, collectgarbage("count") - before)
			collectgarbage("restart")
		end
		truthy(kept > 0)
		truthy(grown < 2, ("grew by %.1f KB"):format(grown))
		pull:stop()
	end)
end)
