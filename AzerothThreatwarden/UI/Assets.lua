-- Assets: the one table of every texture, logo and font file of the addon (docs/specs/ui-style.md sections 1 and 3).
-- Lua 5.1.
-- Adapted from Azeroth Accord (UI/Assets.lua, itself from Finland Dragon Credit Points), same owner, GPL-3.0 (ADR 0012).
-- * tools/check_addon.py reads this file: every path below exists in Media/ and every file of Media/ but the font
--   licences is listed here (so each path is written out in full, not built from the addon name); the sizes are those of
--   the TGA headers (Tests/test_assets.lua checks them).
-- * All textures are white: the theme tints them (UI/Theme.lua). `slice` is the 9-slice margin in texels.
local ADDON_NAME, ns = ...
ns = ns or {}

local Assets = {}
ns.Assets = Assets
if ns.addon then ns.addon.Assets = Assets end   -- also reachable from tests

Assets.textures = {
	rr_fill_4   = { path = "Interface\\AddOns\\AzerothThreatwarden\\Media\\rr_fill_4.tga",   w = 64,  h = 64,  slice = 4 },
	rr_fill_8   = { path = "Interface\\AddOns\\AzerothThreatwarden\\Media\\rr_fill_8.tga",   w = 64,  h = 64,  slice = 8 },
	rr_fill_12  = { path = "Interface\\AddOns\\AzerothThreatwarden\\Media\\rr_fill_12.tga",  w = 64,  h = 64,  slice = 12 },
	rr_fill_18  = { path = "Interface\\AddOns\\AzerothThreatwarden\\Media\\rr_fill_18.tga",  w = 64,  h = 64,  slice = 18 },
	rr_ring_4   = { path = "Interface\\AddOns\\AzerothThreatwarden\\Media\\rr_ring_4.tga",   w = 64,  h = 64,  slice = 4 },
	rr_ring_8   = { path = "Interface\\AddOns\\AzerothThreatwarden\\Media\\rr_ring_8.tga",   w = 64,  h = 64,  slice = 8 },
	rr_ring_12  = { path = "Interface\\AddOns\\AzerothThreatwarden\\Media\\rr_ring_12.tga",  w = 64,  h = 64,  slice = 12 },
	rr_ring_18  = { path = "Interface\\AddOns\\AzerothThreatwarden\\Media\\rr_ring_18.tga",  w = 64,  h = 64,  slice = 18 },
	shadow      = { path = "Interface\\AddOns\\AzerothThreatwarden\\Media\\shadow.tga",      w = 128, h = 128, slice = 48 },
	glow_s      = { path = "Interface\\AddOns\\AzerothThreatwarden\\Media\\glow_s.tga",      w = 128, h = 128, slice = 48 },
	glow_l      = { path = "Interface\\AddOns\\AzerothThreatwarden\\Media\\glow_l.tga",      w = 128, h = 128, slice = 56 },
	pill        = { path = "Interface\\AddOns\\AzerothThreatwarden\\Media\\pill.tga",        w = 64,  h = 32,  slice = 16 },
	circle      = { path = "Interface\\AddOns\\AzerothThreatwarden\\Media\\circle.tga",      w = 64,  h = 64 },
	blob_radial = { path = "Interface\\AddOns\\AzerothThreatwarden\\Media\\blob_radial.tga", w = 128, h = 128 },
	dash        = { path = "Interface\\AddOns\\AzerothThreatwarden\\Media\\dash.tga",        w = 8,   h = 8 },
	icons       = { path = "Interface\\AddOns\\AzerothThreatwarden\\Media\\icons.tga",       w = 256, h = 256, cell = 16 },
	call_icons  = { path = "Interface\\AddOns\\AzerothThreatwarden\\Media\\call_icons.tga",  w = 128, h = 128, cell = 32 },
	-- the two arcs of an enemy behind the camera (M22.3): 128x64 cells, the arc in the top `arc` rows (tools/make_media.py)
	direction   = { path = "Interface\\AddOns\\AzerothThreatwarden\\Media\\direction.tga",   w = 256, h = 64, cell = 128, arc = 40 },
}

