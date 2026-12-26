-- FeatureToggles: the functions the player sees, as data, and whether each one works now (M23.2, SPEC-03 §8, ADR 0034). Lua 5.1.
-- Threatwarden's own. No frame, no game event, no Bus listener, no game API.
--
-- One row per function and one key per choice: a function that had a key keeps it where it is (a role profile, the account
-- or the character), the twelve that had none got `settings.features.<id>` (Config.FEATURE_DEFAULTS). The *Features* page
-- (M23.3) and the card of a function write the same key, so they cannot say two different things.
--
-- The switches of Core/Features.lua are the developer's and are only read here: a function off there is *not available in
-- this version*, whatever is saved. The player's choice never writes them.
--
--   LIST, Get(id)          the rows in the order of the page: { id, group, path, switch, with, module, client, needs,
--                          labelKey, noteKey, own, default, optional }
--   Wanted(id)             the saved choice, or its default
--   Why(id)                nil, or the locale key of why it cannot be used and what goes into it: the module's name for
--                          WHY_OFF_MODULE, the id of the function to turn on first for WHY_OFF_FIRST (its name is
--                          L[Get(id).labelKey])
--   IsOn(id)               it is wanted and can be used: it works
--   AnyOn(ids)             at least one of them works (the shared parts, SPEC-03 §8.5)
--   Active()               the switch `featuretoggles` is on
--   Follow(ids)            what a module keeps: the answer of AnyOn and the paths that can change it (M23.4)
--   Set(id, on)            saves the choice; refused for a function that cannot be used
--   TurnOnStandard(done)   every function but the optional ones, one a frame; Running() while it goes on
--
-- Why walks through what a function needs: never in a tick. A module keeps the answer and asks again at CONFIG_CHANGED and
-- CONFIG_LOADED, as it does for its own settings. Nothing listens here: turning the nameplates on has no work to spare
-- (SPEC-03 §8.8).
--
-- The switch `featuretoggles` is on since v0.23.0 (M23.R). While it is off the twelve new keys exist and do not count
-- (IsOn answers as if they were on), Set and TurnOnStandard refuse and there is no section of /atw debug.
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local FeatureToggles = {}
ns.FeatureToggles, ns.modules.FeatureToggles = FeatureToggles, FeatureToggles

local Compat, Config, Features = ns.Compat, ns.Config, ns.Features
local ipairs, concat = ipairs, table.concat

FeatureToggles.SWITCH = "featuretoggles"
FeatureToggles.SECTION = "Features (player)"    -- of /atw debug: *Features* is that of the developer's switches (Core/Diagnostics.lua)
local SETTINGS = "account.settings."

local function togglesOn() return Features.On(FeatureToggles.SWITCH) end

---------------------------------------------------------------------------------------------------------------------
-- What a row may ask: the modules and the client (the same conditions as the card of the function, UI/Settings.lua)
---------------------------------------------------------------------------------------------------------------------
local MODULES = {
	plates = { name = "Plateswarden", loaded = function() return ns.Plates.Module() == "loaded" end },
	vigil = { name = "Vigilwarden", loaded = function() return ns.Vigil.Module() == "loaded" end },
}

local function noRanges() return Compat.Capability("ranges") == "missing" end
local function noCamera() return noRanges() or Compat.ApiState("plates.BehindCamera") == Compat.MISSING end
local function noFlash() return Compat.ApiState("ui.FlashClientIcon") == Compat.MISSING end
local function noAnnounce() return ns.ControlNotice.Reason() == "client" end
local function noPool() return ns.PoolWatch.Reason() == "client" end

---------------------------------------------------------------------------------------------------------------------
-- The list (SPEC-03 §8.2)
---------------------------------------------------------------------------------------------------------------------
-- The cards of the page, in order.
FeatureToggles.GROUPS = { "monitor", "coach", "announce", "recording", "mobs", "plates", "vigil", "addon" }

