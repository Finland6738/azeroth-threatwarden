-- Who holds a mob, on the badge (M18.14; SPEC-03 §2.1-§2.4, SPEC-07 §1.8, SPEC-10 §15.3; ADR 0003): DANGER for whoever
-- holds it without being a tank, and always when playing alone (a role read there makes nobody a tank; the own pet
-- holding it stays SAFE when nobody is a tank); WARD for a real tank holding it with room, a look of SAFE that changes
-- neither the state, the alerts nor the Coach. The same in the threat list, the plates, the pointer and the mob list.
-- The numbers of the mock are assumptions until the M0 probe (Tests/mock/70_threat.lua).

local PLATES, VIGIL = "AzerothThreatwarden_Plateswarden", "AzerothThreatwarden_Vigilwarden"

before_boot(function(M)
	M.features = { zeroclutter = false, monitor = true, multitarget = true, recording = false, alerts = true,
		coach = true, rolesignals = false, profiles = false, plates = true, platethreat = true, vigilwarden = true,
		cursorthreat = true }
end)

local function ns() return Mock.ns end
local function L() return ns().L end
local function TL() return ns().ThreatList end
local function V() return TL().view end
local function row(token) return ns().ThreatModel.RowOf(token) end
local function mobKey(unit) return "mob:" .. Mock.units.Get(unit).guid end
local function value(scaled, raw) return { raw = raw or 500, scaled = scaled } end

local function widget(token)
	for _, w in ipairs(V().widgets) do
		if w:IsShown() and w.data and w.data.record.unitToken == token then return w end
	end
end

