-- Widget kit, part 4: the addon's own Tooltip (docs/specs/ui-style.md 3, M18.8), one frame for the whole addon, in the
-- form of Azeroth Accord: a panel of the theme (`surface-3`, a 1 px `border` ring, radius 8, a soft shadow) with 12 points
-- of padding, at most 280 wide. The first of several lines is the title (medium weight, text-1, never the accent), unless
-- the content says title = false; the others are text-1, a secondary line text-2. A line of a kind (ok, warn, err) keeps
-- its text in text-1 and has the kind's icon in the kind's colour at its left: nothing is told by a colour alone.
-- It shows lines the caller already translated.
-- Adapted from Azeroth Accord (UI/Widgets/Tooltip.lua), same owner, GPL-3.0 (ADR 0012); the game's item tooltip is not
-- needed here, and the game's GameTooltip, shared with every addon, is never used nor restyled. Lua 5.1; one unprotected
-- frame made on first use.
--   Widgets.Tooltip.Show(owner, content, anchor)   content: "text" | { "title", "line", { text = "...", token = "ok" } ...,
--                                                  tokens = { [3] = "text-2" }?, title = false?, maxLines = n? },
--                                                  at most MAX_LINES lines (content.maxLines for more)
--   Widgets.Tooltip.Hide()
--   Widgets.Tooltip.Attach(frame, source, anchor)  source: content | function(owner) -> content (nil shows nothing)
--   Widgets.Tooltip.Add(lines, text, token), .Note(lines, text), .State(lines, text, state), .Append(lines, other)
-- `tokens` says how a line is drawn and leaves the content a list of plain strings, for whoever else reads or joins it.
-- anchor: "BOTTOM" (default, under the owner), "TOP", "RIGHT", "LEFT", or a point { point, relativeTo, relativePoint, x, y }.
local ADDON_NAME, ns = ...
ns = ns or {}
local Widgets, Theme, Assets = ns.Widgets, ns.Theme, ns.Assets
local type, ipairs, tostring, max, min = type, ipairs, tostring, math.max, math.min

local Tooltip = {}
Widgets.Tooltip = Tooltip

Tooltip.MAX_WIDTH, Tooltip.MAX_LINES = 280, 16
Tooltip.PAD, Tooltip.TITLE_GAP, Tooltip.LINE_GAP, Tooltip.MIN_HEIGHT = 12, 6, 4, 32
Tooltip.ICON, Tooltip.ICON_GAP = 14, 6
-- the icon of a line's kind; a threat state has the kind of its gravity, UNKNOWN none (it is never shown as one of them)
Tooltip.KINDS = { ok = "state-safe", warn = "state-warning", err = "state-danger" }
Tooltip.STATE_KINDS = { SAFE = "ok", WARNING = "warn", DANGER = "err" }
local OFFSET = 6

local frame   -- made on first use

-- --- contents ----------------------------------------------------------------------------------------------------------

-- A line at the end of a content: `token` "text-2" for a secondary line, a kind for a line with its icon, nil for data.
local function add(lines, text, token)
	local n = #lines + 1
	lines[n] = text
	if token then
		local tokens = lines.tokens
		if not tokens then tokens = {}; lines.tokens = tokens end
		tokens[n] = token
	end
end
Tooltip.Add = add

-- A secondary line: how old a reading is, where it was seen, a note, what a click does.
function Tooltip.Note(lines, text) add(lines, text, "text-2") end
-- A line that says a threat state ("SAFE", "WARNING", "DANGER"; anything else is a plain line).
function Tooltip.State(lines, text, state) add(lines, text, Tooltip.STATE_KINDS[state]) end
-- The lines of another content, as they are drawn there.
function Tooltip.Append(lines, other)
	local tokens = other.tokens
	for i = 1, #other do add(lines, other[i], tokens and tokens[i]) end
	return lines
end

-- --- the frame ---------------------------------------------------------------------------------------------------------

local function build()
	local f = CreateFrame("Frame", "AzerothThreatwardenTooltip", ns.Compat.UIParent())
	f:SetFrameStrata("TOOLTIP")
	f:SetClampedToScreen(true)
	f:EnableMouse(false)   -- it never takes a click: the pointer goes through to what is under it
	f.parts = Theme.Panel(f, { radius = 8, fill = "surface-3", border = "border", shadow = true })
	f.lines, f.marks = {}, {}
	f:Hide()
	return f
end

local function line(f, i)
	local fs = f.lines[i]
	if not fs then
		fs = Theme.NewText(f, "Body", "text-1")
		fs:SetJustifyH("LEFT")
		if fs.SetWordWrap then fs:SetWordWrap(true) end
		f.lines[i] = fs
	end
	return fs
end

