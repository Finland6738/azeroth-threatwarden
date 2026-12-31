-- Widget kit, part 5: StateBadge, StateStripe and ThreatBar (docs/specs/ui-style.md 3.2, 3.3 and 4.2). New in
-- Threatwarden. They draw what they are given and read nothing: the threat data come with M2. Lua 5.1; unprotected.
-- Rules: a state is always an icon and a word together, never a colour alone (ST-02); the state colours are the tokens
-- of Theme.STATE, the same in every theme; an unknown value is drawn as unknown, never as an empty bar that looks like
-- 0 % (ADR 0003). `bar:Set` does nothing when it is given what it already shows (up to 40 rows a tick, M2.5).
local ADDON_NAME, ns = ...
ns = ns or {}
local Widgets, Theme, Motion, Assets, L = ns.Widgets, ns.Theme, ns.Motion, ns.Assets, ns.L
local type, max, min, select = type, math.max, math.min, select

local function stateIcon(parent, size, token)
	local icon = parent:CreateTexture(nil, "ARTWORK")
	icon:SetTexture(Assets.textures.icons.path)
	icon:SetSize(size, size)
	Theme.Tint(icon, token)
	return icon
end

-- --- the icon of a threat tool (SPEC-04 §9.6, M16.4) -------------------------------------------------------------------

-- The game's icon of an ability with the game's own cooldown drawn on it (F6): the addon hands the duration to the
-- Cooldown widget through Compat and reads nothing (CA-02, ADR 0024 point 3). `icon:Show(texture)` draws a game icon,
-- `icon:ShowDemo()` the addon's `coach` mark for the invented tool of the demo (CA-07); `icon:Fill(id)` hands the
-- cooldown over again. Takes no mouse. Made only where a tool is first shown.
local ToolIcon = {}

function ToolIcon:SetTool(texture)
	self.image:SetTexture(texture)
	self.image:Show()
	if self.demo then self.demo:Hide() end
end

function ToolIcon:SetDemo()
	local demo = self.demo
	if not demo then
		demo = stateIcon(self, self.size, "accent-text")
		demo:SetTexCoord(Assets.IconCoords("coach"))
		demo:SetAllPoints(self)
		self.demo = demo
	end
	demo:Show()
	self.image:Hide()
	if self.cooldown then self.cooldown:Clear() end
end

function ToolIcon:Fill(id)
	local cooldown = self.cooldown
	if not cooldown then return end
	cooldown:Clear()
	ns.Compat.Spell.FillCooldown(cooldown, id)
end

function Widgets.ToolIcon(parent, size)
	local f = CreateFrame("Frame", nil, parent)
	f:SetSize(size, size)
	f:EnableMouse(false)
	f.size = size
	f.image = f:CreateTexture(nil, "ARTWORK")
	f.image:SetAllPoints(f)
	-- the game's template; a plain Cooldown where the client has not got it
	local ok, cooldown = pcall(CreateFrame, "Cooldown", nil, f, "CooldownFrameTemplate")
	if not ok then ok, cooldown = pcall(CreateFrame, "Cooldown", nil, f) end
	if ok then
		cooldown:SetAllPoints(f)
		cooldown:EnableMouse(false)
		f.cooldown = cooldown
	end
	for name, fn in pairs(ToolIcon) do f[name] = fn end
	f:Hide()
	return f
end

-- --- secondary marks (SPEC-07 §5.3, M8.4) -----------------------------------------------------------------------------

-- Shows the mark `id` (Theme.MARK_WORDS) of the icon texture `icon` as the marks setting asks: the icon, or, in "words
-- only", its short word in `Row` and `token` (text-2) at the icon's place (the same `point` of both, LEFT by default).
-- `shown` false hides both. The word is made the first time it is needed: with the default marks nothing is made.
function Widgets.ShowMark(icon, id, shown, token, point)
	local showIcon, key = Theme.Mark(id)
	local drawn = shown and showIcon
	if icon:IsShown() ~= drawn then icon:SetShown(drawn) end
	local word = icon.word
	if shown and key then
		token = token or "text-2"
		if not word then
			word = Theme.NewText(icon:GetParent(), "Row", token)
			word.token = token
			if word.SetWordWrap then word:SetWordWrap(false) end
			point = point or "LEFT"
			word:SetPoint(point, icon, point, 0, 0)
			icon.word = word
		end
		if word.token ~= token then
			word.token = token
			Theme.Text(word, token)
		end
		if word.key ~= key then
			word.key = key
			word:SetText(L[key])
		end
		if not word:IsShown() then word:Show() end
	elseif word and word:IsShown() then
		word:Hide()
	end
