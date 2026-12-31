-- PlateBadges: the player's threat on a Plateswarden plate (M15.3, SPEC-10 §15.3-§15.5, §15.8; SPEC-03 §3; ui-style
-- 3.3). Threatwarden's own. Lua 5.1. It draws what Data/PlateThreat.lua (the core, ns.PlateThreat) keeps for the plate's
-- token and reads nothing of the game.
--
--   * the badge: the state pill of the threat list (Widgets.StateBadge, its small form: 12 high, an 8 point icon, the
--     word at 9 points, round ends; the colour of the palette), its right edge 11 points left of the bar, centred on it;
--     with `plates.compact` (M15.4, §15.5) the icon alone, in a circle of 12;
--   * at the right, from x 122, three cells: the holder mark (the `tank` icon; *Words only*: *Aggro*), the number (the
--     scaled percentage, or `+12`: the margin of the tank holding the mob, Q80) and the change (an arrow, or `~4 s` with
--     the `predict` mark; *Words only*: `+`, `-`, `=` and the time without the icon). *state only* has no number and no
--     change. UNKNOWN: `?` and the short reason, alone (a plate takes no mouse, so there is no tooltip);
--   * nothing at all out of combat, before the first read, or for a mob whose list the player is not on: the slot says
--     `state` false and the pill and the texts are hidden;
--   * above the name (M15.5, §15.7), on the one plate whose slot says so (`advice`): a centred line with the `coach`
--     icon (*Words only*: the word) and the short form of the Coach's tip, in the token of that plate's badge (`text-1`
--     without a badge), at most ADVICE_MAX wide (the game cuts it); the icon alone for a tip without a short form.
--     Which plate and which words are Data/PlateThreat.lua's. With a threat tool on that plate (M16.4, SPEC-04 §9.6,
--     the slot's `tool`) its icon (10, with the game's cooldown on it) and its name from the game (`PlateName`) follow
--     the words, the line still at most ADVICE_MAX: the short form keeps its width and the game cuts the name; "words
--     only": the name without the icon. With the slot's `veil` (M18.9: X1, and the client hides whether the cast can be
--     interrupted) the whole line is shown or hidden by the game, with that flag (Compat.Plates.ShowInterruptible): handed
--     over at each drawing and at each cast or change of the flag; any other advice puts the line's alpha back.
--
-- The widgets are made the first time a plate shows a state, so with the switch `platethreat` off nothing is made. A text
-- is written only when what it shows changes; the texts and the icons have their contour in `bg` as the name has
-- (SPEC-09 Q73). Nothing takes the mouse (NP-06). UI/Plates.lua says when: PLATE_THREAT_CHANGED, a plate taken, a theme,
-- palette or marks change, a plate given back.
local _, mod = ...
local ns = mod and mod.ns   -- the core's private namespace (Module.lua, ADR 0026)
if not ns then return end   -- the core refused the module: nothing of it runs

local Badges = {}
ns.PlateBadges, ns.modules.PlateBadges = Badges, Badges

local Theme, Assets, Widgets, Parts, Data = ns.Theme, ns.Assets, ns.Widgets, ns.PlateParts, ns.PlateThreat
local Registry, CPlates = ns.Plates, ns.Compat.Plates
local L = ns.L
local tostring = tostring
local max, min = math.max, math.min

-- The measures of SPEC-10 §7.1 and §15.4: the cells at the right (10, 28 and 30 points, 2 apart).
Badges.MARK, Badges.NUMBER, Badges.CHANGE, Badges.CELL_GAP = 10, 28, 30, 2
Badges.HEIGHT = 14
Badges.ICON = 10
Badges.PREDICT = 8      -- the prediction mark, so that `~10 s` fits the change cell beside it
Badges.STATE_ID = Parts.STATE_ID
-- The advice line (§7.1): at most 140 wide, the mark 10 and 2 points from the text.
Badges.ADVICE_MAX, Badges.ADVICE_GAP = 140, 2
-- The threat tool after the short form (SPEC-04 §9.6): TOOL_BEFORE points after the words, the icon, 2 points, the name.
Badges.TOOL_BEFORE, Badges.TOOL_ICON = 4, 10
-- The short reason of an UNKNOWN (SPEC-10 §15.4); any other word reads as not available.
Badges.WHY = { secret = "PLATE_WHY_SECRET", stale = "PLATE_WHY_STALE", missing = "PLATE_WHY_MISSING",
	error = "PLATE_WHY_ERROR", ["no-unit"] = "PLATE_WHY_NO_UNIT" }
