-- News: the window of the What's new popup and the view the core opens (M25.3, M25.5; SPEC-13 §2, §8; ui-style §3.16). Lua 5.1.
-- Threatwarden's own.
--
-- A `Widgets.Dialog` without a veil (Q164): the game behind stays visible and clickable, the window is dragged aside, Esc
-- closes it the way it closes the addon's other windows and no key is taken (WN-06). Two pages made once and drawn again at
-- every change: the summary (up to four pieces, the other versions of this opening) and the detail of a piece (what it is,
-- two or three steps, the button of its setting). The dots and the arrows of the foot stay inside the version on screen. The
-- logo, 18 % over the card, is the texture of this folder; its edge fades out by itself.
--
--   News.Show(list, skipped)   draws list[1] (the versions of News.Offer, the newest first) and returns true once the window is on
--                              the screen: the core writes the version as seen only then (WN-01)
--   News.METRICS               the room of the window, in points: tools/check_fonts.py, tools/mockup_news.py and the test read it
--                              from this file, so that what is measured is what is drawn
--
-- A fight that starts closes it (WN-08, COMBAT_STARTED); it does not come back, the version is already seen. No game API is
-- named here (ARC-02): CreateFrame, Core/Compat.lua and the widgets of the core.
local _, News = ...
local ns = News.ns
if not ns then return end   -- refused by the core (Module.lua)

local Theme, Widgets, Assets, Compat = ns.Theme, ns.Widgets, ns.Assets, ns.Compat
local max, min = math.max, math.min

News.NAME = "AzerothThreatwardenNews"   -- a name, so that Esc closes it (UISpecialFrames)
News.LOGO = "Interface\\AddOns\\AzerothThreatwarden_News\\Media\\logo_news_256.tga"

-- The room of the window, in points (ui-style §3.16). Written one `name = number` after another: the checks of the repository
-- read this block as text. The line heights are the nominal ones of each size; the window asks the client for the real ones.
News.METRICS = {
	width = 560, minHeight = 520, maxHeight = 600, pad = 24, logo = 560, opacity = 0.18, minScale = 0.75,
	eyebrow = 15, title = 35, headGap = 8,
	piecePad = 12, pieceCircle = 42, pieceGap = 14, arrow = 16, arrowGap = 12, textGap = 1, lineT = 20, lineL = 18,
	othersGap = 14, others = 16, footGap = 16, footCircle = 38, footGapBetween = 10, dot = 8, dotOpen = 10, dotGap = 8,
	backRow = 28, headMargin = 14, headCircle = 50, lineH = 27, lineW = 20, whatGap = 6,
	stepPad = 12, stepCircle = 30, stepGap = 12, lineS = 20, buttonGap = 16, buttonHeight = 36, buttonPad = 18,
	cross = 28, crossIcon = 16, maxItems = 4, maxSteps = 3,
}
local M = News.METRICS
local INNER = M.width - 2 * M.pad
local ROOM_PIECE = INNER - M.pieceCircle - M.pieceGap - M.arrow - M.arrowGap   -- the room of a piece's texts
local ROOM_HEAD = INNER - M.headCircle - M.headMargin
local ROOM_STEP = INNER - M.stepCircle - M.stepGap

-- The five font objects of the window, made when the window is first built (the rest uses H1, H2 and Body).
News.FONTS = {
	NewsTitle = { "textSemiBold", 28 }, NewsHead = { "textSemiBold", 21 }, NewsText = { "text", 15 },
	NewsLine = { "text", 14 }, NewsLabel = { "textSemiBold", 12 },
}

local state = { list = {}, skipped = false, at = 1, page = 0, details = {} }
News.state = state

local function textKey(version, id, suffix)
	return "N" .. (version:gsub("%.", "_")) .. "_" .. id .. "_" .. suffix
end

---------------------------------------------------------------------------------------------------------------------
-- Pieces
---------------------------------------------------------------------------------------------------------------------
local function config(path) return ns.Config and ns.Config:Get(path) end

-- A FontString: `id` a font object, `token` its colour, `width` its room (it wraps there).
local function text(parent, id, token, width)
	local fs = Theme.NewText(parent, id, token, "OVERLAY")
	fs:SetJustifyH("LEFT")
	fs:SetJustifyV("TOP")
	if fs.SetNonSpaceWrap then fs:SetNonSpaceWrap(true) end   -- Chinese and Japanese break between characters
	if width then fs:SetWidth(width) end
	return fs
