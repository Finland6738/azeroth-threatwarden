-- ReportWords: the few words about the recordings that the core says without the reports: how much they take, when one was
-- made, why there is none. Lua 5.1; no game API is named (ARC-02). Threatwarden's own, from UI/Reports.lua (M27.1).
--
-- The Settings window, the question before a deletion and the menu of the minimap button say them whether or not the
-- reports were ever opened (ADR 0043).
--
--   ReportWords.SizeText(kb) / UsageText(usage) / DateText(started)
--   ReportWords.EmptyReason()   why nothing is recorded, nil when there is no reason
local _, ns = ...

local L, Compat = ns.L, ns.Compat
local floor = math.floor

local Words = {}
ns.ReportWords, ns.modules.ReportWords = Words, Words

local function config() return ns.Config end

-- "640 KB", "2 MB", "1.5 MB"
function Words.SizeText(kb)
	if kb >= 1024 then
		local mb = kb / 1024
		if mb == floor(mb) then return L.REPORTS_MB_WHOLE:format(mb) end
		return L.REPORTS_MB:format(mb)
	end
	return L.REPORTS_KB:format(floor(kb + 0.5))
end

function Words.UsageText(usage)
	local count = usage.count == 1 and L.REPORTS_COUNT_ONE or L.REPORTS_COUNT:format(usage.count)
	return L.REPORTS_USAGE:format(count, Words.SizeText(usage.bytes / 1024), Words.SizeText(usage.maxKB))
end

-- Why the list is empty: the data are read-only, recording is off, or it only starts in a group or an instance.
function Words.EmptyReason()
	if config() ~= nil and config():IsReadOnly("account") then return L.REPORTS_EMPTY_READ_ONLY end
	local on = ns.Features ~= nil and ns.Features.On("recording")
	if not on or config():Get("account.settings.recording.enabled") ~= true then return L.REPORTS_EMPTY_OFF end
	if ns.addon and ns.addon.isForever == false then return L.REPORTS_EMPTY_CLIENT end
	local when = config():Get("account.settings.recording.when")
	if when == "group" then return L.REPORTS_EMPTY_GROUP end
	if when == "instance" then return L.REPORTS_EMPTY_INSTANCE end
	return nil
end

-- The day and the hour of a recording, as the language writes them.
function Words.DateText(started)
	-- the locale writes the strftime fields as {Y}, {m}...: a % there would be a placeholder (ADR 0009)
	local pattern = L.REPORTS_DATE_FORMAT:gsub("{(%a)}", "%%%1")
	return Compat.DateText(pattern, started) or L.REPORTS_DATE_UNKNOWN
end
