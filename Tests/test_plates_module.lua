-- Plateswarden as its own addon (ADR 0026, SPEC-10 §4.5; M14.6b): the drawn plates are the module
-- AzerothThreatwarden_Plateswarden, loaded after the core. The module joins the core's namespace once and registers its
-- view with the registry; one of another version is refused and does nothing; without it (unticked in the AddOns list)
-- the core loads, the registry still serves the pre-aggro, the game's plates are never touched and /atw pw says how to
-- enable it; with it loaded, on and off follow SPEC-10 §4.4 without a /reload.

local MODULE = "AzerothThreatwarden_Plateswarden"
local TITLE = "Azeroth Threatwarden: Plateswarden"

local function R() return Mock.ns.Plates end
local function V() return Mock.ns.PlateFrames end

local function world(M)
	M.units.Add("orc", { name = "Orc Grunt", hostile = true })
	M.units.Add("wolf", { name = "Wolf", hostile = true })
	M.units.Add("guard", { name = "Guard", isPlayer = false })
end

local function on(M)
	world(M)
	M.features = { plates = true }
end

local function without(M)
	on(M)
	M.addons = { [MODULE] = false }
end

local function show(token, key) return Mock.plates.Show(token, key) end
local function alphaOf(plate) return rawget(rawget(plate, "UnitFrame"), "_alpha") end
local function setting(key, value)
	local db = Mock.ns.Config.db.account.settings
	db.plates = db.plates or {}
	db.plates[key] = value
	Mock.ns.Bus.Emit("CONFIG_CHANGED", "account.settings.plates." .. key)
end

