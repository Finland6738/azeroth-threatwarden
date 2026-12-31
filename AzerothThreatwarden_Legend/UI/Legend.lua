-- Legend: the page *Legend* of the Settings window: every colour, icon, mark and symbol the player can see (M18.15,
-- SPEC-03 §4.12; ui-style 3.18). Lua 5.1. Threatwarden's own.
--
-- Five tabs of cards; a card is a list of rows, a row is one or more samples (UI/Samples.lua: the widgets, icons and theme
-- tokens of the interface itself) and a sentence. A row, a card and a tab say when they show (`when`): only what the player
-- can meet is explained, so nothing of a module that is not ticked, of a function that is off (FeatureToggles.IsOn) or of a
-- setting that hides it. Nothing is drawn before the page is opened; the cards of a tab are made the first time it is
-- chosen, and every refresh of the page (a setting, the theme, the palette, the marks) draws them again. No game API is
-- named (ARC-02) and nothing is written in the saved variables.
--
--   Legend.Build(holder, view) -> page      the page; page.Refresh, page:Select(id), page:Tab() (the one on screen),
--                                           page:Shown() (the ids of the tabs that show), page.tabCards[id]
--   Legend.Thresholds() -> warning, danger  the player's own, in percent
local _, Legend = ...
local ns = Legend.ns
if not ns then return end   -- refused by the core (Module.lua)

local Widgets, Pages, S, L = ns.Widgets, ns.Settings, Legend.Samples, ns.L
local ipairs, type, floor, max, unpack = ipairs, type, math.floor, math.max, unpack

local T = Legend.Text

local SAMPLES_WIDTH, NARROW_SAMPLES, NARROW = 128, 96, 360   -- the column of the samples; narrower in a narrow card
local SAMPLE_GAP, TEXT_GAP, TEXT_MIN = 4, 10, 130

function Legend.Thresholds()
	local Config = ns.Config
	local warning = Config:Get("account.settings.monitor.warning") or Config.MONITOR_DEFAULTS.warning
	local danger = Config:Get("account.settings.monitor.danger") or Config.MONITOR_DEFAULTS.danger
	return warning, danger
end

---------------------------------------------------------------------------------------------------------------------
-- When something shows
---------------------------------------------------------------------------------------------------------------------
local function on(id) return ns.FeatureToggles.IsOn(id) end
-- Every one of `...` is in use.
local function all(...)
	local ids = { ... }
	return function()
		for _, id in ipairs(ids) do
			if not on(id) then return false end
		end
		return true
	end
end
local function any(...)
	local ids = { ... }
	return function()
		for _, id in ipairs(ids) do
			if on(id) then return true end
		end
		return false
	end
end
local function feature(name) return function() return ns.Features.On(name) end end
local function setting(path) return ns.Config:Get("account.settings." .. path) end

-- The nameplates are ours: the module, the function, and no other nameplate addon that stopped them (SPEC-10 §9).
local function plates() return on("plates") and not (ns.Plates and ns.Plates.stoppedBy) end
local function platesAnd(test) return function() return plates() and test() end end
local plateThreat = platesAnd(all("plateThreat"))
local plateCast = platesAnd(function() return setting("plates.cast") ~= false end)
local plateLevel = platesAnd(function() return setting("plates.level") ~= false end)
local plateRisk = platesAnd(function() return on("plateThreat") and setting("plates.riskColour") == true end)

---------------------------------------------------------------------------------------------------------------------
-- What the page explains
---------------------------------------------------------------------------------------------------------------------
-- A row: the key of its sentence, the makers of its samples, when it shows, and what fills the sentence's %d / %s.
local function row(key, samples, when, args)
	return { text = key, samples = samples, when = when, args = args }
end
local function core(key) return function() return L[key] end end
local function number(format, value) return function() return L[format]:format(value) end end

local function warning() return (Legend.Thresholds()) end
local function danger() return (select(2, Legend.Thresholds())) end

