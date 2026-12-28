-- CoachStrip: the strip of the compact view that shows the alerts and the Coach's tip (SPEC-04 §3.1; ui-style 3.1,
-- 3.3, 3.4, 4.2; ADR 0003, 0014). Threatwarden's own. Lua 5.1; an ordinary unprotected frame; only the notice takes a click.
--
-- It reads the Data modules only (Data/Alerts.lua, Data/Coach.lua): no game API is named here (ARC-02). The view of
-- UI/ThreatList.lua builds it, places it between the header of the mob and the list header and gives it its width.
--
-- Present (a fixed place, so the rows do not jump) when the `coach` switch is on and the Coach is enabled, or the
-- `alerts` switch is on with the alerts and their window message enabled, or while a notice is held. What it says,
-- first that applies:
--   1. "Alerts muted" / "Alerts back on" for NOTE_HOLD seconds after a change of the mute;
--   2. an alert for Alerts.HOLD seconds (a new one of the same or a higher severity replaces it, a lower one does not
--      cover it): the 3 pt stripe in the state colour and the state badge (icon and word, ST-02);
--   3. the end-of-fight notice for NOTICE_HOLD seconds (SPEC-05 §3.5, the `reports` switch and
--      settings.recording.notice, on by default since M8.4b): "Fight recorded · 1:42 · 3 threshold crossings" with "Open report" at
--      the right; a click opens the Reports window and emits REPORT_REQUESTED(id). Never chat, a sound or the window opened;
--   4. the Coach's tip: the stripe in `accent` and the `coach` icon;
--   5. out of combat with the Coach on, "Advice appears during combat"; else nothing (the place stays).
-- A predicted basis adds the `predict` icon, an estimated or predicted one a confidence pill; a hypothesis (M12.3, the
-- role signals, SPEC-04 §8.5) has neither, and its tooltip says "hypothesis"; `mute` at the right while the alerts are
-- muted. The tooltip says the whole text, why, the category and the confidence, and since when.
--
-- With a threat tool on the tip (M16.4, SPEC-04 §9.6) its 14 pt icon, with the game's own cooldown on it, and its name
-- from the game (`text-2`, at most TOOL_NAME_MAX, cut by the game) come before `mute`, and the tip's text gets shorter;
-- "words only": the name without the icon. The tooltip ends with the tool: the sentence ("You can use ..."), what it
-- rests on, whether it is ready where the game says it, "Out of range now", and always "Whether it works cannot be
-- known." (CA-04). Only with a tip, never with an alert (WR-15).
--
-- The `coach`, `mute` and `predict` marks follow `account.settings.marks` (M8.4, SPEC-07 §5.3): in "words only" a
-- short word takes the icon's place unless it would leave the text less than MIN_TEXT; the tooltip says it all.
-- With zero-clutter (SPEC-03 §7.4, Data/Clutter.lua) the strip of a player alone has no room until it has something to
-- say: in a fight the first message brings the room back until the end of it (:Claim, before it is drawn); out of
-- combat the room is there only while a message is held.
-- An alert is kept only while the strip can show it (an old alert is of no use, SPEC-04 §1.4). Redrawn on its own
-- events only, never per tick; the texts are written only when they change.
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local CoachStrip = {}
ns.CoachStrip, ns.modules.CoachStrip = CoachStrip, CoachStrip

local L, Widgets, Theme, Assets, Compat = ns.L, ns.Widgets, ns.Theme, ns.Assets, ns.Compat
local type, max, floor = type, math.max, math.floor
local ShowMark = Widgets.ShowMark

CoachStrip.HEIGHT = 18
CoachStrip.NOTE_HOLD = 2
CoachStrip.NOTICE_HOLD = 8
CoachStrip.MIN_TEXT = 40     -- "words only": a mark word is left out before the text gets narrower
CoachStrip.TOOL_ICON = 14
CoachStrip.TOOL_NAME_MAX = 110
CoachStrip.TOOL_NAME_MIN = 16   -- a name with less room is left out (the icon stays; the tooltip says it)

local ALERTS_PREFIX, COACH_PREFIX = "account.settings.alerts.", "account.settings.coach."
local NOTICE_PATH = "account.settings.recording.notice"
local CATEGORY_LABEL = {
	detected = "CAT_DETECTED", calculated = "CAT_CALCULATED", estimated = "CAT_ESTIMATED", predicted = "CAT_PREDICTED",
	hypothesis = "CAT_HYPOTHESIS",
}
local CONFIDENCE_LABEL = { high = "CONF_HIGH", medium = "CONF_MEDIUM", low = "CONF_LOW" }
local PILL_LABEL = { high = "CONF_PILL_HIGH", medium = "CONF_PILL_MEDIUM", low = "CONF_PILL_LOW" }
local aside = Widgets.Tooltip.Note   -- a secondary line of a tooltip
local STATE_ID = { WARNING = "warning", DANGER = "danger" }

