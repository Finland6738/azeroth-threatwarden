-- Vigilwarden as its own addon (M20.3, SPEC-11 §3.1-§3.4, ADR 0031, ADR 0026): the module AzerothThreatwarden_Vigilwarden
-- joins the core once and registers its view; with the switch `vigilwarden` off, or in another version, the core refuses it
-- and nothing of it exists; without it (unticked in the AddOns list) the core is the same; Plateswarden joins as before.
-- The card is in test_settings.lua, /atw vw in test_commands.lua, /atw debug in test_diagnostics.lua, the saved keys in
-- test_config.lua.

local MODULE = "AzerothThreatwarden_Vigilwarden"
local TITLE = "Azeroth Threatwarden: Vigilwarden"
local PLATES = "AzerothThreatwarden_Plateswarden"

local function V() return Mock.ns.Vigil end
local function set(key, value) truthy(Mock.ns.Config:Set("account.settings.vigil." .. key, value), key) end

local function on(M) M.features = { vigilwarden = true } end
local function without(M)
	on(M)
	M.addons = { [MODULE] = false }
end

local function moduleFiles()
	local n = 0
	for _, name in ipairs(Mock.loadedFiles) do
		if name:find("^" .. MODULE .. "/") then n = n + 1 end
	end
	return n
end

-- What the core shows of the module: the titles of /atw debug and the cards of Settings.
local function section()
	for _, s in ipairs(AzerothThreatwarden.debugSections) do if s.title == "Vigilwarden" then return s end end
end
local function listeners() return Mock.ns.Bus.ListenerCount("CONFIG_CHANGED") end

