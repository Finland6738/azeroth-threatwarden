-- Core/Init.lua (SPEC-01 §3.1, §11; ARC-01, ARC-04): the addon boots on the mock client, knows whether the client is
-- WoW Forever, follows the combat, answers the Addon Compartment and survives a simulated /reload.

local function A() return AzerothThreatwarden end

describe("loading the addon", function()
	-- without the profiles (M8), which write the live settings of the player's role at login (test_profiles.lua)
	before_boot(function(M) M.features = { profiles = false } end)

	it("boots with no Lua error, with the addon object and its modules", function()
		eq(#Mock.errors, 0)
		notNil(A())
		eq(A(), Mock.ns.addon)
		eq(A().Features, Mock.ns.Features)
		eq(A().L, Mock.ns.L)
		truthy(A():IsEnabled(), "AceAddon enabled it at PLAYER_LOGIN")
		eq(C_AddOns.GetAddOnMetadata("AzerothThreatwarden", "Interface"), "16001")
	end)

	it("loads the libraries and then the addon files in TOC order", function()
		local first
		for i, name in ipairs(Mock.loadedFiles) do
			if not name:find("/Libs/", 1, true) then first = i break end
		end
		truthy(first and first > 1, "the libraries come first")
		local own = {}
		for i = first, #Mock.loadedFiles do own[#own + 1] = Mock.loadedFiles[i] end
		deepEq(own, {
			"AzerothThreatwarden/Core/Bus.lua", "AzerothThreatwarden/Core/Compat.lua",
			"AzerothThreatwarden/Core/TextScript.lua", "AzerothThreatwarden/Core/Locale.lua", "AzerothThreatwarden/Locales/enUS.lua",
			"AzerothThreatwarden/Locales/itIT.lua", "AzerothThreatwarden/Locales/csCZ.lua",
			"AzerothThreatwarden/Locales/daDK.lua", "AzerothThreatwarden/Locales/deDE.lua",
			"AzerothThreatwarden/Locales/elGR.lua", "AzerothThreatwarden/Locales/esES.lua",
			"AzerothThreatwarden/Locales/fiFI.lua", "AzerothThreatwarden/Locales/frFR.lua",
			"AzerothThreatwarden/Locales/huHU.lua", "AzerothThreatwarden/Locales/idID.lua",
			"AzerothThreatwarden/Locales/jaJP.lua", "AzerothThreatwarden/Locales/koKR.lua",
			"AzerothThreatwarden/Locales/nbNO.lua", "AzerothThreatwarden/Locales/nlNL.lua",
			"AzerothThreatwarden/Locales/plPL.lua", "AzerothThreatwarden/Locales/ptBR.lua",
			"AzerothThreatwarden/Locales/roRO.lua", "AzerothThreatwarden/Locales/ruRU.lua",
			"AzerothThreatwarden/Locales/svSE.lua", "AzerothThreatwarden/Locales/trTR.lua",
			"AzerothThreatwarden/Locales/ukUA.lua", "AzerothThreatwarden/Locales/viVN.lua",
			"AzerothThreatwarden/Locales/zhCN.lua", "AzerothThreatwarden/Locales/zhTW.lua",
			"AzerothThreatwarden/Core/Init.lua",
			"AzerothThreatwarden/Core/Features.lua", "AzerothThreatwarden/Core/Work.lua", "AzerothThreatwarden/Core/Scheduler.lua",
			"AzerothThreatwarden/Core/Config.lua", "AzerothThreatwarden/Core/Diagnostics.lua",
			"AzerothThreatwarden/Core/Commands.lua",
			"AzerothThreatwarden/Data/Demo.lua", "AzerothThreatwarden/Core/Demo.lua", "AzerothThreatwarden/Data/TargetTracker.lua",
			"AzerothThreatwarden/Data/ThreatScanner.lua", "AzerothThreatwarden/Data/ThreatCalc.lua",
			"AzerothThreatwarden/Data/ThreatModel.lua", "AzerothThreatwarden/Data/ThreatState.lua",
			"AzerothThreatwarden/Data/ThreatDrop.lua",
			"AzerothThreatwarden/Data/Profiles.lua", "AzerothThreatwarden/Data/Clutter.lua",
			"AzerothThreatwarden/Data/MobRisk.lua", "AzerothThreatwarden/Data/MobTracker.lua", "AzerothThreatwarden/Data/LastFight.lua",
			"AzerothThreatwarden/Data/Plates.lua",
			"AzerothThreatwarden/Data/PreAggro.lua",
			"AzerothThreatwarden/Data/PlateThreat.lua",
			"AzerothThreatwarden/Data/CallIcons.lua", "AzerothThreatwarden/Data/Vigil.lua",
			"AzerothThreatwarden/Data/MouseThreat.lua",
			"AzerothThreatwarden/Data/RangeBands.lua",
			"AzerothThreatwarden/Data/Proximity.lua", "AzerothThreatwarden/Data/LevelColour.lua", "AzerothThreatwarden/Data/Direction.lua",
			"AzerothThreatwarden/Data/GroupRange.lua", "AzerothThreatwarden/Data/ControlNotice.lua",
			"AzerothThreatwarden/Data/PoolWatch.lua",
			"AzerothThreatwarden/Data/Abilities.lua", "AzerothThreatwarden/Data/AbilityBook.lua",
			"AzerothThreatwarden/Data/CastWatch.lua",
			"AzerothThreatwarden/Data/Alerts.lua", "AzerothThreatwarden/Data/CoachSigns.lua", "AzerothThreatwarden/Data/CoachRules.lua",
			"AzerothThreatwarden/Data/Coach.lua", "AzerothThreatwarden/Data/ReportGates.lua", "AzerothThreatwarden/Data/Session.lua", "AzerothThreatwarden/Data/Storage.lua",
			"AzerothThreatwarden/Data/Recorder.lua", "AzerothThreatwarden/Data/ReportsDoor.lua",
			"AzerothThreatwarden/Data/Report.lua", "AzerothThreatwarden/Data/AggroLoss.lua",
			"AzerothThreatwarden/Data/Timeline.lua", "AzerothThreatwarden/Data/Metrics.lua", "AzerothThreatwarden/Data/Compare.lua",
			"AzerothThreatwarden/Data/Export.lua",
			"AzerothThreatwarden/Data/Replay.lua", "AzerothThreatwarden/Data/FeatureToggles.lua", "AzerothThreatwarden/Data/WhatsNew.lua",
			"AzerothThreatwarden/UI/Assets.lua", "AzerothThreatwarden/UI/Theme.lua",
			"AzerothThreatwarden/UI/Motion.lua", "AzerothThreatwarden/UI/Widgets/Core.lua",
			"AzerothThreatwarden/UI/Widgets/Escape.lua",
			"AzerothThreatwarden/UI/Widgets/Controls.lua", "AzerothThreatwarden/UI/Widgets/ThinBar.lua",
			"AzerothThreatwarden/UI/Widgets/Tooltip.lua", "AzerothThreatwarden/UI/Widgets/Threat.lua",
			"AzerothThreatwarden/UI/ReportWords.lua", "AzerothThreatwarden/UI/Shortcuts.lua",
			"AzerothThreatwarden/UI/CoachStrip.lua", "AzerothThreatwarden/UI/PreAggroLine.lua", "AzerothThreatwarden/UI/FocusList.lua",
			"AzerothThreatwarden/UI/ThreatList.lua", "AzerothThreatwarden/UI/RaidOverlay.lua",
			"AzerothThreatwarden/UI/DiagnosticsBox.lua", "AzerothThreatwarden/UI/Window.lua",
			"AzerothThreatwarden/UI/MobWindow.lua", "AzerothThreatwarden/UI/Launcher.lua", "AzerothThreatwarden/UI/Settings.lua", "AzerothThreatwarden/UI/FeaturesPage.lua",
			"AzerothThreatwarden/UI/SettingsWindow.lua",
			"AzerothThreatwarden/UI/ReportsWindow.lua",
			"AzerothThreatwarden/UI/Timeline.lua", "AzerothThreatwarden/UI/ReportsTable.lua",
			"AzerothThreatwarden/UI/Reports.lua",
			"AzerothThreatwarden/UI/Analytics.lua", "AzerothThreatwarden/UI/ExportBox.lua",
			"AzerothThreatwarden/UI/DeleteBox.lua",
			"AzerothThreatwarden/UI/ReplayWindow.lua",
			"AzerothThreatwarden/UI/About.lua", "AzerothThreatwarden/UI/LegendPage.lua",
			-- the module of the drawn plates, after the core (ADR 0026)
			"AzerothThreatwarden_Plateswarden/Module.lua", "AzerothThreatwarden_Plateswarden/UI/PlateParts.lua",
			"AzerothThreatwarden_Plateswarden/UI/PlateThreat.lua",
			"AzerothThreatwarden_Plateswarden/UI/CallIcon.lua", "AzerothThreatwarden_Plateswarden/UI/NearMark.lua",
			"AzerothThreatwarden_Plateswarden/UI/Plates.lua",
			-- the module of the comforts (ADR 0031), refused while its switch is off
			"AzerothThreatwarden_Vigilwarden/Module.lua", "AzerothThreatwarden_Vigilwarden/UI/Vigil.lua",
			"AzerothThreatwarden_Vigilwarden/UI/SettingsWhy.lua",
			"AzerothThreatwarden_Vigilwarden/UI/CursorThreat.lua",
			"AzerothThreatwarden_Vigilwarden/UI/AlertFlash.lua",
			"AzerothThreatwarden_Vigilwarden/UI/VigilPanel.lua",
			"AzerothThreatwarden_Vigilwarden/UI/RestGuard.lua",
			"AzerothThreatwarden_Vigilwarden/UI/VigilTarget.lua",
			"AzerothThreatwarden_Vigilwarden/UI/BehindHint.lua",
			"AzerothThreatwarden_Vigilwarden/UI/GroupRange.lua",
			"AzerothThreatwarden_Vigilwarden/UI/PoolAlert.lua",
		})
	end)

	-- SLASH_ACECONSOLE_<NAME>1 is the name AceConsole gives a command (the client finds commands by global name). The
	-- window has a name so that Esc closes it; LibDBIcon names its minimap button.
	it("defines no global but the addon object, the saved data, the Compartment functions, the commands, the window (ARC-04)",
		function()
		-- the font objects of the theme are named AzerothThreatwardenFont<Id> (ARC-04)
		local names, fonts = {}, 0
		for _, name in ipairs(Mock.NewGlobals()) do
			if name:find("^AzerothThreatwardenFont") then fonts = fonts + 1 else names[#names + 1] = name end
		end
		eq(fonts, 29)
		deepEq(names, {
			"AzerothThreatwarden", "AzerothThreatwardenCharDB", "AzerothThreatwardenDB",
			-- Escape closes one window at a time through this stand-in (M18.11, ADR 0040)
			"AzerothThreatwardenEscape", "AzerothThreatwardenWindow",
			"AzerothThreatwarden_OnAddonCompartmentClick",
			"AzerothThreatwarden_OnAddonCompartmentEnter", "AzerothThreatwarden_OnAddonCompartmentLeave",
			"AzerothThreatwarden_ToggleMute",
			-- the names of the key binding of Bindings.xml, which the client reads by these names (SPEC-04 §1.5)
			"BINDING_HEADER_AZEROTHTHREATWARDEN", "BINDING_NAME_AZEROTHTHREATWARDEN_MUTE",
			"LibDBIcon10_AzerothThreatwarden", "SLASH_ACECONSOLE_ATW1", "SLASH_ACECONSOLE_THREATWARDEN1",
		})
	end)

	it("prints nothing, saves only the defaults of Config and starts no timer at login", function()
		eq(#Mock.output, 0)
		deepEq(AzerothThreatwardenDB, Mock.ns.Config.defaults.account)
		deepEq(AzerothThreatwardenCharDB, Mock.ns.Config.defaults.char)
		eq(Mock.PendingTimers(), 0)
	end)
end)

describe("the Forever check (ARC-01)", function()
	it("is true on the client the project targets", function()
		truthy(A().isForever)
		truthy(A():IsForever())
	end)

	it("is false when the client's project is another one, whatever its interface number", function()
		boot(function() WOW_PROJECT_ID = WOW_PROJECT_MAINLINE end)
		falsy(A().isForever)
	end)

	it("falls back to the interface number when the project constants are missing", function()
		boot(function() WOW_PROJECT_ID, WOW_PROJECT_CAMELOT = nil, nil end)
		truthy(A().isForever, "16001")
		for _, case in ipairs({ { 16000, false }, { 16001, true }, { 19999, true }, { 20000, false }, { 120000, false } }) do
			Mock.client.interface = case[1]
			eq(A():IsForever(), case[2], tostring(case[1]))
		end
	end)

	it("is false when the client cannot say anything", function()
		boot(function()
			WOW_PROJECT_ID, WOW_PROJECT_CAMELOT, GetBuildInfo = nil, nil, nil
		end)
		falsy(A().isForever)
	end)
end)

-- Records what Init raises on Core/Bus.lua, and keeps the real Bus working.
local raised
local function recordBus()
	raised = {}
	Mock.OnFilesLoaded(function()
		Mock.ns.Bus = Mock.ns.Bus or { Emit = function() end }
		local emit = Mock.ns.Bus.Emit
		Mock.ns.Bus.Emit = function(event, ...)
			raised[#raised + 1] = event
			return emit(event, ...)
		end
	end)
end

local function times(event)
	local n = 0
	for _, name in ipairs(raised) do
		if name == event then n = n + 1 end
	end
	return n
end

describe("the lifecycle and combat (SPEC-01 §3.3)", function()
	before_boot(recordBus)

	it("raises ADDON_READY once, at ADDON_LOADED", function()
		eq(times("ADDON_READY"), 1)
	end)

	it("follows PLAYER_REGEN_DISABLED and PLAYER_REGEN_ENABLED", function()
		eq(A().inCombat, false)
		Mock.combat.Enter()
		eq(A().inCombat, true)
		eq(times("COMBAT_STARTED"), 1)
		Mock.combat.Leave()
		eq(A().inCombat, false)
		eq(times("COMBAT_ENDED"), 1)
	end)

	it("runs every OnEnable function, and an error in one does not stop the others", function()
		local ran = {}
		boot(function()
			Mock.OnFilesLoaded(function()
				Mock.ns.OnEnable(function() ran[#ran + 1] = "first" error("boom in OnEnable") end)
				Mock.ns.OnEnable(function() ran[#ran + 1] = "second" end)
			end)
		end)
		deepEq(ran, { "first", "second" })
		eq(#Mock.errors, 1)
		contains(Mock.errors[1].message, "boom in OnEnable")
		Mock.ClearErrors()
	end)
end)

describe("JoinModule and the switch of a module (ADR 0026, SPEC-11 §3.4)", function()
	local FOLDER = "AzerothThreatwarden_Testmodule"
	before_boot(function(M)
		M.OnFilesLoaded(function()
			Mock.ns.MODULES[FOLDER] = 3
			Mock.ns.MODULE_SWITCH[FOLDER] = "testswitch"
		end)
	end)
	local function join(api) return A():JoinModule(FOLDER, api) end
	local function state() return Mock.ns.moduleState[FOLDER] end

	it("refuses it while the switch is off, whatever its version, then joins it once with the switch on", function()
		isNil(join(3))
		eq(state(), "off")
		isNil(join(2))
		eq(state(), "off")
		Mock.ns.Features.testswitch = true
		isNil(join(2))
		eq(state(), "version")
		truthy(join(3) == Mock.ns)
		eq(state(), "joined")
		isNil(join(3))
		Mock.ns.Features.testswitch = false
		isNil(join(3))
		eq(state(), "joined", "a module that joined stays joined")
	end)

	it("asks no switch for a module that has none", function()
		Mock.ns.MODULE_SWITCH[FOLDER] = nil
		truthy(join(3) == Mock.ns)
	end)

	it("knows the modules with a switch: Vigilwarden, the What's new popup and the legend", function()
		Mock.ns.MODULE_SWITCH[FOLDER] = nil
		deepEq(Mock.ns.MODULE_SWITCH, { AzerothThreatwarden_Vigilwarden = "vigilwarden", AzerothThreatwarden_News = "news",
			AzerothThreatwarden_Legend = "legend" })
	end)
end)

describe("debug sections", function()
	it("keeps one section per title, the last function winning", function()
		local count = #A().debugSections
		A():AddDebugSection("One", function() return { "a" } end)
		A():AddDebugSection("One", function() return { "b" } end)
		eq(#A().debugSections, count + 1)
		deepEq(A().debugSections[count + 1].linesFn(), { "b" })
	end)
end)

-- The Addon Compartment functions are tested with the minimap button in test_launcher.lua.

describe("a /reload", function()
	before_boot(function(M)
		M.saved = {
			AzerothThreatwardenDB = { schema = 1, settings = { language = "itIT" }, note = "line one\nline \"two\" è" },
			AzerothThreatwardenCharDB = { schema = 1, ui = { scale = 1.25, locked = true, pos = { -3.5, 12 } } },
		}
	end)

	it("restores both SavedVariables declared in the TOC", function()
		local before, char = AzerothThreatwardenDB, AzerothThreatwardenCharDB
		Mock.Reload()
		eq(#Mock.errors, 0)
		ne(AzerothThreatwardenDB, before, "read back from the disk, not the same table")
		deepEq(AzerothThreatwardenDB, before)
		deepEq(AzerothThreatwardenCharDB, char)
		notNil(Mock.savedText.AzerothThreatwardenDB)
		notNil(Mock.savedText.AzerothThreatwardenCharDB)
	end)

	it("keeps what was written during the session and drops everything else", function()
		AzerothThreatwardenCharDB.ui.scale = 0.8
		A().onlyInMemory = true
		local old = A()
		Mock.Reload()
		eq(AzerothThreatwardenCharDB.ui.scale, 0.8)
		ne(A(), old, "a new Lua state")
		isNil(A().onlyInMemory)
		truthy(A():IsEnabled())
		truthy(A().isForever)
	end)

	it("logs out first, then enters the world as a reload; a new login is an initial one", function()
		local loggedOut = false
		local f = CreateFrame("Frame")
		f:RegisterEvent("PLAYER_LOGOUT")
		f:SetScript("OnEvent", function() loggedOut = true end)
		Mock.Reload()
		truthy(loggedOut, "PLAYER_LOGOUT before the state is rebuilt")
		Mock.Relog(60)
		deepEq(Mock.world.entries, { { true, false }, { false, true }, { true, false } })
	end)

	it("comes back into a fight that was going on, with the client still in combat", function()
		Mock.combat.Enter()
		Mock.Reload()
		truthy(InCombatLockdown())
		truthy(UnitAffectingCombat("player"))
		Mock.combat.Leave()
		eq(A().inCombat, false)
		eq(#Mock.errors, 0)
	end)

	it("can happen twice in a row", function()
		Mock.Reload()
		Mock.Reload()
		eq(#Mock.errors, 0)
		eq(AzerothThreatwardenDB.settings.language, "itIT")
	end)

	it("a logout and a later login keep the data and move the clock", function()
		local t = GetServerTime()
		Mock.Relog(3600)
		eq(GetServerTime(), t + 3600)
		eq(AzerothThreatwardenDB.schema, 9)
		eq(#Mock.errors, 0)
	end)
end)

describe("ENTERING_WORLD (M4.2, SPEC-05 §1.6)", function()
	local seen
	before_boot(function()
		seen = {}
		Mock.OnFilesLoaded(function()
			Mock.ns.Bus.On("ENTERING_WORLD", function(...) seen[#seen + 1] = { n = select("#", ...), ... } end)
		end)
	end)

	it("passes isInitialLogin and isReloadingUi of the game event", function()
		eq(seen[1][1], true)
		eq(seen[1][2], false)
		Mock.Reload()
		-- a new Lua state: the listener of this test is gone, so ask the world what the client sent
		deepEq(Mock.world.entries[#Mock.world.entries], { false, true })
	end)

	it("passes nil for a flag the client does not give or hides", function()
		Mock.Fire("PLAYER_ENTERING_WORLD", nil, Mock.Secret("boolean"))
		local last = seen[#seen]
		isNil(last[1])
		isNil(last[2])
		eq(#Mock.errors, 0)
	end)
end)
