-- Widget kit, part 2: Switch, Slider, Select (a dropdown without UIDropDownMenu, which taints) and Menu (a popup
-- of checks under a row).
-- Adapted from Azeroth Accord (UI/Widgets/Controls.lua, itself from Finland Dragon Credit Points), same owner, GPL-3.0
-- (ADR 0012); its snackbar, skeleton and class mark are not needed here. Ordinary unprotected frames; every colour
-- is a theme token; text comes in already translated. Lua 5.1.
local ADDON_NAME, ns = ...
ns = ns or {}
local Widgets, Theme, Motion, Assets, Compat = ns.Widgets, ns.Theme, ns.Motion, ns.Assets, ns.Compat
local max, min, floor = math.max, math.min, math.floor

-- --- Switch -----------------------------------------------------------------------------------------------------------

-- A 34 x 18 pill (28 x 16 small), fully round: it is not a 9-slice (the client drew the slices with corners half as round as
-- intended) but two end caps (the halves of the `circle` texture) and a strip of its middle column, which meet exactly, in
-- the track colour on an outline layer one point larger. The thumb is a circle that slides in 200 ms. Only one layer shows
-- unless the switch is off and enabled (outline + track), so that the frame's alpha when disabled never lets the outline
-- show through the track. The click area is 44 x 26 (32 x 18 small). opts: on (bool), onChange(on) after a click or
-- :SetOn(v) without `silent`. :IsOn(), :SetOn(v, silent), :SetEnabled(bool). b.ring is the outer pill, b.track the inner.
local PILL_SPECS = {
	normal = { w = 34, h = 18, thumb = 14, hit = { -5, -5, -4, -4 } },
	small = { w = 28, h = 16, thumb = 12, hit = { -2, -2, -1, -1 } },
}

local PillMethods = {}
PillMethods.__index = PillMethods
-- The three parts take the colour directly; one registration of the capL repaints them at a theme change.
function PillMethods:Tint(token)
	self.token = token
	local r, g, b, a = Theme.Color(token)
	for i = 1, 3 do self.parts[i]:SetVertexColor(r, g, b, a or 1) end
end
function PillMethods:SetShown(v)
	if self.shown == v then return end
	self.shown = v
	for _, t in ipairs(self.parts) do if v then t:Show() else t:Hide() end end
end
function PillMethods:GetVertexColor() return self.capL:GetVertexColor() end