-- path: below `account.settings.`, or from `char.` on. switch: the developer's (Core/Features.lua); `with`: another one it
-- needs that has no row. module: the module addons that draw it. client(): the client does not offer it. needs: the
-- functions to turn on first, in the order they are said, what those need included. labelKey: the name the function already
-- has on its card; without one it is FEATURE_<ID>, a key of the page (M23.3), like noteKey, FEATURE_<ID>_NOTE. unseen: the
-- player sees nothing of it while its switch is off (Shown).
FeatureToggles.LIST = {
	{ id = "monitor", group = "monitor", path = "features.monitor", switch = "monitor" },
	{ id = "minimal", group = "monitor", path = "view.minimal", switch = "zeroclutter", needs = { "monitor" },
		labelKey = "SET_VIEW_MINIMAL" },
	{ id = "heatRows", group = "monitor", path = "heatmap.rows", switch = "heatmap", needs = { "monitor" },
		labelKey = "HEATMAP_ROWS" },
	{ id = "heatRaid", group = "monitor", path = "heatmap.raidFrames", switch = "heatmap", needs = { "monitor" },
		labelKey = "HEATMAP_RAID" },
	{ id = "alerts", group = "monitor", path = "alerts.enabled", switch = "alerts", labelKey = "SET_ALERTS_ENABLED" },

	{ id = "coach", group = "coach", path = "coach.enabled", switch = "coach", labelKey = "SET_COACH" },
	{ id = "signals", group = "coach", path = "features.signals", switch = "rolesignals", needs = { "coach" } },
	{ id = "coachPet", group = "coach", path = "features.coachPet", switch = "coachpet", needs = { "coach" } },
	{ id = "coachFlee", group = "coach", path = "features.coachFlee", switch = "coachflee", needs = { "coach" } },
	{ id = "advice", group = "coach", path = "advice.enabled", switch = "classadvice", needs = { "coach" },
		labelKey = "SET_ADVICE_ENABLED" },
	{ id = "tactics", group = "coach", path = "tactics.enabled", switch = "tactics", needs = { "coach", "advice" },
		labelKey = "SET_TACTICS_ENABLED" },

	{ id = "announce", group = "announce", path = "announce.enabled", switch = "ccannounce", client = noAnnounce,
		labelKey = "SET_ANNOUNCE_ENABLED" },

	{ id = "recording", group = "recording", path = "recording.enabled", switch = "recording",
		labelKey = "SET_RECORDING_ENABLED" },
	{ id = "reports", group = "recording", path = "features.reports", switch = "reports" },
	{ id = "aggroLost", group = "recording", path = "features.aggroLost", switch = "aggrolost", needs = { "reports" } },
	{ id = "timeline", group = "recording", path = "features.timeline", switch = "timeline", needs = { "reports" } },
	{ id = "replay", group = "recording", path = "features.replay", switch = "replay", needs = { "reports", "timeline" } },
	{ id = "analytics", group = "recording", path = "features.analytics", switch = "analytics", needs = { "reports" } },
	{ id = "export", group = "recording", path = "features.export", switch = "export", needs = { "reports", "analytics" } },

	{ id = "mobs", group = "mobs", path = "mobs.enabled", switch = "multitarget", labelKey = "SET_FOCUS_ENABLED" },
	{ id = "mobWindow", group = "mobs", path = "char.ui.mobs.window", switch = "multitarget", needs = { "mobs" },
		labelKey = "SET_MOBWINDOW" },
	{ id = "timeToPull", group = "mobs", path = "features.timeToPull", switch = "timetopull", needs = { "mobs" } },
	{ id = "preAggro", group = "mobs", path = "mobs.preAggro", switch = "preaggro", needs = { "monitor" },
		labelKey = "SET_FOCUS_PREAGGRO" },

	{ id = "plates", group = "plates", path = "plates.enabled", switch = "plates", module = { "plates" },
		labelKey = "PLATES_ENABLED" },
	{ id = "plateThreat", group = "plates", path = "features.plateThreat", switch = "platethreat", module = { "plates" },
		needs = { "plates" } },
	{ id = "plateAdvice", group = "plates", path = "plates.advice", switch = "platethreat", module = { "plates" },
		needs = { "plates", "plateThreat", "coach" }, labelKey = "PLATES_ADVICE" },
	{ id = "callIcons", group = "plates", path = "plates.callIcons", switch = "callicons", module = { "plates" },
		needs = { "plates", "plateThreat" }, labelKey = "PLATES_CALL_ICONS" },
	{ id = "callIconsWindow", group = "plates", path = "plates.callIconsWindow", switch = "callicons",
		module = { "plates" }, needs = { "plates", "plateThreat", "mobs" }, labelKey = "PLATES_CALL_ICONS_WINDOW" },
	{ id = "vigilMark", group = "plates", path = "plates.vigilMark", switch = "proximity", module = { "plates", "vigil" },
		client = noRanges, needs = { "plates", "vigil", "near" }, labelKey = "PLATES_VIGIL_MARK" },

	{ id = "vigil", group = "vigil", path = "vigil.enabled", switch = "vigilwarden", module = { "vigil" },
		labelKey = "VIGIL_ENABLED" },
	{ id = "explain", group = "vigil", path = "vigil.explain.enabled", switch = "explain", module = { "vigil" },
		needs = { "vigil" }, labelKey = "VIGIL_EXPLAIN" },
	{ id = "cursor", group = "vigil", path = "vigil.cursor.enabled", switch = "cursorthreat", module = { "vigil" },
		needs = { "vigil" }, labelKey = "VIGIL_CURSOR" },
	{ id = "flash", group = "vigil", path = "vigil.flash.enabled", switch = "alertflash", module = { "vigil" },
		client = noFlash, needs = { "vigil", "alerts" }, labelKey = "VIGIL_FLASH" },
	{ id = "near", group = "vigil", path = "vigil.proximity.enabled", switch = "proximity", with = { "rangebands" },
		module = { "vigil" }, client = noRanges, needs = { "vigil" }, labelKey = "VIGIL_NEAR" },
	{ id = "rest", group = "vigil", path = "vigil.rest.enabled", switch = "restguard", module = { "vigil" },
		client = noRanges, needs = { "vigil", "near" }, labelKey = "VIGIL_REST" },
	{ id = "click", group = "vigil", path = "vigil.click.enabled", switch = "clicktarget", module = { "vigil" },
		client = noRanges, needs = { "vigil", "near" }, labelKey = "VIGIL_CLICK" },
	{ id = "direction", group = "vigil", path = "vigil.direction.enabled", switch = "direction", module = { "vigil" },
		client = noCamera, needs = { "vigil", "near" }, labelKey = "VIGIL_DIRECTION" },
	{ id = "group", group = "vigil", path = "vigil.group.enabled", switch = "groupdistance", with = { "rangebands" },
		module = { "vigil" }, client = noRanges, needs = { "vigil" }, labelKey = "VIGIL_GROUP" },
	{ id = "pool", group = "vigil", path = "vigil.pool.enabled", switch = "poolalert", module = { "vigil" },
		client = noPool, needs = { "vigil" }, labelKey = "VIGIL_POOL" },

	-- the addon itself (M25.6, SPEC-13 §4.3): no module, its folder is loaded on demand. Not drawn while its switch is off.
	{ id = "news", group = "addon", path = "features.news", switch = "news", unseen = true },
}

