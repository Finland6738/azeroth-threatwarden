-- Compat, the units, the group and the game's raid frames (SPEC-01 §8.2, SPEC-07 §3.3, ADR 0021). A part of
-- Core/Compat.lua (ADR 0045).
local _, ns = ...
local Compat, P = ns.Compat, ns.CompatParts

local _G, type, pcall = _G, type, pcall
local AVAILABLE, MISSING, RESTRICTED, index, Resolve, IsSecret, plainString, plainNumber =
	P.AVAILABLE, P.MISSING, P.RESTRICTED, P.index, P.Resolve, P.IsSecret, P.plainString, P.plainNumber

---------------------------------------------------------------------------------------------------------------------
-- Units and the group (M2.2: Data/TargetTracker.lua, Data/ThreatScanner.lua). Allocation-free, unlike Call and First:
-- they run on every scan of the threat tick (ARC-06). Each answers the value, or nil and why it is missing ("missing",
-- "error", "secret"); a secret answer is never kept (ARC-11). An argument that is a secret or not a string is
-- "no-unit", without a call.
---------------------------------------------------------------------------------------------------------------------
local Unit = {}
Compat.Unit = Unit

local function unitArg(unit) return type(unit) == "string" and not IsSecret(unit) end

-- The first value of path(a, b) under pcall, checked for secrecy.
local function one(path, a, b)
	local fn = Resolve(path)
	if type(fn) ~= "function" then return nil, "missing" end
	local ok, value = pcall(fn, a, b)
	if not ok then return nil, "error" end
	if IsSecret(value) then return nil, "secret" end
	return value, nil
end

-- A boolean question about one or two units: true, false, or nil and the reason. `own`: the tokens are the addon's
-- own (Compat.OwnUnit below), not checked again.
local function ask(path, a, b, own)
	if not own and (not unitArg(a) or (b ~= nil and not unitArg(b))) then return nil, "no-unit" end
	local value, reason = one(path, a, b)
	if reason then return nil, reason end
	return value == true or (value ~= nil and value ~= false and value ~= 0), nil
end

-- The readers that differ only by the name of the API are made from it (M29.2: one closure each weighs less than one
-- function each). One unit or two (`2`); `own...`: about the addon's own tokens, for Compat.OwnUnit below.
local function askOf(path) return function(unit) return ask(path, unit) end end
local function askOf2(path) return function(unit, other) return ask(path, unit, other) end end
local function ownOf(path) return function(unit) return ask(path, unit, nil, true) end end
local function ownOf2(path) return function(unit, other) return ask(path, unit, other, true) end end

Unit.Exists = askOf("UnitExists")
Unit.IsDead = askOf("UnitIsDead")
Unit.CanAttack = askOf2("UnitCanAttack")
Unit.IsUnit = askOf2("UnitIsUnit")
Unit.AffectingCombat = askOf("UnitAffectingCombat")
-- Whether the player behind a group member is connected (M22.4): true, false, or nil and why (only a readable boolean).
function Unit.Connected(unit)
	if not unitArg(unit) then return nil, "no-unit" end
	local value, reason = one("UnitIsConnected", unit)
	if reason then return nil, reason end
	if type(value) ~= "boolean" then return nil, "nil" end
	return value, nil
end

-- A non-empty string answer (GUID, name, role), or nil and the reason ("nil" when the client gave none).
local function text(path, unit, own)
	if not own and not unitArg(unit) then return nil, "no-unit" end
	local value, reason = one(path, unit)
	if reason then return nil, reason end
	value = plainString(value)
	if value == nil then return nil, "nil" end
	return value, nil
end

-- The GUID of a unit [probe P9: readable and stable in instances?].
function Unit.GUID(unit) return text("UnitGUID", unit) end
-- The two parts of a player's name as they are shown (ADR 0042): on WoW Forever, which has no realms, the second answer
-- of UnitName is the surname (seen in the game for the player; for the others not yet). `name` alone for a mob or a pet,
-- where there is a realm, or when the second answer is missing or secret: a surname is never guessed.
local function withSurname(unit, name, second)
	if IsSecret(second) or not plainString(second) or name:find(" ", 1, true) or Unit.IsPlayer(unit) ~= true
		or plainString((one("GetNormalizedRealmName"))) or plainString((one("GetRealmName"))) then
		return name
	end
	return name .. " " .. second
