-- Reports: the view of the Reports window (SPEC-05 §3.6, SPEC-03 §4.11; ADR 0003, 0013, 0014, 0040). Lua 5.1; no game API is
-- named here (ARC-02): CreateFrame and Core/Compat.lua. Behind the `reports` switch. Threatwarden's own.
--
-- A header with the use of the store (an estimate), the table of the recordings (UI/ReportsTable.lua) and, in its place,
-- the report of the recording opened, built in slices by Data/Report.lua: every metric with its category marker and, in
-- its tooltip, the category and the reason. *All recordings* goes back to the same place of the table. With the `timeline` switch a
-- *Timeline* card follows the head card (UI/Timeline.lua, SPEC-05 §4.8): built after the report, in slices; with the
-- `replay` switch too, a click on it asks for the replay at that time. *Delete all...* and the report's Delete ask with
-- the dialog of UI/DeleteBox.lua, and are for closed recordings. Empty: *No recordings yet* and why recording is off or would not start. Read-only data are shown
-- and never changed. Nothing here is protected, so it works in combat too. With the `analytics` switch a
-- *Recordings · Analytics* selector sits at the top (the page is UI/Analytics.lua, remembered in memory until a
-- /reload) and the report has an *Analytics* card after the timeline's, built after it, in slices (SPEC-06 §3). With
-- the `export` switch too, *Export* in the head card opens the export box (UI/ExportBox.lua, SPEC-06 §4). With the
-- `aggrolost` switch the *Aggro lost* cards (Data/AggroLoss.lua, SPEC-05 §11.11) come after the *Fight* card, one for
-- each aggro loss in time order, SHOWN of them open and the others behind one button, MAX_CARDS at most; their *Open
-- in replay* asks for the replay at the start of the window with the loss focused.
--
--   Reports.Build(parent) -> view     built by UI/ReportsWindow.lua at its first opening; view:Layout(width, height),
--                                     view:Refresh(), view:Select(id) (nil closes the report), view:Rebuild(),
--                                     view:SetPage("recordings" | "analytics")
--   Reports.ShowPage(page)            the page the window shows next (and now, when built)
--   Reports.UsageText(usage)          "12 recordings · about 640 KB of 2 MB" (also the Recording card of Settings)
--   Reports.EmptyReason()             why the list is empty, nil when recording is on and would start
--
-- Bus (registered when the view is built): SESSIONS_CHANGED, SESSION_STARTED, SESSION_ENDED, REPORT_REQUESTED,
-- CONFIG_CHANGED, COMBAT_ENDED; it emits REPLAY_REQUESTED(id, t, lossT, lossU). Rows and cards
-- are pooled: nothing new is made for a recording already shown.
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local Reports = {}
ns.Reports, ns.modules.Reports = Reports, Reports

local L, Widgets, Theme, Compat = ns.L, ns.Widgets, ns.Theme, ns.Compat
local ipairs, type, max, min, floor, concat = ipairs, type, math.max, math.min, math.floor, table.concat

Reports.HEADER_HEIGHT = 20
Reports.CARD_WIDTH = 520
Reports.SPARE_CARDS = 40         -- unit cards made ahead, a raid's: SPARE_PER_FRAME a frame (M8.6)
Reports.SPARE_PER_FRAME = 8
Reports.BADGE_HEIGHT = 16
Reports.LOSS_PER_FRAME = 4       -- Aggro lost cards made a frame when the closed ones are asked for

local STATE_BADGE = { S = "safe", W = "warning", D = "danger", U = "unknown" }
local STATE_WORD = { S = "STATE_SAFE", W = "STATE_WARNING", D = "STATE_DANGER", U = "STATE_UNKNOWN" }
local CATEGORY = {
	detected = { key = "CAT_DETECTED", note = "REPORTS_NOTE_DETECTED", token = "text-2" },
	calculated = { key = "CAT_CALCULATED", note = "REPORTS_NOTE_CALCULATED", token = "text-2" },
	estimated = { key = "CAT_ESTIMATED", note = "REPORTS_NOTE_ESTIMATED", token = "warn" },
	predicted = { key = "CAT_PREDICTED", note = "REPORTS_NOTE_PREDICTED", token = "text-2" },
	hypothesis = { key = "CAT_HYPOTHESIS", note = "REPORTS_NOTE_HYPOTHESIS", token = "text-2" },
	unknown = { key = "CAT_UNKNOWN", note = "REPORTS_NOTE_UNKNOWN", token = "text-3" },
}
local BUILD_ERROR = {
	damaged = "REPORT_DAMAGED", recording = "REPORTS_RECORDING", unknown = "REPORTS_GONE",
	error = "REPORTS_FAILED", off = "REPORTS_FAILED",
}
local ROLE_KEY = { TANK = "ROLE_TANK", HEALER = "ROLE_HEALER", DAMAGER = "ROLE_DAMAGER" }

local function storage() return ns.Storage end
local function config() return ns.Config end
local function readOnly() return config() ~= nil and config():IsReadOnly("account") end
local function recordingOn() return ns.Features ~= nil and ns.Features.On("recording") end
-- The developer's switches say what the view is made with; the player's choice (M23.4b, Data/ReportGates.lua) what of it
-- shows and is read.
local function inVersion(name) return ns.Features ~= nil and ns.Features.On(name) end
local function gate(id)
	local G = ns.ReportGates
	return G == nil or G.On(id)
end
local function reportsOn() return gate("reports") end
local function timelineBuilt() return inVersion("timeline") end
local function timelineOn() return timelineBuilt() and gate("timeline") end
local function replayBuilt() return inVersion("replay") and timelineBuilt() end
local function replayOn() return inVersion("replay") and gate("replay") end
local function analyticsBuilt() return ns.Analytics ~= nil and inVersion("analytics") end
local function analyticsOn() return ns.Analytics ~= nil and ns.Analytics.On() end
local function exportBuilt() return ns.ExportBox ~= nil and ns.Export ~= nil and ns.Export.InVersion() end
local function exportOn() return ns.ExportBox ~= nil and ns.Export ~= nil and ns.Export.On() end
local function lossOn() return ns.AggroLoss ~= nil and ns.AggroLoss.On() end

Reports.page = "recordings"      -- kept in memory until a /reload (SPEC-06 §3.1)
function Reports.ShowPage(page)
	if not analyticsOn() then return end
	Reports.page = page
	if Reports.view then Reports.view:SetPage(page) end
end

---------------------------------------------------------------------------------------------------------------------
-- Words
---------------------------------------------------------------------------------------------------------------------
-- "640 KB", "2 MB", "1.5 MB"
function Reports.SizeText(kb)
	if kb >= 1024 then
		local mb = kb / 1024
		if mb == floor(mb) then return L.REPORTS_MB_WHOLE:format(mb) end
		return L.REPORTS_MB:format(mb)
	end
	return L.REPORTS_KB:format(floor(kb + 0.5))
end

function Reports.UsageText(usage)
	local count = usage.count == 1 and L.REPORTS_COUNT_ONE or L.REPORTS_COUNT:format(usage.count)
	return L.REPORTS_USAGE:format(count, Reports.SizeText(usage.bytes / 1024), Reports.SizeText(usage.maxKB))
end

-- Why the list is empty: the data are read-only, recording is off, or it only starts in a group or an instance.
function Reports.EmptyReason()
	if readOnly() then return L.REPORTS_EMPTY_READ_ONLY end
	if not recordingOn() or config():Get("account.settings.recording.enabled") ~= true then return L.REPORTS_EMPTY_OFF end
	if ns.addon and ns.addon.isForever == false then return L.REPORTS_EMPTY_CLIENT end
	local when = config():Get("account.settings.recording.when")
	if when == "group" then return L.REPORTS_EMPTY_GROUP end
	if when == "instance" then return L.REPORTS_EMPTY_INSTANCE end
	return nil
end

local function readOnlyText()
	local why = config() and config().readOnly.account
	if not why then return nil end
	return L[why == "newer" and "REPORTS_READ_ONLY_NEWER" or "REPORTS_READ_ONLY_MIGRATION"]
end

local function dateText(started)
	-- the locale writes the strftime fields as {Y}, {m}...: a % there would be a placeholder (ADR 0009)
	local pattern = L.REPORTS_DATE_FORMAT:gsub("{(%a)}", "%%%1")
	return Compat.DateText(pattern, started) or L.REPORTS_DATE_UNKNOWN
end

Reports.DateText = dateText     -- also the title of the replay window