end

local measure
-- The width of the widest word of the marks `...` in the language on screen, in `Row`.
function Widgets.MarkWidth(...)
	if not measure then
		local holder = CreateFrame("Frame")
		holder:Hide()
		measure = Theme.NewText(holder, "Row", "text-2")
	end
	local widest = 0
	for i = 1, select("#", ...) do
		local key = Theme.MARK_WORDS[(select(i, ...))]
		if key then
			measure:SetText(L[key])
			widest = max(widest, measure:GetStringWidth())
		end
	end
	return widest
end

-- --- the call icon of a mob in the window (M18.5, SPEC-10 §16.8) -------------------------------------------------------

Widgets.CALL_SIZE, Widgets.CALL_GAP = 12, 2   -- the icon, and the room left before the mob's name

-- The glossary index the window shows for a mob's key, or false: Data/CallIcons.lua's choice, so the icon of that mob's
-- plate. Nothing with the `callicons` switch off (CI-09), with `plates.callIconsWindow` off (a missing key is on) or
-- during the demo (NP-11).
function Widgets.CallOf(mobKey)
	local Calls = ns.CallIcons
	if not (Calls and Calls.on and mobKey) then return false end
	if ns.Demo and ns.Demo.IsActive() then return false end
	local Config = ns.Config
	if Config and Config.db and Config:Get("account.settings.plates.callIconsWindow") == false then return false end
	return Calls.ForKey(mobKey)
end

-- The glossary's word of an index, in the language on screen.
function Widgets.CallName(index)
	return L["CALL_ICON_" .. Assets.callIcons[index]:upper()]
end

local CallMark = {}

-- Shows the icon of `index` (false: nothing), or in "words only" its glossary word, cut at `most`, both in the icon's
-- colour token. Returns the room it takes before the mob's name, the gap included: 0 when nothing shows. Written only
-- when the icon, the marks or the cut change.
function CallMark:Set(index, most)
	if not index then
		if self:IsShown() then self:Hide() end
		return 0
	end
	local mode = Theme.MarksMode()
	if self.index ~= index or self.mode ~= mode or self.most ~= most then
		self.index, self.mode, self.most = index, mode, most
		local token = Theme.CALL_TOKENS[index]
		local words = mode == "text"
		local width = Widgets.CALL_SIZE
		if words then
			local word = self.word
			if not word then
				word = Theme.NewText(self, "Row", token)
				if word.SetWordWrap then word:SetWordWrap(false) end
				word:SetJustifyH("LEFT")
				word:SetPoint("LEFT", self, "LEFT", 0, 0)
				self.word = word
			end
			Theme.Text(word, token)
			word:SetText(Widgets.CallName(index))
			word:SetWidth(0)
			width = word:GetStringWidth() + 1
			if most then width = min(width, most) end
			word:SetWidth(width)
		else
			local icon = self.icon
			if not icon then
				icon = self:CreateTexture(nil, "ARTWORK")
				icon:SetTexture(Assets.textures.call_icons.path)
				icon:SetSize(Widgets.CALL_SIZE, Widgets.CALL_SIZE)
				icon:SetPoint("LEFT", self, "LEFT", 0, 0)
				self.icon = icon
			end
			icon:SetTexCoord(Assets.CallIconCoords(Assets.callIcons[index]))
			Theme.Tint(icon, token)
		end
		if self.icon then self.icon:SetShown(not words) end
		if self.word then self.word:SetShown(words) end
		self:SetWidth(width)
		self.room = width + Widgets.CALL_GAP + (words and 2 or 0)
	end
	if not self:IsShown() then self:Show() end
	return self.room
end

-- The mark of one place of the window. The caller anchors it and calls :Set; made only where an icon is first shown.
function Widgets.CallMark(parent)
	local f = CreateFrame("Frame", nil, parent)
	f:SetSize(Widgets.CALL_SIZE, Widgets.CALL_SIZE)
	f:EnableMouse(false)
	f.index, f.mode, f.most, f.room = false, false, false, 0
	f:Hide()
	for name, fn in pairs(CallMark) do f[name] = fn end
	return f
end

-- --- StateBadge -------------------------------------------------------------------------------------------------------