-- The developer's switches without a row, and why (SPEC-03 §8.4). A switch that is neither in LIST nor here fails a test:
-- whoever adds one says where the player turns it off.
FeatureToggles.NO_ROW = {
	accessibility = "colours and marks are chosen, not turned off: their controls are in the Appearance card",
	profiles = "the profiles hold part of these choices: one that turned off its own container would contradict itself",
	rangebands = "shared by the proximity and the group distance, and shows nothing of its own",
	featuretoggles = "the page itself",
}

-- Never written by anything that turns on more than one function, whatever its default: what it does is read by other
-- players (FT-09, ADR 0033).
FeatureToggles.ONLY_BY_HAND = { announce = true }

-- The default of a path, from the one place of the defaults.
local function defaultOf(path)
	local node = Config.defaults
	for part in path:gmatch("[^.]+") do node = node[part] end
	return node
end

local byId = {}
local NONE = {}   -- the one empty list of every row without needs, module or with: read only, as the rows are
for _, row in ipairs(FeatureToggles.LIST) do
	if not row.path:find("^char%.") then row.path = SETTINGS .. row.path end
	row.own = row.path:find("^account%.settings%.features%.") ~= nil   -- a key made for this list
	row.default = defaultOf(row.path) == true
	row.optional = not row.default                                     -- off in a new installation: nothing turns it on
	row.labelKey = row.labelKey or ("FEATURE_" .. row.id:upper())
	row.noteKey = "FEATURE_" .. row.id:upper() .. "_NOTE"
	row.needs, row.module, row.with = row.needs or NONE, row.module or NONE, row.with or NONE
	byId[row.id] = row