local STATES = {
	{ title = "CARD_STATES", note = "ST_NOTE", rows = {
		row("ST_SAFE", { S.badge("safe") }, nil, warning),
		row("ST_WARD", { S.badge("ward") }),
		row("ST_WARNING", { S.badge("warning") }, nil, warning),
		row("ST_DANGER", { S.badge("danger") }, nil, danger),
		row("ST_UNKNOWN", { S.badge("unknown") }),
		row("ST_MUTED", { S.badge("safe", true) }, all("monitor")),
	} },
	{ title = "CARD_TRUST", rows = {
		row("TR_DETECTED", { S.text(core("ANALYTICS_MARK_DETECTED")) }, all("reports")),
		row("TR_CALCULATED", { S.text(core("ANALYTICS_MARK_CALCULATED")) }, all("reports")),
		row("TR_ESTIMATED", { S.text(core("ANALYTICS_MARK_ESTIMATED"), "warn") }, all("reports")),
		row("TR_APPROX", { S.text("~62 %", "warn") }, all("replay")),
		row("TR_TIME", { S.text(number("MON_TIME", 4)) }, any("monitor", "mobs")),
		row("TR_MEDIAN", { S.text(number("ANALYTICS_APPROX", "1.2k")) }, all("analytics")),
		row("TR_AT_LEAST", { S.text(number("REPORT_AT_LEAST", 3), "text-2") }, all("reports")),
		row("TR_NONE", { S.text(core("MON_DASH"), "text-3"), S.text(core("FOCUS_UNKNOWN_MARK"), "text-3") }),
		row("TR_PREDICTED", { S.pill("CAT_PREDICTED", "text-2"), S.pill("CAT_HYPOTHESIS", "text-2") }),
		row("TR_CONFIDENCE", { S.pill("CONF_PILL_HIGH", "text-2"), S.pill("CONF_PILL_LOW", "text-2") }, all("coach")),
	} },
}

local COMBAT = {
	{ title = "CARD_MONITOR", rows = {
		row("MO_SELF", { S.outline("accent", "TBLR") }, all("monitor")),
		row("MO_STRIPE", { S.stripe("state-warning") }, all("monitor")),
		row("MO_TICKS", { S.threatBar(86, "warning") }, all("monitor")),
		row("MO_OVER", { S.threatBar(112, "danger") }, all("monitor")),
		row("MO_UNKNOWN", { S.threatBar(nil, "unknown") }, all("monitor")),
		row("MO_CLASS", { S.className("MAGE", function() return T("SAMPLE_MAGE") end) }, all("monitor")),
		row("MO_ROLES", { S.icon("role-tank", nil, "role-tank"), S.icon("role-healer", nil, "role-healer"),
			S.icon("role-dps", nil, "role-dps") }, all("monitor")),
		row("MO_HOLDER", { S.icon("tank", nil, "holder") }, all("monitor")),
		row("MO_MARGIN", { S.text("+14", "text-3") }, all("monitor")),
		row("MO_TREND", { S.icon("trend-up", nil, "trend-up"), S.icon("trend-down", nil, "trend-down"),
			S.icon("trend-flat", nil, "trend-flat") }, all("monitor")),
		row("MO_ETA", { S.text(number("MON_TIME", 4), "text-2") }, all("monitor")),
		row("MO_PREDICT", { S.icon("predict", nil, "predict") }, all("monitor")),
		row("MO_STALE", { S.icon("stale", nil, "stale") }, all("monitor")),
		row("MO_HEAT", { S.swatch("state-danger", 44, 14, 0.18) }, all("heatRows")),
	} },
	{ title = "CARD_ALERTS", rows = {
		row("AL_ALERT", { S.stripe("state-danger"), S.badge("danger") }, all("alerts")),
		row("AL_ADVICE", { S.stripe("accent"), S.icon("coach", "accent-text", "coach") }, all("coach")),
		row("AL_MUTE", { S.icon("mute", nil, "mute") }, all("alerts")),
		row("AL_TOOL", { S.tool() }, all("coach")),
		row("AL_BORDER", { S.outline("state-danger", "TBLR", 44, 16) }, all("monitor", "alerts")),
	} },
	{ title = "CARD_FOCUS", rows = {
		row("FO_SELF", { S.outline("accent", "TBLR") }, all("mobs")),
		row("FO_TANK", { S.icon("tank", nil, "holder") }, all("mobs")),
		row("FO_OTHER", { S.icon("state-warning", "state-warning") }, all("mobs")),
		row("FO_UNKNOWN", { S.unknownRow() }, all("mobs")),
		row("FO_PULL", { S.icon("pull"), S.text("3", "text-2") }, all("mobs")),
		row("FO_OPEN", { S.icon("chevron"), S.icon("arrow_down") }, all("mobs")),
		row("FO_PIN", { S.icon("pin", "accent-text", "pin") }, all("mobs")),
		row("FO_CALL", { S.call(1) }, platesAnd(all("callIconsWindow"))),
		row("FO_MORE", { S.text("+2", "text-3") }, all("mobs")),
	} },
	{ title = "CARD_WINDOW", rows = {
		row("WI_IDLE", { S.icon("clock", "text-3") }, all("monitor")),
		row("WI_LIVE", { S.icon("check", "ok") }, all("monitor")),
		row("WI_STATE_ONLY", { S.icon("warn", "warn") }, all("monitor")),
		row("WI_ERROR", { S.icon("cross", "err") }, all("monitor")),
		row("WI_DEMO", { S.icon("predict", "warn") }, all("monitor")),
		row("WI_STALE", { S.icon("stale", "warn", "stale") }, all("monitor")),
		row("WI_EYE", { S.icon("eye") }, function() return on("monitor") and ns.Features.On("zeroclutter") end),
		row("WI_MOBS", { S.icon("pull", "accent-text") }, all("monitor", "mobWindow")),
		row("WI_LOCK", { S.icon("lock"), S.icon("unlock") }, all("monitor")),
		row("WI_RAID", { S.outline("state-danger", "TBLR", 44, 18, 2) }, all("heatRaid")),
	} },
}