end

-- The name shown for a unit, "Name Surname" for a player (never stored outside the sessions, SPEC-02 §1; there it has
-- the form of Session.SavedName) [probe P9].
function Unit.Name(unit)
	if not unitArg(unit) then return nil, "no-unit" end
	local fn = Resolve("UnitName")
	if type(fn) ~= "function" then return nil, "missing" end
	local ok, name, second = pcall(fn, unit)
	if not ok then return nil, "error" end
	if IsSecret(name) then return nil, "secret" end
	name = plainString(name)
	if name == nil then return nil, "nil" end
	return withSurname(unit, name, second), nil
end

-- A token naming the unit of a readable GUID now (UnitTokenFromGUID, nilable in the dump; M7, SPEC-07 §1.3), or nil and
-- why: "no-guid" (not a plain string, or a secret: never handed to the client), "nil" (no token names it), "missing",
-- "error", "secret". Allocation-free: the multi-mob tick finds a mob again with it [probe P5, P9].
function Unit.TokenFromGUID(guid)
	if type(guid) ~= "string" or guid == "" or IsSecret(guid) then return nil, "no-guid" end
	local value, reason = one("UnitTokenFromGUID", guid)
	if reason then return nil, reason end
	value = plainString(value)
	if value == nil then return nil, "nil" end
	return value, nil
end

-- Whether the client permits comparing two unit tokens (C_Secrets.CanCompareUnitTokens; M7, SPEC-07 §1.3): true or
-- false, or nil and why ("no-unit", "missing", "error", "secret"). Only a readable true lets Data/MobTracker.lua ask
-- UnitIsUnit about two mobs without GUIDs; any other answer means "cannot tell them apart" [probe P9].
function Unit.CanCompare(unit, other)
	if not unitArg(other) then return nil, "no-unit" end
	return ask("C_Secrets.CanCompareUnitTokens", unit, other)
end

-- The creature number of a mob from a readable GUID ("Creature-0-1-2-3-<npcID>-<spawn>", or "Vehicle-..."): the sixth
-- field, a whole number; nil and why otherwise ("no-guid": not a plain string or secret; "not-creature": a player, a
-- pet or another kind). Reads only the string it is given, never the game (SPEC-02 §4.1: `npc`, never the whole GUID).
function Unit.NpcID(guid)
	if type(guid) ~= "string" or IsSecret(guid) then return nil, "no-guid" end
	local kind, id = guid:match("^(%a+)%-[^-]*%-[^-]*%-[^-]*%-[^-]*%-(%d+)%-")
	if kind ~= "Creature" and kind ~= "Vehicle" then return nil, "not-creature" end
	return tonumber(id), nil
end

-- The classification of a unit ("normal", "elite", "rare", "rareelite", "worldboss", "minus"...) [probe P5].
function Unit.Classification(unit) return text("UnitClassification", unit) end

-- The questions of the plate registry (M14.3, SPEC-10 §2.1, §6) and of the pre-aggro (M13.3, SPEC-07 §9.4): booleans
-- like `ask` (the dump gives non-nilable booleans), or nil and why [probe P13, P14: which are secret on the mobs].
Unit.IsPlayer = askOf("UnitIsPlayer")
Unit.PlayerControlled = askOf("UnitPlayerControlled")
Unit.IsTapDenied = askOf("UnitIsTapDenied")
Unit.WidgetsOnly = askOf("UnitNameplateShowsWidgetsOnly")
Unit.IsGameObject = askOf("UnitIsGameObject")
Unit.IsBossMob = askOf("UnitIsBossMob")

-- A whole number of the client between low and high, or nil and why ("nil": no answer, or another number or type).
local function whole(path, unit, other, low, high, own)
	if not own and (not unitArg(unit) or (other ~= nil and not unitArg(other))) then return nil, "no-unit" end
	local value, reason = one(path, unit, other)
	if reason then return nil, reason end
	value = plainNumber(value)
	if value == nil or value < low or value > high or value % 1 ~= 0 then return nil, "nil" end
	return value, nil
