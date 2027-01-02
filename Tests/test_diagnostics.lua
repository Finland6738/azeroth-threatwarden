-- Core/Diagnostics.lua and UI/DiagnosticsBox.lua (SPEC-01 §9, ARC-13; ADR 0009 rule 5): the sections of the report
-- in order, no names, errors cleaned and counted, the copy box, and /atw debug.

local function D() return Mock.ns.Diagnostics end
local function Box() return Mock.ns.DiagnosticsBox end

-- The titles of the sections of a report, in order.
local function titles(text)
	local out = {}
	for title in text:gmatch("\n== (.-) ==") do out[#out + 1] = title end
	return out
end

local SECTIONS = { "Client", "Features", "APIs", "Capabilities", "Restrictions", "Saved data", "Memory", "Bus",
	"Scheduler", "Demo", "Alerts and Coach", "Look", "Window", "Settings", "Settings window", "Reports window",
	"Target", "Threat scanner", "Signals", "Profiles", "Clutter", "Mobs", "Nameplates", "Vigilwarden", "Range bands", "Proximity", "Direction", "Group range", "CC announcement", "Pool alert", "Recording", "Timeline and replay", "Analytics and export",
	"Features (player)", "News", "Heatmap",
	"Mob window", "Last errors" }

describe("the report (SPEC-01 §9)", function()
	it("has the header and the sections in order", function()
		local text = D().Report()
		matches(text, "^Azeroth Threatwarden diagnostics\naddon: development copy\ndevelopment build: yes\n")
		deepEq(titles(text), SECTIONS)
	end)

	it("says what the client is, the language and the features", function()
		local text = D().Report()
		contains(text, "client: 1.60.1 (build 70170, Oct  1 2026)")
		contains(text, "interface: 16001")
		contains(text, "project id: 99, WoW Forever: yes")
		contains(text, "mode: normal")
		contains(text, "client language: enUS")
		contains(text, "language: setting auto, active enUS")
		contains(text, "missing language keys: 0")
		contains(text, "instance: none")
		contains(text, "on: accessibility, aggrolost, alertflash, alerts, analytics, ccannounce, clicktarget, coach, coachpet, cursorthreat, "
			.. "direction, explain, export, featuretoggles, groupdistance, heatmap, legend, monitor, multitarget, news, poolalert, profiles, proximity, "
			.. "rangebands, recording, replay, reports, restguard, rolesignals, timeline, vigilwarden, zeroclutter")
		contains(text, "off: callicons, classadvice, coachflee, plates, platethreat, preaggro, tactics, timetopull")
	end)

	it("lists what Compat found: every API, the capabilities and the restrictions", function()
		local text = D().Report()
		contains(text, "130 available, 2 missing, 0 restricted, 0 error")
		contains(text, "threat.Detailed: available")
		contains(text, "ui.ClassColor: missing")
		contains(text, "secret.HasSecretRestrictions: available = false")
		contains(text, "threatValues: unknown")
		contains(text, "combatLog: missing (CombatLogGetCurrentEventInfo missing)")
		contains(text, "combat lockdown: no")
		contains(text, "Encounter (1): available")
	end)

	it("gives the saved data, the memory, the Bus and the Scheduler", function()
		local text = D().Report()
		matches(text, "AzerothThreatwardenDB: schema found none, current 9, about %d+%.%d KB")
		contains(text, "AzerothThreatwardenCharDB: schema found none, current 3, about 0.")
		contains(text, "corrupt entries: 0 (at most 5 kept)")
		contains(text, "problems corrected at load: none")
		contains(text, "addon memory: 2048.2 KB")
		contains(text, "framerate: 60 fps")
		contains(text, "COMBAT_ENDED: 21 listener(s)")
		contains(text, "no tick running")
		contains(text, "no addon errors recorded this session")
	end)

	it("adds the sections of modules before the last errors, and survives one that fails", function()
		AzerothThreatwarden:AddDebugSection("Extra", function() return { "extra line" } end)
		AzerothThreatwarden:AddDebugSection("Broken", function() error("section boom") end)
		local text = D().Report()
		local t = titles(text)
		eq(t[#t], "Last errors")
		eq(t[#t - 2], "Extra")
		eq(t[#t - 1], "Broken")
		contains(text, "extra line")
		matches(text, "== Broken ==\nerror: [^\n]*section boom")
		eq(#Mock.errors, 0)
	end)

	it("is cut when it is too long", function()
		AzerothThreatwarden:AddDebugSection("Long", function()
			local lines = {}
			for i = 1, 4000 do lines[i] = "a long line of the report number " .. i end
			return lines
		end)
		local text = D().Report()
		truthy(#text <= D().MAX_CHARS + 60)
		matches(text, "%.%.%. report cut at 30000 characters$")
	end)

	it("says the version of a packaged copy, and the diagnostic mode on another client (ARC-01)", function()
		boot(function(M)
			M.Remove("WOW_PROJECT_ID")
			M.client.interface = 120000
			C_AddOns.GetAddOnMetadata = function(_, field) if field == "Version" then return "v0.1.0" end end
		end)
		local text = D().Report()
		matches(text, "\naddon: v0%.1%.0\ndevelopment build: no\n")
		contains(text, "mode: diagnostic (unsupported client)")
		contains(text, "WoW Forever: no")
	end)

	it("counts the saved data and their schema, from Config (SPEC-01 §9)", function()
		boot(function(M)
			M.saved = { AzerothThreatwardenDB = { schema = 1, settings = { language = "itIT", theme = "pink" } },
				AzerothThreatwardenCharDB = { schema = 9 } }
		end)
		local text = D().Report()
		matches(text, "AzerothThreatwardenDB: schema found 1, current 9, about %d+%.%d KB\n")
		matches(text, "AzerothThreatwardenCharDB: schema found 9, current 3, about %d+%.%d KB %- READ%-ONLY")
		contains(text, "problems corrected at load: 2")
		contains(text, "  account.settings.theme: reset (not an allowed value)")
	end)
end)

describe("names stay out of the report (ARC-13)", function()
	before_boot(function(M)
		M.player.name = "Uniquehero"
		M.player.realm = "Silvermoon"
		M.units.Add("tank", { name = "Othertank", class = "WARRIOR", role = "TANK" })
		M.group.Set({ members = { "tank" } })
	end)

	it("in every section, with a group and errors that name people", function()
		D().Record("Interface\\AddOns\\AzerothThreatwarden\\Data\\X.lua:5: Uniquehero-Silvermoon lost aggro")
		D().Record("Uniquehero hit Player-1-0000A001 on Silvermoon")
		local text = D().Report()
		for _, name in ipairs({ "Uniquehero", "Silvermoon", "Player-1-0000A001", "Othertank" }) do
			falsy(text:find(name, 1, true), name .. " is in the report")
		end
		contains(text, "AzerothThreatwarden/Data/X.lua:5: <player> lost aggro")
		contains(text, "<player> hit <guid> on <realm>")
	end)

	it("in the API table, though Probe called UnitGUID for the player", function()
		local text = D().Report()
		contains(text, "unit.GUID: available")
		falsy(text:find("Player-", 1, true))
	end)
end)

-- In the client %w matches ASCII only, so a word boundary built on it fails next to an accented letter (#183).
describe("names with other than ASCII letters stay out of the report (ARC-13, #183)", function()
	local function report(name, realm, ...)
		boot(function(M) M.player.name, M.player.realm = name, realm end)
		for _, line in ipairs({ ... }) do D().Record(line) end
		return D().Report()
	end

	local function without(text, ...)
		for _, name in ipairs({ ... }) do falsy(text:find(name, 1, true), name .. " is in the report") end
	end

	it("a name or a realm ending or starting with an accented letter", function()
		local text = report("Zoë", "Éldoria", "Zoë hit Player-1-0000A001 on Éldoria", "Zoë-Éldoria lost aggro",
			"Zoë-Ørnheim healed", "field 'Zoë' (a nil value)")
		without(text, "Zoë", "Éldoria", "Ørnheim")
		contains(text, "<player> hit <guid> on <realm>")
		contains(text, "<player> lost aggro")
		contains(text, "<player> healed")
		contains(text, "field '<player>' (a nil value)")
		text = report("Élodie", "Ørn", "Élodie pulled on Ørn")
		contains(text, "<player> pulled on <realm>")
	end)

	it("a realm ending with a bracket, with and without its spaces", function()
		local text = report("Zoë", "Aggra (Português)", "boom on Aggra (Português) now", "Zoë-Aggra(Português) died",
			"seen on Aggra(Português).")
		without(text, "Zoë", "Português")
		contains(text, "boom on <realm> now")
		contains(text, "<player> died")
		contains(text, "seen on <realm>.")
	end)

	it("a realm written without its spaces, and a name of two letters", function()
		local text = report("Bo", "Argent Dawn", "Bo died on ArgentDawn", "Bo-ArgentDawn fled")
		contains(text, "<player> died on <realm>")
		contains(text, "<player> fled")
	end)

	it("a name next to a quote or a dash that is not ASCII", function()
		local text = report("Uniquehero", "Silvermoon", "«Uniquehero» on Silvermoon… and Uniquehero’s pet")
		without(text, "Uniquehero", "Silvermoon")
		contains(text, "«<player>» on <realm>… and <player>’s pet")
	end)

	it("a name that the length limit would cut in two", function()
		local text = report("Zoëlinda", "Silvermoon", string.rep("x", 291) .. " Zoëlinda lost aggro")
		without(text, "Zoë")
		eq(#D().Errors()[1].text, D().MAX_LENGTH)
	end)

	it("a name in a text of another section, such as the last error of a module", function()
		boot(function(M) M.player.name, M.player.realm = "Zoë", "Éldoria" end)
		Mock.ns.Theme.applyFailures, Mock.ns.Theme.lastFailure = 1, "field 'Zoë-Éldoria' (a nil value)"
		local text = D().Report()
		without(text, "Zoë", "Éldoria")
		contains(text, "(last: field '<player>' (a nil value))")
	end)

	it("but leaves the longer word that only begins with the name", function()
		local text = report("Zoë", "Silvermoon", "Zoëtrope spins in aZoë")
		contains(text, "Zoëtrope spins in aZoë")
	end)
end)

describe("the error ring", function()
	it("keeps the addon's errors from the client's handler, cleaned of the folders", function()
		local handler = geterrorhandler()
		handler("C:\\Games\\World of Warcraft\\_forever_\\Interface\\AddOns\\AzerothThreatwarden\\Core\\Init.lua:9: boom")
		handler("Interface\\AddOns\\OtherAddon\\x.lua:1: not ours")
		eq(#Mock.errors, 2, "the client's handler still sees both")
		Mock.ClearErrors()
		local errors = D().Errors()
		eq(#errors, 1)
		eq(errors[1].text, "AzerothThreatwarden/Core/Init.lua:9: boom")
	end)

	it("counts a repeated error instead of keeping it twice, and keeps the last ten", function()
		D().Record("same")
		D().Record("same")
		eq(#D().Errors(), 1)
		eq(D().Errors()[1].count, 2)
		contains(D().Report(), "x2 same")
		for i = 1, 15 do D().Record("error " .. i) end
		eq(#D().Errors(), D().MAX_ERRORS)
		eq(D().Errors()[D().MAX_ERRORS].text, "error 15")
		local lines = D().ErrorLines()
		eq(lines[1], "error 15", "latest first")
		D().ClearErrors()
		eq(#D().Errors(), 0)
	end)

	it("cleans paths, new lines and length, and never turns a secret into text", function()
		eq(D().CleanError("a\nb\r\nc"), "a | b | c")
		eq(D().CleanError("see D:\\Data\\file.txt now"), "see <path> now")
		eq(D().CleanError("/home/<user>/x.lua:1: y"), "<path>:1: y")
		eq(D().CleanError("/Users/<user>/x.lua:1: y"), "<path>:1: y")
		eq(#D().CleanError(string.rep("x", 1000)), D().MAX_LENGTH)
		eq(D().CleanError(Mock.Secret("string")), "<secret value>")
		eq(D().CleanError(nil), "")
	end)

	-- Invented names. NAMES are the parts that must never stay, whatever the folders around them.
	local ACCOUNTS = { "ZORBLAX7", "Zorblax Quimby", "12345678#1" }
	local NAMES = { "[Zz][Oo][Rr][Bb][Ll][Aa][Xx]", "Quimby", "12345678", "Wibble", "Neil" }
	local USERS, HOME = "/" .. "Users/", "/" .. "home/"   -- in pieces: tools/check_docs.py takes a whole one for a real path
	local function clean(text)
		local out = D().CleanError(text)
		for _, name in ipairs(NAMES) do falsy(out:find(name), text .. " -> " .. out) end
		return out
	end
	-- The same text with the separators of Windows and with those of the others.
	local function both(text, expected)
		eq(clean(text), expected, text)
		eq(clean((text:gsub("/", "\\"))), expected, text)
	end

	it("takes the account's name out of a saved-variables path, relative or not", function()
		for _, account in ipairs(ACCOUNTS) do
			local file = "WTF/Account/" .. account .. "/SavedVariables/X.lua:3: bad thing"
			both(file, "WTF/Account/<account>/SavedVariables/X.lua:3: bad thing")
			both("...gram Files/WoW/" .. file, "...gram Files/WoW/WTF/Account/<account>/SavedVariables/X.lua:3: bad thing")
			both("C:/Games/WoW/" .. file, "<path>:3: bad thing")
			both("C:" .. "/Program Files (x86)/World of Warcraft/_forever_/" .. file, "<path>:3: bad thing")
			both("cannot read 'D:/My Games/" .. "WTF/Account/" .. account .. "/x.lua' for read/write",
				"cannot read '<path>' for read/write")
			both('cannot read "WTF/Account/' .. account .. '": denied', 'cannot read "WTF/Account/<account>": denied')
			both("cannot read 'WTF/Account/" .. account .. "' (denied)", "cannot read 'WTF/Account/<account>' (denied)")
		end
	end)

	it("takes the folders of the player out, with spaces and apostrophes in them", function()
		for _, user in ipairs({ "Zorblax", "Zorblax Quimby", "O'Neil", "Wibble O'Neil" }) do
			for _, root in ipairs({ "C:" .. USERS, USERS, HOME, "D:/Big Disk" .. USERS }) do
				both(root .. user .. "/My Files/x.lua:12: boom", "<path>:12: boom")
				both("see " .. root .. user .. "/file.txt now", "see <path> now")
				both(root .. user .. "/World of Warcraft/Interface/AddOns/AzerothThreatwarden/Core/Bus.lua:7: boom",
					"AzerothThreatwarden/Core/Bus.lua:7: boom")
			end
		end
		both("C:" .. USERS .. "Zorblax Quimby: denied", "<path>: denied")
		both(HOME .. "Zorblax Quimby: denied", "<path>: denied")
	end)

	it("keeps what is written around the paths", function()
		both("C:/Zorblax Quimby/a.lua:3: first\nD:/Wibble/b.lua:4: second", "<path>:3: first | <path>:4: second")
		both("C:/Zorblax Quimby/a.txt:3: first\nC:/Wibble/Interface/AddOns/AzerothThreatwarden/x.lua:4: second",
			"<path>:3: first | AzerothThreatwarden/x.lua:4: second")
		both("Interface/AddOns/AzerothThreatwarden/Core/Bus.lua:7: 4/5 of it", "AzerothThreatwarden/Core/Bus.lua:7: 4/5 of it")
		eq(D().CleanError("attempt to index a nil value (field 'x')"), "attempt to index a nil value (field 'x')")
	end)

	it("cleans the short texts of the ticks without garbage", function()
		local clean, texts = D().CleanError, { "restricted: secret value", "AzerothThreatwarden/Core/Bus.lua:7: boom" }
		local function run(n) for _ = 1, n do clean(texts[1]) clean(texts[2]) end end
		run(100)
		collectgarbage("collect")
		collectgarbage("stop")
		local before = collectgarbage("count")
		run(2000)
		local grown = collectgarbage("count") - before
		collectgarbage("restart")
		truthy(grown < 1, ("%.1f KB for 4000 texts"):format(grown))
	end)

	it("wraps the client's handler once", function()
		falsy(D().Install())
	end)
end)

describe("the copy box (UI/DiagnosticsBox.lua)", function()
	it("opens with the report selected and its size", function()
		local text = D().Show()
		truthy(Box():IsShown())
		eq(Box():GetText(), text)
		local f = Box():Frame()
		eq(f.edit:GetText(), text)
		truthy(f.edit:HasFocus())
		truthy(Mock.Look(f.edit).highlight)
		matches(f.size:GetText(), "^%d+ lines, %d+ characters$")
		eq(f.title:GetText(), "Diagnostic report")
		eq(#Mock.output, 0, "nothing in the chat")
	end)

	it("is read-only and closes with its button or Esc", function()
		Box():Open("report text")
		local f = Box():Frame()
		Mock.TypeInto(f.edit, "typed")
		eq(f.edit:GetText(), "report text")
		f.close:Click()
		falsy(Box():IsShown())
		Box():Open()
		matches(Box():GetText(), "^Azeroth Threatwarden diagnostics")
		Mock.RunScript(f.edit, "OnEscapePressed")
		falsy(Box():IsShown())
		Box():Open()
		Mock.PressEscape()
		falsy(Box():IsShown(), "Escape without the keyboard in the text")
	end)

	it("speaks Italian on an Italian client, while the report stays English (ADR 0009)", function()
		boot(function(M) M.player.locale = "itIT" end)
		D().Show()
		local f = Box():Frame()
		eq(f.title:GetText(), "Rapporto diagnostico")
		eq(f.close:GetLabel(), "Chiudi")
		matches(f.size:GetText(), "^%d+ righe, %d+ caratteri$")
		matches(Box():GetText(), "^Azeroth Threatwarden diagnostics")
	end)

	it("falls back to the chat when the box cannot open", function()
		Mock.ns.DiagnosticsBox = nil
		D().Show()
		contains(Mock.PlainOutput(), "Azeroth Threatwarden diagnostics")
		contains(Mock.PlainOutput(), "== Last errors ==")
	end)
end)

describe("/atw debug", function()
	it("opens the report", function()
		truthy(Mock.Slash("/atw debug"))
		truthy(Box():IsShown())
		matches(Box():GetText(), "^Azeroth Threatwarden diagnostics")
		eq(#Mock.errors, 0)
	end)

	it("takes the word in any case and with spaces", function()
		Mock.Slash("/atw   DEBUG  ")
		truthy(Box():IsShown())
	end)
end)

describe("the Profiles section (SPEC-07 §4.6)", function()
	before_boot(function(M) M.features = { profiles = true } end)

	it("says the switch, the active profile, the role read, what waits and the counts, never a name", function()
		local text = D().Report()
		contains(text, "== Profiles ==\nswitch: on\nactive profile: damager (first), follow the group role: on\n")
		contains(text, "last role read: none (none), role that chose a profile: none")
		contains(text, "switch waiting: no")
		contains(text, "switches by role 1, by hand 0, copies 0, resets 0; values put back to the preset 0")
		Mock.player.role = "TANK"
		Mock.Fire("PLAYER_ROLES_ASSIGNED")
		Mock.ns.Profiles.Switch("healer")
		local pull = Fight.new{ mobs = { { key = "boss", tokens = { "target" } } } }
		pull:at(0):start()
		pull:to(1)
		Mock.ns.Profiles.Switch("damager")
		text = D().Report()
		contains(text, "active profile: healer (manual)")
		contains(text, "last role read: TANK, role that chose a profile: TANK")
		contains(text, "switch waiting: yes (damager, manual)")
		contains(text, "switches by role 2, by hand 1")
		falsy(text:find(Mock.player.name, 1, true), "no name of the player")
		pull:finish()
	end)

	it("is absent with the switch off", function()
		boot(function(M) M.features = { profiles = false } end)
		falsy(D().Report():find("== Profiles ==", 1, true))
	end)
end)

describe("the Heatmap section and the blocked actions (SPEC-07 §3.5, M8.3)", function()
	before_boot(function(M)
		M.features = { monitor = true, heatmap = true }
		M.raidFrames.Party({ "player", "party1" })
	end)
	local function on() truthy(Mock.ns.Config:Set("account.settings.heatmap.raidFrames", true)) end

	it("says the switch, the settings, the capability, the frames, the marks and the copies, never a name", function()
		local text = D().Report()
		contains(text, "== Heatmap ==")
		contains(text, "switch: on")
		contains(text, "monitor rows: on; raid frame marks: off (inactive)")
		contains(text, "capability raidFrames: unknown")
		contains(text, "blocked and forbidden actions: not counted (neither the raid frame overlay nor the nameplates were on)")
		on()
		text = D().Report()
		contains(text, "raid frame marks: on (active)")
		contains(text, "capability raidFrames: available")
		contains(text, "frames found by name: party 2, raid 0, group 0; shown 2; failed reads 0")
		matches(text, "positions copied 1 times, last 0%.0 s ago; refused in combat 0")
		contains(text, "marks shown: 0 (2 made)")
		contains(text, "marks hidden for a roster change in combat: no (0 times)")
		contains(text, "blocked and forbidden actions since first counted (counting now): blocked 0 (this addon 0), "
			.. "forbidden 0 (this addon 0)")
		contains(text, "frames.Raid: available")
		falsy(text:find(Mock.player.name, 1, true), "no name of the player")
	end)

	it("counts ADDON_ACTION_BLOCKED and ADDON_ACTION_FORBIDDEN while the overlay is on, and only then", function()
		Mock.Fire("ADDON_ACTION_BLOCKED", "AzerothThreatwarden", "CastSpellByName")
		eq(Mock.ns.Diagnostics.actions.blocked, 0, "not watched while off")
		on()
		Mock.Fire("ADDON_ACTION_BLOCKED", "AzerothThreatwarden", "CastSpellByName")
		Mock.Fire("ADDON_ACTION_BLOCKED", "SomeOtherAddon", "TargetUnit")
		Mock.Fire("ADDON_ACTION_FORBIDDEN", Mock.Secret("string"), "UNKNOWN()")
		local a = Mock.ns.Diagnostics.actions
		eq(a.blocked, 2) eq(a.blockedOurs, 1) eq(a.forbidden, 1) eq(a.forbiddenOurs, 0)
		eq(a.last, "forbidden ?")
		local text = D().Report()
		contains(text, "blocked 2 (this addon 1), forbidden 1 (this addon 0)")
		truthy(Mock.ns.Config:Set("account.settings.heatmap.raidFrames", false))
		Mock.Fire("ADDON_ACTION_BLOCKED", "AzerothThreatwarden", "CastSpellByName")
		eq(a.blocked, 2, "not counted once it is off again")
		contains(D().Report(), "(not counting now): blocked 2")
		eq(#Mock.errors, 0)
	end)

	it("counts a roster change in combat", function()
		on()
		Mock.combat.Enter()
		Mock.Fire("GROUP_ROSTER_UPDATE")
		contains(D().Report(), "marks hidden for a roster change in combat: yes (1 times)")
		Mock.combat.Leave()
		contains(D().Report(), "marks hidden for a roster change in combat: no (1 times)")
	end)

	it("is absent with the switch off", function()
		boot(function(M) M.features = { heatmap = false } end)
		falsy(D().Report():find("== Heatmap ==", 1, true))
		eq(Mock.Listeners("ADDON_ACTION_BLOCKED"), 0)
	end)
end)

describe("the Clutter section (SPEC-03 §7.7, M9.2)", function()
	before_boot(function(M) M.features = { zeroclutter = true } end)

	it("comes after Profiles and says the settings, the combat, the group, the role, the reach and the parts", function()
		local text = D().Report()
		local order = titles(text)
		local at = {}
		for i, title in ipairs(order) do at[title] = i end
		truthy(at.Clutter ~= nil, "the section is there with the switch on")
		eq(at.Clutter, at.Profiles + 1)
		contains(text, "== Clutter ==\nswitch: on\nsettings: show auto, hideDelay 10 s, minimal on, focus auto, strip auto\n")
		contains(text, "in combat: no, demo: no, group: solo")
		contains(text, "parts: tabs shown, listhead shown, footer shown, focus hidden (solo), strip waiting (quiet)")
		local pull = Fight.new{ mobs = { { key = "boss", tokens = { "target" } } } }
		pull:at(0):start()
		pull:to(1)
		Mock.ns.Clutter.Reveal()
		text = D().Report()
		contains(text, "in combat: yes")
		contains(text, "revealed: yes, minimal view: no")
		contains(text, "returns: click 1, group 0, danger 0, message 0, warning 0, rule 0")
		falsy(text:find(Mock.player.name, 1, true), "no name of the player")
		pull:finish()
	end)

	it("is absent with the switch off", function()
		boot(function(M) M.features = { zeroclutter = false } end)
		falsy(D().Report():find("== Clutter ==", 1, true))
	end)
end)

describe("the Time-to-pull line of the Mobs section (SPEC-07 §8.11, M11.2)", function()
	before_boot(function(M) M.features = { monitor = true, multitarget = true, timetopull = true } end)

	it("is in the Mobs section with the switch on: counts only", function()
		local text = D().Report()
		contains(text, "Time-to-pull: on · hot 0 (0 of 20 reads) · followed 0 · times 0 · no time: insufficient 0, low 0, "
			.. "not rising 0, beyond 0, has aggro 0, state only 0, no holder 0, alone 0 · net: 0 shown, 0 secret, 0 missing")
		contains(text, "timetopull")
	end)

	it("is absent with the switch off", function()
		boot(function(M) M.features = { timetopull = false } end)
		local text = D().Report()
		contains(text, "== Mobs ==")
		falsy(text:find("Time-to-pull", 1, true))
	end)
end)

describe("the Signals section (SPEC-04 §8.9, M12.2)", function()
	before_boot(function(M) M.features = { monitor = true, rolesignals = true } end)

	it("comes after the Threat scanner with the switch on: the switch, the keys, the rules and the counts, no name", function()
		local text = D().Report()
		local list = titles(text)
		local at, scanner
		for i, title in ipairs(list) do
			if title == "Signals" then at = i end
			if title == "Threat scanner" then scanner = i end
		end
		notNil(at)
		truthy(at > scanner, "after the Threat scanner")
		eq(list[#list], "Last errors")
		contains(text, "switch: on")
		contains(text, "keys: otherMob on, spread on, drop on")
		contains(text, "drops: raw 0, scaled 0; last drop: none")
		contains(text, "refused: gap 0, stale 0, holder 0, mob 0, settle 0, again 0, holder-rose 0, both-fell 0, state 0, "
			.. "secret 0")
		contains(text, "shown: T8 0, T9 0, D6 0, D7 0")
		truthy(Mock.ns.Config:Set("account.settings.signals.spread", false))
		contains(D().Report(), "keys: otherMob on, spread off, drop on")
	end)

	it("is absent with the switch off", function()
		boot(function(M) M.features = { rolesignals = false } end)
		local text = D().Report()
		falsy(text:find("== Signals ==", 1, true))
		local without = {}
		for _, title in ipairs(SECTIONS) do if title ~= "Signals" then without[#without + 1] = title end end
		deepEq(titles(text), without)
	end)
end)

describe("the Nameplates section (SPEC-10 §12, M14.3)", function()
	it("is there with the switch off: the switch, the consumers, the registry stopped, no name", function()
		local text = D().Report()
		contains(text, "== Nameplates ==\nNameplates: off (switch) · module loaded · consumers none\nregistry: stopped\n")
		contains(text, "stopped by: none")
	end)

	it("counts the plates by kind, colour and class once a consumer runs it, never a name", function()
		boot(function(M)
			M.features = { plates = true }
			M.units.Add("orc", { name = "Orc Grunt", hostile = true, classification = "elite" })
			M.units.Add("boar", { name = "Boar", hostile = true, reaction = 4 })
			M.units.Add("guard", { name = "Guard", isPlayer = false })
			M.units.Add("shy", { name = "Shy", hostile = true })
			M.plates.Answer("shy", "canAttack", "secret")
		end)
		Mock.plates.Show("nameplate4", "shy")   -- first: the secret answer makes the capability `restricted`
		Mock.plates.Show("nameplate1", "orc")
		Mock.plates.Show("nameplate2", "boar")
		Mock.plates.Show("nameplate3", "guard")
		Mock.plates.Show("nameplate5", "player")
		Mock.ns.Plates.Want("plates", true)
		Mock.ns.Plates.Want("preaggro", true)
		local text = D().Report()
		contains(text, "Nameplates: on · module loaded · consumers plates, preaggro")
		contains(text, "units 5 (enemy 2, friendly 1, player 0, personal 1, widgets 0, object 0, unknown 1)")
		contains(text, "colour: hostile 1, neutral 1, tapped 0, unknown 0, secret-tapped 0")
		contains(text, "class: dragon 0, skull 0, star 1, eye 0, crown 0, none 1, unknown 0")
		contains(text, "unknown: secret 1, no-answer 0, missing 0, error 0")
		contains(text, "instance: none · display events: on")
		contains(text, "plates: restricted (kind questions secret)")
		-- the frames of M14.4 (UI/Plates.lua): the two enemies' plates are the addon's
		contains(text, "plates: on · frames 5 (made 5) · shown 2 · scale 100 %")
		contains(text, "game frames hidden 2 (hides 2, given back 0), re-hidden 0, lost 0, no-frame 0, "
			.. "forbidden 0, error 0, waiting 0, retries 0")
		contains(text, "guard: hooked 2, failed 0 · blocked 0 · alpha in combat: yes")
		contains(text, "blocked and forbidden actions since first counted (counting now)")
		for _, name in ipairs({ "Orc Grunt", "Boar", "Guard", "Shy", "Testchar" }) do
			falsy(text:find(name, 1, true), name)
		end
	end)

	it("names the nameplate addon that stops the plates", function()
		boot(function(M)
			M.features = { plates = true }
			M.plates.LoadAddon("Plater")
		end)
		local text = D().Report()
		contains(text, "Nameplates: off (Plater)")
		contains(text, "stopped by: Plater")
		contains(text, "plates: off (Plater)")
		contains(text, "plates: off (Plater) · frames 0 (made 0) · shown 0")
		eq(Mock.Listeners("ADDON_ACTION_BLOCKED"), 0, "nothing counted: the plates are off")
	end)

	it("counts the blocked actions while the plates are on, alone or with the raid frame overlay", function()
		boot(function(M) M.features = { plates = true, heatmap = true } end)
		local A = Mock.ns.Diagnostics.actions
		truthy(A.watching, "the plates watch")
		eq(A.by.plates, true)
		Mock.Fire("ADDON_ACTION_BLOCKED", "AzerothThreatwarden", "UnitFrame:SetAlpha()")
		eq(A.blockedOurs, 1)
		truthy(Mock.ns.Config:Set("account.settings.heatmap.raidFrames", true))
		truthy(A.by.overlay)
		truthy(Mock.ns.Config:Set("account.settings.heatmap.raidFrames", false))
		truthy(A.watching, "the plates still watch")
		Mock.ns.Config.db.account.settings.plates = { enabled = false }
		Mock.ns.PlateFrames.Refresh()
		falsy(A.watching)
		eq(Mock.Listeners("ADDON_ACTION_BLOCKED"), 0)
		contains(D().Report(), "(not counting now): blocked 1 (this addon 1)")
	end)
end)

describe("the Vigilwarden section (SPEC-11 §3.7, M20.3)", function()
	local MODULE = "AzerothThreatwarden_Vigilwarden"
	local function report(setup)
		boot(function(M)
			-- the parts' own switches off: the section as with the module alone
			M.features = { vigilwarden = true, explain = false, cursorthreat = false, alertflash = false, proximity = false,
				restguard = false, clicktarget = false, direction = false, groupdistance = false, poolalert = false }
			if setup then setup(M) end
		end)
		return D().Report()
	end

	it("is not there with the switch off", function()
		boot(function(M) M.features = { vigilwarden = false } end)
		falsy(D().Report():find("== Vigilwarden ==", 1, true))
	end)

	it("says the state of the module, the version of the interface, on or off and that there is no part", function()
		contains(report(), "== Vigilwarden ==\nVigilwarden: on · module loaded · interface 4\nparts: none in this version\n")
		Mock.ns.Config:Set("account.settings.vigil.enabled", false)
		contains(D().Report(), "Vigilwarden: off (setting) · module loaded · interface 4")
	end)

	it("says why when the module is missing or of another version", function()
		contains(report(function(M) M.addons = { [MODULE] = false } end),
			"Vigilwarden: off (module missing) · module missing · interface 4")
		contains(report(function(M) M.OnFilesLoaded(function() Mock.ns.MODULES[MODULE] = 9 end) end),
			"Vigilwarden: off (module version) · module version · interface 4")
	end)

	it("has a line per available part and the lines the parts give", function()
		report()
		local Vigil = Mock.ns.Vigil
		Mock.ns.Features.testpart = true
		Vigil.PARTS[1] = { id = "explain", switch = "testpart", labelKey = "VIGIL_TITLE" }
		Vigil.PARTS[2] = { id = "flash", switch = "testpart", labelKey = "VIGIL_TITLE" }
		Vigil.PARTS[3] = nil
		Mock.moduleNs[MODULE].flash.DebugLines = function() return { "reasons: 0" } end
		contains(D().Report(), "interface 4\npart explain: on\npart flash: off (setting)\nexplain: ")
		contains(D().Report(), "without a reason\ncursor: label hidden, ")
		contains(D().Report(), "reasons: 0\n")
		Mock.ns.Config:Set("account.settings.vigil.enabled", false)
		contains(D().Report(), "part explain: off\npart flash: off (setting)\n")
	end)
end)

describe("the threat on the plates and the tanks (SPEC-10 §15.10, §15.12, M15.2)", function()
	it("says `off (switch)` and no tank line with the switch off", function()
		local text = D().Report()
		contains(text, "plate threat: off (switch)\nstopped by: none")
		falsy(text:find("tanks: ", 1, true), "the scanner's section as in v0.14.0")
	end)

	it("counts the plates by source and state, the reads and the tanks by what decided, never a name", function()
		boot(function(M)
			M.features = { plates = true, platethreat = true, multitarget = false, recording = false }
		end)
		contains(D().Report(), "plate threat: idle (not in combat)")
		local pull = Fight.new{
			player = { class = "MAGE", role = "DAMAGER", ranged = true },
			party = { { key = "tank", role = "TANK" }, { key = "bear", class = "DRUID", tankAura = true } },
			mobs = { { key = "boss", tokens = { "target" } }, { key = "orc", name = "Orc Grunt" } },
		}
		pull:start():threat("boss", "tank", 1000):threat("boss", "player", 500)
		pull:threat("orc", "tank", 1000):threat("orc", "player", 500)
		Mock.plates.Show("nameplate1", "boss")
		Mock.plates.Show("nameplate2", "orc")
		Mock.Advance(2)
		local text = D().Report()
		contains(text, "plate threat: on · plates 2 (monitor 1, tracker 0, own 1, unmatched 0) · reads ")
		contains(text, "/s (budget 20 per tick, round 1 ticks) · stale 0 · secret 0 · states: danger 0, warning 0, "
			.. "safe 2, unknown 0")
		contains(text, "tanks: 2 (role 1, main tank 0, aura 1) · answers secret 0, missing 0")
		for _, name in ipairs({ "Orc Grunt", "Testchar", "Creature-" }) do falsy(text:find(name, 1, true), name) end
	end)

	it("counts the plates with an advice and their rules (one advice per plate, M15.7), never a name or a token", function()
		boot(function(M)
			M.features = { plates = true, platethreat = true, multitarget = false, recording = false, coach = true }
		end)
		local pull = Fight.new{
			player = { class = "MAGE", role = "DAMAGER", ranged = true },
			party = { { key = "tank", role = "TANK" } },
			mobs = { { key = "boss", tokens = { "target" } }, { key = "orc", name = "Orc Grunt" },
				{ key = "imp", name = "Imp" } },
		}
		pull:start()
		for _, mob in ipairs({ "boss", "orc", "imp" }) do pull:threat(mob, "tank", 1000) end
		pull:threat("boss", "player", { raw = 1100, scaled = 85 }):threat("orc", "player", { raw = 1100, scaled = 95 })
			:threat("imp", "player", 300)
		Mock.plates.Show("nameplate1", "boss")
		Mock.plates.Show("nameplate2", "orc")
		Mock.plates.Show("nameplate3", "imp")
		Mock.Advance(2)
		local text = D().Report()
		contains(text, "advice: 2 (D2 1, D4 1)")
		falsy(text:find("nameplate", 1, true) and text:find("advice: nameplate", 1, true), "no token in the advice")
		for _, name in ipairs({ "Orc Grunt", "Imp", "Testchar", "Creature-" }) do falsy(text:find(name, 1, true), name) end
	end)

	it("says the module is missing", function()
		boot(function(M)
			M.features = { plates = true, platethreat = true }
			M.addons = { AzerothThreatwarden_Plateswarden = false }
		end)
		contains(D().Report(), "plate threat: off (module missing)")
	end)
end)

describe("the call icons (SPEC-10 §16.11, M18.4)", function()
	it("has no line with the switch off: the Nameplates section of v0.17.0 (CI-09)", function()
		boot(function(M) M.features = { plates = true, platethreat = true, callicons = false } end)
		falsy(D().Report():find("call icons", 1, true))
	end)

	it("says `off (switch)` without the threat on the plates, and `idle` out of combat", function()
		boot(function(M) M.features = { plates = true, platethreat = false, callicons = true } end)
		contains(D().Report(), "call icons: off (switch)")
		boot(function(M) M.features = { plates = true, platethreat = true, callicons = true } end)
		contains(D().Report(), "plate threat: idle (not in combat)\nplate threat fights: none yet\ncall icons: idle (not in combat)\n")
	end)

	it("counts the loose mobs, the icons and the reasons, never a GUID, a key or a name", function()
		boot(function(M)
			M.features = { plates = true, platethreat = true, callicons = true, multitarget = false, recording = false }
		end)
		local pull = Fight.new{
			player = { class = "MAGE", role = "DAMAGER", ranged = true },
			party = { { key = "tank", role = "TANK" }, { key = "healer", class = "PRIEST", role = "HEALER" } },
			mobs = { { key = "boss", tokens = { "target" } }, { key = "orc", name = "Orc Grunt" },
				{ key = "imp", name = "Imp" } },
		}
		pull:start()
		for _, mob in ipairs({ "boss", "orc", "imp" }) do pull:threat(mob, "tank", 1000):threat(mob, "player", 500) end
		Mock.plates.Show("nameplate1", "boss")
		Mock.plates.Show("nameplate2", "orc")
		Mock.plates.Show("nameplate3", "imp")
		pull:aggro("orc", "player")
		pull:threat("imp", "healer", 3000):aggro("imp", "healer")
		Mock.Advance(2)
		local text = D().Report()
		contains(text, "call icons: on · loose 1 · icons 1 · collisions 0 · moved 0 · none: no identity 0, "
			.. "holder unknown 1, no tank 0, pet 0, full 0, not creature 0, form 0")
		for _, name in ipairs({ "Orc Grunt", "Imp", "Testchar", "Creature-" }) do
			falsy(text:find(name, 1, true), name)
		end
	end)
end)

describe("the Pre-aggro section (SPEC-07 §9.8, M13.3)", function()
	it("is not there with the switch off (PA-09)", function()
		local text = D().Report()
		falsy(text:find("Pre-aggro", 1, true))
	end)

	it("says off for the setting, then counts by outcome, numbers and words only (PA-06)", function()
		boot(function(M)
			M.features = { preaggro = true }
			M.units.Add("orc", { name = "Orc Grunt", hostile = true })
			M.units.Add("boar", { name = "Boar", hostile = true, reaction = 4 })
			M.units.Add("guard", { name = "Guard", isPlayer = false })
			M.units.Add("shy", { name = "Shy", hostile = true })
			M.plates.Answer("shy", "combat", "secret")
			M.instance.Set({ type = "party" })
		end)
		contains(D().Report(), "Pre-aggro: off (setting)")
		Mock.plates.Show("nameplate1", "orc")
		Mock.plates.Show("nameplate2", "boar")
		Mock.plates.Show("nameplate3", "guard")
		Mock.plates.Show("nameplate4", "shy")
		Mock.ns.Config.db.account.settings.mobs.preAggro = true
		Mock.ns.Bus.Emit("CONFIG_CHANGED", Mock.ns.PreAggro.SETTING)
		Mock.Advance(1)
		local text = D().Report()
		contains(text, "Pre-aggro: on · active")
		contains(text, "plates 4 · counted 1 · unknown 1 (secret 1, no-answer 0, missing 0) · reason none")
		contains(text, "excluded: player 0, friendly 1, neutral 1, dead 0, tapped 0, combat 0")
		contains(text, "enemy plates: shown · group no · instance yes · capability available")
		contains(text, "passes 2 (full 1) · reads ")
		contains(text, "preAggro: available")
		Mock.combat.Enter()
		contains(D().Report(), "Pre-aggro: on · stopped (combat)")
		for _, name in ipairs({ "Orc Grunt", "Boar", "Guard", "Shy", "nameplate1" }) do
			falsy(D().Report():find(name, 1, true), name)
		end
	end)
end)

describe("the Range bands section (M21.3, SPEC-11 §2.6, RB-08)", function()
	before_boot(function(M)
		M.features = { rangebands = true, featuretoggles = false }      -- asked with no consumer
		M.units.Add("orc", { hostile = true, distance = 13, name = "Grimtotem" })
		M.ranges.Learn(101, { max = 30 })
		M.ranges.Learn(102, { min = 8, max = 35 })
		M.ranges.Item(8149, 5)
		M.ranges.Item(10645, 20)
		M.ranges.Item(835, 30)
	end)

	it("says the switch, the questions, the band of the target and the answers per source, never a name", function()
		local text = D().Report()
		contains(text, "== Range bands ==\nRange bands: switch on · capability unknown · combat questions allowed")
		contains(text, "target: none")
		eq(#Mock.ranges.log, 0, "no target: nothing is asked")
		Mock.units.SetToken("target", "orc")
		text = D().Report()
		contains(text, "questions: spell 2, item 2, interact 2")
		contains(text, "ranges (yd): 5 item 8149, 8 interact 3, 20 item 10645, 28 interact 4, 30 spell 101 [then 30 item 835], "
			.. "35 spell 102 (from 8)")
		contains(text, "target: beyond 8, within 20 yd · answers used: spell 0, item 2, interact 1")
		contains(text, "item answers: yes 1, no 1, nil 0, secret 0, error 0, missing 0, combat 0, no-data 0")
		contains(text, "interact answers: yes 0, no 1, nil 0")
		contains(text, "bands 1 (unknown 0) · events ")
		contains(text, "Range bands: switch on · capability available", "the band of the target proved it")
		contains(D().Report(), "ranges: available")
		falsy(text:find("Grimtotem", 1, true))
		falsy(text:find("Spell 101", 1, true))
		falsy(text:find(UnitGUID("target"), 1, true))
	end)

	it("says the refused questions in combat and why a band is unknown", function()
		Mock.units.SetToken("target", "orc")
		D().Report()
		Mock.ranges.Answer("spell", "secret")
		Mock.combat.Enter("orc")
		local text = D().Report()
		contains(text, "combat questions refused")
		contains(text, "target: unknown (secret)")
		contains(text, "interact answers: yes 0, no 1, nil 0, secret 0, error 0, missing 0, combat 2, no-data 0")
		deepEq(Mock.ranges.inCombat, {})
	end)
end)

describe("the Proximity section (M21.4, SPEC-11 §6.4)", function()
	before_boot(function(M)
		M.features = { proximity = true, rangebands = true, vigilwarden = true, featuretoggles = false }
		M.units.Add("orc", { hostile = true, distance = 3, name = "Grimtotem" })
		M.units.Add("troll", { hostile = true, distance = 300, name = "Gurubashi" })
		M.units.Add("boar", { hostile = true, reaction = 4, name = "Bristle" })
		M.units.Add("shy", { hostile = true, name = "Shadowhide" })
		M.plates.Answer("shy", "combat", "secret")
		M.ranges.Item(835, 30)
		M.instance.Set({ type = "party" })
	end)

	it("says why nothing is read, then the rows by state, the exclusions and the counts, never a name or a token", function()
		contains(D().Report(), "== Proximity ==\nProximity: stopped (off) · consumers none")
		Mock.ns.Proximity.Want("panel", true)
		for n, key in ipairs({ "orc", "troll", "boar", "shy" }) do Mock.plates.Show("nameplate" .. n, key) end
		contains(D().Report(), "not every plate read yet")
		Mock.Advance(0.4)
		local text = D().Report()
		contains(text, "Proximity: on · reading · consumers panel")
		contains(text, "plates 4 · rows 2 (may 1, careful 0, far 1, unknown 0) · unreadable 1 (secret 1, no-answer 0, missing 0)\n")
		contains(text, "excluded: player 0, friendly 0, neutral 1, dead 0, tapped 0, combat 0")
		contains(text, "level 60 · reward range 8 · radius correction +0 yd · also alone no")
		contains(text, "steps 2 · reads 4 · bands 2 · ")
		contains(text, "player.TrivialRange: available")
		for _, word in ipairs({ "Grimtotem", "Gurubashi", "Bristle", "Shadowhide", "nameplate1" }) do
			falsy(text:find(word, 1, true), word)
		end
		Mock.combat.Enter()
		contains(D().Report(), "Proximity: stopped (combat)")
	end)
end)