local ARROWS = { up = "trend-up", down = "trend-down", flat = "trend-flat" }

-- Counters (numbers only).
Badges.stats = { built = 0, appeared = 0 }
-- The advice lines that show a threat tool now (a set of their tables, one per plate at most).
Badges.toolLines = {}

-- The texts of the numbers, made once each.
local percents, margins, times = {}, {}, {}
local function percentText(n)
	local s = percents[n]
	if not s then
		s = ("%d %%"):format(n)   -- as the threat list's number
		percents[n] = s
	end
	return s
end
local function marginText(n)
	local s = margins[n]
	if not s then
		s = n > 0 and ("+" .. n) or tostring(n)   -- as the threat list's margin
		margins[n] = s
	end
	return s
end
local function timeText(n)
	local s = times[n]
	if not s then
		s = L.MON_TIME:format(n)
		times[n] = s
	end
	return s
end

---------------------------------------------------------------------------------------------------------------------
-- Elements: a text or an icon with its contour, shown, written and tinted only when it changes
---------------------------------------------------------------------------------------------------------------------
local function textElement(parent, token, font)
	local region, copies = Parts.Text(parent, font or "PlateLevel", token)
	Parts.SetShown(region, copies, false)
	return { region = region, copies = copies, shown = false, value = false, token = token }
end

local function iconElement(parent, name, size, token)
	local copies = {}
	local region = parent:CreateTexture(nil, "OVERLAY")
	region:SetTexture(Assets.textures.icons.path)
	region:SetSize(size, size)
	region:SetTexCoord(Assets.IconCoords(name))
	Theme.Tint(region, token)
	for i = 1, #Parts.HALO do
		local copy = parent:CreateTexture(nil, "ARTWORK")
		copy:SetTexture(Assets.textures.icons.path)
		copy:SetSize(size, size)
		copy:SetTexCoord(Assets.IconCoords(name))
		copy:SetPoint("CENTER", region, "CENTER", Parts.HALO[i][1], Parts.HALO[i][2])
		Theme.Tint(copy, "bg")
		copies[i] = copy
	end
	Parts.SetShown(region, copies, false)
	return { region = region, copies = copies, shown = false, name = name, token = token }
end

local function put(el, shown)
	if el and el.shown ~= shown then
		el.shown = shown
		Parts.SetShown(el.region, el.copies, shown)
	end
end

local function write(el, value)
	if el.value ~= value then
		el.value = value
		Parts.SetText(el.region, el.copies, value)
	end
end

local function image(el, name)
	if el.name ~= name then
		el.name = name
		el.region:SetTexCoord(Assets.IconCoords(name))
		for i = 1, #el.copies do el.copies[i]:SetTexCoord(Assets.IconCoords(name)) end
	end
end

local function tint(el, token, isText)
	if el.token ~= token then
		el.token = token
		if isText then Theme.Text(el.region, token) else Theme.Tint(el.region, token) end
	end
end

-- Every region of this file has one point, LEFT: setting it again moves it (no clearing, nothing made).
local function at(region, anchor, point, x)
	region:SetPoint("LEFT", anchor, point, x, 0)
end

---------------------------------------------------------------------------------------------------------------------
-- Building the regions of one of our frames, and placing them as the marks setting asks
---------------------------------------------------------------------------------------------------------------------
local function build(f)
	local t = { shown = false, mode = false, change = false }
	f.threat = t
	Badges.stats.built = Badges.stats.built + 1

	local badge = Widgets.StateBadge(f, { small = true })
	badge:SetPoint("RIGHT", f, "LEFT", Parts.SLOTS.badge.right, 0)
	badge:Hide()
	t.badge = badge

	local right = CreateFrame("Frame", nil, f)
	right:SetSize(Data.RIGHT_MAX, Badges.HEIGHT)
	right:SetPoint("LEFT", f, "LEFT", Parts.SLOTS.right.left, 0)
	right:EnableMouse(false)
	right:Hide()
	t.right = right

	-- the change cell: one point the change's parts start from
	local cell = CreateFrame("Frame", nil, right)
	cell:SetSize(1, Badges.HEIGHT)
	cell:EnableMouse(false)
	t.cell = cell

	t.mark = iconElement(right, "tank", Badges.ICON, "text-2")
	at(t.mark.region, right, "LEFT", 0)
	t.number = textElement(right, "text-1")
	t.why = textElement(right, "text-3")
	at(t.why.region, right, "LEFT", 0)
	t.arrow = iconElement(cell, "trend-flat", Badges.ICON, "text-2")
	at(t.arrow.region, cell, "LEFT", 0)
	t.predict = iconElement(cell, "predict", Badges.PREDICT, "text-2")
	t.time = textElement(cell, "text-2")
	return t
