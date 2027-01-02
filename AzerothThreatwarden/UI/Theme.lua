-- Theme: the tokens of docs/specs/ui-style.md sections 3.5 and 4 in three themes (Nebula, Aurora, Warden), the four
-- state tokens of the threat (the same in every theme) in the palettes of 4.4, the secondary marks (SPEC-07 §5), the
-- registry of tinted regions, font objects, the Px() helper and the 9-slice shapes. Lua 5.1; UI only, no game data. This is the only file of the addon that writes a colour (tools/check_addon.py).
-- Adapted from Azeroth Accord (UI/Theme.lua, itself from Finland Dragon Credit Points), same owner, GPL-3.0 (ADR 0012).
-- Changes: the Warden theme takes the place of Accord's, Theme.STATE, the compact fonts, and every client call through
-- Core/Compat.lua (ARC-02). The look is saved per ACCOUNT (account.settings.theme / effects / animations / font).
-- * Every texture is white; a region that shows a token registers itself (Theme.Tint / Theme.Text / Theme.Call) and
--   Theme.Apply recolours all of them without /reload. The registry has weak keys: a region that is gone costs nothing.
-- * A font that fails to load falls back to the game's font (SetFont raises); "Font: game" forces the fallback.
-- * M19.2 (SPEC-08 §11.2, ADR 0029): a font per script. Each language has a script (SCRIPT_OF) and each script its
--   candidate files per role (SCRIPT_FONTS); the interface draws with the script of its language, or of the client
--   when the language is Latin (SPEC-09 Q119), and tells Core/Locale.lua which languages can be drawn (Q117).
-- * ADR 0035: the font of a NAME follows the text, not only the interface. Theme.SetNameText writes a text and gives
--   its FontString the font object of the script Core/TextScript.lua finds in it (Outfit for what Outfit draws, Noto
--   Sans, Noto Sans JP, KR or SC for the rest), at the role and size of the FontString's own font; a plain ASCII text
--   keeps the font object of the interface. Noto Sans KR and SC also make Korean and Chinese usable on a Latin client.
-- * With the `accessibility` switch on (M8.4) the saved palette and marks (account.settings.palette / marks) apply;
--   off, `standard` and `both`.
-- * The colour of what is on (a switch, the chosen segment, a slider, the focused field) is the player's choice
--   (account.settings.activeColour, the owner 2026-12-14, ADR 0032): the theme's accent or a teal, `control-active`.
-- * Bus: THEME_CHANGED(themeId) after Apply (also for a new palette or new marks); it listens to CONFIG_LOADED (reads
--   the saved look) and CONFIG_CHANGED.
local ADDON_NAME, ns = ...
ns = ns or {}

local Theme = {}
ns.Theme = Theme
if ns.addon then ns.addon.Theme = Theme end   -- also reachable from tests

local Assets, Compat, TextScript = ns.Assets, ns.Compat, ns.TextScript
local type, pairs, ipairs, pcall, tostring, find = type, pairs, ipairs, pcall, tostring, string.find

-- --- tokens ------------------------------------------------------------------------------------------------------------

local function hex(s)
	return { tonumber(s:sub(2, 3), 16) / 255, tonumber(s:sub(4, 5), 16) / 255, tonumber(s:sub(6, 7), 16) / 255, 1 }
end
local function rgba(r, g, b, a) return { r / 255, g / 255, b / 255, a } end

-- Token names, in the order of the spec's table. Every theme defines every one of them (tests check the parity).
Theme.TOKENS = { "bg", "surface-1", "surface-2", "surface-3", "raised", "border-subtle", "border", "border-strong",
	"outline",              -- the edge of a control (a field, a switch, a selector, a secondary button): 3:1, WCAG 1.4.11
	"text-1", "text-2", "text-3", "on-accent", "accent", "accent-hover", "accent-text", "accent-2", "neon", "neon-core",
	"ok", "warn", "err", "highlight", "scrim", "grad-1", "grad-2", "grad-3", "grad-4",
	"secondary-container", "on-secondary-container",   -- the chosen row of a list and what is written on it
	-- the ink of a fill in `err`. Nothing has such a fill today; it is here, checked, so that the first one (a count, a
	-- button that deletes) does not take `on-accent`, which is not made for it
	"on-error",
	"control-active",       -- the teal of what is on, when the player chooses it (Theme.ACTIVE_COLOURS below)
	"series-1", "series-2", "series-3", "series-4", "series-5", "series-6" }
-- The lines of the Threat Timeline (ui-style 3.5, SR-01..SR-03): at least 3:1 on bg and surface-1, far from the state
-- hues and from each other. The player is always series-1.
Theme.SERIES = { "series-1", "series-2", "series-3", "series-4", "series-5", "series-6" }

-- The values of Nebula and Aurora and the seven tokens from `outline` to `control-active` are Azeroth Accord's
-- (be42a07a); which ones differ, and why, is in docs/specs/ui-style.md 4.5.
local function lightBorders(r, g, b) return rgba(r, g, b, .07), rgba(r, g, b, .13), rgba(r, g, b, .24) end

Theme.themes = {
	nebula = {
		name = "Nebula", dark = true,
		bg = hex("#0B0612"), ["surface-1"] = hex("#110A1A"), ["surface-2"] = hex("#170F22"), ["surface-3"] = hex("#1E142C"),
		raised = hex("#2A1D3B"), outline = hex("#6D637D"),
		["border-subtle"] = rgba(243, 238, 247, .08), border = rgba(243, 238, 247, .14), ["border-strong"] = rgba(243, 238, 247, .26),
		["text-1"] = hex("#F3EEF7"), ["text-2"] = hex("#C3B8D1"), ["text-3"] = hex("#9A8FAB"),
		["on-accent"] = hex("#1A0710"), accent = hex("#FC7E46"), ["accent-hover"] = hex("#FDA877"), ["accent-text"] = hex("#FC8C46"),
		["accent-2"] = hex("#EE4662"), neon = hex("#C45BC4"), ["neon-core"] = hex("#9A2A9A"),
		ok = hex("#46C28F"), warn = hex("#F2B33D"), err = hex("#FF6369"),
		highlight = rgba(255, 255, 255, .06), scrim = rgba(5, 2, 10, .72),
		["grad-1"] = hex("#FC8C46"), ["grad-2"] = hex("#EE4662"), ["grad-3"] = hex("#9A2A9A"), ["grad-4"] = hex("#702AA8"),
		["secondary-container"] = hex("#3B2A52"), ["on-secondary-container"] = hex("#EBDDF8"),
		["on-error"] = hex("#3D0509"),
		["control-active"] = hex("#36B7AE"),
		["series-1"] = hex("#4CD7F6"), ["series-2"] = hex("#B79CFF"), ["series-3"] = hex("#FF79C6"),
		["series-4"] = hex("#D4E157"), ["series-5"] = hex("#4A6CFF"), ["series-6"] = hex("#F1F1F1"),
	},
	aurora = {
		name = "Aurora", dark = false,
		bg = hex("#F5F8FA"), ["surface-1"] = hex("#FFFFFF"), ["surface-2"] = hex("#EAF0F4"), ["surface-3"] = hex("#E1E9EF"),
		raised = hex("#FFFFFF"), outline = hex("#748493"),
		["text-1"] = hex("#0B1B2B"), ["text-2"] = hex("#3C4E60"), ["text-3"] = hex("#526476"),
		["on-accent"] = hex("#FFFFFF"), accent = hex("#0054B6"), ["accent-hover"] = hex("#003F8A"), ["accent-text"] = hex("#0054B6"),
		["accent-2"] = hex("#00766C"), neon = hex("#008F84"), ["neon-core"] = hex("#009A9A"),   -- the site's #00A89A darkened to 3:1 on the light surface
		ok = hex("#176A46"), warn = hex("#835300"), err = hex("#B02329"),
		highlight = rgba(255, 255, 255, .6), scrim = rgba(11, 27, 43, .45),
		["grad-1"] = hex("#0054B6"), ["grad-2"] = hex("#007EA8"), ["grad-3"] = hex("#00A89A"), ["grad-4"] = hex("#70C446"),
		["secondary-container"] = hex("#C8DAF0"), ["on-secondary-container"] = hex("#0A2A4F"),
		["on-error"] = hex("#FFFFFF"),
		["control-active"] = hex("#00695F"),
		["series-1"] = hex("#007EC7"), ["series-2"] = hex("#7C2BD9"), ["series-3"] = hex("#B5127B"),
		["series-4"] = hex("#5C6B00"), ["series-5"] = hex("#1A2F8F"), ["series-6"] = hex("#0F1720"),
	},
	warden = {   -- from the palette of the logo (assets/logo-source.webp), docs/specs/ui-style.md 4.1
		name = "Warden", dark = true,
		bg = hex("#06141A"), ["surface-1"] = hex("#0B1D22"), ["surface-2"] = hex("#11272B"), ["surface-3"] = hex("#173135"),
		raised = hex("#1E3B3E"), outline = hex("#86806C"),
		["border-subtle"] = rgba(239, 232, 216, .08), border = rgba(239, 232, 216, .14), ["border-strong"] = rgba(239, 232, 216, .26),
		["text-1"] = hex("#EFE8D8"), ["text-2"] = hex("#CFC5AE"), ["text-3"] = hex("#A8A18D"),
		["on-accent"] = hex("#221605"), accent = hex("#C89B58"), ["accent-hover"] = hex("#DDB676"), ["accent-text"] = hex("#D9B57A"),
		["accent-2"] = hex("#5FAE86"), neon = hex("#9BEBC0"), ["neon-core"] = hex("#4FA37C"),
		ok = hex("#5CCB8D"), warn = hex("#F2B33D"), err = hex("#FC7C6B"),
		highlight = rgba(255, 255, 255, .06), scrim = rgba(2, 9, 12, .72),
		["grad-1"] = hex("#D9B57A"), ["grad-2"] = hex("#A8D9A0"), ["grad-3"] = hex("#5FAE86"), ["grad-4"] = hex("#1F6B5C"),
		["secondary-container"] = hex("#4A3D24"), ["on-secondary-container"] = hex("#F3E4C3"),
		["on-error"] = hex("#3D0702"),
		["control-active"] = hex("#39B8AA"),
		["series-1"] = hex("#4CD7F6"), ["series-2"] = hex("#B79CFF"), ["series-3"] = hex("#FF79C6"),
		["series-4"] = hex("#D4E157"), ["series-5"] = hex("#4A6CFF"), ["series-6"] = hex("#F1F1F1"),
	},
}
do
	local a = Theme.themes.aurora
	a["border-subtle"], a.border, a["border-strong"] = lightBorders(11, 27, 43)
