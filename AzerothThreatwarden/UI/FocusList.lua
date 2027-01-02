-- FocusList: the Dungeon Focus of the Monitor tab (SPEC-07 §2.1-§2.4; docs/specs/ui-style.md 3.7; ADR 0003, 0019).
-- Threatwarden's own. Lua 5.1; ordinary unprotected frames.
--
-- Two parts, both built by UI/ThreatList.lua like the Coach strip:
--   * the pull bar (20 pt, under the header of the monitored mob): "Pull · 5" and the riskiest mob other than the
--     monitored one (state badge and the word of its reason), "All safe", or, when the reach is reduced, what can be read
--     here; a click opens the list in place of the threat list, another closes it;
--   * the list: one 20 pt row per mob from a pool of 12, in the order of risk (Data/MobRisk.lua), recomputed at most once
--     a second and at once when a mob enters DANGER; the monitored mob is ringed, an unknown mob is dashed and says why,
--     and the rows that do not fit are summed up in "+N more". A click on a row pins that mob as the one the monitor
--     follows (Data/TargetTracker.lua, Pin) and closes the list; the game's target never changes (MT-06).
--
-- It reads the Data modules only (MobTracker, MobRisk, TargetTracker, ThreatScanner for "in combat" and the group): no
-- game API is named here (ARC-02). A mob that cannot be read never shows a number (ADR 0003): its state is UNKNOWN,
-- with the reason in the row and the tooltip. Redrawn on MOBS_UPDATED only while visible; a text is written only when it
-- changes. With the `multitarget` switch off, or the setting off, nothing of it is shown.
-- The secondary marks (the holder, the pull) follow `account.settings.marks` (M8.4, SPEC-07 §5.3): in "words only" a
-- short word takes the holder icon's place, left out where it does not fit, and the pull icon goes; in "icons only" the
-- pull bar shows the icon and the number, and its tooltip the words.
-- With the `timetopull` switch (SPEC-07 §8.7-§8.9, M11.3) a row has the *Pull in* column left of the percentage
-- ("~4 s" with the predict icon, "—" without a time, nothing on an unknown row), its tooltip the time, trend, raw
-- percentage, net threat and age with their categories, and the pull bar the time of the nearest pull. The fields are
-- Data/MobRisk.lua's; nothing is computed here. Off, the list and the bar are as without it.
-- With the `callicons` switch (M18.5, SPEC-10 §16.8) a mob whose plate has a call icon shows it before its name
-- (Widgets.CallOf: the same index as the plate), in "words only" its glossary word instead, and its tooltip the word;
-- at CALL_ICONS_CHANGED only those cells are written again.
-- During the demo the sources are the invented ones (Core/Demo.lua) and a mob cannot be pinned.
-- With zero-clutter (SPEC-03 §7.4) the bar and the list may be out (FocusList.Placed): the tracker reads as before.
-- With the mob window on (M11.1b, SPEC-07 §2.10; UI/MobWindow.lua) the Monitor tab keeps the pull bar only: a click on
-- it shows that window, which holds a second list of the same code (FocusList.Build with `listOnly`), always open: a
-- click on a row pins or releases its mob and the list stays.
-- After a fight, and in one once no mob is left, both parts draw the frozen copy of Data/LastFight.lua instead (SPEC-07
-- §2.11): the same rows without the state colours, the *Pull in* column, the heat, the call icons or any click.
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local FocusList = {}
ns.FocusList, ns.modules.FocusList = FocusList, FocusList

local L, Widgets, Theme, Assets, Compat = ns.L, ns.Widgets, ns.Theme, ns.Assets, ns.Compat
local Motion = ns.Motion
local type, floor, max, min, tostring = type, math.floor, math.max, math.min, tostring
local ShowMark = Widgets.ShowMark

FocusList.BAR_HEIGHT, FocusList.ROW_HEIGHT = 20, 20
FocusList.POOL = 12
FocusList.RESORT = 1        -- seconds between two automatic orderings (as MON-13)
FocusList.PULL_WIDTH = 34   -- the *Pull in* column (SPEC-07 §8.8)
FocusList.PULL_ICON = 8     -- its predict icon, left of it (10 in the pull bar)
FocusList.NAME_LEAST = 16   -- the narrowest name drawn after a call word (M18.5)
FocusList.CALL_SETTING = "account.settings.plates.callIconsWindow"

local MOBS_PREFIX = "account.settings.mobs."
local note, stateLine = Widgets.Tooltip.Note, Widgets.Tooltip.State   -- the secondary lines and the state's of a tooltip
local STATE_ID = { SAFE = "safe", WARNING = "warning", DANGER = "danger", UNKNOWN = "unknown" }
local CLASSIFICATION = {
	elite = "MON_CLASS_ELITE", rare = "MON_CLASS_RARE", rareelite = "MON_CLASS_RAREELITE",
	worldboss = "MON_CLASS_BOSS",
}
local SHORT_WHY = {
	secret = "FOCUS_SHORT_SECRET", ["no-token"] = "FOCUS_SHORT_NO_TOKEN", stale = "FOCUS_SHORT_STALE",
	pending = "FOCUS_SHORT_PENDING",
}
local WHY_REASON = {
	["no-guid"] = "FOCUS_REASON_NO_GUID", ["no-compare"] = "FOCUS_REASON_NO_COMPARE",
	secret = "FOCUS_REASON_SECRET", ["nameplates-off"] = "FOCUS_REASON_NAMEPLATES",
	["no-answer"] = "FOCUS_REASON_NO_ANSWER",
}
local REACH_SENTENCE = {
	["focus-boss"] = "FOCUS_REACH_BOSS", target = "FOCUS_REACH_TARGET", none = "FOCUS_REACH_NONE",
}
local REACH_SHORT = {
	all = "FOCUS_REACH_ALL", ["focus-boss"] = "FOCUS_REACH_SHORT_BOSS", target = "FOCUS_REACH_SHORT_TARGET",
	none = "FOCUS_REACH_SHORT_NONE", unknown = "FOCUS_REACH_SHORT_UNKNOWN",
}
local RISK_WHY = {
	aggro = "FOCUS_WHY_AGGRO", close = "FOCUS_WHY_CLOSE", ["no-tank"] = "FOCUS_WHY_NO_TANK", near = "FOCUS_WHY_NEAR",
}
local SOURCE_LABEL = {
	monitored = "FOCUS_SOURCE_MONITORED", focus = "FOCUS_SOURCE_FOCUS", boss = "FOCUS_SOURCE_BOSS",
	plate = "FOCUS_SOURCE_PLATE", group = "FOCUS_SOURCE_GROUP", lookup = "FOCUS_SOURCE_LOOKUP",
}
local CATEGORY_LABEL = { detected = "CAT_DETECTED", calculated = "CAT_CALCULATED" }
local CONFIDENCE_LABEL = { high = "CONF_HIGH", medium = "CONF_MEDIUM", low = "CONF_LOW" }
-- why a mob has no time to pull (SPEC-07 §8.3, §8.7): the key of the sentence; anything else is the monitor's reason
local PULL_WHY = {
	["state-only"] = "FOCUS_PULL_WHY_STATE", ["no-holder"] = "FOCUS_PULL_WHY_NO_HOLDER",
	alone = "FOCUS_PULL_WHY_ALONE", ["has-aggro"] = "FOCUS_PULL_WHY_HAS_AGGRO",
	["low-confidence"] = "WHY_LOW_CONFIDENCE", beyond = "WHY_BEYOND", ["not-rising"] = "FOCUS_PULL_WHY_NOT_RISING",
	insufficient = "WHY_INSUFFICIENT",
}
local NET_WHY = {
	secret = "WHY_SECRET", missing = "FOCUS_NET_MISSING", insufficient = "WHY_INSUFFICIENT",
	["state-only"] = "WHY_STATE_ONLY", ["no-holder"] = "FOCUS_PULL_WHY_NO_HOLDER",
}
local MODE_LABEL = { values = "MODULE_LIVE", state = "MODULE_STATE", none = "MODULE_UNAVAILABLE" }

