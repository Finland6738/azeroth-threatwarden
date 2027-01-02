-- UI/FocusList.lua (SPEC-07 §2.1-§2.4, §2.8; ui-style 3.7; ADR 0003): the pull bar and the list in every situation (the
-- four reaches, the three outcomes, All safe, +N more, unknown mobs with their reason, the demo), the order recomputed
-- at most once a second and at once on DANGER, the click that pins and closes, the rows that cannot be pinned, the pin
-- icon of the header, the tooltips with categories, age and source, both languages, nothing with the switch or the
-- setting off. Fight scripts: Tests/lib/fight.lua.

-- Written for the layout without zero-clutter (on from v0.9.0): these tests turn it off; its own groups turn it on.
before_boot(function(M) M.features = { zeroclutter = false, monitor = true, multitarget = true, recording = false } end)

local function FL() return Mock.ns.FocusList end
local function V() return Mock.ns.ThreatList.view end
local function F() return V().focus end
local function MT() return Mock.ns.MobTracker end
local function TT() return Mock.ns.TargetTracker end
local function L() return Mock.ns.L end
local function Config() return Mock.ns.Config end
local function Tip() return Mock.ns.Widgets.Tooltip end
local function keyOf(unit) return "mob:" .. Mock.units.Get(unit).guid end

local PARTY = {
	{ key = "tank", class = "WARRIOR", role = "TANK", name = "Bram" },
	{ key = "rogue", class = "ROGUE", role = "DAMAGER", name = "Kor" },
	{ key = "healer", class = "PRIEST", role = "HEALER", name = "Sela" },
}

local function newPull(mobs, def)
	def = def or {}
	return Fight.new{
		player = def.player or { class = "MAGE", role = "DAMAGER" },
		party = def.party or PARTY,
		mobs = mobs or {
			{ key = "boss", tokens = { "target" }, name = "Gorrak" },
			{ key = "loose", tokens = { "nameplate1" }, name = "Loose imp" },
			{ key = "close", tokens = { "nameplate2" }, name = "Close brute" },
			{ key = "calm", tokens = { "nameplate3" }, name = "Calm rat" },
		},
	}
end

-- The tank holds the boss and the calm one, the rogue holds the loose one and nears the close one.
local function standard(outcome)
	local pull = newPull()
	if outcome then pull:outcome(outcome) end
	pull:at(0):start()
		:threat("boss", "tank", 1000):threat("boss", "player", { raw = 300, scaled = 30 })
		:threat("loose", "rogue", 500):threat("loose", "tank", { raw = 100, scaled = 20 })
		:threat("close", "tank", 1000):threat("close", "rogue", { raw = 950, scaled = 95 })
		:threat("calm", "tank", 1000):threat("calm", "healer", { raw = 100, scaled = 8 })
	pull:to(4)
	return pull
end

-- How the open tooltip draws its line with this text: the kind of its icon, "note" for a secondary line, "data".
local function drawn(text)
	for _, fs in ipairs(Tip().Frame().lines) do
		if fs:IsShown() and fs:GetText():find(text, 1, true) then
			if fs.kind then return fs.kind end
			local note, data = { Mock.ns.Theme.Color("text-2") }, { fs:GetTextColor() }
			return math.abs(note[1] - data[1]) < 1e-6 and "note" or "data"
		end
	end
end

-- Opens the list in a window tall enough for every mob of the small pulls.
local function open()
	truthy(FL().SetOpen(true))
	V():Layout(380, 320)
end

