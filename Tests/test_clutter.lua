-- Data/Clutter.lua (SPEC-03 §7.1-§7.5, §7.9; SPEC-09 Q43; M9.2): the rules of zero-clutter. Every row of the table of
-- SPEC-03 §7.4 (solo, party, raid; every answer of the role; the four reaches; the demo), `always` and the minimal view
-- off; ZC-04 (in combat a part only comes back: a group left, a role changed, a smaller reach and a setting wait; a group
-- joined, a danger, a message, a warning and Reveal come back at once and stay until COMBAT_ENDED); the danger from the
-- tracker's mobs; CLUTTER_CHANGED once per change; no work at MOBS_UPDATED while the pull bar is shown; and nothing at
-- all with the `zeroclutter` switch off (no listener, every part shown).

local ON = { zeroclutter = true }
before_boot(function(M) M.features = ON end)

local function Z() return Mock.ns.Clutter end
local function C() return Mock.ns.Config end
local function stateOf(part) return (Z().State(part)) end
local function reasonOf(part) return select(2, Z().State(part)) end

-- "tabs:hidden(minimal) listhead:... footer:... focus:... strip:..." in the order of Clutter.PARTS.
local function parts()
	local out = {}
	for _, part in ipairs(Z().PARTS) do
		local state, reason = Z().State(part)
		out[#out + 1] = part .. ":" .. state .. (reason and ("(" .. reason .. ")") or "")
	end
	return table.concat(out, " ")
end

local MINIMAL = "tabs:hidden(minimal) listhead:hidden(minimal) footer:hidden(minimal) "
local FULL = "tabs:shown listhead:shown footer:shown "

-- How many CLUTTER_CHANGED from now on (a table: n).
local function changes()
	local seen = { n = 0 }
	Mock.ns.Bus.On("CLUTTER_CHANGED", function() seen.n = seen.n + 1 end)
	return seen
end

local MATES = {
	{ key = "tank", class = "WARRIOR", role = "TANK" },
	{ key = "healer", class = "PRIEST", role = "HEALER" },
	{ key = "rogue", class = "ROGUE", role = "DAMAGER" },
}

-- The player's assigned role, and the event that says it changed.
local function role(r)
	Mock.player.role = r
	Mock.Fire("PLAYER_ROLES_ASSIGNED")
end

-- Every answer of Compat.Unit.Role("player") (SPEC-03 §7.9): set(answer) makes the client give it.
local ANSWERS = { "TANK", "HEALER", "DAMAGER", "NONE", "secret", "missing", "error" }
local function answer(a)
	if a == "secret" then UnitGroupRolesAssigned = function() return Mock.Secret("string") end
	elseif a == "error" then UnitGroupRolesAssigned = function() error("boom") end
	elseif a == "missing" then UnitGroupRolesAssigned = nil
	else Mock.player.role = a end
	Mock.Fire("PLAYER_ROLES_ASSIGNED")
end

local KEYS = { "tank", "healer", "rogue" }

-- The three mates and the boss (the target), made once per test.
local function ensure()
	if not Mock.units.Get("tank") then
		for _, m in ipairs(MATES) do Mock.units.Add(m.key, { class = m.class, role = m.role }) end
	end
	if not Mock.units.Get("boss") then
		Mock.units.Add("boss", { hostile = true })
		Mock.units.SetToken("target", "boss")
	end
end

-- The player joins the three mates, in a party or a raid.
local function join(raid)
	ensure()
	Mock.group.Set{ raid = raid == true, members = KEYS }
end

-- A pull with the group given ("solo", "party", "raid"); the boss is the target.
local function pull(group)
	ensure()
	local p = Fight.new{}
	if group == "solo" then
		if IsInGroup() then Mock.group.Leave() end
	else
		join(group == "raid")
		for i, key in ipairs(KEYS) do p.units[i] = key end
	end
	p.mobs[1] = "boss"
	return p
end

-- The reach of the last fight, as the tracker keeps it after COMBAT_ENDED (SPEC-07 §1.4).
local function lastReach(reach)
	local MT = Mock.ns.MobTracker
	MT.reach, MT.reachReason = reach, (reach == "target" or reach == "none") and "nameplates-off" or nil
	MT.lastReach, MT.lastReasonReach = MT.reach, MT.reachReason
end

describe("SPEC-03 §7.4: what the player sees, row by row", function()
	it("out of combat, solo: everything but the strip, which has no room (nothing to say)", function()
		eq(parts(), FULL .. "focus:hidden(solo) strip:waiting(quiet)")
		eq(#Z().Hidden(), 0, "nothing for the eye button out of combat")
		falsy(Z().Minimal())
		eq(#Mock.errors, 0)
	end)

	it("out of combat, in a group: everything", function()
		join(false)
		eq(parts(), FULL .. "focus:shown strip:shown")
		join(true)
		eq(Z().group, "raid")
		eq(parts(), FULL .. "focus:shown strip:shown")
	end)

	it("in combat, solo, every role answer: the minimal view, no pull bar, the strip waiting", function()
		for _, a in ipairs(ANSWERS) do
			answer(a)
			local p = pull("solo")
			p:start()
			eq(parts(), MINIMAL .. "focus:hidden(solo) strip:waiting(quiet)", a)
			truthy(Z().Minimal(), a)
			p:stop()
		end
		eq(#Mock.errors, 0)
	end)

	it("in combat, in a party (not a raid), every role answer: the minimal view, the pull bar and the strip", function()
		for _, a in ipairs(ANSWERS) do
			answer(a)
			local p = pull("party")
			p:start()
			eq(parts(), MINIMAL .. "focus:shown strip:shown", a)
			p:stop()
			Mock.group.Leave()
		end
	end)

	it("in combat, in a raid: the pull bar out only for a healer or a damage dealer read as such", function()
		local expected = { TANK = "shown", HEALER = "hidden(raid-role)", DAMAGER = "hidden(raid-role)", NONE = "shown",
			secret = "shown", missing = "shown", error = "shown" }
		for _, a in ipairs(ANSWERS) do
			local p = pull("raid")
			answer(a)
			p:start()
			eq(parts(), MINIMAL .. "focus:" .. expected[a] .. " strip:shown", a)
			p:stop()
			Mock.group.Leave()
		end
		eq(#Mock.errors, 0)
	end)

	it("reads the role at COMBAT_STARTED when no PROFILE_ROLE_READ came (the profiles switch off)", function()
		boot(function(M) M.features = { zeroclutter = true, profiles = false } end)
		Mock.player.role = "HEALER"
		isNil(Z().role, "no role read before the fight")
		local p = pull("raid")
		p:start()
		eq(Z().role, "HEALER")
		eq(reasonOf("focus"), "raid-role")
		p:stop()
	end)

	it("in combat in a group with the reach target or none: the pull bar out; with all or focus-boss: shown", function()
		local expected = { all = "shown", ["focus-boss"] = "shown", target = "hidden(reach)", none = "hidden(reach)" }
		for _, reach in ipairs({ "all", "focus-boss", "target", "none" }) do
			for _, a in ipairs({ "TANK", "HEALER", "NONE" }) do
				local p = pull("party")
				answer(a)
				lastReach(reach)
				p:start()
				local want = expected[reach]
				eq(stateOf("focus") .. (reasonOf("focus") and ("(" .. reasonOf("focus") .. ")") or ""), want, reach .. " " .. a)
				eq(stateOf("strip"), "shown")
				p:stop()
				Mock.group.Leave()
			end
		end
	end)

	it("follows the reach the tracker found in the last fight, for every probe outcome", function()
		for _, outcome in ipairs(Fight.OUTCOMES) do
			local p = pull("party")
			Mock.ns.MobTracker.Want("test", true)
			p:at(0):outcome(outcome):start():threat("boss", "tank", 100)
			p:at(2):stop()
			p:finish()
			local reach = Mock.ns.MobTracker.lastReach
			truthy(reach ~= nil, outcome)
			local again = pull("party")
			again:at(0):start()
			again:to(0)
			local short = reach == "target" or reach == "none"
			eq(stateOf("focus"), short and "hidden" or "shown", outcome .. " " .. tostring(reach))
			eq(Z().Reach(), reach, "the reach of the last fight, frozen for this one")
			again:stop()
			Mock.group.Leave()
		end
		eq(#Mock.errors, 0)
	end)

	it("during a demo: tabs and list header out, the footer stays, the pull bar and the strip stay", function()
		truthy(Mock.ns.Demo.Start())
		eq(parts(), "tabs:hidden(minimal) listhead:hidden(minimal) footer:shown focus:shown strip:shown")
		truthy(Z().Minimal())
		eq(#Z().Hidden(), 2)
		Mock.ns.Demo.Stop()
		eq(parts(), FULL .. "focus:hidden(solo) strip:waiting(quiet)")
	end)

	it("Settings or Reports in combat are the wide layout of always: the minimal view only on the Monitor tab", function()
		local p = pull("party")
		p:start()
		eq(parts(), MINIMAL .. "focus:shown strip:shown")
		Mock.ns.Bus.Emit("TAB_CHANGED", "settings")
		eq(parts(), FULL .. "focus:shown strip:shown")
		falsy(Z().Minimal())
		Mock.ns.Bus.Emit("TAB_CHANGED", "monitor")
		eq(parts(), MINIMAL .. "focus:shown strip:shown", "back on the Monitor tab the minimal view applies again")
		p:stop()
	end)
end)

describe("the settings (SPEC-03 §7.6)", function()
	it("with view.minimal off the tabs, the list header and the footer are always shown; the rules still apply", function()
		truthy(C():Set("account.settings.view.minimal", false))
		local p = pull("solo")
		p:start()
		eq(parts(), FULL .. "focus:hidden(solo) strip:waiting(quiet)")
		falsy(Z().Minimal())
		p:stop()
	end)

	it("with view.focus or view.strip on always that part follows no rule", function()
		answer("HEALER")   -- first: the healer's profile is applied now, and holds the two values set below
		truthy(C():Set("account.settings.view.focus", "always"))
		truthy(C():Set("account.settings.view.strip", "always"))
		local p = pull("solo")
		p:start()
		eq(parts(), MINIMAL .. "focus:shown strip:shown")
		p:stop()
		local r = pull("raid")
		r:start()
		eq(stateOf("focus"), "shown", "always: as in v1.0.0, a healer in a raid too")
		r:stop()
	end)

	it("without the pull bar (Other mobs off) the focus part is not out: there is nothing to hide", function()
		truthy(C():Set("account.settings.mobs.enabled", false))
		local p = pull("solo")
		p:start()
		eq(stateOf("focus"), "shown")
		p:stop()
	end)

	it("an out-of-combat change of a setting applies at once, with one CLUTTER_CHANGED", function()
		local seen = changes()
		truthy(C():Set("account.settings.view.strip", "always"))
		eq(stateOf("strip"), "shown")
		eq(seen.n, 1)
		truthy(C():Set("account.settings.view.strip", "always"))
		eq(seen.n, 1, "no change, no event")
	end)
end)

describe("ZC-04: in combat a part only comes back", function()
	it("a group left, a role changed and a setting put back wait for the next fight", function()
		local p = pull("raid")
		answer("TANK")
		p:start()
		eq(parts(), MINIMAL .. "focus:shown strip:shown")
		answer("HEALER")
		eq(stateOf("focus"), "shown", "a role changed waits")
		Mock.group.Leave()
		eq(parts(), MINIMAL .. "focus:shown strip:shown", "a group left waits")
		truthy(C():Set("account.settings.view.minimal", false))
		eq(parts(), FULL .. "focus:shown strip:shown", "the minimal view turned off comes back at once")
		truthy(C():Set("account.settings.view.minimal", true))
		eq(parts(), FULL .. "focus:shown strip:shown", "turned on again it waits for the next fight")
		p:stop()
		eq(parts(), FULL .. "focus:hidden(solo) strip:waiting(quiet)", "the rules again at COMBAT_ENDED")
		local again = pull("solo")
		again:start()
		eq(parts(), MINIMAL .. "focus:hidden(solo) strip:waiting(quiet)")
		again:stop()
	end)

	it("a smaller reach waits for the next fight", function()
		local p = pull("party")
		p:start()
		eq(stateOf("focus"), "shown")
		Mock.ns.MobTracker.reach = "target"
		Mock.ns.Bus.Emit("MOBS_UPDATED")
		eq(stateOf("focus"), "shown")
		p:stop()
	end)

	it("a setting that would hide a part waits; one that brings it back acts at once", function()
		truthy(C():Set("account.settings.view.focus", "always"))
		local p = pull("solo")
		p:start()
		eq(stateOf("focus"), "shown")
		truthy(C():Set("account.settings.view.focus", "auto"))
		eq(stateOf("focus"), "shown", "auto in combat waits")
		truthy(C():Set("account.settings.view.strip", "always"))
		eq(stateOf("strip"), "shown", "always comes back at once")
		eq(Z().counts.rule, 1)
		truthy(C():Set("account.settings.view.strip", "auto"))
		eq(stateOf("strip"), "shown", "and stays until COMBAT_ENDED")
		p:stop()
	end)

	it("a group joined brings the pull bar and the strip back at once, until COMBAT_ENDED", function()
		local p = pull("solo")
		p:start()
		eq(parts(), MINIMAL .. "focus:hidden(solo) strip:waiting(quiet)")
		local seen = changes()
		join(false)
		eq(parts(), MINIMAL .. "focus:shown strip:shown")
		eq(seen.n, 1, "one CLUTTER_CHANGED for both parts")
		eq(Z().counts.group, 2)
		Mock.group.Leave()
		eq(parts(), MINIMAL .. "focus:shown strip:shown", "leaving again changes nothing until the end of the fight")
		p:stop()
		eq(parts(), FULL .. "focus:hidden(solo) strip:waiting(quiet)")
	end)

	it("out for one reason, the pull bar stays out only while that reason holds", function()
		lastReach("target")
		local p = pull("party")
		p:start()
		eq(reasonOf("focus"), "reach")
		Mock.group.Leave()
		eq(reasonOf("focus"), "reach", "leaving the group does not bring it back: the reach still holds")
		p:stop()
		Mock.ns.MobTracker.reach, Mock.ns.MobTracker.lastReach = "all", "all"
		local q = pull("solo")
		answer("HEALER")
		q:start()
		eq(reasonOf("focus"), "solo")
		join(true)
		eq(stateOf("focus"), "shown", "a group joined brings it back, even where a healer's raid rule would apply")
		eq(Z().counts.group, 2)
		q:stop()
	end)

	it("a role that lifts the raid rule brings the pull bar back", function()
		local p = pull("raid")
		answer("DAMAGER")
		p:start()
		eq(reasonOf("focus"), "raid-role")
		answer("TANK")
		eq(stateOf("focus"), "shown")
		answer("HEALER")
		eq(stateOf("focus"), "shown", "and it stays")
		p:stop()
	end)

	it("a message opens the strip and a warning brings the footer back, until COMBAT_ENDED", function()
		local p = pull("solo")
		p:start()
		local seen = changes()
		truthy(Z().Return("strip", "message"))
		eq(stateOf("strip"), "shown")
		falsy(Z().Return("strip", "message"), "already shown")
		truthy(Z().Return("footer", "warning"))
		eq(stateOf("footer"), "shown")
		eq(stateOf("tabs"), "hidden")
		eq(seen.n, 2)
		eq(Z().counts.message, 1)
		eq(Z().counts.warning, 1)
		falsy(Z().Return("tabs", "nonsense"), "a cause outside Clutter.CAUSES")
		falsy(Z().Return("nonsense", "click"))
		p:stop()
		eq(stateOf("strip"), "waiting", "the rules again after the fight")
		local again = pull("solo")
		again:start()
		eq(stateOf("strip"), "waiting", "a new fight waits for its own first message")
		eq(stateOf("footer"), "hidden")
		again:stop()
	end)

	it("Reveal shows every part until the end of the fight, then the rules again", function()
		local p = pull("solo")
		falsy(Z().Reveal(), "nothing out of combat")
		p:start()
		local hidden = Z().Hidden()
		eq(#hidden, 5)
		eq(hidden[4].part, "focus")
		eq(hidden[4].reason, "solo")
		eq(hidden[5].state, "waiting")
		local seen = changes()
		truthy(Z().Reveal())
		eq(parts(), FULL .. "focus:shown strip:shown")
		eq(seen.n, 1)
		falsy(Z().Minimal())
		eq(#Z().Hidden(), 0)
		falsy(Z().Reveal(), "nothing left to show")
		eq(Z().counts.click, 1)
		Mock.ns.Bus.Emit("TAB_CHANGED", "settings")
		Mock.ns.Bus.Emit("TAB_CHANGED", "monitor")
		eq(parts(), FULL .. "focus:shown strip:shown", "revealed through a tab change too")
		p:stop()
		falsy(Z().revealed)
		local again = pull("solo")
		again:start()
		eq(parts(), MINIMAL .. "focus:hidden(solo) strip:waiting(quiet)")
		again:stop()
	end)

	it("the eye button's lines carry the role and the reach with their reason", function()
		local p = pull("raid")
		answer("HEALER")
		p:start()
		local lines = Z().Hidden()
		local focus
		for _, line in ipairs(lines) do if line.part == "focus" then focus = line end end
		eq(focus.reason, "raid-role")
		eq(focus.role, "HEALER")
		p:stop()
		join(false)
		lastReach("target")
		local q = pull("party")
		q:start()
		for _, line in ipairs(Z().Hidden()) do if line.part == "focus" then focus = line end end
		eq(focus.reason, "reach")
		eq(focus.reach, "target")
		eq(focus.reachReason, "nameplates-off")
		q:stop()
	end)
end)

describe("the danger to the player (SPEC-03 §7.4 rule 3, ZC-09)", function()
	-- A raid with the player a healer: the tank holds the boss, add1 (a nameplate) turns on the player.
	local function raidPull()
		answer("HEALER")
		local p = pull("raid")
		Mock.units.Add("add1", { hostile = true })
		Mock.units.SetToken("nameplate1", "add1")
		p.mobs[2] = "add1"
		p:at(0):start():threat("boss", "tank", 1000):threat("add1", "tank", 500):threat("add1", "player", 100)
		p:to(0)
		Mock.ns.ThreatScanner.Want("test", true)
		Mock.ns.MobTracker.Want("test", true)
		Mock.ns.Scheduler.Stop("mobs")
		return p
	end

	it("another mob on the player brings the pull bar back, until COMBAT_ENDED", function()
		local p = raidPull()
		eq(reasonOf("focus"), "raid-role")
		Mock.ns.MobTracker.Tick()
		eq(stateOf("focus"), "hidden", "the tank holds add1: no danger")
		local scans = Z().counts.scans
		truthy(scans > 0, "looked at the mobs while the bar is out for the raid rule")
		p:aggro("add1", "player")
		Mock.Advance(0.6)
		Mock.ns.MobTracker.Tick()
		Mock.ns.MobTracker.Tick()
		eq(stateOf("focus"), "shown")
		eq(Z().counts.danger, 1)
		local after = Z().counts.scans
		p:aggro("add1", "tank")
		Mock.Advance(0.6)
		Mock.ns.MobTracker.Tick()
		eq(stateOf("focus"), "shown", "it stays")
		eq(Z().counts.scans, after, "no more work once it is back")
		p:stop()
		eq(#Mock.errors, 0)
	end)

	it("the player's own state in DANGER on another mob counts as well", function()
		local p = raidPull()
		local MT = Mock.ns.MobTracker
		local list, n = MT.List()
		local other
		for i = 1, n do if list[i] ~= MT.monitored then other = list[i] end end
		notNil(other)
		other.selfState = "DANGER"
		Mock.ns.Bus.Emit("MOBS_UPDATED")
		eq(stateOf("focus"), "shown")
		eq(Z().counts.danger, 1)
		p:stop()
	end)

	it("does no work at MOBS_UPDATED while the pull bar is shown", function()
		answer("TANK")
		local p = pull("raid")
		Mock.units.Add("add1", { hostile = true })
		Mock.units.SetToken("nameplate1", "add1")
		p.mobs[2] = "add1"
		p:at(0):start():threat("boss", "tank", 1000):threat("add1", "player", 100)
		p:to(0)
		Mock.ns.MobTracker.Want("test", true)
		for _ = 1, 10 do Mock.ns.MobTracker.Tick() end
		eq(stateOf("focus"), "shown")
		eq(Z().counts.scans, 0)
		p:stop()
	end)
end)

describe("CLUTTER_CHANGED", function()
	it("is emitted once at the start and once at the end of a fight, never without a change", function()
		local p = pull("party")
		local seen = changes()
		p:at(0):start()
		p:at(1):call(function() eq(seen.n, 1) end)
		p:at(5):stop()
		p:finish()
		eq(seen.n, 2)
		Mock.ns.Bus.Emit("TAB_CHANGED", "monitor")
		Mock.Fire("PLAYER_ROLES_ASSIGNED")
		eq(seen.n, 2)
	end)

	it("is listed in the Bus with its listeners (SPEC-01 §3.3)", function()
		truthy(Mock.ns.Bus.ListenerCount("COMBAT_STARTED") > 0)
		eq(#Mock.errors, 0)
	end)
end)

describe("Explain (the Smart, now line of M9.4)", function()
	it("says what the Smart rules do in the group and with the role of now, whatever the settings", function()
		truthy(C():Set("account.settings.view.focus", "always"))
		local e = Z().Explain()
		eq(e.group, "solo")
		eq(e.focus, "solo")
		eq(e.strip, "quiet")
		join(true)
		answer("HEALER")
		e = Z().Explain()
		eq(e.group, "raid")
		eq(e.role, "HEALER")
		eq(e.focus, "raid-role")
		isNil(e.strip)
	end)
end)

describe("the switch off (ZC-07)", function()
	before_boot(function(M) M.features = { zeroclutter = false } end)

	it("registers no listener and answers everything shown, in and out of combat", function()
		falsy(Z().Enabled())
		local p = pull("solo")
		p:start()
		eq(parts(), FULL .. "focus:shown strip:shown")
		falsy(Z().Minimal())
		eq(#Z().Hidden(), 0)
		falsy(Z().Reveal())
		falsy(Z().Return("strip", "message"))
		isNil(Z().Explain())
		p:stop()
		local names = {}
		for _, s in ipairs(Mock.ns.addon.debugSections) do names[s.title] = true end
		isNil(names.Clutter, "no Clutter section in /atw debug")
	end)

	it("adds no listener to the Bus", function()
		local off = {}
		for _, event in ipairs(Z().EVENTS) do off[event] = Mock.ns.Bus.ListenerCount(event) end
		boot(function(M) M.features = ON end)
		truthy(Z().Enabled())
		for _, event in ipairs(Z().EVENTS) do eq(Mock.ns.Bus.ListenerCount(event), off[event] + 1, event) end
	end)
end)

describe("/atw debug, section Clutter (SPEC-03 §7.7)", function()
	it("says the settings, the combat, the group, the role, the reach, every part and the returns; no names", function()
		local p = pull("raid")
		answer("HEALER")
		p:start()
		local text = table.concat(Z().DebugLines(), "\n")
		contains(text, "switch: on")
		contains(text, "settings: show auto, hideDelay 10 s, minimal on, focus auto, strip auto")
		contains(text, "in combat: yes, demo: no, tab: monitor, group: raid")
		contains(text, "role read: HEALER")
		contains(text, "focus hidden (raid-role)")
		contains(text, "revealed: no")
		contains(text, "returns: click 0, group 0, danger 0, message 0, warning 0, rule 0")
		contains(text, "window by the rule: opened 0, closed 0")
		falsy(text:find(Mock.player.name or "\1", 1, true), "never the player's name")
		p:stop()
	end)
end)