local function zoneText(zone)
	if type(zone) == "string" and zone ~= "" then return zone end
	return L.REPORTS_ZONE_UNKNOWN
end
Reports.ZoneText = zoneText

local function categoryName(category) return L[(CATEGORY[category] or CATEGORY.unknown).key] end

-- The day and the time of a recording, on two lines of the table: the locale's date format, cut before the hour.
local function dateParts(started)
	local format = L.REPORTS_DATE_FORMAT
	local at = format:find("{H}", 1, true) or (#format + 1)
	local day = format:sub(1, at - 1):gsub("[%s,]+$", "")
	local function text(pattern)
		return Compat.DateText((pattern:gsub("{(%a)}", "%%%1")), started)
	end
	local d, t = text(day), text(format:sub(at))
	if not d then return L.REPORTS_DATE_UNKNOWN, "–" end
	return d, t or "–"
end

-- "Label: value (category)" or "Label: reason"
local function tagged(label, value, category)
	return L.REPORTS_TIP_LINE:format(label, L.TIP_TAGGED:format(value, categoryName(category)))
end

-- The values of a list row: { name = { text, category, reason } }, from the header and its summary (SPEC-02 §4.1).
local function rowValues(h)
	local session = storage().Get(h.id)
	local sum = type(h.sum) == "table" and h.sum or nil
	local interrupted = h.state == "interrupted"
	local out = {}

	local length = type(h.dur) == "number" and ns.Report.Time(h.dur) or nil
	if h.open then
		out.duration = { text = L.REPORTS_RECORDING_NOW, category = "unknown", reason = L.REPORTS_RECORDING }
	elseif not length then
		out.duration = { text = L.REPORT_UNKNOWN, category = "unknown" }
	else
		out.duration = { text = interrupted and L.REPORT_AT_LEAST:format(length) or length, category = "detected" }
	end

	local entry = sum and sum.mob and session and session.mobs[sum.mob]
	if entry and type(entry.name) == "string" and entry.name ~= "" then
		out.mob = { text = entry.name, category = "detected" }
	elseif entry then
		out.mob = { text = L.MON_UNKNOWN_MOB, category = "unknown", reason = L.REPORT_WHY_NAME }
	else
		out.mob = { text = L.MON_UNKNOWN_MOB, category = "unknown",
			reason = (not sum) and L.REPORTS_NO_SUMMARY or L.REPORT_WHY_NO_MOB }
	end

	if out.mob.category == "detected" then
		out.enemy = out.mob
	elseif entry then
		out.enemy = { text = L.REPORTS_HIDDEN, category = "unknown", reason = L.REPORT_WHY_NAME }
	else
		out.enemy = { text = L.REPORT_UNKNOWN, category = "unknown", reason = out.mob.reason }
	end

	local function summed(value, text)
		if type(value) == "number" then return { text = text(value), category = "calculated" } end
		return { text = "–", category = "unknown", reason = (not sum) and L.REPORTS_NO_SUMMARY or L.REPORT_NA }
	end
	out.aggro = summed(sum and sum.aggro, tostring)
	out.valid = summed(sum and sum.valid, function(v)
		return v > 0 and L.ANALYTICS_PCT_WHOLE:format(floor(v + 0.5)) or L.REPORTS_NONE
	end)

	local worst = sum and sum.worst
	if STATE_BADGE[worst or ""] and worst ~= "U" then
		out.worst = { text = L[STATE_WORD[worst]], state = STATE_BADGE[worst], category = "calculated" }
	else
		out.worst = { text = L.STATE_UNKNOWN, state = "unknown", category = "unknown",
			reason = (not sum) and L.REPORTS_NO_SUMMARY or L.REPORTS_NO_WORST }
	end
	return out
end

local function badgesOf(h)
	local list = {}
	if h.open then list[#list + 1] = { key = "REPORTS_BADGE_RECORDING", token = "accent-text" } end
	if h.state == "interrupted" then list[#list + 1] = { key = "REPORTS_BADGE_INTERRUPTED", token = "warn" } end
	if h.trunc then list[#list + 1] = { key = "REPORTS_BADGE_LIMIT", token = "warn" } end
	if h.after then list[#list + 1] = { key = "REPORTS_BADGE_CONTINUES", token = "text-2" } end
	return list
end

function Reports.RowTooltip(h, values)
	local lines = { dateText(h.started) .. " · " .. zoneText(h.zone) }
	local function add(label, v)
		lines[#lines + 1] = tagged(L[label], v.text, v.category)
		if v.reason then lines[#lines + 1] = v.reason end
	end
	add("REPORT_METRIC_DURATION", values.duration)
	add("REPORT_METRIC_MOB", values.mob)
	add("REPORTS_WORST", values.worst)
	add("REPORT_METRIC_AGGRO_LOSSES", values.aggro)
	add("ANALYTICS_COL_READABLE", values.valid)
	for _, b in ipairs(badgesOf(h)) do Widgets.Tooltip.Note(lines, L[b.key .. "_TIP"]) end
	return lines
end

-- The tooltip of a metric of the report: the category and what it means, then why, and the limits of the value.
function Reports.CellTooltip(report, c)
	local info = CATEGORY[c.category] or CATEGORY.unknown
	local note = Widgets.Tooltip.Note
	local lines = { L[ns.Report.METRIC_KEYS[c.key]], L.REPORTS_TIP_CATEGORY:format(L[info.key]) }
	note(lines, L[info.note])
	if c.status ~= "ok" then lines[#lines + 1] = ns.Report.CellText(report, c) end
	local reason = ns.Report.ReasonText(c.reason)
	if reason then lines[#lines + 1] = reason end
	if c.lower then note(lines, L.REPORTS_TIP_LOWER) end
	local basis = ns.Report.BasisText(report, c.basis)
	if basis then note(lines, basis) end
	if c.timeCategory then note(lines, L.REPORTS_TIP_TIME:format(categoryName(c.timeCategory))) end
	if c.truncated then note(lines, L.REPORTS_TIP_TRUNCATED) end
	return lines
end

---------------------------------------------------------------------------------------------------------------------
-- Small widgets
---------------------------------------------------------------------------------------------------------------------
-- A small pill with a word in `token`. :Set(text, token), :SetChosen(chosen): on a chosen row the word takes the row's
-- own ink (the token at 16 % over `secondary-container` leaves less than 4.5:1).
local function pill(parent, font)
	local f = CreateFrame("Frame", nil, parent)
	f:SetHeight(Reports.BADGE_HEIGHT)
	f.fill = Theme.Slice(f, "rr_fill_8", "text-2", "BACKGROUND", 0.16)
	f.fill:SetAllPoints(f)
	f.label = Theme.NewText(f, font or "Badge", "text-2")
	f.label:SetPoint("CENTER", f, "CENTER", 0, 0)
	function f:Set(text, token)
		Theme.Tint(self.fill, token, 0.16)
		Theme.Text(self.label, self.chosen and "on-secondary-container" or token)
		self.label:SetText(text)
		self.token = token
		self:SetWidth(max(24, self.label:GetStringWidth() + 12))
	end
	function f:SetChosen(chosen)
		if self.chosen == chosen then return end
		self.chosen = chosen
		Theme.Text(self.label, chosen and "on-secondary-container" or self.token or "text-2")
	end
	return f
end

Reports.Pill, Reports.CATEGORY = pill, CATEGORY     -- the category markers of the replay window and of Analytics

local function scrollPane(parent)
	local scroll = CreateFrame("ScrollFrame", nil, parent)
	local child = CreateFrame("Frame", nil, scroll)
	child:SetSize(100, 10)
	scroll:SetScrollChild(child)
	scroll:EnableMouseWheel(true)
	scroll.child, scroll.height = child, 0
	scroll:SetScript("OnMouseWheel", function(self, delta)
		local range = max(0, self.height - (self:GetHeight() or 0))
		local step = ns.Settings.WHEEL_STEP
		self:SetVerticalScroll(min(range, max(0, (self:GetVerticalScroll() or 0) - delta * step)))
	end)
	function scroll:SetContent(width, height)
		self.height = height
		self.child:SetSize(width, max(1, height))
		local page = self:GetHeight() or 0
		local range = max(0, height - page)
		if (self:GetVerticalScroll() or 0) > range then self:SetVerticalScroll(range) end
		if self.bar then self.bar:SetRange(range, page) self.bar:SetValue(self:GetVerticalScroll() or 0) end
	end
	return scroll
end

Reports.ScrollPane = scrollPane

---------------------------------------------------------------------------------------------------------------------
-- The report: cards of metric rows
---------------------------------------------------------------------------------------------------------------------
local function dropsOn() return ns.ThreatDrop ~= nil and ns.ThreatDrop.On() end

-- A metric: its name, the category marker at the right, the value under them (wrapping).
local function metricRow(card)
	local row = CreateFrame("Frame", nil, card)
	row:EnableMouse(true)
	row.marker = pill(row, "CellStrong")
	row.marker:SetPoint("TOPRIGHT", row, "TOPRIGHT", 0, 0)
	row.label = Widgets.Text(row, "BodyMedium", "text-1", "LEFT")
	row.label:SetPoint("TOPLEFT", row, "TOPLEFT", 0, -1)
	row.label:SetPoint("RIGHT", row.marker, "LEFT", -8, 0)
	row.value = Widgets.Text(row, "Body", "text-2", "LEFT")
	row.value:SetWordWrap(true)
	row.value:SetPoint("TOPLEFT", row, "TOPLEFT", 0, -(Reports.BADGE_HEIGHT + 3))
	function row:Reflow(width)
		self.value:SetWidth(width)
		self:SetHeight(Reports.BADGE_HEIGHT + 3 + (self.value:GetStringHeight() or 14))
	end
	-- written when it is shown, not for every row of a report that opens: tipOf(report, cell, row)
	Widgets.Tooltip.Attach(row, function(self) return self.tipOf and self.tipOf(self.report, self.cell, self) end, "TOP")
	return row
end

Reports.MetricRow = metricRow

local function paintMetric(row, report, c)
	row.report, row.cell, row.tipOf = report, c, Reports.CellTooltip
	local info = CATEGORY[c.category] or CATEGORY.unknown
	row.label:SetText(L[ns.Report.METRIC_KEYS[c.key]])
	row.marker:Set(L[info.key], info.token)
	row.value:SetText(ns.Report.CellText(report, c))   -- a number or a time: never a name
	Theme.Text(row.value, c.status == "ok" and "text-2" or "text-3")
	row:Show()
end

local function sessionCard(view)
	local card = ns.Settings.StackCard(view.report.child)
	ns.Settings.CardText(card, "H2", "text-1", L.REPORTS_SECTION_FIGHT, 0)
	card.rows = {}
	for i = 1, #ns.Report.SESSION_ROWS do
		card.rows[i] = card:Add(metricRow(card), 10, { stretch = true })
	end
	-- the percentage drops (M12.4, SPEC-04 §8.7): one more row, only with the `rolesignals` switch
	if dropsOn() then card.drops = card:Add(metricRow(card), 10, { stretch = true }) end
	return card
end

---------------------------------------------------------------------------------------------------------------------
-- The members, one table (M18.12): a row each, the metrics in columns, each value with the letter of its category. A
-- metric no member has is not a column: it is named under the table, with the reason.
---------------------------------------------------------------------------------------------------------------------
local MEMBER_COLUMNS = {
	{ head = "EXPORT_COL_WARNING", cells = { "warningCross", "warningTime" } },
	{ head = "EXPORT_COL_DANGER", cells = { "dangerCross", "dangerTime" } },
	{ head = "EXPORT_COL_MAX", cells = { "maxPct" } },
	{ head = "EXPORT_COL_TAKEN", cells = { "aggro" } },
	{ head = "EXPORT_COL_READABLE", cells = { "quality" } },
}
local LETTER = {
	detected = "ANALYTICS_MARK_DETECTED", calculated = "ANALYTICS_MARK_CALCULATED", estimated = "ANALYTICS_MARK_ESTIMATED",
}
Reports.NAME_BESIDE = 560     -- under this width of the table the names go above their values
local LINE = 17

local function memberCell(row)
	local cell = CreateFrame("Frame", nil, row)
	cell:SetHeight(LINE)
	cell:EnableMouse(true)
	cell.value = Widgets.Text(cell, "Cell", "text-1", "LEFT")
	cell.value:SetWordWrap(false)
	cell.value:SetPoint("LEFT", cell, "LEFT", 0, 0)
	cell.marker = { label = Widgets.Text(cell, "Cell", "text-3", "LEFT") }
	cell.marker.label:SetPoint("LEFT", cell.value, "RIGHT", 4, 0)
	Widgets.Tooltip.Attach(cell, function(self) return self.tipOf and self.tipOf(self.report, self.cell, self) end, "TOP")
	return cell
end

local function paintCell(cell, report, c)
	cell.report, cell.cell, cell.tipOf = report, c, Reports.CellTooltip
	local info = CATEGORY[c.category] or CATEGORY.unknown
	cell.value:SetText(c.status == "ok" and ns.Report.CellText(report, c) or "–")
	Theme.Text(cell.value, c.status == "ok" and "text-1" or "text-3")
	cell.marker.label:SetText(LETTER[c.category] and L[LETTER[c.category]] or "")
	Theme.Text(cell.marker.label, info.token)
	cell:Show()
end

local function memberRow(view)
	local row = CreateFrame("Frame", nil, view.members.table)
	row.line = row:CreateTexture(nil, "BORDER")
	Theme.Fill(row.line, "border-subtle")
	row.line:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
	row.line:SetPoint("TOPRIGHT", row, "TOPRIGHT", 0, 0)
	row.line:SetHeight(1)
	row.name = Widgets.Text(row, "CellStrong", "text-1", "LEFT")
	row.sub = Widgets.Text(row, "Cell", "text-3", "LEFT")
	row.note = Widgets.Text(row, "Cell", "text-3", "LEFT")
	row.note:SetWordWrap(true)
	row.rows, row.byKey = {}, {}
	for i, key in ipairs(ns.Report.UNIT_CELLS) do
		row.rows[i] = memberCell(row)
		row.byKey[key] = row.rows[i]
	end
	if dropsOn() then
		row.drops = metricRow(view.members)
		row.drops.name = ""
	end
	return row
end

local function membersCard(view)
	local card = ns.Settings.StackCard(view.report.child)
	ns.Settings.CardText(card, "H2", "text-1", L.REPORT_MEMBERS, 0)
	local t = CreateFrame("Frame", nil, card)
	t.heads = {}
	for i, column in ipairs(MEMBER_COLUMNS) do
		t.heads[i] = Widgets.Text(t, "Cell", "text-2", "LEFT")
		t.heads[i]:SetText(L[column.head])
		t.heads[i]:SetWordWrap(true)
	end
	card.table = card:Add(t, 8, { stretch = true })
	card.gathered = ns.Settings.CardText(card, "Cell", "text-3", "", 8)
	card.legend = ns.Settings.CardText(card, "Cell", "text-3", L.ANALYTICS_LEGEND, 6)
	card.shown, card.hidden = {}, {}

	-- the columns shown, the rows under the headers, their height
	function t:Reflow(width)
		local columns = {}
		for i, column in ipairs(MEMBER_COLUMNS) do
			self.heads[i]:SetShown(not card.hidden[i])
			if not card.hidden[i] then columns[#columns + 1] = { i = i, keys = column.cells } end
		end
		local beside = width >= Reports.NAME_BESIDE
		local nameWidth = beside and floor(width * 0.24) or 0
		local step = (width - nameWidth) / max(1, #columns)
		local headHeight = LINE
		for n, column in ipairs(columns) do
			local head = self.heads[column.i]
			head:ClearAllPoints()
			head:SetPoint("TOPLEFT", self, "TOPLEFT", nameWidth + (n - 1) * step, 0)
			head:SetWidth(step - 6)
			headHeight = max(headHeight, head:GetStringHeight() or LINE)
		end
		local y = headHeight + 4
		for _, row in ipairs(card.shown) do
			local top = 4
			row:ClearAllPoints()
			row:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -y)
			row:SetWidth(width)
			row.name:ClearAllPoints()
			row.name:SetPoint("TOPLEFT", row, "TOPLEFT", 0, -top)
			row.sub:ClearAllPoints()
			if beside then
				row.name:SetWidth(nameWidth - 6)
				row.sub:SetPoint("TOPLEFT", row, "TOPLEFT", 0, -(top + LINE))
				row.sub:SetWidth(nameWidth - 6)
			else
				row.sub:SetPoint("LEFT", row.name, "RIGHT", 8, 0)
				top = top + LINE + 2
			end
			local lines = 1
			for n, column in ipairs(columns) do
				for k, key in ipairs(column.keys) do
					local cell = row.byKey[key]
					if cell:IsShown() then
						lines = max(lines, k)
						cell:ClearAllPoints()
						cell:SetPoint("TOPLEFT", row, "TOPLEFT", nameWidth + (n - 1) * step, -(top + (k - 1) * LINE))
						cell:SetWidth(step - 6)
					end
				end
			end
			local bottom = top + lines * LINE
			if beside and row.sub:IsShown() then bottom = max(bottom, 4 + 2 * LINE) end
			if row.note:IsShown() then
				row.note:ClearAllPoints()
				row.note:SetPoint("TOPLEFT", row, "TOPLEFT", 0, -(bottom + 2))
				row.note:SetWidth(width)
				bottom = bottom + 2 + (row.note:GetStringHeight() or LINE)
			end
			row:SetHeight(bottom + 4)
			y = y + bottom + 4
		end
		self:SetHeight(y)
	end
	return card
end

local function paintMember(row, report, u, hidden)
	local name = u.me and L.UNIT_YOU or ns.Report.UnitName(report, u.index)
	row.unit = u
	Theme.SetNameText(row.name, name)
	local sub = {}
	if u.me then sub[#sub + 1] = ns.Report.UnitName(report, u.index) end
	if ROLE_KEY[u.role or ""] then sub[#sub + 1] = L[ROLE_KEY[u.role]] end
	if u.pet then sub[#sub + 1] = L.REPORTS_PET end
	Theme.SetNameText(row.sub, concat(sub, " · "))
	row.sub:SetShown(#sub > 0)
	local whole = u.status ~= "ok"
	row.note:SetShown(whole)
	if whole then
		local text = L[u.status == "na" and "REPORT_NA" or "REPORT_INSUFFICIENT"]
		local reason = ns.Report.ReasonText(u.reason)
		if reason then text = text .. " · " .. reason end
		row.note:SetText(text)
	end
	for i, key in ipairs(ns.Report.UNIT_CELLS) do
		local c = u.cells[key]
		if c and (not whole or key == "quality") and not hidden[key] then paintCell(row.rows[i], report, c)
		else row.rows[i]:Hide() end
	end
	row:Show()
end

-- The columns no member has a value in, and what to say of them: "Not available: Highest recorded, Aggro taken · why".
local function gather(report)
	local hiddenColumns, hiddenKeys, byReason, order = {}, {}, {}, {}
	for i, column in ipairs(MEMBER_COLUMNS) do
		local none, reason, any = true, nil, false
		for _, key in ipairs(column.cells) do
			for _, u in ipairs(report.units) do
				local c = u.status == "ok" and u.cells[key]
				if c then
					any = true
					if c.status == "ok" then none = false
					else reason = reason or ns.Report.ReasonText(c.reason) or L.REPORT_UNKNOWN end
				end
			end
		end
		if any and none then
			hiddenColumns[i] = true
			local why = reason or L.REPORT_UNKNOWN
			if not byReason[why] then byReason[why] = {} order[#order + 1] = why end
			for _, key in ipairs(column.cells) do
				hiddenKeys[key] = true
				byReason[why][#byReason[why] + 1] = L[ns.Report.METRIC_KEYS[key]]
			end
		end
	end
	local lines = {}
	for _, why in ipairs(order) do
		lines[#lines + 1] = L.REPORT_UNAVAILABLE:format(concat(byReason[why], ", ")) .. " · " .. why
	end
	return hiddenColumns, hiddenKeys, concat(lines, "\n")
end

local function paintMembers(view, report)
	local card = view.members
	local hiddenColumns, hiddenKeys, gathered = gather(report)
	card.hidden = hiddenColumns
	card.gathered:SetText(gathered)
	card.gathered:SetShown(gathered ~= "")
	local shown = card.shown
	for i = #shown, 1, -1 do shown[i] = nil end
	for i = #card.items, 1, -1 do
		if card.items[i].drop then table.remove(card.items, i) end
	end
	for i, u in ipairs(report.units) do
		local row = view.units[i]
		if not row then
			row = table.remove(view.spare) or memberRow(view)
			view.units[i] = row
		end
		paintMember(row, report, u, hiddenKeys)
		shown[i] = row
		if row.drops then
			local c = report.drops and report.drops.units[u.index]
			if c and u.status == "ok" then
				paintMetric(row.drops, report, c)
				row.drops.label:SetText(L[ns.Report.METRIC_KEYS[c.key]] .. " · " .. (u.me and L.UNIT_YOU
					or ns.Report.UnitName(report, u.index)))
				card:Add(row.drops, 10, { stretch = true })
				card.items[#card.items].drop = true
			else
				row.drops:Hide()
			end
		end
	end
	for i = #report.units + 1, #view.units do
		view.units[i]:Hide()
		if view.units[i].drops then view.units[i].drops:Hide() end
	end
end

---------------------------------------------------------------------------------------------------------------------
-- The Aggro lost cards (SPEC-05 §11.11)
---------------------------------------------------------------------------------------------------------------------
local function lossCard(view)
	local card = ns.Settings.StackCard(view.report.child)
	card.title = ns.Settings.CardText(card, "H2", "text-1", "", 0)
	card.headline = ns.Settings.CardText(card, "BodyMedium", "text-1", "", 8)
	card.after = card:Add(metricRow(card), 8, { stretch = true })       -- the first of AggroLoss.ROWS
	card.note = ns.Settings.CardText(card, "Body", "warn", "", 8)
	local buttons = CreateFrame("Frame", nil, card)
	buttons:SetHeight(32)
	if replayBuilt() then
		local open = Widgets.Button(buttons, { text = L.AGGROLOST_OPEN, style = "secondary", onClick = function()
			local loss = card.loss
			if loss and view.selected and ns.Bus then
				ns.Bus.Emit("REPLAY_REQUESTED", view.selected, loss.window[1], loss.t, loss.to)
			end
		end })
		open.icon = open:CreateTexture(nil, "OVERLAY")
		open.icon:SetTexture(ns.Assets.textures.icons.path)
		open.icon:SetTexCoord(ns.Assets.IconCoords("play"))
		open.icon:SetSize(10, 10)
		open.icon:SetPoint("LEFT", open, "LEFT", 12, 0)
		Theme.Tint(open.icon, "text-1")
		open:SetWidth(open:GetWidth() + 16)
		open.label:ClearAllPoints()
		open.label:SetPoint("CENTER", open, "CENTER", 8, 0)
		if open.SetMotionScriptsWhileDisabled then open:SetMotionScriptsWhileDisabled(true) end
		Widgets.Tooltip.Attach(open, function(self) return self.tip end, "TOP")
		card.open = open
	end
	-- the recording before a /reload, which holds who had the enemy
	card.previous = Widgets.Button(buttons, { text = L.AGGROLOST_PREVIOUS, style = "ghost", onClick = function()
		if card.loss and card.loss.after then view:Select(card.loss.after) end
	end })
	function buttons:Reflow(width)
		local x, y = 0, 0
		for _, button in ipairs({ card.open or card.previous, card.open and card.previous }) do
			if button:IsShown() then
				local w = button:GetWidth()
				if x > 0 and x + w > width then x, y = 0, y + 40 end
				button:ClearAllPoints()
				button:SetPoint("TOPLEFT", self, "TOPLEFT", x, -y)
				x = x + w + 8
			end
		end
		self:SetHeight(y + 32)
	end
	card.buttons = card:Add(buttons, 10, { stretch = true })
	card.window = ns.Settings.CardText(card, "Cell", "text-3", "", 10)
	card.rows = { card.after }
	for i = 2, #ns.AggroLoss.ROWS do card.rows[i] = card:Add(metricRow(card), 10, { stretch = true }) end
	card.cause = ns.Settings.CardText(card, "BodyMedium", "text-1", "", 12)
	card.relative = ns.Settings.CardText(card, "Cell", "text-3", "", 4)
	return card
end

local function lossTip(report, r, row) return ns.AggroLoss.Tooltip(report, row.loss, r) end

local function paintLoss(view, card, report, loss, why)
	local replay = card.open ~= nil and replayOn() and timelineOn()
	if card.open then
		card.open:SetShown(replay)
		card.open:SetEnabled(why == nil)
		card.open.tip = L[why or "AGGROLOST_OPEN_TIP"]
	end
	card.previous:SetShown(loss.after ~= nil and storage().Get(loss.after) ~= nil)
	card.buttons:SetShown(replay or card.previous:IsShown())
	card:Show()
	if card.loss == loss and card.report == report then return end    -- the same words: nothing to write again
	card.loss, card.report = loss, report
	local AggroLoss = ns.AggroLoss
	Theme.SetNameText(card.title, AggroLoss.Title(report, loss))
	Theme.SetNameText(card.headline, AggroLoss.Headline(report, loss))
	local note = AggroLoss.OutcomeNote(report, loss)
	card.note:SetText(note or "")   -- (the note and the window take no report: no name in them)
	card.note:SetShown(note ~= nil)
	card.window:SetText(AggroLoss.WindowText(report, loss))
	for i, r in ipairs(AggroLoss.Rows(report, loss)) do
		local row = card.rows[i]
		row.report, row.cell, row.loss, row.tipOf = report, r, loss, lossTip
		local info = CATEGORY[r.category] or CATEGORY.unknown
		Theme.SetNameText(row.label, r.label)
		row.marker:Set(L[info.key], info.token)
		Theme.SetNameText(row.value, r.text)
		Theme.Text(row.value, (r.status == "ok" and not r.dim) and "text-2" or "text-3")
		row:Show()
	end
	local notes = AggroLoss.Notes(report, loss)
	Theme.SetNameText(card.cause, notes[1])
	Theme.SetNameText(card.relative, notes[2] or "")
	card.relative:SetShown(notes[2] ~= nil)
end

-- A card of one text: what has no card, or (with its button) the cards not shown.
local function textCard(view, title)
	local card = ns.Settings.StackCard(view.report.child)
	if title then ns.Settings.CardText(card, "H2", "text-1", title, 0) end
	card.text = ns.Settings.CardText(card, "Body", "text-2", "", title and 8 or 0)
	return card
end

local function moreCard(view)
	local card = textCard(view)
	local holder = CreateFrame("Frame", nil, card)
	holder:SetHeight(32)
	card.button = Widgets.Button(holder, { text = "", style = "ghost", onClick = function() view:OpenLosses() end })
	card.button:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, 0)
	card.holder = card:Add(holder, 0, { stretch = true })
	return card
end

-- Adds the cards of the report's losses to `cards`; hides the ones not shown.
local function paintLosses(view, report, why, cards)
	local model = report and lossOn() and report.aggroLost or nil
	local count = model and model.count          -- none with nothing readable: the report's row says Not available
	local lines = {}
	if count and model.eventsCut then
		lines[#lines + 1] = L.AGGROLOST_EVENTS_CUT:format(ns.Timeline.TimeText(model.eventsCut))
	end
	if count == 0 then lines[#lines + 1] = L.AGGROLOST_NONE end
	if #lines > 0 then
		if not view.lossNote then view.lossNote = textCard(view, L.AGGROLOST_HEADING) end
		view.lossNote.text:SetText(concat(lines, "\n"))
		view.lossNote:Show()
		cards[#cards + 1] = view.lossNote
	elseif view.lossNote then
		view.lossNote:Hide()
	end
	local total = model and #model.list or 0
	local open = view.lossOpen[view.selected or ""] == true
	local shown = total > 0 and min(total, open and ns.AggroLoss.MAX_CARDS or ns.AggroLoss.SHOWN) or 0
	for i = 1, shown do
		local card = view.losses[i]
		if not card then
			card = lossCard(view)
			view.losses[i] = card
		end
		paintLoss(view, card, report, model.list[i], why)
		cards[#cards + 1] = card
	end
	for i = shown + 1, #view.losses do view.losses[i]:Hide() end
	local rest = total - shown
	if rest > 0 then
		if not view.lossMore then view.lossMore = moreCard(view) end
		local card = view.lossMore
		card.holder:SetShown(not open)
		card.text:SetShown(open)
		if open then
			card.text:SetText(L.AGGROLOST_BEYOND:format(rest))
		else
			card.button:SetLabel(rest == 1 and L.AGGROLOST_MORE_ONE or L.AGGROLOST_MORE:format(rest))
		end
		card:Show()
		cards[#cards + 1] = card
	elseif view.lossMore then
		view.lossMore:Hide()
	end
end

-- The cards of a raid are made ahead, a few a frame after the view is built: the first report of a raid then draws
-- without making them, which is the larger part of its cost (M8.6, ARC-07). A report asked sooner makes its own.
local function prepareCards(view)
	local function more()
		if not reportsOn() then return end
		if lossOn() and #view.losses < ns.AggroLoss.SHOWN then       -- the open Aggro lost cards, one a frame, first
			local card = lossCard(view)
			card:Hide()
			view.losses[#view.losses + 1] = card
			ns.Work.Later(more)
			return
		end
		for _ = 1, Reports.SPARE_PER_FRAME do
			if #view.units + #view.spare >= Reports.SPARE_CARDS then return end
			local row = memberRow(view)
			row:Hide()
			view.spare[#view.spare + 1] = row
		end
		ns.Work.Later(more)
	end
	ns.Work.Later(more)
end

---------------------------------------------------------------------------------------------------------------------
-- The view
---------------------------------------------------------------------------------------------------------------------
local function say(view, text, token)
	view.head.status:SetText(text or "")
	Theme.Text(view.head.status, token or "warn")
	view.head.status:SetShown((text or "") ~= "")
end

-- The dialog of UI/DeleteBox.lua over the window, for the recordings `ids`; what went is said on the page.
local function askDelete(view, ids)
	ns.DeleteBox.Open(ns.ReportsWindow.frame, ids, function(count, why)
		if count > 0 then
			view.deleted = count
		elseif why then
			say(view, L[why == "read-only" and "CMD_READ_ONLY" or why == "recording" and "REPORTS_RECORDING"
				or "REPORTS_GONE"])
		end
		view:Refresh()
	end)
end

-- *Delete all...*: the closed recordings there now.
local function deleteAllClicked(view)
	local ids = {}
	for _, h in ipairs(view.headers) do
		if not h.open then ids[#ids + 1] = h.id end
	end
	askDelete(view, ids)
end

local function headCard(view)
	local card = ns.Settings.StackCard(view.report.child)
	card.title = ns.Settings.CardText(card, "H2", "text-1", "", 0)
	card.meta = ns.Settings.CardText(card, "Cell", "text-3", "", 2)
	card.headlines = ns.Settings.CardText(card, "Body", "warn", "", 8)
	card.message = ns.Settings.CardText(card, "BodyMedium", "text-2", "", 8)
	local buttons = CreateFrame("Frame", nil, card)
	buttons:SetHeight(32)
	card.delete = Widgets.Button(buttons, { text = L.REPORTS_DELETE, style = "secondary", width = 220,
		onClick = function() if view.selected then askDelete(view, { view.selected }) end end })
	card.delete:SetPoint("LEFT", buttons, "LEFT", 0, 0)
	-- the replay (SPEC-05 §5.5): off with its reason for a recording that is open or damaged
	if replayBuilt() then
		card.replay = Widgets.Button(buttons, { text = L.REPORTS_REPLAY, style = "primary", onClick = function()
			if view.selected and ns.Bus then ns.Bus.Emit("REPLAY_REQUESTED", view.selected, nil) end
		end })
		card.replay:SetPoint("LEFT", card.delete, "RIGHT", 8, 0)
		if card.replay.SetMotionScriptsWhileDisabled then card.replay:SetMotionScriptsWhileDisabled(true) end
		Widgets.Tooltip.Attach(card.replay, function(self) return self.tip end, "TOP")
	end
	-- the export (SPEC-06 §4): off with its reason for a recording that is open or damaged
	if exportBuilt() then
		card.export = Widgets.Button(buttons, { text = L.EXPORT_BUTTON, style = "secondary", width = 120,
			onClick = function() if view.selected then ns.ExportBox.Open("fight", view.selected) end end })
		if card.export.SetMotionScriptsWhileDisabled then card.export:SetMotionScriptsWhileDisabled(true) end
		Widgets.Tooltip.Attach(card.export, function(self) return self.tip end, "TOP")
		-- the buttons go on a second line in a card too narrow for them
		local order = { card.delete }
		order[#order + 1] = card.replay                    -- nil without the `replay` switch
		order[#order + 1] = card.export
		function buttons:Reflow(width)
			local x, y = 0, 0
			for _, button in ipairs(order) do
				if button:IsShown() then
					local w = button:GetWidth()
					if x > 0 and x + w > width then x, y = 0, y + 40 end
					button:ClearAllPoints()
					button:SetPoint("TOPLEFT", self, "TOPLEFT", x, -y)
					x = x + w + 8
				end
			end
			self:SetHeight(y + 32)
		end
		card.buttons = buttons
	end
	card:Add(buttons, 10, { stretch = true })
	card.status = ns.Settings.CardText(card, "Cell", "warn", "", 8)
	card.status:Hide()
	return card
end

-- The *Timeline* card: the chart of the whole recording with the default series, the holder lane and the events.
local function timelineCard(view)
	local card = ns.Settings.StackCard(view.report.child)
	ns.Settings.CardText(card, "H2", "text-1", L.TIMELINE_TITLE, 0)
	card.message = ns.Settings.CardText(card, "BodyMedium", "text-2", "", 8)
	card.chart = ns.Timeline.Widget(card, { zoom = false, large = true, onSeek = function(t)
		if replayOn() and view.selected and ns.Bus then ns.Bus.Emit("REPLAY_REQUESTED", view.selected, t) end
	end })
	card:Add(card.chart, 8, { stretch = true })
	card.hint = ns.Settings.CardText(card, "Cell", "text-3", L.TIMELINE_CARD_HINT, 6)
	return card
end

local function paintTimeline(view)
	local card = view.timeline
	local model = view.model
	local message = view.modelProblem and L.TIMELINE_FAILED or (not model and L.TIMELINE_BUILDING) or nil
	card.message:SetText(message or "")
	card.message:SetShown(message ~= nil)
	if card.chart.model ~= model then card.chart:SetModel(model) end
	card.chart.losses = lossOn() and view.data or nil
	card.chart:SetShown(model ~= nil)
	card.hint:SetShown(model ~= nil and replayOn())
	card:Show()
end

local function headerOf(view, id)
	for _, h in ipairs(view.headers) do
		if h.id == id then return h end
	end
	return nil
end

-- The report pane for the selected recording: the head card, the fight card and one card per unit.
local function paintReport(view)
	local head = view.head
	local report = view.data
	local h = headerOf(view, view.selected)
	local mob = report and report.rows.mob
	Theme.SetNameText(head.title, mob and ns.Report.CellText(report, mob) or h and rowValues(h).mob.text or L.REPORT_UNKNOWN)
	local started, zone = report and report.started, report and report.zone
	if not report and h then started, zone = h.started, h.zone end
	head.meta:SetText(dateText(started) .. " · " .. zoneText(zone))
	local lines = report and ns.Report.Headlines(report) or {}
	Theme.SetNameText(head.headlines, concat(lines, "\n"))
	head.headlines:SetShown(#lines > 0)
	local message = view.problem and L[BUILD_ERROR[view.problem] or "REPORTS_FAILED"]
		or (not report and L.REPORT_BUILDING) or nil
	head.message:SetText(message or "")
	head.message:SetShown(message ~= nil)
	head.delete:SetEnabled(h ~= nil and not h.open and not readOnly())
	if head.replay then
		local shown = replayOn() and timelineOn()
		head.replay:SetShown(shown)
		local why = (h and h.open and "REPORTS_REPLAY_RECORDING")
			or (view.problem == "damaged" and "REPORTS_REPLAY_DAMAGED") or (not h and "REPORTS_GONE") or nil
		head.replay:SetEnabled(why == nil)
		head.replay.tip = L[why or "REPORTS_REPLAY_TIP"]
	end
	if head.export then
		head.export:SetShown(exportOn())
		local why = (h and h.open and "REPORTS_RECORDING") or (view.problem == "damaged" and "REPORT_DAMAGED")
			or (not h and "REPORTS_GONE") or nil
		head.export:SetEnabled(why == nil)
		head.export.tip = L[why or "EXPORT_BUTTON_TIP"]
	end

	local cards = view.report.cards
	for i = #cards, 1, -1 do cards[i] = nil end
	cards[1] = head
	if report and timelineOn() then
		if not view.timeline then view.timeline = timelineCard(view) end
		paintTimeline(view)
		cards[#cards + 1] = view.timeline
	elseif view.timeline then
		view.timeline:Hide()
	end
	if analyticsOn() and (report or view.problem == "damaged") then
		if not view.analytics then view.analytics = ns.Analytics.Card(view) end
		ns.Analytics.PaintCard(view.analytics, { id = view.selected, metrics = view.metrics,
			problem = view.problem == "damaged" and "damaged" or view.metricsProblem })
		cards[#cards + 1] = view.analytics
	elseif view.analytics then
		view.analytics:Hide()
	end
	view.fight:SetShown(report ~= nil)
	if report then
		cards[#cards + 1] = view.fight
		for i, row in ipairs(view.fight.rows) do
			local c = report.rows[ns.Report.SESSION_ROWS[i]]
			if c then paintMetric(row, report, c) else row:Hide() end
		end
		if view.fight.drops then
			if report.drops then paintMetric(view.fight.drops, report, report.drops) else view.fight.drops:Hide() end
		end
	end
	local lossWhy = (h and h.open and "REPORTS_REPLAY_RECORDING") or (not h and "REPORTS_GONE") or nil
	paintLosses(view, report, lossWhy, cards)
	if report and #report.units > 0 then
		paintMembers(view, report)
		view.members:Show()
		cards[#cards + 1] = view.members
	else
		view.members:Hide()
	end
end

local function layoutReport(view, width, height)
	view.report:SetSize(width, height)
	local cardWidth = width
	local y = 0
	for _, card in ipairs(view.report.cards) do
		card:Layout(cardWidth)
		card:ClearAllPoints()
		card:SetPoint("TOPLEFT", view.report.child, "TOPLEFT", 0, -y)
		y = y + card:GetHeight() + ns.Settings.CARD_GAP
	end
	view.report:SetContent(cardWidth, y - ns.Settings.CARD_GAP)
end

function Reports.Build(parent)
	local view = CreateFrame("Frame", nil, parent)
	view:SetAllPoints(parent)
	view.rows, view.units, view.spare, view.headers = {}, {}, {}, {}
	view.losses, view.lossOpen = {}, {}      -- the Aggro lost cards; the recordings whose cards were opened, in memory
	view.buildToken = 0

	view.usage = Widgets.Text(view, "BodyMedium", "text-1", "LEFT")
	view.usage:SetPoint("TOPLEFT", view, "TOPLEFT", 0, -2)
	view.usageHit = CreateFrame("Frame", nil, view)
	view.usageHit:EnableMouse(true)
	view.usageHit:SetPoint("TOPLEFT", view, "TOPLEFT", 0, 0)
	view.usageMarker = pill(view.usageHit, "CellStrong")
	view.usageMarker:SetPoint("LEFT", view.usage, "RIGHT", 8, 0)
	view.usageMarker:Set(L.CAT_ESTIMATED, "warn")
	Widgets.Tooltip.Attach(view.usageHit, { L.REPORTS_USAGE_TITLE, L.REPORTS_TIP_CATEGORY:format(L.CAT_ESTIMATED),
		L.REPORTS_USAGE_NOTE, tokens = { [3] = "text-2" } }, "BOTTOM")

	view.notice = Widgets.Text(view, "Cell", "warn", "LEFT")
	view.notice:SetWordWrap(true)
	view.gone = Widgets.Text(view, "Cell", "text-2", "LEFT")   -- how many the last deletion took
	view.gone:SetWordWrap(true)
	-- hidden with nothing to delete; disabled, with the reason, on read-only data
	view.deleteAll = Widgets.Button(view, { text = L.DELETE_ALL, style = "danger",
		onClick = function() deleteAllClicked(view) end })
	view.deleteAll:SetPoint("TOPRIGHT", view, "TOPRIGHT", 0, 0)
	if view.deleteAll.SetMotionScriptsWhileDisabled then view.deleteAll:SetMotionScriptsWhileDisabled(true) end
	Widgets.Tooltip.Attach(view.deleteAll, function(self) return self.tip end, "BOTTOM")

	view.empty = Widgets.Text(view, "H2", "text-1", "CENTER")
	view.empty:SetText(L.REPORTS_EMPTY)
	view.emptyReason = Widgets.Text(view, "Body", "text-2", "CENTER")
	view.emptyReason:SetWordWrap(true)

	view.list = ns.ReportsTable.Build(view, {
		values = rowValues, badges = badgesOf, tooltip = Reports.RowTooltip, pill = function(row) return pill(row, "CellStrong") end, zone = zoneText,
		dateParts = dateParts, readOnly = readOnly,
		open = function(id) view:Select(id) end,
		replay = function(id) if ns.Bus then ns.Bus.Emit("REPLAY_REQUESTED", id, nil) end end,
		export = function(id) ns.ExportBox.Open("fight", id) end,
		delete = function(id) askDelete(view, { id }) end,
		canReplay = function() return replayBuilt() and replayOn() and timelineOn() end,
		canExport = function() return exportBuilt() and exportOn() end,
	})
	view.rows = view.list.rows
	view.back = Widgets.Button(view, { text = L.REPORTS_BACK, style = "secondary", onClick = function() view:Select(nil) end })
	view.report = scrollPane(view)
	view.report.bar = Widgets.ScrollBar(view, function(value) view.report:SetVerticalScroll(value) end)
	view.report:SetScript("OnMouseWheel", function(self, delta)
		self.bar:SetValue(self.bar:GetValue() - delta * ns.Settings.WHEEL_STEP)
	end)
	view.report.cards = {}
	view.head = headCard(view)
	view.fight = sessionCard(view)
	view.members = membersCard(view)
	view.members:Hide()

	if analyticsBuilt() then
		view.segmented = Widgets.Segmented(view, {
			{ id = "recordings", text = L.ANALYTICS_PAGE_RECORDINGS }, { id = "analytics", text = L.ANALYTICS_PAGE },
		}, function(id)
			Reports.page = id
			if view.ready then
				view.deleted = nil
				view:Refresh()
			end
		end)
		view.segmented:SetPoint("TOPLEFT", view, "TOPLEFT", 0, 0)
	end

	-- The selector of the two pages is there while the player wants Analytics.
	local function selector() return view.segmented ~= nil and analyticsOn() end

	function view:Page()
		return selector() and Reports.page == "analytics" and "analytics" or "recordings"
	end

	function view:SetPage(page)
		if not selector() then return end
		if self.segmented:Active() == page then self:Refresh() else self.segmented:Select(page) end
	end

	function view:UsageWidth()
		return (self.usage:GetStringWidth() or 0) + 8 + (self.usageMarker:GetWidth() or 0)
	end

	-- What *Delete all...* takes of the top row, with the room before it.
	function view:ButtonWidth()
		return self.deleteAll:IsShown() and self.deleteAll:GetWidth() + 12 or 0
	end

	-- True when the use of the store does not fit beside the selector of a view `w` wide.
	function view:UsageBelow(w)
		if not selector() then return false end
		return self.segmented:GetWidth() + 12 + self:UsageWidth() + self:ButtonWidth() > w
	end

	-- What a change of the recording settings shows here (M24.2): the use of the store beside the list, or why the list
	-- is empty. The list and the open report do not read them, so they are not drawn again: a recording that the new
	-- limits put out arrives as SESSIONS_CHANGED, which draws everything.
	function view:RefreshSettings()
		if self.holding or self.later then return end
		local usage = storage().Usage()
		if usage.count == 0 then return self:Refresh() end
		if self:Page() == "analytics" then return end      -- its line counts the recordings and the enemies
		self.usage:SetText(Reports.UsageText(usage))
		local w = self.width
		if not w or w <= 0 then w = self:GetWidth() end
		if w and w > 0 and self:UsageBelow(w) ~= (self.usageBelow == true) then self:Layout() end
	end

	-- Places the parts for `width` x `height` (kept from the last call when not given).
	function view:Layout(width, height)
		self.width, self.height_ = width or self.width, height or self.height_
		local w = self.width
		if not w or w <= 0 then w = self:GetWidth() end
		if not w or w <= 0 then w = Reports.CARD_WIDTH end
		local total = self.height_
		if not total or total <= 0 then total = self:GetHeight() end
		if not total or total <= 0 then total = 400 end
		local y = Reports.HEADER_HEIGHT + 6
		if selector() then
			-- the selector, with the use of the store beside it, or under it in a narrow window; *Delete all...* at the right
			local left = self.segmented:GetWidth() + 12
			local x, top = left, 6
			y = max(32, Reports.HEADER_HEIGHT) + 6
			self.usageBelow = self:UsageBelow(w)
			if self.usageBelow then
				x, top = 0, 36
				y = top + Reports.HEADER_HEIGHT + 6
			end
			self.usage:ClearAllPoints()
			self.usage:SetPoint("TOPLEFT", self, "TOPLEFT", x, -(top + 2))
			self.usageHit:ClearAllPoints()
			self.usageHit:SetPoint("TOPLEFT", self, "TOPLEFT", x, -top)
			self.usageHit:SetSize(max(1, w - x - (self.usageBelow and 0 or self:ButtonWidth())), Reports.HEADER_HEIGHT)
		else
			local top = self.usage:IsShown() and self:UsageWidth() + self:ButtonWidth() > w and 36 or 0
			self.usage:ClearAllPoints()
			self.usage:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -(top + 2))
			self.usageHit:ClearAllPoints()
			self.usageHit:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -top)
			self.usageHit:SetSize(w - (top == 0 and self:ButtonWidth() or 0), Reports.HEADER_HEIGHT)
			if self.deleteAll:IsShown() then y = top > 0 and top + Reports.HEADER_HEIGHT + 6 or 38 end
		end
		for _, line in ipairs({ self.notice, self.gone }) do
			if line:IsShown() then
				line:ClearAllPoints()
				line:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -y)
				line:SetWidth(w)
				y = y + (line:GetStringHeight() or 14) + 6
			end
		end
		self.empty:ClearAllPoints()
		self.empty:SetPoint("TOP", self, "TOP", 0, -(y + 40))
		self.empty:SetWidth(w)
		self.emptyReason:ClearAllPoints()
		self.emptyReason:SetPoint("TOP", self.empty, "BOTTOM", 0, -8)
		self.emptyReason:SetWidth(w)

		if self.analyticsPage and self:Page() == "analytics" then
			self.analyticsPage:ClearAllPoints()
			self.analyticsPage:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -y)
			self.analyticsPage:Layout(w, max(40, total - y))
		end

		self.list:ClearAllPoints()
		self.list:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -y)
		self.list:SetSize(w, max(80, total - y))
		if self.list:IsShown() then self.list:Layout(w, max(80, total - y)) end
		if self.selected and not self.later then
			self.back:ClearAllPoints()
			self.back:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -y)
			local top = y + self.back:GetHeight() + 8
			local bodyHeight = max(40, total - top)
			self.report:ClearAllPoints()
			self.report:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -top)
			self.report.bar:ClearAllPoints()
			self.report.bar:SetPoint("TOPRIGHT", self, "TOPRIGHT", 0, -top)
			self.report.bar:SetHeight(bodyHeight)
			layoutReport(self, w - ns.ReportsTable.BAR, bodyHeight)
		end
	end

	function view:Refresh()
		if self.holding or self.later then return end   -- a selection draws once, at its end; an outdated view, next frame
		-- the player's choice changed (M23.4b): the selected recording is built again, with the parts there are now
		if self.stale and reportsOn() then
			self.stale = nil
			if self.selected then
				self.holding = true
				local ok, err = pcall(self.Rebuild, self)
				self.holding = false
				if not ok then error(err, 0) end
			end
		end
		if self.segmented then self.segmented:SetShown(analyticsOn()) end
		local Storage = storage()
		self.headers = Storage.List()
		local usage = Storage.Usage()
		local count = #self.headers
		local analytics = self:Page() == "analytics"
		self.usage:SetText(Reports.UsageText(usage))
		local notes = {}
		local ro = readOnlyText()
		if ro then notes[#notes + 1] = ro end
		if usage.damaged > 0 then notes[#notes + 1] = L.REPORTS_DAMAGED_COUNT:format(usage.damaged) end
		self.notice:SetText(concat(notes, "\n"))
		self.notice:SetShown(#notes > 0)
		local gone = self.deleted
		self.gone:SetText(gone == 1 and L.DELETED_ONE or gone and L.DELETED_MANY:format(gone) or "")
		self.gone:SetShown(gone ~= nil and not analytics)
		-- *Delete all...*: the recordings page, with something closed to delete
		local closed = false
		for _, h in ipairs(self.headers) do
			if not h.open then closed = true break end
		end
		self.deleteAll:SetShown(closed and not analytics)
		self.deleteAll:SetEnabled(not readOnly())
		self.deleteAll.tip = readOnly() and { L.DELETE_ALL, ro } or nil
		-- a recording that went away closes its report; a damaged one keeps the message
		if self.selected and not headerOf(self, self.selected) and self.problem ~= "damaged"
			and self.building ~= self.selected then
			self.selected, self.data, self.problem = nil, nil, nil
			self.model, self.modelProblem = nil, nil
			self.metrics, self.metricsProblem = nil, nil
		end
		self.list:Set(self.headers)
		local empty = count == 0 and (analytics or not self.selected)
		local why = empty and Reports.EmptyReason() or nil
		self.empty:SetShown(empty)
		self.emptyReason:SetShown(empty)
		self.emptyReason:SetText(empty and (why or L.REPORTS_EMPTY_NEXT) or "")
		self.usage:SetShown(not empty)
		self.usageHit:SetShown(not empty)
		local reading = self.selected ~= nil and not analytics
		self.list:SetShown(not empty and not analytics and not reading)
		self.back:SetShown(reading)
		self.report:SetShown(reading)
		self.report.bar:SetShown(reading and self.report.bar.range > 0)
		if self.selected and not analytics then paintReport(self) end
		if analytics and not empty then
			if not self.analyticsPage then self.analyticsPage = ns.Analytics.Build(self) end
			self.analyticsPage:Show()
			local enemies = ns.Compare.Overview()
			local known = 0
			for _, row in ipairs(enemies) do
				if not row.unknown then known = known + 1 end
			end
			local recordings = count == 1 and L.REPORTS_COUNT_ONE or L.REPORTS_COUNT:format(count)
			local groups = known == 1 and L.ANALYTICS_ENEMIES_ONE or L.ANALYTICS_ENEMIES_COUNT:format(known)
			if known == 0 and #enemies > 0 then       -- *By place*: the places, not "0 enemies"
				local places = #ns.Compare.Places()
				groups = places == 1 and L.ANALYTICS_PLACES_ONE or L.ANALYTICS_PLACES_COUNT:format(places)
			end
			self.usage:SetText(L.ANALYTICS_HEADER:format(recordings, groups))
			self.usageMarker:Hide()
			self.usageHit:Hide()   -- its tooltip is about the size, which this line no longer says
		else
			self.usageMarker:Show()
			if self.analyticsPage then self.analyticsPage:Hide() end
		end
		-- a recording that ended while its report was open can be built now; asked once: a build that answers *recording*
		-- again at once draws from here, inside Rebuild
		if self.selected and self.problem == "recording" and not self.retrying then
			local h = headerOf(self, self.selected)
			if h and not h.open then
				self.retrying = true
				self:Rebuild()
				self.retrying = nil
				return
			end
		end
		self:Layout()
		if analytics and not empty then self.analyticsPage:Refresh() end
	end

	function view:Rebuild()
		local id = self.selected
		self.buildToken = self.buildToken + 1
		local mine = self.buildToken
		self.data, self.problem, self.building = nil, nil, id
		self.model, self.modelProblem = nil, nil
		self.metrics, self.metricsProblem = nil, nil
		if not self.holding then
			paintReport(self)
			self:Layout()
		end
		ns.Report.Build(id, function(report, why)
			if mine ~= self.buildToken or self.selected ~= id then return end
			self.building = nil
			self.data, self.problem = report, why
			if why == "unknown" then self.selected, self.problem = nil, nil end   -- deleted while building
			if report and timelineOn() then self:BuildTimeline(id, mine)           -- after the report
			elseif report and analyticsOn() then self:BuildAnalytics(id, mine) end
			if self:IsVisible() then self:Refresh() end
		end)
	end

	-- The model of the timeline, built in slices by Data/Timeline.lua; a later selection wins.
	function view:BuildTimeline(id, mine)
		local waiting = false
		ns.Timeline.Build(id, function(model, why)
			if mine ~= self.buildToken or self.selected ~= id then return end
			self.model, self.modelProblem = model, why
			if analyticsOn() then self:BuildAnalytics(id, mine) end                -- after the timeline
			if waiting and self:IsVisible() then self:Refresh() end
		end)
		waiting = true
	end

	-- The metrics of the report's Analytics card, built in slices by Data/Metrics.lua; a later selection wins.
	function view:BuildAnalytics(id, mine)
		local waiting = false
		ns.Metrics.Build(id, function(metrics, why)
			if mine ~= self.buildToken or self.selected ~= id then return end
			self.metrics, self.metricsProblem = metrics, why
			if waiting and self:IsVisible() then self:Refresh() end
		end)
		waiting = true
	end

	-- Opens the closed Aggro lost cards of the report: the missing ones are made a few a frame, then all are drawn.
	function view:OpenLosses()
		local id, report = self.selected, self.data
		local model = report and report.aggroLost
		if not id or not model then return end
		local wanted = min(#model.list, ns.AggroLoss.MAX_CARDS)
		local function make()
			if self.selected ~= id or not lossOn() then return end
			for _ = 1, Reports.LOSS_PER_FRAME do
				if #self.losses >= wanted then break end
				local card = lossCard(self)
				card:Hide()
				self.losses[#self.losses + 1] = card
			end
			if #self.losses < wanted then
				ns.Work.Later(make)
				return
			end
			self.lossOpen[id] = true
			self:Refresh()
		end
		make()
	end

	-- Opens the report of `id` under the list (nil closes it).
	function view:Select(id)
		say(self, "")
		if id ~= self.selected then self.deleted = nil end
		if id ~= nil and id == self.selected and (self.data or self.building == id) then
			self:Refresh()
			return
		end
		self.selected, self.data, self.problem, self.building = id, nil, nil, nil
		self.model, self.modelProblem = nil, nil
		self.metrics, self.metricsProblem = nil, nil
		self.buildToken = self.buildToken + 1
		self.report:SetVerticalScroll(0)
		if id and not storage().Get(id) then self.selected = nil end   -- an id that is not in the list opens nothing
		if self.selected then
			-- Drawn once, with whatever of it is built in this frame (a short recording: all of it, M8.6): each drawing
			-- of a report with its cards is a large part of what one frame may cost.
			self.holding = true
			local ok, err = pcall(self.Rebuild, self)
			self.holding = false
			if not ok then error(err, 0) end
		end
		self:Refresh()
	end

	view:SetScript("OnHide", function(self) self.deleted = nil end)

	local Bus = ns.Bus
	if Bus then
		-- a fight's start and end say SESSIONS_CHANGED and then their own event: the rows are drawn once, on the next frame
		local asked = nil      -- when; after a second it is asked again, a job that never ran must not stop the view
		local function draw()
			asked = nil
			if view:IsVisible() then view:Refresh() end
		end
		local function changed()
			if not view:IsVisible() or (asked and Compat.Now() - asked < 1) then return end
			asked = Compat.Now()
			if not ns.Work.Later(draw) then draw() end
		end
		Bus.On("SESSIONS_CHANGED", changed)
		Bus.On("SESSION_STARTED", changed)
		Bus.On("SESSION_ENDED", changed)
		-- Only the recording settings show here (the use of the store, why the list is empty). *Reset settings* changes
		-- several of them at once: that part is drawn once, at the last change of the batch (M8.6).
		local stale = false
		Bus.On("CONFIG_CHANGED", function(path)
			if type(path) == "string" and path:find("^account%.settings%.recording%.") then stale = true end
			if stale and not (ns.Config and ns.Config.more) then
				stale = false
				if view:IsVisible() then view:RefreshSettings() end
			end
		end)
		-- the summaries are computed at the end of a fight, after the listeners of this one
		Bus.On("COMBAT_ENDED", changed)
		Bus.On("REPORT_REQUESTED", function(id)
			if not reportsOn() then return end
			view:SetPage("recordings")
			view:Select(id)
		end)
	end
	-- What was built with other choices goes, also a build still running; a view on show draws itself again on the next
	-- frame, never inside the change (SPEC-03 §8.8), and a hidden one when it next shows. The recording open stays open.
	-- Until that frame the view is not drawn, whoever asks. A view nobody looks at schedules nothing: the frame's queue
	-- is shared.
	function view:Outdate()
		self.stale = true
		self.buildToken = self.buildToken + 1
		self.data, self.problem, self.building = nil, nil, nil
		self.model, self.modelProblem = nil, nil
		self.metrics, self.metricsProblem = nil, nil
		if self.later or not self:IsVisible() then return end
		self.report:Hide()      -- with its charts, which would draw themselves again when the window shows
		self.later = ns.Work.Later(function()
			self.later = nil
			if self.stale and self:IsVisible() and reportsOn() then self:Refresh() end
		end)
	end
	if ns.ReportGates then
		ns.ReportGates.Watch(function() view:Outdate() end)
	end
	Reports.view = view
	view.ready = true
	if view.segmented then view.segmented:Select(Reports.page) end
	prepareCards(view)
	return view
end

if ns.addon then ns.addon.Reports = Reports end