Widgets.BADGE_HEIGHT, Widgets.BADGE_HEIGHT_LARGE = 14, 18   -- in a row; in the header of the mob
Widgets.BADGE_HEIGHT_SMALL = 12                             -- on a mark over the game's raid frames (M8.3)

-- A pill filled with the state colour, with the icon and the word of the state in `on-state`. opts: large, small
-- (12 pt high with an 8 pt icon, ui-style §3.8), state. Fully round (Widgets.PillShape: `fill`, three textures that
-- follow the frame's width: the word's plus `pad`, at least twice the height; a plate sets its own).
-- :SetMuted(true) takes the state colour away, never the icon or the word: a reading that is not live (SPEC-03 §1.7).
-- :SetState("safe" | "ward" | "warning" | "danger" | "unknown"; anything else is unknown), :GetState().
function Widgets.StateBadge(parent, opts)
	opts = opts or {}
	local height = opts.large and Widgets.BADGE_HEIGHT_LARGE or (opts.small and Widgets.BADGE_HEIGHT_SMALL)
		or Widgets.BADGE_HEIGHT
	local iconSize = opts.small and 8 or 10
	local f = CreateFrame("Frame", nil, parent)
	f:SetHeight(height)
	f.pad = 5 + iconSize + 3 + 7
	f.icon = stateIcon(f, iconSize, "on-state")
	f.icon:SetPoint("LEFT", f, "LEFT", opts.small and 4 or 5, 0)
	f.label = Theme.NewText(f, opts.font or "Badge", "on-state")
	f.label:SetPoint("LEFT", f.icon, "RIGHT", 3, 0)
	local function paint(self)
		if self.fill then self.fill:Tint(self.muted and "surface-3" or Theme.State(self.state).token) end
	end
	local function set(self, id)
		local def = Theme.State(id)
		id = Theme.STATES[id] and id or "unknown"
		if self.state == id then return end
		self.state = id
		paint(self)
		self.icon:SetTexCoord(Assets.IconCoords(def.icon))
		self.label:SetText(L[def.labelKey])
		self:SetWidth(max(height * 2, self.label:GetStringWidth() + self.pad))
	end
	-- The pill is made when a caller first sets a state (or at once with opts.state): a badge in a window nobody has
	-- opened costs no textures. Until then the state is nil (the word says UNKNOWN), so that a caller that sets it only
	-- when GetState differs sets it, even to "unknown". opts.bare: never a pill, for a badge that only measures words.
	function f:SetState(id)
		if not (self.fill or opts.bare) then
			self.fill, self.state = Widgets.PillShape(self, height, 0, "BACKGROUND"), nil
		end
		set(self, id)
	end
	function f:GetState() return self.state end
	function f:SetMuted(muted)
		muted = muted == true
		if (self.muted or false) == muted then return end
		self.muted = muted
		paint(self)
		local ink = muted and "text-2" or "on-state"
		Theme.Tint(self.icon, ink)
		Theme.Text(self.label, ink)
	end
	if opts.state then f:SetState(opts.state) else set(f); f.state = nil end
	return f
end

-- --- StateStripe ------------------------------------------------------------------------------------------------------

-- The 3 pt strip on the left edge of a row that repeats the colour of its state (ui-style 3.3).
-- :SetState(id), :GetState().
function Widgets.StateStripe(row)
	local f = CreateFrame("Frame", nil, row)
	f:SetWidth(3)
	f:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
	f:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 0)
	f.fill = f:CreateTexture(nil, "ARTWORK")
	f.fill:SetAllPoints(f)
	function f:SetState(id)
		id = Theme.STATES[id] and id or "unknown"
		if self.state == id then return end
		self.state = id
		Theme.Fill(self.fill, Theme.State(id).token)
	end
	function f:GetState() return self.state end
	f:SetState("unknown")
	return f
end

-- --- ThreatBar --------------------------------------------------------------------------------------------------------

Widgets.BAR_HEIGHT, Widgets.BAR_NUMBER_WIDTH, Widgets.BAR_ICON = 10, 40, 10

-- A finite number, not negative; anything else is not a value.
local function isPercent(v) return type(v) == "number" and v >= 0 and v < math.huge end

local function dashedEdge(track, from, to)
	local tex = track:CreateTexture(nil, "OVERLAY")
	tex:SetTexture(Assets.textures.dash.path, "REPEAT", "CLAMP")
	if tex.SetHorizTile then tex:SetHorizTile(true) end
	Theme.Tint(tex, "state-unknown")
	tex:SetPoint(from, track, from, 0, 0)
	tex:SetPoint(to, track, to, 0, 0)
	tex:SetHeight(1)
	return tex