end

Theme.ORDER = { "nebula", "aurora", "warden" }
Theme.DEFAULT = "nebula"

-- `ok`, `warn` and `err` of each theme in the palettes for colour vision (ui-style 4.4): blue, yellow and brick where red
-- and green look alike; teal, pink and red where blue and yellow do. Nebula and Aurora have Accord's (be42a07a), Warden
-- its own. `standard` is the theme as written above.
local function outcomes(ok, warn, err) return { ok = hex(ok), warn = hex(warn), err = hex(err) } end
Theme.OUTCOME_PALETTES = {
	standard = {},   -- filled below from the themes
	redgreen = {
		nebula = outcomes("#268AF5", "#FBC837", "#CA765F"),
		aurora = outcomes("#065BB5", "#7D4D05", "#845144"),
		warden = outcomes("#6DABDF", "#FFD404", "#DC8C81"),
	},
	blueyellow = {
		nebula = outcomes("#19EBBF", "#FAA7DE", "#FE431E"),
		aurora = outcomes("#146350", "#9F0F80", "#B12307"),
		warden = outcomes("#31E1C7", "#F3BEE6", "#F87962"),
	},
}
for id, theme in pairs(Theme.themes) do
	Theme.OUTCOME_PALETTES.standard[id] = { ok = theme.ok, warn = theme.warn, err = theme.err }
end

-- The colour of what is on (ADR 0032): five roles, each the token it shows in either choice. `active` is the track of a
-- switch that is on, the ring of the field with the keyboard and the fill of a slider, `active-end` the end of that fill,
-- `on-active` the thumb of the switch; `segment` and `on-segment` the chosen segment and its word. What lies on the teal
-- is surface-1.
Theme.ACTIVE_TOKENS = { "active", "active-end", "on-active", "segment", "on-segment" }
Theme.ACTIVE_COLOURS = {
	theme = { active = "accent", ["active-end"] = "accent-2", ["on-active"] = "on-accent", segment = "raised",
		["on-segment"] = "text-1" },
	teal = { active = "control-active", ["active-end"] = "control-active", ["on-active"] = "surface-1",
		segment = "control-active", ["on-segment"] = "surface-1" },
}

-- The state colours of the threat (ui-style 4.2, ADR 0015 rule 4): outside the themes, so that no theme can change
-- them (ST-01), plus `on-state`, the ink of the word and the icon inside a state badge. `state-ward` is the fifth fill: the
-- look of SAFE for a tank holding the mob with room (M18.14). A palette (ui-style 4.4, SPEC-07
-- §5.2) replaces only the five fills; every fill stays in the narrow luminance band that holds 4.5:1 for `on-state` and
-- 3:1 on every surface of every theme (Tests/test_theme.lua recomputes all of it).
Theme.PALETTE_ORDER = { "standard", "redgreen", "blueyellow" }
Theme.STATE_PALETTES = {
	standard = {
		["state-safe"] = hex("#299159"), ["state-warning"] = hex("#B07309"), ["state-danger"] = hex("#E5473C"),
		["state-unknown"] = hex("#6F819A"), ["on-state"] = hex("#0A0F14"), ["state-ward"] = hex("#9474A3"),
	},
	redgreen = {   -- for deuteranopia and protanopia: blue, golden amber, vermilion, neutral grey, rose
		["state-safe"] = hex("#0D7FF2"), ["state-warning"] = hex("#A67B00"), ["state-danger"] = hex("#D35B4E"),
		["state-unknown"] = hex("#828282"), ["on-state"] = hex("#0A0F14"), ["state-ward"] = hex("#DB4B78"),
	},
	blueyellow = {   -- for tritanopia: teal, pink, red, neutral grey, mauve
		["state-safe"] = hex("#00908B"), ["state-warning"] = hex("#D24DA6"), ["state-danger"] = hex("#F43427"),
		["state-unknown"] = hex("#828282"), ["on-state"] = hex("#0A0F14"), ["state-ward"] = hex("#9474A3"),
	},
}
-- The table of the active palette: what Theme.Color reads for a state token.
Theme.STATE = Theme.STATE_PALETTES.standard

-- The colours of the Plateswarden plates (SPEC-10 §8, M14.5): outside the themes like the states (a plate sits on the
-- game world, not on a window), one table per palette of PALETTE_ORDER. The reaction tokens change with the palette;
-- the cast ones and the two dark backs are the same in every palette, but for the two looks of a cast (M18.9) a palette
-- would show as another one: "on cooldown" beside the neutral's yellow, "not known" beside the blue. Tests/test_theme.lua
-- recomputes the contrasts, tools/check_colour_vision.py the differences.
local PLATE_SHARED = {
	["plate-tapped"] = hex("#9E9E9E"), ["plate-cast"] = hex("#6FA8FF"), ["plate-cast-locked"] = hex("#9E9E9E"),
	["plate-cast-cooling"] = hex("#FFD84D"), ["plate-cast-unknown"] = hex("#B79CFF"),
	["plate-back"] = rgba(10, 15, 20, .80), ["plate-disc"] = rgba(10, 15, 20, .92),
}
local function plates(own)
	for token, colour in pairs(PLATE_SHARED) do own[token] = own[token] or colour end
	return own
end
Theme.PLATE_TOKENS = { "plate-hostile", "plate-neutral", "plate-tapped", "plate-unknown", "plate-cast",
	"plate-cast-locked", "plate-cast-cooling", "plate-cast-unknown", "plate-back", "plate-disc" }
