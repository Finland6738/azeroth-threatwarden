-- ReportsDoor: the one way from the core to the reports, the replay and the charts. Lua 5.1; no game API is named (ARC-02).
-- Threatwarden's own (M27.1, ADR 0043).
--
-- The core records the fights and keeps them without the reports. What shows them (the reports, the replay, the timeline, the
-- analytics, the export) is in a folder of its own, AzerothThreatwarden_Reports, that the game does not load at the login
-- (## LoadOnDemand): it is loaded here the first time the player opens one, in a fight too. At the login the reports cost
-- this file only (the memory limit of Tests/long/test_memory.lua). Unticked, missing or of another version: a sentence says
-- what to do, and the recording goes on.
--
--   ReportsDoor.Load()   the reports are there: true; else false, with the reason said to the player
--
-- Bus: listens REPLAY_REQUESTED(id, t, lossT, lossU) and opens the replay window.
local _, ns = ...

local Door = {}
ns.ReportsDoor, ns.modules.ReportsDoor = Door, Door

local L, Compat = ns.L, ns.Compat

Door.MODULE = "AzerothThreatwarden_Reports"
Door.MODULE_TITLE = "Azeroth Threatwarden: Reports"
Door.MODULE_API = 1   -- the version of the interface with the folder (Module.lua's API)
ns.MODULES[Door.MODULE] = Door.MODULE_API

-- The client's word of LoadAddOn or "version" -> the key of the sentence; anything else: REPORTS_WHY_FAILED.
local WHY = { MISSING = "NEWS_WHY_MISSING", DISABLED = "NEWS_WHY_DISABLED", version = "CMD_VW_VERSION" }

-- The first and the last file that the core opens: a folder that stopped halfway is not there.
local function there() return ns.Reports ~= nil and ns.ReplayWindow ~= nil end

function Door.Load()
	if there() then return true end
	local _, why = Compat.LoadAddon(Door.MODULE)
	if there() then return true end
	if ns.moduleState[Door.MODULE] == "version" then why = "version" end
	if ns.addon then ns.addon:Print(L[WHY[why or ""] or "REPORTS_WHY_FAILED"]:format(Door.MODULE_TITLE)) end
	return false
end

local function replayOn()
	local F, G = ns.Features, ns.ReportGates
	return F ~= nil and F.On("replay") and F.On("timeline") and (G == nil or G.On("replay"))
end

if ns.Bus then
	ns.Bus.On("REPLAY_REQUESTED", function(id, t, lossT, lossU)
		if replayOn() and Door.Load() then ns.ReplayWindow.Open(id, t, lossT, lossU) end
	end)
end

-- The sections of /atw debug stay in their place, after Recording, whether the reports are loaded or not.
local SECTIONS = { { "Timeline and replay", "Timeline" }, { "Analytics and export", "Metrics" } }
local function addSections()
	if not ns.addon or not ns.addon.AddDebugSection then return end
	for _, section in ipairs(SECTIONS) do
		local module = section[2]
		ns.addon:AddDebugSection(section[1], function()
			if ns[module] then return ns[module].DebugLines() end
			return { "not opened since the login" }
		end)
	end
end
if ns.OnEnable then ns.OnEnable(addSections) else addSections() end