end

function FeatureToggles.Get(id) return byId[id] end

-- Does the player see the row? A function that is not out yet (`unseen`, its switch off) is in the list and nowhere else: not on
-- the page, not in the count of /atw debug, not turned on by the button (M25.6, SPEC-13 §4.3).
function FeatureToggles.Shown(row) return not row.unseen or Features.On(row.switch) end

---------------------------------------------------------------------------------------------------------------------
-- The answers
---------------------------------------------------------------------------------------------------------------------
function FeatureToggles.Wanted(id)
	local row = byId[id]
	if not row then return false end
	local value = Config:Get(row.path)
	if value == nil then return row.default end
	return value == true
end

-- The choice that counts: a key of this list does not while the switch `featuretoggles` is off.
local function chosen(row)
	if row.own and not togglesOn() then return true end
	return FeatureToggles.Wanted(row.id)
end

-- In this version: its switch, and those of everything it cannot do without.
local function inVersion(row)
	if not Features.On(row.switch) then return false end
	for _, name in ipairs(row.with) do
		if not Features.On(name) then return false end
	end
	for _, need in ipairs(row.needs) do
		if not inVersion(byId[need]) then return false end
	end
	return true
end

-- The first cause in the order of SPEC-03 §8.6: the version, the module, the client, a function to turn on first.
function FeatureToggles.Why(id)
	local row = byId[id]
	if not row or not inVersion(row) then return "WHY_OFF_VERSION" end
	for _, name in ipairs(row.module) do
		if not MODULES[name].loaded() then return "WHY_OFF_MODULE", MODULES[name].name end
	end
	if row.client and row.client() then return "WHY_OFF_CLIENT" end
	for _, need in ipairs(row.needs) do
		if not chosen(byId[need]) then return "WHY_OFF_FIRST", need end
	end
	return nil
end

function FeatureToggles.IsOn(id)
	local row = byId[id]
	return row ~= nil and chosen(row) and FeatureToggles.Why(id) == nil
end

function FeatureToggles.AnyOn(ids)
	for _, id in ipairs(ids) do
		if FeatureToggles.IsOn(id) then return true end
	end
	return false
end

---------------------------------------------------------------------------------------------------------------------
-- What a module keeps (M23.4, SPEC-03 §8.5): the answer, and the paths that can change it
---------------------------------------------------------------------------------------------------------------------
-- Is the player's feature page part of this version (the switch `featuretoggles`)? Off, a function with a key of its own and
-- what it needs count as in v0.22.0: a module asks IsOn only where that was already so (SPEC-03 §8.9).
function FeatureToggles.Active() return togglesOn() end

-- The paths of the settings whose change may change IsOn(id) of one of `ids`: those of the functions and of everything they
-- need. Not the developer's switches, the modules or the client: they do not change while the addon runs.
function FeatureToggles.Paths(ids)
	local set = {}
	local function add(id)
		local row = byId[id]
		if not row then return end
		set[row.path] = true
		for _, need in ipairs(row.needs) do add(need) end
	end
	for _, id in ipairs(ids) do add(id) end
	return set
end

-- A module that works while at least one of `ids` does keeps the answer here and asks again only when a path that
-- concerns it changes (never in a tick, never per plate): f.on is the kept answer, f:Concerns(path) says whether a
-- CONFIG_CHANGED can matter, f:Read() asks again and returns true when the answer changed. It is made when the module
-- first needs it (this file loads after the modules), and counts as on until it is read.
local Follow = {}
Follow.__index = Follow
function Follow:Concerns(path) return self.paths[path] == true end
function Follow:Read()
	local on = FeatureToggles.AnyOn(self.ids)
	if on == self.on then return false end
	self.on = on
	return true