end

-- A white shape of the core tinted with `token`, on an explicit draw layer (never left to the creation order).
local function circle(parent, size, token)
	local c = Theme.Slice(parent, "circle", token, "ARTWORK")
	c:SetSize(size, size)
	return c
end

local function icon(parent, name, size, token, mirror)
	local t = parent:CreateTexture(nil, "OVERLAY")
	t:SetTexture(Assets.textures.icons.path)
	local left, right, top, bottom = Assets.IconCoords(name)
	if left then
		if mirror then left, right = right, left end
		t:SetTexCoord(left, right, top, bottom)
	end
	t:SetSize(size, size)
	Theme.Tint(t, token)
	return t
end

-- The tooltip of a button: the word of the key it holds now (`tipKey`; the last page's arrow says Done).
local function tip(frame, key)
	frame.tipKey = key
	Widgets.Tooltip.Attach(frame, function(self) return News.L[self.tipKey] end, "TOP")
end

-- The height `fs` takes with `value` written in a room of `width` points.
local function measure(fs, value, width)
	fs:SetWidth(width)
	fs:SetText(value)
	return fs:GetStringHeight() or 0
end

local function at(region, point, parent, relative, x, y)
	region:ClearAllPoints()
	region:SetPoint(point, parent, relative, x, y)
end

---------------------------------------------------------------------------------------------------------------------
-- Building (once)
---------------------------------------------------------------------------------------------------------------------
local show, go   -- below

local function buildRow(p)
	local row = CreateFrame("Button", nil, p)
	row:SetWidth(INNER)
	row.hover = row:CreateTexture(nil, "BACKGROUND")
	Theme.Fill(row.hover, "surface-3", 0)
	row.hover:SetAllPoints(row)
	row.circle = circle(row, M.pieceCircle, "secondary-container")
	row.icon = icon(row, "star", 20, "accent-text")
	row.title = text(row, "H1", "text-1", ROOM_PIECE)
	row.line = text(row, "NewsLine", "text-2", ROOM_PIECE)
	row.arrow = icon(row, "chevron", M.arrow, "accent-text")
	row.border = row:CreateTexture(nil, "BORDER")
	Theme.Fill(row.border, "border")
	row.border:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 0)
	row.border:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 0, 0)
	row.border:SetHeight(Theme.Px(1))
	row:SetScript("OnEnter", function(self) if self.target then Theme.Fill(self.hover, "surface-3", 1) end end)
	row:SetScript("OnLeave", function(self) Theme.Fill(self.hover, "surface-3", 0) end)
	row:SetScript("OnClick", function(self) if self.target then go(self.frameOwner, self.target) end end)
	return row
end

local function buildSummary(f)
	local p = CreateFrame("Frame", nil, f)
	p:SetAllPoints(f)
	p.eyebrow = text(p, "NewsLabel", "accent-text", INNER - M.cross)
	p.eyebrow:SetPoint("TOPLEFT", p, "TOPLEFT", M.pad, -M.pad)
	p.title = text(p, "NewsTitle", "text-1", INNER - M.cross)
	p.title:SetPoint("TOPLEFT", p, "TOPLEFT", M.pad, -(M.pad + M.eyebrow))
	p.rows = {}
	for i = 1, M.maxItems do
		p.rows[i] = buildRow(p)
		p.rows[i].frameOwner = f
	end
	-- the other versions of this opening: the word, then each number (a click opens its summary)
	p.word = text(p, "Body", "text-2")
	p.versions, p.dots = {}, {}
	for i = 1, 2 do
		local b = CreateFrame("Button", nil, p)
		b.label = text(b, "Body", "accent-text")
		b.label:SetPoint("LEFT", b, "LEFT", 0, 0)
		b:SetHeight(M.others + 4)
		b:SetScript("OnClick", function(self) show(f, self.index) end)
		p.versions[i] = b
		p.dots[i] = text(p, "Body", "text-2")
	end
	return p
end