Theme.PLATE_PALETTES = {
	standard = plates({ ["plate-hostile"] = hex("#D8402F"), ["plate-neutral"] = hex("#E3B91C"),
		["plate-unknown"] = hex("#6F819A") }),
	redgreen = plates({ ["plate-hostile"] = hex("#D55E00"), ["plate-neutral"] = hex("#F0E442"),
		["plate-unknown"] = hex("#828282"), ["plate-cast-cooling"] = hex("#D8B448"),
		["plate-cast-unknown"] = hex("#A884CC") }),
	blueyellow = plates({ ["plate-hostile"] = hex("#E8392B"), ["plate-neutral"] = hex("#F2C94C"),
		["plate-unknown"] = hex("#828282"), ["plate-cast-cooling"] = hex("#FCE43C") }),
}
Theme.PLATE = Theme.PLATE_PALETTES.standard
-- The colours of the call icons (SPEC-10 §16.9, M18.3): outside the themes like the plates, so that "the orange flame"
-- is the same colour on every player's screen. Each reaches 3:1 on plate-back, on the window background and on the two
-- surfaces of a row, in every theme, and stays far from the four state fills of its palette (an icon never looks like
-- DANGER). A palette replaces only the colours that would look like one of ITS states. Shape and name say the icon;
-- the colour is never the only sign. Tests/test_theme.lua recomputes all of it.
local CALL_SHARED = {
	["call-flame"] = hex("#DC5F00"), ["call-wave"] = hex("#0069F5"), ["call-leaf"] = hex("#009B00"),
	["call-bolt"] = hex("#789100"), ["call-bell"] = hex("#787332"), ["call-key"] = hex("#C837EB"),
	["call-feather"] = hex("#009696"), ["call-hammer"] = hex("#786E64"), ["call-tower"] = hex("#C37364"),
	["call-horn"] = hex("#A55582"), ["call-rose"] = hex("#FF009B"), ["call-snow"] = hex("#0091D2"),
}
local function calls(own)
	for token, colour in pairs(CALL_SHARED) do own[token] = own[token] or colour end
	return own
end
Theme.CALL_TOKENS = { "call-flame", "call-wave", "call-leaf", "call-bolt", "call-bell", "call-key", "call-feather",
	"call-hammer", "call-tower", "call-horn", "call-rose", "call-snow" }
Theme.CALL_PALETTES = {
	standard = calls({}),
	redgreen = calls({ ["call-wave"] = hex("#7850FA"), ["call-hammer"] = hex("#417891"),
		["call-tower"] = hex("#9B6450") }),
	blueyellow = calls({ ["call-feather"] = hex("#009B69"), ["call-hammer"] = hex("#417891") }),
}
Theme.CALL = Theme.CALL_PALETTES.standard
-- The colours of Vigilwarden's proximity (SPEC-11 §6.5, M21.5): a state of an estimate and the difficulty of a name.
-- One table per palette and per kind of theme: `dark` for Nebula and Warden, `light` for Aurora. Far from the state
-- fills on purpose (an estimate must not look like DANGER); they are texts, at least 4.5:1 on bg and the two rows'
-- surfaces. The difficulty in `redgreen` is Accord's quest scale (be42a07a); `diff-purple` (fix `level-colours`, 2026-12-21: three or more levels above red, and "??") is far from `diff-red` and from `near-careful`, the other purple. `near-ghost` is for the line of a ghost (M21.7). *Far* and *Unknown* use text-2 and text-3.
Theme.NEAR_TOKENS = { "near-careful", "near-may", "near-ghost", "diff-grey", "diff-green", "diff-yellow", "diff-orange",
	"diff-red", "diff-purple" }
local function near(values)
	local out = {}
	for i, token in ipairs(Theme.NEAR_TOKENS) do out[token] = hex(values[i]) end
	return out
end
Theme.NEAR_PALETTES = {
	standard = {
		dark = near({ "#C7A6FF", "#FF7CC4", "#8FD3FF", "#A3A3A3", "#55C96B", "#F2D64B", "#FF9340", "#FF7068", "#CC66FF" }),
		light = near({ "#6B35C9", "#B0106F", "#0B6290", "#5C6670", "#1B7537", "#766000", "#A04400", "#B9222A", "#8B0F9E" }),
	},
	redgreen = {
		dark = near({ "#95A4F6", "#F5B5CE", "#8FD3FF", "#A3A3A3", "#5E99FD", "#FBF51B", "#FEBB71", "#F67621", "#BE6DC7" }),
		light = near({ "#3D4FD0", "#8A0A5C", "#0B6290", "#5C6670", "#044CB6", "#676004", "#5F4307", "#804839", "#6F3473" }),
	},
	blueyellow = {
		dark = near({ "#D9A0FF", "#FF6FA0", "#7FDCD6", "#A3A3A3", "#3CC7C0", "#F7C6E4", "#FF9A6B", "#FF6B5E", "#D056F5" }),
		light = near({ "#7A2BC0", "#B01250", "#00696A", "#5C6670", "#00716D", "#8A3A70", "#A34016", "#B81E1E", "#591173" }),
	},
}
Theme.NEAR = Theme.NEAR_PALETTES.standard
-- How each state shows (ST-02: always an icon and a word together). `labelKey` is a key of Locales/.
Theme.STATE_ORDER = { "safe", "ward", "warning", "danger", "unknown" }
Theme.STATES = {
	safe    = { token = "state-safe",    icon = "state-safe",    labelKey = "STATE_SAFE" },
	ward    = { token = "state-ward",    icon = "state-ward",    labelKey = "STATE_WARD" },
	warning = { token = "state-warning", icon = "state-warning", labelKey = "STATE_WARNING" },
	danger  = { token = "state-danger",  icon = "state-danger",  labelKey = "STATE_DANGER" },
	unknown = { token = "state-unknown", icon = "state-unknown", labelKey = "STATE_UNKNOWN" },
}

-- The definition of a state; anything that is not one of the five is unknown.
function Theme.State(id)
	return Theme.STATES[id] or Theme.STATES.unknown
end

function Theme.Has(id) return Theme.themes[id] ~= nil end
function Theme.List() return Theme.ORDER end
function Theme.Name(id) return Theme.themes[id] and Theme.themes[id].name or id end

local current = Theme.DEFAULT
function Theme.Current() return current end
function Theme.IsDark() return Theme.themes[current].dark end

-- The colour of a token in the current theme (or of `themeId`): r, g, b, a. A state, plate or call icon token is the
-- same in every theme.
-- An unknown token is magenta, so a typo shows.
function Theme.Color(token, themeId)
	local c = Theme.STATE[token] or Theme.PLATE[token]
		or (Theme.themes[themeId or current] or Theme.themes[Theme.DEFAULT])[token]
	if not c then
		-- the call icons last: a repaint asks mostly for the tokens above, which then cost no instruction more (the
		-- frame budget of Tests/long/test_frame_budget.lua)
		c = Theme.CALL[token]
		if not c then
			-- Vigilwarden's colours last of all, by the theme's kind
			c = Theme.NEAR[Theme.themes[themeId or current].dark and "dark" or "light"][token]
			if not c then return 1, 0, 1, 1 end
		end
	end
	return c[1], c[2], c[3], c[4]
end

-- --- palettes and secondary marks (SPEC-07 §5, M8.4) ------------------------------------------------------------------

local palette, marks, active = "standard", "both", "theme"
local MARK_MODES = { both = true, text = true, icons = true }

-- The saved account.settings.<name> while the `accessibility` switch is on; else nil (the default applies).
local function saved(name)
	if not (ns.Features and ns.Features.On("accessibility")) then return nil end
	local cfg = ns.Config
	if cfg and cfg.db then return cfg:Get("account.settings." .. name) end
	return nil
end

-- The three outcomes and the five active roles are written into the themes' own tables: Theme.Color, which every repaint
-- asks, finds them as it finds any token and costs nothing more.
local function useActive(id)
	active = id
	local roles = Theme.ACTIVE_COLOURS[id]
	for _, theme in pairs(Theme.themes) do
		for role, token in pairs(roles) do theme[role] = theme[token] end
	end
end

local function usePalette(id)
	palette = id
	for themeId, colours in pairs(Theme.OUTCOME_PALETTES[id]) do
		local theme = Theme.themes[themeId]
		for token, colour in pairs(colours) do theme[token] = colour end
	end
	Theme.STATE = Theme.STATE_PALETTES[id]
	Theme.PLATE = Theme.PLATE_PALETTES[id]
	Theme.CALL = Theme.CALL_PALETTES[id]
	Theme.NEAR = Theme.NEAR_PALETTES[id]
end
useActive(active)

-- Reads the saved colour of what is on, palette and marks (no repaint: the caller applies).
local function readChoices()
	local cfg = ns.Config
	local choice = cfg and cfg.db and cfg:Get("account.settings.activeColour")
	useActive(Theme.ACTIVE_COLOURS[choice or ""] and choice or "theme")
	local id = saved("palette")
	usePalette(Theme.STATE_PALETTES[id or ""] and id or "standard")
	local mode = saved("marks")
	marks = MARK_MODES[mode or ""] and mode or "both"
end

function Theme.Palette() return palette end

-- "theme" or "teal": the colour of what is on.
function Theme.ActiveColour() return active end