---------------------------------------------------------------------------------------------------------------------
-- What there is to show
---------------------------------------------------------------------------------------------------------------------
local function switchOn() return ns.Features ~= nil and ns.Features.On("multitarget") end

local function tracker()
	if not switchOn() then return nil end
	local MT = ns.MobTracker
	if not MT or not MT.Enabled or not MT.Enabled() then return nil end
	local Kept = ns.LastFight.Mobs
	if Kept.Shown() then return Kept, true end
	return MT, false
end

-- Where the mobs on screen come from: the tracker, or the copy of the last fight.
local function source() return (tracker()) or ns.MobTracker end

-- Do the parts show the last fight, not a live one?
function FocusList.Frozen()
	local _, frozen = tracker()
	return frozen == true
end

local function demoOn() return ns.Demo ~= nil and ns.Demo.IsActive() end

-- Is the time to pull shown (the `timetopull` switch, which needs `multitarget`, SPEC-07 §8.11)?
local function pullOn() return ns.MobRisk ~= nil and ns.MobRisk.TimeToPullOn() and not FocusList.Frozen() end

-- The seconds a mob shows: only a mob read in values now, with a holder (SPEC-07 §8.7, TP-02), and never 0.
local function pullSeconds(entry)
	local t = entry.pullIn
	if entry.state == "UNKNOWN" or entry.mode ~= "values" or entry.holder == nil then return nil end
	if type(t) ~= "number" or t < 1 then return nil end
	return t
end

local function inGroup()
	local Scanner = ns.ThreatScanner
	local records = Scanner and Scanner.records
	for i = 1, Scanner and Scanner.count or 0 do
		local token = records[i] and records[i].unitToken
		if token and (token:find("^party%d") or token:find("^raid%d")) then return true end
	end
	return false
end

-- Does the Dungeon Focus exist now (the switch and *Track other mobs*)?
function FocusList.Available() return tracker() ~= nil end

-- Does the list live in the mob window instead of the Monitor tab?
function FocusList.Separate() return ns.MobWindow ~= nil and ns.MobWindow.Separate() end

-- true when what can be read is less than the whole pull, for a reason that can be said (SPEC-07 §1.4): a fight with a
-- single mob has no reason and is not a reduction.
function FocusList.Reduced()
	local MT = tracker()
	if not MT then return false end
	local reach, reason = MT.Reach()
	if reach == "none" then return true end
	return (reach == "target" or reach == "focus-boss") and reason ~= nil
end

-- Is there a pull bar? In combat (or the demo), with a mob other than the monitored one, or, in a group, with a reduced
-- reach (SPEC-07 §2.3). Of the last fight, while its copy has another mob.
function FocusList.Present()
	local MT, frozen = tracker()
	if not MT then return false end
	local Scanner = ns.ThreatScanner
	if not frozen and not (Scanner and Scanner.inCombat) then return false end
	local list, n = MT.List()
	for i = 1, n do
		if not list[i].monitored then return true end
	end
	return not frozen and FocusList.Reduced() and inGroup()
end

-- Is the bar in the view: there is one, and zero-clutter leaves it in place (SPEC-03 §7.4; always with the
-- `zeroclutter` switch off)? After a fight only where that fight had it.
function FocusList.Placed()
	local MT, frozen = tracker()
	if frozen then return not MT.out and FocusList.Present() end
	return (ns.Clutter == nil or ns.Clutter.Shown("focus")) and FocusList.Present()
end

---------------------------------------------------------------------------------------------------------------------
-- Words
---------------------------------------------------------------------------------------------------------------------
local function mobName(key)
	local MT = source()
	local name, classification = MT.NameOf(key)
	return name or L.MON_UNKNOWN_MOB, classification
end

local function unitLabel(rec) return ns.ThreatList.UnitLabel(rec) end

local function round(v) return floor(v + 0.5) end

local function signed(v)
	local r = round(v)
	if r > 0 then return "+" .. r end
	return tostring(r)
end

-- Why a mob is unknown, in a few words (the row) and in a sentence (the tooltip).
local function shortWhy(reason) return L[SHORT_WHY[reason or ""] or "FOCUS_SHORT_OTHER"] end

local function longWhy(entry, now)
	local reason = entry.reason
	if reason == "secret" then return L.WHY_SECRET end
	if reason == "no-token" then return L.FOCUS_WHY_NO_TOKEN end
	if reason == "pending" then return L.FOCUS_WHY_PENDING end
	if reason == "stale" then return L.WHY_STALE:format(max(now - (entry.observedAt or now), 0)) end
	return ns.ThreatList.Why(reason)
end

-- Who holds the mob: the label, and the icon ("tank", "state-warning" or nil). With no watched holder, the name of its
-- target when the game gives it, "(not in the list)"; nil when nothing says.
local function holderOf(entry)
	local holder = entry.holder
	if holder then
		local tanks = (entry.designated or 0) > 0
		return unitLabel(holder), (not tanks or holder.role == "TANK") and "tank" or "state-warning"
	end
	local MT = source()
	local name = MT.TargetName and MT.TargetName(entry.key)
	if name then return L.FOCUS_OUTSIDE:format(name), nil end
	return nil, nil
end

-- The closest of the others: its name and the figure that goes with it ("87 %", "above the tank", nil).
local function closestOf(entry)
	local top = entry.top
	if not top then return nil, nil, nil end
	if entry.mode == "values" and entry.topPercent then
		return unitLabel(top), ("%d %%"):format(round(entry.topPercent)), nil
	end
	if entry.mode == "state" and entry.topSituation == 1 then return unitLabel(top), nil, L.FOCUS_ABOVE_TANK end
	return unitLabel(top), nil, nil
end

local function tagged(value, category) return L.TIP_TAGGED:format(value, L[CATEGORY_LABEL[category]]) end

-- The last values of a mob that is unknown now, from its rows, with their age (they never go in the row).
local function lastValues(entry, now)
	local rows, count = source().Rows(entry.key)
	local best, at = nil, 0
	for i = 1, count or 0 do
		local row = rows[i]
		if row and row.mobKey == entry.key and row.mode == "values" and type(row.scaledPercent) == "number"
			and row.isTanking ~= true and (not best or row.scaledPercent > best.scaledPercent) then
			best, at = row, row.observedAt or 0
		end
	end
	if not best or at <= 0 then return nil end
	return L.FOCUS_TIP_LAST:format(max(now - at, 0), unitLabel(best), round(best.scaledPercent))