local function level(key, value, token)
	return row(key, { S.text(value, token, "PlateLevel") }, plateLevel)
end

local PLATES = {
	{ title = "CARD_BAR", rows = {
		row("PL_HOSTILE", { S.plate("plate-hostile") }, plates),
		row("PL_NEUTRAL", { S.plate("plate-neutral") }, plates),
		row("PL_TAPPED", { S.plate("plate-tapped") }, plates),
		row("PL_NO_REACTION", { S.plate("plate-unknown", { unknown = true }) }, plates),
		row("PL_NO_HEALTH", { S.plate(nil, { mark = true }) }, plates),
		row("PL_TARGET", { S.plate("plate-hostile", { target = true }) }, plates),
		row("PL_RISK", { S.swatch("state-safe", 14), S.swatch("state-warning", 14), S.swatch("state-danger", 14) },
			plateRisk, core("PLATES_RISK_COLOUR")),
	} },
	{ title = "CARD_NAME", rows = {
		row("PL_RAID_BOSS", { S.disc("dragon", "text-1") }, plates),
		row("PL_BOSS", { S.disc("skull", "text-1") }, plates),
		row("PL_RARE_ELITE", { S.disc("crown", "text-1") }, plates),
		row("PL_ELITE", { S.disc("star", "text-1") }, plates),
		row("PL_RARE", { S.disc("eye", "text-1") }, plates),
		row("PL_MARKER", { S.marker() }, plates),
		level("LV_PURPLE", "?? 67", "diff-purple"),
		level("LV_RED", "65", "diff-red"),
		level("LV_ORANGE", "63", "diff-orange"),
		level("LV_YELLOW", "60", "diff-yellow"),
		level("LV_GREEN", "55", "diff-green"),
		level("LV_GREY", "40", "diff-grey"),
	} },
	{ title = "CARD_CAST", rows = {
		row("CS_OPEN", { S.plate("plate-cast"), S.icon("hand") }, plateCast),
		row("CS_COOLING", { S.plate("plate-cast-cooling"), S.icon("stopwatch") }, plateCast),
		row("CS_LOCKED", { S.plate("plate-cast-locked"), S.icon("lock") }, plateCast),
		row("CS_UNKNOWN", { S.plate("plate-cast-unknown"), S.icon("question") }, plateCast),
	} },
	{ title = "CARD_YOURS", rows = {
		row("TH_BADGE", { S.badge("warning") }, plateThreat),
		row("TH_HOLD", { S.icon("tank", "text-1", "holder") }, plateThreat),
		row("TH_PERCENT", { S.text("74 %") }, plateThreat),
		row("TH_MARGIN", { S.text("+12") }, plateThreat),
		row("TH_TREND", { S.icon("trend-up", nil, "trend-up"), S.icon("trend-down", nil, "trend-down"),
			S.icon("trend-flat", nil, "trend-flat") }, plateThreat),
		row("TH_ETA", { S.text(number("MON_TIME", 5)), S.icon("predict", nil, "predict") }, plateThreat),
		row("TH_WHY", { S.text(function() return L["PLATE_UNKNOWN_MARK"] .. " " .. L["PLATE_WHY_SECRET"] end, "text-2") },
			plateThreat),
		row("TH_COACH", { S.icon("coach", "state-warning", "coach"), S.text(core("COACH_SHORT_WARNING"), "state-warning") },
			platesAnd(all("plateAdvice"))),
	} },
	{ title = "CARD_CALLS", note = "CA_NOTE", rows = {
		{ wide = true, samples = { S.callGrid() }, when = platesAnd(all("callIcons")) },
	} },
	{ title = "CARD_NEAR", rows = {
		row("NM_CAREFUL", { S.disc("near-careful", "near-careful", "VIGIL_STATE_CAREFUL", true) },
			platesAnd(all("vigilMark"))),
		row("NM_MAY", { S.disc("near-may", "near-may", "VIGIL_STATE_MAY", true) }, platesAnd(all("vigilMark"))),
	} },
}

