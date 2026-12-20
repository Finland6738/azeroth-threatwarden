-- The secondary marks of M8.4 (SPEC-07 §5.3, §6; ui-style 4.4): every mark of the table in "icons and words", "words
-- only" and "icons only" in the monitor, the pull bar, the Dungeon Focus and the Coach strip; the state badge the same
-- in every mode (AC-01); nothing lost (the tooltips); the words in their cells at the minimum width, in English and
-- Italian; the change without /reload; nothing made with the default marks or with the switch off.

local ON = { monitor = true, multitarget = true, alerts = true, coach = true, recording = false, accessibility = true }
before_boot(function(M) M.features = ON end)

local function Th() return Mock.ns.Theme end
local function C() return Mock.ns.Config end
local function V() return Mock.ns.ThreatList.view end
local function F() return V().focus end
local function S() return V().strip end
local function L() return Mock.ns.L end
local function Tip() return Mock.ns.Widgets.Tooltip end

local function marks(mode) truthy(C():Set("account.settings.marks", mode), mode) end

local PARTY = {
	{ key = "tank", class = "WARRIOR", role = "TANK", name = "Bram" },
	{ key = "rogue", class = "ROGUE", role = "DAMAGER", name = "Kor" },
	{ key = "healer", class = "PRIEST", role = "HEALER", name = "Sela" },
}

-- The tank holds the boss, the rogue climbs on it; a second mob is on the rogue.
local function pull(outcome)
	local p = Fight.new{
		player = { class = "MAGE", role = "DAMAGER", ranged = true },
		party = PARTY,
		mobs = {
			{ key = "boss", tokens = { "target" }, name = "Gorrak", classification = "worldboss" },
			{ key = "loose", tokens = { "nameplate1" }, name = "Loose imp" },
		},
	}
	if outcome then p:outcome(outcome) end
	p:at(0):start():threat("boss", "tank", 1000):threat("boss", "player", { raw = 300, scaled = 30 })
		:threat("boss", "rogue", { raw = 200, scaled = 20 }):threat("boss", "healer", { raw = 100, scaled = 8 })
		:threat("loose", "rogue", 500):threat("loose", "tank", { raw = 100, scaled = 20 })
	for i = 1, 12 do
		p:at(i * 0.5):threat("boss", "rogue", { raw = 200 + i * 40, scaled = 20 + i * 4 })
	end
	p:to(4)
	return p
end

local function wide() V():Layout(380, 320) end

local function widget(token)
	for _, w in ipairs(V().widgets) do
		if w:IsShown() and w.data and w.data.record.unitToken == token then return w end
	end
end

local function shownWord(icon)
	local w = icon.word
	if w and w:IsShown() then return w:GetText() end
	return nil
end

-- What a mark shows: "icon", the word, both joined (never expected) or nil.
local function shows(icon)
	local out = icon:IsShown() and "icon" or nil
	local word = shownWord(icon)
	if word then out = out and (out .. "+" .. word) or word end
	return out
end

local function hover(frame)
	Mock.RunScript(frame, "OnEnter")
	local lines = Tip().Lines()
	local text = table.concat(lines, "\n")
	Mock.RunScript(frame, "OnLeave")
	return text
end