local function buildDetail(f)
	local p = CreateFrame("Frame", nil, f)
	p:SetAllPoints(f)
	p.back = CreateFrame("Button", nil, p)
	p.back:SetPoint("TOPLEFT", p, "TOPLEFT", M.pad, -M.pad)
	p.back.icon = icon(p.back, "arrow_left", M.crossIcon, "accent-text")
	p.back.icon:SetPoint("LEFT", p.back, "LEFT", 0, 0)
	p.back.label = text(p.back, "H2", "accent-text")
	p.back.label:SetPoint("LEFT", p.back.icon, "RIGHT", 6, 0)
	p.back:SetHeight(M.backRow)
	p.back:SetScript("OnClick", function() go(f, 0) end)
	p.circle = circle(p, M.headCircle, "secondary-container")
	p.icon = icon(p, "star", 24, "accent-text")
	p.title = text(p, "NewsHead", "text-1", ROOM_HEAD)
	p.what = text(p, "NewsText", "text-2", INNER)
	p.steps = {}
	for i = 1, M.maxSteps do
		local row = CreateFrame("Frame", nil, p)
		row:SetWidth(INNER)
		row.circle = circle(row, M.stepCircle, "secondary-container")
		row.number = text(row, "H2", "accent-text")
		row.number:SetWidth(M.stepCircle)
		row.number:SetJustifyH("CENTER")
		row.text = text(row, "NewsText", "text-1", ROOM_STEP)
		row.border = row:CreateTexture(nil, "BORDER")
		Theme.Fill(row.border, "border")
		row.border:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 0)
		row.border:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 0, 0)
		row.border:SetHeight(Theme.Px(1))
		p.steps[i] = row
	end
	-- the button: a full pill in the accent; a white pill over it shows the pointer
	local b = CreateFrame("Button", nil, p)
	b:SetHeight(M.buttonHeight)
	b.fill = Theme.Slice(b, "pill", "accent", "BACKGROUND")
	b.fill:SetAllPoints(b)
	b.over = Theme.Slice(b, "pill", nil, "ARTWORK")
	b.over:SetAllPoints(b)
	b.over:SetVertexColor(1, 1, 1, 1)   -- theme-ok: the white of the pointer layer, as the core's buttons
	b.over:SetAlpha(0)
	b.label = text(b, "H2", "on-accent")
	b.label:SetPoint("CENTER", b, "CENTER", 0, 0)
	b:SetScript("OnEnter", function(self) self.over:SetAlpha(Widgets.HOVER) end)
	b:SetScript("OnLeave", function(self) self.over:SetAlpha(0) end)
	b:SetScript("OnClick", function(self)
		f:Hide()   -- closed, and the Settings opened where the piece says; a card that is not there: the Features page says why
		local destination = self.destination or "features"
		local card = destination:match("^settings:(.+)$")
		local view = ns.Settings
		if card and view and view.ShowCard and view.ShowCard(card) then return end
		if ns.SettingsWindow then ns.SettingsWindow.Open("features") end
	end)
	p.button = b
	return p
end

-- A round button of the foot: a circle and the icon over it.
local function foot(f, name, key)
	local b = CreateFrame("Button", nil, f.chrome)
	b:SetSize(M.footCircle, M.footCircle)
	b.circle = circle(b, M.footCircle, "secondary-container")
	b.circle:SetPoint("CENTER", b, "CENTER", 0, 0)
	b.icon = icon(b, name, M.crossIcon, "accent-text", false)
	b.icon:SetPoint("CENTER", b, "CENTER", 0, 0)
	b.over = Theme.Slice(b, "circle", nil, "ARTWORK")
	b.over:SetAllPoints(b)
	b.over:SetVertexColor(1, 1, 1, 1)   -- theme-ok: the white of the pointer layer, as the core's buttons
	b.over:SetAlpha(0)
	b:SetScript("OnEnter", function(self) self.over:SetAlpha(Widgets.HOVER) end)
	b:SetScript("OnLeave", function(self) self.over:SetAlpha(0) end)
	tip(b, key)
	return b
end

-- The five font objects: their specs join the core's table and the core's own setup builds them, with the language and the
-- source the others follow, and every later setup (the setting *Font*, a language of another script) keeps them too.
local function makeFonts()
	for id, spec in pairs(News.FONTS) do
		if not Theme.fontSpecs[id] then Theme.fontSpecs[id] = spec end
	end
	Theme.SetupFonts()
end

