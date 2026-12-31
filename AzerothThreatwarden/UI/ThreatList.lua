-- ThreatList: the Monitor tab (SPEC-03 §1.5–§1.6, §2.6, §3, §4.2; docs/specs/ui-style.md 3.2, 3.3, 4.2). Threatwarden's
-- own. The header of the monitored mob (name, classification, the player's own state, the tank, the margin), a list
-- header with the sort order and "pin me on top", one row per unit on the threat list, the message of an empty or
-- unreadable view, and the data quality in the footer. Lua 5.1; ordinary unprotected frames.
--
-- It reads the Data modules only (TargetTracker, ThreatScanner, ThreatModel, ThreatState): no game API is named here
-- (ARC-02); the class colour comes through Core/Compat.lua. Nothing is invented (ADR 0003): a state is always an icon
-- and a word (ST-02); a value that is not known is "?" or "—" with its reason in a tooltip; trends and predictions carry
-- "~" and their category.
--
-- Zero-clutter (SPEC-03 §7.3-§7.4, Data/Clutter.lua): the list header, the footer, the pull bar and the room of the
-- Coach strip may be out of the view; a footer that warns comes back until the end of the fight, before it is drawn.
--
-- Redraws are bounded: one per THREAT_UPDATED while the view is visible (STATE_CHANGED only asks for a new order),
-- plus settings, theme, size and showing; a hidden view only remembers that it is out of date. A text is written only
-- when it differs from what is there. Row widgets are made once per visible place and reused.
--
-- Order (SPEC-03 §3): "relative" (default), "absolute", "risk", "change"; UNKNOWN rows last, ties in roster order, the
-- player first with "pin me on top"; computed at most once a second and at once when a row enters DANGER (MON-13). The
-- order and the pin are `account.settings.monitor.sort` and `.pinSelf`; on read-only data they last for the session.
-- With the `multitarget` switch on, UI/FocusList.lua adds the pull bar under the header (SPEC-07 §2.3), its list takes
-- the place of the threat list while open, and the header shows the `pin` icon of a pinned mob (a click releases it).
-- With the `alerts` switch on, a right click on a row of another unit opens *Mute alerts about this unit* (SPEC-04
-- §1.5, until the /reload); the tooltip of a muted row says so.
-- During the demo (Core/Demo.lua) the data modules it reads are the invented ones and the footer says so.
-- The secondary marks (role, holder, trend, prediction, stale, pin, footer) follow `account.settings.marks` through
-- Theme.Mark (M8.4, SPEC-07 §5.3): in "words only" a short word takes the icon's place, and its column is given up where
-- it does not fit (the tooltip keeps it); in "icons only" the footer is a warning icon or nothing, with its words in the
-- tooltip. The state badge is the same in every mode.
-- With the `heatmap` switch on and `account.settings.heatmap.rows` on (M8.3, SPEC-07 §3.2, ui-style §3.8), each row
-- gets a tint of its state behind its content, in five steps (ThreatList.Heatmap): it repeats the badge, never replaces
-- it, and an UNKNOWN row has none. With the switch or the setting off no heat texture is made.
-- With *Auto height* on (M8.4b, SPEC-03 §4.7) a redraw first asks the window for the height of what it draws: the
-- header, the strip, the pull bar, from Config.ROWS.min to `char.ui.maxRows` rows and the footer; the list never takes
-- more rows than that. The footer ends with *Last fight* (SPEC-03 §4.8): the report of the latest finished recording,
-- greyed with the reason in its tooltip when there is none; an icon where its words do not fit.
-- After a fight, and in one when the mob followed is gone and no other is, the view draws the frozen copy of
-- Data/LastFight.lua (situation "last", SPEC-03 §1.7): `view.model` is that copy, its rows say `frozen`, without the state
-- and class colours, trend, prediction, heat or menu; the tag by the mob's name and the footer say that it is not live.
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local ThreatList = {}
ns.ThreatList, ns.modules.ThreatList = ThreatList, ThreatList

local L, Widgets, Theme, Assets, Compat, Motion = ns.L, ns.Widgets, ns.Theme, ns.Assets, ns.Compat, ns.Motion
local type, pairs, ipairs, tostring = type, pairs, ipairs, tostring
local floor, max, min, abs, sort = math.floor, math.max, math.min, math.abs, table.sort
local ShowMark = Widgets.ShowMark

ThreatList.ROW_HEIGHT, ThreatList.HEADER_HEIGHT, ThreatList.NOTICE_HEIGHT = 20, 34, 12
ThreatList.LISTHEAD_HEIGHT, ThreatList.FOOTER_HEIGHT = 14, 16
ThreatList.PAD_X, ThreatList.PAD_TOP, ThreatList.PAD_BOTTOM = 8, 4, 2
ThreatList.LAST_INSET = 12           -- the *Last fight* button keeps clear of the window's resize grip
ThreatList.LAST_ICON_WIDTH = 16      -- the button as an icon, where its words do not fit
ThreatList.LAST_SPARE = 12           -- the words come back only with that much room to spare (no flapping)
ThreatList.WARN_INSET = 13           -- the words of a footer that warns leave room for its icon (10 pt)
ThreatList.RESORT = 1                -- seconds between two automatic orderings (MON-13)
ThreatList.TREND_WIDTH = 28          -- the trend cell: an arrow, or "~4 s" for a predicted overtake
ThreatList.FROZEN_ALPHA = 0.5        -- the stripe and the bar of a row of the last fight (no text in them)
ThreatList.NAME_MIN = 36             -- "words only": a mark word gives up its column before the name gets narrower
ThreatList.SORTS = ns.Config.SORTS
ThreatList.DEFAULTS = { sort = ns.Config.MONITOR_DEFAULTS.sort, pinSelf = ns.Config.MONITOR_DEFAULTS.pinSelf }
local SORT_PATH, PIN_PATH = "account.settings.monitor.sort", "account.settings.monitor.pinSelf"
local MONITOR_PREFIX = "account.settings.monitor."

local SORT_LABEL = {
	relative = "SORT_RELATIVE", absolute = "SORT_ABSOLUTE", risk = "SORT_RISK", change = "SORT_CHANGE",
}
local note, stateLine = Widgets.Tooltip.Note, Widgets.Tooltip.State   -- the secondary lines and the state's of a tooltip
local STATE_ID = { SAFE = "safe", WARNING = "warning", DANGER = "danger", UNKNOWN = "unknown" }
local STATE_RISK = { DANGER = 3, WARNING = 2, SAFE = 1, UNKNOWN = 0 }
local ROLE_ICON = { TANK = "role-tank", HEALER = "role-healer", DAMAGER = "role-dps" }
local ROLE_LABEL = { TANK = "ROLE_TANK", HEALER = "ROLE_HEALER", DAMAGER = "ROLE_DAMAGER" }
local CLASSIFICATION = {
	elite = "MON_CLASS_ELITE", rare = "MON_CLASS_RARE", rareelite = "MON_CLASS_RAREELITE",
	worldboss = "MON_CLASS_BOSS",
}
local CATEGORY_LABEL = {
	detected = "CAT_DETECTED", calculated = "CAT_CALCULATED", estimated = "CAT_ESTIMATED", predicted = "CAT_PREDICTED",
}
local CONFIDENCE_LABEL = { high = "CONF_HIGH", medium = "CONF_MEDIUM", low = "CONF_LOW" }
local WHY = {
	secret = "WHY_SECRET", missing = "WHY_MISSING", error = "WHY_ERROR", ["no-unit"] = "WHY_NO_UNIT",
	stale = "WHY_STALE_SHORT", insufficient = "WHY_INSUFFICIENT", ["state-only"] = "WHY_STATE_ONLY",
	["not-rising"] = "WHY_NOT_RISING", ["low-confidence"] = "WHY_LOW_CONFIDENCE", beyond = "WHY_BEYOND",
	["has-aggro"] = "WHY_HAS_AGGRO", holder = "WHY_HOLDER", ["not-holder"] = "WHY_NOT_HOLDER",
	alone = "TIP_ALONE", ["nil"] = "WHY_NOT_ON_LIST",
}
local MODE_LABEL = { values = "MODULE_LIVE", state = "MODULE_STATE", none = "MODULE_UNAVAILABLE" }
local LEAD_BAND = { [0] = "MON_LEAD_COMFORTABLE", "MON_LEAD_CLOSE", "MON_LEAD_VERYCLOSE", "MON_LEAD_VERYCLOSE" }

-- The text of a reason of Data/ThreatModel.lua (SPEC-03 §1.6): never empty.
function ThreatList.Why(reason) return L[WHY[reason or ""] or "WHY_UNKNOWN"] end
local why = ThreatList.Why

---------------------------------------------------------------------------------------------------------------------
-- Settings
---------------------------------------------------------------------------------------------------------------------
local function setting(path)
	return ns.Config and ns.Config.Get and ns.Config:Get(path)
end

local override = {}   -- path -> value kept for the session when the saved data cannot hold it
local current = {}    -- the values in use, read when they change (Config:Get allocates: never per redraw)

local function isSort(v) return SORT_LABEL[v] ~= nil end

local function readSettings()
	local v = override[SORT_PATH]
	if v == nil then v = setting(SORT_PATH) end
	current.sort = isSort(v) and v or ThreatList.DEFAULTS.sort
	local pin = override[PIN_PATH]
	if pin == nil then pin = setting(PIN_PATH) end
	if type(pin) ~= "boolean" then pin = ThreatList.DEFAULTS.pinSelf end
	current.pin = pin
end

function ThreatList.Sort()
	if current.sort == nil then readSettings() end
	return current.sort
end

function ThreatList.PinSelf()
	if current.sort == nil then readSettings() end
	return current.pin
end

local function store(path, value)
	local ok = ns.Config and ns.Config.Set and ns.Config:Set(path, value)
	if ok then override[path] = nil else override[path] = value end
	readSettings()
	local view = ThreatList.view
	if view then
		view.forceSort = true
		view:Redraw()
	end
end

function ThreatList.SetSort(id)
	if not isSort(id) then return false end
	store(SORT_PATH, id)
	return true
end

-- The next order of the list header (a click).
function ThreatList.NextSort()
	local current = ThreatList.Sort()
	for i, id in ipairs(ThreatList.SORTS) do
		if id == current then return ThreatList.SetSort(ThreatList.SORTS[i % #ThreatList.SORTS + 1]) end
	end
end

function ThreatList.SetPinSelf(on) store(PIN_PATH, on == true) return true end

---------------------------------------------------------------------------------------------------------------------
-- The heat of the rows (M8.3, SPEC-07 §3.2, SPEC-09 Q29)
---------------------------------------------------------------------------------------------------------------------
-- The step of a row comes from the state it SHOWS (after hysteresis and dwell, SPEC-03 §2.4) and, in `values`, from the
-- value the state compares (the scaled %; for the tank holding the mob the second's s = 100 - margin):
--   0  UNKNOWN; SAFE below 50 %; SAFE in `state`               (no heat)
--   1  SAFE from 50 %
--   2  WARNING below the middle of the thresholds (W + D) / 2; WARNING in `state`; WARNING without a value
--   3  WARNING from that middle
--   4  DANGER, and the row of a unit that holds the mob without being a tank
-- Inside one state the two borders have a hysteresis of HYSTERESIS points (a higher step is left only that far below
-- its border), and a row changes step at most once every HOLD seconds. A change of the shown state moves the step at
-- once (the state has its own hysteresis and dwell): entering DANGER, and going UNKNOWN, are never late. The colour is
-- the token of the state (UI/Theme.lua); the step gives the alpha, faded in Motion.FAST when animations are on, never
-- flashing. The memory of a row is kept by data row (Data/ThreatModel.lua's pooled rows): no allocation per update.
local Heatmap = {
	ALPHA = { [0] = 0, 0.06, 0.10, 0.14, 0.18 },   -- ui-style §3.8; the contrast of the text on step 4 is in test_theme
	HYSTERESIS = 2,                                -- points, inside one state
	HOLD = 1,                                      -- seconds between two changes of step inside one state
	SAFE_FROM = 50,                                -- percent: a SAFE row from here has step 1
}
ThreatList.Heatmap, ns.Heatmap = Heatmap, Heatmap
local HEAT_PATH = "account.settings.heatmap.rows"
local heatOn = false

-- True while the rows get heat: the `heatmap` switch, the setting and the player's Monitor window (the Features page: *heatRows*
-- needs *monitor*, M23.4, SPEC-03 §8.5; without that page the window always counts), read when one changes, never per redraw.
local MONITOR_KEY = "account.settings.features.monitor"
local function readHeat()
	local v = setting(HEAT_PATH)
	if type(v) ~= "boolean" then v = ns.Config.HEATMAP_DEFAULTS.rows end
	local FT = ns.FeatureToggles
	heatOn = ns.Features ~= nil and ns.Features.On("heatmap") and v == true
		and (FT == nil or not FT.Active() or FT.Wanted("monitor"))
end
function Heatmap.RowsOn() return heatOn end

-- The value the step compares, nil when it is not known.
local function heatValue(row)
	local rec = row.record
	if rec.mode ~= "values" then return nil end
	if row.isHolder and row.isTank then
		local m = row.margin
		if type(m) == "number" then return 100 - m end
		return nil
	end
	local p = rec.scaledPercent
	if type(p) == "number" then return p end
	return nil
end

-- The step of `row` from its shown state; `prev` is the step it had in the same state (nil: none), for the
-- hysteresis of the borders.
function Heatmap.Step(row, prev)
	local state = row.state
	if state == nil or state == "UNKNOWN" then return 0 end
	if state == "DANGER" or (row.isHolder and not row.isTank) then return 4 end
	local v = heatValue(row)
	local h = Heatmap.HYSTERESIS
	if state == "WARNING" then
		if not v then return 2 end
		local warning, danger = ns.ThreatState.Thresholds()
		local mid = (warning + danger) / 2
		if v >= mid or (prev == 3 and v >= mid - h) then return 3 end
		return 2
	end
	if not v then return 0 end
	local from = Heatmap.SAFE_FROM
	if v >= from or (prev == 1 and v >= from - h) then return 1 end
	return 0
end

local step = Heatmap.Step
local memo = {}   -- data row -> { unit, state, step, at }: one per pooled row, made once

-- The step shown for `row` at `now`: a new unit or a new state at once, else at most one change every HOLD seconds.
-- UNKNOWN, DANGER and the state-only rows have one step per state: nothing to compare until the state changes.
function Heatmap.For(row, now)
	local m = memo[row]
	if not m then
		m = {}
		memo[row] = m
	end
	local unit, state, prev = row.record.unitKey, row.state or "UNKNOWN", m.step
	if prev == nil or m.unit ~= unit or m.state ~= state then
		local s = step(row, nil)
		m.unit, m.state, m.step, m.at = unit, state, s, now
		return s
	end
	if state == "UNKNOWN" or state == "DANGER" or row.record.mode ~= "values" then return prev end
	local s = step(row, prev)
	if s ~= prev and now - m.at >= Heatmap.HOLD - 1e-6 then
		m.step, m.at = s, now
		return s
	end
	return prev
end

-- Forgets every row (the setting turned off).
function Heatmap.Reset()
	for _, m in pairs(memo) do m.unit, m.state, m.step, m.at = nil, nil, nil, nil end
end

-- The animations preference, read when it changes (Theme.AnimationsOn reads the saved data).
local animOn = true
local function readAnimations() animOn = Theme.AnimationsOn() end

---------------------------------------------------------------------------------------------------------------------
-- Names
---------------------------------------------------------------------------------------------------------------------
-- The name of a record, or the label of its token when the name is secret or unknown: never empty (SPEC-03 §1.6).
function ThreatList.UnitLabel(rec)
	if rec.unitName then return rec.unitName end
	local token = rec.unitToken or ""
	if token == "player" then return L.UNIT_YOU end
	if token == "pet" then return L.UNIT_PET end
	local n = token:match("^party(%d+)$")
	if n then return L.UNIT_PARTY:format(n) end
	n = token:match("^raid(%d+)$")
	if n then return L.UNIT_RAID:format(n) end
	return L.UNIT_OTHER
end
local unitLabel = ThreatList.UnitLabel

local function round(v) return floor(v + 0.5) end
local function signed(v)
	local r = round(v)
	if r > 0 then return "+" .. r end
	return tostring(r)
end

local function alertsModule()
	if ns.Features and ns.Features.On("alerts") then return ns.Alerts end
	return nil
end

---------------------------------------------------------------------------------------------------------------------
-- Tooltips
---------------------------------------------------------------------------------------------------------------------
local function tagged(value, category)
	return L.TIP_TAGGED:format(value, L[CATEGORY_LABEL[category]])
end

-- "Label: value (category)", or "Label: the reason" (nothing is left out, ADR 0003).
local function valueLine(lines, label, row, field, text)
	local Model = ns.ThreatModel
	local rec = row.record
	local reason
	if row.stale then reason = "stale"
	elseif rec.mode == "none" then reason = row.reason or "missing" end
	if not reason and Model.Category(row, field) ~= "unknown" then
		lines[#lines + 1] = L[label]:format(tagged(text(row), Model.Category(row, field)))
	else
		lines[#lines + 1] = L[label]:format(why(reason or Model.Reason(row, field) or "missing"))
	end
end

-- The first lines after the state: why the state is what it is (SPEC-03 §2.6).
local function stateLines(lines, row, now)
	local rec = row.record
	local reason, state = row.stateReason, row.state
	if state == "UNKNOWN" then
		if reason == "stale" or row.stale then
			lines[#lines + 1] = L.WHY_STALE:format(max(now - (rec.observedAt or now), 0))
		else
			lines[#lines + 1] = why(reason or row.reason)
		end
		return
	end
	if reason == "predicted" and row.predictedIn then
		local _, danger = ns.ThreatState.Thresholds()
		lines[#lines + 1] = L.TIP_PREDICTED_WARNING:format(danger, math.ceil(row.predictedIn))
	elseif reason == "aggro" then
		lines[#lines + 1] = rec.unitToken == "player" and L.TIP_YOU_AGGRO or L.TIP_AGGRO
	elseif reason == "lost-aggro" then
		lines[#lines + 1] = L.TIP_LOST_AGGRO
	elseif reason == "behind" then
		lines[#lines + 1] = L.TIP_BEHIND
	elseif reason == "alone" then
		lines[#lines + 1] = L.TIP_ALONE
	elseif reason == "margin-unknown" then
		lines[#lines + 1] = L.TIP_MARGIN_UNKNOWN
	end
	if rec.mode == "state" then
		note(lines, L.TIP_STATE_ONLY)
		note(lines, L.TIP_GAME_STATE)
	end
end

local function scaledText(row) return ("%d %%"):format(round(row.record.scaledPercent)) end
local function rawText(row) return ("%d %%"):format(round(row.record.rawPercent)) end
local function threatText(row) return tostring(round(row.record.rawThreat)) end
local function marginText(row) return signed(row.margin) end
local function leadText(row) return tostring(round(row.record.leadPercent)) end
local function trendText(row)
	return L.TIP_TREND_VALUE:format(row.trend, L[CONFIDENCE_LABEL[row.trendConfidence] or "CONF_LOW"], row.trendSamples)
end
local function overtakeText(row) return L.TIP_PREDICTED_AGGRO:format(row.overtakeIn) end

-- The tooltip of a row (SPEC-03 §1.6): every value with its category, everything missing with its reason.
function ThreatList.RowTooltip(row, now)
	local rec = row.record
	if not rec then return nil end
	now = now or Compat.Now()
	local lines = { unitLabel(rec) }
	if ns.Demo and ns.Demo.IsActive() then note(lines, L.MON_DEMO_TIP) end
	if row.frozen then note(lines, L.MON_LAST_TAG .. " · " .. L.MON_LAST_NOTE) end
	local Alerts = alertsModule()
	if Alerts and rec.unitKey and Alerts.IsExcluded(rec.unitKey) then note(lines, L.TIP_ALERTS_MUTED) end
	local def = Theme.State(row.ward and "ward" or STATE_ID[row.state or "UNKNOWN"])
	local category = (rec.mode == "state") and "detected" or "calculated"
	if row.state == "UNKNOWN" or not row.state then
		lines[#lines + 1] = L.TIP_STATE_UNKNOWN:format(L[def.labelKey])
	else
		stateLine(lines, L.TIP_STATE:format(L[def.labelKey], L[CATEGORY_LABEL[category]]), row.state)
	end
	stateLines(lines, row, now)
	if row.isHolder then lines[#lines + 1] = L.TIP_HOLDS end
	if rec.role then lines[#lines + 1] = L.TIP_ROLE:format(L[ROLE_LABEL[rec.role]]) end
	valueLine(lines, "TIP_SCALED", row, "scaledPercent", scaledText)
	valueLine(lines, "TIP_RAW", row, "rawPercent", rawText)
	valueLine(lines, "TIP_THREAT", row, "rawThreat", threatText)
	valueLine(lines, "TIP_MARGIN", row, "margin", marginText)
	if row.isHolder then valueLine(lines, "TIP_LEAD", row, "leadPercent", leadText) end
	if not row.isHolder and not row.frozen then
		valueLine(lines, "TIP_TREND", row, "trend", trendText)
		valueLine(lines, "TIP_PREDICTION", row, "overtakeIn", overtakeText)
	end
	if (rec.observedAt or 0) > 0 then note(lines, L.TIP_READ:format(max(now - rec.observedAt, 0))) end
	if not row.frozen then note(lines, L.TIP_MODE:format(L[MODE_LABEL[rec.mode] or "MODULE_UNAVAILABLE"])) end
	return lines
end

-- The menu of a row (right click): *Mute alerts about this unit*, checked while it is muted. nil for the player (who
-- cannot be excluded), for a row of the last fight and with the `alerts` switch off. It holds the unit's key, not the
-- row: rows are reused.
function ThreatList.RowMenu(row)
	local Alerts = alertsModule()
	local rec = row and row.record
	if not Alerts or not rec or row.frozen or not rec.unitKey or rec.unitToken == "player" then return nil end
	local unitKey = rec.unitKey
	return {
		{ text = unitLabel(rec), header = true },
		{ text = L.MENU_MUTE_UNIT, checked = Alerts.IsExcluded(unitKey),
			onClick = function() Alerts.Exclude(unitKey, not Alerts.IsExcluded(unitKey)) end },
	}
end

---------------------------------------------------------------------------------------------------------------------
-- Situation and order
---------------------------------------------------------------------------------------------------------------------
-- What the view shows (SPEC-03 §2.6): "last" (the last readings of a fight, frozen), "none", "died", "lost" (no mob),
-- "idle" (out of combat), "ended" (the rows of a fight nobody could read), "unavailable" (nothing readable), "empty"
-- (nobody on the list yet), "list".
function ThreatList.Situation()
	if ns.LastFight.Shown() then return "last" end
	local Tracker, Scanner, Model, State = ns.TargetTracker, ns.ThreatScanner, ns.ThreatModel, ns.ThreatState
	if not Tracker.mobKey then
		local status = Tracker.status
		if status == "died" or status == "lost" then return status end
		return "none"
	end
	local present = 0
	if Model.mobKey == Tracker.mobKey then
		for i = 1, Model.count do
			if Model.rows[i].present and Model.rows[i].state then present = present + 1 end
		end
	end
	if not Scanner.inCombat then
		return present > 0 and "ended" or "idle"
	end
	local reason = State.modeReason
	if State.mode == "none" and reason and reason ~= "nil" then return "unavailable" end
	return present > 0 and "list" or "empty"
end

local keyUnknown, keySelf, key1, key2, rawKnown = {}, {}, {}, {}, false
local pinned = false

local function less(a, b)
	if pinned and keySelf[a] ~= keySelf[b] then return keySelf[a] end
	if keyUnknown[a] ~= keyUnknown[b] then return keyUnknown[b] end
	if key1[a] ~= key1[b] then return key1[a] > key1[b] end
	if key2[a] ~= key2[b] then return key2[a] > key2[b] end
	return a < b                 -- the roster order, never a name (SPEC-03 §3)
end

-- The key of the default order: the holder first, then the scaled %, then (state only) the game's situation.
local function relative(row)
	local rec = row.record
	if row.isHolder then return 3000 end
	if rec.mode == "values" and type(rec.scaledPercent) == "number" then return 2000 + rec.scaledPercent end
	if type(rec.situation) == "number" then return 1000 + rec.situation end
	return 0
end

-- Sorts `order` (row indices) by the order `by`.
local function sortRows(rows, order, by)
	pinned = ThreatList.PinSelf()
	rawKnown = false
	for _, i in ipairs(order) do
		if not rows[i].stale and type(rows[i].record.rawThreat) == "number" then rawKnown = true end
	end
	if by == "absolute" and not rawKnown then by = "relative" end
	for _, i in ipairs(order) do
		local row = rows[i]
		local base = relative(row)
		keySelf[i] = row.record.unitToken == "player"
		keyUnknown[i] = row.state == "UNKNOWN"
		if by == "absolute" then
			local raw = not row.stale and row.record.rawThreat
			if type(raw) == "number" then key1[i], key2[i] = 1, raw else key1[i], key2[i] = 0, base end
		elseif by == "risk" then
			key1[i], key2[i] = STATE_RISK[row.state] or 0, base
		elseif by == "change" then
			if row.trend ~= nil then key1[i], key2[i] = 1, row.trend else key1[i], key2[i] = 0, base end
		else
			key1[i], key2[i] = base, 0
		end
	end
	sort(order, less)
end

---------------------------------------------------------------------------------------------------------------------
-- Widgets
---------------------------------------------------------------------------------------------------------------------
local View = {}

-- Writes a text only when it differs.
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
	tex.name = name
	Theme.Tint(tex, token)
	return tex
end

local function setIcon(tex, name)
	if tex.name ~= name then
		tex.name = name
		tex:SetTexCoord(Assets.IconCoords(name))
	end
end

-- The width every state badge of a row gets: the widest of the four words in the language on screen.
local function badgeColumn(view)
	local badge = view.measure
	local width = 0
	for _, id in ipairs(Theme.STATE_ORDER) do
		badge:SetState(id)
		width = max(width, badge:GetWidth())
	end
	return width
end

local function newRowWidget(view, i)
	local w = CreateFrame("Frame", nil, view.list)
	w:SetHeight(ThreatList.ROW_HEIGHT)
	w.ring = Theme.Slice(w, "rr_ring_4", "accent", "BORDER")
	w.ring:SetAllPoints(w)
	w.ring:Hide()
	w.stripe = Widgets.StateStripe(w)
	w.classMark = w:CreateTexture(nil, "ARTWORK")   -- on the light theme the name is text-1: this carries the colour
	w.classMark:SetSize(2, 10)
	w.classMark:SetPoint("LEFT", w, "LEFT", 4, 0)
	w.classMark:Hide()
	local function paintMark(region)
		local c = w.classColor
		if c then
			local r, g, b = Theme.Readable(c[1], c[2], c[3], nil, Theme.MARK_CONTRAST)   -- a white priest shows too
			region:SetColorTexture(r, g, b, 1)   -- theme-ok: the class colour of the game
		end
		region:SetShown(c ~= nil and not Theme.IsDark())
	end
	w.paintMark = paintMark
	Theme.Call(w.classMark, paintMark)                   -- once: repainted on a theme change
	w.role = iconTexture(w, "role-dps", 10, "text-3")
	w.tank = iconTexture(w, "tank", 10, "text-2")
	w.name = line(w, "Row", "text-1")
	w.bar = Widgets.ThreatBar(w, { width = 80, numberWidth = 36 })
	w.bar:EnableMouse(false)                          -- the row has the tooltip
	w.dash = line(w, "RowMono", "text-2", "RIGHT")
	w.margin = line(w, "RowMono", "text-3", "RIGHT")
	w.trend = iconTexture(w, "trend-flat", 10, "text-2")
	w.time = line(w, "MonoSmall", "text-2", "CENTER")
	w.badge = Widgets.StateBadge(w)
	w.badge:SetPoint("RIGHT", w, "RIGHT", -2, 0)
	w:SetPoint("TOPLEFT", view.list, "TOPLEFT", 0, -(i - 1) * ThreatList.ROW_HEIGHT)
	w:SetPoint("TOPRIGHT", view.list, "TOPRIGHT", 0, -(i - 1) * ThreatList.ROW_HEIGHT)
	w:EnableMouse(true)
	Widgets.Tooltip.Attach(w, function(self) return self.data and ThreatList.RowTooltip(self.data) end, "TOP")
	w:SetScript("OnMouseUp", function(self, button)
		if button ~= "RightButton" then return end
		local items = self.data and ThreatList.RowMenu(self.data)
		if not items then return end
		Widgets.Tooltip.Hide()
		Widgets.Menu.Show(self, items)
	end)
	view:LayoutRow(w)
	return w
end

-- Places the parts of a row for the width of the view: a narrow row loses the role icon, the trend and the track of
-- the bar before the name; the state keeps its icon and word (ST-02).
function View:LayoutRow(w)
	local c = self.columns
	if not c or w.layoutVersion == self.layoutVersion then return end
	w.layoutVersion = self.layoutVersion
	local function at(region, x, width)
		region:ClearAllPoints()
		region:SetPoint("LEFT", w, "LEFT", x, 0)
		if width then region:SetWidth(width) end
	end
	w.badge:SetWidth(c.badge)
	at(w.role, c.roleX)
	at(w.tank, c.tankX)
	at(w.name, c.nameX, c.name)
	at(w.bar, c.barX, c.bar)
	w.bar:SetTrackShown(c.track)
	at(w.dash, c.barX, c.bar)
	at(w.margin, c.marginX, 30)
	at(w.trend, c.trendX + 9)
	at(w.time, c.trendX, ThreatList.TREND_WIDTH)
end

-- Columns of a row for a content width.
function View:Columns(width)
	local badge = self.badgeWidth
	local c = { badge = badge, showRole = width >= 250, showTank = true, showTrend = width >= 230,
		showMargin = width >= 370 }
	local words = Theme.MarksMode() == "text"
	local roleWidth, tankWidth = 12, 12
	if words then
		roleWidth = Widgets.MarkWidth("role-tank", "role-healer", "role-dps") + 3
		tankWidth = Widgets.MarkWidth("holder") + 3
	end
	local x, rest
	local function fit()
		x = 8
		c.roleX = x
		if c.showRole then x = x + roleWidth end
		c.tankX = x
		if c.showTank then x = x + tankWidth end
		local right = badge + 4
		if c.showTrend then right = right + ThreatList.TREND_WIDTH + 2 end
		if c.showMargin then right = right + 34 end
		rest = width - x - right - 4
		c.track = rest >= 110
		if c.track then
			c.bar = min(max(70, floor(rest * 0.5)), rest - 40)
		else
			c.bar = 50
		end
	end
	fit()
	-- a word needs more room than an icon: the role gives up its column first, then the holder
	if words and c.showRole and rest - c.bar < ThreatList.NAME_MIN then
		c.showRole = false
		fit()
	end
	if words and rest - c.bar < ThreatList.NAME_MIN then
		c.showTank = false
		fit()
	end
	c.nameX = x
	c.name = max(20, rest - c.bar)
	c.barX = x + c.name + 4
	c.marginX = c.barX + c.bar + 2
	c.trendX = width - badge - 4 - ThreatList.TREND_WIDTH - 2
	return c
end

function View:Layout(width, height)
	width = width - 2 * ThreatList.PAD_X
	height = height - ThreatList.PAD_TOP - ThreatList.PAD_BOTTOM
	if width == self.contentWidth and abs(height - (self.contentHeight or -1)) < 0.5 then return end
	self.contentWidth, self.contentHeight = width, height
	if self.marks ~= Theme.MarksMode() then self:ApplyMarks() end
	self.columns = self:Columns(width)
	self.layoutVersion = self.layoutVersion + 1
	for _, w in ipairs(self.widgets) do self:LayoutRow(w) end
	self.mobMax = max(40, width - self.badge:GetWidth() - 62)   -- room for the kind and the badge
	self.mobLayout = nil
	self.tank:SetWidth(max(40, width - 100))
	self.notice:SetWidth(width)
	self.message:SetWidth(width - 8)
	self.reason:SetWidth(width - 8)
	self.footerLength = false      -- the footer is shared again between its text and the button
	if self.strip then self.strip.contentWidth = width end
	if self.preaggro then self.preaggro:Layout(width) end
	if self.focus then self.focus:Layout(width, self.focus.listHeight or 0) end
	self:Redraw()
	if self.strip then self.strip:Update() end
end

---------------------------------------------------------------------------------------------------------------------
-- Drawing
---------------------------------------------------------------------------------------------------------------------
-- The game's colour of a class file as { r, g, b }, asked once per class: the rows change class at every new order
-- (ARC-06). nil when unknown (asked again the next time).
local classColors = {}
local paintHeat
local heatFor, ALPHA = Heatmap.For, Heatmap.ALPHA
local function classColor(classFile)
	if not classFile then return nil end
	local color = classColors[classFile]
	if not color then
		local r, g, b = Compat.ClassColor(classFile)
		if r then
			color = { r, g, b }
			classColors[classFile] = color
		end
	end
	return color
end

-- The heat of a row widget (made the first time a row needs it): the state's token at the alpha of its step, faded
-- while it shows the same unit, set at once when the widget shows another one.
paintHeat = function(w, row, id, now)
	local heat = w.heat
	if not heatOn or row.frozen then
		if heat and w.heatAlpha ~= 0 then
			w.heatAlpha = 0
			Motion.Fade(heat, 0, 0)
		end
		return
	end
	if not heat then
		heat = w:CreateTexture(nil, "BACKGROUND")
		heat:SetAllPoints(w)
		heat:SetAlpha(0)
		w.heat, w.heatAlpha = heat, 0
	end
	local s = heatFor(row, now)
	local unit = row.record.unitKey
	local same = w.heatUnit == unit
	w.heatUnit, w.heatStep = unit, s
	if s > 0 and w.heatState ~= id then
		w.heatState = id
		Theme.Fill(heat, Theme.State(id).token)
	end
	local alpha = ALPHA[s]
	if w.heatAlpha ~= alpha then
		w.heatAlpha = alpha
		Motion.Fade(heat, alpha, (same and animOn) and Motion.FAST or 0)
	end
end

local function fillRow(view, w, row)
	local rec = row.record
	local state = row.state or "UNKNOWN"
	local id = row.ward and "ward" or STATE_ID[state]
	local c = view.columns
	w.data = row
	w.stripe:SetState(id)
	if w.badge:GetState() ~= id then
		w.badge:SetState(id)
		w.badge:SetWidth(c.badge)
	end
	setName(view, w.name, unitLabel(rec))
	local frozen = row.frozen == true
	local classFile = not frozen and rec.classFile or nil
	if w.classFile ~= classFile or w.frozen ~= frozen then
		w.classFile = classFile
		local color = classColor(classFile)
		w.classColor = color
		if color then
			Theme.ClassText(w.name, color[1], color[2], color[3])
		else
			Theme.Text(w.name, frozen and "text-2" or "text-1")
		end
		if w.frozen ~= frozen then
			w.frozen = frozen
			w.badge:SetMuted(frozen)
			w.stripe:SetAlpha(frozen and ThreatList.FROZEN_ALPHA or 1)
			w.bar.track:SetAlpha(frozen and ThreatList.FROZEN_ALPHA or 1)
		end
		w.paintMark(w.classMark)
	end
	show(w.ring, rec.unitToken == "player")
	local roleIcon = rec.role and ROLE_ICON[rec.role]
	if roleIcon then setIcon(w.role, roleIcon) end
	ShowMark(w.role, roleIcon or "role-dps", c.showRole and roleIcon ~= nil)
	ShowMark(w.tank, "holder", c.showTank and row.isHolder == true)

	local unknown = state == "UNKNOWN"
	local stateOnly = not unknown and rec.mode == "state"
	show(w.bar, not stateOnly)
	show(w.dash, stateOnly)
	if stateOnly then
		setText(view, w.dash, L.MON_DASH)
	else
		local percent = not unknown and rec.mode == "values" and rec.scaledPercent or nil
		local predicted = percent ~= nil and not frozen and (row.stateReason == "predicted" or row.overtakeIn ~= nil)
		local warning, danger = ns.ThreatState.Thresholds()
		if w.warningAt ~= warning or w.dangerAt ~= danger then
			w.warningAt, w.dangerAt = warning, danger
			w.bar:SetThresholds(warning, danger)
		end
		w.bar:Set(percent, id, false, predicted)
	end

	show(w.margin, c.showMargin)
	if c.showMargin then
		local known = not unknown and rec.mode == "values" and row.margin ~= nil
		setText(view, w.margin, known and signed(row.margin) or L.MON_DASH)
	end

	-- the trend cell: "stale" for old data, "~4 s" for a predicted overtake, else the arrow (SPEC-03 §2.5–§2.6)
	local arrow, eta = nil, nil
	if unknown then
		if row.stale or row.stateReason == "stale" then arrow = "stale" end
	elseif rec.mode == "values" and not row.isHolder and not frozen then
		if row.overtakeIn then
			eta = L.MON_TIME:format(row.overtakeIn)
		elseif row.trend then
			local Calc = ns.ThreatCalc
			if row.trend > Calc.ARROW then arrow = "trend-up"
			elseif row.trend < -Calc.ARROW then arrow = "trend-down"
			else arrow = "trend-flat" end
		end
	end
	if arrow then
		setIcon(w.trend, arrow)
		local token = (arrow ~= "stale" and row.trendConfidence == "low") and "text-3" or "text-2"
		if w.trend.token ~= token then
			w.trend.token = token
			Theme.Tint(w.trend, token)
		end
	end
	ShowMark(w.trend, arrow or "trend-flat", c.showTrend and arrow ~= nil, w.trend.token, "CENTER")
	show(w.time, c.showTrend and eta ~= nil)
	if eta then setText(view, w.time, eta) end

	if heatOn or w.heat then paintHeat(w, row, id, view.now or Compat.Now()) end

	if Widgets.Tooltip.Owner() == w then
		Widgets.Tooltip.Show(w, ThreatList.RowTooltip(row), "TOP")
	end
end

-- The tank line: the holder's name, the name of an unwatched holder, or "Unknown tank". `last`: of the last fight.
local function tankText(last)
	local State = last and ns.LastFight or ns.ThreatState
	if State.tank then return L.MON_TANK:format(unitLabel(State.tank.record)), nil end
	if State.tankReason == "not-watched" then
		local name = last and State.holderName or not last and ns.TargetTracker.HolderName() or L.MON_UNWATCHED
		return L.MON_TANK:format(L.MON_TANK_OUTSIDE:format(name)), "WHY_TANK_UNWATCHED"
	end
	return L.MON_TANK_UNKNOWN, "WHY_TANK_UNKNOWN"
end

-- The player's margin: a number in values, the game's band for a tank in state only, else "—" and why.
local function ownMargin(row)
	local rec = row.record
	if row.stale then return L.MON_DASH, "stale" end
	if rec.mode == "values" and row.margin ~= nil then return signed(row.margin), nil end
	if rec.mode == "state" then
		local band = row.isHolder and row.isTank and type(rec.leadSituation) == "number" and LEAD_BAND[rec.leadSituation]
		if band then return L[band], nil end
		return L.MON_DASH, "state-only"
	end
	return L.MON_DASH, row.marginReason or row.reason or "missing"
end

-- The mob's name and classification, read once per mob (again while the name is not known yet).
local function mobInfo(view)
	local Tracker = ns.TargetTracker
	if view.infoKey ~= Tracker.mobKey or (Tracker.mobKey and view.infoName == nil) then
		view.infoKey = Tracker.mobKey
		view.infoName, view.infoClass = Tracker.MobName(), Tracker.MobClassification()
	end
	if Tracker.mobKey then return view.infoName or L.MON_UNKNOWN_MOB, view.infoClass end
	return nil, nil
end

local function drawHeader(view, situation)
	local last = situation == "last"
	local State = last and ns.LastFight or ns.ThreatState
	local mobName, classification = mobInfo(view)
	local title, class = mobName, nil
	if last then title, class = State.name or L.MON_UNKNOWN_MOB, L.MON_LAST_TAG
	elseif situation == "none" then title = L.MON_NO_TARGET
	elseif situation == "died" then title = L.MON_DIED
	elseif situation == "lost" then title = L.MON_LOST
	elseif situation == "ended" then title = L.MON_COMBAT_ENDED
	else
		local key = CLASSIFICATION[classification or ""]
		class = key and L[key]
	end
	title = title or L.MON_NO_TARGET
	local pinned = ns.Features and ns.Features.On("multitarget") and ns.TargetTracker.Pinned
		and ns.TargetTracker.Pinned() ~= nil and ns.TargetTracker.Pinned() == ns.TargetTracker.mobKey
	pinned = pinned == true
	show(view.unpin, pinned)
	if pinned then ShowMark(view.unpin.icon, "pin", true, "text-2", "CENTER") end
	local pinWidth = pinned and view.pinWidth or 0
	if view.headerPinned ~= pinned then
		view.headerPinned = pinned
		view.mobRoom = nil   -- the name moves (below)
	end
	-- the call icon of the monitored mob before its name, when its plate has one (M18.5, SPEC-10 §16.8)
	local call = (situation == "list" or situation == "unavailable") and Widgets.CallOf(ns.TargetTracker.mobKey) or false
	if call and not view.call then
		view.call = Widgets.CallMark(view.header)
		view.callAt = false
	end
	local room = 0
	if view.call then
		room = view.call:Set(call, view.mobMax - pinWidth)
		if call and view.callAt ~= pinWidth then
			view.callAt = pinWidth
			view.call:ClearAllPoints()
			view.call:SetPoint("TOPLEFT", view.header, "TOPLEFT", pinWidth, -2)
		end
	end
	view.callIndex = call
	if view.mobRoom ~= room then
		view.mobRoom = room
		view.mobLayout = nil
		view.mob:ClearAllPoints()
		view.mob:SetPoint("TOPLEFT", view.header, "TOPLEFT", pinWidth + room, -1)
	end
	if (view.tagged or false) ~= last then   -- the tag of the last fight in the place of the mob's kind
		view.tagged, view.mobLayout = last, nil
		ink(view.class, last and "text-2" or "text-3")
		show(view.tag, last)
		view.class:SetPoint("LEFT", view.mob, "RIGHT", last and 8 or 4, 0)
	end
	show(view.class, class ~= nil)
	if class then setText(view, view.class, class) end
	if view.mob.shownText ~= title or view.mobLayout ~= view.layoutVersion then
		setName(view, view.mob, title)
		-- as wide as its text (the kind sits right after it), cut when it does not fit
		view.mobLayout = view.layoutVersion
		view.mob:SetWidth(0)
		-- the last fight has no badge at the right: what the tag leaves is the name's
		local most = last and (view.contentWidth or 0) - view.class:GetStringWidth() - 13 or view.mobMax - pinWidth - room
		view.mob:SetWidth(min(view.mob:GetStringWidth() + 1, max(1, most)))
	end

	local fight = situation == "list" or situation == "unavailable"
	local own = (situation == "list" or last) and State.self or nil
	local badge = nil
	if situation == "unavailable" then badge = "unknown"
	elseif own and not last then badge = own.ward and "ward" or STATE_ID[own.state] end
	show(view.badge, badge ~= nil)
	if badge then view.badge:SetState(badge) end

	local tank, tankWhy = nil, nil
	if fight or last then tank, tankWhy = tankText(last)
	elseif situation == "ended" then tank = mobName end
	view.tankWhy = fight and tankWhy or nil
	show(view.tank, tank ~= nil)
	-- "words only": the line already says "Tank: …", so the mark has no word of its own here
	show(view.tankIcon, (fight or last) and State.tank ~= nil and view.marks ~= "text")
	if tank then setName(view, view.tank, tank) end

	local margin, marginWhy = nil, nil
	if own then margin, marginWhy = ownMargin(own) end
	view.marginWhy = marginWhy
	show(view.margin, margin ~= nil)
	if margin then setText(view, view.margin, L.MON_MARGIN:format(margin)) end

	local notice = situation == "list" and own == nil
	show(view.notice, notice)
	if notice then setText(view, view.notice, L.MON_NOT_ON_LIST) end
	local height = ThreatList.HEADER_HEIGHT + (notice and ThreatList.NOTICE_HEIGHT or 0)
	if view.headerHeight ~= height then
		view.headerHeight = height
		view.header:SetHeight(height)
	end
	view.title = title
end

-- The tooltip of the header: the state, the tank and the margin, each with its reason when unknown.
function View:HeaderTooltip()
	local situation = self.situation
	if situation == "last" then
		return { self.title, L.MON_LAST_TAG, (ns.LastFight.Footer()), (tankText(true)), tokens = { [2] = "text-2", [3] = "text-2" } }
	end
	if situation ~= "list" and situation ~= "unavailable" then return nil end
	local State = ns.ThreatState
	local lines = { self.title }
	local own = situation == "list" and State.self or nil
	if self.callIndex then
		lines[#lines + 1] = L.FOCUS_TIP_CALL:format(L.TIP_TAGGED:format(Widgets.CallName(self.callIndex), L.CAT_CALCULATED))
	end
	if situation == "unavailable" then
		lines[#lines + 1] = L.TIP_STATE_UNKNOWN:format(L.STATE_UNKNOWN)
		lines[#lines + 1] = why(State.modeReason)
	elseif own then
		local def = Theme.State(own.ward and "ward" or STATE_ID[own.state])
		stateLine(lines, L.TIP_STATE_OWN:format(L[def.labelKey]), own.state)
		stateLines(lines, own, Compat.Now())
	else
		lines[#lines + 1] = L.MON_NOT_ON_LIST
	end
	local tank = tankText()
	lines[#lines + 1] = tank
	if self.tankWhy then lines[#lines + 1] = L[self.tankWhy] end
	if own then
		local margin, marginWhy = ownMargin(own)
		lines[#lines + 1] = L.TIP_MARGIN:format(marginWhy and why(marginWhy) or margin)
	end
	return lines
end

-- What the footer says: the text, its colour, the share of valid reads (nil out of a reading) and, for the last fight
-- only, the shorter text of a narrow window.
local function footerState(view, situation)
	local Scanner, State = ns.ThreatScanner, ns.ThreatState
	local text, token, valid, short = "", "text-3", nil, nil
	if ns.Demo and ns.Demo.IsActive() then
		text, token = L.MON_DEMO, "warn"
	elseif situation == "last" then
		text, short = ns.LastFight.Footer()
	elseif situation == "idle" or situation == "ended" then
		text = L.MON_NOT_IN_COMBAT
	elseif situation == "list" or situation == "unavailable" or situation == "empty" then
		local now = Compat.Now()
		local age = max(now - Scanner.lastScanAt, 0)
		if Scanner.scans == 0 then age = 0 end
		valid = Scanner.Quality(now)
		local stateOnly = State.mode == "state"
		if valid then text = L[stateOnly and "MON_QUALITY_STATE" or "MON_QUALITY"]:format(age, floor(valid))
		else text = L[stateOnly and "MON_QUALITY_STATE_NONE" or "MON_QUALITY_NONE"]:format(age) end
		if (valid and valid < 50) or age > 2 / Scanner.Rate() then token = "warn" end
	end
	local focus = view.focus
	if focus and focus.open and not (ns.Demo and ns.Demo.IsActive()) then text, token, short = focus:Footer() end
	return text, token, valid, short
end

-- Does zero-clutter leave this part in place? True with the `zeroclutter` switch off.
local function partShown(part) return ns.Clutter == nil or ns.Clutter.Shown(part) end

-- A footer that is out and warns comes back until the end of the fight (SPEC-03 §7.3). Readings that are old only
-- because nobody has asked for new ones yet (the window just shown) are not a warning.
local function bringFooter(view, token)
	if token ~= "warn" or partShown("footer") then return end
	local listOpen = view.focus and view.focus.open
	if not listOpen and not ns.ThreatScanner.active then return end
	local deciding = view.deciding
	view.deciding = true            -- the change must not draw the view inside this draw
	ns.Clutter.Return("footer", "warning")
	view.deciding = deciding
end

local function drawFooter(view, situation)
	local text, token, valid, short = footerState(view, situation)
	view.valid, view.aging, view.footerFull = valid, short ~= nil, nil
	if short then
		-- the whole sentence where it fits beside the button as an icon, else its first half and the rest in the tooltip
		ns.LastFight.Age()
		view.quality:SetWidth(0)
		setText(view, view.quality, text)
		local room = (view.contentWidth or 0) - (view.last.there == false and 0
			or ThreatList.LAST_INSET + ThreatList.LAST_ICON_WIDTH + 6)
		if view.quality:GetStringWidth() > room then view.footerFull, text = text, short end
		view.footerLength = false
	end
	-- a footer that warns says it with a second mark, never with its colour alone (ui-style 4.4): the icon `stale` before
	-- the words, or "!" in "words only". "icons only": the words go to the tooltip and the icon stays. The demo keeps
	-- its words and needs no mark: they say that nothing on screen is real
	local demo = ns.Demo and ns.Demo.IsActive()
	local iconsOnly = view.marks == "icons" and not demo
	local warning = token == "warn" and not demo
	local warn = warning and view.marks ~= "text"
	if warning and not warn then text = "! " .. text end
	setText(view, view.quality, text)
	ink(view.quality, token)
	show(view.quality, not iconsOnly)
	show(view.staleIcon, warn)
	local inset = warn and not iconsOnly and ThreatList.WARN_INSET or 0
	if view.footerInset ~= inset then
		view.footerInset, view.footerLength = inset, false
		view.quality:ClearAllPoints()
		view.quality:SetPoint("LEFT", view.footer, "LEFT", inset, 0)
	end
	-- the footer's font is monospaced: its room changes with the length of the text, not with every digit
	if view.footerLength ~= #(view.quality.shownText or "") or view.footerMarks ~= view.marks then view:LayoutLast() end
end

-- Shares the footer between its text and *Last fight*: the words where both fit, an icon where they do not; "words
-- only" keeps the words and "icons only" the icon (SPEC-07 §5.3). A text cut short is said by the footer's tooltip.
function View:LayoutLast()
	local last, quality = self.last, self.quality
	local width = self.contentWidth or 0
	self.footerLength, self.footerMarks = #(quality.shownText or ""), self.marks
	local needed = 0
	if self.marks ~= "icons" then
		quality:SetWidth(0)                 -- the natural width first
		needed = quality:GetStringWidth()
	end
	local words = last.label:GetStringWidth() + 8
	local room = width - ThreatList.LAST_INSET - words - 6 - (self.footerInset or 0)
	local asWords = last.asWords
	if self.marks == "text" then asWords = true
	elseif self.marks == "icons" or needed > room then asWords = false
	elseif asWords == nil or needed <= room - ThreatList.LAST_SPARE then asWords = true end
	last.asWords = asWords
	show(last.label, asWords)
	show(last.icon, not asWords)
	local buttonWidth = asWords and words or ThreatList.LAST_ICON_WIDTH
	last:SetWidth(buttonWidth)
	local taken = last.there == false and 0 or ThreatList.LAST_INSET + buttonWidth + 6
	local free = max(20, width - taken - (self.footerInset or 0))
	quality:SetWidth(free)
	self.footerCut = needed > free
end

-- Whether there is a fight to open: on the events of the store and when the view shows, never per redraw.
function View:RefreshLast()
	local last = self.last
	-- no button while the player has the reports off (M23.4b): the footer's text takes its room
	local G = ns.ReportGates
	local there = G == nil or G.On("reports")
	if last.there ~= there then
		last.there = there
		last:SetShown(there)
		self:LayoutLast()
	end
	local on = there and ns.Shortcuts.Report() ~= nil
	if last.on == on then return end
	last.on = on
	local token = on and "accent-text" or "text-3"
	Theme.Text(last.label, token)
	Theme.Tint(last.icon, token)
	if not on then Theme.Tint(last.hover, "surface-3", 0) end
end

local function listMessage(view, situation)
	if situation == "none" then return L.MON_NO_TARGET_HINT end
	if situation == "idle" then return L.MON_NOT_IN_COMBAT end
	if situation == "empty" then return L.MON_EMPTY end
	if situation == "unavailable" then return L.MON_UNAVAILABLE, why(ns.ThreatState.modeReason) end
	return nil
end

-- Brings the order up to date (MON-13): at once when asked (a new mob, an order, DANGER), else once a second; in between
-- the rows keep their places, the ones that left go and the new ones join at the end.
function View:Order(now)
	local Model = self.model
	local rows, order, member = Model.rows, self.order, self.member
	for k in pairs(member) do member[k] = nil end
	local resort = self.forceSort or Model.mobKey ~= self.mobKey or now - self.sortedAt >= ThreatList.RESORT - 1e-6
	local kept = 0
	for i = 1, #order do
		local index = order[i]
		local row = rows[index]
		if index <= Model.count and row.present and row.state then
			if row.record.unitKey ~= self.keys[index] then resort = true end
			kept = kept + 1
			order[kept] = index
			member[index] = true
		end
	end
	for i = #order, kept + 1, -1 do order[i] = nil end
	if kept == 0 then resort = true end
	for i = 1, Model.count do
		local row = rows[i]
		if row.present and row.state and not member[i] then order[#order + 1] = i end
		self.keys[i] = row.record.unitKey
	end
	if resort then
		sortRows(rows, order, ThreatList.Sort())
		self.sortedAt, self.forceSort, self.mobKey = now, false, Model.mobKey
		self.sorts = self.sorts + 1
	end
	return order
end

local function drawRows(view, situation)
	local Model = view.model
	local height = (view.contentHeight or 0) - view.headerHeight - view.stripHeight - view.listHeadHeight
		- view.footerHeight
	local places = max(1, floor((height + 0.5) / ThreatList.ROW_HEIGHT))
	if view.rowCap then places = min(places, view.rowCap) end
	local total, used = 0, 0
	local order
	view.now = Compat.Now()
	if situation == "list" or situation == "ended" or situation == "last" then
		order = view:Order(view.now)
		total = #order
	end
	if total > 0 then
		used = min(total, places)
		local hidden = 0
		if total > places and places > 1 then
			used = places - 1
			hidden = total - used
		elseif total > places then
			hidden = total - used
		end
		-- the player's row is always visible: it takes the last visible place when it would fall below
		local own
		for i = used + 1, total do
			if Model.rows[order[i]].record.unitToken == "player" then own = order[i] end
		end
		for i = 1, used do
			local w = view.widgets[i]
			if not w then
				w = newRowWidget(view, i)
				view.widgets[i] = w
			end
			local index = (own and i == used) and own or order[i]
			view:LayoutRow(w)
			fillRow(view, w, Model.rows[index])
			show(w, true)
		end
		local more = hidden > 0 and places > 1
		show(view.more, more)
		if more then
			setText(view, view.more, L.MON_MORE:format(hidden))
			if view.moreAt ~= used then
				view.moreAt = used
				view.more:ClearAllPoints()
				view.more:SetPoint("TOPLEFT", view.list, "TOPLEFT", 8, -used * ThreatList.ROW_HEIGHT - 4)
			end
		end
	else
		show(view.more, false)
	end
	for i = used + 1, #view.widgets do
		local w = view.widgets[i]
		w.data = nil
		show(w, false)
	end
	view.shownRows = used

	show(view.listHead, total > 0 and view.listHeadHeight > 0)
	if total > 0 then
		local by = ThreatList.Sort()
		local label = L[SORT_LABEL[by]]
		setText(view, view.sortButton.label, L.MON_SORT:format(label))
		view.sortButton:SetWidth(view.sortButton.label:GetStringWidth() + 16)
		local pin = ThreatList.PinSelf()
		setText(view, view.pinButton.label, pin and L.MON_PIN_ON or L.MON_PIN_OFF)
		view.pinButton:SetWidth(view.pinButton.label:GetStringWidth() + 16)
		ink(view.pinButton.label, pin and "accent-text" or "text-3")
		setIcon(view.pinButton.icon, pin and "check" or "minus")
	end
	local message, reason = listMessage(view, situation)
	show(view.message, message ~= nil)
	show(view.reason, reason ~= nil)
	if message then setText(view, view.message, message) end
	if reason then setText(view, view.reason, reason) end
end

-- Places the pull bar of the Dungeon Focus (UI/FocusList.lua) and the Coach strip (UI/CoachStrip.lua) between the
-- header and the list header while they are present. In a window so low that the list would have fewer than two rows,
-- the list header gives its room to the rows (SPEC-04 §3.1). The open list of the Dungeon Focus takes the whole room of
-- the list header and the list (SPEC-07 §2.3); it closes when the bar goes.
function View:Arrange()
	local strip, focus = self.strip, self.focus
	local present = strip ~= nil and ns.CoachStrip.Placed()
	local pull = focus ~= nil and ns.FocusList.Placed()
	-- the pre-aggro line (UI/PreAggroLine.lua) is there out of combat only, under the pull bar of the last fight
	local pre = self.preaggro ~= nil and ns.PreAggroLine.Present()
	if focus and not pull then focus.open = false end
	local listOpen = pull and focus.open
	local height = present and ns.CoachStrip.HEIGHT or 0
	if pull then height = height + ns.FocusList.BAR_HEIGHT end
	if pre then height = height + ns.PreAggroLine.HEIGHT end
	local headHeight = partShown("listhead") and ThreatList.LISTHEAD_HEIGHT or 0
	local footHeight = partShown("footer") and ThreatList.FOOTER_HEIGHT or 0
	local room = (self.contentHeight or 0) - self.headerHeight - height - headHeight - footHeight
	if (present or pull or pre) and floor(room / ThreatList.ROW_HEIGHT) < 2 then
		room, headHeight = room + headHeight, 0
		if focus then focus:Layout(self.contentWidth or 0, room) end
	elseif focus then
		focus:Layout(self.contentWidth or 0, room + headHeight)
	end
	local noHead = headHeight == 0
	self.stripHeight, self.listHeadHeight, self.footerHeight = height, headHeight, footHeight
	if focus then self.focusPresent = pull end
	show(self.footer, footHeight > 0)
	if present == self.stripPresent and noHead == self.noListHead and footHeight == self.footerPlaced
		and pull == self.pullPlaced and listOpen == self.listOpen and pre == self.prePlaced then
		return
	end
	self.stripPresent, self.noListHead, self.pullPlaced, self.listOpen = present, noHead, pull, listOpen
	self.prePlaced = pre
	if focus and ns.Window then ns.Window:RefreshMobs() end   -- its *Mobs* button says whether the list is open
	self.footerPlaced = footHeight
	local above = self.header
	if pull then
		focus.bar:ClearAllPoints()
		focus.bar:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, 0)
		focus.bar:SetPoint("TOPRIGHT", above, "BOTTOMRIGHT", 0, 0)
		above = focus.bar
	end
	if pre then
		local line = self.preaggro
		line:ClearAllPoints()
		line:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, 0)
		line:SetPoint("TOPRIGHT", above, "BOTTOMRIGHT", 0, 0)
		above = line
	end
	if self.preaggro then show(self.preaggro, pre) end
	if present then
		strip:ClearAllPoints()
		strip:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, 0)
		strip:SetPoint("TOPRIGHT", above, "BOTTOMRIGHT", 0, 0)
		above = strip
	end
	self.listHead:ClearAllPoints()
	self.listHead:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, 0)
	self.listHead:SetPoint("TOPRIGHT", above, "BOTTOMRIGHT", 0, 0)
	self.list:ClearAllPoints()
	self.list:SetPoint("TOPLEFT", noHead and above or self.listHead, "BOTTOMLEFT", 0, 0)
	self.list:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", 0, footHeight)
	if focus then
		show(focus.bar, pull)
		show(focus.list, listOpen)
		show(self.list, not listOpen)
		if listOpen then
			focus.list:ClearAllPoints()
			focus.list:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, 0)
			focus.list:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", 0, footHeight)
		end
	end
	if strip then show(strip, present) end
end

-- The units of the monitored mob the list would show.
local function listed(situation)
	if situation == "last" then return ns.LastFight.count end
	if situation ~= "list" and situation ~= "ended" then return 0 end
	local Model, n = ns.ThreatModel, 0
	for i = 1, Model.count do
		local row = Model.rows[i]
		if row.present and row.state then n = n + 1 end
	end
	return n
end

-- The mobs of the open list of the Dungeon Focus.
local function pulled()
	local _, n = ns.MobTracker.List()
	return min(n, ns.FocusList.POOL)
end

-- The rows the window makes room for: what there is, from Config.ROWS.min to the player's most.
local function rowsFor(view, count) return max(ns.Config.ROWS.min, min(count, view.rowCap)) end

-- Auto height (SPEC-03 §4.7): asks the window for the height of what is about to be drawn, before it is arranged.
function View:Fit(situation)
	local Window = ns.Window
	self.rowCap = Window and Window:AutoRows() or nil
	self.fitRows = nil
	if not self.rowCap then return end
	local focus = self.focus
	local pull = focus ~= nil and ns.FocusList.Placed()
	local listOpen = pull and focus.open
	local rows = rowsFor(self, listOpen and pulled() or listed(situation))
	if listOpen then self.fitRows = rows end
	local height = self.headerHeight + rows * ThreatList.ROW_HEIGHT
	if partShown("footer") then height = height + ThreatList.FOOTER_HEIGHT end
	if not listOpen and partShown("listhead") then height = height + ThreatList.LISTHEAD_HEIGHT end
	if self.strip and ns.CoachStrip.Placed() then height = height + ns.CoachStrip.HEIGHT end
	if pull then height = height + ns.FocusList.BAR_HEIGHT end
	if self.preaggro and ns.PreAggroLine.Present() then height = height + ns.PreAggroLine.HEIGHT end
	self.fitting = true            -- the new size of the frame must not draw the view inside this draw
	local given = Window:FitMonitor(height)
	self.fitting = false
	if given then self.contentHeight = given end
end

-- The Dungeon Focus has read the pull again (MOBS_UPDATED): the bar and its list are drawn, and the whole view only when
-- the bar comes or goes. A hidden view only notes that it is out of date.
function View:MobsUpdated()
	if not self.columns then return end
	if not self:IsVisible() then
		self.dirty = true
		return
	end
	if ns.FocusList.Placed() ~= (self.focusPresent == true) then return self:Redraw() end
	-- the open list wants another height
	if self.fitRows and self.rowCap and rowsFor(self, pulled()) ~= self.fitRows then return self:Redraw() end
	if self.focusPresent then
		self.focus:Draw()
		if self.focus.open then
			local situation = self.situation or ThreatList.Situation()
			if not partShown("footer") then
				local _, token = footerState(self, situation)
				if token == "warn" then
					bringFooter(self, token)
					return self:Redraw()
				end
			end
			drawFooter(self, situation)
		end
	end
end

-- New marks (the setting, or the first layout): what depends on them outside a redraw (the pin's width, the place of
-- the tank line); the rows are laid out again.
function View:ApplyMarks()
	local mode = Theme.MarksMode()
	self.marks = mode
	local words = mode == "text"
	self.pinWidth = words and Widgets.MarkWidth("pin") + 4 or 14
	self.unpin:SetWidth(self.pinWidth)
	self.headerPinned, self.mobLayout, self.mobRoom = nil, nil, nil
	self.tank:ClearAllPoints()
	self.tank:SetPoint("TOPLEFT", self.header, "TOPLEFT", words and 0 or 14, -20)
	self.layoutVersion = self.layoutVersion + 1
end

-- The call icons changed (CALL_ICONS_CHANGED): the header only when the monitored mob's icon did. The rows of the
-- Dungeon Focus are UI/FocusList.lua's.
function View:CallsChanged()
	if not self.columns or not self.situation or not self:IsVisible() then return end
	local situation = self.situation
	local call = (situation == "list" or situation == "unavailable") and Widgets.CallOf(ns.TargetTracker.mobKey) or false
	if call ~= (self.callIndex or false) then drawHeader(self, situation) end
end

-- Draws the view from the Data modules. A hidden view only notes that it is out of date.
function View:Redraw()
	if not (ns.Features and ns.Features.On("monitor")) or not self.columns or self.fitting or self.deciding then
		return
	end
	if not self:IsVisible() then
		self.dirty = true
		return
	end
	self.dirty = false
	self.redraws = self.redraws + 1
	if self.marks ~= Theme.MarksMode() then
		self:ApplyMarks()
		self.columns = self:Columns(self.contentWidth)
		for _, w in ipairs(self.widgets) do self:LayoutRow(w) end
	end
	local situation = ThreatList.Situation()
	self.situation = situation
	local model = situation == "last" and ns.LastFight or ns.ThreatModel
	if self.model ~= model then   -- the live rows and the kept ones share nothing but the widgets
		self.model, self.forceSort = model, true
		for i = #self.order, 1, -1 do self.order[i] = nil end
	end
	drawHeader(self, situation)
	-- what zero-clutter had taken out and is needed now comes back before the parts are placed
	if self.strip then
		self.deciding = true
		ns.CoachStrip.Claim()
		self.deciding = false
	end
	if not partShown("footer") then
		local _, token = footerState(self, situation)
		bringFooter(self, token)
	end
	self:Fit(situation)
	self:Arrange()
	if self.listOpen then
		show(self.listHead, false)
	else
		drawRows(self, situation)
	end
	if self.focusPresent then self.focus:Draw() end
	if self.prePlaced then self.preaggro:Draw() end
	drawFooter(self, situation)
end

-- The count of the plates changed (PRE_AGGRO_UPDATED): the line is written again, and the whole view only when the line
-- comes or goes.
function View:PreAggroUpdated()
	if not self.preaggro or not self.columns then return end
	if not self:IsVisible() then
		self.dirty = true
		return
	end
	if ns.PreAggroLine.Present() ~= (self.prePlaced == true) then return self:Redraw() end
	if self.prePlaced then self.preaggro:Draw() end
end

-- The tooltip of the list header's order button.
local function sortTip()
	local lines = { L[SORT_LABEL[ThreatList.Sort()]] }
	note(lines, L.MON_SORT_TIP)
	if ThreatList.Sort() == "absolute" then
		local Model, known = ThreatList.view.model, false
		for i = 1, Model.count do
			local row = Model.rows[i]
			if row.present and not row.stale and type(row.record.rawThreat) == "number" then known = true end
		end
		if not known then lines[#lines + 1] = L.MON_SORT_NEEDS_VALUES end
	end
	return lines
end

local function textButton(parent, withIcon)
	local b = CreateFrame("Button", nil, parent)
	b:SetHeight(ThreatList.LISTHEAD_HEIGHT)
	if withIcon then
		b.icon = iconTexture(b, "minus", 10, "text-3")
		b.icon:SetPoint("LEFT", b, "LEFT", 2, 0)
	end
	b.label = line(b, "Th", "text-3")
	b.label:SetPoint("LEFT", b, "LEFT", withIcon and 14 or 8, 0)
	return b
end

-- Builds the view in `page` (the Monitor tab). The caller gives it its size with :Layout(width, height).
function ThreatList.Build(page)
	local view = CreateFrame("Frame", nil, page)
	view:SetPoint("TOPLEFT", page, "TOPLEFT", ThreatList.PAD_X, -ThreatList.PAD_TOP)
	view:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -ThreatList.PAD_X, 2)
	for name, fn in pairs(View) do view[name] = fn end
	view.redraws, view.writes, view.sorts, view.layoutVersion = 0, 0, 0, 0
	view.marks, view.pinWidth = "both", 14
	view.widgets, view.order, view.member, view.keys = {}, {}, {}, {}
	view.sortedAt, view.forceSort, view.mobKey = -math.huge, true, nil
	view.headerHeight, view.shownRows, view.model = ThreatList.HEADER_HEIGHT, 0, ns.ThreatModel
	view.measure = Widgets.StateBadge(view, { bare = true })
	view.measure:Hide()
	view.badgeWidth = badgeColumn(view)

	local header = CreateFrame("Frame", nil, view)
	header:SetHeight(ThreatList.HEADER_HEIGHT)
	header:SetPoint("TOPLEFT", view, "TOPLEFT", 0, 0)
	header:SetPoint("TOPRIGHT", view, "TOPRIGHT", 0, 0)
	header:EnableMouse(true)
	view.header = header
	view.mob = line(header, "BodyMedium", "text-1")
	view.mob:SetPoint("TOPLEFT", header, "TOPLEFT", 0, -1)
	view.badge = Widgets.StateBadge(header, { large = true })
	view.badge:SetPoint("TOPRIGHT", header, "TOPRIGHT", 0, 0)
	view.unpin = CreateFrame("Button", nil, header)
	view.unpin:SetSize(14, 14)
	view.unpin:SetPoint("TOPLEFT", header, "TOPLEFT", -1, -1)
	view.unpin.icon = iconTexture(view.unpin, "pin", 12, "accent-text")
	view.unpin.icon:SetPoint("CENTER", view.unpin, "CENTER", 0, 0)
	view.unpin:SetScript("OnClick", function() ns.TargetTracker.Pin(nil) end)
	Widgets.Tooltip.Attach(view.unpin, L.FOCUS_PIN_TIP, "BOTTOM")
	view.unpin:Hide()
	view.class = line(header, "Small", "text-3")
	view.class:SetPoint("LEFT", view.mob, "RIGHT", 4, 0)
	view.tag = Theme.Slice(header, "rr_fill_4", "surface-3", "BACKGROUND")   -- behind *Last fight*
	view.tag:SetPoint("TOPLEFT", view.class, "TOPLEFT", -4, 1)
	view.tag:SetPoint("BOTTOMRIGHT", view.class, "BOTTOMRIGHT", 4, -1)
	view.tag:Hide()
	view.tankIcon = iconTexture(header, "tank", 10, "text-2")
	view.tankIcon:SetPoint("TOPLEFT", header, "TOPLEFT", 0, -21)
	view.tank = line(header, "Row", "text-2")
	view.tank:SetPoint("TOPLEFT", header, "TOPLEFT", 14, -20)
	view.margin = line(header, "RowMono", "text-2", "RIGHT")
	view.margin:SetPoint("TOPRIGHT", header, "TOPRIGHT", 0, -20)
	view.notice = line(header, "Small", "text-2")
	view.notice:SetPoint("TOPLEFT", header, "TOPLEFT", 0, -33)
	Widgets.Tooltip.Attach(header, function() return view:HeaderTooltip() end, "BOTTOM")

	view.stripHeight, view.listHeadHeight = 0, ThreatList.LISTHEAD_HEIGHT
	view.footerHeight = ThreatList.FOOTER_HEIGHT
	if ns.PreAggroLine and ns.PreAggro and ns.PreAggro.On() then view.preaggro = ns.PreAggroLine.Build(view) end
	if ns.CoachStrip then
		view.strip = ns.CoachStrip.Build(view)
		view.strip:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, 0)
		view.strip:SetPoint("TOPRIGHT", header, "BOTTOMRIGHT", 0, 0)
	end

	if ns.FocusList then view.focus = ns.FocusList.Build(view) end

	view.listHead = CreateFrame("Frame", nil, view)
	view.listHead:SetHeight(ThreatList.LISTHEAD_HEIGHT)
	view.listHead:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, 0)
	view.listHead:SetPoint("TOPRIGHT", header, "BOTTOMRIGHT", 0, 0)
	view.sortButton = textButton(view.listHead, false)
	view.sortButton:SetPoint("LEFT", view.listHead, "LEFT", 0, 0)
	view.sortButton:SetScript("OnClick", function() ThreatList.NextSort() end)
	Widgets.Tooltip.Attach(view.sortButton, sortTip, "TOP")
	view.pinButton = textButton(view.listHead, true)
	view.pinButton:SetPoint("RIGHT", view.listHead, "RIGHT", 0, 0)
	view.pinButton:SetScript("OnClick", function() ThreatList.SetPinSelf(not ThreatList.PinSelf()) end)
	Widgets.Tooltip.Attach(view.pinButton, L.MON_PIN_TIP, "TOP")

	view.list = CreateFrame("Frame", nil, view)
	view.list:SetPoint("TOPLEFT", view.listHead, "BOTTOMLEFT", 0, 0)
	view.list:SetPoint("BOTTOMRIGHT", view, "BOTTOMRIGHT", 0, ThreatList.FOOTER_HEIGHT)
	view.more = line(view.list, "Row", "text-3")
	view.more:Hide()
	view.message = line(view.list, "BodyMedium", "text-2", "CENTER")
	if view.message.SetWordWrap then view.message:SetWordWrap(true) end
	view.message:SetPoint("CENTER", view.list, "CENTER", 0, 8)
	view.reason = line(view.list, "Small", "text-3", "CENTER")
	view.reason:SetPoint("TOP", view.message, "BOTTOM", 0, -4)

	local footer = CreateFrame("Frame", nil, view)
	footer:SetHeight(ThreatList.FOOTER_HEIGHT)
	footer:SetPoint("BOTTOMLEFT", view, "BOTTOMLEFT", 0, 0)
	footer:SetPoint("BOTTOMRIGHT", view, "BOTTOMRIGHT", 0, 0)
	footer:EnableMouse(true)
	view.footer = footer
	view.quality = line(footer, "RowMono", "text-3")
	view.quality:SetPoint("LEFT", footer, "LEFT", 0, 0)
	view.staleIcon = iconTexture(footer, "stale", 10, "warn")   -- made with the view: nothing is made in a fight
	view.staleIcon:SetPoint("LEFT", footer, "LEFT", 0, 0)
	view.staleIcon:Hide()
	local last = CreateFrame("Button", nil, footer)
	last:SetHeight(ThreatList.FOOTER_HEIGHT - 2)
	last:SetPoint("RIGHT", footer, "RIGHT", -ThreatList.LAST_INSET, 0)
	last.hover = Theme.Slice(last, "rr_fill_4", "surface-3", "BACKGROUND", 0)
	last.hover:SetAllPoints(last)
	last.label = line(last, "Th", "text-3", "CENTER")
	last.label:SetPoint("CENTER", last, "CENTER", 0, 0)
	last.label:SetText(L.LAST_FIGHT)
	last.icon = iconTexture(last, "clock", 10, "text-3")
	last.icon:SetPoint("CENTER", last, "CENTER", 0, 0)
	last.icon:Hide()
	last:SetScript("OnEnter", function(self)
		if self.on then Theme.Tint(self.hover, "surface-3", 1) end
	end)
	last:SetScript("OnLeave", function(self) Theme.Tint(self.hover, "surface-3", 0) end)
	last:SetScript("OnClick", function() ns.Shortcuts.OpenReport() end)   -- nothing without a finished recording
	Widgets.Tooltip.Attach(last, function()
		local id, why, more = ns.Shortcuts.Report()
		if id then return { L.LAST_FIGHT, L.LAST_FIGHT_TIP, tokens = { [2] = "text-2" } } end
		return { L.LAST_FIGHT, why, more, tokens = { [3] = "text-2" } }
	end, "TOP")
	view.last = last
	Widgets.Tooltip.Attach(footer, function()
		if ns.Demo and ns.Demo.IsActive() then return L.MON_DEMO_TIP end
		local why = view.valid == nil and (view.situation == "list" or view.situation == "unavailable")
			and L.WHY_NO_READS or nil
		local text = view.footerFull or (view.marks == "icons" or view.footerCut) and view.quality.shownText or nil
		if text and text ~= "" then return why and { text, why, title = false } or text end
		return why
	end, "TOP")

	view:RefreshLast()
	view:SetScript("OnShow", function(self)
		self:RefreshLast()
		self:Redraw()
	end)
	view:SetScript("OnHide", function() Widgets.Menu.Hide() end)
	ThreatList.view = view
	return view
end

---------------------------------------------------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------------------------------------------------
local function redraw()
	local view = ThreatList.view
	if view then view:Redraw() end
end

if ns.Bus then
	local Bus = ns.Bus
	-- the model and the states have run already (they registered first, TOC order)
	Bus.On("THREAT_UPDATED", redraw)
	Bus.On("TARGET_STATUS", redraw)
	Bus.On("LAST_FIGHT_AGED", function()
		local view = ThreatList.view
		if view and view.aging and view:IsVisible() then drawFooter(view, view.situation) end
	end)
	Bus.On("PRE_AGGRO_UPDATED", function()
		local view = ThreatList.view
		if view then view:PreAggroUpdated() end
	end)
	Bus.On("THEME_CHANGED", redraw)
	local function callHeader()
		local view = ThreatList.view
		if view then view:CallsChanged() end
	end
	ns.CallIcons.Listen(callHeader)
	Bus.On("DEMO_CHANGED", function()
		local view = ThreatList.view
		if view then
			Widgets.Menu.Hide()   -- its unit belongs to the other fight
			view.forceSort, view.infoKey = true, nil
			view:Redraw()
		end
	end)
	Bus.On("CONFIG_LOADED", function()
		readSettings()
		readHeat()
		readAnimations()
	end)
	-- whether *Last fight* has a fight to open
	local function lastFight()
		local view = ThreatList.view
		if view then view:RefreshLast() end
	end
	if ns.ReportGates then
		ns.ReportGates.Watch(function(changes)
			if changes.reports then lastFight() end
		end)
	end
	Bus.On("SESSIONS_CHANGED", lastFight)
	Bus.On("SESSION_STARTED", lastFight)
	Bus.On("SESSION_ENDED", lastFight)
	Bus.On("CONFIG_LOADED", lastFight)
	Bus.On("STATE_CHANGED", function(_, _, _, new)
		local view = ThreatList.view
		if view and new == "DANGER" then view.forceSort = true end
	end)
	Bus.On("CONFIG_CHANGED", function(path)
		if path == "account.settings.animations" then readAnimations() end
		if path == ns.FocusList.CALL_SETTING then callHeader() end
		if path == HEAT_PATH or path == MONITOR_KEY then
			readHeat()
			if not heatOn then Heatmap.Reset() end
			redraw()
			return
		end
		if type(path) ~= "string" or path:sub(1, #MONITOR_PREFIX) ~= MONITOR_PREFIX then return end
		override[path] = nil
		readSettings()
		local view = ThreatList.view
		if view then
			view.forceSort = true
			view:Redraw()
		end
	end)
end

if ns.addon then ns.addon.ThreatList = ThreatList end
