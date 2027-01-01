-- ReportGates: the player's choice for the Reports family, kept (M23.4b, SPEC-03 §8.5). Lua 5.1. Threatwarden's own.
-- No frame, no game event, no game API, no tick.
--
-- The six functions of the family (the reports, the *Aggro lost* card, the timeline, the replay, Analytics, the export)
-- live in many files that need the same six answers, so they are kept in one place and asked again only when a setting
-- that concerns them changes (the paths of Data/FeatureToggles.lua, what each one needs included). Each file keeps its
-- own developer switch beside them: with `featuretoggles` off every answer here is true and the addon is as before.
--
--   On(id)            the player lets it work (true with the switch `featuretoggles` off)
--   PlayerOff(id)     nil, or the id of the function the player turned off that stops `id` (itself or one it needs):
--                     what /atw and the menus name in CMD_FEATURE_OFF
--   Watch(fn)         fn(changed) after the answers change, `changed` = { id = true }; in the order of the registrations,
--                     which is that of the TOC: the data forget what they made before the views draw again (those of the
--                     folder of the reports come after the core's, in the order of its own TOC, M27.2)
--
-- A change is found at the first CONFIG_CHANGED that concerns the family: in a batch (a *Reset settings*) every value is
-- already stored then, so the work is done once. A watcher does no drawing of more than what is on show.
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local ReportGates = {}
ns.ReportGates, ns.modules.ReportGates = ReportGates, ReportGates

local ipairs = ipairs

ReportGates.IDS = { "reports", "aggroLost", "timeline", "replay", "analytics", "export" }

local kept = {}             -- id -> the answer, once the saved data are loaded
local loaded = false
local paths                 -- the settings that can change an answer, made at the first change asked about
local watchers = {}

local function ask(id)
	local FT = ns.FeatureToggles
	if not FT or not FT.Active() then return true end
	return FT.IsOn(id)
end

function ReportGates.On(id)
	local on = kept[id]
	if on ~= nil then return on end
	on = ask(id)
	if loaded then kept[id] = on end      -- before that the saved choice is not there yet
	return on
end

function ReportGates.PlayerOff(id)
	local FT = ns.FeatureToggles
	if not FT or ReportGates.On(id) then return nil end
	if not FT.Wanted(id) then return id end
	for _, need in ipairs(FT.Get(id).needs) do
		if not FT.Wanted(need) then return need end
	end
	return nil                             -- off for another cause than a choice (not in this version)
end

function ReportGates.Watch(fn)
	watchers[#watchers + 1] = fn
end

local function readAll()
	local changed
	for _, id in ipairs(ReportGates.IDS) do
		local on = ask(id)
		if kept[id] ~= nil and kept[id] ~= on then
			changed = changed or {}
			changed[id] = true
		end
		kept[id] = on
	end
	if not changed then return end
	for _, fn in ipairs(watchers) do fn(changed) end
end

if ns.Bus then
	ns.Bus.On("CONFIG_LOADED", function()
		loaded = true
		readAll()
	end)
	ns.Bus.On("CONFIG_CHANGED", function(path)
		local FT = ns.FeatureToggles
		if not loaded or not FT then return end
		paths = paths or FT.Paths(ReportGates.IDS)
		if paths[path] then readAll() end
	end)
end

if ns.addon then ns.addon.ReportGates = ReportGates end
