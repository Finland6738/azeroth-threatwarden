-- ReportsDoor: the one way from the core to the reports, the replay and the charts. Lua 5.1; no game API is named (ARC-02).
-- Threatwarden's own (M27.1, ADR 0043).
--
-- The core records the fights and keeps them without the reports. What shows them is asked for here, and only when the
-- player opens it.
--
--   ReportsDoor.Load()   the reports are there: true, else false
--
-- Bus: listens REPLAY_REQUESTED(id, t, lossT, lossU) and opens the replay window.
local _, ns = ...

local Door = {}
ns.ReportsDoor, ns.modules.ReportsDoor = Door, Door

function Door.Load() return ns.Reports ~= nil end

if ns.Bus then
	ns.Bus.On("REPLAY_REQUESTED", function(id, t, lossT, lossU)
		if Door.Load() then ns.ReplayWindow.Open(id, t, lossT, lossU) end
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