local function sample(key, suffix) return function() return T(key) .. suffix end end

local VIGIL = {
	{ title = "CARD_PROXIMITY", rows = {
		row("VG_MAY", { S.icon("near-may", "near-may", nil, 16) }, all("near")),
		row("VG_CAREFUL", { S.icon("near-careful", "near-careful", nil, 16) }, all("near"),
			function() return ns.Proximity.CAREFUL, L["UNIT_DISTANCE"] end),
		row("VG_FAR", { S.icon("near-far", "text-2", nil, 16) }, all("near")),
		row("VG_UNKNOWN", { S.icon("near-unknown", "text-3", nil, 16) }, all("near")),
		row("VG_BAND", { S.text(function() return L["RANGE_BETWEEN"]:format(21, 30, L["UNIT_DISTANCE"]) end, "text-2") },
			all("near")),
		row("VG_NAME", { S.text(sample("SAMPLE_WOLF", " 63"), "diff-orange", "Row") }, all("near")),
		row("VG_ELITE", { S.text("63+", "text-2", "Row") }, all("near")),
		row("VG_DIMMED", { S.text(sample("SAMPLE_WOLF", ""), "text-3", "Row") }, all("near")),
		row("VG_GHOST", { S.icon("near-may", "near-ghost", nil, 16) }, all("near")),
		row("VG_REST", { S.text(core("VIGIL_GUARD"), "accent-text", "Row") }, all("rest")),
	} },
	{ title = "CARD_BEHIND", rows = {
		row("BH_CAREFUL", { S.arc("careful", "near-careful") }, all("direction")),
		row("BH_MAY", { S.arc("may", "near-may") }, all("direction")),
	} },
	{ title = "CARD_POOL", rows = {
		row("PO_WORD", { S.poolWord("POOL_MOVE", "warn") }, all("pool")),
		row("PO_SEGMENTS", { S.segments(4) }, all("pool")),
		row("PO_SCHOOLS", { S.icon("school-holy"), S.icon("school-fire"), S.icon("school-nature"), S.icon("school-frost"),
			S.icon("school-shadow"), S.icon("school-arcane"), S.icon("school-mixed") }, all("pool")),
		row("PO_OVER", { S.poolWord(nil, "text-3") }, all("pool")),
	} },
	{ title = "CARD_LABELS", rows = {
		row("LB_CURSOR", { S.badge("safe"), S.text("41 %") }, all("cursor")),
		row("LB_GROUP", { S.text(function() return L["RANGE_BETWEEN"]:format(11, 20, L["UNIT_DISTANCE"]) end) },
			all("group")),
	} },
}

