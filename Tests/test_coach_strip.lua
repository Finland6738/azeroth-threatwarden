-- UI/CoachStrip.lua and the border effect of UI/Window.lua (SPEC-04 §3.1–§3.2, §6 M3.4; ui-style 3.1, 3.4, 4.2): where
-- the strip is, what it says in every situation (idle, tip, an alert for 4 s then the tip, severity, mute, demo, switches
-- off), the tooltip with reason, category and confidence, the confidence pill only for estimated and predicted, the low
-- window, the border once per alert with and without animations, the pill's icon without the window message, the texts
-- in both languages. Fight scripts over the mock client (Tests/lib/fight.lua).

-- Written for the layout without zero-clutter (on from v0.9.0): these tests turn it off; its own groups turn it on.
before_boot(function(M) M.features = { zeroclutter = false, monitor = true, alerts = true, coach = true } end)

local function CS() return Mock.ns.CoachStrip end
local function V() return Mock.ns.ThreatList.view end
local function S() return V().strip end
local function W() return Mock.ns.Window end
local function L() return Mock.ns.L end
local function Tip() return Mock.ns.Widgets.Tooltip end
local function bus() return Mock.ns.Bus end

local function set(path, value) truthy(Mock.ns.Config:Set(path, value)) end

local function hover()
	Mock.RunScript(S(), "OnEnter")
	local text = table.concat(Tip().Lines(), "\n")
	Mock.RunScript(S(), "OnLeave")
	return text
end

local function dpsPull(me, rogue, outcome)
	local pull = Fight.new{
		player = { class = "MAGE", role = "DAMAGER", ranged = true },
		party = {
			{ key = "tank", role = "TANK", name = "Bram" },
			{ key = "healer", class = "PRIEST", role = "HEALER", name = "Sela" },
			{ key = "rogue", class = "ROGUE", role = "DAMAGER", name = "Kor" },
		},
		mobs = { { key = "boss", tokens = { "target", "boss1" }, classification = "worldboss", name = "Gorrak" } },
	}
	if outcome then pull:outcome(outcome) end
	pull:at(0):start():threat("boss", "tank", 1000)
		:threat("boss", "player", { raw = 500, scaled = me or 40 })
		:threat("boss", "rogue", { raw = 300, scaled = rogue or 20 })
	return pull
end

-- A made-up alert, as Data/Alerts.lua emits it (the strip copies what it needs).
local function raise(over)
	local alert = { kind = "danger", severity = 2, state = "DANGER", reason = nil, subject = "self", unitKey = "u",
		otherKey = false, mobKey = "m", message = "ALERT_DANGER", args = { 97 }, category = "detected",
		confidence = "high", at = Mock.ns.Compat.Now(), muted = false, demo = false, window = true, visual = true,
		sound = false }
	for k, v in pairs(over or {}) do alert[k] = v end
	bus().Emit("ALERT_RAISED", alert)
	return alert
end

local function warning(over)
	local alert = { kind = "warning", severity = 1, state = "WARNING", message = "ALERT_WARNING", args = { 82 } }
	for k, v in pairs(over or {}) do alert[k] = v end
	return raise(alert)
end

describe("where the strip is", function()
	it("sits between the header and the list header, 18 pt high, as wide as the content", function()
		truthy(S():IsShown())
		eq(S():GetHeight(), 18)
		local point, rel = S():GetPoint(1)
		eq(point, "TOPLEFT") eq(rel, V().header)
		local _, above = V().listHead:GetPoint(1)
		eq(above, S())
	end)

	it("is there for the Coach or the window message of the alerts, else the list takes the room", function()
		set("account.settings.coach.enabled", false)
		truthy(S():IsShown(), "the alerts keep it")
		set("account.settings.alerts.window", false)
		falsy(S():IsShown())
		local _, above = V().listHead:GetPoint(1)
		eq(above, V().header)
		set("account.settings.coach.enabled", true)
		truthy(S():IsShown(), "the Coach brings it back")
		set("account.settings.coach.enabled", false)
		set("account.settings.alerts.window", true)
		set("account.settings.alerts.enabled", false)
		falsy(S():IsShown())
	end)

end)

describe("with both switches off (ADR 0014)", function()
	before_boot(function(M) M.features = { zeroclutter = false, monitor = true, alerts = false, coach = false } end)

	it("has no strip, whatever happens", function()
		falsy(S():IsShown())
		falsy(CS().Present())
		local pull = dpsPull(97)
		pull:to(2)
		falsy(S():IsShown())
		falsy(W().frame.flash:IsShown(), "no alert is emitted, so no effect")
	end)
end)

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

describe("a low window", function()
	it("keeps the strip and drops the list header in a window with fewer than two rows", function()
		local pull = dpsPull(40)
		set("char.ui.autoHeight", false)   -- a size given by hand
		pull:to(2)
		V():Layout(300, 190)
		truthy(V().listHead:IsShown())
		V():Layout(300, 110)
		truthy(S():IsShown())
		falsy(V().listHead:IsShown())
		local _, above = V().list:GetPoint(1)
		eq(above, S())
		V():Layout(300, 300)
		truthy(V().listHead:IsShown())
	end)
end)

