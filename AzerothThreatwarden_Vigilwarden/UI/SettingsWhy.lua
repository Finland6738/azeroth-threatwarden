-- SettingsWhy (the module's part *explain*): why a disabled control of the Settings window is disabled, and what turns it
-- back on (M20.4, SPEC-11 §3.6, issue #216). Lua 5.1. Threatwarden's own.
--
-- The core registers the controls that can be disabled (UI/Settings.lua, Settings.Disables) and, while the pointer is on
-- a disabled one, asks Settings.OnDisabledHover(id). This part fills it while it is on (Vigil.PartOn: the switches
-- `vigilwarden` and `explain`, `settings.vigil.enabled` and `settings.vigil.explain.enabled`); stopped, or without the
-- module, the field is nil and no line is added anywhere. The table is control -> reasons, tried in order: the first
-- condition that holds gives its key WHY_OFF_*. A control nothing explains has no line (EX-06), and the tests fail.
-- M20.5 and M20.6 add the lines of their own controls here.
local _, mod = ...
local ns = mod and mod.ns
if not ns then return end

local View, L = ns.Settings, ns.L   -- the core's Settings window
local ipairs, type = ipairs, type

local function get(path) return ns.Config and ns.Config:Get(path) end

local function readOnly() return ns.Config:IsReadOnly() end
local function accountReadOnly() return ns.Config:IsReadOnly("account") end
local function noProfile() return ns.Profiles.Active() == nil end
local function reloadNotNeeded()
	return ns.Locale.Resolve(get("account.settings.language") or "auto") == ns.Locale.Active()
end
local function fontMissing()
	local _, refused = View.LanguageChoices()
	return refused
end
local function windowStaysOpen()
	local show = get("account.settings.monitor.show") or ns.Config.MONITOR_DEFAULTS.show
	return show ~= "auto" and show ~= "combat"
end
local function noOtherMobs() return ns.Features.On("multitarget") and not ns.Clutter.FocusExists() end
local function noStrip() return not (ns.CoachStrip and ns.CoachStrip.Present()) end
local function mobWindowOff() return get("char.ui.mobs.window") ~= true end
local function alertsOff() return get("account.settings.alerts.enabled") == false end
local function coachOff()
	return not ns.Features.On("coach") or get("account.settings.coach.enabled") == false
end
local function adviceOff() return get("account.settings.advice.enabled") == false end
local function tacticsOff() return get("account.settings.tactics.enabled") == false end
local function cursorOff() return get("account.settings.vigil.cursor.enabled") ~= true end
local function noRanges() return ns.Compat.Capability("ranges") == "missing" end
local function proximityOff() return get("account.settings.vigil.proximity.enabled") ~= true end
local function vigilOff() return get("account.settings.vigil.enabled") == false end
local function restOff() return get("account.settings.vigil.rest.enabled") == false end
local function directionOff() return get("account.settings.vigil.direction.enabled") ~= true end
local function groupOff() return get("account.settings.vigil.group.enabled") ~= true end
local function noCamera()
	return noRanges() or ns.Compat.ApiState("plates.BehindCamera") == ns.Compat.MISSING
end
local function noPool() return ns.PoolWatch.Reason() == "client" end
local function poolOff() return get("account.settings.vigil.pool.enabled") ~= true end
local function fighting() return ns.Settings.Fighting() end
local function noAnnounce() return ns.ControlNotice.Reason() == "client" end
local function announceOff() return get("account.settings.announce.enabled") ~= true end
local function noFlash() return ns.Compat.ApiState("ui.FlashClientIcon") == ns.Compat.MISSING end

local Why = {}
local rules = {}

local function add(ids, list)
	for _, id in ipairs(ids) do rules[id] = list end
end
local READ_ONLY = { "WHY_OFF_READ_ONLY", readOnly }
local COACH = { "WHY_OFF_COACH", coachOff }
local ADVICE = { "WHY_OFF_ADVICE", adviceOff }
-- The player turned the function off in the Features page (M23.4): the line is the key with the function's name in it.
local function offInPage(id)
	return function()
		return L.WHY_OFF_FEATURE:format(L[ns.FeatureToggles.Get(id).labelKey])
	end
end
local function offByPlayer(id)
	return function()
		local FT = ns.FeatureToggles
		return FT.Active() and not FT.IsOn(id)
	end
end
local SIGNALS = { offInPage("signals"), offByPlayer("signals") }
-- The controls of the Plateswarden card that draw from the threat on the plates: the player's own switch alone, not the
-- plates turned off (their card's switch says that).
local PLATE_THREAT = { offInPage("plateThreat"), function()
	local FT = ns.FeatureToggles
	return FT.Active() and not FT.Wanted("plateThreat")
end }
local REPORTS = { offInPage("reports"), offByPlayer("reports") }

add({ "language" }, { { "WHY_OFF_FONT", fontMissing } })
add({ "reload" }, { { "WHY_OFF_RELOAD", reloadNotNeeded } })
add({ "profile", "profileAuto" }, { READ_ONLY })
add({ "profileCopy", "profileReset" }, { READ_ONLY, { "WHY_OFF_NO_PROFILE", noProfile } })
add({ "hideDelay" }, { { "WHY_OFF_SHOW_MODE", windowStaysOpen } })
add({ "viewFocus" }, { { "WHY_OFF_FOCUS", noOtherMobs } })
add({ "viewStrip" }, { { "WHY_OFF_STRIP", noStrip } })
add({ "mobWindowAuto" }, { { "WHY_OFF_MOBWINDOW", mobWindowOff } })
add({ "platesRiskColour", "platesCompact", "platesCallIcons", "platesCallIconsWindow" }, { PLATE_THREAT })
add({ "platesAdvice" }, { PLATE_THREAT, COACH })
add({ "alertsWindow", "alertsVisual", "alertsSound", "alertsMobs" }, { { "WHY_OFF_ALERTS", alertsOff } })
add({ "advEnabled" }, { COACH })
add({ "sigOtherMob", "sigSpread", "sigDrop" }, { COACH, SIGNALS })
add({ "adv_drop", "adv_lower", "adv_taunt", "adv_protect", "tacEnabled" }, { COACH, ADVICE })
add({ "tac_interrupt", "tac_control", "tac_weaken", "tac_strip", "tac_toTank" },
	{ COACH, ADVICE, { "WHY_OFF_TACTICS", tacticsOff } })
add({ "notice" }, { REPORTS })
add({ "deleteAll" }, { { "WHY_OFF_READ_ONLY", accountReadOnly } })
add({ "cursorX", "cursorY", "cursorSize", "cursorOpacity" }, { { "WHY_OFF_CURSOR", cursorOff } })
add({ "announceEnabled" }, { { "WHY_OFF_CLIENT", noAnnounce } })
add({ "announceChannel" }, { { "WHY_OFF_CLIENT", noAnnounce }, { "WHY_OFF_ANNOUNCE", announceOff } })
add({ "near" }, { { "WHY_OFF_CLIENT", noRanges } })
add({ "nearSolo", "nearOffset", "nearSound", "nearGhost", "rest", "click" },
	{ { "WHY_OFF_CLIENT", noRanges }, { "WHY_OFF_PROXIMITY", proximityOff } })
add({ "restInns" },
	{ { "WHY_OFF_CLIENT", noRanges }, { "WHY_OFF_PROXIMITY", proximityOff }, { "WHY_OFF_REST", restOff } })
add({ "direction" }, { { "WHY_OFF_CLIENT", noCamera }, { "WHY_OFF_PROXIMITY", proximityOff } })
add({ "directionY" }, { { "WHY_OFF_PROXIMITY", proximityOff }, { "WHY_OFF_DIRECTION", directionOff } })
add({ "flash" }, { { "WHY_OFF_CLIENT", noFlash }, { "WHY_OFF_ALERTS", alertsOff } })
add({ "group" }, { { "WHY_OFF_CLIENT", noRanges } })
add({ "groupDps", "groupPlace" }, { { "WHY_OFF_CLIENT", noRanges }, { "WHY_OFF_GROUP", groupOff } })
add({ "pool" }, { { "WHY_OFF_CLIENT", noPool } })
add({ "poolSize" }, { { "WHY_OFF_POOL", poolOff } })
add({ "poolMove" }, { { "WHY_OFF_VIGIL", vigilOff }, { "WHY_OFF_POOL", poolOff }, { "WHY_OFF_COMBAT", fighting } })
add({ "poolReset" }, { { "WHY_OFF_POOL", poolOff }, { "WHY_OFF_COMBAT", fighting } })
add({ "platesVigilMark" },
	{ { "WHY_OFF_CLIENT", noRanges }, { "WHY_OFF_VIGIL", vigilOff }, { "WHY_OFF_NEAR_CARD", proximityOff } })

-- The Features page (M23.3, SPEC-03 §8.6): a row is disabled for the cause FeatureToggles.Why gives, and its line is the very
-- sentence the row writes (FeaturesPage.Reason), not a key of this table. The button is off only while it turns the
-- functions on, about half a second: no line (a rule with nothing in it).
if ns.FeatureToggles and ns.FeaturesPage then
	for _, row in ipairs(ns.FeatureToggles.LIST) do
		local id = row.id
		add({ "feat_" .. id }, { { function() return ns.FeaturesPage.Reason(id) end,
			function() return ns.FeatureToggles.Why(id) ~= nil end } })
	end
	add({ "featuresAll" }, {})
end

Why.rules = rules

-- The key of the reason the control `id` is disabled (the Features page's rows: a function that gives the sentence), or nil
-- when no condition of the table holds.
function Why.Key(id)
	local list = rules[id]
	if not list then return nil end
	for _, rule in ipairs(list) do
		if rule[2]() then return rule[1] end
	end
	return nil
end

local function text(id)
	local key = Why.Key(id)
	if type(key) == "function" then return key() end
	return key and L[key] or nil
end

function Why.Start() View.OnDisabledHover = text end
function Why.Stop() View.OnDisabledHover = nil end

-- Counts only (SPEC-11 §3.7): the controls registered, disabled now, and disabled with no reason.
function Why.DebugLines()
	local seen, off = {}, {}
	local registered, disabled, without = 0, 0, 0
	for _, entry in ipairs(View.controls) do
		local id = entry.id
		if not seen[id] then seen[id], registered = true, registered + 1 end
		if not off[id] and View.IsOff(entry.control) then
			off[id], disabled = true, disabled + 1
			if not Why.Key(id) then without = without + 1 end
		end
	end
	return { ("explain: %d controls registered, %d disabled now, %d without a reason"):format(registered, disabled, without) }
end

mod.why = Why
mod.view.AddPart("explain", Why)
