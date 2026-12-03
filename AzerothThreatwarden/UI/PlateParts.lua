-- PlateParts: what a Plateswarden plate shows on the frame of UI/Plates.lua (M14.5, SPEC-10 §2.2, §3, §6, §7, §8;
-- ADR 0024). Threatwarden's own. Lua 5.1.
--
--   * health bar: filled only by Compat.Plates.FillHealth (the values go straight into the status bar, never read). No
--     answer: no fill, a hatched back and a `?`;
--   * colour: the reaction token (`plate-hostile`, `plate-neutral`, `plate-tapped`, `plate-unknown`); an unknown
--     reaction also a dashed contour. A secret *tapped* is handed to the game's colour choice (Q70), for the bar and
--     the icon alike;
--   * name: Compat.Plates.FillName (PLATE_NAME_UNKNOWN, muted, when there is none); a secret name is not measured, so
--     only a readable one is cut at NAME_MAX (SPEC-09 Q72);
--   * level: shown when it reads (`??` for -1), nothing when secret, nil or failing, or with `plates.level` off;
--   * classification: the icon of the registry's class on a dark disc across the left edge, in the bar's colour; no
--     disc without an icon;
--   * raid marker: the game's own texture; none when there is none or it is secret;
--   * target: a line under the bar on the frame of Compat.Plates.TargetFrame() (our frames compared, no UnitIsUnit);
--   * the places of M15 (Parts.SLOTS: badge, text at the right, advice line) are not drawn.
-- The contour of the texts is `bg`-coloured copies of them behind each (the game's font outline is black and would hide
-- the dark ink of Aurora, SPEC-09 Q73). Nothing takes the mouse (NP-06). Nothing is allocated per event after the
-- warm-up (the colour objects are cached per token, the level texts per number).
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local Parts = {}
ns.PlateParts, ns.modules.PlateParts = Parts, Parts

local Compat, Registry, Theme, Assets = ns.Compat, ns.Plates, ns.Theme, ns.Assets
local CPlates, Unit = Compat.Plates, Compat.Unit
local L = ns.L
local type, tostring, floor = type, tostring, math.floor