end

-- The words of "words only", made the first time they are needed (with the default marks none is made).
local function words(t)
	if t.markWord then return end
	t.markWord = textElement(t.right, "text-2")
	at(t.markWord.region, t.right, "LEFT", 0)
	write(t.markWord, L[Theme.MARK_WORDS.holder])
	t.arrowWord = textElement(t.cell, "text-2")
	at(t.arrowWord.region, t.cell, "LEFT", 0)
	t.predictWord = textElement(t.cell, "text-2")
	write(t.predictWord, L[Theme.MARK_WORDS.predict])
end

-- The cells: fixed with the icons; with the words each follows the one before it, so that *Aggro* does not cover the
-- number.
local function layout(t, mode)
	t.mode, t.change = mode, false
	local gap = Badges.CELL_GAP
	if mode == "text" then
		words(t)
		at(t.number.region, t.markWord.region, "RIGHT", gap)
		at(t.cell, t.number.region, "RIGHT", gap)
		at(t.time.region, t.cell, "LEFT", 0)
		put(t.mark, false)
		put(t.arrow, false)
		put(t.predict, false)
	else
		at(t.number.region, t.right, "LEFT", Badges.MARK + gap)
		at(t.cell, t.right, "LEFT", Badges.MARK + gap + Badges.NUMBER + gap)
		at(t.time.region, t.cell, "LEFT", Badges.PREDICT + 1)
		put(t.markWord, false)
		put(t.arrowWord, false)
		put(t.predictWord, false)
	end
end

---------------------------------------------------------------------------------------------------------------------
-- The change cell: the time of a predicted overtake, or the arrow; the prediction mark with either, or alone
---------------------------------------------------------------------------------------------------------------------
local function change(t, slot, unknown)
	local timeIn = not unknown and slot.timeIn
	local arrow = not unknown and not timeIn and slot.arrow
	local predict = not unknown and (slot.predict or (timeIn and true) or false)
	local text = t.mode == "text"

	-- where the prediction mark sits: after the arrow, or at the start of the cell
	local kind = arrow and "arrow" or "alone"
	if t.change ~= kind then
		t.change = kind
		if text then
			if arrow then at(t.predictWord.region, t.arrowWord.region, "RIGHT", 1)
			else at(t.predictWord.region, t.cell, "LEFT", 0) end
		else
			at(t.predict.region, t.cell, "LEFT", arrow and (Badges.ICON + 1) or 0)
		end
	end

	if arrow then
		local name = ARROWS[arrow] or "trend-flat"
		local token = slot.low and "text-3" or "text-2"
		if text then
			write(t.arrowWord, L[Theme.MARK_WORDS[name]])
			tint(t.arrowWord, token, true)
			put(t.arrowWord, true)
		else
			image(t.arrow, name)
			tint(t.arrow, token)
			put(t.arrow, true)
		end
	else
		put(text and t.arrowWord or t.arrow, false)
	end

	if timeIn then
		write(t.time, timeText(timeIn))
		put(t.time, true)
	else
		put(t.time, false)
	end

	-- "words only": the time already starts with "~", so it carries the mark itself (SPEC-10 §15.4)
	if text then put(t.predictWord, predict and not timeIn or false)
	else put(t.predict, predict) end
end

---------------------------------------------------------------------------------------------------------------------
-- The badge: the list's pill, or with `plates.compact` its icon alone
---------------------------------------------------------------------------------------------------------------------
local compact = false

-- `plates.compact` (a missing key is off), read when it may have changed.
function Badges.ReadSettings()
	local Config = ns.Config
	compact = (Config and Config.db and Config:Get("account.settings.plates.compact") == true) or false
end

local function pill(t, id)
	local badge = t.badge
	local state, form = badge:GetState() ~= id, t.compact ~= compact
	if not (state or form) then return end
	if state then badge:SetState(id) end   -- the widget sets its full width
	if form then   -- the word and the icon's place change with the form only
		t.compact = compact
		badge.label:SetShown(not compact)
		badge.icon:ClearAllPoints()
		if compact then badge.icon:SetPoint("CENTER", badge, "CENTER", 0, 0)
		else badge.icon:SetPoint("LEFT", badge, "LEFT", 4, 0) end   -- as StateBadge's small form
	end
	local slot = Parts.SLOTS.badge   -- compact: a circle; else the widget's own width (its `pad`), cut at BADGE_MAX
	local word = min(badge.label:GetStringWidth() + badge.pad, Data.BADGE_MAX)
	badge:SetWidth(compact and slot.compact or max(2 * slot.height, word))