end

-- The reaction of `unit` towards `other` (UnitReaction, a luaIndex nilable in the dump): 1 (hated) to 8 (exalted); up
-- to 3 hostile, 4 neutral, 5 or more friendly. nil and why otherwise.
function Unit.Reaction(unit, other)
	if not unitArg(other) then return nil, "no-unit" end
	return whole("UnitReaction", unit, other, 1, 8)
end

-- The level of a unit (UnitLevel: the dump names the argument `name`, the client takes the token): a whole number, -1
-- for a level the game writes "??"; nil and why otherwise. A secret level never becomes a text (SPEC-10 §2.2).
function Unit.Level(unit) return whole("UnitLevel", unit, nil, -1, 1000) end

-- The same questions for the addon's own tokens (M14.6, SPEC-10 §11): Data/Plates.lua asks them only about
-- "nameplate1".."nameplate40" (strings it made from constant text, Plates.TOKEN_LIST) and "player", never a token of an
-- event or another module, so the secrecy check of the token is not made again (about 640 checks when 40 plates turn
-- on). The answers are checked as in Compat.Unit; nothing else may call these.
local OwnUnit = {}
Compat.OwnUnit = OwnUnit
OwnUnit.Exists = ownOf("UnitExists")
OwnUnit.IsUnit = ownOf2("UnitIsUnit")
OwnUnit.CanAttack = ownOf2("UnitCanAttack")
OwnUnit.AffectingCombat = ownOf("UnitAffectingCombat")
OwnUnit.IsPlayer = ownOf("UnitIsPlayer")
OwnUnit.PlayerControlled = ownOf("UnitPlayerControlled")
OwnUnit.IsTapDenied = ownOf("UnitIsTapDenied")
OwnUnit.WidgetsOnly = ownOf("UnitNameplateShowsWidgetsOnly")
OwnUnit.IsGameObject = ownOf("UnitIsGameObject")
OwnUnit.IsBossMob = ownOf("UnitIsBossMob")
function OwnUnit.Classification(unit) return text("UnitClassification", unit, true) end
function OwnUnit.Reaction(unit, other) return whole("UnitReaction", unit, other, 1, 8, true) end

-- The seven questions of the pre-aggro count (M13.3, SPEC-07 §9.4, §9.7) about the registry's tokens: Data/PreAggro.lua
-- asks them only about the strings of Plates.TOKEN_LIST and "player", as Data/Plates.lua does (the secrecy check of the
-- token is not made again: about 320 checks a second with 40 plates). Stricter than Compat.Unit: the dump gives
-- non-nilable booleans, so an answer that is not a boolean (nil included) is no answer ("nil"), never `false`, as probe
-- P13 counts it; a secret answer is nil and "secret". Data/Proximity.lua (M21.4, SPEC-11 §6.1) asks the same seven, about
-- the same strings. Nothing else may call these.
local function flag(path, a, b)
	local value, reason = one(path, a, b)
	if reason then return nil, reason end
	if type(value) ~= "boolean" then return nil, "nil" end
	return value, nil
end

local function flagOf(path) return function(unit) return flag(path, unit) end end
local function flagOf2(path) return function(unit, other) return flag(path, unit, other) end end

local CountUnit = {}
Compat.CountUnit = CountUnit
CountUnit.Exists = flagOf("UnitExists")
CountUnit.IsPlayer = flagOf("UnitIsPlayer")
CountUnit.PlayerControlled = flagOf("UnitPlayerControlled")
CountUnit.CanAttack = flagOf2("UnitCanAttack")
function CountUnit.Reaction(unit, other) return whole("UnitReaction", unit, other, 1, 8, true) end
CountUnit.IsDead = flagOf("UnitIsDead")
CountUnit.IsTapDenied = flagOf("UnitIsTapDenied")
CountUnit.AffectingCombat = flagOf("UnitAffectingCombat")

-- The class file ("WARRIOR"...), the second value of UnitClass.
function Unit.Class(unit)
	if not unitArg(unit) then return nil, "no-unit" end
	local fn = Resolve("UnitClass")
	if type(fn) ~= "function" then return nil, "missing" end
	local ok, _, classFile = pcall(fn, unit)
	if not ok then return nil, "error" end
	if IsSecret(classFile) then return nil, "secret" end
	classFile = plainString(classFile)
	if classFile == nil then return nil, "nil" end
	return classFile, nil
