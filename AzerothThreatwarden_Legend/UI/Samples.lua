-- Samples: the pictures of the legend (M18.15, SPEC-03 §4.12; ui-style 3.18). Lua 5.1. Threatwarden's own.
--
-- A sample is what the player sees, made with the same widgets, icon sheets and theme tokens as the interface, so that it
-- follows the theme, the palette and the *Marks* setting and cannot drift from it. Each function here returns a maker:
-- maker(parent) -> a region with its width set and, when something in it can change (marks, live values, language),
-- :Update(). No colour is written here and no game API is named (ARC-02).
local _, Legend = ...
local ns = Legend.ns
if not ns then return end   -- refused by the core (Module.lua)

local Widgets, Theme, Assets, Compat = ns.Widgets, ns.Theme, ns.Assets, ns.Compat
local ipairs, type, max = ipairs, type, math.max

local Samples = {}
Legend.Samples = Samples

local HEIGHT = 16   -- a sample is a line high; taller ones say so
Samples.HEIGHT = HEIGHT

local function box(parent, width, height)
	local f = CreateFrame("Frame", nil, parent)
	f:SetSize(width, height or HEIGHT)
	return f
end

local function fill(f, token, alpha, layer)
	local t = f:CreateTexture(nil, layer or "ARTWORK")
	Theme.Fill(t, token, alpha)
	return t
end

-- The 1 px edges of `f` named in `sides` ("T", "B", "L", "R"), or wider with `thick`.
local function edges(f, token, sides, thick, layer)
	local size = thick or Theme.Px(1)
	local at = { T = { "TOPLEFT", "TOPRIGHT" }, B = { "BOTTOMLEFT", "BOTTOMRIGHT" }, L = { "TOPLEFT", "BOTTOMLEFT" },
		R = { "TOPRIGHT", "BOTTOMRIGHT" } }
	for i = 1, #sides do
		local side = sides:sub(i, i)
		local t = fill(f, token, 1, layer or "OVERLAY")
		t:SetPoint(at[side][1], f, at[side][1], 0, 0)
		t:SetPoint(at[side][2], f, at[side][2], 0, 0)
		if side == "T" or side == "B" then t:SetHeight(size) else t:SetWidth(size) end
	end
end