local function run(line)
	Mock.ClearOutput()
	truthy(Mock.Slash(line), line .. " is not a command")
	eq(#Mock.errors, 0, line)
	return Mock.PlainOutput()
end

local function moduleFiles()
	local n = 0
	for _, name in ipairs(Mock.loadedFiles) do
		if name:find("^" .. MODULE .. "/") then n = n + 1 end
	end
	return n
end

describe("the module joins the core (ADR 0026)", function()
	before_boot(on)

	it("loads after the core, joins its namespace once and registers its view", function()
		eq(#Mock.errors, 0)
		eq(moduleFiles(), 6, "Module.lua, UI/PlateParts.lua, UI/PlateThreat.lua, UI/CallIcon.lua, UI/NearMark.lua, UI/Plates.lua")
		truthy(Mock.moduleNs[MODULE].ns == Mock.ns, "the core's private namespace, kept in the module's own table")
		eq(Mock.ns.moduleState[MODULE], "joined")
		truthy(R().view == V())
		eq(R().Module(), "loaded")
		truthy(C_AddOns.IsAddOnLoaded(MODULE))
		eq(R().MODULE, MODULE)
		eq(R().MODULE_TITLE, TITLE)
		truthy(V().Active(), "the switch is on in this test")
	end)

	it("speaks version 3 of the interface: the module draws from ns.PlateThreat and listens to the mark (M21.6)", function()
		eq(R().MODULE_API, 3)
		eq(Mock.ns.MODULES[MODULE], 3)
		local source = Mock.ReadSource(MODULE .. "/Module.lua")
		contains(source, "local API = 3")
		notNil(Mock.moduleNs[MODULE].ns.PlateBadges, "UI/PlateThreat.lua ran")
		notNil(Mock.moduleNs[MODULE].ns.NearMark, "UI/NearMark.lua ran")
	end)

	it("refuses the module of the version before, whose plates could not be drawn", function()
		Mock.ns.moduleState[MODULE] = nil
		isNil(AzerothThreatwarden:JoinModule(MODULE, 2))
		eq(Mock.ns.moduleState[MODULE], "version")
	end)

	it("refuses a second join, a folder it does not know and a second view", function()
		isNil(AzerothThreatwarden:JoinModule(MODULE, R().MODULE_API))
		isNil(AzerothThreatwarden:JoinModule("SomeOtherAddon", 1))
		isNil(AzerothThreatwarden:JoinModule(nil, 1))
		falsy(R().RegisterView({ Refresh = function() end, Active = function() return false end }))
		falsy(R().RegisterView("view"))
		truthy(R().view == V())
	end)

	it("defines no global of its own: the same globals as the core alone", function()
		local with = Mock.NewGlobals()
		T.boot(function(M) M.addons = { [MODULE] = false } end)
		eq(moduleFiles(), 0)
		deepEq(with, Mock.NewGlobals())
	end)

	it("keeps the plates' settings in the core's saved data: off and on survive a /reload", function()
		setting("enabled", false)
		falsy(V().Active())
		Mock.Reload()
		eq(Mock.ns.Config.db.account.settings.plates.enabled, false)
		falsy(V().Active())
		eq(R().Module(), "loaded")
		setting("enabled", true)
		truthy(V().Active())
	end)
end)

describe("a module of another version (ADR 0026)", function()
	before_boot(function(M)
		on(M)
		M.OnFilesLoaded(function() Mock.ns.MODULES[MODULE] = 4 end)   -- the core offers another interface
	end)

	it("is refused: none of its files runs and the game's plates are never touched", function()
		eq(#Mock.errors, 0)
		eq(moduleFiles(), 6, "loaded by the client")
		isNil(Mock.moduleNs[MODULE].ns)
		eq(Mock.ns.moduleState[MODULE], "version")
		eq(R().Module(), "version")
		isNil(V(), "UI/Plates.lua stopped at its first lines")
		isNil(Mock.ns.PlateParts)
		local plate = show("nameplate1", "orc")
		falsy(R().Wanted("plates"))
		eq(alphaOf(plate), 1)
		deepEq(Mock.plates.Touches(), {}, "no touch at all")
	end)

	it("/atw pw says so", function()
		contains(run("/atw pw"), '"' .. TITLE .. '" comes from another version of Azeroth Threatwarden.')
	end)
end)

describe("the core without the module (unticked in the AddOns list)", function()
	before_boot(without)

	it("loads and works with no file of the module and no view", function()
		eq(#Mock.errors, 0)
		eq(moduleFiles(), 0)
		isNil(Mock.moduleNs[MODULE])
		isNil(V())
		isNil(R().view)
		eq(R().Module(), "missing")
		falsy(C_AddOns.IsAddOnLoaded(MODULE))
		truthy(AzerothThreatwarden:IsEnabled())
	end)

	it("never touches the game's plates, even with the switch on", function()
		local a, b = show("nameplate1", "orc"), show("nameplate2", "guard")
		falsy(R().Wanted("plates"))
		falsy(R().Want("plates", true), "the consumer `plates` is refused without the view")
		falsy(R().Wanted("plates"))
		falsy(R().running)
		for _, event in ipairs(R().DISPLAY_EVENTS) do falsy(R().registered[event], event) end
		for _, event in ipairs(R().CAST_EVENTS) do falsy(R().registered[event], event) end
		eq(alphaOf(a), 1)
		eq(alphaOf(b), 1)
		deepEq(Mock.plates.Touches(), {}, "no touch at all")
		eq(Mock.Listeners("ADDON_ACTION_BLOCKED"), 0)
	end)

	it("keeps the registry for the pre-aggro, without display events", function()
		truthy(R().Want("preaggro", true))
		show("nameplate1", "orc")
		show("nameplate2", "guard")
		eq(R().Entry("nameplate1").kind, "enemy")
		eq(R().Count("enemy"), 1)
		for _, event in ipairs(R().DISPLAY_EVENTS) do falsy(R().registered[event], event) end
		deepEq(Mock.plates.Touches(), {}, "no touch at all")
	end)

	it("/atw pw says the module is not enabled and how to enable it", function()
		contains(run("/atw pw"), 'Plateswarden is not enabled. Tick "' .. TITLE
			.. '" in the game\'s AddOns list, then type /reload.')
		contains(run("/atw help"), "/atw pw - ")
	end)

	it("/atw pw answers in Italian", function()
		T.boot(function(M) M.player.locale = "itIT" end)
		contains(run("/atw pw"), 'Plateswarden non è abilitato. Metti la spunta a "' .. TITLE .. '"')
	end)

	it("says it in /atw debug", function()
		contains(Mock.ns.Diagnostics.Report(), "Nameplates: on · module missing · consumers none")
	end)

	it("reads no threat for the plates, asks no GUID and registers nothing, even with `platethreat` (PT-07)", function()
		local F = Mock.ns.Features
		F.platethreat = true
		Mock.ns.PlateThreat.Enable()
		local pull = Fight.new{
			player = { class = "MAGE", role = "DAMAGER" },
			party = { { key = "tank", role = "TANK" } },
			mobs = { { key = "boss", tokens = { "target" } } },
		}
		pull:start():threat("boss", "tank", 1000):threat("orc", "tank", 1000):threat("orc", "player", 500)
		show("nameplate2", "orc")
		Mock.Advance(3)
		local PT = Mock.ns.PlateThreat
		falsy(PT.active)
		eq(PT.Gate(), "module missing")
		eq(PT.stats.reads, 0)
		eq(PT.stats.guids, 0)
		falsy(PT.registered)
		isNil(Mock.ns.ThreatScanner.consumers.plates)
		falsy(Mock.ns.Scheduler.IsRunning(PT.TICK))
		contains(Mock.ns.Diagnostics.Report(), "plate threat: off (module missing)")
		F.platethreat = false
	end)

	it("stays without it through a /reload", function()
		Mock.Reload()
		eq(#Mock.errors, 0)
		eq(moduleFiles(), 0)
		eq(R().Module(), "missing")
	end)
end)

describe("/atw pw with the module loaded (SPEC-10 §10)", function()
	it("says when it arrives with the switch off, and is not in help", function()
		T.boot(world)
		contains(run("/atw pw"), "This arrives in a later version.")
		falsy(run("/atw help"):find("/atw pw", 1, true))
		eq(R().Module(), "loaded")
		falsy(V().enabled, "off, the module does nothing even if loaded")
		eq(V().stats.made, 0)
	end)

	it("turns them off and on, with or without a word, and says what they are now", function()
		T.boot(on)
		local a = show("nameplate1", "orc")
		contains(run("/atw pw"), "Plateswarden is off: the enemy nameplates are the game's.")
		eq(Mock.ns.Config:Get("account.settings.plates.enabled"), false)
		eq(alphaOf(a), 1)
		contains(run("/atw pw"), "Plateswarden is on: the enemy nameplates are the addon's.")
		eq(alphaOf(a), 0)
		contains(run("/atw pw off"), "Plateswarden is off")
		contains(run("/atw pw OFF"), "Plateswarden is off")
		contains(run("/atw pw on"), "Plateswarden is on")
		eq(Mock.ns.Config:Get("account.settings.plates.enabled"), true)
		contains(run("/atw pw dance"), "Type /atw pw, /atw pw on or /atw pw off.")
		eq(Mock.ns.Config:Get("account.settings.plates.enabled"), true)
	end)

	it("says another addon stops them; a bare command then changes nothing", function()
		T.boot(function(M)
			on(M)
			M.plates.LoadAddon("Plater")
		end)
		contains(run("/atw pw"), "Plateswarden is off: Plater draws the nameplates.")
		eq(Mock.ns.Config:Get("account.settings.plates.enabled"), true)
		contains(run("/atw pw off"), "Plateswarden is off: Plater draws the nameplates.")
		eq(Mock.ns.Config:Get("account.settings.plates.enabled"), false)
	end)

	it("answers in Italian, keeps its setting through /reload and writes nothing without the module", function()
		T.boot(function(M)
			on(M)
			M.player.locale = "itIT"
		end)
		contains(run("/atw pw off"), "Plateswarden è spento: le targhe dei nemici sono quelle del gioco.")
		Mock.Reload()
		falsy(V().Active())
		contains(run("/atw pw"), "Plateswarden è attivo")
		T.boot(without)
		run("/atw pw off")
		eq(Mock.ns.Config:Get("account.settings.plates.enabled"), true)
	end)
end)

describe("on and off with the module loaded (SPEC-10 §4.4)", function()
	before_boot(on)

	it("off hides our frames, gives the game's plates back at once and unregisters the events, no /reload", function()
		local a, b = show("nameplate1", "orc"), show("nameplate2", "wolf")
		eq(alphaOf(a), 0)
		truthy(V().FrameOf(a):IsShown())
		Mock.combat.Enter()
		setting("enabled", false)
		falsy(V().Active())
		eq(alphaOf(a), 1)
		eq(alphaOf(b), 1)
		falsy(V().FrameOf(a):IsShown())
		falsy(V().FrameOf(b):IsShown())
		falsy(R().Wanted("plates"))
		for _, event in ipairs(R().DISPLAY_EVENTS) do falsy(R().registered[event], event) end
		for _, event in ipairs(R().CAST_EVENTS) do falsy(R().registered[event], event) end
		setting("enabled", true)
		truthy(V().Active())
		eq(alphaOf(a), 0)
		truthy(V().FrameOf(b):IsShown())
		Mock.combat.Leave()
		eq(#Mock.errors, 0)
	end)
end)

describe("the player's switch *Your threat on the nameplates* (M23.5, SPEC-03 §8.5)", function()
	local KEY = "account.settings.features.plateThreat"
	before_boot(function(M)
		world(M)
		M.features = { plates = true, platethreat = true, featuretoggles = true }
	end)

	it("off keeps our plates and reads nothing for them, saying why; the choice stays through /reload", function()
		local a = show("nameplate1", "orc")
		truthy(Mock.ns.Config:Set(KEY, false))
		truthy(V().Active())
		eq(alphaOf(a), 0, "our plate is still drawn")
		local pull = Fight.new{ player = { class = "MAGE", role = "DAMAGER" }, mobs = { { key = "boss", tokens = { "target" } } } }
		pull:start():threat("boss", "player", 500)
		Mock.Advance(2)
		local PT = Mock.ns.PlateThreat
		falsy(PT.active)
		eq(PT.Gate(), "features")
		eq(PT.stats.reads, 0)
		isNil(Mock.ns.ThreatScanner.consumers.plates)
		falsy(Mock.ns.Scheduler.IsRunning(PT.TICK))
		contains(Mock.ns.Diagnostics.Report(), "plate threat: off (features)")
		Mock.Reload()
		eq(Mock.ns.PlateThreat.Gate(), "features")
		truthy(Mock.ns.Config:Set(KEY, true))
		truthy(Mock.ns.PlateThreat.Gate() ~= "features")
		eq(#Mock.errors, 0)
	end)

	it("does not count without the Features page", function()
		boot(function(M)
			M.features = { plates = true, platethreat = true, featuretoggles = false }
		end)
		truthy(Mock.ns.Config:Set(KEY, false))
		truthy(Mock.ns.PlateThreat.Gate() ~= "features")
	end)
end)