describe("Theme.Mark (SPEC-07 §5.3)", function()
	local IDS = { "tank", "holder", "role-tank", "role-healer", "role-dps", "trend-up", "trend-down", "trend-flat",
		"predict", "stale", "pin", "coach", "mute", "pull" }

	it("draws every icon with the default marks and with icons only", function()
		for _, mode in ipairs({ "both", "icons" }) do
			marks(mode)
			eq(Th().MarksMode(), mode)
			for _, id in ipairs(IDS) do
				local icon, word = Th().Mark(id)
				eq(icon, true, mode .. " " .. id)
				isNil(word, mode .. " " .. id)
			end
		end
	end)

	it("gives each mark its short word in words only; the pull bar has none", function()
		marks("text")
		for _, id in ipairs(IDS) do
			local icon, key = Th().Mark(id)
			falsy(icon, id)
			if id == "pull" then
				isNil(key)
			else
				Mock.WholeLocales()
				truthy(key and rawget(Mock.ns.Locale.Strings("enUS"), key), id)
				truthy(rawget(Mock.ns.Locale.Strings("itIT"), key), id)
			end
		end
		eq(L().MARK_UP, "+") eq(L().MARK_DOWN, "−") eq(L().MARK_FLAT, "=")
		eq(L().MARK_HEALER, "Heal") eq(L().MARK_OLD, "old")
	end)

	it("never touches a state icon: the badge keeps its icon and word in every mode (AC-01)", function()
		pull()
		wide()
		local seen = {}
		for _, mode in ipairs({ "both", "text", "icons" }) do
			marks(mode)
			for _, token in ipairs({ "player", "party1", "party2" }) do
				local b = widget(token).badge
				truthy(b:IsShown() and b.icon:IsShown() and b.label:IsShown(), mode .. " " .. token)
				local now = b:GetState() .. ":" .. b.label:GetText()
				seen[token] = seen[token] or now
				eq(now, seen[token], mode .. " " .. token)
			end
			truthy(V().badge.icon:IsShown() and V().badge.label:IsShown(), mode)
		end
	end)
end)

