-- Config, the loading: the problems found and `corrupt`, the cleaning by the rules, the migrations, Config:Load (SPEC-02 §3.4,
-- ADR 0005). The last part of Core/Config.lua (M29.4): it removes the private table of the parts.
local _, ns = ...
local Config, P = ns.Config, ns.ConfigParts

local type, pairs, ipairs, pcall, tostring, next = type, pairs, ipairs, pcall, tostring, next
local floor = math.floor
local isFinite, copy, violation, pairViolation = Config.IsFinite, Config.Copy, Config.Violation, Config.PairViolation
local emit, split, locate, defaultAt, rulePaths = P.emit, P.split, P.locate, P.defaultAt, P.rulePaths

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

ns.ConfigParts = nil   -- the last part: nothing but Config is left on ns
