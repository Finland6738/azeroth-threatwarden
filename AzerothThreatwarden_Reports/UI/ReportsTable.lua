-- The table of the recordings in the Reports window (M18.12, SPEC-05 §3.6; ADR 0003): one row for each recording, from
-- its header and summary only (nothing is decoded), headers that sort, four action icons at the right edge and a scroll
-- bar with "1-9 of 22". The actions are anchored to the right edge of the row, so they are inside it at any width; the
-- other columns share what is left and are cut, never pushed. Only the rows on screen have frames: the scroll bar counts
-- rows, so a store of a hundred recordings costs what one of nine does. Lua 5.1; no game API is named (ARC-02).
--
--   ReportsTable.Build(parent, owner) -> frame   owner: values(header), badges(header), tooltip(header, values),
--                                                dateParts(started) -> day, time, open(id), replay(id), export(id),
--                                                delete(id), canReplay(), canExport(), readOnly()
--   frame:Set(headers)  frame:Layout(width, height)  frame.rows  frame.sort = { key, desc }
local ns = select(2, ...).ns
if not ns then return end   -- refused by the core (Module.lua)

local Table = {}
ns.ReportsTable, ns.modules.ReportsTable = Table, Table

local L, Widgets, Theme, Assets = ns.L, ns.Widgets, ns.Theme, ns.Assets
local ipairs, pairs, type, max, min, floor, ceil, sort = ipairs, pairs, type, math.max, math.min, math.floor, math.ceil, table.sort

Table.ROW_HEIGHT, Table.ROW_GAP, Table.HEAD_HEIGHT, Table.FOOT_HEIGHT = 44, 2, 32, 18
Table.ACTION, Table.ACTION_GAP, Table.TRASH_GAP = 32, 2, 8
Table.NARROW, Table.NO_READABLE = 640, 460     -- widths of the table under which columns join or go
Table.FIRST_MIN = 96                           -- what the first column keeps before a header is cut
Table.BAR = 14                                 -- what the scroll bar takes at the right
local PAD, GAP = 6, 8

-- The state of the order, kept until a /reload.
Table.sortBy, Table.sortDesc = "when", true

local RANK = { S = 1, W = 2, D = 3 }
local VALUE = {
	when = function(h) return h.started end,
	length = function(h) return not h.open and h.dur or nil end,
	worst = function(h) return type(h.sum) == "table" and RANK[h.sum.worst or ""] or nil end,
	aggro = function(h) return type(h.sum) == "table" and h.sum.aggro or nil end,
	valid = function(h) return type(h.sum) == "table" and h.sum.valid or nil end,
}

-- In place: an unknown value comes last in both directions; ties keep the newest first.
function Table.Sort(headers, key, desc)
	local value = VALUE[key] or VALUE.when
	sort(headers, function(a, b)
		local x, y = value(a), value(b)
		if x ~= y then
			if x == nil then return false end
			if y == nil then return true end
			if desc then return x > y end
			return x < y
		end
		if a.started ~= b.started then return (a.started or 0) > (b.started or 0) end
		return a.position > b.position
	end)
end

local COLUMNS = {
	{ key = "when", head = "REPORTS_COL_WHEN", sorts = true },
	{ key = "place", head = "REPORTS_COL_PLACE" },
	{ key = "enemy", head = "REPORTS_COL_ENEMY" },
	{ key = "length", head = "ANALYTICS_COL_LENGTH", sorts = true },
	{ key = "worst", head = "REPORTS_COL_WORST", sorts = true },
	{ key = "aggro", head = "AGGROLOST_HEADING", sorts = true },
	{ key = "valid", head = "ANALYTICS_COL_READABLE", sorts = true },
}

local ACTIONS = {
	{ key = "open", icon = "book", word = "REPORT_OPEN" },
	{ key = "replay", icon = "play", word = "REPORTS_REPLAY" },
	{ key = "export", icon = "upload", word = "EXPORT_BUTTON" },
	{ key = "delete", icon = "trash", word = "REPORTS_DELETE" },
}

local function cellText(parent, token, font, justify)
	local t = Widgets.Text(parent, font or "Cell", token, justify or "LEFT")
	t:SetWordWrap(false)
	return t
end