local function build()
	makeFonts()
	local f = Widgets.Dialog(nil, News.NAME, { width = M.width, height = M.minHeight, veil = false })
	-- the logo: over the card's fill, under every text (the pages are child frames, which draw over a frame's own regions)
	f.logo = f:CreateTexture(nil, "BORDER", nil, 2)
	f.logo:SetTexture(News.LOGO)
	f.logo:SetAlpha(M.opacity)
	f.logo:SetPoint("CENTER", f, "CENTER", 0, 0)
	f.summary, f.detail = buildSummary(f), buildDetail(f)
	f.detail:Hide()
	-- what both pages share: the cross and the foot
	f.chrome = CreateFrame("Frame", nil, f)
	f.chrome:SetAllPoints(f)
	local close = CreateFrame("Button", nil, f.chrome)
	close:SetSize(M.cross, M.cross)
	close:SetPoint("TOPRIGHT", f.chrome, "TOPRIGHT", -M.pad, -M.pad)
	close.icon = icon(close, "cross", M.crossIcon, "text-2")
	close.icon:SetPoint("CENTER", close, "CENTER", 0, 0)
	close:SetScript("OnClick", function() f:Hide() end)
	tip(close, "NEWS_TIP_CLOSE")
	f.close = close
	f.dots = {}
	for i = 1, 1 + M.maxItems do
		local dot = f.chrome:CreateTexture(nil, "ARTWORK")
		dot:SetTexture(Assets.textures.circle.path)
		Theme.Tint(dot, "text-3")
		f.dots[i] = dot
	end
	f.next = foot(f, "chevron", "NEWS_TIP_NEXT")
	f.next:SetPoint("BOTTOMRIGHT", f.chrome, "BOTTOMRIGHT", -M.pad, M.pad)
	f.next:SetScript("OnClick", function()
		if state.page < #state.details then go(f, state.page + 1) else f:Hide() end
	end)
	f.back = foot(f, "chevron", "NEWS_TIP_BACK")
	local left, right, top, bottom = Assets.IconCoords("chevron")
	f.back.icon:SetTexCoord(right, left, top, bottom)   -- the arrow mirrored
	f.back:SetPoint("RIGHT", f.next, "LEFT", -M.footGapBetween, 0)
	f.back:SetScript("OnClick", function() go(f, state.page - 1) end)
	f:SetScript("OnHide", function() Widgets.Tooltip.Hide() end)
	return f
end