end

-- What a click on the row does (SPEC-07 §2.4). `standalone`: in the mob window, where no click closes the list.
local function clickHint(entry, standalone)
	local Tracker = ns.TargetTracker
	if Tracker.Pinned and Tracker.Pinned() == entry.key then return L.FOCUS_CLICK_UNPIN end
	if entry.monitored then return L[standalone and "FOCUS_TIP_MONITORED" or "FOCUS_CLICK_MONITORED"] end
	if demoOn() then return L.FOCUS_CANNOT_DEMO end
	if not Tracker.CanPin(entry.key) then return L.FOCUS_CANNOT_IDENTITY end
	if entry.reason == "no-token" then return L.FOCUS_CANNOT_NO_TOKEN end
	return L.FOCUS_CLICK_PIN
end

-- The thousands separator of the language: "+1,240", "+1.240" in Italian.
local function grouped(v)
	local r = round(v)
	local sign = r > 0 and "+" or (r < 0 and "-" or "")
	local digits = tostring(r < 0 and -r or r)
	local n = #digits
	local head = (n - 1) % 3 + 1
	local out = digits:sub(1, head)
	for i = head + 1, n, 3 do out = out .. L.FOCUS_THOUSANDS .. digits:sub(i, i + 2) end
	return sign .. out
end

-- Why there is no time: the sentence for the reason, with the readings so far when they are too few.
local function pullWhy(entry, now)
	if entry.mode == "none" then return longWhy({ reason = entry.why, observedAt = entry.observedAt }, now) end
	local reason = entry.pullReason
	if entry.mode == "state" then reason = "state-only" end
	if reason == "insufficient" or reason == nil then
		local Calc = ns.ThreatCalc
		local least = entry.pullFromMonitor and Calc.MIN_SAMPLES or Calc.MOB.minSamples
		local n = entry.pullSamples or 0
		if n < least then return L.FOCUS_PULL_WHY_FEW:format(n, least) end
		return L.WHY_INSUFFICIENT
	end
	if PULL_WHY[reason] then return (L[PULL_WHY[reason]]:format()) end   -- :format() writes "%%" as "%"
	return ns.ThreatList.Why(reason)
end

-- The trend, the raw percentage and the net threat show numbers only for a mob read in values now: never an old one.
local function trendLine(entry)
	local trend = entry.mode == "values" and entry.pullTrend or nil
	if type(trend) ~= "number" then
		return L.FOCUS_PULL_TREND_NONE:format(entry.mode == "state" and L.WHY_STATE_ONLY or L.WHY_INSUFFICIENT)
	end
	local confidence = L[CONFIDENCE_LABEL[entry.pullConfidence] or "CONF_LOW"]
	local Calc = ns.ThreatCalc
	local window = entry.pullFromMonitor and Calc.WINDOW or Calc.MOB.window
	return L.FOCUS_PULL_TREND:format(trend, confidence, entry.pullSamples or 0, window)
end

local function rawLine(entry)
	local unit = entry.mode == "values" and entry.pullUnit or nil
	local raw = unit and unit.rawPercent
	if type(raw) == "number" then return L.FOCUS_PULL_RAW:format(round(raw)) end
	return L.FOCUS_PULL_RAW_NONE:format(entry.netReason == "secret" and L.WHY_SECRET or L.WHY_MISSING)
end

local function netLine(entry)
	local net = entry.mode == "values" and entry.netTps or nil
	if type(net) == "number" then
		return L.FOCUS_NET:format(grouped(net), L[CONFIDENCE_LABEL[entry.netConfidence] or "CONF_LOW"])
	end
	local reason = entry.netReason or "insufficient"
	return L.FOCUS_NET_NONE:format(NET_WHY[reason] and L[NET_WHY[reason]] or ns.ThreatList.Why(reason))
end

