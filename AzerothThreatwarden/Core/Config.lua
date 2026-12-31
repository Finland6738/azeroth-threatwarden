-- Config: the two SavedVariables, their schemas (account 9, character 3), typed rules, defaults, migrations, read-only on a newer schema and damaged
-- tables set aside under `corrupt` (SPEC-02 §3, ADR 0005). Lua 5.1, no game API but Compat.ServerTime.
-- Adapted from Azeroth Accord (Core/Config.lua), same owner, GPL-3.0 (ADR 0012). Kept from there: the copy, the rules
-- by path checked parents first, the merge of the defaults, the migrations on a copy, read-only on a newer schema, Get
-- and Set by path, the size estimate. Changed: the version key is `schema`; a damaged table is set aside in
-- `account.corrupt` before it goes back to its default; a missing migration step fails like a step that raises; the
-- window size is brought within its limits and the scale rounded instead of reset; Set refuses a whole container and
-- emits only when the value changes; the token, the guild maps and the Base64 helpers of Accord are not needed here.
--
--   AzerothThreatwardenDB      (account)   = { schema, settings = { language, theme, effects, animations, font,
--                                               minimap = { hide, minimapPos }, monitor = { warning, danger, rate,
--                                               maxUnits, show, hideDelay, sort, pinSelf, followTargetOfTarget },
--                                               alerts = { enabled, window, visual, sound, cooldown, others, pet,
--                                               onlyTarget }, coach = { enabled },
--                                               mobs = { enabled, max, nameplates },
--                                               recording = { enabled, when, rate, maxSessions, maxKB, notice },
--                                               heatmap = { rows, raidFrames }, palette, marks, activeColour,
--                                               view = { minimal, focus, strip },
--                                               signals = { otherMob, spread, drop },
--                                               advice = { enabled, drop, lower, taunt, protect },
--                                               vigil = { enabled, explain, cursor, flash, proximity, rest, click, direction, group, pool },
--                                               announce = { enabled, channel },
--                                               features = { monitor, signals, coachPet, coachFlee, timeToPull,
--                                               reports, aggroLost, timeline, replay, analytics, export, plateThreat } },
--                                               profiles = { tank, healer, damager },
--                                               sessions = { ... }, corrupt = { ... } }
--   AzerothThreatwardenCharDB  (character) = { schema, ui = { shown, locked, scale, pos, size, autoHeight, maxRows,
--                                               lastTab, lastPage, replay = { pos, size, speed },
--                                               mobs = { window, shown, autoHeight, pos, size },
--                                               settings = { pos, size } },
--                                               profile = { active, auto, role } }
--
-- Load() runs at ADDON_LOADED (Core/Init.lua, before Locale.Apply): the defaults are added without overwriting, old data
-- is migrated step by step, wrong values go back to their defaults and are listed in Config.issues (paths, never
-- names). Data of a NEWER schema is never rewritten: the addon works on a copy and Set refuses (Config:IsReadOnly).
-- Unknown keys stay as they are. Nothing here holds a player, guild or realm name (SPEC-02 §3.3).
--
-- Every module reads its settings with Config:Get(path) and writes them with Config:Set(path, value); the language
-- the interface uses is the one place `account.settings.language` (SPEC-09 Q5), applied by Core/Locale.lua at load.
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local Config = {}
ns.Config, ns.modules.Config = Config, Config

local type, pairs, ipairs, pcall, tostring, next, select = type, pairs, ipairs, pcall, tostring, next, select
local floor, huge, abs = math.floor, math.huge, math.abs
local concat, sort = table.concat, table.sort

-- The schema of each variable that this version of the addon knows (SPEC-02 §3.2, §3.3, §3.5-§3.13).
Config.SCHEMAS = { account = 9, char = 3 }

-- Development build. A checkout of the repository is one; the BigWigs packager comments out the block between the
-- debug markers below in every packaged build, so a release has DEV = false (tools/check_package.py checks it).
Config.DEV = false
--@debug@
Config.DEV = true
--@end-debug@
Config.VARIABLES = { account = "AzerothThreatwardenDB", char = "AzerothThreatwardenCharDB" }
Config.SCOPES = { "account", "char" }

-- The enumerations of SPEC-02 §3.2 and §3.3. LANGUAGES is the list of the languages a player can choose, "auto" and
-- every table the files of Locales/ registered (they load before this file; SPEC-08 LOC-01).
Config.LANGUAGES = ns.Locale.Choices()
Config.THEMES = { "nebula", "aurora", "warden" }
Config.FONT_SOURCES = { "addon", "game" }
-- "settings" was a tab until M11.1c and "reports" until M18.11: a saved one stays valid and is not read, the Monitor
-- window has one page and each of them has a window of its own.
Config.TABS = { "monitor", "settings", "reports" }
Config.PAGES = { "settings", "features", "legend", "about" }
-- The monitor (schema 2, SPEC-02 §3.5): when the window shows itself (SPEC-03 §5.1) and the list orders (§3).
-- "combat" (*In combat only*, schema 9, SPEC-03 §7.2) is used only with the `zeroclutter` switch on; off, it counts as
-- "auto" (ZC-07) and the Monitor card does not offer it.
Config.SHOW_MODES = { "auto", "always", "manual", "combat" }
Config.SORTS = { "relative", "absolute", "risk", "change" }

