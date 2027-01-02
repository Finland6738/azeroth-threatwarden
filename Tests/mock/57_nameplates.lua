-- Mock client, part: nameplates (M14.3, SPEC-10 §2, §3, §13; ADR 0023, 0024), with a log of every touch on a frame of
-- the game's plates. Threatwarden's own.
--
-- Imitates: the unit questions of the plates (UnitReaction, UnitIsTapDenied, UnitNameplateShowsWidgetsOnly,
-- UnitIsGameObject, UnitPlayerControlled, UnitIsBossMob, UnitLevel, UnitQuestTrivialLevelRange (M21.4), GetRaidTargetIndex), the parts (UnitHealth,
-- UnitHealthMax, UnitCastingInfo, UnitChannelInfo, UnitCastingDuration, UnitChannelDuration,
-- C_Secrets.ShouldUnitSpellCastingBeSecret), C_NamePlate
-- .GetNamePlateForUnit and .GetNamePlates, C_AddOns.IsAddOnLoaded, the events NAME_PLATE_CREATED,
-- NAME_PLATE_UNIT_ADDED, NAME_PLATE_UNIT_REMOVED and their FORBIDDEN_ twins, and the status bar methods of the
-- hand-overs: SetTimerDuration, SetVertexColorFromBoolean, SetAlphaFromBoolean, SetSpriteSheetCell (with IsForbidden and
-- IsProtected).
-- Dump (../WoW-Addons/docs/api.json, build 70170): system Unit (UnitReaction -> luaIndex nilable; the booleans not
-- nilable; UnitHealth(unit, usePredicted); UnitLevel names its argument `name`), NamePlate (GetNamePlateForUnit(unitToken,
-- includeForbidden) -> NamePlateFrame), RaidMarkers, AddOns (IsAddOnLoaded -> loadedOrLoading, loaded), SimpleStatusBarAPI,
-- SimpleRegionAPI and SimpleFrameAPI. Enum.StatusBarInterpolation and Enum.StatusBarTimerDirection are interface code
-- the dump does not list: their names here are an assumption [to be tried in game].
--
-- A unit (50_units.lua) gets these fields: reaction (1-8; default 2 for a hostile unit, 5 otherwise), tapDenied,
-- widgetsOnly, gameObject, playerControlled (default: isPlayer), bossMob, trivialRange (the player's, default 8), marker (1-8), health, maxHealth (100, 100),
-- cast = { kind = "cast" | "channel", name, texture, notInterruptible }, castSecret (C_Secrets
-- .ShouldUnitSpellCastingBeSecret, M14.6). A question may answer otherwise:
--   Mock.plates.Answer("boss", "reaction", "secret")   -- "secret", "nil", "error"; nil goes back to the plain answer
-- Questions: exists, isUnit, widgetsOnly, gameObject, isPlayer, playerControlled, canAttack (the unit is the second
-- argument), reaction, dead (M13.3), tapDenied, classification, bossMob, combat, level, trivial, marker, health, maxHealth,
-- name, castInfo, channelInfo, lock (only notInterruptible), duration. A missing API: Mock.Remove("UnitReaction") before the boot.
-- The answers are kept across Mock.Reload; the wrappers are installed only once a test asks for one (the budgets of
-- the other tests do not pay for them).
--
-- The game's plates (UI: a reload forgets them):
--   Mock.plates.Show("nameplate3", "boss", { forbidden, protected, noUnitFrame, guid })
--       (guid, M18.4: the unit's GUID from now on, as the server gives it: "Creature-0-...-<spawn>"; false for none)
--       takes a free base frame of the pool (or makes one: NAME_PLATE_CREATED(frame), or the FORBIDDEN_ twin), binds
--       the token and fires NAME_PLATE_UNIT_ADDED (FORBIDDEN_NAME_PLATE_UNIT_ADDED for a forbidden one)
--   Mock.plates.Hide("nameplate3")   fires the REMOVED event while the token still names the unit, frees the frame
--   Mock.plates.FrameOf("nameplate3"), Mock.plates.created (frames made), Mock.plates.Strict()
-- The log (Mock.plates.log, "name: what") gets an entry for every key of a game frame read through its metatable (a
-- method looked up: "read X", and "call X" when called) and every field written ("write X"); rawget reads nothing
-- through the metatable and logs nothing. Mock.plates.Touches({ IsForbidden = true }) lists the entries about any
-- other key. hooksecurefunc and HookScript on a game frame log too ("hooksecurefunc SetAlpha", "HookScript OnShow":
-- the whole entry is the key to allow).
--
-- M14.4 adds what the plate frames need:
--   Mock.plates.AsGame(fn, ...)   runs fn as the game's own code: its touches are not logged
--   Mock.plates.GameShow(frame)   the game shows a frame of its plates again (its OnShow script and hooks run)
--   Mock.plates.GameSetAlpha(frame, alpha)   the game's own SetAlpha on a frame of its plates (hooks included); the game
--                                 also does it by itself (alpha 1) when UNIT_FLAGS, UNIT_PHASE or
--                                 UNIT_CTR_OPTIONS of the plate's unit is fired
--   Mock.plates.BlockAlpha(mode)  "combat" (or "always"): SetAlpha on a game frame does nothing in combat lockdown and
--                                 fires ADDON_ACTION_BLOCKED(addon, "UnitFrame:SetAlpha()"), as a blocked action; nil: never
--   Mock.plates.GiveUnitFrame(token)   the game's handler makes the unit frame of a plate shown without one
--   Mock.plates.Quiet(on)         the log and the method wrappers off (the measures of SPEC-10 §11: what is counted is
--                                 the addon's work, not the log's)
-- hooksecurefunc on a game frame installs a wrapper that allocates nothing (the game's own hooks cost nothing here).
--
-- Strict widgets (Mock.plates.Strict(), for the tests of the hand-overs): a secret value given to any widget method
-- raises "secret value used: ...", except to the hand-overs SetValue, SetMinMaxValues, SetText, SetTexture,
-- SetTimerDuration, SetVertexColorFromBoolean, SetAlphaFromBoolean and SetSpriteSheetCell, which count it in
-- Mock.plates.handed[method].
local Mock, H = ...
local W = Mock.world

local units = Mock.units
local ui = Mock.ui
local records = ui.records

W.plates = W.plates or { answers = {}, addons = {} }
local answers = W.plates.answers

local plates = { log = {}, created = 0, handed = {} }
Mock.plates = plates

-- Units -------------------------------------------------------------------------------------------------------------
local function entity(unit, name)
	if type(unit) ~= "string" then
		if unit == nil then return nil end
		error("Usage: " .. name .. "(unit)", 3)
	end
	if issecretvalue(unit) then error(name .. ": a secret value is not a unit token", 3) end
	return units.Resolve(unit)
end

function UnitReaction(unit, other)
	local e, o = entity(unit, "UnitReaction"), entity(other, "UnitReaction")
	if not e or not o then return nil end
	if e.reaction then return e.reaction end
	return (e.hostile == true) ~= (o.hostile == true) and 2 or 5
end

function UnitIsTapDenied(unit)
	local e = entity(unit, "UnitIsTapDenied")
	return e ~= nil and e.tapDenied == true
end

function UnitNameplateShowsWidgetsOnly(unit)
	local e = entity(unit, "UnitNameplateShowsWidgetsOnly")
	return e ~= nil and e.widgetsOnly == true
end

function UnitIsGameObject(unit)
	local e = entity(unit, "UnitIsGameObject")
	return e ~= nil and e.gameObject == true
end

function UnitPlayerControlled(unit)
	local e = entity(unit, "UnitPlayerControlled")
	if not e then return false end
	if e.playerControlled ~= nil then return e.playerControlled == true end
	return e.isPlayer == true
end

function UnitIsBossMob(unit)
	local e = entity(unit, "UnitIsBossMob")
	return e ~= nil and e.bossMob == true
end

function UnitLevel(unit)
	local e = entity(unit, "UnitLevel")
	if e then return e.level or 60 end
	return 0
end

function UnitQuestTrivialLevelRange(unit)
	local e = entity(unit, "UnitQuestTrivialLevelRange")
	return e and e.trivialRange or 8
end

function GetRaidTargetIndex(unit)
	local e = entity(unit, "GetRaidTargetIndex")
	return e and e.marker or nil
end

function UnitHealth(unit, usePredicted)
	local e = entity(unit, "UnitHealth")
	if e then return e.health or 100 end
	return 0
end

function UnitHealthMax(unit)
	local e = entity(unit, "UnitHealthMax")
	if e then return e.maxHealth or 100 end
	return 0
end

-- name, displayName, textureID, startTimeMs, endTimeMs, isTradeskill, castID, notInterruptible, castingSpellID,
-- castBarID, delayTimeMs
function UnitCastingInfo(unit)
	local e = entity(unit, "UnitCastingInfo")
	local c = e and e.cast
	if not c or c.kind ~= "cast" then return nil end
	return c.name or "Test Spell", c.name or "Test Spell", c.texture or 136243, 1000, 2500, false, "Cast-0-1",
		c.notInterruptible, c.spellID or 1234, nil, 0
end

-- name, displayName, textureID, startTimeMs, endTimeMs, isTradeskill, notInterruptible, spellID, isEmpowered,
-- numEmpowerStages, castBarID
function UnitChannelInfo(unit)
	local e = entity(unit, "UnitChannelInfo")
	local c = e and e.cast
	if not c or c.kind ~= "channel" then return nil end
	return c.name or "Test Channel", c.name or "Test Channel", c.texture or 136243, 1000, 4000, false,
		c.notInterruptible, c.spellID or 1234, false, 0, nil
end

-- A duration object of the client (LuaDurationObject): a plain table here, one per unit and kind (made once: the
-- measures of SPEC-10 §11 count the addon's allocations, not the mock's).
local function duration(unit, name, kind)
	local e = entity(unit, name)
	local c = e and e.cast
	if not c or c.kind ~= kind then return nil end
	local made = rawget(e, "_durations")
	if not made then
		made = {}
		e._durations = made
	end
	local d = made[kind]
	if not d then
		d = { duration = kind, total = kind == "cast" and 1.5 or 3 }
		made[kind] = d
	end
	return d
end
function UnitCastingDuration(unit) return duration(unit, "UnitCastingDuration", "cast") end
function UnitChannelDuration(unit) return duration(unit, "UnitChannelDuration", "channel") end

-- Whether the casts of a unit answer secret (M14.6, for /atw debug only): true while its cast info is made secret by
-- Mock.plates.Answer(key, "castInfo" or "channelInfo", "secret") or its field castSecret is true.
C_Secrets = C_Secrets or {}
function C_Secrets.ShouldUnitSpellCastingBeSecret(unit)
	local e = entity(unit, "ShouldUnitSpellCastingBeSecret")
	if not e then return false end
	local a = answers[e.key]
	return e.castSecret == true or (a ~= nil and (a.castInfo == "secret" or a.channelInfo == "secret"))
end

-- Whether the maximum health of a unit answers secret (M20.2, SPEC-04 §11.1: the prediction before the health of an enemy
-- is read; the dump has none for UnitHealth): true while Mock.plates.Answer(key, "maxHealth", "secret") or the field
-- maxHealthSecret says so, or the unit's health itself is made secret.
function C_Secrets.ShouldUnitHealthMaxBeSecret(unit)
	local e = entity(unit, "ShouldUnitHealthMaxBeSecret")
	if not e then return false end
	local a = answers[e.key]
	return e.maxHealthSecret == true or (a ~= nil and a.maxHealth == "secret")
end

-- Answers that differ (secret, nil, error) ------------------------------------------------------------------------
-- global, question, which argument is the unit, which answer becomes secret (nil: every non-nil one), its type
local WRAPPED = {
	{ "UnitExists", "exists", 1, 1, "boolean" },
	{ "UnitIsUnit", "isUnit", 1, 1, "boolean" },
	{ "UnitNameplateShowsWidgetsOnly", "widgetsOnly", 1, 1, "boolean" },
	{ "UnitIsGameObject", "gameObject", 1, 1, "boolean" },
	{ "UnitIsPlayer", "isPlayer", 1, 1, "boolean" },
	{ "UnitPlayerControlled", "playerControlled", 1, 1, "boolean" },
	{ "UnitCanAttack", "canAttack", 2, 1, "boolean" },
	{ "UnitReaction", "reaction", 1, 1, "number" },
	{ "UnitIsTapDenied", "tapDenied", 1, 1, "boolean" },
	{ "UnitClassification", "classification", 1, 1, "string" },
	{ "UnitIsBossMob", "bossMob", 1, 1, "boolean" },
	{ "UnitIsDead", "dead", 1, 1, "boolean" },
	{ "UnitAffectingCombat", "combat", 1, 1, "boolean" },
	{ "UnitLevel", "level", 1, 1, "number" },
	{ "UnitQuestTrivialLevelRange", "trivial", 1, 1, "number" },
	{ "GetRaidTargetIndex", "marker", 1, nil, "number" },   -- no marker: nil, as the type of a secret is never hidden
	{ "UnitHealth", "health", 1, 1, "number" },
	{ "UnitHealthMax", "maxHealth", 1, 1, "number" },
	{ "UnitName", "name", 1, nil, "string" },
	{ "UnitCastingInfo", "castInfo", 1, nil, "string" },
	{ "UnitChannelInfo", "channelInfo", 1, nil, "string" },
	{ "UnitCastingInfo", "lock", 1, 8, "boolean" },
	{ "UnitChannelInfo", "lock", 1, 7, "boolean" },
	{ "UnitCastingDuration", "duration", 1, 1, "table" },
	{ "UnitChannelDuration", "duration", 1, 1, "table" },
}

local function secretAnswers(at, kind, n, ...)
	local out = { ... }
	if at and at > n then n = at end
	for i = 1, n do
		if (at == nil and out[i] ~= nil) or i == at then
			local plain = out[i]
			-- a secret that keeps what it hides, which the game's widgets see (SetSpriteSheetCell below)
			if plain ~= nil and (at ~= i or type(plain) == kind) then out[i] = Mock.SecretOf(plain)
			else out[i] = Mock.Secret(at == i and kind or type(plain)) end
		end
	end
	return unpack(out, 1, n)
end

local installed = false
local function install()
	if installed then return end
	installed = true
	for _, row in ipairs(WRAPPED) do
		local name, q, argAt, at, kind = row[1], row[2], row[3], row[4], row[5]
		local plain = rawget(_G, name)
		if type(plain) == "function" then
			_G[name] = function(...)
				local unit = select(argAt, ...)
				local e = type(unit) == "string" and not issecretvalue(unit) and units.Resolve(unit)
				local mode = e and answers[e.key] and answers[e.key][q]
				if mode == "error" then error(name .. ": the mock client fails (" .. q .. ")", 2) end
				if mode == "nil" then return nil end
				if mode == "secret" then return secretAnswers(at, kind, select("#", plain(...)), plain(...)) end
				return plain(...)
			end
		end
	end
end

local MODES = { secret = true, ["nil"] = true, error = true }
function plates.Answer(key, question, mode)
	if mode ~= nil and not MODES[mode] then error("Mock.plates.Answer: unknown mode " .. tostring(mode), 2) end
	answers[key] = answers[key] or {}
	answers[key][question] = mode
	install()
end

function plates.ResetAnswers()
	for key in pairs(answers) do answers[key] = nil end
end

if next(answers) then install() end

-- Other addons ------------------------------------------------------------------------------------------------------
-- Mock.plates.LoadAddon("Plater") before the boot (kept across Mock.Reload): IsAddOnLoaded answers true for it.
function plates.LoadAddon(name) W.plates.addons[name] = true end

-- GetCVarBool: the enemy nameplates (M14.7): W.plates.enemyShown = false turns them off, nil answers nil (the
-- pre-aggro count reads it too, M13.3: "secret" answers a secret boolean, "error" fails). And the plates outside the
-- screen (M22.3): W.plates.offscreen, the same values; `false` for W.plates.offscreen = "none" is a client without the
-- option, which answers nil.
if W.plates.enemyShown == nil then W.plates.enemyShown = true end
if W.plates.offscreen == nil then W.plates.offscreen = true end
function GetCVarBool(name)
	local shown
	if name == "nameplateShowEnemies" then
		shown = W.plates.enemyShown
	elseif name == "nameplateShowOffscreen" then
		shown = W.plates.offscreen
		if shown == "none" then return nil end
	else
		return nil
	end
	if shown == "secret" then return Mock.Secret("boolean") end
	if shown == "error" then error("GetCVarBool: the mock client fails", 2) end
	return shown
end

-- Behind the camera (M22.3, SPEC-11 §11): entity.behind = true puts a unit's plate behind it; Mock.plates.Answer(key,
-- "behind", "secret" | "nil" | "error") changes the answer. plates.behindAsked counts the questions.
plates.behindAsked = 0
C_NamePlateManager = C_NamePlateManager or {}
function C_NamePlateManager.IsNamePlateUnitBehindCamera(unit)
	plates.behindAsked = plates.behindAsked + 1
	local e = entity(unit, "IsNamePlateUnitBehindCamera")
	local mode = e and answers[e.key] and answers[e.key].behind
	if mode == "error" then error("IsNamePlateUnitBehindCamera: the mock client fails", 2) end
	if mode == "nil" then return nil end
	if mode == "secret" then return Mock.Secret("boolean") end
	return e ~= nil and e.behind == true
end

C_AddOns = C_AddOns or {}
function C_AddOns.IsAddOnLoaded(name)
	if type(name) ~= "string" then error("Usage: C_AddOns.IsAddOnLoaded(name)", 2) end
	local loaded = name == H.addonName or (H.loadedAddons ~= nil and H.loadedAddons[name] == true)
		or W.plates.addons[name] == true
	return loaded, loaded
end

-- Enumerations of the status bars (interface code) -----------------------------------------------------------------
Enum.StatusBarInterpolation = { Immediate = 0, ExponentialEaseOut = 1 }
Enum.StatusBarTimerDirection = { ElapsedTime = 0, RemainingTime = 1 }

-- Widget methods of the hand-overs ----------------------------------------------------------------------------------
-- Over those of the kit, which keeps what a widget was told (Mock.Look). Beside it here: the last duration handed to a
-- bar in `timer` (one table per bar, rewritten) and how many in `timers`; what SetVertexColorFromBoolean and
-- SetAlphaFromBoolean were given in `vertexFromBoolean` and `alphaFromBoolean`.
local bars = ui.kinds.StatusBar.methods
local handTimer = bars.SetTimerDuration
function bars.SetTimerDuration(self, d, interpolation, direction)
	local look = ui.rec(self, "SetTimerDuration").look
	local t = look.timer
	if not t then
		t = {}
		look.timer = t
	end
	t[1], t[2], t[3] = d, interpolation, direction
	look.timers = (look.timers or 0) + 1
	-- A secret duration is taken here. The kit refuses it (its fact V22, read in the documentation and not measured);
	-- Core/Compat/Plates.lua hands it under pcall, so a client that refuses leaves the bar without its fill.
	if not issecretvalue(d) then handTimer(self, d, interpolation, direction) end
end

local function keeping(methods, name, field)
	local plain = methods[name]
	methods[name] = function(self, value, yes, no)
		ui.rec(self, name).look[field] = { value, yes, no }
		return plain(self, value, yes, no)
	end
end
keeping(ui.Region.methods, "SetVertexColorFromBoolean", "vertexFromBoolean")
keeping(ui.Region.methods, "SetAlphaFromBoolean", "alphaFromBoolean")
keeping(ui.Frame.methods, "SetAlphaFromBoolean", "alphaFromBoolean")

-- A cell of a sheet, counted from 1, left to right, then down (the dump: cell a luaIndex, numRows, numColumns; [game]
-- the order is that of the game's SetRaidTargetIconTexture). The game draws a secret cell too: Mock.Look's `texCoord` is
-- the picture on the screen, for the tests. The texture then has the secret aspect TexCoords: GetTexCoord answers secrets
-- from then on, also after a readable SetTexCoord (only SetToDefaults would clear it).
local textures = ui.kinds.TextureBase.methods
function textures.SetSpriteSheetCell(self, cell, rows, columns)
	local record = ui.rec(self, "SetSpriteSheetCell")
	if type(cell) ~= "number" then error("Usage: SetSpriteSheetCell(cell, numRows, numColumns)", 2) end
	if issecretvalue(cell) then
		record.texCoordSecret = true
		cell = Mock.Reveal(cell)
		if cell == 0 then cell = 1 end   -- a secret made by hand hides no cell
	end
	local column, row = (cell - 1) % columns, math.floor((cell - 1) / columns)
	record.look.texCoord = { column / columns, (column + 1) / columns, row / rows, (row + 1) / rows }
end
local getTexCoord = textures.GetTexCoord
function textures.GetTexCoord(self)
	if ui.rec(self, "GetTexCoord").texCoordSecret then
		return Mock.Secret("number"), Mock.Secret("number"), Mock.Secret("number"), Mock.Secret("number")
	end
	return getTexCoord(self)
end
function ui.Named.methods.IsForbidden(self) return rawget(self, "_forbidden") == true end
function ui.Frame.methods.IsProtected(self)
	local protected = rawget(self, "_protected") == true
	return protected, protected
end

-- The game's nameplate frames ---------------------------------------------------------------------------------------
local defs = setmetatable({}, { __mode = "k" })   -- frame -> { name, token, forbidden }
local free = {}                                     -- frames of the pool without a unit
local byToken = {}

local quiet = 0      -- > 0: nothing is logged (a measure)
local asGame = 0     -- > 0: the game's own code runs (nothing logged, nothing blocked)
local silent = false -- Quiet(true): game frames hand out their plain methods, without a logging wrapper
local blockAlpha = nil
-- The entry is "name: what" or "name: what key": built only when it is logged (a measure allocates nothing here).
local function log(name, what, key)
	if quiet > 0 or asGame > 0 then return end
	plates.log[#plates.log + 1] = tostring(name) .. ": " .. what .. (key ~= nil and (" " .. tostring(key)) or "")
end

function plates.Quiet(on)
	if on and not silent then quiet = quiet + 1 elseif not on and silent then quiet = quiet - 1 end
	silent = on and true or false
end

function plates.AsGame(fn, ...)
	asGame = asGame + 1
	local ok, err = pcall(fn, ...)
	asGame = asGame - 1
	if not ok then error(err, 2) end
end

function plates.BlockAlpha(mode)
	if mode ~= nil and mode ~= "combat" and mode ~= "always" then error("Mock.plates.BlockAlpha: " .. tostring(mode), 2) end
	blockAlpha = mode
end

-- A blocked SetAlpha: nothing happens on the frame, the client blames the addon.
local function alphaBlocked()
	if asGame > 0 then return false end
	if blockAlpha == "always" or (blockAlpha == "combat" and InCombatLockdown()) then
		Mock.Fire("ADDON_ACTION_BLOCKED", H.addonName, "UnitFrame:SetAlpha()")
		return true
	end
	return false
end
function plates.ClearLog() for i = #plates.log, 1, -1 do plates.log[i] = nil end end
function plates.IsGameFrame(value) return type(value) == "table" and defs[value] ~= nil end

-- The entries of the log about a key not in `allowed` (a set of method or field names).
function plates.Touches(allowed)
	local out = {}
	for _, entry in ipairs(plates.log) do
		local what = entry:match(": (.+)$")
		local key = what:match("^read (.+)$") or what:match("^call (.+)$") or what:match("^write (.+)$") or what
		if not (allowed and allowed[key]) then out[#out + 1] = entry end
	end
	return out
end

-- The frames of the game are parented, as in the client, to WorldFrame: the interface's scale does not reach them.
WorldFrame = CreateFrame("Frame", "WorldFrame")
WorldFrame:SetAllPoints(nil)

local gameMeta = {
	__index = function(self, key)
		local d = defs[self]
		local value = d.index(self, key)
		if key == "SetAlpha" then value = plates.gameSetAlpha end
		if silent then return value end
		log(d.name, "read", key)
		if type(value) == "function" then
			return function(me, ...)
				log(d.name, "call", key)
				return value(me, ...)
			end
		end
		return value
	end,
	__newindex = function(self, key, value)
		log(defs[self].name, "write", key)
		rawset(self, key, value)
	end,
}

local function makeGame(objectType, name, parent, forbidden, protected)
	local frame = CreateFrame(objectType, nil, parent)
	rawset(frame, "_forbidden", forbidden == true)
	rawset(frame, "_protected", protected == true)
	defs[frame] = { name = name, forbidden = forbidden == true, index = getmetatable(frame).__index }
	return setmetatable(frame, gameMeta)
end

local function newPlate(forbidden, protected)
	plates.created = plates.created + 1
	local name = "NamePlate" .. plates.created
	local plate = makeGame("Frame", name, WorldFrame, forbidden, protected)
	Mock.Fire(forbidden and "FORBIDDEN_NAME_PLATE_CREATED" or "NAME_PLATE_CREATED", plate)
	return plate
end

-- The plate of a token, nil when it has none.
function plates.FrameOf(token) return byToken[token] end

function plates.Show(token, key, opts)
	opts = opts or {}
	if opts.guid ~= nil then units.Get(key).guid = opts.guid end   -- a fixed GUID for the plate's unit (M18.4)
	if byToken[token] then error("Mock.plates.Show: " .. token .. " already has a plate", 2) end
	local plate
	for i, frame in ipairs(free) do
		if defs[frame].forbidden == (opts.forbidden == true) then
			plate = table.remove(free, i)
			break
		end
	end
	plate = plate or newPlate(opts.forbidden, opts.protected)
	defs[plate].token = token
	byToken[token] = plate
	rawset(plate, "_protected", opts.protected == true)
	ui.setShown(plate, true)
	if opts.noUnitFrame then
		rawset(plate, "UnitFrame", nil)
	elseif rawget(plate, "UnitFrame") == nil then
		rawset(plate, "UnitFrame", makeGame("Button", defs[plate].name .. ".UnitFrame", plate, opts.forbidden,
			opts.protected))
	end
	if opts.forbidden then
		W.units.tokens[token] = key
		Mock.Fire("FORBIDDEN_NAME_PLATE_UNIT_ADDED", token)
	else
		units.SetToken(token, key)
	end
	return plate
end

-- The game's handler makes the unit frame of a plate shown with { noUnitFrame = true } (it had not run yet).
function plates.GiveUnitFrame(token)
	local plate = byToken[token]
	if not plate then error("Mock.plates.GiveUnitFrame: " .. token .. " has no plate", 2) end
	if rawget(plate, "UnitFrame") == nil then
		rawset(plate, "UnitFrame", makeGame("Button", defs[plate].name .. ".UnitFrame", plate, defs[plate].forbidden,
			rawget(plate, "_protected")))
	end
	return rawget(plate, "UnitFrame")
end

function plates.Hide(token)
	local plate = byToken[token]
	if not plate then error("Mock.plates.Hide: " .. token .. " has no plate", 2) end
	if defs[plate].forbidden then
		Mock.Fire("FORBIDDEN_NAME_PLATE_UNIT_REMOVED", token)
		W.units.tokens[token] = nil
	else
		units.SetToken(token, nil)
	end
	byToken[token], defs[plate].token = nil, nil
	ui.setShown(plate, false)
	free[#free + 1] = plate
end

local function plateOf(token)
	if token == "target" then
		local target = W.player.target
		if not target then return nil end
		for t, plate in pairs(byToken) do
			if W.units.tokens[t] == target then return plate end
		end
		return nil
	end
	return byToken[token]
end

C_NamePlate = {}
function C_NamePlate.GetNamePlateForUnit(unitToken, includeForbidden)
	if type(unitToken) ~= "string" or issecretvalue(unitToken) then
		error("Usage: C_NamePlate.GetNamePlateForUnit(unitToken, includeForbidden)", 2)
	end
	local plate = plateOf(unitToken)
	if plate and defs[plate].forbidden and not includeForbidden then return nil end
	return plate
end

function C_NamePlate.GetNamePlates(includeForbidden)
	local out = {}
	for _, plate in pairs(byToken) do
		if includeForbidden or not defs[plate].forbidden then out[#out + 1] = plate end
	end
	return out
end

-- SetAlpha of a game frame: blocked when a test says so.
function plates.gameSetAlpha(self, alpha)
	if alphaBlocked() then return end
	return ui.Frame.methods.SetAlpha(self, alpha)
end

-- Hooks on a game frame log (M14.4 allows hooksecurefunc(unitFrame, "SetAlpha") and HookScript("OnShow")). The wrapper
-- of a hook on a game frame allocates nothing (the original's first two answers are returned).
local plainHook = hooksecurefunc
function hooksecurefunc(a, b, c)
	if not plates.IsGameFrame(a) then return plainHook(a, b, c) end
	log(defs[a].name, "hooksecurefunc", b)
	local original = a[b]
	assert(type(original) == "function", "hooksecurefunc: " .. tostring(b) .. " is not a function")
	local wrapper = function(...)
		local r1, r2 = original(...)
		c(...)
		return r1, r2
	end
	a[b] = wrapper
	Mock.secureHooks[wrapper] = true
end

-- The game shows a frame of its plates again: its OnShow runs (script and hooks).
function plates.GameShow(frame)
	plates.AsGame(function()
		local record = records[frame]
		record.shown, record.reported = true, ui.visible(frame)
		ui.run(frame, "OnShow")
	end)
end

-- The game's own SetAlpha on a frame of its plates (through the hooks the addon put on it).
function plates.GameSetAlpha(frame, alpha)
	plates.AsGame(function() frame:SetAlpha(alpha) end)
end

-- The game's unit frame of a nameplate puts its own alpha back to 1 at these events of its unit
-- (CompactUnitFrame_OnEvent -> CompactUnitFrame_UpdateCenterStatusIcon -> frame:SetAlpha(1); the nameplates' option
-- tables have no range fading), read in the public copy of Forever's interface code, branch `forever`, on 2026-12-31.
-- The game registered first, so it runs before the addon's handlers.
local RESTORES = { UNIT_FLAGS = true, UNIT_PHASE = true, UNIT_CTR_OPTIONS = true }
local fire = Mock.Fire
function Mock.Fire(event, ...)
	if RESTORES[event] then
		local unit = ...
		local plate = unit ~= nil and byToken[unit]
		local unitFrame = plate and rawget(plate, "UnitFrame")
		if unitFrame and not defs[plate].forbidden then plates.GameSetAlpha(unitFrame, 1) end
	end
	return fire(event, ...)
end
local plainHookScript = ui.ScriptRegion.methods.HookScript
function ui.ScriptRegion.methods.HookScript(self, name, fn)
	if plates.IsGameFrame(self) then log(defs[self].name, "HookScript", name) end
	return plainHookScript(self, name, fn)
end

-- Strict widgets ---------------------------------------------------------------------------------------------------
local HAND_OVERS = { SetValue = true, SetMinMaxValues = true, SetText = true, SetTexture = true,
	SetTimerDuration = true, SetVertexColorFromBoolean = true, SetAlphaFromBoolean = true, SetSpriteSheetCell = true }
plates.HAND_OVERS = HAND_OVERS

local strict = false
function plates.Strict()
	if strict then return end
	strict = true
	for _, kind in pairs(ui.kinds) do
		local methods = kind.methods
		local names = {}
		for name in pairs(methods) do names[#names + 1] = name end
		for _, name in ipairs(names) do
			local fn = methods[name]
			methods[name] = function(self, ...)
				for i = 1, select("#", ...) do
					if issecretvalue((select(i, ...))) then
						if not HAND_OVERS[name] then error("secret value used: given to " .. name, 2) end
						plates.handed[name] = (plates.handed[name] or 0) + 1
					end
				end
				return fn(self, ...)
			end
		end
	end
end