-- The addon's logo (the AddOn Compartment icon is the TOC's `## IconTexture`, logo_64) and the logos of the Italian
-- guild NEBULA for the credits (used with the guild's permission, docs/third-party.md): the dark one on the dark themes
-- (Nebula, Warden), the light one on Aurora.
Assets.logos = {
	logo_256     = { path = "Interface\\AddOns\\AzerothThreatwarden\\Media\\logo_256.tga",         w = 256, h = 256 },
	logo_64      = { path = "Interface\\AddOns\\AzerothThreatwarden\\Media\\logo_64.tga",          w = 64,  h = 64 },
	nebula_dark  = { path = "Interface\\AddOns\\AzerothThreatwarden\\Media\\nebula_dark_256.tga",  w = 256, h = 256 },
	nebula_light = { path = "Interface\\AddOns\\AzerothThreatwarden\\Media\\nebula_light_256.tga", w = 256, h = 256 },
}

-- Cells of the icon sheet, in the order of tools/make_media.py (ICON_NAMES, 16 per row), all drawn for this addon.
Assets.icons = { "chevron", "check", "cross", "dashed", "skull", "shield", "heal", "sword", "star", "gear", "arrow_up",
	"arrow_down", "lock", "eye", "dot", "plus",
	"info", "warn", "search", "filter", "copy", "trash", "edit", "calendar", "clock", "user", "users", "crown",
	"coin", "refresh", "download", "upload",
	"bell", "flag", "minus", "gem", "bag", "book", "link", "arrow_left",
	"state-safe", "state-warning", "state-danger", "state-unknown", "unlock", "tank", "trend-up", "trend-down",
	"trend-flat", "predict", "stale", "role-tank", "role-healer", "role-dps", "coach", "mute",
	"play", "pause", "step-back", "step-forward", "skip-back", "skip-forward", "pull", "pin", "dragon",
	"near-far", "near-careful", "near-may", "near-unknown",
	"school-holy", "school-fire", "school-nature", "school-frost", "school-shadow", "school-arcane", "school-mixed",
	"hand", "stopwatch", "question", "state-ward" }

-- Cells of the call icon sheet (SPEC-10 §16.9, M18.3), 4 per row, in the order of tools/make_media.py
-- (CALL_ICON_NAMES), which is the glossary's order of Data/CallIcons.lua. Their own art, never the game's.
Assets.callIcons = { "flame", "wave", "leaf", "bolt", "bell", "key", "feather", "hammer", "tower", "horn", "rose",
	"snow" }

-- The two arcs of an enemy behind the camera, in the order of the cells of direction.tga (BEHIND_NAMES of
-- tools/make_media.py): the thin open arc of *Careful*, the thick one with a dot of *May pull*.
Assets.behind = { "careful", "may" }

-- Fonts (docs/third-party.md). Orbitron ships whole (it declares a Reserved Font Name): it is used for the title only, in
-- capitals, and has no middle dot or arrow. `fallback` is the game font used when SetFont fails or the player chose the
-- game's fonts ("FRIZQT" for the display face, "STANDARD" for the others). Noto Sans and Noto Sans JP (M19.2, ADR 0029)
-- draw the languages of other scripts: UI/Theme.lua picks the file of each role per script (SCRIPT_FONTS). Noto Sans KR and Noto
-- Sans SC (ADR 0035, Regular only, about 2.4 and 2.2 MB) draw the names of Korean and Chinese players, and those two
-- interface languages on a client that has no font for them; Core/TextScript.lua says which font a text needs.
Assets.fonts = {
	display      = { path = "Interface\\AddOns\\AzerothThreatwarden\\Media\\Fonts\\Orbitron-Bold.ttf",         fallback = "FRIZQT" },
	text         = { path = "Interface\\AddOns\\AzerothThreatwarden\\Media\\Fonts\\Outfit-Regular.ttf",        fallback = "STANDARD" },
	textMedium   = { path = "Interface\\AddOns\\AzerothThreatwarden\\Media\\Fonts\\Outfit-Medium.ttf",         fallback = "STANDARD" },
	textSemiBold = { path = "Interface\\AddOns\\AzerothThreatwarden\\Media\\Fonts\\Outfit-SemiBold.ttf",       fallback = "STANDARD" },
	mono         = { path = "Interface\\AddOns\\AzerothThreatwarden\\Media\\Fonts\\JetBrainsMono-Regular.ttf", fallback = "STANDARD" },
	monoMedium   = { path = "Interface\\AddOns\\AzerothThreatwarden\\Media\\Fonts\\JetBrainsMono-Medium.ttf",  fallback = "STANDARD" },
	noto           = { path = "Interface\\AddOns\\AzerothThreatwarden\\Media\\Fonts\\NotoSans-Regular.ttf",    fallback = "STANDARD" },
	notoMedium     = { path = "Interface\\AddOns\\AzerothThreatwarden\\Media\\Fonts\\NotoSans-Medium.ttf",     fallback = "STANDARD" },
	notoSemiBold   = { path = "Interface\\AddOns\\AzerothThreatwarden\\Media\\Fonts\\NotoSans-SemiBold.ttf",   fallback = "STANDARD" },
	notoJP         = { path = "Interface\\AddOns\\AzerothThreatwarden\\Media\\Fonts\\NotoSansJP-Regular.ttf",  fallback = "STANDARD" },
	notoJPSemiBold = { path = "Interface\\AddOns\\AzerothThreatwarden\\Media\\Fonts\\NotoSansJP-SemiBold.ttf", fallback = "STANDARD" },
	notoKR         = { path = "Interface\\AddOns\\AzerothThreatwarden\\Media\\Fonts\\NotoSansKR-Regular.ttf",  fallback = "STANDARD" },
	notoSC         = { path = "Interface\\AddOns\\AzerothThreatwarden\\Media\\Fonts\\NotoSansSC-Regular.ttf",  fallback = "STANDARD" },
}

-- The logo that goes with a theme's credits: the NEBULA logo for a dark or a light surface.
function Assets.NebulaLogo(dark)
	return dark and Assets.logos.nebula_dark or Assets.logos.nebula_light
end

-- Every file path of the tables, sorted: for the offline check and the probes.
function Assets.AllPaths()
	local out = {}
	for _, group in ipairs({ Assets.textures, Assets.logos, Assets.fonts }) do
		for _, t in pairs(group) do out[#out + 1] = t.path end
	end
	table.sort(out)
	return out
end

-- Every texture file (textures and logos, not fonts): what the probes ask the client to load.
function Assets.TexturePaths()
	local out = {}
	for _, group in ipairs({ Assets.textures, Assets.logos }) do
		for _, t in pairs(group) do out[#out + 1] = t.path end
	end
	table.sort(out)
	return out
end

-- An icon of the sheet as an inline texture escape for a text ("|T...|t"), `size` points high (default 12); "" for an unknown name.
function Assets.IconText(name, size)
	local l, r, t, b = Assets.IconCoords(name)
	if not l then return "" end
	local sheet = Assets.textures.icons
	size = size or 12
	return ("|T%s:%d:%d:0:0:%d:%d:%d:%d:%d:%d|t"):format(sheet.path, size, size, sheet.w, sheet.h,
		l * sheet.w, r * sheet.w, t * sheet.h, b * sheet.h)
end

local function cellCoords(sheet, names, name)
	for i, n in ipairs(names) do
		if n == name then
			local per = sheet.w / sheet.cell
			local col, row = (i - 1) % per, math.floor((i - 1) / per)
			local s = sheet.cell / sheet.w
			return col * s, (col + 1) * s, row * s, (row + 1) * s
		end
	end
end

-- Texture coordinates of an icon of the sheet: left, right, top, bottom.
function Assets.IconCoords(name)
	return cellCoords(Assets.textures.icons, Assets.icons, name)
end

-- Texture coordinates of the arc of a state ("careful" or "may") in direction.tga: left, right, top, bottom; nil else.
function Assets.BehindCoords(state)
	local sheet = Assets.textures.direction
	for i, name in ipairs(Assets.behind) do
		if name == state then
			local s = sheet.cell / sheet.w
			return (i - 1) * s, i * s, 0, sheet.arc / sheet.h
		end
	end
end

-- The same for a call icon, in its own sheet (Assets.textures.call_icons); nil for an unknown id.
function Assets.CallIconCoords(id)
	return cellCoords(Assets.textures.call_icons, Assets.callIcons, id)
end