local AFTER = {
	{ title = "CARD_CHART", rows = {
		row("CH_SERIES", { S.line("series-1", false, 2, 22), S.line("series-2", false, 2, 22) }, all("timeline")),
		row("CH_SOLID", { S.line("series-1") }, all("timeline")),
		row("CH_DASHED", { S.line("series-1", true) }, all("timeline")),
		row("CH_BREAK", { S.line("series-1", false, 2, 18), S.line("series-1", false, 2, 18) }, all("timeline")),
		row("CH_LIMITS", { S.line("state-warning", false, 1, 22), S.line("state-danger", false, 1, 22) }, all("timeline")),
		row("CH_ENEMY", { S.upright("border-strong") }, all("timeline")),
		row("CH_NO_DATA", { S.stripes(44) }, all("timeline")),
		row("CH_OUT", { S.band("surface-2", 44) }, all("timeline")),
		row("CH_STATE_ONLY", { S.band("surface-3", 44) }, all("timeline")),
		row("CH_ABOVE", { S.icon("arrow_up", "text-1") }, all("timeline")),
		row("CH_GROUPED", { S.text("×3", "text-2") }, all("timeline")),
	} },
	{ title = "CARD_LANES", rows = {
		row("LN_HOLDER", { S.swatch("series-2", 44, 12) }, all("timeline")),
		row("LN_STATE", { S.swatch("state-safe", 18, 12), S.swatch("state-warning", 14, 12),
			S.swatch("state-danger", 14, 12) }, all("timeline")),
		row("LN_UP", { S.icon("state-warning", "state-warning"), S.icon("state-danger", "state-danger") }, all("timeline")),
		row("LN_NOT_TANK", { S.icon("warn", "state-danger") }, all("timeline")),
	} },
	{ title = "CARD_EVENTS", rows = {
		row("EV_FIGHT", { S.icon("flag") }, all("timeline")),
		row("EV_DEATH", { S.icon("skull", "text-1") }, all("timeline")),
		row("EV_ALERT", { S.icon("bell", "state-warning"), S.icon("bell", "state-danger") }, all("timeline")),
		row("EV_MUTED", { S.icon("mute", "state-warning") }, all("timeline")),
		row("EV_COACH", { S.icon("coach") }, all("timeline")),
		row("EV_BOSS", { S.icon("star") }, all("timeline")),
		row("EV_TARGET", { S.icon("refresh") }, all("timeline")),
		row("EV_MODE", { S.icon("eye") }, all("timeline")),
		row("EV_PAUSE", { S.icon("clock") }, all("timeline")),
		row("EV_BROKEN", { S.icon("cross"), S.icon("warn") }, all("timeline")),
	} },
	{ title = "CARD_REPORTS", rows = {
		row("RP_RECORDING", { S.pill("REPORTS_BADGE_RECORDING", "accent-text") }, all("reports")),
		row("RP_BROKEN", { S.pill("REPORTS_BADGE_INTERRUPTED", "warn"), S.pill("REPORTS_BADGE_CONTINUES", "text-2") },
			all("reports")),
		row("RP_CATEGORY", { S.pill("CAT_DETECTED", "text-2"), S.pill("CAT_ESTIMATED", "warn") }, all("reports")),
		row("RP_OPEN", { S.icon("book") }, all("reports")),
		row("RP_REPLAY", { S.icon("play") }, all("replay")),
		row("RP_EXPORT", { S.icon("upload") }, all("export")),
		row("RP_DELETE", { S.icon("trash") }, all("reports")),
		row("RP_SORT", { S.icon("arrow_down", "accent-text") }, all("reports")),
		row("RP_CURSOR", { S.upright("accent") }, all("replay")),
	} },
}

Legend.TABS = {
	{ id = "states", key = "TAB_STATES", cards = STATES },
	{ id = "combat", key = "TAB_COMBAT", cards = COMBAT },
	{ id = "plates", key = "TAB_PLATES", cards = PLATES },
	{ id = "vigil", key = "TAB_VIGIL", cards = VIGIL },
	{ id = "after", key = "TAB_AFTER", cards = AFTER },
}

---------------------------------------------------------------------------------------------------------------------
-- Which show
---------------------------------------------------------------------------------------------------------------------
local function rowShows(def) return def.when == nil or def.when() == true end

local function cardShows(def)
	for _, r in ipairs(def.rows) do
		if rowShows(r) then return true end
	end
	return false
end

local function tabShows(tab)
	for _, card in ipairs(tab.cards) do
		if cardShows(card) then return true end
	end
	return false
end