local function shownRows()
	local out = {}
	for _, w in ipairs(F().rows) do
		if w:IsShown() and w.key then out[#out + 1] = w end
	end
	return out
end

local function row(unit)
	local key = keyOf(unit)
	for _, w in ipairs(shownRows()) do if w.key == key then return w end end
end

local function names()
	local out = {}
	for _, w in ipairs(shownRows()) do out[#out + 1] = w.name:GetText() end
	return out
end

local function hover(frame)
	Mock.RunScript(frame, "OnEnter")
	return table.concat(Tip().Lines(), "\n")
end

local function text(fs) return fs:IsShown() and fs:GetText() or nil end
local function click(w) Mock.RunScript(w, "OnMouseUp", "LeftButton") end

describe("the pull bar", function()
	it("shows the count and the riskiest other mob, never the monitored one", function()
		standard()
		truthy(F().bar:IsShown())
		eq(F().barLabel:GetText(), "Pull · 4")
		eq(F().barBadge:GetState(), "danger")
		eq(F().barWord:GetText(), "On Kor", "a loose mob comes before one about to be pulled")
		contains(hover(F().bar), "Loose imp")
		contains(hover(F().bar), "It is on a unit that is not a tank.")
		eq(#Mock.errors, 0)
	end)

	it("says Close when a mob is about to be pulled", function()
		local pull = standard()
		pull:taunt("loose", "tank"):to(7)
		eq(F().barWord:GetText(), "Close")
	end)

	it("says No tank when no tank is on a mob's list", function()
		Mock.units.Add("stranger", { name = "Stranger" })
		local pull = newPull{ { key = "boss", tokens = { "target" } }, { key = "free", tokens = { "nameplate1" }, name = "Hound" } }
		pull:at(0):start():threat("boss", "tank", 100):threat("free", "stranger", 500)
			:threat("free", "healer", { raw = 50, scaled = 10 })
		pull:to(3)
		eq(F().barBadge:GetState(), "warning")
		eq(F().barWord:GetText(), "No tank")
		open()
		eq(row("free").holder:GetText(), "Stranger (not in the list)")
	end)

	it("says All safe when every other mob is safe", function()
		local pull = newPull{ { key = "boss", tokens = { "target" } }, { key = "calm", tokens = { "nameplate1" } } }
		pull:at(0):start():threat("boss", "tank", 1000):threat("calm", "tank", 1000)
		pull:to(3)
		eq(F().barBadge:GetState(), "safe")
		eq(F().barWord:GetText(), "All safe")
	end)

	it("never says All safe while some mob is unknown", function()
		local pull = newPull{ { key = "boss", tokens = { "target" } }, { key = "calm", tokens = { "nameplate1" } },
			{ key = "hidden", tokens = { "nameplate2" } } }
		pull:at(0):start():threat("boss", "tank", 1000):threat("calm", "tank", 1000):threat("hidden", "tank", 1000)
		pull:answer("UnitDetailedThreatSituation", nil, "nameplate2", Mock.threat.SECRET)
		pull:answer("UnitThreatSituation", nil, "nameplate2", Mock.threat.SECRET)
		pull:to(3)
		eq(F().barBadge:GetState(), "unknown")
		eq(F().barWord:GetText(), "All safe · 1 unknown")
	end)

	it("says why when the other mobs of a readable pull are all unknown", function()
		local pull = newPull{ { key = "boss", tokens = { "target" } }, { key = "far", tokens = { "nameplate1" } } }
		pull:at(0):start():threat("boss", "tank", 1000):threat("far", "tank", 1000)
		pull:to(3)
		eq(F().barWord:GetText(), "All safe")
		pull:token("nameplate1", nil):to(6)
		eq(F().barBadge:GetState(), "unknown")
		eq(F().barWord:GetText(), "No unit")
	end)

	it("says the reach, not All safe, when the other mobs' threat is secret", function()
		local pull = newPull{ { key = "boss", tokens = { "target" } }, { key = "hidden", tokens = { "nameplate1" } } }
		pull:at(0):start():threat("boss", "tank", 1000):threat("hidden", "tank", 1000)
		pull:answer("UnitDetailedThreatSituation", nil, "nameplate1", Mock.threat.SECRET)
		pull:answer("UnitThreatSituation", nil, "nameplate1", Mock.threat.SECRET)
		pull:to(3)
		eq(F().barWord:GetText(), "Only your target can be read here")
		contains(hover(F().bar), "The threat of the other mobs is secret.")
		open()
		local w = row("hidden")
		eq(w.why:GetText(), "Secret value")
		eq(w.percent:GetText(), "?")
	end)

	it("is absent with only the monitored mob when the reach has no reason", function()
		local pull = newPull{ { key = "boss", tokens = { "target", "nameplate1" } } }
		pull:at(0):start():threat("boss", "tank", 100)
		pull:to(3)
		falsy(F().bar:IsShown())
		falsy(FL().SetOpen(true))
		eq(#shownRows(), 0)
	end)

	it("says the reduced reach in a group, with the reason in the tooltip, and the footer in warn", function()
		local pull = newPull{ { key = "boss", tokens = { "target" } } }
		pull:at(0):start():threat("boss", "tank", 100)
		pull:to(3)
		truthy(F().bar:IsShown())
		eq(F().barLabel:GetText(), "Pull")
		eq(F().barWord:GetText(), "Only your target can be read here")
		eq(F().barWord.token, "text-3")
		contains(hover(F().bar), "Enemy nameplates are off")
		open()
		contains(V().quality:GetText(), "Reach: target only · 1 of 8")
		eq(V().quality.token, "warn")
	end)

	it("says focus and boss only when only those answer", function()
		truthy(Config():Set("account.settings.mobs.nameplates", false))
		local pull = newPull{ { key = "boss", tokens = { "target" } }, { key = "foc", tokens = { "focus" } } }
		pull:at(0):start():threat("boss", "tank", 100):threat("foc", "tank", 100)
		pull:to(3)
		eq(F().barWord:GetText(), "Focus and boss only")
	end)

	it("says that threat cannot be read when nothing answers", function()
		local pull = newPull{ { key = "boss", tokens = { "target" } } }
		pull:outcome("none")
		pull:at(0):start():threat("boss", "tank", 100)
		pull:to(3)
		eq(F().barWord:GetText(), "Threat cannot be read here")
	end)

	it("is not there alone out of a group with a reduced reach", function()
		local pull = newPull({ { key = "boss", tokens = { "target" } } }, { party = {} })
		pull:at(0):start():threat("boss", "player", 100)
		pull:to(3)
		falsy(F().bar:IsShown())
	end)

	it("goes at the end of a fight nobody could read, and the open list with it", function()
		local pull = standard("none")
		open()
		truthy(F().list:IsShown())
		falsy(V().list:IsShown())
		pull:stop():to(5)
		falsy(F().bar:IsShown())
		falsy(F().list:IsShown())
		falsy(F().open)
		truthy(V().list:IsShown())
	end)

	it("opens the list in place of the threat list and closes it again", function()
		standard()
		click(F().bar)
		truthy(F().list:IsShown())
		falsy(V().list:IsShown())
		falsy(V().listHead:IsShown())
		click(F().bar)
		falsy(F().list:IsShown())
		truthy(V().list:IsShown())
		truthy(V().listHead:IsShown())
	end)
end)

describe("the list", function()
	it("orders the mobs by risk, rings the monitored one and shows holder, closest, percentage and margin", function()
		standard()
		open()
		deepEq(names(), { "Loose imp", "Close brute", "Gorrak", "Calm rat" })
		truthy(row("boss").ring:IsShown())
		falsy(row("loose").ring:IsShown())
		local loose, near = row("loose"), row("close")
		eq(loose.badge:GetState(), "danger")
		eq(loose.holderIcon.name, "state-warning", "a holder that is not a tank")
		eq(near.holderIcon.name, "tank")
		eq(near.percent:GetText(), "95 %")
		contains(near.closest:GetText(), "Kor")
		eq(near.margin:GetText(), "+5")
		eq(#Mock.errors, 0)
	end)

	it("shows the footer with the reach, the mobs followed and the age", function()
		standard()
		open()
		matches(V().quality:GetText(), "^Reach: all · 4 of 8 · %d+%.%d s ago$")
		eq(V().quality.token, "text-3")
	end)

	it("gives the categories, the source and the age in the tooltip, and the click it offers", function()
		standard()
		open()
		local tip = hover(row("close"))
		contains(tip, "Close brute")
		contains(tip, "State: DANGER (calculated)")
		contains(tip, "Someone is about to pull it.")
		contains(tip, "Held by: Bram (detected)")
		contains(tip, "Closest: Kor, 95 % (detected)")
		contains(tip, "Margin: +5 (calculated)")
		contains(tip, "Seen from: Nameplate")
		contains(tip, "Click to follow this mob")
		eq(drawn("State: DANGER"), "err"); eq(drawn("Held by"), "data"); eq(drawn("Margin"), "data")
		eq(drawn("Seen from"), "note"); eq(drawn("Click to follow"), "note")
		contains(hover(row("boss")), "Seen from: Your target")
		contains(hover(row("boss")), "This is the monitored mob")
	end)

	for _, outcome in ipairs(Fight.OUTCOMES) do
		it("never gives a number to what it cannot read, in " .. outcome, function()
			standard(outcome)
			if outcome == "none" then
				eq(F().barWord:GetText(), "Threat cannot be read here")
			end
			open()
			for _, w in ipairs(shownRows()) do
				if outcome == "values" then
					matches(w.percent:GetText(), "^%d+ %%$")
				elseif outcome == "state" and w.badge:GetState() ~= "unknown" then
					eq(w.percent:GetText(), "—")
					falsy(w.margin:IsShown() and w.margin:GetText():match("%d"))
				else
					eq(w.badge:GetState(), "unknown")
					eq(w.percent:GetText(), "?")
					falsy(w.margin:IsShown())
					truthy(w.dashes[1]:IsShown())
					notNil(text(w.why))
					falsy(w.closest:IsShown())
					falsy(w.holder:IsShown())
				end
			end
			eq(#Mock.errors, 0)
		end)
	end

	it("says the reason of an unknown mob and its last values with their age only in the tooltip", function()
		local pull = standard()
		open()
		pull:token("nameplate2", nil):to(6.5)
		local w = row("close")
		eq(w.badge:GetState(), "unknown")
		eq(w.percent:GetText(), "?")
		eq(w.why:GetText(), "No unit")
		local tip = hover(w)
		contains(tip, "No unit names this mob now")
		contains(tip, "Last reading")
		contains(tip, "95 %")
		eq(drawn("State: UNKNOWN"), "data", "no icon of a state")
		contains(tip, "Cannot be followed: no unit names it now")
		click(w)
		truthy(F().open, "the list stays when the mob cannot be followed")
		isNil(TT().Pinned())
	end)

	it("writes *Unknown mob* for a secret name", function()
		local pull = standard()
		local real = UnitName
		UnitName = function(unit)
			if unit == "nameplate1" then return Mock.Secret("string") end
			return real(unit)
		end
		pull:to(6)
		open()
		contains(table.concat(names(), "|"), "Unknown mob")
		UnitName = real
	end)

	it("sums up what does not fit as +N more", function()
		local mobs = { { key = "boss", tokens = { "target" } } }
		for i = 1, 11 do mobs[#mobs + 1] = { key = "m" .. i, tokens = { "nameplate" .. i } } end
		local pull = newPull(mobs)
		pull:at(0):start():threat("boss", "tank", 1000)
		for i = 1, 11 do pull:threat("m" .. i, "tank", 1000) end
		pull:to(10)
		truthy(Mock.ns.Config:Set("char.ui.autoHeight", false))   -- a size given by hand
		open()
		V():Layout(284, 180)
		local shown = #shownRows()
		truthy(shown < 8)
		truthy(F().more:IsShown())
		eq(F().more:GetText(), "+" .. (8 - shown) .. " more")
	end)

	it("recomputes the order at most once a second, and at once when a mob enters DANGER", function()
		local pull = standard()
		open()
		local sorts = F().sorts
		for _ = 1, 4 do F():Draw() end
		eq(F().sorts, sorts)
		Mock.Advance(1.1)
		F():Draw()
		eq(F().sorts, sorts + 1)
		sorts = F().sorts
		-- a mob entering DANGER sorts at once
		pull:threat("calm", "healer", { raw = 990, scaled = 99 })
		MT().Tick()
		truthy(F().sorts > sorts)
		eq(names()[2] == "Calm rat" or names()[1] == "Calm rat" or names()[3] == "Calm rat", true)
	end)

	it("redraws only while visible", function()
		standard()
		Mock.ns.ReportsWindow.Open()
		local writes = F().writes
		Mock.ns.Bus.Emit("MOBS_UPDATED")
		eq(F().writes, writes)
	end)
end)

describe("the pinned mob (SPEC-07 §2.4)", function()
	it("a click pins the mob, closes the list and puts the pin in the header; the icon releases it", function()
		standard()
		open()
		falsy(V().unpin:IsShown())
		click(row("close"))
		eq(TT().Pinned(), keyOf("close"))
		eq(TT().MobKey(), keyOf("close"))
		falsy(F().open)
		truthy(V().list:IsShown())
		truthy(V().unpin:IsShown())
		eq(V().mob:GetText(), "Close brute")
		contains(hover(V().unpin), "Pinned mob")
		V().unpin:Click()
		isNil(TT().Pinned())
		falsy(V().unpin:IsShown())
		eq(V().mob:GetText(), "Gorrak")
		eq(#Mock.errors, 0)
	end)

	it("a click on the pinned mob's row releases it", function()
		standard()
		open()
		click(row("close"))
		open()
		contains(hover(row("close")), "Followed by the monitor")
		click(row("close"))
		isNil(TT().Pinned())
		falsy(F().open)
	end)

	it("a click on the monitored row only closes the list", function()
		standard()
		open()
		click(row("boss"))
		isNil(TT().Pinned())
		falsy(F().open)
	end)

	-- M11.4: the pinned mob's entry leaves between two ticks (TARGET_CHANGED), before PIN_CHANGED redraws the list.
	it("releasing a pinned mob that no token names any more leaves no gone mob in the list", function()
		local pull = standard()
		open()
		click(row("close"))
		open()
		pull:token("nameplate2", nil):event("NAME_PLATE_UNIT_REMOVED", "nameplate2")
		truthy(TT().Pin(nil) or TT().Pinned() == nil)
		isNil(TT().Pinned())
		local list, n = MT().List()
		eq(#list, n)
		for i = 1, n do truthy(list[i].key, "a listed mob has its key") end
		eq(Mock.ns.Bus.errorCount, 0, Mock.ns.Bus.errors[1] and Mock.ns.Bus.errors[1].message)
		eq(#Mock.errors, 0)
	end)

	it("never changes the game's target", function()
		standard()
		local target = UnitGUID("target")
		open()
		click(row("close"))
		eq(UnitGUID("target"), target)
	end)

	it("names who holds a pinned mob that no watched unit holds", function()
		Mock.units.Add("stranger", { name = "Stranger" })
		local pull = newPull{ { key = "boss", tokens = { "target" } }, { key = "free", tokens = { "nameplate1" }, name = "Hound" } }
		pull:at(0):start():threat("boss", "tank", 100):threat("free", "stranger", 500)
			:threat("free", "healer", { raw = 50, scaled = 10 })
		pull:target("free", "stranger"):to(3)
		open()
		click(row("free"))
		pull:to(4)
		eq(TT().HolderName(), "Stranger")
	end)

	it("cannot pin a mob without a stable identity, and says so", function()
		standard()
		open()
		local entry = MT().Get(keyOf("close"))
		falsy(TT().CanPin("tok:nameplate2:1"))
		truthy(TT().CanPin("mob:x"))
		truthy(TT().CanPin("tok:boss1:2"))
		truthy(TT().CanPin("tok:focus:2"))
		falsy(TT().CanPin("tgt:1"))
		local real = TT().CanPin
		TT().CanPin = function() return false end
		contains(table.concat(FL().RowTooltip(entry), "\n"), "Cannot be followed: no stable identity")
		TT().CanPin = real
	end)
end)

describe("the switch and the setting", function()
	it("show nothing with the switch off", function()
		boot(function(M) M.features = { zeroclutter = false, monitor = true, multitarget = false, recording = false } end)
		standard()
		truthy(V():IsVisible())
		falsy(F().bar:IsShown())
		falsy(F().list:IsShown())
		falsy(V().unpin:IsShown())
		falsy(FL().SetOpen(true))
		truthy(V().list:IsShown())
		eq(#Mock.errors, 0)
	end)

	it("show nothing with settings.mobs.enabled off, and close the open list", function()
		standard()
		open()
		truthy(Config():Set("account.settings.mobs.enabled", false))
		falsy(F().bar:IsShown())
		falsy(F().list:IsShown())
		truthy(V().list:IsShown())
	end)
end)

describe("the heat of the list's rows (M8.6, SPEC-07 §3.2)", function()
	before_boot(function(M) M.features = { zeroclutter = false, monitor = true, multitarget = true, recording = false, heatmap = true } end)

	local function alphaOf(w) return w.heat and w.heat:GetAlpha() or 0 end

	it("tints WARNING and DANGER by the state the mob shows, and nothing safe or unknown", function()
		local A = Mock.ns.Heatmap.ALPHA
		truthy(Config():Set("account.settings.animations", false))
		local pull = standard()
		open()
		eq(row("loose").badge:GetState(), "danger")
		eq(alphaOf(row("loose")), A[4])
		isNil(row("calm").heat, "a safe row gets no texture")
		pull:taunt("loose", "tank"):threat("loose", "rogue", { raw = 100, scaled = 10 }):to(8)
		eq(row("loose").badge:GetState(), "ward")
		eq(alphaOf(row("loose")), 0, "safe again")
		eq(#Mock.errors, 0)
	end)

	it("goes with the setting, at once", function()
		local A = Mock.ns.Heatmap.ALPHA
		truthy(Config():Set("account.settings.animations", false))
		standard()
		open()
		eq(alphaOf(row("loose")), A[4])
		truthy(Config():Set("account.settings.heatmap.rows", false))
		eq(alphaOf(row("loose")), 0)
		truthy(Config():Set("account.settings.heatmap.rows", true))
		eq(alphaOf(row("loose")), A[4])
		eq(#Mock.errors, 0)
	end)

	it("makes no texture with the switch off", function()
		T.boot(function(M) M.features = { zeroclutter = false, monitor = true, multitarget = true, recording = false, heatmap = false } end)
		standard()
		open()
		for _, w in ipairs(shownRows()) do isNil(w.heat) end
		eq(#Mock.errors, 0)
	end)
end)

describe("a small window", function()
	it("keeps the state and the percentage, and the reason of an unknown mob", function()
		standard("none")
		open()
		Mock.ns.ThreatList.view:Layout(220, 140)
		local w = shownRows()[1]
		truthy(w.badge:IsShown())
		truthy(w.percent:IsShown())
		truthy(w.why:IsShown())
		eq(#Mock.errors, 0)
	end)
end)

describe("in Italian", function()
	before_boot(function(M)
		M.player.locale = "itIT"
		M.features = { zeroclutter = false, monitor = true, multitarget = true, recording = false }
	end)

	it("writes the bar, the list and the tooltips in Italian", function()
		standard()
		eq(F().barWord:GetText(), "Su Kor")
		open()
		contains(V().quality:GetText(), "Portata: tutti")
		contains(hover(row("close")), "Clic per seguire questo mob")
		contains(hover(F().bar), "Clic per tornare all'elenco")
	end)
end)

describe("the demo", function()
	local function demo()
		Mock.ns.Window:Open()
		Mock.ns.Demo.Start()
		Mock.Advance(0.3)
	end

	it("shows the invented pull of five mobs beside the golem, reach all, and cannot pin", function()
		demo()
		truthy(F().bar:IsShown())
		eq(F().barLabel:GetText(), "Pull · 6")
		eq(F().barBadge:GetState(), "danger")
		open()
		eq(#shownRows() + (F().more:IsShown() and 1 or 0) > 0, true)
		local entries = {}
		local list, n = Mock.ns.MobTracker.List()
		eq(n, 6)
		for i = 1, n do entries[list[i].key] = list[i] end
		eq(entries["demo:mob4"].reason, "secret")
		eq(entries["demo:mob5"].reason, "no-token")
		contains(V().quality:GetText(), "DEMO")
		local w = shownRows()[1]
		contains(hover(w), "Demo: invented values")
		click(w)
		isNil(Mock.ns.TargetTracker.Pinned())
		truthy(F().open)
		eq(#Mock.errors, 0)
	end)

	it("puts the real tracker back at the end, with no list left", function()
		local real = Mock.ns.MobTracker
		demo()
		open()
		ne(Mock.ns.MobTracker, real)
		Mock.ns.Demo.Stop()
		eq(Mock.ns.MobTracker, real)
		falsy(F().bar:IsShown())
		falsy(F().open)
	end)

	it("leaves the tracker alone with the switch off", function()
		boot(function(M) M.features = { zeroclutter = false, monitor = true, multitarget = false } end)
		local real = Mock.ns.MobTracker
		demo()
		eq(Mock.ns.MobTracker, real)
		falsy(F().bar:IsShown())
	end)
end)

-- Zero-clutter (M9.3, SPEC-03 §7.4-§7.5; `zeroclutter` switch): the pull bar and the list out, the list closed at the
-- start of a fight, the return for a danger to the player and for /atw focus.
describe("zero-clutter: the pull bar", function()
	before_boot(function(M) M.features = { monitor = true, multitarget = true, recording = false, zeroclutter = true } end)

	local function Z() return Mock.ns.Clutter end

	local function raid(role)
		local party = { { key = "tank", class = "WARRIOR", role = "TANK", name = "Bram" } }
		for _, m in ipairs(PARTY) do if m.key ~= "tank" then party[#party + 1] = m end end
		local pull = newPull(nil, { player = { class = "MAGE", role = role }, party = party })
		Mock.group.Set{ raid = true, members = { "tank", "rogue", "healer" } }
		return pull
	end

	local function play(pull)
		pull:at(0):start()
			:threat("boss", "tank", 1000):threat("boss", "player", { raw = 300, scaled = 30 })
			:threat("loose", "rogue", 500):threat("loose", "tank", { raw = 100, scaled = 20 })
		pull:to(3)
		return pull
	end

	it("is there in a party, as before", function()
		standard()
		truthy(F().bar:IsShown())
		truthy(FL().Placed())
		eq(#Mock.errors, 0)
	end)

	it("is out for a damage dealer in a raid, and the open list closes at the start of the next fight", function()
		play(raid("DAMAGER"))
		truthy(FL().Present())
		falsy(FL().Placed())
		falsy(F().bar:IsShown())
		falsy(F().list:IsShown())
		eq(Z().Shown("focus"), false)
		eq(#Mock.errors, 0)
	end)

	it("comes back, until the end of the fight, for a danger to the player", function()
		local pull = play(raid("HEALER"))
		falsy(F().bar:IsShown())
		pull:at(4):threat("loose", "player", { raw = 900, scaled = 100 }):aggro("loose", "player")
		pull:to(6)
		truthy(F().bar:IsShown())
		eq(Z().counts.danger, 1)
		pull:at(7):aggro("loose", "tank"):drop("loose", "player")
		pull:to(10)
		truthy(F().bar:IsShown(), "until the end of the fight")
	end)

	it("is opened by /atw focus, which brings it back", function()
		play(raid("DAMAGER"))
		Mock.Slash("/atw focus")
		truthy(F().bar:IsShown())
		truthy(F().list:IsShown())
		truthy(F().open)
		eq(Z().counts.click, 1)
		Mock.Slash("/atw focus")
		falsy(F().open)
		truthy(F().bar:IsShown())
	end)

	it("comes back with the eye button", function()
		play(raid("DAMAGER"))
		truthy(Z().Reveal())
		truthy(F().bar:IsShown())
		eq(#Mock.errors, 0)
		deepEq(Mock.taint, {})
	end)

	it("stays with view.focus always", function()
		truthy(Config():Set("account.settings.view.focus", "always"))
		play(raid("DAMAGER"))
		truthy(F().bar:IsShown())
	end)
end)

-- The *Pull in* column, its tooltip and the pull bar's phrases (SPEC-07 §8.7-§8.9, M11.3; `timetopull` switch).
local PULL_FEATURES = { zeroclutter = false, monitor = true, multitarget = true, recording = false, timetopull = true }

-- The tank holds the boss and the other mobs; on "close" the rogue climbs 6 points a second.
local function rising(to)
	local pull = newPull()
	pull:at(0):start():threat("boss", "tank", 1000):threat("boss", "player", { raw = 300, scaled = 30 })
		:threat("loose", "tank", 1000):threat("loose", "healer", { raw = 100, scaled = 20 })
		:threat("calm", "tank", 1000):threat("calm", "healer", { raw = 100, scaled = 8 })
	for i = 0, 20 do
		local t = i * 0.5
		pull:at(t):threat("close", "tank", 1000)
			:threat("close", "rogue", { raw = 500 + 66 * t, scaled = 50 + 6 * t })
	end
	pull:to(to or 6)
	return pull
end

local function seconds(w) return w.pull:IsShown() and w.pull:GetText() or nil end

-- A mob's entry written by hand (as Data/MobRisk.lua writes it) and drawn at once, before the next tick.
local function write(unit, fields)
	local entry = MT().Get(keyOf(unit))
	for k, v in pairs(fields) do entry[k] = v end
	if fields.pullIn == nil and fields.pullReason then entry.pullIn = nil end
	F():Draw()
	return entry, row(unit)
end

local function rightEdge(region)
	local _, _, _, x = region:GetPoint(1)
	return x, x + region:GetWidth()
end

describe("the Pull in column (SPEC-07 §8.7-§8.8)", function()
	before_boot(function(M) M.features = PULL_FEATURES end)

	it("shows about the seconds with the predict icon on a rising mob, a dash on the others, and never 0", function()
		rising(6)
		open()
		local w = row("close")
		matches(seconds(w), "^~[1-9]%d? s$")
		truthy(w.predict:IsShown())
		eq(w.predict.name, "predict")
		local calm = row("calm")
		eq(seconds(calm), "—")
		falsy(calm.predict:IsShown())
		eq(calm.pull.token, "text-3")
		for _, r in ipairs(shownRows()) do
			if r.pull:IsShown() then falsy(r.pull:GetText():find("~0", 1, true)) end
		end
		local entry = MT().Get(keyOf("close"))
		eq(seconds(w), "~" .. entry.pullIn .. " s")
		eq(#Mock.errors, 0)
	end)

	it("writes the time in text-1, in text-2 with medium confidence", function()
		rising(6)
		open()
		local _, w = write("close", { pullIn = 4, pullReason = false, pullConfidence = "high" })
		eq(w.pull:GetText(), "~4 s")
		eq(w.pull.token, "text-1")
		_, w = write("close", { pullIn = 4, pullConfidence = "medium" })
		eq(w.pull.token, "text-2")
	end)

	it("never shows a time of 0, of a mob state only, without a holder, or read no more", function()
		rising(6)
		open()
		local entry = MT().Get(keyOf("close"))
		local holder = entry.holder
		local _, w = write("close", { pullIn = 0 })
		eq(seconds(w), "—")
		_, w = write("close", { pullIn = 4, mode = "state" })
		eq(seconds(w), "—")
		falsy(w.predict:IsShown())
		_, w = write("close", { pullIn = 4, mode = "values", holder = false })
		entry.holder = nil
		F():Draw()
		eq(seconds(row("close")), "—")
		entry.holder = holder
		_, w = write("close", { pullIn = 4, mode = "none" })
		eq(seconds(w), "—")
	end)

	it("shows nothing at all on an unknown row, which keeps its reason", function()
		local pull = rising(6)
		open()
		pull:token("nameplate2", nil):to(9)
		local w = row("close")
		eq(w.badge:GetState(), "unknown")
		falsy(w.pull:IsShown())
		falsy(w.predict:IsShown())
		eq(w.why:GetText(), "No unit")
		local tip = hover(w)
		contains(tip, "Pull in: Unknown — No unit names this mob now")
		falsy(tip:find("Net threat", 1, true))
		falsy(tip:find("Trend:", 1, true))
		falsy(tip:find("Raw:", 1, true))
	end)

	for _, outcome in ipairs({ "state", "none" }) do
		it("gives no time when the client answers " .. outcome, function()
			standard(outcome)
			open()
			for _, w in ipairs(shownRows()) do
				if w.badge:GetState() == "unknown" then falsy(w.pull:IsShown())
				else eq(seconds(w), "—") end
				falsy(w.predict:IsShown())
			end
			if outcome == "state" then
				local w
				for _, r in ipairs(shownRows()) do if r.badge:GetState() ~= "unknown" then w = w or r end end
				truthy(w, "some row has a state")
				local tip = hover(w)
				contains(tip, "State only: no time without percentages")
				contains(tip, "Net threat: Not available")
				contains(tip, "Raw: ")
			end
			eq(#Mock.errors, 0)
		end)
	end

	it("gives the five lines of the tooltip in order, each with its category", function()
		rising(6)
		open()
		local w = row("close")
		local entry = MT().Get(keyOf("close"))
		local tip = hover(w)
		local wanted = { "Pull in: about " .. entry.pullIn .. " s — predicted, ",
			"Kor may take this mob in about " .. entry.pullIn .. " s if the trend continues.",
			"Trend: +6.0 %/s — estimated, ", "readings in 5 s)", "% of the holder's threat — detected",
			"Net threat: +66/s on the holder — estimated, ", "Last read " }
		local from = 1
		for _, piece in ipairs(wanted) do
			local at = tip:find(piece, from, true)
			truthy(at, piece .. " in:\n" .. tip)
			from = at
		end
		falsy(tip:find("will", 1, true))
		local _, reads = tip:gsub("Last read", "")
		eq(reads, 1, "one age: the read that made the time")
		falsy(tip:find("From the monitor", 1, true))
	end)

	it("groups the thousands of the net threat, and says why it has none", function()
		rising(6)
		open()
		write("close", { netTps = 1240.4, netConfidence = "low" })
		contains(hover(row("close")), "Net threat: +1,240/s on the holder — estimated, low confidence")
		write("close", { netTps = -1234567, netConfidence = "high" })
		contains(hover(row("close")), "Net threat: -1,234,567/s")
		local entry = MT().Get(keyOf("close"))
		for reason, words in pairs({ secret = "Secret value", missing = "The client does not give it",
			insufficient = "Insufficient data", ["no-holder"] = "The holder is not in the list" }) do
			entry.netTps, entry.netReason = nil, reason
			F():Draw()
			contains(hover(row("close")), "Net threat: Not available — " .. words, reason)
		end
	end)

	it("says why there is no time", function()
		rising(6)
		open()
		for reason, words in pairs({ ["low-confidence"] = "Low confidence", ["not-rising"] = "Not getting closer",
			beyond = "More than 10 s away", ["has-aggro"] = "Already at 100 %", ["no-holder"] = "The holder is not in the list",
			alone = "No one else to compare" }) do
			write("close", { pullReason = reason })
			local tip = hover(row("close"))
			contains(tip, "Pull in: —", reason)
			contains(tip, words, reason)
		end
		write("close", { pullReason = "insufficient", pullSamples = 3 })
		contains(hover(row("close")), "Insufficient data (3 of 5 readings)")
		write("close", { pullReason = "insufficient", pullSamples = 7 })
		falsy(hover(row("close")):find("of 5 readings", 1, true))
	end)

	it("takes the monitored mob's time from the monitor, and says so", function()
		rising(6)
		open()
		local tip = hover(row("boss"))
		contains(tip, "From the monitor")
		contains(tip, "Pull in: ")
		write("boss", { pullReason = "insufficient", pullSamples = 2 })
		contains(hover(row("boss")), "Insufficient data (2 of 3 readings)")
	end)

	it("puts the mob with the time first on a tie of the margin in whole points", function()
		rising(6)
		open()
		local a, b = MT().Get(keyOf("loose")), MT().Get(keyOf("calm"))
		a.state, a.reason, a.margin, a.pullIn = "SAFE", nil, 40.2, nil
		b.state, b.reason, b.margin, b.pullIn = "SAFE", nil, 39.8, 6
		F().forceSort = true
		F():Draw()
		local order = names()
		local at = {}
		for i, name in ipairs(order) do at[name] = i end
		truthy(at["Calm rat"] < at["Loose imp"], table.concat(order, ", "))
	end)

	it("is in the mob window too, with the same code", function()
		rising(6)
		truthy(Config():Set("char.ui.mobs.window", true))
		Mock.ns.MobWindow.Open()
		Mock.ns.MobWindow.Redraw()
		local list = Mock.ns.MobWindow.frame.view.focus
		local found
		for _, w in ipairs(list.rows) do
			if w:IsShown() and w.key == keyOf("close") then found = w end
		end
		truthy(found)
		matches(found.pull:GetText(), "^~%d+ s$")
		truthy(found.predict:IsShown())
		eq(#Mock.errors, 0)
	end)

	for _, locale in ipairs({ "enUS", "itIT" }) do
		it("fits the time and the percentage at the minimum width, in " .. locale, function()
			boot(function(M) M.player.locale = locale; M.features = PULL_FEATURES end)
			rising(6)
			truthy(Config():Set("char.ui.autoHeight", false))
			open()
			local min = Config().SIZES.compact.minW
			eq(min, Config().SIZES.mobs.minW, "the two places have the same minimum")
			for _, width in ipairs({ min, 250, 300 }) do
				V():Layout(width, 320)
				F():Draw()
				for _, w in ipairs(shownRows()) do
					if w.pull:IsShown() then
						local nameFrom, nameTo = rightEdge(w.name)
						local from, to = rightEdge(w.pull)
						local pctFrom, pctTo = rightEdge(w.percent)
						eq(w.pull:GetWidth(), 34, width)
						eq(w.percent:GetWidth(), 34, width)
						truthy(nameTo <= from, ("name %d-%d, time from %d at %d"):format(nameFrom, nameTo, from, width))
						truthy(to <= pctFrom, "time before percentage at " .. width)
						truthy(pctTo <= width - 2 * Mock.ns.ThreatList.PAD_X, "percentage inside at " .. width)
						if w.predict:IsShown() then
							local iconFrom, iconTo = rightEdge(w.predict)
							truthy(iconTo <= from and iconFrom >= nameTo, "icon between at " .. width)
						end
						if w.closest:IsShown() then
							local _, closestTo = rightEdge(w.closest)
							truthy(closestTo <= (w.predict:IsShown() and rightEdge(w.predict) or from), "closest before at " .. width)
						end
					end
				end
			end
			eq(#Mock.errors, 0)
		end)
	end

	it("takes its room from the middle: the holder's name goes first, then the closest, the name last", function()
		rising(6)
		open()
		local seen = { name = false, closest = false }
		for width = 220, 480, 4 do
			V():Layout(width, 320)
			local c = F().columns
			if c.showHolderName then truthy(c.closest >= 20, "the closest stays while the holder's name does, at " .. width) end
			if c.showHolderName then seen.name = true elseif c.closest >= 20 then seen.closest = true end
			-- the name keeps its width of the list without the column while the middle has room
			local rest = math.max(40, F().contentWidth - c.nameX - 40 - (c.showMargin and 30 or 0) - 2)
			if c.middle > 0 then eq(c.name, math.max(36, math.floor(rest * 0.4)), "at " .. width) end
		end
		truthy(seen.name and seen.closest, "both steps were seen")
	end)
end)

describe("the Pull in cells when the column goes away (SPEC-07 §8.8)", function()
	before_boot(function(M) M.features = PULL_FEATURES end)

	local function x(region) return (select(4, region:GetPoint(1))) end

	-- Where the two cells of each shown row are.
	local function places()
		local out = {}
		for _, w in ipairs(shownRows()) do out[w] = { x(w.pull), x(w.predict) } end
		return out
	end

	-- Hidden, each at the place it had: this mock takes a nil offset in SetPoint, so the place is asked.
	local function keptAndHidden(before)
		eq(FL().Frozen() or not Mock.ns.MobRisk.TimeToPullOn(), true)
		eq(F().columns.pullX, nil)
		local n = 0
		for _, w in ipairs(shownRows()) do
			local at = before[w]
			if at then
				n = n + 1
				eq(x(w.pull), at[1])
				eq(x(w.predict), at[2])
				falsy(w.pull:IsShown())
				falsy(w.predict:IsShown())
			end
		end
		truthy(n > 0, "a row that had the cells")
		eq(#Mock.errors, 0, Mock.errors[1] and Mock.errors[1].message)
	end

	local function atTheColumn()
		F():Draw()
		local columns = F().columns
		truthy(columns.pullX, "the column is back")
		for _, w in ipairs(shownRows()) do
			eq(x(w.pull), columns.pullX)
			eq(x(w.predict), columns.predictX)
		end
		eq(#Mock.errors, 0, Mock.errors[1] and Mock.errors[1].message)
	end

	it("stay where they were, hidden, over the last fight, and are placed again with the next one", function()
		local pull = rising(6)
		open()
		local before, had = places(), F().columns.pullX
		pull:stop():to(9)
		F():Draw()
		truthy(FL().Frozen(), "the last fight is shown")
		keptAndHidden(before)
		V():Layout(460, 320)   -- another width meanwhile
		F():Draw()
		keptAndHidden(before)
		pull:start():to(14)
		falsy(FL().Frozen(), "the next fight")
		truthy(FL().SetOpen(true))
		V():Layout(460, 320)
		atTheColumn()
		truthy(F().columns.pullX ~= had, "at the place of the new width")
	end)

	it("stay where they were with Time to pull turned off and the window made narrow and wide, then come back", function()
		rising(6)
		open()
		local before = places()
		truthy(Mock.ns.Config:Set("account.settings.features.timeToPull", false))
		falsy(Mock.ns.MobRisk.TimeToPullOn())
		for _, width in ipairs({ 284, 460 }) do
			V():Layout(width, 320)
			F():Draw()
			keptAndHidden(before)
		end
		truthy(Mock.ns.Config:Set("account.settings.features.timeToPull", true))
		V():Layout(380, 320)
		atTheColumn()
	end)
end)

describe("the pull bar with a time (SPEC-07 §8.9)", function()
	before_boot(function(M) M.features = PULL_FEATURES end)

	it("(1) adds the time to the word of the riskiest mob, with the predict icon", function()
		standard()
		local loose = MT().Get(keyOf("loose"))
		loose.pullIn, loose.pullUnit, loose.pullConfidence = 4, loose.top, "medium"
		F():Draw()
		eq(F().barWord:GetText(), "On Kor · ~4 s")
		truthy(F().barPredict:IsShown())
		contains(hover(F().bar), "Nearest pull: about 4 s (")
		loose.pullIn = nil
		F():Draw()
		eq(F().barWord:GetText(), "On Kor")
		falsy(F().barPredict:IsShown())
	end)

	it("(1b) says a mob may change hands when no other mob is in DANGER or WARNING, never All safe", function()
		local pull = newPull{ { key = "boss", tokens = { "target" } }, { key = "calm", tokens = { "nameplate1" } } }
		pull:at(0):start():threat("boss", "tank", 1000):threat("calm", "tank", 1000)
			:threat("calm", "healer", { raw = 100, scaled = 10 })
		pull:to(3)
		eq(F().barWord:GetText(), "All safe")
		contains(hover(F().bar), "No pull time")
		local calm = MT().Get(keyOf("calm"))
		calm.pullIn, calm.pullUnit = 4, calm.top
		F():Draw()
		eq(F().barBadge:GetState(), "ward")
		eq(F().barWord:GetText(), "A mob may change hands in about 4 s")
		truthy(F().barPredict:IsShown())
		contains(hover(F().bar), "Nearest pull: about 4 s (Sela), predicted")
	end)

	it("takes the shortest time of the other mobs, never the monitored one's", function()
		local pull = newPull{ { key = "boss", tokens = { "target" } }, { key = "a", tokens = { "nameplate1" } },
			{ key = "b", tokens = { "nameplate2" } } }
		pull:at(0):start():threat("boss", "tank", 1000):threat("a", "tank", 1000):threat("b", "tank", 1000)
		pull:to(3)
		local boss, a, b = MT().Get(keyOf("boss")), MT().Get(keyOf("a")), MT().Get(keyOf("b"))
		boss.pullIn, a.pullIn, b.pullIn = 1, 7, 5
		a.pullUnit, b.pullUnit = a.holder, b.holder
		F():Draw()
		eq(F().barWord:GetText(), "A mob may change hands in about 5 s")
	end)

	it("is not there for a time alone", function()
		local pull = newPull{ { key = "boss", tokens = { "target", "nameplate1" } } }
		pull:at(0):start():threat("boss", "tank", 100)
		pull:to(3)
		falsy(F().bar:IsShown())
	end)
end)

describe("the time to pull in the demo (SPEC-07 §8.11)", function()
	before_boot(function(M) M.features = PULL_FEATURES end)

	it("gives the invented times and reasons", function()
		Mock.ns.Window:Open()
		Mock.ns.Demo.Start()
		Mock.Advance(0.3)
		truthy(FL().SetOpen(true))
		V():Layout(420, 340)
		F():Draw()
		local entries = {}
		local list, n = Mock.ns.MobTracker.List()
		for i = 1, n do entries[list[i].key] = list[i] end
		local function rowOf(key)
			for _, w in ipairs(shownRows()) do if w.key == key then return w end end
		end
		local close = rowOf("demo:mob2")
		eq(close.pull:GetText(), "~3 s")
		eq(close.pull.token, "text-2")
		local tip = hover(close)
		contains(tip, "You may take this mob in about 3 s if the trend continues.")
		contains(tip, "Net threat: +240/s")
		eq(rowOf("demo:mob3").pull:GetText(), "—")
		contains(hover(rowOf("demo:mob3")), "Not getting closer")
		contains(hover(rowOf("demo:mob1")), "Already at 100 %")
		falsy(rowOf("demo:mob4").pull:IsShown())
		falsy(rowOf("demo:mob5").pull:IsShown())
		contains(hover(rowOf(Mock.ns.TargetTracker.mobKey)), "From the monitor")
		contains(hover(F().bar), "Nearest pull: about 3 s")
		eq(#Mock.errors, 0)
	end)
end)

describe("with the timetopull switch off (as v0.10.0)", function()
	before_boot(function(M)
		M.features = { zeroclutter = false, monitor = true, multitarget = true, recording = false, timetopull = false }
	end)

	it("has no column, no cell, no time in the bar or in the tooltips", function()
		rising(6)
		local loose = MT().Get(keyOf("close"))
		loose.pullIn, loose.pullUnit = 4, loose.top
		open()
		F():Draw()
		isNil(F().columns.pullX)
		isNil(F().barPredict)
		falsy(F().barWord:GetText():find("~", 1, true))
		for _, w in ipairs(shownRows()) do
			isNil(w.pull)
			isNil(w.predict)
			local tip = hover(w)
			falsy(tip:find("Pull in", 1, true))
			falsy(tip:find("Net threat", 1, true))
		end
		falsy(hover(F().bar):find("pull time", 1, true))
		falsy(hover(F().bar):find("Nearest pull", 1, true))
	end)

	it("lays the rows out as before", function()
		standard()
		open()
		V():Layout(300, 320)
		local c = F().columns
		local width = F().contentWidth
		local rest = math.max(40, width - c.nameX - 40 - 30 - 2)
		eq(c.name, math.max(36, math.floor(rest * 0.4)))
		eq(c.middle, math.max(14, rest - c.name - 4))
		eq(c.unknownName, c.name)
	end)

	it("makes no demo field", function()
		Mock.ns.Window:Open()
		Mock.ns.Demo.Start()
		Mock.Advance(0.3)
		local list, n = Mock.ns.MobTracker.List()
		for i = 1, n do
			isNil(list[i].pullIn)
			isNil(list[i].pullReason)
		end
	end)
end)

describe("the call icon in the list (M18.5, SPEC-10 §16.8)", function()
	before_boot(function(M)
		M.features = { zeroclutter = false, monitor = true, multitarget = true, recording = false, plates = true,
			platethreat = true, callicons = true }
	end)

	-- `standard`'s loose mob (the rogue holds it) with a GUID of the example of SPEC-10 §16.5 and its plate on screen.
	local function withPlate()
		local pull = newPull{
			{ key = "boss", tokens = { "target" }, name = "Gorrak" },
			{ key = "loose", name = "Loose imp", guid = "Creature-0-4372-0-7-1234-0000A1B2C0" },
			{ key = "calm", name = "Calm rat" },
		}
		pull:at(0):start()
			:threat("boss", "tank", 1000):threat("boss", "player", { raw = 300, scaled = 30 })
			:threat("loose", "tank", 1000):threat("loose", "rogue", 500):threat("loose", "player", 100)
			:threat("calm", "tank", 1000):threat("calm", "healer", { raw = 100, scaled = 8 })
		pull:to(1)   -- the script runs: the plates come with the fight on
		Mock.plates.Show("nameplate1", "loose")
		Mock.plates.Show("nameplate3", "calm")
		pull:to(2)
		return pull
	end

	local function at(region) return select(4, region:GetPoint(1)) end

	it("takes its room from the name's cell only: every other column stays", function()
		local pull = withPlate()
		-- the window as wide as the view asked for: a new height of the window lays the view out again at its width
		Mock.ns.Window.frame:SetWidth(380)
		open()
		local w = row("loose")
		isNil(w.call, "the tank holds it: no icon, nothing made")
		local nameAt, holderAt, percentAt, nameWidth = at(w.name), at(w.holderIcon), at(w.percent), w.nameWidth
		pull:aggro("loose", "rogue"):to(4)
		w = row("loose")
		eq(w.call.index, Mock.ns.CallIcons.Of("nameplate1"))
		eq(w.call.index, 2, "the Wave its GUID prefers")
		truthy(w.call:IsShown())
		eq(at(w.name), nameAt + 14)
		truthy(at(w.name) + w.name:GetWidth() <= nameAt + nameWidth + 1, "the name ends where its cell did")
		eq(at(w.holderIcon), holderAt)
		eq(at(w.percent), percentAt)
		isNil(row("calm").call)
		isNil(F().bar.call, "the pull bar has none")
		pull:taunt("loose", "tank"):to(6)
		falsy(row("loose").call:IsShown())
		eq(at(row("loose").name), nameAt)
		eq(#Mock.errors, 0)
	end)

	it("follows its mob when the rows are reused for other mobs", function()
		local pull = withPlate()
		pull:aggro("loose", "rogue"):to(4)
		open()
		for _, w in ipairs(shownRows()) do
			local shown = w.call ~= nil and w.call:IsShown()
			eq(shown, w.key == keyOf("loose"), w.name:GetText())
		end
		pull:taunt("loose", "tank"):to(8)
		for _, w in ipairs(shownRows()) do falsy(w.call and w.call:IsShown()) end
		eq(#Mock.errors, 0)
	end)

	it("never shows one in the demo (NP-11)", function()
		withPlate()
		Mock.combat.Leave()
		Mock.Advance(2)
		Mock.ns.Window:Open()
		Mock.ns.Demo.Start()
		Mock.Advance(5)
		FL().SetOpen(true)
		for _, w in ipairs(F().rows) do falsy(w.call and w.call:IsShown()) end
		eq(#Mock.errors, 0)
	end)
end)