-- Switches that colour in every theme and recolours every registered region. It saves nothing, like SetPalette.
function Theme.SetActiveColour(id)
	if not Theme.ACTIVE_COLOURS[id or ""] then return false end
	useActive(id)
	return Theme.Apply()
end

-- Switches the four state fills, `ok`, `warn` and `err` (and the plate, call icon and proximity colours) and recolours
-- every registered region, without /reload. Returns true when the palette exists. It saves nothing: the Settings card writes account.settings.palette and the theme follows.
function Theme.SetPalette(id)
	if not Theme.STATE_PALETTES[id or ""] then return false end
	usePalette(id)
	return Theme.Apply()
end

-- "both", "text" or "icons": how the secondary marks show (never the state badge, AC-01).
function Theme.MarksMode() return marks end

-- The locale key of the short word of each mark in "text" mode (SPEC-07 §5.3); false: the mark has no word there (the
-- pull bar keeps its own words). `holder` marks the unit that holds the mob when its role is not tank.
Theme.MARK_WORDS = {
	tank = "MARK_TANK", holder = "MARK_HOLDER", ["role-tank"] = "MARK_TANK", ["role-healer"] = "MARK_HEALER",
	["role-dps"] = "MARK_DPS", ["trend-up"] = "MARK_UP", ["trend-down"] = "MARK_DOWN", ["trend-flat"] = "MARK_FLAT",
	predict = "MARK_PREDICT", stale = "MARK_OLD", pin = "MARK_PIN", coach = "MARK_COACH", mute = "MARK_MUTE",
	pull = false,
}

-- How the mark `id` shows: whether its icon is drawn, and the locale key of the word that takes its place (or nil).
function Theme.Mark(id)
	if marks == "text" then
		local key = Theme.MARK_WORDS[id]
		if key ~= nil then return false, key or nil end
	end
	return true, nil
end

-- --- the chosen row, and the game's colours on a light surface ---------------------------------------------------------

-- On a chosen row (`secondary-container`) the outcomes and the muted text are under 4.5:1: what is written there in one
-- of these tokens takes the row's own ink. From Accord (Theme.OnSelection, be42a07a); here it answers the token to use,
-- so that the registry and Theme.Color cost nothing more.
Theme.SELECTION_SWAP = { ok = true, warn = true, err = true, ["text-3"] = true }
function Theme.OnSelection(token, chosen)
	if chosen and Theme.SELECTION_SWAP[token] then return "on-secondary-container" end
	return token
end

local function linear(c)
	if c <= 0.04045 then return c / 12.92 end
	return ((c + 0.055) / 1.055) ^ 2.4
end
local function luminance(r, g, b) return 0.2126 * linear(r) + 0.7152 * linear(g) + 0.0722 * linear(b) end

Theme.TEXT_CONTRAST, Theme.MARK_CONTRAST = 4.5, 3

-- A colour of the game (a class) as it can be seen in the current theme, or in `themeId`: as it is on a dark theme;
-- darkened on a light one, its hue kept, until it has `minimum` contrast (TEXT_CONTRAST) on the darkest surface a row can
-- have. The game's colours are made for its dark frames: a priest's white does not show on a white card. From Accord
-- (be42a07a). Returns r, g, b.
function Theme.Readable(r, g, b, themeId, minimum)
	local theme = Theme.themes[themeId or current] or Theme.themes[Theme.DEFAULT]
	if theme.dark then return r, g, b end
	local s = theme["secondary-container"]
	local limit = (luminance(s[1], s[2], s[3]) + 0.05) / (minimum or Theme.TEXT_CONTRAST) - 0.05
	local k = 1
	while k > 0 and luminance(r * k, g * k, b * k) > limit do k = k - 0.02 end
	if k < 0 then k = 0 end
	return r * k, g * k, b * k
end

-- --- the registry of tinted regions -----------------------------------------------------------------------------------

-- region -> list of { kind, token, extra }. Weak keys: a destroyed or collected region drops out by itself.
local registry = setmetatable({}, { __mode = "k" })

local function applyOne(region, entry)
	local kind = entry.kind
	if kind == "vertex" then
		local r, g, b, a = Theme.Color(entry.token)
		region:SetVertexColor(r, g, b, (a or 1) * (entry.alpha or 1))
	elseif kind == "color" then
		local r, g, b, a = Theme.Color(entry.token)
		region:SetColorTexture(r, g, b, (a or 1) * (entry.alpha or 1))
	elseif kind == "text" then
		local r, g, b, a = Theme.Color(entry.token)
		region:SetTextColor(r, g, b, a or 1)
	elseif kind == "rgb" then
		local r, g, b = Theme.Readable(entry.r, entry.g, entry.b)   -- a colour of the game, not of a theme
		region:SetTextColor(r, g, b, 1)
	elseif kind == "white" then
		region:SetTextColor(1, 1, 1, 1)   -- over a bar of the game, with the black outline: in every theme
	elseif kind == "class" then
		if Theme.IsDark() then
			region:SetTextColor(entry.r, entry.g, entry.b, 1)   -- the class colour on a dark surface
		else
			local r, g, b, a = Theme.Color("text-1")            -- on a light surface only the square is coloured
			region:SetTextColor(r, g, b, a or 1)
		end
	elseif kind == "fn" then
		entry.fn(region, current)
	end
end

-- applyOne for Theme.Apply. A repaint asks for a few dozen tokens about ten thousand times, mostly for the lines of a
-- chart: `colours` (token -> { r, g, b, a }, one table per repaint) keeps each answer (M24.2). applyOne stays as it is for
-- the registrations, which make nothing (ARC-06).
local function repaint(region, entry, colours)
	local kind = entry.kind
	if kind ~= "color" and kind ~= "vertex" then return applyOne(region, entry) end
	local token = entry.token
	local c = colours[token]
	if not c then
		c = { Theme.Color(token) }
		if token ~= nil then colours[token] = c end     -- no token is magenta, like an unknown one
	end
	if kind == "color" then
		region:SetColorTexture(c[1], c[2], c[3], (c[4] or 1) * (entry.alpha or 1))
	else
		region:SetVertexColor(c[1], c[2], c[3], (c[4] or 1) * (entry.alpha or 1))
	end
end

-- The colour of a text is one thing: a token ("text"), a class colour ("class") or a game colour ("rgb"); setting one
-- replaces the others, so a pooled row that is filled again never keeps the colour of its previous data.
local TEXT_COLOUR = { text = true, class = true, rgb = true, white = true }