-- The five lines of SPEC-07 §8.8, in order, added to the tooltip of a row: the time (predicted), the trend and the net
-- threat (estimated), the raw percentage (detected) and the age of the read that made them. An unknown mob has one
-- line with the reason: no number, not even an old one.
local function pullLines(lines, entry, now)
	if entry.state == "UNKNOWN" then
		lines[#lines + 1] = L.FOCUS_PULL_UNKNOWN:format(longWhy(entry, now))
		return
	end
	local seconds = pullSeconds(entry)
	if seconds then
		local confidence = L[CONFIDENCE_LABEL[entry.pullConfidence] or "CONF_LOW"]
		lines[#lines + 1] = L.FOCUS_PULL_TIME:format(seconds, confidence)
		local unit = entry.pullUnit
		if unit and unit.unitToken == "player" then lines[#lines + 1] = L.FOCUS_PULL_MAY_YOU:format(seconds)
		elseif unit then lines[#lines + 1] = L.FOCUS_PULL_MAY:format(unitLabel(unit), seconds) end
	else
		lines[#lines + 1] = L.FOCUS_PULL_NONE
		lines[#lines + 1] = pullWhy(entry, now)
	end
	if entry.pullFromMonitor then note(lines, L.FOCUS_PULL_MONITOR) end
	lines[#lines + 1] = trendLine(entry)
	lines[#lines + 1] = rawLine(entry)
	lines[#lines + 1] = netLine(entry)
	local at = entry.mode == "values" and entry.pullAt or nil
	if type(at) == "number" and at > 0 then note(lines, L.TIP_READ:format(max(now - at, 0))) end
end

-- The tooltip of a row (SPEC-07 §2.2): every value with its category, everything missing with its reason.
function FocusList.RowTooltip(entry, now, standalone)
	if not entry or not entry.key then return nil end
	now = now or Compat.Now()
	local name, classification = mobName(entry.key)
	local kind = classification and CLASSIFICATION[classification]
	local lines = { kind and (name .. " · " .. L[kind]) or name }
	if demoOn() then note(lines, L.MON_DEMO_TIP) end
	if entry.frozen then note(lines, L.MON_LAST_TAG .. " · " .. L.MON_LAST_NOTE) end
	local call = not entry.frozen and Widgets.CallOf(entry.key)
	if call then lines[#lines + 1] = L.FOCUS_TIP_CALL:format(tagged(Widgets.CallName(call), "calculated")) end
	local state = entry.state or "UNKNOWN"
	local unknown = state == "UNKNOWN"
	local def = Theme.State(entry.ward and "ward" or STATE_ID[state])
	if unknown then
		lines[#lines + 1] = L.TIP_STATE_UNKNOWN:format(L[def.labelKey])
		lines[#lines + 1] = longWhy(entry, now)
		local last = lastValues(entry, now)
		if last then note(lines, last) end
	else
		local category = entry.mode == "state" and "detected" or "calculated"
		stateLine(lines, L.TIP_STATE:format(L[def.labelKey], L[CATEGORY_LABEL[category]]), state)
		if RISK_WHY[entry.reason or ""] then lines[#lines + 1] = L[RISK_WHY[entry.reason]] end
		if entry.reason == "margin-unknown" then lines[#lines + 1] = L.FOCUS_TIP_MARGIN_UNKNOWN end
		if entry.mode == "state" then note(lines, L.TIP_STATE_ONLY) end
		local holder = holderOf(entry)
		if holder then lines[#lines + 1] = L.FOCUS_TIP_HOLDER:format(tagged(holder, "detected"))
		else lines[#lines + 1] = L.FOCUS_TIP_HOLDER_UNWATCHED end
		local closest, percent, above = closestOf(entry)
		if closest then
			local text = closest
			if percent then text = closest .. ", " .. percent elseif above then text = closest .. ", " .. above end
			lines[#lines + 1] = L.FOCUS_TIP_CLOSEST:format(tagged(text, "detected"))
		else
			lines[#lines + 1] = L.FOCUS_TIP_NOBODY_CLOSE
		end
		if entry.margin then
			lines[#lines + 1] = L.FOCUS_TIP_MARGIN:format(tagged(signed(entry.margin), "calculated"))
		else
			lines[#lines + 1] = L.FOCUS_TIP_MARGIN:format(ns.ThreatList.Why(entry.mode == "state" and "state-only" or nil))
		end
		if entry.selfState then
			-- a tank holding the mob is judged by the margin, which is the mob's own state and badge
			local mine = entry.selfTank and entry.state or entry.selfState
			local look = entry.selfTank and entry.ward and "ward" or STATE_ID[mine]
			stateLine(lines, L.FOCUS_TIP_SELF:format(L[Theme.State(look).labelKey]), mine)
		end
	end
	if pullOn() then pullLines(lines, entry, now) end
	local at = entry.observedAt or 0
	-- (the same read as the time's: its age is already there)
	if at > 0 and not (pullOn() and not unknown and entry.mode == "values" and entry.pullAt == at) then
		note(lines, L.TIP_READ:format(max(now - at, 0)))
	end
	local source = entry.monitored and "monitored" or entry.source
	if SOURCE_LABEL[source or ""] then note(lines, L.FOCUS_TIP_SOURCE:format(L[SOURCE_LABEL[source]])) end
	if entry.frozen then return lines end   -- nothing to click, no reading going on
	note(lines, L.TIP_MODE:format(L[MODE_LABEL[entry.mode or "none"] or "MODULE_UNAVAILABLE"]))
	note(lines, clickHint(entry, standalone))
	return lines
end

---------------------------------------------------------------------------------------------------------------------
-- Widgets
---------------------------------------------------------------------------------------------------------------------
local Focus = {}

local function setText(self, fs, text)
	if fs.shownText ~= text then
		fs.shownText = text
		fs:SetText(text)
		self.writes = self.writes + 1
	end
end

-- The same for a text that holds a name of a unit: the font follows the script of the text (ADR 0035).
local function setName(self, fs, text)
	if fs.shownText ~= text then
		fs.shownText = text
		Theme.SetNameText(fs, text)
		self.writes = self.writes + 1
	end
end

local function ink(fs, token)
	if fs.token ~= token then
		fs.token = token
		Theme.Text(fs, token)
	end
end

local function show(region, shown)
	if region:IsShown() ~= shown then region:SetShown(shown) end
end

local function line(parent, font, token, justify)
	local fs = Theme.NewText(parent, font, token)
	fs.token = token
	fs:SetJustifyH(justify or "LEFT")
	if fs.SetWordWrap then fs:SetWordWrap(false) end
	return fs
end

local function iconTexture(parent, name, size, token)
	local tex = parent:CreateTexture(nil, "ARTWORK")
	tex:SetTexture(Assets.textures.icons.path)
	tex:SetSize(size, size)
	tex:SetTexCoord(Assets.IconCoords(name))
	tex.name, tex.token = name, token
	Theme.Tint(tex, token)
	return tex
end

local function setIcon(tex, name, token)
	if tex.name ~= name then
		tex.name = name
		tex:SetTexCoord(Assets.IconCoords(name))
	end
	if token and tex.token ~= token then
		tex.token = token
		Theme.Tint(tex, token)
	end
end

local function setBadge(badge, id, width)
	if badge:GetState() ~= id then
		badge:SetState(id)
		if width then badge:SetWidth(width) end
	end
end

local function place(region, parent, x, width)
	region:ClearAllPoints()
	region:SetPoint("LEFT", parent, "LEFT", x, 0)
	if width then region:SetWidth(width) end
end

local function dash(w, from, to)
	local tex = w:CreateTexture(nil, "OVERLAY")
	tex:SetTexture(Assets.textures.dash.path, "REPEAT", "CLAMP")
	if tex.SetHorizTile then tex:SetHorizTile(true) end
	Theme.Tint(tex, "state-unknown")
	tex:SetPoint(from, w, from, 4, 0)
	tex:SetPoint(to, w, to, -4, 0)
	tex:SetHeight(1)
	tex:Hide()
	return tex
end

-- --- the pull bar ------------------------------------------------------------------------------------------------------

-- The lines of a reduced reach, with its reason, added to `lines`; nothing while the whole pull can be read.
function FocusList.ReachLines(lines)
	local MT = tracker()
	if not MT or not FocusList.Reduced() then return lines end
	local reach, reason = MT.Reach()
	if REACH_SENTENCE[reach] then lines[#lines + 1] = L[REACH_SENTENCE[reach]] end
	if WHY_REASON[reason or ""] then lines[#lines + 1] = L[WHY_REASON[reason]] end
	return lines
end

-- The mob other than the monitored one with the shortest time to pull, and that time (SPEC-07 §8.9).
local function nearest(list, n)
	local best, seconds = nil, nil
	for i = 1, n do
		local entry = list[i]
		if not entry.monitored then
			local t = pullSeconds(entry)
			if t and (seconds == nil or t < seconds) then best, seconds = entry, t end
		end
	end
	return best, seconds
end

local function barTooltip(focus)
	local MT = tracker()
	if not MT then return nil end
	local lines = { focus.barTitle or L.FOCUS_PULL_ONLY }
	if demoOn() then note(lines, L.MON_DEMO_TIP) end
	if focus.frozen then note(lines, L.MON_LAST_TAG .. " · " .. L.MON_LAST_NOTE) end
	FocusList.ReachLines(lines)
	local top = focus.top
	if top and top.key then
		lines[#lines + 1] = (mobName(top.key))
		if top.state == "UNKNOWN" then
			lines[#lines + 1] = longWhy(top, Compat.Now())
		elseif RISK_WHY[top.reason or ""] then
			lines[#lines + 1] = L[RISK_WHY[top.reason]]
		end
	end
	if pullOn() then
		local list, n = MT.List()
		local mob, seconds = nearest(list, n)
		if mob and mob.pullUnit then
			lines[#lines + 1] = L.FOCUS_BAR_PULL_NEAREST:format(seconds, unitLabel(mob.pullUnit))
		else
			lines[#lines + 1] = L.FOCUS_BAR_PULL_NONE
		end
	end
	local action = focus.open and "FOCUS_BAR_CLOSE" or "FOCUS_BAR_OPEN"
	if FocusList.Separate() then action = "FOCUS_BAR_WINDOW" end
	note(lines, L[action])
	return lines
end

-- The riskiest mob other than the monitored one, how many others are known and how many of them are unknown.
local function riskiest(list, n)
	local top, others, unknown = nil, 0, 0
	local Before = ns.MobRisk.Before
	for i = 1, n do
		local entry = list[i]
		if not entry.monitored then
			others = others + 1
			if (entry.state or "UNKNOWN") == "UNKNOWN" then unknown = unknown + 1 end
			if not top or Before(entry, top) then top = entry end
		end
	end
	return top, others, unknown
end

local function badgeWord(entry)
	if entry.reason == "aggro" then
		return L.FOCUS_BADGE_AGGRO:format(entry.holder and unitLabel(entry.holder) or L.MON_UNWATCHED)
	end
	if entry.reason == "close" then return L.FOCUS_BADGE_CLOSE end
	if entry.reason == "no-tank" then return L.FOCUS_BADGE_NO_TANK end
	if entry.reason == "near" then return L.FOCUS_BADGE_NEAR end
	return nil
end

function Focus:DrawBar(MT)
	local list, n = MT.List()
	local top, others, unknown = riskiest(list, n)
	self.top = top
	local title = n >= 2 and L.FOCUS_PULL:format(n) or L.FOCUS_PULL_ONLY
	self.barTitle = title
	local mode = Theme.MarksMode()
	ShowMark(self.barIcon, "pull", true)
	local labelX = mode == "text" and 4 or 20
	if self.labelX ~= labelX then
		self.labelX = labelX
		self.barLabel:ClearAllPoints()
		self.barLabel:SetPoint("LEFT", self.bar, "LEFT", labelX, 0)
	end
	if mode == "icons" then title = n >= 2 and tostring(n) or "" end
	setText(self, self.barLabel, title)

	local reach = MT.Reach()
	local state = top and (top.state or "UNKNOWN")
	local badge, word, token = nil, "", "text-1"
	local seconds, soon, soonIn = nil, nil, nil
	local ttp = pullOn()
	if ttp then soon, soonIn = nearest(list, n) end
	if state == "DANGER" or state == "WARNING" then
		badge, word = STATE_ID[state], badgeWord(top) or ""
		if ttp then seconds = pullSeconds(top) end
		if seconds then word = word .. " · " .. L.MON_TIME:format(seconds) end
	elseif soon then   -- (1b): no other mob is in DANGER or WARNING, but one has a time: never "All safe"
		badge = soon.ward and "ward" or STATE_ID[soon.state or "UNKNOWN"]
		word, seconds = L.FOCUS_BAR_PULL_IN:format(soonIn), soonIn
	elseif reach == "unknown" then
		word, token = L.FOCUS_READING, "text-3"
	elseif FocusList.Reduced() and REACH_SENTENCE[reach] then
		word, token = L[REACH_SENTENCE[reach]], "text-3"   -- never "All safe" when the pull cannot all be read
	elseif not top then
		word, token = L.FOCUS_READING, "text-3"
	elseif unknown == others then
		badge, word = "unknown", shortWhy(top.reason)
	elseif unknown > 0 then
		badge, word = "unknown", L.FOCUS_ALL_SAFE_UNKNOWN:format(unknown)
	else
		badge, word = "safe", L.FOCUS_ALL_SAFE
	end

	if self.frozen then word, token = L.MON_LAST_TAG, "text-2" end   -- why is in the tooltip
	self.barBadge:SetMuted(self.frozen)
	show(self.barBadge, badge ~= nil)
	if badge then setBadge(self.barBadge, badge) end
	local x = labelX - 2 + (self.barLabel:GetStringWidth() or 0) + 8
	if badge then
		place(self.barBadge, self.bar, x)
		x = x + (self.barBadge:GetWidth() or 0) + 6
	end
	-- the predict icon of a time, left of the words (the words alone in "words only", SPEC-07 §5.3)
	local timed = seconds ~= nil
	if self.barPredict or timed then
		if not self.barPredict then
			self.barPredict = iconTexture(self.bar, "predict", 10, "text-2")
		end
		local drawn = timed and mode ~= "text"
		show(self.barPredict, drawn)
		if drawn then
			place(self.barPredict, self.bar, x)
			x = x + 12
		end
	end
	ink(self.barWord, token)
	setName(self, self.barWord, word)
	place(self.barWord, self.bar, x, max(10, (self.contentWidth or 0) - x - 18))
	setIcon(self.barChevron, self.open and "arrow_down" or "chevron")
end

-- --- the list ---------------------------------------------------------------------------------------------------------

function Focus:Columns(width)
	local badge = self.badgeWidth
	local c = { badge = badge, showMargin = width >= 250 }
	c.nameX = 6 + badge + 4
	local right = 36 + 4                       -- the percentage
	if c.showMargin then right = right + 30 end
	local rest = max(40, width - c.nameX - right - 2)
	-- an unknown mob has no *Pull in*: its row keeps the room of the list without it
	local unknownRest = rest
	local pull = pullOn()
	if pull then
		-- the column takes its room from the middle (SPEC-07 §8.8): the name keeps its width of the list without the
		-- column while there is room. Never clamped, so nothing goes under the time or the percentage.
		local room = max(0, width - c.nameX - right - FocusList.PULL_WIDTH - 4 - 2)
		c.name = min(room, max(36, floor(rest * 0.4)))
		c.middle = max(0, room - c.name - 4)
		local icon = FocusList.PULL_ICON + 2
		c.showPredict = Theme.MarksMode() ~= "text" and c.middle >= icon
		if c.showPredict then c.middle = c.middle - icon end
		if c.middle < 14 then c.name, c.middle = min(room, c.name + 4 + c.middle), 0 end
		c.pullX = width - right + 2 - 4 - FocusList.PULL_WIDTH
		c.predictX = c.pullX - icon
	else
		c.name = max(36, floor(rest * 0.4))
		c.middle = max(14, rest - c.name - 4)
	end
	c.middleX = c.nameX + c.name + 4
	-- the holder's mark: 14 pt for the icon; its word in "words only", left out where the middle cannot hold it
	local mark = 14
	if Theme.MarksMode() == "text" then mark = Widgets.MarkWidth("tank", "holder") + 4 end
	c.showMark = mark <= c.middle
	if not c.showMark then mark = 0 end
	c.showHolderName = c.middle >= 56 + mark
	c.holderX = c.middleX + mark
	c.holderName = c.showHolderName and floor((c.middle - mark) / 2) or 0
	c.closestX = c.holderX + (c.showHolderName and c.holderName + 4 or 0)
	c.closest = max(0, c.middleX + c.middle - c.closestX)
	c.percentX = width - right + 2
	c.marginX = width - 32
	-- an unknown mob says why in the room of the holder, the closest and the figures
	c.unknownName = max(36, floor(unknownRest * 0.4))
	c.whyX = c.nameX + c.unknownName + 4
	c.why = max(20, width - c.whyX - 16)
	return c
end

-- The list closes after a click, except in the mob window, where it is all there is.
function Focus:Click(w)
	local key = w.key
	if not key or self.frozen then return end   -- the mob is not there any more
	local Tracker = ns.TargetTracker
	Widgets.Tooltip.Hide()
	if Tracker.Pinned and Tracker.Pinned() == key then
		self.open = self.standalone == true
		Tracker.Pin(nil)
	else
		local entry = ns.MobTracker.Get(key)
		if entry and not entry.monitored then
			if not Tracker.Pin(key) then return end   -- the tooltip says why it cannot be followed
		end
		self.open = self.standalone == true
	end
	self.view:Redraw()
end

function Focus:NewRow(i)
	local focus = self
	local w = CreateFrame("Frame", nil, self.list)
	w:SetHeight(FocusList.ROW_HEIGHT)
	w:SetPoint("TOPLEFT", self.list, "TOPLEFT", 0, -(i - 1) * FocusList.ROW_HEIGHT)
	w:SetPoint("TOPRIGHT", self.list, "TOPRIGHT", 0, -(i - 1) * FocusList.ROW_HEIGHT)
	w.ring = Theme.Slice(w, "rr_ring_4", "accent", "BORDER")
	w.ring:SetAllPoints(w)
	w.ring:Hide()
	w.dashes = { dash(w, "TOPLEFT", "TOPRIGHT"), dash(w, "BOTTOMLEFT", "BOTTOMRIGHT") }
	w.stripe = Widgets.StateStripe(w)
	w.badge = Widgets.StateBadge(w)
	w.badge:SetPoint("LEFT", w, "LEFT", 6, 0)
	w.name = line(w, "Row", "text-1")
	w.sub = line(w, "Small", "text-3")
	w.holderIcon = iconTexture(w, "tank", 10, "text-2")
	w.holder = line(w, "Small", "text-2")
	w.closest = line(w, "Small", "text-2")
	w.percent = line(w, "RowMono", "text-1", "RIGHT")
	w.margin = line(w, "RowMono", "text-3", "RIGHT")
	w.why = line(w, "Small", "text-3")
	w:EnableMouse(true)
	Widgets.Tooltip.Attach(w, function(row)
		local entry = row.key and source().Get(row.key)
		return entry and FocusList.RowTooltip(entry, nil, focus.standalone)
	end, "TOP")
	w:SetScript("OnMouseUp", function(row, button)
		if button == "LeftButton" then focus:Click(row) end
	end)
	self.rows[i] = w
	return w
end

function Focus:LayoutRow(w, unknown)
	local c = self.columns
	if not c or (w.layoutVersion == self.layoutVersion and w.unknownLayout == unknown) then return end
	w.layoutVersion, w.unknownLayout = self.layoutVersion, unknown
	w.badge:SetWidth(c.badge)
	w.nameWidth = unknown and c.unknownName or c.name
	place(w.holderIcon, w, c.middleX)
	place(w.holder, w, c.holderX, max(1, c.holderName))
	place(w.closest, w, c.closestX, max(1, c.closest))
	place(w.percent, w, unknown and (self.contentWidth - 14) or c.percentX, unknown and 12 or 34)
	place(w.margin, w, c.marginX, 30)
	place(w.why, w, c.whyX, c.why)
	if w.pull and c.pullX then   -- without the column the cells keep their place, and FillPull hides them
		place(w.pull, w, c.pullX, FocusList.PULL_WIDTH)
		place(w.predict, w, c.predictX)
	end
	w.nameKey = nil
end

-- The heat of a row (M8.6, SPEC-07 §3.2): the steps of a `state` row of the monitor, from the state the mob shows, so
-- WARNING and DANGER only; UNKNOWN and SAFE have none. With the *Colour the monitor rows* setting
-- (ThreatList.Heatmap); off, no texture is made. A change of the same mob fades when animations are on.
local HEAT_STEP = { WARNING = 2, DANGER = 4 }

local function paintHeat(w, state, id, key)
	local Heatmap = ns.Heatmap                -- UI/ThreatList.lua's, loaded after this file
	local heatOn = Heatmap ~= nil and Heatmap.RowsOn() and not w.frozen
	local alpha = heatOn and Heatmap.ALPHA[HEAT_STEP[state] or 0] or 0
	local heat = w.heat
	if not heat then
		if alpha == 0 then return end
		heat = w:CreateTexture(nil, "BACKGROUND")
		heat:SetAllPoints(w)
		heat:SetAlpha(0)
		w.heat, w.heatAlpha = heat, 0
	end
	local same = w.heatKey == key
	w.heatKey = key
	if alpha > 0 and w.heatState ~= id then
		w.heatState = id
		Theme.Fill(heat, Theme.State(id).token)
	end
	if w.heatAlpha ~= alpha then
		w.heatAlpha = alpha
		Motion.Fade(heat, alpha, (same and heatOn and Theme.AnimationsOn()) and Motion.FAST or 0)
	end
end

function Focus:FillRow(w, entry, now)
	local c = self.columns
	local state = entry.state or "UNKNOWN"
	local id = entry.ward and "ward" or STATE_ID[state]
	local unknown = state == "UNKNOWN"
	w.key = entry.key
	self:LayoutRow(w, unknown)
	if w.frozen ~= self.frozen then
		w.frozen = self.frozen
		w.badge:SetMuted(w.frozen)
		w.stripe:SetAlpha(w.frozen and ns.ThreatList.FROZEN_ALPHA or 1)
	end
	paintHeat(w, state, id, entry.key)
	w.stripe:SetState(id)
	setBadge(w.badge, id, c.badge)
	show(w.ring, entry.monitored == true)
	show(w.dashes[1], unknown)
	show(w.dashes[2], unknown)

	ink(w.name, unknown and "text-3" or (w.frozen and "text-2" or "text-1"))
	self:FillName(w, entry, now, unknown)

	show(w.why, unknown)
	local holder, icon, closest, percent, above = nil, nil, nil, nil, nil
	if unknown then
		setText(self, w.why, shortWhy(entry.reason))
	else
		holder, icon = holderOf(entry)
		closest, percent, above = closestOf(entry)
	end
	if icon then setIcon(w.holderIcon, icon, icon == "state-warning" and not w.frozen and "state-warning" or "text-2") end
	-- the word says "Tank" only for a holder whose role is tank
	local held = not unknown and entry.holder
	local markId = (held and held.role == "TANK") and "tank" or "holder"
	ShowMark(w.holderIcon, markId, c.showMark and not unknown and icon ~= nil)
	show(w.holder, not unknown and c.showHolderName)
	if not unknown and c.showHolderName then setName(self, w.holder, holder or L.MON_DASH) end
	local closestText = closest and (above and (closest .. " · " .. above) or closest) or L.MON_DASH
	show(w.closest, not unknown and c.closest >= 20)
	if not unknown then setText(self, w.closest, closestText) end
	show(w.percent, true)
	ink(w.percent, unknown and "text-3" or "text-1")
	setText(self, w.percent, unknown and L.FOCUS_UNKNOWN_MARK or percent or L.MON_DASH)
	show(w.margin, c.showMargin and not unknown)
	if c.showMargin and not unknown then
		setText(self, w.margin, entry.margin and signed(entry.margin) or L.MON_DASH)
	end
	if c.pullX or w.pull then self:FillPull(w, entry, unknown) end
	if Widgets.Tooltip.Owner() == w then
		Widgets.Tooltip.Show(w, FocusList.RowTooltip(entry, now, self.standalone), "TOP")
	end
end

-- The name cell of a row: the mob's call icon (SPEC-10 §16.8) when its plate has one, the mob's name and, where there
-- is room, its kind or the age of the read. The call's glossary word ("words only") is what the group says, so it stays
-- whole where it fits the cell and the name takes what is left: below NAME_LEAST the name is not drawn (the tooltip
-- keeps it).
function Focus:FillName(w, entry, now, unknown)
	local c = self.columns
	local name, classification = mobName(entry.key)
	local sub = classification and CLASSIFICATION[classification] and L[CLASSIFICATION[classification]] or nil
	local age = (entry.observedAt or 0) > 0 and now - entry.observedAt or 0
	if not unknown and age > 1 and not entry.frozen then sub = L.FOCUS_SHORT_AGE:format(age) end
	local index = not entry.frozen and Widgets.CallOf(entry.key)
	local room = 0
	if index and not w.call then
		w.call = Widgets.CallMark(w)
		w.callAt = false
	end
	if w.call then
		room = w.call:Set(index, w.nameWidth)
		if index and w.callAt ~= c.nameX then
			w.callAt = c.nameX
			place(w.call, w, c.nameX)
		end
	end
	local free = w.nameWidth - room
	local drawn = room == 0 or free >= FocusList.NAME_LEAST
	setName(self, w.name, name)
	show(w.name, drawn)
	local withSub = sub ~= nil and not unknown and free >= 80
	show(w.sub, withSub)
	if withSub then setText(self, w.sub, sub) end
	local key = name .. (withSub and sub or "")
	if w.nameKey ~= key or w.nameRoom ~= room then
		w.nameKey, w.nameRoom = key, room
		local width = max(1, free)
		if withSub then width = max(30, width - (w.sub:GetStringWidth() or 0) - 4) end
		place(w.name, w, c.nameX + room, 0)
		w.name:SetWidth(min((w.name:GetStringWidth() or 0) + 1, width))
		if withSub then place(w.sub, w, c.nameX + room + w.name:GetWidth() + 4) end
	end
end

-- The call icons changed (CALL_ICONS_CHANGED): the name cells of the rows on screen, nothing else.
function Focus:Calls()
	local MT, frozen = tracker()
	if not MT or frozen or not self.columns or not self.open then return end
	local now = Compat.Now()
	for i = 1, self.shownRows do
		local w = self.rows[i]
		local entry = w and w.key and MT.Get(w.key)
		if entry then
			self:FillName(w, entry, now, (entry.state or "UNKNOWN") == "UNKNOWN")
			if Widgets.Tooltip.Owner() == w then
				Widgets.Tooltip.Show(w, FocusList.RowTooltip(entry, now, self.standalone), "TOP")
			end
		end
	end
end

-- The *Pull in* cell of a row (SPEC-07 §8.7-§8.8): "~4 s" with the predict icon (text-2 with medium confidence), "—"
-- without a time, nothing on an unknown row. The cell is made the first time it is needed: with the switch off, never.
function Focus:FillPull(w, entry, unknown)
	local c = self.columns
	local on = c.pullX ~= nil
	if not w.pull then
		w.pull = line(w, "RowMono", "text-1", "RIGHT")
		w.predict = iconTexture(w, "predict", FocusList.PULL_ICON, "text-2")
		w.predict:Hide()
		place(w.pull, w, c.pullX, FocusList.PULL_WIDTH)
		place(w.predict, w, c.predictX)
	end
	show(w.pull, on and not unknown)
	local seconds = on and not unknown and pullSeconds(entry) or nil
	show(w.predict, seconds ~= nil and c.showPredict)
	if not on or unknown then return end
	ink(w.pull, seconds and (entry.pullConfidence == "medium" and "text-2" or "text-1") or "text-3")
	setText(self, w.pull, seconds and L.MON_TIME:format(seconds) or L.MON_DASH)
end

-- Brings the order of the keys up to date (SPEC-07 §2.1): at once when a mob enters DANGER, else once a second; in
-- between the rows keep their places, the ones that left go and the new ones join at the end.
function Focus:Order(MT, now)
	local list, n = MT.List()
	local byKey, order = self.byKey, self.order
	for k in pairs(byKey) do byKey[k] = nil end
	local resort = self.forceSort or now - self.sortedAt >= FocusList.RESORT - 1e-6
	for i = 1, n do
		local entry = list[i]
		byKey[entry.key] = entry
		local danger = entry.state == "DANGER"
		if danger and not self.dangers[entry.key] then resort = true end
	end
	for k in pairs(self.dangers) do self.dangers[k] = nil end
	local kept = 0
	for i = 1, #order do
		local key = order[i]
		if byKey[key] then
			kept = kept + 1
			order[kept] = key
		end
	end
	for i = #order, kept + 1, -1 do order[i] = nil end
	local member = self.member
	for k in pairs(member) do member[k] = nil end
	for i = 1, kept do member[order[i]] = true end
	for i = 1, n do
		local entry = list[i]
		if entry.state == "DANGER" then self.dangers[entry.key] = true end
		if not member[entry.key] then order[#order + 1] = entry.key end
	end
	if resort or kept == 0 then
		local sorted = self.sorted
		for i = 1, n do sorted[i] = list[i] end
		for i = #sorted, n + 1, -1 do sorted[i] = nil end
		ns.MobRisk.Order(sorted, n)
		for i = 1, n do order[i] = sorted[i].key end
		self.sortedAt, self.forceSort = now, false
		self.sorts = self.sorts + 1
	end
	return order
end

function Focus:DrawList(MT)
	local now = Compat.Now()
	local order = self:Order(MT, now)
	local total = #order
	local places = max(1, min(FocusList.POOL, floor((self.listHeight or 0) / FocusList.ROW_HEIGHT)))
	local used, hidden = min(total, places), 0
	if total > places then
		used = places > 1 and places - 1 or places
		hidden = total - used
	end
	for i = 1, used do
		local w = self.rows[i] or self:NewRow(i)
		self:FillRow(w, self.byKey[order[i]], now)
		show(w, true)
	end
	for i = used + 1, #self.rows do
		self.rows[i].key = nil
		show(self.rows[i], false)
	end
	self.shownRows = used
	local more = hidden > 0 and places > 1
	show(self.more, more)
	if more then
		setText(self, self.more, L.MON_MORE:format(hidden))
		if self.moreAt ~= used then
			self.moreAt = used
			self.more:ClearAllPoints()
			self.more:SetPoint("TOPLEFT", self.list, "TOPLEFT", 8, -used * FocusList.ROW_HEIGHT - 4)
		end
	end
end

-- Draws the bar and, while it is open, the list. The view has checked that the bar is present.
function Focus:Draw()
	local MT, frozen = tracker()
	if not MT or not self.columns then return end
	if self.frozen ~= frozen then   -- another source: the order starts again, and the last fight has no *Pull in*
		self.frozen, self.forceSort = frozen, true
		for i = #self.order, 1, -1 do self.order[i] = nil end
		self.columns = self:Columns(self.contentWidth)
		self.layoutVersion = self.layoutVersion + 1
	end
	if self.bar then self:DrawBar(MT) end
	if self.open then self:DrawList(MT) end
	local owner = Widgets.Tooltip.Owner()
	if self.bar and owner == self.bar then Widgets.Tooltip.Show(self.bar, barTooltip(self), "BOTTOM") end
end

-- The footer of the view while the list is open: "Reach: all · 6 of 8 · 0.4 s ago", in `warn` when reduced; of the last
-- fight its own words, and the shorter ones third.
function Focus:Footer()
	local MT, frozen = tracker()
	if not MT then return "", "text-3" end
	if frozen then
		local text, short = ns.LastFight.Footer()
		return text, "text-3", short
	end
	local reach = MT.Reach()
	local _, n = MT.List()
	local word = L[REACH_SHORT[reach] or "FOCUS_REACH_SHORT_UNKNOWN"]
	local at = MT.lastTickAt
	local text
	if at then text = L.FOCUS_FOOTER:format(word, n, MT.Max(), max(Compat.Now() - at, 0))
	else text = L.FOCUS_FOOTER_NO_AGE:format(word, n, MT.Max()) end
	return text, FocusList.Reduced() and "warn" or "text-3"
end

-- Called by the view with its content width and the height the list gets.
function Focus:Layout(width, height)
	local marks = Theme.MarksMode()
	if width ~= self.contentWidth or marks ~= self.marks then
		self.contentWidth, self.marks = width, marks
		self.columns = self:Columns(width)
		self.layoutVersion = self.layoutVersion + 1
	end
	self.listHeight = height
end

-- The pull bar of a view (not of the mob window).
local function buildBar(view, f)
	local bar = CreateFrame("Frame", nil, view)
	bar:SetHeight(FocusList.BAR_HEIGHT)
	bar.fill = Theme.Slice(bar, "rr_fill_4", "surface-2", "BACKGROUND")
	bar.fill:SetAllPoints(bar)
	local icon = iconTexture(bar, "pull", 12, "text-2")
	icon:SetPoint("LEFT", bar, "LEFT", 4, 0)
	f.barIcon = icon
	f.barLabel = line(bar, "Small", "text-2")
	f.barLabel:SetPoint("LEFT", bar, "LEFT", 20, 0)
	f.barBadge = Widgets.StateBadge(bar)
	f.barBadge:Hide()
	f.barWord = line(bar, "Small", "text-1")
	f.barChevron = iconTexture(bar, "chevron", 10, "text-2")
	f.barChevron:SetPoint("RIGHT", bar, "RIGHT", -4, 0)
	bar:EnableMouse(true)
	bar:SetScript("OnMouseUp", function(_, button)
		if button ~= "LeftButton" then return end
		if FocusList.Separate() then
			Widgets.Tooltip.Hide()
			ns.MobWindow.Open()
		else
			FocusList.SetOpen(not f.open)
		end
	end)
	Widgets.Tooltip.Attach(bar, function() return barTooltip(f) end, "BOTTOM")
	bar:Hide()
	f.bar = bar
end

-- The lists of the mob window: reset with the view's.
FocusList.standalone = {}

-- Builds the bar and the list in `view` (UI/ThreatList.lua places and shows them). `opts.listOnly`: the list alone,
-- always open, for the mob window; `view` is then anything with :Redraw().
function FocusList.Build(view, opts)
	local listOnly = opts ~= nil and opts.listOnly == true
	local f = { view = view, writes = 0, sorts = 0, layoutVersion = 0, open = listOnly, standalone = listOnly,
		sortedAt = -math.huge, forceSort = true, order = {}, sorted = {}, byKey = {}, member = {}, dangers = {}, rows = {},
		shownRows = 0, frozen = false }
	for name, fn in pairs(Focus) do f[name] = fn end
	local measure = Widgets.StateBadge(view, { bare = true })
	local widest = 0
	for _, id in ipairs(Theme.STATE_ORDER) do
		measure:SetState(id)
		widest = max(widest, measure:GetWidth())
	end
	measure:Hide()
	f.badgeWidth = widest

	if listOnly then FocusList.standalone[#FocusList.standalone + 1] = f
	else buildBar(view, f) end

	local list = CreateFrame("Frame", nil, view)
	list:Hide()
	f.list = list
	f.more = line(list, "Row", "text-3")
	f.more:Hide()
	return f
end

-- Opens or closes the list of the view. Returns false when there is no pull bar to open it from, or when the list
-- lives in the mob window. Opening brings back a bar that zero-clutter had taken out, until the end of the fight (/atw
-- focus, SPEC-03 §7.5).
function FocusList.SetOpen(open)
	local view = ns.ThreatList and ns.ThreatList.view
	local f = view and view.focus
	if not f then return false end
	if open and (FocusList.Separate() or not FocusList.Present()) then return false end
	if open and ns.Clutter then ns.Clutter.Return("focus", "click") end
	if f.open ~= (open == true) then
		f.open = open == true
		f.forceSort = true
		Widgets.Tooltip.Hide()
		view:Redraw()
	end
	return true
end

function FocusList.IsOpen()
	local view = ns.ThreatList and ns.ThreatList.view
	return view ~= nil and view.focus ~= nil and view.focus.open == true
end

---------------------------------------------------------------------------------------------------------------------
-- Events (before UI/ThreatList.lua's, TOC order)
---------------------------------------------------------------------------------------------------------------------
if ns.Bus then
	local Bus = ns.Bus
	local function view() return ns.ThreatList and ns.ThreatList.view end
	Bus.On("MOBS_UPDATED", function()
		local v = view()
		if v and v.focus and switchOn() then v:MobsUpdated() end
	end)
	Bus.On("PIN_CHANGED", function()
		local v = view()
		if v and v.focus then v:Redraw() end
	end)
	-- the rows of the Monitor tab (UI/ThreatList.lua listens for its header) and of the mob window, while on screen
	local function callRows()
		local v = view()
		if v and v.focus and v:IsVisible() then v.focus:Calls() end
		for _, f in ipairs(FocusList.standalone) do
			if f.list:IsVisible() then f:Calls() end
		end
	end
	ns.CallIcons.Listen(callRows)
	-- another fight (or the demo's): nothing of the order or the list stays
	local function forget(f)
		f.open, f.forceSort = f.standalone == true, true
		for k in pairs(f.dangers) do f.dangers[k] = nil end
		for i = #f.order, 1, -1 do f.order[i] = nil end
	end
	local function reset()
		local v = view()
		if v and v.focus then forget(v.focus) end
		for _, f in ipairs(FocusList.standalone) do forget(f) end
	end
	Bus.On("COMBAT_STARTED", reset)
	Bus.On("DEMO_CHANGED", reset)
	Bus.On("CONFIG_CHANGED", function(path)
		if type(path) ~= "string" then return end
		if path == FocusList.CALL_SETTING then callRows() end
		local moved = path == "char.ui.mobs.window"
		if not moved and path:sub(1, #MOBS_PREFIX) ~= MOBS_PREFIX then return end
		local v = view()
		if v and v.focus then
			if moved and FocusList.Separate() then v.focus.open = false end
			v:Redraw()
		end
	end)
end

if ns.addon then ns.addon.FocusList = FocusList end
