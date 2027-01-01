-- ReportBuild: the whole report of a recording as a job, kept until it changes, and its words. Lua 5.1; no game API is named
-- (ARC-02). Threatwarden's own, from Data/Report.lua of the core (M27.3, ADR 0043).
--
-- The core computes the cells (Report.Compute, for the summary kept with each recording too); only what shows a report
-- needs the rest, so it is here and is added to the core's table:
--
--   Report.Build(id, done)                  the report of a stored recording: done(report) or done(nil, why)
--   Report.Cached()                         the last one built, nil without one
--   Report.CellText(report, cell) ...       the words of the report, for the Reports window (M4.5)
local ns = select(2, ...).ns
if not ns then return end   -- refused by the core (Module.lua)

local Report, Storage = ns.Report, ns.Storage
local type, ipairs, min, concat = type, ipairs, math.min, table.concat

local cache = { s = nil, report = nil }

local function on()
	local F = ns.Features
	local G = ns.ReportGates
	return F ~= nil and F.On("reports") and (G == nil or G.On("reports"))
end

---------------------------------------------------------------------------------------------------------------------
-- Building as a job (§3.4, Core/Work.lua)
---------------------------------------------------------------------------------------------------------------------
function Report.Build(id, done)
	if not on() then done(nil, "off") return end
	local s = Storage.Get(id)
	if s and cache.s == s then done(cache.report) return end

	local card      -- what /atw debug says of the *Aggro lost* card, kept when the report is given
	ns.Work.Build(id, { on = on, compute = function(session, d, step)
		local AggroLoss, ThreatDrop = ns.AggroLoss, ns.ThreatDrop
		local losses = AggroLoss ~= nil and AggroLoss.On()
		local hooks = losses and AggroLoss.Hooks() or nil
		local drops = ThreatDrop ~= nil and ThreatDrop.On()
		if drops then hooks = ThreatDrop.ReportHooks(hooks, session) end
		local result, acc = Report.Compute(session, d, step, hooks)
		if drops then result.drops = ThreatDrop.ReportDrops(acc, hooks, step) end
		if losses then
			local from, first = ns.Work.Spent()
			result.aggroLost = AggroLoss.Compute(session, d, result, step, acc)   -- the same decoding and walk (§11.10)
			local to, last = ns.Work.Spent()
			card = { losses = #result.aggroLost.list, ms = from and to - from, frames = last - first + 1 }
		end
		return result
	end, done = function(report, why, text)
		if report then
			if card then ns.AggroLoss.stats = card end
			cache.s, cache.report = s, report
		elseif text then
			Report.lastError = text
		end
		done(report, why)
	end })
end

function Report.Cached() return cache.report end

-- A report made with other parts than the player wants now (the losses of *Aggro lost*) is made again (M23.4b).
if ns.ReportGates then
	ns.ReportGates.Watch(function() cache.s, cache.report = nil, nil end)
end

if ns.Bus then
	ns.Bus.On("SESSIONS_CHANGED", function()
		if cache.s and Storage.Get(cache.report.id) ~= cache.s then cache.s, cache.report = nil, nil end
	end)
end

---------------------------------------------------------------------------------------------------------------------
-- Words (SPEC-04 §2.4, ADR 0009): what the Reports window and the notice write. No cause, no ability, no hypothesis.
---------------------------------------------------------------------------------------------------------------------
local STATUS_KEY = { na = "REPORT_NA", insufficient = "REPORT_INSUFFICIENT", unknown = "REPORT_UNKNOWN" }
Report.REASON_KEYS = {
	secret = "REPORT_WHY_SECRET", missing = "REPORT_WHY_MISSING", error = "REPORT_WHY_ERROR",
	["no-unit"] = "REPORT_WHY_NO_UNIT", other = "REPORT_WHY_OTHER", stale = "REPORT_WHY_STALE",
	["state-only"] = "REPORT_WHY_STATE_ONLY", ["few-rows"] = "REPORT_WHY_FEW_ROWS",
	["few-values"] = "REPORT_WHY_FEW_VALUES", ["little-known"] = "REPORT_WHY_LITTLE_KNOWN",
	["no-ticks"] = "REPORT_WHY_NO_TICKS", ["no-mob"] = "REPORT_WHY_NO_MOB", name = "REPORT_WHY_NAME",
}
Report.METRIC_KEYS = {
	duration = "REPORT_METRIC_DURATION", mob = "REPORT_METRIC_MOB", tanks = "REPORT_METRIC_TANKS",
	tankChanges = "REPORT_METRIC_TANK_CHANGES", aggroLosses = "REPORT_METRIC_AGGRO_LOSSES",
	quality = "REPORT_METRIC_QUALITY", deaths = "REPORT_METRIC_DEATHS", alerts = "REPORT_METRIC_ALERTS",
	warningCross = "REPORT_METRIC_WARNING_CROSS", dangerCross = "REPORT_METRIC_DANGER_CROSS",
	warningTime = "REPORT_METRIC_WARNING_TIME", dangerTime = "REPORT_METRIC_DANGER_TIME",
	maxPct = "REPORT_METRIC_MAX", aggro = "REPORT_METRIC_AGGRO",
	drops = "REPORT_METRIC_DROPS",      -- M12.4: report.drops and its unit cells (SPEC-04 §8.7), the rows of UI/Reports.lua
}
local BASIS_KEY = { thresholds = "REPORT_BASIS_THRESHOLDS", game = "REPORT_BASIS_GAME", mixed = "REPORT_BASIS_MIXED" }
local ENDED_KEY = { reload = "REPORT_ENDED_RELOAD", login = "REPORT_ENDED_LOGIN" }
local ENCOUNTER_KEY = { started = "REPORT_ENCOUNTER_STARTED", success = "REPORT_ENCOUNTER_SUCCESS",
	failed = "REPORT_ENCOUNTER_FAILED", ended = "REPORT_ENCOUNTER_ENDED" }
local CLASS_KEY = { elite = "MON_CLASS_ELITE", rare = "MON_CLASS_RARE", rareelite = "MON_CLASS_RAREELITE",
	worldboss = "MON_CLASS_BOSS" }

-- "12.5 s"
function Report.Seconds(tenths)
	return ns.L.REPORT_SECONDS:format((tenths or 0) / 10)
end

function Report.UnitName(report, index)
	for _, u in ipairs(report.units) do
		if u.index == index then
			if type(u.name) == "string" and u.name ~= "" then return u.name end
			return u.token or ns.L.REPORT_UNKNOWN
		end
	end
	return ns.L.REPORT_UNKNOWN
end

function Report.MobName(report, index)
	local mob = report.mobs[index or 0]
	if mob and type(mob.name) == "string" and mob.name ~= "" then return mob.name end
	return ns.L.MON_UNKNOWN_MOB
end

-- The reason of a cell for its tooltip, nil without one.
function Report.ReasonText(reason)
	local key = Report.REASON_KEYS[reason or ""]
	return key and ns.L[key] or nil
end

-- The basis of a state metric ("game states", or the thresholds the report was recorded with).
function Report.BasisText(report, basis)
	local key = BASIS_KEY[basis or ""]
	if not key then return nil end
	if basis == "game" then return ns.L[key] end
	return ns.L[key]:format(report.rec.warning or 0, report.rec.danger or 0)
end

local function atLeast(text, lower)
	if lower then return ns.L.REPORT_AT_LEAST:format(text) end
	return text
end

local function list(lines, empty)
	if #lines == 0 then return ns.L[empty] end
	return concat(lines, "\n")
end

local words = {}

function words.duration(report, c)
	local L, v = ns.L, c.value
	local parts = { atLeast(Report.Time(v.dur), c.lower) }
	if v.fight then parts[#parts + 1] = L.REPORT_IN_COMBAT:format(atLeast(Report.Time(v.fight), c.lower)) end
	if v.pulls > 1 then parts[#parts + 1] = L.REPORT_PULLS:format(v.pulls) end
	return concat(parts, " · ")
end

function words.mob(report, c)
	local L, v = ns.L, c.value
	local parts = { Report.MobName(report, v.index) }
	if CLASS_KEY[v.class or ""] then parts[#parts + 1] = L[CLASS_KEY[v.class]] end
	if v.others == 1 then parts[#parts + 1] = L.REPORT_OTHER_MOB
	elseif v.others > 1 then parts[#parts + 1] = L.REPORT_OTHER_MOBS:format(v.others) end
	if ENCOUNTER_KEY[v.encounter or ""] then parts[#parts + 1] = L[ENCOUNTER_KEY[v.encounter]] end
	return concat(parts, " · ")
end

function words.tanks(report, c)
	local L, lines = ns.L, {}
	for _, h in ipairs(c.value) do
		local line = L.REPORT_HELD:format(Report.UnitName(report, h.unit), atLeast(Report.Seconds(h.held), h.lower))
		if h.designated then line = L.REPORT_DESIGNATED:format(line) end
		lines[#lines + 1] = line
	end
	return list(lines, "REPORT_NO_HOLDER")
end

function words.tankChanges(report, c)
	local L, lines = ns.L, {}
	for _, e in ipairs(c.value) do
		lines[#lines + 1] = L.REPORT_TANK_CHANGE:format(Report.Time(e.t), Report.UnitName(report, e.from),
			Report.UnitName(report, e.to))
	end
	return list(lines, "REPORT_NO_TANK_CHANGE")
end

function words.aggroLosses(report, c)
	local L, lines = ns.L, {}
	for _, e in ipairs(c.value) do
		local line
		if e.from then
			line = L.REPORT_AGGRO_FROM:format(Report.Time(e.t), Report.UnitName(report, e.to),
				Report.UnitName(report, e.from))
		else
			line = L.REPORT_AGGRO:format(Report.Time(e.t), Report.UnitName(report, e.to))
		end
		if e.points then line = L.REPORT_WITH_POINTS:format(line, L.REPORT_POINTS:format(e.points)) end
		lines[#lines + 1] = line
	end
	return list(lines, "REPORT_NO_AGGRO_LOSS")
end

function words.quality(_, c)
	local L, v = ns.L, c.value
	local lines = { L.REPORT_QUALITY:format(v.values, v.state, v.unknown) }
	if (v.noneTime or 0) > 0 then lines[#lines + 1] = L.REPORT_GAP_NONE:format(Report.Seconds(v.noneTime)) end
	if (v.noMobTime or 0) > 0 then lines[#lines + 1] = L.REPORT_GAP_NO_MOB:format(Report.Seconds(v.noMobTime)) end
	if (v.gapTime or 0) > 0 then lines[#lines + 1] = L.REPORT_GAP_TICK:format(Report.Seconds(v.gapTime)) end
	return concat(lines, "\n")
end

function words.deaths(report, c)
	local L, lines = ns.L, {}
	for _, e in ipairs(c.value) do
		local name = e.unit and Report.UnitName(report, e.unit) or Report.MobName(report, e.mob)
		lines[#lines + 1] = L.REPORT_DEATH:format(Report.Time(e.t), name)
	end
	return list(lines, "REPORT_NO_DEATH")
end

function words.alerts(_, c)
	local L, v = ns.L, c.value
	if v.count == 0 then return L.REPORT_NO_ALERT end
	local lines = { L.REPORT_ALERT_TOTAL:format(v.count, v.muted) }
	for _, kind in ipairs(Report.ALERT_ORDER) do
		if v.kinds[kind] then
			lines[#lines + 1] = L.REPORT_ALERT_KIND:format(L["REPORT_ALERT_" .. kind:upper()], v.kinds[kind])
		end
	end
	return concat(lines, "\n")
end

-- The percentage drops (M12.4, SPEC-04 §8.7): a calculated fact, never its reading. The session's cell (it has `units`)
-- names the unit of each drop, a unit's does not; at most DROPS_SHOWN lines, then how many more.
Report.DROPS_SHOWN = 6
function words.drops(report, c)
	local L = ns.L
	if (c.value or 0) == 0 then return L.REPORT_NO_DROP end
	local lines = { L.REPORT_DROPS_TOTAL:format(atLeast(("%d"):format(c.value), c.lower)) }
	local list_ = c.list or {}
	for i = 1, min(#list_, Report.DROPS_SHOWN) do
		local d = list_[i]
		local span = Report.Seconds(d.span)
		if c.units then
			lines[#lines + 1] = L.REPORT_DROP_BY:format(Report.Time(d.t), Report.UnitName(report, d.unit),
				Report.MobName(report, d.mob), d.from, d.to, span)
		else
			lines[#lines + 1] = L.REPORT_DROP:format(Report.Time(d.t), Report.MobName(report, d.mob), d.from, d.to, span)
		end
	end
	if #list_ > Report.DROPS_SHOWN then lines[#lines + 1] = L.REPORT_DROPS_MORE:format(#list_ - Report.DROPS_SHOWN) end
	return concat(lines, "\n")
end

local function count(_, c) return atLeast(("%d"):format(c.value), c.lower) end

local function duration(_, c)
	local text = atLeast(Report.Seconds(c.value), c.lower)
	if c.unknownTime then text = text .. " · " .. ns.L.REPORT_UNKNOWN_TIME:format(Report.Seconds(c.unknownTime)) end
	return text
end

words.warningCross, words.dangerCross, words.aggro = count, count, count
words.warningTime, words.dangerTime = duration, duration

function words.maxPct(_, c)
	return atLeast(ns.L.REPORT_MAX:format(c.value.pct, Report.Time(c.value.t)), c.lower)
end

-- The text of a cell of `report`: its value, or Not available / Insufficient data / Unknown.
function Report.CellText(report, c)
	if c.status ~= "ok" then
		if c.key == "mob" and c.value then return words.mob(report, c) end
		if c.key == "tanks" and c.status == "na" then return ns.L.REPORT_NA_TANKS end
		return ns.L[STATUS_KEY[c.status]]
	end
	local fn = words[c.key]
	return fn and fn(report, c) or ns.L.REPORT_UNKNOWN
end

-- The lines above the report: interrupted, recorded until, samples or events stopped at a limit.
function Report.Headlines(report)
	local L, out = ns.L, {}
	if report.interrupted then
		out[#out + 1] = L.REPORT_INTERRUPTED:format(L[ENDED_KEY[report.ended or ""] or "REPORT_ENDED_UNKNOWN"])
		out[#out + 1] = L.REPORT_RECORDED_UNTIL:format(Report.Time(report.recordedUntil))
	end
	if report.truncated then out[#out + 1] = L.REPORT_TRUNCATED:format(Report.Time(report.truncated)) end
	if report.eventsCut then out[#out + 1] = L.REPORT_EVENTS_CUT end
	return out
end