end

-- The fixed English name of the race ("Human", "Tauren", "Scourge"...), the second value of UnitRace, or nil and why
-- (M21.3, SPEC-11 §2.3: the interaction distances differ per race; asked for "player" only) [probe P19].
function Unit.Race(unit)
	if not unitArg(unit) then return nil, "no-unit" end
	local fn = Resolve("UnitRace")
	if type(fn) ~= "function" then return nil, "missing" end
	local ok, _, race = pcall(fn, unit)
	if not ok then return nil, "error" end
	if IsSecret(race) then return nil, "secret" end
	race = plainString(race)
	if race == nil then return nil, "nil" end
	return race, nil
end

-- The character's class for the ability table (M16.3, SPEC-04 §9.1 F1): the classFilename, the first value of
-- UnitClassBase ("WARRIOR"...), or nil and why ("no-unit", "missing", "error", "secret", "nil") [probe P15].
function Unit.ClassBase(unit)
	if not unitArg(unit) then return nil, "no-unit" end
	local classFile, reason = one("UnitClassBase", unit)
	if reason then return nil, reason end
	classFile = plainString(classFile)
	if classFile == nil then return nil, "nil" end
	return classFile, nil
end

local ROLES = { TANK = "TANK", HEALER = "HEALER", DAMAGER = "DAMAGER" }
-- The assigned role: "TANK", "HEALER", "DAMAGER"; nil for NONE (reason "none") or when unknown [probe P9].
function Unit.Role(unit)
	local role, reason = text("UnitGroupRolesAssigned", unit)
	if reason then return nil, reason end
	if ROLES[role] then return ROLES[role], nil end
	return nil, "none"
end

-- The wider tank detection (M15.2, SPEC-10 §15.10, SPEC-09 Q83), asked by Data/ThreatScanner.lua only for a unit
-- without an assigned role. Each answers true or false, or nil and why: "no-unit", "missing", "error", "secret", or
-- "nil" for an answer that is not a boolean (nothing is guessed: such an answer says nothing).
-- Whether the unit is a main tank of the raid: GetPartyAssignment("MAINTANK", unit), in the dump only among the globals
-- (no signature), so it is called under pcall like every other [to be tried in game: does Forever answer it?].
function Unit.MainTank(unit)
	if not unitArg(unit) then return nil, "no-unit" end
	local value, reason = one("GetPartyAssignment", "MAINTANK", unit)
	if reason then return nil, reason end
	if type(value) ~= "boolean" then return nil, "nil" end
	return value, nil
end

-- Whether the game sees a tank aura on the unit (a stance, a form, a presence): UnitHasEffectivelyTankAura(unit), system
-- Unit, argument nilable, `bool` [to be tried in game: which forms answer true for each tank class].
function Unit.EffectiveTank(unit)
	if not unitArg(unit) then return nil, "no-unit" end
	local value, reason = one("UnitHasEffectivelyTankAura", unit)
	if reason then return nil, reason end
	if type(value) ~= "boolean" then return nil, "nil" end
	return value, nil
end

-- The game's colour of a class file: r, g, b in 0..1, or nil (unknown class, no API, a secret or bad answer).
function Compat.ClassColor(classFile)
	if type(classFile) ~= "string" or IsSecret(classFile) then return nil end
	local fn = Resolve("C_ClassColor.GetClassColor")
	if type(fn) ~= "function" then return nil end
	local ok, color = pcall(fn, classFile)
	if not ok or IsSecret(color) or type(color) ~= "table" then return nil end
	local r, g, b = plainNumber(color.r), plainNumber(color.g), plainNumber(color.b)
	if r and g and b then return r, g, b end
	return nil
end

local Group = {}
Compat.Group = Group

-- true / false (false when the client cannot say).
function Group.InGroup() return (one("IsInGroup")) == true end
function Group.InRaid() return (one("IsInRaid")) == true end