-- The measures of SPEC-10 §7.1 (points, before the plate's scale; the bar is the frame, 120 x 10).
Parts.INSET = 1                 -- the fill inside the back
Parts.NAME_MAX = 140
Parts.NAME_GAP = 2              -- the name line above the bar
Parts.ICON, Parts.DISC, Parts.RING = 12, 18, 1
Parts.MARKER, Parts.MARKER_GAP = 12, 2
Parts.LEVEL_GAP = 3
Parts.TARGET_GAP, Parts.TARGET_HEIGHT = 1, 2
-- The places M15 fills (SPEC-10 §7.1): kept as measures only, nothing is drawn there in M14.
Parts.SLOTS = {
	badge = { right = -11, height = 14, width = 52, compact = 14 },
	right = { left = 122, width = 44, height = 14 },
	advice = { bottom = 15, height = 12 },
}
-- The white texture of the status bar and the raid markers of the game (their own colours, §7.1).
Parts.BAR_TEXTURE = "Interface\\Buttons\\WHITE8X8"
Parts.MARKERS = "Interface\\TargetingFrame\\UI-RaidTargetingIcons"
-- The reaction token of each colour of the registry (§8); "secret-tapped" is picked by the game.
Parts.TOKENS = { hostile = "plate-hostile", neutral = "plate-neutral", tapped = "plate-tapped",
	unknown = "plate-unknown" }
-- The icon of each class of §6 (cells of the sheet); "none" and "unknown" have none.
Parts.ICONS = { dragon = "dragon", skull = "skull", star = "star", eye = "eye", crown = "crown" }
local HALO = { { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } }

-- Counters for /atw debug (numbers only).
Parts.stats = { built = 0, fills = 0 }

---------------------------------------------------------------------------------------------------------------------
-- Colours
---------------------------------------------------------------------------------------------------------------------
local colourObjects = {}   -- token -> colour object, for the widget methods that want one
local generation = 1       -- of the colours: a theme or palette change repaints every plate

local function colourOf(token)
	local c = colourObjects[token]
	if not c then
		c = Compat.CreateColor(Theme.Color(token))
		colourObjects[token] = c
	end
	return c
end

-- A theme or palette change (THEME_CHANGED): the cached colours are no longer the tokens'.
function Parts.Repaint()
	generation = generation + 1
	for token in pairs(colourObjects) do colourObjects[token] = nil end
end

---------------------------------------------------------------------------------------------------------------------
-- Building the regions of one of our frames
---------------------------------------------------------------------------------------------------------------------
-- A white texture showing `token`.
local function swatch(parent, layer, token, sublevel)
	local t = parent:CreateTexture(nil, layer, nil, sublevel)
	Theme.Fill(t, token)
	return t
end

-- A tinted image of the addon (white file).
local function image(parent, layer, path, token, sublevel)
	local t = parent:CreateTexture(nil, layer, nil, sublevel)
	t:SetTexture(path)
	Theme.Tint(t, token)
	return t
end

-- The text and its halo: four copies in `bg` one point around it, under it.
local function text(parent, font, token)
	local fs = Theme.NewText(parent, font, token, "OVERLAY")
	fs:SetWordWrap(false)
	local copies = {}
	for i = 1, #HALO do
		local copy = Theme.NewText(parent, font, "bg", "ARTWORK")
		copy:SetWordWrap(false)
		copy:SetPoint("CENTER", fs, "CENTER", HALO[i][1], HALO[i][2])
		copies[i] = copy
	end
	return fs, copies
end

local function setShown(region, copies, shown)
	region:SetShown(shown)
	if copies then
		for i = 1, #copies do copies[i]:SetShown(shown) end
	end
end

local function setText(region, copies, value)
	region:SetText(value)
	for i = 1, #copies do copies[i]:SetText(value) end
end

local function setWidth(region, copies, width)
	region:SetWidth(width)
	for i = 1, #copies do copies[i]:SetWidth(width) end
end

-- The dashed contour of an unknown reaction: the dash texture along the top and the bottom, two ticks on each side.
local function dashedContour(parent, bar)
	local list = {}
	local path = Assets.textures.dash.path
	for _, edge in ipairs({ { "BOTTOMLEFT", "TOPLEFT", "BOTTOMRIGHT", "TOPRIGHT" },
		{ "TOPLEFT", "BOTTOMLEFT", "TOPRIGHT", "BOTTOMRIGHT" } }) do
		local t = parent:CreateTexture(nil, "OVERLAY")
		t:SetTexture(path, "REPEAT", "CLAMP")
		if t.SetHorizTile then t:SetHorizTile(true) end
		t:SetPoint(edge[1], bar, edge[2], 0, 0)
		t:SetPoint(edge[3], bar, edge[4], 0, 0)
		t:SetHeight(1)
		Theme.Tint(t, "plate-unknown")
		list[#list + 1] = t
	end
	for _, side in ipairs({ { "TOPRIGHT", "TOPLEFT" }, { "BOTTOMRIGHT", "BOTTOMLEFT" }, { "TOPLEFT", "TOPRIGHT" },
		{ "BOTTOMLEFT", "BOTTOMRIGHT" } }) do
		local t = swatch(parent, "OVERLAY", "plate-unknown")
		t:SetPoint(side[1], bar, side[2], 0, 0)
		t:SetSize(1, 3)
		list[#list + 1] = t
	end
	for i = 1, #list do list[i]:Hide() end
	return list
end

local function build(f)
	local p = {}
	f.parts = p
	Parts.stats.built = Parts.stats.built + 1

	p.back = swatch(f, "BACKGROUND", "plate-back")
	p.back:SetAllPoints(f)

	local bar = CreateFrame("StatusBar", nil, f)
	bar:SetPoint("TOPLEFT", f, "TOPLEFT", Parts.INSET, -Parts.INSET)
	bar:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -Parts.INSET, Parts.INSET)
	bar:EnableMouse(false)
	bar:SetStatusBarTexture(Parts.BAR_TEXTURE)
	p.bar, p.fill = bar, bar:GetStatusBarTexture()

	-- everything that lies on the bar or around it: above the bar's own fill
	local over = CreateFrame("Frame", nil, f)
	over:SetAllPoints(f)
	over:SetFrameLevel((bar:GetFrameLevel() or 0) + 1)
	over:EnableMouse(false)
	p.over = over

	-- the unknown health: the hatched back and the `?`
	p.hatch = over:CreateTexture(nil, "BACKGROUND")
	p.hatch:SetTexture(Assets.textures.dash.path, "REPEAT", "CLAMP")
	if p.hatch.SetHorizTile then p.hatch:SetHorizTile(true) end
	p.hatch:SetAllPoints(f)
	Theme.Tint(p.hatch, "plate-unknown", 0.35)
	p.mark, p.markHalo = text(over, "PlateLevel", "text-3")
	p.mark:SetPoint("CENTER", f, "CENTER", 0, 0)
	setText(p.mark, p.markHalo, L.PLATE_UNKNOWN_MARK)

	p.contour = dashedContour(over, f)

	-- the name line, centred on the bar
	p.name, p.nameHalo = text(over, "PlateName", "text-1")
	p.name:SetPoint("BOTTOM", f, "TOP", 0, Parts.NAME_GAP)
	p.level, p.levelHalo = text(over, "PlateLevel", "text-2")
	p.level:SetPoint("LEFT", p.name, "RIGHT", Parts.LEVEL_GAP, 0)
	p.marker = over:CreateTexture(nil, "OVERLAY")
	p.marker:SetTexture(Parts.MARKERS)
	p.marker:SetSize(Parts.MARKER, Parts.MARKER)
	p.marker:SetPoint("RIGHT", p.name, "LEFT", -Parts.MARKER_GAP, 0)

	-- the disc across the left edge: a ring of the theme, the dark disc, the icon in the bar's colour
	local circle = Assets.textures.circle.path
	p.ring = image(over, "ARTWORK", circle, "border-strong", 1)
	p.ring:SetSize(Parts.DISC, Parts.DISC)
	p.ring:SetPoint("CENTER", f, "LEFT", 0, 0)
	p.disc = image(over, "ARTWORK", circle, "plate-disc", 2)
	p.disc:SetSize(Parts.DISC - 2 * Parts.RING, Parts.DISC - 2 * Parts.RING)
	p.disc:SetPoint("CENTER", p.ring, "CENTER", 0, 0)
	p.icon = over:CreateTexture(nil, "OVERLAY", nil, 1)
	p.icon:SetTexture(Assets.textures.icons.path)
	p.icon:SetSize(Parts.ICON, Parts.ICON)
	p.icon:SetPoint("CENTER", p.ring, "CENTER", 0, 0)

	p.target = swatch(over, "OVERLAY", "accent")
	p.target:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 0, -Parts.TARGET_GAP)
	p.target:SetPoint("TOPRIGHT", f, "BOTTOMRIGHT", 0, -Parts.TARGET_GAP)
	p.target:SetHeight(Parts.TARGET_HEIGHT)

	-- everything optional starts hidden
	p.hatch:Hide()
	setShown(p.mark, p.markHalo, false)
	setShown(p.level, p.levelHalo, false)
	p.marker:Hide()
	p.ring:Hide()
	p.disc:Hide()
	p.icon:Hide()
	p.target:Hide()
	return p
end

---------------------------------------------------------------------------------------------------------------------
-- The parts
---------------------------------------------------------------------------------------------------------------------
local function showContour(p, shown)
	if p.contourShown == shown then return end
	p.contourShown = shown
	for i = 1, #p.contour do p.contour[i]:SetShown(shown) end
end

-- Paints `region` for the entry: the colour's token, or the game's own choice between tapped and the reaction's colour
-- when *tapped* is secret. `key` remembers what is painted so that the same colour is not set again.
local function paintRegion(p, region, e, key)
	if e.colour == "secret-tapped" then
		CPlates.FillTapped(region, e.unit, colourOf("plate-tapped"),
			colourOf(Parts.TOKENS[e.reaction] or "plate-unknown"))
		p[key] = nil
		return
	end
	local token = Parts.TOKENS[e.colour] or "plate-unknown"
	if p[key] == token and p[key .. "Generation"] == generation then return end
	p[key], p[key .. "Generation"] = token, generation
	region:SetVertexColor(Theme.Color(token))
end

-- The classification icon on its disc (§6): none for "none" and "unknown".
local function class(p, e)
	local icon = Parts.ICONS[e.class]
	local shown = icon ~= nil
	if p.classShown ~= shown then
		p.classShown = shown
		p.ring:SetShown(shown)
		p.disc:SetShown(shown)
		p.icon:SetShown(shown)
	end
	if not shown then return end
	if p.iconName ~= icon then
		p.iconName = icon
		p.icon:SetTexCoord(Assets.IconCoords(icon))
	end
	paintRegion(p, p.icon, e, "iconPaint")
end

-- The bar's colour, the icon with it, and the contour of an unknown reaction.
local function colour(p, e)
	paintRegion(p, p.fill, e, "fillPaint")
	showContour(p, e.reaction == "unknown" and e.colour ~= "tapped")
	class(p, e)
end

local function health(p, unit)
	local ok = CPlates.FillHealth(p.bar, unit) and true or false
	if p.healthKnown == ok then return end
	p.healthKnown = ok
	p.bar:SetShown(ok)
	p.hatch:SetShown(not ok)
	setShown(p.mark, p.markHalo, not ok)
end

local function name(p, unit)
	if p.nameCut then   -- as wide as the text
		p.nameCut = false
		setWidth(p.name, p.nameHalo, 0)
	end
	local ok, how = CPlates.FillName(p.name, unit, L.PLATE_NAME_UNKNOWN, p.nameHalo)
	local dim = not ok
	if p.nameDim ~= dim then
		p.nameDim = dim
		Theme.Text(p.name, dim and "text-3" or "text-1")
	end
	if how == "secret" then return end   -- never measured
	local width = p.name:GetStringWidth()
	if not Compat.IsSecret(width) and type(width) == "number" and width > Parts.NAME_MAX then
		p.nameCut = true
		setWidth(p.name, p.nameHalo, Parts.NAME_MAX)   -- the game cuts the text
	end
end

local levelTexts = {}
local levelOn = true
-- `plates.level` (a missing key is on; the card is M14.7's), read when it may have changed, not at every plate.
function Parts.ReadSettings()
	local Config = ns.Config
	levelOn = not (Config and Config.db and Config:Get("account.settings.plates.level") == false)
end

local function level(p, unit)
	local value
	if levelOn then value = Unit.Level(unit) end   -- secret, nil or failing: nil, no text
	if value == nil then
		if p.levelShown ~= false then
			p.levelShown = false
			setShown(p.level, p.levelHalo, false)
		end
		return
	end
	local shown
	if value < 0 then
		shown = L.PLATE_LEVEL_SKULL
	else
		shown = levelTexts[value]
		if not shown then
			shown = tostring(value)
			levelTexts[value] = shown
		end
	end
	setText(p.level, p.levelHalo, shown)
	if p.levelShown ~= true then
		p.levelShown = true
		setShown(p.level, p.levelHalo, true)
	end
end

local function marker(p, unit)
	local index = Unit.RaidMarker(unit)   -- secret, nil or failing: no marker
	if index == nil then
		if p.markerIndex ~= false then
			p.markerIndex = false
			p.marker:Hide()
		end
		return
	end
	if p.markerIndex ~= index then
		p.markerIndex = index
		local col, row = (index - 1) % 4, floor((index - 1) / 4)
		p.marker:SetTexCoord(col / 4, (col + 1) / 4, row / 4, (row + 1) / 4)
		p.marker:Show()
	end
end

---------------------------------------------------------------------------------------------------------------------
-- The target's line: one frame of ours at a time
---------------------------------------------------------------------------------------------------------------------
local marked   -- the frame of ours showing the line

local function mark(f)
	if marked == f then return end
	if marked and marked.parts then marked.parts.target:Hide() end
	marked = f
	if f then f.parts.target:Show() end
end

-- PLAYER_TARGET_CHANGED: `frames` is the view's table (game plate frame -> our frame). The line goes to our frame of
-- the target's plate when it is on screen, to none otherwise.
function Parts.Target(frames)
	local plate = CPlates.TargetFrame()
	local f = plate and frames[plate] or nil
	if f and not (f.parts and f.unit and f:IsShown()) then f = nil end
	mark(f)
end

---------------------------------------------------------------------------------------------------------------------
-- The view's calls
---------------------------------------------------------------------------------------------------------------------
-- Every part of the plate for f.unit (our frame is shown).
function Parts.Fill(f)
	local e = f.unit and Registry.Entry(f.unit)
	if not e or e.kind ~= "enemy" then return end
	local p = f.parts or build(f)
	Parts.stats.fills = Parts.stats.fills + 1
	local unit = e.unit
	colour(p, e)
	health(p, unit)
	name(p, unit)
	level(p, unit)
	marker(p, unit)
	if CPlates.TargetFrame() == f.plate then mark(f) elseif marked == f then mark(nil) end
end

-- A display event of the unit: "health", "name" or "level".
function Parts.Update(f, part)
	local p, unit = f.parts, f.unit
	if not p or not unit then return end
	if part == "health" then health(p, unit)
	elseif part == "name" then name(p, unit)
	elseif part == "level" then level(p, unit) end
end

function Parts.Marker(f)
	if f.parts and f.unit then marker(f.parts, f.unit) end
end

-- The registry's PLATE_CHANGED but "kind": the colour, the class or the flags (the colour again: a secret *tapped* is
-- handed to the game again).
function Parts.Changed(f)
	local e = f.unit and Registry.Entry(f.unit)
	if e and e.kind == "enemy" and f.parts then colour(f.parts, e) end
end

-- Our frame is hidden: it no longer holds the target's line.
function Parts.Clear(f)
	if marked == f then mark(nil) end
end

if ns.addon then ns.addon.PlateParts = Parts end