end

---------------------------------------------------------------------------------------------------------------------
-- The advice line above the name (§15.7), made the first time a plate gets one
---------------------------------------------------------------------------------------------------------------------
local function buildAdvice(f, t)
	local line = CreateFrame("Frame", nil, f)
	line:SetSize(Badges.ICON, Parts.SLOTS.advice.height)
	line:SetPoint("BOTTOM", f, "TOP", 0, Parts.SLOTS.advice.bottom)
	line:EnableMouse(false)
	line:Hide()
	local a = { line = line, shown = false, value = nil, mode = false, textAt = false, veiled = false }
	a.icon = iconElement(line, "coach", Badges.ICON, "text-1")
	at(a.icon.region, line, "LEFT", 0)
	a.text = textElement(line, "text-1", "PlateName")
	t.advice = a
	return a
end

-- The game's cooldown of the tool, handed to the icon of the line (again at each check of the book).
local function fillTool(a)
	local _, _, demo, spell = Data.ToolFace(a.slot)
	if spell and not demo and a.toolIcon and a.toolIcon.drawn then a.toolIcon:Fill(spell) end
end

-- The tool after the words, in what is left of ADVICE_MAX. `x` is the line's width so far. Returns the new width.
local function toolLayout(a, x, words)
	local name, texture, demo
	if a.toolSeq then name, texture, demo = Data.ToolFace(a.slot) end
	local drawIcon, wanted = false, 0
	if name and not demo then   -- a demo tip never goes on a plate (§15.7)
		local before = Badges.TOOL_BEFORE
		local mark = words and 0 or Badges.TOOL_ICON
		local free = Badges.ADVICE_MAX - x - before - mark
		drawIcon = not words and free >= 0
		if drawIcon then
			if not a.toolIcon then a.toolIcon = Widgets.ToolIcon(a.line, Badges.TOOL_ICON) end
			a.toolIcon:SetTool(texture)
			a.toolIcon:SetPoint("LEFT", a.line, "LEFT", x + before, 0)
			free = free - 2
		end
		if free > 0 then
			if not a.toolName then a.toolName = textElement(a.line, "text-1", "PlateName") end
			local label = a.toolName
			write(label, name)
			label.region:SetWidth(0)
			wanted = min(label.region:GetStringWidth(), free)
			label.region:SetWidth(wanted)
			for i = 1, #label.copies do label.copies[i]:SetWidth(wanted) end
			at(label.region, a.line, "LEFT", x + before + (drawIcon and mark + 2 or 0))
		end
		if drawIcon then x = x + before + mark + (wanted > 0 and 2 + wanted or 0)
		elseif wanted > 0 then x = x + before + wanted end
	end
	if a.toolName then put(a.toolName, wanted > 0) end
	if a.toolIcon then
		a.toolIcon.drawn = drawIcon
		a.toolIcon:SetShown(drawIcon)
	end
	return x
end

-- The mark and the words, and the line's width around them: written when the advice, its tool or the marks change.
local function adviceLayout(a, value, mode, toolSeq)
	a.value, a.mode, a.toolSeq = value, mode, toolSeq
	local words = mode == "text"
	local mark = Badges.ICON
	if words then
		if not a.word then
			a.word = textElement(a.line, a.icon.token, "PlateName")
			at(a.word.region, a.line, "LEFT", 0)
			write(a.word, L[Theme.MARK_WORDS.coach])
		end
		mark = a.word.region:GetStringWidth()
	end
	put(a.icon, not words)
	if a.word then put(a.word, words) end
	local width = mark
	if value ~= true then
		local region = a.text.region
		write(a.text, L[value])
		if a.textAt ~= mark then
			a.textAt = mark
			at(region, a.line, "LEFT", mark + Badges.ADVICE_GAP)
		end
		local free = Badges.ADVICE_MAX - mark - Badges.ADVICE_GAP
		region:SetWidth(0)   -- measured as long as it is, then cut where the line ends
		local wanted = min(region:GetStringWidth(), free)
		region:SetWidth(wanted)
		for i = 1, #a.text.copies do a.text.copies[i]:SetWidth(wanted) end
		width = mark + Badges.ADVICE_GAP + wanted
		put(a.text, true)
	else
		put(a.text, false)
	end
	a.line:SetWidth(toolLayout(a, width, words))
end