-- How many members, the player included (0 when not in a group or unknown).
function Group.Size()
	local n = plainNumber((one("GetNumGroupMembers")))
	if n and n > 0 then return math.floor(n) end
	return 0
end

-- The player's own raidN index (UnitInRaid("player")), nil when not in a raid or unknown.
function Group.RaidIndex()
	local n = plainNumber((one("UnitInRaid", "player")))
	if n and n >= 1 then return math.floor(n) end
	return nil
end

---------------------------------------------------------------------------------------------------------------------
-- The game's party and raid frames (M8.3, SPEC-07 §3.3, ADR 0021): found by name, READ only, out of combat only.
---------------------------------------------------------------------------------------------------------------------
-- The frames of the game's own Compact Raid Frames are secure code. They are never written to, hooked, anchored to or
-- parented to: this is the one place that touches them, and it only reads, out of combat (InCombatLockdown false):
--   * the frame by its global name with rawget (the dump lists the CompactUnitFrame_* functions but no frame by name,
--     so a missing name is an answer, PRB-05);
--   * its `unit` field (or `displayedUnit`) with rawget, never through the frame's metatable;
--   * IsVisible(), GetRect() and GetEffectiveScale(), the three reads of SimpleScriptRegionAPI and SimpleFrameAPI in
--     the dump, each under pcall; a secret, an error or an answer of the wrong type is a frame that is not there;
--   * with `members` (the group distance labels, M22.4), the same three reads on the frame's power bar: its field
--     `powerBar` (`ManaBar` on a classic party frame), read with rawget, to know how tall the bar is. A bar that is
--     missing, hidden, secret, failed or outside its frame is no bar: the caller uses a fixed strip instead.
-- No other method is called on them and no field of theirs is set. Whether these reads are harmless on Forever, and
-- the frame names themselves, are [probe P11, to be tried in game] (SPEC-09 Q29, R14).
local RaidFrames = {}
Compat.RaidFrames = RaidFrames

