-- Data/Profiles.lua (SPEC-07 §4, §6; SPEC-02 §3.11; ADR 0020): the role profiles and their presets. A new installation
-- gets the presets; an upgrade from schema 6 changes nothing on screen; every answer of the role gives the profile of
-- SPEC-07 §4.3; a switch never happens in combat; a change in a card lands in the active profile and only there; with
-- the `profiles` switch off nothing is registered and the settings work as before.

local ON = { profiles = true }

local function C() return Mock.ns.Config end
local function P() return Mock.ns.Profiles end
local function S(key) return C():Get("account.settings." .. key) end
local function profile(id) return AzerothThreatwardenDB.profiles[id] end
local function char() return AzerothThreatwardenCharDB.profile end

-- A waiting switch applies in the frame after the one in which the fight (or the demo) ends (M23.2, ARC-07).
local function nextFrame() Mock.Advance(0.02, 0.02) end

-- The role the game assigns to the player, and the event that says it changed.
local function role(r)
	Mock.player.role = r
	Mock.Fire("PLAYER_ROLES_ASSIGNED")
end

-- PROFILE_CHANGED as "id<old:why" from now on.
local function switches()
	local seen = {}
	Mock.ns.Bus.On("PROFILE_CHANGED", function(id, old, why)
		seen[#seen + 1] = tostring(id) .. "<" .. tostring(old) .. ":" .. tostring(why)
	end)
	return seen
end

-- The live values of the keys of the profiles, in the shape of a profile.
local function live()
	local out = {}
	for _, group in ipairs(C().PROFILE_GROUPS) do out[group] = {} end
	for _, key in ipairs(C().PROFILE_KEYS) do
		local g, k = key:match("^([^.]+)%.(.+)$")
		out[g][k] = S(key)
	end
	return out
end

-- The settings of a player of v0.7.0 (schema 6), all different from the defaults where they can be.
local function playerSettings()
	return { theme = "warden", language = "itIT",
		monitor = { warning = 70, danger = 85, rate = 4, maxUnits = 20, show = "always", sort = "absolute", pinSelf = true,
			followTargetOfTarget = false },
		alerts = { enabled = true, window = false, visual = true, sound = true, cooldown = 12, others = "always",
			pet = false, onlyTarget = false },
		coach = { enabled = false },
		mobs = { enabled = false, max = 5, nameplates = true },
		recording = { enabled = true, when = "always", rate = 2, maxSessions = 30, maxKB = 4096, notice = true },
	}
end

describe("a new installation (SPEC-02 §3.11)", function()
	before_boot(function(M) M.features = ON end)

	it("has the three presets and, alone, chooses Damage and writes its preset into the settings", function()
		for _, id in ipairs({ "tank", "healer", "damager" }) do deepEq(profile(id), C().PRESETS[id], id) end
		eq(char().active, "damager")
		eq(char().auto, true)
		isNil(char().role, "no role chose it")
		eq(P().Source(), "first")
		deepEq(live(), C().PRESETS.damager)
		eq(S("monitor.pinSelf"), true, "a damage dealer looks for their own row")
		eq(#C().issues, 0)
		eq(#Mock.errors, 0)
	end)

	it("with the role of a tank chooses the tank's preset at the first login", function()
		local seen
		boot(function(M)
			M.player.role = "TANK"
			M.OnFilesLoaded(function() seen = switches() end)
		end)
		eq(char().active, "tank")
		eq(char().role, "TANK")
		eq(P().Source(), "role")
		deepEq(live(), C().PRESETS.tank)
		eq(S("alerts.onlyTarget"), false, "a tank wants the alerts about the other mobs")
		deepEq(seen, { "tank<nil:role" })
	end)

	it("has presets with the owner's thresholds for every role (D12) and only the keys of a profile", function()
		for _, id in ipairs(C().PROFILE_IDS) do
			eq(C().PRESETS[id].monitor.warning, 82)
			eq(C().PRESETS[id].monitor.danger, 91)
			local n = 0
			for _, group in pairs(C().PRESETS[id]) do for _ in pairs(group) do n = n + 1 end end
			eq(n, #C().PROFILE_KEYS, id)
		end
		eq(C().PRESETS.tank.monitor.pinSelf, false)
		eq(C().PRESETS.healer.monitor.pinSelf, true)
		eq(C().PRESETS.healer.alerts.onlyTarget, true)
	end)
end)

describe("an upgrade from schema 6 (DAT-20)", function()
	it("copies today's settings into the three profiles and changes nothing on screen", function()
		local seen
		boot(function(M)
			M.features = ON
			M.player.role = "HEALER"
			M.saved = { AzerothThreatwardenDB = { schema = 6, settings = playerSettings() },
				AzerothThreatwardenCharDB = { schema = 2, ui = { scale = 1.25 } } }
			M.OnFilesLoaded(function()
				seen = {}
				M.ns.Bus.On("CONFIG_CHANGED", function(path)
					if path:find("^account%.settings%.") then seen[#seen + 1] = path end
				end)
			end)
		end)
		eq(AzerothThreatwardenDB.schema, 9)
		eq(AzerothThreatwardenCharDB.schema, 3)
		local mine = playerSettings()
		for _, key in ipairs(C().PROFILE_KEYS) do
			local g, k = key:match("^([^.]+)%.(.+)$")
			if mine[g] and mine[g][k] ~= nil then eq(S(key), mine[g][k], key) end
		end
		deepEq(seen, {}, "the first choice wrote the same values: no setting changed")
		eq(char().active, "healer")
		for _, id in ipairs({ "tank", "healer", "damager" }) do deepEq(profile(id), live(), id) end
		eq(S("theme"), "warden")
		eq(S("monitor.rate"), 4, "a setting outside the profiles stays")
		eq(#C().issues, 0)
	end)

	it("with the switch off fills the profiles too, and writes nothing else", function()
		boot(function(M)
			M.features = { profiles = false }
			M.saved = { AzerothThreatwardenDB = { schema = 6, settings = playerSettings() } }
		end)
		eq(AzerothThreatwardenDB.schema, 9)
		for _, id in ipairs({ "tank", "healer", "damager" }) do deepEq(profile(id), live(), id) end
		deepEq(char(), { auto = true })
		eq(S("monitor.warning"), 70)
	end)

	it("gives a value that breaks its rule the preset of each profile", function()
		local settings = playerSettings()
		settings.monitor.sort = "sideways"
		settings.alerts.cooldown = 99
		settings.monitor.pinSelf = "yes"
		boot(function(M)
			M.features = { profiles = false }
			M.saved = { AzerothThreatwardenDB = { schema = 6, settings = settings } }
		end)
		for _, id in ipairs({ "tank", "healer", "damager" }) do
			eq(profile(id).monitor.sort, "relative", id)
			eq(profile(id).alerts.cooldown, 8, id)
			eq(profile(id).monitor.pinSelf, C().PRESETS[id].monitor.pinSelf, id .. ": the preset, not the default")
			eq(profile(id).alerts.sound, true, id .. ": a good value is copied")
		end
		eq(S("monitor.sort"), "relative", "the setting goes back to its default as before")
	end)

	it("gives a pair of thresholds that breaks the gap the preset pair", function()
		local settings = playerSettings()
		settings.monitor.warning, settings.monitor.danger = 90, 92
		boot(function(M)
			M.features = { profiles = false }
			M.saved = { AzerothThreatwardenDB = { schema = 6, settings = settings } }
		end)
		eq(profile("tank").monitor.warning, 82)
		eq(profile("tank").monitor.danger, 91)
		eq(S("monitor.warning"), 82)
	end)

	it("keeps a character of schema 2, with or without a profile key already there", function()
		boot(function(M)
			M.features = { profiles = false }
			M.saved = { AzerothThreatwardenCharDB = { schema = 2, ui = { locked = true } } }
		end)
		eq(AzerothThreatwardenCharDB.schema, 3)
		deepEq(char(), { auto = true })
		eq(C():Get("char.ui.locked"), true)
		boot(function(M)
			M.features = { profiles = false }
			M.saved = { AzerothThreatwardenCharDB = { schema = 2, profile = { active = "tank", auto = false, extra = 1 } } }
		end)
		deepEq(char(), { active = "tank", auto = false, extra = 1 })
		eq(#C().issues, 0)
	end)

	it("is idempotent: step 7 leaves profiles that are already there, the character step changes nothing", function()
		local data = { schema = 6, settings = playerSettings() }
		truthy(C().Migrate("account", data, 6, 7))
		local once = C().Copy(data)
		C().migrations.account[7](data)
		deepEq(data, once)
		local mine = { schema = 6, settings = {}, profiles = { tank = { monitor = { warning = 60 } } } }
		C().migrations.account[7](mine)
		deepEq(mine.profiles, { tank = { monitor = { warning = 60 } } }, "a table already there stays")
		for _, odd in ipairs({ {}, { settings = "x" }, { settings = { monitor = 3 } } }) do
			truthy(C().Migrate("account", odd, 6, 7))
			deepEq(odd.profiles.damager, C().PRESETS.damager)
		end
		local c = { schema = 2, ui = { locked = true } }
		local before = C().Copy(c)
		truthy(C().Migrate("char", c, 2, 3))
		before.schema = 3
		deepEq(c, before)
	end)

	it("sets a `profiles` that is not a table aside and copies the settings anyway", function()
		boot(function(M)
			M.features = { profiles = false }
			M.saved = { AzerothThreatwardenDB = { schema = 6, settings = playerSettings(), profiles = "broken" } }
		end)
		eq(profile("tank").monitor.warning, 70)
		eq(AzerothThreatwardenDB.corrupt[1].path, "account.profiles")
		eq(AzerothThreatwardenDB.corrupt[1].kind, "string")
	end)

	it("survives a /reload and a new login unchanged", function()
		boot(function(M)
			M.features = ON
			M.saved = { AzerothThreatwardenDB = { schema = 6, settings = playerSettings() } }
		end)
		local before = C().Copy(AzerothThreatwardenDB.profiles)
		Mock.Reload()
		deepEq(AzerothThreatwardenDB.profiles, before)
		Mock.Relog(3600)
		deepEq(AzerothThreatwardenDB.profiles, before)
		eq(C().found.account, 9)
	end)
end)

describe("the choice from the role (SPEC-07 §4.3)", function()
	before_boot(function(M) M.features = ON end)

	it("follows TANK, HEALER and DAMAGER, each once", function()
		local seen = switches()
		local pull = Fight.new{ party = { { key = "tank", role = "TANK" } } }
		pull:at(0):role("player", "TANK"):event("PLAYER_ROLES_ASSIGNED")
		pull:at(1):role("player", "HEALER"):event("PLAYER_ROLES_ASSIGNED")
		pull:at(2):role("player", "DAMAGER"):event("PLAYER_ROLES_ASSIGNED")
		pull:at(3):event("PLAYER_ROLES_ASSIGNED")
		pull:finish()
		deepEq(seen, { "tank<damager:role", "healer<tank:role", "damager<healer:role" })
		eq(char().role, "DAMAGER")
		eq(P().Source(), "role")
	end)

	it("reads the role when the group changes", function()
		Mock.player.role = "TANK"
		Mock.units.Add("mate", { class = "PRIEST", role = "HEALER" })
		Mock.group.Set{ members = { "mate" } }
		eq(char().active, "tank")
	end)

	it("leaves the profile as it is with NONE, and says so", function()
		role("TANK")
		local seen = switches()
		role("NONE")
		eq(char().active, "tank")
		eq(char().role, "TANK", "NONE does not change the last role")
		isNil(P().role)
		eq(P().reason, "none")
		deepEq(seen, {})
	end)

	it("leaves the profile as it is with a role that is secret, missing or an error", function()
		role("HEALER")
		local cases = {
			secret = function() return Mock.Secret("string") end,
			error = function() error("boom") end,
		}
		for reason, fn in pairs(cases) do
			UnitGroupRolesAssigned = fn
			Mock.Fire("PLAYER_ROLES_ASSIGNED")
			eq(char().active, "healer", reason)
			eq(P().reason, reason)
			eq(char().role, "HEALER", reason)
		end
		UnitGroupRolesAssigned = nil
		Mock.Fire("PLAYER_ROLES_ASSIGNED")
		eq(P().reason, "missing")
		eq(char().active, "healer")
		eq(#Mock.errors, 0)
	end)

	it("keeps a choice made by hand until the group assigns a different role, across a /reload", function()
		role("TANK")
		truthy(P().Switch("healer", "manual"))
		eq(char().active, "healer")
		eq(P().Source(), "manual")
		role("TANK")
		eq(char().active, "healer", "the same role does not undo the choice")
		Mock.Reload()
		eq(char().active, "healer", "nor does a /reload")
		eq(Mock.ns.Config:Get("char.profile.active"), "healer")
		role("DAMAGER")
		eq(char().active, "damager", "a different role does")
	end)

	it("a choice by hand is not taken back by the role it overrode", function()
		role("TANK")
		local pull = Fight.new{ mobs = { { key = "boss", tokens = { "target" } } } }
		pull:at(0):start()
		pull:at(1):role("player", "HEALER"):event("PLAYER_ROLES_ASSIGNED")   -- waits: in combat
		pull:at(2):call(function() falsy(P().Switch("damager", "manual")) end)
		pull:at(3):stop()
		pull:finish()
		nextFrame()
		eq(char().active, "damager", "the player's choice wins over the role it replaced")
		eq(char().role, "HEALER")
	end)

	it("with auto off changes only by hand, and turned on follows the role at once", function()
		role("TANK")
		truthy(P().SetAuto(false))
		eq(char().auto, false)
		role("HEALER")
		eq(char().active, "tank")
		truthy(P().Switch("damager"))
		eq(char().active, "damager")
		eq(P().Source(), "manual")
		truthy(P().SetAuto(true))
		eq(char().active, "healer")
		eq(char().role, "HEALER")
	end)
end)

describe("never in combat (PR-04)", function()
	before_boot(function(M) M.features = ON end)

	it("a switch of the role waits for COMBAT_ENDED, then applies once", function()
		local seen = switches()
		local pull = Fight.new{ party = { { key = "tank", role = "TANK" } }, mobs = { { key = "boss", tokens = { "target" } } } }
		pull:at(0):start():threat("boss", "tank", 1000)
		pull:at(1):role("player", "TANK"):event("PLAYER_ROLES_ASSIGNED")
		pull:at(2):call(function()
			eq(char().active, "damager")
			eq(S("monitor.pinSelf"), true, "nothing written in combat")
			eq(P().pending.id, "tank")
			eq(P().pending.reason, "combat")
			deepEq(seen, {})
		end)
		pull:at(5):stop()
		pull:finish()
		nextFrame()
		eq(char().active, "tank")
		eq(S("monitor.pinSelf"), false)
		isNil(P().pending)
		deepEq(seen, { "tank<damager:role" })
	end)

	it("a switch by hand waits too and says why", function()
		local pull = Fight.new{ mobs = { { key = "boss", tokens = { "target" } } } }
		pull:at(0):start()
		pull:at(1):call(function()
			local ok, why = P().Switch("tank", "manual")
			falsy(ok)
			eq(why, "combat")
			eq(char().active, "damager")
		end)
		pull:at(2):stop()
		pull:finish()
		eq(char().active, "damager", "the end of the fight has enough to do (ARC-07)")
		nextFrame()
		eq(char().active, "tank")
	end)

	it("waits on when another fight begins before its turn, and applies once after that one", function()
		local seen = switches()
		Mock.combat.Enter()
		P().Switch("tank")
		Mock.combat.Leave()
		Mock.combat.Enter()
		nextFrame()
		eq(char().active, "damager")
		eq(P().pending.id, "tank")
		Mock.combat.Leave()
		Mock.combat.Enter()
		Mock.combat.Leave()
		Mock.Advance(0.5)
		deepEq(seen, { "tank<damager:manual" })
		isNil(P().pending)
	end)

	it("applies at once on a client without timers", function()
		Mock.combat.Enter()
		P().Switch("tank")
		Mock.ns.Scheduler.Frame = function() return false end
		Mock.combat.Leave()
		eq(char().active, "tank")
	end)

	it("the thresholds a fight starts with stay the thresholds of that fight", function()
		truthy(C():SetProfileValues("tank", { ["monitor.warning"] = 60, ["monitor.danger"] = 70 }))
		local seen = {}
		local pull = Fight.new{ mobs = { { key = "boss", tokens = { "target" } } } }
		pull:at(0):start()
		pull:at(1):call(function() P().Switch("tank") end)
		pull:at(2):call(function() seen[#seen + 1] = S("monitor.warning") end)
		pull:at(3):stop()
		pull:finish()
		nextFrame()
		deepEq(seen, { 82 })
		eq(S("monitor.warning"), 60)
	end)
end)

describe("writing, copy back and the pair of thresholds (SPEC-07 §4.4)", function()
	before_boot(function(M) M.features = ON end)

	it("a change in a card lands in the active profile and only there", function()
		truthy(C():Set("account.settings.alerts.cooldown", 15))
		eq(profile("damager").alerts.cooldown, 15)
		eq(profile("tank").alerts.cooldown, 8)
		eq(profile("healer").alerts.cooldown, 8)
		truthy(C():SetThresholds(70, 85))
		eq(profile("damager").monitor.warning, 70)
		eq(profile("damager").monitor.danger, 85)
		eq(profile("tank").monitor.warning, 82)
		truthy(C():Set("account.settings.theme", "aurora"))
		isNil(profile("damager").theme, "a setting outside the profiles is not copied")
		truthy(C():Set("account.settings.monitor.rate", 3))
		isNil(profile("damager").monitor.rate)
	end)

	it("copies nothing back while a profile is being applied", function()
		truthy(P().Switch("tank"))
		deepEq(profile("damager"), C().PRESETS.damager, "the old profile keeps its own values")
		deepEq(profile("tank"), C().PRESETS.tank)
		deepEq(live(), C().PRESETS.tank)
		truthy(C():Set("account.settings.monitor.pinSelf", true))
		eq(profile("tank").monitor.pinSelf, true)
		eq(profile("damager").monitor.pinSelf, true)
		truthy(P().Switch("damager"))
		eq(S("monitor.pinSelf"), true)
		eq(profile("tank").monitor.pinSelf, true, "kept in the tank's profile")
	end)

	it("writes the thresholds as a pair: no listener ever sees the gap broken", function()
		truthy(C():SetProfileValues("tank", { ["monitor.warning"] = 95, ["monitor.danger"] = 100 }))
		local broken = 0
		Mock.ns.Bus.On("CONFIG_CHANGED", function()
			if S("monitor.danger") < S("monitor.warning") + C().MONITOR.gap then broken = broken + 1 end
		end)
		truthy(P().Switch("tank"))
		eq(S("monitor.warning"), 95)
		eq(S("monitor.danger"), 100)
		truthy(P().Switch("damager"))
		eq(S("monitor.warning"), 82)
		eq(broken, 0)
		falsy(C():SetProfileValues("tank", { ["monitor.warning"] = 99 }), "the profile keeps the gap too")
		falsy(C():SetProfileValues("tank", { ["monitor.sort"] = "sideways" }))
		falsy(C():SetProfileValues("tank", { theme = "aurora" }))
		falsy(C():SetProfileValues("nobody", {}))
	end)

	it("emits PROFILE_CHANGED once per switch, after the CONFIG_CHANGED of the settings", function()
		local order = {}
		Mock.ns.Bus.On("CONFIG_CHANGED", function(path) order[#order + 1] = path end)
		Mock.ns.Bus.On("PROFILE_CHANGED", function(id) order[#order + 1] = "PROFILE_CHANGED " .. id end)
		truthy(P().Switch("tank"))
		eq(order[#order], "PROFILE_CHANGED tank")
		local n = 0
		for _, v in ipairs(order) do if v:find("^PROFILE_CHANGED") then n = n + 1 end end
		eq(n, 1)
		contains(order, "account.settings.monitor.pinSelf")
		contains(order, "account.settings.alerts.onlyTarget")
	end)

	it("puts a wrong value of a profile back to its preset, into Config.issues", function()
		AzerothThreatwardenDB.profiles.tank.monitor.sort = "sideways"
		AzerothThreatwardenDB.profiles.tank.alerts.cooldown = 1
		truthy(P().Switch("tank"))
		eq(S("monitor.sort"), "relative")
		eq(S("alerts.cooldown"), 8)
		eq(profile("tank").monitor.sort, "relative")
		eq(P().counts.preset, 2)
		local text = table.concat(C().issues, "\n")
		contains(text, "account.profiles.tank.monitor.sort: back to the preset (not an allowed value)")
		contains(text, "account.profiles.tank.alerts.cooldown: back to the preset (below 3)")
	end)
end)

describe("copy and reset (SPEC-07 §4.4)", function()
	before_boot(function(M) M.features = ON end)

	it("Copy from makes the active profile a copy of another one and applies it", function()
		truthy(C():SetProfileValues("healer", { ["alerts.cooldown"] = 20, ["alerts.sound"] = true }))
		local seen = switches()
		truthy(P().CopyFrom("healer"))
		deepEq(profile("damager"), profile("healer"))
		eq(S("alerts.cooldown"), 20)
		eq(S("alerts.sound"), true)
		deepEq(seen, { "damager<damager:copy" })
		falsy(P().CopyFrom("damager"), "not from itself")
		falsy(P().CopyFrom("nobody"))
	end)

	it("Reset to preset puts the active profile back and applies it; the others stay", function()
		truthy(C():Set("account.settings.alerts.cooldown", 15))
		truthy(C():SetProfileValues("tank", { ["alerts.cooldown"] = 20 }))
		truthy(P().ResetActive())
		deepEq(profile("damager"), C().PRESETS.damager)
		eq(S("alerts.cooldown"), 8)
		eq(profile("tank").alerts.cooldown, 20)
	end)

	it("Reset settings resets the rest and the active profile only", function()
		truthy(C():Set("account.settings.theme", "aurora"))
		truthy(C():Set("account.settings.monitor.rate", 3))
		truthy(C():Set("account.settings.alerts.cooldown", 15))
		truthy(C():SetProfileValues("tank", { ["alerts.cooldown"] = 20 }))
		truthy(P().ResetSettings())
		eq(S("theme"), "nebula")
		eq(S("monitor.rate"), 5)
		eq(S("alerts.cooldown"), 8)
		eq(S("monitor.pinSelf"), true, "the active profile's preset, not the default of the setting")
		deepEq(profile("damager"), C().PRESETS.damager)
		eq(profile("tank").alerts.cooldown, 20)
	end)

	it("in combat, a copy and a reset are applied after the fight", function()
		truthy(C():SetProfileValues("tank", { ["alerts.cooldown"] = 20 }))
		local pull = Fight.new{ mobs = { { key = "boss", tokens = { "target" } } } }
		pull:at(0):start()
		pull:at(1):call(function()
			falsy(P().CopyFrom("tank"))
			eq(S("alerts.cooldown"), 8)
			eq(profile("damager").alerts.cooldown, 20)
		end)
		pull:at(2):stop()
		pull:finish()
		nextFrame()
		eq(S("alerts.cooldown"), 20)
	end)
end)

describe("read-only data (PR-07)", function()
	it("changes no profile and writes nothing", function()
		local ACCOUNT = { schema = 10, settings = { theme = "aurora" } }
		boot(function(M)
			M.features = ON
			M.player.role = "TANK"
			M.saved = { AzerothThreatwardenDB = ACCOUNT }
		end)
		truthy(C():IsReadOnly("account"))
		isNil(char().active, "the first choice waits for writable data")
		local ok, why = P().Switch("tank")
		falsy(ok)
		eq(why, "read-only")
		eq(select(2, P().SetAuto(false)), "read-only")
		eq(select(2, P().CopyFrom("healer")), "read-only")
		eq(select(2, P().ResetActive()), "read-only")
		Mock.Reload()
		deepEq(AzerothThreatwardenDB, ACCOUNT)
	end)
end)

describe("the demo", function()
	before_boot(function(M) M.features = { profiles = true, monitor = true } end)

	it("never changes the profile from the role; a choice by hand applies", function()
		local ATW = AzerothThreatwarden
		ATW.Demo.Start()
		role("TANK")
		eq(char().active, "damager")
		eq(P().pending.reason, "demo")
		ATW.Demo.Stop()
		nextFrame()
		eq(char().active, "tank")
		ATW.Demo.Start()
		truthy(P().Switch("healer"))
		eq(char().active, "healer")
		ATW.Demo.Stop()
	end)
end)

describe("the switch off (ADR 0014)", function()
	before_boot(function(M) M.features = { profiles = false } end)

	it("registers nothing, chooses nothing and copies nothing; the settings work as before", function()
		eq(Mock.Listeners("PLAYER_ROLES_ASSIGNED"), 0)
		falsy(P().Enabled())
		deepEq(char(), { auto = true })
		eq(S("monitor.pinSelf"), false, "the default of the setting, not a preset")
		role("TANK")
		isNil(char().active)
		truthy(C():Set("account.settings.alerts.cooldown", 15))
		deepEq(profile("damager"), C().PRESETS.damager)
		eq(select(2, P().Switch("tank")), "off")
		truthy(P().ResetSettings())
		eq(S("alerts.cooldown"), 8)
		local names = {}
		for _, section in ipairs(AzerothThreatwarden.debugSections) do names[section.title] = true end
		isNil(names.Profiles, "no section in /atw debug")
	end)

	it("is on in the mock when a test turns it on, with its game event", function()
		boot(function(M) M.features = ON end)
		eq(Mock.Listeners("PLAYER_ROLES_ASSIGNED"), 1)
		truthy(P().Enabled())
	end)
end)

describe("the keys of zero-clutter in the profiles (schema 9, SPEC-03 §7.6, M9.2)", function()
	before_boot(function(M) M.features = ON end)

	it("view.focus and view.strip are profile keys with `auto` in the three presets; the rest of view is not", function()
		truthy(C().PROFILE_PATHS["account.settings.view.focus"])
		truthy(C().PROFILE_PATHS["account.settings.view.strip"])
		isNil(C().PROFILE_PATHS["account.settings.view.minimal"])
		isNil(C().PROFILE_PATHS["account.settings.monitor.show"])
		isNil(C().PROFILE_PATHS["account.settings.monitor.hideDelay"])
		for _, id in ipairs(C().PROFILE_IDS) do
			deepEq(C().PRESETS[id].view, { focus = "auto", strip = "auto" }, id)
			deepEq(profile(id).view, { focus = "auto", strip = "auto" }, id)
		end
	end)

	it("a change in a card lands in the active profile only, and a switch brings each profile's own back", function()
		role("HEALER")
		truthy(C():Set("account.settings.view.focus", "always"))
		eq(profile("healer").view.focus, "always")
		eq(profile("tank").view.focus, "auto")
		role("TANK")
		eq(S("view.focus"), "auto", "the tank's profile stays Smart")
		role("HEALER")
		eq(S("view.focus"), "always", "the healer keeps the pull bar in a raid")
		truthy(C():Set("account.settings.view.minimal", false))
		role("TANK")
		eq(S("view.minimal"), false, "the minimal view is the person's, not the profile's")
	end)

	it("an upgrade from schema 8 adds the keys to every saved profile with its preset, and changes nothing on screen", function()
		local saved = { schema = 8, settings = playerSettings(), profiles = {} }
		for _, id in ipairs({ "tank", "healer", "damager" }) do
			saved.profiles[id] = C().Copy(C().PRESETS[id])
			saved.profiles[id].view = nil
			saved.profiles[id].monitor.warning = 70
			saved.profiles[id].monitor.danger = 85
		end
		local seen
		boot(function(M)
			M.features = ON
			M.player.role = "HEALER"
			M.saved = { AzerothThreatwardenDB = saved, AzerothThreatwardenCharDB = { schema = 3,
				profile = { active = "healer", auto = true, role = "HEALER" } } }
			M.OnFilesLoaded(function()
				seen = {}
				M.ns.Bus.On("CONFIG_CHANGED", function(path)
					if path:find("^account%.settings%.") then seen[#seen + 1] = path end
				end)
			end)
		end)
		eq(AzerothThreatwardenDB.schema, 9)
		for _, id in ipairs({ "tank", "healer", "damager" }) do
			deepEq(profile(id).view, { focus = "auto", strip = "auto" }, id)
			eq(profile(id).monitor.warning, 70, id)
		end
		deepEq(seen, {}, "no setting changed")
		eq(#C().issues, 0)
	end)

	it("a wrong value in a profile goes back to its preset", function()
		local saved = { schema = 9, profiles = { healer = C().Copy(C().PRESETS.healer) } }
		saved.profiles.healer.view.focus = "never"
		boot(function(M)
			M.features = ON
			M.player.role = "HEALER"
			M.saved = { AzerothThreatwardenDB = saved }
		end)
		eq(profile("healer").view.focus, "auto")
		eq(S("view.focus"), "auto")
	end)
end)

describe("the Combat view card writes into the active profile (SPEC-03 §7.6, M9.4)", function()
	before_boot(function(M) M.features = { profiles = true, monitor = true, multitarget = true, zeroclutter = true } end)

	local function open()
		AzerothThreatwarden.Window:OpenPage("settings")
		return AzerothThreatwarden.SettingsWindow.View().settings
	end

	it("Pull bar and Coach strip land in the active profile only, and a switch brings each back", function()
		role("HEALER")
		local f = open()
		eq(f.viewProfile:GetText(), "Pull bar and Coach strip are kept in your role profile.")
		f.viewFocus.buttons.always:Click()
		f.viewStrip.buttons.always:Click()
		eq(profile("healer").view.focus, "always")
		eq(profile("healer").view.strip, "always")
		eq(profile("tank").view.focus, "auto")
		role("TANK")
		eq(f.viewFocus:Active(), "auto")
		eq(f.viewStrip:Active(), "auto")
		role("HEALER")
		eq(f.viewFocus:Active(), "always")
		eq(#Mock.errors, 0)
	end)

	it("the show rule, the delay and the minimal view stay out of the profiles", function()
		role("TANK")
		local f = open()
		f.viewShow:Select("combat")
		f.viewMinimal.control:Click()
		for _, id in ipairs(C().PROFILE_IDS) do
			isNil(profile(id).monitor.show, id)
			isNil(profile(id).monitor.hideDelay, id)
			isNil(profile(id).view.minimal, id)
		end
		role("HEALER")
		eq(f.viewShow:Selected(), "combat")
		falsy(f.viewMinimal.control:IsOn())
	end)

	it("Reset to preset puts the two parts back to Smart", function()
		role("HEALER")
		local f = open()
		f.viewFocus.buttons.always:Click()
		f.profileReset:Click()
		f.profileReset:Click()
		eq(f.viewFocus:Active(), "auto")
		eq(profile("healer").view.focus, "auto")
	end)
end)

describe("the keys of the role signals in the profiles (M12.2, SPEC-04 §8.8, SPEC-02 §3.16)", function()
	before_boot(function(M) M.features = ON end)
	local SIGNALS = { "signals.otherMob", "signals.spread", "signals.drop" }

	it("are profile keys, on in the three presets", function()
		for _, key in ipairs(SIGNALS) do truthy(C().PROFILE_PATHS["account.settings." .. key], key) end
		for _, id in ipairs(C().PROFILE_IDS) do
			deepEq(C().PRESETS[id].signals, { otherMob = true, spread = true, drop = true }, id)
			deepEq(profile(id).signals, { otherMob = true, spread = true, drop = true }, id)
		end
	end)

	it("a change lands in the active profile only, and a switch brings each profile's own back", function()
		role("HEALER")
		truthy(C():Set("account.settings.signals.spread", false))
		eq(profile("healer").signals.spread, false, "copied back into the active profile")
		eq(profile("tank").signals.spread, true)
		role("TANK")
		eq(S("signals.spread"), true)
		role("HEALER")
		eq(S("signals.spread"), false)
	end)

	it("an upgrade from data without them adds them to every saved profile with its preset, and changes nothing on screen",
		function()
		local saved = { schema = 9, settings = playerSettings(), profiles = {} }
		for _, id in ipairs({ "tank", "healer", "damager" }) do
			saved.profiles[id] = C().Copy(C().PRESETS[id])
			saved.profiles[id].signals = nil
			saved.profiles[id].monitor.warning = 72
			saved.profiles[id].monitor.danger = 86
		end
		local seen
		boot(function(M)
			M.features = ON
			M.player.role = "HEALER"
			M.saved = { AzerothThreatwardenDB = saved, AzerothThreatwardenCharDB = { schema = 3,
				profile = { active = "healer", auto = true, role = "HEALER" } } }
			M.OnFilesLoaded(function()
				seen = {}
				M.ns.Bus.On("CONFIG_CHANGED", function(path)
					if path:find("^account%.settings%.") then seen[#seen + 1] = path end
				end)
			end)
		end)
		for _, id in ipairs({ "tank", "healer", "damager" }) do
			deepEq(profile(id).signals, { otherMob = true, spread = true, drop = true }, id)
			eq(profile(id).monitor.warning, 72, id)
		end
		deepEq(seen, {}, "no setting changed")
		eq(#C().issues, 0)
	end)

	it("Reset to preset puts them back on", function()
		role("DAMAGER")
		truthy(C():Set("account.settings.signals.drop", false))
		truthy(P().ResetActive())
		eq(S("signals.drop"), true)
		eq(profile("damager").signals.drop, true)
	end)
end)

describe("the Signals card and the profiles (M12.4, SPEC-04 §8.8)", function()
	before_boot(function(M) M.features = { monitor = true, alerts = true, coach = true, rolesignals = true, profiles = true,
		zeroclutter = false, heatmap = false } end)

	it("shows the active profile's switches, a switch brings each profile's own, and Reset puts the preset back", function()
		local ATW = AzerothThreatwarden
		ATW.Window:OpenPage("settings")
		local f = ATW.SettingsWindow.View().settings
		truthy(f.signalsCard)
		truthy(f.sigSpread.control:IsOn())
		P().Switch("healer", "manual")
		f.sigSpread.control:Click()
		falsy(f.sigSpread.control:IsOn())
		eq(profile("healer").signals.spread, false)
		P().Switch("tank", "manual")
		ATW.SettingsWindow.View():Refresh()
		truthy(f.sigSpread.control:IsOn(), "the tank's own")
		P().Switch("healer", "manual")
		ATW.SettingsWindow.View():Refresh()
		falsy(f.sigSpread.control:IsOn(), "the healer's own")
		f.profileReset:Click()
		f.profileReset:Click()
		truthy(f.sigSpread.control:IsOn(), "the preset has all three on")
		eq(profile("healer").signals.spread, true)
		eq(#Mock.errors, 0)
	end)
end)

describe("the keys of class-aware advice in the profiles (M16.5, SPEC-04 §9.7)", function()
	before_boot(function(M) M.features = ON end)

	it("lands in the active profile only, a switch brings each one's own back, and Reset puts the preset back", function()
		role("HEALER")
		truthy(C():Set("account.settings.advice.drop", false))
		truthy(C():Set("account.settings.advice.enabled", false))
		eq(profile("healer").advice.drop, false)
		eq(profile("tank").advice.drop, true)
		role("TANK")
		eq(S("advice.drop"), true)
		eq(S("advice.enabled"), true)
		role("HEALER")
		eq(S("advice.drop"), false)
		eq(S("advice.enabled"), false)
		truthy(P().ResetActive())
		eq(S("advice.drop"), true)
		eq(profile("healer").advice.enabled, true)
	end)
end)

describe("the call icons stay outside the role profiles (M18.6, SPEC-10 §16.10)", function()
	before_boot(function(M) M.features = ON end)

	it("keep the person's choice through every switch of the role and a reset of the profile", function()
		for _, path in ipairs({ "account.settings.plates.callIcons", "account.settings.plates.callIconsWindow" }) do
			isNil(C().PROFILE_PATHS[path], path)
			role("HEALER")
			truthy(C():Set(path, false))
			role("TANK")
			eq(C():Get(path), false, "a tank and a healer see the same icons")
			truthy(P().ResetActive())
			eq(C():Get(path), false, path)
			for _, id in ipairs(C().PROFILE_IDS) do isNil(profile(id).plates, id) end
		end
		eq(#Mock.errors, 0)
	end)
end)

describe("the keys of tactical advice in the profiles (M17.5, SPEC-04 §10.7)", function()
	before_boot(function(M) M.features = ON end)

	it("lands in the active profile only, a switch brings each one's own back, and Reset puts the preset back", function()
		role("DAMAGER")
		truthy(C():Set("account.settings.tactics.interrupt", false))
		truthy(C():Set("account.settings.tactics.enabled", false))
		eq(profile("damager").tactics.interrupt, false)
		eq(profile("tank").tactics.interrupt, true)
		role("TANK")
		eq(S("tactics.interrupt"), true)
		eq(S("tactics.enabled"), true)
		role("DAMAGER")
		eq(S("tactics.interrupt"), false)
		eq(S("tactics.enabled"), false)
		truthy(P().ResetActive())
		eq(S("tactics.interrupt"), true)
		eq(profile("damager").tactics.enabled, true)
	end)
end)

describe("the keys of the functions in the profiles (M23.2, SPEC-03 §8.3)", function()
	before_boot(function(M) M.features = ON end)

	it("four land in the active profile only, a switch brings each one's own back, and Reset puts the preset back", function()
		role("DAMAGER")
		for _, id in ipairs({ "signals", "coachPet", "coachFlee", "timeToPull" }) do
			truthy(C():Set("account.settings.features." .. id, false))
			eq(profile("damager").features[id], false, id)
			eq(profile("tank").features[id], true, id)
		end
		role("TANK")
		for _, id in ipairs({ "signals", "coachPet", "coachFlee", "timeToPull" }) do eq(S("features." .. id), true, id) end
		truthy(P().CopyFrom("damager"))
		eq(S("features.signals"), false)
		deepEq(profile("tank").features, { signals = false, coachPet = false, coachFlee = false, timeToPull = false })
		truthy(P().ResetActive())
		deepEq(profile("tank").features, C().PRESETS.tank.features)
		eq(S("features.signals"), true)
		role("DAMAGER")
		eq(S("features.coachPet"), false, "the other profile keeps its own")
	end)

	it("the other eight are the same for every role", function()
		role("DAMAGER")
		truthy(C():Set("account.settings.features.replay", false))
		role("TANK")
		eq(S("features.replay"), false)
		truthy(P().ResetActive())
		eq(S("features.replay"), false)
	end)
end)

-- A value of `key` other than `was`, chosen by `n`.
local function another(key, was, n)
	local rule = C().rules["account.settings." .. key]
	if rule.type == "boolean" then return not was end
	if rule.enum then
		local others = {}
		for _, v in ipairs(rule.enum) do if v ~= was then others[#others + 1] = v end end
		return others[n % #others + 1]
	end
	return was == rule.max and rule.max - 1 or was + 1
end

describe("a profile applied in one batch (M23.2, SPEC-03 §8.8)", function()
	local EVERY = { monitor = true, alerts = true, coach = true, recording = true, reports = true, timeline = true, replay = true,
		analytics = true, export = true, multitarget = true, profiles = true, heatmap = true, accessibility = true,
		zeroclutter = true, aggrolost = true, timetopull = true, rolesignals = true, plates = true, preaggro = true,
		platethreat = true, classadvice = true, tactics = true, callicons = true, coachflee = true, coachpet = true,
		vigilwarden = true, explain = true, cursorthreat = true, alertflash = true, rangebands = true, proximity = true,
		restguard = true, clicktarget = true, direction = true, groupdistance = true }
	before_boot(function(M)
		M.features = EVERY
		M.player.class = "ROGUE"
		M.spells.Learn(1769, 8643, 1966, 1856)
	end)

	-- Every key of the tank's profile different from the live one.
	local function opposite()
		local values = {}
		for i, key in ipairs(C().PROFILE_KEYS) do values[key] = another(key, S(key), i) end
		values["monitor.warning"], values["monitor.danger"] = 60, 85
		truthy(C():SetProfileValues("tank", values))
		return values
	end

	it("has every value stored at the first event, says the last one, and comes with PROFILE_CHANGED after it", function()
		local values = opposite()
		local seen, last = 0, nil
		local paths = {}
		Mock.ns.Bus.On("CONFIG_CHANGED", function(path)
			seen = seen + 1
			paths[path] = (paths[path] or 0) + 1
			isNil(last, "no event after the last one")
			if not C().more then last = path end
			for key, value in pairs(values) do eq(S(key), value, path .. ": " .. key) end
			eq(P().Active(), "tank", path)
			truthy(P().applying, path)
		end)
		local changed
		Mock.ns.Bus.On("PROFILE_CHANGED", function(id, old, why)
			changed = id .. "<" .. tostring(old) .. ":" .. why
			falsy(P().applying)
			eq(C().more, false)
			notNil(last)
		end)
		truthy(P().Switch("tank"))
		eq(Mock.ns.Bus.errorCount, 0, Mock.ns.Bus.errors[1] and Mock.ns.Bus.errors[1].message)
		eq(changed, "tank<damager:manual")
		eq(seen, #C().PROFILE_KEYS + 1, "each setting once, and char.profile.active")
		for path, n in pairs(paths) do eq(n, 1, path) end
	end)

	it("draws the Settings page once, with everything new on it", function()
		opposite()
		Mock.ns.Window:Open()
		truthy(Mock.ns.SettingsWindow.Open("settings"))
		local view = Mock.ns.SettingsWindow.View()
		local draws, original = 0, view.Refresh
		view.Refresh = function(...) draws = draws + 1 return original(...) end
		truthy(P().Switch("tank"))
		eq(draws, 1, "a switch of profile")
		eq(view.settings.profile:Active(), "tank")
		eq(view.settings.profileSource:GetText(), Mock.ns.L.PROFILE_FROM_MANUAL)
		eq(view.settings.advEnabled.control:IsOn(), S("advice.enabled"))
		draws = 0
		Mock.player.role = "HEALER"
		Mock.Fire("PLAYER_ROLES_ASSIGNED")
		truthy(draws <= 2, "the role read, then the switch: " .. draws)
		eq(view.settings.profile:Active(), "healer")
		draws = 0
		truthy(P().CopyFrom("tank"))
		eq(draws, 1, "a copy")
		draws = 0
		truthy(P().ResetActive())
		eq(draws, 1, "a reset of the profile")
		draws = 0
		truthy(P().Switch("healer"))
		eq(draws, 1, "the same profile again: where it comes from may be new")
		draws = 0
		truthy(C():Set("account.settings.alerts.sound", not S("alerts.sound")))
		eq(draws, 1, "one setting, as ever")
		view.Refresh = original
	end)

	-- Before M23.2 each value was stored and told on its own. The same profiles applied in both ways must leave the same
	-- addon: what it listens to, its ticks and consumers, what it says about itself and every text on screen.
	it("leaves everything as applying it one setting at a time did, for 30 changes at random", function()
		local function oneByOne(id)
			local values, old = profile(id), P().Active()
			P().applying = true
			truthy(C():SetThresholds(values.monitor.warning, values.monitor.danger))
			for _, key in ipairs(C().PROFILE_KEYS) do
				local g, k = key:match("^([^.]+)%.(.+)$")
				if key ~= "monitor.warning" and key ~= "monitor.danger" then
					truthy(C():Set("account.settings." .. key, values[g][k]), key)
				end
			end
			P().applying = false
			truthy(C():Set("char.profile.active", id))
			P().counts.manual, P().lastWhy = P().counts.manual + 1, "manual"
			Mock.ns.Bus.Emit("PROFILE_CHANGED", id, old, "manual")
		end
		local function snapshot()
			local ns = Mock.ns
			local out = { events = Mock.AllEvents(), ticks = ns.Scheduler.Active(), texts = {}, consumers = {}, live = live(),
				report = {} }
			for name, module in pairs({ scanner = ns.ThreatScanner, mobs = ns.MobTracker, plates = ns.Plates }) do
				for id, on in pairs(module.consumers) do if on then out.consumers[name .. ":" .. id] = true end end
			end
			local function walk(w)
				if w.IsShown and not w:IsShown() then return end
				if w.GetText and w:GetText() then out.texts[#out.texts + 1] = w:GetText() end
				for _, child in ipairs(w._children or {}) do walk(child) end
			end
			walk(UIParent)
			-- without its numbers: how many times something was counted is the one thing that may differ
			for line in (ns.Diagnostics.Report() .. "\n"):gmatch("(.-)\n") do
				out.report[#out.report + 1] = (line:gsub("%d+%.?%d*", "#"))
			end
			return out
		end
		local function run(apply)
			boot()
			math.randomseed(2302)
			local ns = Mock.ns
			local raid = Raid.new{ adds = 3 }
			truthy(C():Set("char.ui.mobs.window", true))
			ns.Window:Open()
			truthy(ns.SettingsWindow.Open("settings"))
			raid:advance(1)
			Mock.combat.Leave()
			local out = {}
			for round = 1, 30 do
				local id = C().PROFILE_IDS[math.random(3)]
				local values = {}
				for _, key in ipairs(C().PROFILE_KEYS) do
					if math.random(3) == 1 and not key:find("^monitor%.[wd]a") then
						values[key] = another(key, S(key), math.random(10))
					end
				end
				truthy(C():SetProfileValues(id, values))
				apply(id)
				Mock.Advance(0.5)
				out[2 * round - 1] = snapshot()
				-- and a fight with it: what the Coach and the alerts keep of their settings shows only there
				Mock.combat.Enter()
				for _ = 1, 8 do raid:advance(0.5) end
				out[2 * round] = snapshot()
				Mock.combat.Leave()
			end
			eq(#Mock.errors, 0, Mock.errors[1] and Mock.errors[1].message)
			eq(ns.Bus.errorCount, 0, ns.Bus.errors[1] and ns.Bus.errors[1].message)
			return out
		end
		local before = run(oneByOne)
		local after = run(function(id) truthy(P().Switch(id)) end)
		truthy(#before[1].texts > 50, "texts compared: " .. #before[1].texts)
		eq(#before, 60)
		for i = 1, 60 do
			local when = ("change %d, %s, "):format(math.ceil(i / 2), i % 2 == 0 and "in a fight" or "at rest")
			for _, part in ipairs({ "live", "events", "ticks", "consumers", "texts", "report" }) do
				deepEq(after[i][part], before[i][part], when .. part)
			end
		end
	end)
end)