local function action(row, spec, owner)
	local b = Widgets.Button(row, { style = "ghost", width = Table.ACTION, height = Table.ACTION,
		onClick = function() owner[spec.key](row.id) end })
	b.icon = b:CreateTexture(nil, "OVERLAY")
	b.icon:SetTexture(Assets.textures.icons.path)
	b.icon:SetTexCoord(Assets.IconCoords(spec.icon))
	b.icon:SetSize(16, 16)
	b.icon:SetPoint("CENTER", b, "CENTER", 0, 0)
	Theme.Tint(b.icon, "text-1")
	if b.SetMotionScriptsWhileDisabled then b:SetMotionScriptsWhileDisabled(true) end
	Widgets.Tooltip.Attach(b, function(self) return self.tip end, "TOP")
	return b
end

local function makeRow(t, owner)
	local row = CreateFrame("Button", nil, t.body)
	row:SetHeight(Table.ROW_HEIGHT)
	row.line = row:CreateTexture(nil, "BORDER")
	Theme.Fill(row.line, "border-subtle")
	row.line:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 0)
	row.line:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 0, 0)
	row.line:SetHeight(1)
	Widgets.RowHover(row)
	row.when, row.date = cellText(row, "text-1"), cellText(row, "text-2")
	row.place, row.enemy = cellText(row, "text-1"), cellText(row, "text-2")
	row.length = cellText(row, "text-1", "CellMono")
	row.aggro = cellText(row, "text-1", "CellMono")
	row.valid = cellText(row, "text-1", "CellMono")
	row.badge = Widgets.StateBadge(row, { font = "CellStrong", large = true })
	-- *Unknown* is outlined and quiet, never as strong as a state that was read
	row.ring = Theme.Slice(row.badge, "rr_ring_8", "outline", "BORDER")
	row.ring:SetAllPoints(row.badge)
	row.pills, row.actions = {}, {}
	for _, spec in ipairs(ACTIONS) do row.actions[spec.key] = action(row, spec, owner) end
	local last
	for i = #ACTIONS, 1, -1 do
		local b = row.actions[ACTIONS[i].key]
		if not last then
			b:SetPoint("RIGHT", row, "RIGHT", 0, 0)
		else
			b:SetPoint("RIGHT", last, "LEFT", -(ACTIONS[i + 1].key == "delete" and Table.TRASH_GAP or Table.ACTION_GAP), 0)
		end
		last = b
	end
	row:SetScript("OnClick", function(self) owner.open(self.id) end)
	Widgets.Tooltip.Attach(row, function(self) return self.tip end, "TOP")
	return row
end

local function actionsWidth()
	return #ACTIONS * Table.ACTION + (#ACTIONS - 2) * Table.ACTION_GAP + Table.TRASH_GAP
end
Table.ActionsWidth = actionsWidth

local function usable(b, why, word)
	b:SetEnabled(why == nil)
	b.tip = why and { L[word], L[why] } or L[word]
end