-- Registers one colour of a region and applies it. One entry per kind: registering again replaces the token (a button
-- that changes style). The entry already there is written over, so recolouring a region allocates nothing: the threat
-- list does it whenever a row changes state or unit (ARC-06). A "fn" entry is always added.
local function add(region, kind, token, alpha, r, g, b, fn)
	local list = registry[region]
	if not list then list = {}; registry[region] = list end
	local entry
	for i = 1, #list do
		local k = list[i].kind
		if k ~= "fn" and (k == kind or (TEXT_COLOUR[k] and TEXT_COLOUR[kind])) then
			entry = list[i]
			break
		end
	end
	if not entry then
		entry = {}
		list[#list + 1] = entry
	end
	entry.kind, entry.token, entry.alpha, entry.r, entry.g, entry.b, entry.fn = kind, token, alpha, r, g, b, fn
	applyOne(region, entry)
	return region
end

-- A white texture shows `token` through SetVertexColor; `alpha` multiplies the token's own alpha.
function Theme.Tint(region, token, alpha) return add(region, "vertex", token, alpha) end
-- A solid-colour texture (SetColorTexture) in `token`.
function Theme.Fill(region, token, alpha) return add(region, "color", token, alpha) end
-- A FontString (or font object) coloured with `token`.
function Theme.Text(region, token) return add(region, "text", token) end
-- A FontString in a colour of the game (r, g, b in 0..1), not of a theme. It survives Apply.
function Theme.TextRGB(region, r, g, b) return add(region, "rgb", nil, nil, r, g, b) end
-- A FontString in white, for text drawn over a bar of the game in the outlined font (Theme.fontSpecs.SmallOutline): no
-- theme token fits a ground the addon does not own, and the light theme does not darken it (the outline carries it).
function Theme.TextWhite(region) return add(region, "white") end
-- A player's name: the class colour on the dark themes, text-1 on the light one (the square next to it carries the colour).
function Theme.ClassText(region, r, g, b) return add(region, "class", nil, nil, r, g, b) end
-- A free function fn(region, themeId) that sets whatever a token cannot (a gradient, a blend mode); runs now and on Apply.
function Theme.Call(region, fn) return add(region, "fn", nil, nil, nil, nil, nil, fn) end

-- The one colour of a region that a pool reuses for different things (the chart of UI/Timeline.lua): kind "fill" paints
-- it as a solid colour (SetColorTexture), kind "tint" colours its white image (SetVertexColor). Either replaces whatever
-- the region showed before, so a theme change never brings an old colour back. Nothing is allocated once the region is
-- known.
function Theme.Paint(region, kind, token, alpha)
	local wanted = kind == "fill" and "color" or "vertex"
	local list = registry[region]
	if list then
		for i = 1, #list do
			local k = list[i].kind
			if k == "color" or k == "vertex" then
				list[i].kind = wanted
				break
			end
		end
	end
	if wanted == "color" then region:SetVertexColor(1, 1, 1, 1) end   -- a tint left on the region would multiply the fill
	return add(region, wanted, token, alpha)
end

function Theme.Count()
	local n = 0
	for _ in pairs(registry) do n = n + 1 end
	return n
end

-- The two preferences of the Settings (docs/specs/ui-style.md §2: "Neon effects", "Animations"), saved per account. Both
-- are on by default; before Config:Load (the first frames of a load) the answer is the default.
local function preference(name)
	local cfg = ns.Config
	if cfg and cfg.db then
		local v = cfg:Get("account.settings." .. name)
		if type(v) == "boolean" then return v end
	end
	return true
end
function Theme.EffectsOn() return preference("effects") end
function Theme.AnimationsOn() return preference("animations") end

-- A soft glow of Media/glow_s or glow_l behind `parent`, white and tinted with `token`. Dark themes add it to the picture
-- (blend mode ADD, the site's neon); the light theme draws it as an ordinary soft shadow at half strength. It is hidden
-- with the "Neon effects" preference off. opts: layer, alpha. Returns the texture; the caller anchors it.
function Theme.Glow(parent, key, token, opts)
	opts = opts or {}
	local tex = Theme.Slice(parent, key, token, opts.layer or "BACKGROUND", opts.alpha or 0.4)   -- no token: the caller tints it
	tex._glow = true
	Theme.Call(tex, function(region, id)
		local dark = Theme.themes[id].dark
		if region.SetBlendMode then region:SetBlendMode(dark and "ADD" or "BLEND") end
		region:SetShown(Theme.EffectsOn() and region._want ~= false)
		region._additive = dark
	end)
	return tex
end

-- Shows or hides a glow on purpose (the one neon element of a view): it still disappears with "Neon effects" off.
function Theme.GlowShow(tex, shown)
	tex._want = shown and true or false
	tex:SetShown(tex._want and Theme.EffectsOn())
end

-- A text glow for the one display title of a view: a coloured shadow of the font, dark themes and effects on only.
function Theme.TextGlow(fs, token)
	Theme.Call(fs, function(region, id)
		local on = Theme.themes[id].dark and Theme.EffectsOn()
		local r, g, b = Theme.Color(token or "accent", id)
		if region.SetShadowColor then region:SetShadowColor(r, g, b, on and 0.55 or 0) end
		if region.SetShadowOffset then region:SetShadowOffset(0, on and -1 or 0) end
		region._glowing = on
	end)
end

-- Switches the theme and recolours every registered region. Returns true when the theme exists.
function Theme.Apply(id)
	if id ~= nil then
		if not Theme.themes[id] then return false end
		current = id
	end
	local colours = {}
	for region, list in pairs(registry) do
		for i = 1, #list do
			local ok, err = pcall(repaint, region, list[i], colours)
			if not ok then   -- a region that fails to repaint never stops the others; /atw debug counts it
				Theme.applyFailures = (Theme.applyFailures or 0) + 1
				Theme.lastFailure = Compat.CleanText(err)
			end
		end
	end
	if ns.Bus then ns.Bus.Emit("THEME_CHANGED", current) end
	return true
end

-- Reads the saved theme (account.settings.theme) and applies it; called when the saved data is loaded.
function Theme.Load()
	local id = ns.Config and ns.Config.db and ns.Config:Get("account.settings.theme") or Theme.DEFAULT
	if not Theme.themes[id] then id = Theme.DEFAULT end
	return Theme.Apply(id)
end

-- Saves and applies a theme. Returns ok, reason ("bad value", or what Config:Set refused: "read-only"...).
function Theme.Set(id)
	if not Theme.themes[id] then return false, "bad value" end
	if ns.Config and ns.Config.db and ns.Config.db.account then
		local ok, why = ns.Config:Set("account.settings.theme", id)
		if not ok then return false, why end
	end
	if current ~= id then Theme.Apply(id) end   -- Config's CONFIG_CHANGED has repainted already when it was on the bus
	return true
end

-- --- Px and snapping ---------------------------------------------------------------------------------------------------

-- One physical pixel in UI units of `frame` (UIParent by default): lines of 1 px stay sharp at any UI scale.
function Theme.PixelSize(frame)
	frame = frame or Compat.UIParent()
	local scale = frame and frame.GetEffectiveScale and frame:GetEffectiveScale() or 1
	local physical = Compat.PhysicalScreenHeight()
	if not scale or scale <= 0 then scale = 1 end
	return (768 / (physical or 768)) / scale
end

function Theme.Px(n, frame) return (n or 1) * Theme.PixelSize(frame) end

-- Turns off the engine's pixel snapping for a texture (thin lines at fractional scales); each call is guarded.
function Theme.Crisp(texture)
	if texture.SetSnapToPixelGrid then texture:SetSnapToPixelGrid(false) end
	if texture.SetTexelSnappingBias then texture:SetTexelSnappingBias(0) end
	return texture
end

-- --- fonts -------------------------------------------------------------------------------------------------------------

-- Font objects: id -> { key of Assets.fonts, size[, flags: "OUTLINE"] }. Names are AzerothThreatwardenFont<Id> (docs/specs/ui-style.md §1).
Theme.fontSpecs = {
	Display = { "display", 22 }, DisplaySmall = { "display", 12 },
	H1 = { "textSemiBold", 16 }, H2 = { "textSemiBold", 14 },
	Body = { "text", 13 }, BodyMedium = { "textMedium", 13 }, Small = { "text", 11 },
	Eyebrow = { "textMedium", 11 }, Th = { "textSemiBold", 10 }, Tab = { "textMedium", 14 }, Button = { "textMedium", 13 },
	Mono = { "mono", 13 }, MonoMedium = { "monoMedium", 13 }, MonoSmall = { "mono", 11 },
	-- the compact combat layout (ui-style 3.1): its tabs, rows, numbers and the word inside a state badge
	TabCompact = { "textMedium", 11 }, Row = { "textMedium", 11 }, RowMono = { "monoMedium", 11 },
	Badge = { "textSemiBold", 9 },
	-- the Reports window (M18.12), where nothing is under 12: cells, the words of its badges, its numbers
	Cell = { "text", 12 }, CellStrong = { "textSemiBold", 12 }, CellMono = { "mono", 12 },
	-- the Plateswarden plates (SPEC-10 §7.1): their contour is drawn by UI/PlateParts.lua in `bg`, not by a font flag
	-- (the game's outline is black, which would hide the dark ink of Aurora)
	PlateName = { "textMedium", 10 }, PlateLevel = { "text", 9 },
	-- the pool alert's window (SPEC-12 §2.4, ui-style §3.16): the word MOVE! in the largest of the three that fits, the
	-- calm word, the line under it
	PoolWord = { "textSemiBold", 34 }, PoolWord28 = { "textSemiBold", 28 }, PoolWord24 = { "textSemiBold", 24 },
	PoolCalm = { "textSemiBold", 22 }, PoolWhy = { "text", 16 },
	-- the group distance label over the power bar of the game's frame (SPEC-11 §12.4): the font's own black outline, the
	-- only font of the addon with a flag, so the white text reads on any bar
	SmallOutline = { "text", 11, "OUTLINE" },
}
Theme.fontStatus = {}   -- id -> "addon" | "game"
Theme.fontObjects = {}  -- id -> font object
Theme.fontPaths = {}    -- id -> the file the object uses (/atw debug and the tests)
Theme.nameFonts = {}    -- row of SCRIPT_FONTS -> font id -> { obj, role, size, path }: the objects for names (ADR 0035)

-- --- scripts: a font per script (SPEC-08 §11.2, LOC-05, LOC-06, ADR 0029) -----------------------------------------------

-- The script of each language; a language that is not here is `latin` (point 1 of ADR 0009 still holds for it: one file
-- and one TOC line). A language of another script adds one row here.
Theme.SCRIPT_OF = {
	roRO = "latin-ro", viVN = "vietnamese", elGR = "greek", ruRU = "cyrillic", ukUA = "cyrillic", jaJP = "japanese",
	zhCN = "hans", zhTW = "hant", koKR = "hangul",
}
-- The Latin languages whose letters Orbitron lacks: their titles (the display role) are drawn in Outfit SemiBold.
-- Decided by the offline check (tools/check_fonts.py, LOC-07), which fails while this list and Locales/ disagree.
-- M19.7: Polish, Czech, Hungarian and Turkish (Romanian is drawn with Noto Sans, latin-ro); M19.8: Danish and Norwegian
-- (Orbitron has no `ø`).
Theme.DISPLAY_FALLBACK = { csCZ = true, daDK = true, huHU = true, nbNO = true, plPL = true, trTR = true }
-- The roles of the font objects: the keys of Assets.fonts that Theme.fontSpecs uses.
Theme.FONT_ROLES = { "text", "textMedium", "textSemiBold", "display", "mono", "monoMedium" }
-- The alphabet of the game's fonts each script is drawn with when it uses the game's font (Compat.GameFontPath).
Theme.SCRIPT_ALPHABET = { latin = "roman", cyrillic = "russian", hans = "simplifiedchinese",
	hant = "traditionalchinese", hangul = "korean" }

-- For each script and role, the candidates in order: a key of Assets.fonts (a file of the addon) or "game" (the game's
-- font for the script's alphabet, Compat.GameFontPath). The first that loads (SetFont raises nothing) wins; when none
-- does, the game's own font for that role (as before M19).
local function roles(text, medium, semibold, display, mono, monoMedium)
	return { text = text, textMedium = medium, textSemiBold = semibold, display = display, mono = mono,
		monoMedium = monoMedium }
end
local NOTO = roles({ "noto" }, { "notoMedium" }, { "notoSemiBold" }, { "notoSemiBold" }, { "noto" }, { "notoMedium" })
local GAME = roles({ "game" }, { "game" }, { "game" }, { "game" }, { "game" }, { "game" })
-- Korean and simplified Chinese (ADR 0035): the game's own font first on a client of that alphabet, the bundled Noto Sans
-- KR / SC (one weight for every role) first on any other client, where the game's file may load and still draw boxes
local KOREAN = roles({ "game", "notoKR" }, { "game", "notoKR" }, { "game", "notoKR" }, { "game", "notoKR" },
	{ "game", "notoKR" }, { "game", "notoKR" })
local CHINESE = roles({ "game", "notoSC" }, { "game", "notoSC" }, { "game", "notoSC" }, { "game", "notoSC" },
	{ "game", "notoSC" }, { "game", "notoSC" })
Theme.SCRIPT_FONTS = {
	latin = roles({ "text" }, { "textMedium" }, { "textSemiBold" }, { "display" }, { "mono" }, { "monoMedium" }),
	["latin-ro"] = NOTO, vietnamese = NOTO, greek = NOTO,
	noto = NOTO,   -- the font of a name Outfit cannot draw (Core/TextScript.lua): no language has this script
	-- the game's Cyrillic font after the addon's: a Russian client has it, another one maybe [probe P18]
	cyrillic = roles({ "noto", "game" }, { "notoMedium", "game" }, { "notoSemiBold", "game" },
		{ "notoSemiBold", "game" }, { "noto", "game" }, { "notoMedium", "game" }),
	japanese = roles({ "notoJP" }, { "notoJP" }, { "notoJPSemiBold" }, { "notoJPSemiBold" }, { "notoJP" }, { "notoJP" }),
	-- the game's font for that alphabet on a client that has it, else the bundled Noto Sans SC / KR (ADR 0035, SPEC-09
	-- Q117); traditional Chinese keeps the game's font alone (the SC file has only the hanzi of GB 2312)
	hans = CHINESE, hant = GAME, hangul = KOREAN,
}
-- The scripts whose game fonts are trusted only on a client of their own alphabet: on any other the file may load and
-- still draw empty boxes (issue 605 of Azeroth Accord, ADR 0045 there), so the bundled font comes first.
local CLIENT_ONLY = { hangul = true, hans = true, hant = true }
local TITLES_IN_OUTFIT = { "textSemiBold" }   -- the display role of a DISPLAY_FALLBACK language

-- The script of a language code (a client's or the interface's).
function Theme.ScriptOf(code)
	return Theme.SCRIPT_OF[code or ""] or "latin"
end

-- The script the interface is drawn with: the language's, or the client's when the language is plain Latin, so that the
-- names the game gives in the client's script are not empty boxes (SPEC-09 Q119: "the union" of the two). Where both
-- need a font of their own (a Russian interface on a Korean client), the interface's wins.
function Theme.TextScript(language, client)
	local own = Theme.ScriptOf(language)
	if own ~= "latin" then return own end
	return Theme.ScriptOf(client)
end

-- The candidates of `role` for `language` in `script`, in order.
local function candidates(script, role, language)
	if script == "latin" and role == "display" and Theme.DISPLAY_FALLBACK[language or ""] then
		return TITLES_IN_OUTFIT
	end
	local list = Theme.SCRIPT_FONTS[script] or Theme.SCRIPT_FONTS.latin
	return list[role] or Theme.SCRIPT_FONTS.latin[role]
end

-- The path of a candidate, nil when it names nothing.
local function candidatePath(candidate, role, script)
	if candidate == "game" then
		return Compat.GameFontPath(Assets.fonts[role].fallback, Theme.SCRIPT_ALPHABET[script])
	end
	local asset = Assets.fonts[candidate]
	return asset and asset.path
end

-- Whether a font file loads. A file goes straight on a FONT OBJECT: its SetFont answers nothing, keeps a file of the
-- addon and raises for a file that is not there. The SetFont of a FontString answers `false` in this client for a file
-- of the addon that an object then draws, so nothing is asked of one: only an error refuses a file (issue 339,
-- azeroth-kit client-facts X1, X2, X10). Tried on a hidden object of its own, once per file until the next setup.
local fileLoads = {}
local function loads(path)
	local known = fileLoads[path]
	if known ~= nil then return known end
	local probe = Theme.fileProbe
	if not probe then
		probe = CreateFont(Theme.FontName("Probe"))
		Theme.fileProbe = probe
	end
	local ok = pcall(probe.SetFont, probe, path, 12, "")
	fileLoads[path] = ok
	return ok
end

-- Sets the font object `obj` to `path` when the file loads: true when it did.
local function setFont(obj, path, size, flags)
	if not loads(path) then return false end
	obj:SetFont(path, size, flags or "")
	return true
end

-- Sets `obj` to the first candidate that loads: the path and "addon" or "game"; on none, the game's font for the role.
-- `source` "game" puts the game's font of the script's alphabet first (the setting *Font: game*); a script the game
-- has no font for (Greek, Vietnamese, Romanian, Japanese) keeps the addon's.
local function setFirst(obj, role, size, language, scripts, source, flags)
	for _, script in ipairs(scripts) do
		-- the game's font of a CJK script is the first choice only on a client of that alphabet (ADR 0035)
		local foreign = CLIENT_ONLY[script] and Theme.SCRIPT_ALPHABET[script] ~= Compat.ClientAlphabet()
		if source == "game" and Theme.SCRIPT_ALPHABET[script] and not foreign then
			local path = candidatePath("game", role, script)
			if setFont(obj, path, size, flags) then return path, "game" end
		end
		local list = candidates(script, role, language)
		-- on a foreign client the addon's files come first (pass 1) and the game's after them (pass 2)
		for pass = 1, foreign and 2 or 1 do
			for _, candidate in ipairs(list) do
				if not foreign or (candidate == "game") == (pass == 2) then
					local path = candidatePath(candidate, role, script)
					if path and setFont(obj, path, size, flags) then
						return path, candidate == "game" and "game" or "addon"
					end
				end
			end
		end
	end
	local path = Compat.GameFontPath(Assets.fonts[role].fallback)
	obj:SetFont(path, size, flags or "")
	return path, "game"
end

-- The scripts to try for the interface: the text script (the union), then the language's own when it differs.
local function interfaceScripts(language, client)
	local text, own = Theme.TextScript(language, client), Theme.ScriptOf(language)
	if text == own then return { text } end
	return { text, own }
end

-- The language and client the fonts follow: the active language of Core/Locale.lua and the client's.
local function activeLanguage()
	local Locale = ns.Locale
	return Locale and Locale.Active() or "enUS", Locale and Locale.Client() or Compat.ClientLocale()
end

-- Builds or refreshes every font object. `source` is "addon" (the files of Media/Fonts, by script) or "game"; a file
-- that does not load falls back to the next candidate and at last to the game font for that object. Returns the number
-- of objects that use the game font.
function Theme.SetupFonts(source)
	source = source or (ns.Config and ns.Config.db and ns.Config:Get("account.settings.font")) or "addon"
	local language, client = activeLanguage()
	local scripts = interfaceScripts(language, client)
	Theme.fontScript = scripts[1]
	fileLoads = {}   -- a file may have come, or gone, since the last setup
	-- the Han characters of a name: the game's traditional font on a Traditional Chinese client, else Noto Sans SC
	Theme.nameHanRow = Theme.ScriptOf(client) == "hant" and "hant" or "hans"
	Theme.fontKey = table.concat(scripts, ",") .. (Theme.DISPLAY_FALLBACK[language] and "+titles" or "") .. source
	local fallbacks = 0
	for id, spec in pairs(Theme.fontSpecs) do
		local obj = Theme.fontObjects[id]
		if not obj then
			obj = CreateFont(Theme.FontName(id))
			Theme.fontObjects[id] = obj
		end
		local path, status = setFirst(obj, spec[1], spec[2], language, scripts, source, spec[3])
		Theme.fontPaths[id], Theme.fontStatus[id] = path, status
		if status == "game" then fallbacks = fallbacks + 1 end
	end
	-- the font objects of the names already built follow the setting and the client too (in place: a FontString that
	-- uses one needs no call)
	for row, byId in pairs(Theme.nameFonts) do
		for _, entry in pairs(byId) do
			entry.path = setFirst(entry.obj, entry.role, entry.size, nil, { row }, source, entry.flags)
		end
	end
	return fallbacks
end

-- Whether a language can be drawn on this client (Core/Locale.lua asks, SPEC-09 Q117): every role of its own script
-- has a candidate that loads. A Latin language always can (its game font is the fallback of today). Returns ok and,
-- when not, the locale key of the reason. Tried on one hidden font object; the answers are kept per script.
local usableScripts = {}
function Theme.ScriptUsable(script)
	if script == "latin" then return true end
	local known = usableScripts[script]
	if known ~= nil then return known end
	local ok = true
	for _, role in ipairs(Theme.FONT_ROLES) do
		local found = false
		for _, candidate in ipairs(candidates(script, role)) do
			local path = candidatePath(candidate, role, script)
			if path and loads(path) then found = true; break end
		end
		if not found then ok = false; break end
	end
	usableScripts[script] = ok
	return ok
end
function Theme.LanguageUsable(code)
	if Theme.ScriptUsable(Theme.ScriptOf(code)) then return true end
	return false, "LANGUAGE_NO_FONT"
end
-- Forgets what ScriptUsable found (a test that changes which files load).
function Theme.ForgetScripts()
	usableScripts = {}
	fileLoads = {}
end
if ns.Locale and ns.Locale.SetUsable then ns.Locale.SetUsable(Theme.LanguageUsable) end

-- A font object `id` for writing in `language`'s own script (the Language card writes each language's name in its own
-- font): the font object of the interface when the scripts are the same, else one of its own, built once per script.
Theme.languageFonts = {}   -- [script .. id] = font object
function Theme.LanguageFont(language, id)
	local script = Theme.ScriptOf(language)
	local active = Theme.fontScript or interfaceScripts(activeLanguage())[1]
	local spec = Theme.fontSpecs[id] or Theme.fontSpecs.Body
	local titles = spec[1] == "display" and Theme.DISPLAY_FALLBACK[language]
	if script == active and not titles then return Theme.Font(id) end
	local key = script:gsub("%W", "") .. (titles and "titles" or "") .. id
	local obj = Theme.languageFonts[key]
	if not obj then
		obj = CreateFont(Theme.FontName(id .. "_" .. script:gsub("%W", "")))
		Theme.languageFonts[key] = obj
		setFirst(obj, spec[1], spec[2], language, { script }, "addon", spec[3])
	end
	return obj
end

-- --- names: the font follows the text (ADR 0035) -----------------------------------------------------------------------

-- The row of SCRIPT_FONTS that draws a text of the script Core/TextScript.lua found: the Han characters go to Noto Sans SC
-- (to the game's traditional font on a Traditional Chinese client), kana with Han to Noto Sans JP when the interface is
-- Japanese (its cut has the characters of the translation) and to Noto Sans SC otherwise.
local NAME_ROWS = { latin = "latin", noto = "noto", kana = "japanese", hangul = "hangul" }
local function nameRow(script)
	if script == "kanahan" then
		script = Theme.fontScript == "japanese" and "kana" or "han"
	end
	if script == "han" then return Theme.nameHanRow or "hans" end
	return NAME_ROWS[script] or "latin"
end
Theme.NameRow = nameRow

local function currentSource()
	return (ns.Config and ns.Config.db and ns.Config:Get("account.settings.font")) or "addon"
end

-- The font object that draws a text of `script` at the role and size of the font object `id`: built the first time it
-- is asked for, then kept (SetupFonts refreshes it in place). In an interface of another script (Korean, Russian...)
-- Latin letters that Outfit has and that font lacks (`ł`) get their own Outfit object. Names are never drawn in the display face: Orbitron has
-- no letters outside ASCII, so the role of a title is SemiBold in the script's font.
function Theme.NameFont(id, script)
	if not Theme.fontSpecs[id] then id = "Body" end   -- an id that is not a font object: the body's
	-- the Latin Outfit draws, in an interface that is drawn with Outfit: the interface's own object (not a title: its
	-- face, Orbitron, has no letter outside ASCII)
	if script == "latin" and Theme.fontScript == "latin" and Theme.fontSpecs[id][1] ~= "display" then
		return Theme.Font(id)
	end
	local row = nameRow(script)
	local byId = Theme.nameFonts[row]
	if not byId then
		byId = {}
		Theme.nameFonts[row] = byId
	end
	local entry = byId[id]
	if not entry then
		local spec = Theme.fontSpecs[id]
		local role = spec[1] == "display" and "textSemiBold" or spec[1]
		local obj = CreateFont(Theme.FontName(id .. "_Name" .. row))
		entry = { obj = obj, role = role, size = spec[2], flags = spec[3] }
		byId[id] = entry
		entry.path = setFirst(obj, role, spec[2], nil, { row }, currentSource(), spec[3])
	end
	return entry.obj
end

-- The font object for writing `text` in the role of font `id`: the interface's own (Theme.Font) for a plain ASCII text,
-- the one of the text's script otherwise. A secret value gets nil: it is never inspected (ARC-11).
function Theme.TextFont(id, text, limit)
	if type(text) ~= "string" or Compat.IsSecret(text) then return nil end
	if not find(text, "[\128-\255]") then return Theme.fontObjects[id] or Theme.Font(id) end
	return Theme.NameFont(id, TextScript.OfReadable(text, limit))
end

-- Writes `text` into `fs` and gives it the font of the script of the text, at the role and size of its own font `id`
-- (default: the one Theme.NewText gave it). A FontString that held a Cyrillic name and now holds an ASCII one goes
-- back to the interface's font. A secret value is written as it is and the present font stays. Allocates nothing once
-- the fonts and the text are known.
function Theme.SetNameText(fs, text, id, limit)
	-- the same as Theme.TextFont, written out: this runs for every text of the reports and the tooltips
	if type(text) == "string" and not Compat.IsSecret(text) then
		id = id or fs.fontId or "Body"
		local obj
		if find(text, "[\128-\255]") then
			obj = Theme.NameFont(id, TextScript.OfReadable(text, limit))
		else
			obj = Theme.fontObjects[id] or Theme.Font(id)
		end
		if fs.nameFont ~= obj then
			fs.nameFont = obj
			fs:SetFontObject(obj)
		end
	end
	fs:SetText(text)
end

function Theme.FontName(id) return "AzerothThreatwardenFont" .. id end
-- The font object `id`; the objects are built at the first request when the saved data has not been loaded yet (a
-- FontString without a font cannot show text).
function Theme.Font(id)
	if not Theme.fontObjects.Body then Theme.SetupFonts() end
	return Theme.fontObjects[id] or Theme.fontObjects.Body
end

-- A FontString of `parent` in font `id` and colour `token` (registered).
function Theme.NewText(parent, id, token, layer)
	local fs = parent:CreateFontString(nil, layer or "OVERLAY")
	fs:SetFontObject(Theme.Font(id))
	fs.fontId, fs.nameFont = id, nil   -- Theme.SetNameText gives it the font of the text it writes
	Theme.Text(fs, token or "text-1")
	return fs
end

-- --- shapes: 9-slice fills, rings, shadows and glows --------------------------------------------------------------------

-- A 9-slice texture of the Media sheet `key` on `parent`: white, tinted with `token`.
function Theme.Slice(parent, key, token, layer, alpha)
	local a = Assets.textures[key]
	local tex = parent:CreateTexture(nil, layer or "BACKGROUND")
	tex:SetTexture(a.path)
	if a.slice and tex.SetTextureSliceMargins then
		tex:SetTextureSliceMargins(a.slice, a.slice, a.slice, a.slice)
		if tex.SetTextureSliceMode then tex:SetTextureSliceMode(Compat.SliceModeStretched()) end
	end
	Theme.Crisp(tex)
	tex._asset = key
	if token then Theme.Tint(tex, token, alpha) end
	return tex
end

local RADII = { [4] = true, [8] = true, [12] = true, [18] = true }

-- Fill + 1 px ring (+ optional shadow) behind `frame`: returns the table of the regions. opts: radius (4|8|12|18),
-- fill token, border token, shadow (bool), shadowAlpha.
function Theme.Panel(frame, opts)
	opts = opts or {}
	local r = RADII[opts.radius] and opts.radius or 12
	local p = {}
	if opts.shadow then
		p.shadow = Theme.Slice(frame, "shadow", "scrim", "BACKGROUND", opts.shadowAlpha or 0.6)
		p.shadow:SetPoint("TOPLEFT", frame, "TOPLEFT", -24, 16)
		p.shadow:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 24, -32)
		Theme.Call(p.shadow, function(region) region:SetShown(Theme.EffectsOn()) end)   -- "Neon effects: off" is flat
	end
	if opts.fill ~= false then
		p.fill = Theme.Slice(frame, "rr_fill_" .. r, opts.fill or "surface-1", "BACKGROUND")
		p.fill:SetAllPoints(frame)
	end
	if opts.border ~= false then
		p.ring = Theme.Slice(frame, "rr_ring_" .. r, opts.border or "border", "BORDER")
		p.ring:SetAllPoints(frame)
	end
	if opts.highlight then
		-- "on the dark the depth comes from the light": a 1 px line of `highlight` along the top edge, inside the corners
		p.highlight = frame:CreateTexture(nil, "BORDER", nil, 1)
		Theme.Fill(p.highlight, "highlight")
		Theme.Crisp(p.highlight)
		p.highlight:SetPoint("TOPLEFT", frame, "TOPLEFT", r, -1)
		p.highlight:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -r, -1)
		p.highlight:SetHeight(Theme.Px(1, frame))
	end
	return p
