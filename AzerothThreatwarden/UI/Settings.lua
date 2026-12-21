-- Settings: the pages of the Settings window (UI/SettingsWindow.lua, M11.1c) and of the panel of the game's own
-- Settings window (SPEC-03 §4.4, §4.10 and §5, docs/specs/ui-style.md §2, §3 and §3.10). Lua 5.1; no game API is named
-- here (ARC-02): CreateFrame and Core/Compat.lua.
-- Adapted from Azeroth Accord (UI/Settings.lua and the panel of UI/SettingsModel.lua), same owner, GPL-3.0 (ADR 0012).
-- Changes: the cards are Threatwarden's own (Appearance, Language, Profile while the `profiles` switch is on (SPEC-07
-- §4.6), Window, Combat view while zero-clutter is on (SPEC-03 §7.7: it takes over *When the window shows* from the
-- Monitor card), Monitor while the `monitor` switch is on,
-- Alerts while the `alerts` switch is on (SPEC-04 §4.2, its Coach switch with `coach`), Signals, Crowd control
-- announcement while the `ccannounce` switch is on (SPEC-12 §1.8), Advice while the `classadvice` and `coach` switches are on (SPEC-04 §9.7), Recording while the
-- `recording` switch is on (SPEC-05 §3.6), Heatmap while the `heatmap` switch is on (SPEC-07 §3.5), Vigilwarden while the
-- `vigilwarden` switch is on (SPEC-11 §3.3), Reset; every control a card can disable is registered with View.Disables
-- (SPEC-11 §3.6);
-- Appearance has Colours and Marks while the `accessibility` switch is on (SPEC-07 §5.4)); no model file, because every
-- value
-- is a path of Core/Config.lua; the cards follow the width they get, in two columns where both are at least COLUMN_MIN
-- wide, and a row puts its control under its label where they do not fit side by side; the scale is saved when the
-- slider is released.
--
-- Every control writes through Config:Set and the change applies at once through CONFIG_CHANGED (Theme, Motion,
-- Window, Launcher listen to it). Two exceptions, said on the card: the font is complete after the game restarts, and
-- the language after /reload.
--
--   Settings.Build(parent, opts) -> view   a page selector (Settings, Info) and the pages; one builder for the Settings
--                                          window and for the game's panel. opts.onPage(id): the player chose a page.
--                                          view.pager, view:ShowPage(id), view:Layout(), view:Refresh(); the controls of
--                                          the Settings page are fields of view.settings, the parts of Info of view.info.
--   Settings.AddPage(id, def)              another page: def = { labelKey, order, build(holder, view) -> page }, where
--                                          page has :Layout(width) (UI/About.lua adds "about").
--   Settings.RegisterPanel()               adds the panel to the game's Settings window (once); false when the client
--                                          has none.
--
-- Bus: emits SETTINGS_CHANGED(key) after the player changes an option; listens CONFIG_LOADED, CONFIG_CHANGED,
-- THEME_CHANGED, DEMO_CHANGED, ENTERING_WORLD, PROFILE_CHANGED, PROFILE_ROLE_READ, RAID_FRAMES_READ,
-- ABILITY_BOOK_CHANGED; with the pool alert's group, registered when it is first built, COMBAT_STARTED, COMBAT_ENDED and
-- POOL_WINDOW_CHANGED (its two buttons); with the Recording card, SESSIONS_CHANGED, SESSION_STARTED and SESSION_ENDED;
-- with the Combat view card, registered when it is first built so that they run after Data/Clutter.lua's, COMBAT_STARTED, COMBAT_ENDED, GROUP_CHANGED, PROFILE_ROLE_READ and CLUTTER_CHANGED; with the call
-- icons of the Plateswarden card, CALL_ICONS_WHY_CHANGED; ENTERING_WORLD (the game's own threat warning is read again)
-- to repaint the pages on screen.
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local View = {}
ns.Settings, ns.modules.Settings = View, View

local L, Widgets, Theme, Compat, Assets = ns.L, ns.Widgets, ns.Theme, ns.Compat, ns.Assets
local ipairs, type, max, min, floor = ipairs, type, math.max, math.min, math.floor

View.PAGE_WIDTH = 520        -- the widest a column of cards gets in two columns, and the width of a view with none
View.COLUMN_MIN = 340        -- the narrowest column of two (M11.1c): every card fits it in every language
View.CARD_PAD = 20           -- inside a card
View.CARD_GAP = 12           -- between cards
View.PAGER_HEIGHT = 44       -- the page selector
View.WHEEL_STEP = 40
View.CONFIRM_SECONDS = 8     -- how long "Click again to reset" waits
View.instances = {}          -- every view built (the window's tab, the game's panel): repainted together
View.pages = {}              -- { id, labelKey, order, build } in order

local function config() return ns.Config end
local function get(path) return config() and config():Get(path) end
local function monitorOn() return ns.Features ~= nil and ns.Features.On("monitor") end
local function alertsOn() return ns.Features ~= nil and ns.Features.On("alerts") end
local function coachOn() return ns.Features ~= nil and ns.Features.On("coach") end
local function adviceOn() return ns.Features ~= nil and ns.Features.On("classadvice") and ns.AbilityBook ~= nil end
local function signalsOn() return ns.Features ~= nil and ns.Features.On("rolesignals") end
-- Is the time to pull worked out (the switch, and the player's own on the Features page, M23.4)?
local function pullOn()
	if ns.MobRisk ~= nil then return ns.MobRisk.TimeToPullOn() end
	return ns.Features ~= nil and ns.Features.On("timetopull")
end
local function platesOn() return ns.Features ~= nil and ns.Features.On("plates") and ns.Plates ~= nil end
local function vigilOn() return ns.Features ~= nil and ns.Features.On("vigilwarden") and ns.Vigil ~= nil end
local function recordingOn() return ns.Features ~= nil and ns.Features.On("recording") end
local function focusOn() return ns.Features ~= nil and ns.Features.On("multitarget") end
local function heatmapOn() return ns.Features ~= nil and ns.Features.On("heatmap") end
local function announceOn() return ns.Features ~= nil and ns.Features.On("ccannounce") and ns.ControlNotice ~= nil end
local function accessibilityOn() return ns.Features ~= nil and ns.Features.On("accessibility") end
-- the Profile card: the `profiles` switch was on at login (Data/Profiles.lua registered its events)
local function profilesOn() return ns.Profiles ~= nil and ns.Profiles.Enabled() end
-- the Combat view card: the `zeroclutter` switch was on at login (Data/Clutter.lua registered its events)
local function clutterOn() return monitorOn() and ns.Clutter ~= nil and ns.Clutter.Enabled() end

---------------------------------------------------------------------------------------------------------------------
-- Cards and rows (also used by UI/About.lua)
---------------------------------------------------------------------------------------------------------------------
-- A card whose items stack from the top. card:Add(region, gap, opts): `region` goes `gap` points under the previous one;
-- opts.stretch gives it the card's inner width (texts and rows), opts.indent moves it right. card:Layout(width) places
-- them (hidden ones take no room) and sets the card's size.
function View.StackCard(page)
	local c = Widgets.Card(page, { width = View.PAGE_WIDTH, height = 100 })
	c.items = {}
	function c:Add(region, gap, opts)
		opts = opts or {}
		self.items[#self.items + 1] = { region = region, gap = gap or 8, stretch = opts.stretch }
		return region
	end
	function c:Layout(width)
		local pad = View.CARD_PAD
		local inner = width - 2 * pad
		self:SetWidth(width)
		local y, first = pad, true
		for _, it in ipairs(self.items) do
			local r = it.region
			if r:IsShown() then
				if not first then y = y + it.gap end
				first = false
				if it.stretch then r:SetWidth(inner) end
				if r.Reflow then r:Reflow(inner) end
				r:ClearAllPoints()
				r:SetPoint("TOPLEFT", self, "TOPLEFT", pad, -y)
				local h
				if r:GetObjectType() == "FontString" then h = r:GetStringHeight() else h = r:GetHeight() end
				y = y + (h or 0)
			end
		end
		self:SetHeight(y + pad)
		return self:GetHeight()
	end
	return c
end

-- A wrapping text of a card, in font `font` and colour `token`.
function View.CardText(card, font, token, str, gap)
	local fs = Widgets.Text(card, font or "Body", token or "text-2", "LEFT")
	fs:SetWordWrap(true)
	fs:SetText(str or "")
	return card:Add(fs, gap, { stretch = true })
end

-- 1 or 2: the columns a page takes at `width`.
function View.Columns(width)
	return width >= 2 * View.COLUMN_MIN + View.CARD_GAP and 2 or 1
end

-- The widest the cards of a page get: two columns of PAGE_WIDTH.
function View.MaxWidth() return 2 * View.PAGE_WIDTH + View.CARD_GAP end

-- Where the second column starts: the index of its first card, so that the two are as even as the order allows (the
-- cards are read down the first column, then down the second).
local function splitAt(cards)
	local total = 0
	for _, card in ipairs(cards) do total = total + card:GetHeight() + View.CARD_GAP end
	local first, best, left = 2, nil, 0
	for i = 1, #cards - 1 do
		left = left + cards[i]:GetHeight() + View.CARD_GAP
		local taller = max(left, total - left)
		if not best or taller < best then first, best = i + 1, taller end
	end
	return first
end

-- A scrolling page of cards inside `holder`: returns the page, { frame, scroll, cards = {} } with :Layout(width). The
-- cards stack in one column; with opts.columns (the pages of Settings) in two where there is room (View.Columns), where a
-- card with `.span` takes the whole width, above them. The cards keep their column until the width or the cards on
-- screen change.
function View.Column(holder, opts)
	local two = opts ~= nil and opts.columns == true
	local scroll = CreateFrame("ScrollFrame", nil, holder)
	scroll:SetAllPoints(holder)
	local frame = CreateFrame("Frame", nil, scroll)
	frame:SetSize(View.PAGE_WIDTH, 100)
	scroll:SetScrollChild(frame)
	scroll:EnableMouseWheel(true)
	local page = { frame = frame, scroll = scroll, cards = {}, height = 0 }
	local function range() return max(0, page.height - (scroll:GetHeight() or 0)) end
	scroll:SetScript("OnMouseWheel", function(self, delta)
		self:SetVerticalScroll(min(range(), max(0, (self:GetVerticalScroll() or 0) - delta * View.WHEEL_STEP)))
	end)
	local function put(card, x, y)
		card:ClearAllPoints()
		card:SetPoint("TOPLEFT", page.frame, "TOPLEFT", x, -y)
		card.x, card.y = x, y
		return y + card:GetHeight() + View.CARD_GAP
	end
	function page:Layout(width)
		local columns = two and View.Columns(width) or 1
		local column = columns == 2 and floor((width - View.CARD_GAP) / 2) or width
		local y, rest, key = 0, {}, columns .. ":" .. column
		for i, card in ipairs(self.cards) do
			if card:IsShown() then
				if card.span then
					card:Layout(width)
					y = put(card, 0, y)
					key = key .. ":+" .. i
				else
					card:Layout(column)
					rest[#rest + 1] = card
					key = key .. ":" .. i
				end
			end
		end
		self.columns = columns
		local bottom
		if columns == 2 and #rest > 1 then
			if self.splitKey ~= key then self.splitKey, self.split = key, splitAt(rest) end
			local left, right = y, y
			for i, card in ipairs(rest) do
				if i < self.split then left = put(card, 0, left)
				else right = put(card, column + View.CARD_GAP, right) end
			end
			bottom = max(left, right)
		else
			for _, card in ipairs(rest) do y = put(card, 0, y) end
			bottom = y
		end
		self.height = max(1, bottom - View.CARD_GAP + 8)
		self.frame:SetSize(width, self.height)
		if (self.scroll:GetVerticalScroll() or 0) > range() then self.scroll:SetVerticalScroll(range()) end
	end
	-- Scrolls so that `card` starts at the top (or as near as the end of the page allows).
	function page:ScrollTo(card)
		self.scroll:SetVerticalScroll(min(range(), card.y or 0))
	end
	-- Scrolls only as far as needed to show `region` (a row placed inside `card`) with `margin` points around it (the
	-- keyboard of the Features page, M23.3b).
	function page:Reveal(card, region, margin)
		margin = margin or 0
		local down = select(5, region:GetPoint(1)) or 0
		local top = (card.y or 0) - down - margin
		local bottom = top + (region:GetHeight() or 0) + 2 * margin
		local seen, now = self.scroll:GetHeight() or 0, self.scroll:GetVerticalScroll() or 0
		if top < now then now = top elseif bottom > now + seen then now = bottom - seen end
		self.scroll:SetVerticalScroll(min(range(), max(0, now)))
	end
	return page
end

-- A line with a label at the left and `control` at the right. Where they do not fit side by side the control goes
-- under the label (row.stacked); a switch stays at the right and the label wraps beside it.
local SMALL_CONTROL = 60
local function controlRow(card, label, control, height)
	height = height or 32
	local row = CreateFrame("Frame", nil, card)
	row:SetHeight(height)
	control:SetParent(row)
	control:ClearAllPoints()
	control:SetPoint("RIGHT", row, "RIGHT", 0, 0)
	row.label = Widgets.Text(row, "BodyMedium", "text-1", "LEFT")
	row.label:SetWordWrap(true)
	row.label:SetPoint("LEFT", row, "LEFT", 0, 0)
	row.label:SetPoint("RIGHT", control, "LEFT", -12, 0)
	row.label:SetText(label)
	row.control = control
	function row:Reflow(inner)
		if control.Reflow then control:Reflow(inner) end   -- its width in this card, before the two are compared
		local text, small = self.label, control:GetWidth() <= SMALL_CONTROL
		text:ClearAllPoints()
		text:SetWidth(0)   -- the width the words ask for
		local stacked = not small and text:GetStringWidth() + 12 + control:GetWidth() > inner
		control:ClearAllPoints()
		if stacked then
			text:SetWidth(inner)
			text:SetPoint("TOPLEFT", self, "TOPLEFT", 0, 0)
			local above = text:GetStringHeight() + 4
			control:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -above)
			self:SetHeight(above + control:GetHeight())
		else
			control:SetPoint("RIGHT", self, "RIGHT", 0, 0)
			text:SetWidth(inner - 12 - control:GetWidth())
			text:SetPoint("LEFT", self, "LEFT", 0, 0)
			self:SetHeight(max(height, text:GetStringHeight() + 8))
		end
		self.stacked = stacked
	end
	return row
end

-- A pill selector of a card: its segments go on more rows where the card is narrow.
local function pills(card, items, onSelect)
	return Widgets.Segmented(card, items, onSelect, { wrap = true })
end

---------------------------------------------------------------------------------------------------------------------
-- The controls that can be disabled (SPEC-11 §3.6)
---------------------------------------------------------------------------------------------------------------------
-- Every card registers here each control it may disable; the core says nothing more about it. While the pointer is on a
-- disabled one (or its row) the field OnDisabledHover(id) answers the reason to show, or nil: the core leaves it nil,
-- only Vigilwarden fills it.
View.OnDisabledHover = nil
View.controls = {}           -- { id, control, row } in the order they were registered, one per view that was built

-- Whether `control` is disabled now: a switch or a button, a segmented pill, a slider box, or a list with a row that
-- cannot be chosen.
function View.IsOff(control)
	if control.slider then return not control.slider:IsEnabled() end
	if control.buttons then return control.enabled == false end
	if control.rows then
		for _, choice in ipairs(control.choices) do
			if choice.disabled then return true end
		end
		return false
	end
	return not control:IsEnabled()
end

-- `id` names the control for the reasons; `row` (optional) is the line it sits in, `label` (optional) its name when
-- there is no row and it is not a button.
function View.Disables(id, control, row, label)
	View.controls[#View.controls + 1] = { id = id, control = control, row = row }
	local function tip(frame)
		local hook = View.OnDisabledHover
		if not hook then return nil end
		local name
		if control.rows then
			local choice = frame.choice
			if not (choice and choice.disabled) then return nil end
			name = choice.text
		else
			if not View.IsOff(control) then return nil end
			name = label or (row and row.label:GetText()) or (control.GetLabel and control:GetLabel())
		end
		local why = hook(id)
		if not why then return nil end
		return { name, why }
	end
	local function listen(frame)
		if frame.SetMotionScriptsWhileDisabled then frame:SetMotionScriptsWhileDisabled(true) end
		if frame.EnableMouse then frame:EnableMouse(true) end
		Widgets.Tooltip.Attach(frame, tip, "TOP")
	end
	if control.rows then
		for _, b in ipairs(control.rows) do listen(b) end
		return
	end
	listen(control)
	if control.slider then listen(control.slider) end
	if control.buttons then
		for _, b in pairs(control.buttons) do listen(b) end
	end
	if row then listen(row) end
end

---------------------------------------------------------------------------------------------------------------------
-- Writing a setting
---------------------------------------------------------------------------------------------------------------------
-- The line at the foot of a card: what happened, in `token` ("warn" for a refusal, "text-2" for news).
local function say(card, text, token)
	card.status:SetText(text or "")
	Theme.Text(card.status, token or "text-2")
end

-- The reason of a refused write is a word of the code, never shown: only read-only has words of its own.
local function notSaved(why)
	return L[why == "read-only" and "SET_NOT_SAVED_READ_ONLY" or "SET_NOT_SAVED"]
end

-- Says how a write went, tells the others and puts the page back to the stored values. Returns ok.
local function wrote(view, card, key, ok, why)
	if ok then
		say(card, "")
		if ns.Bus then ns.Bus.Emit("SETTINGS_CHANGED", key) end
	else
		say(card, notSaved(why), "warn")
	end
	view:Refresh()
	return ok
end

-- Writes `path` and says why when it is refused. Returns ok.
local function write(view, card, path, value)
	if view.refreshing then return true end
	return wrote(view, card, path, config():Set(path, value))
end

local function statusLine(card)
	card.status = View.CardText(card, "Small", "warn", "", 8)
	card.status:Hide()
	return card.status
end

-- Also for UI/FeaturesPage.lua, which writes through the same rules: the line of a card, how a write went, and the row of
-- a label and its control.
View.StatusLine, View.Say, View.NotSaved, View.ControlRow = statusLine, say, notSaved, controlRow

---------------------------------------------------------------------------------------------------------------------
-- The cards
---------------------------------------------------------------------------------------------------------------------
local function switch(view, card, path, label, invert)
	local sw = Widgets.Switch(card, { onChange = function(on)
		if invert then on = not on end
		write(view, card, path, on)
	end })
	return card:Add(controlRow(card, label, sw), 8, { stretch = true })
end

local function segment(view, card, path, label, items)
	local seg = pills(card, items, function(id) write(view, card, path, id) end)
	return card:Add(controlRow(card, label, seg), 8, { stretch = true })
end

-- *Colours* (the three palettes, with the four state badges as they look) and *Marks* (SPEC-07 §5.4).
local function buildAccessibility(view, f, card)
	local function choice(path, field, label, ids, prefix)
		View.CardText(card, "BodyMedium", "text-1", L[label], 12)
		local items = {}
		for i, id in ipairs(ids) do items[i] = { id = id, text = L[prefix .. id:upper()] } end
		f[field] = pills(card, items, function(id) write(view, card, path, id) end)
		card:Add(f[field], 8)
	end
	choice("account.settings.palette", "palette", "SET_COLOURS", ns.Config.PALETTES, "PALETTE_")
	local preview = CreateFrame("Frame", nil, card)
	preview:SetHeight(Widgets.BADGE_HEIGHT_LARGE)
	preview.badges = {}
	local x = 0
	for i, id in ipairs(Theme.STATE_ORDER) do
		local badge = Widgets.StateBadge(preview, { large = true, state = id })
		badge:SetPoint("LEFT", preview, "LEFT", x, 0)
		x = x + badge:GetWidth() + 6
		preview.badges[i] = badge
	end
	preview:SetWidth(x)
	-- the badges go on a second row where the card is narrow
	function preview:Reflow(inner)
		local at, line, widest, height = 0, 0, 0, Widgets.BADGE_HEIGHT_LARGE
		for _, badge in ipairs(self.badges) do
			if at > 0 and at + badge:GetWidth() > inner then at, line = 0, line + 1 end
			badge:ClearAllPoints()
			badge:SetPoint("TOPLEFT", self, "TOPLEFT", at, -line * (height + 6))
			at = at + badge:GetWidth() + 6
			widest = max(widest, at - 6)
		end
		self:SetSize(widest, height + line * (height + 6))
	end
	f.palettePreview = card:Add(preview, 8)
	View.CardText(card, "Small", "text-3", L["SET_COLOURS_NOTE"], 4)
	choice("account.settings.marks", "marks", "SET_MARKS", ns.Config.MARKS, "MARK_MODE_")
	View.CardText(card, "Small", "text-3", L["SET_MARKS_NOTE"], 4)
end

local function buildAppearance(view, f, page)
	local card = View.StackCard(page.frame)
	View.CardText(card, "H2", "text-1", L["SET_APPEARANCE"], 0)
	local themes = {}
	for i, id in ipairs(Theme.List()) do themes[i] = { id = id, text = L["THEME_" .. id:upper()] } end
	f.theme = segment(view, card, "account.settings.theme", L["SET_THEME"], themes)
	-- the colour of what is on (ADR 0032)
	f.activeColour = segment(view, card, "account.settings.activeColour", L["SET_ACTIVE"],
		{ { id = "theme", text = L["ACTIVE_THEME"] }, { id = "teal", text = L["ACTIVE_TEAL"] } })
	View.CardText(card, "Small", "text-3", L["SET_ACTIVE_NOTE"], 2)
	if accessibilityOn() then buildAccessibility(view, f, card) end
	f.effects = switch(view, card, "account.settings.effects", L["SET_EFFECTS"])
	View.CardText(card, "Small", "text-3", L["SET_EFFECTS_NOTE"], 2)
	f.animations = switch(view, card, "account.settings.animations", L["SET_ANIMATIONS"])
	f.font = segment(view, card, "account.settings.font", L["SET_FONT"],
		{ { id = "addon", text = L["SET_FONT_ADDON"] }, { id = "game", text = L["SET_FONT_GAME"] } })
	f.fontNote = View.CardText(card, "Small", "text-3", L["SET_FONT_NOTE"], 2)
	statusLine(card)
	return card
end

-- The rows of the *Language* list (SPEC-08 §11.2, M19.2): Automatic, then each language in its own name and its own
-- font; a language whose font does not load on this client (SPEC-09 Q117) shows its English name, cannot be chosen and
-- says why. Returns the rows and whether one of them cannot be chosen.
View.LANGUAGE_ROWS = 8
local function languageChoices()
	local list, refused = {}, false
	for i, code in ipairs(ns.Config.LANGUAGES) do
		local row = { id = code }
		if code == "auto" then
			row.text = L["LANGUAGE_AUTO"]
		elseif ns.Locale.Usable(code) then
			row.text = ns.Locale.Name(code)
			row.font = Theme.LanguageFont(code, "Body")
		else
			row.text = ns.Locale.Text(code, "LANGUAGE_NAME_EN")
			row.disabled, row.note, refused = true, L["LANGUAGE_NO_FONT"], true
		end
		list[i] = row
	end
	return list, refused
end
View.LanguageChoices = languageChoices

local function buildLanguage(view, f, page)
	local card = View.StackCard(page.frame)
	View.CardText(card, "H2", "text-1", L["SET_LANGUAGE"], 0)
	local choices, refused = languageChoices()
	f.language = Widgets.ChoiceList(card, { rows = min(#choices, View.LANGUAGE_ROWS), rowHeight = 24,
		onSelect = function(id) write(view, card, "account.settings.language", id) end })
	f.language:SetChoices(choices)
	card:Add(f.language, 12, { stretch = true })
	View.Disables("language", f.language)
	-- the chosen language's machine mark, in that language and its font (LOC-08)
	f.languageMachine = View.CardText(card, "Small", "warn", "", 8)
	f.languageMachine:Hide()
	f.languageNote = View.CardText(card, "Small", "text-3", L["SET_LANGUAGE_NOTE"], 8)
	f.languageNoFont = View.CardText(card, "Small", "text-3", L["SET_LANGUAGE_NO_FONT_NOTE"], 4)
	f.languageNoFont:SetShown(refused)
	f.reload = Widgets.Button(card, { text = L["SET_RELOAD"], style = "primary", onClick = function() Compat.Reload() end })
	card:Add(f.reload, 12)
	View.Disables("reload", f.reload)
	statusLine(card)
	return card
end

-- A slider with its value at the right, saved when the thumb is released (a click or a key saves at once).
-- opts: min, max, step, format(v) -> text, commit(v), valueWidth (48). Returns the box: .slider, .value, .show(v), .dragging.
local function sliderBox(card, opts)
	local box = CreateFrame("Frame", nil, card)
	box:SetSize(240, 24)
	box.value = Widgets.Text(box, "Mono", "text-1", "RIGHT")
	box.value:SetPoint("RIGHT", box, "RIGHT", 0, 0)
	box.value:SetWidth(opts.valueWidth or 48)
	local function show(v) box.value:SetText(opts.format(floor(v + 0.5))) end
	box.slider = Widgets.Slider(box, { min = opts.min, max = opts.max, step = opts.step, width = 180, value = opts.min,
		onChange = function(v, user)
			show(v)
			if user and not box.dragging then opts.commit(v) end
		end })
	box.slider:SetPoint("RIGHT", box.value, "LEFT", -8, 0)
	box.slider:HookScript("OnMouseDown", function() box.dragging = true end)
	box.slider:HookScript("OnMouseUp", function(self)
		box.dragging = false
		opts.commit(self:GetValue())
	end)
	box.show = show
	-- the stored value, unless the player is moving the thumb
	function box:Update(v)
		if self.dragging then return end
		self.slider:Set(v)
		show(v)
	end
	return box
end

-- The *Profile* card (SPEC-07 §4.6), only with the `profiles` switch on: the three profiles with their role icons,
-- where the active one comes from, *Follow my group role*, the role read, *Copy from…* and *Reset to preset* (both ask
-- twice), the note that the cards below write into the active profile, and why a switch waits.
local PROFILE_ICON = { tank = "role-tank", healer = "role-healer", damager = "role-dps" }
local function profileName(id) return L["ROLE_" .. tostring(id):upper()] end
View.ProfileName = profileName

local function buildProfile(view, f, page)
	local P = ns.Profiles
	local card = View.StackCard(page.frame)
	View.CardText(card, "H2", "text-1", L["PROFILE_TITLE"], 0)

	-- a switch, a copy or a reset: done, waiting (combat, demo) or refused (read-only)
	local function after(ok, why, done)
		if ok or why == "combat" or why == "demo" then
			say(card, done or "")
			if ns.Bus then ns.Bus.Emit("SETTINGS_CHANGED", "char.profile.active") end
		else
			say(card, notSaved(why), "warn")
		end
		view:Refresh()
	end

	local items = {}
	for i, id in ipairs(P.IDS) do items[i] = { id = id, text = Assets.IconText(PROFILE_ICON[id], 14) .. " " .. profileName(id) } end
	f.profile = pills(card, items, function(id)
		if view.refreshing then return end
		after(P.Switch(id, "manual"))
	end)
	card:Add(f.profile, 12)
	View.Disables("profile", f.profile, nil, L["PROFILE_TITLE"])
	f.profileSource = View.CardText(card, "Small", "text-2", "", 8)
	local auto = Widgets.Switch(card, { onChange = function(on)
		if view.refreshing then return end
		local ok, why = P.SetAuto(on)
		if ok and ns.Bus then ns.Bus.Emit("SETTINGS_CHANGED", "char.profile.auto") end
		if not ok then say(card, notSaved(why), "warn") else say(card, "") end
		view:Refresh()
	end })
	f.profileAuto = card:Add(controlRow(card, L["PROFILE_AUTO"], auto), 8, { stretch = true })
	View.Disables("profileAuto", auto, f.profileAuto)
	f.profileRole = View.CardText(card, "Small", "text-2", "", 2)

	-- *Copy from…*: a menu of the other two profiles, then a second click within CONFIRM_SECONDS copies
	local copyArmed = 0
	local function disarmCopy()
		copyArmed = copyArmed + 1
		f.profileCopy.from = nil
		f.profileCopy:SetLabel(L["PROFILE_COPY"])
	end
	f.profileCopy = Widgets.Button(card, { text = L["PROFILE_COPY"], style = "secondary", width = 300, onClick = function()
		local from = f.profileCopy.from
		if from then
			disarmCopy()
			local ok, why = P.CopyFrom(from)
			return after(ok, why, L["PROFILE_COPY_DONE"]:format(profileName(from)))
		end
		local choices = {}
		for _, id in ipairs(P.IDS) do
			if id ~= P.Active() then
				choices[#choices + 1] = { text = profileName(id), onClick = function()
					disarmCopy()
					f.profileCopy.from = id
					f.profileCopy:SetLabel(L["PROFILE_COPY_CONFIRM"]:format(profileName(id)))
					local mine = copyArmed
					Compat.After(View.CONFIRM_SECONDS, function() if mine == copyArmed then disarmCopy() end end)
				end }
			end
		end
		Widgets.Menu.Show(f.profileCopy, choices)
	end })
	card:Add(f.profileCopy, 12)
	View.Disables("profileCopy", f.profileCopy)

	-- *Reset to preset* asks twice too
	local resetArmed = 0
	local function disarmReset()
		resetArmed = resetArmed + 1
		f.profileReset.armed = false
		f.profileReset:SetLabel(L["PROFILE_RESET"])
	end
	f.profileReset = Widgets.Button(card, { text = L["PROFILE_RESET"], style = "secondary", width = 300, onClick = function()
		if not f.profileReset.armed then
			disarmReset()
			f.profileReset.armed = true
			f.profileReset:SetLabel(L["PROFILE_RESET_CONFIRM"])
			local mine = resetArmed
			Compat.After(View.CONFIRM_SECONDS, function() if mine == resetArmed then disarmReset() end end)
			return
		end
		disarmReset()
		local ok, why = P.ResetActive()
		after(ok, why, L["PROFILE_RESET_DONE"])
	end })
	card:Add(f.profileReset, 8)
	View.Disables("profileReset", f.profileReset)
	f.disarmProfile = function() disarmCopy(); disarmReset() end

	View.CardText(card, "Small", "text-3", L["PROFILE_NOTE"], 12)
	f.profileWait = View.CardText(card, "Small", "warn", "", 8)
	statusLine(card)
	return card
end

local function refreshProfile(f)
	local P = ns.Profiles
	local active = P.Active()
	if active then f.profile:Select(active) else f.profile:Clear() end
	local source = P.Source()
	f.profileSource:SetText(source and L["PROFILE_FROM_" .. source:upper()] or "")
	f.profileSource:SetShown(source ~= nil)
	f.profileAuto.control:SetOn(P.Auto(), true)
	local text
	if P.role then
		text = L["PROFILE_ROLE_DETECTED"]:format(L["ROLE_" .. P.role])
	elseif P.reason == "none" then
		text = L["PROFILE_ROLE_NONE"]:format(profileName(active or P.DEFAULT))
	elseif P.reason ~= "unread" then
		text = L["PROFILE_ROLE_UNREADABLE"]
	end
	f.profileRole:SetText(text or "")
	f.profileRole:SetShown(text ~= nil)
	local readOnly = config():IsReadOnly()
	local wait
	if readOnly then
		wait = L["PROFILE_READ_ONLY"]
	elseif P.pending then
		wait = L[P.pending.reason == "demo" and "PROFILE_PENDING_DEMO" or "PROFILE_PENDING"]
	end
	f.profileWait:SetText(wait or "")
	f.profileWait:SetShown(wait ~= nil)
	f.profile:SetEnabled(not readOnly)
	f.profileAuto.control:SetEnabled(not readOnly)
	f.profileCopy:SetEnabled(not readOnly and active ~= nil)
	f.profileReset:SetEnabled(not readOnly and active ~= nil)
end

local function buildWindowCard(view, f, page)
	local card = View.StackCard(page.frame)
	View.CardText(card, "H2", "text-1", L["SET_WINDOW"], 0)
	f.lock = switch(view, card, "char.ui.locked", L["SET_LOCK"])

	-- the scale is saved when the thumb is released: the window scales under the mouse
	local scale = ns.Config.SCALE
	local box = sliderBox(card, { min = scale.min * 100, max = scale.max * 100, step = scale.step * 100,
		format = function(v) return L["SET_PERCENT"]:format(v) end,
		commit = function(v) write(view, card, "char.ui.scale", v / 100) end })
	f.scale = card:Add(controlRow(card, L["SET_SCALE"], box), 8, { stretch = true })
	f.scaleBox = box

	if monitorOn() then
		f.autoHeight = switch(view, card, "char.ui.autoHeight", L["SET_AUTO_HEIGHT"])
		View.CardText(card, "Small", "text-3", L["SET_AUTO_HEIGHT_NOTE"], 2)
		local rows = ns.Config.ROWS
		f.maxRows = sliderBox(card, { min = rows.min, max = rows.max, step = 1, format = tostring,
			commit = function(v) write(view, card, "char.ui.maxRows", floor(v + 0.5)) end })
		card:Add(controlRow(card, L["SET_MAX_ROWS"], f.maxRows), 12, { stretch = true })
		View.CardText(card, "Small", "text-3", L["SET_MAX_ROWS_NOTE"], 2)
	end

	f.minimap = switch(view, card, "account.settings.minimap.hide", L["SET_MINIMAP"], true)
	f.resetWindow = Widgets.Button(card, { text = L["SET_RESET_WINDOW"], style = "secondary", onClick = function()
		local ok = ns.Window:Reset()
		say(card, L[ok and "CMD_RESET" or "CMD_READ_ONLY"], not ok and "warn" or nil)
		view:Refresh()
	end })
	card:Add(f.resetWindow, 12)
	statusLine(card)
	return card
end

local MONITOR = "account.settings.monitor."
local VIEW = "account.settings.view."
-- the order of *Show the window* on the Combat view card (SPEC-03 §7.7)
local VIEW_SHOW_ORDER = { "auto", "combat", "always", "manual" }

-- *Smart, now:* what the rules of `auto` do in the group and with the role of now (Clutter.Explain), in words.
local NOW_BAR = { solo = "VIEW_NOW_NO_BAR", reach = "VIEW_NOW_NO_BAR_REACH", ["raid-role"] = "VIEW_NOW_BAR_DANGER" }
local function smartNow()
	local info = ns.Clutter.Explain()
	if not info then return "" end
	local where
	if info.group ~= "raid" then
		where = L[info.group == "party" and "VIEW_NOW_PARTY" or "VIEW_NOW_SOLO"]
	elseif info.role then
		where = L["VIEW_NOW_RAID"]:format(L["ROLE_" .. info.role], L["CAT_DETECTED"])
	else
		where = L[info.roleReason == "none" and "VIEW_NOW_RAID_NO_ROLE" or "VIEW_NOW_RAID_UNREAD"]
	end
	local bar = ns.Clutter.FocusExists() and (NOW_BAR[info.focus or ""] or "VIEW_NOW_BAR") or "VIEW_NOW_BAR_OFF"
	local strip = "VIEW_NOW_STRIP_OFF"
	if ns.CoachStrip and ns.CoachStrip.Present() then
		strip = info.strip and "VIEW_NOW_STRIP_QUIET" or "VIEW_NOW_STRIP"
	end
	return L["VIEW_NOW"]:format(where, L[bar], L[strip])
end

-- The *Combat view* card (SPEC-03 §7.7), only with zero-clutter on: when the window shows itself (instead of the
-- segmented of the Monitor card), the delay before it closes, the minimal view, the pull bar and the Coach strip
-- (*Smart* or *Always*, kept in the active profile), and what the *Smart* rules do now. Every choice is saved at once;
-- in a fight what it takes away waits for the next one (ZC-04), and the card says so.
local function buildCombatView(view, f, page)
	local Limits = ns.Config.MONITOR.hideDelay
	local card = View.StackCard(page.frame)
	View.CardText(card, "H2", "text-1", L["SET_VIEW"], 0)

	local modes = {}
	for i, id in ipairs(VIEW_SHOW_ORDER) do modes[i] = { id = id, text = L["SHOW_" .. id:upper()] } end
	f.viewShow = Widgets.Select(card, { width = 220, rows = #modes, choices = modes,
		onSelect = function(id) write(view, card, MONITOR .. "show", id) end })
	card:Add(controlRow(card, L["SET_VIEW_SHOW"], f.viewShow), 12, { stretch = true })
	f.viewShowNote = View.CardText(card, "Small", "text-3", "", 2)

	f.hideDelay = sliderBox(card, { min = Limits.min, max = Limits.max, step = 1,
		format = function(v) return L["SET_SECONDS"]:format(v) end,
		commit = function(v) write(view, card, MONITOR .. "hideDelay", floor(v + 0.5)) end })
	local delayRow = card:Add(controlRow(card, L["SET_VIEW_DELAY"], f.hideDelay), 12, { stretch = true })
	View.Disables("hideDelay", f.hideDelay, delayRow)

	f.viewMinimal = switch(view, card, VIEW .. "minimal", L["SET_VIEW_MINIMAL"])
	View.CardText(card, "Small", "text-3", L["SET_VIEW_MINIMAL_NOTE"], 2)

	-- a part that does not exist now is dimmed, and a tooltip says why
	local function part(key, label, why)
		local items = {}
		for i, id in ipairs(ns.Config.VIEW_PARTS) do items[i] = { id = id, text = L["VIEW_PART_" .. id:upper()] } end
		local seg = pills(card, items, function(id) write(view, card, VIEW .. key, id) end)
		local row = card:Add(controlRow(card, label, seg), 12, { stretch = true })
		local function tip() if seg.missing then return L[why] end end
		row:EnableMouse(true)
		Widgets.Tooltip.Attach(row, tip, "TOP")
		for _, b in pairs(seg.buttons) do
			if b.SetMotionScriptsWhileDisabled then b:SetMotionScriptsWhileDisabled(true) end
			Widgets.Tooltip.Attach(b, tip, "TOP")
		end
		seg.row = row
		return seg
	end
	f.viewFocus = part("focus", L["SET_VIEW_FOCUS"], "CMD_FOCUS_OFF")
	f.viewStrip = part("strip", L["SET_VIEW_STRIP"], "VIEW_STRIP_OFF")
	-- after the tooltips of the pills above: with Vigilwarden its line is the only one (SPEC-11 §3.6, EX-05)
	View.Disables("viewFocus", f.viewFocus, f.viewFocus.row)
	View.Disables("viewStrip", f.viewStrip, f.viewStrip.row)
	f.viewNow = View.CardText(card, "Small", "text-2", "", 12)
	if profilesOn() then f.viewProfile = View.CardText(card, "Small", "text-3", L["SET_VIEW_PROFILE_NOTE"], 8) end
	f.viewWait = View.CardText(card, "Small", "warn", L["SET_VIEW_COMBAT"], 8)
	statusLine(card)

	-- what the card says follows the fight, the group and the role (registered once, after Data/Clutter.lua's)
	if ns.Bus and not View.listensClutter then
		View.listensClutter = true
		for _, event in ipairs({ "COMBAT_STARTED", "COMBAT_ENDED", "GROUP_CHANGED", "PROFILE_ROLE_READ",
			"CLUTTER_CHANGED" }) do
			ns.Bus.On(event, View.RefreshAll)
		end
	end
	return card
end

local function refreshCombatView(f)
	local defaults = ns.Config.MONITOR_DEFAULTS
	local show = get(MONITOR .. "show") or defaults.show
	f.viewShow:Select(show, true)
	f.viewShowNote:SetText(L["SET_VIEW_SHOW_NOTE_" .. show:upper()])
	f.hideDelay:Update(get(MONITOR .. "hideDelay") or defaults.hideDelay)
	local closes = show == "auto" or show == "combat"
	f.hideDelay.slider:SetEnabled(closes)
	f.hideDelay:SetAlpha(closes and 1 or 0.45)
	f.viewMinimal.control:SetOn(get(VIEW .. "minimal") == true, true)
	local function part(seg, key, exists)
		seg:Select(get(VIEW .. key) or ns.Config.VIEW_DEFAULTS[key])
		seg.missing = not exists
		seg:SetEnabled(exists)
	end
	part(f.viewFocus, "focus", ns.Clutter.FocusExists())
	part(f.viewStrip, "strip", ns.CoachStrip ~= nil and ns.CoachStrip.Present() == true)
	f.viewNow:SetText(smartNow())
	f.viewWait:SetShown(ns.Clutter.inCombat == true)
end

-- Moving one threshold pushes the other when they would come closer than the gap (Core/Config.lua).
local function setThresholds(view, card, warning, danger)
	if view.refreshing then return true end
	return wrote(view, card, MONITOR .. "thresholds", config():SetThresholds(warning, danger))
end

local function buildMonitor(view, f, page)
	local Limits = ns.Config.MONITOR
	local card = View.StackCard(page.frame)
	View.CardText(card, "H2", "text-1", L["SET_MONITOR"], 0)
	local function percent(v) return L["SET_PERCENT"]:format(v) end
	local function row(label, box, gap)
		return card:Add(controlRow(card, label, box), gap or 8, { stretch = true })
	end

	-- warning stops at the highest value that leaves danger room above it
	local top = Limits.danger.max - Limits.gap
	f.warning = sliderBox(card, { min = Limits.warning.min, max = top, step = 1, format = percent, commit = function(v)
		v = min(floor(v + 0.5), top)
		setThresholds(view, card, v, max(get(MONITOR .. "danger"), v + Limits.gap))
	end })
	row(L["SET_WARNING"], f.warning, 12)
	f.danger = sliderBox(card, { min = Limits.danger.min, max = Limits.danger.max, step = 1, format = percent,
		commit = function(v)
			v = floor(v + 0.5)
			setThresholds(view, card, min(get(MONITOR .. "warning"), v - Limits.gap), v)
		end })
	row(L["SET_DANGER"], f.danger)
	View.CardText(card, "Small", "text-3", L["SET_THRESHOLDS_NOTE"]:format(Limits.gap), 2)

	local function number(key, label, format, note)
		f[key] = sliderBox(card, { min = Limits[key].min, max = Limits[key].max, step = 1, format = format,
			commit = function(v) write(view, card, MONITOR .. key, floor(v + 0.5)) end })
		row(label, f[key], 12)
		View.CardText(card, "Small", "text-3", note, 2)
	end
	number("rate", L["SET_RATE"], function(v) return L["SET_HERTZ"]:format(v) end, L["SET_RATE_NOTE"])
	number("maxUnits", L["SET_MAX_UNITS"], tostring, L["SET_MAX_UNITS_NOTE"])

	-- with zero-clutter the Combat view card chooses when the window shows; *In combat only* is only there
	if not clutterOn() then
		View.CardText(card, "BodyMedium", "text-1", L["SET_SHOW"], 12)
		local modes = {}
		for _, id in ipairs(ns.Config.SHOW_MODES) do
			if id ~= "combat" then modes[#modes + 1] = { id = id, text = L["SHOW_" .. id:upper()] } end
		end
		f.show = pills(card, modes, function(id) write(view, card, MONITOR .. "show", id) end)
		card:Add(f.show, 8)
		View.CardText(card, "Small", "text-3", L["SET_SHOW_NOTE"]:format(ns.Window.AUTO_CLOSE), 8)
	end

	local orders = {}
	for i, id in ipairs(ns.Config.SORTS) do orders[i] = { id = id, text = L["SORT_" .. id:upper()] } end
	f.sort = Widgets.Select(card, { width = 200, rows = #orders, choices = orders,
		onSelect = function(id) write(view, card, MONITOR .. "sort", id) end })
	row(L["SET_SORT"], f.sort, 12)
	f.pinSelf = switch(view, card, MONITOR .. "pinSelf", L["SET_PIN_SELF"])
	f.follow = switch(view, card, MONITOR .. "followTargetOfTarget", L["SET_FOLLOW"])
	View.CardText(card, "Small", "text-3", L["SET_FOLLOW_NOTE"], 2)

	View.CardText(card, "Small", "text-2", L["SET_DEMO_NOTE"], 12)
	f.demo = Widgets.Button(card, { text = L["SET_DEMO_START"], style = "secondary", width = 200, onClick = function()
		ns.Demo.Toggle()
		view:Refresh()
	end })
	card:Add(f.demo, 8)
	statusLine(card)
	return card
end

local function refreshMonitor(f)
	for _, key in ipairs({ "warning", "danger", "rate", "maxUnits" }) do f[key]:Update(get(MONITOR .. key)) end
	if f.show then
		local show = get(MONITOR .. "show")
		f.show:Select(show == "combat" and "auto" or show)   -- as Window.ShowMode with zero-clutter off
	end
	f.sort:Select(get(MONITOR .. "sort"), true)
	f.pinSelf.control:SetOn(get(MONITOR .. "pinSelf") == true, true)
	f.follow.control:SetOn(get(MONITOR .. "followTargetOfTarget") == true, true)
	f.demo:SetLabel(L[ns.Demo.IsActive() and "SET_DEMO_STOP" or "SET_DEMO_START"])
end

local MOBS = "account.settings.mobs."

-- The *Dungeon Focus* card (SPEC-07 §2.6), only with the `multitarget` switch on.
local function buildFocus(view, f, page)
	local Limits = ns.Config.MOBS.max
	local card = View.StackCard(page.frame)
	View.CardText(card, "H2", "text-1", L["SET_FOCUS"], 0)
	f.mobsEnabled = switch(view, card, MOBS .. "enabled", L["SET_FOCUS_ENABLED"])
	View.CardText(card, "Small", "text-3", L["SET_FOCUS_NOTE"], 2)
	f.mobsMax = sliderBox(card, { min = Limits.min, max = Limits.max, step = 1, format = tostring,
		commit = function(v) write(view, card, MOBS .. "max", floor(v + 0.5)) end })
	card:Add(controlRow(card, L["SET_FOCUS_MAX"], f.mobsMax), 12, { stretch = true })
	View.CardText(card, "Small", "text-3", L["SET_FOCUS_MAX_NOTE"], 2)
	f.mobsNameplates = switch(view, card, MOBS .. "nameplates", L["SET_FOCUS_NAMEPLATES"])
	View.CardText(card, "Small", "text-3", L["SET_FOCUS_NAMEPLATES_NOTE"], 2)
	if monitorOn() and ns.PreAggro and ns.PreAggro.On() then
		-- the line before a pull (SPEC-07 §9.6), only with the `preaggro` switch
		f.mobsPreAggro = switch(view, card, MOBS .. "preAggro", L["SET_FOCUS_PREAGGRO"])
		View.CardText(card, "Small", "text-3", L["SET_FOCUS_PREAGGRO_NOTE"], 2)
	end
	if monitorOn() then
		-- the mob window and its own *Auto height* (SPEC-07 §2.10), per character
		f.mobWindow = switch(view, card, "char.ui.mobs.window", L["SET_MOBWINDOW"])
		View.CardText(card, "Small", "text-3", L["SET_MOBWINDOW_NOTE"], 2)
		f.mobWindowAuto = switch(view, card, "char.ui.mobs.autoHeight", L["SET_MOBWINDOW_AUTO"])
		View.Disables("mobWindowAuto", f.mobWindowAuto.control, f.mobWindowAuto)
		View.CardText(card, "Small", "text-3", L["SET_MOBWINDOW_AUTO_NOTE"], 2)
	end
	statusLine(card)
	return card
end

local function refreshFocus(f)
	local defaults = ns.Config.MOBS_DEFAULTS
	local function value(key)
		local v = get(MOBS .. key)
		if v == nil then v = defaults[key] end
		return v
	end
	f.mobsEnabled.control:SetOn(value("enabled") == true, true)
	f.mobsMax:Update(value("max"))
	f.mobsNameplates.control:SetOn(value("nameplates") == true, true)
	if f.mobsPreAggro then f.mobsPreAggro.control:SetOn(value("preAggro") == true, true) end
	if f.mobWindow then
		local on = get("char.ui.mobs.window") == true
		f.mobWindow.control:SetOn(on, true)
		f.mobWindowAuto.control:SetOn(get("char.ui.mobs.autoHeight") ~= false, true)
		f.mobWindowAuto.control:SetEnabled(on)
	end
end

local HEAT = "account.settings.heatmap."

-- The *Heatmap* card (SPEC-07 §3.5), only with the `heatmap` switch on: the heat of the monitor rows, the marks over
-- the game's raid frames with their risk said, and under them what the overlay found (UI/RaidOverlay.lua).
local function buildHeatmap(view, f, page)
	local card = View.StackCard(page.frame)
	View.CardText(card, "H2", "text-1", L["HEATMAP_TITLE"], 0)
	f.heatRows = switch(view, card, HEAT .. "rows", L["HEATMAP_ROWS"])
	View.CardText(card, "Small", "text-3", L["HEATMAP_ROWS_NOTE"], 2)
	f.heatRaid = switch(view, card, HEAT .. "raidFrames", L["HEATMAP_RAID"])
	View.CardText(card, "Small", "text-3", L["HEATMAP_RAID_NOTE"], 2)
	f.heatFound = View.CardText(card, "Small", "text-2", "", 8)
	f.heatFound:Hide()
	f.heatSuspended = View.CardText(card, "Small", "warn", L["HEATMAP_RAID_SUSPENDED"], 4)
	f.heatSuspended:Hide()
	statusLine(card)
	return card
end

local function refreshHeatmap(f)
	local defaults = ns.Config.HEATMAP_DEFAULTS
	local function value(key)
		local v = get(HEAT .. key)
		if type(v) ~= "boolean" then v = defaults[key] end
		return v
	end
	f.heatRows.control:SetOn(value("rows") == true, true)
	f.heatRaid.control:SetOn(value("raidFrames") == true, true)
	local Overlay = ns.RaidOverlay
	local key, count
	if Overlay then key, count = Overlay.Status() end
	local text = key and L[key] or ""
	if count then text = text:format(count) end
	f.heatFound:SetText(text)
	f.heatFound:SetShown(text ~= "")
	f.heatSuspended:SetShown(Overlay ~= nil and Overlay.Active() and Overlay.suspended == true)
end

local ALERTS = "account.settings.alerts."

-- The *Alerts* card (SPEC-04 §4.2): the channels stay on screen but inactive while the alerts are off; the Coach's
-- switch is there with the `coach` switch, *Alerts about other mobs* with the `multitarget` switch. The thresholds are the monitor's, in one place: the card says them and links
-- to that card. The note about the game's own threat warning shows only while the client says it is on (ALR-03).
local function buildAlerts(view, f, page)
	local Limits = ns.Config.ALERTS.cooldown
	local card = View.StackCard(page.frame)
	View.CardText(card, "H2", "text-1", L["SET_ALERTS"], 0)
	f.alertsEnabled = switch(view, card, ALERTS .. "enabled", L["SET_ALERTS_ENABLED"])
	f.alertsWindow = switch(view, card, ALERTS .. "window", L["SET_ALERTS_WINDOW"])
	f.alertsVisual = switch(view, card, ALERTS .. "visual", L["SET_ALERTS_VISUAL"])
	f.alertsSound = switch(view, card, ALERTS .. "sound", L["SET_ALERTS_SOUND"])
	for _, key in ipairs({ "alertsWindow", "alertsVisual", "alertsSound" }) do
		View.Disables(key, f[key].control, f[key])
	end
	View.CardText(card, "Small", "text-3", L["SET_ALERTS_SOUND_NOTE"], 2)
	f.cooldown = sliderBox(card, { min = Limits.min, max = Limits.max, step = 1,
		format = function(v) return L["SET_SECONDS"]:format(v) end,
		commit = function(v) write(view, card, ALERTS .. "cooldown", floor(v + 0.5)) end })
	card:Add(controlRow(card, L["SET_ALERTS_COOLDOWN"], f.cooldown), 12, { stretch = true })
	View.CardText(card, "Small", "text-3", L["SET_ALERTS_COOLDOWN_NOTE"], 2)

	View.CardText(card, "BodyMedium", "text-1", L["SET_ALERTS_OTHERS"], 12)
	local choices = {}
	for i, id in ipairs(ns.Config.ALERT_OTHERS) do choices[i] = { id = id, text = L["SET_OTHERS_" .. id:upper()] } end
	f.others = pills(card, choices, function(id) write(view, card, ALERTS .. "others", id) end)
	card:Add(f.others, 8)
	f.alertsPet = switch(view, card, ALERTS .. "pet", L["SET_ALERTS_PET"])
	if focusOn() then
		-- the setting says the opposite: "only the target" off is "about other mobs" on (SPEC-07 §2.6)
		f.alertsMobs = switch(view, card, ALERTS .. "onlyTarget", L["SET_ALERTS_MOBS"], true)
		View.Disables("alertsMobs", f.alertsMobs.control, f.alertsMobs)
		View.CardText(card, "Small", "text-3", L["SET_ALERTS_MOBS_NOTE"], 2)
	end

	f.thresholds = View.CardText(card, "Small", "text-2", "", 12)
	if f.monitorCard then
		f.toMonitor = Widgets.Button(card, { text = L["SET_ALERTS_TO_MONITOR"], style = "secondary", width = 240,
			onClick = function() page:ScrollTo(f.monitorCard) end })
		card:Add(f.toMonitor, 8)
	end
	f.native = View.CardText(card, "Small", "warn", L["SET_ALERTS_NATIVE"], 12)
	f.native:Hide()
	if coachOn() then f.coach = switch(view, card, "account.settings.coach.enabled", L["SET_COACH"]) end
	statusLine(card)
	return card
end

local function refreshAlerts(f)
	local enabled = get(ALERTS .. "enabled") ~= false
	f.alertsEnabled.control:SetOn(enabled, true)
	for _, key in ipairs({ "window", "visual", "sound" }) do
		local row = f["alerts" .. key:sub(1, 1):upper() .. key:sub(2)]
		row.control:SetOn(get(ALERTS .. key) == true, true)
		row.control:SetEnabled(enabled)
	end
	f.cooldown:Update(get(ALERTS .. "cooldown") or ns.Config.ALERTS_DEFAULTS.cooldown)
	f.others:Select(get(ALERTS .. "others") or ns.Config.ALERTS_DEFAULTS.others)
	f.alertsPet.control:SetOn(get(ALERTS .. "pet") == true, true)
	if f.alertsMobs then
		f.alertsMobs.control:SetOn(get(ALERTS .. "onlyTarget") == false, true)
		f.alertsMobs.control:SetEnabled(enabled)
	end
	local defaults = ns.Config.MONITOR_DEFAULTS
	f.thresholds:SetText(L["SET_ALERTS_THRESHOLDS"]:format(get(MONITOR .. "warning") or defaults.warning,
		get(MONITOR .. "danger") or defaults.danger))
	f.native:SetShown(Compat.ThreatWarningEnabled() == true)
	if f.coach then f.coach.control:SetOn(get("account.settings.coach.enabled") ~= false, true) end
end

local PLATES = "account.settings.plates."
local GLOSSARY_ICON, GLOSSARY_GAP, GLOSSARY_COLUMN_GAP, GLOSSARY_ROW = 14, 6, 12, 18
local CALL_WHY = { ["no-tank"] = "PLATES_CALL_WHY_NO_TANK", ["no-identity"] = "PLATES_CALL_WHY_IDENTITY" }

-- The glossary of the call icons (SPEC-10 §16.9): every icon of Data/CallIcons.lua, in its order, in its colour, with
-- its name in the language on screen, in as many columns as the card has room for.
local function glossary(card)
	local holder = CreateFrame("Frame", nil, card)
	holder:SetHeight(GLOSSARY_ROW)
	holder.entries = {}
	for i, id in ipairs(ns.CallIcons.ORDER) do
		local icon = holder:CreateTexture(nil, "ARTWORK")
		icon:SetTexture(ns.Assets.textures.call_icons.path)
		icon:SetTexCoord(ns.Assets.CallIconCoords(id))
		icon:SetSize(GLOSSARY_ICON, GLOSSARY_ICON)
		Theme.Tint(icon, Theme.CALL_TOKENS[i])
		local name = Widgets.Text(holder, "Small", "text-1", "LEFT")
		name:SetText(Widgets.CallName(i))
		name:SetPoint("LEFT", icon, "RIGHT", GLOSSARY_GAP, 0)
		holder.entries[i] = { id = id, icon = icon, name = name }
	end
	function holder:Reflow(inner)
		local widest = 0
		for _, entry in ipairs(self.entries) do widest = max(widest, entry.name:GetStringWidth()) end
		local cell = GLOSSARY_ICON + GLOSSARY_GAP + widest + GLOSSARY_COLUMN_GAP
		local columns = max(1, floor((inner + GLOSSARY_COLUMN_GAP) / cell))
		for i, entry in ipairs(self.entries) do
			entry.icon:ClearAllPoints()
			entry.icon:SetPoint("TOPLEFT", self, "TOPLEFT", ((i - 1) % columns) * cell,
				-(floor((i - 1) / columns) * GLOSSARY_ROW + (GLOSSARY_ROW - GLOSSARY_ICON) / 2))
		end
		self.columns = columns
		self:SetHeight(floor((#self.entries + columns - 1) / columns) * GLOSSARY_ROW)
	end
	return card:Add(holder, 4, { stretch = true })
end

-- The *Call icons* of the card: where they show, the glossary and the reason when there is none.
local function buildCallIcons(view, f, card)
	f.platesCallIcons = switch(view, card, PLATES .. "callIcons", L["PLATES_CALL_ICONS"])
	View.Disables("platesCallIcons", f.platesCallIcons.control, f.platesCallIcons)
	View.CardText(card, "Small", "text-3", L["PLATES_CALL_ICONS_NOTE"], 2)
	f.platesCallIconsWindow = switch(view, card, PLATES .. "callIconsWindow", L["PLATES_CALL_ICONS_WINDOW"])
	View.Disables("platesCallIconsWindow", f.platesCallIconsWindow.control, f.platesCallIconsWindow)
	View.CardText(card, "Small", "text-3", L["PLATES_CALL_ICONS_WINDOW_NOTE"], 2)
	View.CardText(card, "BodyMedium", "text-1", L["PLATES_CALL_GLOSSARY"], 12)
	f.platesGlossary = glossary(card)
	View.CardText(card, "Small", "text-3", L["PLATES_CALL_GLOSSARY_NOTE"], 4)
	f.platesCallWhy = View.CardText(card, "Small", "warn", "", 4)
	f.platesCallWhy:Hide()
	-- the reason changes in a fight (registered once, only with the switch on: CI-09)
	if ns.Bus and not View.listensCalls then
		View.listensCalls = true
		ns.Bus.On("CALL_ICONS_WHY_CHANGED", View.RefreshAll)
	end
end

-- *Mark the nearest aggro risk* (M21.6, SPEC-10 §17.2) is in the card only with the proximity switches and Vigilwarden
-- loaded; it works only with Vigilwarden and its proximity on, which the data it draws need.
local function vigilMarkOffered()
	return ns.Features.Proximity() and ns.Vigil ~= nil and ns.Vigil.Module() == "loaded"
end

local function buildVigilMark(view, f, card)
	f.platesVigilMark = switch(view, card, PLATES .. "vigilMark", L["PLATES_VIGIL_MARK"])
	View.Disables("platesVigilMark", f.platesVigilMark.control, f.platesVigilMark)
	View.CardText(card, "Small", "text-3", L["PLATES_VIGIL_MARK_NOTE"], 2)
	-- with Vigilwarden off its *explain* part is off too and no tooltip says why: the card does
	f.platesVigilOff = View.CardText(card, "Small", "text-3", L["WHY_OFF_VIGIL"], 2)
end

local function refreshVigilMark(f, value)
	f.platesVigilMark.control:SetOn(value("vigilMark") == true, true)
	f.platesVigilMark.control:SetEnabled(ns.Vigil.PartOn("proximity") and Compat.Capability("ranges") ~= "missing")
	f.platesVigilOff:SetShown(not ns.Vigil.On())
end

-- The *Plateswarden* card (M14.7, SPEC-10 §10), only with the `plates` switch on: on or off at the top (the owner's
-- decision of 2026-12-03), *Cast bar*, *Size*, *Level*, with the
-- `platethreat` switch *Colour health by threat risk* and *Compact badge* (M15.4, SPEC-10 §15.11) and *Advice above the
-- name* (M15.5; with the Coach off it stays on screen, inactive, with *Needs the Coach*), with the `callicons` switch the
-- two *Call icons* switches, the glossary and why there is no icon (M18.6, SPEC-10 §16.10), the plate mark of the
-- proximity (M21.6), why another nameplate addon
-- stops the plates, the game's key for the enemy nameplates and the limits. Without the module (unticked in the AddOns list, or of another version) the card
-- says only how to enable it; the saved settings stay as they are (ADR 0026).
local function buildPlates(view, f, page)
	local card = View.StackCard(page.frame)
	View.CardText(card, "H2", "text-1", L["PLATES_TITLE"], 0)
	local module = ns.Plates.Module()
	if module ~= "loaded" then
		local key = module == "version" and "CMD_PW_VERSION" or "CMD_PW_MISSING"
		f.platesMissing = View.CardText(card, "Body", "text-2", L[key]:format(ns.Plates.MODULE_TITLE), 8)
		return card
	end
	f.platesEnabled = switch(view, card, PLATES .. "enabled", L["PLATES_ENABLED"])
	f.platesStopped = View.CardText(card, "Small", "warn", "", 2)
	f.platesStopped:Hide()
	f.platesCast = switch(view, card, PLATES .. "cast", L["PLATES_CAST"])
	-- the scale of the plate, 50-200 % like the window's: saved when the thumb is released, the plates follow at once
	local scale = ns.Config.SCALE
	f.platesScale = sliderBox(card, { min = scale.min * 100, max = scale.max * 100, step = scale.step * 100,
		format = function(v) return L["SET_PERCENT"]:format(v) end,
		commit = function(v) write(view, card, PLATES .. "scale", v / 100) end })
	f.platesScaleRow = card:Add(controlRow(card, L["PLATES_SCALE"], f.platesScale), 8, { stretch = true })
	f.platesLevel = switch(view, card, PLATES .. "level", L["PLATES_LEVEL"])
	if ns.Features.PlateThreat() then
		f.platesRiskColour = switch(view, card, PLATES .. "riskColour", L["PLATES_RISK_COLOUR"])
		View.Disables("platesRiskColour", f.platesRiskColour.control, f.platesRiskColour)
		View.CardText(card, "Small", "text-3", L["PLATES_RISK_COLOUR_NOTE"], 2)
		f.platesCompact = switch(view, card, PLATES .. "compact", L["PLATES_COMPACT"])
		View.Disables("platesCompact", f.platesCompact.control, f.platesCompact)
		View.CardText(card, "Small", "text-3", L["PLATES_COMPACT_NOTE"], 2)
		f.platesAdvice = switch(view, card, PLATES .. "advice", L["PLATES_ADVICE"])
		View.Disables("platesAdvice", f.platesAdvice.control, f.platesAdvice)
		View.CardText(card, "Small", "text-3", L["PLATES_ADVICE_NOTE"], 2)
		f.platesNeedsCoach = View.CardText(card, "Small", "text-3", L["PLATES_NEEDS_COACH"], 2)
	end
	if ns.Features.CallIcons() then buildCallIcons(view, f, card) end
	if vigilMarkOffered() then buildVigilMark(view, f, card) end
	f.platesKey = View.CardText(card, "Small", "text-2", L["PLATES_KEY_NOTE"], 12)
	f.platesLimits = View.CardText(card, "Small", "text-3", L["PLATES_LIMITS"], 8)
	statusLine(card)
	return card
end

local function refreshPlates(f)
	local defaults = ns.Config.PLATES_DEFAULTS
	local function value(key)
		local v = get(PLATES .. key)
		if v == nil then v = defaults[key] end
		return v
	end
	f.platesEnabled.control:SetOn(value("enabled") == true, true)
	f.platesCast.control:SetOn(value("cast") == true, true)
	f.platesScale:Update(value("scale") * 100)
	f.platesLevel.control:SetOn(value("level") == true, true)
	-- *Your threat on the nameplates* off in the Features page (M23.5, SPEC-03 §8.5): the five controls that draw from it
	-- stay, inactive, with their saved choice.
	local FT = ns.FeatureToggles
	local threat = not (FT and FT.Active() and not FT.Wanted("plateThreat"))
	if f.platesRiskColour then
		f.platesRiskColour.control:SetOn(value("riskColour") == true, true)
		f.platesRiskColour.control:SetEnabled(threat)
		f.platesCompact.control:SetOn(value("compact") == true, true)
		f.platesCompact.control:SetEnabled(threat)
		local coach = coachOn() and get("account.settings.coach.enabled") ~= false
		f.platesAdvice.control:SetOn(value("advice") == true, true)
		f.platesAdvice.control:SetEnabled(coach and threat)
		f.platesNeedsCoach:SetShown(not coach)
	end
	if f.platesCallIcons then
		local onPlates, inWindow = value("callIcons") == true, value("callIconsWindow") == true
		f.platesCallIcons.control:SetOn(onPlates, true)
		f.platesCallIcons.control:SetEnabled(threat)
		f.platesCallIconsWindow.control:SetOn(inWindow, true)
		f.platesCallIconsWindow.control:SetEnabled(threat)
		local why = threat and (onPlates or inWindow) and CALL_WHY[ns.CallIcons.Why()] or nil
		f.platesCallWhy:SetText(why and L[why] or "")
		f.platesCallWhy:SetShown(why ~= nil)
	end
	if f.platesVigilMark then refreshVigilMark(f, value) end
	local other = ns.Plates.stoppedBy
	f.platesStopped:SetText(other and L["PLATES_STOPPED_BY"]:format(other) or "")
	f.platesStopped:SetShown(other ~= nil)
	local off = Compat.EnemyPlatesShown() == false
	f.platesKey:SetText(L[off and "PLATES_OFF_NOTE" or "PLATES_KEY_NOTE"])
	Theme.Text(f.platesKey, off and "warn" or "text-2")
end

local VIGIL = "account.settings.vigil."

-- The sliders of the label near the cursor (M20.5, SPEC-11 §3.3): key of `settings.vigil.cursor`, control id, label,
-- step and how the value reads.
local CURSOR_SLIDERS = {
	{ key = "x", id = "cursorX", label = "VIGIL_CURSOR_X", step = 2 },
	{ key = "y", id = "cursorY", label = "VIGIL_CURSOR_Y", step = 2 },
	{ key = "size", id = "cursorSize", label = "VIGIL_CURSOR_SIZE", step = 1 },
	{ key = "opacity", id = "cursorOpacity", label = "VIGIL_CURSOR_OPACITY", step = 5, percent = true },
}

-- The group of the part *cursor* of the card: on or off, what it shows, and where and how (inactive with the part off).
local function buildCursor(view, f, card, part)
	f.vigilCursor = switch(view, card, VIGIL .. "cursor.enabled", L[part.labelKey])
	View.CardText(card, "Small", "text-3", L["VIGIL_CURSOR_NOTE"], 2)
	f.vigilSliders = {}
	for i, def in ipairs(CURSOR_SLIDERS) do
		local limits = ns.Config.VIGIL[def.key]
		local box = sliderBox(card, { min = limits.min, max = limits.max, step = def.step,
			format = def.percent and function(v) return L["SET_PERCENT"]:format(v) end or tostring,
			commit = function(v) write(view, card, VIGIL .. "cursor." .. def.key, floor(v + 0.5)) end })
		local row = card:Add(controlRow(card, L[def.label], box), i == 1 and 8 or 4, { stretch = true })
		View.Disables(def.id, box, row)
		f.vigilSliders[i] = box
	end
end

local function refreshCursor(f)
	local defaults = ns.Config.VIGIL_DEFAULTS.cursor
	local on = get(VIGIL .. "cursor.enabled")
	if on == nil then on = defaults.enabled end
	f.vigilCursor.control:SetOn(on == true, true)
	for i, def in ipairs(CURSOR_SLIDERS) do
		local box = f.vigilSliders[i]
		box:Update(get(VIGIL .. "cursor." .. def.key) or defaults[def.key])
		box.slider:SetEnabled(on == true)
		box:SetAlpha(on == true and 1 or 0.45)
	end
end

-- The switch of the part *flash*: inactive when the client cannot flash its icon or the alerts are off (SPEC-11 §5).
local function refreshFlash(f)
	local on = get(VIGIL .. "flash.enabled")
	if on == nil then on = ns.Config.VIGIL_DEFAULTS.flash.enabled end
	f.vigilFlash.control:SetOn(on == true, true)
	f.vigilFlash.control:SetEnabled(Compat.ApiState("ui.FlashClientIcon") ~= Compat.MISSING
		and get("account.settings.alerts.enabled") ~= false)
end

-- The group of the part *proximity* (M21.5, SPEC-11 §6.7): on or off, what it says, also alone, the correction of the
-- estimated radius and the sound.
local function buildNear(view, f, card, part)
	local PROXIMITY = VIGIL .. "proximity."
	f.vigilNear = switch(view, card, PROXIMITY .. "enabled", L[part.labelKey])
	View.Disables("near", f.vigilNear.control, f.vigilNear)
	View.CardText(card, "Small", "text-3", L["VIGIL_NEAR_NOTE"], 2)
	f.vigilNearSolo = switch(view, card, PROXIMITY .. "solo", L["VIGIL_NEAR_SOLO"])
	View.Disables("nearSolo", f.vigilNearSolo.control, f.vigilNearSolo)
	local limits = ns.Config.VIGIL.offset
	local box = sliderBox(card, { min = limits.min, max = limits.max, step = 1,
		format = function(v)
			return ("%s %s"):format(v == 0 and "0" or ("%+d"):format(v), L["UNIT_DISTANCE"])
		end,
		commit = function(v) write(view, card, PROXIMITY .. "offset", floor(v + 0.5)) end })
	local row = card:Add(controlRow(card, L["VIGIL_NEAR_OFFSET"], box), 4, { stretch = true })
	View.Disables("nearOffset", box, row)
	f.vigilNearOffset = box
	f.vigilNearSound = switch(view, card, PROXIMITY .. "sound", L["VIGIL_NEAR_SOUND"])
	View.Disables("nearSound", f.vigilNearSound.control, f.vigilNearSound)
	f.vigilNearGhost = switch(view, card, PROXIMITY .. "ghost", L["VIGIL_NEAR_GHOST"])
	View.Disables("nearGhost", f.vigilNearGhost.control, f.vigilNearGhost)
end

local function refreshNear(f)
	local defaults = ns.Config.VIGIL_DEFAULTS.proximity
	local function value(key)
		local v = get(VIGIL .. "proximity." .. key)
		if v == nil then v = defaults[key] end
		return v
	end
	local possible = Compat.Capability("ranges") ~= "missing"
	local on = value("enabled") == true
	f.vigilNear.control:SetOn(on, true)
	f.vigilNear.control:SetEnabled(possible)
	f.vigilNearSolo.control:SetOn(value("solo") == true, true)
	f.vigilNearSolo.control:SetEnabled(possible and on)
	f.vigilNearSound.control:SetOn(value("sound") == true, true)
	f.vigilNearSound.control:SetEnabled(possible and on)
	f.vigilNearGhost.control:SetOn(value("ghost") == true, true)
	f.vigilNearGhost.control:SetEnabled(possible and on)
	local box = f.vigilNearOffset
	box:Update(value("offset"))
	box.slider:SetEnabled(possible and on)
	box:SetAlpha(possible and on and 1 or 0.45)
end

-- The group of the part *rest* (M21.7, SPEC-11 §8): the rest guard on or off, what it does, and whether it works in cities
-- and inns too.
local function buildRest(view, f, card, part)
	local REST = VIGIL .. "rest."
	f.vigilRest = switch(view, card, REST .. "enabled", L[part.labelKey])
	View.Disables("rest", f.vigilRest.control, f.vigilRest)
	View.CardText(card, "Small", "text-3", L["VIGIL_REST_NOTE"]:format(ns.Proximity.REST.still), 2)
	f.vigilRestInns = switch(view, card, REST .. "inns", L["VIGIL_REST_INNS"])
	View.Disables("restInns", f.vigilRestInns.control, f.vigilRestInns)
end

local function refreshRest(f)
	local defaults = ns.Config.VIGIL_DEFAULTS.rest
	local function value(key)
		local v = get(VIGIL .. "rest." .. key)
		if v == nil then v = defaults[key] end
		return v
	end
	-- the guard is part of the proximity: without the range questions or with the proximity off it changes nothing
	local near = get(VIGIL .. "proximity.enabled")
	local possible = Compat.Capability("ranges") ~= "missing" and near == true
	local on = value("enabled") == true
	f.vigilRest.control:SetOn(on, true)
	f.vigilRest.control:SetEnabled(possible)
	f.vigilRestInns.control:SetOn(value("inns") == true, true)
	f.vigilRestInns.control:SetEnabled(possible and on)
end

-- The group of the part *click* (M21.8, SPEC-11 §10): a click on a row targets the mob, and what it cannot do.
local function buildClick(view, f, card, part)
	f.vigilClick = switch(view, card, VIGIL .. "click.enabled", L[part.labelKey])
	View.Disables("click", f.vigilClick.control, f.vigilClick)
	View.CardText(card, "Small", "text-3", L["VIGIL_CLICK_NOTE"], 2)
end

local function refreshClick(f)
	local on = get(VIGIL .. "click.enabled")
	if on == nil then on = ns.Config.VIGIL_DEFAULTS.click.enabled end
	f.vigilClick.control:SetOn(on == true, true)
	f.vigilClick.control:SetEnabled(Compat.Capability("ranges") ~= "missing" and get(VIGIL .. "proximity.enabled") == true)
end

-- The group of the part *direction* (M22.3, SPEC-11 §11.4): the hint of an enemy behind the camera on or off, what it
-- says and what it does not, the game's option for plates outside the screen when it is off or cannot be read, and how
-- high the arc is.
local function buildDirection(view, f, card, part)
	local DIRECTION = VIGIL .. "direction."
	f.vigilDirection = switch(view, card, DIRECTION .. "enabled", L[part.labelKey])
	View.Disables("direction", f.vigilDirection.control, f.vigilDirection)
	View.CardText(card, "Small", "text-3", L["VIGIL_DIRECTION_NOTE"], 2)
	f.vigilOffscreen = View.CardText(card, "Small", "text-3", "", 2)
	local limits = ns.Config.VIGIL.height
	local box = sliderBox(card, { min = limits.min, max = limits.max, step = 10, format = tostring,
		commit = function(v) write(view, card, DIRECTION .. "y", floor(v + 0.5)) end })
	local row = card:Add(controlRow(card, L["VIGIL_DIRECTION_Y"], box), 4, { stretch = true })
	View.Disables("directionY", box, row)
	f.vigilDirectionY = box
end

local function refreshDirection(f)
	local defaults = ns.Config.VIGIL_DEFAULTS.direction
	local function value(key)
		local v = get(VIGIL .. "direction." .. key)
		if v == nil then v = defaults[key] end
		return v
	end
	-- the arc is part of the proximity: without the answer about the camera or with the proximity off it shows nothing
	local possible = Compat.Capability("ranges") ~= "missing" and Compat.ApiState("plates.BehindCamera") ~= Compat.MISSING
	local near = get(VIGIL .. "proximity.enabled") == true
	local on = value("enabled") == true
	f.vigilDirection.control:SetOn(on, true)
	f.vigilDirection.control:SetEnabled(possible and near)
	-- with the game's option off enemies behind the camera may have no plate; unreadable is *unknown*, never *off*
	local offscreen, why = Compat.Plates.Offscreen()
	local note = nil
	if offscreen == false then
		note = L["VIGIL_DIRECTION_OFFSCREEN"]
	elseif offscreen == nil then
		note = L["VIGIL_DIRECTION_OFFSCREEN_UNKNOWN"]:format(
			L[why == "secret" and "WHY_SECRET" or (why == "missing" and "WHY_MISSING" or "VIGIL_WHY_NO_ANSWER")])
	end
	f.vigilOffscreen:SetText(note or "")
	f.vigilOffscreen:SetShown(note ~= nil)
	local box = f.vigilDirectionY
	box:Update(value("y"))
	box.slider:SetEnabled(near and on)
	box:SetAlpha(near and on and 1 or 0.45)
end

-- The group of the part *group* (M22.4, SPEC-11 §12.5): the distance band on the game's group frames on or off, where it
-- comes from, what combat leaves of it (a character without a helpful spell is told so), whether the game's frames could
-- be read, the choice for a damage dealer and where the labels go (*Position*: over the power bar, below the frame, top right).
local function buildGroup(view, f, card, part)
	local GROUP = VIGIL .. "group."
	f.vigilGroup = switch(view, card, GROUP .. "enabled", L[part.labelKey])
	View.Disables("group", f.vigilGroup.control, f.vigilGroup)
	View.CardText(card, "Small", "text-3", L["VIGIL_GROUP_NOTE"], 2)
	f.vigilGroupCombat = View.CardText(card, "Small", "text-3", L["VIGIL_GROUP_COMBAT"], 2)
	f.vigilGroupFrames = View.CardText(card, "Small", "text-3", L["VIGIL_GROUP_NO_FRAMES"], 2)
	f.vigilGroupDps = switch(view, card, GROUP .. "dps", L["VIGIL_GROUP_DPS"])
	View.Disables("groupDps", f.vigilGroupDps.control, f.vigilGroupDps)
	local places = {}
	for i, id in ipairs(ns.Config.GROUP_PLACES) do places[i] = { id = id, text = L["VIGIL_GROUP_PLACE_" .. id:upper()] } end
	f.vigilGroupPlace = segment(view, card, GROUP .. "place", L["VIGIL_GROUP_PLACE"], places)
	View.Disables("groupPlace", f.vigilGroupPlace.control, f.vigilGroupPlace)
end

local function refreshGroup(f)
	local defaults = ns.Config.VIGIL_DEFAULTS.group
	local function value(key)
		local v = get(VIGIL .. "group." .. key)
		if v == nil then v = defaults[key] end
		return v == true
	end
	local possible = Compat.Capability("ranges") ~= "missing"
	local on = value("enabled")
	f.vigilGroup.control:SetOn(on, true)
	f.vigilGroup.control:SetEnabled(possible)
	f.vigilGroupDps.control:SetOn(value("dps"), true)
	f.vigilGroupDps.control:SetEnabled(possible and on)
	f.vigilGroupPlace.control:Select(get(VIGIL .. "group.place") or defaults.place)
	f.vigilGroupPlace.control:SetEnabled(possible and on)
	-- a character with no helpful spell reads nothing in combat where the position does not answer
	local none = ns.RangeBands.FriendSpells() == false
	f.vigilGroupCombat:SetText(L[none and "VIGIL_GROUP_NO_SPELLS" or "VIGIL_GROUP_COMBAT"])
	local state = ns.GroupRange.Frames()
	f.vigilGroupFrames:SetShown(state == "missing" or state == "restricted")
end

-- A line in `warn` with the icon of old data (ST-02: never colour alone): the game blocked the message, or has no chat
-- for addons, or hides what the pool alert reads. A frame, so that the card stacks it like its other items.
local function warnLine(card)
	local line = CreateFrame("Frame", nil, card)
	line.icon = line:CreateTexture(nil, "ARTWORK")
	line.icon:SetTexture(Assets.textures.icons.path)
	line.icon:SetTexCoord(Assets.IconCoords("stale"))
	line.icon:SetSize(12, 12)
	line.icon:SetPoint("TOPLEFT", line, "TOPLEFT", 0, -1)
	Theme.Tint(line.icon, "warn")
	line.text = Widgets.Text(line, "Small", "warn", "LEFT")
	line.text:SetWordWrap(true)
	line.text:SetPoint("TOPLEFT", line, "TOPLEFT", 18, 0)
	function line:Reflow(inner)
		self.text:SetWidth(inner - 18)
		self:SetHeight(max(14, self.text:GetStringHeight()))
	end
	return card:Add(line, 8, { stretch = true })
end

-- The group of the part *pool* (M24.6, SPEC-12 §2.6): the alert on or off, that it is a guess, the line of a client that
-- gives no hit or hides them, the size of its window and moving it. The window is the module's (Vigil.PoolWindow): the
-- card only asks it. *Move* and *Starting position* are inactive during a fight (View.Fighting).
local POOL = VIGIL .. "pool."
local fighting = false             -- COMBAT_STARTED came: the lockdown may not be on yet; ends by itself, never stuck
local FIGHT = 1                    -- seconds: the lockdown says it from then on

function View.Fighting() return fighting or Compat.InCombatLockdown() end

local function poolButtons(f)
	local window = ns.Vigil.PoolWindow()
	local on = get(POOL .. "enabled") == true
	local unlocked = window ~= nil and window.Unlocked()
	f.vigilPoolMove:SetLabel(L[unlocked and "VIGIL_POOL_LOCK" or "VIGIL_POOL_MOVE"])
	f.vigilPoolMove:SetEnabled(window ~= nil and on and (unlocked or (window.Working() and not View.Fighting())))
	f.vigilPoolReset:SetEnabled(window ~= nil and on and not View.Fighting())
	f.vigilPoolButtons:Reflow(f.vigilPoolButtons:GetWidth())
end

-- The buttons follow the fight and the window's lock without drawing the whole page again. Listened to from the first
-- time the group is built: with the switch `poolalert` off the core listens to nothing more.
View.poolGroups = {}
local function poolChanged()
	for _, f in ipairs(View.poolGroups) do poolButtons(f) end
end
local listensPool = false
local function listenPool()
	if listensPool or not ns.Bus then return end
	listensPool = true
	ns.Bus.On("COMBAT_STARTED", function()
		fighting = true
		Compat.After(FIGHT, function() fighting = false; poolChanged() end)
		poolChanged()
	end)
	ns.Bus.On("COMBAT_ENDED", function() fighting = false; poolChanged() end)
	ns.Bus.On("POOL_WINDOW_CHANGED", poolChanged)
end

local function buildPool(view, f, card, part)
	f.vigilPool = switch(view, card, POOL .. "enabled", L[part.labelKey])
	View.Disables("pool", f.vigilPool.control, f.vigilPool)
	View.CardText(card, "Small", "text-3", L["VIGIL_POOL_NOTE"], 2)
	f.vigilPoolWarn = warnLine(card)
	-- moving it is the first thing the player looks for: the buttons come right after the switch, the first one the
	-- card's main button
	local row = CreateFrame("Frame", nil, card)
	row:SetHeight(32)
	f.vigilPoolMove = Widgets.Button(row, { text = L["VIGIL_POOL_MOVE"], style = "primary", onClick = function()
		local window = ns.Vigil.PoolWindow()
		if not window then return end
		if window.Unlocked() then window.Lock() else window.Unlock() end
	end })
	f.vigilPoolReset = Widgets.Button(row, { text = L["VIGIL_POOL_RESET"], onClick = function()
		local window = ns.Vigil.PoolWindow()
		if window then window.ResetPosition() end
	end })
	-- side by side, or one under the other where the card is too narrow for both
	function row:Reflow(inner)
		local move, reset = f.vigilPoolMove, f.vigilPoolReset
		local stacked = move:GetWidth() + 8 + reset:GetWidth() > inner and inner > 0
		move:ClearAllPoints()
		move:SetPoint("TOPLEFT", self, "TOPLEFT", 0, 0)
		reset:ClearAllPoints()
		if stacked then reset:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -40)
		else reset:SetPoint("TOPLEFT", move, "TOPRIGHT", 8, 0) end
		self:SetHeight(stacked and 72 or 32)
	end
	f.vigilPoolButtons = card:Add(row, 8, { stretch = true })
	View.Disables("poolMove", f.vigilPoolMove)
	View.Disables("poolReset", f.vigilPoolReset)
	View.CardText(card, "Small", "text-3", L["VIGIL_POOL_MOVE_NOTE"], 2)
	View.CardText(card, "Small", "text-3", L["VIGIL_POOL_SHIFT_NOTE"], 2)
	local sizes = {}
	for i, id in ipairs(ns.Config.POOL_SIZES) do sizes[i] = { id = id, text = L["PLATES_SIZE_" .. id:upper()] } end
	f.vigilPoolSize = segment(view, card, POOL .. "size", L["PLATES_SIZE"], sizes)
	View.Disables("poolSize", f.vigilPoolSize.control, f.vigilPoolSize)
	View.poolGroups[#View.poolGroups + 1] = f
	listenPool()
end

local function refreshPool(f)
	local defaults = ns.Config.VIGIL_DEFAULTS.pool
	local why = ns.PoolWatch.Reason()     -- read when the page is drawn: no event says it
	local on = get(POOL .. "enabled") == true
	f.vigilPool.control:SetOn(on, true)
	f.vigilPool.control:SetEnabled(why ~= "client")
	local line = why == "client" and "WHY_OFF_CLIENT"
		or (ns.PoolWatch.Unread() >= ns.PoolWatch.UNREAD and "VIGIL_POOL_UNREAD") or nil
	f.vigilPoolWarn.text:SetText(line and L[line] or "")
	f.vigilPoolWarn:SetShown(line ~= nil)
	f.vigilPoolSize.control:Select(get(POOL .. "size") or defaults.size)
	f.vigilPoolSize.control:SetEnabled(on)
	poolButtons(f)
end

-- The *Vigilwarden* card (M20.3, SPEC-11 §3.3), after *Plateswarden*, only with the `vigilwarden` switch on: on or off at
-- the top, then a group per part whose switch is on (M20.4-M20.6 add theirs; a part that is off in Core/Features.lua has no
-- row, ADR 0014), and while there is none, a line that says so. With the module off the parts stop but their controls can
-- still be changed. Without the module (unticked in the AddOns list, or of another version) the card says only how to
-- enable it; the saved settings stay as they are.
local function buildVigil(view, f, page)
	local card = View.StackCard(page.frame)
	View.CardText(card, "H2", "text-1", L["VIGIL_TITLE"], 0)
	local module = ns.Vigil.Module()
	if module ~= "loaded" then
		local key = module == "version" and "CMD_VW_VERSION" or "CMD_VW_MISSING"
		f.vigilMissing = View.CardText(card, "Body", "text-2", L[key]:format(ns.Vigil.MODULE_TITLE), 8)
		return card
	end
	f.vigilEnabled = switch(view, card, VIGIL .. "enabled", L["VIGIL_ENABLED"])
	local parts = ns.Vigil.Available()
	if #parts == 0 then
		f.vigilNone = View.CardText(card, "Small", "text-3", L["VIGIL_NONE"], 8)
	end
	for _, part in ipairs(parts) do
		if part.id == "explain" then
			f.vigilExplain = switch(view, card, VIGIL .. "explain.enabled", L[part.labelKey])
			View.CardText(card, "Small", "text-3", L["VIGIL_EXPLAIN_NOTE"], 2)
		elseif part.id == "cursor" then
			buildCursor(view, f, card, part)
		elseif part.id == "flash" then
			f.vigilFlash = switch(view, card, VIGIL .. "flash.enabled", L[part.labelKey])
			View.Disables("flash", f.vigilFlash.control, f.vigilFlash)
			View.CardText(card, "Small", "text-3", L["VIGIL_FLASH_NOTE"], 2)
		elseif part.id == "proximity" then
			buildNear(view, f, card, part)
		elseif part.id == "rest" then
			buildRest(view, f, card, part)
		elseif part.id == "click" then
			buildClick(view, f, card, part)
		elseif part.id == "direction" then
			buildDirection(view, f, card, part)
		elseif part.id == "group" then
			buildGroup(view, f, card, part)
		elseif part.id == "pool" then
			buildPool(view, f, card, part)
		end
	end
	statusLine(card)
	return card
end

local function refreshVigil(f)
	local on = get(VIGIL .. "enabled")
	if on == nil then on = ns.Config.VIGIL_DEFAULTS.enabled end
	f.vigilEnabled.control:SetOn(on == true, true)
	if f.vigilExplain then
		local explain = get(VIGIL .. "explain.enabled")
		if explain == nil then explain = ns.Config.VIGIL_DEFAULTS.explain.enabled end
		f.vigilExplain.control:SetOn(explain == true, true)
	end
	if f.vigilCursor then refreshCursor(f) end
	if f.vigilFlash then refreshFlash(f) end
	if f.vigilNear then refreshNear(f) end
	if f.vigilRest then refreshRest(f) end
	if f.vigilClick then refreshClick(f) end
	if f.vigilDirection then refreshDirection(f) end
	if f.vigilGroup then refreshGroup(f) end
	if f.vigilPool then refreshPool(f) end
end

local SIGNALS = "account.settings.signals."

-- The *Signals* card (M12.4, SPEC-04 §8.8), after *Alerts*, only with the `rolesignals` and `coach` switches: the three
-- switches of the role signals, each with the role it serves, saved into the active profile like the other cards; the
-- note about what cannot be detected; and why T8 and D6 cannot show (they need the Dungeon Focus and Time-to-Pull).
-- With the Coach off the controls stay on screen, inactive (refreshSignals).
local function buildSignals(view, f, page)
	local card = View.StackCard(page.frame)
	View.CardText(card, "H2", "text-1", L["SET_SIGNALS"], 0)
	f.sigOtherMob = switch(view, card, SIGNALS .. "otherMob", L["SET_SIGNALS_OTHERMOB"])
	f.sigNeedsPull = View.CardText(card, "Small", "text-3", L["SET_SIGNALS_NEEDS_PULL"], 2)
	f.sigSpread = switch(view, card, SIGNALS .. "spread", L["SET_SIGNALS_SPREAD"])
	f.sigNeedsFocus = View.CardText(card, "Small", "text-3", L["SET_SIGNALS_NEEDS_FOCUS"], 2)
	f.sigDrop = switch(view, card, SIGNALS .. "drop", L["SET_SIGNALS_DROP"])
	View.CardText(card, "Small", "text-3", L["SET_SIGNALS_NOTE"], 12)
	for _, key in ipairs({ "sigOtherMob", "sigSpread", "sigDrop" }) do View.Disables(key, f[key].control, f[key]) end
	statusLine(card)
	return card
end

-- Does the player's switch *Role signals* of the Features page let them work (M23.4)? Without that page it does not count.
local function signalsWanted()
	local FT = ns.FeatureToggles
	return FT == nil or not FT.Active() or FT.IsOn("signals")
end

local function refreshSignals(f)
	local defaults = ns.Config.SIGNALS_DEFAULTS
	local enabled = get("account.settings.coach.enabled") ~= false and signalsWanted()
	for _, row in ipairs({ { "sigOtherMob", "otherMob" }, { "sigSpread", "spread" }, { "sigDrop", "drop" } }) do
		local v = get(SIGNALS .. row[2])
		if v == nil then v = defaults[row[2]] end
		f[row[1]].control:SetOn(v == true, true)
		f[row[1]].control:SetEnabled(enabled)
	end
	-- T8 needs the Dungeon Focus and Time-to-Pull, D6 the Dungeon Focus (SPEC-04 §8.5)
	f.sigNeedsPull:SetShown(not (focusOn() and pullOn()))
	f.sigNeedsPull:SetText(L[focusOn() and "SET_SIGNALS_NEEDS_PULL" or "SET_SIGNALS_NEEDS_FOCUS"])
	f.sigNeedsFocus:SetShown(not focusOn())
end

local ANNOUNCE = "account.settings.announce."

-- The *Crowd control announcement* card (M24.4, SPEC-12 §1.8; ADR 0033), after *Signals*, only with the `ccannounce`
-- switch: the one setting of the addon that writes where other players read. It says so, shows the message as they will
-- read it (both forms from Data/ControlNotice.lua, the only place of those words) and when nothing is sent. Per account,
-- not in the role profiles.
local function buildAnnounce(view, f, page)
	local CN = ns.ControlNotice
	local card = View.StackCard(page.frame)
	View.CardText(card, "H2", "text-1", L["SET_ANNOUNCE"], 0)
	f.announceEnabled = switch(view, card, ANNOUNCE .. "enabled", L["SET_ANNOUNCE_ENABLED"])
	View.CardText(card, "Small", "text-3", L["SET_ANNOUNCE_NOTE"], 2)
	f.announceChannel = segment(view, card, ANNOUNCE .. "channel", L["SET_ANNOUNCE_CHANNEL"],
		{ { id = "group", text = L["SET_ANNOUNCE_GROUP"] }, { id = "say", text = L["SET_ANNOUNCE_SAY"] } })
	View.CardText(card, "Small", "text-3", L["SET_ANNOUNCE_SAY_NOTE"], 2)
	f.announcePlain = View.CardText(card, "Body", "text-1", L["SET_ANNOUNCE_PLAIN"]:format(CN.Compose()), 12)
	-- the full form is an example of what the game normally hides (the next line says so), never what to expect
	f.announceFull = View.CardText(card, "Small", "text-3", L["SET_ANNOUNCE_FULL"]:format(CN.Compose("STUN", 62, 4)), 4)
	View.CardText(card, "Small", "text-3", L["SET_ANNOUNCE_HIDDEN"], 2)
	View.CardText(card, "Small", "text-3", L["SET_ANNOUNCE_SILENT"], 12)
	f.announceWarn = warnLine(card)
	View.Disables("announceEnabled", f.announceEnabled.control, f.announceEnabled)
	View.Disables("announceChannel", f.announceChannel.control, f.announceChannel)
	statusLine(card)
	return card
end

-- ControlNotice.Reason() has no event of its own (SPEC-12 §1.7): read each time the page is drawn.
local function refreshAnnounce(f)
	local defaults = ns.Config.ANNOUNCE_DEFAULTS
	local enabled = get(ANNOUNCE .. "enabled") == true
	local why = ns.ControlNotice.Reason()
	f.announceEnabled.control:SetOn(enabled, true)
	f.announceEnabled.control:SetEnabled(why ~= "client")
	f.announceChannel.control:Select(get(ANNOUNCE .. "channel") or defaults.channel)
	f.announceChannel.control:SetEnabled(why ~= "client" and enabled)
	local line = why == "blocked" and "SET_ANNOUNCE_BLOCKED" or why == "client" and "WHY_OFF_CLIENT" or nil
	f.announceWarn.text:SetText(line and L[line] or "")
	f.announceWarn:SetShown(line ~= nil)
end

local ADVICE = "account.settings.advice."
local ADVICE_KINDS = { "drop", "lower", "taunt", "protect" }
local TACTICS = "account.settings.tactics."
local TACTICS_KEYS = { "interrupt", "control", "weaken", "strip", "toTank" }   -- the rules of SPEC-04 §10.7, in card order
local function tacticsOn() return ns.Features ~= nil and ns.Features.Tactics ~= nil and ns.Features.Tactics() end

-- The *Advice* card (M16.5, SPEC-04 §9.7), after *Signals*, only with the `classadvice` and `coach` switches: class-aware
-- advice on or off, one switch per kind of tool with the role that sees it, the note about what cannot be known and what
-- the ability book knows now. Saved into the active profile like the other cards. With the Coach off the controls stay
-- on screen, inactive; with the advice off the kinds do (refreshAdvice).
local function buildAdvice(view, f, page)
	local card = View.StackCard(page.frame)
	View.CardText(card, "H2", "text-1", L["SET_ADVICE"], 0)
	f.advEnabled = switch(view, card, ADVICE .. "enabled", L["SET_ADVICE_ENABLED"])
	View.Disables("advEnabled", f.advEnabled.control, f.advEnabled)
	for _, kind in ipairs(ADVICE_KINDS) do
		f["adv_" .. kind] = switch(view, card, ADVICE .. kind, L["SET_ADVICE_" .. kind:upper()])
		View.Disables("adv_" .. kind, f["adv_" .. kind].control, f["adv_" .. kind])
	end
	View.CardText(card, "Small", "text-3", L["SET_ADVICE_NOTE"], 12)
	if tacticsOn() then
		-- tactical advice (M17.5, SPEC-04 §10.7): its switch, one switch per rule with the roles that see it
		View.CardText(card, "H2", "text-1", L["SET_TACTICS"], 12)
		f.tacEnabled = switch(view, card, TACTICS .. "enabled", L["SET_TACTICS_ENABLED"])
		View.Disables("tacEnabled", f.tacEnabled.control, f.tacEnabled)
		for _, key in ipairs(TACTICS_KEYS) do
			f["tac_" .. key] = switch(view, card, TACTICS .. key, L["SET_TACTICS_" .. key:upper()])
			View.Disables("tac_" .. key, f["tac_" .. key].control, f["tac_" .. key])
		end
		f.tacNeedsAuras = View.CardText(card, "Small", "text-3", L["SET_TACTICS_NEEDS_AURAS"], 2)
		View.CardText(card, "Small", "text-3", L["SET_TACTICS_NOTE"], 8)
		View.CardText(card, "Small", "text-3", L["SET_TACTICS_PLATES"], 2)
	end
	f.advStatus = View.CardText(card, "Small", "text-2", "", 8)
	statusLine(card)
	return card
end

-- What the book knows now: nothing while it does not read (the line is hidden), "Not available" when the class or the
-- known call cannot be read, else how many tools.
local function adviceStatus()
	local Book = ns.AbilityBook
	if not Book.active then return nil end
	local count = Book.Count()
	if count > 0 then return L["SET_ADVICE_KNOWN"]:format(count) end
	if not Book.class then return L["SET_ADVICE_UNAVAILABLE"] end
	for _, entry in ipairs(Book.rows) do
		if entry.status == "not-readable" then return L["SET_ADVICE_UNAVAILABLE"] end
	end
	return L["SET_ADVICE_NONE"]
end

local function refreshAdvice(f)
	local defaults = ns.Config.ADVICE_DEFAULTS
	local function value(key)
		local v = get(ADVICE .. key)
		if v == nil then v = defaults[key] end
		return v == true
	end
	local coach = get("account.settings.coach.enabled") ~= false
	local enabled = value("enabled")
	f.advEnabled.control:SetOn(enabled, true)
	f.advEnabled.control:SetEnabled(coach)
	for _, kind in ipairs(ADVICE_KINDS) do
		local row = f["adv_" .. kind]
		row.control:SetOn(value(kind), true)
		row.control:SetEnabled(coach and enabled)
	end
	if f.tacEnabled then
		local td = ns.Config.TACTICS_DEFAULTS
		local function tvalue(key)
			local v = get(TACTICS .. key)
			if v == nil then v = td[key] end
			return v == true
		end
		local tenabled = tvalue("enabled")
		f.tacEnabled.control:SetOn(tenabled, true)
		f.tacEnabled.control:SetEnabled(coach and enabled)
		for _, key in ipairs(TACTICS_KEYS) do
			local row = f["tac_" .. key]
			row.control:SetOn(tvalue(key), true)
			row.control:SetEnabled(coach and enabled and tenabled)
		end
		-- X4 works only when the game shows enemy buffs (P16, CastWatch.AURAS)
		local auras = ns.CastWatch ~= nil and ns.CastWatch.AURAS == true
		f.tacNeedsAuras:SetShown(not auras)
	end
	local status = adviceStatus()
	f.advStatus:SetText(status or "")
	f.advStatus:SetShown(status ~= nil)
end

local RECORDING = "account.settings.recording."
local KB_STEP = 512      -- the size limit moves in steps of 0.5 MB

local function paintUsage(f)
	local Storage = ns.Storage
	f.usage:SetText(L["SET_RECORDING_USAGE"]:format(ns.Reports.UsageText(Storage.Usage())))
end

-- The *Recording* card (SPEC-05 §3.6): when and how often a fight is recorded, the limits (pruning applies at once),
-- the end-of-fight notice, the use of the store and *Delete all recordings*, which asks twice.
local function buildRecording(view, f, page)
	local Limits, defaults = ns.Config.RECORDING, ns.Config.RECORDING_DEFAULTS
	local card = View.StackCard(page.frame)
	View.CardText(card, "H2", "text-1", L["SET_RECORDING"], 0)
	f.recording = switch(view, card, RECORDING .. "enabled", L["SET_RECORDING_ENABLED"])

	View.CardText(card, "BodyMedium", "text-1", L["SET_RECORDING_WHEN"], 12)
	local choices = {}
	for i, id in ipairs(ns.Config.RECORD_WHEN) do choices[i] = { id = id, text = L["SET_WHEN_" .. id:upper()] } end
	f.when = pills(card, choices, function(id) write(view, card, RECORDING .. "when", id) end)
	card:Add(f.when, 8)

	-- `field`: the name of the control in `f` (the Monitor card has a `rate` of its own)
	local function slider(key, label, min_, max_, step, format, note, field)
		field = field or key
		f[field] = sliderBox(card, { min = min_, max = max_, step = step, format = format, valueWidth = 60,
			commit = function(v) write(view, card, RECORDING .. key, floor(v / step + 0.5) * step) end })
		card:Add(controlRow(card, label, f[field]), 12, { stretch = true })
		if note then View.CardText(card, "Small", "text-3", note, 2) end
	end
	slider("rate", L["SET_RECORDING_RATE"], Limits.rate.min, Limits.rate.max, 1,
		function(v) return L["SET_HERTZ"]:format(v) end, L["SET_RECORDING_RATE_NOTE"], "recordingRate")
	slider("maxSessions", L["SET_RECORDING_SESSIONS"], Limits.maxSessions.min, Limits.maxSessions.max, 1, tostring)
	slider("maxKB", L["SET_RECORDING_SIZE"], Limits.maxKB.min, Limits.maxKB.max, KB_STEP,
		function(v) return ns.Reports.SizeText(floor(v / KB_STEP + 0.5) * KB_STEP) end, L["SET_RECORDING_LIMITS_NOTE"])

	f.notice = switch(view, card, RECORDING .. "notice", L["SET_RECORDING_NOTICE"])
	View.Disables("notice", f.notice.control, f.notice)
	View.CardText(card, "Small", "text-3", L["SET_RECORDING_NOTICE_NOTE"], 2)
	f.usage = View.CardText(card, "Small", "text-2", "", 12)

	local armed = 0
	local function disarm()
		armed = armed + 1
		f.deleteAll.armed = false
		f.deleteAll:SetLabel(L["SET_RECORDING_DELETE"])
	end
	f.deleteAll = Widgets.Button(card, { text = L["SET_RECORDING_DELETE"], style = "secondary", width = 300,
		onClick = function()
			if not f.deleteAll.armed then
				disarm()
				f.deleteAll.armed = true
				f.deleteAll:SetLabel(L["SET_RECORDING_DELETE_CONFIRM"])
				local mine = armed
				Compat.After(View.CONFIRM_SECONDS, function() if mine == armed then disarm() end end)
				return
			end
			disarm()
			local ok, why = ns.Storage.DeleteAll()
			if ok then say(card, L["SET_RECORDING_DELETED"], nil)
			elseif why == "read-only" then say(card, L["CMD_READ_ONLY"], "warn")
			else say(card, notSaved(why), "warn") end
			view:Refresh()
		end })
	card:Add(f.deleteAll, 12)
	View.Disables("deleteAll", f.deleteAll)
	f.disarmDelete = disarm
	View.CardText(card, "Small", "text-3", L["SET_RECORDING_NAMES"], 12)
	statusLine(card)
	f.recordingDefaults = defaults

	-- the use of the store follows the recordings (registered once, only with the card there is to repaint)
	if ns.Bus and not View.listensSessions then
		View.listensSessions = true
		ns.Bus.On("SESSIONS_CHANGED", View.RefreshAll)
		ns.Bus.On("SESSION_STARTED", View.RefreshAll)
		ns.Bus.On("SESSION_ENDED", View.RefreshAll)
	end
	return card
end

local function refreshRecording(f)
	local function value(key)
		local v = get(RECORDING .. key)
		if v == nil then v = f.recordingDefaults[key] end
		return v
	end
	f.recording.control:SetOn(value("enabled") == true, true)
	f.when:Select(value("when"))
	f.recordingRate:Update(value("rate"))
	for _, key in ipairs({ "maxSessions", "maxKB" }) do f[key]:Update(value(key)) end
	f.notice.control:SetOn(value("notice") == true, true)
	f.notice.control:SetEnabled(ns.ReportGates == nil or ns.ReportGates.On("reports"))   -- no notice without reports
	paintUsage(f)
	f.deleteAll:SetEnabled(not config():IsReadOnly("account"))
end

-- "Reset settings" asks twice: the first click arms the button, a second one within CONFIRM_SECONDS resets.
local function buildReset(_, f, page)
	local card = View.StackCard(page.frame)
	View.CardText(card, "H2", "text-1", L["SET_RESET"], 0)
	local text = monitorOn() and "SET_RESET_TEXT_MONITOR" or "SET_RESET_TEXT"
	if alertsOn() then text = "SET_RESET_TEXT_ALERTS" end
	if recordingOn() then text = "SET_RESET_TEXT_RECORDING" end
	if profilesOn() then text = "SET_RESET_TEXT_PROFILES" end
	View.CardText(card, "Body", "text-2", L[text], 8)
	local armed = 0
	local function disarm()
		armed = armed + 1
		f.reset.armed = false
		f.reset:SetLabel(L["SET_RESET_BUTTON"])
	end
	f.reset = Widgets.Button(card, { text = L["SET_RESET_BUTTON"], style = "secondary", width = 240, onClick = function()
		if not f.reset.armed then
			disarm()
			f.reset.armed = true
			f.reset:SetLabel(L["SET_RESET_CONFIRM"])
			local mine = armed
			Compat.After(View.CONFIRM_SECONDS, function() if mine == armed then disarm() end end)
			return
		end
		disarm()
		-- A reset writes many settings, and the preset of the profile after them: every change of them would draw the
		-- page again, so the views wait and are drawn once, at the end (M24.2, ARC-07).
		View.holding = true
		-- with the profiles: the active profile goes back to its preset, the other two stay (SPEC-07 §4.4)
		local ran, ok = pcall(function()
			if profilesOn() then return ns.Profiles.ResetSettings() end
			return config():ResetSettings()
		end)
		View.holding = false
		if not ran then error(ok, 0) end
		say(card, L[ok and "SET_RESET_DONE" or "CMD_READ_ONLY"], not ok and "warn" or nil)
		if ok and ns.Bus then ns.Bus.Emit("SETTINGS_CHANGED", "account.settings") end
		View.RefreshAll()
	end })
	card:Add(f.reset, 12)
	statusLine(card)
	f.disarmReset = disarm
	return card
end

-- The warning of saved data that is never rewritten (SPEC-02 §3.4).
local function buildReadOnly(f, page)
	local card = View.StackCard(page.frame)
	card.span = true   -- over both columns
	f.readOnly = View.CardText(card, "BodyMedium", "warn", "", 0)
	return card
end

local function refreshSettings(view, f)
	local theme = get("account.settings.theme")
	f.theme.control:Select(theme or Theme.DEFAULT)
	f.activeColour.control:Select(get("account.settings.activeColour") or "theme")
	if f.palette then
		f.palette:Select(get("account.settings.palette") or "standard")
		f.marks:Select(get("account.settings.marks") or "both")
	end
	f.effects.control:SetOn(get("account.settings.effects") ~= false, true)
	f.animations.control:SetOn(get("account.settings.animations") ~= false, true)
	f.font.control:Select(get("account.settings.font") or "addon")
	local language = get("account.settings.language") or "auto"
	f.language:Select(language)
	f.language:ScrollTo(language)
	-- the machine mark of the language this setting stands for (Automatic: the client's, when it has a file)
	local shown = ns.Locale.Resolve(language)
	local machine = ns.Locale.Review(shown) == "machine"
	if machine then
		f.languageMachine:SetFontObject(Theme.LanguageFont(shown, "Small"))
		f.languageMachine:SetText(ns.Locale.Text(shown, "LANGUAGE_MACHINE_NOTE"))
	end
	f.languageMachine:SetShown(machine)
	-- Reload now helps only while the chosen language is not the one on screen
	f.reload:SetEnabled(ns.Locale.Resolve(language) ~= ns.Locale.Active())
	f.lock.control:SetOn(get("char.ui.locked") == true, true)
	f.scaleBox:Update((get("char.ui.scale") or 1) * 100)
	if f.autoHeight then
		f.autoHeight.control:SetOn(get("char.ui.autoHeight") ~= false, true)
		f.maxRows:Update(get("char.ui.maxRows") or ns.Config.WINDOW_DEFAULTS.maxRows)
	end
	f.minimap.control:SetOn(get("account.settings.minimap.hide") ~= true, true)
	if f.profile then refreshProfile(f) end
	if f.viewShow then refreshCombatView(f) end
	if f.warning then refreshMonitor(f) end
	if f.mobsMax then refreshFocus(f) end
	if f.heatRows then refreshHeatmap(f) end
	if f.platesEnabled then refreshPlates(f) end
	if f.vigilEnabled then refreshVigil(f) end
	if f.cooldown then refreshAlerts(f) end
	if f.sigDrop then refreshSignals(f) end
	if f.announceEnabled then refreshAnnounce(f) end
	if f.advEnabled then refreshAdvice(f) end
	if f.when then refreshRecording(f) end

	local cfg = config()
	local why = cfg and (cfg.readOnly.account or cfg.readOnly.char)
	f.readOnly:SetText(why and L[why == "newer" and "SET_READ_ONLY_NEWER" or "SET_READ_ONLY_MIGRATION"] or "")
	f.readOnlyCard:SetShown(why ~= nil)
	for _, card in ipairs(f.page.cards) do
		if card.status then card.status:SetShown((card.status:GetText() or "") ~= "") end
	end
end

local function buildSettingsPage(holder, view)
	local page = View.Column(holder, { columns = true })
	local f = { page = page }
	view.settings = f
	f.readOnlyCard = buildReadOnly(f, page)
	page.cards = { f.readOnlyCard, buildAppearance(view, f, page), buildLanguage(view, f, page) }
	if profilesOn() then
		f.profileCard = buildProfile(view, f, page)
		page.cards[#page.cards + 1] = f.profileCard
	end
	page.cards[#page.cards + 1] = buildWindowCard(view, f, page)
	if clutterOn() then
		f.combatCard = buildCombatView(view, f, page)
		page.cards[#page.cards + 1] = f.combatCard
	end
	if monitorOn() then
		f.monitorCard = buildMonitor(view, f, page)
		page.cards[#page.cards + 1] = f.monitorCard
	end
	if focusOn() then
		f.focusCard = buildFocus(view, f, page)
		page.cards[#page.cards + 1] = f.focusCard
	end
	if heatmapOn() then
		f.heatmapCard = buildHeatmap(view, f, page)
		page.cards[#page.cards + 1] = f.heatmapCard
	end
	if platesOn() then
		f.platesCard = buildPlates(view, f, page)
		page.cards[#page.cards + 1] = f.platesCard
	end
	if vigilOn() then
		f.vigilCard = buildVigil(view, f, page)
		page.cards[#page.cards + 1] = f.vigilCard
	end
	if alertsOn() then
		f.alertsCard = buildAlerts(view, f, page)
		page.cards[#page.cards + 1] = f.alertsCard
	end
	if alertsOn() and coachOn() and signalsOn() then
		f.signalsCard = buildSignals(view, f, page)
		page.cards[#page.cards + 1] = f.signalsCard
	end
	if announceOn() then
		f.announceCard = buildAnnounce(view, f, page)
		page.cards[#page.cards + 1] = f.announceCard
	end
	if alertsOn() and coachOn() and adviceOn() then
		f.adviceCard = buildAdvice(view, f, page)
		page.cards[#page.cards + 1] = f.adviceCard
	end
	if recordingOn() then
		f.recordingCard = buildRecording(view, f, page)
		page.cards[#page.cards + 1] = f.recordingCard
	end
	page.cards[#page.cards + 1] = buildReset(view, f, page)
	f.cards = page.cards
	function page:Refresh() refreshSettings(view, f) end
	return page
end

---------------------------------------------------------------------------------------------------------------------
-- The view: the page selector and the pages
---------------------------------------------------------------------------------------------------------------------
function View.AddPage(id, def)
	if type(id) ~= "string" or type(def) ~= "table" or type(def.build) ~= "function" then return false end
	for _, p in ipairs(View.pages) do if p.id == id then return false end end
	View.pages[#View.pages + 1] = { id = id, labelKey = def.labelKey, order = def.order or 100,
		build = def.build, when = def.when }
	table.sort(View.pages, function(a, b) return a.order < b.order end)
	return true
end

View.AddPage("settings", { labelKey = "PAGE_SETTINGS", order = 10, build = buildSettingsPage })

-- A page that is there only while its `when()` says so (the Features page, with the switch `featuretoggles`): not in the
-- selector, not shown, and a remembered page that is not there opens Settings (SPEC-03 §8.7).
local function available(p) return p.when == nil or p.when() == true end

local function pageDef(id)
	for _, p in ipairs(View.pages) do if p.id == id and available(p) then return p end end
end

-- Whether page `id` exists now.
function View.HasPage(id) return pageDef(id) ~= nil end

-- Leaving the page cancels a first click on either of the buttons that ask twice (and the Features page's).
local function disarmAll(view)
	local f = view.settings
	if f then
		f.disarmReset()
		if f.disarmDelete then f.disarmDelete() end
		if f.disarmProfile then f.disarmProfile() end
	end
	if view.features then view.features.disarm() end
end

function View.Build(parent, opts)
	opts = opts or {}
	local view = CreateFrame("Frame", nil, parent)
	view:SetAllPoints(parent)
	view.holders, view.built = {}, {}

	local items = {}
	for _, p in ipairs(View.pages) do
		if available(p) then items[#items + 1] = { id = p.id, text = L[p.labelKey] } end
	end

	function view:Width()
		local w = self.width or self:GetWidth()
		if not w or w <= 0 then return View.PAGE_WIDTH end
		return min(View.MaxWidth(), w)
	end

	-- Places the cards of the page on screen at the width the view has now.
	function view:Layout()
		local page = self.pageId and self.built[self.pageId]
		if page then
			page:Layout(self:Width())
			self.columns = page.columns
		end
	end

	function view:Refresh()
		if self.refreshing then return end
		self.refreshing = true
		local page = self.pageId and self.built[self.pageId]
		if page and page.Refresh then page:Refresh() end
		self.refreshing = false
		self:Layout()
	end

	-- Shows page `id`, built the first time. False for a page that does not exist.
	function view:ShowPage(id)
		local def = pageDef(id)
		if not def then return false end
		if self.pageId and self.pageId ~= id then disarmAll(self) end
		self.pageId = id
		for other, holder in pairs(self.holders) do holder:SetShown(other == id) end
		if not self.holders[id] then
			local holder = CreateFrame("Frame", nil, self)
			holder:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -View.PAGER_HEIGHT)
			holder:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", 0, 0)
			self.holders[id] = holder
			self.built[id] = def.build(holder, self)
		end
		self.holders[id]:Show()
		if self.pager:Active() ~= id then
			self.selecting = true
			self.pager:Select(id)
			self.selecting = false
		end
		self:Refresh()
		return true
	end

	view.pager = Widgets.Segmented(view, items, function(id)
		if view.selecting then return end
		view:ShowPage(id)
		if opts.onPage then opts.onPage(id) end
	end)
	view.pager:SetPoint("TOPLEFT", view, "TOPLEFT", 0, 0)

	view:SetScript("OnSizeChanged", function(self, width) self.width = width; self:Layout() end)
	view:SetScript("OnShow", function(self) self:Refresh() end)
	view:SetScript("OnHide", function(self) disarmAll(self) end)
	View.instances[#View.instances + 1] = view
	view:ShowPage("settings")
	return view
end

-- Opens the Settings window on the Settings page scrolled to the card `name` (the destinations of SPEC-13 §5.5: profile,
-- combat, monitor, focus, heatmap, plates, vigil, alerts, signals, announce, advice, recording). Returns false when there is
-- no such card (a module that is out, a function that is off): the caller says so or opens the Features page.
function View.ShowCard(name)
	local window = ns.SettingsWindow
	if not window or not window.Open("settings") then return false end
	local view = window.View()
	local card = view and view.settings and view.settings[name .. "Card"]
	if not card then return false end
	view.settings.page:ScrollTo(card)
	return true
end

-- /atw view with nothing out.
function View.ShowCombatView() return View.ShowCard("combat") end

-- Repaints the views on screen (a change made in one shows in the other); a hidden one repaints when it is shown.
-- Nothing while View.holding (*Reset settings*): the one who holds draws them after. Nothing while a profile is being
-- applied: its PROFILE_CHANGED comes last and draws the page once (M23.2).
function View.RefreshAll()
	if View.holding or (ns.Profiles and ns.Profiles.applying) then return end
	for _, view in ipairs(View.instances) do
		if view:IsVisible() then view:Refresh() end
	end
end

---------------------------------------------------------------------------------------------------------------------
-- The panel of the game's Settings window (Options > AddOns)
---------------------------------------------------------------------------------------------------------------------
-- The canvas the game sizes itself: the same view on the theme's background, built the first time it is shown.
local function makePanel()
	local panel = CreateFrame("Frame", nil, Compat.UIParent())
	panel:Hide()
	panel.fill = panel:CreateTexture(nil, "BACKGROUND")
	panel.fill:SetAllPoints(panel)
	Theme.Fill(panel.fill, "bg")
	panel.title = Widgets.Text(panel, "DisplaySmall", "accent-text", "LEFT")
	panel.title:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -14)
	panel.title:SetText(L["ADDON_TITLE"])
	panel.body = CreateFrame("Frame", nil, panel)
	panel.body:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -44)
	panel.body:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -16, 8)
	panel:SetScript("OnShow", function(self)
		if not self.view then self.view = View.Build(self.body) end
	end)
	return panel
end

-- Registers the panel (once). Returns true, or false and why: "unavailable" or "failed".
function View.RegisterPanel()
	if View.panel then return true end
	if not Compat.HasSettingsPanel() then
		View.panelStatus = "unavailable"
		return false, "unavailable"
	end
	local panel = makePanel()
	local category, why = Compat.RegisterSettingsPanel(panel, L["ADDON_TITLE"])
	if not category then
		View.panelStatus = why
		return false, why
	end
	View.panel, View.category, View.panelStatus = panel, category, "registered"
	return true
end

-- The line of /atw debug (English, fixed words).
function View.DebugLines()
	return { "game settings panel: " .. (View.panelStatus or "not tried") }
end

if ns.Bus then
	ns.Bus.On("CONFIG_LOADED", View.RefreshAll)
	-- a batch of changes (Reset settings) redraws the page once, at its last one (SPEC-11 §13.3)
	ns.Bus.On("CONFIG_CHANGED", function()
		if not (ns.Config and ns.Config.more) then View.RefreshAll() end
	end)
	-- a change of the look comes with a CONFIG_CHANGED, whose listener above draws the page: once, not twice (M24.2)
	ns.Bus.On("THEME_CHANGED", function()
		if not ns.Bus.Emitting("CONFIG_CHANGED") then View.RefreshAll() end
	end)
	ns.Bus.On("DEMO_CHANGED", View.RefreshAll)
	ns.Bus.On("ENTERING_WORLD", View.RefreshAll)
	ns.Bus.On("PROFILE_CHANGED", View.RefreshAll)
	ns.Bus.On("PROFILE_ROLE_READ", View.RefreshAll)
	ns.Bus.On("RAID_FRAMES_READ", View.RefreshAll)
	-- the Advice card's line: made again when the book changes (a change of the spells or of its settings)
	ns.Bus.On("ABILITY_BOOK_CHANGED", View.RefreshAll)
end
if ns.OnEnable then ns.OnEnable(function() View.RegisterPanel() end) end
if ns.addon then
	ns.addon.Settings = View
	ns.addon:AddDebugSection("Settings", function() return View.DebugLines() end)
end