---------------------------------------------------------------------------------------------------------------------
-- The page
---------------------------------------------------------------------------------------------------------------------
-- The samples at the left, the sentence beside them; under them where there is no room beside.
local function makeRow(card, def)
	local r = CreateFrame("Frame", nil, card)
	r.def, r.samples = def, {}
	for i, maker in ipairs(def.samples) do r.samples[i] = maker(r) end
	if def.text then
		r.text = Widgets.Text(r, "Body", "text-2", "LEFT")
		r.text:SetWordWrap(true)
	end
	function r:Update()
		for _, s in ipairs(self.samples) do
			if s.Update then s:Update() end
		end
		if self.text then
			local text = T(def.text)
			if def.args then text = text:format(def.args()) end
			self.text:SetText(text)
		end
	end
	function r:Reflow(inner)
		self:SetWidth(inner)
		if def.wide then
			local s = self.samples[1]
			s:ClearAllPoints()
			s:SetPoint("TOPLEFT", self, "TOPLEFT", 0, 0)
			s:SetWidth(inner)
			s:Reflow(inner)
			self:SetHeight(s:GetHeight())
			return
		end
		local used, high = 0, 0
		for i, s in ipairs(self.samples) do
			used = used + (i > 1 and SAMPLE_GAP or 0) + s:GetWidth()
			high = max(high, s:GetHeight())
		end
		local at = max(inner < NARROW and NARROW_SAMPLES or SAMPLES_WIDTH, used + TEXT_GAP)
		local under = inner - at < TEXT_MIN
		local x = 0
		for _, s in ipairs(self.samples) do
			s:ClearAllPoints()
			if under then s:SetPoint("TOPLEFT", self, "TOPLEFT", x, -2)
			else s:SetPoint("LEFT", self, "LEFT", x, 0) end
			x = x + s:GetWidth() + SAMPLE_GAP
		end
		self.text:ClearAllPoints()
		self.text:SetWidth(under and inner or inner - at)
		local tall = self.text:GetStringHeight()
		if under then
			self.text:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -(high + 6))
			self:SetHeight(high + 6 + tall + 2)
		else
			self.text:SetPoint("LEFT", self, "LEFT", at, 0)
			self:SetHeight(floor(max(high, tall) + 6))
		end
		self.stacked = under
	end
	return r
end

local function makeCard(page, def)
	local c = Pages.StackCard(page.frame)
	c.def, c.rows = def, {}
	Pages.CardText(c, "H2", "text-1", T(def.title), 0)
	for i, rowDef in ipairs(def.rows) do
		c.rows[i] = c:Add(makeRow(c, rowDef), i == 1 and 10 or 2)
	end
	if def.note then c.note = Pages.CardText(c, "Small", "text-3", T(def.note), 10) end
	return c
end

function Legend.Build(holder, view)
	Legend.Release()
	local page = Pages.Column(holder, { columns = true })
	page.tabCards = {}

	-- the five tabs, over the columns
	local head = CreateFrame("Frame", nil, page.frame)
	head.span = true
	local items = {}
	for i, tab in ipairs(Legend.TABS) do items[i] = { id = tab.id, text = T(tab.key) } end
	local choosing = false
	local seg = Widgets.Segmented(head, items, function(id)
		if choosing then return end
		page:Select(id)
	end, { wrap = true })
	function head:Layout(width)
		self:SetWidth(width)
		seg:Reflow(width)
		seg:ClearAllPoints()
		seg:SetPoint("TOPLEFT", self, "TOPLEFT", 0, 0)
		self:SetHeight(seg:GetHeight())
		return self:GetHeight()
	end
	page.head, page.tabs = head, seg
	page.cards = { head }

	local function cardsOf(tab)
		local cards = page.tabCards[tab.id]
		if cards then return cards end
		cards = {}
		for i, def in ipairs(tab.cards) do
			cards[i] = makeCard(page, def)
			page.cards[#page.cards + 1] = cards[i]
		end
		page.tabCards[tab.id] = cards
		return cards
	end

	function page:Tab() return self.tab end
	function page:Shown()
		local ids = {}
		for _, tab in ipairs(Legend.TABS) do
			if tabShows(tab) then ids[#ids + 1] = tab.id end
		end
		return ids
	end

	-- The tab on screen: the one chosen while it shows, else the first that does. Its cards are made if need be and filled.
	function page.Refresh()
		local shown = page:Shown()
		local wanted = shown[1]
		for _, id in ipairs(shown) do
			if id == Legend.selected then wanted = id end
		end
		page.tab = wanted

		local keep = {}
		for _, id in ipairs(shown) do keep[id] = true end
		seg.order = shown
		for id, button in pairs(seg.buttons) do button:SetShown(keep[id] == true) end
		choosing = true
		if wanted then seg:Select(wanted) end
		choosing = false

		for _, tab in ipairs(Legend.TABS) do
			local selected = tab.id == wanted
			local cards = selected and cardsOf(tab) or page.tabCards[tab.id]
			for _, card in ipairs(cards or {}) do
				local visible = selected and cardShows(card.def)
				card:SetShown(visible)
				if visible then
					for _, r in ipairs(card.rows) do
						local show = rowShows(r.def)
						r:SetShown(show)
						if show then r:Update() end
					end
				end
			end
		end
	end

	function page:Select(id)
		Legend.selected = id
		self.Refresh()
		view:Layout()
		self.scroll:SetVerticalScroll(0)
	end

	page.Refresh()
	return page
end

if ns.LegendPage then ns.LegendPage.RegisterView(Legend.Build) end