-- The names looked for, in the order a mark takes them: the party frames, the raid frames without groups, the raid
-- frames kept in groups. `kinds[i]` is "party", "raid" or "group".
RaidFrames.NAMES, RaidFrames.KINDS = {}, {}
do
	local names, kinds = RaidFrames.NAMES, RaidFrames.KINDS
	local function add(name, kind) names[#names + 1], kinds[#kinds + 1] = name, kind end
	for i = 1, 5 do add("CompactPartyFrameMember" .. i, "party") end
	for i = 1, 40 do add("CompactRaidFrame" .. i, "raid") end
	for g = 1, 8 do
		for m = 1, 5 do add("CompactRaidGroup" .. g .. "Member" .. m, "group") end
	end
end
RaidFrames.MAX = 40   -- frames handed out by one Collect (the pool of marks)

-- The classic party frames (not *raid style*; M22.4, SPEC-11 §12.1 row 7): the fields MemberFrame1-4 of the game's
-- PartyFrame, found with rawget, their unit in `unitToken`. Looked for only when Collect is asked for them.
RaidFrames.MEMBERS = { "MemberFrame1", "MemberFrame2", "MemberFrame3", "MemberFrame4" }

-- What the last Collect found (numbers only, for /atw debug and the card).
RaidFrames.stats = { party = 0, raid = 0, group = 0, visible = 0, failed = 0, collects = 0, refused = 0 }
-- The same for the Collects with the classic party frames (the group bands): the heatmap's numbers stay its own. `bars`
-- and `strips`: of the frames handed out by the last Collect, those whose power bar was read and those without one.
RaidFrames.memberStats = { party = 0, raid = 0, group = 0, member = 0, visible = 0, failed = 0, collects = 0,
	refused = 0, bars = 0, strips = 0 }

-- InCombatLockdown without allocating: true, false, or nil when the client cannot say.
local function lockdown()
	local v = one("C_RestrictedActions.InCombatLockdown")
	if v == nil then v = one("InCombatLockdown") end
	if type(v) ~= "boolean" then return nil end
	return v
end

local function unitField(frame, name)
	local unit = rawget(frame, name)
	if IsSecret(unit) or type(unit) ~= "string" or unit == "" then return nil end
	return unit
end

local function readUnit(frame, classic)
	if classic then
		local unit = unitField(frame, "unitToken")
		if unit then return unit end
	end
	return unitField(frame, "unit") or unitField(frame, "displayedUnit")
end

local function method(frame, name)
	local ok, value = pcall(index, frame, name)
	if not ok or IsSecret(value) or type(value) ~= "function" then return nil end
	return value
end

local function number(v)
	if IsSecret(v) or type(v) ~= "number" or v ~= v then return nil end
	return v
end

-- One frame: "hidden", "read" (with unit, left, bottom, width, height in UIParent's coordinates and the scale of the frame
-- against UIParent's) or "failed".
local function readFrame(frame, parentScale, classic)
	local isVisible, getRect, getScale = method(frame, "IsVisible"), method(frame, "GetRect"),
		method(frame, "GetEffectiveScale")
	if not (isVisible and getRect and getScale) then return "failed" end
	local ok, visible = pcall(isVisible, frame)
	if not ok or IsSecret(visible) or type(visible) ~= "boolean" then return "failed" end
	if not visible then return "hidden" end
	local unit = readUnit(frame, classic)
	local okRect, left, bottom, width, height = pcall(getRect, frame)
	local okScale, scale = pcall(getScale, frame)
	if not okRect or not okScale then return "failed" end
	left, bottom, width, height, scale = number(left), number(bottom), number(width), number(height), number(scale)
	if not (left and bottom and width and height and scale) or scale <= 0 or width <= 0 or height <= 0 then
		return "failed"
	end
	if not unit then return "hidden" end   -- a frame without a unit shows nobody
	local k = scale / parentScale
	return "read", unit, left * k, bottom * k, width * k, height * k, k
end

-- The power bar of a frame just read (rectangle in UIParent's coordinates): its bottom and height, or nil when there is no
-- bar to trust. The field is `powerBar` on a compact frame and `ManaBar` on a classic party frame (rawget, never the
-- frame's metatable); the same three guarded reads as the frame's; the bar must be visible and lie inside the frame, give
-- or take a point, or it is not the bar (SPEC-11 §12.4).
local function readBar(frame, classic, parentScale, fLeft, fBottom, fWidth, fHeight)
	local bar = rawget(frame, classic and "ManaBar" or "powerBar")
	if bar == nil or IsSecret(bar) or type(bar) ~= "table" then return nil end
	local isVisible, getRect, getScale = method(bar, "IsVisible"), method(bar, "GetRect"), method(bar, "GetEffectiveScale")
	if not (isVisible and getRect and getScale) then return nil end
	local ok, visible = pcall(isVisible, bar)
	if not ok or IsSecret(visible) or visible ~= true then return nil end
	local okRect, left, bottom, width, height = pcall(getRect, bar)
	local okScale, scale = pcall(getScale, bar)
	if not okRect or not okScale then return nil end
	left, bottom, width, height, scale = number(left), number(bottom), number(width), number(height), number(scale)
	if not (left and bottom and width and height and scale) or scale <= 0 or width <= 0 or height <= 0 then return nil end
	local k = scale / parentScale
	left, bottom, width, height = left * k, bottom * k, width * k, height * k
	if left < fLeft - 1 or bottom < fBottom - 1 or left + width > fLeft + fWidth + 1
		or bottom + height > fBottom + fHeight + 1 or height > fHeight then
		return nil
	end
	return bottom, height
end

-- The counts and the output of the Collect under way (one at a time): no closure per call.
local walk = {}

-- One frame by name (or by field) into walk.out.
local function take(frame, kind, classic)
	if frame == nil or IsSecret(frame) or type(frame) ~= "table" then return end
	walk.existing = walk.existing + 1
	local stats = walk.stats
	local okCall, what, unit, left, bottom, width, height, k = pcall(readFrame, frame, walk.scale, classic)
	if not okCall or what == "failed" then
		stats.failed = stats.failed + 1
		return
	end
	walk.read = walk.read + 1
	stats[kind] = stats[kind] + 1
	local count = walk.count
	if what == "read" and count < RaidFrames.MAX then
		count = count + 1
		walk.count = count
		local slot = walk.out[count]
		if not slot then slot = {}; walk.out[count] = slot end
		slot.unit, slot.left, slot.bottom, slot.width, slot.height, slot.kind =
			unit, left, bottom, width, height, kind
		if walk.members then
			-- the group labels' extras: the frame's own scale and its power bar, nil when there is none to read
			local okBar, barBottom, barHeight = pcall(readBar, frame, classic, walk.scale, left, bottom, width, height)
			if not (okBar and barBottom) then barBottom, barHeight = nil, nil end
			slot.scale, slot.barBottom, slot.barHeight = k, barBottom, barHeight
			if barBottom then stats.bars = stats.bars + 1 else stats.strips = stats.strips + 1 end
		end
	end
end

-- RaidFrames.Collect(out) -> count, state. Fills out[1..count] with { unit, left, bottom, width, height } (tables of
-- `out` are reused; out.count = count) for the visible frames, in UIParent's coordinates. state:
--   "available"   at least one frame was read (visible or not)
--   "missing"     no frame of these names exists (the frames of another addon, or the game's not built yet)
--   "restricted"  frames exist but every read was secret or failed
--   "combat"      in combat lockdown (or the client cannot say): nothing is read, `out` is left as it was
-- Out of combat only; it sets the capability `raidFrames` (CAPABILITY_CHANGED) except for "combat". About 85 rawget
-- and, per frame that exists, three method calls; it allocates only the first time a place of `out` is used.
--
-- With `members` true (the group bands, M22.4) the classic party frames are looked for too (kind "member"), the numbers
-- go to RaidFrames.memberStats and the state counts them; the capability still says what the compact frames answer, so
-- it is the same whoever asks. Each place then also carries `scale` (the frame's scale against UIParent's) and, when its
-- power bar could be read, `barBottom` and `barHeight` (nil otherwise: the labels use a fixed strip). Without `members`
-- (the heatmap) nothing of this is read and the places are as before.
function RaidFrames.Collect(out, members)
	local stats = members and RaidFrames.memberStats or RaidFrames.stats
	if lockdown() ~= false then
		stats.refused = stats.refused + 1
		return 0, "combat"
	end
	stats.collects = stats.collects + 1
	stats.party, stats.raid, stats.group, stats.visible, stats.failed = 0, 0, 0, 0, 0
	if members then stats.member, stats.bars, stats.strips = 0, 0, 0 end
	local parent = Compat.UIParent()
	local parentScale
	if parent then
		local fn = method(parent, "GetEffectiveScale")
		local ok, s = false, nil
		if fn then ok, s = pcall(fn, parent) end
		parentScale = ok and number(s) or nil
	end
	if not parentScale or parentScale <= 0 then parentScale = 1 end
	local names, kinds = RaidFrames.NAMES, RaidFrames.KINDS
	walk.out, walk.stats, walk.scale, walk.count, walk.existing, walk.read = out, stats, parentScale, 0, 0, 0
	walk.members = members and true or false
	for i = 1, #names do take(rawget(_G, names[i]), kinds[i], false) end
	local compactExisting, compactRead = walk.existing, walk.read
	if members then
		local party = rawget(_G, "PartyFrame")
		if party ~= nil and not IsSecret(party) and type(party) == "table" then
			for i = 1, #RaidFrames.MEMBERS do take(rawget(party, RaidFrames.MEMBERS[i]), "member", true) end
		end
	end
	local count, existing, read = walk.count, walk.existing, walk.read
	walk.out, walk.stats = nil, nil
	stats.visible = count
	for i = count + 1, #out do out[i].unit = nil end
	out.count = count
	local state = AVAILABLE
	if compactExisting == 0 then state = MISSING elseif compactRead == 0 then state = RESTRICTED end
	Compat:SetCapability("raidFrames", state, state == MISSING and "no frame by name" or
		(state == RESTRICTED and "reads secret or failed" or nil))
	if members then
		state = AVAILABLE
		if existing == 0 then state = MISSING elseif read == 0 then state = RESTRICTED end
	end
	return count, state
end

-- For the files of Core/Compat/ that load after this one.
P.Unit, P.unitArg, P.one, P.withSurname, P.whole, P.lockdown, P.method =
	Unit, unitArg, one, withSurname, whole, lockdown, method