end

-- What the saved data decides is read when it is loaded (login, /reload) and again when a value changes: the theme at
-- once, the effects (glows, shadows, text glow) at once, the fonts (a new font file is only read when the client starts).
if ns.Bus then
	ns.Bus.On("CONFIG_LOADED", function()
		readChoices()
		Theme.Load()
		Theme.SetupFonts()
	end)
	-- Core/Init.lua applies the saved language after CONFIG_LOADED: the fonts follow it when its script differs.
	ns.Bus.On("ADDON_READY", function()
		local language, client = activeLanguage()
		local key = table.concat(interfaceScripts(language, client), ",")
			.. (Theme.DISPLAY_FALLBACK[language] and "+titles" or "")
			.. ((ns.Config and ns.Config.db and ns.Config:Get("account.settings.font")) or "addon")
		if key ~= Theme.fontKey then Theme.SetupFonts() end
	end)
	-- A repaint goes through every region: after a batch of changes (Reset settings) it is made once, at the last one.
	local repaint = false
	ns.Bus.On("CONFIG_CHANGED", function(path)
		if path == "account.settings.theme" or path == "account.settings.effects"
			or path == "account.settings.palette" or path == "account.settings.marks"
				or path == "account.settings.activeColour" then
			repaint = true
		elseif path == "account.settings.font" then
			Theme.SetupFonts()
		end
		if repaint and not (ns.Config and ns.Config.more) then
			repaint = false
			readChoices()
			Theme.Load()
		end
	end)
