-- Config, the rule of each value (SPEC-02 §3.2, §3.3). A part of Core/Config.lua, which checks them (M29.4).
local _, ns = ...
local Config, P = ns.Config, ns.ConfigParts

local type, pairs, ipairs = type, pairs, ipairs
local floor, abs = math.floor, math.abs
local copy = Config.Copy
local contains = P.contains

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
	["char.ui.replay.speed"] = { type = "number", check = function(v) return contains(Config.REPLAY_SPEEDS, v) end },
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