describe("Vigilwarden joins the core (SPEC-11 §3.2)", function()
	before_boot(on)

	it("loads after Plateswarden, joins the core's namespace once and registers its view", function()
		eq(#Mock.errors, 0)
		eq(moduleFiles(), 11, "Module.lua and the ten files of UI/: Vigil, SettingsWhy, CursorThreat, AlertFlash, VigilPanel, RestGuard, VigilTarget, "
			.. "BehindHint, GroupRange, PoolAlert")
		eq(Mock.loadedFiles[#Mock.loadedFiles], MODULE .. "/UI/PoolAlert.lua")
		truthy(Mock.moduleNs[MODULE].ns == Mock.ns, "the core's private namespace, kept in the module's own table")
		eq(Mock.ns.moduleState[MODULE], "joined")
		truthy(V().view ~= nil and V().view == Mock.moduleNs[MODULE].view)
		eq(V().Module(), "loaded")
		truthy(V().On())
		truthy(V().view.Active())
		truthy(C_AddOns.IsAddOnLoaded(MODULE))
		eq(V().MODULE, MODULE)
		eq(V().MODULE_TITLE, TITLE)
	end)

	it("speaks version 4 of the interface and is under the switch `vigilwarden`", function()
		eq(V().MODULE_API, 4)
		eq(Mock.ns.MODULES[MODULE], 4)
		eq(Mock.ns.MODULES[PLATES], 3, "Plateswarden's interface is its own: 3 since M21.6, Vigilwarden's changes do not touch it")
		eq(Mock.ns.MODULE_SWITCH[MODULE], "vigilwarden")
		contains(Mock.ReadSource(MODULE .. "/Module.lua"), "local API = 4")
	end)

	it("refuses a second join and a second view", function()
		isNil(AzerothThreatwarden:JoinModule(MODULE, 1))
		isNil(AzerothThreatwarden:JoinModule(MODULE, 3), "already joined")
		eq(Mock.ns.moduleState[MODULE], "joined")
		local view = V().view
		falsy(V().RegisterView({ Refresh = function() end, Active = function() return false end }))
		falsy(V().RegisterView("view"))
		truthy(V().view == view)
	end)

	it("defines no global of its own: the same globals as the core alone", function()
		local with = Mock.NewGlobals()
		T.boot(function(M) M.addons = { [MODULE] = false } end)
		eq(moduleFiles(), 0)
		deepEq(with, Mock.NewGlobals())
	end)

	it("has no saved variable of its own: its settings are the core's, kept through a /reload", function()
		falsy(readFile(MODULE .. "/" .. MODULE .. ".toc"):find("## SavedVariables", 1, true))
		set("enabled", false)
		falsy(V().On())
		falsy(V().view.Active())
		Mock.Reload()
		eq(V().Module(), "loaded")
		falsy(V().On())
		set("enabled", true)
		truthy(V().view.Active())
	end)
end)

describe("the parts of Vigilwarden (SPEC-11 §3.2, VW-08)", function()
	-- the parts' own switches off, so that only the part a test makes is there
	before_boot(function(M)
		M.features = { vigilwarden = true, explain = false, cursorthreat = false, alertflash = false, proximity = false,
			restguard = false, clicktarget = false, direction = false, groupdistance = false, poolalert = false }
	end)

	local log
	local function part()
		return { Start = function() log[#log + 1] = "start" end, Stop = function() log[#log + 1] = "stop" end,
			DebugLines = function() return { "a line of the part" } end }
	end
	-- a part as M20.4-M20.6 will add theirs, under a switch made for this test
	local function add()
		log = {}
		Mock.ns.Features.testpart = true
		V().PARTS[1] = { id = "flash", switch = "testpart", labelKey = "VIGIL_TITLE" }
		-- the view holds the module's own part of that id: the test listens in its place
		local real, fake = Mock.moduleNs[MODULE].flash, part()
		real.Start, real.Stop, real.DebugLines = fake.Start, fake.Stop, fake.DebugLines
	end

	it("has explain, cursor, flash (M20), proximity (M21.5), rest (M21.7), click (M21.8), direction (M22.3), group "
		.. "(M22.4) and pool (M24.6), each under its own switch", function()
		eq(#V().PARTS, 9)
		eq(V().PARTS[9].id, "pool")
		eq(V().PARTS[9].switch, "poolalert")
		isNil(V().PARTS[9].needs, "it needs neither the range bands nor the plates")
		isNil(V().PARTS[9].after)
		eq(V().PARTS[8].id, "group")
		eq(V().PARTS[8].switch, "groupdistance")
		deepEq(V().PARTS[8].needs, { "rangebands" })
		isNil(V().PARTS[8].after, "it does not depend on the proximity")
		eq(V().PARTS[7].id, "direction")
		eq(V().PARTS[7].switch, "direction")
		deepEq(V().PARTS[7].needs, { "rangebands", "proximity" })
		eq(V().PARTS[7].after, "proximity")
		eq(V().PARTS[6].id, "click")
		eq(V().PARTS[6].switch, "clicktarget")
		deepEq(V().PARTS[6].needs, { "rangebands", "proximity" })
		eq(V().PARTS[6].after, "proximity")
		eq(V().PARTS[5].id, "rest")
		eq(V().PARTS[5].switch, "restguard")
		deepEq(V().PARTS[5].needs, { "rangebands", "proximity" })
		eq(V().PARTS[5].after, "proximity")
		eq(V().PARTS[4].id, "proximity")
		eq(V().PARTS[4].switch, "proximity")
		deepEq(V().PARTS[4].needs, { "rangebands" })
		eq(V().PARTS[2].id, "cursor")
		eq(V().PARTS[2].switch, "cursorthreat")
		eq(V().PARTS[3].id, "flash")
		eq(V().PARTS[3].switch, "alertflash")
		falsy(V().PartOn("cursor"))
		eq(V().PARTS[1].id, "explain")
		eq(V().PARTS[1].switch, "explain")
		deepEq(V().Available(), {})
		falsy(V().PartOn("explain"))
		contains(table.concat(V().view.DebugLines(), "\n"), "explain: ")
	end)

	it("starts and stops one with its setting and the module's, once each", function()
		add()
		eq(#V().Available(), 1)
		V().view.Refresh()
		deepEq(log, {}, "off by default")
		set("flash.enabled", true)
		deepEq(log, { "start" })
		truthy(V().PartOn("flash"))
		V().view.Refresh()
		set("cursor.x", 20)
		deepEq(log, { "start" }, "not twice")
		set("enabled", false)
		deepEq(log, { "start", "stop" })
		falsy(V().PartOn("flash"))
		truthy(V().PartWanted(V().PARTS[1]), "its own setting stays")
		set("enabled", true)
		deepEq(log, { "start", "stop", "start" })
		truthy(Mock.ns.Config:ResetSettings())
		deepEq(log, { "start", "stop", "start", "stop" }, "back to the defaults")
	end)

	it("never starts one whose switch is off, even with its setting on", function()
		add()
		Mock.ns.Features.testpart = false
		set("flash.enabled", true)
		deepEq(log, {})
		deepEq(V().Available(), {})
		falsy(V().PartOn("flash"))
	end)

	it("takes an id once, with Start and Stop", function()
		add()
		falsy(V().view.AddPart("flash", part()))
		falsy(V().view.AddPart("other", { Start = function() end }))
		falsy(V().view.AddPart(nil, part()))
		falsy(V().view.AddPart("other", nil))
		contains(table.concat(V().view.DebugLines(), "\n"), "a line of the part")
	end)
end)

describe("Vigilwarden with its switch off (SPEC-11 §3.4)", function()
	before_boot(function(M) M.features = { vigilwarden = false } end)

	it("is refused: none of its files does anything and the state says `off`", function()
		eq(Mock.ns.Features.On("vigilwarden"), false)
		eq(#Mock.errors, 0)
		eq(moduleFiles(), 11, "loaded by the client")
		isNil(Mock.moduleNs[MODULE].ns)
		isNil(Mock.moduleNs[MODULE].view)
		eq(Mock.ns.moduleState[MODULE], "off")
		isNil(V().view)
		eq(V().Module(), "off")
		falsy(V().On())
		deepEq(V().Available(), {})
		falsy(V().PartOn("explain"), "its setting is on by default")
		isNil(section(), "no section of /atw debug")
	end)

	it("is refused before its version is looked at", function()
		isNil(AzerothThreatwarden:JoinModule(MODULE, 7))
		eq(Mock.ns.moduleState[MODULE], "off")
	end)

	it("adds nothing to the core: the same listeners and sections as without the folder", function()
		local count, sections = listeners(), #AzerothThreatwarden.debugSections
		T.boot(function(M) M.addons = { [MODULE] = false } end)
		eq(listeners(), count)
		eq(#AzerothThreatwarden.debugSections, sections)
		eq(V().Module(), "off")
	end)

	it("leaves Plateswarden alone: no switch in MODULE_SWITCH, it joins as before", function()
		isNil(Mock.ns.MODULE_SWITCH[PLATES])
		falsy(Mock.ns.Features.On("plates"), "its own switch is off in this test")
		eq(Mock.ns.moduleState[PLATES], "joined")
		eq(Mock.ns.Plates.Module(), "loaded")
	end)
end)

describe("a Vigilwarden of another version (ADR 0026)", function()
	before_boot(function(M)
		on(M)
		M.OnFilesLoaded(function() Mock.ns.MODULES[MODULE] = 9 end)   -- the core offers another interface
	end)

	it("is refused: none of its files runs", function()
		eq(#Mock.errors, 0)
		eq(moduleFiles(), 11, "loaded by the client")
		isNil(Mock.moduleNs[MODULE].ns)
		eq(Mock.ns.moduleState[MODULE], "version")
		eq(V().Module(), "version")
		isNil(V().view)
		falsy(V().On())
		eq(Mock.ns.moduleState[PLATES], "joined")
	end)
end)

describe("the core without Vigilwarden (unticked in the AddOns list)", function()
	before_boot(without)

	it("loads and works the same, and says the module is missing", function()
		eq(#Mock.errors, 0)
		eq(moduleFiles(), 0)
		isNil(Mock.moduleNs[MODULE])
		isNil(V().view)
		eq(V().Module(), "missing")
		falsy(V().On())
		falsy(C_AddOns.IsAddOnLoaded(MODULE))
		truthy(AzerothThreatwarden:IsEnabled())
		eq(Mock.ns.Plates.Module(), "loaded")
	end)

	it("keeps the settings of the module, through a /reload too", function()
		set("flash.enabled", true)
		Mock.Reload()
		eq(#Mock.errors, 0)
		eq(V().Module(), "missing")
		eq(AzerothThreatwardenDB.settings.vigil.flash.enabled, true)
		falsy(V().PartOn("flash"))
	end)
end)

describe("the shared readings and the parts (M23.5, SPEC-03 §8.5)", function()
	before_boot(function(M) M.features = { vigilwarden = true, cursorthreat = true, featuretoggles = true } end)

	it("asks the scanner again when a part starts or stops, and only then", function()
		local asked = 0
		local plain = Mock.ns.ThreatScanner.SyncReaders
		Mock.ns.ThreatScanner.SyncReaders = function(...) asked = asked + 1 return plain(...) end
		set("cursor.size", 14)
		eq(asked, 0, "nothing started or stopped")
		set("cursor.enabled", true)
		truthy(asked >= 1)
		asked = 0
		set("enabled", false)
		truthy(asked >= 1, "every part stopped")
		Mock.ns.ThreatScanner.SyncReaders = plain
		eq(#Mock.errors, 0)
	end)
end)