---------------------------------------------------------------------------------------------------------------------
-- Pages
---------------------------------------------------------------------------------------------------------------------
-- The versions' numbers after the word, on the line at `y`; returns whether there is such a line.
local function layoutOthers(p, y)
	local others = {}
	for i, release in ipairs(state.list) do
		if i ~= state.at and #others < #p.versions then others[#others + 1] = { index = i, version = release.version } end
	end
	p.word:SetShown(#others > 0)
	for i = 1, #p.versions do
		p.versions[i]:SetShown(others[i] ~= nil)
		p.dots[i]:SetShown(others[i] ~= nil and i > 1)
	end
	if #others == 0 then return false end
	local L = News.L
	p.word:SetText(state.skipped and state.at == 1 and L.NEWS_SKIPPED or L.NEWS_OTHERS)
	at(p.word, "TOPLEFT", p, "TOPLEFT", M.pad, -y)
	local x = M.pad + (p.word:GetStringWidth() or 0) + 6
	for i, other in ipairs(others) do
		local b = p.versions[i]
		b.index = other.index
		b.label:SetText(other.version)
		local width = b.label:GetStringWidth() or 0
		b:SetWidth(width)
		if i > 1 then
			p.dots[i]:SetText("·")
			at(p.dots[i], "TOPLEFT", p, "TOPLEFT", x, -y)
			x = x + 6 + (p.dots[i]:GetStringWidth() or 0) + 6
		end
		at(b, "TOPLEFT", p, "TOPLEFT", x, -(y - 2))
		x = x + width
	end
	return true
end

-- Writes the summary of the version on screen; returns the height the window needs for it.
local function layoutSummary(f)
	local p, release, L = f.summary, state.list[state.at], News.L
	p.eyebrow:SetText(ns.L.ADDON_TITLE:upper() .. " · " .. release.version)
	p.title:SetText(L.NEWS_TITLE)
	local y = M.pad + M.eyebrow + M.title + M.headGap
	for i, row in ipairs(p.rows) do
		local item = release.items[i]
		row:SetShown(item ~= nil)
		if item then
			local detail = (item.steps or 0) > 0
			local titleH = measure(row.title, L[textKey(release.version, item.id, "T")], ROOM_PIECE)
			local lineH = measure(row.line, L[textKey(release.version, item.id, "L")], ROOM_PIECE)
			local block = titleH + M.textGap + lineH
			local content = max(M.pieceCircle, block)
			row:SetHeight(2 * M.piecePad + content + 1)
			at(row, "TOPLEFT", p, "TOPLEFT", M.pad, -y)
			at(row.circle, "TOPLEFT", row, "TOPLEFT", 0, -(M.piecePad + (content - M.pieceCircle) / 2))
			at(row.icon, "CENTER", row.circle, "CENTER", 0, 0)
			local left, top = M.pieceCircle + M.pieceGap, M.piecePad + (content - block) / 2
			at(row.title, "TOPLEFT", row, "TOPLEFT", left, -top)
			at(row.line, "TOPLEFT", row, "TOPLEFT", left, -(top + titleH + M.textGap))
			at(row.arrow, "TOPRIGHT", row, "TOPRIGHT", 0, -(M.piecePad + (content - M.arrow) / 2))
			row.arrow:SetShown(detail)
			if Assets.IconCoords(item.icon) then row.icon:SetTexCoord(Assets.IconCoords(item.icon)) end
			row.target = detail and state.detailAt[item.id] or nil   -- only a piece with a detail is clicked
			row:EnableMouse(detail)
			Theme.Fill(row.hover, "surface-3", 0)
			y = y + 2 * M.piecePad + content + 1
		end
	end
	local others = layoutOthers(p, y + M.othersGap)
	if others then y = y + M.othersGap + M.others end
	return y + M.footGap + M.footCircle + M.pad
end

local function layoutDetail(f, item)
	local p, release, L = f.detail, state.list[state.at], News.L
	local version = release.version
	p.back.label:SetText(L.NEWS_SUMMARY)
	p.back:SetWidth(M.crossIcon + 6 + (p.back.label:GetStringWidth() or 0))
	local y = M.pad + M.backRow + M.headMargin
	local titleH = measure(p.title, L[textKey(version, item.id, "T")], ROOM_HEAD)
	local content = max(M.headCircle, titleH)
	at(p.circle, "TOPLEFT", p, "TOPLEFT", M.pad, -(y + (content - M.headCircle) / 2))
	at(p.icon, "CENTER", p.circle, "CENTER", 0, 0)
	if Assets.IconCoords(item.icon) then p.icon:SetTexCoord(Assets.IconCoords(item.icon)) end
	at(p.title, "TOPLEFT", p, "TOPLEFT", M.pad + M.headCircle + M.headMargin, -(y + (content - titleH) / 2))
	y = y + content + M.headMargin
	local whatH = measure(p.what, L[textKey(version, item.id, "W")], INNER)
	at(p.what, "TOPLEFT", p, "TOPLEFT", M.pad, -y)
	y = y + whatH + M.whatGap
	for i, row in ipairs(p.steps) do
		local shown = i <= item.steps
		row:SetShown(shown)
		if shown then
			local h = measure(row.text, L[textKey(version, item.id, tostring(i))], ROOM_STEP)
			local rowContent = max(M.stepCircle, h)
			row:SetHeight(2 * M.stepPad + rowContent + 1)
			at(row, "TOPLEFT", p, "TOPLEFT", M.pad, -y)
			at(row.circle, "TOPLEFT", row, "TOPLEFT", 0, -(M.stepPad + (rowContent - M.stepCircle) / 2))
			at(row.number, "CENTER", row.circle, "CENTER", 0, 0)
			row.number:SetText(tostring(i))
			at(row.text, "TOPLEFT", row, "TOPLEFT", M.stepCircle + M.stepGap, -(M.stepPad + (rowContent - h) / 2))
			y = y + 2 * M.stepPad + rowContent + 1
		end
	end
	local b = p.button
	b:SetShown(item.open ~= nil)
	if item.open then
		b.destination = item.open
		b.label:SetText(L.NEWS_OPEN)
		b:SetWidth((b.label:GetStringWidth() or 0) + 2 * M.buttonPad)
		at(b, "TOPLEFT", p, "TOPLEFT", M.pad, -(y + M.buttonGap))
		y = y + M.buttonGap + M.buttonHeight
	end
	return y + M.footGap + M.footCircle + M.pad
end

-- The dots and the arrows of the foot for the page on screen.
local function layoutFoot(f)
	local total = 1 + #state.details
	local x = M.pad
	for i, dot in ipairs(f.dots) do
		dot:SetShown(total > 1 and i <= total)
		if total > 1 and i <= total then
			local size = i == state.page + 1 and M.dotOpen or M.dot
			dot:SetSize(size, size)
			Theme.Tint(dot, i == state.page + 1 and "accent-text" or "text-3")
			at(dot, "LEFT", f.chrome, "BOTTOMLEFT", x, M.pad + M.footCircle / 2)
			x = x + M.dot + M.dotGap
		end
	end
	f.back:SetShown(state.page > 0)
	-- the last page ends with the tick, in a circle of the accent; the others go on with the arrow
	local last = state.page >= #state.details
	local left, right, top, bottom = Assets.IconCoords(last and "check" or "chevron")
	f.next.icon:SetTexCoord(left, right, top, bottom)
	Theme.Tint(f.next.circle, last and "accent" or "secondary-container")
	Theme.Tint(f.next.icon, last and "on-accent" or "accent-text")
	f.next.tipKey = last and "NEWS_TIP_DONE" or "NEWS_TIP_NEXT"
end

-- The scale of the windows, never under 0.75 and never more than the screen has room for.
local function fitScale(f)
	local scale = max(config("char.ui.scale") or 1, M.minScale)
	local parent = Compat.UIParent()
	local width, height = parent and parent:GetWidth(), parent and parent:GetHeight()
	if width and height and width > 0 and height > 0 then
		scale = min(scale, width / M.width, height / (f:GetHeight() or M.minHeight))
	end
	f:SetScale(scale)
end

local function fitLogo(f, height)
	local high = min(height, M.logo)
	local cut = (M.logo - high) / M.logo / 2   -- a card lower than the logo cuts it at the top and at the bottom
	f.logo:SetSize(M.logo, high)
	f.logo:SetTexCoord(0, 1, cut, 1 - cut)
end

-- Page `page` of the version on screen: 0 the summary, 1.. the details in the order of the pieces.
function go(f, page)
	state.page = page
	f.summary:SetShown(page == 0)
	f.detail:SetShown(page > 0)
	if page == 0 then layoutSummary(f) else layoutDetail(f, state.details[page]) end
	layoutFoot(f)
end

-- The version number `index` of the list: its pages measured, the window as high as the highest, on its summary.
function show(f, index)
	state.at = index
	local release = state.list[index]
	state.details, state.detailAt = {}, {}
	for _, item in ipairs(release.items) do
		if (item.steps or 0) > 0 then
			state.details[#state.details + 1] = item
			state.detailAt[item.id] = #state.details
		end
	end
	local need = layoutSummary(f)
	for _, item in ipairs(state.details) do need = max(need, layoutDetail(f, item)) end
	state.need = need   -- what the pages ask for, before the window is held between its lowest and highest
	local height = min(max(need, M.minHeight), M.maxHeight)
	f:SetHeight(height)
	fitLogo(f, height)
	fitScale(f)
	go(f, 0)
end

---------------------------------------------------------------------------------------------------------------------
-- The view the core opens
---------------------------------------------------------------------------------------------------------------------
function News.Show(list, skipped)
	if type(list) ~= "table" or #list == 0 or not Compat.UIParent() then return false end
	local f = News.frame
	if not f then
		f = build()
		News.frame = f
	end
	state.list, state.skipped = list, skipped == true
	show(f, 1)
	f:Open()
	return f:IsShown() == true
end

local view = {}
News.view = view

function view.Open(request)
	local list, skipped = News.Offer(request)
	if #list == 0 then return false end
	return News.Show(list, skipped) == true
end

-- A fight that starts closes it; the version is seen and it does not come back (WN-08).
ns.Bus.On("COMBAT_STARTED", function()
	local f = News.frame
	if f and f:IsShown() then f:Hide() end
end)

-- The scale of the windows and the size of the screen: only while it is open.
local function refit()
	local f = News.frame
	if f and f:IsShown() then fitScale(f) end
end
ns.Bus.On("CONFIG_CHANGED", function(path) if path == "char.ui.scale" then refit() end end)
ns.Bus.On("DISPLAY_CHANGED", refit)

ns.WhatsNew.RegisterView(view)