-- Dashes of `token` along the length of `f` at `point` (4 on, 3 off, as the chart's estimate).
local function dashRow(f, token, point, width, thick)
	local x = 0
	while x < width do
		local t = fill(f, token, 1, "OVERLAY")
		t:SetSize(x + 4 > width and width - x or 4, thick or 1)
		t:SetPoint(point, f, point, x, 0)
		x = x + 7
	end
end

local function image(f, path, l, r, t, b, width, height, layer)
	local tex = f:CreateTexture(nil, layer or "ARTWORK")
	tex:SetTexture(path)
	if l then tex:SetTexCoord(l, r, t, b) end
	tex:SetSize(width, height or width)
	return tex
end

local function sheetIcon(f, name, size, layer)
	local l, r, t, b = Assets.IconCoords(name)
	return image(f, Assets.textures.icons.path, l, r, t, b, size, size, layer)
end

---------------------------------------------------------------------------------------------------------------------
-- The pieces of the interface
---------------------------------------------------------------------------------------------------------------------
-- The state badge of the windows and plates, live or muted (a frozen reading).
function Samples.badge(state, muted)
	return function(parent)
		local badge = Widgets.StateBadge(parent, { state = state })
		if muted then badge:SetMuted(true) end
		return badge
	end
end

-- An icon of the sheet in `token`. With `mark` (Theme.MARK_WORDS) it follows the *Marks* setting: the word in its place
-- in "words only".
function Samples.icon(name, token, mark, size)
	size = size or 12
	token = token or "text-2"
	return function(parent)
		local f = box(parent, size)
		local tex = sheetIcon(f, name, size)
		tex:SetPoint("LEFT", f, "LEFT", 0, 0)
		Theme.Tint(tex, token)
		if mark then
			function f:Update()
				Widgets.ShowMark(tex, mark, true, token)
				local word = tex.word
				self:SetWidth(word and word:IsShown() and max(size, word:GetStringWidth()) or size)
			end
		end
		return f
	end
end

-- A short text in the interface's own numbers font: `value` a string or a function giving one.
function Samples.text(value, token, font)
	return function(parent)
		local f = box(parent, 10)
		local fs = Widgets.Text(f, font or "RowMono", token or "text-1", "LEFT")
		fs:SetPoint("LEFT", f, "LEFT", 0, 0)
		function f:Update()
			fs:SetText(type(value) == "function" and value() or value)
			self:SetWidth(fs:GetStringWidth() + 1)
		end
		f.text = fs
		return f
	end
end

-- A name in the colour of a class, as in the rows of the monitor; text-1 where the client gives no colour.
function Samples.className(classFile, value)
	return function(parent)
		local f = Samples.text(value, nil, "Row")(parent)   -- a name is in the rows' font, as in the monitor
		local r, g, b = Compat.ClassColor(classFile)
		if r then Theme.ClassText(f.text, r, g, b) end
		return f
	end
end

-- A solid block of `token`.
function Samples.swatch(token, width, height, alpha)
	return function(parent)
		local f = box(parent, width or 36, height or 10)
		fill(f, token, alpha or 1):SetAllPoints(f)
		return f
	end
end

-- An outline: `sides` of a box of the given size (a row's ring, a raid frame, a window's border).
function Samples.outline(token, sides, width, height, thick)
	return function(parent)
		local f = box(parent, width or 36, height or 14)
		edges(f, token, sides or "TBLR", thick)
		return f
	end
end

-- The 3 pt stripe at the left of a row, with a little of the row beside it.
function Samples.stripe(token)
	return function(parent)
		local f = box(parent, 16, 14)
		fill(f, "surface-2", 1, "BACKGROUND"):SetAllPoints(f)
		local t = fill(f, token)
		t:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
		t:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
		t:SetWidth(3)
		return f
	end
end

-- The dashed top and bottom edges of a row about which nothing is known, with its "?".
function Samples.unknownRow()
	return function(parent)
		local f = box(parent, 36, 14)
		dashRow(f, "state-unknown", "TOPLEFT", 36)
		dashRow(f, "state-unknown", "BOTTOMLEFT", 36)
		local fs = Widgets.Text(f, "RowMono", "text-2", "CENTER")
		fs:SetPoint("CENTER", f, "CENTER", 0, 0)
		fs:SetText(ns.L.FOCUS_UNKNOWN_MARK)
		return f
	end
end

-- The threat bar of the monitor (UI/Widgets/Threat.lua) at `percent`, with the player's own thresholds.
function Samples.threatBar(percent, state)
	return function(parent)
		local bar = Widgets.ThreatBar(parent, { width = 110, numberWidth = 34 })
		function bar:Update()
			local warning, danger = Legend.Thresholds()
			self:SetThresholds(warning, danger)
			self:Set(percent, state)
		end
		return bar
	end
end

-- A line of the chart, solid or dashed.
function Samples.line(token, dashed, thick, width)
	width = width or 36
	return function(parent)
		local f = box(parent, width)
		if dashed then
			dashRow(f, token, "LEFT", width, thick or 2)
		else
			local t = fill(f, token)
			t:SetSize(width, thick or 2)
			t:SetPoint("LEFT", f, "LEFT", 0, 0)
		end
		return f
	end
end

-- A vertical line of the chart or of the replay's cursor.
function Samples.upright(token)
	return function(parent)
		local f = box(parent, 6)
		local t = fill(f, token)
		t:SetSize(1, HEIGHT)
		t:SetPoint("CENTER", f, "CENTER", 0, 0)
		return f
	end
end

-- The striped band of the chart where nothing is known (UI/Timeline.lua).
function Samples.stripes(width, height)
	return function(parent)
		local f = box(parent, width or 36, height or 14)
		fill(f, "surface-2", 1, "BACKGROUND"):SetAllPoints(f)
		local t = f:CreateTexture(nil, "ARTWORK")
		t:SetTexture(Assets.textures.dash.path, "REPEAT", "REPEAT")
		t:SetHorizTile(true)
		t:SetVertTile(true)
		t:SetAllPoints(f)
		Theme.Tint(t, "state-unknown", 0.5)
		return f
	end
end

-- A small pill with a word of the reports, in a tint of its token.
function Samples.pill(key, token)
	return function(parent)
		local f = box(parent, 20, 14)
		local back = Theme.Slice(f, "rr_fill_8", token, "BACKGROUND", 0.16)
		back:SetAllPoints(f)
		local fs = Widgets.Text(f, "Th", token, "CENTER")
		fs:SetPoint("CENTER", f, "CENTER", 0, 0)
		function f:Update()
			fs:SetText(ns.L[key])
			self:SetWidth(fs:GetStringWidth() + 12)
		end
		return f
	end
end

---------------------------------------------------------------------------------------------------------------------
-- What is drawn over the game world, on a dark backing of its own like there
---------------------------------------------------------------------------------------------------------------------
-- A health or cast bar of a nameplate: the fill of a plate token over plate-back. `opts`: unknown (the dashed contour),
-- mark (a "?" over a hatched back), target (the line under it).
function Samples.plate(token, opts)
	opts = opts or {}
	return function(parent)
		local f = box(parent, 48, opts.target and 14 or 10)
		local bar = box(f, 48, 10)
		bar:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
		fill(bar, "plate-back", 1, "BACKGROUND"):SetAllPoints(bar)
		if token then fill(bar, token):SetAllPoints(bar) end
		if opts.unknown then
			dashRow(bar, "text-1", "TOPLEFT", 48)
			dashRow(bar, "text-1", "BOTTOMLEFT", 48)
		end
		if opts.mark then
			local t = bar:CreateTexture(nil, "ARTWORK")
			t:SetTexture(Assets.textures.dash.path, "REPEAT", "REPEAT")
			t:SetHorizTile(true)
			t:SetVertTile(true)
			t:SetAllPoints(bar)
			Theme.Tint(t, "plate-unknown", 0.35)
			local fs = Widgets.Text(bar, "PlateLevel", "text-1", "CENTER")
			fs:SetPoint("CENTER", bar, "CENTER", 0, 0)
			fs:SetText(ns.L.PLATE_UNKNOWN_MARK)
		end
		if opts.target then
			local t = fill(f, "accent")
			t:SetSize(48, 2)
			t:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
		end
		return f
	end
end

-- An icon on the dark disc of a plate: a class icon, or the mark of the nearest aggro risk and the shapes of the
-- proximity in the dark inks they always have there (`dark`).
function Samples.disc(name, token, mark, dark)
	return function(parent)
		local f = box(parent, 16)
		local disc = image(f, Assets.textures.circle.path, nil, nil, nil, nil, 16, 16, "BACKGROUND")
		disc:SetPoint("CENTER", f, "CENTER", 0, 0)
		Theme.Tint(disc, "plate-disc")
		local tex = sheetIcon(f, name, 12)
		tex:SetPoint("CENTER", f, "CENTER", 0, 0)
		if dark then
			Theme.Call(tex, function(region) region:SetVertexColor(Theme.Color(token, "nebula")) end)
		else
			Theme.Tint(tex, token)
		end
		if mark then
			local word
			function f:Update()
				local words = Theme.MarksMode() == "text"
				disc:SetShown(not words)
				tex:SetShown(not words)
				if words and not word then
					word = Widgets.Text(self, "Row", "text-2", "LEFT")
					word:SetPoint("LEFT", self, "LEFT", 0, 0)
				end
				if word then
					word:SetShown(words)
					word:SetText(ns.L[mark])
				end
				self:SetWidth(words and word:GetStringWidth() + 1 or 16)
			end
		end
		return f
	end
end

-- One of the game's raid markers, from the sheet the plates use (PlateParts.MARKERS, when the module is there).
function Samples.marker()
	return function(parent)
		local f = box(parent, 14, 14)
		local parts = ns.PlateParts
		if parts and parts.MARKERS then
			image(f, parts.MARKERS, 0, 0.25, 0, 0.25, 14, 14):SetPoint("CENTER", f, "CENTER", 0, 0)
		end
		return f
	end
end

-- The arc of an enemy behind the camera (UI/BehindHint.lua of Vigilwarden), in its dark ink.
function Samples.arc(state, token)
	return function(parent)
		local f = box(parent, 44, 16)
		fill(f, "plate-back", 1, "BACKGROUND"):SetAllPoints(f)
		local l, r, t, b = Assets.BehindCoords(state)
		local tex = image(f, Assets.textures.direction.path, l, r, t, b, 40, 12.5)
		tex:SetPoint("CENTER", f, "CENTER", 0, 0)
		Theme.Call(tex, function(region) region:SetVertexColor(Theme.Color(token, "nebula")) end)
		function f:Update() tex:SetShown(Theme.MarksMode() ~= "text") end
		return f
	end
end

-- The icon the Coach puts before an ability it names (the demo's: the game's own art is not the addon's to show).
function Samples.tool()
	return function(parent)
		local tool = Widgets.ToolIcon(parent, 16)
		tool:SetDemo()
		tool:Show()
		tool:SetSize(16, 16)
		return tool
	end
end

-- The six segments of the pool window, `lit` of them with a hit.
function Samples.segments(lit)
	return function(parent)
		local f = box(parent, 58, 8)
		for i = 1, 6 do
			local t = fill(f, i <= lit and "warn" or "surface-3")
			t:SetSize(8, 8)
			t:SetPoint("LEFT", f, "LEFT", (i - 1) * 10, 0)
		end
		return f
	end
end

-- The pool window itself, small: its word in a box, warn while the hits go on.
function Samples.poolWord(key, token)
	return function(parent)
		local f = box(parent, 60, 16)
		edges(f, token, "TBLR")
		local fs = Widgets.Text(f, "Th", token, "CENTER")
		fs:SetPoint("CENTER", f, "CENTER", 0, 0)
		function f:Update()
			fs:SetText(key and ns.L[key] or "")
			self:SetWidth(max(36, fs:GetStringWidth() + 12))
		end
		return f
	end
end

-- A band of the chart, with a hairline around it: the surfaces are close to the card's own.
function Samples.band(token, width, alpha)
	return function(parent)
		local f = box(parent, width or 36, 14)
		fill(f, token, alpha or 1):SetAllPoints(f)
		edges(f, "border", "TBLR")
		return f
	end
end

-- The call icon of index `index` of the glossary, or its word in "words only" (Widgets.CallMark).
function Samples.call(index)
	return function(parent)
		local mark = Widgets.CallMark(parent)
		function mark:Update() self:Set(index) end
		return mark
	end
end

-- The glossary of the call icons: every one with its name, in as many columns as the width has room for. It takes a
-- row's whole width (:Reflow).
function Samples.callGrid()
	return function(parent)
		local grid = CreateFrame("Frame", nil, parent)
		grid.entries = {}
		for i = 1, #Assets.callIcons do
			local mark = Widgets.CallMark(grid)
			local name = Widgets.Text(grid, "Small", "text-1", "LEFT")
			grid.entries[i] = { mark = mark, name = name }
		end
		function grid:Update()
			local words = Theme.MarksMode() == "text"
			for i, entry in ipairs(self.entries) do
				entry.mark:Set(i)
				entry.name:SetText(Widgets.CallName(i))
				entry.name:SetShown(not words)   -- the mark is the word itself then
			end
		end
		function grid:Reflow(inner)
			local widest = 0
			for _, entry in ipairs(self.entries) do widest = max(widest, entry.name:GetStringWidth()) end
			local cell = widest + 30
			local columns = max(1, math.floor(inner / cell))
			for i, entry in ipairs(self.entries) do
				local x, y = ((i - 1) % columns) * cell, -(math.floor((i - 1) / columns) * 20) - 2
				entry.mark:ClearAllPoints()
				entry.mark:SetPoint("TOPLEFT", self, "TOPLEFT", x, y)
				entry.name:ClearAllPoints()
				entry.name:SetPoint("TOPLEFT", self, "TOPLEFT", x + 18, y - 2)
			end
			self:SetHeight(math.floor((#self.entries + columns - 1) / columns) * 20)
		end
		return grid
	end
end