-- A round pill as wide as `frame` (less `inset` at each side), `h` high, in `layer`: capL, strip, capR (their `parts`),
-- tinted together (:Tint). The caps are anchored to the frame's two edges and the strip to the caps' inner edges, so
-- that they meet exactly at any width, fractional or not, and follow the frame when it is resized (a width of exactly
-- `h` is a circle: the strip is nothing). Widgets.StateBadge uses it for its word's width.
function Widgets.PillShape(frame, h, inset, layer)
	local pill = setmetatable({ parts = {}, h = h, inset = inset, shown = true }, PillMethods)
	local function piece(l, r, width, ...)
		local t = frame:CreateTexture(nil, layer)
		t:SetTexture(Assets.textures.circle.path)
		t:SetTexCoord(l, r, 0, 1)
		t:SetSize(width or 0, h)   -- the strip's width is the anchors'
		t:SetPoint(...)
		Theme.Crisp(t)
		pill.parts[#pill.parts + 1] = t
		return t
	end
	pill.capL = piece(0, 0.5, h / 2, "LEFT", frame, "LEFT", inset, 0)
	pill.strip = piece(0.49, 0.51, false, "LEFT", pill.capL, "RIGHT", 0, 0)
	pill.capR = piece(0.5, 1, h / 2, "RIGHT", frame, "RIGHT", -inset, 0)
	pill.strip:SetPoint("RIGHT", pill.capR, "LEFT", 0, 0)
	Theme.Call(pill.capL, function() if pill.token then pill:Tint(pill.token) end end)
	return pill
end
local pillShape = Widgets.PillShape

function Widgets.Switch(parent, opts)
	opts = opts or {}
	local b = CreateFrame("CheckButton", nil, parent)
	local spec = opts.small and PILL_SPECS.small or PILL_SPECS.normal
	b.spec = spec
	b:SetSize(spec.w, spec.h)
	b:SetHitRectInsets(spec.hit[1], spec.hit[2], spec.hit[3], spec.hit[4])
	local thumbOff = floor((spec.h - spec.thumb) / 2)
	local thumbOn = spec.w - thumbOff - spec.thumb
	b.ring = pillShape(b, spec.h, 0, "BACKGROUND")
	b.track = pillShape(b, spec.h - 2, 1, "BORDER")
	b.thumb = b:CreateTexture(nil, "ARTWORK")
	b.thumb:SetTexture(Assets.textures.circle.path)
	b.thumb:SetSize(spec.thumb, spec.thumb)
	Theme.Tint(b.thumb, "text-2")
	b.on = false
	b.enabled = true
	local function thumbAt(x)
		b.thumb:ClearAllPoints()
		b.thumb:SetPoint("LEFT", b, "LEFT", x, 0)
	end
	thumbAt(thumbOff)
	local function paint()
		-- one layer, unless the switch is off and enabled: the outline pill and the track pill inside it
		local both = not b.on and b.enabled
		if b.on then
			b.ring:Tint("active"); b.track:Tint("active"); Theme.Tint(b.thumb, "on-active")
		else
			b.ring:Tint(both and "outline" or "surface-3"); b.track:Tint("surface-3"); Theme.Tint(b.thumb, "text-2")
		end
		b.track:SetShown(both)
	end
	function b:IsOn() return self.on end
	function b:SetOn(v, silent)
		v = v and true or false
		if v == self.on then return end
		self.on = v
		paint()
		local to, from = v and thumbOn or thumbOff, v and thumbOff or thumbOn
		Motion.Slide(self.thumb, to - from, 0, Motion.BASE, function() thumbAt(to) end)
		if not silent and opts.onChange then opts.onChange(v) end
	end
	local setEnabled = b.SetEnabled
	function b:SetEnabled(enabled)
		enabled = enabled and true or false
		setEnabled(self, enabled)
		self.enabled = enabled
		self:SetAlpha(enabled and 1 or 0.45)
		paint()
	end
	b:SetScript("OnClick", function(self)
		if self:IsEnabled() then self:SetOn(not self.on) end
	end)
	if opts.on then b.on = true; paint(); thumbAt(thumbOn) else paint() end
	return b
end

-- --- Slider -----------------------------------------------------------------------------------------------------------

-- A horizontal slider on a 4 pt track in `outline`, filled from `active` to `active-end` (the theme's gradient, or the
-- teal), with a round thumb. opts: min, max, step, value, width,
-- onChange(value, user). :Set(v) (silent), :GetValue(). The value is rounded to the step.
function Widgets.Slider(parent, opts)
	opts = opts or {}
	local lo, hi, step = opts.min or 0, opts.max or 100, opts.step or 1
	local s = CreateFrame("Slider", nil, parent)
	s:SetSize(opts.width or 200, 20)
	s:SetOrientation("HORIZONTAL")
	s:SetMinMaxValues(lo, hi)
	s:SetValueStep(step)
	s:SetObeyStepOnDrag(true)
	s.track = s:CreateTexture(nil, "BACKGROUND")
	Theme.Fill(s.track, "outline")
	s.track:SetPoint("LEFT", s, "LEFT", 0, 0)
	s.track:SetPoint("RIGHT", s, "RIGHT", 0, 0)
	s.track:SetHeight(4)
	s.fill = s:CreateTexture(nil, "ARTWORK")
	Theme.Fill(s.fill, "active")
	Theme.Call(s.fill, function(region)
		if region.SetGradient then
			local r1, g1, b1 = Theme.Color("active")
			local r2, g2, b2 = Theme.Color("active-end")
			region:SetGradient("HORIZONTAL", Compat.CreateColor(r1, g1, b1, 1), Compat.CreateColor(r2, g2, b2, 1))
		end
	end)
	s.fill:SetPoint("LEFT", s, "LEFT", 0, 0)
	s.fill:SetHeight(4)
	s:SetThumbTexture(Assets.textures.circle.path)
	s.thumb = s:GetThumbTexture()
	if s.thumb then
		s.thumb:SetSize(16, 16)
		Theme.Tint(s.thumb, "text-1")
	end
	local function refresh()
		local v = s:GetValue()
		local span = hi - lo
		local f = span > 0 and (v - lo) / span or 0
		s.fill:SetWidth(max((s:GetWidth() or opts.width or 200) * f, 1))
	end
	function s:Set(v)   -- silent
		v = min(max(tonumber(v) or lo, lo), hi)
		if step > 0 then v = lo + floor((v - lo) / step + 0.5) * step end
		self:SetValue(v)
		refresh()
	end
	s:SetScript("OnValueChanged", function(self, value, user)
		refresh()
		if opts.onChange then opts.onChange(value, user and true or false) end
	end)
	s:SetScript("OnSizeChanged", refresh)
	s:Set(opts.value or lo)
	return s
end

-- --- Select (a dropdown without UIDropDownMenu) -------------------------------------------------------------------------

-- A field that shows the chosen text; a click opens a list below it (a ChoiceList on the DIALOG strata) and a click
-- outside closes it. choices = { { id, text, token? } }. opts: width, rows (6), choices, value, onSelect(id), placeholder.
-- :SetChoices(list), :Select(id, silent), :Selected(), :Open(), :Close(), :IsOpen().
function Widgets.Select(parent, opts)
	opts = opts or {}
	local width, rows = opts.width or 200, opts.rows or 6
	local sel = CreateFrame("Button", nil, parent)
	sel:SetSize(width, 28)
	sel.fill = Theme.Slice(sel, "rr_fill_8", "surface-2", "BACKGROUND")
	sel.fill:SetAllPoints(sel)
	sel.ring = Theme.Slice(sel, "rr_ring_8", "outline", "BORDER")
	sel.ring:SetAllPoints(sel)
	sel.label = Theme.NewText(sel, "Body", "text-1")
	sel.label:SetPoint("LEFT", sel, "LEFT", 10, 0)
	sel.label:SetPoint("RIGHT", sel, "RIGHT", -26, 0)
	sel.label:SetJustifyH("LEFT")
	sel.arrow = sel:CreateTexture(nil, "OVERLAY")
	sel.arrow:SetTexture(Assets.textures.icons.path)
	sel.arrow:SetTexCoord(Assets.IconCoords("chevron"))
	sel.arrow:SetSize(14, 14)
	sel.arrow:SetPoint("RIGHT", sel, "RIGHT", -8, 0)
	Theme.Tint(sel.arrow, "text-3")
	Motion.Rotate(sel.arrow, -math.pi / 2, 0)   -- the chevron points right in the sheet: down while closed
	sel.choices = opts.choices or {}

	-- the popup: a catcher over the screen (a click outside closes) and the list under the field
	sel.popup = CreateFrame("Frame", nil, sel)
	sel.popup:SetFrameStrata("DIALOG")
	sel.popup:SetToplevel(true)
	sel.popup:SetPoint("TOPLEFT", sel, "BOTTOMLEFT", 0, -4)
	sel.popup:Hide()
	sel.catcher = CreateFrame("Button", nil, sel.popup)
	sel.catcher:SetFrameStrata("DIALOG")
	sel.catcher:SetAllPoints(Compat.UIParent())
	sel.catcher:SetFrameLevel(sel.popup:GetFrameLevel() - 1)
	sel.catcher:SetScript("OnClick", function() sel:Close() end)
	sel.list = Widgets.ChoiceList(sel.popup, { rows = rows, rowHeight = 24, width = width, onSelect = function(id) sel:Select(id) end })
	sel.list:SetPoint("TOPLEFT", sel.popup, "TOPLEFT", 0, 0)
	sel.popup:SetSize(width, rows * 24 + 8)

	local function textOf(id)
		for _, c in ipairs(sel.choices) do if c.id == id then return c.text end end
	end
	local function paint()
		local text = sel.value ~= nil and textOf(sel.value) or nil
		sel.label:SetText(text or opts.placeholder or "")
		Theme.Text(sel.label, text and "text-1" or "text-3")
	end
	function sel:SetChoices(list)
		self.choices = list or {}
		self.list:SetChoices(self.choices)
		if self.value ~= nil and textOf(self.value) == nil then self.value = nil end
		if self.value ~= nil then self.list:Select(self.value) end
		paint()
	end
	function sel:Select(id, silent)
		if textOf(id) == nil then return false end
		local changed = self.value ~= id
		self.value = id
		self.list:Select(id)
		paint()
		self:Close()
		if changed and not silent and opts.onSelect then opts.onSelect(id) end
		return true
	end
	function sel:Selected() return self.value end
	function sel:IsOpen() return self.popup:IsShown() end
	function sel:Open()
		if not self:IsEnabled() or #self.choices == 0 or self:IsOpen() then return end
		self.popup:Show()
		Motion.FadeIn(self.popup, Motion.BASE)
		Motion.Rotate(self.arrow, math.pi / 2, Motion.BASE)   -- up while open
		Theme.Tint(self.ring, "active")
	end
	function sel:Close()
		if not self.popup:IsShown() then return end
		self.popup:Hide()
		Motion.Rotate(self.arrow, -math.pi / 2, Motion.BASE)
		Theme.Tint(self.ring, "outline")
	end
	sel:SetScript("OnClick", function(self) if self:IsOpen() then self:Close() else self:Open() end end)
	sel:SetScript("OnHide", function(self) self:Close() end)
	sel:SetChoices(sel.choices)
	if opts.value ~= nil then sel:Select(opts.value, true) end
	return sel
end

-- --- Menu -------------------------------------------------------------------------------------------------------------

-- A popup list under an anchor (the menu of a row of the threat list): no UIDropDownMenu, which taints. items =
-- { { text, checked, onClick(item), header, disabled, tip } }: a click runs onClick and closes the menu; a `header` is
-- a heading, not a choice; a `disabled` entry is greyed and a click on it does nothing; `tip` (tooltip content) shows
-- while the pointer is on the entry, the reason of a disabled one (M8.4b). One menu at a time; a click anywhere else or
-- Esc closes it.
-- Widgets.Menu.Show(anchor, items, x, y) -> the frame, its top-left at the anchor's bottom-left, 2 pt below, or at
-- x, y from there; .Hide(), .IsOpen(), .frame (rows in .frame.rows).
local Menu = {}
Widgets.Menu = Menu
Menu.ROW, Menu.MIN_WIDTH = 22, 160
local MENU_NAME = "AzerothThreatwardenMenu"

local function buildMenu()
	local menu = CreateFrame("Frame", MENU_NAME, Compat.UIParent())
	menu:SetFrameStrata("FULLSCREEN_DIALOG")
	menu:SetClampedToScreen(true)
	menu:EnableMouse(true)
	menu.parts = Theme.Panel(menu, { radius = 8, fill = "raised", border = "border-strong", shadow = true })
	menu.rows = {}
	menu.catcher = CreateFrame("Button", nil, Compat.UIParent())
	menu.catcher:SetAllPoints(Compat.UIParent())
	menu.catcher:SetFrameStrata("FULLSCREEN")
	menu.catcher:SetScript("OnClick", function() Menu.Hide() end)
	menu.catcher:Hide()
	menu:SetScript("OnHide", function() menu.catcher:Hide() end)
	menu:Hide()
	Widgets.CloseOnEscape(menu, 4)
	return menu
end

local function menuRow(menu, i)
	local row = CreateFrame("Button", nil, menu)
	row:SetHeight(Menu.ROW)
	row.hover = row:CreateTexture(nil, "BACKGROUND")
	Theme.Fill(row.hover, "surface-3", 0)
	row.hover:SetAllPoints(row)
	row.check = row:CreateTexture(nil, "ARTWORK")
	row.check:SetTexture(Assets.textures.icons.path)
	row.check:SetTexCoord(Assets.IconCoords("check"))
	row.check:SetSize(12, 12)
	row.check:SetPoint("LEFT", row, "LEFT", 8, 0)
	Theme.Tint(row.check, "accent-text")
	row.label = Theme.NewText(row, "Body", "text-1")
	row.label:SetPoint("LEFT", row, "LEFT", 26, 0)
	row.label:SetJustifyH("LEFT")
	row:SetScript("OnEnter", function(self)
		local item = self.item
		if not item then return end
		if not item.header and not item.disabled then Theme.Fill(self.hover, "surface-3", 1) end
		if item.tip and Widgets.Tooltip then Widgets.Tooltip.Show(self, item.tip, "LEFT") end
	end)
	local function dropTip(self)
		if Widgets.Tooltip and Widgets.Tooltip.Owner() == self then Widgets.Tooltip.Hide() end
	end
	row:SetScript("OnLeave", function(self)
		Theme.Fill(self.hover, "surface-3", 0)
		dropTip(self)
	end)
	row:SetScript("OnHide", dropTip)
	row:SetScript("OnClick", function(self)
		local item = self.item
		if not item or item.header or item.disabled then return end
		Menu.Hide()
		if item.onClick then item.onClick(item) end
	end)
	menu.rows[i] = row
	return row
end

function Menu.Show(anchor, items, x, y)
	local menu = Menu.frame
	if not menu then menu = buildMenu(); Menu.frame = menu end
	local width = Menu.MIN_WIDTH
	for i, item in ipairs(items) do
		local row = menu.rows[i] or menuRow(menu, i)
		row.item = item
		row.check:SetShown(item.checked == true and not item.header)
		row.label:SetWidth(0)   -- natural width first
		Theme.SetNameText(row.label, item.text or "")   -- the header of a row's menu is a unit's name
		Theme.Text(row.label, item.header and "accent-text" or (item.disabled and "text-3" or "text-1"))
		Theme.Fill(row.hover, "surface-3", 0)
		width = max(width, (row.label:GetStringWidth() or 0) + 42)
		row:Show()
	end
	for i = #items + 1, #menu.rows do
		menu.rows[i].item = nil
		menu.rows[i]:Hide()
	end
	for i = 1, #items do
		local row = menu.rows[i]
		row:SetWidth(width - 8)
		row.label:SetWidth(width - 42)
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", menu, "TOPLEFT", 4, -4 - (i - 1) * Menu.ROW)
	end
	menu:SetSize(width, 8 + #items * Menu.ROW)
	menu:ClearAllPoints()
	menu:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", x or 0, y or -2)
	menu.catcher:Show()
	menu:Show()
	Motion.FadeIn(menu, Motion.FAST)
	return menu
end

function Menu.Hide()
	if Menu.frame then Menu.frame:Hide() end
end

function Menu.IsOpen()
	return Menu.frame ~= nil and Menu.frame:IsShown() == true
end

-- --- Scroll bar -------------------------------------------------------------------------------------------------------

-- A visible vertical bar that can be dragged (M18.12). :SetRange(range, page) hides it with nothing to scroll and keeps
-- the value inside; :SetValue(v), :GetValue() in points from the top; onChange(value) at every move.
function Widgets.ScrollBar(parent, onChange)
	local s = CreateFrame("Slider", nil, parent)
	s:SetOrientation("VERTICAL")
	s:SetWidth(10)
	s:SetMinMaxValues(0, 1)
	s:SetValueStep(1)
	s:EnableMouseWheel(true)
	s.track = Theme.Slice(s, "rr_fill_8", "surface-3", "BACKGROUND")
	s.track:SetAllPoints(s)
	s:SetThumbTexture(Assets.textures.circle.path)
	s.thumb = s:GetThumbTexture()
	Theme.Tint(s.thumb, "outline")
	s.thumb:SetSize(10, 32)
	s.value, s.range = 0, 0
	s:SetScript("OnValueChanged", function(self, value)
		if value == self.value then return end
		self.value = value
		onChange(value)
	end)
	function s:SetRange(range, page, track)     -- track: the bar's height, where `page` is not in points
		self.range = range
		self:SetMinMaxValues(0, max(range, 1))
		self:SetShown(range > 0)
		self.thumb:SetHeight(max(24, (track or page) * page / max(1, page + range)))
		self:SetValue(min(self.value, range))
	end
	local set = s.SetValue
	function s:SetValue(v)
		v = max(0, min(self.range, v))
		set(self, v)
		if v ~= self.value then
			self.value = v
			onChange(v)
		end
	end
	function s:GetValue() return self.value end
	s.step = 40
	s:SetScript("OnMouseWheel", function(self, delta) self:SetValue(self.value - delta * self.step) end)
	return s
end
