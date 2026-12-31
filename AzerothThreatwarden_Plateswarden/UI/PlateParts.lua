-- PlateParts: what a Plateswarden plate shows on the frame of UI/Plates.lua (M14.5, SPEC-10 §2.2, §3, §6, §7, §8;
-- ADR 0024). Threatwarden's own. Lua 5.1.
--
--   * health bar: filled only by Compat.Plates.FillHealth (the values go straight into the status bar, never read). No
--     answer: no fill, a hatched back and a `?`;
--   * colour: the reaction token (`plate-hostile`, `plate-neutral`, `plate-tapped`, `plate-unknown`); an unknown
--     reaction also a dashed contour. A secret *tapped* is handed to the game's colour choice (Q70), for the bar and
--     the icon alike. With `plates.riskColour` (M15.4, §15.6) a plate that shows a badge takes the badge's state token
--     instead, for the bar and the icon (a *tapped* mob stays grey); the contour still says the reaction;
--   * name: Compat.Plates.FillName (PLATE_NAME_UNKNOWN, muted, when there is none); a secret name is not measured, so
--     only a readable one is cut at NAME_MAX (SPEC-09 Q72);
--   * level: shown when it reads (`??` for -1), nothing when secret, nil or failing, or with `plates.level` off;
--   * classification: the icon of the registry's class on a dark disc across the left edge, in the bar's colour; no
--     disc without an icon;
--   * raid marker: the game's own texture, by Compat.Plates.FillMarker (a secret index is handed over unread); none
--     when there is none or the game does not answer;
--   * target: a line under the bar on the frame of Compat.Plates.TargetFrame() (our frames compared, no UnitIsUnit);
--   * cast bar (M14.6): under the target's line, while the registry says the unit casts (Data/Plates.lua's `cast`): the
--     spell's name (with its halo) and icon by Compat.Plates.FillSpell, the duration object handed to the bar by
--     FillCast (the game animates it: no OnUpdate, NP-15; growing for a cast, shrinking for a channel). No spell answer:
--     no bar; no duration: the bar without its fill, with the name. Refilled once per cast (the entry's castSerial), at a
--     delay or a channel update, and at an interruptible change;
--   * can the cast be interrupted (M18.9): the colour of the fill and of a square at the right, with a symbol on it:
--     `plate-cast` and a hand (it can), `plate-cast-cooling` and a stopwatch (it can, but AbilityBook.CastStopCooling()
--     says that every tool of the character that stops a cast is on cooldown), `plate-cast-locked` and a lock (it cannot),
--     `plate-cast-unknown` and a question mark (not known). FillLock chooses, or hands a secret flag to the game (Q70).
--     While a cast bar is on screen the book tells this view when the answer about the tools changes (Parts.onStop);
--   * the places of M15 (Parts.SLOTS: badge, text at the right, advice line) are drawn by UI/PlateThreat.lua (the badge
--     and the text since M15.3, the advice line since M15.5). Its texts use this file's contour (Parts.Text).
-- The contour of the texts is `bg`-coloured copies of them behind each (the game's font outline is black and would hide
-- the dark ink of Aurora, SPEC-09 Q73). Nothing takes the mouse (NP-06). Nothing is allocated per event after the
-- warm-up (the colour objects are cached per token, the level texts per number).
local _, mod = ...
local ns = mod and mod.ns   -- the core's private namespace (Module.lua, ADR 0026)
if not ns then return end   -- the core refused the module: nothing of it runs

local Parts = {}
ns.PlateParts, ns.modules.PlateParts = Parts, Parts

local Compat, Registry, Theme, Assets = ns.Compat, ns.Plates, ns.Theme, ns.Assets
local CPlates, Unit = Compat.Plates, Compat.Unit
local Data = ns.PlateThreat
local LevelColour = ns.LevelColour
local Book = ns.AbilityBook
local L = ns.L
local type, tostring = type, tostring

-- The measures of SPEC-10 §7.1 (points, before the plate's scale; the bar is the frame, 120 x 10). Every part is a child of
-- our frame, so the plate's scale (`plates.scale`, 50-200 %, §10) carries all of them together; the lines of one point
-- (INSET, RING, TARGET_GAP and HEIGHT, the contour's dashes and ticks) are the hairlines of Parts.Rescale.
Parts.INSET = 1                 -- the fill inside the back
Parts.NAME_MAX = 140
Parts.NAME_GAP = 2              -- the name line above the bar
Parts.ICON, Parts.DISC, Parts.RING = 12, 18, 1
Parts.MARKER, Parts.MARKER_GAP = 12, 2
Parts.LEVEL_GAP = 3
Parts.TARGET_GAP, Parts.TARGET_HEIGHT = 1, 2
-- The cast bar (§7.1, M14.6, M18.9): y 14-29 under the bar's top, as wide as the bar; the spell's icon at the left and
-- the square of the symbol at the right, both as high as the bar, the timer and the centred name between them. The disc
-- ends where it starts (y 14).
Parts.CAST_GAP, Parts.CAST_HEIGHT = 4, 15
Parts.CAST_ICON, Parts.CAST_SIGN = 15, 12
Parts.CAST_TEXT = 120 - 2 * (15 + 2)
-- The places M15 fills (SPEC-10 §7.1): the badge's and the text's widths are PlateThreat's BADGE_MAX and RIGHT_MAX.
Parts.SLOTS = {
	badge = { right = -11, height = 12, width = 92, compact = 12 },
	right = { left = 122, width = 72, height = 14 },
	advice = { bottom = 15, height = 12 },
}
-- The state of Data/PlateThreat.lua's slot -> the state of Theme (the badge and, with `riskColour`, the bar).
Parts.STATE_ID = { SAFE = "safe", WARNING = "warning", DANGER = "danger", UNKNOWN = "unknown" }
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
Parts.stats = { built = 0, fills = 0, casts = 0, castHidden = 0, untimed = 0 }
-- What the raid marker answered at each reading, by the second answer of FillMarker.
Parts.markers = { readable = 0, secret = 0, ["nil"] = 0, missing = 0, error = 0, refused = 0 }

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

-- One physical pixel in the units of our frame, never under 1 (the hairline of Parts.Rescale, below): the same as
-- Theme.PixelSize, with the screen's height read once (a change of the display forgets it, Parts.ForgetDisplay), because
-- 40 plates are built in one tick (SPEC-10 §11).
local pixelRatio = nil   -- 768 / the screen's physical height
local function hairOf(f)
	if not pixelRatio then pixelRatio = 768 / (Compat.PhysicalScreenHeight() or 768) end
	local scale = f:GetEffectiveScale()
	if type(scale) ~= "number" or scale <= 0 then scale = 1 end
	local pixel = pixelRatio / scale
	if pixel > 1 then return pixel end
	return 1
end
function Parts.ForgetDisplay() pixelRatio = nil end

-- The dashed contour of an unknown reaction: the dash texture along the top and the bottom, two ticks on each side. `h`
-- is the hairline: the dashes are h high and the ticks h x 3.
local function dashedContour(parent, bar, h)
	local list = {}
	local path = Assets.textures.dash.path
	for _, edge in ipairs({ { "BOTTOMLEFT", "TOPLEFT", "BOTTOMRIGHT", "TOPRIGHT" },
		{ "TOPLEFT", "BOTTOMLEFT", "TOPRIGHT", "BOTTOMRIGHT" } }) do
		local t = parent:CreateTexture(nil, "ARTWORK", nil, -1)   -- under the disc (build)
		t:SetTexture(path, "REPEAT", "CLAMP")
		if t.SetHorizTile then t:SetHorizTile(true) end
		t:SetPoint(edge[1], bar, edge[2], 0, 0)
		t:SetPoint(edge[3], bar, edge[4], 0, 0)
		t:SetHeight(h)
		Theme.Tint(t, "plate-unknown")
		list[#list + 1] = t
	end
	for _, side in ipairs({ { "TOPRIGHT", "TOPLEFT" }, { "BOTTOMRIGHT", "BOTTOMLEFT" }, { "TOPLEFT", "TOPRIGHT" },
		{ "BOTTOMLEFT", "BOTTOMRIGHT" } }) do
		local t = swatch(parent, "ARTWORK", "plate-unknown", -1)
		t:SetPoint(side[1], bar, side[2], 0, 0)
		t:SetSize(h, 3)
		list[#list + 1] = t
	end
	for i = 1, #list do list[i]:Hide() end
	return list
end

-- One symbol of the cast bar, in dark ink on its square.
local function symbol(parent, square, name)
	local t = image(parent, "OVERLAY", Assets.textures.icons.path, "plate-disc")
	t:SetTexCoord(Assets.IconCoords(name))
	t:SetSize(Parts.CAST_SIGN, Parts.CAST_SIGN)
	t:SetPoint("CENTER", square, "CENTER", 0, 0)
	return t
end

local function build(f)
	local p = {}
	f.parts = p
	-- the lines of one point are drawn at the hairline from the start (Parts.Rescale changes them when the scale does)
	local h = hairOf(f)
	local inset = h * Parts.INSET
	p.hair = h
	Parts.stats.built = Parts.stats.built + 1

	p.back = swatch(f, "BACKGROUND", "plate-back")
	p.back:SetAllPoints(f)

	local bar = CreateFrame("StatusBar", nil, f)
	bar:SetPoint("TOPLEFT", f, "TOPLEFT", inset, -inset)
	bar:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -inset, inset)
	bar:EnableMouse(false)
	bar:SetStatusBarTexture(Parts.BAR_TEXTURE)
	p.bar, p.fill = bar, bar:GetStatusBarTexture()

	-- everything that lies on the bar or around it: above the bar's own fill, and (raised by buildCast) above the
	-- cast bar's frames, so that the disc, which reaches 4 points under the bar, is over every bar whatever the scale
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

	p.contour = dashedContour(over, f, h)

	-- the name line, centred on the bar
	p.name, p.nameHalo = text(over, "PlateName", "text-1")
	p.name:SetPoint("BOTTOM", f, "TOP", 0, Parts.NAME_GAP)
	p.level, p.levelHalo = text(over, "PlateLevel", "text-2")
	p.level:SetPoint("LEFT", p.name, "RIGHT", Parts.LEVEL_GAP, 0)
	p.marker = over:CreateTexture(nil, "OVERLAY")
	p.marker:SetTexture(Parts.MARKERS)
	p.marker:SetSize(Parts.MARKER, Parts.MARKER)
	p.marker:SetPoint("RIGHT", p.name, "LEFT", -Parts.MARKER_GAP, 0)

	-- the disc across the left edge: a ring of the theme, the dark disc, the icon in the bar's colour. Its layers are
	-- above the contour and the target's line (ARTWORK -1), and the texts (OVERLAY) above it
	local circle = Assets.textures.circle.path
	p.ring = image(over, "ARTWORK", circle, "border-strong", 1)
	p.ring:SetSize(Parts.DISC, Parts.DISC)
	p.ring:SetPoint("CENTER", f, "LEFT", 0, 0)
	p.disc = image(over, "ARTWORK", circle, "plate-disc", 2)
	p.disc:SetSize(Parts.DISC - 2 * h * Parts.RING, Parts.DISC - 2 * h * Parts.RING)
	p.disc:SetPoint("CENTER", p.ring, "CENTER", 0, 0)
	p.icon = over:CreateTexture(nil, "OVERLAY", nil, 1)
	p.icon:SetTexture(Assets.textures.icons.path)
	p.icon:SetSize(Parts.ICON, Parts.ICON)
	p.icon:SetPoint("CENTER", p.ring, "CENTER", 0, 0)

	p.target = swatch(over, "ARTWORK", "accent", -1)
	p.target:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 0, -h * Parts.TARGET_GAP)
	p.target:SetPoint("TOPRIGHT", f, "BOTTOMRIGHT", 0, -h * Parts.TARGET_GAP)
	p.target:SetHeight(h * Parts.TARGET_HEIGHT)


	p.cast = false   -- until the first cast (buildCast)
	p.castShown, p.castSerial, p.castTimed = false, false, true

	-- everything optional starts hidden
	p.hatch:Hide()
	setShown(p.mark, p.markHalo, false)
	setShown(p.level, p.levelHalo, false)
	p.marker:Hide()
	p.markerShown = false
	p.ring:Hide()
	p.disc:Hide()
	p.icon:Hide()
	p.target:Hide()
	return p
end

-- The cast bar (M14.6): its back, the timer bar, and above them the spell's icon and name and the square of the symbol.
-- Made at the first cast on the plate (M18.9), not with the other parts: forty plates may be built in one tick (§11).
local function buildCast(f, p)
	local inset = p.hair * Parts.INSET
	local cast = CreateFrame("Frame", nil, f)
	cast:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 0, -Parts.CAST_GAP)
	cast:SetPoint("TOPRIGHT", f, "BOTTOMRIGHT", 0, -Parts.CAST_GAP)
	cast:SetHeight(Parts.CAST_HEIGHT)
	cast:EnableMouse(false)
	p.cast = cast
	p.castBack = swatch(cast, "BACKGROUND", "plate-back")
	p.castBack:SetAllPoints(cast)
	local timer = CreateFrame("StatusBar", nil, cast)
	timer:SetPoint("TOPLEFT", cast, "TOPLEFT", Parts.CAST_ICON, -inset)
	timer:SetPoint("BOTTOMRIGHT", cast, "BOTTOMRIGHT", -Parts.CAST_HEIGHT - inset, inset)
	timer:EnableMouse(false)
	timer:SetStatusBarTexture(Parts.BAR_TEXTURE)
	p.castBar, p.castFill = timer, timer:GetStatusBarTexture()
	local castOver = CreateFrame("Frame", nil, cast)
	castOver:SetAllPoints(cast)
	castOver:SetFrameLevel((timer:GetFrameLevel() or 0) + 1)
	castOver:EnableMouse(false)
	p.spellIcon = castOver:CreateTexture(nil, "ARTWORK")
	p.spellIcon:SetSize(Parts.CAST_ICON, Parts.CAST_ICON)
	p.spellIcon:SetPoint("LEFT", cast, "LEFT", 0, 0)
	p.spell, p.spellHalo = text(castOver, "PlateLevel", "text-1")
	p.spell:SetPoint("CENTER", cast, "CENTER", 0, 0)
	setWidth(p.spell, p.spellHalo, Parts.CAST_TEXT)   -- the game cuts a longer name (never measured: it may be secret)
	-- the lock and the other symbol lie on one another: the alpha says which one shows (the game's, when it chooses)
	local square = castOver:CreateTexture(nil, "ARTWORK")
	square:SetTexture(Parts.BAR_TEXTURE)
	square:SetSize(Parts.CAST_HEIGHT, Parts.CAST_HEIGHT)
	square:SetPoint("RIGHT", cast, "RIGHT", 0, 0)
	p.square, p.lock, p.sign = square, symbol(castOver, square, "lock"), symbol(castOver, square, "hand")
	p.signName = "hand"
	p.look = { fill = p.castFill, square = square, lock = p.lock, sign = p.sign }
	cast:Hide()
	p.over:SetFrameLevel((castOver:GetFrameLevel() or 0) + 1)   -- the top of the plate's frames, the disc over this bar
end

-- The hairlines (SPEC-10 §10): one point of the design is one pixel at 100 % and less at 50 %, where a line of one point
-- (the fill inside the back, the ring of the disc, the dashes and ticks of an unknown reaction, the target's line and its
-- gap) would be half a pixel and fade. They are one physical pixel wide at least: `hair` is that, in the units of our
-- frame (never under 1: at 100 % and more they are the point they always were). Called when the part is built and when
-- the scale changes; nothing is written when the width has not changed.
function Parts.Rescale(f)
	local p = f.parts
	if not p then return end
	local h = hairOf(f)
	if p.hair == h then return end
	p.hair = h
	local inset = h * Parts.INSET
	p.bar:SetPoint("TOPLEFT", f, "TOPLEFT", inset, -inset)
	p.bar:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -inset, inset)
	if p.cast then
		p.castBar:SetPoint("TOPLEFT", p.cast, "TOPLEFT", Parts.CAST_ICON, -inset)
		p.castBar:SetPoint("BOTTOMRIGHT", p.cast, "BOTTOMRIGHT", -Parts.CAST_HEIGHT - inset, inset)
	end
	local disc = Parts.DISC - 2 * h * Parts.RING
	p.disc:SetSize(disc, disc)
	p.target:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 0, -h * Parts.TARGET_GAP)
	p.target:SetPoint("TOPRIGHT", f, "BOTTOMRIGHT", 0, -h * Parts.TARGET_GAP)
	p.target:SetHeight(h * Parts.TARGET_HEIGHT)
	local contour = p.contour
	for i = 1, 2 do contour[i]:SetHeight(h) end            -- the dashes, along the top and the bottom
	for i = 3, #contour do contour[i]:SetSize(h, 3) end    -- the ticks
end

-- The same contour for the texts of UI/PlateThreat.lua.
Parts.HALO, Parts.Text, Parts.SetText, Parts.SetShown = HALO, text, setText, setShown

---------------------------------------------------------------------------------------------------------------------
-- The parts
---------------------------------------------------------------------------------------------------------------------
local function showContour(p, shown)
	if p.contourShown == shown then return end
	p.contourShown = shown
	for i = 1, #p.contour do p.contour[i]:SetShown(shown) end
end

local riskOn = false   -- `plates.riskColour`, off by default (Parts.ReadSettings)

-- The badge's state token when the health is coloured by threat risk and the plate shows a badge; nil otherwise.
local function riskToken(unit)
	if not riskOn then return nil end
	local slot = Data and Data.Of(unit)
	local state = slot and slot.state
	if not state then return nil end
	return Theme.State(slot.ward and "ward" or Parts.STATE_ID[state] or "unknown").token
end

-- Paints `region` for the entry: the colour's token (the threat risk's `risk` instead, but for a tapped mob), or the
-- game's own choice between tapped and that colour when *tapped* is secret. `key` remembers what is painted so that
-- the same colour is not set again.
local function paintRegion(p, region, e, key, risk)
	if e.colour == "secret-tapped" then
		CPlates.FillTapped(region, e.unit, colourOf("plate-tapped"),
			colourOf(risk or Parts.TOKENS[e.reaction] or "plate-unknown"))
		p[key] = nil
		return
	end
	local token = Parts.TOKENS[e.colour] or "plate-unknown"
	if risk and e.colour ~= "tapped" then token = risk end
	if p[key] == token and p[key .. "Generation"] == generation then return end
	p[key], p[key .. "Generation"] = token, generation
	region:SetVertexColor(Theme.Color(token))