end
function FeatureToggles.Follow(ids)
	return setmetatable({ ids = ids, paths = FeatureToggles.Paths(ids), on = true }, Follow)
end

-- Returns true, or false and why: "unknown", "off" (the switch `featuretoggles`), the key of Why, or what Config:Set says.
function FeatureToggles.Set(id, on)
	local row = byId[id]
	if not row then return false, "unknown" end
	if not togglesOn() then return false, "off" end
	local why = FeatureToggles.Why(id)
	if why then return false, why end
	return Config:Set(row.path, on)
end

---------------------------------------------------------------------------------------------------------------------
-- *Turn on all but the optional* (SPEC-03 §8.7, SPEC-09 Q158)
---------------------------------------------------------------------------------------------------------------------
local running = false

function FeatureToggles.Running() return running end

-- Turns on every function that is on in a new installation, one a frame (all together they cost more than a frame may,
-- SPEC-03 §8.8), in the order of the list, so that what a function needs comes before it. The optional ones stay as the
-- player left them. A function that cannot be used now is wanted again all the same: it works when its cause ends.
-- `done(count)` is called in the frame after the last one. Returns true, or false and why: "off", "running", "read-only" or
-- "no timers".
function FeatureToggles.TurnOnStandard(done)
	if not togglesOn() then return false, "off" end
	if running then return false, "running" end
	if Config:IsReadOnly("account") then return false, "read-only" end
	local at, count = 0, 0
	local function step()
		while at < #FeatureToggles.LIST do
			at = at + 1
			local row = FeatureToggles.LIST[at]
			if not row.optional and not FeatureToggles.ONLY_BY_HAND[row.id] and not FeatureToggles.Wanted(row.id)
				and FeatureToggles.Shown(row) and Config:Set(row.path, true) then
				count = count + 1
				if ns.Scheduler.Frame(step) then return end
			end
		end
		running = false
		if done then done(count) end
	end
	running = ns.Scheduler.Frame(step)
	if not running then return false, "no timers" end
	return true
end

---------------------------------------------------------------------------------------------------------------------
-- /atw debug, section *Features (player)*, only with the switch on: ids and fixed words (the first lines to read when somebody writes
-- that something stopped working, risk R27)
---------------------------------------------------------------------------------------------------------------------
local WORDS = { WHY_OFF_VERSION = "version", WHY_OFF_MODULE = "module", WHY_OFF_CLIENT = "client" }

function FeatureToggles.DebugLines()
	local working, off, optional, waiting, missing, total = 0, {}, {}, {}, {}, 0
	for _, row in ipairs(FeatureToggles.LIST) do
		local why, what = FeatureToggles.Why(row.id)
		if not FeatureToggles.Shown(row) then
			total = total - 1
		elseif WORDS[why] then
			missing[#missing + 1] = ("%s (%s)"):format(row.id, WORDS[why])
		elseif not chosen(row) then
			local list = row.optional and optional or off
			list[#list + 1] = row.id
		elseif why then
			waiting[#waiting + 1] = ("%s (%s)"):format(row.id, what)
		else
			working = working + 1
		end
	end
	local function line(title, list)
		return ("%s: %d%s"):format(title, #list, #list > 0 and " · " .. concat(list, ", ") or "")
	end
	return {
		("functions: %d, working: %d"):format(#FeatureToggles.LIST + total, working),
		line("turned off by the player", off),
		line("optional, not turned on", optional),
		line("waiting for another one", waiting),
		line("not available", missing),
	}
end

-- PLAYER_LOGIN. Nothing with the switch off.
function FeatureToggles.Enable()
	if not togglesOn() then return false end
	if ns.addon and ns.addon.AddDebugSection then ns.addon:AddDebugSection(FeatureToggles.SECTION, FeatureToggles.DebugLines) end
	return true
end
if ns.OnEnable then ns.OnEnable(FeatureToggles.Enable) end

if ns.addon then ns.addon.FeatureToggles = FeatureToggles end