end

-- The probes of /atw debug (ui-style section 7): what the client answered. Nothing here is a verdict: the owner reads
-- the lines in game.
function Theme.Probes()
	local res = {}
	local probe = Theme.probeFrame
	if not probe then
		probe = CreateFrame("Frame")
		Theme.probeFrame = probe
		probe:Hide()
		probe.texture = probe:CreateTexture(nil, "BACKGROUND")
	end
	local tex = probe.texture
	res.slicing = tex.SetTextureSliceMargins ~= nil
	res.addBlend = tex.SetBlendMode ~= nil
	res.lines = probe.CreateLine ~= nil   -- the Line regions of the timeline (SPEC-05 §4.8)
	res.pixel = Theme.PixelSize()
	local parent = Compat.UIParent()
	res.scale = parent and parent:GetEffectiveScale() or 1
	local refused = 0
	for _, path in ipairs(Assets.TexturePaths()) do
		if tex:SetTexture(path) == false then refused = refused + 1 end
	end
	res.texturesRefused = refused
	return res
end

-- The section "Look" of /atw debug (English, numbers and fixed words only).
local function yesNo(v) return v and "yes" or "no" end

-- What the client draws, which no answer of SetFont says: the file the body's object holds, and the width of a sample in
-- it beside that in the game's font. Equal widths with the addon's font chosen mean its file is not drawn.
local SAMPLE = "Threatwarden 0123456789"
local function drawnLine()
	local fs = Theme.sample
	if not fs then
		fs = Compat.UIParent():CreateFontString(nil, "OVERLAY")
		fs:Hide()
		Theme.sample = fs
	end
	local body = Theme.Font("Body")
	local file = tostring(body:GetFont()):match("[^\\/]*$")
	fs:SetFontObject(body)
	fs:SetText(SAMPLE)
	local own = fs:GetStringWidth()
	local game = Theme.gameSample or CreateFont(Theme.FontName("Sample"))
	Theme.gameSample = game
	game:SetFont(Compat.GameFontPath(Assets.fonts.text.fallback), Theme.fontSpecs.Body[2], "")
	fs:SetFontObject(game)
	return ("drawn: %s, a sample %.1f wide (%.1f in the game's font)"):format(file, own, fs:GetStringWidth())