describe("the monitor rows", function()
	it("show icons and make no word with the default marks", function()
		pull()
		wide()
		local w = widget("party2")
		eq(shows(w.role), "icon")
		eq(shows(widget("party1").tank), "icon", "the tank holds the boss")
		eq(shows(widget("party2").tank), nil, "the rogue does not")
		for _, row in ipairs(V().widgets) do
			isNil(row.role.word) isNil(row.tank.word) isNil(row.trend.word) isNil(row.bar.predict.word)
		end
		falsy(V().staleIcon:IsShown())
	end)

	it("write the role, the holder and the trend in words only, and come back", function()
		pull()
		wide()
		marks("text")
		local tank, rogue = widget("party1"), widget("party2")
		eq(shows(tank.role), "Tank")
		eq(shows(tank.tank), "Aggro")
		eq(shows(rogue.role), "DPS")
		eq(shows(widget("party3").role), "Heal")
		eq(shows(rogue.tank), nil)
		local trend = shows(rogue.trend) or rogue.time:GetText()
		truthy(trend == "+" or (rogue.time:IsShown() and trend:find("~")), tostring(trend))
		eq(shows(widget("party3").trend), "=")
		falsy(V().tankIcon:IsShown(), "the tank line already says Tank")
		local _, _, _, x = V().tank:GetPoint(1)
		eq(x, 0)
		marks("both")
		eq(shows(tank.role), "icon")
		eq(shows(tank.tank), "icon")
		eq(shows(rogue.trend) == "icon" or rogue.time:IsShown(), true)
		truthy(V().tankIcon:IsShown())
		_, _, _, x = V().tank:GetPoint(1)
		eq(x, 14)
		eq(#Mock.errors, 0)
	end)

	it("lose nothing: the tooltip says the role, who holds the mob and the trend", function()
		pull()
		wide()
		for _, mode in ipairs({ "both", "text", "icons" }) do
			marks(mode)
			contains(hover(widget("party1")), "Role: Tank", mode)
			contains(hover(widget("party1")), "Holds the mob", mode)
			contains(hover(widget("party2")), "Role: Damage", mode)
			contains(hover(widget("party2")), "Trend", mode)
		end
	end)

	it("write the prediction as ~ and the old data as old, in the icon's place", function()
		local bar = Mock.ns.Widgets.ThreatBar(UIParent, {})
		bar:Set(80, "warning", false, true)
		eq(shows(bar.predict), "icon")
		marks("text")
		bar:Set(80, "warning", false, true)
		eq(shows(bar.predict), "~")
		bar:Set(80, "warning", false, false)
		eq(shows(bar.predict), nil)
		pull()
		wide()
		Mock.combat.Leave()
		Mock.Advance(2)
		eq(V().situation, "last", "the last readings, not old ones (Tests/test_last_fight.lua)")
		eq(shows(widget("player").trend), nil)
	end)

	it("write the old data of a fight nobody could read as old", function()
		pull("none")
		wide()
		marks("text")
		Mock.combat.Leave()
		Mock.Advance(2)
		eq(V().situation, "ended")
		eq(shows(widget("player").trend), "old")
		contains(hover(widget("player")), "Stale: last read")
		marks("icons")
		eq(shows(widget("player").trend), "icon")
	end)

	it("changes the marks of a hidden view when it is shown again", function()
		pull()
		wide()
		Mock.ns.Window:Close()
		marks("text")
		Mock.ns.Window:Open()
		Mock.ns.Window:SelectTab("monitor")
		wide()
		eq(shows(widget("party1").role), "Tank")
	end)
end)

describe("the footer", function()
	it("keeps its words in words only and with icons and words", function()
		pull()
		for _, mode in ipairs({ "both", "text" }) do
			marks(mode)
			truthy(V().quality:IsShown(), mode)
			falsy(V().staleIcon:IsShown(), mode)
		end
	end)

	it("in icons only says nothing but a warning icon for poor data, with the words in the tooltip", function()
		pull()
		marks("icons")
		falsy(V().quality:IsShown())
		falsy(V().staleIcon:IsShown(), "good data: nothing")
		contains(hover(V().footer), "s ago · ")
		Mock.combat.Leave()
		Mock.Advance(2)
		falsy(V().quality:IsShown())
		contains(hover(V().footer), "s ago · last readings, not live")
	end)

	it("shows the warning icon when the reads are poor", function()
		marks("icons")
		pull("none")
		truthy(V().staleIcon and V().staleIcon:IsShown())
		eq(V().staleIcon.name, "stale")
		local tip = hover(V().footer)
		contains(tip, "0 % valid")
		-- never the colour alone (ui-style 4.4): the icon stays before the words, and "!" in words only
		marks("both")
		truthy(V().staleIcon:IsShown())
		truthy(V().quality:IsShown())
		local _, _, _, x = V().quality:GetPoint(1)
		eq(x, Mock.ns.ThreatList.WARN_INSET, "the words make room for the icon")
		falsy(V().quality:GetText():find("!", 1, true))
		marks("text")
		falsy(V().staleIcon:IsShown())
		eq(V().quality:GetText():sub(1, 2), "! ")
		_, _, _, x = V().quality:GetPoint(1)
		eq(x, 0)
	end)

	it("keeps the words of the demo, which are no mark", function()
		Mock.ns.Window:Open()
		marks("icons")
		Mock.ns.Demo.Start()
		Mock.Advance(0.5)
		truthy(V().quality:IsShown())
		eq(V().quality:GetText(), L().MON_DEMO)
	end)
end)

describe("the pull bar and the Dungeon Focus", function()
	it("shows the icon and the words, the words alone, or the icon and the number", function()
		pull()
		wide()
		local bar = F()
		truthy(bar.bar:IsShown())
		truthy(bar.barIcon:IsShown())
		eq(bar.barLabel:GetText(), "Pull · 2")
		marks("text")
		falsy(bar.barIcon:IsShown())
		isNil(shownWord(bar.barIcon))
		eq(bar.barLabel:GetText(), "Pull · 2")
		local _, _, _, x = bar.barLabel:GetPoint(1)
		eq(x, 4)
		marks("icons")
		truthy(bar.barIcon:IsShown())
		eq(bar.barLabel:GetText(), "2")
		contains(hover(bar.bar), "Pull · 2")
	end)

	it("writes who holds a mob as Tank or Aggro", function()
		pull()
		wide()
		truthy(Mock.ns.FocusList.SetOpen(true))
		wide()
		marks("text")
		local words = {}
		for _, w in ipairs(F().rows) do
			if w:IsShown() and w.key then words[w.name:GetText()] = shows(w.holderIcon) end
		end
		eq(words.Gorrak, "Tank")
		eq(words["Loose imp"], "Aggro")
		marks("icons")
		for _, w in ipairs(F().rows) do
			if w:IsShown() and w.key then eq(shows(w.holderIcon), "icon") end
		end
		eq(#Mock.errors, 0)
	end)

	it("pins with the icon or the word, and the tooltip says it", function()
		pull()
		wide()
		truthy(Mock.ns.FocusList.SetOpen(true))
		for _, w in ipairs(F().rows) do
			if w:IsShown() and w.name:GetText() == "Loose imp" then Mock.RunScript(w, "OnMouseUp", "LeftButton") break end
		end
		truthy(V().unpin:IsShown())
		eq(shows(V().unpin.icon), "icon")
		eq(V().unpin:GetWidth(), 14)
		marks("text")
		eq(shows(V().unpin.icon), "Pinned")
		truthy(V().unpin:GetWidth() >= V().unpin.icon.word:GetStringWidth())
		local _, _, _, x = V().mob:GetPoint(1)
		eq(x, V().unpin:GetWidth())
		contains(hover(V().unpin), "Pinned mob")
		marks("icons")
		eq(shows(V().unpin.icon), "icon")
		_, _, _, x = V().mob:GetPoint(1)
		eq(x, 14)
	end)
end)

describe("the time to pull in the three modes (SPEC-07 §8.8, M11.3)", function()
	before_boot(function(M)
		M.features = { zeroclutter = false, monitor = true, multitarget = true, recording = false, accessibility = true,
			timetopull = true }
	end)

	it("keeps the number in every mode, with the predict icon but in words only", function()
		pull()
		wide()
		truthy(Mock.ns.FocusList.SetOpen(true))
		wide()
		local entry = Mock.ns.MobTracker.List()
		local loose
		for i = 1, 4 do
			if entry[i] and Mock.ns.MobTracker.NameOf(entry[i].key) == "Loose imp" then loose = entry[i] end
		end
		truthy(loose)
		local function draw()
			loose.pullIn, loose.pullUnit, loose.pullConfidence = 4, loose.top or loose.holder, "high"
			loose.mode, loose.state, loose.reason = "values", "DANGER", "close"
			F():Draw()
		end
		local function cell()
			for _, w in ipairs(F().rows) do
				if w:IsShown() and w.key == loose.key then return w end
			end
		end
		for _, mode in ipairs({ "both", "text", "icons" }) do
			marks(mode)
			draw()
			local w = cell()
			eq(w.pull:GetText(), "~4 s", mode)
			truthy(w.pull:IsShown(), mode)
			eq(w.predict:IsShown(), mode ~= "text", mode)
			isNil(w.predict.word, "no second ~ in " .. mode)
			eq(F().barPredict:IsShown(), mode ~= "text", mode)
			contains(F().barWord:GetText(), "~4 s", mode)
		end
		eq(#Mock.errors, 0)
	end)
end)

describe("the Coach strip", function()
	it("writes Coach, Muted and ~ in words only", function()
		pull()
		wide()
		S().contentWidth = 360
		Mock.ns.Alerts.ToggleMute()
		Mock.Advance(3)
		marks("text")
		eq(S().kind, "tip")
		eq(shows(S().coachIcon), "Coach")
		eq(shows(S().muteIcon), "Muted")
		contains(hover(S()), "Advice")
		contains(hover(S()), "muted")
		S():Draw("tip", "x", nil, "predicted", "medium")
		eq(shows(S().predictIcon), "~")
		marks("icons")
		eq(shows(S().coachIcon), "icon")
		eq(shows(S().muteIcon), "icon")
		S():Draw("tip", "x", nil, "predicted", "medium")
		eq(shows(S().predictIcon), "icon")
	end)

	it("leaves a word out rather than squeezing the text, which keeps at least MIN_TEXT", function()
		pull()
		marks("text")
		Mock.ns.Alerts.ToggleMute()
		S().contentWidth = 100
		S():Draw("tip", "x", nil, "predicted", "medium")
		isNil(shownWord(S().muteIcon))
		truthy(S().text:GetWidth() >= 10)
		contains(hover(S()), "muted")
	end)
end)

-- The words in their places at the narrowest window: 220 pt (content 204). A column that cannot hold its word is
-- given up and the tooltip says it (SPEC-07 §5.3).
local function narrow()
	V():Layout(220, 200)
	local c = V().columns
	local right = c.nameX + c.name
	truthy(right <= 204, "the name ends inside the row: " .. right)
	truthy(c.name >= 20)
	for _, w in ipairs(V().widgets) do
		if w:IsShown() and w.data then
			for _, icon in ipairs({ w.role, w.tank, w.trend }) do
				local word = shownWord(icon) and icon.word
				if word then
					local cell = icon == w.trend and Mock.ns.ThreatList.TREND_WIDTH
						or (icon == w.role and (c.tankX - c.roleX) or (c.nameX - c.tankX))
					truthy(word:GetStringWidth() <= cell, word:GetText() .. " fits " .. cell)
				end
			end
		end
	end
	return c
end

local function wordsFit()
	for _, id in ipairs({ "trend-up", "trend-down", "trend-flat", "stale" }) do
		local _, key = Th().Mark(id)
		truthy(#L()[key] * 6 <= Mock.ns.ThreatList.TREND_WIDTH + 2, key)
	end
end

describe("the words at the minimum size", function()
	it("fit in English: the role column goes, the holder stays", function()
		marks("text")
		pull()
		local c = narrow()
		falsy(c.showRole)
		truthy(c.showTank)
		eq(shows(widget("party1").tank), "Aggro")
		wordsFit()
		eq(#Mock.errors, 0)
	end)

	it("give a column up before the name gets narrow", function()
		marks("text")
		pull()
		wide()
		truthy(V().columns.showRole)
		V():Layout(270, 200)
		local c = V().columns
		truthy(c.name >= Mock.ns.ThreatList.NAME_MIN or not c.showRole)
		marks("both")
		truthy(V().columns.showRole, "icons need less room")
	end)

	describe("in Italian", function()
		before_boot(function(M)
			M.player.locale = "itIT"
			M.features = ON
		end)

		it("fit, and the tooltip keeps what has no room", function()
			marks("text")
			pull()
			local c = narrow()
			falsy(c.showRole)
			if not c.showTank then isNil(shownWord(widget("party1").tank)) end
			contains(hover(widget("party1")), L().TIP_HOLDS)
			wordsFit()
			eq(L().MARK_HEALER, "Cura")
			wide()
			eq(shows(widget("party3").role), "Cura")
			marks("icons")
			falsy(V().quality:IsShown())
			eq(#Mock.errors, 0)
		end)
	end)
end)

describe("with the accessibility switch off", function()
	before_boot(function(M)
		M.features = { monitor = true, multitarget = true, alerts = true, coach = true, accessibility = false }
		M.saved = { AzerothThreatwardenDB = { schema = 7, settings = { marks = "text", palette = "redgreen" } } }
	end)

	it("keeps the standard palette and icons and words, whatever is saved", function()
		eq(Th().MarksMode(), "both")
		eq(Th().Palette(), "standard")
		pull()
		wide()
		eq(shows(widget("party1").role), "icon")
		truthy(C():Set("account.settings.marks", "icons"))
		eq(Th().MarksMode(), "both")
		truthy(V().quality:IsShown())
		for _, row in ipairs(V().widgets) do isNil(row.role.word) end
		eq(C():Get("account.settings.palette"), "redgreen", "the saved choice is kept")
	end)
end)

describe("on the plates (M15.3, SPEC-10 §15.4)", function()
	before_boot(function(M) M.features = { plates = true, platethreat = true, accessibility = true, multitarget = false } end)

	local slot
	local function draw(values)
		slot = { state = "WARNING", reason = false, holds = false, number = false, numberKind = false, arrow = false,
			low = false, timeIn = false, predict = false }
		for k, v in pairs(values) do slot[k] = v end
		local PT = Mock.ns.PlateThreat
		PT.Of = function() return slot end
		Mock.ns.Bus.Emit("PLATE_THREAT_CHANGED", "nameplate1")
		return Mock.ns.PlateFrames.ForUnit("nameplate1").threat
	end
	local function shown(el)
		if el and el.shown and el.region:IsShown() then
			return el.name or el.region:GetText()   -- an icon has a name, a text none
		end
		return nil
	end

	local function plate()
		Mock.units.Add("orc", { name = "Orc", hostile = true })
		Mock.plates.Show("nameplate1", "orc")
	end

	it("draws the icons and no word with the default marks and with icons only", function()
		plate()
		for _, mode in ipairs({ "both", "icons" }) do
			marks(mode)
			local t = draw({ holds = true, arrow = "up", predict = true, number = 78, numberKind = "percent" })
			eq(shown(t.mark), "tank", mode)
			eq(shown(t.arrow), "trend-up", mode)
			eq(shown(t.predict), "predict", mode)
			isNil(t.markWord, mode .. ": no word is made")
			isNil(t.arrowWord, mode)
		end
	end)

	it("writes *Aggro*, + - = and ~ in words only, the time without the icon", function()
		plate()
		marks("text")
		for arrow, word in pairs({ up = "+", down = "−", flat = "=" }) do
			local t = draw({ arrow = arrow, number = 50, numberKind = "percent" })
			eq(shown(t.arrowWord), word, arrow)
			isNil(shown(t.arrow), arrow)
			isNil(shown(t.markWord), "not holding")
		end
		local t = draw({ holds = true, number = 12, numberKind = "margin", timeIn = 4 })
		eq(shown(t.markWord), "Aggro")
		isNil(shown(t.mark))
		eq(shown(t.number), "+12")
		eq(shown(t.time), "~4 s")
		isNil(shown(t.predict), "no icon")
		isNil(shown(t.predictWord), "the ~ of the time is the mark")
		t = draw({ arrow = "up", predict = true, number = 78, numberKind = "percent" })
		eq(shown(t.arrowWord), "+")
		eq(shown(t.predictWord), "~")
		marks("both")
		t = Mock.ns.PlateFrames.ForUnit("nameplate1").threat
		eq(shown(t.arrow), "trend-up", "back to the icons without /reload")
		isNil(shown(t.arrowWord))
		isNil(shown(t.predictWord))
		eq(#Mock.errors, 0)
	end)
end)

describe("the call icon (M18.5, SPEC-10 §16.8, CI-07)", function()
	before_boot(function(M)
		M.features = { monitor = true, multitarget = true, recording = false, accessibility = true, zeroclutter = false,
			plates = true, platethreat = true, callicons = true }
	end)

	it("is the icon with the default marks and icons only, the glossary's word in words only", function()
		local p = pull()
		Mock.plates.Show("nameplate1", "loose")
		wide()
		truthy(Mock.ns.FocusList.SetOpen(true))
		p:to(6)
		wide()
		-- the mock's own GUIDs may not have a creature's form: the choice is test_call_icons.lua's, so it is written here
		Mock.ns.CallIcons.ForKey = function(key) return key == "mob:" .. Mock.units.Get("loose").guid and 1 or false end
		local function mark()
			for _, w in ipairs(F().rows) do
				if w:IsShown() and w.name and w.call then return w.call end
			end
		end
		for _, mode in ipairs({ "both", "text", "icons" }) do
			marks(mode)
			Mock.ns.Bus.Emit("CALL_ICONS_CHANGED")
			local call = mark()
			truthy(call and call:IsShown(), mode)
			if mode == "text" then
				eq(call.word:GetText(), L().CALL_ICON_FLAME)
				truthy(call.word:IsShown())
				falsy(call.icon and call.icon:IsShown())
			else
				truthy(call.icon:IsShown(), mode)
				falsy(call.word and call.word:IsShown(), mode)
			end
		end
		eq(#Mock.errors, 0)
	end)
end)
