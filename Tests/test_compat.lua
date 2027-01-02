-- Core/Compat.lua and the files of Core/Compat/ (SPEC-01 §2, §8; ARC-02, ARC-10, ARC-11, ARC-12; ADR 0003, DAT-02, DAT-03, DAT-10): the API table
-- and its four states in the mock client, the capabilities, the restrictions, the secret-value checks (a secret of the
-- mock raises on any use, so a test that passes never read one) and the normalized threat read of §8.3 with scripted
-- answers: values, state only, secret, nil, error, missing.

local function C() return Mock.ns.Compat end
local function api(id) return C().api[id] end

-- The ids of SPEC-01 §8.2, in its order: the table of Compat must be exactly this one.
local SPEC_IDS = {
	"client.GetBuildInfo", "client.GetLocale", "client.ProjectID", "client.RealmName", "client.NormalizedRealmName",
	"secret.issecretvalue",
	"secret.issecrettable", "secret.canaccessvalue", "secret.HasSecretRestrictions", "secret.ThreatValues",
	"secret.ThreatState", "secret.Identity", "secret.Comparison", "secret.CanCompare", "threat.Detailed",
	"threat.Situation",
	"threat.PercentageOfLead", "threat.LeadSituation", "threat.StatusColor", "threat.WarningEnabled", "unit.Exists",
	"unit.GUID", "unit.TokenFromGUID", "unit.Name", "unit.NameUnmodified", "unit.FullName",
	"name.LinkForm", "unit.Class", "unit.Classification", "unit.CanAttack",
	"unit.IsDead", "unit.IsUnit", "unit.AffectingCombat", "unit.Role", "group.InGroup", "group.InRaid", "group.Size",
	"group.RaidIndex",
	"instance.InInstance", "instance.Info", "zone.RealZoneText", "restriction.InCombatLockdown", "restriction.IsActive",
	"restriction.Types", "combatlog.Restricted", "damagemeter.Available", "time.GetTime", "time.ServerTime", "time.Date",
	"time.After", "time.NewTicker", "time.NewTimer", "time.ProfileStop", "addon.Metadata", "addon.Memory",
	"addon.Framerate", "addon.ErrorHandler", "ui.Reload", "ui.CreateFrame", "ui.CreateFont", "ui.GameFonts", "ui.CreateColor",
	"ui.ScreenSize",
	"ui.SettingsPanel", "ui.SpecialFrames", "ui.SlashCmdList", "ui.ClassColor", "ui.PlaySound", "ui.CursorPosition",
	"ui.FlashClientIcon",
	"ui.Modifiers", "frames.Raid",
	-- the nameplates (M14.3, SPEC-10 §12)
	"unit.Reaction", "unit.IsPlayer", "unit.PlayerControlled", "unit.IsTapDenied", "unit.WidgetsOnly",
	"unit.IsGameObject", "unit.Level", "unit.IsBossMob", "unit.RaidMarker", "unit.Health", "unit.Cast",
	"plates.ForUnit", "secret.SpellCasting", "plates.Hook", "plates.BarEnums", "plates.EnemyShown", "addon.IsLoaded",
	-- the wider tank detection (M15.2, SPEC-10 §15.10)
	"unit.MainTank", "unit.EffectiveTank",
	-- class-aware advice (M16.3, SPEC-04 §9.1)
	"unit.ClassBase", "spell.Exists", "spell.Known", "spell.NameIcon", "spell.Cooldown", "spell.Usable", "spell.InRange",
	-- tactical advice (M17.3, SPEC-04 §10.1, §10.8)
	"cast.Interruptible", "unit.InRange", "unit.CreatureType", "player.Outdoors", "aura.Read",
	-- the Coach's signs (M20.2, SPEC-04 §11.1)
	"unit.HealthBelow", "secret.HealthMax", "pet.ActionInfo",
	-- the distance bands (M21.3, SPEC-11 §2.6)
	"range.Item", "range.ItemData", "range.Interact", "spell.Book", "unit.Race", "player.TrivialRange",
	-- the proximity panel (M21.5)
	"player.Resting",
	-- the plate mark (M21.6)
	"player.Ghost",
	-- the rest guard and the stealth note (M21.7)
	"player.AFK", "player.Moving", "player.Stealthed", "secure.TargetButton",
	-- the hint behind the camera (M22.3, SPEC-11 §11.3)
	"plates.BehindCamera", "plates.Offscreen", "range.Member", "unit.Connected",
	-- the crowd control announcement (M24.3, SPEC-12 §1.7)
	"event.Unit", "control.Data", "player.Health", "player.DeadOrGhost", "chat.Locked", "chat.Restricted", "chat.Send",
	-- the What's new popup (M25.3, SPEC-13 §6.2)
	"addon.Load", "ui.Cinematic", "ui.Panels",
}

-- What the mock client does not imitate yet (Tests/mock headers): reported missing, never raised.
-- frames.Raid: the game's raid frames exist only when a test makes them (Tests/mock/55_raidframes.lua).
local NOT_MOCKED = { ["ui.ClassColor"] = true, ["frames.Raid"] = true }