local function record()
	local seen = {}
	ns().Bus.On("ALERT_RAISED", function(a) seen[#seen + 1] = a.kind .. "/" .. a.message end)
	return seen
end

local function newPull(def)
	return Fight.new{
		player = def.player or { class = "MAGE", role = "DAMAGER", ranged = true },
		party = def.party,
		mobs = { { key = "boss", tokens = { "target" }, name = "Gorrak" }, { key = "add", name = "Imp" } },
	}
end

-- Alone: the player takes the boss.
local function alone(role, outcome)
	local pull = newPull{ player = { class = "WARRIOR", role = role or "NONE" } }
	if outcome then pull:outcome(outcome) end
	pull:at(0):start():threat("boss", "player", 1000):threat("add", "player", 800)
	pull:to(2)
	return pull
end

-- The player is the tank of a group and holds both mobs; the rogue follows at `rogue` % of the boss.
local function tankPull(rogue)
	local pull = newPull{ player = { class = "WARRIOR", role = "TANK" },
		party = { { key = "rogue", class = "ROGUE", role = "DAMAGER" },
			{ key = "healer", class = "PRIEST", role = "HEALER" } } }
	pull:at(0):start():threat("boss", "player", 1000):threat("boss", "rogue", value(rogue or 40, 300))
		:threat("add", "player", 1000):threat("add", "rogue", value(20, 200))
	pull:to(2)
	return pull
end

-- A group with no tank: `holder` ("player" or "rogue") holds both mobs.
local function noTankPull(holder)
	local pull = newPull{ party = { { key = "rogue", class = "ROGUE", role = "DAMAGER" } } }
	local other = holder == "player" and "rogue" or "player"
	pull:at(0):start():threat("boss", holder, 1000):threat("boss", other, value(30, 300))
		:threat("add", holder, 1000):threat("add", other, value(30, 300))
	pull:to(2)
	return pull
end

-- A hunter alone with a pet, which holds the boss; the player at `me` %.
local function petPull(me)
	local pull = Fight.new{ player = { class = "HUNTER", role = "NONE", ranged = true },
		mobs = { { key = "boss", tokens = { "target" } } } }
	Mock.units.Add("wolf", { class = "HUNTER" })
	Mock.units.SetToken("pet", "wolf")
	Mock.Fire("UNIT_PET", "player")
	pull:at(0):start():threat("boss", "wolf", 1000):threat("boss", "player", value(me or 40, 300))
	pull:to(2)
	return pull
end

local function plate(token) return ns().PlateThreat.Of(token) end
local function healthColour(token) return { ns().PlateFrames.ForUnit(token).parts.fill:GetVertexColor() } end
local function plateBadge(token) return ns().PlateFrames.ForUnit(token).threat.badge end
local function showPlates(pull)
	Mock.plates.Show("nameplate1", "boss")
	Mock.plates.Show("nameplate2", "add")
	pull:to(4)
end

local function hoverMob(mob)
	truthy(ns().Config:Set("account.settings.vigil.cursor.enabled", true))
	Mock.units.SetToken("mouseover", mob)
	Mock.Fire("UPDATE_MOUSEOVER_UNIT")
	Mock.Advance(0.5)
end
local function cursor() return Mock.moduleNs[VIGIL].cursor.frame end

describe("DANGER for whoever holds a mob without being a tank (SPEC-03 §2.1)", function()
	for _, outcome in ipairs({ "values", "state" }) do
		it("alone, with no role, " .. outcome, function()
			alone("NONE", outcome)
			local me = row("player")
			eq(me.state, "DANGER")
			eq(me.stateReason, "aggro")
			falsy(me.isTank)
			falsy(me.ward)
			eq(widget("player").badge:GetState(), "danger")
			eq(V().badge:GetState(), "danger")
		end)
	end

	it("alone, even with a tank role read", function()
		alone("TANK")
		eq(ns().ThreatState.designated, 0)
		eq(row("player").state, "DANGER")
		falsy(row("player").ward)
	end)

	it("in a group with no tank: the player", function()
		noTankPull("player")
		eq(row("player").state, "DANGER")
		eq(row("player").stateReason, "aggro")
	end)

	it("in a group with no tank: another", function()
		noTankPull("rogue")
		eq(row("party1").state, "DANGER")
		eq(row("party1").stateReason, "aggro")
		falsy(row("party1").isTank)
	end)

	it("never for the own pet with no tank: holding it is its job, until the player takes the mob", function()
		local pull = petPull()
		truthy(row("pet").isTank)
		eq(row("pet").state, "SAFE")
		falsy(row("pet").ward)
		pull:at(3):aggro("boss", "player")
		pull:to(5)
		eq(row("player").state, "DANGER")
		eq(row("player").stateReason, "aggro")
	end)
end)

describe("WARD for a tank holding the mob with room", function()
	it("is SAFE with its own badge: the word, the colour and the icon", function()
		tankPull()
		local me = row("player")
		eq(me.state, "SAFE")
		truthy(me.ward)
		local w = widget("player")
		eq(w.badge:GetState(), "ward")
		eq(w.badge.label:GetText(), "WARD")
		eq(w.stripe:GetState(), "ward")
		eq(V().badge:GetState(), "ward")
		local def = ns().Theme.State("ward")
		eq(def.token, "state-ward")
		eq(def.icon, "state-ward")
		eq(def.labelKey, "STATE_WARD")
		notNil(ns().Assets.IconCoords("state-ward"))
		falsy(widget("party1").badge:GetState() == "ward", "only the holder")
		Mock.RunScript(w, "OnEnter")
		contains(table.concat(ns().Widgets.Tooltip.Lines(), "\n"), "WARD")
	end)

	it("gives way to WARNING when the margin narrows", function()
		local pull = tankPull()
		pull:at(3):threat("boss", "rogue", value(85, 850))
		pull:to(6)
		eq(row("player").state, "WARNING")
		falsy(row("player").ward)
		eq(widget("player").badge:GetState(), "warning")
	end)

	it("stays on the frozen rows of the last fight", function()
		local pull = tankPull()
		pull:stop()
		Mock.Advance(1)
		truthy(ns().LastFight.self.ward)
	end)
end)

describe("the plates (SPEC-10 §15.3)", function()
	it("alone, DANGER with the scaled %, and no advice about an aggro nobody can give back", function()
		local pull = alone("NONE")
		showPlates(pull)
		for _, token in ipairs({ "nameplate1", "nameplate2" }) do
			eq(plate(token).state, "DANGER", token)
			eq(plate(token).numberKind, "percent", token)
			falsy(plate(token).ward, token)
			eq(plateBadge(token):GetState(), "danger", token)
			falsy(plate(token).adviceRule == "D1", token)
		end
	end)

	it("a tank holding with room: WARD on the monitored mob and on another", function()
		local pull = tankPull()
		showPlates(pull)
		eq(plate("nameplate1").source, "monitor")
		for _, token in ipairs({ "nameplate1", "nameplate2" }) do
			eq(plate(token).state, "SAFE", token)
			truthy(plate(token).ward, token)
			eq(plate(token).numberKind, "margin", token)
			eq(plateBadge(token):GetState(), "ward", token)
		end
	end)

	it("colours the bar by risk with the ward colour too", function()
		truthy(ns().Config:Set("account.settings.plates.riskColour", true))
		local pull = tankPull()
		showPlates(pull)
		local badge = plateBadge("nameplate1")
		local r, g, b = ns().Theme.Color("state-ward")
		deepEq({ badge.fill:GetVertexColor() }, { r, g, b, 1 })
		deepEq(healthColour("nameplate1"), { r, g, b, 1 })
	end)

	it("keeps another holder of a group with no tank as before: nothing loose to control", function()
		local pull = noTankPull("rogue")
		showPlates(pull)
		truthy(plate("nameplate1").holderTank)
		truthy(plate("nameplate2").holderKnown == false or plate("nameplate2").holderTank)
	end)
end)

describe("the threat at the pointer (SPEC-11 §4)", function()
	it("says DANGER alone", function()
		alone("NONE")
		hoverMob("add")
		eq(ns().MouseThreat.record.state, "DANGER")
		falsy(ns().MouseThreat.record.ward)
	end)

	it("says WARD to the tank", function()
		tankPull()
		hoverMob("add")
		eq(ns().MouseThreat.record.state, "SAFE")
		truthy(ns().MouseThreat.record.ward)
		truthy(ns().Config:Set("account.settings.marks", "text"))
		Mock.Advance(0.5)
		if ns().Theme.MarksMode() == "text" then eq(cursor().word:GetText(), L().STATE_WARD) end
	end)
end)

describe("the mob list (SPEC-07 §1.8)", function()
	local function open()
		truthy(ns().FocusList.SetOpen(true))
		V():Layout(380, 320)
		Mock.Advance(1)
	end
	local function entry(mob) return ns().MobTracker.Get(mobKey(mob)) end
	local function badgeOf(mob)
		for _, w in ipairs(V().focus.rows) do
			if w:IsShown() and w.key == mobKey(mob) then return w.badge:GetState() end
		end
	end

	it("DANGER aggro for a mob that who is not a tank holds", function()
		local pull = alone("NONE")
		showPlates(pull)
		open()
		eq(entry("boss").state, "DANGER")
		eq(entry("boss").reason, "aggro")
		falsy(entry("boss").ward)
		eq(badgeOf("boss"), "danger")
	end)

	it("WARD for a mob a tank holds with room", function()
		local pull = tankPull()
		showPlates(pull)
		open()
		eq(entry("boss").state, "SAFE")
		truthy(entry("boss").ward)
		eq(badgeOf("boss"), "ward")
		eq(badgeOf("add"), "ward")
	end)

	-- the text of the tooltip of a mob's row
	local function tipOf(mob)
		for _, w in ipairs(V().focus.rows) do
			if w:IsShown() and w.key == mobKey(mob) then
				Mock.RunScript(w, "OnEnter")
				return table.concat(ns().Widgets.Tooltip.Lines(), "\n")
			end
		end
		error("no row of " .. mob)
	end

	it("gives the tank holding a mob its own state in the tooltip: WARD, then the margin", function()
		local pull = tankPull()
		showPlates(pull)
		open()
		contains(tipOf("boss"), "Your state on it: WARD")
		contains(tipOf("add"), "Your state on it: WARD")
		pull:at(5):threat("boss", "rogue", value(85, 850))
		pull:to(8)
		eq(entry("boss").state, "WARNING")
		contains(tipOf("boss"), "Your state on it: WARNING")
	end)

	it("keeps DANGER in the tooltip for a player who holds without being a tank", function()
		local pull = alone("NONE")
		showPlates(pull)
		open()
		contains(tipOf("boss"), "Your state on it: DANGER")
	end)

	it("keeps the tank's own state in the list of the last fight", function()
		local pull = tankPull()
		showPlates(pull)
		open()
		pull:stop()
		Mock.Advance(6)
		truthy(V().focus.frozen)
		contains(tipOf("boss"), "Your state on it: WARD")
	end)
end)

describe("what does not change", function()
	it("no alert for a pull alone", function()
		local seen = record()
		local pull = alone("NONE")
		showPlates(pull)
		eq(table.concat(seen, " "), "")
	end)

	it("no Coach line about the aggro of a player alone", function()
		alone("NONE")
		local tip = ns().Coach.Current()
		falsy(tip and tip.rule == "D1")
	end)

	it("no Coach line about the aggro in a group with no tank", function()
		noTankPull("player")
		local tip = ns().Coach.Current()
		falsy(tip and tip.rule == "D1")
	end)

	it("still tells a player at 95 % to stop when the pet takes the mob back", function()
		local seen = record()
		local pull = petPull()
		pull:at(3):threat("boss", "player", 1200):aggro("boss", "player")
		pull:to(5)
		pull:at(12):threat("boss", "player", value(95, 1200)):aggro("boss", "wolf")
		pull:to(14)
		contains(table.concat(seen, " "), "danger/ALERT_DANGER")
	end)

	it("says nothing when the pet takes the mob back and the player is low", function()
		local seen = record()
		local pull = petPull()
		pull:at(3):threat("boss", "player", 1200):aggro("boss", "player")
		pull:to(5)
		pull:at(12):threat("boss", "player", value(30, 300)):aggro("boss", "wolf")
		pull:to(14)
		falsy(table.concat(seen, " "):find("danger/ALERT_DANGER", 1, true))
	end)

	it("records the same tank flags as before, so no lost aggro in a report without a tank", function()
		boot(function(M)
			M.features = { monitor = true, recording = true, multitarget = false, profiles = false }
		end)
		local pull = noTankPull("player")
		pull:to(8)
		pull:stop()
		Mock.Advance(6)
		local sessions = AzerothThreatwardenDB.sessions
		eq(#sessions, 1)
		local found = 0
		for _, e in ipairs(ns().Session.Decode(sessions[1]).events) do
			if e.k == "A" then
				found = found + 1
				eq(e.a, "1")
			end
		end
		truthy(found >= 1)
	end)
end)