-- What is held: the alert (a copy, the module's table is reused) and the note of the mute.
local alert = { on = false }
local note = nil          -- a locale key
local notice = { on = false }   -- the end-of-fight notice: id, text
local alertToken, noteToken, noticeToken = 0, 0, 0
local settings = { enabled = true, window = true }

local function on(name) return ns.Features ~= nil and ns.Features.On(name) end

local function setting(path, default)
	local value = ns.Config and ns.Config.Get and ns.Config:Get(path)
	if type(value) ~= "boolean" then return default end
	return value
end

local function readSettings()
	local defaults = ns.Config.ALERTS_DEFAULTS
	settings.enabled = setting(ALERTS_PREFIX .. "enabled", defaults.enabled)
	settings.window = setting(ALERTS_PREFIX .. "window", defaults.window)
end

local function coachOn() return on("coach") and ns.Coach ~= nil and ns.Coach.Enabled() end
local function alertsOn() return on("alerts") and settings.enabled and settings.window end
local function muted() return on("alerts") and ns.Alerts ~= nil and ns.Alerts.IsMuted() end

-- The notice belongs to the reports: it goes with them (M23.4b, Data/ReportGates.lua).
local function reportsOn()
	local G = ns.ReportGates
	return on("reports") and (G == nil or G.On("reports"))
end
local function noticeOn() return reportsOn() and setting(NOTICE_PATH, ns.Config.RECORDING_DEFAULTS.notice) end

-- Is there a strip at all?
function CoachStrip.Present() return coachOn() or alertsOn() or notice.on end

-- The name of a unit as the list writes it: its name, or the label of its token.
local function nameOf(unitKey)
	local Model = ns.ThreatModel
	for i = 1, Model.count do
		local rec = Model.rows[i].record
		if rec and rec.unitKey == unitKey then return ns.ThreatList.UnitLabel(rec) end
	end
	return nil
end

-- Zero-clutter keeps the strip without its room (false with the `zeroclutter` switch off).
local function waiting() return ns.Clutter ~= nil and not ns.Clutter.Shown("strip") end

-- Is there a message to show: a note, an alert, the notice or the Coach's tip?
function CoachStrip.Speaking()
	return note ~= nil or alert.on or notice.on or (coachOn() and ns.Coach.Current() ~= nil) or false
end

-- Does the strip take its room in the view?
function CoachStrip.Placed()
	return CoachStrip.Present() and (not waiting() or CoachStrip.Speaking())
end

-- In a fight the first message brings the room back for the rest of it (SPEC-03 §7.4). The view calls it before it
-- places its parts.
function CoachStrip.Claim()
	if waiting() and ns.Clutter.inCombat and CoachStrip.Present() and CoachStrip.Speaking() then
		ns.Clutter.Return("strip", "message")
	end
end

---------------------------------------------------------------------------------------------------------------------
-- The widget
---------------------------------------------------------------------------------------------------------------------
local Strip = {}

local function icon(parent, name, size, token)
	local tex = parent:CreateTexture(nil, "ARTWORK")
	tex:SetTexture(Assets.textures.icons.path)
	tex:SetTexCoord(Assets.IconCoords(name))
	tex:SetSize(size, size)
	Theme.Tint(tex, token)
	tex:Hide()
	return tex
end

local function setShown(region, shown)
	if region:IsShown() ~= shown then region:SetShown(shown) end
end

local function atRight(self, region, offset)
	region:ClearAllPoints()
	region:SetPoint("RIGHT", self, "RIGHT", -offset, 0)
end

-- The room a mark takes beside the text: `icon` pt for the icon; in "words only" its word and 4 pt, nil when the word
-- would leave the text (`free` pt are left) less than MIN_TEXT.
local function room(id, icon, free)
	if Theme.MarksMode() ~= "text" then return icon end
	local width = Widgets.MarkWidth(id) + 4
	if free - width < CoachStrip.MIN_TEXT then return nil end
	return width
end

-- The tool of the tip: its name `right` pt from the strip's right edge and its icon before it, in the `free` pt the
-- text may give up. Returns the width taken, or nil without a tool (or without room for any of it).
function Strip:PlaceTool(free, right)
	local Coach = ns.Coach
	local name, texture, demo
	if Coach and Coach.ToolFace then name, texture, demo = Coach.ToolFace() end
	local width, drawIcon = 0, false
	if name then
		local mark = Theme.MarksMode() ~= "text" and CoachStrip.TOOL_ICON + 2 or 0
		local room = free - CoachStrip.MIN_TEXT - mark - 4
		if not self.toolName then
			self.toolName = Theme.NewText(self, "Row", "text-2")
			self.toolName:SetJustifyH("LEFT")
			if self.toolName.SetWordWrap then self.toolName:SetWordWrap(false) end
		end
		local label = self.toolName
		if self.toolText ~= name then
			self.toolText = name
			Theme.SetNameText(label, name)
		end
		label:SetWidth(0)   -- measured as long as it is, then cut
		local wanted = math.min(label:GetStringWidth(), CoachStrip.TOOL_NAME_MAX, room)
		if wanted < math.min(CoachStrip.TOOL_NAME_MIN, label:GetStringWidth()) then wanted = 0 end
		drawIcon = mark > 0 and room >= 0
		if wanted > 0 then
			label:SetWidth(wanted)
			atRight(self, label, right)
			width = wanted + 4
		end
		setShown(label, wanted > 0)
		if drawIcon then
			if not self.toolIcon then self.toolIcon = Widgets.ToolIcon(self, CoachStrip.TOOL_ICON) end
			if demo then self.toolIcon:SetDemo() else self.toolIcon:SetTool(texture) end
			self.toolIcon:ClearAllPoints()
			self.toolIcon:SetPoint("RIGHT", self, "RIGHT", -(right + (wanted > 0 and wanted + 2 or 0)), 0)
			width = width + (wanted > 0 and mark or mark + 2)
		end
	elseif self.toolName then
		setShown(self.toolName, false)
	end
	if self.toolIcon then
		setShown(self.toolIcon, drawIcon)
		if not drawIcon then self.toolSeq = nil end   -- the cooldown is handed over again when it comes back
	end
	if drawIcon and not demo then self:FillTool(false) end
	return width > 0 and width or nil
end

-- Hands the game's cooldown of the tool to the icon: when the tool changed, or `again` (a check of the book).
function Strip:FillTool(again)
	local tip = ns.Coach and ns.Coach.Current()
	local tool = tip and tip.tool
	if not tool or tool.demo or not self.toolIcon or not self.toolIcon:IsShown() then return end
	if again or self.toolSeq ~= tool.seq then
		self.toolSeq = tool.seq
		self.toolIcon:Fill(tool.id)
	end
end

-- The notes of a tactical tip (SPEC-04 §10.6, M17.4): whether the cast can be interrupted, that whether the mob can be
-- affected is not known, and the general advice of moving towards the tank.
local function tacticLines(lines)
	local Coach = ns.Coach
	local tip = Coach and Coach.TacticNotes and Coach.Current()
	if not tip then return end
	local notes = Coach.TacticNotes(tip)
	for i = 1, #notes do lines[#lines + 1] = L[notes[i]] end
end

-- The tooltip's lines of the tool, the last of all (SPEC-04 §9.6).
local function toolLines(lines)
	local Coach = ns.Coach
	local tip = Coach and Coach.ToolText and Coach.Current()
	local text = tip and Coach.ToolText(tip, nameOf)
	if not text then return end
	local tool = tip.tool
	lines[#lines + 1] = text
	if not tool.demo then
		local kindKey = tool.form and ns.CoachRules.TOOL_FORMS[tool.form] or ns.CoachRules.TOOL_KINDS[tool.kind]
		aside(lines, L.COACH_TOOL_BASIS:format(L[kindKey], L.CAT_DETECTED))
		if tool.ready == "ready" then
			lines[#lines + 1] = L.COACH_TOOL_READY
		elseif Theme.MarksMode() ~= "text" then   -- "words only" draws no icon to look at
			aside(lines, L.COACH_TOOL_SEE_ICON)
		end
		if Coach.ToolRange() == false then lines[#lines + 1] = L.COACH_TOOL_OUT_OF_RANGE end
	end
	aside(lines, L.COACH_TOOL_NOT_KNOWN)
end

-- Writes the parts: kind "note", "alert", "notice", "tip", "idle" or "empty"; the others from what is given.
function Strip:Draw(kind, text, state, category, confidence)
	local isAlert, isTip = kind == "alert", kind == "tip"
	local isNotice = kind == "notice"
	setShown(self.stripe, isAlert or isTip)
	if isAlert or isTip then
		local token = isTip and "accent" or Theme.State(state).token
		if self.stripeToken ~= token then
			self.stripeToken = token
			Theme.Fill(self.stripe, token)
		end
	end
	setShown(self.badge, isAlert)
	if isAlert then self.badge:SetState(state) end
	local width = self.contentWidth or self:GetWidth()
	local left = 8
	if isAlert then left = left + self.badge:GetWidth() + 4 end
	local coach = isTip and room("coach", 16, width - left - 4) or nil
	ShowMark(self.coachIcon, "coach", coach ~= nil, "text-2")
	left = left + (coach or 0)

	local ink = (kind == "idle") and "text-3" or (kind == "note" and "text-2" or "text-1")
	if self.ink ~= ink then
		self.ink = ink
		Theme.Text(self.text, ink)
	end
	if self.shownText ~= text then
		self.shownText = text
		Theme.SetNameText(self.text, text)
		self.writes = self.writes + 1
	end

	local right = 4
	setShown(self.openLabel, isNotice)
	if isNotice then
		self.openLabel:SetText(L.REPORT_OPEN)
		atRight(self, self.openLabel, right)
		right = right + self.openLabel:GetStringWidth() + 8
	end
	local mute = muted() and room("mute", 14, width - left - right) or nil
	if mute then atRight(self, self.muteIcon, right) end
	ShowMark(self.muteIcon, "mute", mute ~= nil, "text-2", "RIGHT")
	right = right + (mute or 0)
	-- the tool of the tip, before `mute`; the other kinds of message hide it
	if isTip then
		right = right + (self:PlaceTool(width - left - right, right) or 0)
	else
		if self.toolName then setShown(self.toolName, false) end
		if self.toolIcon then
			setShown(self.toolIcon, false)
			self.toolSeq = nil
		end
	end
	local pill = (isAlert or isTip) and (category == "estimated" or category == "predicted")
		and PILL_LABEL[confidence or ""] or nil
	setShown(self.pill, pill ~= nil)
	if pill then
		self.pill.label:SetText(L[pill])
		self.pill:SetWidth(self.pill.label:GetStringWidth() + 10)
		atRight(self, self.pill, right)
		right = right + self.pill:GetWidth() + 4
	end
	local predicted = (isAlert or isTip) and category == "predicted"
		and room("predict", 14, width - left - right) or nil
	if predicted then atRight(self, self.predictIcon, right) end
	ShowMark(self.predictIcon, "predict", predicted ~= nil, "text-2", "RIGHT")
	right = right + (predicted or 0)

	self.text:ClearAllPoints()
	self.text:SetPoint("LEFT", self, "LEFT", left, 0)
	self.text:SetWidth(max(10, width - left - right))
	self.kind = kind
end

-- The strip drawn from the held alert, the note and the Coach.
function Strip:Update()
	if not CoachStrip.Present() or not self:IsVisible() then return end
	if note then
		self.tip = nil
		self:Draw("note", L[note])
	elseif alert.on then
		self:Draw("alert", alert.message, alert.state, alert.category, alert.confidence)
	elseif notice.on then
		self.tip = nil
		self:Draw("notice", notice.text)
	else
		local tip = ns.Coach and coachOn() and ns.Coach.Current() or nil
		if tip then
			local message, reason = ns.Coach.Text(tip, nameOf)
			self.tip = self.tip or {}
			local held = self.tip
			held.message, held.reason, held.category = message, reason, tip.category
			held.confidence, held.since, held.demo = tip.confidence, tip.since, tip.demo
			self:Draw("tip", message, nil, tip.category, tip.confidence)
		else
			self.tip = nil
			local scanner = ns.ThreatScanner
			if coachOn() and not (scanner and scanner.inCombat == true) then
				self:Draw("idle", L.STRIP_IDLE)
			else
				self:Draw("empty", "")
			end
		end
	end
	if Widgets.Tooltip.Owner() == self then
		local lines = self:TooltipLines()
		if lines then Widgets.Tooltip.Show(self, lines, "BOTTOM") else Widgets.Tooltip.Hide() end
	end
end

-- The whole text, why, the category and the confidence, the kind, since when, the demo and the mute.
function Strip:TooltipLines()
	local lines = {}
	local held = nil
	if self.kind == "alert" then held = alert elseif self.kind == "tip" then held = self.tip end
	if self.kind == "notice" then
		lines[#lines + 1] = notice.text
		aside(lines, L.REPORT_OPEN)
	end
	if held then
		lines[#lines + 1] = held.message
		lines[#lines + 1] = L.STRIP_WHY:format(held.reason)
		local category = CATEGORY_LABEL[held.category or ""]
		local confidence = CONFIDENCE_LABEL[held.confidence or ""]
		if category and confidence then
			aside(lines, L.STRIP_BASIS:format(L[category], L[confidence]))
		elseif category and held.confidence == false then
			aside(lines, L.STRIP_BASIS_ONLY:format(L[category]))   -- a hypothesis (SPEC-04 §8.5): no confidence
		end
		aside(lines, self.kind == "alert" and L.STRIP_ALERT or L.STRIP_ADVICE)
		local since = self.kind == "alert" and held.at or held.since
		aside(lines, L.STRIP_SINCE:format(floor(max(Compat.Now() - since, 0))))
		if held.demo then aside(lines, L.MON_DEMO_TIP) end
	end
	if muted() then
		aside(lines, (ns.addon and ns.addon.inCombat) and L.STRIP_TIP_MUTED or L.STRIP_TIP_MUTED_NEXT)
	end
	if self.kind == "tip" then
		tacticLines(lines)
		toolLines(lines)
	end
	if #lines == 0 then return nil end
	return lines
end

-- Builds the strip in `parent`; the caller anchors it and shows it while Present().
function CoachStrip.Build(parent)
	local f = CreateFrame("Frame", nil, parent)
	for name, fn in pairs(Strip) do f[name] = fn end
	f.writes = 0
	f:SetHeight(CoachStrip.HEIGHT)
	f.fill = Theme.Slice(f, "rr_fill_4", "surface-2", "BACKGROUND")
	f.fill:SetAllPoints(f)
	f.stripe = f:CreateTexture(nil, "ARTWORK")
	f.stripe:SetWidth(3)
	f.stripe:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
	f.stripe:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
	f.stripe:Hide()
	f.badge = Widgets.StateBadge(f)
	f.badge:SetPoint("LEFT", f, "LEFT", 8, 0)
	f.badge:Hide()
	f.coachIcon = icon(f, "coach", 12, "accent-text")
	f.coachIcon:SetPoint("LEFT", f, "LEFT", 8, 0)
	f.muteIcon = icon(f, "mute", 10, "text-2")
	f.predictIcon = icon(f, "predict", 10, "text-2")
	f.text = Theme.NewText(f, "Row", "text-1")
	f.text:SetJustifyH("LEFT")
	if f.text.SetWordWrap then f.text:SetWordWrap(false) end
	f.pill = CreateFrame("Frame", nil, f)
	f.pill:SetHeight(Widgets.BADGE_HEIGHT)
	f.pill.fill = Theme.Slice(f.pill, "rr_fill_8", "surface-3", "BACKGROUND")
	f.pill.fill:SetAllPoints(f.pill)
	f.pill.label = Theme.NewText(f.pill, "Badge", "text-2")
	f.pill.label:SetPoint("CENTER", f.pill, "CENTER", 0, 0)
	f.pill:Hide()
	f.openLabel = Theme.NewText(f, "Row", "accent-text")
	f.openLabel:Hide()
	f:EnableMouse(true)
	f:SetScript("OnMouseUp", function(self, button)
		if self.kind == "notice" and button ~= "RightButton" then CoachStrip.OpenReport() end
	end)
	Widgets.Tooltip.Attach(f, function(self) return self:TooltipLines() end, "BOTTOM")
	f:SetScript("OnShow", function(self)
		self.toolSeq = nil
		self:Update()
	end)
	f:Hide()
	CoachStrip.frame = f
	return f
end

---------------------------------------------------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------------------------------------------------
local function update()
	if CoachStrip.frame then CoachStrip.frame:Update() end
end

local redrawView

-- After a message came or went: the strip drawn again, the whole view when zero-clutter gives or takes its room.
local function settle()
	if waiting() then redrawView() else update() end
end

local function dropAlert()
	alert.on = false
	alertToken = alertToken + 1
end

local function dropNote()
	note = nil
	noteToken = noteToken + 1
end

local function dropNotice()
	if not notice.on then return end
	notice.on = false
	noticeToken = noticeToken + 1
end

-- The click on the notice: the Reports window, on the session of the notice.
function CoachStrip.OpenReport()
	if not notice.on then return false end
	local id = notice.id
	dropNotice()
	ns.Shortcuts.OpenReport(id)
	redrawView()
	return true
end

-- A session closed complete and kept: the notice, if the setting asks for it and the window shows the Monitor tab.
local function onSessionEnded(id, state)
	if state ~= "complete" or not noticeOn() or (ns.addon and ns.addon.inCombat) then return end
	if ns.Demo and ns.Demo.IsActive() then return end
	local f = CoachStrip.frame
	if not f or not f:GetParent():IsVisible() then return end
	local s = ns.Storage and ns.Storage.Get(id)
	if not s then return end
	local length = ns.Report.Time(s.dur)
	local cross = type(s.sum) == "table" and s.sum.cross or nil
	notice.on, notice.id = true, id
	if cross == 1 then notice.text = L.REPORT_NOTICE_ONE:format(length)
	elseif cross then notice.text = L.REPORT_NOTICE:format(length, cross)
	else notice.text = L.REPORT_NOTICE_PLAIN:format(length) end
	noticeToken = noticeToken + 1
	local mine = noticeToken
	Compat.After(CoachStrip.NOTICE_HOLD, function()
		if mine ~= noticeToken then return end
		notice.on = false
		redrawView()
	end)
	redrawView()
end

-- An alert with the window channel: taken while the strip can show it.
local function onAlert(raised)
	if not alertsOn() or not raised.window then return end
	local f = CoachStrip.frame
	-- a strip without its room can still show it: the room opens with the message
	if not f or not (f:IsVisible() or (waiting() and f:GetParent():IsVisible())) then return end
	if alert.on and raised.severity < alert.severity then return end
	local message, reason = ns.Alerts.Text(raised, nameOf)
	if not message then return end
	dropNote()
	alert.on = true
	alert.message, alert.reason, alert.severity = message, reason, raised.severity
	alert.state = STATE_ID[raised.state] or "unknown"
	alert.category, alert.confidence = raised.category, raised.confidence
	alert.at, alert.demo = raised.at, raised.demo
	alertToken = alertToken + 1
	local mine = alertToken
	Compat.After(ns.Alerts.HOLD, function()
		if mine ~= alertToken then return end
		alert.on = false
		settle()
	end)
	settle()
end

local function onMute(value)
	if not CoachStrip.Present() then return end
	dropAlert()
	note = value and "STRIP_MUTED" or "STRIP_UNMUTED"
	noteToken = noteToken + 1
	local mine = noteToken
	Compat.After(CoachStrip.NOTE_HOLD, function()
		if mine ~= noteToken then return end
		note = nil
		settle()
	end)
	settle()
end

function redrawView()
	local view = ns.ThreatList and ns.ThreatList.view
	if view then view:Redraw() end
	update()
end

if ns.Bus then
	local Bus = ns.Bus
	Bus.On("ALERT_RAISED", onAlert)
	Bus.On("COACH_TIP", settle)
	Bus.On("MUTE_CHANGED", onMute)
	-- the book checked the watched tool again: the game's cooldown goes to the icon again (never with `classadvice` off)
	Bus.On("ABILITY_TOOL_CHECKED", function()
		local f = CoachStrip.frame
		if f and f.kind == "tip" and f:IsVisible() then f:FillTool(true) end
	end)
	Bus.On("COMBAT_STARTED", function()
		if notice.on then
			dropNotice()
			redrawView()
		else
			update()
		end
	end)
	Bus.On("SESSION_ENDED", onSessionEnded)
	Bus.On("COMBAT_ENDED", update)
	Bus.On("THEME_CHANGED", update)
	-- the demo starts or ends: nothing of the other fight stays
	Bus.On("DEMO_CHANGED", function(active)
		if alert.on and alert.demo ~= (active == true) then dropAlert() end
		if active then dropNotice() end
		redrawView()
	end)
	Bus.On("CONFIG_LOADED", function()
		readSettings()
		redrawView()
	end)
	Bus.On("CONFIG_CHANGED", function(path)
		if type(path) ~= "string" then return end
		if path == NOTICE_PATH and not noticeOn() and notice.on then
			dropNotice()
			redrawView()
		end
		local alerts = path:sub(1, #ALERTS_PREFIX) == ALERTS_PREFIX
		if not alerts and path:sub(1, #COACH_PREFIX) ~= COACH_PREFIX then return end
		readSettings()
		if alerts and not alertsOn() then
			dropAlert()
			dropNote()
		end
		redrawView()
	end)
end

if ns.addon then ns.addon.CoachStrip = CoachStrip end