function Table.Build(parent, owner)
	local t = CreateFrame("Frame", nil, parent)
	t.rows, t.headers = {}, {}
	t.head = CreateFrame("Frame", nil, t)
	t.head:SetHeight(Table.HEAD_HEIGHT)
	t.head.fill = t.head:CreateTexture(nil, "BACKGROUND")
	Theme.Fill(t.head.fill, "surface-1")
	t.head.fill:SetAllPoints(t.head)
	t.cols = {}
	for _, spec in ipairs(COLUMNS) do
		local c = CreateFrame(spec.sorts and "Button" or "Frame", nil, t.head)
		c:SetHeight(Table.HEAD_HEIGHT)
		c.key = spec.key
		c.label = Widgets.Text(c, "Cell", "text-2", "LEFT")
		c.label:SetText(L[spec.head])
		c.label:SetWordWrap(false)
		c.label:SetPoint("LEFT", c, "LEFT", 0, 0)
		if spec.sorts then
			c.arrow = c:CreateTexture(nil, "ARTWORK")
			c.arrow:SetTexture(Assets.textures.icons.path)
			c.arrow:SetSize(10, 10)
			Theme.Tint(c.arrow, "accent-text")
			c.arrow:SetPoint("LEFT", c.label, "RIGHT", 2, 0)
			c:SetScript("OnClick", function()
				if Table.sortBy == spec.key then Table.sortDesc = not Table.sortDesc
				else Table.sortBy, Table.sortDesc = spec.key, true end
				t:Set(t.headers)
			end)
			Widgets.Tooltip.Attach(c, function() return { L[spec.head], L.REPORTS_SORT_HINT } end, "TOP")
			Widgets.RowHover(c)
		end
		t.cols[spec.key] = c
	end
	t.actionsHead = Widgets.Text(t.head, "Cell", "text-2", "RIGHT")
	t.actionsHead:SetText(L.REPORTS_COL_ACTIONS)
	t.actionsHead:SetPoint("RIGHT", t.head, "RIGHT", -Table.BAR, 0)

	t.body = CreateFrame("Frame", nil, t)
	t.body:EnableMouseWheel(true)
	t.bar = Widgets.ScrollBar(t, function() t:Fill() end)     -- its value: the rows above the first one on screen
	t.bar.step = 1
	t.body:SetScript("OnMouseWheel", function(_, delta) t.bar:SetValue(t.bar:GetValue() - delta) end)
	t.count = Widgets.Text(t, "Cell", "text-2", "LEFT")

	-- "1-9 of 22": the rows on screen
	function t:Count()
		local n, first = #self.headers, self.bar:GetValue() + 1
		self.count:SetText(n > 0 and L.REPORTS_SHOWN:format(first, min(n, first + (self.visible or 1) - 1), n) or "")
	end

	-- Takes `headers`, in the order chosen; the rows are written by Layout.
	function t:Set(headers)
		self.headers, self.values = headers, {}
		Table.Sort(headers, Table.sortBy, Table.sortDesc)
		for key, c in pairs(self.cols) do
			if c.arrow then
				c.arrow:SetTexCoord(Assets.IconCoords(Table.sortDesc and "arrow_down" or "arrow_up"))
				c.arrow:SetShown(key == Table.sortBy)
			end
		end
		for i, h in ipairs(headers) do self.values[i] = owner.values(h) end
		if self.width then self:Layout() end     -- the widths follow the values
	end

	-- Writes the recordings on screen into the rows, from the first one the scroll bar says.
	function t:Fill()
		if not self.widths then return end
		local first, step = self.bar:GetValue(), Table.ROW_HEIGHT + Table.ROW_GAP
		for i = 1, self.visible do
			local h = self.headers[first + i]
			local row = self.rows[i]
			if h then
				if not row then row = makeRow(self, owner) self.rows[i] = row end
				self:Paint(row, h, self.values[first + i])
				row:ClearAllPoints()
				row:SetPoint("TOPLEFT", self.body, "TOPLEFT", 0, -(i - 1) * step)
				row:SetWidth(self.rowWidth)
				self:PlaceRow(row, self.at, self.widths)
				row:Show()
			elseif row then
				row:Hide()
			end
		end
		for i = self.visible + 1, #self.rows do self.rows[i]:Hide() end
		self:Count()
	end

	function t:Paint(row, h, values)
		row.id, row.header, row.values = h.id, h, values
		row.tip = owner.tooltip(h, values)
		row.day, row.clock = owner.dateParts(h.started)
		row.zone = owner.zone(h.zone)
		row.badge:SetState(values.worst.state)
		row.badge:SetMuted(values.worst.state == "unknown")
		row.ring:SetShown(values.worst.state == "unknown")
		row.length:SetText(values.duration.text)
		row.aggro:SetText(values.aggro.text)
		row.valid:SetText(values.valid.text)
		Theme.Text(row.aggro, values.aggro.category == "unknown" and "text-3" or "text-1")
		Theme.Text(row.valid, values.valid.category == "unknown" and "text-3" or "text-1")
		row.badgeList = owner.badges(h)
		usable(row.actions.open, h.open and "REPORTS_RECORDING" or nil, "REPORT_OPEN")
		local replay, export = row.actions.replay, row.actions.export
		replay:SetShown(owner.canReplay())
		export:SetShown(owner.canExport())
		usable(replay, h.open and "REPORTS_REPLAY_RECORDING" or nil, "REPORTS_REPLAY")
		usable(export, h.open and "REPORTS_RECORDING" or nil, "EXPORT_BUTTON")
		usable(row.actions.delete, (h.open and "REPORTS_RECORDING") or (owner.readOnly() and "CMD_READ_ONLY") or nil,
			"REPORTS_DELETE")
		self:PlaceText(row)
	end

	-- The first column takes the place and the enemy in a narrow table.
	function t:PlaceText(row)
		local narrow = self.narrow
		local enemy = row.values.enemy.text
		if narrow then
			Theme.SetNameText(row.when, row.clock .. " · " .. enemy)
			Theme.SetNameText(row.date, row.day .. " · " .. row.zone)
		else
			row.when:SetText(row.clock)
			row.date:SetText(row.day)
			Theme.SetNameText(row.place, row.zone)
			Theme.SetNameText(row.enemy, enemy)
		end
		row.place:SetShown(not narrow)
		row.enemy:SetShown(not narrow)
	end

	local function headWidth(c)
		return ceil(c.label:GetStringWidth()) + (c.arrow and 12 or 0)
	end

	-- The room the badges of a recording take after its time (Reports.lua's pill: the word and 6 pt at each side).
	local function pillsWidth(t_, h)
		local width = 0
		for _, b in ipairs(owner.badges(h)) do
			width = width + 4 + max(24, ceil(Table.Measure(t_, L[b.key], "CellStrong")) + 12)
		end
		return width
	end

	-- The x and the width of each column for a row `w` wide. A column is as wide as its values and its header; where the
	-- row has no room for both, the headers are cut, never the values (the whole name is in the header's tooltip).
	local FLEX = { "length", "worst", "aggro", "valid" }
	function t:Columns(w)
		local data = { length = 40, worst = 64, aggro = 24, valid = 36 }
		local when, day = 40, 64
		local words, marked = {}, 0
		for i = 1, #self.headers do
			local values = self.values[i]
			data.length = max(data.length, ceil(Table.Measure(self, values.duration.text, "CellMono")))
			data.valid = max(data.valid, ceil(Table.Measure(self, values.valid.text, "CellMono")))
			data.aggro = max(data.aggro, ceil(Table.Measure(self, values.aggro.text, "CellMono")))
			words[values.worst.state] = true
			local dateText, clock = owner.dateParts(self.headers[i].started)
			day = max(day, ceil(Table.Measure(self, dateText)))
			local clockWidth = ceil(Table.Measure(self, clock))
			when, marked = max(when, clockWidth), max(marked, clockWidth + 2 + pillsWidth(self, self.headers[i]))
		end
		for state in pairs(words) do
			if not self.probe then
				self.probe = Widgets.StateBadge(self, { font = "CellStrong", large = true })
				self.probe:Hide()
			end
			self.probe:SetState(state)
			data.worst = max(data.worst, ceil(self.probe:GetWidth()))
		end
		when = max(when, day, headWidth(self.cols.when))
		local actions, noValid = actionsWidth(), w < Table.NO_READABLE
		if noValid then data.valid = 0 end
		local used, extra = actions + PAD + 3 * GAP + (noValid and 0 or GAP), 0
		for _, key in ipairs(FLEX) do
			local head = data[key] > 0 and headWidth(self.cols[key]) or 0
			used, extra = used + data[key], extra + max(0, head - data[key])
		end
		-- what the first column keeps before a header is cut; in a wide table, the badges and the two names too
		local keep = w < Table.NARROW and Table.FIRST_MIN or max(when, marked) + 2 * 100 + 2 * GAP
		local k = extra > 0 and max(0, min(1, (w - used - GAP - keep) / extra)) or 0
		local widths, fixed = {}, used
		for _, key in ipairs(FLEX) do
			local more = data[key] > 0 and floor(max(0, headWidth(self.cols[key]) - data[key]) * k) or 0
			widths[key], fixed = data[key] + more, fixed + more
		end
		local narrow = w < Table.NARROW or w - fixed - when - 2 * GAP < 2 * 100
		if narrow then
			widths.when, widths.place, widths.enemy = max(40, w - fixed - GAP), 0, 0
		else
			local free = w - fixed - when - 3 * GAP
			-- the badges sit after the time, inside the first column; where that leaves too little for the names they are hidden
			local room = min(max(when, marked), max(when, w - fixed - 3 * GAP - 2 * 64))
			free = w - fixed - room - 3 * GAP
			widths.when, widths.place = room, floor(free / 2)
			widths.enemy = free - widths.place
		end
		return narrow, noValid, widths
	end

	function t:Layout(width, height)
		self.width, self.height_ = width or self.width, height or self.height_
		local w, h = self.width or 600, self.height_ or 300
		local rowWidth = w - Table.BAR
		local narrow, noValid, widths = self:Columns(rowWidth)
		if narrow ~= self.narrow then self.narrow = narrow end
		self.noValid, self.widths, self.rowWidth = noValid, widths, rowWidth
		self.head:ClearAllPoints()
		self.head:SetPoint("TOPLEFT", self, "TOPLEFT", 0, 0)
		self.head:SetWidth(w)
		local x, at = PAD, {}
		for _, spec in ipairs(COLUMNS) do
			local key, width_ = spec.key, widths[spec.key]
			local c = self.cols[key]
			c:SetShown(width_ > 0)
			if width_ > 0 then
				at[key] = x
				c:SetWidth(width_)
				c:ClearAllPoints()
				c:SetPoint("TOPLEFT", self.head, "TOPLEFT", x, 0)
				c.label:SetWidth(width_ - (c.arrow and 12 or 0))
				x = x + width_ + GAP
			end
		end
		self.at = at
		self.actionsHead:SetShown(rowWidth - x >= self.actionsHead:GetStringWidth())
		local step = Table.ROW_HEIGHT + Table.ROW_GAP
		local bodyHeight = max(step, h - Table.HEAD_HEIGHT - Table.FOOT_HEIGHT)
		self.visible = max(1, floor((bodyHeight + Table.ROW_GAP) / step))
		self.body:ClearAllPoints()
		self.body:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -Table.HEAD_HEIGHT)
		self.body:SetSize(rowWidth, bodyHeight)
		self.bar:ClearAllPoints()
		self.bar:SetPoint("TOPRIGHT", self, "TOPRIGHT", 0, -Table.HEAD_HEIGHT)
		self.bar:SetHeight(bodyHeight)
		self.bar:SetRange(max(0, #self.headers - self.visible), self.visible, bodyHeight)
		self.count:ClearAllPoints()
		self.count:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT", PAD, 0)
		self:Fill()
	end

	local function put(text, row, x, y, width)
		text:ClearAllPoints()
		text:SetPoint("LEFT", row, "LEFT", x, y)
		text:SetWidth(width)
	end

	function t:PlaceRow(row, at, widths)
		put(row.when, row, at.when, 8, widths.when)
		put(row.date, row, at.when, -9, widths.when)
		if at.place then put(row.place, row, at.place, 0, widths.place) end
		if at.enemy then put(row.enemy, row, at.enemy, 0, widths.enemy) end
		put(row.length, row, at.length, 0, widths.length)
		row.badge:ClearAllPoints()
		row.badge:SetPoint("LEFT", row, "LEFT", at.worst, 0)
		put(row.aggro, row, at.aggro, 0, widths.aggro)
		row.valid:SetShown(at.valid ~= nil)
		if at.valid then put(row.valid, row, at.valid, 0, widths.valid) end
		-- the badges of the recording, inside the first column: after the time, or after the place in a narrow table
		local line, y = self.narrow and row.date or row.when, self.narrow and -9 or 8
		local x, limit = at.when + min(widths.when, ceil(line:GetStringWidth())) + 6, at.when + widths.when
		for i, b in ipairs(row.badgeList) do
			local p = row.pills[i]
			if not p then p = owner.pill(row) row.pills[i] = p end
			p:Set(L[b.key], b.token)
			p:ClearAllPoints()
			p:SetPoint("LEFT", row, "LEFT", x, y)
			p:SetShown(x + p:GetWidth() <= limit)
			x = x + p:GetWidth() + 4
		end
		for i = #row.badgeList + 1, #row.pills do row.pills[i]:Hide() end
	end

	return t
end

-- The width of a text in a font of the cells.
function Table.Measure(t, text, font)
	font = font or "Cell"
	t.rulers = t.rulers or {}
	local ruler = t.rulers[font]
	if not ruler then
		ruler = Widgets.Text(t, font, "text-1", "LEFT")
		ruler:Hide()
		t.rulers[font] = ruler
	end
	ruler:SetText(text)
	return ruler:GetStringWidth() or 0
end

if ns.addon then ns.addon.ReportsTable = Table end