describe("what the strip says", function()
	it("waits for combat in text-3, and is empty in combat without a tip", function()
		eq(S().kind, "idle")
		eq(S().text:GetText(), "Advice appears during combat")
		falsy(S().stripe:IsShown())
		isNil(S():TooltipLines())
		local pull = Fight.new{ mobs = { { key = "boss", tokens = { "target" } } } }
		pull:at(0):start():threat("boss", "player", 100)
		pull:to(2)
		eq(S().kind, "empty", "alone with the mob: nothing to advise")
		eq(S().text:GetText(), "")
		pull:stop()
		eq(S().kind, "idle")
	end)

	it("has no idle line with the Coach off", function()
		set("account.settings.coach.enabled", false)
		eq(S().kind, "empty")
		eq(S().text:GetText(), "")
	end)

	it("shows the tip with the coach icon, the accent stripe and its reason in the tooltip", function()
		local pull = dpsPull(40)
		pull:to(3)
		eq(S().kind, "tip")
		eq(S().text:GetText(), L().COACH_SAFE)
		truthy(S().coachIcon:IsShown())
		truthy(S().stripe:IsShown())
		falsy(S().badge:IsShown())
		eq(S().pill.label:GetText(), "HIGH", "an estimated tip says its confidence")
		truthy(S().pill:IsShown())
		falsy(S().predictIcon:IsShown())
		local tip = hover()
		contains(tip, L().COACH_SAFE)
		contains(tip, "Why: Your threat is 40 %")
		contains(tip, "Basis: estimated, high confidence")
		contains(tip, "Advice")
		matches(tip, "Shown %d+ s ago")
		eq(drawn("Why: "), "data")
		for _, note in ipairs({ "Basis: ", "Advice", "Shown " }) do eq(drawn(note), "note", note) end
	end)

	it("shows no pill for a detected tip", function()
		local pull = dpsPull(85)
		pull:to(7)   -- the Warning alert of the entry has left the strip
		eq(S().text:GetText(), L().COACH_WARNING)
		falsy(S().pill:IsShown())
		contains(hover(), "Basis: detected, high confidence")
	end)

	it("shows the predict icon and the confidence of a predicted tip", function()
		bus().Emit("COACH_TIP", nil)
		local pull = dpsPull(40)
		local t = 0.2
		while t <= 4 do
			pull:at(t):threat("boss", "player", { raw = 500, scaled = 40 + t * 8 })
			t = t + 0.2
		end
		local seen = false
		for second = 1, 40 do
			pull:to(second / 10)
			if S().kind == "tip" and S().tip.category == "predicted" then seen = true break end
		end
		truthy(seen, "D3 was shown")
		truthy(S().predictIcon:IsShown())
		truthy(S().pill:IsShown())
		contains(hover(), "Basis: predicted")
	end)

	it("says Not enough data for advice with its reason, and no category", function()
		local pull = dpsPull(40, 20, "none")
		pull:to(2)
		eq(S().kind, "tip")
		eq(S().text:GetText(), "Not enough data for advice")
		local tip = hover()
		contains(tip, "Why: ")
		falsy(tip:find("Basis", 1, true))
	end)
end)

