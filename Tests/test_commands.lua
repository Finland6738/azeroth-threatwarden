-- Core/Commands.lua (SPEC-03 §5): /threatwarden and /atw, every command in English and in Italian, wrong words, parts
-- switched off, saved data that cannot be written. The answers go to the player's own chat only (ADR 0001).

local function W() return AzerothThreatwarden.Window end
local function ui() return AzerothThreatwardenCharDB.ui end

local function run(line)
	Mock.ClearOutput()
	truthy(Mock.Slash(line), line .. " is not a command")
	eq(#Mock.errors, 0, line)
	return Mock.PlainOutput()
end

local TEXT = {
	enUS = {
		locked = "Window locked.", unlocked = "Window unlocked.", reset = "Window position, size and scale reset.",
		unknown = "Unknown command: dance. Type /atw help.", later = "This arrives in %s.",
		header = "Commands (/atw or /threatwarden):", toggle = "/atw - show or hide the window",
		help = "/atw help - list the commands",
		settings = "Reset settings", about = "Credits",
		readOnly = "Nothing was changed: your saved data is read-only (see /atw debug).",
	},
	itIT = {
		locked = "Finestra bloccata.", unlocked = "Finestra sbloccata.",
		reset = "Posizione, dimensioni e scala della finestra ripristinate.",
		unknown = "Comando sconosciuto: dance. Scrivi /atw help.", later = "Arriva nella %s.",
		header = "Comandi (/atw o /threatwarden):", toggle = "/atw - mostra o nasconde la finestra",
		help = "/atw help - elenca i comandi",
		settings = "Ripristina impostazioni", about = "Crediti",
		readOnly = "Nulla è cambiato: i dati salvati sono in sola lettura (vedi /atw debug).",
	},
}

local NAMES = { "show", "hide", "lock", "unlock", "reset", "settings", "about", "debug", "help" }

for _, code in ipairs({ "enUS", "itIT" }) do
	local T = TEXT[code]
	describe("the commands in " .. code, function()
		before_boot(function(M) M.player.locale = code end)

		it("show or hide the window with no word", function()
			truthy(W():IsShown())
			eq(run("/atw"), "")
			falsy(W():IsShown())
			run("/atw   ")
			truthy(W():IsShown())
		end)

		it("show and hide it", function()
			run("/atw hide")
			falsy(W():IsShown())
			eq(ui().shown, false)
			run("/atw hide")
			falsy(W():IsShown())
			run("/atw show")
			truthy(W():IsShown())
			eq(ui().shown, true)
			run("/atw show")
			truthy(W():IsShown())
		end)

		it("lock and unlock it, and say so", function()
			contains(run("/atw lock"), T.locked)
			eq(ui().locked, true)
			contains(run("/atw unlock"), T.unlocked)
			eq(ui().locked, false)
		end)

		it("reset it and show it", function()
			AzerothThreatwarden.Config:Set("char.ui.scale", 1.5)
			W():Close()
			contains(run("/atw reset"), T.reset)
			eq(ui().scale, 1)
			truthy(W():IsShown())
		end)

		it("open the settings and the Info page", function()
			W():Close()
			run("/atw settings")
			truthy(AzerothThreatwarden.SettingsWindow.IsShown())
			falsy(W():IsShown(), "the Monitor window stays as it was")
			local view = AzerothThreatwarden.SettingsWindow.View()
			eq(view.pageId, "settings")
			eq(view.settings.reset:GetLabel(), T.settings)
			run("/atw about")
			eq(ui().lastPage, "about")
			eq(view.pageId, "about")
			eq(view.info.cards[2].items[1].region:GetText(), T.about)
		end)

		it("open the diagnostic report, in English", function()
			run("/atw debug")
			truthy(AzerothThreatwarden.DiagnosticsBox:IsShown())
			matches(AzerothThreatwarden.DiagnosticsBox:GetText(), "^Azeroth Threatwarden diagnostics")
		end)

		it("list the commands that work, one line each", function()
			local out = run("/atw help")
			contains(out, T.header)
			contains(out, T.toggle)
			contains(out, T.help)
			for _, name in ipairs(NAMES) do contains(out, "/atw " .. name .. " - ") end
			contains(out, "/atw demo - ")
			contains(out, "/atw mute - ")
			contains(out, "/atw reports - ")
			contains(out, "/atw replay - ")
			contains(out, "/atw focus - ")
			contains(out, "/atw profile - ")
			contains(out, "/atw view - ")
			contains(out, "/atw vw - ")
			eq(#Mock.output, #NAMES + 10)
		end)

		it("say what an unknown word is", function()
			contains(run("/atw dance now"), T.unknown)
			truthy(W():IsShown(), "nothing else happens")
		end)

		it("say when a command of a part switched off arrives, and do nothing", function()
			boot(function(M) M.player.locale = code; M.features = { reports = false } end)
			contains(run("/atw reports"), T.later:format("v0.4.0"))
			eq(W():Tab(), "monitor")
		end)

		it("change nothing on read-only data, and say why", function()
			boot(function(M)
				M.player.locale = code
				M.saved = { AzerothThreatwardenCharDB = { schema = 99, ui = { locked = false } } }
			end)
			contains(run("/atw lock"), T.readOnly)
			contains(run("/atw unlock"), T.readOnly)
			contains(run("/atw reset"), T.readOnly)
			eq(ui().locked, false)
		end)
	end)
end

local MUTE = {
	enUS = { fight = "Alerts muted until the end of this fight.", next = "Alerts muted until the end of the next fight.",
		back = "Alerts back on.", disabled = "Alerts are off in Settings.", later = "This arrives in v0.3.0.",
		help = "/atw mute - " },
	itIT = { fight = "Avvisi silenziati fino alla fine di questo combattimento.",
		next = "Avvisi silenziati fino alla fine del prossimo combattimento.", back = "Avvisi di nuovo attivi.",
		disabled = "Gli avvisi sono spenti nelle Impostazioni.", later = "Arriva nella v0.3.0.", help = "/atw mute - " },
}

for _, code in ipairs({ "enUS", "itIT" }) do
	local T = MUTE[code]
	describe("/atw mute in " .. code, function()
		before_boot(function(M)
			M.player.locale = code
			M.features = { monitor = true, alerts = true }
		end)

		it("is listed by help", function()
			contains(run("/atw help"), T.help)
		end)

		it("mutes until the end of the next fight outside combat, and again unmutes", function()
			contains(run("/atw mute"), T.next)
			truthy(Mock.ns.Alerts.IsMuted())
			contains(run("/atw MUTE now"), T.back)
			falsy(Mock.ns.Alerts.IsMuted())
		end)

		it("keeps the mute through the next fight and ends it with it", function()
			run("/atw mute")
			Mock.combat.Enter()
			truthy(Mock.ns.Alerts.IsMuted())
			Mock.combat.Leave()
			falsy(Mock.ns.Alerts.IsMuted())
		end)

		it("mutes until the end of this fight in combat, and the fight ends it", function()
			Mock.combat.Enter()
			contains(run("/atw mute"), T.fight)
			Mock.combat.Leave()
			falsy(Mock.ns.Alerts.IsMuted())
		end)

		it("does not survive a reload", function()
			run("/atw mute")
			Mock.Reload()
			falsy(Mock.ns.Alerts.IsMuted())
		end)

		it("says that the alerts are off in Settings", function()
			AzerothThreatwarden.Config:Set("account.settings.alerts.enabled", false)
			contains(run("/atw mute"), T.disabled)
			falsy(Mock.ns.Alerts.IsMuted())
		end)

		it("says when it arrives with the switch off", function()
			boot(function(M) M.features = { monitor = true, alerts = false } end)
			contains(run("/atw mute"), T.later)
			falsy(Mock.ns.Alerts.IsMuted())
			falsy(run("/atw help"):find(T.help, 1, true))
		end)
	end)
end

describe("the way a command is typed", function()
	it("answers to /threatwarden as to /atw", function()
		run("/threatwarden hide")
		falsy(W():IsShown())
		run("/threatwarden")
		truthy(W():IsShown())
		run("/ThreatWarden debug")
		truthy(AzerothThreatwarden.DiagnosticsBox:IsShown())
	end)

	it("takes the first word in any case, with spaces, and ignores the rest", function()
		run("/atw   HIDE  please ")
		falsy(W():IsShown())
	end)

	it("does not print the colour or link codes typed in an unknown word", function()
		run("/atw |cffff0000x|r")
		contains(Mock.output[1], "||cffff0000x||r")
	end)

	it("takes an input that is no string as no word", function()
		AzerothThreatwarden.Commands.Run(nil)
		falsy(W():IsShown())
	end)

	it("never posts to a channel: only the player's own chat window", function()
		local sent = 0
		SendChatMessage = function() sent = sent + 1 end
		run("/atw help")
		run("/atw lock")
		eq(sent, 0)
		truthy(#Mock.output > 0)
	end)

	it("says that the demo arrives in v0.2.0 with the monitor switched off", function()
		boot(function(M) M.features = { monitor = false } end)
		falsy(run("/atw help"):find("/atw demo", 1, true))
		contains(run("/atw demo"), "This arrives in v0.2.0.")
		falsy(AzerothThreatwarden.Demo.IsActive())
	end)

	it("lists and runs the demo", function()
		contains(run("/atw help"), "/atw demo - ")
		contains(run("/atw demo"), "Demo started")
		truthy(AzerothThreatwarden.Demo.IsActive())
		contains(run("/atw DEMO   Stop now"), "Demo stopped.")
		falsy(AzerothThreatwarden.Demo.IsActive())
		contains(run("/atw demo stop"), "The demo is not running.")
		contains(run("/atw demo fast"), "Type /atw demo to start the demo")
		falsy(AzerothThreatwarden.Demo.IsActive())
	end)
end)

describe("/atw reports (SPEC-05 §3.6)", function()
	before_boot(function(M) M.features = { monitor = true, recording = true, reports = true } end)

	it("opens the window on the Reports tab, from closed too, and help lists it", function()
		W():Close()
		eq(run("/atw reports"), "")
		truthy(W():IsShown())
		eq(W():Tab(), "reports")
		notNil(W():Frame().pages.reports.view)
		contains(run("/atw help"), "/atw reports - open the recorded fights and their reports")
	end)

	it("works on read-only data", function()
		boot(function(M)
			M.features = { reports = true }
			M.saved = { AzerothThreatwardenCharDB = { schema = 99, ui = { locked = false } } }
		end)
		run("/atw reports")
		eq(W():Tab(), "reports")
	end)
end)

describe("/atw reports in Italian", function()
	before_boot(function(M) M.features = { reports = true, recording = true } M.player.locale = "itIT" end)
	it("says it in the help", function()
		contains(run("/atw help"), "/atw reports - apre i combattimenti registrati e i loro report")
	end)
end)

-- The window itself and the choice of the recording are in test_replay_window.lua.
describe("/atw replay (SPEC-05 §5.5)", function()
	local requested
	local function listen()
		requested = {}
		Mock.ns.Bus.On("REPLAY_REQUESTED", function(id, t) requested[#requested + 1] = { id = id, t = t } end)
	end

	local function add(id, started)
		local Session = Mock.ns.Session
		local s = Session.New{ id = id, started = started, group = "party", rec = { hz = 2, warning = 82, danger = 91 } }
		Session.Join(s)
		s.state, s.ended, s.dur, s.fight = "complete", "combat", 10, 10
		truthy(Mock.ns.Storage.Add(s))
	end

	before_boot(function(M)
		M.features = { monitor = true, recording = true, reports = true, timeline = true, replay = true }
	end)

	it("asks for the newest recording, or the n-th of the list, with no time", function()
		listen()
		add("old", 100)
		add("new", 200)
		run("/atw replay")
		run("/atw replay 2")
		run("/atw REPLAY 1")
		deepEq(requested, { { id = "new" }, { id = "old" }, { id = "new" } })
	end)

	it("says what is wrong, in the player's own chat only, and asks for nothing", function()
		listen()
		contains(run("/atw replay"), "No recordings to replay yet.")
		add("only", 100)
		contains(run("/atw replay 2"), "No recording number 2: the list has 1.")
		run("/atw replay |cffff0000")
		contains(Mock.output[1], "No recording number ||cffff0000: the list has 1.")
		deepEq(requested, {})
	end)

	it("is listed by help, and says when it arrives with a switch off", function()
		contains(run("/atw help"), "/atw replay - ")
		boot(function(M) M.features = { reports = true, timeline = true, replay = false } end)
		contains(run("/atw replay"), "This arrives in v0.5.0.")
		boot(function(M) M.features = { reports = true, timeline = false, replay = true } end)
		contains(run("/atw replay 1"), "This arrives in v0.5.0.")
		falsy(run("/atw help"):find("/atw replay", 1, true))
	end)
end)


describe("/atw focus (SPEC-07 §2.6)", function()
	before_boot(function(M) M.features = { monitor = true, multitarget = true, recording = false } end)

	local function pull()
		local p = Fight.new{
			player = { class = "MAGE", role = "DAMAGER" },
			party = { { key = "tank", class = "WARRIOR", role = "TANK" } },
			mobs = { { key = "boss", tokens = { "target" } }, { key = "add", tokens = { "nameplate1" } } },
		}
		p:at(0):start():threat("boss", "tank", 100):threat("add", "tank", 100)
		p:to(3)
		return p
	end
	local function focus() return Mock.ns.ThreatList.view.focus end

	it("is listed by help", function()
		contains(run("/atw help"), "/atw focus - ")
	end)

	it("opens the window on the Monitor tab with the list open, and closes it again", function()
		pull()
		Mock.ns.Window:SelectTab("reports")
		eq(run("/atw focus"), "")
		eq(Mock.ns.Window:Tab(), "monitor")
		truthy(focus().open)
		truthy(focus().list:IsShown())
		run("/atw focus")
		falsy(focus().open)
		truthy(Mock.ns.Window:IsShown())
	end)

	it("opens the window when it is closed", function()
		pull()
		Mock.ns.Window:Close()
		run("/atw focus")
		truthy(Mock.ns.Window:IsShown())
		truthy(focus().open)
	end)

	it("says there is no other mob out of combat", function()
		contains(run("/atw focus"), "No other mobs to show right now.")
		falsy(focus().open)
		truthy(Mock.ns.Window:IsShown())
	end)

	it("says that the other mobs are off in Settings", function()
		Mock.ns.Config:Set("account.settings.mobs.enabled", false)
		Mock.ns.Window:Close()
		contains(run("/atw focus"), "Other mobs are off in Settings.")
		falsy(Mock.ns.Window:IsShown())
	end)

	it("says when it arrives with the switch off, and is not in help", function()
		boot(function(M) M.features = { monitor = true, multitarget = false } end)
		contains(run("/atw focus"), "This arrives in v0.7.0.")
		falsy(run("/atw help"):find("/atw focus", 1, true))
	end)

	it("answers in Italian", function()
		boot(function(M) M.player.locale = "itIT"; M.features = { monitor = true, multitarget = true } end)
		contains(run("/atw focus"), "Per ora non ci sono altri mob da mostrare.")
	end)
end)

describe("/atw profile (SPEC-07 §4.6)", function()
	before_boot(function(M) M.features = { profiles = true } end)
	local function active() return AzerothThreatwardenCharDB.profile.active end

	it("is listed by help", function()
		contains(run("/atw help"), "/atw profile - show your profile; tank, healer or dps chooses one")
	end)

	it("without a word says the active profile and where it comes from", function()
		contains(run("/atw profile"), "Profile: Damage. The first profile, until a group gives you a role.")
		Mock.player.role = "TANK"
		Mock.Fire("PLAYER_ROLES_ASSIGNED")
		contains(run("/atw profile"), "Profile: Tank. Chosen from your group role.")
	end)

	it("chooses a profile by hand with tank, healer or dps, in any case", function()
		contains(run("/atw profile tank"), "Profile: Tank.")
		eq(active(), "tank")
		contains(run("/atw profile HEALER"), "Profile: Healer.")
		eq(active(), "healer")
		contains(run("/atw profile dps"), "Profile: Damage.")
		eq(active(), "damager")
		contains(run("/atw profile"), "Profile: Damage. Chosen by you.")
	end)

	it("auto follows the group role again", function()
		Mock.player.role = "HEALER"
		Mock.Fire("PLAYER_ROLES_ASSIGNED")
		run("/atw profile tank")
		Mock.ns.Profiles.SetAuto(false)
		contains(run("/atw profile auto"), "Your profile follows your group role again.")
		eq(active(), "healer")
		eq(AzerothThreatwardenCharDB.profile.auto, true)
	end)

	it("says that a choice in combat applies after the fight", function()
		local pull = Fight.new{ mobs = { { key = "boss", tokens = { "target" } } } }
		pull:at(0):start()
		pull:at(1):call(function() contains(run("/atw profile tank"), "Profile Tank: applies after combat.") end)
		pull:at(2):call(function() eq(active(), "damager") end)
		pull:at(3):stop()
		pull:finish()
		Mock.Advance(0.02, 0.02)      -- the frame after the end of the fight (M23.2)
		eq(active(), "tank")
	end)

	it("says what an unknown word is, without its colour codes", function()
		contains(run("/atw profile |cffff0000pvp"), "Use tank, healer, dps or auto.")
		contains(Mock.output[1], "Unknown profile: ||cffff0000pvp.")
		eq(active(), "damager")
	end)

	it("answers in Italian", function()
		boot(function(M) M.player.locale = "itIT" end)
		contains(run("/atw profile healer"), "Profilo: Guaritore.")
		contains(run("/atw profile"), "Profilo: Guaritore. Scelto da te.")
	end)

	it("changes nothing on read-only data", function()
		boot(function(M) M.saved = { AzerothThreatwardenDB = { schema = 10 } } end)
		contains(run("/atw profile tank"), TEXT.enUS.readOnly)
		contains(run("/atw profile auto"), TEXT.enUS.readOnly)
		contains(run("/atw profile"), "No profile chosen yet.")
	end)

	it("never shows the word of the code for another refusal (#184)", function()
		boot()
		Mock.ns.Profiles.Switch = function() return false, "not loaded" end
		Mock.ns.Profiles.SetAuto = Mock.ns.Profiles.Switch
		for _, line in ipairs({ "/atw profile tank", "/atw profile auto" }) do
			local out = run(line)
			contains(out, "Not saved.")
			falsy(out:find("not loaded", 1, true))
		end
	end)

	it("arrives in v0.8.0 while the switch is off, and help does not list it", function()
		boot(function(M) M.features = { profiles = false } end)
		contains(run("/atw profile tank"), "This arrives in v0.8.0.")
		isNil(AzerothThreatwardenCharDB.profile.active)
		local out = run("/atw help")
		falsy(out:find("/atw profile", 1, true))
	end)
end)

-- /atw view (SPEC-03 §7.5, §7.7, M9.4): as the `eye` button with a part out, else the Combat view card.
describe("/atw view (SPEC-03 §7.7)", function()
	local ON = { monitor = true, zeroclutter = true }
	before_boot(function(M) M.features = ON end)

	local function settingsView() return AzerothThreatwarden.SettingsWindow.View().settings end

	it("is listed by help", function()
		contains(run("/atw help"), "/atw view - show every hidden part until the end of the fight")
	end)

	it("shows every part out until the end of the fight and says so", function()
		Mock.combat.Enter()
		eq(AzerothThreatwarden.Clutter.State("tabs"), "hidden")
		contains(run("/atw view"), "Everything is shown until the end of this fight.")
		eq(AzerothThreatwarden.Clutter.State("tabs"), "shown")
		eq(AzerothThreatwarden.Clutter.counts.click, 1)
		Mock.combat.Leave()
		Mock.combat.Enter()
		eq(AzerothThreatwarden.Clutter.State("tabs"), "hidden", "back to the rules at the next fight")
	end)

	it("opens Settings on the Combat view card with nothing out", function()
		W():Close()
		eq(run("/atw view"), "")
		truthy(AzerothThreatwarden.SettingsWindow.IsShown())
		falsy(W():IsShown(), "the Monitor window stays closed")
		local f = settingsView()
		truthy(f.combatCard:IsShown())
		truthy(f.page.scroll:GetVerticalScroll() > 0, "scrolled to the card")
	end)

	it("opens the card too after the parts have come back", function()
		Mock.combat.Enter()
		run("/atw view")
		eq(run("/atw view"), "")
		truthy(AzerothThreatwarden.SettingsWindow.IsShown())
		eq(W():Tab(), "monitor")
	end)

	it("says when it arrives with the switch off, and is not in help", function()
		boot(function(M) M.features = { monitor = true, zeroclutter = false } end)
		contains(run("/atw view"), "This arrives in v0.9.0.")
		falsy(run("/atw help"):find("/atw view", 1, true))
	end)

	it("answers in Italian", function()
		boot(function(M) M.player.locale = "itIT"; M.features = ON end)
		Mock.combat.Enter()
		contains(run("/atw view"), "Tutto è mostrato fino alla fine di questo scontro.")
	end)
end)

describe("/atw vw (SPEC-11 §3.3)", function()
	local MODULE = "AzerothThreatwarden_Vigilwarden"
	local PATH = "account.settings.vigil.enabled"
	local function enabled() return Mock.ns.Config:Get(PATH) end
	local function on(M) M.features = { vigilwarden = true } end
	before_boot(on)

	it("says it arrives in a later version with the switch off, writes nothing and is not in help", function()
		boot(function(M) M.features = { vigilwarden = false } end)
		for _, line in ipairs({ "/atw vw", "/atw vw off", "/atw vw status", "/atw vw dance" }) do
			contains(run(line), "This arrives in a later version.", line)
			eq(enabled(), true, line)
		end
		falsy(run("/atw help"):find("/atw vw", 1, true))
	end)

	it("is listed by help", function()
		contains(run("/atw help"),
			"/atw vw - turn Vigilwarden, the addon's companion module, on or off (on, off, status)")
	end)

	it("turns the module off and on, with or without a word, and says what it is now", function()
		contains(run("/atw vw"), "Vigilwarden is off.")
		eq(enabled(), false)
		falsy(Mock.ns.Vigil.On())
		contains(run("/atw vw"), "Vigilwarden is on.")
		eq(enabled(), true)
		contains(run("/atw vw OFF"), "Vigilwarden is off.")
		contains(run("/atw vw off"), "Vigilwarden is off.")
		eq(enabled(), false)
		contains(run("/atw vw on"), "Vigilwarden is on.")
		eq(enabled(), true)
	end)

	it("status says what it is and writes nothing; no line of a part while none is available", function()
		local _, lines = run("/atw vw status"):gsub("Vigilwarden", "")
		eq(lines, 1)
		eq(enabled(), true)
		run("/atw vw off")
		contains(run("/atw vw status"), "Vigilwarden is off.")
		eq(enabled(), false)
	end)

	it("status adds a line per available part, on or off as the player chose", function()
		local F, Vigil = Mock.ns.Features, Mock.ns.Vigil
		F.testpart = true
		Vigil.PARTS[1] = { id = "explain", switch = "testpart", labelKey = "VIGIL_ENABLED" }
		Vigil.PARTS[2] = { id = "cursor", switch = "testpart", labelKey = "VIGIL_TITLE" }
		Vigil.PARTS[3] = { id = "flash", switch = "anotherpart", labelKey = "VIGIL_NONE" }
		local text = run("/atw vw status")
		contains(text, "Vigilwarden is on.")
		contains(text, "Use Vigilwarden: on")
		contains(text, "Vigilwarden: off")
		falsy(text:find("No part of", 1, true), "its switch is off")
		falsy(run("/atw vw on"):find("Use Vigilwarden", 1, true), "only with status")
	end)

	it("explains itself on another word, and writes nothing", function()
		contains(run("/atw vw dance"), "Type /atw vw, /atw vw on, /atw vw off or /atw vw status.")
		eq(enabled(), true)
	end)

	it("without the module, or with one of another version, says why and writes nothing", function()
		boot(function(M)
			on(M)
			M.addons = { [MODULE] = false }
		end)
		contains(run("/atw vw off"), 'Vigilwarden is not enabled. Tick "Azeroth Threatwarden: Vigilwarden" in the game\'s '
			.. "AddOns list, then type /reload.")
		eq(enabled(), true)
		boot(function(M)
			on(M)
			M.OnFilesLoaded(function() Mock.ns.MODULES[MODULE] = 9 end)
		end)
		contains(run("/atw vw status"), '"Azeroth Threatwarden: Vigilwarden" comes from another version of Azeroth Threatwarden.')
		run("/atw vw off")
		eq(enabled(), true)
	end)

	it("says that nothing changed when the saved data is read-only", function()
		boot(function(M)
			on(M)
			M.saved = { AzerothThreatwardenDB = { schema = 99 } }
		end)
		contains(run("/atw vw off"), TEXT.enUS.readOnly)
		contains(run("/atw vw status"), "Vigilwarden is on.")
	end)

	it("answers in Italian", function()
		boot(function(M)
			on(M)
			M.player.locale = "itIT"
		end)
		contains(run("/atw vw"), "Vigilwarden è spento.")
		contains(run("/atw vw"), "Vigilwarden è acceso.")
		contains(run("/atw vw x"), "Scrivi /atw vw, /atw vw on, /atw vw off o /atw vw status.")
	end)
end)

---------------------------------------------------------------------------------------------------------------------
-- Commands of a function the player turned off in the Features page (M23.4b, SPEC-03 §8.6)
---------------------------------------------------------------------------------------------------------------------
describe("/atw reports and /atw replay turned off in the Features page", function()
	before_boot(function(M)
		M.shipped = true
		M.features = { featuretoggles = true }
	end)

	local function set(id, on) truthy(Mock.ns.Config:Set("account.settings.features." .. id, on), id) end
	local function off(key) return Mock.ns.L.CMD_FEATURE_OFF:format(Mock.ns.L[key]) end

	it("name the function that is off, or the one it needs", function()
		set("replay", false)
		contains(run("/atw replay"), off("FEATURE_REPLAY"))
		set("replay", true)
		set("timeline", false)
		contains(run("/atw replay 1"), off("FEATURE_TIMELINE"))
		set("timeline", true)
		set("reports", false)
		contains(run("/atw reports"), off("FEATURE_REPORTS"))
		contains(run("/atw replay"), off("FEATURE_REPORTS"))
		set("reports", true)
		falsy(run("/atw replay"):find(off("FEATURE_REPORTS"), 1, true))
	end)

	it("takes the entries out of the menu, and an entry of an open menu says it", function()
		local function texts()
			local out = {}
			for _, item in ipairs(Mock.ns.Shortcuts.MenuItems()) do out[#out + 1] = item.text end
			return out
		end
		local L = Mock.ns.L
		set("reports", false)
		deepEq(texts(), { L.TAB_MONITOR, L.TAB_SETTINGS })
		Mock.ClearOutput()
		falsy(Mock.ns.Shortcuts.OpenReport("x"))
		contains(Mock.PlainOutput(), off("FEATURE_REPORTS"))
		Mock.ClearOutput()
		falsy(Mock.ns.Shortcuts.OpenReplay("x"))
		contains(Mock.PlainOutput(), off("FEATURE_REPORTS"))
		set("reports", true)
		set("replay", false)
		deepEq(texts(), { L.TAB_MONITOR, L.MENU_LAST_REPORT, L.TAB_SETTINGS })
	end)
end)
