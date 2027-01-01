-- Adapted from Azeroth Accord (Tests/test_locales.lua), same owner, GPL-3.0 (ADR 0012).
-- ADR 0009 rule 3 and SPEC-08 §7: this file fails when a string is empty, a translation has a key English lacks, other
-- placeholders (in kind or order) or other codes, a key used in the code is missing in English, or, for the complete
-- translations (COMPLETE below), a key is missing or identical to English without being on the short list of intended
-- ones (SAME below). Every file of Locales/ that the TOC loads is checked against English; a new language may be
-- partial and needs no change here.

local ADDON = "AzerothThreatwarden/"

-- The translations that must have every key (LOC-02); a file written by an AI (LANGUAGE_REVIEW "machine") too (LOC-08).
local COMPLETE = { itIT = true }
local function complete(code)
	Mock.WholeLocales()
	return COMPLETE[code] or rawget(AzerothThreatwarden.Locale.Strings(code) or {}, "LANGUAGE_REVIEW") == "machine"
end

-- M19.6: what Chinese, Korean and Japanese keep as English (names, symbols, numbers, the comma of thousands), with the
-- keys only some of them keep (DPS; the minus, which Chinese and Korean write as a hyphen the game's font surely has).
local function eastAsianSame(extra)
	local same = { ADDON_TITLE = true, AGGROLOST_MARGIN = true, AGGROLOST_PAIR = true, AGGROLOST_STATES = true,
		AGGROLOST_STATE_PCT = true, ANALYTICS_AGG_DATED = true, ANALYTICS_AGG_PART = true, ANALYTICS_APPROX = true,
		ANALYTICS_ENEMY_CLASS = true, ANALYTICS_HEADER = true, ANALYTICS_PCT_WHOLE = true, EXPORT_FORMAT_CSV = true,
		EXPORT_TITLE_TEXT = true, FOCUS_THOUSANDS = true, FOCUS_UNKNOWN_MARK = true, MARK_COACH = true, MARK_FLAT = true,
		MARK_PREDICT = true, MARK_UP = true, MON_DASH = true, PLATES_TITLE = true, PLATE_LEVEL_SKULL = true,
		PLATE_UNKNOWN_MARK = true, REPLAY_SPEED_ITEM = true, REPLAY_TIME = true, REPLAY_TITLE = true, REPORTS_KB = true,
		REPORTS_MB = true, REPORTS_MB_WHOLE = true, REPORTS_TIP_LINE = true, REPORT_ALERT_KIND = true,
		REPORT_TANK_CHANGE = true, REPORT_WITH_POINTS = true, SET_COACH = true, SET_FOCUS = true, SET_HERTZ = true,
		SET_PERCENT = true, THEME_AURORA = true, THEME_NEBULA = true, THEME_WARDEN = true, TIMELINE_GROUP = true,
		TIMELINE_PERCENT = true, TIMELINE_STATE = true, TIMELINE_WITH = true, TIP_TAGGED = true, WINDOW_TITLE = true,
		WINDOW_TITLE_COMPACT = true, VIGIL_TITLE = true }
	for key in pairs(extra) do same[key] = true end
	return same
end

-- Strings that are the same as English on purpose (names, loanwords, bare numbers), per language.
local SAME = {
	itIT = { RANGE_BELOW = true, RANGE_ABOVE = true, RANGE_BETWEEN = true, 
		VIGIL_TITLE = true, CMD_VW_PART = true, ADDON_TITLE = true, WINDOW_TITLE = true, WINDOW_TITLE_COMPACT = true, TAB_MONITOR = true,
		PAGE_ABOUT = true, THEME_NEBULA = true, THEME_AURORA = true, THEME_WARDEN = true, SET_PERCENT = true, MON_CLASS_BOSS = true,
		FOCUS_PULL = true, FOCUS_PULL_ONLY = true, FOCUS_SOURCE_BOSS = true, FOCUS_SOURCE_FOCUS = true,
		FOCUS_UNKNOWN_MARK = true, PLATES_TITLE = true, PLATE_LEVEL_SKULL = true, PLATE_UNKNOWN_MARK = true, SET_FOCUS = true, MON_DASH = true, MON_TANK = true,
		MON_TIME = true, ROLE_TANK = true, TIP_TAGGED = true, TIP_THREAT = true, MODULE_DEMO = true, SET_MONITOR = true, SET_HERTZ = true,
		SET_SECONDS = true, SET_COACH = true, REPORT_TANK_CHANGE = true, REPORT_WITH_POINTS = true,
		REPORT_ALERT_KIND = true, REPORT_ALERT_AGGRO = true, REPORTS_KB = true, REPORTS_MB = true,
		REPORTS_MB_WHOLE = true, REPORTS_TIP_LINE = true, TIMELINE_STATE = true, TIMELINE_WITH = true,
		TIMELINE_PERCENT = true, TIMELINE_GROUP = true, REPLAY_SPEED_ITEM = true, REPLAY_TIME = true,
		REPORTS_REPLAY = true, ANALYTICS_PCT_WHOLE = true, ANALYTICS_APPROX = true, ANALYTICS_PAGE = true,
		ANALYTICS_HEADER = true, ANALYTICS_ENEMY_CLASS = true, ANALYTICS_AGG_PART = true, ANALYTICS_AGG_DATED = true,
		ANALYTICS_MARK_CALCULATED = true, EXPORT_FORMAT_CSV = true, EXPORT_TITLE_TEXT = true,
		HEATMAP_TITLE = true, PALETTE_STANDARD = true, MARK_TANK = true, MARK_DPS = true, MARK_HOLDER = true,
		MARK_UP = true, MARK_DOWN = true, MARK_FLAT = true, MARK_PREDICT = true, MARK_COACH = true,
		AGGROLOST_TANK = true, AGGROLOST_PAIR = true, AGGROLOST_MARGIN = true, AGGROLOST_STATES = true,
		AGGROLOST_STATE_PCT = true },
	-- M19.4: names, symbols, numbers and the words these languages share with English (Info, Trend, Rose…)
	deDE = { SCHOOL_FROST = true, RANGE_BELOW = true, RANGE_ABOVE = true, RANGE_BETWEEN = true, 
		VIGIL_TITLE = true, CMD_VW_PART = true, ABOUT_LINKS = true, ADDON_TITLE = true, AGGROLOST_MARGIN = true, AGGROLOST_PAIR = true,
		AGGROLOST_ROW_TREND = true, AGGROLOST_STATES = true, AGGROLOST_STATE_PCT = true,
		ANALYTICS_AGG_DATED = true, ANALYTICS_AGG_MEDIAN = true, ANALYTICS_AGG_PART = true,
		ANALYTICS_APPROX = true, ANALYTICS_ENEMY_CLASS = true, ANALYTICS_HEADER = true, ANALYTICS_PAGE = true,
		ANALYTICS_PCT_WHOLE = true, CALL_ICON_HAMMER = true, CALL_ICON_HORN = true, CALL_ICON_ROSE = true,
		EXPORT_FORMAT_CSV = true, EXPORT_FORMAT_TEXT = true, EXPORT_TITLE = true, EXPORT_TITLE_TEXT = true,
		FOCUS_PULL = true, FOCUS_PULL_NONE = true, FOCUS_PULL_ONLY = true, FOCUS_PULL_TREND_NONE = true,
		FOCUS_SOURCE_BOSS = true, FOCUS_UNKNOWN_MARK = true, HEATMAP_TITLE = true, MARK_COACH = true,
		MARK_DOWN = true, MARK_DPS = true, MARK_FLAT = true, MARK_HOLDER = true, MARK_PREDICT = true,
		MARK_TANK = true, MARK_UP = true, MODULE_DEMO = true, MODULE_LIVE = true, MON_CLASS_BOSS = true,
		MON_CLASS_ELITE = true, MON_DASH = true, MON_TANK = true, MON_TIME = true, PAGE_ABOUT = true,
		PALETTE_STANDARD = true, PLATES_TITLE = true, PLATE_LEVEL_SKULL = true, PLATE_UNKNOWN_MARK = true,
		REPLAY_DETAILS = true, REPLAY_SPEED_ITEM = true, REPLAY_TIME = true, REPLAY_TITLE = true,
		REPORTS_KB = true, REPORTS_MB = true, REPORTS_MB_WHOLE = true, REPORTS_TIP_LINE = true,
		REPORT_ALERT_AGGRO = true, REPORT_ALERT_KIND = true, REPORT_SECONDS = true, REPORT_TANK_CHANGE = true,
		REPORT_WITH_POINTS = true, ROLE_TANK = true, SET_COACH = true, SET_FOCUS = true, SET_HERTZ = true,
		SET_MONITOR = true, SET_SECONDS = true, TAB_MONITOR = true, THEME_AURORA = true, THEME_NEBULA = true,
		THEME_WARDEN = true, TIMELINE_GROUP = true, TIMELINE_PERCENT = true, TIMELINE_STATE = true,
		TIMELINE_WITH = true, TIP_TAGGED = true, TIP_TREND = true, TOOLTIP_VERSION = true, WINDOW_TITLE = true,
		WINDOW_TITLE_COMPACT = true, WINDOW_TITLE_MOBS = true },
	frFR = { REPORTS_COL_ACTIONS = true, SCHOOL_NATURE = true, RANGE_BELOW = true, RANGE_ABOVE = true, RANGE_BETWEEN = true, 
		VIGIL_TITLE = true, ADDON_TITLE = true, AGGROLOST_MARGIN = true, AGGROLOST_PAIR = true, AGGROLOST_STATE_PCT = true,
		AGGROLOST_TANK = true, ANALYTICS_AGG_DATED = true, ANALYTICS_AGG_PART = true, ANALYTICS_AGG_TOTAL = true,
		ANALYTICS_APPROX = true, ANALYTICS_COL_DATE = true, ANALYTICS_ENEMY_CLASS = true,
		ANALYTICS_GROUP_RAID = true, ANALYTICS_HEADER = true, ANALYTICS_MARK_CALCULATED = true,
		ANALYTICS_MARK_DETECTED = true, ANALYTICS_MARK_ESTIMATED = true, ANALYTICS_PAGE = true,
		ANALYTICS_PCT_WHOLE = true, CALL_ICON_ROSE = true, EXPORT_COL_DANGER = true, EXPORT_FORMAT_CSV = true,
		EXPORT_TITLE = true, EXPORT_TITLE_TEXT = true, FOCUS_PULL = true, FOCUS_PULL_ONLY = true,
		FOCUS_SOURCE_BOSS = true, FOCUS_UNKNOWN_MARK = true, MARK_COACH = true, MARK_DOWN = true, MARK_DPS = true,
		MARK_FLAT = true, MARK_HOLDER = true, MARK_PREDICT = true, MARK_TANK = true, MARK_UP = true,
		MON_CLASS_BOSS = true, MON_CLASS_RARE = true, MON_DASH = true, MON_TIME = true, PALETTE_STANDARD = true,
		PLATES_TITLE = true, PLATE_LEVEL_SKULL = true, PLATE_UNKNOWN_MARK = true, PLATE_WHY_SECRET = true,
		REPLAY_SPEED_ITEM = true, REPLAY_TIME = true, REPLAY_TITLE = true, REPORT_ALERT_AGGRO = true,
		REPORT_ALERT_DANGER = true, REPORT_PULLS = true, REPORT_SECONDS = true, REPORT_TANK_CHANGE = true,
		REPORT_WITH_POINTS = true, ROLE_TANK = true, SET_ANIMATIONS = true, SET_COACH = true, SET_FOCUS = true,
		SET_HERTZ = true, SET_SECONDS = true, STATE_DANGER = true, THEME_AURORA = true, THEME_NEBULA = true,
		THEME_WARDEN = true, TIMELINE_GROUP = true, TIMELINE_KIND_INTERRUPTED = true, TIMELINE_PERCENT = true,
		TIMELINE_STATE_DANGER = true, TIMELINE_WITH = true, TIP_TAGGED = true, TOOLTIP_VERSION = true,
		UNIT_RAID = true, WINDOW_TITLE = true, WINDOW_TITLE_COMPACT = true, WINDOW_TITLE_MOBS = true },
	esES = { RANGE_BELOW = true, RANGE_ABOVE = true, RANGE_BETWEEN = true, 
		VIGIL_TITLE = true, CMD_VW_PART = true, ADDON_TITLE = true, AGGROLOST_MARGIN = true, AGGROLOST_PAIR = true, AGGROLOST_STATES = true,
		AGGROLOST_STATE_PCT = true, ANALYTICS_AGG_DATED = true, ANALYTICS_AGG_PART = true,
		ANALYTICS_AGG_TOTAL = true, ANALYTICS_APPROX = true, ANALYTICS_ENEMY_CLASS = true, ANALYTICS_HEADER = true,
		ANALYTICS_MARK_CALCULATED = true, ANALYTICS_MARK_DETECTED = true, ANALYTICS_MARK_ESTIMATED = true,
		ANALYTICS_PAGE = true, ANALYTICS_PCT_WHOLE = true, EXPORT_FORMAT_CSV = true, EXPORT_TITLE_TEXT = true,
		FOCUS_PULL = true, FOCUS_PULL_ONLY = true, FOCUS_UNKNOWN_MARK = true, MARK_COACH = true, MARK_DOWN = true,
		MARK_DPS = true, MARK_FLAT = true, MARK_HOLDER = true, MARK_PREDICT = true, MARK_UP = true,
		MODULE_DEMO = true, MON_DASH = true, MON_TIME = true, PAGE_ABOUT = true, PLATES_TITLE = true,
		PLATE_LEVEL_SKULL = true, PLATE_UNKNOWN_MARK = true, PLATE_WHY_ERROR = true, REPLAY_SPEED_ITEM = true,
		REPLAY_TIME = true, REPLAY_TITLE = true, REPORTS_KB = true, REPORTS_MB = true, REPORTS_MB_WHOLE = true,
		REPORTS_TIP_LINE = true, REPORT_ALERT_AGGRO = true, REPORT_ALERT_KIND = true, REPORT_PULLS = true,
		REPORT_SECONDS = true, REPORT_TANK_CHANGE = true, REPORT_WITH_POINTS = true, SET_COACH = true,
		SET_FOCUS = true, SET_HERTZ = true, SET_MONITOR = true, SET_SECONDS = true, TAB_MONITOR = true,
		THEME_AURORA = true, THEME_NEBULA = true, THEME_WARDEN = true, TIMELINE_GROUP = true,
		TIMELINE_PERCENT = true, TIMELINE_STATE = true, TIMELINE_WITH = true, TIP_TAGGED = true,
		WINDOW_TITLE = true, WINDOW_TITLE_COMPACT = true, WINDOW_TITLE_MOBS = true },
	ptBR = { RANGE_BELOW = true, RANGE_ABOVE = true, RANGE_BETWEEN = true, 
		VIGIL_TITLE = true, CMD_VW_PART = true, ABOUT_LINKS = true, ADDON_TITLE = true, AGGROLOST_MARGIN = true, AGGROLOST_PAIR = true,
		AGGROLOST_STATES = true, AGGROLOST_STATE_PCT = true, ANALYTICS_AGG_DATED = true, ANALYTICS_AGG_PART = true,
		ANALYTICS_AGG_TOTAL = true, ANALYTICS_APPROX = true, ANALYTICS_ENEMY_CLASS = true, ANALYTICS_HEADER = true,
		ANALYTICS_MARK_CALCULATED = true, ANALYTICS_MARK_DETECTED = true, ANALYTICS_MARK_ESTIMATED = true,
		ANALYTICS_PAGE = true, ANALYTICS_PCT_WHOLE = true, EXPORT_FORMAT_CSV = true, EXPORT_TITLE_TEXT = true,
		FOCUS_PULL = true, FOCUS_PULL_ONLY = true, FOCUS_UNKNOWN_MARK = true, MARK_COACH = true, MARK_DOWN = true,
		MARK_DPS = true, MARK_FLAT = true, MARK_HOLDER = true, MARK_PREDICT = true, MARK_UP = true,
		MODULE_DEMO = true, MON_CLASS_ELITE = true, MON_DASH = true, MON_TIME = true, PAGE_ABOUT = true,
		PLATES_TITLE = true, PLATE_LEVEL_SKULL = true, PLATE_UNKNOWN_MARK = true, REPLAY_SPEED_ITEM = true,
		REPLAY_TIME = true, REPLAY_TITLE = true, REPORTS_KB = true, REPORTS_MB = true, REPORTS_MB_WHOLE = true,
		REPORTS_REPLAY = true, REPORTS_TIP_LINE = true, REPORT_ALERT_AGGRO = true, REPORT_ALERT_KIND = true,
		REPORT_ENDED_LOGIN = true, REPORT_PULLS = true, REPORT_SECONDS = true, REPORT_TANK_CHANGE = true,
		REPORT_WITH_POINTS = true, SET_COACH = true, SET_FOCUS = true, SET_HERTZ = true, SET_MONITOR = true,
		SET_SECONDS = true, TAB_MONITOR = true, THEME_AURORA = true, THEME_NEBULA = true, THEME_WARDEN = true,
		TIMELINE_GROUP = true, TIMELINE_PERCENT = true, TIMELINE_STATE = true, TIMELINE_WITH = true,
		TIP_TAGGED = true, WINDOW_TITLE = true, WINDOW_TITLE_COMPACT = true, WINDOW_TITLE_MOBS = true },
	-- M19.5: names, symbols and numbers, as in M19.4
	ruRU = { RANGE_BELOW = true, RANGE_ABOVE = true, RANGE_BETWEEN = true, 
		VIGIL_TITLE = true, CMD_VW_PART = true, ADDON_TITLE = true, AGGROLOST_MARGIN = true, AGGROLOST_PAIR = true, AGGROLOST_STATES = true,
		AGGROLOST_STATE_PCT = true, ANALYTICS_AGG_DATED = true, ANALYTICS_AGG_PART = true, ANALYTICS_APPROX = true,
		ANALYTICS_ENEMY_CLASS = true, ANALYTICS_HEADER = true, ANALYTICS_PCT_WHOLE = true, EXPORT_FORMAT_CSV = true,
		EXPORT_TITLE_TEXT = true, FOCUS_UNKNOWN_MARK = true, MARK_COACH = true, MARK_DOWN = true, MARK_DPS = true,
		MARK_FLAT = true, MARK_PREDICT = true, MARK_UP = true, MON_DASH = true, PLATES_TITLE = true,
		PLATE_LEVEL_SKULL = true, PLATE_UNKNOWN_MARK = true, REPLAY_SPEED_ITEM = true, REPLAY_TIME = true,
		REPLAY_TITLE = true, REPORTS_TIP_LINE = true, REPORT_ALERT_KIND = true, REPORT_TANK_CHANGE = true,
		REPORT_WITH_POINTS = true, SET_COACH = true, SET_FOCUS = true, SET_PERCENT = true, THEME_AURORA = true,
		THEME_NEBULA = true, THEME_WARDEN = true, TIMELINE_GROUP = true, TIMELINE_PERCENT = true,
		TIMELINE_STATE = true, TIMELINE_WITH = true, TIP_TAGGED = true, WINDOW_TITLE = true,
		WINDOW_TITLE_COMPACT = true },
	ukUA = { UNIT_DISTANCE = true, RANGE_BELOW = true, RANGE_ABOVE = true, RANGE_BETWEEN = true, 
		VIGIL_TITLE = true, CMD_VW_PART = true, ADDON_TITLE = true, AGGROLOST_MARGIN = true, AGGROLOST_PAIR = true, AGGROLOST_STATES = true,
		AGGROLOST_STATE_PCT = true, ANALYTICS_AGG_DATED = true, ANALYTICS_AGG_PART = true, ANALYTICS_APPROX = true,
		ANALYTICS_ENEMY_CLASS = true, ANALYTICS_HEADER = true, ANALYTICS_PCT_WHOLE = true, EXPORT_FORMAT_CSV = true,
		EXPORT_TITLE_TEXT = true, FOCUS_UNKNOWN_MARK = true, MARK_COACH = true, MARK_DOWN = true, MARK_DPS = true,
		MARK_FLAT = true, MARK_PREDICT = true, MARK_UP = true, MON_DASH = true, PLATES_TITLE = true,
		PLATE_LEVEL_SKULL = true, PLATE_UNKNOWN_MARK = true, REPLAY_SPEED_ITEM = true, REPLAY_TIME = true,
		REPLAY_TITLE = true, REPORTS_TIP_LINE = true, REPORT_ALERT_KIND = true, REPORT_TANK_CHANGE = true,
		REPORT_WITH_POINTS = true, SET_COACH = true, SET_FOCUS = true, SET_PERCENT = true, THEME_AURORA = true,
		THEME_NEBULA = true, THEME_WARDEN = true, TIMELINE_GROUP = true, TIMELINE_PERCENT = true,
		TIMELINE_STATE = true, TIMELINE_WITH = true, TIP_TAGGED = true, WINDOW_TITLE = true,
		WINDOW_TITLE_COMPACT = true },
	elGR = { UNIT_DISTANCE = true, RANGE_BELOW = true, RANGE_ABOVE = true, RANGE_BETWEEN = true, 
		VIGIL_TITLE = true, CMD_VW_PART = true, ADDON_TITLE = true, AGGROLOST_MARGIN = true, AGGROLOST_PAIR = true, AGGROLOST_STATES = true,
		AGGROLOST_STATE_PCT = true, AGGROLOST_TANK = true, ANALYTICS_AGG_DATED = true, ANALYTICS_AGG_PART = true,
		ANALYTICS_APPROX = true, ANALYTICS_ENEMY_CLASS = true, ANALYTICS_GROUP_RAID = true, ANALYTICS_HEADER = true,
		ANALYTICS_PCT_WHOLE = true, EXPORT_FORMAT_CSV = true, EXPORT_TITLE_TEXT = true, FOCUS_PULL = true,
		FOCUS_PULL_ONLY = true, FOCUS_SOURCE_FOCUS = true, FOCUS_UNKNOWN_MARK = true, MARK_COACH = true,
		MARK_DOWN = true, MARK_DPS = true, MARK_FLAT = true, MARK_HOLDER = true, MARK_PREDICT = true,
		MARK_TANK = true, MARK_UP = true, MON_DASH = true, MON_TANK = true, PLATES_TITLE = true,
		PLATE_LEVEL_SKULL = true, PLATE_UNKNOWN_MARK = true, REPLAY_SPEED_ITEM = true, REPLAY_TIME = true,
		REPLAY_TITLE = true, REPORTS_KB = true, REPORTS_MB = true, REPORTS_MB_WHOLE = true, REPORTS_TIP_LINE = true,
		REPORT_ALERT_AGGRO = true, REPORT_ALERT_KIND = true, REPORT_PULLS = true, REPORT_TANK_CHANGE = true,
		REPORT_WITH_POINTS = true, ROLE_TANK = true, SET_COACH = true, SET_FOCUS = true, SET_HERTZ = true,
		SET_PERCENT = true, THEME_AURORA = true, THEME_NEBULA = true, THEME_WARDEN = true, TIMELINE_GROUP = true,
		TIMELINE_PERCENT = true, TIMELINE_STATE = true, TIMELINE_WITH = true, TIP_TAGGED = true, UNIT_RAID = true,
		WINDOW_TITLE = true, WINDOW_TITLE_COMPACT = true, WINDOW_TITLE_MOBS = true },
	viVN = { UNIT_DISTANCE = true, RANGE_BELOW = true, RANGE_ABOVE = true, RANGE_BETWEEN = true, 
		VIGIL_TITLE = true, CMD_VW_PART = true, ADDON_TITLE = true, AGGROLOST_MARGIN = true, AGGROLOST_PAIR = true, AGGROLOST_STATES = true,
		AGGROLOST_STATE_PCT = true, AGGROLOST_TANK = true, ANALYTICS_AGG_DATED = true, ANALYTICS_AGG_PART = true,
		ANALYTICS_APPROX = true, ANALYTICS_ENEMY_CLASS = true, ANALYTICS_GROUP_RAID = true, ANALYTICS_HEADER = true,
		ANALYTICS_PCT_WHOLE = true, EXPORT_FORMAT_CSV = true, EXPORT_TITLE_TEXT = true, FOCUS_PULL = true,
		FOCUS_PULL_ONLY = true, FOCUS_SOURCE_FOCUS = true, FOCUS_UNKNOWN_MARK = true, MARK_COACH = true,
		MARK_DOWN = true, MARK_DPS = true, MARK_FLAT = true, MARK_HOLDER = true, MARK_PREDICT = true,
		MARK_TANK = true, MARK_UP = true, MON_DASH = true, MON_TANK = true, MON_TIME = true, PLATES_TITLE = true,
		PLATE_LEVEL_SKULL = true, PLATE_UNKNOWN_MARK = true, REPLAY_SPEED_ITEM = true, REPLAY_TIME = true,
		REPLAY_TITLE = true, REPORTS_KB = true, REPORTS_MB = true, REPORTS_MB_WHOLE = true, REPORTS_TIP_LINE = true,
		REPORT_ALERT_AGGRO = true, REPORT_ALERT_KIND = true, REPORT_TANK_CHANGE = true, REPORT_WITH_POINTS = true,
		ROLE_TANK = true, SET_COACH = true, SET_FOCUS = true, SET_HERTZ = true, SET_PERCENT = true,
		THEME_AURORA = true, THEME_NEBULA = true, THEME_WARDEN = true, TIMELINE_GROUP = true, TIMELINE_PERCENT = true,
		TIMELINE_STATE = true, TIMELINE_WITH = true, TIP_TAGGED = true, TIP_THREAT = true, UNIT_RAID = true,
		WINDOW_TITLE = true, WINDOW_TITLE_COMPACT = true },
	idID = { UNIT_DISTANCE = true, RANGE_BELOW = true, RANGE_ABOVE = true, RANGE_BETWEEN = true, 
		VIGIL_TITLE = true, CMD_VW_PART = true, ADDON_TITLE = true, AGGROLOST_MARGIN = true, AGGROLOST_PAIR = true, AGGROLOST_PET = true,
		AGGROLOST_STATES = true, AGGROLOST_STATE_PCT = true, AGGROLOST_TANK = true, ANALYTICS_AGG_DATED = true,
		ANALYTICS_AGG_MEDIAN = true, ANALYTICS_AGG_PART = true, ANALYTICS_AGG_TOTAL = true, ANALYTICS_APPROX = true,
		ANALYTICS_CONTEXT_MEDIAN = true, ANALYTICS_ENEMY_CLASS = true, ANALYTICS_GROUP_PARTY = true,
		ANALYTICS_GROUP_RAID = true, ANALYTICS_GROUP_SOLO = true, ANALYTICS_HEADER = true, ANALYTICS_PCT_WHOLE = true,
		COACH_TOOL_FORM_STUN = true, EXPORT_COL_UNIT = true, EXPORT_FORMAT_CSV = true, EXPORT_PET_N = true,
		EXPORT_TITLE_TEXT = true, FOCUS_PULL = true, FOCUS_PULL_ONLY = true, FOCUS_SOURCE_FOCUS = true,
		FOCUS_UNKNOWN_MARK = true, MARK_COACH = true, MARK_DOWN = true, MARK_DPS = true, MARK_FLAT = true,
		MARK_HEALER = true, MARK_HOLDER = true, MARK_PREDICT = true, MARK_TANK = true, MARK_UP = true,
		MODULE_DEMO = true, MON_DASH = true, MON_TANK = true, MON_TIME = true, PAGE_ABOUT = true, PLATES_LEVEL = true,
		PLATES_TITLE = true, PLATE_LEVEL_SKULL = true, PLATE_UNKNOWN_MARK = true, REPLAY_SPEED_ITEM = true,
		REPLAY_TIME = true, REPLAY_TITLE = true, REPORTS_KB = true, REPORTS_MB = true, REPORTS_MB_WHOLE = true,
		REPORTS_PET = true, REPORTS_TIP_LINE = true, REPORT_ALERT_AGGRO = true, REPORT_ALERT_KIND = true,
		REPORT_ALERT_PET = true, REPORT_TANK_CHANGE = true, REPORT_WITH_POINTS = true, ROLE_TANK = true,
		SET_COACH = true, SET_FOCUS = true, SET_FONT = true, SET_HERTZ = true, SET_MONITOR = true, SET_PERCENT = true,
		TAB_MONITOR = true, THEME_AURORA = true, THEME_NEBULA = true, THEME_WARDEN = true, TIMELINE_GROUP = true,
		TIMELINE_PERCENT = true, TIMELINE_STATE = true, TIMELINE_TARGET = true, TIMELINE_WITH = true, TIP_MODE = true,
		TIP_TAGGED = true, UNIT_OTHER = true, UNIT_PARTY = true, UNIT_PET = true, UNIT_RAID = true,
		WINDOW_TITLE = true, WINDOW_TITLE_COMPACT = true },
	zhCN = eastAsianSame({ MARK_DPS = true }),
	zhTW = eastAsianSame({ MARK_DPS = true }),
	koKR = eastAsianSame({ CMD_VW_PART = true }),
	jaJP = eastAsianSame({ MARK_DPS = true, MARK_DOWN = true, UNIT_DISTANCE = true, RANGE_BELOW = true, RANGE_ABOVE = true,
		RANGE_BETWEEN = true }),
	-- M19.7: names, symbols, numbers and the words these languages share with English (Tank, Trend, Raid, Boss…)
	plPL = { UNIT_DISTANCE = true, RANGE_BELOW = true, RANGE_ABOVE = true, RANGE_BETWEEN = true, 
		VIGIL_TITLE = true, CMD_VW_PART = true, ADDON_TITLE = true, AGGROLOST_ALERT = true, AGGROLOST_MARGIN = true, AGGROLOST_PAIR = true,
		AGGROLOST_ROW_TREND = true, AGGROLOST_STATES = true, AGGROLOST_STATE_PCT = true, AGGROLOST_TANK = true,
		ANALYTICS_AGG_DATED = true, ANALYTICS_AGG_PART = true, ANALYTICS_APPROX = true, ANALYTICS_ENEMY_CLASS = true,
		ANALYTICS_GROUP_SOLO = true, ANALYTICS_HEADER = true, ANALYTICS_PCT_WHOLE = true, EXPORT_FORMAT_CSV = true,
		EXPORT_TITLE_TEXT = true, FOCUS_PULL = true, FOCUS_PULL_ONLY = true, FOCUS_PULL_TREND_NONE = true,
		FOCUS_SOURCE_BOSS = true, FOCUS_SOURCE_FOCUS = true, FOCUS_UNKNOWN_MARK = true, MARK_COACH = true,
		MARK_DOWN = true, MARK_DPS = true, MARK_FLAT = true, MARK_HEALER = true, MARK_HOLDER = true, MARK_PREDICT = true,
		MARK_TANK = true, MARK_UP = true, MODULE_DEMO = true, MON_CLASS_BOSS = true, MON_DASH = true, MON_TANK = true,
		MON_TIME = true, PAGE_ABOUT = true, PLATES_TITLE = true, PLATE_LEVEL_SKULL = true, PLATE_UNKNOWN_MARK = true,
		REPLAY_SPEED_ITEM = true, REPLAY_TIME = true, REPLAY_TITLE = true, REPORTS_KB = true, REPORTS_MB = true,
		REPORTS_MB_WHOLE = true, REPORTS_TIP_LINE = true, REPORT_ALERT_AGGRO = true, REPORT_ALERT_KIND = true,
		REPORT_SECONDS = true, REPORT_TANK_CHANGE = true, REPORT_WITH_POINTS = true, ROLE_TANK = true, SET_COACH = true,
		SET_FOCUS = true, SET_HERTZ = true, SET_MONITOR = true, SET_PERCENT = true, SET_RESET = true, SET_SECONDS = true,
		STRIP_ALERT = true, TAB_MONITOR = true, THEME_AURORA = true, THEME_NEBULA = true, THEME_WARDEN = true,
		TIMELINE_ALERT = true, TIMELINE_GROUP = true, TIMELINE_PERCENT = true, TIMELINE_STATE = true,
		TIMELINE_WITH = true, TIP_TAGGED = true, TIP_TREND = true, WINDOW_TITLE = true, WINDOW_TITLE_COMPACT = true },
	csCZ = { UNIT_DISTANCE = true, RANGE_BELOW = true, RANGE_ABOVE = true, RANGE_BETWEEN = true, 
		VIGIL_TITLE = true, CMD_VW_PART = true, ADDON_TITLE = true, AGGROLOST_MARGIN = true, AGGROLOST_PAIR = true, AGGROLOST_ROW_TREND = true,
		AGGROLOST_STATES = true, AGGROLOST_STATE_PCT = true, AGGROLOST_TANK = true, ANALYTICS_AGG_DATED = true,
		ANALYTICS_AGG_PART = true, ANALYTICS_APPROX = true, ANALYTICS_ENEMY_CLASS = true, ANALYTICS_GROUP_RAID = true,
		ANALYTICS_HEADER = true, ANALYTICS_PCT_WHOLE = true, EXPORT_BUTTON = true, EXPORT_FORMAT_CSV = true,
		EXPORT_FORMAT_TEXT = true, EXPORT_TITLE = true, EXPORT_TITLE_TEXT = true, FOCUS_PULL = true,
		FOCUS_PULL_ONLY = true, FOCUS_PULL_TREND_NONE = true, FOCUS_SOURCE_BOSS = true, FOCUS_SOURCE_FOCUS = true,
		FOCUS_UNKNOWN_MARK = true, MARK_COACH = true, MARK_DOWN = true, MARK_DPS = true, MARK_FLAT = true,
		MARK_HEALER = true, MARK_HOLDER = true, MARK_PREDICT = true, MARK_TANK = true, MARK_UP = true,
		MON_CLASS_BOSS = true, MON_DASH = true, MON_TANK = true, MON_TIME = true, PLATES_TITLE = true,
		PLATE_LEVEL_SKULL = true, PLATE_UNKNOWN_MARK = true, REPLAY_SPEED_ITEM = true, REPLAY_TIME = true,
		REPLAY_TITLE = true, REPORTS_KB = true, REPORTS_MB = true, REPORTS_MB_WHOLE = true, REPORTS_TIP_LINE = true,
		REPORT_ALERT_AGGRO = true, REPORT_ALERT_KIND = true, REPORT_SECONDS = true, REPORT_TANK_CHANGE = true,
		REPORT_WITH_POINTS = true, ROLE_TANK = true, SET_COACH = true, SET_FOCUS = true, SET_HERTZ = true,
		SET_MONITOR = true, SET_PERCENT = true, SET_SECONDS = true, TAB_MONITOR = true, THEME_AURORA = true,
		THEME_NEBULA = true, THEME_WARDEN = true, TIMELINE_GROUP = true, TIMELINE_PERCENT = true, TIMELINE_STATE = true,
		TIMELINE_WITH = true, TIP_ROLE = true, TIP_TAGGED = true, TIP_TREND = true, UNIT_RAID = true, WINDOW_TITLE = true,
		WINDOW_TITLE_COMPACT = true },
	roRO = { UNIT_DISTANCE = true, RANGE_BELOW = true, RANGE_ABOVE = true, RANGE_BETWEEN = true, 
		VIGIL_TITLE = true, CMD_VW_PART = true, ADDON_TITLE = true, AGGROLOST_MARGIN = true, AGGROLOST_PAIR = true, AGGROLOST_STATES = true,
		AGGROLOST_STATE_PCT = true, AGGROLOST_TANK = true, ANALYTICS_AGG_DATED = true, ANALYTICS_AGG_PART = true,
		ANALYTICS_AGG_TOTAL = true, ANALYTICS_APPROX = true, ANALYTICS_ENEMY_CLASS = true, ANALYTICS_GROUP_RAID = true,
		ANALYTICS_HEADER = true, ANALYTICS_MARK_CALCULATED = true, ANALYTICS_MARK_DETECTED = true,
		ANALYTICS_MARK_ESTIMATED = true, ANALYTICS_PCT_WHOLE = true, EXPORT_BUTTON = true, EXPORT_FORMAT_CSV = true,
		EXPORT_FORMAT_TEXT = true, EXPORT_TITLE = true, EXPORT_TITLE_TEXT = true, FOCUS_PULL = true,
		FOCUS_PULL_ONLY = true, FOCUS_SOURCE_BOSS = true, FOCUS_SOURCE_FOCUS = true, FOCUS_UNKNOWN_MARK = true,
		MARK_COACH = true, MARK_DOWN = true, MARK_DPS = true, MARK_FLAT = true, MARK_HEALER = true, MARK_HOLDER = true,
		MARK_PREDICT = true, MARK_TANK = true, MARK_UP = true, MODULE_DEMO = true, MON_CLASS_BOSS = true, MON_DASH = true,
		MON_TANK = true, MON_TIME = true, PAGE_ABOUT = true, PALETTE_STANDARD = true, PLATES_TITLE = true,
		PLATE_LEVEL_SKULL = true, PLATE_UNKNOWN_MARK = true, PLATE_WHY_SECRET = true, REPLAY_SPEED_ITEM = true,
		REPLAY_TIME = true, REPLAY_TITLE = true, REPORTS_KB = true, REPORTS_MB = true, REPORTS_MB_WHOLE = true,
		REPORTS_TIP_LINE = true, REPORT_ALERT_AGGRO = true, REPORT_ALERT_KIND = true, REPORT_SECONDS = true,
		REPORT_TANK_CHANGE = true, REPORT_WITH_POINTS = true, ROLE_TANK = true, SET_COACH = true, SET_FOCUS = true,
		SET_FONT = true, SET_HERTZ = true, SET_MONITOR = true, SET_PERCENT = true, SET_SECONDS = true, TAB_MONITOR = true,
		THEME_AURORA = true, THEME_NEBULA = true, THEME_WARDEN = true, TIMELINE_GROUP = true, TIMELINE_PERCENT = true,
		TIMELINE_STATE = true, TIMELINE_WITH = true, TIP_TAGGED = true, UNIT_RAID = true, WINDOW_TITLE = true,
		WINDOW_TITLE_COMPACT = true },
	huHU = { UNIT_DISTANCE = true, RANGE_BELOW = true, RANGE_ABOVE = true, RANGE_BETWEEN = true, 
		VIGIL_TITLE = true, CMD_VW_PART = true, ADDON_TITLE = true, AGGROLOST_MARGIN = true, AGGROLOST_PAIR = true, AGGROLOST_ROW_TREND = true,
		AGGROLOST_STATES = true, AGGROLOST_STATE_PCT = true, AGGROLOST_TANK = true, ANALYTICS_AGG_DATED = true,
		ANALYTICS_AGG_PART = true, ANALYTICS_APPROX = true, ANALYTICS_ENEMY_CLASS = true, ANALYTICS_GROUP_RAID = true,
		ANALYTICS_HEADER = true, ANALYTICS_PCT_WHOLE = true, EXPORT_FORMAT_CSV = true, EXPORT_TITLE_TEXT = true,
		FOCUS_PULL = true, FOCUS_PULL_ONLY = true, FOCUS_PULL_TREND_NONE = true, FOCUS_SOURCE_BOSS = true,
		FOCUS_SOURCE_FOCUS = true, FOCUS_UNKNOWN_MARK = true, MARK_COACH = true, MARK_DOWN = true, MARK_DPS = true,
		MARK_FLAT = true, MARK_HEALER = true, MARK_HOLDER = true, MARK_PREDICT = true, MARK_TANK = true, MARK_UP = true,
		MON_CLASS_BOSS = true, MON_DASH = true, MON_TANK = true, MON_TIME = true, PAGE_ABOUT = true, PLATES_TITLE = true,
		PLATE_LEVEL_SKULL = true, PLATE_UNKNOWN_MARK = true, REPLAY_SPEED_ITEM = true, REPLAY_TIME = true,
		REPLAY_TITLE = true, REPORTS_KB = true, REPORTS_MB = true, REPORTS_MB_WHOLE = true, REPORTS_TIP_LINE = true,
		REPORT_ALERT_AGGRO = true, REPORT_ALERT_KIND = true, REPORT_TANK_CHANGE = true, REPORT_WITH_POINTS = true,
		ROLE_TANK = true, SET_COACH = true, SET_FOCUS = true, SET_HERTZ = true, SET_MONITOR = true, SET_PERCENT = true,
		TAB_MONITOR = true, THEME_AURORA = true, THEME_NEBULA = true, THEME_WARDEN = true, TIMELINE_GROUP = true,
		TIMELINE_PERCENT = true, TIMELINE_STATE = true, TIMELINE_WITH = true, TIP_TAGGED = true, TIP_TREND = true,
		UNIT_RAID = true, WINDOW_TITLE = true, WINDOW_TITLE_COMPACT = true },
	trTR = { UNIT_DISTANCE = true, RANGE_BELOW = true, RANGE_ABOVE = true, RANGE_BETWEEN = true, 
		VIGIL_TITLE = true, CMD_VW_PART = true, ADDON_TITLE = true, AGGROLOST_MARGIN = true, AGGROLOST_PAIR = true, AGGROLOST_STATES = true,
		AGGROLOST_STATE_PCT = true, AGGROLOST_TANK = true, ANALYTICS_AGG_DATED = true, ANALYTICS_AGG_PART = true,
		ANALYTICS_APPROX = true, ANALYTICS_ENEMY_CLASS = true, ANALYTICS_GROUP_RAID = true, ANALYTICS_HEADER = true,
		ANALYTICS_PCT_WHOLE = true, EXPORT_FORMAT_CSV = true, EXPORT_TITLE_TEXT = true, FOCUS_PULL = true,
		FOCUS_PULL_ONLY = true, FOCUS_SOURCE_BOSS = true, FOCUS_SOURCE_FOCUS = true, FOCUS_UNKNOWN_MARK = true,
		MARK_COACH = true, MARK_DOWN = true, MARK_DPS = true, MARK_FLAT = true, MARK_HOLDER = true, MARK_PREDICT = true,
		MARK_TANK = true, MARK_UP = true, MODULE_DEMO = true, MON_CLASS_BOSS = true, MON_DASH = true, MON_TANK = true,
		MON_TIME = true, PLATES_TITLE = true, PLATE_LEVEL_SKULL = true, PLATE_UNKNOWN_MARK = true, REPLAY_SPEED_ITEM = true,
		REPLAY_TIME = true, REPLAY_TITLE = true, REPORTS_KB = true, REPORTS_MB = true, REPORTS_MB_WHOLE = true,
		REPORTS_TIP_LINE = true, REPORT_ALERT_AGGRO = true, REPORT_ALERT_KIND = true, REPORT_TANK_CHANGE = true,
		REPORT_WITH_POINTS = true, ROLE_TANK = true, SET_COACH = true, SET_FOCUS = true, SET_HERTZ = true,
		SET_PERCENT = true, SORT_RISK = true, THEME_AURORA = true, THEME_NEBULA = true, THEME_WARDEN = true,
		TIMELINE_GROUP = true, TIMELINE_PERCENT = true, TIMELINE_STATE = true, TIMELINE_WITH = true, TIP_TAGGED = true,
		UNIT_RAID = true, WINDOW_TITLE = true, WINDOW_TITLE_COMPACT = true },
	-- M19.8: names, symbols, numbers and the words these languages share with English (Tank, Trend, Boss, Median…);
	-- Danish and Norwegian say Hammer and Rose too
	nlNL = { UNIT_DISTANCE = true, RANGE_BELOW = true, RANGE_ABOVE = true, RANGE_BETWEEN = true, 
		VIGIL_TITLE = true, CMD_VW_PART = true, ABOUT_CREDITS = true, ABOUT_LINKS = true, ADDON_TITLE = true, AGGROLOST_MARGIN = true,
		AGGROLOST_PAIR = true, AGGROLOST_ROW_TREND = true, AGGROLOST_STATES = true, AGGROLOST_STATE_PCT = true,
		AGGROLOST_TANK = true, ANALYTICS_AGG_DATED = true, ANALYTICS_AGG_PART = true, ANALYTICS_APPROX = true,
		ANALYTICS_ENEMY_CLASS = true, ANALYTICS_GROUP_RAID = true, ANALYTICS_HEADER = true, ANALYTICS_PAGE = true,
		ANALYTICS_PCT_WHOLE = true, ANALYTICS_TIP_BASIS = true, EXPORT_FILTERS = true, EXPORT_FORMAT_CSV = true,
		EXPORT_TITLE_TEXT = true, FOCUS_PULL = true, FOCUS_PULL_ONLY = true, FOCUS_PULL_TREND_NONE = true,
		FOCUS_SOURCE_BOSS = true, FOCUS_SOURCE_FOCUS = true, FOCUS_UNKNOWN_MARK = true, HEATMAP_TITLE = true,
		MARK_COACH = true, MARK_DOWN = true, MARK_DPS = true, MARK_FLAT = true, MARK_HEALER = true, MARK_HOLDER = true,
		MARK_PREDICT = true, MARK_TANK = true, MARK_UP = true, MODULE_DEMO = true, MODULE_LIVE = true,
		MON_CLASS_BOSS = true, MON_CLASS_ELITE = true, MON_DASH = true, MON_TANK = true, MON_TIME = true,
		PAGE_ABOUT = true, PLATES_LEVEL = true, PLATES_TITLE = true, PLATE_LEVEL_SKULL = true,
		PLATE_UNKNOWN_MARK = true, REPLAY_DETAILS = true, REPLAY_SPEED_ITEM = true, REPLAY_TIME = true,
		REPLAY_TITLE = true, REPORTS_KB = true, REPORTS_MB = true, REPORTS_MB_WHOLE = true, REPORTS_REPLAY = true,
		REPORTS_TIP_LINE = true, REPORT_ALERT_AGGRO = true, REPORT_ALERT_KIND = true, REPORT_PULLS = true,
		REPORT_SECONDS = true, REPORT_TANK_CHANGE = true, REPORT_WITH_POINTS = true, ROLE_TANK = true, SET_COACH = true,
		SET_FOCUS = true, SET_HERTZ = true, SET_MONITOR = true, SET_PERCENT = true, SET_SECONDS = true,
		SORT_RELATIVE = true, STRIP_BASIS_ONLY = true, TAB_MONITOR = true, THEME_AURORA = true, THEME_NEBULA = true,
		THEME_WARDEN = true, TIMELINE_GROUP = true, TIMELINE_PERCENT = true, TIMELINE_STATE = true,
		TIMELINE_WITH = true, TIP_TAGGED = true, TIP_TREND = true, UNIT_RAID = true, WINDOW_TITLE = true,
		WINDOW_TITLE_COMPACT = true, WINDOW_TITLE_MOBS = true },
	svSE = { SCHOOL_FROST = true, UNIT_DISTANCE = true, RANGE_BELOW = true, RANGE_ABOVE = true, RANGE_BETWEEN = true, 
		VIGIL_TITLE = true, CMD_VW_PART = true, ADDON_TITLE = true, AGGROLOST_MARGIN = true, AGGROLOST_PAIR = true, AGGROLOST_ROW_TREND = true,
		AGGROLOST_STATES = true, AGGROLOST_STATE_PCT = true, AGGROLOST_TANK = true, ANALYTICS_AGG_DATED = true,
		ANALYTICS_AGG_MEDIAN = true, ANALYTICS_AGG_PART = true, ANALYTICS_APPROX = true, ANALYTICS_COL_RISK = true,
		ANALYTICS_CONTEXT_MEDIAN = true, ANALYTICS_ENEMY_CLASS = true, ANALYTICS_GROUP_RAID = true,
		ANALYTICS_HEADER = true, ANALYTICS_PCT_WHOLE = true, EXPORT_FORMAT_CSV = true, EXPORT_FORMAT_TEXT = true,
		EXPORT_TITLE = true, EXPORT_TITLE_TEXT = true, FOCUS_PULL = true, FOCUS_PULL_ONLY = true,
		FOCUS_PULL_TREND_NONE = true, FOCUS_SOURCE_BOSS = true, FOCUS_UNKNOWN_MARK = true, MARK_COACH = true,
		MARK_DOWN = true, MARK_DPS = true, MARK_FLAT = true, MARK_HEALER = true, MARK_HOLDER = true,
		MARK_PREDICT = true, MARK_TANK = true, MARK_UP = true, MODULE_DEMO = true, MODULE_LIVE = true,
		MON_CLASS_BOSS = true, MON_DASH = true, MON_TANK = true, MON_TIME = true, PAGE_ABOUT = true,
		PALETTE_STANDARD = true, PLATES_TITLE = true, PLATE_LEVEL_SKULL = true, PLATE_UNKNOWN_MARK = true,
		REPLAY_SPEED_ITEM = true, REPLAY_TIME = true, REPLAY_TITLE = true, REPORTS_KB = true, REPORTS_MB = true,
		REPORTS_MB_WHOLE = true, REPORTS_TIP_LINE = true, REPORT_ALERT_AGGRO = true, REPORT_ALERT_KIND = true,
		REPORT_PULLS = true, REPORT_SECONDS = true, REPORT_TANK_CHANGE = true, REPORT_WITH_POINTS = true,
		ROLE_TANK = true, SET_COACH = true, SET_FOCUS = true, SET_HERTZ = true, SET_MONITOR = true, SET_PERCENT = true,
		SET_SECONDS = true, SORT_RISK = true, TAB_MONITOR = true, THEME_AURORA = true, THEME_NEBULA = true,
		THEME_WARDEN = true, TIMELINE_GROUP = true, TIMELINE_PERCENT = true, TIMELINE_STATE = true,
		TIMELINE_WITH = true, TIP_TAGGED = true, TIP_TREND = true, TOOLTIP_VERSION = true, UNIT_RAID = true,
		VIEW_PART_AUTO = true, WINDOW_TITLE = true, WINDOW_TITLE_COMPACT = true, WINDOW_TITLE_MOBS = true },
	daDK = { SCHOOL_FROST = true, UNIT_DISTANCE = true, RANGE_BELOW = true, RANGE_ABOVE = true, RANGE_BETWEEN = true, 
		VIGIL_TITLE = true, CMD_VW_PART = true, ABOUT_LINKS = true, ADDON_TITLE = true, AGGROLOST_MARGIN = true, AGGROLOST_PAIR = true,
		AGGROLOST_STATES = true, AGGROLOST_STATE_PCT = true, AGGROLOST_TANK = true, ANALYTICS_AGG_DATED = true,
		ANALYTICS_AGG_MEDIAN = true, ANALYTICS_AGG_PART = true, ANALYTICS_APPROX = true,
		ANALYTICS_CONTEXT_MEDIAN = true, ANALYTICS_ENEMY_CLASS = true, ANALYTICS_GROUP_RAID = true,
		ANALYTICS_HEADER = true, ANALYTICS_PCT_WHOLE = true, CALL_ICON_HAMMER = true, CALL_ICON_ROSE = true,
		EXPORT_FORMAT_CSV = true, EXPORT_TITLE_TEXT = true, FOCUS_PULL = true, FOCUS_PULL_ONLY = true,
		FOCUS_SOURCE_BOSS = true, FOCUS_TIP_MARGIN = true, FOCUS_UNKNOWN_MARK = true, MARK_COACH = true,
		MARK_DOWN = true, MARK_DPS = true, MARK_FLAT = true, MARK_HEALER = true, MARK_HOLDER = true,
		MARK_PREDICT = true, MARK_TANK = true, MARK_UP = true, MODULE_DEMO = true, MODULE_LIVE = true,
		MON_CLASS_BOSS = true, MON_CLASS_ELITE = true, MON_DASH = true, MON_MARGIN = true, MON_TANK = true,
		MON_TIME = true, PAGE_ABOUT = true, PALETTE_STANDARD = true, PLATES_TITLE = true, PLATE_LEVEL_SKULL = true,
		PLATE_UNKNOWN_MARK = true, REPLAY_SPEED_ITEM = true, REPLAY_TIME = true, REPLAY_TITLE = true, REPORTS_KB = true,
		REPORTS_MB = true, REPORTS_MB_WHOLE = true, REPORTS_TIP_LINE = true, REPORT_ALERT_AGGRO = true,
		REPORT_ALERT_KIND = true, REPORT_ALERT_MARGIN = true, REPORT_ENDED_LOGIN = true, REPORT_PULLS = true,
		REPORT_SECONDS = true, REPORT_TANK_CHANGE = true, REPORT_WITH_POINTS = true, ROLE_TANK = true, SET_COACH = true,
		SET_FOCUS = true, SET_HERTZ = true, SET_MONITOR = true, SET_PERCENT = true, SET_SECONDS = true,
		TAB_MONITOR = true, THEME_AURORA = true, THEME_NEBULA = true, THEME_WARDEN = true, TIMELINE_GROUP = true,
		TIMELINE_PERCENT = true, TIMELINE_STATE = true, TIMELINE_WITH = true, TIP_MARGIN = true, TIP_TAGGED = true,
		TOOLTIP_VERSION = true, UNIT_RAID = true, VIEW_PART_AUTO = true, WINDOW_TITLE = true,
		WINDOW_TITLE_COMPACT = true, WINDOW_TITLE_MOBS = true },
	nbNO = { SCHOOL_FROST = true, UNIT_DISTANCE = true, RANGE_BELOW = true, RANGE_ABOVE = true, RANGE_BETWEEN = true, 
		VIGIL_TITLE = true, CMD_VW_PART = true, ADDON_TITLE = true, AGGROLOST_MARGIN = true, AGGROLOST_PAIR = true, AGGROLOST_ROW_TREND = true,
		AGGROLOST_STATES = true, AGGROLOST_STATE_PCT = true, AGGROLOST_TANK = true, ANALYTICS_AGG_DATED = true,
		ANALYTICS_AGG_MEDIAN = true, ANALYTICS_AGG_PART = true, ANALYTICS_APPROX = true,
		ANALYTICS_CONTEXT_MEDIAN = true, ANALYTICS_ENEMY_CLASS = true, ANALYTICS_GROUP_RAID = true,
		ANALYTICS_HEADER = true, ANALYTICS_PCT_WHOLE = true, CALL_ICON_HAMMER = true, CALL_ICON_ROSE = true,
		EXPORT_FORMAT_CSV = true, EXPORT_TITLE_TEXT = true, FOCUS_PULL = true, FOCUS_PULL_ONLY = true,
		FOCUS_PULL_TREND_NONE = true, FOCUS_SOURCE_BOSS = true, FOCUS_TIP_MARGIN = true, FOCUS_UNKNOWN_MARK = true,
		MARK_COACH = true, MARK_DOWN = true, MARK_DPS = true, MARK_FLAT = true, MARK_HEALER = true, MARK_HOLDER = true,
		MARK_PREDICT = true, MARK_TANK = true, MARK_UP = true, MODULE_DEMO = true, MODULE_LIVE = true,
		MON_CLASS_BOSS = true, MON_CLASS_ELITE = true, MON_DASH = true, MON_MARGIN = true, MON_TANK = true,
		MON_TIME = true, PAGE_ABOUT = true, PALETTE_STANDARD = true, PLATES_TITLE = true, PLATE_LEVEL_SKULL = true,
		PLATE_UNKNOWN_MARK = true, REPLAY_SPEED_ITEM = true, REPLAY_TIME = true, REPLAY_TITLE = true, REPORTS_KB = true,
		REPORTS_MB = true, REPORTS_MB_WHOLE = true, REPORTS_TIP_LINE = true, REPORT_ALERT_AGGRO = true,
		REPORT_ALERT_KIND = true, REPORT_ALERT_MARGIN = true, REPORT_PULLS = true, REPORT_SECONDS = true,
		REPORT_TANK_CHANGE = true, REPORT_WITH_POINTS = true, ROLE_TANK = true, SET_COACH = true, SET_FOCUS = true,
		SET_HERTZ = true, SET_MONITOR = true, SET_PERCENT = true, SET_SECONDS = true, TAB_MONITOR = true,
		THEME_AURORA = true, THEME_NEBULA = true, THEME_WARDEN = true, TIMELINE_GROUP = true, TIMELINE_PERCENT = true,
		TIMELINE_STATE = true, TIMELINE_WITH = true, TIP_MARGIN = true, TIP_TAGGED = true, TIP_TREND = true,
		UNIT_RAID = true, VIEW_PART_AUTO = true, WINDOW_TITLE = true, WINDOW_TITLE_COMPACT = true,
		WINDOW_TITLE_MOBS = true },
	fiFI = { UNIT_DISTANCE = true, RANGE_BELOW = true, RANGE_ABOVE = true, RANGE_BETWEEN = true, 
		VIGIL_TITLE = true, CMD_VW_PART = true, ADDON_TITLE = true, AGGROLOST_MARGIN = true, AGGROLOST_PAIR = true, AGGROLOST_STATES = true,
		AGGROLOST_STATE_PCT = true, ANALYTICS_AGG_DATED = true, ANALYTICS_AGG_PART = true, ANALYTICS_APPROX = true,
		ANALYTICS_ENEMY_CLASS = true, ANALYTICS_HEADER = true, ANALYTICS_PCT_WHOLE = true, EXPORT_FORMAT_CSV = true,
		EXPORT_TITLE_TEXT = true, FOCUS_PULL = true, FOCUS_PULL_ONLY = true, FOCUS_UNKNOWN_MARK = true,
		MARK_COACH = true, MARK_DOWN = true, MARK_DPS = true, MARK_FLAT = true, MARK_HEALER = true, MARK_HOLDER = true,
		MARK_PREDICT = true, MARK_UP = true, MODULE_DEMO = true, MON_DASH = true, MON_TIME = true, PLATES_TITLE = true,
		PLATE_LEVEL_SKULL = true, PLATE_UNKNOWN_MARK = true, REPLAY_SPEED_ITEM = true, REPLAY_TIME = true,
		REPLAY_TITLE = true, REPORTS_TIP_LINE = true, REPORT_ALERT_AGGRO = true, REPORT_ALERT_KIND = true,
		REPORT_SECONDS = true, REPORT_TANK_CHANGE = true, REPORT_WITH_POINTS = true, SET_COACH = true, SET_FOCUS = true,
		SET_HERTZ = true, SET_SECONDS = true, THEME_AURORA = true, THEME_NEBULA = true, THEME_WARDEN = true,
		TIMELINE_GROUP = true, TIMELINE_PERCENT = true, TIMELINE_STATE = true, TIMELINE_WITH = true, TIP_TAGGED = true,
		WINDOW_TITLE = true, WINDOW_TITLE_COMPACT = true },
}
-- M22.4: the unknown distance of a group member is the mark *?* in every language.
for _, same in pairs(SAME) do same.VIGIL_GROUP_UNKNOWN = true end
-- fix group-distance-place: *Position* is the same word in German and French
SAME.deDE.VIGIL_GROUP_PLACE, SAME.frFR.VIGIL_GROUP_PLACE = true, true
-- M24.3: the two pieces of the crowd control message joined by a comma, full-width in Chinese, an ideographic one in Japanese
for code, same in pairs(SAME) do if code ~= "zhCN" and code ~= "zhTW" and code ~= "jaJP" then same.CC_SAY_SEP = true end end

-- M23.3: the names of the Features page that stay as they are or are the word of the language too: *Threat Replay* is the
-- name of the feature in every language (the glossary), *Analytics*, *Export* and *Optional · %s* are the same word in some.
local FEATURE_SAME = { itIT = { "FEATURE_ANALYTICS" }, csCZ = { "FEATURE_EXPORT" },
	deDE = { "FEATURE_OPTIONAL", "FEATURE_ANALYTICS", "FEATURE_EXPORT" }, esES = { "FEATURE_ANALYTICS" },
	frFR = { "FEATURE_ANALYTICS", "FEATURE_EXPORT" }, ptBR = { "FEATURE_ANALYTICS" }, roRO = { "FEATURE_EXPORT" } }
for code, same in pairs(SAME) do
	if code ~= "itIT" then same.FEATURE_REPLAY = true end
	for _, key in ipairs(FEATURE_SAME[code] or {}) do same[key] = true end
end

-- The checks, as functions that return a list of problems: the group at the end proves they find them. -----------
local function sortedKeys(t)
	local out = {}
	for k in pairs(t) do out[#out + 1] = tostring(k) end
	table.sort(out)
	return out
end

-- "%d of %s" -> "%d %s", in order (a literal %% is not a placeholder).
local function placeholders(s)
	local out = {}
	for p in s:gsub("%%%%", ""):gmatch("%%[%-%+ #0]*%d*%.?%d*[cdiouxXeEfgGqs]") do out[#out + 1] = p end
	return table.concat(out, " ")
end

-- The colour, texture, link and line-break codes of the client, in order.
local function codes(s)
	local out = {}
	for c in s:gmatch("|[cCrTtHhnAa]") do out[#out + 1] = c:lower() end
	for _ in s:gmatch("\n") do out[#out + 1] = "newline" end
	return table.concat(out, " ")
end

-- Every string of one table: an upper-case key, a non-empty text with no space at either end.
-- ASCII blanks only: with the host's locale %s also matches byte 0xA0, the second byte of "à" in UTF-8.
local BLANK = "[ \t\r\n\f\v]"

local function badStrings(name, strings)
	local problems = {}
	for _, key in ipairs(sortedKeys(strings)) do
		local text = strings[key]
		if not key:match("^[A-Z][A-Z0-9_]*$") then problems[#problems + 1] = name .. ": bad key " .. key end
		if type(text) ~= "string" then
			problems[#problems + 1] = name .. ": " .. key .. " is not a string"
		elseif text:match("^" .. BLANK .. "*$") then
			problems[#problems + 1] = name .. ": " .. key .. " is empty"
		elseif text:find("^" .. BLANK) or text:find(BLANK .. "$") then
			problems[#problems + 1] = name .. ": " .. key .. " has a space at an end"
		end
	end
	return problems
end

-- A translation against English. `partial`: it may lack keys and keep English words.
local function differences(name, base, other, same, partial)
	local problems = {}
	local function add(text) problems[#problems + 1] = name .. ": " .. text end
	for _, key in ipairs(sortedKeys(base)) do
		local en, text = base[key], other[key]
		if text == nil then
			if not partial then add(key .. " is missing") end
		elseif type(en) == "string" and type(text) == "string" then
			if placeholders(text) ~= placeholders(en) then add(key .. " has other placeholders than English") end
			if codes(text) ~= codes(en) then add(key .. " has other codes than English") end
			if not partial and text == en and not (same and same[key]) then add(key .. " is identical to English") end
		end
	end
	for _, key in ipairs(sortedKeys(other)) do
		if base[key] == nil then add(key .. " is not an English key") end
	end
	for _, key in ipairs(sortedKeys(same or {})) do
		if base[key] == nil then
			add("the intended identical list names " .. key .. ", which does not exist")
		elseif other[key] ~= base[key] then
			add("the intended identical list names " .. key .. ", which is translated")
		end
	end
	return problems
end

-- The keys a source reads: L["KEY"], L.KEY, ns.L.KEY and labelKey = "KEY"; comments do not count.
local function usedKeys(source)
	local keys = {}
	for line in (source .. "\n"):gmatch("(.-)\n") do
		local code = line:gsub("%-%-.*$", "")
		code = " " .. code
		for key in code:gmatch("[^%w_]L%[%s*\"([%w_]+)\"%s*%]") do keys[key] = true end
		for key in code:gmatch("[^%w_]L%[%s*'([%w_]+)'%s*%]") do keys[key] = true end
		for key in code:gmatch("[^%w_]L%.([A-Z][A-Z0-9_]*)") do keys[key] = true end
		for key in code:gmatch("labelKey%s*=%s*\"([%w_]+)\"") do keys[key] = true end
	end
	return sortedKeys(keys)
end

-- The tests ------------------------------------------------------------------------------------------------------
-- every language whole: after the login only English and the active one are built (SPEC-08 LOC-11)
local function strings(code) Mock.WholeLocales() return AzerothThreatwarden.Locale.Strings(code) end

-- The language codes of the files of Locales/ the TOC loads.
local function languages()
	local out = {}
	for _, name in ipairs(Mock.loadedFiles) do
		local code = name:match("^" .. ADDON .. "Locales/(%a+)%.lua$")
		if code then out[#out + 1] = code end
	end
	table.sort(out)
	return out
end

describe("the language tables (ADR 0009 rule 3)", function()
	it("include English and Italian, each registered under its file name", function()
		local codes_ = languages()
		contains(codes_, "enUS")
		contains(codes_, "itIT")
		for _, code in ipairs(codes_) do notNil(strings(code), code .. " is registered") end
	end)

	it("hold only non-empty strings under upper-case keys, with no stray space", function()
		for _, code in ipairs(languages()) do
			deepEq(badStrings(code, strings(code)), {})
		end
		truthy(#sortedKeys(strings("enUS")) >= 3, "the table was really read")
	end)

	it("have the keys, placeholders and codes of English; the complete ones lack nothing, translated", function()
		for _, code in ipairs(languages()) do
			if code ~= "enUS" then
				-- the intended identical list belongs to the complete file (a translator's partial deDE has none)
				local same = complete(code) and SAME[code] or nil
				deepEq(differences(code, strings("enUS"), strings(code), same, not complete(code)), {})
			end
		end
	end)

	it("format with sample arguments", function()
		for _, code in ipairs(languages()) do
			for key, text in pairs(strings(code)) do
				local args = {}
				for p in text:gsub("%%%%", ""):gmatch("%%[%-%+ #0]*%d*%.?%d*([cdiouxXeEfgGqs])") do
					args[#args + 1] = (p == "s" or p == "q") and "x" or 7
				end
				local ok, err = pcall(string.format, text, unpack(args))
				truthy(ok, code .. " " .. key .. " does not format: " .. tostring(err))
			end
		end
	end)

	it("hold every key the code reads (a missing one would show the key itself)", function()
		local en, missing, seen, reports = strings("enUS"), {}, 0, 0
		truthy(Mock.ns.ReportsDoor.Load())   -- the files of the reports are read too (ADR 0043)
		for _, name in ipairs(Mock.loadedFiles) do
			local ofReports = name:find("^AzerothThreatwarden_Reports/") ~= nil
			if ofReports and not name:find("/Locales/", 1, true) then reports = reports + 1 end
			if (ofReports or name:find("^" .. ADDON)) and not name:find("/Libs/", 1, true) and not name:find("/Locales/", 1, true) then
				local source = Mock.ReadSource(name)
				if source then
					for _, key in ipairs(usedKeys(source)) do
						seen = seen + 1
						if en[key] == nil then missing[#missing + 1] = name .. ": " .. key end
					end
				end
			end
		end
		truthy(seen >= 3, "the sources were really scanned")
		eq(reports, 15, "Module.lua and the fourteen files of the reports")
		deepEq(missing, {})
	end)

	it("were asked for no missing key while the addon loaded", function()
		deepEq(AzerothThreatwarden.Locale.MissingKeys(), {})
	end)

	it("name themselves in LANGUAGE_NAME (LOC-01), and in English in LANGUAGE_NAME_EN (M19.2)", function()
		for _, code in ipairs(languages()) do
			notNil(rawget(strings(code), "LANGUAGE_NAME"), code)
			local english = rawget(strings(code), "LANGUAGE_NAME_EN")
			notNil(english, code)
			truthy(not english:find("[\128-\255]"), code .. ": the English name is written in ASCII letters")
		end
		eq(strings("itIT").LANGUAGE_NAME_EN, "Italian")
	end)

	it("say who wrote them (LANGUAGE_REVIEW, SPEC-08 LOC-08): English the source, Italian reviewed (SPEC-09 Q114)", function()
		local L_ = AzerothThreatwarden.Locale
		for _, code in ipairs(languages()) do
			local review = rawget(strings(code), "LANGUAGE_REVIEW")
			truthy(L_.REVIEWS[review or ""], code .. ": " .. tostring(review))
			eq(review == "source", code == "enUS", code .. ": only English is the source")
			eq(L_.Review(code), review)
		end
		eq(L_.Review("itIT"), "reviewed")
		L_.Register("xxXX", { LANGUAGE_REVIEW = "done" })
		eq(L_.Review("xxXX"), nil, "a wrong mark is no mark")
		eq(L_.Review("yyYY"), nil, "a language without a file has none")
	end)

	it("hold every key when an AI wrote them (a machine file is complete, LOC-08)", function()
		for _, code in ipairs(languages()) do
			if rawget(strings(code), "LANGUAGE_REVIEW") == "machine" then
				deepEq(differences(code, strings("enUS"), strings(code), SAME[code], false), {})
			end
		end
		-- the rule itself: a machine file that lacks a key is found, a translator's partial file is not
		local en = { LANGUAGE_REVIEW = "source", HELLO = "Hello", BYE = "Bye" }
		eq(#differences("xx", en, { LANGUAGE_REVIEW = "machine", HELLO = "Hallo" }, nil, false), 1)
		eq(#differences("xx", en, { LANGUAGE_REVIEW = "reviewed", HELLO = "Hallo" }, nil, true), 0)
	end)

	it("hold the Notes of the TOC in English and in each complete language", function()
		notNil(C_AddOns.GetAddOnMetadata("AzerothThreatwarden", "Notes"))
		-- M19.4: a machine file is complete too, its TOC Notes included (a translator's partial file needs none)
		for _, code in ipairs(languages()) do
			if code ~= "enUS" and complete(code) then
				notNil(C_AddOns.GetAddOnMetadata("AzerothThreatwarden", "Notes-" .. code), code)
			end
		end
		for code in pairs(COMPLETE) do
			notNil(C_AddOns.GetAddOnMetadata("AzerothThreatwarden", "Notes-" .. code), code)
		end
	end)
end)

describe("an Italian client", function()
	before_boot(function(M) M.player.locale = "itIT" end)

	it("answers in Italian without a Lua error", function()
		eq(AzerothThreatwarden.Locale.Active(), "itIT")
		AzerothThreatwarden_OnAddonCompartmentClick()
		AzerothThreatwarden_OnAddonCompartmentEnter("AzerothThreatwarden")
		contains(AzerothThreatwarden.Widgets.Tooltip.Lines(), "Clic destro: menu")
		Mock.Reload()
		eq(AzerothThreatwarden.Locale.Active(), "itIT")
		eq(#Mock.errors, 0)
	end)
end)

describe("a client in a language with no file", function()
	before_boot(function(M) M.player.locale = "xxXX" end)

	it("answers in English", function()
		eq(AzerothThreatwarden.Locale.Active(), "enUS")
		eq(AzerothThreatwarden.L.COMING_SOON, "This part is coming soon.")
	end)
end)

describe("the checks themselves find", function()
	local en = { ADDON_TITLE = "Name", COUNT = "%d of %s", COLOR = "|cff000000x|r", HELLO = "Hello" }
	local good = { ADDON_TITLE = "Name", COUNT = "%d di %s", COLOR = "|cff000000y|r", HELLO = "Ciao" }
	local same = { ADDON_TITLE = true }

	local function with(key, value)
		local t = {}
		for k, v in pairs(good) do t[k] = v end
		t[key] = value
		return t
	end

	local function found(other, text, list)
		local problems = differences("xx", en, other, list or same)
		eq(#problems, 1, table.concat(problems, "; "))
		contains(problems[1], text)
	end

	it("nothing in a good table", function()
		deepEq(differences("xx", en, good, same), {})
		deepEq(badStrings("xx", good), {})
	end)

	it("a key that exists in one table only", function()
		found(with("HELLO", nil), "HELLO is missing")
		found(with("EXTRA", "Extra"), "EXTRA is not an English key")
	end)

	it("in a partial language, what is wrong but not what is missing or still English", function()
		deepEq(differences("xx", en, { HELLO = "Hello" }, nil, true), {})
		eq(#differences("xx", en, { COUNT = "%s di %d", EXTRA = "x" }, nil, true), 2)
	end)

	it("placeholders that differ in kind, order or number", function()
		found(with("COUNT", "%s di %s"), "COUNT has other placeholders")
		found(with("COUNT", "%s di %d"), "COUNT has other placeholders")
		found(with("COUNT", "%d di"), "COUNT has other placeholders")
	end)

	it("a lost colour code", function()
		found(with("COLOR", "y"), "COLOR has other codes")
	end)

	it("an untranslated string, and a stale or useless entry of the intended list", function()
		found(with("HELLO", "Hello"), "HELLO is identical to English")
		found(good, "GONE, which does not exist", { ADDON_TITLE = true, GONE = true })
		found(good, "HELLO, which is translated", { ADDON_TITLE = true, HELLO = true })
	end)

	it("empty strings, stray spaces and bad keys", function()
		local problems = badStrings("xx", { A = "", B = "  ", C = "end ", D = "unit\195\160", lower = "x" })
		eq(#problems, 4, table.concat(problems, "; "))
	end)

	it("the keys a source reads, and not those of comments or of other tables", function()
		deepEq(usedKeys([[
print(L["ONE"], L.TWO, ns.L["THREE"], L['FOUR'])
local tab = { labelKey = "FIVE" }
-- L["COMMENT"]
local x = URL["NOT"] .. XL.NEITHER
]]), { "FIVE", "FOUR", "ONE", "THREE", "TWO" })
	end)
end)

-- Memory (SPEC-08 LOC-11, SPEC-09 Q124): only English and the active language are built; every other file keeps the
-- marks the Language card reads, so the addon weighs the same however many languages ship.
describe("only the chosen language is built (LOC-11)", function()
	local function Locale() return AzerothThreatwarden.Locale end
	local function onlyMarks(code)
		local kept = 0
		for key in pairs(Locale().Strings(code)) do
			contains(Locale().HEADER, key, code .. " " .. key)
			kept = kept + 1
		end
		return kept
	end

	it("on an English client: English whole, Italian only its name and marks", function()
		eq(Locale().Active(), "enUS")
		notNil(rawget(Locale().Strings("enUS"), "WINDOW_CLOSE"))
		eq(onlyMarks("itIT"), #Locale().HEADER)
		eq(Locale().Name("itIT"), "Italiano")
		eq(Locale().Text("itIT", "LANGUAGE_NAME_EN"), "Italian")
		eq(Locale().Text("itIT", "WINDOW_CLOSE"), "Close", "a key not built reads as English")
	end)

	it("the texts of the reports join the built languages when their folder is loaded, and no other (ADR 0043)", function()
		isNil(rawget(Locale().Strings("enUS"), "REPLAY_TITLE"), "not in memory before")
		truthy(Mock.ns.ReportsDoor.Load())
		notNil(rawget(Locale().Strings("enUS"), "REPLAY_TITLE"))
		eq(onlyMarks("itIT"), #Locale().HEADER)
		eq(Locale().Add("itIT", function() error("a language not built is not read") end), false)
		eq(Locale().Add("yyYY", function() return {} end), false, "a language without a file")
		deepEq(Locale().MissingKeys(), {}, "nobody asked for them before")
	end)

	it("reloading the files builds every language and keeps the active one", function()
		Mock.ReloadLocales()
		eq(Locale().Active(), "enUS")
		eq(Locale().Strings("itIT").WINDOW_CLOSE, "Chiudi")
		eq(Locale().Strings("itIT").LANGUAGE_NAME, "Italiano")
		eq(Mock.ns.L.WINDOW_CLOSE, "Close")
	end)

	it("every language of the core has its texts of the reports", function()
		truthy(Mock.ns.ReportsDoor.Load())
		local have = {}
		for _, name in ipairs(Mock.loadedFiles) do
			local code = name:match("^AzerothThreatwarden_Reports/Locales/(%a+)%.lua$")
			if code then have[code] = true end
		end
		for _, code in ipairs(languages()) do
			truthy(have[code] or not complete(code), code)   -- a translator's partial language may have none
		end
	end)

	describe("on an Italian client", function()
		before_boot(function(M) M.player.locale = "itIT" end)
		it("builds Italian and English, every other language only its marks", function()
			eq(Locale().Active(), "itIT")
			eq(Locale().Strings("itIT").WINDOW_CLOSE, "Chiudi")
			notNil(rawget(Locale().Strings("enUS"), "WINDOW_CLOSE"))
			for _, code in ipairs(Locale().Choices()) do
				if code ~= "auto" and code ~= "enUS" and code ~= "itIT" then onlyMarks(code) end
			end
			eq(Mock.ns.L.WINDOW_CLOSE, "Chiudi")
		end)
	end)

	describe("on an Italian client with English chosen", function()
		before_boot(function(M)
			M.player.locale = "itIT"
			M.saved = { AzerothThreatwardenDB = { schema = 1, settings = { language = "enUS" } } }
		end)
		it("lets go of the Italian built while the files loaded", function()
			eq(Locale().Active(), "enUS")
			eq(onlyMarks("itIT"), #Locale().HEADER)
			eq(Mock.ns.L.WINDOW_CLOSE, "Close")
		end)
	end)
end)

describe("the glossary of the call icons (M18.3, SPEC-10 §16.9, SPEC-09 Q102)", function()
	-- the game's words for its eight raid target markers, and the words of the classification icons of the plates
	local TAKEN = {
		enUS = { "star", "circle", "diamond", "triangle", "moon", "square", "cross", "skull", "dragon", "eye", "crown" },
		itIT = { "stella", "cerchio", "diamante", "rombo", "triangolo", "luna", "quadrato", "croce", "teschio", "drago",
			"occhio", "corona" },
		-- M19.4: the same words as the German, French, Spanish and Brazilian clients write them
		deDE = { "stern", "kreis", "diamant", "dreieck", "mond", "quadrat", "kreuz", "totenschädel", "schädel", "drache",
			"auge", "krone" },
		frFR = { "étoile", "cercle", "losange", "diamant", "triangle", "lune", "carré", "croix", "crâne", "dragon", "œil",
			"couronne" },
		esES = { "estrella", "círculo", "diamante", "triángulo", "luna", "cuadrado", "cruz", "calavera", "dragón", "ojo",
			"corona" },
		ptBR = { "estrela", "círculo", "losango", "diamante", "triângulo", "lua", "quadrado", "xis", "cruz", "caveira",
			"dragão", "olho", "coroa" },
		-- M19.5: as the Russian client writes them; Ukrainian, Greek, Vietnamese and Indonesian have no client, so the
		-- plain words of the same shapes
		ruRU = { "звезда", "круг", "ромб", "треугольник", "полумесяц", "луна", "квадрат", "крест", "череп", "дракон",
			"глаз", "корона" },
		ukUA = { "зірка", "коло", "ромб", "трикутник", "місяць", "квадрат", "хрест", "череп", "дракон", "око", "корона" },
		elGR = { "αστέρι", "κύκλος", "διαμάντι", "ρόμβος", "τρίγωνο", "φεγγάρι", "τετράγωνο", "σταυρός", "κρανίο",
			"δράκος", "μάτι", "στέμμα" },
		viVN = { "sao", "ngôi sao", "tròn", "vòng tròn", "kim cương", "tam giác", "trăng", "vuông", "chữ thập",
			"đầu lâu", "rồng", "mắt", "vương miện" },
		idID = { "bintang", "lingkaran", "berlian", "segitiga", "bulan", "persegi", "kotak", "silang", "tengkorak", "naga",
			"mata", "mahkota" },
		-- M19.6: as the Chinese and Korean clients write them; Japanese has no client, so the plain words of the shapes
		zhCN = { "星形", "圆形", "菱形", "三角", "月亮", "方块", "十字", "骷髅", "龙", "眼睛", "王冠" },
		zhTW = { "星星", "圈圈", "菱形", "三角", "月亮", "方塊", "十字", "骷髏", "龍", "眼睛", "王冠" },
		koKR = { "별", "동그라미", "다이아몬드", "세모", "달", "네모", "가위표", "해골", "용", "눈", "왕관" },
		jaJP = { "星", "丸", "円", "ひし形", "ダイヤ", "三角", "月", "四角", "バツ", "十字", "ドクロ", "竜", "ドラゴン", "目",
			"王冠" },
		-- M19.7: Polish, Czech, Romanian, Hungarian and Turkish have no client, so the plain words of the same shapes
		plPL = { "gwiazda", "koło", "romb", "diament", "trójkąt", "księżyc", "kwadrat", "krzyż", "krzyżyk", "czaszka", "smok",
			"oko", "korona" },
		csCZ = { "hvězda", "kruh", "kosočtverec", "diamant", "trojúhelník", "měsíc", "čtverec", "kříž", "lebka", "drak",
			"oko", "koruna" },
		roRO = { "stea", "cerc", "romb", "diamant", "triunghi", "lună", "pătrat", "cruce", "craniu", "dragon", "ochi",
			"coroană" },
		huHU = { "csillag", "kör", "rombusz", "gyémánt", "háromszög", "hold", "négyzet", "kereszt", "koponya", "sárkány",
			"szem", "korona" },
		trTR = { "yıldız", "daire", "elmas", "üçgen", "ay", "hilal", "kare", "çarpı", "haç", "kurukafa", "ejderha", "göz",
			"taç" },
		-- M19.8: Dutch, Swedish, Danish, Norwegian and Finnish have no client, so the plain words of the same shapes
		nlNL = { "ster", "cirkel", "ruit", "diamant", "driehoek", "maan", "vierkant", "kruis", "schedel", "doodshoofd",
			"draak", "oog", "kroon" },
		svSE = { "stjärna", "cirkel", "diamant", "romb", "triangel", "måne", "fyrkant", "kvadrat", "kryss", "kors",
			"dödskalle", "skalle", "drake", "öga", "krona" },
		daDK = { "stjerne", "cirkel", "diamant", "rombe", "trekant", "måne", "firkant", "kvadrat", "kryds", "kors",
			"kranie", "dødningehoved", "drage", "øje", "krone" },
		nbNO = { "stjerne", "sirkel", "diamant", "rombe", "trekant", "måne", "firkant", "kvadrat", "kryss", "kors",
			"hodeskalle", "drage", "øye", "krone" },
		fiFI = { "tähti", "ympyrä", "timantti", "salmiakki", "vinoneliö", "kolmio", "kuu", "neliö", "risti", "pääkallo",
			"kallo", "lohikäärme", "silmä", "kruunu" },
	}

	local function order() return AzerothThreatwarden.CallIcons.ORDER end
	local function word(code, id) return strings(code)["CALL_ICON_" .. id:upper()] end

	-- A word in small letters: ASCII, Cyrillic and Greek capitals (M19.5); string.lower knows none beyond ASCII.
	local function lowerWord(s)
		s = s:gsub("[A-Z]", string.lower)
		s = s:gsub("\208([\128-\175])", function(c)
			local b = c:byte()
			if b < 144 then return "\209" .. string.char(b + 16) end   -- Ѐ-Џ
			if b < 160 then return "\208" .. string.char(b + 32) end   -- А-П
			return "\209" .. string.char(b - 32)                        -- Р-Я
		end)
		s = s:gsub("\210\144", "\210\145")                                -- Ґ
		s = s:gsub("\206([\134-\171])", function(c)
			local b = c:byte()
			if b >= 145 and b <= 159 then return "\206" .. string.char(b + 32) end   -- Α-Ο
			if b >= 160 then return "\207" .. string.char(b - 32) end                -- Π-Ϋ
			if b == 134 then return "\206\172" end                                   -- Ά
			if b >= 136 and b <= 138 then return "\206" .. string.char(b + 37) end   -- Έ Ή Ί
			if b == 140 then return "\207\140" end                                   -- Ό
			if b == 142 or b == 143 then return "\207" .. string.char(b - 1) end     -- Ύ Ώ
			return "\206" .. c
		end)
		-- M19.7: the Latin capitals with an accent: Latin-1 (Ç, Ö, Ü) and Latin Extended-A (Ś, Ł, Č, Ő, Ş, İ)
		s = s:gsub("\195([\128-\158])", function(c)
			local b = c:byte()
			if b == 151 then return "\195" .. c end                                 -- ×
			return "\195" .. string.char(b + 32)
		end)
		s = s:gsub("([\196\197])([\128-\191])", function(lead, c)
			local cp = (lead:byte() - 192) * 64 + c:byte() - 128
			local capital = (cp <= 0x137 and cp % 2 == 0) or (cp >= 0x139 and cp <= 0x148 and cp % 2 == 1)
				or (cp >= 0x14A and cp <= 0x177 and cp % 2 == 0) or (cp >= 0x179 and cp % 2 == 1)
			if cp == 0x130 then return "i" end                                       -- İ
			if not capital then return lead .. c end
			cp = cp + 1
			return string.char(192 + math.floor(cp / 64), 128 + cp % 64)
		end)
		return s
	end

	-- A word of a script without capitals (M19.6): Han, kana or hangul, each character three bytes of UTF-8.
	local function caseless(s) return s:find("^[\227-\237]") ~= nil end
	-- What a distance counts: bytes, or whole characters in a caseless word (a Han character is three bytes).
	local function units(s)
		local out = {}
		if caseless(s) then
			for c in s:gmatch("[\192-\247][\128-\191]*") do out[#out + 1] = c end
		else
			for i = 1, #s do out[i] = s:sub(i, i) end
		end
		return out
	end

	-- how many letters must change to turn one word into the other
	local function distance(a, b)
		a, b = units(a), units(b)
		local row = {}
		for j = 0, #b do row[j] = j end
		for i = 1, #a do
			local diagonal = row[0]
			row[0] = i
			for j = 1, #b do
				local keep = row[j]
				row[j] = math.min(row[j] + 1, row[j - 1] + 1, diagonal + (a[i] == b[j] and 0 or 1))
				diagonal = keep
			end
		end
		return row[#b]
	end

	it("has a name for every icon in every language, and no name without an icon", function()
		for _, code in ipairs(languages()) do
			local n = 0
			for key in pairs(strings(code)) do
				if key:find("^CALL_ICON_") then n = n + 1 end
			end
			if complete(code) or code == "enUS" then
				eq(n, #order(), code)
				for _, id in ipairs(order()) do notNil(word(code, id), code .. " " .. id) end
			end
		end
	end)

	it("is one short word each, none like another, none the word of a marker or a classification", function()
		for code, taken in pairs(TAKEN) do
			-- a language of the list that is only a translator's partial file here keeps the English words it lacks
			if complete(code) or code == "enUS" then
				local seen = {}
				for _, id in ipairs(order()) do
					local name = word(code, id)
					-- one word: a capital, then small letters (a letter beyond ASCII is its UTF-8 bytes, M19.4: "Schlüssel";
					-- M19.5: a Cyrillic or Greek capital first, "Пламя")
					local first = name:match("^[\192-\255][\128-\191]*") or name:sub(1, 1)
					local rest = name:sub(#first + 1)
					if caseless(name) then
						-- M19.6: Han, kana or hangul only, two characters at least, so that two words differ in two
						truthy(name:gsub("[\227-\237][\128-\191][\128-\191]", "") == "" and #units(name) >= 2,
							code .. " " .. name)
					else
						truthy(name:match("^[%a\128-\255]+$") and lowerWord(first) ~= first and #rest > 0
							and lowerWord(rest) == rest, code .. " " .. name)
					end
					-- short: 60 points on a plate at most (the glossary), 6 a letter in the mock (LOC-10)
					truthy(Mock.TextWidth(name) <= 60, code .. " " .. name)
					local lower = lowerWord(name)
					for _, other in ipairs(taken) do ne(lower, other, code) end
					for other in pairs(seen) do
						truthy(distance(lower, other) >= 2, code .. ": " .. lower .. " sounds like " .. other)
					end
					seen[lower] = true
				end
			end
		end
		eq(distance("rose", "rope"), 1, "the check would find a pair that is too close")
		eq(distance("火焰", "火花"), 1, "a Han word is measured in characters")
		eq(distance("ベル", "ホルン"), 2)
		eq(lowerWord("Пламя Ґ Ώμέγα Ψ"), "пламя ґ ώμέγα ψ", "the small letters of Cyrillic and Greek")
		eq(lowerWord("Śnieg Łódź Čáp Őz Şimşek Çekiç İz Ür"), "śnieg łódź čáp őz şimşek çekiç iz ür",
			"the small letters of the accented Latin capitals (M19.7)")
	end)

	it("is written by hand only in the locales", function()
		local found = {}
		truthy(Mock.ns.ReportsDoor.Load())
		for _, file in ipairs(Mock.loadedFiles) do
			if file:find("^AzerothThreatwarden") and not file:find("/Libs/", 1, true)
				and not file:find("/Locales/", 1, true) then
				local source = Mock.ReadSource(file)
				for _, code in ipairs({ "enUS", "itIT" }) do
					for _, id in ipairs(order()) do
						if source and source:find('"' .. word(code, id) .. '"', 1, true) then
							found[#found + 1] = file .. ": " .. word(code, id)
						end
					end
				end
			end
		end
		deepEq(found, {})
	end)

	it("keeps the order and the English names of the probe's P17, so that its exports match the addon", function()
		local list = readFile("tools/probe/AzTw_Probe/Checks_Identity.lua"):match("local ICONS = (%b{})")
		notNil(list)
		local probe, names = {}, {}
		for name in list:gmatch('"(%a+)"') do probe[#probe + 1] = name end
		for _, id in ipairs(order()) do names[#names + 1] = word("enUS", id) end
		deepEq(probe, names)
	end)
end)

describe("the unit of the distances (M21.3, SPEC-11 §2.4, SPEC-09 Q137)", function()
	it("is the word of the game's tooltips per language, yd where the game has no client", function()
		Mock.WholeLocales()
		local own = { itIT = "m", deDE = "m", frFR = "m", esES = "m", ptBR = "m", ruRU = "м", koKR = "미터", zhCN = "码",
			zhTW = "碼" }
		local seen = 0
		for _, file in ipairs(Mock.loadedFiles) do
			local code = file:match("^" .. ADDON .. "Locales/(%a+)%.lua$")
			if code then
				local strings = AzerothThreatwarden.Locale.Strings(code)
				seen = seen + 1
				-- a translator's partial file may lack the words (M19.4); the ones it has follow the same rule
				local whole = complete(code)
				if whole or rawget(strings, "UNIT_DISTANCE") then eq(strings.UNIT_DISTANCE, own[code] or "yd", code) end
				-- the number comes before its unit, and no band is worded as a single distance
				for _, key in ipairs({ "RANGE_BELOW", "RANGE_ABOVE", "RANGE_BETWEEN" }) do
					if whole or rawget(strings, key) then
						matches(strings[key], "%%d ?%%s$", code .. " " .. key)
						falsy(strings[key]:find("~", 1, true), code .. " " .. key)
					end
				end
			end
		end
		eq(seen, 25)
	end)
end)