describe("an alert in the strip", function()
	it("takes the strip for 4 s with the state badge, then the tip comes back", function()
		local pull = dpsPull(40)
		pull:to(2)
		raise()
		eq(S().kind, "alert")
		eq(S().badge:GetState(), "danger")
		truthy(S().badge:IsShown())
		eq(S().badge.label:GetText(), "DANGER", "icon and word, never a colour alone")
		truthy(S().stripe:IsShown())
		falsy(S().coachIcon:IsShown())
		eq(S().text:GetText(), "Threat 97 %: stop damage for a moment")
		local tip = hover()
		contains(tip, "Why: Your threat passed the Danger threshold (91 %).")
		contains(tip, "Basis: detected, high confidence")
		contains(tip, "Alert")
		pull:to(5.5)
		eq(S().kind, "alert", "still within 4 s")
		pull:to(6.5)
		eq(S().kind, "tip")
		eq(S().text:GetText(), L().COACH_SAFE)
	end)

	it("is replaced by one of the same or a higher severity, not covered by a lower one", function()
		local pull = dpsPull(40)
		pull:to(1)
		raise()
		warning()
		eq(S().text:GetText(), "Threat 97 %: stop damage for a moment")
		pull:to(4)
		raise({ severity = 3, message = "ALERT_AGGRO", args = {} })
		eq(S().text:GetText(), "You have aggro")
		pull:to(6)
		eq(S().kind, "alert", "the 4 s start again")
		raise({ severity = 3, message = "ALERT_PET", args = {} })
		eq(S().text:GetText(), "Your pet has the mob")
		pull:to(9.5)
		eq(S().kind, "alert")
		pull:to(10.5)
		eq(S().kind, "tip")
	end)

	it("names the other unit as the list does and explains it", function()
		local pull = dpsPull(40)
		pull:to(1)
		local key = Mock.ns.ThreatModel.RowOf("party3").record.unitKey
		raise({ kind = "other", message = "ALERT_OTHER_DANGER", otherKey = key, args = {} })
		eq(S().text:GetText(), "Kor is very close to taking aggro")
		contains(hover(), "Why: Their threat passed the Danger threshold (91 %).")
		raise({ kind = "lost", severity = 3, message = "ALERT_LOST", otherKey = key, args = {} })
		contains(hover(), "Why: Kor is at the top of its threat list. The cause is not known.")
	end)

	it("has a reason for every message", function()
		for _, key in ipairs(Mock.ns.Alerts.MESSAGES) do
			local reason = Mock.ns.Alerts.REASONS[key]
			notNil(reason, key)
			notNil(L()[reason], reason)
			local message, why = Mock.ns.Alerts.Text({ message = key, args = { 90 }, otherKey = key:find("OTHER")
				or key == "ALERT_LOST" or key == "ALERT_MARGIN_DANGER" or key == "ALERT_MARGIN_WARNING",
				confidence = "medium" })
			truthy(message and #message > 0 and why and #why > 0, key)
			falsy(why:find("%", 1, true) and why:find("%[sd]"), key)
		end
	end)

	it("says the confidence of a predicted alert, with the pill", function()
		local pull = dpsPull(40)
		pull:to(1)
		warning({ message = "ALERT_WARNING_PREDICTED", args = { 4 }, category = "predicted", confidence = "medium" })
		truthy(S().predictIcon:IsShown())
		eq(S().pill.label:GetText(), "MEDIUM")
		contains(hover(), "Basis: predicted, medium confidence")
	end)

	it("comes from the real alerts of a fight, with the window channel", function()
		local pull = dpsPull(97)
		pull:to(1)
		eq(S().kind, "alert")
		eq(S().text:GetText(), "Threat 97 %: stop damage for a moment")
	end)

	it("is not taken without the window channel", function()
		set("account.settings.alerts.window", false)
		local pull = dpsPull(40)
		pull:to(1)
		raise({ window = false })
		eq(S().kind, "tip")
	end)

	it("is not kept while the window cannot show it", function()
		local pull = dpsPull(40)
		pull:to(1)
		W():Close()
		raise()
		W():Open()
		eq(S().kind, "tip")
	end)

	it("drops the held alert when the window message is turned off", function()
		local pull = dpsPull(40)
		pull:to(1)
		raise()
		set("account.settings.alerts.window", false)
		eq(S().kind, "tip")
	end)

	it("changes nothing in the settings of a read-only strip and never prints", function()
		local pull = dpsPull(40)
		pull:to(1)
		local printed = #Mock.output
		raise()
		pull:to(6)
		eq(#Mock.output, printed)
		eq(#Mock.errors, 0)
	end)
end)

describe("the mute", function()
	it("says Alerts muted for 2 s and keeps the mute icon", function()
		local pull = dpsPull(40)
		pull:to(1)
		Mock.ns.Alerts.ToggleMute()
		eq(S().kind, "note")
		eq(S().text:GetText(), "Alerts muted")
		truthy(S().muteIcon:IsShown())
		pull:to(3.5)
		eq(S().kind, "tip")
		truthy(S().muteIcon:IsShown())
		contains(hover(), "Alerts muted until the end of this fight")
		Mock.ns.Alerts.ToggleMute()
		eq(S().text:GetText(), "Alerts back on")
		falsy(S().muteIcon:IsShown())
		pull:to(6)
		eq(S().kind, "tip")
	end)

	it("says until the next fight out of combat", function()
		Mock.ns.Alerts.ToggleMute()
		contains(hover(), "Alerts muted until the end of the next fight")
	end)
end)

describe("the demo", function()
	it("says in the tooltip that the values are invented", function()
		truthy(Mock.ns.Demo.Start())
		Mock.Advance(2)
		raise({ demo = true })
		contains(hover(), L().MON_DEMO_TIP)
		Mock.ns.Demo.Stop()
		eq(S().kind, "idle")
	end)
end)

describe("the border (SPEC-04 §3.2)", function()
	local function flash() return W().frame.flash end

	it("takes the colour of the state once, holds 1.5 s and goes", function()
		set("account.settings.animations", false)
		local pull = dpsPull(40)
		pull:to(1)
		raise()
		truthy(flash():IsShown())
		eq(flash():GetAlpha(), 1)
		truthy(flash().rings.compact:IsShown())
		local r, g, b = flash().rings.compact:GetVertexColor()
		local sr, sg, sb = Mock.ns.Theme.Color("state-danger")
		near(r, sr, 1e-6) near(g, sg, 1e-6) near(b, sb, 1e-6)
		isNil(W().frame.titles.compact.chip.alert, "the window shows the message: the pill is left alone")
		pull:to(2.3)
		truthy(flash():IsShown())
		pull:to(2.7)
		falsy(flash():IsShown())
	end)

	it("fades in, holds and fades out with the animations on", function()
		local pull = dpsPull(40)
		pull:to(1)
		warning()
		truthy(flash():IsShown())
		pull:to(2.7)
		truthy(flash():IsShown(), "120 ms in, 1.5 s held, 320 ms out")
		pull:to(3.3)
		falsy(flash():IsShown())
	end)

	it("starts again only for a more severe alert", function()
		set("account.settings.animations", false)
		local pull = dpsPull(40)
		pull:to(1)
		warning()
		pull:to(2)
		warning()
		pull:to(2.7)
		falsy(flash():IsShown(), "the second warning did not restart it")
		warning()
		pull:to(3.5)
		raise()
		pull:to(4.4)
		truthy(flash():IsShown(), "the danger restarted it")
		warning()
		eq(W().effect, 2)
		pull:to(5.2)
		falsy(flash():IsShown())
	end)

	it("does nothing without the visual channel or with the window closed", function()
		local pull = dpsPull(40)
		pull:to(1)
		raise({ visual = false })
		falsy(flash():IsShown())
		W():Close()
		raise()
		falsy(flash():IsShown())
		isNil(W().effect)
	end)

	it("ends when the window is closed", function()
		local pull = dpsPull(40)
		pull:to(1)
		raise()
		W():Close()
		isNil(W().effect)
		W():Open()
		falsy(flash():IsShown())
	end)

	it("shows the state's icon in the pill when the window message is off (never a colour alone)", function()
		set("account.settings.alerts.window", false)
		set("account.settings.animations", false)
		local pull = dpsPull(40)
		pull:to(1)
		raise({ window = false })
		for _, bar in pairs(W().frame.titles) do
			eq(bar.chip.alert, "danger")
			deepEq(bar.chip.icon._texCoord, { Mock.ns.Assets.IconCoords("state-danger") })
			eq(bar.chip.label:GetText(), "Live", "the module word stays")
		end
		pull:to(3)
		for _, bar in pairs(W().frame.titles) do
			isNil(bar.chip.alert)
			deepEq(bar.chip.icon._texCoord, { Mock.ns.Assets.IconCoords("check") })
		end
	end)

	it("follows the tab: the ring of the layout on screen", function()
		set("account.settings.animations", false)
		raise()
		W():SelectTab("reports")
		truthy(flash().rings.wide:IsShown())
		falsy(flash().rings.compact:IsShown())
	end)
end)

describe("the strip in Italian", function()
	before_boot(function(M)
		M.features = { zeroclutter = false, monitor = true, alerts = true, coach = true }
		M.player.locale = "itIT"
	end)

	it("writes the idle line, the alert and the tooltip in Italian", function()
		eq(S().text:GetText(), "I consigli compaiono in combattimento")
		local pull = dpsPull(40)
		pull:to(2)
		contains(hover(), "Perché: ")
		contains(hover(), "Consiglio")
		raise()
		eq(S().badge.label:GetText(), "PERICOLO")
		contains(hover(), "Avviso")
		contains(hover(), "soglia di Pericolo (91 %)")
		Mock.ns.Alerts.ToggleMute()
		eq(S().text:GetText(), "Avvisi silenziati")
	end)
end)

describe("the end-of-fight notice (SPEC-05 §3.5)", function()
	before_boot(function(M)
		M.features = { zeroclutter = false, monitor = true, alerts = true, coach = true, recording = true, reports = true }
	end)

	local function turnOn() set("account.settings.recording.notice", true) end

	-- A party fight of 10 s with one rise to Warning; the close comes after END_DELAY.
	local function fight(seconds)
		local pull = dpsPull(40)
		pull:at(2):threat("boss", "player", { raw = 900, scaled = 85 })
		pull:at(seconds or 10):stop()
		pull:finish()
		Mock.Advance(6)
		return AzerothThreatwardenDB.sessions[1]
	end

	it("is on by default (M8.4b, SPEC-09 Q32) and stays away once turned off", function()
		eq(Mock.ns.Config.RECORDING_DEFAULTS.notice, true)
		fight()
		eq(S().kind, "notice")
		set("account.settings.recording.notice", false)
		truthy(S().kind ~= "notice", "it goes at once")
	end)

	it("is not shown with the setting off", function()
		set("account.settings.recording.notice", false)
		fight()
		truthy(S().kind ~= "notice")
	end)

	it("shows the length and the crossings of every unit for 8 s with Open report, never in chat or with a sound", function()
		turnOn()
		local chat, sounds = #Mock.output, #Mock.sound.calls
		local s = fight()
		eq(S().kind, "notice")
		eq(s.sum.cross, 2, "the player at 85 % and the tank's margin")
		eq(S().text:GetText(), "Fight recorded · 0:10 · 2 threshold crossings")
		truthy(S().openLabel:IsShown())
		eq(S().openLabel:GetText(), "Open report")
		contains(hover(), "Open report")
		eq(#Mock.output, chat, "not even a line in the player's own chat")
		eq(#Mock.sound.calls, sounds, "no sound but those of the alerts of the fight")
		Mock.Advance(8)
		truthy(S().kind ~= "notice")
		falsy(S().openLabel:IsShown())
	end)

	it("opens the Reports tab on that session with a click", function()
		turnOn()
		local requested = {}
		bus().On("REPORT_REQUESTED", function(id) requested[#requested + 1] = id end)
		local s = fight()
		Mock.RunScript(S(), "OnMouseUp", "LeftButton")
		eq(requested[1], s.id)
		eq(W():Tab(), "reports")
		Mock.RunScript(S(), "OnMouseUp", "LeftButton")
		eq(#requested, 1, "the notice is gone")
	end)

	it("goes when a new combat starts", function()
		turnOn()
		fight()
		eq(S().kind, "notice")
		bus().Emit("COMBAT_STARTED")
		truthy(S().kind ~= "notice")
	end)

	it("says nothing for a dropped fight", function()
		turnOn()
		fight(2)
		eq(#AzerothThreatwardenDB.sessions, 0)
		truthy(S().kind ~= "notice")
	end)

	it("brings the strip back when the Coach and the alerts do not show it", function()
		turnOn()
		set("account.settings.coach.enabled", false)
		set("account.settings.alerts.enabled", false)
		falsy(S():IsShown())
		fight()
		truthy(S():IsShown())
		eq(S().kind, "notice")
		Mock.Advance(8)
		falsy(S():IsShown())
	end)

	it("does not open the window: nothing with it closed", function()
		turnOn()
		set("account.settings.monitor.show", "manual")
		W():Close()
		fight()
		falsy(W():IsShown())
	end)
end)

-- Zero-clutter (M9.3, SPEC-03 §7.4; `zeroclutter` switch): alone the strip has no room until it has something to say;
-- the first alert or tip of a fight opens it without losing the message.
describe("zero-clutter: the strip alone", function()
	before_boot(function(M) M.features = { monitor = true, alerts = true, coach = true, zeroclutter = true } end)

	local function soloPull()
		local pull = Fight.new{ player = { class = "WARRIOR", role = "TANK" },
			mobs = { { key = "boss", tokens = { "target" }, name = "Gorrak" } } }
		pull:at(0):start():threat("boss", "player", 1000)
		pull:to(1)
		return pull
	end

	local function placed() return S():IsShown() end

	it("has no room out of combat or at the start of a fight", function()
		falsy(placed())
		soloPull()
		falsy(placed())
		eq(Mock.ns.Clutter.State("strip"), "waiting")
		eq(#Mock.errors, 0)
	end)

	it("opens for the first alert, without losing it, and keeps the room until the end of the fight", function()
		local pull = soloPull()
		raise()
		truthy(placed())
		eq(S().kind, "alert")
		truthy(S().text:GetText() ~= "")
		eq(Mock.ns.Clutter.counts.message, 1)
		pull:to(20)
		truthy(placed(), "after the alert too")
		Mock.combat.Leave()
		falsy(placed())
		eq(#Mock.errors, 0)
	end)

	it("opens for the first tip", function()
		soloPull()
		local C = Mock.ns.Coach
		C.Current = function() return { category = "detected", confidence = "high", since = 0 } end
		C.Text = function() return "Ease off", "because" end
		bus().Emit("COACH_TIP")
		truthy(placed())
		eq(S().kind, "tip")
		eq(S().text:GetText(), "Ease off")
		eq(Mock.ns.Clutter.counts.message, 1)
	end)

	it("opens for a tip that was already there when the window is shown", function()
		set("account.settings.monitor.show", "manual")
		W():Close()
		soloPull()
		local C = Mock.ns.Coach
		C.Current = function() return { category = "detected", confidence = "high", since = 0 } end
		C.Text = function() return "Ease off", "because" end
		W():Open()
		truthy(placed())
		truthy(placed())
		eq(S().text:GetText(), "Ease off")
	end)

	it("shows a note out of combat only while it holds it", function()
		bus().Emit("MUTE_CHANGED", true)
		truthy(placed())
		eq(S().kind, "note")
		Mock.Advance(CS().NOTE_HOLD + 0.1)
		falsy(placed())
		eq(Mock.ns.Clutter.counts.message, 0)
	end)

	it("is as before in a group", function()
		dpsPull():to(1)
		truthy(placed())
		eq(#Mock.errors, 0)
	end)

	it("is as before with view.strip always", function()
		set("account.settings.view.strip", "always")
		truthy(placed())
		eq(S().kind, "idle")
	end)
end)

-- The role signals in the strip (M12.3, SPEC-04 §8.5): a hypothesis has no confidence pill and no predict icon and its
-- tooltip says "hypothesis"; the raw form is a calculated fact without a confidence; T8 is a prediction like T4.
describe("the strip with the role signals (M12.3)", function()
	before_boot(function(M)
		M.features = { zeroclutter = false, monitor = true, alerts = true, coach = true, rolesignals = true,
			multitarget = true, timetopull = true }
	end)

	-- The player (a mage) holds 60 % from 0 s and falls to 20 % at 5 s; `scaled`: no raw threat is readable.
	local function ownFall(scaled)
		local pull = dpsPull(60)
		pull:at(0):threat("boss", "player", { raw = 600, scaled = 60 })
		if scaled then
			local R = Mock.threat.Returns
			pull:at(0):answer("UnitDetailedThreatSituation", "player", "*", R(false, 0, 60, 54, nil))
			pull:at(5):answer("UnitDetailedThreatSituation", "player", "*", R(false, 0, 20, 18, nil))
		else
			pull:at(5):threat("boss", "player", { raw = 200, scaled = 20 })
		end
		return pull
	end

	it("shows a hypothesis without a pill and without the predict icon, and its tooltip says hypothesis", function()
		local pull = ownFall(true)
		pull:to(5.6)
		eq(S().kind, "tip")
		eq(S().tip.category, "hypothesis")
		eq(S().text:GetText(), "Your threat probably dropped: 60 % to 20 %")
		falsy(S().pill:IsShown())
		falsy(S().predictIcon:IsShown())
		truthy(S().coachIcon:IsShown())
		local tip = hover()
		contains(tip, "Your threat probably dropped: 60 % to 20 %")
		contains(tip, "Why: Your percentage fell 40 points in")
		contains(tip, "The cause is not known.")
		contains(tip, "Basis: hypothesis")
		falsy(tip:find("confidence", 1, true), "a hypothesis has no confidence")
		contains(tip, "Advice")
	end)

	it("shows the raw form as a calculated fact, without a pill and without a confidence", function()
		local pull = ownFall(false)
		pull:to(5.6)
		eq(S().tip.category, "calculated")
		eq(S().text:GetText(), "Your threat dropped: 60 % to 20 %")
		falsy(S().pill:IsShown())
		local tip = hover()
		contains(tip, "Basis: calculated")
		falsy(tip:find("confidence", 1, true))
		falsy(tip:find("hypothesis", 1, true))
	end)

	it("keeps the pill and the predict icon of T8, a prediction about another mob", function()
		local pull = Fight.new{
			player = { class = "WARRIOR", role = "TANK" },
			party = { { key = "ot", class = "PALADIN", role = "DAMAGER", name = "Bram" },
				{ key = "healer", class = "PRIEST", role = "HEALER", name = "Sela" },
				{ key = "rogue", class = "ROGUE", role = "DAMAGER", name = "Kor" } },
			mobs = { { key = "boss", tokens = { "target", "boss1" }, classification = "worldboss", name = "Gorrak" } },
		}
		pull:at(0):start():threat("boss", "player", 1000):threat("boss", "rogue", { raw = 300, scaled = 40 })
		local me = Mock.ns.ThreatScanner.RecordOf("player").unitKey
		local kor = Mock.ns.ThreatScanner.RecordOf("party3").unitKey
		local entries = { { key = "m2", monitored = false, state = "SAFE", mode = "values", holderKey = me, pullIn = 5,
			pullTrend = 3.2, pullConfidence = "medium", pullUnit = { unitKey = kor } } }
		Mock.ns.MobTracker.List = function() return entries, 1 end
		pull:to(3)
		eq(Mock.ns.Coach.Current().rule, "T8")
		eq(S().tip.category, "predicted")
		truthy(S().pill:IsShown())
		eq(S().pill.label:GetText(), "MEDIUM")
		truthy(S().predictIcon:IsShown())
		contains(hover(), "Basis: predicted, medium confidence")
	end)

	it("an alert still takes the strip over a hypothesis", function()
		local pull = ownFall(true)
		pull:to(5.6)
		eq(Mock.ns.Coach.Current().rule, "D7")
		raise()
		eq(S().kind, "alert")
		falsy(S().pill:IsShown())
	end)

	it("says hypothesis in Italian", function()
		set("account.settings.language", "itIT")
		Mock.Reload()
		local pull = ownFall(true)
		pull:to(5.6)
		eq(S().text:GetText(), "La tua threat è probabilmente calata: 60 % a 20 %")
		local tip = hover()
		contains(tip, "Base: ipotesi")
		contains(tip, "La causa non è nota.")
	end)
end)

describe("the threat tool in the strip (M16.4, SPEC-04 §9.6)", function()
	before_boot(function(M)
		M.features = { zeroclutter = false, monitor = true, alerts = true, coach = true, classadvice = true }
	end)

	local FEINT = 25302

	-- A rogue at 85 %: D4, with Feint known.
	local function warned(me)
		local pull = Fight.new{
			player = { class = "ROGUE", role = "DAMAGER" },
			party = { { key = "tank", role = "TANK", name = "Bram" }, { key = "healer", class = "PRIEST", role = "HEALER" } },
			mobs = { { key = "boss", tokens = { "target", "boss1" }, classification = "worldboss", name = "Gorrak" } },
		}
		Mock.spells.Learn(FEINT)
		Mock.Fire("SPELLS_CHANGED")
		Mock.Advance(1.1)
		pull:at(0):start():threat("boss", "tank", 1000):threat("boss", "player", { raw = 500, scaled = me or 85 })
		pull:to(7)   -- past the WARNING alert, which holds the strip for 4 s
		return pull
	end

	local function lastLine(text) return text:match("([^\n]*)$") end

	it("draws the game's icon with the game's cooldown and the name, before mute, and shortens the text", function()
		Mock.spells.Cooldown(FEINT, 0)
		warned()
		eq(S().kind, "tip")
		truthy(S().toolIcon:IsShown())
		eq(S().toolIcon.image:GetTexture(), 130000 + FEINT % 1000)
		eq(S().toolIcon:GetWidth(), 14)
		eq(S().toolIcon.cooldown:GetObjectType(), "Cooldown")
		truthy((S().toolIcon.cooldown._fills or 0) >= 1, "the cooldown was handed to the widget")
		truthy(S().toolName:IsShown())
		eq(S().toolName:GetText(), "Spell " .. FEINT)
		truthy(S().toolName:GetWidth() <= 110)
		truthy(S().text:GetWidth() + S().toolName:GetWidth() + 14 < S().contentWidth)
		falsy(S().toolIcon:IsMouseEnabled())
		eq(#Mock.errors, 0)
	end)

	it("says it in the tooltip, ending with what cannot be known (CA-04)", function()
		warned()
		local tip = hover()
		contains(tip, "You can use Spell 25302: it can lower your threat.")
		contains(tip, "Lowers threat: known ability (detected)")
		contains(tip, "Ready.")
		falsy(tip:find("Out of range", 1, true))
		eq(lastLine(tip), "Whether it works cannot be known.")
		eq(#Mock.errors, 0)
	end)

	it("with a secret cooldown shows the swirl, says to look at the icon and hands it over again at a check", function()
		Mock.spells.Answer("cooldown", "values")
		warned()
		local cooldown = S().toolIcon.cooldown
		eq(cooldown._cooldown, "secret", "drawn by the game, read by nobody")
		local tip = hover()
		contains(tip, "Whether it is ready: see its icon.")
		falsy(tip:find("Ready.", 1, true))
		local fills = cooldown._fills
		Mock.Fire("SPELL_UPDATE_COOLDOWN")
		Mock.Advance(1.2)
		truthy(cooldown._fills > fills)
		eq(#Mock.errors, 0)
	end)

	it("has no tool when the book knows none, and the strip is that of before", function()
		local pull = warned()
		local width = S().text:GetWidth()
		Mock.spells.Forget(FEINT)
		Mock.Fire("SPELLS_CHANGED")
		Mock.Advance(1.2)
		eq(S().kind, "tip")
		falsy(S().toolIcon:IsShown())
		falsy(S().toolName:IsShown())
		truthy(S().text:GetWidth() > width)
		falsy(hover():find("cannot be known", 1, true))
		pull:stop()
		eq(S().kind, "idle")
		eq(#Mock.errors, 0)
	end)

	it("hides the tool under an alert (WR-15) and brings it back", function()
		warned()
		raise()
		eq(S().kind, "alert")
		falsy(S().toolIcon:IsShown())
		falsy(S().toolName:IsShown())
		falsy(hover():find("Spell " .. FEINT, 1, true))
		Mock.Advance(5)
		eq(S().kind, "tip")
		truthy(S().toolIcon:IsShown())
		eq(#Mock.errors, 0)
	end)

	it("words only: the name without the icon, and no line that points at it", function()
		set("account.settings.marks", "text")
		Mock.spells.Answer("cooldown", "values")
		warned()
		truthy(S().toolName:IsShown())
		falsy(S().toolIcon and S().toolIcon:IsShown())
		local tip = hover()
		contains(tip, "You can use Spell 25302")
		falsy(tip:find("see its icon", 1, true))
		eq(lastLine(tip), "Whether it works cannot be known.")
		eq(#Mock.errors, 0)
	end)

	it("says it in Italian", function()
		set("account.settings.language", "itIT")
		Mock.Reload()
		warned()
		local tip = hover()
		contains(tip, "Puoi usare Spell 25302: può ridurre la tua threat.")
		eq(lastLine(tip), "Se funziona non si può sapere.")
		eq(#Mock.errors, 0)
	end)

	it("draws the invented tool of the demo with the addon's own mark and no spell call (CA-07)", function()
		Mock.Advance(3)   -- past the book's own reading of the login
		local before = Mock.ns.Compat.Spell.stats.calls
		truthy(Mock.ns.Demo.Start())
		local seen = false
		for _ = 1, 300 do
			Mock.Advance(0.1)
			local tip = Mock.ns.Coach.Current()
			if tip and tip.tool and S().kind == "tip" then
				seen = true
				eq(S().toolName:GetText(), "Example ability")
				truthy(S().toolIcon.demo:IsShown())
				falsy(S().toolIcon.image:IsShown())
				eq(S().toolIcon.cooldown._cooldown, nil)
				local text = hover()
				contains(text, "You can use Example ability")
				falsy(text:find("known ability", 1, true))
				eq(lastLine(text), "Whether it works cannot be known.")
				break
			end
		end
		truthy(seen)
		eq(Mock.ns.Compat.Spell.stats.calls, before)
		Mock.ns.Demo.Stop()
		eq(#Mock.errors, 0)
	end)
end)

describe("the strip with classadvice off (CA-10)", function()
	it("makes no tool widget and no spell call", function()
		Mock.spells.Learn(25302)
		local pull = dpsPull(85)
		pull:to(7)
		eq(S().kind, "tip")
		isNil(S().toolIcon)
		isNil(S().toolName)
		eq(Mock.ns.Compat.Spell.stats.calls, 0)
		eq(#Mock.errors, 0)
	end)
end)

describe("the tactical advice in the strip (M17.4, SPEC-04 §10.5-§10.6)", function()
	before_boot(function(M)
		M.features = { zeroclutter = false, monitor = true, alerts = true, coach = true, classadvice = true, tactics = true,
			plates = true, platethreat = true, multitarget = false }
	end)

	local KICK, KIDNEY = 1766, 8643

	-- A rogue in a pull whose boss (the target) casts and holds the tank.
	local function casting(flag, ...)
		local pull = Fight.new{
			player = { class = "ROGUE", role = "DAMAGER" },
			party = { { key = "tank", class = "WARRIOR", role = "TANK", name = "Bram" },
				{ key = "healer", class = "PRIEST", role = "HEALER", name = "Sela" },
				{ key = "mage", class = "MAGE", role = "DAMAGER", name = "Ilo" } },
			mobs = { { key = "boss", tokens = { "target", "boss1" }, classification = "worldboss", name = "Gorrak" } },
		}
		Mock.spells.Learn(...)
		Mock.Fire("SPELLS_CHANGED")
		Mock.Advance(1.1)
		pull:at(0):start():threat("boss", "tank", 1000):threat("boss", "player", { raw = 200, scaled = 20 })
		pull:to(7)
		Mock.plates.Show("nameplate1", "boss")
		Mock.Advance(2)
		Mock.tactics.Cast("nameplate1", "boss", "cast", { notInterruptible = flag })
		Mock.Advance(0.2)
		return pull
	end

	local function lastLine(text) return text:match("([^\n]*)$") end

	it("X1: says it, with the icon, the cooldown and the name of the tool, and its tooltip says what is known", function()
		casting(false, KICK)
		eq(S().kind, "tip")
		eq(Mock.ns.Coach.Current().rule, "X1")
		eq(S().text:GetText(), "A mob is casting: you can interrupt it")
		truthy(S().toolIcon:IsShown())
		eq(S().toolIcon.image:GetTexture(), 130000 + KICK % 1000)
		truthy((S().toolIcon.cooldown._fills or 0) >= 1, "the game's cooldown on the icon")
		eq(S().toolName:GetText(), "Spell " .. KICK)
		local tip = hover()
		contains(tip, "A mob is casting: you can interrupt it")
		contains(tip, "Its cast bar is showing.")
		contains(tip, "It can be interrupted.")
		contains(tip, "Whether this mob can be affected is not known.")
		contains(tip, "You can use Spell 1766 to try to interrupt it.")
		contains(tip, "Interrupts a cast: known ability (detected)")
		eq(lastLine(tip), "Whether it works cannot be known.")
		eq(#Mock.errors, 0)
	end)

	it("X1 with a hidden answer says that whether it can be interrupted is not known, never yes", function()
		Mock.plates.Answer("boss", "lock", "secret")
		casting(nil, KICK)
		eq(Mock.ns.Coach.Current().rule, "X1")
		eq(S().text:GetText(), "A mob is casting: you may be able to interrupt it")
		local tip = hover()
		contains(tip, "Whether it can be interrupted is not known.")
		falsy(tip:find("It can be interrupted.", 1, true))
		eq(#Mock.errors, 0)
	end)

	it("X2 names the form of the control tool and the unit that holds the mob", function()
		local pull = casting(true, KIDNEY)
		pull:threat("boss", "mage", 1500):aggro("boss", "mage")
		Mock.Advance(2)
		eq(Mock.ns.Coach.Current().rule, "X2")
		eq(S().text:GetText(), "A mob is on Ilo: you can control it")
		local tip = hover()
		contains(tip, "Ilo is at the top of its threat list and is not a tank.")
		contains(tip, "Stun: known ability (detected)")
		contains(tip, "You can use Spell 8643 on it.")
		contains(tip, "Whether this mob can be affected is not known.")
		eq(#Mock.errors, 0)
	end)

	it("D1 of a damage dealer says that moving towards the tank can help, and, with the game's answer, that it is out of range", function()
		local pull = casting(true, KICK)
		pull:aggro("boss", "player"):threat("boss", "player", 1500)
		Mock.Advance(7)   -- past the alert, which holds the strip for 4 s
		eq(Mock.ns.Coach.Current().rule, "D1")
		local tip = hover()
		contains(tip, "Moving towards the tank can help them take it back.")
		falsy(tip:find("out of range", 1, true), "the range is off until probe P16")
		Mock.ns.CastWatch.TANK_RANGE = true
		Mock.units.Get("tank").inRange = false
		contains(hover(), "The game says the tank is out of range.")
		Mock.ns.CastWatch.TANK_RANGE = false
		local db = Mock.ns.Config.db.account.settings
		db.tactics = { toTank = false }
		Mock.ns.Bus.Emit("CONFIG_CHANGED", "account.settings.tactics.toTank")
		falsy(hover():find("towards the tank", 1, true), "the setting off")
		eq(#Mock.errors, 0)
	end)
end)

describe("the tactical advice in the strip in Italian (M17.4)", function()
	before_boot(function(M)
		M.features = { zeroclutter = false, monitor = true, alerts = true, coach = true, classadvice = true, tactics = true,
			plates = true, platethreat = true, multitarget = false }
		M.player.locale = "itIT"
	end)

	it("writes the tip, its reason, the notes and the tool in Italian", function()
		local pull = Fight.new{
			player = { class = "ROGUE", role = "DAMAGER" },
			party = { { key = "tank", class = "WARRIOR", role = "TANK", name = "Bram" } },
			mobs = { { key = "boss", tokens = { "target", "boss1" }, name = "Gorrak" } },
		}
		Mock.spells.Learn(1766)
		Mock.Fire("SPELLS_CHANGED")
		Mock.Advance(1.1)
		pull:at(0):start():threat("boss", "tank", 1000):threat("boss", "player", { raw = 200, scaled = 20 })
		pull:to(7)
		Mock.plates.Show("nameplate1", "boss")
		Mock.Advance(2)
		Mock.tactics.Cast("nameplate1", "boss", "cast", { notInterruptible = false })
		Mock.Advance(0.2)
		eq(S().text:GetText(), "Un mob sta lanciando: puoi interromperlo")
		local tip = hover()
		contains(tip, "La sua barra di lancio è visibile.")
		contains(tip, "Si può interrompere.")
		contains(tip, "Se questo mob ne è colpito non si sa.")
		contains(tip, "Puoi usare Spell 1766 per provare a interromperlo.")
		eq(#Mock.errors, 0)
	end)
end)

-- The signs of M20.2 in the strip (SPEC-04 §11.3, §11.5): a hypothesis of Y1 or Y2 has no pill and no predict icon and
-- its tooltip says "hypothesis"; Y2 speaks with no monitored mob at all; Y3 is a fact with its confidence.
describe("the strip with the signs (M20.2)", function()
	before_boot(function(M)
		-- no alerts: the alert about the pet (ALERT_PET) already says it for the monitored mob, and Y3 keeps quiet then
		M.features = { zeroclutter = false, monitor = true, alerts = false, coach = true, coachflee = true, coachpet = true }
	end)

	it("shows Y2 with no monitored mob, a hypothesis without a pill, and its tooltip says hypothesis and may", function()
		local pull = Fight.new{ player = { class = "HUNTER", role = "NONE", ranged = true } }
		Mock.pet.Summon{ key = "wolf" }
		Mock.Advance(20)
		Mock.pet.EnterCombat()
		Mock.Advance(1)
		Mock.units.Add("rat", { hostile = true })
		Mock.combat.Enter("player", "rat")
		Mock.Advance(1)
		eq(Mock.ns.Coach.Current().rule, "Y2")
		eq(S().kind, "tip")
		eq(S().tip.category, "hypothesis")
		eq(S().text:GetText(), "Your pet may have pulled on its own")
		falsy(S().pill:IsShown())
		falsy(S().predictIcon:IsShown())
		truthy(S().coachIcon:IsShown())
		local tip = hover()
		contains(tip, "Why: It entered combat while you were doing nothing. An order to it cannot be seen.")
		contains(tip, "Basis: hypothesis")
		falsy(tip:find("confidence", 1, true), "a hypothesis has no confidence")
		falsy(tip:find("probably", 1, true))
		Mock.combat.Leave()
		eq(S().kind, "idle", "out of combat the strip is idle again")
		eq(#Mock.errors, 0)
	end)

	-- A pet that holds a mob of a group with a tank: Y3, the pet's entity "wolf".
	local function petHolds()
		local pull = Fight.new{
			player = { class = "HUNTER", role = "DAMAGER", ranged = true },
			party = { { key = "tank", class = "WARRIOR", role = "TANK", name = "Bram" } },
			mobs = { { key = "boss", tokens = { "target" }, classification = "worldboss", name = "Gorrak" } },
		}
		Mock.pet.Summon{ key = "wolf" }
		pull:at(0):start():threat("boss", "tank", 1000):threat("boss", "player", { raw = 300, scaled = 30 })
			:threat("boss", "wolf", 1500):aggro("boss", "wolf")
		pull:to(3)
		eq(Mock.ns.Coach.Current().rule, "Y3")
	end

	it("shows Y3 as a detected fact with its confidence", function()
		petHolds()
		eq(S().tip.category, "detected")
		eq(S().text:GetText(), "A mob is on your pet")
		contains(hover(), "Basis: detected, high confidence")
		contains(hover(), "Why: Your pet is at the top of its threat list.")
		eq(#Mock.errors, 0)
	end)

	describe("in Italian", function()
		before_boot(function(M) M.player.locale = "itIT" end)

		it("says it with the words of the language", function()
			petHolds()
			eq(S().text:GetText(), "Un mob è sul tuo famiglio")
			contains(hover(), "Il tuo famiglio è in cima alla sua lista della threat.")
			eq(#Mock.errors, 0)
		end)
	end)
end)