describe("the API table (SPEC-01 §8.2, ARC-02)", function()
	it("has every API of the specification, once, in its order", function()
		local ids = {}
		for i, entry in ipairs(C().APIS) do
			ids[i] = entry[1]
			truthy(entry.check == "call" or entry.check == nil or entry.check == "read", entry[1] .. ": exists is not written")
			local several = type(entry[2]) == "table"
			truthy(several and #entry[2] > 1 or not several and entry[2] ~= "", entry[1] .. ": one path is a string (M18.9)")
		end
		deepEq(ids, SPEC_IDS)
	end)

	-- M25.2: since/probe are comments at the end of each entry (no memory); every entry must keep both.
	it("says since when and which probe in a comment at the end of every entry", function()
		local text = readFile("AzerothThreatwarden/Core/Compat/Catalogue.lua")
		notNil(text)
		local body = text:match("\nCompat%.APIS = {\n(.-)\n}\n")
		notNil(body)
		local ids, depth, last = {}, 0, nil
		for line in (body .. "\n"):gmatch("([^\n]*)\n") do
			local code = line:gsub("%s*%-%-.*$", "")
			local id = depth == 0 and line:match('^\t{ "([^"]+)"')
			if id then ids[#ids + 1] = id; last = id end
			local _, opens = code:gsub("{", "")
			local _, closes = code:gsub("}", "")
			depth = depth + opens - closes
			if depth == 0 and code:match("},%s*$") then
				local since, probe = line:match("%-%- since (M%d+), probe ([%w%-, ]+)$")
				notNil(since, "since is missing at the end of " .. tostring(last))
				notNil(probe, "probe is missing at the end of " .. tostring(last))
			end
		end
		eq(#ids, #C().APIS)
		for i, entry in ipairs(C().APIS) do eq(ids[i], entry[1]) end
		eq(C().APIS[1].since, nil, "no table field any more")
	end)

	it("is probed at ADDON_LOADED: available on the mock client, missing where the mock has nothing", function()
		truthy(C().probed)
		for _, id in ipairs(SPEC_IDS) do
			local state, detail = C().ApiState(id)
			eq(state, NOT_MOCKED[id] and "missing" or "available", id .. " " .. tostring(detail))
		end
		eq(#Mock.errors, 0)
	end)

	it("shows only plain values of the calls that are meant for the report", function()
		eq(api("client.GetLocale").value, "enUS")
		eq(api("secret.HasSecretRestrictions").value, "false")
		eq(api("instance.InInstance").value, "false")
		eq(api("restriction.InCombatLockdown").value, "false")
		isNil(api("unit.GUID").value, "the player's GUID is never kept")
		isNil(api("client.GetBuildInfo").value)
		eq(Mock.threat.calls.UnitDetailedThreatSituation, nil, "the threat functions are never called by Probe")
	end)

	it("says which alternative it found", function()
		boot(function(M) M.Remove("C_RestrictedActions.InCombatLockdown") end)
		eq(api("restriction.InCombatLockdown").state, "available")
		eq(api("restriction.InCombatLockdown").path, "InCombatLockdown")
		contains(C().ApiLines(), "restriction.InCombatLockdown: available = false [InCombatLockdown]")
	end)

	it("reports a missing API, and a capability that needs it, without an error (ARC-10)", function()
		boot(function(M)
			M.Remove("UnitDetailedThreatSituation")
			M.Remove("C_Secrets.ShouldUnitThreatValuesBeSecret")
			M.Remove("WOW_PROJECT_CAMELOT")
			M.Remove("UpdateAddOnMemoryUsage")
		end)
		eq(#Mock.errors, 0)
		eq(C().ApiState("threat.Detailed"), "missing")
		eq(C().ApiState("secret.ThreatValues"), "missing")
		eq(C().ApiState("client.ProjectID"), "missing")
		deepEq({ C().ApiState("addon.Memory") }, { "missing", "partly missing" })
		eq(C().Capability("threatValues"), "missing")
		eq(C().Capability("threatState"), "unknown")
		truthy(AzerothThreatwarden.isForever, "the interface number decides without the constants")
	end)

	it("reports a secret answer or a restriction error as restricted, any other error as error", function()
		boot(function(M)
			C_Secrets.HasSecretRestrictions = function() return M.Secret("boolean") end
			IsThreatWarningEnabled = function() error("Interface action blocked: restricted for addons") end
			GetLocale = function()
				-- in pieces: tools/check_docs.py takes a whole path of a user folder for a real one
				error("C:\\" .. "Users\\Someone\\Games\\WoW\\_forever_\\Interface\\AddOns\\AzerothThreatwarden\\Core\\X.lua:3: boom", 0)
			end
			IsInGroup = "not a function"
		end)
		eq(#Mock.errors, 0)
		deepEq({ C().ApiState("secret.HasSecretRestrictions") }, { "restricted", "secret value" })
		eq(C().ApiState("threat.WarningEnabled"), "restricted")
		local state, detail = C().ApiState("client.GetLocale")
		eq(state, "error")
		eq(detail, "AzerothThreatwarden/Core/X.lua:3: boom", "cleaned of the folders")
		deepEq({ C().ApiState("group.InGroup") }, { "error", "not a function" })
		eq(C().ClientLocale(), "enUS", "the language falls back to English")
	end)

	it("answers nil for an id that is not in the table", function()
		isNil(C().ApiState("nothing.Here"))
	end)
end)

describe("resolving and calling", function()
	it("resolves nested paths and never raises", function()
		eq(C().Resolve("C_Secrets.HasSecretRestrictions"), C_Secrets.HasSecretRestrictions)
		isNil(C().Resolve("C_Nothing.Here"))
		isNil(C().Resolve("GetTime.field"))
		isNil(C().Resolve(""))
		isNil(C().Resolve(nil))
		C_Trap = setmetatable({}, { __index = function() error("trap") end })
		isNil(C().Resolve("C_Trap.Anything"))
	end)

	it("returns the state and every value, a secret value as nil", function()
		deepEq({ C().Call("GetBuildInfo") }, { "available", "1.60.1", "70170", "Oct  1 2026", 16001, "1.60.1", "Release" })
		eq((C().Call("Nothing")), "missing")
		C_Test = { Two = function() return Mock.Secret("number"), 5 end, Gap = function() return nil, 7 end }
		deepEq({ C().Call("C_Test.Two") }, { "restricted", nil, 5 })
		local _, a, b = C().Call("C_Test.Gap")
		isNil(a)
		eq(b, 7, "a value after a nil is kept")
	end)
end)

describe("secret values (ARC-11, DAT-03)", function()
	it("are told apart without being read", function()
		local secret = Mock.Secret("number")
		truthy(C().IsSecret(secret))
		truthy(C().IsSecret(Mock.Secret("table")))
		for _, plain in ipairs({ 0, "x", true, false, {} }) do falsy(C().IsSecret(plain), tostring(plain)) end
		falsy(C().IsSecret(nil))
		isNil(C().Readable(secret))
		eq(C().Readable(12), 12)
	end)

	it("are nothing on a client without the checks", function()
		boot(function(M)
			M.Remove("issecretvalue")
			M.Remove("canaccessvalue")
			M.Remove("issecrettable")
		end)
		falsy(C().IsSecret(5))
		eq(#Mock.errors, 0)
		eq(C().ApiState("secret.issecretvalue"), "missing")
	end)

	it("use canaccessvalue and issecrettable when issecretvalue does not tell", function()
		local hidden = {}
		issecretvalue = function() return false end
		canaccessvalue = function(v) return v ~= hidden end
		truthy(C().IsSecret(hidden))
		canaccessvalue = nil
		issecrettable = function(t) return t == hidden end
		truthy(C().IsSecret(hidden))
		falsy(C().IsSecret({}))
	end)
end)

describe("capabilities (SPEC-01 §8.4, ARC-12)", function()
	it("start unknown until a reading proves them; the combat log is missing, as expected", function()
		for _, id in ipairs({ "threatValues", "threatState", "threatLead", "threatEvents", "groupThreat", "otherMobs",
			"mobIdentity", "damageMeter" }) do
			eq(C().Capability(id), "unknown", id)
		end
		eq(C().Capability("roles"), "available", "proven at login: the monitor reads the player's role")
		deepEq({ C().Capability("combatLog") }, { "missing", "CombatLogGetCurrentEventInfo missing" })
	end)

	it("follow what the damage meter says", function()
		boot(function(M) M.world.combat.damageMeter = false end)
		deepEq({ C().Capability("damageMeter") }, { "missing", "Unavailable" })
		boot(function(M) M.Remove("C_DamageMeter.IsDamageMeterAvailable") end)
		eq(C().Capability("damageMeter"), "missing")
	end)

	it("change through SetCapability, which emits CAPABILITY_CHANGED once per change", function()
		local seen = {}
		Mock.ns.Bus.On("CAPABILITY_CHANGED", function(id, state) seen[#seen + 1] = id .. "=" .. state end)
		truthy(C():SetCapability("threatValues", "available"))
		falsy(C():SetCapability("threatValues", "available"))
		truthy(C():SetCapability("threatValues", "restricted", "secret in instance"))
		deepEq(seen, { "threatValues=available", "threatValues=restricted" })
		deepEq({ C().Capability("threatValues") }, { "restricted", "secret in instance" })
	end)

	it("refuse a bad state and drop a secret detail", function()
		falsy(C():SetCapability("threatValues", "maybe"))
		falsy(C():SetCapability(Mock.Secret("string"), "available"))
		truthy(C():SetCapability("threatState", "available", Mock.Secret("string")))
		deepEq({ C().Capability("threatState") }, { "available", nil })
		eq(C().Capability("neverSet"), "unknown")
	end)
end)

describe("client restrictions [probe P11]", function()
	it("are read from the client's enumeration, one capability per type", function()
		local names = {}
		for _, t in ipairs(C().restrictionTypes) do names[#names + 1] = t.name end
		deepEq(names, { "Combat", "Encounter", "ChallengeMode", "PvPMatch", "Map" })
		eq(C().Capability("restricted.Encounter"), "available")
		deepEq(C().ActiveRestrictions(), {})
	end)

	it("start restricted when the client says so at login", function()
		boot(function(M) M.combat.SetRestriction("Encounter", true) end)
		eq(C().Capability("restricted.Encounter"), "restricted")
		deepEq(C().ActiveRestrictions(), { "Encounter" })
	end)

	it("follow ADDON_RESTRICTION_STATE_CHANGED and say so on the Bus", function()
		local seen = {}
		Mock.ns.Bus.On("CAPABILITY_CHANGED", function(id, state) seen[#seen + 1] = id .. "=" .. state end)
		Mock.combat.SetRestriction("Combat", true)
		deepEq(C().ActiveRestrictions(), { "Combat" })
		Mock.combat.SetRestriction("Combat", false)
		deepEq(seen, { "restricted.Combat=restricted", "restricted.Combat=available" })
		contains(C().RestrictionLines(), "active: none")
	end)

	it("take an unknown type by its number, and ignore a payload that is not one", function()
		Enum.AddOnRestrictionType.Future = 9
		Mock.Fire("ADDON_RESTRICTION_STATE_CHANGED", 9, 2)
		eq(C().Capability("restricted.9"), "available")
		falsy(C():OnRestrictionChanged(Mock.Secret("number")))
		falsy(C():OnRestrictionChanged("Combat"))
		eq(#Mock.errors, 0)
	end)

	it("are unknown on a client without the enumeration", function()
		boot(function() Enum.AddOnRestrictionType = nil end)
		eq(#C().restrictionTypes, 0)
		eq(C().ApiState("restriction.Types"), "missing")
		contains(C().RestrictionLines(), "restriction types: unknown (Enum.AddOnRestrictionType missing)")
	end)
end)

describe("client and addon facts", function()
	it("give the build, the language, the version, the memory and the clocks", function()
		local info = C().BuildInfo()
		eq(info.version, "1.60.1")
		eq(info.interface, 16001)
		eq(info.projectID, WOW_PROJECT_CAMELOT)
		truthy(info.isForever)
		eq(C().ClientLocale(), "enUS")
		eq(C().AddonVersion(), "@project-version@")
		eq(C().AddonMemoryKB(), 2048.25)
		eq(C().Framerate(), 60)
		eq(C().Now(), GetTime())
		eq(C().ProfileMs(), debugprofilestop())
		eq(C().InstanceType(), "none")
		deepEq(C().PlayerNames(), { "Testchar", "Testchar", "Testchar", "Testchar", "Testchar", "Testchar" })
		deepEq(C().RealmNames(), { "Test Realm", "TestRealm" })
	end)

	it("answer nil, never an error, when the client cannot say", function()
		boot(function(M)
			M.player.addonMemory = false
			M.Remove("GetTime")
			M.Remove("debugprofilestop")
			M.Remove("C_Timer.NewTicker")
			M.Remove("GetFramerate")
		end)
		isNil(C().AddonMemoryKB())
		eq(C().Now(), 0)
		isNil(C().ProfileMs())
		isNil(C().NewTicker(1, function() end))
		isNil(C().Framerate())
		eq(#Mock.errors, 0)
	end)

	it("add a frame to the ones Esc closes, once", function()
		truthy(C().CloseOnEscape("AzerothThreatwardenTestFrame"))
		truthy(C().CloseOnEscape("AzerothThreatwardenTestFrame"))
		local n = 0
		for _, name in ipairs(UISpecialFrames) do if name == "AzerothThreatwardenTestFrame" then n = n + 1 end end
		eq(n, 1)
		UISpecialFrames = nil
		falsy(C().CloseOnEscape("AzerothThreatwardenTestFrame"))
	end)
end)

describe("the sound of an alert (SPEC-04 §1.4, M3.2)", function()
	it("plays the kit through the game, with PlaySound or else C_Sound.PlaySound", function()
		deepEq({ C().PlaySound(8959) }, { true })
		eq(#Mock.sound.calls, 1)
		eq(Mock.sound.calls[1].kit, 8959)
		boot(function(M) M.Remove("PlaySound") end)
		truthy(C().PlaySound(12))
		eq(Mock.sound.calls[1].kit, 12)
		eq(api("ui.PlaySound").path, "C_Sound.PlaySound")
	end)

	it("answers false and why, never an error", function()
		deepEq({ C().PlaySound(nil) }, { false, "no-kit" })
		deepEq({ C().PlaySound(Mock.Secret("number")) }, { false, "no-kit" })
		Mock.sound.refuse = true
		deepEq({ C().PlaySound(1) }, { false, "refused" })
		Mock.sound.refuse, Mock.sound.fail = false, true
		deepEq({ C().PlaySound(1) }, { false, "error" })
		boot(function(M)
			M.Remove("PlaySound")
			M.Remove("C_Sound.PlaySound")
		end)
		deepEq({ C().PlaySound(1) }, { false, "missing" })
		eq(C().ApiState("ui.PlaySound"), "missing")
		eq(#Mock.errors, 0)
	end)
end)

describe("the taskbar flash (SPEC-11 §5, M20.6)", function()
	it("asks the game to flash until the player comes back", function()
		deepEq({ C().FlashClient() }, { true })
		deepEq({ C().FlashClient(false) }, { true })
		eq(#Mock.flash.calls, 2)
		eq(Mock.flash.calls[1].briefly, false)
		eq(api("ui.FlashClientIcon").state, "available")
	end)

	it("answers false and why, never an error", function()
		Mock.flash.fail = true
		deepEq({ C().FlashClient() }, { false, "error" })
		boot(function(M) M.Remove("FlashClientIcon") end)
		deepEq({ C().FlashClient() }, { false, "missing" })
		eq(C().ApiState("ui.FlashClientIcon"), "missing")
		eq(#Mock.errors, 0)
	end)
end)

-- The threat read (SPEC-01 §8.3) -----------------------------------------------------------------------------------
local function fight(M)
	M.units.Add("boss", { hostile = true, classification = "worldboss" })
	M.units.Add("mage", { class = "MAGE", ranged = true })
	M.units.SetToken("target", "boss")
	M.group.Set({ members = { "mage" } })
	M.threat.Set("boss", "player", 1000)
	M.threat.Set("boss", "mage", 650)
end

local function read(unit, mob, record)
	record = record or C().Threat.NewRecord()
	local mode = C().Threat.Read(unit or "player", mob or "target", record)
	return mode, record
end

local function calls(name) return Mock.threat.calls[name] or 0 end

-- No field of a record holds a secret (it would be saved by a recording, DAT-03).
local function noSecret(record)
	for key, value in pairs(record) do falsy(issecretvalue(value), "field " .. key .. " is a secret") end
end

describe("the threat read (SPEC-01 §8.3)", function()
	before_boot(fight)

	it("reads the values when nothing is secret", function()
		local mode, r = read()
		eq(mode, "values")
		eq(r.isTanking, true)
		eq(r.situation, 3)
		eq(r.scaledPercent, 100)
		eq(r.rawPercent, 100)
		eq(r.rawThreat, 1000)
		eq(r.source, "detected")
		isNil(r.reason)
		eq(r.observedAt, GetTime())
		mode, r = read("party1")
		eq(mode, "values")
		eq(r.isTanking, false)
		eq(r.situation, 0)
		near(r.rawPercent, 65)
		near(r.scaledPercent, 50, 1e-9, "65 % against the 130 % line [P2]")
	end)

	it("says nil, without a number, for a unit that is not on the list", function()
		Mock.units.Add("healer", {})
		Mock.units.SetToken("focus", "healer")
		local mode, r = read("focus")
		eq(mode, "none")
		eq(r.reason, "nil")
		eq(r.source, "unknown")
		isNil(r.situation)
		isNil(r.scaledPercent)
	end)

	it("reads only the state when the values are predicted secret", function()
		Mock.secrets.Set({ values = true })
		local mode, r = read()
		eq(mode, "state")
		eq(r.situation, 3)
		eq(r.reason, "secret")
		isNil(r.scaledPercent)
		isNil(r.rawThreat)
		isNil(r.isTanking)
		eq(calls("UnitDetailedThreatSituation"), 0, "not called")
		noSecret(r)
	end)

	it("calls nothing when the state is predicted secret", function()
		Mock.secrets.Set({ state = true })
		local mode, r = read()
		eq(mode, "none")
		eq(r.reason, "secret")
		eq(calls("UnitDetailedThreatSituation") + calls("UnitThreatSituation"), 0)
		noSecret(r)
	end)

	it("never touches a secret when a prediction lies (values)", function()
		Mock.secrets.Set({ values = true, predictValues = false })
		local mode, r = read()
		eq(mode, "state", "the state of the detailed answer is secret too, so the state function answers")
		eq(r.situation, 3)
		eq(r.reason, "secret")
		eq(calls("UnitDetailedThreatSituation"), 1)
		noSecret(r)
		eq(#Mock.errors, 0)
	end)

	it("never touches a secret when a prediction lies (state)", function()
		Mock.secrets.Set({ state = true, predictState = false, predictValues = false })
		local mode, r = read()
		eq(mode, "none")
		eq(r.reason, "secret")
		noSecret(r)
	end)

	it("keeps a readable status when only the numbers of the detailed answer are secret", function()
		Mock.threat.Answer("UnitDetailedThreatSituation", "*", "*",
			Mock.threat.Returns(true, 3, Mock.Secret("number"), Mock.Secret("number"), Mock.Secret("number")))
		local mode, r = read()
		eq(mode, "state")
		eq(r.situation, 3)
		eq(r.reason, "secret")
		isNil(r.isTanking)
		isNil(r.rawThreat)
		eq(calls("UnitThreatSituation"), 0)
	end)

	it("follows scripted answers: every value secret, nil, nothing, an error", function()
		Mock.threat.Queue("UnitDetailedThreatSituation", Mock.threat.SECRET, Mock.threat.NIL, Mock.threat.NOTHING,
			Mock.threat.ERROR)
		local mode, r = read()
		deepEq({ mode, r.reason, r.situation }, { "state", "secret", 3 })
		mode, r = read()
		deepEq({ mode, r.reason }, { "none", "nil" })
		mode, r = read()
		deepEq({ mode, r.reason }, { "none", "nil" })
		mode, r = read()
		deepEq({ mode, r.reason, r.situation }, { "state", "error", 3 }, "an error falls back to the state")
		eq(#Mock.errors, 0)
	end)

	it("falls back to the state when the detailed function is missing, and to none when both are", function()
		Mock.Remove("UnitDetailedThreatSituation")
		local mode, r = read()
		deepEq({ mode, r.reason, r.situation }, { "state", "missing", 3 })
		Mock.Remove("UnitThreatSituation")
		mode, r = read()
		deepEq({ mode, r.reason }, { "none", "missing" })
	end)

	it("says none when the state function fails too, gives no number or a secret", function()
		Mock.threat.Answer("UnitDetailedThreatSituation", "*", "*", Mock.threat.ERROR)
		Mock.threat.Queue("UnitThreatSituation", Mock.threat.ERROR, Mock.threat.Returns("three"),
			Mock.threat.Returns(Mock.Secret("number")))
		local mode, r = read()
		deepEq({ mode, r.reason }, { "none", "error" })
		mode, r = read()
		deepEq({ mode, r.reason }, { "none", "error" }, "the reason the values are missing")
		mode, r = read()
		deepEq({ mode, r.reason }, { "none", "secret" })
		noSecret(r)
	end)

	it("works without C_Secrets, checking only the values", function()
		Mock.Remove("C_Secrets")
		eq(read(), "values")
		Mock.secrets.Set({ values = true })
		local mode, r = read()
		deepEq({ mode, r.reason, r.situation }, { "state", "secret", 3 })
		noSecret(r)
	end)

	it("ignores a prediction that fails or is itself secret", function()
		C_Secrets.ShouldUnitThreatStateBeSecret = function() error("prediction failed") end
		C_Secrets.ShouldUnitThreatValuesBeSecret = function() return Mock.Secret("boolean") end
		eq(read(), "values")
		eq(#Mock.errors, 0)
	end)

	it("calls nothing for a unit that is not a plain token", function()
		local mode, r = read(Mock.Secret("string"))
		deepEq({ mode, r.reason }, { "none", "no-unit" })
		mode = C().Threat.Read("player", nil, r)
		deepEq({ mode, r.reason }, { "none", "no-unit" })
		mode = C().Threat.Read(42, "target", r)
		deepEq({ mode, r.reason }, { "none", "no-unit" })
		eq(calls("UnitDetailedThreatSituation") + calls("UnitThreatSituation"), 0)
	end)

	it("reuses the record, clearing what the last read left", function()
		local r = C().Threat.NewRecord()
		read("player", "target", r)
		eq(r.rawThreat, 1000)
		Mock.secrets.Set({ values = true })
		local mode, same = read("player", "target", r)
		eq(same, r)
		eq(mode, "state")
		isNil(r.rawThreat)
		isNil(r.scaledPercent)
	end)

	it("counts the reads for /atw debug", function()
		read()
		Mock.secrets.Set({ state = true })
		read()
		local s = C().Threat.stats
		eq(s.values, 1)
		eq(s.none, 1)
		eq(s.secret, 1)
		contains(C().CapabilityLines(),
			"threat reads: 1 values, 0 state, 1 none (secret 1, nil 0, error 0, missing 0)")
	end)

	it("reads without allocating (ARC-06)", function()
		C_Secrets.ShouldUnitThreatStateBeSecret = function() return false end
		C_Secrets.ShouldUnitThreatValuesBeSecret = function() return false end
		UnitDetailedThreatSituation = function() return true, 3, 100, 100, 5000 end
		local r = C().Threat.NewRecord()
		read("player", "target", r)
		collectgarbage("collect")
		collectgarbage("stop")
		local before = collectgarbage("count")
		for _ = 1, 2000 do C().Threat.Read("player", "target", r) end
		local grown = collectgarbage("count") - before
		collectgarbage("restart")
		truthy(grown < 1, "grew by " .. grown .. " KB")
		eq(r.rawThreat, 5000)
	end)
end)

describe("the lead of the holder (M2.2, SPEC-03 §2.2)", function()
	before_boot(fight)

	it("reads the percentage and the situation of the lead, and a Read clears them", function()
		local r = C().Threat.NewRecord()
		C().Threat.ReadLead("player", "target", r)
		near(r.leadPercent, 1000 / 650 * 100, 1e-9)
		eq(r.leadSituation, 0)
		isNil(r.leadReason)
		read("player", "target", r)
		isNil(r.leadPercent)
		isNil(r.leadSituation)
	end)

	it("keeps no secret: values secret leaves the situation, state secret leaves nothing", function()
		local r = C().Threat.NewRecord()
		Mock.secrets.Set{ values = true }
		local before = calls("UnitThreatPercentageOfLead")
		C().Threat.ReadLead("player", "target", r)
		eq(calls("UnitThreatPercentageOfLead"), before, "predicted secret: not asked")
		isNil(r.leadPercent)
		eq(r.leadSituation, 0)
		eq(r.leadReason, "secret")
		Mock.secrets.Set{ values = true, state = true }
		C().Threat.ReadLead("player", "target", r)
		isNil(r.leadSituation)
		eq(r.leadReason, "secret")
		noSecret(r)
	end)

	it("says missing, error or no-unit", function()
		local r = C().Threat.NewRecord()
		Mock.Remove("UnitThreatPercentageOfLead")
		C().Threat.ReadLead("player", "target", r)
		eq(r.leadReason, "missing")
		eq(r.leadSituation, 0)
		Mock.threat.Answer("UnitThreatLeadSituation", "*", "*", Mock.threat.ERROR)
		C().Threat.ReadLead("player", "target", r)
		eq(r.leadReason, "missing")
		isNil(r.leadSituation)
		C().Threat.ReadLead(Mock.Secret("string"), "target", r)
		eq(r.leadReason, "no-unit")
		eq(#Mock.errors, 0)
	end)
end)

describe("units and the group (M2.2)", function()
	before_boot(fight)

	it("answers existence, death, hostility, identity and role without keeping a secret", function()
		local U = C().Unit
		eq(U.Exists("target"), true)
		eq(U.Exists("party3"), false)
		eq(U.IsDead("target"), false)
		eq(U.CanAttack("player", "target"), true)
		eq(U.CanAttack("player", "party1"), false)
		eq(U.IsUnit("party1", "party1"), true)
		eq(U.GUID("target"), Mock.units.Get("boss").guid)
		eq(U.Class("party1"), "MAGE")
		eq(U.Name("party1"), "Mage")
		eq(U.AffectingCombat("player"), false)
		local role, why = U.Role("party1")
		isNil(role)
		eq(why, "none")
		Mock.units.Get("mage").role = "TANK"
		eq(U.Role("party1"), "TANK")
		Mock.secrets.Set{ identity = true, comparison = true }
		local guid, reason = U.GUID("target")
		isNil(guid)
		eq(reason, "secret")
		eq(select(2, U.Name("party1")), "secret")
		eq(select(2, U.IsUnit("party1", "target")), "secret")
		eq(select(2, U.Exists(Mock.Secret("string"))), "no-unit")
		eq(select(2, U.Exists(nil)), "no-unit")
		eq(#Mock.errors, 0)
	end)

	it("knows the party, the raid and the player's raidN", function()
		local G = C().Group
		truthy(G.InGroup())
		falsy(G.InRaid())
		eq(G.Size(), 2)
		isNil(G.RaidIndex())
		Mock.group.Set{ raid = true, members = { "mage" } }
		truthy(G.InRaid())
		eq(G.RaidIndex(), 2)
		Mock.group.Leave()
		eq(G.Size(), 0)
		Mock.Remove("UnitInRaid")
		isNil(G.RaidIndex())
	end)
end)

describe("finding a mob again and comparing tokens (M7.2, SPEC-07 §1.3)", function()
	before_boot(fight)

	it("Unit.TokenFromGUID gives a token naming a readable GUID now, never touching a secret", function()
		local U = C().Unit
		local guid = Mock.units.Get("boss").guid
		eq(U.TokenFromGUID(guid), "target")
		Mock.units.SetToken("nameplate4", "boss")
		Mock.units.Target("player", nil)
		eq(U.TokenFromGUID(guid), "nameplate4")
		local token, why = U.TokenFromGUID("Creature-0-1-0-1-100-FFFFFFFFFF")
		isNil(token)
		eq(why, "nil")
		eq(select(2, U.TokenFromGUID(Mock.Secret("string"))), "no-guid")
		eq(select(2, U.TokenFromGUID(nil)), "no-guid")
		eq(select(2, U.TokenFromGUID("")), "no-guid")
		UnitTokenFromGUID = function() return Mock.Secret("string") end
		eq(select(2, U.TokenFromGUID(guid)), "secret")
		UnitTokenFromGUID = function() error("boom") end
		eq(select(2, U.TokenFromGUID(guid)), "error")
		Mock.Remove("UnitTokenFromGUID")
		eq(select(2, U.TokenFromGUID(guid)), "missing")
		eq(#Mock.errors, 0)
	end)

	it("Unit.CanCompare says whether two tokens may be compared, true only when readable", function()
		local U = C().Unit
		eq(U.CanCompare("target", "party1"), true)
		Mock.secrets.Set{ comparison = true }
		eq(U.CanCompare("target", "party1"), false)
		eq(select(2, U.CanCompare("target", Mock.Secret("string"))), "no-unit")
		eq(select(2, U.CanCompare("target", nil)), "no-unit")
		C_Secrets.CanCompareUnitTokens = function() return Mock.Secret("boolean") end
		eq(select(2, U.CanCompare("target", "party1")), "secret")
		Mock.Remove("C_Secrets.CanCompareUnitTokens")
		eq(select(2, U.CanCompare("target", "party1")), "missing")
		eq(#Mock.errors, 0)
	end)
end)

describe("the wider tank detection (M15.2, SPEC-10 §15.10, SPEC-09 Q83)", function()
	before_boot(function(M)
		M.units.Add("mt", { class = "WARRIOR", mainTank = true, tankAura = true })
		M.units.Add("dps", { class = "ROGUE", mainTank = false, tankAura = false })
		M.group.Set{ raid = true, members = { "mt", "dps" } }
	end)

	it("Unit.MainTank answers the raid's main tank assignment, a readable boolean only", function()
		local U = C().Unit
		eq(U.MainTank("raid1"), true)
		eq(U.MainTank("raid2"), false)
		for _, answer in ipairs({ "secret", "nil", "number", "error" }) do
			Mock.units.Get("mt").mainTank = answer
			local v, why = U.MainTank("raid1")
			isNil(v, answer)
			eq(why, answer == "number" and "nil" or answer, answer)
		end
		eq(select(2, U.MainTank(Mock.Secret("string"))), "no-unit")
		eq(select(2, U.MainTank(nil)), "no-unit")
		Mock.Remove("GetPartyAssignment")
		eq(select(2, U.MainTank("raid1")), "missing")
		eq(#Mock.errors, 0)
	end)

	it("Unit.EffectiveTank answers the game's tank aura, a readable boolean only", function()
		local U = C().Unit
		eq(U.EffectiveTank("raid1"), true)
		eq(U.EffectiveTank("raid2"), false)
		for _, answer in ipairs({ "secret", "nil", "number", "error" }) do
			Mock.units.Get("mt").tankAura = answer
			local v, why = U.EffectiveTank("raid1")
			isNil(v, answer)
			eq(why, answer == "number" and "nil" or answer, answer)
		end
		eq(select(2, U.EffectiveTank(Mock.Secret("string"))), "no-unit")
		Mock.Remove("UnitHasEffectivelyTankAura")
		eq(select(2, U.EffectiveTank("raid1")), "missing")
		eq(#Mock.errors, 0)
	end)
end)

describe("the zone, the instance and the creature number (M4.2, SPEC-02 §4.1)", function()
	it("read the zone's name, nil when empty, missing, failing or secret", function()
		eq(C().ZoneText(), "Test Zone")
		Mock.instance.SetZone(false)
		isNil(C().ZoneText())
		GetRealZoneText = function() return Mock.Secret("string") end
		isNil(C().ZoneText())
		GetRealZoneText = function() error("boom") end
		isNil(C().ZoneText())
		Mock.Remove("GetRealZoneText")
		isNil(C().ZoneText())
		eq(#Mock.errors, 0)
	end)

	it("read the type and the difficulty of the instance, never its name", function()
		eq(C().InstanceInfo(), "none")
		Mock.instance.Set{ type = "raid", difficultyID = 9, name = "A Raid" }
		local kind, difficulty = C().InstanceInfo()
		eq(kind, "raid")
		eq(difficulty, 9)
		GetInstanceInfo = function() return "x", Mock.Secret("string"), Mock.Secret("number") end
		local k2, d2 = C().InstanceInfo()
		isNil(k2)
		isNil(d2)
		Mock.Remove("GetInstanceInfo")
		isNil(C().InstanceInfo())
		eq(#Mock.errors, 0)
	end)

	it("take the creature number from a readable mob GUID only", function()
		local U = C().Unit
		eq(U.NpcID("Creature-0-1-0-1-448-00000ABCDE"), 448)
		eq(U.NpcID("Vehicle-0-1-0-1-28670-0000000001"), 28670)
		eq(select(2, U.NpcID("Player-1-0000A001")), "not-creature")
		eq(select(2, U.NpcID(nil)), "no-guid")
		eq(select(2, U.NpcID(Mock.Secret("string"))), "no-guid")
		isNil(U.NpcID("Creature-0-1"))
	end)

	it("know the game events of the recorder in the Forever dump (SPEC-01 §8.2)", function()
		for _, event in ipairs({ "PLAYER_LOGOUT", "UNIT_DIED", "PLAYER_DEAD", "ENCOUNTER_START", "ENCOUNTER_END",
			"PLAYER_ENTERING_WORLD" }) do
			if Mock.validEvents then truthy(Mock.validEvents[event], event) end
		end
	end)
end)

describe("the pointer (Compat.CursorPosition, SPEC-05 §4.8)", function()
	it("gives the screen pixels of the pointer", function()
		Mock.cursor.x, Mock.cursor.y = 640.5, 12
		deepEq({ C().CursorPosition() }, { 640.5, 12 })
		eq(C().ApiState("ui.CursorPosition"), "available")
	end)

	it("answers nothing when the client has no function, errors, hides or garbles it", function()
		Mock.cursor.x = Mock.Secret("number")
		isNil(C().CursorPosition())
		Mock.cursor.x = "here"
		isNil(C().CursorPosition())
		Mock.cursor.x = 0 / 0
		isNil(C().CursorPosition())
		GetCursorPosition = function() error("restricted") end
		isNil(C().CursorPosition())
		T.boot(function(M) M.Remove("GetCursorPosition") end)
		isNil(C().CursorPosition())
		eq(C().ApiState("ui.CursorPosition"), "missing")
		eq(#Mock.errors, 0)
	end)

	it("allocates nothing", function()
		Mock.cursor.x, Mock.cursor.y = 1, 2
		C().CursorPosition()
		collectgarbage("collect")
		collectgarbage("stop")
		local before = collectgarbage("count")
		for _ = 1, 200 do C().CursorPosition() end
		local grown = (collectgarbage("count") - before) * 1024
		collectgarbage("restart")
		truthy(grown < 512, "bytes: " .. grown)
	end)
end)

describe("the modifier keys (Compat.ModifierDown, SPEC-05 §5.5)", function()
	it("says which modifier is held, and nil when the client cannot say", function()
		for _, name in ipairs({ "shift", "ctrl", "alt" }) do
			eq(C().ModifierDown(name), false, name)
			Mock.modifiers[name] = true
			eq(C().ModifierDown(name), true, name)
			Mock.modifiers[name] = nil
		end
		eq(C().ApiState("ui.Modifiers"), "available")
		isNil(C().ModifierDown("meta"))
		IsShiftKeyDown = nil
		isNil(C().ModifierDown("shift"))
		IsShiftKeyDown = function() return Mock.Secret("boolean") end
		isNil(C().ModifierDown("shift"))
		IsShiftKeyDown = function() error("restricted") end
		isNil(C().ModifierDown("shift"))
		IsShiftKeyDown = function() return 1 end
		isNil(C().ModifierDown("shift"))
		eq(#Mock.errors, 0)
	end)
end)


describe("the game's raid frames (Compat.RaidFrames.Collect, SPEC-07 §3.3, M8.3)", function()
	local RF = function() return C().RaidFrames end

	it("looks for the 85 names of the party, raid and grouped raid frames, in that order", function()
		eq(#RF().NAMES, 85)
		eq(RF().NAMES[1], "CompactPartyFrameMember1")
		eq(RF().NAMES[6], "CompactRaidFrame1")
		eq(RF().NAMES[46], "CompactRaidGroup1Member1")
		eq(RF().NAMES[85], "CompactRaidGroup8Member5")
		eq(RF().KINDS[1], "party") eq(RF().KINDS[6], "raid") eq(RF().KINDS[85], "group")
		eq(RF().MAX, 40)
	end)

	it("reads unit, visibility and rectangle, in UIParent's coordinates, and nothing else", function()
		Mock.raidFrames.Add("CompactPartyFrameMember1", { unit = "player", left = 10, bottom = 20, width = 60,
			height = 30, scale = 0.5 })
		Mock.raidFrames.Add("CompactRaidFrame3", { displayedUnit = "raid3", left = 100, bottom = 200, width = 72,
			height = 36 })
		Mock.raidFrames.Add("CompactRaidGroup2Member1", { unit = "raid7", visible = false })
		local seen = {}
		Mock.ns.Bus.On("CAPABILITY_CHANGED", function(id, state) seen[#seen + 1] = id .. "=" .. state end)
		local out = {}
		local count, state = RF().Collect(out)
		eq(count, 2) eq(state, "available") eq(out.count, 2)
		deepEq({ out[1].unit, out[1].left, out[1].bottom, out[1].width, out[1].height, out[1].kind },
			{ "player", 5, 10, 30, 15, "party" })
		deepEq({ out[2].unit, out[2].left, out[2].bottom, out[2].kind }, { "raid3", 100, 200, "raid" },
			"displayedUnit when there is no unit")
		local s = RF().stats
		eq(s.party, 1) eq(s.raid, 1) eq(s.group, 1) eq(s.visible, 2) eq(s.failed, 0)
		eq(C().Capability("raidFrames"), "available")
		deepEq(seen, { "raidFrames=available" })
		deepEq(Mock.raidFrames.log, {}, "no forbidden touch")
	end)

	it("reuses the places of its output and clears the ones it no longer fills", function()
		Mock.raidFrames.Party({ "player", "party1", "party2" })
		local out = {}
		RF().Collect(out)
		local first = out[1]
		Mock.raidFrames.Get("CompactPartyFrameMember3").visible = false
		eq(RF().Collect(out), 2)
		eq(out[1], first)
		isNil(out[3].unit)
	end)

	it("reads nothing in combat lockdown, or when the client cannot say", function()
		Mock.raidFrames.Party({ "player" })
		Mock.combat.Enter()
		local out = {}
		deepEq({ RF().Collect(out) }, { 0, "combat" })
		isNil(out.count)
		eq(RF().stats.collects, 0)
		eq(C().Capability("raidFrames"), "unknown", "a refused read proves nothing (ARC-12)")
		Mock.combat.Leave()
		local saved1, saved2 = InCombatLockdown, C_RestrictedActions.InCombatLockdown
		InCombatLockdown, C_RestrictedActions.InCombatLockdown = nil, nil
		eq(select(2, RF().Collect(out)), "combat")
		InCombatLockdown, C_RestrictedActions.InCombatLockdown = saved1, saved2
		eq(select(2, RF().Collect(out)), "available")
	end)

	it("is missing without frames, restricted when every read is secret or fails", function()
		local out = {}
		deepEq({ RF().Collect(out) }, { 0, "missing" })
		eq(C().Capability("raidFrames"), "missing")
		Mock.raidFrames.Party({ "player", "party1" })
		Mock.raidFrames.Get("CompactPartyFrameMember1").mode = "secret"
		Mock.raidFrames.Get("CompactPartyFrameMember2").mode = "error"
		deepEq({ RF().Collect(out) }, { 0, "restricted" })
		eq(RF().stats.failed, 2)
		eq(C().Capability("raidFrames"), "restricted")
		Mock.raidFrames.Get("CompactPartyFrameMember2").mode = "ok"
		deepEq({ RF().Collect(out) }, { 1, "available" }, "one readable frame is enough")
		eq(#Mock.errors, 0)
	end)

	it("treats a secret frame, a secret unit or a frame that is not a table as absent", function()
		Mock.raidFrames.Add("CompactPartyFrameMember1", { unit = Mock.Secret("string") })
		CompactPartyFrameMember2 = Mock.Secret("table")
		CompactPartyFrameMember3 = "a string"
		local out = {}
		eq(RF().Collect(out), 0)
		eq(RF().stats.party, 1, "the first one is read: visible, without a unit")
		CompactPartyFrameMember2, CompactPartyFrameMember3 = nil, nil
	end)

	it("is in the API table as frames.Raid, found with rawget", function()
		eq(C().ApiState("frames.Raid"), "missing")
		Mock.raidFrames.Party({ "player" })
		C():Probe()
		eq(C().ApiState("frames.Raid"), "available")
		deepEq(Mock.raidFrames.log, {})
	end)
end)

describe("the questions of the nameplates (M14.3, SPEC-10 §2.1, §12)", function()
	before_boot(function(M)
		M.units.Add("orc", { hostile = true, level = -1, marker = 8, tapDenied = true, bossMob = true })
		M.units.Add("boar", { hostile = true, reaction = 4 })
		M.units.Add("totem", { hostile = true, widgetsOnly = true, gameObject = true })
		M.units.Add("wolf", { hostile = true, playerControlled = true })
		M.units.SetToken("nameplate1", "orc")
		M.units.SetToken("nameplate2", "boar")
		M.units.SetToken("nameplate3", "totem")
		M.units.SetToken("nameplate4", "wolf")
	end)

	local function U() return C().Unit end

	it("answers each question, or nil and why", function()
		deepEq({ U().Reaction("nameplate1", "player") }, { 2, nil })
		deepEq({ U().Reaction("nameplate2", "player") }, { 4, nil })
		deepEq({ U().Reaction("nameplate9", "player") }, { nil, "nil" }, "no unit, no answer")
		deepEq({ U().Reaction("nameplate1") }, { nil, "no-unit" })
		eq(U().IsTapDenied("nameplate1"), true)
		eq(U().IsTapDenied("nameplate2"), false)
		eq(U().WidgetsOnly("nameplate3"), true)
		eq(U().IsGameObject("nameplate3"), true)
		eq(U().IsPlayer("nameplate4"), false)
		eq(U().PlayerControlled("nameplate4"), true)
		eq(U().IsBossMob("nameplate1"), true)
		deepEq({ U().Level("nameplate1") }, { -1, nil }, "-1 is the game's ??")
		deepEq({ U().Level("nameplate2") }, { 60, nil })
		deepEq({ U().IsPlayer(Mock.Secret("string")) }, { nil, "no-unit" })
	end)

	it("turns a secret, an error and a missing function into nil and the reason, never a value", function()
		Mock.plates.Answer("orc", "reaction", "secret")
		Mock.plates.Answer("orc", "level", "secret")
		Mock.plates.Answer("boar", "tapDenied", "secret")
		deepEq({ U().Reaction("nameplate1", "player") }, { nil, "secret" })
		deepEq({ U().Level("nameplate1") }, { nil, "secret" })
		deepEq({ U().IsTapDenied("nameplate2") }, { nil, "secret" })
		UnitIsBossMob = nil
		deepEq({ U().IsBossMob("nameplate1") }, { nil, "missing" })
		eq(#Mock.errors, 0)
	end)
end)

describe("the frames of the game's nameplates (M14.3, SPEC-10 §5.1, §12)", function()
	before_boot(function(M)
		M.units.Add("orc", { hostile = true })
		M.units.Add("guard", { isPlayer = false })
		M.units.Add("ghost", { hostile = true })
	end)

	local function PL() return C().Plates end

	it("finds the plate of a unit and its game unit frame, reading only IsForbidden and a raw field", function()
		local plate = Mock.plates.Show("nameplate1", "orc")
		Mock.plates.ClearLog()
		local frame, why = PL().FrameFor("nameplate1")
		truthy(frame == plate)
		isNil(why)
		local unitFrame = PL().GameUnitFrame(frame)
		truthy(unitFrame == rawget(plate, "UnitFrame"))
		deepEq(Mock.plates.Touches({ IsForbidden = true }), {}, "nothing but IsForbidden")
		truthy(#Mock.plates.log > 0, "IsForbidden was asked")
		deepEq({ PL().FrameFor("nameplate2") }, { nil, "no-frame" })
		deepEq({ PL().FrameFor(Mock.Secret("string")) }, { nil, "no-unit" })
	end)

	it("leaves a forbidden plate alone: GetNamePlateForUnit never asks for one", function()
		Mock.plates.Show("nameplate1", "guard", { forbidden = true })
		Mock.plates.ClearLog()
		deepEq({ PL().FrameFor("nameplate1") }, { nil, "no-frame" })
		deepEq(Mock.plates.log, {})
		local plate = Mock.plates.Show("nameplate2", "orc")
		rawset(plate, "_forbidden", true)              -- a frame that says it is forbidden
		deepEq({ PL().FrameFor("nameplate2") }, { nil, "forbidden" })
		rawset(plate, "_forbidden", false)
		rawset(rawget(plate, "UnitFrame"), "_forbidden", true)
		deepEq({ PL().GameUnitFrame(plate) }, { nil, "forbidden" })
		deepEq(Mock.plates.Touches({ IsForbidden = true }), {})
	end)

	it("says when the game's unit frame is not there yet", function()
		local plate = Mock.plates.Show("nameplate1", "orc", { noUnitFrame = true })
		deepEq({ PL().GameUnitFrame(plate) }, { nil, "no-frame" })
		deepEq({ PL().GameUnitFrame(nil) }, { nil, "no-frame" })
	end)

	it("finds the plate of the target, without comparing units", function()
		local plate = Mock.plates.Show("nameplate1", "orc")
		Mock.plates.Show("nameplate2", "ghost")
		deepEq({ PL().TargetFrame() }, { nil, "no-frame" }, "no target")
		Mock.units.Target("player", "orc")
		truthy(PL().TargetFrame() == plate)
		Mock.units.Target("player", "guard")
		deepEq({ PL().TargetFrame() }, { nil, "no-frame" }, "a target without a plate")
	end)

	it("answers `missing` without the lookup", function()
		C_NamePlate.GetNamePlateForUnit = nil
		deepEq({ PL().FrameFor("nameplate1") }, { nil, "missing" })
		C_NamePlate.GetNamePlateForUnit = function() error("boom") end
		deepEq({ PL().FrameFor("nameplate1") }, { nil, "error" })
	end)
end)

describe("the addons that stop the plates (SPEC-10 §9)", function()
	it("names none when none is loaded", function()
		deepEq({ C().Plates.OthersLoaded() }, { nil, nil })
		deepEq(C().Plates.OTHERS, { "Plater", "TidyPlates_ThreatPlates", "TidyPlates", "Kui_Nameplates", "NeatPlates",
			"ElvUI" })
	end)

	it("names the first of the list that is loaded", function()
		boot(function(M)
			M.plates.LoadAddon("ElvUI")
			M.plates.LoadAddon("Kui_Nameplates")
		end)
		eq(C().Plates.OthersLoaded(), "Kui_Nameplates")
	end)

	it("cannot say without C_AddOns.IsAddOnLoaded", function()
		C_AddOns.IsAddOnLoaded = nil
		deepEq({ C().Plates.OthersLoaded() }, { nil, "missing" })
	end)
end)

describe("the capability `plates` (SPEC-10 §12, SPEC-01 §8.4)", function()
	it("is unknown at the start: nothing proved yet", function()
		deepEq({ C().Capability("plates") }, { "unknown", nil })
		contains(table.concat(C().CapabilityLines(), "\n"), "plates: unknown")
	end)

	it("is missing without the frame lookup", function()
		boot(function(M) M.Remove("C_NamePlate.GetNamePlateForUnit") end)
		deepEq({ C().Capability("plates") }, { "missing", "C_NamePlate.GetNamePlateForUnit missing" })
		eq(C().ApiState("plates.ForUnit"), "missing")
	end)

	it("is off with another nameplate addon, and `off` is a state a module may set", function()
		boot(function(M) M.plates.LoadAddon("TidyPlates_ThreatPlates") end)
		deepEq({ C().Capability("plates") }, { "off", "TidyPlates_ThreatPlates" })
		falsy(C():SetCapability("plates", "sideways"))
	end)
end)

describe("the hand-overs of secret values to the plates' widgets (SPEC-10 §3, ADR 0024)", function()
	before_boot(function(M)
		M.units.Add("orc", { name = "Orc Grunt", hostile = true, health = 40, maxHealth = 80,
			cast = { kind = "cast", name = "Fireball", texture = 135812, notInterruptible = true } })
		M.units.Add("shade", { name = "Shade", hostile = true,
			cast = { kind = "channel", name = "Drain", texture = 136163, notInterruptible = false } })
		M.units.Add("mute", { hostile = true, cast = { kind = "cast" } })
		M.units.SetToken("nameplate1", "orc")
		M.units.SetToken("nameplate2", "shade")
		M.units.SetToken("nameplate3", "mute")
	end)

	local LOCKED, NORMAL = { r = 0.6, g = 0.6, b = 0.6, a = 1 }, { r = 0.4, g = 0.6, b = 1, a = 1 }
	local UNKNOWN = { r = 0.7, g = 0.5, b = 1, a = 1 }
	local function PL() return C().Plates end
	local function bar() return CreateFrame("StatusBar") end
	local function text() return bar():CreateFontString(nil, nil, "GameFontNormal") end
	local function texture() return bar():CreateTexture() end

	it("fills readable parts with the game's answers", function()
		Mock.plates.Strict()
		local b, t = bar(), text()
		deepEq({ PL().FillHealth(b, "nameplate1") }, { true, nil })
		deepEq({ b:GetMinMaxValues() }, { 0, 80 })
		eq(b:GetValue(), 40)
		deepEq({ PL().FillName(t, "nameplate1", "Unknown") }, { true, nil })
		eq(t:GetText(), "Orc Grunt")
		local cast, spell, icon = bar(), text(), texture()
		deepEq({ PL().FillCast(cast, "nameplate1", "cast") }, { true, nil })
		eq(Mock.Look(cast).timer[2], Enum.StatusBarInterpolation.Immediate)
		eq(Mock.Look(cast).timer[3], Enum.StatusBarTimerDirection.ElapsedTime)
		deepEq({ PL().FillCast(cast, "nameplate2", "channel") }, { true, nil })
		eq(Mock.Look(cast).timer[3], Enum.StatusBarTimerDirection.RemainingTime, "a channel empties")
		deepEq({ PL().FillSpell(spell, icon, "nameplate1", "cast") }, { true, nil })
		eq(spell:GetText(), "Fireball")
		eq(icon:GetTexture(), 135812)
		local look = { fill = texture(), square = texture(), lock = texture(), sign = texture() }
		local function shows(colour, locked, note)
			deepEq({ look.fill:GetVertexColor() }, colour, note)
			deepEq({ look.square:GetVertexColor() }, colour, note)
			deepEq({ look.lock:GetAlpha(), look.sign:GetAlpha() }, locked and { 1, 0 } or { 0, 1 }, note)
		end
		deepEq({ PL().FillLock(look, "nameplate1", "cast", LOCKED, NORMAL, UNKNOWN) }, { true, nil })
		shows({ 0.6, 0.6, 0.6, 1 }, true)
		deepEq({ PL().FillLock(look, "nameplate2", "channel", LOCKED, NORMAL, UNKNOWN) }, { false, nil })
		shows({ 0.4, 0.6, 1, 1 }, false)
		deepEq({ PL().FillLock(look, "nameplate3", "cast", LOCKED, NORMAL, UNKNOWN) }, { nil, "nil" },
			"notInterruptible nil: neither a lock nor a promise")
		shows({ 0.7, 0.5, 1, 1 }, false)
		deepEq({ PL().FillLock(look, "nameplate1", "dance", LOCKED, NORMAL, UNKNOWN) }, { nil, "no-kind" })
		deepEq({ PL().FillLock(look, 7, "cast", LOCKED, NORMAL, UNKNOWN) }, { nil, "no-unit" })
		shows({ 0.7, 0.5, 1, 1 }, false)
		local line = texture()
		line:SetAlpha(0)
		falsy(PL().ShowInterruptible(line, "nameplate1", "cast"), "readable: nothing for the game to choose")
		eq(line:GetAlpha(), 1)
		deepEq(Mock.plates.handed, {}, "nothing secret here")
	end)

	it("hands secret values to the widgets unread, and to the hand-over methods only", function()
		Mock.plates.Strict()
		for _, q in ipairs({ "health", "maxHealth", "name", "duration", "castInfo", "lock" }) do
			Mock.plates.Answer("orc", q, "secret")
		end
		Mock.plates.Answer("orc", "tapDenied", "secret")
		local b, t, cast, spell, icon, fill = bar(), text(), bar(), text(), texture(), texture()
		local look = { fill = texture(), square = texture(), lock = texture(), sign = texture() }
		deepEq({ PL().FillHealth(b, "nameplate1") }, { true, nil })
		deepEq({ PL().FillName(t, "nameplate1", "Unknown") }, { true, "secret" })
		local a, b = text(), text()
		deepEq({ PL().FillName(t, "nameplate1", "Unknown", { a, b }) }, { true, "secret" })
		truthy(issecretvalue(a:GetText()) and issecretvalue(b:GetText()), "the copies get the same answer")
		deepEq({ PL().FillCast(cast, "nameplate1", "cast") }, { true, nil })
		deepEq({ PL().FillSpell(spell, icon, "nameplate1", "cast") }, { true, nil })
		Mock.plates.Answer("orc", "castInfo", nil)
		deepEq({ PL().FillLock(look, "nameplate1", "cast", LOCKED, NORMAL, UNKNOWN) }, { nil, "secret" })
		local line = texture()
		truthy(PL().ShowInterruptible(line, "nameplate1", "cast"))
		deepEq({ Mock.Look(line).alphaFromBoolean[2], Mock.Look(line).alphaFromBoolean[3] }, { 0, 1 }, "hidden for a cast that cannot be interrupted")
		deepEq({ PL().FillTapped(fill, "nameplate1", LOCKED, NORMAL) }, { nil, "secret" })
		deepEq(Mock.plates.handed, { SetMinMaxValues = 1, SetValue = 1, SetText = 5, SetTimerDuration = 1,
			SetTexture = 1, SetAlphaFromBoolean = 3, SetVertexColorFromBoolean = 3 })
		eq(#Mock.errors, 0)
	end)

	it("draws the raid marker: the same picture for a readable and a secret index (SPEC-10 §3)", function()
		Mock.plates.Strict()
		local plain, hidden = texture(), texture()
		for index = 1, 8 do
			Mock.units.Get("orc").marker = index
			Mock.plates.Answer("orc", "marker", nil)
			deepEq({ PL().FillMarker(plain, "nameplate1") }, { true, nil })
			local column, row = (index - 1) % 4, index > 4 and 1 or 0
			deepEq(Mock.Look(plain).texCoord, { column / 4, (column + 1) / 4, row / 4, (row + 1) / 4 }, "marker " .. index)
			Mock.plates.Answer("orc", "marker", "secret")
			deepEq({ PL().FillMarker(hidden, "nameplate1") }, { true, "secret" })
			deepEq(Mock.Look(hidden).texCoord, Mock.Look(plain).texCoord, "secret marker " .. index)
		end
		deepEq(Mock.plates.handed, { SetSpriteSheetCell = 8 }, "handed to this method only")
		truthy(issecretvalue((hidden:GetTexCoord())), "its coordinates are secret from now on")
		eq(#Mock.errors, 0)
	end)

	it("draws no raid marker without an answer, and says why", function()
		Mock.plates.Strict()
		local t, real = texture(), GetRaidTargetIndex
		deepEq({ PL().FillMarker(t, "nameplate1") }, { false, "nil" }, "no marker")
		Mock.plates.Answer("orc", "marker", "secret")
		deepEq({ PL().FillMarker(t, "nameplate1") }, { false, "nil" }, "no marker where the markers are secret")
		GetRaidTargetIndex = function() return Mock.Secret("nil") end
		deepEq({ PL().FillMarker(t, "nameplate1") }, { false, "nil" }, "a nil the client marks as secret")
		for _, odd in ipairs({ 0, 9, 2.5, "3" }) do
			GetRaidTargetIndex = function() return odd end
			deepEq({ PL().FillMarker(t, "nameplate1") }, { false, "nil" }, tostring(odd))
		end
		GetRaidTargetIndex = function() return Mock.Secret("number") end
		t.SetSpriteSheetCell = function() error("the client refuses it") end
		deepEq({ PL().FillMarker(t, "nameplate1") }, { false, "refused" })
		GetRaidTargetIndex = function() error("no") end
		deepEq({ PL().FillMarker(t, "nameplate1") }, { false, "error" })
		GetRaidTargetIndex = nil
		deepEq({ PL().FillMarker(t, "nameplate1") }, { false, "missing" })
		GetRaidTargetIndex = real
		deepEq({ PL().FillMarker(nil, "nameplate1") }, { false, "no-widget" })
		deepEq({ PL().FillMarker(t, Mock.Secret("string")) }, { false, "no-unit" })
		isNil(Mock.Look(t).texCoord, "never drawn")
		deepEq(Mock.plates.handed, {})
	end)

	it("the strict widgets refuse a secret given to any other method", function()
		Mock.plates.Strict()
		raises(function() bar():SetAlpha(Mock.Secret("number")) end, "secret value used: given to SetAlpha")
		raises(function() text():SetTextColor(Mock.Secret("number"), 1, 1) end, "secret value used")
	end)

	it("shows the unknown forms when the game does not answer", function()
		Mock.plates.Strict()
		Mock.plates.Answer("orc", "name", "nil")
		Mock.plates.Answer("shade", "name", "error")
		Mock.plates.Answer("shade", "health", "error")
		Mock.plates.Answer("shade", "tapDenied", "error")
		local t = text()
		deepEq({ PL().FillName(t, "nameplate1", "Unknown") }, { false, "nil" })
		eq(t:GetText(), "Unknown")
		local copy = text()
		deepEq({ PL().FillName(t, "nameplate1", "Unknown", { copy }) }, { false, "nil" })
		eq(copy:GetText(), "Unknown", "the copies get the unknown word too")
		t:SetText("x")
		deepEq({ PL().FillName(t, "nameplate2", "Unknown") }, { false, "error" })
		eq(t:GetText(), "Unknown")
		deepEq({ PL().FillHealth(bar(), "nameplate2") }, { false, "error" })
		local fill = texture()
		deepEq({ PL().FillTapped(fill, "nameplate2", LOCKED, NORMAL) }, { nil, "error" })
		deepEq({ fill:GetVertexColor() }, { 0.4, 0.6, 1, 1 }, "the reaction's colour")
		deepEq({ PL().FillTapped(fill, "nameplate3", LOCKED, NORMAL) }, { false, nil })
		deepEq({ PL().FillCast(bar(), "nameplate1", "spell") }, { false, "no-kind" })
		deepEq({ PL().FillHealth(nil, "nameplate1") }, { false, "no-widget" })
		deepEq({ PL().FillHealth(bar(), nil) }, { false, "no-unit" })
		eq(#Mock.errors, 0)
	end)

	it("hands the spell's name to the halo copies and says `nil` when nothing is cast (M14.6)", function()
		Mock.plates.Strict()
		local spell, icon, a, b = text(), texture(), text(), text()
		deepEq({ PL().FillSpell(spell, icon, "nameplate2", "channel", { a, b }) }, { true, nil })
		eq(a:GetText(), "Drain"); eq(b:GetText(), "Drain")
		spell:SetText("old")
		deepEq({ PL().FillSpell(spell, icon, "nameplate1", "channel", { a }) }, { false, "nil" },
			"the orc casts, it does not channel")
		eq(spell:GetText(), "old", "nothing written without a cast")
		Mock.plates.Answer("orc", "castInfo", "secret")
		deepEq({ PL().FillSpell(spell, icon, "nameplate1", "cast", { a }) }, { true, nil })
		truthy(issecretvalue(spell:GetText()) and issecretvalue(a:GetText()), "a secret name is a cast, handed over")
		Mock.plates.Answer("orc", "castInfo", "error")
		deepEq({ PL().FillSpell(spell, icon, "nameplate1", "cast") }, { false, "error" })
		eq(#Mock.errors, 0)
	end)

	it("says whether a unit casts, channels or neither, a secret answer being a cast (M14.6)", function()
		deepEq({ PL().Casting("nameplate1") }, { "cast", nil })
		deepEq({ PL().Casting("nameplate2") }, { "channel", nil })
		deepEq({ PL().Casting("nameplate9") }, { nil, "nil" })
		Mock.plates.Strict()
		Mock.plates.Answer("shade", "channelInfo", "secret")
		deepEq({ PL().Casting("nameplate2") }, { "channel", nil })
		Mock.plates.Answer("orc", "castInfo", "error")
		deepEq({ PL().Casting("nameplate1") }, { nil, "error" })
		deepEq({ PL().Casting(Mock.Secret("string")) }, { nil, "no-unit" })
		deepEq({ PL().Casting(nil) }, { nil, "no-unit" })
		deepEq(Mock.plates.handed, {}, "nothing handed: only whether there is an answer")
		eq(#Mock.errors, 0)
	end)

	it("asks whether the casts answer secret, for /atw debug only (M14.6)", function()
		deepEq({ PL().CastSecret("nameplate1") }, { false, nil })
		Mock.units.Get("orc").castSecret = true
		deepEq({ PL().CastSecret("nameplate1") }, { true, nil })
		deepEq({ PL().CastSecret(nil) }, { nil, "no-unit" })
		C_Secrets.ShouldUnitSpellCastingBeSecret = nil
		deepEq({ PL().CastSecret("nameplate1") }, { nil, "missing" })
	end)

	it("asks the registry's questions about its own tokens with the same answers (Compat.OwnUnit, M14.6)", function()
		local U, O = C().Unit, C().OwnUnit
		Mock.units.SetToken("nameplate4", "shade")
		for _, token in ipairs({ "nameplate1", "nameplate4", "nameplate9" }) do
			for _, q in ipairs({ "Exists", "AffectingCombat", "IsPlayer", "PlayerControlled", "IsTapDenied", "WidgetsOnly",
				"IsGameObject", "IsBossMob", "Classification" }) do
				deepEq({ O[q](token) }, { U[q](token) }, q .. " " .. token)
			end
			deepEq({ O.IsUnit(token, "player") }, { U.IsUnit(token, "player") })
			deepEq({ O.CanAttack("player", token) }, { U.CanAttack("player", token) })
			deepEq({ O.Reaction(token, "player") }, { U.Reaction(token, "player") })
		end
		Mock.plates.Answer("orc", "reaction", "secret")
		deepEq({ O.Reaction("nameplate1", "player") }, { nil, "secret" }, "a secret answer is still nil and why")
		Mock.plates.Answer("orc", "classification", "error")
		deepEq({ O.Classification("nameplate1") }, { nil, "error" })
		eq(#Mock.errors, 0)
	end)

	it("answers `missing` without the cast functions (M14.6)", function()
		UnitCastingInfo, UnitChannelInfo = nil, nil
		deepEq({ PL().Casting("nameplate1") }, { nil, "missing" })
		deepEq({ PL().FillSpell(text(), texture(), "nameplate1", "cast") }, { false, "missing" })
	end)

	it("answers `missing` without the functions or the enumerations", function()
		UnitHealth = nil
		deepEq({ PL().FillHealth(bar(), "nameplate1") }, { false, "missing" })
		Enum.StatusBarTimerDirection = nil
		deepEq({ PL().FillCast(bar(), "nameplate1", "cast") }, { false, "missing" })
		UnitName = nil
		local t = text()
		deepEq({ PL().FillName(t, "nameplate1", "Unknown") }, { false, "missing" })
		eq(t:GetText(), "Unknown")
	end)
end)

describe("the questions of the pre-aggro count (M13.3, SPEC-07 §9.4, §9.8)", function()
	before_boot(function(M)
		M.units.Add("orc", { name = "Orc Grunt", hostile = true })
		M.units.Add("guard", { name = "Guard", isPlayer = false })
		M.units.SetToken("nameplate1", "orc")
		M.units.SetToken("nameplate2", "guard")
	end)

	it("answers the four questions of the plates through Compat.Unit, a secret being nil and why", function()
		local U = C().Unit
		deepEq({ U.Reaction("nameplate1", "player") }, { 2, nil })
		deepEq({ U.Reaction("nameplate2", "player") }, { 5, nil })
		deepEq({ U.IsPlayer("nameplate1") }, { false, nil })
		deepEq({ U.PlayerControlled("nameplate1") }, { false, nil })
		deepEq({ U.IsTapDenied("nameplate1") }, { false, nil })
		Mock.plates.Answer("orc", "tapDenied", "secret")
		deepEq({ U.IsTapDenied("nameplate1") }, { nil, "secret" })
		deepEq({ U.Reaction(Mock.Secret("string"), "player") }, { nil, "no-unit" })
	end)

	it("asks the seven questions strictly: a nil answer is no answer, never false (Compat.CountUnit)", function()
		local Q = C().CountUnit
		deepEq({ Q.Exists("nameplate1") }, { true, nil })
		deepEq({ Q.Exists("nameplate9") }, { false, nil })
		deepEq({ Q.IsPlayer("nameplate1") }, { false, nil })
		deepEq({ Q.PlayerControlled("nameplate1") }, { false, nil })
		deepEq({ Q.CanAttack("player", "nameplate1") }, { true, nil })
		deepEq({ Q.CanAttack("player", "nameplate2") }, { false, nil })
		deepEq({ Q.Reaction("nameplate1", "player") }, { 2, nil })
		deepEq({ Q.IsDead("nameplate1") }, { false, nil })
		deepEq({ Q.IsTapDenied("nameplate1") }, { false, nil })
		deepEq({ Q.AffectingCombat("nameplate1") }, { false, nil })
		Mock.units.Get("orc").dead = true
		deepEq({ Q.IsDead("nameplate1") }, { true, nil })
		for _, row in ipairs({ { "dead", "IsDead" }, { "combat", "AffectingCombat" }, { "exists", "Exists" } }) do
			Mock.plates.Answer("orc", row[1], "nil")
			deepEq({ Q[row[2]]("nameplate1") }, { nil, "nil" }, row[2] .. " nil")
			deepEq({ C().Unit[row[2]]("nameplate1") }, { false, nil }, "Compat.Unit takes nil for false")
			Mock.plates.Answer("orc", row[1], "secret")
			deepEq({ Q[row[2]]("nameplate1") }, { nil, "secret" }, row[2] .. " secret")
			Mock.plates.Answer("orc", row[1], "error")
			deepEq({ Q[row[2]]("nameplate1") }, { nil, "error" }, row[2] .. " error")
		end
		UnitIsTapDenied = nil
		deepEq({ Q.IsTapDenied("nameplate1") }, { nil, "missing" })
		eq(#Mock.errors, 0)
	end)

	it("reads whether the enemy nameplates are shown, never writes it (Q58)", function()
		deepEq({ C().EnemyPlatesShown() }, { true })
		Mock.world.plates.enemyShown = false
		deepEq({ C().EnemyPlatesShown() }, { false })
		Mock.world.plates.enemyShown = "secret"
		deepEq({ C().EnemyPlatesShown() }, { nil, "secret" })
		Mock.world.plates.enemyShown = "error"
		deepEq({ C().EnemyPlatesShown() }, { nil, "error" })
		Mock.world.plates.enemyShown = nil
		deepEq({ C().EnemyPlatesShown() }, { nil, "nil" })
		Mock.world.plates.enemyShown = true
		GetCVarBool = nil
		deepEq({ C().EnemyPlatesShown() }, { nil, "missing" })
	end)
end)

describe("behind the camera (M22.3, SPEC-11 §11.3)", function()
	local function behind(unit) return { C().Plates.BehindCamera(unit) } end

	it("answers true or false for a plate, or nil and why, and never raises", function()
		Mock.units.Add("orc", { hostile = true })
		Mock.plates.Show("nameplate1", "orc")
		deepEq(behind("nameplate1"), { false })
		Mock.units.Get("orc").behind = true
		deepEq(behind("nameplate1"), { true })
		for mode, why in pairs({ secret = "secret", ["nil"] = "nil", error = "error" }) do
			Mock.plates.Answer("orc", "behind", mode)
			deepEq(behind("nameplate1"), { nil, why }, mode)
		end
		deepEq(behind(nil), { nil, "no-unit" })
		deepEq(behind(Mock.Secret("string")), { nil, "no-unit" })
		C_NamePlateManager.IsNamePlateUnitBehindCamera = function() return 1 end
		deepEq(behind("nameplate1"), { nil, "nil" })
		C_NamePlateManager = nil
		deepEq(behind("nameplate1"), { nil, "missing" })
		eq(#Mock.errors, 0)
	end)

	it("reads the game's option for plates outside the screen: unreadable is unknown, never off", function()
		local function option() return { C().Plates.Offscreen() } end
		deepEq(option(), { true })
		Mock.world.plates.offscreen = false
		deepEq(option(), { false })
		for mode, why in pairs({ secret = "secret", error = "error", none = "nil" }) do
			Mock.world.plates.offscreen = mode
			deepEq(option(), { nil, why }, mode)
		end
		GetCVarBool = nil
		deepEq(option(), { nil, "missing" })
		eq(#Mock.errors, 0)
	end)
end)

describe("the distance of group members (M22.4, SPEC-11 §12.3)", function()
	it("says a member is connected only with a readable yes or no", function()
		local function connected() return { C().Unit.Connected("party1") } end
		Mock.units.Add("friend", {})
		Mock.group.Set({ members = { "friend" } })
		deepEq(connected(), { true })
		Mock.units.Get("friend").connected = false
		deepEq(connected(), { false })
		for mode, why in pairs({ secret = "secret", error = "error", ["nil"] = "nil" }) do
			Mock.units.Get("friend").connected = mode
			deepEq(connected(), { nil, why }, mode)
		end
		deepEq({ C().Unit.Connected(Mock.Secret("string")) }, { nil, "no-unit" })
		UnitIsConnected = nil
		deepEq(connected(), { nil, "missing" })
		eq(#Mock.errors, 0)
	end)

	it("turns two positions into the two steps around their distance, or a reason", function()
		local Range = C().Range
		local steps = { 10, 20 }
		Mock.units.Add("friend", { position = { 15, 0, 1 } })
		Mock.units.Get("player").position = { 0, 0, 1 }
		Mock.group.Set({ members = { "friend" } })
		deepEq({ Range.Member("party1", steps) }, { 10, 20 })
		Mock.units.Get("friend").position = { 10, 0, 1 }
		deepEq({ Range.Member("party1", steps) }, { 0, 10 })
		Mock.units.Get("friend").position = { 0 / 0, 0, 1 }
		deepEq({ Range.Member("party1", steps) }, { nil, nil, "nil" })
		Mock.units.Get("friend").position = { 0, 0 }
		Mock.units.Get("player").position = nil
		deepEq({ Range.Member("party1", steps) }, { nil, nil, "nil" })
		eq(#Mock.errors, 0)
	end)
end)

describe("the capability `preAggro` (SPEC-07 §9.8, SPEC-01 §8.4)", function()
	it("is unknown at the start: nothing proved yet", function()
		deepEq({ C().Capability("preAggro") }, { "unknown", nil })
		contains(table.concat(C().CapabilityLines(), "\n"), "preAggro: unknown")
	end)

	for _, row in ipairs({ { "UnitCanAttack", "unit.CanAttack" }, { "UnitReaction", "unit.Reaction" },
		{ "UnitAffectingCombat", "unit.AffectingCombat" } }) do
		it("is missing without " .. row[1] .. " (question 3, 4 or 7)", function()
			boot(function(M) M.Remove(row[1]) end)
			deepEq({ C().Capability("preAggro") }, { "missing", row[2] .. " missing" })
		end)
	end

	it("is not missing without UnitIsDead: that plate is unknown, the count says why", function()
		boot(function(M) M.Remove("UnitIsDead") end)
		deepEq({ C().Capability("preAggro") }, { "unknown", nil })
	end)
end)

describe("the character's spells (M16.3, SPEC-04 §9.1 F1-F8, SPEC-01 §8.2)", function()
	local function SP() return C().Spell end

	it("Unit.ClassBase answers the classFilename, a readable string only", function()
		Mock.player.class = "ROGUE"
		deepEq({ C().Unit.ClassBase("player") }, { "ROGUE", nil })
		for _, mode in ipairs({ "secret", "nil", "error" }) do
			Mock.spells.Answer("class", mode)
			local v, why = C().Unit.ClassBase("player")
			isNil(v, mode)
			eq(why, mode, mode)
		end
		eq(select(2, C().Unit.ClassBase(Mock.Secret("string"))), "no-unit")
		Mock.Remove("UnitClassBase")
		eq(select(2, C().Unit.ClassBase("player")), "missing")
		eq(#Mock.errors, 0)
	end)

	it("Spell.Known says true only for a readable true; anything else is nil and why", function()
		Mock.spells.Learn(25302)
		deepEq({ SP().Known(25302) }, { true, nil })
		deepEq({ SP().Known(11303) }, { false, nil })
		for _, mode in ipairs({ "secret", "nil", "error", "number" }) do
			Mock.spells.Answer("known", mode)
			local v, why = SP().Known(25302)
			isNil(v, mode)
			eq(why, mode == "number" and "nil" or mode, mode)
		end
		Mock.spells.Answer("known", nil)
		for _, bad in ipairs({ Mock.Secret("number"), "25302", 0, -1, 1.5 }) do
			deepEq({ SP().Known(bad) }, { nil, "no-spell" })
		end
		eq((Mock.spells.calls.IsSpellKnown or 0), 6, "a bad identifier is never handed to the client")
		eq(#Mock.errors, 0)
	end)

	it("Spell.Known tries C_SpellBook.IsSpellKnown, then IsPlayerSpell, then says missing", function()
		Mock.spells.Learn(1857)
		eq(SP().Known(1857), true)
		eq(Mock.spells.calls.IsPlayerSpell, nil)
		Mock.Remove("C_SpellBook.IsSpellKnown")
		eq(SP().Known(1857), true)
		eq(Mock.spells.calls.IsPlayerSpell, 1)
		Mock.Remove("IsPlayerSpell")
		deepEq({ SP().Known(1857) }, { nil, "missing" })
		deepEq(SP().KNOWN, { "C_SpellBook.IsSpellKnown", "IsPlayerSpell" })
	end)

	it("Spell.Exists, Name and Icon answer readable values only", function()
		eq(SP().Exists(355), true)
		eq(SP().Name(355), "Spell 355")
		eq(SP().Icon(355), 130355)
		Mock.spells.Missing(355, true)
		eq(SP().Exists(355), false)
		deepEq({ SP().Name(355) }, { nil, "nil" })
		deepEq({ SP().Icon(355) }, { nil, "nil" })
		Mock.spells.Missing(355, false)
		for _, mode in ipairs({ "secret", "error" }) do
			Mock.spells.Answer("name", mode)
			Mock.spells.Answer("icon", mode)
			Mock.spells.Answer("exists", mode)
			deepEq({ SP().Name(355) }, { nil, mode }, mode)
			deepEq({ SP().Icon(355) }, { nil, mode }, mode)
			deepEq({ SP().Exists(355) }, { nil, mode }, mode)
		end
		eq(#Mock.errors, 0)
	end)

	it("Spell.Ready reads the duration object: ready, not ready, or nil and why; the object is never kept", function()
		Mock.spells.Learn(10942)
		deepEq({ SP().Ready(10942) }, { true, nil })
		Mock.spells.Cooldown(10942, 30)
		deepEq({ SP().Ready(10942) }, { false, nil })
		local WHY = { secret = "secret", values = "secret", ["zero-secret"] = "secret", ["nil"] = "nil", error = "error" }
		for mode, why in pairs(WHY) do
			Mock.spells.Answer("cooldown", mode)
			deepEq({ SP().Ready(10942) }, { nil, why }, mode)
		end
		Mock.spells.Answer("cooldown", nil)
		Mock.spells.Answer("cooldown", "secret", 355)
		deepEq({ SP().Ready(10942) }, { false, nil }, "an answer for one spell only")
		deepEq({ SP().Ready(Mock.Secret("number")) }, { nil, "no-spell" })
		Mock.Remove("C_Spell.GetSpellCooldownDuration")
		deepEq({ SP().Ready(10942) }, { nil, "missing" })
		eq(#Mock.errors, 0)
	end)

	it("Spell.Usable and InRange answer readable booleans; InRange needs a unit", function()
		Mock.spells.Learn(355)
		eq(SP().Usable(355), true)
		Mock.spells.Unusable(355, true)
		eq(SP().Usable(355), false)
		eq(SP().InRange(355, "target"), true)
		Mock.spells.range = false
		eq(SP().InRange(355, "target"), false)
		Mock.spells.range = "nil"
		deepEq({ SP().InRange(355, "target") }, { nil, "nil" })
		deepEq({ SP().InRange(355, Mock.Secret("string")) }, { nil, "no-unit" })
		deepEq({ SP().InRange(355) }, { nil, "no-unit" })
		Mock.spells.range = true
		for _, mode in ipairs({ "secret", "error" }) do
			Mock.spells.Answer("usable", mode)
			Mock.spells.Answer("range", mode)
			deepEq({ SP().Usable(355) }, { nil, mode })
			deepEq({ SP().InRange(355, "target") }, { nil, mode })
		end
		eq(#Mock.errors, 0)
	end)

	it("Spell.FillCooldown hands the object to the widget in the same statement, unread, secret or not", function()
		local given = {}
		local widget = { SetCooldownFromDurationObject = function(_, d, clearIfZero)
			eq(clearIfZero, true)
			given[#given + 1] = issecretvalue(d) and "secret" or (rawget(d, "__duration") and "object" or "other")
		end }
		deepEq({ SP().FillCooldown(widget, 10942) }, { true, nil })
		Mock.spells.Answer("cooldown", "secret")
		deepEq({ SP().FillCooldown(widget, 10942) }, { true, nil })
		deepEq(given, { "object", "secret" })
		Mock.spells.Answer("cooldown", "error")
		deepEq({ SP().FillCooldown(widget, 10942) }, { false, "error" })
		deepEq({ SP().FillCooldown(nil, 10942) }, { false, "no-widget" })
		deepEq({ SP().FillCooldown(widget, "x") }, { false, "no-spell" })
		Mock.Remove("C_Spell.GetSpellCooldownDuration")
		deepEq({ SP().FillCooldown(widget, 10942) }, { false, "missing" })
		eq(#Mock.errors, 0)
	end)

	it("counts every spell call that reaches the client", function()
		local before = SP().stats.calls
		SP().Known(1)
		SP().Ready(1)
		SP().Usable(1)
		SP().Known("x")
		eq(SP().stats.calls - before, 3)
	end)
end)

describe("the capability `abilities` (SPEC-04 §9.8, SPEC-01 §8.4)", function()
	it("starts unknown with the calls, missing without the class or both known calls", function()
		eq(C().Capability("abilities"), "unknown")
		boot(function(M) M.Remove("UnitClassBase") end)
		deepEq({ C().Capability("abilities") }, { "missing", "unit.ClassBase missing" })
		boot(function(M) M.Remove("C_SpellBook.IsSpellKnown") end)
		eq(C().Capability("abilities"), "unknown", "IsPlayerSpell is enough")
		boot(function(M)
			M.Remove("C_SpellBook.IsSpellKnown")
			M.Remove("IsPlayerSpell")
		end)
		deepEq({ C().Capability("abilities") }, { "missing", "spell.Known missing" })
	end)
end)

describe("the tactical reads (M17.3, SPEC-04 §10.1, §10.8, TA-05, TA-07-TA-10)", function()
	before_boot(function(M)
		M.units.Add("orc", { hostile = true, creature = { name = "Humanoid", id = 7 },
			auras = { { dispelName = "Curse" }, { dispelName = "Magic" } }, debuffs = { [11556] = true } })
		M.units.SetToken("nameplate1", "orc")
		M.group.Set({ members = { { key = "tank", class = "WARRIOR", role = "TANK" } } })
	end)

	local function cast(fields)
		local c = { kind = "cast" }
		for k, v in pairs(fields or {}) do c[k] = v end
		Mock.units.Get("orc").cast = c
	end

	it("Plates.Interruptible: true only for a readable false, false for a readable true, else nil and why", function()
		local P = C().Plates
		cast({ notInterruptible = false })
		deepEq({ P.Interruptible("nameplate1", "cast") }, { true, nil })
		cast({ notInterruptible = true })
		deepEq({ P.Interruptible("nameplate1", "cast") }, { false, nil })
		cast({})
		deepEq({ P.Interruptible("nameplate1", "cast") }, { nil, "nil" })
		cast({ notInterruptible = false })
		for _, mode in ipairs({ "secret", "nil", "error" }) do
			Mock.plates.Answer("orc", "lock", mode)
			deepEq({ P.Interruptible("nameplate1", "cast") }, { nil, mode }, mode)
		end
		Mock.plates.Answer("orc", "lock", nil)
		deepEq({ P.Interruptible("nameplate1", "spell") }, { nil, "no-kind" })
		deepEq({ P.Interruptible(Mock.Secret("string"), "cast") }, { nil, "no-unit" })
		Mock.units.Get("orc").cast = { kind = "channel", notInterruptible = false }
		deepEq({ P.Interruptible("nameplate1", "channel") }, { true, nil }, "the channel's own position")
		Mock.Remove("UnitChannelInfo")
		deepEq({ P.Interruptible("nameplate1", "channel") }, { nil, "missing" })
	end)

	it("Unit.InRange: a boolean only when both answers are readable and the client checked", function()
		local U = C().Unit
		eq(U.InRange("party1"), true)
		local tank = Mock.units.Get("tank")
		tank.inRange = false
		eq(U.InRange("party1"), false)
		tank.checkedRange = false
		deepEq({ U.InRange("party1") }, { nil, "unchecked" })
		tank.checkedRange = true
		for _, q in ipairs({ "inRange", "checked" }) do
			Mock.tactics.Answer("tank", q, "secret")
			deepEq({ U.InRange("party1") }, { nil, "secret" }, q)
			Mock.tactics.Answer("tank", q, "nil")
			deepEq({ U.InRange("party1") }, { nil, "nil" }, q)
			Mock.tactics.Answer("tank", q, "error")
			deepEq({ U.InRange("party1") }, { nil, "error" }, q)
			Mock.tactics.Answer("tank", q, nil)
		end
		Mock.Remove("UnitInRange")
		deepEq({ U.InRange("party1") }, { nil, "missing" })
	end)

	it("Unit.CreatureType: the id alone, never the name; secret, nil, failing and missing are nil and why", function()
		local U = C().Unit
		deepEq({ U.CreatureType("nameplate1") }, { 7, nil })
		Mock.tactics.Answer("orc", "creature", "secret")
		deepEq({ U.CreatureType("nameplate1") }, { nil, "secret" })
		Mock.tactics.Answer("orc", "creature", "nil")
		deepEq({ U.CreatureType("nameplate1") }, { nil, "nil" })
		Mock.tactics.Answer("orc", "creature", "error")
		deepEq({ U.CreatureType("nameplate1") }, { nil, "error" })
		Mock.tactics.Answer("orc", "creature", nil)
		Mock.Remove("UnitCreatureType")
		deepEq({ U.CreatureType("nameplate1") }, { nil, "missing" })
	end)

	it("Player.Outdoors: true, false, or nil and why", function()
		local P = C().Player
		deepEq({ P.Outdoors() }, { true, nil })
		Mock.tactics.outdoors = false
		deepEq({ P.Outdoors() }, { false, nil })
		for _, mode in ipairs({ "secret", "nil", "error" }) do
			Mock.tactics.outdoors = mode
			deepEq({ P.Outdoors() }, { nil, mode }, mode)
		end
		Mock.tactics.outdoors = true
		Mock.Remove("IsOutdoors")
		deepEq({ P.Outdoors() }, { nil, "missing" })
	end)

	it("Aura.HelpfulKind: the first kind asked among the readable slots; unknown for any unreadable one", function()
		local A = C().Aura
		local kinds = { Magic = "magic", Enrage = "enrage" }
		deepEq({ A.HelpfulKind("nameplate1", "dispelName", kinds) }, { "magic", nil })
		deepEq({ A.HelpfulKind("nameplate1", "dispelName", { Enrage = "enrage" }) }, { false, nil })
		Mock.tactics.aurasSecret = true
		deepEq({ A.HelpfulKind("nameplate1", "dispelName", kinds) }, { nil, "secret" }, "predicted secret")
		Mock.tactics.aurasSecret = false
		for _, q in ipairs({ "slots", "slot", "field", "slotSecret" }) do
			Mock.tactics.Answer("orc", q, "secret")
			deepEq({ A.HelpfulKind("nameplate1", "dispelName", { Enrage = "enrage" }) }, { nil, "secret" }, q)
			Mock.tactics.Answer("orc", q, nil)
		end
		Mock.tactics.Answer("orc", "slot", "error")
		deepEq({ A.HelpfulKind("nameplate1", "dispelName", kinds) }, { nil, "error" })
		Mock.tactics.Answer("orc", "slot", nil)
		Mock.Remove("C_UnitAuras.GetAuraSlots")
		deepEq({ A.HelpfulKind("nameplate1", "dispelName", kinds) }, { nil, "missing" })
	end)

	it("Aura.Has: true at a readable aura of one of the ids, false when none, unknown otherwise", function()
		local A = C().Aura
		deepEq({ A.Has("nameplate1", { 11555, 11556 }) }, { true, nil })
		deepEq({ A.Has("nameplate1", { 11555 }) }, { false, nil })
		Mock.tactics.Answer("orc", "byId", "secret")
		deepEq({ A.Has("nameplate1", { 11556 }) }, { nil, "secret" })
		Mock.tactics.Answer("orc", "byId", "error")
		deepEq({ A.Has("nameplate1", { 11556 }) }, { nil, "error" })
		Mock.tactics.Answer("orc", "byId", nil)
		Mock.tactics.aurasSecret = true
		deepEq({ A.Has("nameplate1", { 11556 }) }, { nil, "secret" })
		Mock.tactics.aurasSecret = false
	end)

	it("has no entry for a distance, a speed or the minimap, and none for a position but range.Member (TA-07, GD-01)",
		function()
		for _, entry in ipairs(C().APIS) do
			for _, path in ipairs(type(entry[2]) == "table" and entry[2] or { entry[2] }) do
				for _, name in ipairs({ "UnitDistanceSquared",
					"ClosestUnitPosition", "GetUnitSpeed", "C_Minimap" }) do
					falsy(path:find(name, 1, true), entry[1] .. " " .. name)
				end
				-- the camera's side of a plate: one entry, for the hint behind the camera (SPEC-11 DR-01)
				if path:find("IsNamePlateUnitBehindCamera", 1, true) then eq(entry[1], "plates.BehindCamera") end
				-- group members only (SPEC-09 Q134); test_api_boundary.lua checks how it is asked
				if path:find("UnitPosition", 1, true) then eq(entry[1], "range.Member") end
				-- a yes-or-no question of the distance bands only (ADR 0031)
				eq(path:find("CheckInteractDistance", 1, true) ~= nil, entry[1] == "range.Interact", entry[1])
			end
		end
	end)
end)

describe("the capability `tactics` (SPEC-04 §10.8, SPEC-01 §8.4)", function()
	it("starts unknown", function()
		eq(C().Capability("tactics"), "unknown")
	end)
end)

describe("the game's fonts per alphabet (Compat.GameFontPath, M19.2, ADR 0029) [probe P18]", function()
	it("give the client's own fonts for its alphabet and for roman", function()
		eq(C().ClientAlphabet(), "roman")
		eq(C().GameFontPath("STANDARD"), STANDARD_TEXT_FONT)
		eq(C().GameFontPath("FRIZQT"), UNIT_NAME_FONT)
		eq(C().GameFontPath("STANDARD", "roman"), STANDARD_TEXT_FONT)
		eq(api("ui.GameFonts").state, "available")
	end)

	it("give the files of another alphabet, for text and for the display face", function()
		eq(C().GameFontPath("STANDARD", "russian"), "Fonts\\FRIZQT___CYR.TTF")
		eq(C().GameFontPath("STANDARD", "korean"), "Fonts\\2002.TTF")
		eq(C().GameFontPath("FRIZQT", "korean"), "Fonts\\2002B.TTF")
		eq(C().GameFontPath("STANDARD", "simplifiedchinese"), "Fonts\\ARKai_T.ttf")
		eq(C().GameFontPath("STANDARD", "traditionalchinese"), "Fonts\\blei00d.TTF")
	end)

	it("give a Korean client its own STANDARD_TEXT_FONT for Korean", function()
		boot(function(M) M.player.locale = "koKR" end)
		eq(C().ClientAlphabet(), "korean")
		STANDARD_TEXT_FONT = "Fonts\\OwnKorean.TTF"
		eq(C().GameFontPath("STANDARD", "korean"), "Fonts\\OwnKorean.TTF")
		eq(C().GameFontPath("STANDARD", "russian"), "Fonts\\FRIZQT___CYR.TTF")
	end)

	it("fall back to the Latin file when the client names no font", function()
		STANDARD_TEXT_FONT, UNIT_NAME_FONT = nil, nil
		eq(C().GameFontPath("STANDARD"), "Fonts\\FRIZQT__.TTF")
		eq(C().GameFontPath("FRIZQT", "roman"), "Fonts\\FRIZQT__.TTF")
	end)
end)

-- The reads of the Coach's signs (M20.2, SPEC-04 §11.1): the health of a mob under a share, and the pet's mode. Neither
-- hands a number or a name to a caller; a secret, missing or wrong answer is nil and why.
describe("Compat.Unit.HealthBelow (M20.2, SPEC-04 §11.1)", function()
	local function mob(def)
		local d = { hostile = true, health = 20, maxHealth = 100 }
		for k, v in pairs(def or {}) do d[k] = v end
		if not Mock.units.Get("orc") then Mock.units.Add("orc", d) else for k, v in pairs(d) do Mock.units.Get("orc")[k] = v end end
		Mock.units.SetToken("target", "orc")
	end
	local function below(share) return C().Unit.HealthBelow("target", share or 0.25) end

	it("answers true or false, never a number, strictly under the share", function()
		mob({ health = 24 })
		local a, why = below()
		eq(a, true)
		isNil(why)
		mob({ health = 25 })
		eq(below(), false)
		mob({ health = 100 })
		eq(below(), false)
		mob({ health = 0 })
		eq(below(), true)
		eq(select("#", below()), 2)
		mob({ health = 50 })
		eq(below(0.6), true)
		eq(below(0.5), false)
	end)

	it("is nil and why for no unit, a secret, an error, no number, a maximum of 0 and a secret maximum", function()
		mob()
		deepEq({ C().Unit.HealthBelow(nil, 0.25) }, { nil, "no-unit" })
		deepEq({ C().Unit.HealthBelow(Mock.Secret("string"), 0.25) }, { nil, "no-unit" })
		deepEq({ C().Unit.HealthBelow("target", nil) }, { nil, "nil" })
		Mock.plates.Answer("orc", "health", "secret")
		deepEq({ below() }, { nil, "secret" })
		Mock.plates.Answer("orc", "health", "error")
		deepEq({ below() }, { nil, "error" })
		Mock.plates.Answer("orc", "health", "nil")
		deepEq({ below() }, { nil, "nil" })
		Mock.plates.Answer("orc", "health", nil)
		Mock.plates.Answer("orc", "maxHealth", "secret")
		deepEq({ below() }, { nil, "secret" })
		Mock.plates.Answer("orc", "maxHealth", nil)
		mob({ maxHealth = 0 })
		deepEq({ below() }, { nil, "nil" })
		eq(#Mock.errors, 0, "a secret was never compared")
	end)

	it("never compares a maximum the client predicts as secret", function()
		mob()
		local plain = UnitHealth
		local reads = 0
		UnitHealth = function(...) reads = reads + 1 return plain(...) end
		Mock.plates.Answer("orc", "maxHealth", "secret")
		deepEq({ below() }, { nil, "secret" })
		eq(reads, 0, "the prediction came first")
		UnitHealth = plain
	end)
end)

describe("Compat.Unit.HealthBelow with no API (M20.2)", function()
	before_boot(function(M) M.Remove("UnitHealthMax") end)

	it("is nil and missing", function()
		Mock.units.Add("orc", { hostile = true })
		Mock.units.SetToken("target", "orc")
		deepEq({ C().Unit.HealthBelow("target", 0.25) }, { nil, "missing" })
	end)
end)

describe("Compat.Pet.Mode (M20.2, SPEC-04 §11.1, SPEC-09 Q145)", function()
	it("gives the fixed word of the active mode and nothing else", function()
		Mock.pet.Summon{ key = "wolf" }
		deepEq({ C().Pet.Mode() }, { "PET_MODE_AGGRESSIVE" })
		Mock.pet.SetMode("PET_MODE_PASSIVE")
		deepEq({ C().Pet.Mode() }, { "PET_MODE_PASSIVE" })
		Mock.pet.SetMode(nil)
		deepEq({ C().Pet.Mode() }, { nil, "nil" })
		Mock.pet.SetMode("PET_MODE_DEFENSIVE")
		eq(select(1, C().Pet.Mode()), "PET_MODE_DEFENSIVE")
		eq(#Mock.errors, 0)
	end)

	it("asks at most the slots it is told, and nothing without a pet", function()
		Mock.pet.Summon{ key = "wolf" }
		local calls = Mock.pet.calls
		C().Pet.Mode(3)
		eq(Mock.pet.calls - calls, 3)
		calls = Mock.pet.calls
		C().Pet.Mode()
		eq(Mock.pet.calls - calls, 10)
		Mock.pet.Dismiss()
		deepEq({ C().Pet.Mode() }, { nil, "nil" })
	end)

	it("is nil and why for a secret, an error and no result", function()
		Mock.pet.Summon{ key = "wolf" }
		Mock.pet.Answer("mode", "secret")
		deepEq({ C().Pet.Mode() }, { nil, "secret" })
		Mock.pet.Answer("mode", "error")
		deepEq({ C().Pet.Mode() }, { nil, "error" })
		Mock.pet.Answer("mode", "nil")
		deepEq({ C().Pet.Mode() }, { nil, "nil" })
		eq(#Mock.errors, 0)
	end)
end)

describe("Compat.Pet.Mode with no API (M20.2)", function()
	before_boot(function(M) M.Remove("GetPetActionInfo") end)

	it("is nil and missing, and the entry of the table says missing", function()
		deepEq({ C().Pet.Mode() }, { nil, "missing" })
		eq(api("pet.ActionInfo").state, "missing")
	end)
end)

describe("the range questions (M21.3, SPEC-11 §2.6; RB-04, RB-05, RB-10, RB-11)", function()
	before_boot(function(M)
		M.units.Add("orc", { hostile = true, distance = 12 })
		M.units.SetToken("nameplate1", "orc")
		M.group.Set({ members = { { key = "mate", class = "PRIEST" } } })
		M.ranges.Learn(101, { max = 20 })
		M.ranges.Item(8149, 5)
		M.ranges.Item(10645, 20)
	end)
	local function G() return C().Range end

	it("answer true and false only for a readable boolean, else nil and why", function()
		deepEq({ G().Spell(101, "nameplate1") }, { true, nil })
		deepEq({ G().Item(10645, "nameplate1") }, { true, nil })
		deepEq({ G().Item(8149, "nameplate1") }, { false, nil })
		deepEq({ G().Interact("nameplate1", 4) }, { true, nil })
		deepEq({ G().Interact("nameplate1", 3) }, { false, nil })
		for _, how in ipairs({ "secret", "nil", "error" }) do
			for _, question in ipairs({ "spell", "item", "interact" }) do Mock.ranges.Answer(question, how) end
			deepEq({ G().Spell(101, "nameplate1") }, { nil, how })
			deepEq({ G().Item(8149, "nameplate1") }, { nil, how })
			deepEq({ G().Interact("nameplate1", 3) }, { nil, how })
		end
		for _, question in ipairs({ "spell", "item", "interact" }) do Mock.ranges.Answer(question, nil) end
		CheckInteractDistance = function() return 1 end
		deepEq({ G().Interact("nameplate1", 3) }, { nil, "nil" }, "1 is not true")
		eq(#Mock.errors, 0)
	end)

	it("ask nothing with a bad argument, and no interaction but 3 and 4", function()
		Mock.ranges.ClearLog()
		deepEq({ G().Spell("x", "nameplate1") }, { nil, "no-spell" })
		deepEq({ G().Spell(101, nil) }, { nil, "no-unit" })
		deepEq({ G().Item(Mock.Secret("number"), "nameplate1") }, { nil, "no-item" })
		deepEq({ G().Item(8149, Mock.Secret("string")) }, { nil, "no-unit" })
		deepEq({ G().Interact(nil, 3) }, { nil, "no-unit" })
		for _, index in ipairs({ 0, 1, 2, 5, "3", Mock.Secret("number") }) do
			deepEq({ G().Interact("nameplate1", index) }, { nil, "no-index" })
		end
		eq(#Mock.ranges.log, 0)
	end)

	it("say missing without the function, never false", function()
		Mock.Remove("C_Spell.IsSpellInRange")
		Mock.Remove("C_Item.IsItemInRange")
		Mock.Remove("CheckInteractDistance")
		deepEq({ G().Spell(101, "nameplate1") }, { nil, "missing" })
		deepEq({ G().Item(8149, "nameplate1") }, { nil, "missing" })
		deepEq({ G().Interact("nameplate1", 3) }, { nil, "missing" })
		Mock.Remove("UnitRace")
		deepEq({ C().Unit.Race("player") }, { nil, "missing" })
		Mock.Remove("C_SpellBook.GetNumSpellBookSkillLines")
		deepEq({ G().Spells(function() end) }, { nil, "missing" })
	end)

	it("items and interactions are refused in combat for every unit, before the game is asked; spells are not", function()
		Mock.units.Get("mate").distance = 3
		Mock.combat.Enter("orc")
		Mock.ranges.ClearLog()
		for _, unit in ipairs({ "nameplate1", "party1", "player" }) do
			deepEq({ G().Item(8149, unit) }, { nil, "combat" }, unit)
			deepEq({ G().Interact(unit, 3) }, { nil, "combat" }, unit)
		end
		deepEq(Mock.ranges.inCombat, {})
		eq(#Mock.ranges.log, 0)
		eq(G().Spell(101, "party1"), true)
		Mock.combat.Leave()
		eq(G().Item(8149, "party1"), true)
	end)

	it("asks once for a whole band: `checked` skips the combat and token checks, never the others (M21.4)", function()
		eq(G().Item(8149, "nameplate1", true), G().Item(8149, "nameplate1"))
		eq(G().Interact("nameplate1", 3, true), G().Interact("nameplate1", 3))
		deepEq({ G().Item("x", "nameplate1", true) }, { nil, "no-item" })
		deepEq({ G().Interact("nameplate1", 2, true) }, { nil, "no-index" })
		Mock.combat.Enter("orc")
		Mock.ranges.ClearLog()
		for _, value in ipairs({ false, 1, "true" }) do
			deepEq({ G().Item(8149, "nameplate1", value) }, { nil, "combat" }, "only `true` is checked")
			deepEq({ G().Interact("nameplate1", 3, value) }, { nil, "combat" })
		end
		eq(#Mock.ranges.log, 0)
		Mock.combat.Leave()
	end)

	it("InCombat says yes whenever the client does not say a readable no", function()
		eq(G().InCombat(), false)
		local plain = UnitAffectingCombat
		for _, value in ipairs({ true, 1, Mock.Secret("boolean") }) do
			UnitAffectingCombat = function() return value end
			eq(G().InCombat(), true)
		end
		UnitAffectingCombat = function() return nil end
		eq(G().InCombat(), true)
		UnitAffectingCombat = function() error("boom") end
		eq(G().InCombat(), true)
		UnitAffectingCombat = plain
		eq(G().InCombat(), false)
		Mock.Remove("UnitAffectingCombat")
		eq(G().InCombat(), true)
	end)

	it("UseItem: whether the item exists; its data are asked for once, and no answer is taken without them", function()
		Mock.ranges.Item(4945, 40, false)
		deepEq({ G().UseItem(8149) }, { true, nil })
		deepEq({ G().UseItem(18904) }, { false, nil })
		deepEq({ G().UseItem(4945) }, { true, nil })
		G().UseItem(4945)
		eq(Mock.ranges.calls.RequestLoadItemDataByID, 1)
		Mock.ranges.ClearLog()
		deepEq({ G().Item(4945, "nameplate1") }, { nil, "no-data" })
		eq(#Mock.ranges.log, 0)
		Mock.ranges.Deliver()
		deepEq({ G().Item(4945, "nameplate1") }, { true, nil })
		for _, how in ipairs({ "secret", "nil", "error" }) do
			Mock.ranges.Answer("exists", how)
			deepEq({ G().UseItem(8149) }, { nil, how })
		end
		deepEq({ G().UseItem("8149") }, { nil, "no-item" })
	end)

	it("Spells walks the book: the spells with a readable range, not the ones still to learn", function()
		Mock.ranges.Learn(102, { min = 8, max = 35, line = 2 })
		Mock.ranges.Learn(103, { max = 40, harmful = false, helpful = true, line = 3 })
		Mock.ranges.Learn(104, { max = 0 })
		Mock.ranges.Learn(105, { max = 25, future = true })
		Mock.ranges.Learn(106, { max = 50 })
		Mock.ranges.Answer("info", "secret", 106)
		local got = {}
		eq(G().Spells(function(...) got[#got + 1] = { ... } end), 3)
		deepEq(got, { { 101, true, false, 0, 20, true }, { 102, true, false, 8, 35, true },
			{ 103, false, true, 0, 40, true } })
		for _, how in ipairs({ "secret", "nil", "error" }) do
			Mock.ranges.Answer("book", how)
			deepEq({ G().Spells(function() error("no spell") end) }, { nil, how })
		end
	end)

	it("Spells counts only the slots that readably are learned spells, where the client names the type", function()
		Mock.ranges.Learn(102, { max = 25, future = true })
		Mock.ranges.Learn(103, { max = 30, kind = 4 })
		Mock.ranges.Learn(104, { max = 35, kind = Mock.Secret("number") })
		local got = {}
		eq(G().Spells(function(id) got[#got + 1] = id end), 1)
		deepEq(got, { 101 })
	end)

	it("Spells asks the game which spells are known, where the client names no type", function()
		Mock.Remove("Enum.SpellBookItemType")
		Mock.ranges.Learn(102, { max = 25, future = true })
		Mock.ranges.Learn(103, { max = 30 })
		Mock.spells.Learn(101, 103)
		Mock.spells.Answer("known", "secret", 103)
		local got = {}
		eq(G().Spells(function(id, _, _, _, _, known) got[#got + 1] = { id, known } end), 3)
		deepEq(got, { { 101, true }, { 102, false }, { 103, false } })
		Mock.Remove("C_SpellBook.IsSpellKnown")
		G().Spells(function(_, _, _, _, _, known) eq(known, false) end)
	end)

	it("Player.TrivialRange: the levels below the player's that still give a reward, or nil and why (M21.4)", function()
		deepEq({ C().Player.TrivialRange() }, { 8, nil })
		for _, how in ipairs({ "secret", "nil", "error" }) do
			Mock.plates.Answer("player", "trivial", how)
			deepEq({ C().Player.TrivialRange() }, { nil, how })
		end
		Mock.plates.ResetAnswers()
		for _, value in ipairs({ -1, 2.5, "8" }) do
			UnitQuestTrivialLevelRange = function() return value end
			deepEq({ C().Player.TrivialRange() }, { nil, "nil" }, tostring(value))
		end
		Mock.Remove("UnitQuestTrivialLevelRange")
		deepEq({ C().Player.TrivialRange() }, { nil, "missing" })
	end)

	it("Player.Resting: in a city or an inn, or nil and why (M21.5)", function()
		deepEq({ C().Player.Resting() }, { false, nil })
		Mock.resting = true
		deepEq({ C().Player.Resting() }, { true, nil })
		IsResting = function() return 1 end
		deepEq({ C().Player.Resting() }, { nil, "nil" })
		IsResting = function() error("no") end
		deepEq({ C().Player.Resting() }, { nil, "error" })
		Mock.Remove("IsResting")
		deepEq({ C().Player.Resting() }, { nil, "missing" })
	end)

	it("Player.Ghost: a ghost or not, or nil and why (M21.6)", function()
		deepEq({ C().Player.Ghost() }, { false, nil })
		Mock.units.Get("player").ghost = true
		deepEq({ C().Player.Ghost() }, { true, nil })
		UnitIsGhost = function() return Mock.Secret("boolean") end
		deepEq({ C().Player.Ghost() }, { nil, "secret" })
		UnitIsGhost = function() return 1 end
		deepEq({ C().Player.Ghost() }, { nil, "nil" })
		UnitIsGhost = function() error("no") end
		deepEq({ C().Player.Ghost() }, { nil, "error" })
		Mock.Remove("UnitIsGhost")
		deepEq({ C().Player.Ghost() }, { nil, "missing" })
	end)

	it("Unit.Race: the fixed English name, or nil and why", function()
		deepEq({ C().Unit.Race("player") }, { "Human", nil })
		for _, how in ipairs({ "secret", "nil", "error" }) do
			Mock.ranges.Answer("race", how)
			deepEq({ C().Unit.Race("player") }, { nil, how })
		end
		deepEq({ C().Unit.Race(nil) }, { nil, "no-unit" })
	end)

	it("the capability `ranges` starts unknown, missing only without all three questions", function()
		eq(C().Capability("ranges"), "unknown")
		boot(function(M)
			M.Remove("C_Item.IsItemInRange")
			M.Remove("CheckInteractDistance")
		end)
		eq(C().Capability("ranges"), "unknown", "the spells are enough")
		boot(function(M)
			M.Remove("C_Item.IsItemInRange")
			M.Remove("CheckInteractDistance")
			M.Remove("C_Spell.IsSpellInRange")
		end)
		deepEq({ C().Capability("ranges") }, { "missing", "no range question" })
	end)
end)

-- The macro of a name and the buttons over the rows are in test_click_target.lua; here, what each setter writes.
describe("the buttons that target a mob (M21.8, SPEC-11 §10)", function()
	local function S() return C().Secure end

	it("are made hidden, with no target, for the left button only", function()
		local b, why = S().TargetButton()
		isNil(why)
		falsy(b:IsShown())
		truthy(b:GetParent() == UIParent)
		deepEq(Mock.Look(b).clicksGiven, { "LeftButtonUp" })
		eq(b:GetAttribute("type"), "macro")
		eq(b:GetAttribute("macrotext"), "")
		eq(b:GetAttribute("useOnKeyDown"), false)
	end)

	it("SetTarget writes the macro of a name, and empties it for nobody or a refused name", function()
		local b = S().TargetButton()
		deepEq({ S().SetTarget(b, "Grey Wolf") }, { true, nil })
		eq(b:GetAttribute("macrotext"), "/targetexact Grey Wolf")
		deepEq({ S().SetTarget(b, "Grey\nWolf") }, { false, "unsafe" })
		eq(b:GetAttribute("macrotext"), "")
		S().SetTarget(b, "Grey Wolf")
		deepEq({ S().SetTarget(b, Mock.Secret("string")) }, { false, "secret" })
		eq(b:GetAttribute("macrotext"), "")
		S().SetTarget(b, "Grey Wolf")
		deepEq({ S().SetTarget(b, nil) }, { true, nil })
		eq(b:GetAttribute("macrotext"), "")
	end)

	it("Show gives the button to the game's driver, and takes it back before hiding it", function()
		local b = S().TargetButton()
		deepEq({ S().Show(b, true) }, { true, nil })
		truthy(b:IsShown())
		S().Show(b, false)
		Mock.Advance(1)
		falsy(b:IsShown())
	end)

	it("refuse everything in combat and answer error for a call that fails, without raising", function()
		local b = S().TargetButton()
		Mock.combat.Enter()
		deepEq({ S().TargetButton() }, { nil, "combat" })
		deepEq({ S().SetTarget(b, "Grey Wolf") }, { false, "combat" })
		deepEq({ S().Place(b, 1, 2, 3, 4, 1, 5) }, { false, "combat" })
		deepEq({ S().Show(b, true) }, { false, "combat" })
		deepEq(Mock.secure.blocked, {})
		Mock.combat.Leave()
		deepEq({ S().Place({}, 1, 2, 3, 4, 1, 5) }, { false, "error" })
		RegisterStateDriver = function() error("no") end
		deepEq({ S().Show(b, true) }, { false, "error" })
	end)
end)

describe("an event for one unit (Compat.UnitEvent, M24.3, SPEC-12 §1.7)", function()
	local EVENT = "LOSS_OF_CONTROL_ADDED"

	it("delivers the event of that unit alone, with its arguments as they were, secrets too", function()
		local seen = {}
		deepEq({ C().UnitEvent(EVENT, "player", function(...) seen[#seen + 1] = { n = select("#", ...), ... } end) }, { true })
		eq(Mock.Listeners(EVENT), 1)
		local secret = Mock.Secret("number")
		Mock.Fire(EVENT, "party1", 1)
		Mock.Fire(EVENT, "player", 2)
		Mock.Fire(EVENT, "player", secret)
		Mock.Fire(EVENT, "player", nil)
		eq(#seen, 3)
		eq(seen[1][1], "player")
		eq(seen[1][2], 2)
		truthy(Mock.Same(seen[2][2], secret))
		eq(seen[3].n, 2)
	end)

	it("delivers UNIT_COMBAT of the player alone, the five arguments as the game gives them (M24.5)", function()
		local seen = {}
		deepEq({ C().UnitEvent("UNIT_COMBAT", "player", function(...) seen[#seen + 1] = { n = select("#", ...), ... } end) },
			{ true })
		Mock.combat.Hit({ unit = "target" })
		Mock.combat.Hit()
		eq(#seen, 1)
		local args = seen[1]
		eq(args.n, 5)
		deepEq({ args[1], args[2], args[3], args[5] }, { "player", "WOUND", "", 4 })
		truthy(issecretvalue(args[4]), "the amount is a secret, handed on as it was")
		deepEq({ C().UnitEvent("UNIT_COMBAT", "player", nil) }, { true })
		eq(Mock.Listeners("UNIT_COMBAT"), 0)
	end)

	it("has one listener per event, and lets go of it", function()
		local a, b, other = 0, 0, 0
		C().UnitEvent(EVENT, "player", function() a = a + 1 end)
		C().UnitEvent(EVENT, "player", function() b = b + 1 end)
		C().UnitEvent("UNIT_HEALTH", "player", function() other = other + 1 end)
		Mock.Fire(EVENT, "player", 1)
		Mock.Fire("UNIT_HEALTH", "player")
		eq(a, 0) eq(b, 1) eq(other, 1)
		deepEq({ C().UnitEvent(EVENT, "player", nil) }, { true })
		eq(Mock.Listeners(EVENT), 0)
		Mock.Fire(EVENT, "player", 1)
		Mock.Fire("UNIT_HEALTH", "player")
		eq(b, 1) eq(other, 2)
		deepEq({ C().UnitEvent(EVENT, "player", nil) }, { true }, "nothing to remove is no error")
	end)

	it("says why when it cannot, and keeps nothing registered", function()
		local fn = function() end
		deepEq({ C().UnitEvent(nil, "player", fn) }, { nil, "nil" })
		deepEq({ C().UnitEvent(Mock.Secret("string"), "player", fn) }, { nil, "nil" })
		deepEq({ C().UnitEvent(EVENT, "player", 5) }, { nil, "nil" })
		deepEq({ C().UnitEvent(EVENT, nil, fn) }, { nil, "no-unit" })
		deepEq({ C().UnitEvent(EVENT, Mock.Secret("string"), fn) }, { nil, "no-unit" })
		if Mock.validEvents then deepEq({ C().UnitEvent("NOT_AN_EVENT", "player", fn) }, { nil, "error" }) end
		boot(function(M)
			M.OnFilesLoaded(function()
				local make = CreateFrame
				CreateFrame = function(...)
					local f = make(...)
					f.RegisterUnitEvent = function() return false end
					return f
				end
			end)
		end)
		deepEq({ C().UnitEvent(EVENT, "player", fn) }, { nil, "refused" })
		eq(Mock.Listeners(EVENT), 0)
		boot()
		CreateFrame = nil
		deepEq({ C().UnitEvent(EVENT, "player", fn) }, { nil, "missing" })
		eq(#Mock.errors, 0)
	end)
end)

describe("a loss of control of the player (Compat.Control.Read, M24.3)", function()
	local function read(def, index)
		Mock.control.answer = nil
		def.quiet = true
		local at = Mock.control.Add(def)
		return C().Control.Read(index or at, {})
	end

	it("gives what the documented client lets an addon read: how it is shown and its order", function()
		deepEq(read({ displayType = 2, priority = 5 }), { display = 2, priority = 5, kindWhy = "secret", leftWhy = "secret" })
	end)

	it("gives the four fields when the client lets them be read, and clears the record it fills", function()
		local record = read({ readable = true, locType = "STUN_MECHANIC", timeRemaining = 3.25, displayType = 1, priority = 2 })
		deepEq(record, { display = 1, priority = 2, kind = "STUN_MECHANIC", left = 3.25 })
		Mock.control.answer = "nil"
		C().Control.Read(1, record)
		deepEq(record, { displayWhy = "nil", priorityWhy = "nil", kindWhy = "nil", leftWhy = "nil" })
	end)

	it("takes each field on its own, with its own reason", function()
		deepEq(read({ readable = true, locType = "nil", timeRemaining = "secret", displayType = "secret", priority = "nil" }),
			{ kindWhy = "nil", leftWhy = "secret", displayWhy = "secret", priorityWhy = "nil" })
		deepEq(read({ readable = true, locType = "Stun |cff", timeRemaining = -1, displayType = 1.5, priority = "x" }),
			{ kindWhy = "nil", leftWhy = "nil", displayWhy = "nil", priorityWhy = "nil" })
		deepEq(read({ readable = true, locType = 5, timeRemaining = 1 / 0, displayType = 0 / 0, priority = -1 }),
			{ kindWhy = "nil", leftWhy = "nil", displayWhy = "nil", priorityWhy = "nil" })
	end)

	it("gives nothing and the reason for a hidden record, an error, no API or no index", function()
		local function all(why) return { displayWhy = why, priorityWhy = why, kindWhy = why, leftWhy = why } end
		local at = Mock.control.Add({ readable = true, locType = "STUN", timeRemaining = 2, quiet = true })
		for answer, why in pairs({ secret = "secret", error = "error", ["nil"] = "nil" }) do
			Mock.control.answer = answer
			deepEq(C().Control.Read(at, {}), all(why), answer)
		end
		Mock.control.answer = setmetatable({}, { __index = function() error("no access") end })
		deepEq(C().Control.Read(at, {}), all("error"))
		Mock.control.answer = nil
		local before = Mock.control.read.record
		deepEq(C().Control.Read(Mock.Secret("number"), {}), all("secret"))
		for _, index in ipairs({ 0, -1, 1.5, "1", false }) do deepEq(C().Control.Read(index, {}), all("nil"), tostring(index)) end
		eq(Mock.control.read.record, before, "the client is not asked about what is no index")
		C_LossOfControl = nil
		deepEq(C().Control.Read(at, {}), all("missing"))
		eq(#Mock.errors, 0)
	end)
end)

describe("the player's own answers for the announcement (M24.3)", function()
	it("gives the health in whole points, 1 to 100, or why not", function()
		local P, percent = Mock.units.Get("player"), C().Player.HealthPercent
		for _, case in ipairs({ { 62, 100, 62 }, { 1, 100000, 1 }, { 100, 100, 100 }, { 1245, 2000, 62 }, { 1250, 2000, 63 } }) do
			P.health, P.maxHealth = case[1], case[2]
			deepEq({ percent() }, { case[3] }, case[1] .. "/" .. case[2])
		end
		for _, case in ipairs({ { 0, 100 }, { -1, 100 }, { 101, 100 }, { 50, 0 }, { 50, 1 / 0 }, { 0 / 0, 100 } }) do
			P.health, P.maxHealth = case[1], case[2]
			deepEq({ percent() }, { nil, "nil" }, tostring(case[1]))
		end
		P.health, P.maxHealth = 50, 100
		for _, question in ipairs({ "health", "maxHealth" }) do
			for answer, why in pairs({ secret = "secret", error = "error", ["nil"] = "nil" }) do
				Mock.plates.Answer("player", question, answer)
				deepEq({ percent() }, { nil, why }, question .. " " .. answer)
			end
			Mock.plates.Answer("player", question, nil)
		end
		UnitHealthMax = nil
		deepEq({ percent() }, { nil, "missing" })
	end)

	it("says dead or a ghost only with a readable yes or no", function()
		local P, ask = Mock.units.Get("player"), C().Player.DeadOrGhost
		deepEq({ ask() }, { false })
		P.dead = true
		deepEq({ ask() }, { true })
		P.dead, P.ghost = false, true
		deepEq({ ask() }, { true })
		for _, case in ipairs({ { function() return Mock.Secret("boolean") end, "secret" }, { function() return 1 end, "nil" },
			{ function() end, "nil" }, { function() error("no") end, "error" }, { nil, "missing" } }) do
			UnitIsDeadOrGhost = case[1]
			deepEq({ ask() }, { nil, case[2] })
		end
	end)
end)

describe("the chat others read (Compat.Chat, M24.3, ADR 0033)", function()
	before_boot(function(M) M.chat.expected = true end)

	it("sends in the three channels, with no language and no target", function()
		for _, channel in ipairs({ "PARTY", "RAID", "SAY" }) do deepEq({ C().Chat.Send("x " .. channel, channel) }, { true }) end
		deepEq(Mock.chat.sent, { { text = "x PARTY", channel = "PARTY" }, { text = "x RAID", channel = "RAID" },
			{ text = "x SAY", channel = "SAY" } })
	end)

	it("refuses every other channel, in any case and form, before the client hears of it", function()
		for _, channel in ipairs({ "YELL", "EMOTE", "GUILD", "OFFICER", "WHISPER", "RAID_WARNING", "INSTANCE_CHAT", "CHANNEL",
			"party", "Say", "SAY ", "", 1, true, {} }) do
			deepEq({ C().Chat.Send("x", channel) }, { nil, "channel" }, tostring(channel))
		end
		deepEq({ C().Chat.Send("x") }, { nil, "channel" })
		deepEq({ C().Chat.Send("x", Mock.Secret("string")) }, { nil, "channel" })
		eq(Mock.chat.calls, 0)
	end)

	it("refuses a secret, no text, a text too long, a link, a colour and a control character", function()
		local Send = C().Chat.Send
		deepEq({ Send(Mock.Secret("string"), "SAY") }, { nil, "secret" })
		for _, text in ipairs({ "", 5, true, {} }) do deepEq({ Send(text, "SAY") }, { nil, "nil" }, tostring(text)) end
		deepEq({ Send(nil, "SAY") }, { nil, "nil" })
		deepEq({ Send(("x"):rep(161), "SAY") }, { nil, "long" })
		for _, text in ipairs({ "|Hspell:853|h[x]|h", "|cffff0000x", "a||b", "a\nb", "a\rb", "a\tb", "a\0b", "a\127b" }) do
			deepEq({ Send(text, "SAY") }, { nil, "unsafe" }, text)
		end
		eq(Mock.chat.calls, 0)
		deepEq({ Send(("x"):rep(160), "SAY") }, { true })
		deepEq({ Send("çà 控制", "SAY") }, { true })
	end)

	it("says missing and error, and raises nothing", function()
		Mock.chat.refuse = "error"
		deepEq({ C().Chat.Send("x", "SAY") }, { nil, "error" })
		C_ChatInfo.SendChatMessage = nil
		deepEq({ C().Chat.Send("x", "SAY") }, { nil, "missing" }, "the old global is not a second door")
		eq(#Mock.errors, 0)
	end)

	it("says whether the chat is closed, and the other flag, only with a readable yes or no", function()
		for field, ask in pairs({ locked = C().Chat.Locked, outgoing = C().Chat.Restricted }) do
			for answer, want in pairs({ [true] = { true }, [false] = { false }, secret = { nil, "secret" }, ["nil"] = { nil, "nil" },
				number = { nil, "nil" }, error = { nil, "error" } }) do
				Mock.chat[field] = answer
				deepEq({ ask() }, want, field .. " " .. tostring(answer))
			end
		end
		C_ChatInfo = nil
		deepEq({ C().Chat.Locked() }, { nil, "missing" })
		deepEq({ C().Chat.Restricted() }, { nil, "missing" })
	end)

	it("knows its own name in a blocked action", function()
		local IsSend = C().Chat.IsSend
		for _, name in ipairs({ "SendChatMessage()", "C_ChatInfo.SendChatMessage()", "SendChatMessage" }) do truthy(IsSend(name), name) end
		for _, name in ipairs({ "UNKNOWN()", "", 5, false }) do falsy(IsSend(name), tostring(name)) end
		falsy(IsSend(nil))
		falsy(IsSend(Mock.Secret("string")))
	end)
end)

describe("the What's new popup's questions (M25.3, SPEC-13 §3.2, §6.2)", function()
	local NEWS = "AzerothThreatwarden_News"

	it("finds a plain global and a dotted path, and a false is an answer", function()
		flag, box = false, { inner = { value = 7 } }
		eq(C().Resolve("flag"), false)
		eq(C().Resolve("box.inner.value"), 7)
		isNil(C().Resolve("box.gone.value"))
		isNil(C().Resolve("gone"))
		isNil(C().Resolve(""))
		flag, box = nil, nil
	end)

	it("reads a field of a folder's TOC without loading it: a text, or nil for anything else", function()
		-- the folder's own TOC (M25.4 set it to its newest version: tools/check_news.py keeps it right)
		eq(C().AddonField(NEWS, "X-News-Latest"), readFile(NEWS .. "/" .. NEWS .. ".toc"):match("## X%-News%-Latest: (%S+)"))
		eq(C().AddonField(NEWS, "Version"), C().AddonVersion())
		isNil(C().AddonField(NEWS, "X-Nothing"))
		isNil(C().AddonField("Somebody", "Version"))
		falsy(C_AddOns.IsAddOnLoaded(NEWS))
		for _, answer in ipairs({ function() return "" end, function() return 7 end, function() return Mock.Secret("string") end,
			function() error("no") end }) do
			C_AddOns.GetAddOnMetadata = answer
			isNil(C().AddonField(NEWS, "Version"))
		end
		C_AddOns.GetAddOnMetadata = nil
		isNil(C().AddonField(NEWS, "Version"))
	end)

	it("loads a folder: yes, no and why, or no answer", function()
		deepEq({ C().LoadAddon("Somebody") }, { false, "MISSING" })
		deepEq({ C().LoadAddon("AzerothThreatwarden_Vigilwarden") }, { true }, "already there")
		eq(C().LoadAddon(NEWS), true)
		truthy(C_AddOns.IsAddOnLoaded(NEWS))
		eq(C().LoadAddon(NEWS), true)
		local function answers(...)
			local values, n = { ... }, select("#", ...)
			C_AddOns.LoadAddOn = function() return unpack(values, 1, n) end
			local loaded, why = C().LoadAddon(NEWS)
			return loaded, why
		end
		deepEq({ answers(true, nil) }, { true })
		deepEq({ answers(nil, "DISABLED") }, { false, "DISABLED" })
		deepEq({ answers(false, "DEP_MISSING") }, { false, "DEP_MISSING" })
		deepEq({ answers(false, nil) }, { false })
		deepEq({ answers(nil, nil) }, {})
		deepEq({ answers(Mock.Secret("boolean"), Mock.Secret("string")) }, {})
		deepEq({ answers(false, "a sentence, with a name in it") }, { false }, "only a word of the client is kept")
		C_AddOns.LoadAddOn = function() error("it fails") end
		deepEq({ C().LoadAddon(NEWS) }, { false, "error" })
		C_AddOns.LoadAddOn = nil
		deepEq({ C().LoadAddon(NEWS) }, { false, "missing function" })
		eq(#Mock.errors, 0)
	end)

	it("says whether it could tell the lockdown", function()
		deepEq({ C().InCombatLockdown() }, { false, true })
		Mock.combat.Enter()
		deepEq({ C().InCombatLockdown() }, { true, true })
		C_RestrictedActions.InCombatLockdown, InCombatLockdown = nil, nil
		deepEq({ C().InCombatLockdown() }, { false, false })
	end)

	it("says what is on the screen, and not a guess when the game does not say", function()
		local S = C().Screen
		eq(S.Cinematic(), false)
		eq(S.Hidden(), false)
		deepEq({ S.Window() }, { nil, true })
		Mock.screen.scene = true
		eq(S.Cinematic(), true)
		Mock.screen.cinematic, Mock.screen.scene = "error", "secret"
		eq(S.Cinematic(), false)
		UIParent:Hide()
		eq(S.Hidden(), true)
		UIParent:Show()
		Mock.screen.panels.right = {}
		eq(S.Window(), "right", "something is there that cannot say whether it is shown")
		Mock.screen.panels.right = "secret"
		deepEq({ S.Window() }, { nil, false })
		SettingsPanel = CreateFrame("Frame", "SettingsPanel", UIParent)
		deepEq({ S.Window() }, { "SettingsPanel", false })
		SettingsPanel:Hide()
		isNil(S.Window())
	end)
end)