-- The ranges of the monitor's settings. `gap`: danger is at least that many points above warning (more than the
-- hysteresis of Data/ThreatState.lua); a pair that breaks it goes back to both defaults.
Config.MONITOR = {
	warning = { min = 50, max = 99 },
	danger = { min = 60, max = 100 },
	rate = { min = 2, max = 10 },
	maxUnits = { min = 5, max = 40 },
	hideDelay = { min = 0, max = 60 },        -- seconds after a fight before the window closes itself (schema 9)
	gap = 5,
}
-- The one place of the monitor's defaults (SPEC-09): the thresholds (Q7, decided by the owner on 2026-11-26: from 82 %
-- ease off, from 91 % stop for a moment), when the window shows itself (Q13), the sampling rate and the units read per
-- scan (Q14, provisional until the probe P10 measures them in the game; their offline cost is in SPEC-01 §5.1), and the
-- wait before the window closes itself after a fight (schema 9, SPEC-03 §7.2, Q43: the 10 s of Window.AUTO_CLOSE).
Config.MONITOR_DEFAULTS = {
	warning = 82, danger = 91,
	rate = 5, maxUnits = 40,
	show = "auto", hideDelay = 10,
	sort = "relative", pinSelf = false,
	followTargetOfTarget = true,
}
-- The alerts (schema 3, SPEC-04 §4.1): who may be alerted about besides the player and the pet, the range of the
-- cooldown (seconds) and the one place of their defaults, the proposed answers of Q12 (SPEC-09). `onlyTarget` (schema 6,
-- SPEC-07 §2.5, Q26): alerts only about the monitored mob; it counts as on while the `multitarget` switch is off.
Config.ALERT_OTHERS = { "tank", "always", "never" }
Config.ALERTS = { cooldown = { min = 3, max = 30 } }
Config.ALERTS_DEFAULTS = {
	enabled = true,
	window = true, visual = true, sound = false,
	cooldown = 8,
	others = "tank", pet = true,
	onlyTarget = true,
}
-- The other mobs (schema 6, SPEC-02 §3.10, SPEC-07 §1.9): the range of the mobs followed (the monitored mob included,
-- MT-02) and the one place of the defaults, the proposed answers of Q26 (SPEC-09).
Config.MOBS = { max = { min = 2, max = 12 } }
Config.MOBS_DEFAULTS = {
	enabled = true,
	max = 8,
	nameplates = true,
	preAggro = false,   -- the line before a pull (SPEC-07 §9.6, M13.4, Q57): a hypothesis, off until the player asks
}
-- The Threat Coach (schema 3, SPEC-04 §4.1): the one place of its defaults.
Config.COACH_DEFAULTS = {
	enabled = true,
}
-- The recording (schema 4, SPEC-02 §3.7, SPEC-05 §1.1): when a fight is recorded, the ranges and the one place of the
-- defaults, the proposed answers of Q8 (how many sessions and how much), Q16 (when, how often) and Q32 (the end-of-fight
-- notice, on since schema 8, M8.4b).
Config.RECORD_WHEN = { "group", "instance", "always" }
Config.RECORDING = {
	rate = { min = 1, max = 5 },              -- Hz of the recording tick
	maxSessions = { min = 5, max = 100 },
	maxKB = { min = 512, max = 8192 },        -- estimated KB of all the sessions
}
Config.RECORDING_DEFAULTS = {
	enabled = true,
	when = "group",
	rate = 2,
	maxSessions = 25,
	maxKB = 2048,
	notice = true,
}
-- The heatmap (schema 7, SPEC-07 §3.4, Q29): the one place of its defaults; the raid frames are off for their risk.
Config.HEATMAP_DEFAULTS = {
	rows = true,
	raidFrames = false,
}
-- The state palettes and the secondary marks (schema 7, SPEC-07 §5.2-§5.4, Q30): per account, not in the profiles.
Config.PALETTES = { "standard", "redgreen", "blueyellow" }
Config.MARKS = { "both", "text", "icons" }
-- The colour of what is on in the interface (the owner 2026-12-14, ADR 0032): the theme's, or a teal. Per account, not
-- in the profiles, like the theme.
Config.ACTIVE_COLOURS = { "theme", "teal" }
-- Zero-clutter (schema 9, SPEC-03 §7.3-§7.6, SPEC-02 §3.13): the minimal combat view and the two parts that follow the
-- role and the group, `auto` (*Smart*: Data/Clutter.lua's rules) or `always` (as before M9). The one place of the
-- defaults, the proposed answer of Q43; `focus` and `strip` are in the profiles, `minimal` is not.
Config.VIEW_PARTS = { "auto", "always" }
Config.VIEW_DEFAULTS = {
	minimal = true,
	focus = "auto",
	strip = "auto",
}
-- The role signals (M12.2, SPEC-04 §8.8, SPEC-02 §3.16, SPEC-09 Q54): which signals of the Coach may show, T8 (another
-- mob the player holds may change hands), D6 (a healer high on several mobs), D7 and T9 (threat drops). The one place of
-- the defaults; written with the `rolesignals` switch off too, with no new schema (the account stays at 9: only new
-- keys, no new enumeration value); in the profiles, on in all three presets (the Coach's role picks what shows).
Config.SIGNALS_DEFAULTS = {
	otherMob = true,
	spread = true,
	drop = true,
}

-- Class-aware advice (M16.5, SPEC-04 §9.7, SPEC-02 §3.19): the tools in the Coach and one key per kind of tool. The one
-- place of the defaults; written with the `classadvice` switch off too, with no new schema; in the profiles, on in all
-- three presets (the Coach's role picks the kinds a player sees).
Config.ADVICE_DEFAULTS = {
	enabled = true,
	drop = true,
	lower = true,
	taunt = true,
	protect = true,
}

-- Tactical advice (M17.5, SPEC-04 §10.7, SPEC-02 §3.20): the tactical rules in the Coach and one key per rule. The one
-- place of the defaults; written with the `tactics` switch off too, with no new schema; in the profiles, on in all
-- three presets (the Coach's role picks the rules a player sees).
Config.TACTICS_DEFAULTS = {
	enabled = true,
	interrupt = true,
	control = true,
	weaken = true,
	strip = true,
	toTank = true,
}

-- The player's switches of the functions that had no key of their own (M23.2, SPEC-03 §8.2, §8.3, SPEC-02 §3.26, ADR 0034):
-- every other function keeps the key it had, and Data/FeatureToggles.lua lists them all. The one place of the defaults, on
-- as these functions were before; written with the `featuretoggles` switch off too, when they do not count, and with no new
-- schema (the account stays at 9: only new keys). Four are in the profiles, where the other settings of the Coach and of
-- the other mobs are, on in all three presets; the others are the same for every role (SPEC-09 Q159).
Config.FEATURE_DEFAULTS = {
	monitor = true,        -- the Monitor window, not the reading of the threat
	signals = true,        -- in the profiles
	coachPet = true,       -- in the profiles
	coachFlee = true,      -- in the profiles
	timeToPull = true,     -- in the profiles
	reports = true,
	aggroLost = true,
	timeline = true,
	replay = true,
	analytics = true,
	export = true,
	plateThreat = true,
	news = true,           -- the popup after an update (M25.3, SPEC-13 §4.3); its row comes with its card, M25.6
}

-- The role profiles (schema 7 of the account, 3 of the character; SPEC-07 §4, SPEC-02 §3.11, ADR 0020, Q28). Three
-- profiles named after the game's roles; a profile holds a value for each key of PROFILE_KEYS (paths below
-- `account.settings.`, in the same shape as the settings). PRESETS is the one place of what each holds when new: the
-- defaults of today, the owner's thresholds for all (D12), *pin me on top* for healers and damage dealers, alerts about
-- other mobs for tanks (`onlyTarget` off, the alternative of Q26); the two parts of zero-clutter on *Smart* for all
-- (schema 9, SPEC-03 §7.6: the role differences are in the rules of Data/Clutter.lua, not in the presets); the three
-- role signals on for all (M12.2, SPEC-04 §8.8, Q54: the Coach's role decides which of them a player sees).
Config.PROFILE_IDS = { "tank", "healer", "damager" }
Config.ROLES = { "TANK", "HEALER", "DAMAGER" }
Config.ROLE_PROFILE = { TANK = "tank", HEALER = "healer", DAMAGER = "damager" }
Config.PROFILE_KEYS = {
	"monitor.warning", "monitor.danger", "monitor.sort", "monitor.pinSelf",
	"alerts.enabled", "alerts.window", "alerts.visual", "alerts.sound", "alerts.cooldown", "alerts.others", "alerts.pet",
	"alerts.onlyTarget",
	"coach.enabled",
	"mobs.enabled", "mobs.preAggro",
	"heatmap.rows", "heatmap.raidFrames",
	"view.focus", "view.strip",
	"signals.otherMob", "signals.spread", "signals.drop",
	"advice.enabled", "advice.drop", "advice.lower", "advice.taunt", "advice.protect",
	"tactics.enabled", "tactics.interrupt", "tactics.control", "tactics.weaken", "tactics.strip", "tactics.toTank",
	"features.signals", "features.coachPet", "features.coachFlee", "features.timeToPull",
}
Config.PROFILE_GROUPS = { "monitor", "alerts", "coach", "mobs", "heatmap", "view", "signals", "advice", "tactics",   -- the tables of a profile
	"features" }
-- "monitor.warning" -> { "monitor", "warning" }, split once (the keys are a fixed list).
Config.PROFILE_KEY_PARTS = {}
for _, key in ipairs(Config.PROFILE_KEYS) do
	Config.PROFILE_KEY_PARTS[key] = { key:match("^([^.]+)%.(.+)$") }
end
-- "account.settings.monitor.warning" -> "monitor.warning": the live settings a profile holds.
Config.PROFILE_PATHS = {}
for _, key in ipairs(Config.PROFILE_KEYS) do Config.PROFILE_PATHS["account.settings." .. key] = key end

local function preset(pinSelf, onlyTarget)
	local m, a, f = Config.MONITOR_DEFAULTS, Config.ALERTS_DEFAULTS, Config.FEATURE_DEFAULTS
	return {
		monitor = { warning = m.warning, danger = m.danger, sort = m.sort, pinSelf = pinSelf },
		alerts = { enabled = a.enabled, window = a.window, visual = a.visual, sound = a.sound, cooldown = a.cooldown,
			others = a.others, pet = a.pet, onlyTarget = onlyTarget },
		coach = { enabled = Config.COACH_DEFAULTS.enabled },
		mobs = { enabled = Config.MOBS_DEFAULTS.enabled, preAggro = Config.MOBS_DEFAULTS.preAggro },
		heatmap = { rows = Config.HEATMAP_DEFAULTS.rows, raidFrames = Config.HEATMAP_DEFAULTS.raidFrames },
		view = { focus = Config.VIEW_DEFAULTS.focus, strip = Config.VIEW_DEFAULTS.strip },
		signals = { otherMob = Config.SIGNALS_DEFAULTS.otherMob, spread = Config.SIGNALS_DEFAULTS.spread,
			drop = Config.SIGNALS_DEFAULTS.drop },
		advice = { enabled = Config.ADVICE_DEFAULTS.enabled, drop = Config.ADVICE_DEFAULTS.drop,
			lower = Config.ADVICE_DEFAULTS.lower, taunt = Config.ADVICE_DEFAULTS.taunt,
			protect = Config.ADVICE_DEFAULTS.protect },
		tactics = { enabled = Config.TACTICS_DEFAULTS.enabled, interrupt = Config.TACTICS_DEFAULTS.interrupt,
			control = Config.TACTICS_DEFAULTS.control, weaken = Config.TACTICS_DEFAULTS.weaken,
			strip = Config.TACTICS_DEFAULTS.strip, toTank = Config.TACTICS_DEFAULTS.toTank },
		features = { signals = f.signals, coachPet = f.coachPet, coachFlee = f.coachFlee, timeToPull = f.timeToPull },
	}
end
Config.PRESETS = {
	tank = preset(false, false),
	healer = preset(true, true),
	damager = preset(true, true),
}

-- The value of `key` (of PROFILE_KEYS) in a table shaped like the settings, nil when absent or a parent is no table.
function Config.ProfileValue(tbl, key)
	local parts = Config.PROFILE_KEY_PARTS[key]
	if type(tbl) ~= "table" or not parts then return nil end
	local group = tbl[parts[1]]
	if type(group) ~= "table" then return nil end
	return group[parts[2]]
end

-- The Monitor window's *Auto height* (M8.4b, SPEC-03 §4.7): the range of the rows the list may take, the smallest also
-- the fewest rows the window ever makes room for, and the one place of the defaults (SPEC-09 Q33). Per character, as
-- the size of the window is.
Config.ROWS = { min = 3, max = 25 }
Config.WINDOW_DEFAULTS = { autoHeight = true, maxRows = 10 }
-- Plateswarden (M14.7, SPEC-10 §10, SPEC-09 Q71): on or off, the cast bar, the scale of the plate, the level; and of
-- the threat on the plates (M15.4, SPEC-10 §15.5, §15.6) the health coloured by risk and the compact badge, and the
-- Coach's advice above the name (M15.5, §15.7); the call icons on the plates and in the Dungeon Focus (M18.6, §16.10),
-- written with the `callicons` switch off too. A preference of view like the theme: not in the role profiles (a tank
-- and a damage dealer must see the same icons), and no new schema (only new keys with defaults). The scale is a number like
-- the window's (Config.SCALE: 50-200 % in steps of 5 %, rounded); until v0.23 it was one of three words, `size` (small,
-- medium, large), which Config.OLD_PLATE_SIZES turns into 0.8, 1 and 1.25 at the load and which no longer exists.
Config.OLD_PLATE_SIZES = { small = 0.8, medium = 1, large = 1.25 }
Config.PLATES_DEFAULTS = { enabled = true, cast = true, scale = 1, level = true,
	riskColour = false, compact = false, advice = true, callIcons = true, callIconsWindow = true, vigilMark = false }
-- Vigilwarden (M20.3, SPEC-11 §3.3, SPEC-02 §3.21): the module on or off and one table per part, the reasons of the disabled
-- settings (M20.4), the threat near the cursor (M20.5), the flash of the game's icon (M20.6), and of M21 (SPEC-02 §3.22, SPEC-09
-- Q147) the proximity to the aggro radius with its correction in yards, the rest guard and the click on a row, and of M22
-- (SPEC-02 §3.23) the hint behind the camera with its height on the screen and the distance band of group members, all
-- written with their switches off too. Preferences of view, per account and not in the role profiles, with no new schema (only new keys). The first
-- settings with a table inside a table: the defaults are copied in depth, never handed out (Config.Copy).
Config.VIGIL = { x = { min = -100, max = 100 }, y = { min = -100, max = 100 }, size = { min = 8, max = 24 },
	opacity = { min = 30, max = 100 }, offset = { min = -10, max = 10 }, height = { min = -320, max = -80 } }
-- The pool alert (M24.5, SPEC-12 §2.6, SPEC-02 §3.25): on or off and the size of its window (M24.6); its place is per
-- character (char.ui.vigil.pool.pos). Written with the `poolalert` switch off too.
-- Where the group distance labels go (M22.4, SPEC-11 §12.4): over the power bar of the game's frame (the default), below the
-- frame, or in its top right corner. Per account, with `group.enabled` and `group.dps`; no new schema (only a new key).
Config.GROUP_PLACES = { "bar", "below", "corner" }
Config.POOL_SIZES = { "small", "medium", "large" }
Config.VIGIL_DEFAULTS = { enabled = true, explain = { enabled = true },
	cursor = { enabled = false, x = 16, y = -16, size = 12, opacity = 90 }, flash = { enabled = false },
	proximity = { enabled = false, solo = false, offset = 0, sound = false, ghost = true },
	rest = { enabled = true, inns = false }, click = { enabled = true },
	direction = { enabled = false, y = -180 }, group = { enabled = false, dps = false, place = "bar" },
	pool = { enabled = false, size = "medium" } }
-- The crowd control announcement (M24.3, SPEC-12 §1.8, SPEC-02 §3.25; ADR 0033): whether the addon writes one chat message
-- for each crowd control the player suffers, off until the player asks, and where ("say" only inside instances,
-- Data/ControlNotice.lua). Per account and never in the role profiles: a change of role must not start writing to others.
-- No new schema (only new keys); written with the `ccannounce` switch off too.
Config.ANNOUNCE_CHANNELS = { "group", "say" }
Config.ANNOUNCE_DEFAULTS = { enabled = false, channel = "group" }
-- The mob window (M11.1b, SPEC-07 §2.10, SPEC-09 Q50), per character: whether the Dungeon Focus list has a window of its
-- own (off: the list takes the place of the threat list, as before), whether the player left that window open, and its
-- own *Auto height* (a resize by hand turns off only its own). Its position and size are nil until moved or resized; the
-- lock, the scale and *Rows at most* are the Monitor window's.
Config.MOBWINDOW_DEFAULTS = { window = false, shown = false, autoHeight = true }

Config.POINTS = { "TOPLEFT", "TOP", "TOPRIGHT", "LEFT", "CENTER", "RIGHT", "BOTTOMLEFT", "BOTTOM", "BOTTOMRIGHT" }

-- The Settings window's size on a screen never resized (M11.1c, SPEC-03 §4.10): this share of UIParent's width and
-- height, within SIZES.settings. The one place of the proposed answer of SPEC-09 Q51.
Config.SETTINGS_SHARE = { w = 0.55, h = 0.70 }

-- The window: scale 50-200 % in steps of 5 %; the sizes of the two layouts (SPEC-03 §4), of the replay window
-- (SPEC-05 §5.5), of the mob window (SPEC-07 §2.10) and of the Settings window (SPEC-03 §4.10: the smallest is the
-- wide layout's, the widest holds two columns of cards of 520).
Config.SCALE = { min = 0.5, max = 2.0, step = 0.05 }
Config.SIZES = {
	compact = { minW = 220, minH = 140, maxW = 600, maxH = 800 },
	wide = { minW = 480, minH = 420, maxW = 900, maxH = 900 },     -- the old wide layout; only the saved size of it
	reports = { minW = 480, minH = 420, maxW = 1600, maxH = 1200 },  -- the Reports window (M18.11)
	replay = { minW = 640, minH = 420, maxW = 1400, maxH = 1000 },
	mobs = { minW = 220, minH = 100, maxW = 600, maxH = 800 },
	settings = { minW = 480, minH = 420, maxW = 1092, maxH = 1000 },
}

-- `account.corrupt`: at most MAX_CORRUPT entries, the oldest goes first; the copy of a damaged table keeps
-- CORRUPT_DEPTH levels and CORRUPT_KEYS keys in all, strings cut at CORRUPT_TEXT characters.
Config.MAX_CORRUPT = 5
Config.CORRUPT_DEPTH = 3
Config.CORRUPT_KEYS = 50
Config.CORRUPT_TEXT = 200
Config.MAX_ISSUES = 50      -- problems kept from one Load (the report shows the first ones)

Config.defaults = {
	account = {
		schema = Config.SCHEMAS.account,
		settings = {
			language = "auto",        -- SPEC-09 Q5: follows the client; takes effect after /reload
			theme = "nebula",         -- UI/Theme.lua (M1.6)
			effects = true,
			animations = true,
			font = "addon",           -- takes effect when the client restarts
			minimap = { hide = false, minimapPos = 200 },   -- handed to LibDBIcon (M1.7), which may add keys of its own
			monitor = {},             -- filled from MONITOR_DEFAULTS below
			alerts = {},              -- filled from ALERTS_DEFAULTS below
			coach = {},               -- filled from COACH_DEFAULTS below
			recording = {},           -- filled from RECORDING_DEFAULTS below
			mobs = {},                -- filled from MOBS_DEFAULTS below (schema 6, M7)
			heatmap = {},             -- filled from HEATMAP_DEFAULTS below (schema 7, M8)
			palette = "standard",     -- schema 7 (M8.4 uses it)
			marks = "both",           -- schema 7 (M8.4 uses it)
			activeColour = "theme",   -- ADR 0032, no new schema
			view = {},                -- filled from VIEW_DEFAULTS below (schema 9, M9)
			signals = {},             -- filled from SIGNALS_DEFAULTS below (M12.2, no new schema)
			advice = {},              -- filled from ADVICE_DEFAULTS below (M16.5, no new schema)
			tactics = {},             -- filled from TACTICS_DEFAULTS below (M17.5, no new schema)
			plates = {},              -- filled from PLATES_DEFAULTS below (M14.7, no new schema)
			vigil = {},               -- a copy of VIGIL_DEFAULTS below (M20.3, no new schema)
			announce = {},            -- filled from ANNOUNCE_DEFAULTS below (M24.3, no new schema)
			features = {},            -- filled from FEATURE_DEFAULTS below (M23.2, no new schema)
		},
		profiles = {},                -- the three PRESETS below (schema 7, M8.2)
		sessions = {},                -- the recorded sessions, the oldest first (SPEC-02 §4; their content is Storage's)
		newsSeen = "",                -- the last version whose news were shown, or taken as seen (M25.3, SPEC-02 §3.27); "": not known
		corrupt = {},
	},
	char = {
		schema = Config.SCHEMAS.char,
		ui = {
			shown = true,
			locked = false,
			scale = 1.0,
			-- pos: nil until the window is moved (the centre)
			size = {},                -- compact = { w, h }, wide = { w, h }: nil until resized
			-- autoHeight and maxRows (M8.4b) are filled from WINDOW_DEFAULTS below
			lastTab = "monitor",
			lastPage = "settings",
			-- the replay window (schema 2, SPEC-02 §3.9): pos and size nil until moved or resized
			replay = { speed = 1 },
			mobs = {},                -- filled from MOBWINDOW_DEFAULTS below (M11.1b); pos and size nil until moved
			vigil = { pool = {} },    -- Vigilwarden's panel (M21.5, SPEC-02 §3.22) and pool window (§3.25): pos nil until moved
			settings = {},            -- the Settings window (M11.1c): pos and size nil until moved or resized
		},
		-- the profile of this character (schema 3, M8.2): active nil until the first choice, role nil until a role chose
		profile = { auto = true },
	},
}

for key, value in pairs(Config.MONITOR_DEFAULTS) do Config.defaults.account.settings.monitor[key] = value end
for key, value in pairs(Config.ALERTS_DEFAULTS) do Config.defaults.account.settings.alerts[key] = value end
for key, value in pairs(Config.COACH_DEFAULTS) do Config.defaults.account.settings.coach[key] = value end
for key, value in pairs(Config.RECORDING_DEFAULTS) do Config.defaults.account.settings.recording[key] = value end
for key, value in pairs(Config.MOBS_DEFAULTS) do Config.defaults.account.settings.mobs[key] = value end
for key, value in pairs(Config.HEATMAP_DEFAULTS) do Config.defaults.account.settings.heatmap[key] = value end
for key, value in pairs(Config.VIEW_DEFAULTS) do Config.defaults.account.settings.view[key] = value end
for key, value in pairs(Config.SIGNALS_DEFAULTS) do Config.defaults.account.settings.signals[key] = value end
for key, value in pairs(Config.ADVICE_DEFAULTS) do Config.defaults.account.settings.advice[key] = value end
for key, value in pairs(Config.TACTICS_DEFAULTS) do Config.defaults.account.settings.tactics[key] = value end
for key, value in pairs(Config.PLATES_DEFAULTS) do Config.defaults.account.settings.plates[key] = value end
for key, value in pairs(Config.ANNOUNCE_DEFAULTS) do Config.defaults.account.settings.announce[key] = value end
for key, value in pairs(Config.FEATURE_DEFAULTS) do Config.defaults.account.settings.features[key] = value end
for key, value in pairs(Config.WINDOW_DEFAULTS) do Config.defaults.char.ui[key] = value end
for key, value in pairs(Config.MOBWINDOW_DEFAULTS) do Config.defaults.char.ui.mobs[key] = value end

---------------------------------------------------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------------------------------------------------
local function isFinite(v)
	return type(v) == "number" and v == v and v ~= huge and v ~= -huge
end
Config.IsFinite = isFinite

local function copy(value, seen)
	if type(value) ~= "table" then return value end
	seen = seen or {}
	if seen[value] then return seen[value] end
	local out = {}
	seen[value] = out
	for k, v in pairs(value) do out[copy(k, seen)] = copy(v, seen) end
	return out
end
Config.Copy = copy

for _, id in ipairs(Config.PROFILE_IDS) do Config.defaults.account.profiles[id] = copy(Config.PRESETS[id]) end
Config.defaults.account.settings.vigil = copy(Config.VIGIL_DEFAULTS)

-- true when a and b hold the same plain content (CONFIG_CHANGED is emitted only on a change).
local function same(a, b)
	if a == b then return true end
	if type(a) ~= "table" or type(b) ~= "table" then return false end
	for k, v in pairs(a) do if not same(v, b[k]) then return false end end
	for k in pairs(b) do if a[k] == nil then return false end end
	return true
end

local function contains(list, value)
	for _, option in ipairs(list) do if option == value then return true end end
	return false
end

local function emit(event, ...)
	if ns.Bus then ns.Bus.Emit(event, ...) end
end

local function split(path)
	local parts = {}
	for part in tostring(path):gmatch("[^.]+") do parts[#parts + 1] = part end
	return parts
end

-- The table that holds `path` (from part `from` on) and the key: nil when a parent is missing or not a table.
local function locate(root, parts, from)
	local node = root
	for i = from, #parts - 1 do
		node = node[parts[i]]
		if type(node) ~= "table" then return nil end
	end
	return node, parts[#parts]
end

-- A window position: { point, relativePoint, x, y }, both points among the nine anchors, x and y finite.
function Config.IsPos(v)
	return type(v) == "table" and contains(Config.POINTS, v.point) and contains(Config.POINTS, v.relativePoint)
		and isFinite(v.x) and isFinite(v.y)
end

-- A size of one layout: { w, h } finite numbers (the limits are applied by clamping, not by refusing).
function Config.IsSize(v)
	return type(v) == "table" and isFinite(v.w) and isFinite(v.h)
end

local function clamp(v, lo, hi)
	if v < lo then return lo end
	if v > hi then return hi end
	return v
end

local function sizeFixer(layout)
	return function(v)
		local lim = Config.SIZES[layout]
		local w, h = clamp(v.w, lim.minW, lim.maxW), clamp(v.h, lim.minH, lim.maxH)
		if w == v.w and h == v.h then return v end
		local out = copy(v)
		out.w, out.h = w, h
		return out, "brought within the limits"
	end
end

local function roundScale(v)
	local step = Config.SCALE.step
	local r = floor(v / step + 0.5) * step
	if abs(r - v) < 1e-9 then return v end
	return r, "rounded to " .. step
end

---------------------------------------------------------------------------------------------------------------------
-- Rules
---------------------------------------------------------------------------------------------------------------------
-- By path, scope first. type: boolean | number | string | table. number: min, max, integer, check(v). string: enum, check(v).
-- table: validate(v) for the whole table. optional: nil is allowed (the default is nil). fix(v) -> value, note: a value that
-- passes the rule but is corrected (clamped, rounded); note nil when nothing changed. container: a table that holds
-- other rules (Set refuses it whole). keep = false: a damaged value is reset without a `corrupt` entry.
local function isArrayOfTables(v)
	local n = #v
	for k, x in pairs(v) do
		if type(k) ~= "number" or k < 1 or k > n or k ~= floor(k) or type(x) ~= "table" then return false end
	end
	return true
end

-- The two rules that most paths have are one table each, shared (a rule is only read): about 170 tables less to keep (M25.6).
local BOOLEAN, CONTAINER = { type = "boolean" }, { type = "table", container = true }
Config.rules = {
	["account.settings"] = CONTAINER,
	["account.settings.language"] = { type = "string", enum = Config.LANGUAGES },
	["account.settings.theme"] = { type = "string", enum = Config.THEMES },
	["account.settings.effects"] = BOOLEAN,
	["account.settings.animations"] = BOOLEAN,
	["account.settings.font"] = { type = "string", enum = Config.FONT_SOURCES },
	["account.settings.minimap"] = CONTAINER,
	["account.settings.minimap.hide"] = BOOLEAN,
	["account.settings.minimap.minimapPos"] = { type = "number", min = 0, max = 360 },
	["account.settings.monitor"] = CONTAINER,
	["account.settings.monitor.warning"] = { type = "number", integer = true, min = Config.MONITOR.warning.min,
		max = Config.MONITOR.warning.max },
	["account.settings.monitor.danger"] = { type = "number", integer = true, min = Config.MONITOR.danger.min,
		max = Config.MONITOR.danger.max },
	["account.settings.monitor.rate"] = { type = "number", integer = true, min = Config.MONITOR.rate.min,
		max = Config.MONITOR.rate.max },
	["account.settings.monitor.maxUnits"] = { type = "number", integer = true, min = Config.MONITOR.maxUnits.min,
		max = Config.MONITOR.maxUnits.max },
	["account.settings.monitor.show"] = { type = "string", enum = Config.SHOW_MODES },
	["account.settings.monitor.hideDelay"] = { type = "number", integer = true, min = Config.MONITOR.hideDelay.min,
		max = Config.MONITOR.hideDelay.max },
	["account.settings.monitor.sort"] = { type = "string", enum = Config.SORTS },
	["account.settings.monitor.pinSelf"] = BOOLEAN,
	["account.settings.monitor.followTargetOfTarget"] = BOOLEAN,
	["account.settings.alerts"] = CONTAINER,
	["account.settings.alerts.enabled"] = BOOLEAN,
	["account.settings.alerts.window"] = BOOLEAN,
	["account.settings.alerts.visual"] = BOOLEAN,
	["account.settings.alerts.sound"] = BOOLEAN,
	["account.settings.alerts.cooldown"] = { type = "number", integer = true, min = Config.ALERTS.cooldown.min,
		max = Config.ALERTS.cooldown.max },
	["account.settings.alerts.others"] = { type = "string", enum = Config.ALERT_OTHERS },
	["account.settings.alerts.pet"] = BOOLEAN,
	["account.settings.alerts.onlyTarget"] = BOOLEAN,
	["account.settings.mobs"] = CONTAINER,
	["account.settings.mobs.enabled"] = BOOLEAN,
	["account.settings.mobs.max"] = { type = "number", integer = true, min = Config.MOBS.max.min,
		max = Config.MOBS.max.max },
	["account.settings.mobs.nameplates"] = BOOLEAN,
	["account.settings.mobs.preAggro"] = BOOLEAN,
	["account.settings.coach"] = CONTAINER,
	["account.settings.coach.enabled"] = BOOLEAN,
	["account.settings.recording"] = CONTAINER,
	["account.settings.recording.enabled"] = BOOLEAN,
	["account.settings.recording.when"] = { type = "string", enum = Config.RECORD_WHEN },
	["account.settings.recording.rate"] = { type = "number", integer = true, min = Config.RECORDING.rate.min,
		max = Config.RECORDING.rate.max },
	["account.settings.recording.maxSessions"] = { type = "number", integer = true,
		min = Config.RECORDING.maxSessions.min, max = Config.RECORDING.maxSessions.max },
	["account.settings.recording.maxKB"] = { type = "number", integer = true, min = Config.RECORDING.maxKB.min,
		max = Config.RECORDING.maxKB.max },
	["account.settings.recording.notice"] = BOOLEAN,
	["account.settings.heatmap"] = CONTAINER,
	["account.settings.heatmap.rows"] = BOOLEAN,
	["account.settings.heatmap.raidFrames"] = BOOLEAN,
	["account.settings.palette"] = { type = "string", enum = Config.PALETTES },
	["account.settings.marks"] = { type = "string", enum = Config.MARKS },
	["account.settings.activeColour"] = { type = "string", enum = Config.ACTIVE_COLOURS },
	["account.settings.view"] = CONTAINER,
	["account.settings.view.minimal"] = BOOLEAN,
	["account.settings.view.focus"] = { type = "string", enum = Config.VIEW_PARTS },
	["account.settings.view.strip"] = { type = "string", enum = Config.VIEW_PARTS },
	["account.settings.signals"] = CONTAINER,
	["account.settings.signals.otherMob"] = BOOLEAN,
	["account.settings.signals.spread"] = BOOLEAN,
	["account.settings.signals.drop"] = BOOLEAN,
	["account.settings.advice"] = CONTAINER,
	["account.settings.advice.enabled"] = BOOLEAN,
	["account.settings.advice.drop"] = BOOLEAN,
	["account.settings.advice.lower"] = BOOLEAN,
	["account.settings.advice.taunt"] = BOOLEAN,
	["account.settings.advice.protect"] = BOOLEAN,
	["account.settings.tactics"] = CONTAINER,
	["account.settings.tactics.enabled"] = BOOLEAN,
	["account.settings.tactics.interrupt"] = BOOLEAN,
	["account.settings.tactics.control"] = BOOLEAN,
	["account.settings.tactics.weaken"] = BOOLEAN,
	["account.settings.tactics.strip"] = BOOLEAN,
	["account.settings.tactics.toTank"] = BOOLEAN,
	["account.settings.plates"] = CONTAINER,
	["account.settings.plates.enabled"] = BOOLEAN,
	["account.settings.plates.cast"] = BOOLEAN,
	["account.settings.plates.scale"] = { type = "number", min = Config.SCALE.min, max = Config.SCALE.max, fix = roundScale },
	["account.settings.plates.level"] = BOOLEAN,
	["account.settings.plates.riskColour"] = BOOLEAN,
	["account.settings.plates.compact"] = BOOLEAN,
	["account.settings.plates.advice"] = BOOLEAN,
	["account.settings.plates.callIcons"] = BOOLEAN,
	["account.settings.plates.callIconsWindow"] = BOOLEAN,
	["account.settings.plates.vigilMark"] = BOOLEAN,
	["account.settings.vigil"] = CONTAINER,
	["account.settings.vigil.enabled"] = BOOLEAN,
	["account.settings.vigil.explain"] = CONTAINER,
	["account.settings.vigil.explain.enabled"] = BOOLEAN,
	["account.settings.vigil.cursor"] = CONTAINER,
	["account.settings.vigil.cursor.enabled"] = BOOLEAN,
	["account.settings.vigil.cursor.x"] = { type = "number", integer = true, min = Config.VIGIL.x.min,
		max = Config.VIGIL.x.max },
	["account.settings.vigil.cursor.y"] = { type = "number", integer = true, min = Config.VIGIL.y.min,
		max = Config.VIGIL.y.max },
	["account.settings.vigil.cursor.size"] = { type = "number", integer = true, min = Config.VIGIL.size.min,
		max = Config.VIGIL.size.max },
	["account.settings.vigil.cursor.opacity"] = { type = "number", integer = true, min = Config.VIGIL.opacity.min,
		max = Config.VIGIL.opacity.max },
	["account.settings.vigil.flash"] = CONTAINER,
	["account.settings.vigil.flash.enabled"] = BOOLEAN,
	["account.settings.vigil.proximity"] = CONTAINER,
	["account.settings.vigil.proximity.enabled"] = BOOLEAN,
	["account.settings.vigil.proximity.solo"] = BOOLEAN,
	["account.settings.vigil.proximity.offset"] = { type = "number", integer = true, min = Config.VIGIL.offset.min,
		max = Config.VIGIL.offset.max },
	["account.settings.vigil.proximity.sound"] = BOOLEAN,
	["account.settings.vigil.proximity.ghost"] = BOOLEAN,
	["account.settings.vigil.rest"] = CONTAINER,
	["account.settings.vigil.rest.enabled"] = BOOLEAN,
	["account.settings.vigil.rest.inns"] = BOOLEAN,
	["account.settings.vigil.click"] = CONTAINER,
	["account.settings.vigil.click.enabled"] = BOOLEAN,
	["account.settings.vigil.direction"] = CONTAINER,
	["account.settings.vigil.direction.enabled"] = BOOLEAN,
	["account.settings.vigil.direction.y"] = { type = "number", integer = true, min = Config.VIGIL.height.min,
		max = Config.VIGIL.height.max },
	["account.settings.vigil.group"] = CONTAINER,
	["account.settings.vigil.group.enabled"] = BOOLEAN,
	["account.settings.vigil.group.dps"] = BOOLEAN,
	["account.settings.vigil.group.place"] = { type = "string", enum = Config.GROUP_PLACES },
	["account.settings.vigil.pool"] = CONTAINER,
	["account.settings.vigil.pool.enabled"] = BOOLEAN,
	["account.settings.vigil.pool.size"] = { type = "string", enum = Config.POOL_SIZES },
	["account.settings.announce"] = CONTAINER,
	["account.settings.announce.enabled"] = BOOLEAN,
	["account.settings.announce.channel"] = { type = "string", enum = Config.ANNOUNCE_CHANNELS },
	-- Config checks only that `sessions` is a table (anything else: its type in `corrupt`, a new table); every session
	-- is checked by Data/Storage.lua (M4.3, SPEC-02 §3.7).
	["account.sessions"] = CONTAINER,
	-- outside `settings`: neither *Reset settings* nor a profile touches it, or the popup would come back (SPEC-13 §4.1)
	["account.newsSeen"] = { type = "string", check = function(v) return v == "" or v:find("^%d+%.%d+%.%d+$") ~= nil end },
	["account.corrupt"] = { type = "table", container = true, keep = false, validate = isArrayOfTables,
		fix = function(v)
			if #v <= Config.MAX_CORRUPT then return v end
			local out = {}
			for i = #v - Config.MAX_CORRUPT + 1, #v do out[#out + 1] = v[i] end
			return out, "oldest entries dropped"
		end },
	["char.ui"] = CONTAINER,
	["char.ui.shown"] = BOOLEAN,
	["char.ui.locked"] = BOOLEAN,
	["char.ui.scale"] = { type = "number", min = Config.SCALE.min, max = Config.SCALE.max, fix = roundScale },
	["char.ui.pos"] = { type = "table", optional = true, validate = Config.IsPos },
	["char.ui.size"] = CONTAINER,
	["char.ui.size.compact"] = { type = "table", optional = true, validate = Config.IsSize, fix = sizeFixer("compact") },
	["char.ui.size.wide"] = { type = "table", optional = true, validate = Config.IsSize, fix = sizeFixer("wide") },
	["char.ui.autoHeight"] = BOOLEAN,
	["char.ui.maxRows"] = { type = "number", integer = true, min = Config.ROWS.min, max = Config.ROWS.max },
	["char.ui.lastTab"] = { type = "string", enum = Config.TABS },
	["char.ui.lastPage"] = { type = "string", enum = Config.PAGES },
	["char.ui.replay"] = CONTAINER,
	["char.ui.replay.pos"] = { type = "table", optional = true, validate = Config.IsPos },
	["char.ui.replay.size"] = { type = "table", optional = true, validate = Config.IsSize, fix = sizeFixer("replay") },
	-- the speeds are those of Data/Replay.lua (SPEC-09 Q19: one place), loaded after this file
	["char.ui.replay.speed"] = { type = "number", check = function(v)
		local speeds = ns.Replay and ns.Replay.SPEEDS
		return speeds ~= nil and contains(speeds, v)
	end },
	["char.ui.mobs"] = CONTAINER,
	["char.ui.mobs.window"] = BOOLEAN,
	["char.ui.mobs.shown"] = BOOLEAN,
	["char.ui.mobs.autoHeight"] = BOOLEAN,
	["char.ui.mobs.pos"] = { type = "table", optional = true, validate = Config.IsPos },
	["char.ui.mobs.size"] = { type = "table", optional = true, validate = Config.IsSize, fix = sizeFixer("mobs") },
	["char.ui.vigil"] = CONTAINER,
	["char.ui.vigil.pos"] = { type = "table", optional = true, validate = Config.IsPos },
	["char.ui.vigil.pool"] = CONTAINER,
	["char.ui.vigil.pool.pos"] = { type = "table", optional = true, validate = Config.IsPos },
	["char.ui.settings"] = CONTAINER,
	["char.ui.settings.pos"] = { type = "table", optional = true, validate = Config.IsPos },
	["char.ui.settings.size"] = { type = "table", optional = true, validate = Config.IsSize, fix = sizeFixer("settings") },
	["char.ui.reportsPos"] = { type = "table", optional = true, validate = Config.IsPos },
	["char.ui.reportsSize"] = { type = "table", optional = true, validate = Config.IsSize, fix = sizeFixer("reports") },
	["char.profile"] = CONTAINER,
	["char.profile.active"] = { type = "string", optional = true, enum = Config.PROFILE_IDS },
	["char.profile.auto"] = BOOLEAN,
	["char.profile.role"] = { type = "string", optional = true, enum = Config.ROLES },
}

Config.rules["account.settings.features"] = CONTAINER
for key in pairs(Config.FEATURE_DEFAULTS) do Config.rules["account.settings.features." .. key] = BOOLEAN end

-- The rules of the profiles are those of the settings they hold (SPEC-02 §3.11): one rule table for both paths, so a
-- change of a range applies to both. A wrong value in a profile goes back to its preset (the default of its path).
Config.rules["account.profiles"] = CONTAINER
for _, id in ipairs(Config.PROFILE_IDS) do
	local base = "account.profiles." .. id
	Config.rules[base] = CONTAINER
	for _, group in ipairs(Config.PROFILE_GROUPS) do Config.rules[base .. "." .. group] = CONTAINER end
	for _, key in ipairs(Config.PROFILE_KEYS) do Config.rules[base .. "." .. key] = Config.rules["account.settings." .. key] end
end

-- nil when `value` satisfies `rule`, else the reason (fixed words, no value).
local function violation(rule, value)
	if value == nil then return (not rule.optional) and "missing" or nil end
	local t = rule.type
	if type(value) ~= t then return "expected " .. t .. ", got " .. type(value) end
	if t == "number" then
		if not isFinite(value) then return "not a finite number" end
		if rule.integer and value ~= floor(value) then return "not an integer" end
		if rule.min and value < rule.min then return "below " .. rule.min end
		if rule.max and value > rule.max then return "above " .. rule.max end
		if rule.check and not rule.check(value) then return "not an allowed value" end
	elseif t == "string" then
		if rule.enum and not contains(rule.enum, value) then return "not an allowed value" end
		if rule.check and not rule.check(value) then return "not an allowed value" end
	elseif t == "table" and rule.validate and not rule.validate(value) then
		return "bad shape"
	end
	return nil
end
Config.Violation = violation

local THRESHOLDS = { "account.settings.monitor.warning", "account.settings.monitor.danger" }
Config.THRESHOLD_PATHS = THRESHOLDS

-- nil when the two thresholds keep the gap, else the reason (fixed words).
local function pairViolation(warning, danger)
	if danger < warning + Config.MONITOR.gap then
		return "danger less than " .. Config.MONITOR.gap .. " above warning"
	end
	return nil
end
Config.PairViolation = pairViolation

-- The default of a path below its scope, a fresh copy.
local function defaultAt(scope, parts, from)
	local node = Config.defaults[scope]
	for i = from, #parts do
		if type(node) ~= "table" then return nil end
		node = node[parts[i]]
	end
	return copy(node)
end

-- Fills what is missing from `defaults`, recursively; an existing value is never overwritten.
local function mergeDefaults(db, defaults)
	for k, v in pairs(defaults) do
		if db[k] == nil then
			db[k] = copy(v)
		elseif type(v) == "table" and type(db[k]) == "table" then
			mergeDefaults(db[k], v)
		end
	end
end
Config.MergeDefaults = mergeDefaults

---------------------------------------------------------------------------------------------------------------------
-- Problems and `corrupt`
---------------------------------------------------------------------------------------------------------------------
Config.issues = {}          -- problems found and fixed by the last Load (paths and fixed words, no names)
Config.readOnly = {}        -- readOnly[scope] = "newer" | "migration": writes refused, the variable never rewritten
Config.db = {}              -- Config.db.account / Config.db.char: the tables the addon works on
Config.found = {}           -- found[scope]: the schema in the saved data, "none" (nothing saved) or "damaged"
local pending = {}          -- `corrupt` entries of this Load, added to account.corrupt at its end

local function issue(text)
	if #Config.issues < Config.MAX_ISSUES then Config.issues[#Config.issues + 1] = text end
end

-- A bounded copy of a damaged value for `corrupt`: plain values only, CORRUPT_DEPTH levels, CORRUPT_KEYS keys.
local function boundedCopy(value)
	local budget = Config.CORRUPT_KEYS
	local function plain(v)
		local t = type(v)
		if t == "number" then return isFinite(v) and v or tostring(v) end
		if t == "string" then return #v > Config.CORRUPT_TEXT and v:sub(1, Config.CORRUPT_TEXT) or v end
		if t == "boolean" then return v end
		return "<" .. t .. ">"
	end
	local function walk(t, depth)
		local out = {}
		for k, v in pairs(t) do
			if budget <= 0 then break end
			local kt = type(k)
			if (kt == "string" or kt == "boolean" or (kt == "number" and isFinite(k))) then
				budget = budget - 1
				if type(v) == "table" then
					if depth < Config.CORRUPT_DEPTH then out[plain(k)] = walk(v, depth + 1) else out[plain(k)] = "<table>" end
				else
					out[plain(k)] = plain(v)
				end
			end
		end
		return out
	end
	return walk(value, 1)
end
Config.BoundedCopy = boundedCopy

-- Sets a damaged value aside: { scope, path, at, kind, data } (data only for a table).
local function setAside(scope, path, value)
	local Compat = ns.Compat
	pending[#pending + 1] = {
		scope = scope,
		path = path,
		at = Compat and Compat.ServerTime and Compat.ServerTime() or 0,
		kind = type(value),
		data = type(value) == "table" and boundedCopy(value) or nil,
	}
end

-- Adds the entries of this Load to account.corrupt, the oldest dropped beyond MAX_CORRUPT. A read-only account gets
-- them in its working copy only (never saved).
local function flushCorrupt()
	local db = Config.db.account
	if not db or #pending == 0 then pending = {} return end
	local list = db.corrupt
	for _, entry in ipairs(pending) do list[#list + 1] = entry end
	while #list > Config.MAX_CORRUPT do table.remove(list, 1) end
	pending = {}
end

-- A damaged value that another module checks sets itself aside (SPEC-02 §3.7, M4.3): a session of `account.sessions`
-- that Data/Storage.lua finds damaged goes into `corrupt` on its own, with the bounded copy of §3.4 (the caller passes
-- only what may be kept: for a session its header, never the columns). `kind` is the type found unless given
-- ("session"). The oldest entries go beyond MAX_CORRUPT. Refused while the account is read-only (nothing is written).
-- Returns true, or false and the reason.
function Config:SetAside(path, value, kind)
	if type(path) ~= "string" or path == "" then return false, "unknown path" end
	local db = Config.db.account
	if not db or type(db.corrupt) ~= "table" then return false, "not loaded" end
	if Config.readOnly.account then return false, "read-only" end
	local Compat = ns.Compat
	local list = db.corrupt
	list[#list + 1] = {
		scope = path:match("^(%a+)%.") or path,
		path = path,
		at = Compat and Compat.ServerTime and Compat.ServerTime() or 0,
		kind = type(kind) == "string" and kind or type(value),
		data = type(value) == "table" and boundedCopy(value) or nil,
	}
	while #list > Config.MAX_CORRUPT do table.remove(list, 1) end
	return true
end

-- A problem found and fixed by a module that checks its own data at CONFIG_LOADED (Storage): a path and fixed words,
-- never a value or a name. Listed with those of the last Load (/atw debug).
function Config.AddIssue(text)
	if type(text) == "string" then issue(text) end
end

---------------------------------------------------------------------------------------------------------------------
-- Sanitize: the rules, parents first
---------------------------------------------------------------------------------------------------------------------
-- the depth of each rule path, counted once (the sort below asks it at every comparison); emptied after the sort
local depthMemo = {}
local function depthOf(path)
	local d = depthMemo[path]
	if not d then
		d = select(2, path:gsub("%.", ""))
		depthMemo[path] = d
	end
	return d
end

-- The paths with a rule of `scope`, parents first. `prefix`: only those under it (a reset need not sort the rest).
local function parentsFirst(a, b)   -- so that a reset parent is checked again below
	local da, db = depthOf(a), depthOf(b)
	if da ~= db then return da < db end
	return a < b
end
-- scope -> every path with a rule, parents first: sorted once (the rules are those of this file), at the load of the
-- saved data, so that *Reset settings*, the heaviest frame of the addon, only has to pick its own (ARC-07).
local sortedPaths = {}
local function rulePaths(scope, prefix)
	local all = sortedPaths[scope]
	if not all then
		all = {}
		local head = scope .. "."
		for path in pairs(Config.rules) do
			if path:sub(1, #head) == head then all[#all + 1] = path end
		end
		sort(all, parentsFirst)
		depthMemo = {}
		sortedPaths[scope] = all
	end
	if not prefix then return all end
	local paths = {}
	for i = 1, #all do
		local path = all[i]
		if path:sub(1, #prefix) == prefix then paths[#paths + 1] = path end
	end
	return paths
end

-- Brings `db` (the working table of `scope`) within the rules. Returns the number of fixes.
function Config.Sanitize(scope, db)
	local before = #Config.issues
	for _, path in ipairs(rulePaths(scope)) do
		local rule = Config.rules[path]
		local parts = split(path)
		local parent, key = locate(db, parts, 2)
		if parent then
			local value = parent[key]
			local why = violation(rule, value)
			if why then
				if rule.type == "table" and value ~= nil and rule.keep ~= false then setAside(scope, path, value) end
				parent[key] = defaultAt(scope, parts, 2)
				issue(path .. ": reset (" .. why .. ")")
			elseif rule.fix and value ~= nil then
				local fixed, note = rule.fix(value)
				if note then
					parent[key] = fixed
					issue(path .. ": " .. note)
				end
			end
		end
	end
	-- the pair of the thresholds, once each of them is right by itself: if it breaks the gap, both go back
	local monitor = scope == "account" and type(db.settings) == "table" and db.settings.monitor
	if type(monitor) == "table" then
		local why = pairViolation(monitor.warning, monitor.danger)
		if why then
			monitor.warning, monitor.danger = Config.MONITOR_DEFAULTS.warning, Config.MONITOR_DEFAULTS.danger
			issue("account.settings.monitor: thresholds reset (" .. why .. ")")
		end
	end
	-- the pair of each profile goes back to the pair of its preset
	local profiles = scope == "account" and type(db.profiles) == "table" and db.profiles
	for _, id in ipairs(profiles and Config.PROFILE_IDS or {}) do
		local pm = type(profiles[id]) == "table" and profiles[id].monitor
		if type(pm) == "table" then
			local why = pairViolation(pm.warning, pm.danger)
			if why then
				pm.warning, pm.danger = Config.PRESETS[id].monitor.warning, Config.PRESETS[id].monitor.danger
				issue("account.profiles." .. id .. ".monitor: thresholds back to the preset (" .. why .. ")")
			end
		end
	end
	return #Config.issues - before
end

---------------------------------------------------------------------------------------------------------------------
-- Migrations
---------------------------------------------------------------------------------------------------------------------
-- Config.migrations[scope][n] brings the data from version n - 1 to n. Each step is idempotent (on data that already
-- has the new shape it changes nothing) and has a test that starts from the data of the version before (DAT-20).
-- Step 1: data without a version is version 0 and needs only the defaults and the rules, so it has nothing to do.
-- Account step 2 (M2.6): `settings.monitor` is new, and the defaults add its keys: nothing to do either.
-- Account step 3 (M3.2, M3.3): `settings.alerts` and `settings.coach` are new: the defaults again.
-- Account step 4 (M4.2): `settings.recording` and `sessions` are new: the defaults again (a `sessions` already there
-- stays as it is; Storage checks it, SPEC-05 §2.3).
-- Account step 5 (fix Q7): the default thresholds went from 80 / 95 to 82 / 91. The defaults are written into the saved
-- data, so a pair still at exactly 80 and 95 is the old default and moves to the new one; any other pair is the
-- player's and stays (one threshold changed counts as the player's choice of the pair).
-- Account step 6 (M7.2): `settings.mobs` and `settings.alerts.onlyTarget` are new, and the defaults add them: nothing to
-- do (a key already there stays and the rules check it). Written with the `multitarget` switch off too.
-- Account step 7 (M8.2, SPEC-02 §3.11, ADR 0020): `profiles` is new. Today's settings are copied into all three
-- profiles, so an upgrade changes nothing on screen; a value that is missing or breaks its rule takes the preset of
-- the profile, and so does a pair of thresholds that breaks the gap. A `profiles` table already there stays (the
-- defaults add what is missing, the rules check the rest); one that is not a table goes into `corrupt` first.
-- `settings.heatmap`, `settings.palette` and `settings.marks` are new too: the defaults add them. Written with the
-- `profiles`, `heatmap` and `accessibility` switches off too.
-- Account step 8 (M8.4b, SPEC-02 §3.12, SPEC-09 Q32): the end-of-fight notice is on by default. The defaults are written
-- into the saved data and nothing records whether the player ever touched the switch, so a saved `false` is taken for
-- the old default and becomes `true`, once; a saved `true` stays. Someone who had turned it on and off again gets it
-- once more and turns it off in the *Recording* card. Anything else is left to the rules.
-- Account step 9 (M9.2, SPEC-02 §3.13, SPEC-03 ZC-06): zero-clutter. `monitor.hideDelay` and `settings.view` are new,
-- and `view.focus` and `view.strip` join the profiles: the defaults add them, in the settings and in every profile
-- already there (with the value of its preset). No saved value changes, `monitor.show` least of all (the lesson of
-- Q32): nothing to do. A new schema only because v0.8.0 (schema 8) would find `show = "combat"` outside its enum and
-- write `auto` over it; with schema 9 it works read-only instead (SPEC-02 §3.4, point 4).
-- `settings.signals` (M12.2, SPEC-02 §3.16, SPEC-09 Q54) came with no new account schema, as `ui.mobs` did for the
-- character: only new keys, no new enumeration value. The defaults add them, in the settings and in every profile
-- already there (with the value of its preset, true); no saved choice is touched, and v0.11.0 keeps the keys it does
-- not know. A step 7 that builds the profiles from older data finds no signals in the settings and takes the presets.
-- `settings.advice` (M16.5, SPEC-02 §3.19) came with no new account schema either, in the same way as `signals`.
-- `settings.tactics` (M17.5, SPEC-02 §3.20) came with no new account schema either, in the same way as `advice`.
-- `settings.vigil` (M20.3, SPEC-02 §3.21) came with no new account schema either; it is not in the profiles.
-- `settings.announce` (M24.3, SPEC-02 §3.25) neither.
-- `settings.features` (M23.2, SPEC-02 §3.26, ADR 0034) neither: the defaults add its twelve keys, on, and four of them to
-- every profile already there. A schema 10 would only make a return to v0.22.0 read-only.
-- `settings.activeColour` (ADR 0032, SPEC-02 §3.24) came with no new account schema either; it is not in the profiles.
-- Character step 2 (M5.5): `ui.replay` is new, and the defaults add it: nothing to do (a key already there stays and
-- the rules check it). Character step 3 (M8.2): `profile` is new, and the defaults add it: nothing to do.
-- `ui.mobs` (M11.1b) came with no new schema, as `ui.autoHeight` did (M8.4b): the defaults add only the missing keys,
-- no saved choice is touched, and an older version keeps the keys it does not know.
Config.OLD_THRESHOLDS = { warning = 80, danger = 95 }
Config.migrations = {
	account = {
		[1] = function(db) end,
		[2] = function(db) end,
		[3] = function(db) end,
		[4] = function(db) end,
		[5] = function(db)
			local monitor = type(db.settings) == "table" and db.settings.monitor or nil
			if type(monitor) ~= "table" then return end
			local old = Config.OLD_THRESHOLDS
			if monitor.warning == old.warning and monitor.danger == old.danger then
				monitor.warning, monitor.danger = Config.MONITOR_DEFAULTS.warning, Config.MONITOR_DEFAULTS.danger
			end
		end,
		[6] = function(db) end,
		[7] = function(db)
			if type(db.profiles) == "table" then return end
			if db.profiles ~= nil then setAside("account", "account.profiles", db.profiles) end
			local settings = type(db.settings) == "table" and db.settings or {}
			local profiles = {}
			for _, id in ipairs(Config.PROFILE_IDS) do
				local preset = Config.PRESETS[id]
				local profile = {}
				for _, group in ipairs(Config.PROFILE_GROUPS) do profile[group] = {} end
				for _, key in ipairs(Config.PROFILE_KEYS) do
					local value = Config.ProfileValue(settings, key)
					if violation(Config.rules["account.settings." .. key], value) then value = Config.ProfileValue(preset, key) end
					local parts = Config.PROFILE_KEY_PARTS[key]
					profile[parts[1]][parts[2]] = copy(value)
				end
				if pairViolation(profile.monitor.warning, profile.monitor.danger) then
					profile.monitor.warning, profile.monitor.danger = preset.monitor.warning, preset.monitor.danger
				end
				profiles[id] = profile
			end
			db.profiles = profiles
		end,
		[8] = function(db)
			local recording = type(db.settings) == "table" and db.settings.recording or nil
			if type(recording) == "table" and recording.notice == false then recording.notice = true end
		end,
		[9] = function(db) end,
	},
	char = {
		[1] = function(db) end,
		[2] = function(db) end,
		[3] = function(db) end,
	},
}

-- The plate's size of v0.23 (`plates.size`: small, medium, large) became a scale (`plates.scale`, v0.24, SPEC-10 §10, SPEC-02
-- §3.2): the word turns into 0.8, 1 or 1.25 in the settings and in any profile that holds a `plates` table, a scale that is
-- already there is the player's and stays, and `size` goes away. A word that is none of the three is set aside in `corrupt`
-- like any wrong value and the scale is its default. Not a new schema: no older version would write a wrong value over the
-- new key (it takes the default for `size` it does not find), and a schema 10 would only make a return to v0.23 read-only
-- (the reasoning of `settings.features`, above). Runs at every load of the account, before the defaults, and on data that has
-- no `size` it changes nothing.
local function convertPlates(plates, path)
	if type(plates) ~= "table" or plates.size == nil then return end
	local size = plates.size
	plates.size = nil
	local scale = type(size) == "string" and Config.OLD_PLATE_SIZES[size] or nil
	if scale == nil then
		setAside("account", path .. ".size", size)
		issue(path .. ".size: not a size, set aside")
	elseif plates.scale == nil then
		plates.scale = scale
	end
end

function Config.ConvertPlateSize(db)
	if type(db.settings) == "table" then convertPlates(db.settings.plates, "account.settings.plates") end
	if type(db.profiles) == "table" then
		for id, profile in pairs(db.profiles) do
			if type(profile) == "table" then convertPlates(profile.plates, "account.profiles." .. tostring(id) .. ".plates") end
		end
	end
end

-- Runs the steps after `from` up to `target` on `db`. Returns true, or false and the reason (db may be half changed:
-- callers pass a copy). A missing step fails too: every version has its step.
local function migrate(scope, db, from, target)
	local steps = Config.migrations[scope] or {}
	for n = from + 1, target do
		local step = steps[n]
		if type(step) ~= "function" then return false, "step " .. n .. " missing" end
		local ok, err = pcall(step, db)
		if not ok then return false, "step " .. n .. " failed" end
		db.schema = n
	end
	return true
end
Config.Migrate = migrate

---------------------------------------------------------------------------------------------------------------------
-- Load (SPEC-02 §3.4)
---------------------------------------------------------------------------------------------------------------------
-- The version in the saved table: a whole number >= 0, 0 when absent, nil when damaged.
local function schemaOf(raw)
	local v = raw.schema
	if v == nil then return 0 end
	if isFinite(v) and v >= 0 and v == floor(v) then return v end
	return nil
end

local function loadScope(scope)
	local var = Config.VARIABLES[scope]
	local raw = _G[var]       -- the addon's own SavedVariables (TOC), not a game API
	local target = Config.SCHEMAS[scope]
	Config.readOnly[scope] = nil
	local work

	if type(raw) ~= "table" then
		-- 1. Absent: a new table. Not a table: its type goes into `corrupt`, then a new table.
		if raw ~= nil then
			setAside(scope, scope, raw)
			issue(var .. ": not a table, replaced by the defaults")
			Config.found[scope] = "damaged"
		else
			Config.found[scope] = "none"
		end
		raw = {}
		_G[var] = raw
		work = raw
	else
		-- 2. A missing or damaged schema is 0.
		local version = schemaOf(raw)
		if version == nil then
			issue(var .. ": damaged schema, treated as 0")
			Config.found[scope] = "damaged"
			version = 0
		else
			if raw.schema == nil and next(raw) ~= nil then issue(var .. ": schema missing, treated as 0") end
			Config.found[scope] = raw.schema == nil and "none" or version
		end

		if version > target then
			-- 4. Written by a newer version of the addon: read it, never rewrite it. All work happens on a copy.
			Config.readOnly[scope] = "newer"
			issue(("%s: schema %d is newer than %d, read-only"):format(var, version, target))
			work = copy(raw)
		elseif version < target and next(raw) ~= nil then
			-- 3. Older: the steps run on a copy; on success the copy's content replaces the saved table's (same table).
			local trial = copy(raw)
			local ok, why = migrate(scope, trial, version, target)
			if ok then
				for k in pairs(raw) do raw[k] = nil end
				for k, v in pairs(trial) do raw[k] = v end
				work = raw
			else
				Config.readOnly[scope] = "migration"
				issue(var .. ": migration " .. why .. ", read-only")
				work = copy(raw)
			end
		else
			work = raw
		end
	end

	work.schema = target
	Config.db[scope] = work
	if scope == "account" then Config.ConvertPlateSize(work) end
	mergeDefaults(work, Config.defaults[scope])   -- 5.
	Config.Sanitize(scope, work)                  -- 6. (7: unknown keys are never touched)
end

-- Loads both variables (ADDON_LOADED). Safe to call again: a second run on clean data changes nothing.
function Config:Load()
	Config.issues = {}
	pending = {}
	for _, scope in ipairs(Config.SCOPES) do loadScope(scope) end
	flushCorrupt()
	Config.loaded = true
	emit("CONFIG_LOADED")
	return #Config.issues == 0
end

-- true when `scope` (or, without one, either scope) refuses writes.
function Config:IsReadOnly(scope)
	if scope then return Config.readOnly[scope] ~= nil end
	return Config.readOnly.account ~= nil or Config.readOnly.char ~= nil
end

---------------------------------------------------------------------------------------------------------------------
-- Get / Set by path: "account.settings.language", "char.ui.scale"
---------------------------------------------------------------------------------------------------------------------
-- path -> its names, split once for Get and never changed afterwards (the paths are a fixed set): Get runs in frequent
-- paths (Motion.On, at every tween of a threat bar) and must not allocate (ARC-06).
local GET_PARTS = {}

-- The value at `path`, nil when absent. A table is the live one (LibDBIcon keeps the minimap table): change it only
-- through Set.
function Config:Get(path)
	local parts = GET_PARTS[path]
	if not parts then
		parts = split(path)
		if type(path) == "string" then GET_PARTS[path] = parts end
	end
	local node = Config.db[parts[1]]
	for i = 2, #parts do
		if type(node) ~= "table" then return nil end
		node = node[parts[i]]
	end
	return node
end

-- Config.more is true while more changes of a batch follow: what repaints everything waits for the last one. A listener that
-- waits remembers that it has something to do (the last change may be one it does not know).
Config.more = false

-- One CONFIG_CHANGED per path, every value being stored already. A batch begun by a listener of another one leaves the
-- outer one as it was.
local function deliver(list)
	local outer = Config.more
	for i = 1, #list do
		Config.more = outer or i < #list
		emit("CONFIG_CHANGED", list[i])
	end
	Config.more = outer
end

local batch = nil     -- the paths changed inside Config:Batch, in order and as keys; nil outside

-- A value was stored: its event now, or with those of the batch.
local function changed(path)
	if not batch then
		emit("CONFIG_CHANGED", path)
	elseif not batch[path] then
		batch[path] = true
		batch[#batch + 1] = path
	end
end

-- Runs `write`, whose Set and SetThresholds store at once, and then emits their CONFIG_CHANGED one after the other with
-- Config.more up until the last: a listener finds every value of the batch at its first event, and draws at the last
-- (M23.2; before, a change of profile drew the Settings page once per key). Inside another batch it only adds to it.
-- An error of `write` leaves what it stored, with its events. Returns true, or false and the error.
function Config:Batch(write)
	if batch then return pcall(write) end
	batch = {}
	local ok, err = pcall(write)
	local list = batch
	batch = nil
	deliver(list)
	return ok, err
end

-- Validated write. Returns true, or false and the reason: "unknown path", "not a value" (a whole container),
-- "read-only", or the rule broken. A size is brought within its limits and the scale rounded, as at load.
-- CONFIG_CHANGED(path) is emitted only when the stored value changes; inside a batch, when all of it is stored.
function Config:Set(path, value)
	local parts = split(path)
	local scope = parts[1]
	local rule = Config.rules[path]
	if not rule or not Config.db[scope] then return false, "unknown path" end
	if rule.container then return false, "not a value" end
	if Config.readOnly[scope] then return false, "read-only" end
	local why = violation(rule, value)
	if why then return false, why end
	if rule.fix and value ~= nil then value = (rule.fix(value)) end
	local parent, leaf = locate(Config.db[scope], parts, 2)
	if not parent then return false, "parent missing" end
	-- the thresholds of the settings and of a profile keep their gap
	if scope == "account" and parts[#parts - 1] == "monitor" and (leaf == "warning" or leaf == "danger") then
		local w = leaf == "warning" and value or parent.warning
		local d = leaf == "danger" and value or parent.danger
		local broken = pairViolation(w, d)
		if broken then return false, broken end
	end
	if same(parent[leaf], value) then return true end
	parent[leaf] = copy(value)
	changed(path)
	return true
end

-- Both thresholds at once (the Settings card, where moving one may push the other). Each CONFIG_CHANGED is emitted
-- when both are stored, so a listener never sees half of the pair. Returns true, or false and the reason.
function Config:SetThresholds(warning, danger)
	if not Config.db.account then return false, "unknown path" end
	if Config.readOnly.account then return false, "read-only" end
	local why = violation(Config.rules[THRESHOLDS[1]], warning) or violation(Config.rules[THRESHOLDS[2]], danger)
		or pairViolation(warning, danger)
	if why then return false, why end
	local monitor = Config.db.account.settings.monitor
	local w, d = monitor.warning ~= warning, monitor.danger ~= danger
	monitor.warning, monitor.danger = warning, danger
	if w then changed(THRESHOLDS[1]) end
	if d then changed(THRESHOLDS[2]) end
	return true
end

-- Puts every path of `prefix` that has a rule and no container back to its default, in place (unknown keys stay).
-- `keep`: paths left as they are (path -> true).
local function resetUnder(scope, prefix, keep)
	local list = {}
	for _, path in ipairs(rulePaths(scope, prefix)) do
		local rule = Config.rules[path]
		if not rule.container and not (keep and keep[path]) then
			local parts = split(path)
			local parent, key = locate(Config.db[scope], parts, 2)
			local default = defaultAt(scope, parts, 2)
			if parent and not same(parent[key], default) then
				parent[key] = default
				list[#list + 1] = path
			end
		end
	end
	deliver(list)
	return true
end

-- *Reset settings* (Settings, M1.8): account.settings back to the defaults and `corrupt` emptied. Recordings and
-- profiles are not touched. `keep` (path -> true): settings left as they are (Data/Profiles.lua passes the paths of
-- its profiles, which go back to the preset of the active one instead, SPEC-07 §4.4).
function Config:ResetSettings(keep)
	if not Config.db.account then return false, "not loaded" end
	if Config.readOnly.account then return false, "read-only" end
	resetUnder("account", "account.settings.", type(keep) == "table" and keep or nil)
	local list = Config.db.account.corrupt
	for i = #list, 1, -1 do list[i] = nil end
	return true
end

-- Writes values into a profile (Data/Profiles.lua, SPEC-07 §4.4): `values` maps keys of PROFILE_KEYS to values. Each
-- must pass the rule of its key, and the thresholds the profile ends up with their gap; nothing is written otherwise.
-- No CONFIG_CHANGED: no module reads a profile, the live settings are what they read (ADR 0020). Returns true, or
-- false and the reason ("unknown profile", "unknown key", "read-only", the rule broken).
function Config:SetProfileValues(id, values)
	local db = Config.db.account
	if not db or type(db.profiles) ~= "table" or not contains(Config.PROFILE_IDS, id) then return false, "unknown profile" end
	if Config.readOnly.account then return false, "read-only" end
	if type(values) ~= "table" then return false, "unknown key" end
	local profile = db.profiles[id]
	if type(profile) ~= "table" then return false, "unknown profile" end
	for key, value in pairs(values) do
		if not Config.PROFILE_KEY_PARTS[key] then return false, "unknown key" end
		local why = violation(Config.rules["account.settings." .. key], value)
		if why then return false, why end
	end
	local function after(key)
		local v = values[key]
		if v == nil then v = Config.ProfileValue(profile, key) end
		return v
	end
	local broken = pairViolation(after("monitor.warning"), after("monitor.danger"))
	if broken then return false, broken end
	for key, value in pairs(values) do
		local parts = Config.PROFILE_KEY_PARTS[key]
		if type(profile[parts[1]]) ~= "table" then profile[parts[1]] = {} end
		profile[parts[1]][parts[2]] = copy(value)
	end
	return true
end

-- /atw reset (M1.7): the window's position, sizes and scale back to the defaults, *Auto height* on again (M8.4b; the
-- rows it may take stay, as the lock does); the same for the mob window (M11.1b: whether it exists and whether it is
-- open stay) and the Settings window (M11.1c).
function Config:ResetWindow()
	if not Config.db.char then return false, "not loaded" end
	if Config.readOnly.char then return false, "read-only" end
	resetUnder("char", "char.ui.pos")
	resetUnder("char", "char.ui.size.")
	resetUnder("char", "char.ui.mobs.pos")       -- before the scale: no place left to convert
	resetUnder("char", "char.ui.mobs.size")
	resetUnder("char", "char.ui.mobs.autoHeight")
	resetUnder("char", "char.ui.vigil.pos")      -- under the Monitor window again (M21.5)
	resetUnder("char", "char.ui.vigil.pool.pos") -- over the character again (M24.6)
	resetUnder("char", "char.ui.settings.pos")    -- the proportional size, in the centre (M11.1c)
	resetUnder("char", "char.ui.settings.size")
	resetUnder("char", "char.ui.reportsPos")     -- beside the Monitor, at the default size (M18.11)
	resetUnder("char", "char.ui.reportsSize")
	resetUnder("char", "char.ui.scale")
	resetUnder("char", "char.ui.autoHeight")
	return true
end

---------------------------------------------------------------------------------------------------------------------
-- Size and /atw debug (SPEC-01 §9: schema per variable, read-only, problems corrected, `corrupt`, size in KB)
---------------------------------------------------------------------------------------------------------------------
-- An estimate of the bytes a value takes in the saved file: keys, values and punctuation, as the client writes it.
function Config.EstimateSize(value, seen)
	local t = type(value)
	if t == "string" then return #value + 3 end
	if t == "number" or t == "boolean" then return 8 end
	if t ~= "table" then return 0 end
	seen = seen or {}
	if seen[value] then return 0 end
	seen[value] = true
	local total = 2
	for k, v in pairs(value) do total = total + Config.EstimateSize(k, seen) + Config.EstimateSize(v, seen) + 4 end
	return total
end

local READ_ONLY_WHY = {
	newer = "READ-ONLY: saved by a newer version, never rewritten",
	migration = "READ-ONLY: a migration failed, never rewritten",
}

function Config:DebugLines()
	local lines = {}
	if not Config.loaded then return { "not loaded" } end
	for _, scope in ipairs(Config.SCOPES) do
		local db = Config.db[scope]
		lines[#lines + 1] = ("%s: schema found %s, current %d, about %.1f KB%s"):format(Config.VARIABLES[scope],
			tostring(Config.found[scope]), Config.SCHEMAS[scope], (db and Config.EstimateSize(db) or 0) / 1024,
			Config.readOnly[scope] and (" - " .. READ_ONLY_WHY[Config.readOnly[scope]]) or "")
	end
	local corrupt = Config.db.account and Config.db.account.corrupt or {}
	lines[#lines + 1] = ("corrupt entries: %d (at most %d kept)"):format(#corrupt, Config.MAX_CORRUPT)
	for _, entry in ipairs(corrupt) do
		local path = type(entry) == "table" and type(entry.path) == "string" and entry.path:match("^[%w%.]+$") or "?"
		local kind = type(entry) == "table" and type(entry.kind) == "string" and entry.kind:match("^%a+$") or "?"
		lines[#lines + 1] = ("  %s: %s found"):format(path, kind)
	end
	if #Config.issues == 0 then
		lines[#lines + 1] = "problems corrected at load: none"
	else
		lines[#lines + 1] = ("problems corrected at load: %d"):format(#Config.issues)
		for i, text in ipairs(Config.issues) do
			if i > 15 then lines[#lines + 1] = "  ..." break end
			lines[#lines + 1] = "  " .. text
		end
	end
	return lines
end

if ns.addon then ns.addon.Config = Config end