end

-- The classification icon on its disc (§6): none for "none" and "unknown".
local function class(p, e, risk)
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
	paintRegion(p, p.icon, e, "iconPaint", risk)
end

-- The bar's colour, the icon with it, and the contour of an unknown reaction.
local function colour(p, e)
	local risk = riskToken(e.unit)
	paintRegion(p, p.fill, e, "fillPaint", risk)
	showContour(p, e.reaction == "unknown" and e.colour ~= "tapped")
	class(p, e, risk)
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
-- `plates.level` (a missing key is on; the card is M14.7's) and `plates.riskColour` (a missing key is off), read when it may have changed, not at every plate.
function Parts.ReadSettings()
	local Config = ns.Config
	levelOn = not (Config and Config.db and Config:Get("account.settings.plates.level") == false)
	riskOn = (Config and Config.db and Config:Get("account.settings.plates.riskColour") == true) or false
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
	-- the colour of its difficulty (fix `level-colours`, §7.1): `text-2` when the player's own level is not known; the
	-- tokens are the panel's, in the theme's own variant (Aurora's are the dark inks, on the halo in its `bg`)
	local token = LevelColour.Token(value)
	if p.levelToken ~= token then
		p.levelToken = token
		Theme.Text(p.level, token)
	end
	if p.levelShown ~= true then
		p.levelShown = true
		setShown(p.level, p.levelHalo, true)
	end
end

local function marker(p, unit)
	local shown, how = CPlates.FillMarker(p.marker, unit)   -- drawn at each reading: a secret one cannot be compared
	how = how or "readable"
	Parts.markers[how] = Parts.markers[how] + 1
	if p.markerShown ~= shown then
		p.markerShown = shown
		p.marker:SetShown(shown)
	end
end

---------------------------------------------------------------------------------------------------------------------
-- The cast bar (M14.6)
---------------------------------------------------------------------------------------------------------------------
-- Set by UI/Plates.lua: every cast bar's look again. The book calls it, only while a bar is on screen.
Parts.onStop = false
local casting = 0   -- how many cast bars are on screen

local function showCast(p, shown)
	if p.castShown == shown then return end
	p.castShown = shown
	p.cast:SetShown(shown)
	casting = casting + (shown and 1 or -1)
	Book.onStop = casting > 0 and Parts.onStop
end

local function hideCast(p)
	p.castSerial = false   -- never nil: a key a collection found nil would rehash the table when set again
	showCast(p, false)
end

-- Whether the cast going on can be interrupted, and with what (M18.9).
local function lock(p, unit, kind)
	local cooling = Book.CastStopCooling()
	local _, how = CPlates.FillLock(p.look, unit, kind, colourOf("plate-cast-locked"),
		colourOf(cooling and "plate-cast-cooling" or "plate-cast"), colourOf("plate-cast-unknown"))
	local name = how and how ~= "secret" and "question" or cooling and "stopwatch" or "hand"
	if p.signName ~= name then
		p.signName = name
		p.sign:SetTexCoord(Assets.IconCoords(name))
	end
end

-- The duration object of the cast going on; without one, the bar without its fill (the name stays).
local function timer(p, unit, kind)
	local timed = CPlates.FillCast(p.castBar, unit, kind) and true or false
	if p.castTimed ~= timed then
		p.castTimed = timed
		p.castBar:SetShown(timed)
	end
	if not timed then Parts.stats.untimed = Parts.stats.untimed + 1 end
end

-- The bar of the entry's cast: filled once per cast (`force`: again, the plate was drawn anew), hidden without one.
local function castBar(f, p, e, force)
	local kind = e.cast
	if not kind or not Registry.castsWanted then   -- casts registered for another consumer only (M17.3): no bar
		hideCast(p)
		return
	end
	if not force and p.castShown and p.castSerial == e.castSerial then return end
	local unit = e.unit
	if not p.cast then buildCast(f, p) end
	if not CPlates.FillSpell(p.spell, p.spellIcon, unit, kind, p.spellHalo) then   -- no answer: no bar (§2.2)
		Parts.stats.castHidden = Parts.stats.castHidden + 1
		hideCast(p)
		return
	end
	Parts.stats.casts = Parts.stats.casts + 1
	p.castSerial = e.castSerial
	timer(p, unit, kind)
	lock(p, unit, kind)
	showCast(p, true)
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
	castBar(f, p, e, true)
end

-- A display event of the unit: "health", "name" or "level"; for the cast going on "cast" (delayed, channel updated:
-- the duration again) or "lock" (interruptible or not).
function Parts.Update(f, part)
	local p, unit = f.parts, f.unit
	if not p or not unit then return end
	if part == "health" then health(p, unit)
	elseif part == "name" then name(p, unit)
	elseif part == "level" then level(p, unit)
	elseif part == "cast" or part == "lock" then
		local e = p.castShown and Registry.Entry(unit)
		local kind = e and e.cast
		if not kind then return end
		if part == "cast" then timer(p, unit, kind) else lock(p, unit, kind) end
	end
end

-- PLATE_CAST_STARTED or PLATE_CAST_ENDED of the unit: the bar of the cast the registry has now, or none.
function Parts.Cast(f)
	local p = f.parts
	if not p then return end
	local e = f.unit and Registry.Entry(f.unit)
	if e and e.kind == "enemy" then castBar(f, p, e, false) else hideCast(p) end
end

function Parts.Marker(f)
	if f.parts and f.unit then marker(f.parts, f.unit) end
end

-- The plate's threat changed (Data/PlateThreat.lua): the colour again, which may follow the badge.
function Parts.Threat(f)
	local e = riskOn and f.parts and f.unit and Registry.Entry(f.unit)
	if e and e.kind == "enemy" then colour(f.parts, e) end
end

-- The registry's PLATE_CHANGED but "kind": the colour, the class or the flags (the colour again: a secret *tapped* is
-- handed to the game again).
function Parts.Changed(f)
	local e = f.unit and Registry.Entry(f.unit)
	if e and e.kind == "enemy" and f.parts then colour(f.parts, e) end
end

-- Our frame is hidden: it no longer holds the target's line nor a cast bar (a pooled frame keeps nothing of its unit).
function Parts.Clear(f)
	if marked == f then mark(nil) end
	if f.parts then hideCast(f.parts) end
end

if ns.addon then ns.addon.PlateParts = Parts end