end

local function sideDash(track, corner, y)
	local tex = track:CreateTexture(nil, "OVERLAY")
	Theme.Fill(tex, "state-unknown")
	tex:SetSize(1, 3)
	tex:SetPoint(corner, track, corner, 0, y)
	return tex
end

-- The bar of one row: a 10 pt track in surface-3 with the fill in the colour of the state, min(percent, 100) % wide; past
-- 100 % the track is full and a 2 pt mark in text-1 says so; 1 pt ticks at the thresholds; the number at the right,
-- never on the bar. An estimated value is "~87 %" in text-2; a predicted one shows the `predict` icon. Unknown: no
-- fill, a dashed outline, "?" and the caller's reason in the tooltip.
-- opts: width (180, the number included), numberWidth (40), thresholds ({ warning, danger } in percent), anchor (of the
-- tooltip, "TOP").
-- :Set(percent, state, estimated, predicted, tooltip) -- percent nil (or not a number) or state "unknown" is unknown;
--   the tooltip is a Widgets.Tooltip content, already translated (the reason of an unknown value, "may" of a prediction).
-- :SetThresholds(warning, danger), :SetWidth(w), :GetState(), :GetPercent() (nil when unknown), :SetTrackShown(bool)
-- (false in a narrow row: the number and the `predict` icon stay).
function Widgets.ThreatBar(parent, opts)
	opts = opts or {}
	local numberWidth = opts.numberWidth or Widgets.BAR_NUMBER_WIDTH
	local bar = CreateFrame("Frame", nil, parent)
	bar:SetSize(opts.width or 180, Widgets.BAR_HEIGHT + 4)

	bar.number = Theme.NewText(bar, "RowMono", "text-1")
	bar.number:SetPoint("RIGHT", bar, "RIGHT", 0, 0)
	bar.number:SetWidth(numberWidth)
	bar.number:SetJustifyH("RIGHT")
	bar.predict = stateIcon(bar, Widgets.BAR_ICON, "text-2")
	bar.predict:SetTexCoord(Assets.IconCoords("predict"))
	bar.predict:SetPoint("RIGHT", bar, "RIGHT", -numberWidth - 2, 0)
	bar.predict:Hide()

	local track = CreateFrame("Frame", nil, bar)
	track:SetHeight(Widgets.BAR_HEIGHT)
	track:SetPoint("LEFT", bar, "LEFT", 0, 0)
	track:SetPoint("RIGHT", bar, "RIGHT", -(numberWidth + Widgets.BAR_ICON + 4), 0)
	bar.track = track
	track.fill = Theme.Slice(track, "rr_fill_4", "surface-3", "BACKGROUND")
	track.fill:SetAllPoints(track)
	bar.fill = Theme.Slice(track, "rr_fill_4", "state-unknown", "ARTWORK")
	bar.fill:SetPoint("TOPLEFT", track, "TOPLEFT", 0, 0)
	bar.fill:SetPoint("BOTTOMLEFT", track, "BOTTOMLEFT", 0, 0)
	bar.fill:Hide()
	bar.over = track:CreateTexture(nil, "OVERLAY")
	Theme.Fill(bar.over, "text-1")
	bar.over:SetWidth(2)
	bar.over:SetPoint("TOPRIGHT", track, "TOPRIGHT", 0, 0)
	bar.over:SetPoint("BOTTOMRIGHT", track, "BOTTOMRIGHT", 0, 0)
	bar.over:Hide()
	bar.ticks = {}
	for i = 1, 2 do
		local tick = track:CreateTexture(nil, "OVERLAY")
		Theme.Fill(tick, "border-strong")
		tick:SetWidth(Theme.Px(1))
		tick:Hide()
		bar.ticks[i] = tick
	end
	bar.dashes = {
		dashedEdge(track, "TOPLEFT", "TOPRIGHT"), dashedEdge(track, "BOTTOMLEFT", "BOTTOMRIGHT"),
		sideDash(track, "TOPLEFT", -1), sideDash(track, "TOPLEFT", -6),
		sideDash(track, "TOPRIGHT", -1), sideDash(track, "TOPRIGHT", -6),
	}

	local shown, from, to = 0, 0, 0   -- the width fraction drawn; the ends of the tween
	local fromR, fromG, fromB, toR, toG, toB = 0, 0, 0, 0, 0, 0
	local thresholds = {}

	local function trackWidth()
		local w = track:GetWidth() or 0
		if w <= 1 then w = (bar:GetWidth() or 0) - numberWidth - Widgets.BAR_ICON - 4 end
		return max(w, 1)
	end
	local function drawWidth(f)
		shown = f
		if f <= 0 then
			bar.fill:Hide()
		else
			bar.fill:SetWidth(max(trackWidth() * f, 1))
			bar.fill:Show()
		end
	end
	local function step(_, f)   -- one function for every tween of this bar
		drawWidth(from + (to - from) * f)
		bar.fill:SetVertexColor(fromR + (toR - fromR) * f, fromG + (toG - fromG) * f, fromB + (toB - fromB) * f, 1)
	end
	local function layoutTicks()
		for i = 1, 2 do
			local tick, at = bar.ticks[i], thresholds[i]
			if at and at > 0 and at < 100 then
				local x = trackWidth() * at / 100
				tick:ClearAllPoints()
				tick:SetPoint("TOPLEFT", track, "TOPLEFT", x, 0)
				tick:SetPoint("BOTTOMLEFT", track, "BOTTOMLEFT", x, 0)
				tick:Show()
			else
				tick:Hide()
			end
		end
	end
	local function showUnknown(unknown)
		for i = 1, #bar.dashes do bar.dashes[i]:SetShown(unknown) end
	end

	function bar:SetThresholds(warning, danger)
		thresholds[1], thresholds[2] = warning, danger
		layoutTicks()
	end

	function bar:Set(percent, state, estimated, predicted, tooltip)
		local unknown = not isPercent(percent) or state == "unknown" or not Theme.STATES[state]
		if unknown then state, percent = "unknown", nil end
		estimated, predicted = estimated == true, predicted == true
		local marks = Theme.MarksMode()
		if self.state == state and self.percent == percent and self.estimated == estimated and self.predicted == predicted
			and self.tooltip == tooltip and self.marks == marks then
			return
		end
		self.marks = marks
		local changedState = self.state ~= state
		local previous = self.state
		self.estimated, self.predicted = estimated, predicted
		self.state, self.percent, self.tooltip = state, percent, tooltip
		if unknown then
			self.number:SetText("?")
			if changedState then Theme.Text(self.number, "text-2") end
		else
			self.number:SetFormattedText(estimated and "~%d %%" or "%d %%", percent + 0.5)
		end
		local ink = (unknown or estimated) and "text-2" or "text-1"
		if self.ink ~= ink then self.ink = ink; Theme.Text(self.number, ink) end
		Widgets.ShowMark(self.predict, "predict", not unknown and predicted)
		self.over:SetShown(not unknown and percent > 100)
		showUnknown(unknown)

		local fraction = unknown and 0 or min(percent, 100) / 100
		local oldR, oldG, oldB = self.fill:GetVertexColor()   -- before the tint: where the colour fades from
		if changedState then Theme.Tint(self.fill, Theme.State(state).token) end
		if unknown then
			Motion.StopTween(self)   -- at once: an unknown value leaves no trace of the old one
			from, to = 0, 0
			drawWidth(0)
		else
			local r, g, b = Theme.Color(Theme.State(state).token)
			if previous and previous ~= "unknown" then
				fromR, fromG, fromB = oldR, oldG, oldB
			else
				fromR, fromG, fromB = r, g, b
			end
			from, to, toR, toG, toB = shown, fraction, r, g, b
			Motion.Tween(self, Motion.FAST, step, self)
		end
		if Widgets.Tooltip.Owner() == self then
			if tooltip then Widgets.Tooltip.Show(self, tooltip, opts.anchor or "TOP") else Widgets.Tooltip.Hide() end
		end
	end
	function bar:GetState() return self.state end
	function bar:GetPercent() return self.percent end
	function bar:SetTrackShown(trackShown) track:SetShown(trackShown) end

	bar:SetScript("OnSizeChanged", function()
		drawWidth(shown)
		layoutTicks()
	end)
	bar:EnableMouse(true)
	Widgets.Tooltip.Attach(bar, function(self) return self.tooltip end, opts.anchor or "TOP")
	if opts.thresholds then bar:SetThresholds(opts.thresholds[1], opts.thresholds[2]) end
	bar:Set(nil, "unknown")
	return bar
end