-- The icon of line `i`: of its kind, or hidden (nothing is made for a line that never had one).
local function mark(f, i, kind)
	local m = f.marks[i]
	if not kind then
		if m then m:Hide() end
		return
	end
	if not m then
		m = f:CreateTexture(nil, "OVERLAY")
		m:SetTexture(Assets.textures.icons.path)
		m:SetSize(Tooltip.ICON, Tooltip.ICON)
		f.marks[i] = m
	end
	if m.kind ~= kind then
		m.kind = kind
		m:SetTexCoord(Assets.IconCoords(Tooltip.KINDS[kind]))
		Theme.Tint(m, kind)
	end
	m:Show()
end

local function normalise(content)
	local list = {}
	if type(content) == "table" and content.text == nil then
		-- a content may ask for more lines than the default (the comparison of Analytics, one line per measure)
		for i = 1, min(#content, content.maxLines or Tooltip.MAX_LINES) do list[i] = content[i] end
	elseif content ~= nil then
		list[1] = content
	end
	return list
end

-- Shows `content` next to `owner`. Returns the frame, or nil when there is nothing to show.
function Tooltip.Show(owner, content, anchor)
	local list = normalise(content)
	local count = #list
	if count == 0 then Tooltip.Hide(); return nil end
	frame = frame or build()
	local f, pad, indent = frame, Tooltip.PAD, Tooltip.ICON + Tooltip.ICON_GAP
	local whole = type(content) == "table"
	local tokens = whole and content.tokens or nil
	local titled = count > 1 and not (whole and content.title == false)
	local widest = 0
	for i, entry in ipairs(list) do
		local fs = line(f, i)
		local title, token = titled and i == 1, tokens and tokens[i]
		if type(entry) == "table" then entry, token = tostring(entry.text or ""), entry.token or token end
		if title then token = nil end
		local kind = Tooltip.KINDS[token or ""] and token or nil
		if count == 1 and not kind then token = nil end   -- alone it is what the tooltip says, not a secondary line
		fs.kind = kind
		fs:SetWidth(0)   -- natural width first
		Theme.SetNameText(fs, tostring(entry), title and "BodyMedium" or "Body")
		Theme.Text(fs, not kind and token or "text-1")
		mark(f, i, kind)
		widest = max(widest, (fs:GetStringWidth() or 0) + (kind and indent or 0))
	end
	for i = count + 1, #f.lines do
		f.lines[i]:SetText(""); f.lines[i]:Hide()
		mark(f, i)
	end
	local width = min(max(widest, 24), Tooltip.MAX_WIDTH)
	local y = pad
	for i = 1, count do
		local fs = f.lines[i]
		if i > 1 then y = y + (titled and i == 2 and Tooltip.TITLE_GAP or Tooltip.LINE_GAP) end
		local left = fs.kind and indent or 0
		fs:ClearAllPoints()
		fs:SetWidth(width - left)
		fs:SetPoint("TOPLEFT", f, "TOPLEFT", pad + left, -y)
		fs:Show()
		if left > 0 then
			f.marks[i]:ClearAllPoints()
			f.marks[i]:SetPoint("TOPLEFT", f, "TOPLEFT", pad, -y)
		end
		y = y + (fs:GetStringHeight() or 14)
	end
	f:SetSize(width + pad * 2, max(Tooltip.MIN_HEIGHT, y + pad))
	f.owner = owner
	f:ClearAllPoints()
	anchor = anchor or "BOTTOM"
	if type(anchor) == "table" then f:SetPoint(anchor[1], anchor[2], anchor[3], anchor[4], anchor[5])
	elseif anchor == "TOP" then f:SetPoint("BOTTOM", owner, "TOP", 0, OFFSET)
	elseif anchor == "RIGHT" then f:SetPoint("LEFT", owner, "RIGHT", OFFSET, 0)
	elseif anchor == "LEFT" then f:SetPoint("RIGHT", owner, "LEFT", -OFFSET, 0)
	else f:SetPoint("TOP", owner, "BOTTOM", 0, -OFFSET) end
	f:Show()
	return f
end

function Tooltip.Hide()
	if frame then frame.owner = nil; frame:Hide() end
end

function Tooltip.IsShown() return frame ~= nil and frame:IsShown() end
function Tooltip.Owner() return frame and frame.owner end
function Tooltip.Frame() return frame end
function Tooltip.Lines()
	local out = {}
	if frame then
		for _, fs in ipairs(frame.lines) do if fs:IsShown() then out[#out + 1] = fs:GetText() end end
	end
	return out
end

-- Shows the tooltip while the mouse is over `frame` (a hook: the frame keeps its own scripts). `source` is a content or
-- a function(owner) returning one.
function Tooltip.Attach(target, source, anchor)
	target:HookScript("OnEnter", function(self)
		local content = source
		if type(source) == "function" then content = source(self) end   -- nil: nothing to show (not `and/or`: it would fall back)
		if content ~= nil then Tooltip.Show(self, content, anchor) end
	end)
	target:HookScript("OnLeave", function() Tooltip.Hide() end)
	target:HookScript("OnHide", function(self) if Tooltip.Owner() == self then Tooltip.Hide() end end)
end