end
function Theme.DebugLines()
	local fallbacks, total = 0, 0
	for _, status in pairs(Theme.fontStatus) do
		total = total + 1
		if status == "game" then fallbacks = fallbacks + 1 end
	end
	local p = Theme.Probes()
	-- the fonts of the names (ADR 0035): the rows built, how many use the game's font, the texts the script cache holds
	local rows, built, ours = {}, 0, 0
	for row, byId in pairs(Theme.nameFonts) do
		local n = 0
		for _, entry in pairs(byId) do
			n = n + 1
			if entry.path and not entry.path:find("Media", 1, true) then ours = ours + 1 end
		end
		built = built + n
		rows[#rows + 1] = row .. " " .. n
	end
	table.sort(rows)
	return {
		("theme %s, effects %s, animations %s, font source %s"):format(current, Theme.EffectsOn() and "on" or "off",
			Theme.AnimationsOn() and "on" or "off",
			(ns.Config and ns.Config.db and ns.Config:Get("account.settings.font")) or "addon"),
		("font objects: %d, using the game's font: %d; script %s"):format(total, fallbacks, Theme.fontScript or "latin"),
		drawnLine(),
		("name fonts: %d built (%s), %d using the game's font; script cache %d texts"):format(built,
			#rows > 0 and table.concat(rows, ", ") or "none", ours, TextScript.Cached()),
		("registered regions: %d, repaint failures: %d%s"):format(Theme.Count(), Theme.applyFailures or 0,
			Theme.lastFailure and (" (last: " .. Theme.lastFailure .. ")") or ""),
		("client: 9-slice %s, blend modes %s, line regions %s; one pixel is %.4f UI units at scale %.2f"):format(
			yesNo(p.slicing), yesNo(p.addBlend), yesNo(p.lines), p.pixel, p.scale),
		("textures the client refused: %d"):format(p.texturesRefused),
	}
end

if ns.addon and ns.addon.AddDebugSection then
	ns.addon:AddDebugSection("Look", function() return Theme.DebugLines() end)
end