-- `value`: false none, true the mark alone, or the locale key of the short form; `id` the badge's state, nil without;
-- `slot` the plate's slot, whose `tool` (false: none) says which tool follows the words.
local function advise(f, t, value, id, mode, slot)
	local a = t.advice
	if a and a.veiled and not (value and slot.veil) then
		a.veiled = false
		a.line:SetAlpha(1)
	end
	if not value then
		if a and a.shown then
			a.shown = false
			a.line:Hide()
			Badges.toolLines[a] = nil
		end
		return
	end
	a = a or buildAdvice(f, t)
	a.slot = slot
	if slot.veil then
		local e = Registry.Entry(f.unit)
		a.veiled = CPlates.ShowInterruptible(a.line, f.unit, e and e.cast)
		if not a.veiled then value = "COACH_SHORT_MAY_INTERRUPT" end   -- not handed over: the words that promise nothing
	end
	local toolSeq = slot.tool or false
	local laid = a.value ~= value or a.mode ~= mode or a.toolSeq ~= toolSeq
	-- the game's cooldown is handed over again only for a new tool or a line that appears, not for new words
	local toolNew = a.toolSeq ~= toolSeq or a.mode ~= mode
	if laid then adviceLayout(a, value, mode, toolSeq) end
	local token = id and Theme.State(id).token or "text-1"
	tint(a.icon, token)
	tint(a.text, token, true)
	if a.word then tint(a.word, token, true) end
	local appears = not a.shown
	if appears then
		a.shown = true
		a.line:Show()
	end
	if toolSeq and (toolNew or appears) then
		Badges.toolLines[a] = true   -- every plate with a tool gets the cooldown handed over again at a check
		fillTool(a)
	end
end

---------------------------------------------------------------------------------------------------------------------
-- The view's calls
---------------------------------------------------------------------------------------------------------------------
local function hideBadge(t)
	if t.shown then
		t.shown = false
		t.badge:Hide()
		t.right:Hide()
	end
end

-- Our frame no longer shows anything of the threat.
function Badges.Clear(f)
	local t = f.threat
	if t then
		hideBadge(t)
		advise(f, t, false)
	end
end

-- A cast began on the plate, or its flag changed: the line the game shows or hides gets the flag of now.
function Badges.Cast(f)
	local a = f.threat and f.threat.advice
	if not (a and a.shown and a.slot.veil) then return end
	local e = Registry.Entry(f.unit)
	if e and e.cast then Badges.Update(f) end
end

-- Draws what the slot of f.unit keeps now (or nothing).
function Badges.Update(f)
	local unit = f.unit
	local slot = unit and Data and Data.Of(unit)
	local state = slot and slot.state
	local advice = slot and slot.advice or false
	if not state and not advice then
		Badges.Clear(f)
		return
	end
	local t = f.threat or build(f)
	local mode = Theme.MarksMode()
	advise(f, t, advice, state and (slot.ward and "ward" or Badges.STATE_ID[state] or "unknown") or nil, mode, slot)
	if not state then
		hideBadge(t)
		return
	end
	if t.mode ~= mode then layout(t, mode) end

	local id = slot.ward and "ward" or Badges.STATE_ID[state] or "unknown"
	pill(t, id)

	local unknown = id == "unknown"
	local holds = not unknown and slot.holds == true
	if mode == "text" then put(t.markWord, holds) else put(t.mark, holds) end

	local number = not unknown and slot.number
	if number then
		write(t.number, slot.numberKind == "margin" and marginText(number) or percentText(number))
		put(t.number, true)
	else
		if mode == "text" then write(t.number, "") end   -- the change follows the number's right edge
		put(t.number, false)
	end

	if unknown then
		local reason = slot.reason or "missing"
		if t.reason ~= reason then
			t.reason = reason
			write(t.why, L.PLATE_UNKNOWN_MARK .. " " .. L[Badges.WHY[reason] or Badges.WHY.missing])
		end
		put(t.why, true)
	else
		put(t.why, false)
	end

	change(t, slot, unknown)

	if not t.shown then
		t.shown = true
		Badges.stats.appeared = Badges.stats.appeared + 1
		t.badge:Show()
		t.right:Show()
	end
end

-- The book checked the watched tools again: their cooldowns go to every line that shows one (one per plate).
if ns.Bus then
	ns.Bus.On("ABILITY_TOOL_CHECKED", function()
		for a in pairs(Badges.toolLines) do
			if a.shown and a.toolSeq then fillTool(a) end
		end
	end)
end

if ns.addon then ns.addon.PlateBadges = Badges end
