-- Compat: the only door to the game API (SPEC-01 §2, §8; ARC-02, ARC-10, ARC-11, ARC-12). Lua 5.1.
-- Adapted from Azeroth Accord (Core/Compat.lua), same owner, GPL-3.0 (ADR 0012): Resolve, the guarded calls, the
-- states and the secret-value checks come from there; the API table, the capabilities, the normalized threat read
-- (SPEC-01 §8.3), the restrictions and the timers are Threatwarden's own. Accord's guild, club, chat and encoding
-- helpers are left out.
--
-- Every path below is in the Forever API dump (../WoW-Addons/docs/api.json, build 70170, checked 2026-11-25; consulted,
-- never copied, ADR 0002) with the signature SPEC-01 §8.2 gives, except the interface code the dump does not list
-- (WOW_PROJECT_ID, WOW_PROJECT_CAMELOT, Enum, Settings, UISpecialFrames, SlashCmdList): those are looked up
-- at run time and "absent" is an answer (PRB-05).
--
-- Secret values (ARC-11): a value the client gives is checked with Compat.IsSecret **before anything else**, and the
-- check itself only hands the value to issecretvalue, canaccessvalue and issecrettable (and asks type(), which the
-- client answers for a secret too): it never compares, indexes, concatenates, formats or stores one. A secret becomes
-- nil with the reason "secret". What waits for the M0 probe is marked [probe Pn].
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local Compat = {}
ns.Compat, ns.modules.Compat = Compat, Compat

local AVAILABLE, MISSING, RESTRICTED, ERROR, UNKNOWN = "available", "missing", "restricted", "error", "unknown"
Compat.AVAILABLE, Compat.MISSING, Compat.RESTRICTED, Compat.ERROR, Compat.UNKNOWN =
	AVAILABLE, MISSING, RESTRICTED, ERROR, UNKNOWN

local _G = _G
local type, pcall, select, pairs, ipairs, tostring = type, pcall, select, pairs, ipairs, tostring
local DETAIL_LENGTH = 120

---------------------------------------------------------------------------------------------------------------------
-- Resolve, secret values, guarded calls
---------------------------------------------------------------------------------------------------------------------
local function index(value, part) return value[part] end   -- one function for every step: no closure per lookup
-- path -> its names, split once (the paths are a fixed set); true for a path of one name, which needs no table of its own
local PARTS = {}

-- "C_Secrets.HasSecretRestrictions" -> the value in the global table, or nil. Never raises. Looked up on every call:
-- a function may appear late, and tests replace them.
function Compat.Resolve(path)
	if type(path) ~= "string" or path == "" then return nil end
	local parts = PARTS[path]
	if not parts then
		if path:find(".", 1, true) then
			parts = {}
			for part in path:gmatch("[^.]+") do parts[#parts + 1] = part end
		else
			parts = true
		end
		PARTS[path] = parts
	end
	if parts == true then
		local ok, value = pcall(index, _G, path)
		if ok then return value end
		return nil
	end
	local value = _G
	for i = 1, #parts do
		if type(value) ~= "table" then return nil end
		local ok, nextValue = pcall(index, value, parts[i])
		if not ok then return nil end
		value = nextValue
	end
	return value
end
local Resolve = Compat.Resolve

-- true when the client hides `value`. Only the client's own checks look at it (ARC-11); without them nothing is
-- secret (an older client has no secret values).
function Compat.IsSecret(value)
	local isSecret = _G.issecretvalue
	if type(isSecret) == "function" then
		local ok, answer = pcall(isSecret, value)
		if ok and answer == true then return true end
	end
	local canAccess = _G.canaccessvalue
	if type(canAccess) == "function" then
		local ok, answer = pcall(canAccess, value)
		if ok and answer == false then return true end
	end
	if type(value) == "table" then
		local isSecretTable = _G.issecrettable
		if type(isSecretTable) == "function" then
			local ok, answer = pcall(isSecretTable, value)
			if ok and answer == true then return true end
		end
	end
	return false
end
local IsSecret = Compat.IsSecret

-- The value, or nil when the client hides it.
function Compat.Readable(value)
	if IsSecret(value) then return nil end
	return value
end

local function cleanText(text)
	local Diag = ns.Diagnostics
	text = (Diag and Diag.CleanError) and Diag.CleanError(text) or tostring(text):gsub("[\r\n]+", " ")
	if #text > DETAIL_LENGTH then text = text:sub(1, DETAIL_LENGTH - 3) .. "..." end
	return text
end

-- An error message made safe to show or keep: one line, no paths, cut short (Core/Diagnostics.lua when loaded).
function Compat.CleanText(text) return cleanText(text) end

-- An error that talks about restrictions is "restricted", any other "error" [probe P11: the client's wording].
local function restrictedMessage(message)
	message = message:lower()
	return message:find("restrict", 1, true) or message:find("secret", 1, true) or message:find("forbidden", 1, true)
		or message:find("blocked", 1, true) or message:find("lockdown", 1, true)
end

-- Every value with its count (a trailing nil is a value too).
local function pack(...) return { n = select("#", ...), ... } end

-- Runs fn(...) under pcall. Returns state, detail, count, values: a secret result becomes nil and the state
-- "restricted"; a failed call "restricted" or "error" with a cleaned message. Allocates a table: for the cold paths
-- (Probe, the report); the threat read below has its own allocation-free path.
local function run(fn, ...)
	if type(fn) ~= "function" then return MISSING, nil, 0, {} end
	local packed = pack(pcall(fn, ...))
	if not packed[1] then
		local message = cleanText(packed[2])
		return restrictedMessage(message) and RESTRICTED or ERROR, message, 0, {}
	end
	local state, values, count = AVAILABLE, {}, packed.n - 1
	for i = 1, count do
		local v = packed[i + 1]
		if IsSecret(v) then
			state, v = RESTRICTED, nil
		end
		values[i] = v
	end
	return state, state == RESTRICTED and "secret value" or nil, count, values
end

-- Compat.Call("GetBuildInfo") -> state, value1, value2, ... (secret values as nil).
function Compat.Call(path, ...)
	local state, _, count, values = run(Resolve(path), ...)
	return state, unpack(values, 1, count)
end
local Call = Compat.Call

-- The first value when the call worked and it is readable, else nil; the state second.
local function first(path, ...)
	local state, _, _, values = run(Resolve(path), ...)
	if state == AVAILABLE then return values[1], state end
	return nil, state
end
Compat.First = first

local function plainString(v) return type(v) == "string" and v ~= "" and v or nil end
local function plainNumber(v) return type(v) == "number" and v == v and v or nil end

---------------------------------------------------------------------------------------------------------------------
-- The API table (SPEC-01 §8.2)
---------------------------------------------------------------------------------------------------------------------
-- id, paths (one string, or a table of alternatives: the first that exists, or every one with all = true), how Probe checks it ("call": called
-- once with `args`, cheap and without side effects; "read": a constant or table of the interface code; not written: only
-- looked up (M25.3, memory)), show = the first value goes into the report (booleans, numbers and fixed client words only),
-- Each entry ends with a comment `-- since <milestone that uses it>, probe <checks of the M0 probe that decide its
-- behaviour>`: comments, not table fields, so they take no memory (M25.2); Tests/test_compat.lua reads them from the file.
Compat.APIS = {
	{ id = "client.GetBuildInfo", paths = "GetBuildInfo", check = "call" }, -- since M1, probe P1
	{ id = "client.GetLocale", paths = "GetLocale", check = "call", show = true }, -- since M1, probe P1
	{ id = "client.ProjectID", paths = { "WOW_PROJECT_ID", "WOW_PROJECT_CAMELOT" }, all = true, check = "read" }, -- since M1, probe P1
	{ id = "client.RealmName", paths = "GetRealmName" }, -- since M1, probe -
	{ id = "client.NormalizedRealmName", paths = "GetNormalizedRealmName" }, -- since M18, probe P9
	{ id = "secret.issecretvalue", paths = "issecretvalue" }, -- since M1, probe P3
	{ id = "secret.issecrettable", paths = "issecrettable" }, -- since M1, probe P3
	{ id = "secret.canaccessvalue", paths = "canaccessvalue" }, -- since M1, probe P3
	{ id = "secret.HasSecretRestrictions", paths = "C_Secrets.HasSecretRestrictions", check = "call", show = true }, -- since M1, probe P1, P3
	{ id = "secret.ThreatValues", paths = "C_Secrets.ShouldUnitThreatValuesBeSecret" }, -- since M1, probe P3
	{ id = "secret.ThreatState", paths = "C_Secrets.ShouldUnitThreatStateBeSecret" }, -- since M1, probe P3
	{ id = "secret.Identity", paths = "C_Secrets.ShouldUnitIdentityBeSecret" }, -- since M2, probe P9
	{ id = "secret.Comparison", paths = "C_Secrets.ShouldUnitComparisonBeSecret" }, -- since M2, probe P9
	{ id = "secret.CanCompare", paths = "C_Secrets.CanCompareUnitTokens" }, -- since M7, probe P5, P9
	{ id = "threat.Detailed", paths = "UnitDetailedThreatSituation" }, -- since M1, probe P2-P5
	{ id = "threat.Situation", paths = "UnitThreatSituation" }, -- since M1, probe P2, P3
	{ id = "threat.PercentageOfLead", paths = "UnitThreatPercentageOfLead" }, -- since M1, probe P2
	{ id = "threat.LeadSituation", paths = "UnitThreatLeadSituation" }, -- since M1, probe P2
	{ id = "threat.StatusColor", paths = "GetThreatStatusColor" }, -- since M1, probe P2
	{ id = "threat.WarningEnabled", paths = "IsThreatWarningEnabled", check = "call", show = true }, -- since M1, probe -
	{ id = "unit.Exists", paths = "UnitExists" }, -- since M2, probe P2
	{ id = "unit.GUID", paths = "UnitGUID", check = "call", args = { "player" } }, -- since M2, probe P9
	{ id = "unit.TokenFromGUID", paths = "UnitTokenFromGUID" }, -- since M7, probe P5, P9
	{ id = "unit.Name", paths = "UnitName" }, -- since M2, probe P9
	{ id = "unit.NameUnmodified", paths = "UnitNameUnmodified" }, -- since M18, probe P9
	{ id = "unit.FullName", paths = "UnitFullName" }, -- since M18, probe P9
	{ id = "name.LinkForm", paths = "C_NameUtil.ReplaceSurnameSeparatorWithLinkSeparator" }, -- since M18, probe P9
	{ id = "unit.Class", paths = "UnitClass" }, -- since M2, probe -
	{ id = "unit.Classification", paths = "UnitClassification" }, -- since M2, probe P5
	{ id = "unit.CanAttack", paths = "UnitCanAttack" }, -- since M2, probe P2
	{ id = "unit.IsDead", paths = "UnitIsDead" }, -- since M2, probe P7
	{ id = "unit.IsUnit", paths = "UnitIsUnit" }, -- since M2, probe P9
	{ id = "unit.AffectingCombat", paths = "UnitAffectingCombat", check = "call", args = { "player" }, show = true }, -- since M1, probe P7
	{ id = "unit.Role", paths = "UnitGroupRolesAssigned" }, -- since M2, probe P9
	{ id = "group.InGroup", paths = "IsInGroup", check = "call", show = true }, -- since M2, probe P5
	{ id = "group.InRaid", paths = "IsInRaid", check = "call", show = true }, -- since M2, probe P5
	{ id = "group.Size", paths = "GetNumGroupMembers", check = "call", show = true }, -- since M2, probe P5
	{ id = "group.RaidIndex", paths = "UnitInRaid" }, -- since M2, probe P5
	{ id = "instance.InInstance", paths = "IsInInstance", check = "call", show = true }, -- since M1, probe P3
	{ id = "instance.Info", paths = "GetInstanceInfo" }, -- since M4, probe P3
	{ id = "zone.RealZoneText", paths = "GetRealZoneText" }, -- since M4, probe -
	{ id = "restriction.InCombatLockdown", paths = { "C_RestrictedActions.InCombatLockdown", "InCombatLockdown" },
		check = "call", show = true }, -- since M1, probe P11
	{ id = "restriction.IsActive", paths = "C_RestrictedActions.IsAddOnRestrictionActive" }, -- since M1, probe P11
	{ id = "restriction.Types", paths = "Enum.AddOnRestrictionType", check = "read" }, -- since M1, probe P11
	{ id = "combatlog.Restricted", paths = "C_CombatLog.IsCombatLogRestricted", check = "call", show = true }, -- since M1, probe P7
	{ id = "damagemeter.Available", paths = "C_DamageMeter.IsDamageMeterAvailable", check = "call", show = true }, -- since M4, probe P8
	{ id = "time.GetTime", paths = "GetTime", check = "call" }, -- since M1, probe -
	{ id = "time.ServerTime", paths = "GetServerTime", check = "call" }, -- since M1, probe P12
	{ id = "time.Date", paths = "date" }, -- since M4, probe -
	{ id = "time.After", paths = "C_Timer.After" }, -- since M1, probe P11
	{ id = "time.NewTicker", paths = "C_Timer.NewTicker" }, -- since M1, probe P11
	{ id = "time.NewTimer", paths = "C_Timer.NewTimer" }, -- since M1, probe P11
	{ id = "time.ProfileStop", paths = "debugprofilestop" }, -- since M1, probe P10
	{ id = "addon.Metadata", paths = "C_AddOns.GetAddOnMetadata", check = "call", args = { ADDON_NAME, "Version" } }, -- since M1, probe -
	{ id = "addon.Memory", paths = { "UpdateAddOnMemoryUsage", "GetAddOnMemoryUsage" }, all = true }, -- since M1, probe P10
	{ id = "addon.Framerate", paths = "GetFramerate" }, -- since M1, probe P10
	{ id = "addon.ErrorHandler", paths = { "geterrorhandler", "seterrorhandler" }, all = true }, -- since M1, probe -
	{ id = "ui.Reload", paths = { "C_UI.Reload", "ReloadUI" } }, -- since M1, probe -
	{ id = "ui.CreateFrame", paths = "CreateFrame" }, -- since M1, probe -
	{ id = "ui.CreateFont", paths = "CreateFont" }, -- since M1, probe -
	-- the game's fonts (M19.2, ADR 0029): interface globals the dump does not list; a font object's SetFont answers
	-- `success` (bool, in the dump), which is how UI/Theme.lua knows that a file loads [probe P18: the files a client has]
	{ id = "ui.GameFonts", paths = { "STANDARD_TEXT_FONT", "UNIT_NAME_FONT" }, check = "read" }, -- since M19, probe P18
	{ id = "ui.CreateColor", paths = "CreateColor" }, -- since M1, probe -
	{ id = "ui.ScreenSize", paths = { "GetPhysicalScreenSize", "GetScreenWidth", "GetScreenHeight" }, all = true }, -- since M1, probe -
	{ id = "ui.SettingsPanel", paths = { "Settings.RegisterCanvasLayoutCategory", "Settings.RegisterAddOnCategory",
		"Settings.OpenToCategory" }, all = true }, -- since M1, probe game
	{ id = "ui.SpecialFrames", paths = "UISpecialFrames", check = "read" }, -- since M1, probe game
	{ id = "ui.SlashCmdList", paths = "SlashCmdList", check = "read" }, -- since M1, probe game
	{ id = "ui.ClassColor", paths = "C_ClassColor.GetClassColor" }, -- since M2, probe -
	{ id = "ui.PlaySound", paths = { "PlaySound", "C_Sound.PlaySound" } }, -- since M3, probe -
	{ id = "ui.CursorPosition", paths = "GetCursorPosition" }, -- since M5, probe game
	{ id = "ui.FlashClientIcon", paths = "FlashClientIcon" }, -- since M20, probe game
	{ id = "ui.Modifiers", paths = { "IsShiftKeyDown", "IsControlKeyDown", "IsAltKeyDown" }, all = true }, -- since M5, probe -
	-- the game's party and raid frames (M8.3, SPEC-07 §3.3): interface code the dump does not list by name, looked up
	-- with rawget (raw); "missing" before the game builds them or with the frames of another addon
	{ id = "frames.Raid", paths = { "CompactPartyFrameMember1", "CompactRaidFrame1", "CompactRaidGroup1Member1" },
		raw = true, check = "read" }, -- since M8, probe P11
	-- the nameplates (M14.3, SPEC-10 §2, §3, §12): the questions of the plate registry (Data/Plates.lua), the parts the
	-- plates hand to their widgets, the frame lookup and the addons that stop the plates. UnitReaction, UnitIsPlayer,
	-- UnitPlayerControlled and UnitIsTapDenied are the pre-aggro's too (M13.3, SPEC-07 §9.8) [probe P13, P14]
	{ id = "unit.Reaction", paths = "UnitReaction" }, -- since M14, probe P13, P14
	{ id = "unit.IsPlayer", paths = "UnitIsPlayer" }, -- since M14, probe P13, P14
	{ id = "unit.PlayerControlled", paths = "UnitPlayerControlled" }, -- since M14, probe P13, P14
	{ id = "unit.IsTapDenied", paths = "UnitIsTapDenied" }, -- since M14, probe P13, P14
	{ id = "unit.WidgetsOnly", paths = "UnitNameplateShowsWidgetsOnly" }, -- since M14, probe P14
	{ id = "unit.IsGameObject", paths = "UnitIsGameObject" }, -- since M14, probe P14
	{ id = "unit.Level", paths = "UnitLevel" }, -- since M14, probe P14
	{ id = "unit.IsBossMob", paths = "UnitIsBossMob" }, -- since M14, probe P14
	{ id = "unit.RaidMarker", paths = "GetRaidTargetIndex" }, -- since M14, probe P14
	{ id = "unit.Health", paths = { "UnitHealth", "UnitHealthMax" }, all = true }, -- since M14, probe P14
	{ id = "unit.Cast", paths = { "UnitCastingInfo", "UnitChannelInfo", "UnitCastingDuration", "UnitChannelDuration" },
		all = true }, -- since M14, probe P14
	{ id = "plates.ForUnit", paths = "C_NamePlate.GetNamePlateForUnit" }, -- since M14, probe P14
	-- whether a unit's casts answer secret (M14.6): only counted for /atw debug (SPEC-10 §2.2)
	{ id = "secret.SpellCasting", paths = "C_Secrets.ShouldUnitSpellCastingBeSecret" }, -- since M14, probe P14
	-- the guard on the game's unit frame of a plate (M14.4, SPEC-10 §5.2): hooksecurefunc(unitFrame, "SetAlpha")
	{ id = "plates.Hook", paths = "hooksecurefunc" }, -- since M14, probe P14
	-- the enumerations of the status bar methods (interface code, not in the dump): looked up when a part is filled
	{ id = "plates.BarEnums", paths = { "Enum.StatusBarInterpolation", "Enum.StatusBarTimerDirection" }, all = true,
		check = "read" }, -- since M14, probe game
	-- whether the game shows the enemy nameplates (SPEC-07 §9.8, SPEC-09 Q58): read only, never written (NP-02)
	{ id = "plates.EnemyShown", paths = "GetCVarBool" }, -- since M14, probe P13
	{ id = "addon.IsLoaded", paths = "C_AddOns.IsAddOnLoaded" }, -- since M14, probe -
	-- the wider tank detection (M15.2, SPEC-10 §15.10, SPEC-09 Q83): the raid's main tank (in the dump only among the
	-- globals, no signature) and the game's tank aura, for a unit without an assigned role [to be tried in game]
	{ id = "unit.MainTank", paths = "GetPartyAssignment" }, -- since M15, probe game
	{ id = "unit.EffectiveTank", paths = "UnitHasEffectivelyTankAura" }, -- since M15, probe game
	-- class-aware advice (M16.3, SPEC-04 §9.1 F1-F8, SPEC-01 §8.2): the character's class, whether a spell of the
	-- ability table exists and is known, its name and icon, its cooldown (read where readable, else handed to the
	-- game's Cooldown widget unread), usable, in range. Dump: UnitClassBase(unit) -> classFilename, classID (system
	-- Unit); C_Spell.DoesSpellExist, GetSpellName, GetSpellTexture, GetSpellCooldownDuration(id, ignoreGCD) ->
	-- LuaDurationObject (HasSecretValues, IsZero), IsSpellUsable -> isUsable, insufficientPower, IsSpellInRange(id,
	-- unit) -> inRange nilable (system Spell); C_SpellBook.IsSpellKnown(spellID, spellBank = Player) (system
	-- SpellBook), IsPlayerSpell among the globals [probe P15: answers and secrecy]
	{ id = "unit.ClassBase", paths = "UnitClassBase" }, -- since M16, probe P15
	{ id = "spell.Exists", paths = "C_Spell.DoesSpellExist" }, -- since M16, probe P15
	{ id = "spell.Known", paths = { "C_SpellBook.IsSpellKnown", "IsPlayerSpell" } }, -- since M16, probe P15
	{ id = "spell.NameIcon", paths = { "C_Spell.GetSpellName", "C_Spell.GetSpellTexture" }, all = true }, -- since M16, probe P15
	{ id = "spell.Cooldown", paths = "C_Spell.GetSpellCooldownDuration" }, -- since M16, probe P15
	{ id = "spell.Usable", paths = "C_Spell.IsSpellUsable" }, -- since M16, probe P15
	{ id = "spell.InRange", paths = "C_Spell.IsSpellInRange" }, -- since M16, probe P15
	-- tactical advice (M17.3, SPEC-04 §10.1, §10.8, SPEC-01 §8.2): whether a plate's cast can be interrupted (only
	-- `notInterruptible` of the info answers, bool nilable); a group member in range (UnitInRange(unit) -> inRange,
	-- checkedRange, system Unit: only on the tank, only with CastWatch.TANK_RANGE, never a number); the creature type
	-- (UnitCreatureType(unit) -> name, id: only the id); out of doors (IsOutdoors() -> bool, system PlayerScript); the
	-- auras of a plate (C_UnitAuras.GetAuraSlots(unit, filter, maxSlots, continuationToken) -> outContinuationToken,
	-- slots; GetAuraDataBySlot(unit, slot) -> AuraData nilable; GetUnitAuraBySpellID(unit, spellID) -> AuraData
	-- nilable; AuraData has no fields in the dump) with the predictions C_Secrets.ShouldAurasBeSecret() and
	-- ShouldUnitAuraSlotBeSecret(unit, slot), only with CastWatch.AURAS. UnitDistanceSquared, UnitPosition,
	-- ClosestUnitPosition and GetUnitSpeed are no entries (TA-07, RB-02) [probe P16]
	{ id = "cast.Interruptible", paths = { "UnitCastingInfo", "UnitChannelInfo" }, all = true }, -- since M17, probe P16
	{ id = "unit.InRange", paths = "UnitInRange" }, -- since M17, probe P16
	{ id = "unit.CreatureType", paths = "UnitCreatureType" }, -- since M17, probe P16
	{ id = "player.Outdoors", paths = "IsOutdoors" }, -- since M17, probe P16
	{ id = "aura.Read", paths = { "C_UnitAuras.GetAuraSlots", "C_UnitAuras.GetAuraDataBySlot",
		"C_UnitAuras.GetUnitAuraBySpellID", "C_Secrets.ShouldAurasBeSecret", "C_Secrets.ShouldUnitAuraSlotBeSecret" },
		all = true }, -- since M17, probe P16
	-- the Coach's signs (M20.2, SPEC-04 §11.1, SPEC-01 §8.2): whether a mob's health is under a share (UnitHealth and
	-- UnitHealthMax, argument UnitTokenPvPRestrictedForAddOns; never a number comes out), with the prediction
	-- C_Secrets.ShouldUnitHealthMaxBeSecret(unit) (the dump has none for UnitHealth); the pet's mode (GetPetActionInfo,
	-- a global without a signature: the words of its results are an assumption, SPEC-09 Q145) [to be tried in game]
	{ id = "unit.HealthBelow", paths = { "UnitHealth", "UnitHealthMax" }, all = true }, -- since M20, probe -
	{ id = "secret.HealthMax", paths = "C_Secrets.ShouldUnitHealthMaxBeSecret" }, -- since M20, probe -
	{ id = "pet.ActionInfo", paths = "GetPetActionInfo" }, -- since M20, probe -
	-- the distance bands (M21.3, SPEC-11 §2.1, §2.6): yes-or-no range questions, asked by Data/RangeBands.lua only, with
	-- spell.InRange above. C_Item.IsItemInRange(itemInfo, targetToken) -> result nilable, DoesItemExistByID and
	-- IsItemDataCachedByID(itemInfo) -> bool, RequestLoadItemDataByID(itemInfo) (system Item; the global IsItemInRange is
	-- not in the dump and is not looked for); CheckInteractDistance(unit, distIndex) -> bool (system PlayerScript), never
	-- in combat (RB-05); the character's book (system SpellBook) with SpellInfo's minRange and maxRange (system Spell);
	-- UnitRace(unit) -> localizedRaceName, englishRaceName, raceID (system Unit), only for the player [probe P19]
	{ id = "range.Item", paths = "C_Item.IsItemInRange" }, -- since M21, probe P19
	{ id = "range.ItemData", paths = { "C_Item.DoesItemExistByID", "C_Item.IsItemDataCachedByID",
		"C_Item.RequestLoadItemDataByID" }, all = true }, -- since M21, probe P19
	{ id = "range.Interact", paths = "CheckInteractDistance" }, -- since M21, probe P19
	{ id = "spell.Book", paths = { "C_SpellBook.GetNumSpellBookSkillLines", "C_SpellBook.GetSpellBookSkillLineInfo",
		"C_SpellBook.GetSpellBookItemType", "C_Spell.GetSpellInfo", "C_Spell.IsSpellHarmful", "C_Spell.IsSpellHelpful" },
		all = true }, -- since M21, probe P19
	{ id = "unit.Race", paths = "UnitRace" }, -- since M21, probe P19
	-- the proximity (M21.4, SPEC-11 §6.3): UnitQuestTrivialLevelRange(unit) -> levelRange (system Unit), only for the player
	{ id = "player.TrivialRange", paths = "UnitQuestTrivialLevelRange" }, -- since M21, probe game
	-- the proximity panel (M21.5, SPEC-11 §6.7): IsResting() -> bool (system PlayerInfo), a city or an inn
	{ id = "player.Resting", paths = "IsResting" }, -- since M21, probe game
	-- the plate mark (M21.6, SPEC-11 §7) and the ghost line (M21.7, §9): UnitIsGhost(unit) -> bool (system Unit)
	{ id = "player.Ghost", paths = "UnitIsGhost" }, -- since M21, probe P19
	-- the rest guard and the stealth note (M21.7, SPEC-11 §8, §6.2): UnitIsAFK(unit) -> bool (system Unit),
	-- IsPlayerMoving() -> bool and IsStealthed() -> bool (system PlayerScript)
	{ id = "player.AFK", paths = "UnitIsAFK" }, -- since M21, probe game
	{ id = "player.Moving", paths = "IsPlayerMoving" }, -- since M21, probe game
	{ id = "player.Stealthed", paths = "IsStealthed" }, -- since M21, probe game
	-- the click on a row of the proximity panel (M21.8, SPEC-11 §10): the two drivers are globals of the dump without a
	-- signature; the template of the button is interface code, not in the dump, and is tried at the first use
	{ id = "secure.TargetButton", paths = { "RegisterStateDriver", "UnregisterStateDriver" }, all = true }, -- since M21, probe game
	-- the hint of an enemy behind the camera (M22.3, SPEC-11 §11): the one yes-or-no the game gives about where a plate
	-- is, and the game's own option that keeps plates outside the screen (read only; its name is not in the dump)
	{ id = "plates.BehindCamera", paths = "C_NamePlateManager.IsNamePlateUnitBehindCamera" }, -- since M22, probe P20
	{ id = "plates.Offscreen", paths = "GetCVarBool" }, -- since M22, probe P20
	-- the distance of group members (M22.4, SPEC-11 §12): UnitPosition(unit) -> positionX, positionY, positionZ, mapID
	-- (system Unit), asked about group members only, by Range.Member alone (GD-01); UnitIsConnected(unit) -> bool
	{ id = "range.Member", paths = "UnitPosition" }, -- since M22, probe P20
	{ id = "unit.Connected", paths = "UnitIsConnected" }, -- since M22, probe game
	-- the crowd control announcement (M24.3, SPEC-12 §1; ADR 0033): an event for the player alone (Frame:RegisterUnitEvent,
	-- system SimpleFrameAPI: a method of the frame CreateFrame makes); the record of a loss of control (system LossOfControl:
	-- in the client's own documentation every field is always secret but priority and displayType); the player's health
	-- (always secret there) and whether the player is dead or a ghost; whether the chat is closed to addons and whether outgoing messages are called restricted
	-- (system ChatInfo); SendChatMessage(message, chatType, languageID, target), the one text of the addon others can read.
	-- Only looked up here: nothing is asked before the player turns the announcement on
	{ id = "event.Unit", paths = "CreateFrame" }, -- since M24, probe game
	{ id = "control.Data", paths = "C_LossOfControl.GetActiveLossOfControlData" }, -- since M24, probe game
	{ id = "player.Health", paths = { "UnitHealth", "UnitHealthMax" }, all = true }, -- since M24, probe game
	{ id = "player.DeadOrGhost", paths = "UnitIsDeadOrGhost" }, -- since M24, probe game
	{ id = "chat.Locked", paths = "C_ChatInfo.InChatMessagingLockdown" }, -- since M24, probe game
	{ id = "chat.Restricted", paths = "C_ChatInfo.AreOutgoingAddonChatMessagesRestricted" }, -- since M24, probe game
	{ id = "chat.Send", paths = "C_ChatInfo.SendChatMessage" }, -- since M24, probe game
	-- the What's new popup (M25.3, SPEC-13 §6.2; ADR 0036): LoadAddOn(name) -> loaded, value (both nilable, system AddOns), for
	-- the news folder alone; InCinematic() -> bool (system Cinematic), IsInCinematicScene and GetUIPanel(key), globals of
	-- the dump without a signature. Its metadata is addon.Metadata above; the functions that change the AddOns list are no entries
	{ id = "addon.Load", paths = "C_AddOns.LoadAddOn" }, -- since M25, probe game
	{ id = "ui.Cinematic", paths = { "InCinematic", "IsInCinematicScene" }, all = true }, -- since M25, probe game
	{ id = "ui.Panels", paths = "GetUIPanel" }, -- since M25, probe game
}

-- The capabilities of SPEC-01 §8.4, in report order; restricted.<Type> entries follow, one per restriction type.
Compat.CAPABILITIES = { "threatValues", "threatState", "threatLead", "threatEvents", "groupThreat", "otherMobs",
	"mobIdentity", "roles", "combatLog", "damageMeter", "raidFrames", "plates", "preAggro", "abilities", "tactics",
	"ranges" }
-- "off": the part is stopped on purpose, not by the client (the plates with another nameplate addon, SPEC-10 §9)
local CAPABILITY_STATES = { available = true, missing = true, restricted = true, unknown = true, off = true }

Compat.api = {}            -- id -> { state, detail, path (the one found, when it is not the first), value (show entries only) }
Compat.capabilities = {}   -- id -> { state, detail }
Compat.restrictionTypes = {}   -- { { name, value } } sorted by value, from Enum.AddOnRestrictionType [probe P11]
Compat.probed = false

local function showable(v)
	local t = type(v)
	if t == "boolean" or t == "number" then return tostring(v) end
	if t == "string" and #v <= 24 and not v:find("[^%w_%-%.]") then return v end
	return nil
end

-- One entry of the API table: { state, detail, path, value }. Most of them are only there: one table for all of those (M25.3,
-- memory), so a result is replaced, never written into.
local THERE = { state = AVAILABLE }
local function probeEntry(entry)
	local result = { state = MISSING }
	local found = {}
	local function look(path)
		if entry.raw then return rawget(_G, path) end   -- never through a metatable (frames of the game, M8.3)
		return Resolve(path)
	end
	local paths = type(entry.paths) == "table" and entry.paths or { entry.paths }
	for _, path in ipairs(paths) do
		local value = look(path)
		if not IsSecret(value) and value ~= nil then found[#found + 1] = path end
	end
	if entry.all and #found < #paths then
		result.detail = #found == 0 and nil or "partly missing"
		return result
	end
	if #found == 0 then return result end
	if found[1] ~= paths[1] then result.path = found[1] end   -- the first one is not worth a field (M25.3, memory)
	local value = look(found[1])
	if entry.check == "read" then
		result.state = AVAILABLE
		return result
	end
	if type(value) ~= "function" then
		result.state, result.detail = ERROR, "not a function"
		return result
	end
	if entry.check == "call" then
		local args = entry.args or {}
		local state, detail, _, values = run(value, unpack(args))
		result.state, result.detail = state, detail
		if state == AVAILABLE and entry.show then result.value = showable(values[1]) end
		return result
	end
	if not result.path then return THERE end
	result.state = AVAILABLE
	return result
end

-- The restriction types the client names (Enum.AddOnRestrictionType), sorted by value [probe P11: names and values].
local function readRestrictionTypes()
	local types = {}
	local enum = Resolve("Enum.AddOnRestrictionType")
	if type(enum) == "table" and not IsSecret(enum) then
		for name, value in pairs(enum) do
			if type(name) == "string" and plainNumber(value) then types[#types + 1] = { name = name, value = value } end
		end
	end
	table.sort(types, function(a, b) return a.value < b.value end)
	return types
end

local function setCapability(id, state, detail)
	local cap = Compat.capabilities[id]
	if not cap then
		cap = {}
		Compat.capabilities[id] = cap
	end
	local changed = cap.state ~= state
	cap.state, cap.detail = state, detail
	return changed
end

-- restricted.<Type>: "restricted" while the client restriction is active, "available" while not, "unknown" when the
-- client cannot say.
local function restrictionState(value)
	local active, state = first("C_RestrictedActions.IsAddOnRestrictionActive", value)
	if state ~= AVAILABLE or type(active) ~= "boolean" then return UNKNOWN, state ~= MISSING and state or nil end
	return active and RESTRICTED or AVAILABLE, nil
end

local function initialCapabilities()
	local function fromApi(id, apiId)
		local state = Compat.api[apiId].state
		if state == MISSING then setCapability(id, MISSING, apiId .. " missing")
		else setCapability(id, UNKNOWN, nil) end   -- ARC-12: no reading has proved it yet
	end
	fromApi("threatValues", "threat.Detailed")
	fromApi("threatState", "threat.Situation")
	fromApi("threatLead", "threat.PercentageOfLead")
	for _, id in ipairs({ "threatEvents", "groupThreat", "otherMobs", "mobIdentity", "roles", "raidFrames" }) do
		setCapability(id, UNKNOWN, nil)
	end
	-- the combat log is not used (ADR 0004); the report says whether an addon could read it [probe P7]
	if Resolve("CombatLogGetCurrentEventInfo") == nil then
		setCapability("combatLog", MISSING, "CombatLogGetCurrentEventInfo missing")
	else
		local restricted = first("C_CombatLog.IsCombatLogRestricted")
		setCapability("combatLog", restricted == true and RESTRICTED or UNKNOWN, nil)
	end
	local state, available, reason = Call("C_DamageMeter.IsDamageMeterAvailable")
	if state == AVAILABLE and available == true then
		setCapability("damageMeter", UNKNOWN, nil)   -- available by the client's word; M4 checks the data [probe P8]
	elseif state == AVAILABLE then
		setCapability("damageMeter", MISSING, plainString(reason) and cleanText(reason) or "not available")
	else
		setCapability("damageMeter", state == MISSING and MISSING or UNKNOWN, "C_DamageMeter " .. state)
	end
	for _, t in ipairs(Compat.restrictionTypes) do
		setCapability("restricted." .. t.name, restrictionState(t.value))
	end
	-- the plates (SPEC-10 §12): missing without the frame lookup; Data/Plates.lua says the rest (a refused
	-- NAME_PLATE_UNIT_ADDED, secret kind questions, another nameplate addon) and M14.4 proves `available`
	if type(Resolve("C_NamePlate.GetNamePlateForUnit")) ~= "function" then
		setCapability("plates", MISSING, "C_NamePlate.GetNamePlateForUnit missing")
	else
		setCapability("plates", UNKNOWN, nil)
	end
	-- the pre-aggro count (SPEC-07 §9.8): missing without the API of its question 3, 4 or 7 (UnitCanAttack,
	-- UnitReaction, UnitAffectingCombat); Data/PreAggro.lua proves `available` or `restricted` [probe P13]
	local gone = nil
	for _, apiId in ipairs({ "unit.CanAttack", "unit.Reaction", "unit.AffectingCombat" }) do
		if Compat.api[apiId] and Compat.api[apiId].state == MISSING then gone = gone or (apiId .. " missing") end
	end
	setCapability("preAggro", gone and MISSING or UNKNOWN, gone)
	-- the character's abilities (SPEC-04 §9.8): missing without UnitClassBase or without both known calls;
	-- Data/AbilityBook.lua proves `available` or `restricted` [probe P15]
	if Compat.api["unit.ClassBase"] and Compat.api["unit.ClassBase"].state == MISSING then
		setCapability("abilities", MISSING, "unit.ClassBase missing")
	elseif Compat.api["spell.Known"] and Compat.api["spell.Known"].state == MISSING then
		setCapability("abilities", MISSING, "spell.Known missing")
	else
		setCapability("abilities", UNKNOWN, nil)
	end
	-- the distance bands (SPEC-11 §2.6): missing without any of the three range questions; Data/RangeBands.lua proves
	-- `available` or `restricted` [probe P19]
	local askable = false
	for _, apiId in ipairs({ "spell.InRange", "range.Item", "range.Interact" }) do
		if Compat.api[apiId] and Compat.api[apiId].state ~= MISSING then askable = true end
	end
	setCapability("ranges", askable and UNKNOWN or MISSING, not askable and "no range question" or nil)
end

-- ADDON_LOADED (Core/Init.lua): fills the API table and the capabilities. Never raises; may run again.
function Compat:Probe()
	for _, entry in ipairs(Compat.APIS) do
		local ok, result = pcall(probeEntry, entry)
		if not ok then result = { state = ERROR, detail = cleanText(result) } end
		Compat.api[entry.id] = result
	end
	Compat.restrictionTypes = readRestrictionTypes()
	local ok, err = pcall(initialCapabilities)
	if not ok and ns.Diagnostics then ns.Diagnostics.Record(err) end
	Compat.probed = true
	return Compat.api
end

-- state, detail of an API of the table; nil for an id that is not in it.
function Compat.ApiState(id)
	local result = Compat.api[id]
	if result then return result.state, result.detail end
	for _, entry in ipairs(Compat.APIS) do   -- before the first probe only: no table of the ids for it (M18.9, memory)
		if entry.id == id then return UNKNOWN, "not probed yet" end
	end
	return nil
end

-- state, detail of a capability ("unknown" for one nobody has set).
function Compat.Capability(id)
	local cap = Compat.capabilities[id]
	if cap then return cap.state, cap.detail end
	return UNKNOWN, nil
end

-- A module tells what a reading proved (ARC-12): CAPABILITY_CHANGED(id, state) is emitted when the state changes.
-- Returns true when it changed. A state outside available / missing / restricted / unknown / off is refused.
function Compat:SetCapability(id, state, detail)
	if type(id) ~= "string" or IsSecret(id) or not CAPABILITY_STATES[state] then return false end
	if IsSecret(detail) or type(detail) ~= "string" then detail = nil else detail = cleanText(detail) end
	local changed = setCapability(id, state, detail)
	if changed and ns.Bus then ns.Bus.Emit("CAPABILITY_CHANGED", id, state) end
	return changed
end

-- ADDON_RESTRICTION_STATE_CHANGED(type, state) (registered by Core/Init.lua): the client is about to turn a
-- restriction on, or has turned it off. The state is asked again rather than read from the payload, whose values the
-- dump does not give [probe P11].
function Compat:OnRestrictionChanged(kind)
	if IsSecret(kind) or not plainNumber(kind) then return false end
	local name
	for _, t in ipairs(Compat.restrictionTypes) do
		if t.value == kind then name = t.name break end
	end
	if not name then
		name = tostring(kind)
		Compat.restrictionTypes[#Compat.restrictionTypes + 1] = { name = name, value = kind }
	end
	return Compat:SetCapability("restricted." .. name, (restrictionState(kind)))
end

-- The names of the client restrictions active now (from the capabilities).
function Compat.ActiveRestrictions()
	local out = {}
	for _, t in ipairs(Compat.restrictionTypes) do
		if Compat.Capability("restricted." .. t.name) == RESTRICTED then out[#out + 1] = t.name end
	end
	return out
end

---------------------------------------------------------------------------------------------------------------------
-- Client, addon, time
---------------------------------------------------------------------------------------------------------------------
local FOREVER_MIN_INTERFACE, FOREVER_MAX_INTERFACE = 16001, 19999

-- { version, build, date, interface, projectID, isForever } (nil fields when the client does not say).
function Compat.BuildInfo()
	local state, version, build, date, interface = Call("GetBuildInfo")
	local info = {}
	if state == AVAILABLE then
		info.version, info.build, info.date = plainString(version), plainString(build), plainString(date)
		info.interface = plainNumber(interface)
	end
	info.projectID = plainNumber(Compat.Readable(Resolve("WOW_PROJECT_ID")))
	info.isForever = Compat.IsForever()
	return info
end

-- true on WoW Forever (ARC-01): the project constants when the client has both (their value is P1), else the
-- Interface number of GetBuildInfo between 16001 and 19999.
function Compat.IsForever()
	local id, camelot = Compat.Readable(Resolve("WOW_PROJECT_ID")), Compat.Readable(Resolve("WOW_PROJECT_CAMELOT"))
	if id ~= nil and camelot ~= nil then return id == camelot end
	local state, _, _, _, interface = Call("GetBuildInfo")
	interface = state == AVAILABLE and plainNumber(interface)
	return interface and interface >= FOREVER_MIN_INTERFACE and interface <= FOREVER_MAX_INTERFACE or false
end

-- The client's language code ("enUS" when it cannot say).
function Compat.ClientLocale()
	return plainString((first("GetLocale"))) or "enUS"
end

-- Seconds since the epoch of the realm clock (GetServerTime), nil when unknown: the date of a `corrupt` entry of
-- Core/Config.lua (SPEC-02 §3.4) and, from M4, of the recorded sessions.
function Compat.ServerTime()
	return plainNumber((first("GetServerTime")))
end

-- `epoch` written with the strftime pattern `format` in the PC's own time zone (`date`), nil for an unknown time
-- (0 or no number) or a client that cannot say: the date of a recording in the Reports window.
function Compat.DateText(format, epoch)
	if type(format) ~= "string" or not plainNumber(epoch) or epoch <= 0 then return nil end
	return plainString((first("date", format, epoch)))
end

-- A field of the TOC of an addon folder, also one that is not loaded [to be tried in game]: a text, nil when the folder or
-- the field is not there or the client cannot say.
function Compat.AddonField(folder, field)
	return plainString((first("C_AddOns.GetAddOnMetadata", folder, field)))
end

-- The Version field of the TOC ("@project-version@" in a development copy), nil when unknown.
function Compat.AddonVersion() return Compat.AddonField(ADDON_NAME, "Version") end

-- Loads an addon folder with LoadOnDemand (LoadAddOn, M25.3: Data/WhatsNew.lua asks for the news folder, UI/LegendPage.lua for
-- the legend's, M18.15): true,
-- false and the client's word ("DISABLED", "MISSING"...) or "error", "missing function", or nil when the client says neither
-- yes nor why not (the dump lets both answers be absent). An error is kept for /atw debug. Never raises.
function Compat.LoadAddon(folder)
	local load = Resolve("C_AddOns.LoadAddOn")
	if type(load) ~= "function" then return false, "missing function" end
	local ok, loaded, why = pcall(load, folder)
	if not ok then
		if ns.Diagnostics then ns.Diagnostics.Record("LoadAddOn: " .. cleanText(loaded)) end
		return false, "error"
	end
	if IsSecret(loaded) then loaded = nil end
	if loaded == true then return true end
	if IsSecret(why) then why = nil end
	why = showable(why)
	if why or loaded == false then return false, why end
	return nil
end

-- The memory the client attributes to the addon, in KB, nil when unknown.
function Compat.AddonMemoryKB()
	first("UpdateAddOnMemoryUsage")
	return plainNumber((first("GetAddOnMemoryUsage", ADDON_NAME)))
end

function Compat.Framerate()
	return plainNumber((first("GetFramerate")))
end

-- Seconds of the client clock (GetTime), 0 when unknown. Allocation-free.
function Compat.Now()
	local fn = Resolve("GetTime")
	if type(fn) ~= "function" then return 0 end
	local ok, now = pcall(fn)
	if ok and not IsSecret(now) and plainNumber(now) then return now end
	return 0
end

-- Milliseconds of the profiling clock (debugprofilestop), nil when unknown. Allocation-free (Scheduler, ARC-09).
function Compat.ProfileMs()
	local fn = Resolve("debugprofilestop")
	if type(fn) ~= "function" then return nil end
	local ok, ms = pcall(fn)
	if ok and not IsSecret(ms) and plainNumber(ms) then return ms end
	return nil
end

-- A repeating client timer calling fn every `seconds`: the ticker, or nil when the client has no timers.
-- The handle is the addon's own table, never the client's: on WoW Forever the client's is NOT a Lua table (the dump calls
-- it `cbObject`; seen in the game by Azeroth Accord, its Core/Compat.lua, fix of 2026-12-05). Until 2026-12-20 this
-- function asked for a table and answered nil for a ticker that was running, so no tick of Core/Scheduler.lua ever worked.
-- A cancelled handle does nothing any more, also when the client's object cannot be cancelled.
local function cancelNative(native) native:Cancel() end

function Compat.NewTicker(seconds, fn)
	local new = Resolve("C_Timer.NewTicker")
	if type(new) ~= "function" or type(fn) ~= "function" then return nil end
	local handle = { cancelled = false, native = nil }
	local ok, native = pcall(new, seconds, function()
		if not handle.cancelled then fn() end
	end)
	if not ok then return nil end
	handle.native = native
	return handle
end

-- fn once after `seconds`; false when the client has no timers.
function Compat.After(seconds, fn)
	local after = Resolve("C_Timer.After")
	if type(after) ~= "function" or type(fn) ~= "function" then return false end
	return (pcall(after, seconds, fn))
end

function Compat.CancelTicker(ticker)
	if type(ticker) ~= "table" or ticker.cancelled ~= false then return end
	local native = ticker.native
	ticker.cancelled, ticker.native = true, nil
	if native ~= nil then pcall(cancelNative, native) end
end

-- Whether the client is in combat lockdown, false also when it cannot say; the second value is whether it could.
-- Allocation-free (the tick of Data/WhatsNew.lua).
local LOCKDOWN = { "C_RestrictedActions.InCombatLockdown", "InCombatLockdown" }
function Compat.InCombatLockdown()
	for i = 1, #LOCKDOWN do
		local fn = Resolve(LOCKDOWN[i])
		if type(fn) == "function" then
			local ok, v = pcall(fn)
			if ok and not IsSecret(v) and v ~= nil then return v == true, true end
		end
	end
	return false, false
end

-- "none", "party", "raid"... (a fixed word of the client, never the name of the instance), nil when unknown: no function,
-- an error, or either answer hidden. Allocation-free.
function Compat.InstanceType()
	local fn = Resolve("IsInInstance")
	if type(fn) ~= "function" then return nil end
	local ok, inside, kind = pcall(fn)
	if not ok or IsSecret(kind) or IsSecret(inside) then return nil end
	return showable(kind)
end

-- The type and the difficulty of the current instance (GetInstanceInfo, M4: the header of a recorded session, SPEC-02
-- §4.1): instanceType ("none", "party", "raid"... a fixed word of the client, never the instance's name, which is not
-- read) and difficultyID; each nil when the client cannot say or hides it.
function Compat.InstanceInfo()
	local fn = Resolve("GetInstanceInfo")
	if type(fn) ~= "function" then return nil, nil end
	local ok, _, kind, difficulty = pcall(fn)
	if not ok then return nil, nil end
	if IsSecret(kind) then kind = nil end
	if IsSecret(difficulty) then difficulty = nil end
	return showable(kind), plainNumber(difficulty)
end

-- The name of the zone the player is in (GetRealZoneText, M4): kept only in a recorded session (SPEC-02 §4.1), never in
-- the report of /atw debug. nil when absent, empty or secret.
function Compat.ZoneText()
	local fn = Resolve("GetRealZoneText")
	if type(fn) ~= "function" then return nil end
	local ok, zone = pcall(fn)
	if not ok or IsSecret(zone) then return nil end
	return plainString(zone)
end

-- Everything the client calls the player and the player's realm, only to take them out of the report
-- (Core/Diagnostics.lua); never stored. On WoW Forever a character is Name-Surname-Realm, and what each call answers for
-- it is not known (SPEC-09 Q111, probe P9): every call is asked, and every readable answer of both its returns counts.
local NAME_CALLS = { "UnitName", "UnitNameUnmodified", "UnitFullName" }

local function addName(list, value)
	if not IsSecret(value) and plainString(value) then list[#list + 1] = value end
end

-- The two returns of path(a), nothing when it is missing or fails. Straight under pcall, not Call: Call cleans the text
-- of an error, which asks for these names again, once per call that fails.
local function nameCall(path, a)
	local fn = Resolve(path)
	if type(fn) ~= "function" then return nil end
	local ok, one, two = pcall(fn, a)
	if ok then return one, two end
	return nil
end

function Compat.PlayerNames()
	local out = {}
	for _, path in ipairs(NAME_CALLS) do
		local name, second = nameCall(path, "player")
		addName(out, name)
		addName(out, second)
	end
	-- the same answers with the surname's separator, whatever it is, written as the one of the links
	for i = 1, #out do addName(out, (nameCall("C_NameUtil.ReplaceSurnameSeparatorWithLinkSeparator", out[i]))) end
	return out
end

function Compat.RealmNames()
	local out = {}
	addName(out, (nameCall("GetRealmName")))
	addName(out, (nameCall("GetNormalizedRealmName")))
	return out
end

-- The client's error handler, and a way to wrap it (Core/Diagnostics.lua).
function Compat.ErrorHandler()
	local get = Resolve("geterrorhandler")
	if type(get) ~= "function" then return nil end
	local ok, handler = pcall(get)
	if ok and type(handler) == "function" then return handler end
	return nil
end

function Compat.SetErrorHandler(fn)
	local set = Resolve("seterrorhandler")
	if type(set) ~= "function" or type(fn) ~= "function" then return false end
	return (pcall(set, fn))
end

-- Hands an error to the client's handler (shown in the error frame, kept by Diagnostics) without raising.
function Compat.ReportError(message)
	local handler = Compat.ErrorHandler()
	if handler then pcall(handler, message) end
end

-- The interface frames the dump does not list (FrameXML), looked up when used: nil when the client has none.
function Compat.UIParent()
	local parent = Resolve("UIParent")
	return type(parent) == "table" and parent or nil
end

-- What is on the player's screen (M25.3, SPEC-13 §3.2), for the quiet moment of the What's new popup. Allocation-free, and cheap:
-- the names are plain globals, looked up without Resolve, and an answer that is not there is not asked about its secrecy.
local Screen = {}
Compat.Screen = Screen
local CINEMATICS = { "InCinematic", "IsInCinematicScene" }
local PANELS = { "left", "center", "right", "doublewide", "fullscreen" }           -- the places of the game's windows
local WINDOWS = { "WorldMapFrame", "GameMenuFrame", "SettingsPanel" }   -- interface code, not in the dump: absent is an answer

-- Whether a frame of the game is shown: true, false, or nil when it is no frame or cannot say. Nothing but the call under
-- pcall touches the frame, so one that were hidden would only fail it.
local function isShown(frame) return frame:IsShown() end
local function frameShown(frame)
	if type(frame) ~= "table" then return nil end
	local ok, shown = pcall(isShown, frame)
	if not ok or type(shown) ~= "boolean" or IsSecret(shown) then return nil end
	return shown
end

-- Whether a film is running: only a readable yes counts [to be tried in game].
function Screen.Cinematic()
	for i = 1, #CINEMATICS do
		local fn = _G[CINEMATICS[i]]
		if type(fn) == "function" then
			local ok, yes = pcall(fn)
			if ok and type(yes) == "boolean" and not IsSecret(yes) and yes then return true end
		end
	end
	return false
end

-- Whether the player hid the interface (Alt-Z): true, false, or nil when the client cannot say.
function Screen.Hidden()
	local shown = frameShown(_G.UIParent)
	if shown == nil then return nil end
	return not shown
end

-- The game's window that is open, as a fixed word (its place, or the frame's name), nil without one; the second value is
-- false when GetUIPanel is missing, failed or hid its answer: then only the three frames were looked at.
function Screen.Window()
	local get, sure = _G.GetUIPanel, true
	if type(get) == "function" then
		for i = 1, #PANELS do
			local ok, panel = pcall(get, PANELS[i])
			if not ok then
				sure = false
			elseif type(panel) ~= "nil" then
				if IsSecret(panel) then
					sure = false
				elseif panel and frameShown(panel) ~= false then
					return PANELS[i], sure
				end
			end
		end
	else
		sure = false
	end
	for i = 1, #WINDOWS do
		if frameShown(_G[WINDOWS[i]]) == true then return WINDOWS[i], sure end
	end
	return nil, sure
end

-- The height of the physical screen in pixels (UI/Theme.lua, one physical pixel), nil when the client cannot say.
function Compat.PhysicalScreenHeight()
	local fn = Resolve("GetPhysicalScreenSize")
	if type(fn) ~= "function" then return nil end
	local ok, _, height = pcall(fn)
	if ok and not Compat.IsSecret(height) and type(height) == "number" and height > 0 then return height end
	return nil
end

-- Where the pointer is, in the pixels of the screen (GetCursorPosition): x, y, or nil when the client cannot say or
-- hides it. A frame's own coordinates are these divided by its effective scale. Allocation-free: it runs while the pointer
-- is over the timeline (SPEC-05 §4.8). How it follows the UI and window scale is [to be tried in game].
function Compat.CursorPosition()
	local fn = Resolve("GetCursorPosition")
	if type(fn) ~= "function" then return nil end
	local ok, x, y = pcall(fn)
	if not ok or IsSecret(x) or IsSecret(y) or not plainNumber(x) or not plainNumber(y) then return nil end
	return x, y
end

-- Flashes the game's icon in the taskbar (FlashClientIcon, SPEC-11 §5): true when the client took the call, else false
-- and why ("missing" or "error"). `briefly` defaults to false; that the game then flashes until the player comes back to
-- it, and does nothing while its window is in front, is [to be tried in game]. Never raises and allocates nothing.
function Compat.FlashClient(briefly)
	local fn = Resolve("FlashClientIcon")
	if type(fn) ~= "function" then return false, "missing" end
	if not pcall(fn, briefly == true) then return false, "error" end
	return true, nil
end

-- Whether a modifier key is held: name "shift", "ctrl" or "alt" (the keys of the replay window, SPEC-05 §5.5): true or
-- false, nil when the client cannot say or hides it.
local MODIFIERS = { shift = "IsShiftKeyDown", ctrl = "IsControlKeyDown", alt = "IsAltKeyDown" }
function Compat.ModifierDown(name)
	local fn = MODIFIERS[name] and Resolve(MODIFIERS[name])
	if type(fn) ~= "function" then return nil end
	local ok, down = pcall(fn)
	if not ok or IsSecret(down) or type(down) ~= "boolean" then return nil end
	return down
end

-- A colour object for the widget methods that want one (SetGradient); a plain table when the client has no CreateColor.
function Compat.CreateColor(r, g, b, a)
	local fn = Resolve("CreateColor")
	if type(fn) == "function" then
		local ok, colour = pcall(fn, r, g, b, a)
		if ok and colour then return colour end
	end
	return { r = r, g = g, b = b, a = a }
end

-- The game's font files of the alphabets other than the client's own (M19.2, SPEC-08 §11.2, ADR 0029 point 2): the
-- files the game's Fonts.xml gives to the members of its font families on the live clients, one for text and one for
-- the display face. Whether a client of another language has them is [probe P18] (a hypothesis until then); a file
-- that is not there makes SetFont answer false, and UI/Theme.lua tries the next candidate.
Compat.GAME_FONT_FILES = {
	russian = { STANDARD = "Fonts\\FRIZQT___CYR.TTF", FRIZQT = "Fonts\\FRIZQT___CYR.TTF" },
	korean = { STANDARD = "Fonts\\2002.TTF", FRIZQT = "Fonts\\2002B.TTF" },
	simplifiedchinese = { STANDARD = "Fonts\\ARKai_T.ttf", FRIZQT = "Fonts\\ARKai_C.ttf" },
	traditionalchinese = { STANDARD = "Fonts\\blei00d.TTF", FRIZQT = "Fonts\\bHEI01B.TTF" },
}
-- The alphabet of the client's own fonts: what its STANDARD_TEXT_FONT draws.
local CLIENT_ALPHABET = { ruRU = "russian", koKR = "korean", zhCN = "simplifiedchinese", zhTW = "traditionalchinese" }
function Compat.ClientAlphabet()
	return CLIENT_ALPHABET[Compat.ClientLocale()] or "roman"
end

-- The path of a font of the game, the fallback of an addon font: "FRIZQT" for the display face, anything else for text.
-- `alphabet` (M19.2): "roman" (or nil), "russian", "korean", "simplifiedchinese" or "traditionalchinese"; the client's
-- own alphabet is its STANDARD_TEXT_FONT / UNIT_NAME_FONT (interface globals the dump does not list, row ui.GameFonts),
-- another one the file of GAME_FONT_FILES.
function Compat.GameFontPath(key, alphabet)
	if alphabet and alphabet ~= "roman" and alphabet ~= Compat.ClientAlphabet() then
		local files = Compat.GAME_FONT_FILES[alphabet]
		if files then return files[key == "FRIZQT" and "FRIZQT" or "STANDARD"] end
	end
	local path = Resolve(key == "FRIZQT" and "UNIT_NAME_FONT" or "STANDARD_TEXT_FONT")
	return type(path) == "string" and path or "Fonts\\FRIZQT__.TTF"
end

-- The 9-slice mode of a texture (Enum.UITextureSliceMode.Stretched), 0 when the client does not name it.
function Compat.SliceModeStretched()
	local mode = Resolve("Enum.UITextureSliceMode.Stretched")
	return type(mode) == "number" and mode or 0
end

-- Plays the sound kit `kit` of the game (the sound of an alert, Data/Alerts.lua, SPEC-04 §1.4): true when the client
-- took the call, else false and why ("no-kit", "missing", "error", or "refused" when the client answers that it did not
-- play it). Both paths of the dump take the kit first; every other argument keeps its default. Never raises and
-- allocates nothing. Whether the kit exists and is heard on Forever is [to be tried in game].
function Compat.PlaySound(kit)
	if IsSecret(kit) or plainNumber(kit) == nil then return false, "no-kit" end
	local fn = Resolve("PlaySound")
	if type(fn) ~= "function" then fn = Resolve("C_Sound.PlaySound") end
	if type(fn) ~= "function" then return false, "missing" end
	local ok, played = pcall(fn, kit)
	if not ok then return false, "error" end
	if not IsSecret(played) and played == false then return false, "refused" end
	return true, nil
end

-- Whether the game's own threat warning is on (ALR-03, the note of the *Alerts* card): true or false, nil when the
-- client does not say (no function, an error, a secret or another type). What it shows on Forever is [to be tried in
-- game].
function Compat.ThreatWarningEnabled()
	local value = first("IsThreatWarningEnabled")
	if type(value) == "boolean" then return value end
	return nil
end

-- Whether the game shows the enemy nameplates (the note of the *Plateswarden* card): true or false, or nil and why
-- ("missing", "error", "secret", "nil"). The name of the setting is not in the dump [probe P13]. Read only.
function Compat.EnemyPlatesShown()
	local fn = Resolve("GetCVarBool")
	if type(fn) ~= "function" then return nil, "missing" end
	local ok, value = pcall(fn, "nameplateShowEnemies")
	if not ok then return nil, "error" end
	if Compat.IsSecret(value) then return nil, "secret" end
	if type(value) ~= "boolean" then return nil, "nil" end
	return value
end

-- Reloads the interface (the *Reload now* button of Settings): true when the client took the call. A click is the
-- hardware event the client may ask for.
function Compat.Reload()
	local fn = Resolve("C_UI.Reload")
	if type(fn) ~= "function" then fn = Resolve("ReloadUI") end
	if type(fn) ~= "function" then return false end
	return (pcall(fn))
end

-- The game's own Settings window (interface code the dump does not list [to be tried in game]): true when a panel can
-- be registered in it.
function Compat.HasSettingsPanel()
	return type(Resolve("Settings.RegisterCanvasLayoutCategory")) == "function"
		and type(Resolve("Settings.RegisterAddOnCategory")) == "function"
end

-- Adds `frame` to Options > AddOns under `name`. Returns the category, or nil and "unavailable" or "failed". Never
-- raises.
function Compat.RegisterSettingsPanel(frame, name)
	if not Compat.HasSettingsPanel() then return nil, "unavailable" end
	local ok, category = pcall(function()
		local made = Resolve("Settings.RegisterCanvasLayoutCategory")(frame, name)
		Resolve("Settings.RegisterAddOnCategory")(made)
		return made
	end)
	if ok and category then return category end
	if not ok and ns.Diagnostics then ns.Diagnostics.Record(category) end
	return nil, "failed"
end

-- Esc closes the named frame (UISpecialFrames). False when the client has no such list.
function Compat.CloseOnEscape(frameName)
	local list = Resolve("UISpecialFrames")
	if type(list) ~= "table" or type(frameName) ~= "string" then return false end
	for i = 1, #list do
		if list[i] == frameName then return true end
	end
	list[#list + 1] = frameName
	return true
end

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

function Unit.Exists(unit) return ask("UnitExists", unit) end
function Unit.IsDead(unit) return ask("UnitIsDead", unit) end
function Unit.CanAttack(unit, other) return ask("UnitCanAttack", unit, other) end
function Unit.IsUnit(unit, other) return ask("UnitIsUnit", unit, other) end
function Unit.AffectingCombat(unit) return ask("UnitAffectingCombat", unit) end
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
-- The name shown for a unit (never stored outside the sessions, SPEC-02 §1) [probe P9].
function Unit.Name(unit) return text("UnitName", unit) end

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
function Unit.IsPlayer(unit) return ask("UnitIsPlayer", unit) end
function Unit.PlayerControlled(unit) return ask("UnitPlayerControlled", unit) end
function Unit.IsTapDenied(unit) return ask("UnitIsTapDenied", unit) end
function Unit.WidgetsOnly(unit) return ask("UnitNameplateShowsWidgetsOnly", unit) end
function Unit.IsGameObject(unit) return ask("UnitIsGameObject", unit) end
function Unit.IsBossMob(unit) return ask("UnitIsBossMob", unit) end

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
function OwnUnit.Exists(unit) return ask("UnitExists", unit, nil, true) end
function OwnUnit.IsUnit(unit, other) return ask("UnitIsUnit", unit, other, true) end
function OwnUnit.CanAttack(unit, other) return ask("UnitCanAttack", unit, other, true) end
function OwnUnit.AffectingCombat(unit) return ask("UnitAffectingCombat", unit, nil, true) end
function OwnUnit.IsPlayer(unit) return ask("UnitIsPlayer", unit, nil, true) end
function OwnUnit.PlayerControlled(unit) return ask("UnitPlayerControlled", unit, nil, true) end
function OwnUnit.IsTapDenied(unit) return ask("UnitIsTapDenied", unit, nil, true) end
function OwnUnit.WidgetsOnly(unit) return ask("UnitNameplateShowsWidgetsOnly", unit, nil, true) end
function OwnUnit.IsGameObject(unit) return ask("UnitIsGameObject", unit, nil, true) end
function OwnUnit.IsBossMob(unit) return ask("UnitIsBossMob", unit, nil, true) end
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

local CountUnit = {}
Compat.CountUnit = CountUnit
function CountUnit.Exists(unit) return flag("UnitExists", unit) end
function CountUnit.IsPlayer(unit) return flag("UnitIsPlayer", unit) end
function CountUnit.PlayerControlled(unit) return flag("UnitPlayerControlled", unit) end
function CountUnit.CanAttack(unit, other) return flag("UnitCanAttack", unit, other) end
function CountUnit.Reaction(unit, other) return whole("UnitReaction", unit, other, 1, 8, true) end
function CountUnit.IsDead(unit) return flag("UnitIsDead", unit) end
function CountUnit.IsTapDenied(unit) return flag("UnitIsTapDenied", unit) end
function CountUnit.AffectingCombat(unit) return flag("UnitAffectingCombat", unit) end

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
-- The character's spells (M16.3, SPEC-04 §9.1 F2-F8, §9.8; ADR 0024 point 3). Used by Data/AbilityBook.lua only, for
-- the identifiers of Data/Abilities.lua, and only while the `classadvice` switch is on (CA-10). Allocation-free: each
-- answers the value, or nil and why ("no-spell": not a whole positive number or a secret, never handed to the client;
-- "no-unit", "missing", "error", "secret", "nil": no answer of the expected type). A secret answer is never kept,
-- compared or returned (ARC-11), and nothing is guessed: only a readable `true` of F3 makes a tool (CA-01).
---------------------------------------------------------------------------------------------------------------------
local Spell = {}
Compat.Spell = Spell

-- The calls of F3, in the order they are tried: the first that exists answers. Which one says "known" for a lower
-- rank of a known spell is [probe P15]: this list changes here only. C_SpellBook.IsSpellKnown gets the spell bank of
-- the book (nil: the client's default, Player; SPEC-09 Q88), IsPlayerSpell the identifier only.
Spell.KNOWN = { "C_SpellBook.IsSpellKnown", "IsPlayerSpell" }
-- How many spell calls reached the client (the cost of SPEC-04 §9.8, at most 8 per tip change; numbers only).
Spell.stats = { calls = 0 }
local spellStats = Spell.stats

local function spellArg(id)
	return not IsSecret(id) and type(id) == "number" and id > 0 and id % 1 == 0
end

-- The first value of path(a, b) under pcall, counted, checked for secrecy.
local function spellOne(path, a, b)
	local fn = Resolve(path)
	if type(fn) ~= "function" then return nil, "missing" end
	spellStats.calls = spellStats.calls + 1
	local ok, value = pcall(fn, a, b)
	if not ok then return nil, "error" end
	if IsSecret(value) then return nil, "secret" end
	return value, nil
end

-- A boolean answer about a spell: true, false, or nil and why.
local function spellFlag(path, id, b)
	if not spellArg(id) then return nil, "no-spell" end
	local value, reason = spellOne(path, id, b)
	if reason then return nil, reason end
	if type(value) ~= "boolean" then return nil, "nil" end
	return value, nil
end

-- F2: whether the identifier exists on this client (C_Spell.DoesSpellExist). For /atw debug only.
function Spell.Exists(id) return spellFlag("C_Spell.DoesSpellExist", id) end

-- F3: whether the character knows the spell: true, false, or nil and why. The first call of Spell.KNOWN that exists
-- answers; "missing" when none does. `bank` goes to C_SpellBook.IsSpellKnown only (nil: the client's default).
function Spell.Known(id, bank)
	local known = Spell.KNOWN
	for i = 1, #known do
		local path = known[i]
		if type(Resolve(path)) == "function" then
			if path == "C_SpellBook.IsSpellKnown" then return spellFlag(path, id, bank) end
			return spellFlag(path, id)
		end
	end
	if not spellArg(id) then return nil, "no-spell" end
	return nil, "missing"
end

-- F4: the name the game gives the spell, in the client's language (C_Spell.GetSpellName), or nil and why. Shown,
-- never kept, saved or put on the Bus (CA-08, CA-09); a secret name is no name (it is not handed to a text).
function Spell.Name(id)
	if not spellArg(id) then return nil, "no-spell" end
	local name, reason = spellOne("C_Spell.GetSpellName", id)
	if reason then return nil, reason end
	name = plainString(name)
	if name == nil then return nil, "nil" end
	return name, nil
end

-- F4: the icon of the spell (C_Spell.GetSpellTexture, a fileID), or nil and why.
function Spell.Icon(id)
	if not spellArg(id) then return nil, "no-spell" end
	local icon, reason = spellOne("C_Spell.GetSpellTexture", id)
	if reason then return nil, reason end
	if plainNumber(icon) == nil and plainString(icon) == nil then return nil, "nil" end
	return icon, nil
end

-- The state of the cooldown object of fn(id, true): "ready", "not-ready", "secret" (the object, or a value in it, is
-- secret) or "nil" (no object, or an answer of another type). The object stays in this function: never kept,
-- compared, returned or saved; only its two methods of the dump are asked (LuaDurationObjectAPI).
local function durationState(fn, id)
	local duration = fn(id, true)
	if IsSecret(duration) then return "secret" end
	local kind = type(duration)
	if kind ~= "table" and kind ~= "userdata" then return "nil" end
	local hasSecret = duration:HasSecretValues()
	if IsSecret(hasSecret) or hasSecret == true then return "secret" end
	local zero = duration:IsZero()
	if IsSecret(zero) then return "secret" end
	if zero == true then return "ready" end
	if zero == false then return "not-ready" end
	return "nil"
end

-- F5: whether the spell is ready (its cooldown, the global cooldown ignored): true (ready), false (not ready), or nil
-- and why ("secret": the game draws it, F6; "nil", "error", "missing", "no-spell"). CA-02: only a readable answer
-- says ready or not ready.
function Spell.Ready(id)
	if not spellArg(id) then return nil, "no-spell" end
	local fn = Resolve("C_Spell.GetSpellCooldownDuration")
	if type(fn) ~= "function" then return nil, "missing" end
	spellStats.calls = spellStats.calls + 1
	local ok, how = pcall(durationState, fn, id)
	if not ok then return nil, "error" end
	if how == "ready" then return true, nil end
	if how == "not-ready" then return false, nil end
	return nil, how
end

-- How long the cooldown of F5 still lasts (M18.9: a cast bar changes when the interrupt comes back, and no event is
-- promised for that moment): seconds, or nil when a value is secret or the client does not say.
local function durationLeft(fn, id)
	local duration = fn(id, true)
	if IsSecret(duration) then return nil end
	local hasSecret = duration:HasSecretValues()
	if IsSecret(hasSecret) or hasSecret == true then return nil end
	local left = duration:GetRemainingDuration()
	if IsSecret(left) then return nil end
	return plainNumber(left)
end

function Spell.Left(id)
	local fn = Resolve("C_Spell.GetSpellCooldownDuration")
	if type(fn) ~= "function" or not spellArg(id) then return nil end
	spellStats.calls = spellStats.calls + 1
	local ok, left = pcall(durationLeft, fn, id)
	return ok and left or nil
end

-- F7: whether the spell is usable now (C_Spell.IsSpellUsable, the first value): true, false, or nil and why. Only a
-- readable false sets a tool aside (CA-03).
function Spell.Usable(id) return spellFlag("C_Spell.IsSpellUsable", id) end

-- F8: whether `unit` is in range of the spell (C_Spell.IsSpellInRange): true, false, or nil and why ("nil": the
-- client could not check). Only for the tool shown, only the tooltip's *Out of range now* (CA-11).
function Spell.InRange(id, unit)
	if not unitArg(unit) then return nil, "no-unit" end
	return spellFlag("C_Spell.IsSpellInRange", id, unit)
end

local function handCooldown(cooldown, fn, id)
	cooldown:SetCooldownFromDurationObject(fn(id, true), true)
end

-- F6: the cooldown of the spell drawn by the game on a Cooldown widget of the addon (ADR 0024 point 3): the object of
-- C_Spell.GetSpellCooldownDuration goes to SetCooldownFromDurationObject in the same statement, never read, kept or
-- compared; this is the only place that hands it over. Returns ok and why not ("no-widget", "no-spell", "missing",
-- "error"). Used from M16.4 (the Coach strip and the plate's advice line).
function Spell.FillCooldown(cooldown, id)
	if IsSecret(cooldown) or type(cooldown) ~= "table" then return false, "no-widget" end
	if not spellArg(id) then return false, "no-spell" end
	local fn = Resolve("C_Spell.GetSpellCooldownDuration")
	if type(fn) ~= "function" then return false, "missing" end
	spellStats.calls = spellStats.calls + 1
	if not pcall(handCooldown, cooldown, fn, id) then return false, "error" end
	return true, nil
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

---------------------------------------------------------------------------------------------------------------------
-- The nameplates (M14.3, SPEC-10 §3, §5.1, §9, §12; ADR 0023, 0024): the frame lookup, the addons that stop the plates
-- and the hand-overs of secret values to the plates' own widgets.
---------------------------------------------------------------------------------------------------------------------
-- The game's nameplate frames are only looked up here: C_NamePlate.GetNamePlateForUnit(unit, false) (never the forbidden
-- ones), their IsForbidden() and the `UnitFrame` field read with rawget. No field of theirs is written and no other
-- method is called, but SetAlpha and the guard's two hooks on the unit frame (M14.4, §5, below). No CVar is ever
-- written (NP-02). Whether the lookup finds every enemy plate is [probe P14].
local Plates = {}
Compat.Plates = Plates

-- The nameplate addons that stop Threatwarden's plates (§9, SPEC-09 Q69): one place.
Plates.OTHERS = { "Plater", "TidyPlates_ThreatPlates", "TidyPlates", "Kui_Nameplates", "NeatPlates", "ElvUI" }

-- The folder name of the first addon of Plates.OTHERS the client has loaded (or is loading), nil when none (or when the
-- client cannot say: the second value is then "missing"). The name of an addon is not personal data.
function Plates.OthersLoaded()
	local fn = Resolve("C_AddOns.IsAddOnLoaded")
	if type(fn) ~= "function" then return nil, "missing" end
	local others = Plates.OTHERS
	for i = 1, #others do
		local ok, loadedOrLoading, loaded = pcall(fn, others[i])
		if ok and not IsSecret(loadedOrLoading) and not IsSecret(loaded)
			and (loadedOrLoading == true or loaded == true) then
			return others[i], nil
		end
	end
	return nil, nil
end

-- frame:IsForbidden() through a guarded lookup: true, false, or nil when the frame cannot say.
local function forbidden(frame)
	local fn = method(frame, "IsForbidden")
	if not fn then return nil end
	local ok, answer = pcall(fn, frame)
	if not ok or IsSecret(answer) or type(answer) ~= "boolean" then return nil end
	return answer
end

-- Plates.FrameFor(unit) -> the game's nameplate frame of `unit` (the base frame, NamePlateFrame), or nil and why:
-- "no-unit", "missing", "error", "secret", "no-frame" (no plate, or a forbidden one: includeForbidden is false),
-- "forbidden" (the frame says it is). Allocation-free; the frame is never written to.
function Plates.FrameFor(unit)
	if not unitArg(unit) then return nil, "no-unit" end
	local fn = Resolve("C_NamePlate.GetNamePlateForUnit")
	if type(fn) ~= "function" then return nil, "missing" end
	local ok, frame = pcall(fn, unit, false)
	if not ok then return nil, "error" end
	if IsSecret(frame) then return nil, "secret" end
	if type(frame) ~= "table" then return nil, "no-frame" end
	local isForbidden = forbidden(frame)
	if isForbidden == nil then return nil, "error" end
	if isForbidden then return nil, "forbidden" end
	return frame, nil
end

-- The nameplate frame of the player's target (SPEC-10 §2.2 *Target*): compared by the plates with their own frames,
-- never with UnitIsUnit. nil and why as FrameFor.
function Plates.TargetFrame() return Plates.FrameFor("target") end

-- Whether the plate of `unit` is behind the player's camera (SPEC-11 §11, M22.3): true or false, or nil and why
-- ("no-unit", "missing", "error", "secret", "nil"). Only for Data/Direction.lua; nothing is measured and no position is
-- asked (SPEC-11 DR-01). Allocation-free: up to a dozen of these a step.
function Plates.BehindCamera(unit)
	if not unitArg(unit) then return nil, "no-unit" end
	local value, why = one("C_NamePlateManager.IsNamePlateUnitBehindCamera", unit)
	if why then return nil, why end
	if type(value) ~= "boolean" then return nil, "nil" end
	return value, nil
end

-- The game's option for nameplates outside the screen (the note of the *Vigilwarden* card, SPEC-11 §11.1): true or
-- false, or nil and why ("missing", "error", "secret", "nil"). A client without the option answers nil, which is never
-- taken for *off*. Read only; the name is not in the dump [probe P20].
function Plates.Offscreen()
	local value, why = one("GetCVarBool", "nameplateShowOffscreen")
	if why then return nil, why end
	if type(value) ~= "boolean" then return nil, "nil" end
	return value, nil
end

-- The game's unit frame inside a nameplate frame (its `UnitFrame` field, read with rawget), or nil and why: "no-frame"
-- (not there yet: the game's handler has not run), "forbidden", "error". Read only (§5.1).
function Plates.GameUnitFrame(plateFrame)
	if type(plateFrame) ~= "table" or IsSecret(plateFrame) then return nil, "no-frame" end
	local unitFrame = rawget(plateFrame, "UnitFrame")
	if IsSecret(unitFrame) or type(unitFrame) ~= "table" then return nil, "no-frame" end
	local isForbidden = forbidden(unitFrame)
	if isForbidden == nil then return nil, "error" end
	if isForbidden then return nil, "forbidden" end
	return unitFrame, nil
end

-- Whether a nameplate frame of the game may get a child of the addon: true, or nil and why ("no-frame", "forbidden",
-- "error"). Its IsForbidden is the only method called (NAME_PLATE_CREATED hands the frame over, M14.4).
function Plates.Usable(plateFrame)
	if type(plateFrame) ~= "table" or IsSecret(plateFrame) then return nil, "no-frame" end
	local isForbidden = forbidden(plateFrame)
	if isForbidden == nil then return nil, "error" end
	if isForbidden then return nil, "forbidden" end
	return true, nil
end

-- Hiding and giving back the game's unit frame (M14.4, SPEC-10 §5; ADR 0023). The technique (the alpha of the game's
-- `UnitFrame` and a guard hooked on it) is the one ThreatPlates and Plater use on this client, read for their technique
-- only and rewritten here (ADR 0025); where they move the game's frame, Threatwarden does not (SPEC-09 Q68).
--   * the only writes: unitFrame:SetAlpha(0) to hide it, unitFrame:SetAlpha(1) to give it back;
--   * the guard: the first time a unit frame is hidden, hooksecurefunc(unitFrame, "SetAlpha", guard) and
--     unitFrame:HookScript("OnShow", guard), once per frame for good (a hook cannot be removed: given back, the
--     guard finds the frame out of its table and does nothing). While the addon keeps the frame hidden the guard puts
--     the alpha back to 0, with a flag that keeps it out of its own hook, and tells the plates (Plates.onGuard);
--   * never Hide, Show, SetShown, SetParent, ClearAllPoints, SetPoint, a field, a script, an event of the game's frame.
-- Whether the alpha holds, how often the game puts it back and whether it can be set in combat are [probe P14].
Plates.ALPHA_IN_COMBAT = true            -- [probe P14]: SetAlpha on the game's unit frame is allowed in combat
Plates.alphaInCombat = Plates.ALPHA_IN_COMBAT   -- false once a blocked action blames the addon in combat (§5.3)
Plates.onGuard = nil                     -- function(plateFrame, how) of the plates (UI/Plates.lua): "returned", "lost"
Plates.guardStats = { returned = 0, lost = 0, hooked = 0, hookFailed = 0 }

-- plateFrame -> its unit frame while the addon keeps it hidden, false once given back: a key is never set back to nil
-- (Lua 5.1 rehashes a reused table when a key a collection found nil gets a value again, which allocates: SPEC-10 §11)
local hiddenOf = setmetatable({}, { __mode = "kv" })
local plateOfUnitFrame = setmetatable({}, { __mode = "kv" })   -- unit frame -> its plateFrame, from the first hide
local hooked = setmetatable({}, { __mode = "k" })       -- unit frame -> true once the guard's two hooks are on it
local guarding = false                                   -- our own SetAlpha is running: the guard stays out

local function lockedOut()
	return not Plates.alphaInCombat and Compat.InCombatLockdown()
end

local function setAlpha(unitFrame, alpha)
	guarding = true
	local ok = pcall(unitFrame.SetAlpha, unitFrame, alpha)
	guarding = false
	return ok
end

local function tell(plateFrame, how)
	local fn = Plates.onGuard
	if type(fn) == "function" then pcall(fn, plateFrame, how) end
end

-- Hooked on SetAlpha (self, alpha) and on OnShow (self): the game put the frame back on screen.
local function guard(self, alpha)
	if guarding then return end
	local plateFrame = plateOfUnitFrame[self]
	if plateFrame == nil or hiddenOf[plateFrame] ~= self then return end   -- given back: nothing
	if alpha ~= nil and not IsSecret(alpha) and alpha == 0 then return end   -- the game hid it too
	local s = Plates.guardStats
	if lockedOut() or not setAlpha(self, 0) then
		hiddenOf[plateFrame] = false   -- the game's frame is on screen again: the plates give theirs up (NP-13)
		s.lost = s.lost + 1
		tell(plateFrame, "lost")
		return
	end
	s.returned = s.returned + 1
	tell(plateFrame, "returned")
end

local function hook(unitFrame)
	if hooked[unitFrame] then return end
	hooked[unitFrame] = true
	local s = Plates.guardStats
	local hookFn = Resolve("hooksecurefunc")
	local okAlpha = type(hookFn) == "function" and pcall(hookFn, unitFrame, "SetAlpha", guard)
	local okShow = pcall(unitFrame.HookScript, unitFrame, "OnShow", guard)
	if okAlpha and okShow then s.hooked = s.hooked + 1 else s.hookFailed = s.hookFailed + 1 end
end

-- Plates.HideGameFrame(plateFrame) -> true, or false and why: "no-frame" (no unit frame yet: the game's handler has
-- not run), "forbidden", "error", "combat" (the alpha is set out of combat only, §5.3), "blocked" (the client blocked
-- it just now). Allocation-free after the first time a frame is hidden.
function Plates.HideGameFrame(plateFrame)
	local unitFrame, why = Plates.GameUnitFrame(plateFrame)
	if not unitFrame then return false, why end
	if lockedOut() then
		if hiddenOf[plateFrame] == unitFrame then return true, nil end   -- still hidden from before the fight
		return false, "combat"
	end
	hook(unitFrame)
	plateOfUnitFrame[unitFrame] = plateFrame
	hiddenOf[plateFrame] = unitFrame
	local before = Plates.alphaInCombat
	if not setAlpha(unitFrame, 0) then
		hiddenOf[plateFrame] = false
		return false, "error"
	end
	if before and not Plates.alphaInCombat then   -- a blocked action blamed the addon during the call
		hiddenOf[plateFrame] = false
		return false, "blocked"
	end
	return true, nil
end

-- Plates.ShowGameFrame(plateFrame) -> true (given back, or never hidden by the addon: "not-hidden"), or false and why:
-- "combat" (still hidden: the alpha is set out of combat only), "error". Only a frame the addon hid is touched.
function Plates.ShowGameFrame(plateFrame)
	if type(plateFrame) ~= "table" then return true, "not-hidden" end
	local unitFrame = hiddenOf[plateFrame]
	if not unitFrame then return true, "not-hidden" end
	if lockedOut() then return false, "combat" end
	hiddenOf[plateFrame] = false   -- first: the guard leaves it alone from now on
	if not setAlpha(unitFrame, 1) then return false, "error" end
	return true, nil
end

-- Whether the addon keeps the game's unit frame of this plate hidden.
function Plates.IsHidden(plateFrame) return type(plateFrame) == "table" and not not hiddenOf[plateFrame] end

-- Every game frame the addon keeps hidden, given back (PLAYER_LOGOUT, the plates turned off). Returns how many were
-- given back and how many are left (combat, §5.3).
function Plates.ShowAllGameFrames()
	local given, left = 0, 0
	for plateFrame, unitFrame in pairs(hiddenOf) do
		if unitFrame then
			if Plates.ShowGameFrame(plateFrame) then given = given + 1 else left = left + 1 end
		end
	end
	return given, left
end

-- How many game frames the addon keeps hidden now.
function Plates.HiddenCount()
	local n = 0
	for _, unitFrame in pairs(hiddenOf) do if unitFrame then n = n + 1 end end
	return n
end

-- The hand-overs (§3, ADR 0024): each calls the game and gives its answer to a widget of the plates in the same
-- statement; the value is never compared, kept, put on the Bus or returned. The widgets are the plates' own
-- (StatusBar, FontString, Texture). Each returns ok (true when the widget got the game's answer) and how: nil (a
-- readable answer), "secret" (handed unread), "nil" (no answer), "missing", "error", "no-unit", "no-widget", "no-kind".
-- The interpolation of the bars is Enum.StatusBarInterpolation.Immediate, looked up when used [to be tried in game].
local function enumValue(path)
	local value = Resolve(path)
	if IsSecret(value) then return nil end
	return plainNumber(value)
end

local function widget(w) return type(w) == "table" and not IsSecret(w) end

local function handHealth(bar, maxFn, fn, unit, interpolation)
	if interpolation then
		bar:SetMinMaxValues(0, maxFn(unit), interpolation)
		bar:SetValue(fn(unit, false), interpolation)
	else
		bar:SetMinMaxValues(0, maxFn(unit))
		bar:SetValue(fn(unit, false))
	end
end

-- The health bar's interpolation is a constant of the client: looked up until found, then kept (it is asked at every
-- health event, SPEC-10 §11).
local immediate

-- The health bar: UnitHealthMax and UnitHealth (no prediction) straight into SetMinMaxValues and SetValue (§2.2).
function Plates.FillHealth(bar, unit)
	if not widget(bar) then return false, "no-widget" end
	if not unitArg(unit) then return false, "no-unit" end
	local maxFn, fn = Resolve("UnitHealthMax"), Resolve("UnitHealth")
	if type(maxFn) ~= "function" or type(fn) ~= "function" then return false, "missing" end
	if immediate == nil then immediate = enumValue("Enum.StatusBarInterpolation.Immediate") end
	if not pcall(handHealth, bar, maxFn, fn, unit, immediate) then
		return false, "error"
	end
	return true, nil
end

-- Writes one answer into the widget and into each of `copies` (the halo of the plate's text, M14.5): the same
-- statement-level hand-over, nothing kept.
local function setTexts(text, copies, value)
	text:SetText(value)
	if copies then
		for i = 1, #copies do copies[i]:SetText(value) end
	end
end

-- The name: the first answer of UnitName into SetText; `unknown` (the text of PLATE_NAME_UNKNOWN, given by the view)
-- when there is none or the call fails. `copies` (optional, a list of FontStrings) get the same text from the same
-- answer. A readable name is shown, never kept.
function Plates.FillName(text, unit, unknown, copies)
	if not widget(text) then return false, "no-widget" end
	if not unitArg(unit) then return false, "no-unit" end
	local fn = Resolve("UnitName")
	local ok, name, how = false, nil, "missing"
	if type(fn) == "function" then
		ok, name = pcall(fn, unit)
		how = ok and "nil" or "error"
	end
	if ok and IsSecret(name) then
		if pcall(setTexts, text, copies, name) then return true, "secret" end
		return false, "error"
	end
	if ok and plainString(name) then
		if pcall(setTexts, text, copies, name) then return true, nil end
		how = "error"
	end
	pcall(setTexts, text, copies, unknown)
	return false, how
end

-- The casts (M14.6): per kind the info and duration functions, where `notInterruptible` is in the info answers and
-- which way the timer runs (Enum.StatusBarTimerDirection, interface code: a cast fills, a channel empties) [game].
local CASTS = {
	cast = { info = "UnitCastingInfo", duration = "UnitCastingDuration", lock = 8, direction = "ElapsedTime" },
	channel = { info = "UnitChannelInfo", duration = "UnitChannelDuration", lock = 7, direction = "RemainingTime" },
}
Plates.CASTS = CASTS

local function handTimer(bar, fn, unit, interpolation, direction)
	bar:SetTimerDuration(fn(unit), interpolation, direction)
end

-- The two directions of the timer, looked up until found, then kept (asked at every cast, SPEC-10 §11).
local directions = {}

-- The cast bar: the duration object of the cast or channel straight into SetTimerDuration; the game animates it (no
-- OnUpdate, NP-15). "missing" also when the client does not name the two enumerations.
function Plates.FillCast(bar, unit, kind)
	local cast = CASTS[kind]
	if not cast then return false, "no-kind" end
	if not widget(bar) then return false, "no-widget" end
	if not unitArg(unit) then return false, "no-unit" end
	local fn = Resolve(cast.duration)
	if immediate == nil then immediate = enumValue("Enum.StatusBarInterpolation.Immediate") end
	local direction = directions[kind]
	if direction == nil then
		direction = enumValue("Enum.StatusBarTimerDirection." .. cast.direction)
		directions[kind] = direction
	end
	if type(fn) ~= "function" or immediate == nil or direction == nil then return false, "missing" end
	if not pcall(handTimer, bar, fn, unit, immediate, direction) then return false, "error" end
	return true, nil
end

-- Hands the spell's name (to the text and its halo copies) and icon over; "nil" when the unit casts nothing. A secret
-- name is a cast whose answers are hidden: handed over all the same.
local function handSpell(text, icon, copies, fn, unit)
	local name, _, textureID = fn(unit)
	if not IsSecret(name) and name == nil then return "nil" end
	setTexts(text, copies, name)
	icon:SetTexture(textureID)
	return nil
end

-- The spell of the cast bar: its name into SetText (and into each of `copies`, the halo, M14.6) and its icon into
-- SetTexture; no spell id is kept or sent (§3). false and "nil" when the unit casts nothing of that kind.
function Plates.FillSpell(text, icon, unit, kind, copies)
	local cast = CASTS[kind]
	if not cast then return false, "no-kind" end
	if not widget(text) or not widget(icon) then return false, "no-widget" end
	if not unitArg(unit) then return false, "no-unit" end
	local fn = Resolve(cast.info)
	if type(fn) ~= "function" then return false, "missing" end
	local ok, how = pcall(handSpell, text, icon, copies, fn, unit)
	if not ok then return false, "error" end
	if how then return false, how end
	return true, nil
end

-- Whether the unit casts something now (M14.6, for a plate that appears during a cast): "cast", "channel", or nil and
-- how ("nil": nothing; "missing", "error", "no-unit"). Only whether the first answer (the spell's name) is there is
-- looked at: a secret name is a cast (never read).
local function casting(fn, unit)
	local name = fn(unit)
	return IsSecret(name) or name ~= nil
end

function Plates.Casting(unit)
	if not unitArg(unit) then return nil, "no-unit" end
	local how = "missing"
	for i = 1, 2 do
		local kind = i == 1 and "cast" or "channel"
		local fn = Resolve(CASTS[kind].info)
		if type(fn) == "function" then
			local ok, yes = pcall(casting, fn, unit)
			if ok and yes then return kind, nil end
			if not ok then how = "error" elseif how == "missing" then how = "nil" end
		end
	end
	return nil, how
end

-- Whether the client says the spell casting answers of the unit will be secret (C_Secrets
-- .ShouldUnitSpellCastingBeSecret): true, false, or nil and why. For /atw debug only (SPEC-10 §2.2).
function Plates.CastSecret(unit)
	if not unitArg(unit) then return nil, "no-unit" end
	local value, reason = one("C_Secrets.ShouldUnitSpellCastingBeSecret", unit)
	if reason then return nil, reason end
	return value == true, nil
end

-- The `at`-th answer of fn(unit).
local function answerAt(fn, unit, at) return (select(at, fn(unit))) end

local function paint(texture, colour)
	if type(colour) == "table" then
		pcall(texture.SetVertexColor, texture, colour.r or 1, colour.g or 1, colour.b or 1, colour.a or 1)
	end
end

-- A potentially secret boolean of the unit picks one of two colours of the addon (SPEC-10 §3, SPEC-09 Q70):
-- readable, the addon paints `yes` or `no`; secret, the game does (SetVertexColorFromBoolean); unknown, `no`.
-- Returns the readable flag, or nil and how.
local function chooseColour(fill, flag, how, yes, no)
	if how == "secret" then
		if pcall(fill.SetVertexColorFromBoolean, fill, flag, yes, no) then return nil, "secret" end
		paint(fill, no)
		return nil, "error"
	end
	if how then
		paint(fill, no)
		return nil, how
	end
	paint(fill, flag and yes or no)
	return flag, nil
end

-- One boolean answer of the client kept raw for a hand-over: flag, how (nil readable, "secret", "nil", "error",
-- "missing"). A secret is returned only to the hand-over functions below, never out of this file.
local function rawFlag(fn, unit, at)
	if type(fn) ~= "function" then return nil, "missing" end
	local ok, flag
	if at then ok, flag = pcall(answerAt, fn, unit, at) else ok, flag = pcall(fn, unit) end
	if not ok then return nil, "error" end
	if IsSecret(flag) then return flag, "secret" end
	if type(flag) ~= "boolean" then return nil, "nil" end
	return flag, nil
end

-- The look of a cast by `notInterruptible` of the info answers (M18.9, SPEC-10 §7.1). `look` is the view's own table of
-- four regions: `fill` and `square` take a colour, `lock` and `sign` (the symbol of every other look) their alpha.
--   readable        the addon chooses: `locked` with the lock, or `normal` with the sign;
--   secret          the game chooses with the same flag, never read: SetVertexColorFromBoolean on the two colours,
--                   SetAlphaFromBoolean on the two symbols. All four or none: if one fails, the look is not known;
--   nil or error    `unknown` with the sign: neither the lock nor the look of a cast that can be interrupted.
-- Returns the readable flag, or nil and how. The colours are UI/Theme.lua's ({ r, g, b, a } or colour objects).
local function handLook(look, flag, locked, normal)
	look.fill:SetVertexColorFromBoolean(flag, locked, normal)
	look.square:SetVertexColorFromBoolean(flag, locked, normal)
	look.lock:SetAlphaFromBoolean(flag, 1, 0)
	look.sign:SetAlphaFromBoolean(flag, 0, 1)
end

local function drawLook(look, colour, locked)
	paint(look.fill, colour)
	paint(look.square, colour)
	look.lock:SetAlpha(locked and 1 or 0)
	look.sign:SetAlpha(locked and 0 or 1)
end

function Plates.FillLock(look, unit, kind, locked, normal, unknown)
	local flag, how = nil, "no-unit"
	local cast = CASTS[kind]
	if not cast then how = "no-kind"
	elseif unitArg(unit) then flag, how = rawFlag(Resolve(cast.info), unit, cast.lock) end
	if how == "secret" then
		if pcall(handLook, look, flag, locked, normal) then return nil, "secret" end
		how = "error"
	end
	if how then flag = nil end
	pcall(drawLook, look, how and unknown or flag and locked or normal, flag == true)
	return flag, how
end

-- Shows `region` only while the cast can be interrupted, the game choosing with the secret flag (M18.9: the words of X1
-- above a plate's name). Returns whether the flag was handed over; if not, the region is shown.
function Plates.ShowInterruptible(region, unit, kind)
	local cast = CASTS[kind]
	if cast and unitArg(unit) then
		local flag, how = rawFlag(Resolve(cast.info), unit, cast.lock)
		if how == "secret" and pcall(region.SetAlphaFromBoolean, region, flag, 0, 1) then return true end
	end
	pcall(region.SetAlpha, region, 1)
	return false
end

-- Whether the cast of `kind` going on can be interrupted (M17.3, SPEC-04 TA-05): the only reading of
-- `notInterruptible`, kept nowhere and passed to no one. true for a readable false (it can), false for a readable true
-- (it cannot); otherwise nil and why: "secret", "nil" (no boolean: no cast, or the client gave none), "error",
-- "missing", "no-kind", "no-unit". Never true from an answer that is not readable [probe P16].
function Plates.Interruptible(unit, kind)
	local cast = CASTS[kind]
	if not cast then return nil, "no-kind" end
	if not unitArg(unit) then return nil, "no-unit" end
	local flag, how = rawFlag(Resolve(cast.info), unit, cast.lock)
	if how then return nil, how end
	return flag == false, nil
end

-- The colour of a mob already taken by others (UnitIsTapDenied): readable, `tapped` or `colour` (the reaction's);
-- secret, the game picks one of the two (SetVertexColorFromBoolean); nil or an error, `colour`. Returns the readable
-- flag, or nil and how.
function Plates.FillTapped(fill, unit, tapped, colour)
	if not widget(fill) then return nil, "no-widget" end
	if not unitArg(unit) then return nil, "no-unit" end
	local flag, how = rawFlag(Resolve("UnitIsTapDenied"), unit)
	return chooseColour(fill, flag, how, tapped, colour)
end

-- The raid marker (GetRaidTargetIndex, 1-8 or nil) on `texture`, which holds the game's sheet of 4 x 4 cells: readable,
-- the coordinates of its cell; secret, the index goes unread to SetSpriteSheetCell, which counts the cells the same way
-- and is what the game's own target frame calls (ADR 0024, update of 2026-12-20). Only type() looks at it first, so "no
-- marker" is told apart even where the client hides it. The view shows or hides the texture by the first answer. A
-- texture that got a secret may answer secret coordinates from then on: nobody asks for them. The texture is the
-- view's own, so it is not checked for secrecy (asked for 40 plates at turning on, SPEC-10 §11).
function Plates.FillMarker(texture, unit)
	if type(texture) ~= "table" then return false, "no-widget" end
	if not unitArg(unit) then return false, "no-unit" end
	local fn = Resolve("GetRaidTargetIndex")
	if type(fn) ~= "function" then return false, "missing" end
	local ok, index = pcall(fn, unit)
	if not ok then return false, "error" end
	if type(index) ~= "number" then return false, "nil" end
	if IsSecret(index) then
		if pcall(texture.SetSpriteSheetCell, texture, index, 4, 4) then return true, "secret" end
		return false, "refused"
	end
	if index < 1 or index > 8 or index % 1 ~= 0 then return false, "nil" end
	local left, top = (index - 1) % 4 / 4, index > 4 and 0.25 or 0
	texture:SetTexCoord(left, left + 0.25, top, top + 0.25)
	return true, nil
end

---------------------------------------------------------------------------------------------------------------------
-- Tactical advice (M17.3, SPEC-04 §10.1, §10.8). Each answer is readable or nil with why ("secret", "nil", "error",
-- "missing", "no-unit"); a secret is never kept. No position, no distance, no direction is ever asked (TA-07).
---------------------------------------------------------------------------------------------------------------------
-- Whether the client says a group member is in range (UnitInRange): true or false only when both answers are readable
-- and checkedRange is true; nil and "unchecked" when the client did not check. Only for the tank, only with
-- CastWatch.TANK_RANGE (P16): the line *The game says the tank is out of range*, never a number [probe P16].
local function inRangeAnswers(fn, unit)
	local inRange, checked = fn(unit)
	if IsSecret(inRange) or IsSecret(checked) then return nil, "secret" end
	if type(inRange) ~= "boolean" or type(checked) ~= "boolean" then return nil, "nil" end
	if not checked then return nil, "unchecked" end
	return inRange, nil
end

function Unit.InRange(unit)
	if not unitArg(unit) then return nil, "no-unit" end
	local fn = Resolve("UnitInRange")
	if type(fn) ~= "function" then return nil, "missing" end
	local ok, value, why = pcall(inRangeAnswers, fn, unit)
	if not ok then return nil, "error" end
	return value, why
end

-- The `id` of the creature type of a unit (UnitCreatureType's second answer; the name, in the client's language, is
-- never looked at): a whole number, or nil and why (TA-09) [probe P16: the numbers of the types].
function Unit.CreatureType(unit)
	if not unitArg(unit) then return nil, "no-unit" end
	local fn = Resolve("UnitCreatureType")
	if type(fn) ~= "function" then return nil, "missing" end
	local ok, id = pcall(answerAt, fn, unit, 2)
	if not ok then return nil, "error" end
	if IsSecret(id) then return nil, "secret" end
	id = plainNumber(id)
	if id == nil or id % 1 ~= 0 then return nil, "nil" end
	return id, nil
end

-- Whether the health of `unit` is under the share `share` (0 to 1) of its maximum (Y1, SPEC-04 §11.1): true or false, or
-- nil and why ("no-unit", "missing", "secret", "error", "nil": no readable number, or a maximum of 0). NEVER a number
-- comes out: the two values are read, compared and dropped here, and a secret one (or a maximum the client predicts as
-- secret) is never compared (ARC-11). The only read of an enemy's health outside the plates' bars [to be tried in game].
function Unit.HealthBelow(unit, share)
	if not unitArg(unit) then return nil, "no-unit" end
	if type(share) ~= "number" or share ~= share then return nil, "nil" end
	local health, healthMax = Resolve("UnitHealth"), Resolve("UnitHealthMax")
	if type(health) ~= "function" or type(healthMax) ~= "function" then return nil, "missing" end
	local predict = Resolve("C_Secrets.ShouldUnitHealthMaxBeSecret")
	if type(predict) == "function" then
		local ok, secret = pcall(predict, unit)
		if ok and (IsSecret(secret) or secret == true) then return nil, "secret" end
	end
	local okMax, max = pcall(healthMax, unit)
	local ok, current = pcall(health, unit)
	if not (ok and okMax) then return nil, "error" end
	if IsSecret(current) or IsSecret(max) then return nil, "secret" end
	current, max = plainNumber(current), plainNumber(max)
	if current == nil or max == nil or max <= 0 then return nil, "nil" end
	return current / max < share, nil
end

-- The pet (M20.2, SPEC-04 §11.1, SPEC-09 Q145).
local Pet = {}
Compat.Pet = Pet
Pet.SLOTS = 10   -- the action bar of the pet has 10 slots

-- The fixed word of the pet's active mode (`PET_MODE_AGGRESSIVE`, `PET_MODE_DEFENSIVE`, `PET_MODE_PASSIVE`...), from
-- GetPetActionInfo(slot): its first result is the name, its third says whether that name is a fixed word, its fourth
-- whether it is active; none of these is in the dump (no signature), so the answer is an assumption: any doubt (a
-- secret result, a second active mode, a name that is not a word of the game) is nil and why ("missing", "error",
-- "secret", "nil") and means silence [to be tried in game]. At most `slots` calls (default Pet.SLOTS).
local function modeOfSlot(fn, slot)
	local name, _, isToken, active = fn(slot)
	if IsSecret(name) or IsSecret(isToken) or IsSecret(active) then return nil, "secret" end
	if type(name) ~= "string" or isToken ~= true or active ~= true or name:sub(1, 9) ~= "PET_MODE_" then return nil, nil end
	return name, nil
end

function Pet.Mode(slots)
	local fn = Resolve("GetPetActionInfo")
	if type(fn) ~= "function" then return nil, "missing" end
	local found = nil
	for slot = 1, plainNumber(slots) or Pet.SLOTS do
		local ok, word, why = pcall(modeOfSlot, fn, slot)
		if not ok then return nil, "error" end
		if why then return nil, why end
		if word then
			if found and found ~= word then return nil, "nil" end   -- two modes active: a doubt
			found = word
		end
	end
	if not found then return nil, "nil" end
	return found, nil
end

local Player = {}
Compat.Player = Player

-- Whether the character is out of doors (IsOutdoors): true, false, or nil and why (TA-10) [probe P16: in a dungeon].
function Player.Outdoors()
	local value, reason = one("IsOutdoors")
	if reason then return nil, reason end
	if type(value) ~= "boolean" then return nil, "nil" end
	return value, nil
end

-- A yes-or-no answer about the player: true, false, or nil and why ("missing", "error", "secret", "nil"). Never a guess:
-- anything that is not a boolean is no answer.
local function yesNo(path, a)
	local value, reason = one(path, a)
	if reason then return nil, reason end
	if type(value) ~= "boolean" then return nil, "nil" end
	return value, nil
end

-- Whether the character is away from the keyboard (UnitIsAFK), moving (IsPlayerMoving) or stealthed (IsStealthed)
-- (M21.7, SPEC-11 §8, §6.2): true, false, or nil and why [to be tried in game].
function Player.AFK() return yesNo("UnitIsAFK", "player") end
function Player.Moving() return yesNo("IsPlayerMoving") end
function Player.Stealthed() return yesNo("IsStealthed") end

-- Whether the character is a ghost (UnitIsGhost): true, false, or nil and why (M21.6: no plate mark as a ghost).
function Player.Ghost()
	local value, reason = one("UnitIsGhost", "player")
	if reason then return nil, reason end
	if type(value) ~= "boolean" then return nil, "nil" end
	return value, nil
end

-- How many levels below the player's a mob still gives a reward (UnitQuestTrivialLevelRange): a whole number, or nil and
-- why (M21.4, SPEC-11 §6.3: green or grey) [to be tried in game].
function Player.TrivialRange() return whole("UnitQuestTrivialLevelRange", "player", nil, 0, 1000, true) end

-- Whether the character is in a resting place (IsResting): true, false, or nil and why (M21.5) [to be tried in game].
function Player.Resting()
	local value, reason = one("IsResting")
	if reason then return nil, reason end
	if type(value) ~= "boolean" then return nil, "nil" end
	return value, nil
end

-- Whether the character is dead or a ghost (UnitIsDeadOrGhost, system Unit): true, false, or nil and why; one question
-- for both, and only a readable false lets the announcement speak (M24.3, CN-08).
function Player.DeadOrGhost() return yesNo("UnitIsDeadOrGhost", "player") end

-- The player's health in whole points of the maximum, 1 to 100 (M24.3, SPEC-12 §1.1): nil and why ("missing", "error",
-- "secret", "nil": no readable number, a maximum of 0, no health left or more than the maximum). The two numbers are read,
-- checked and dropped here; nothing is estimated when one of them is hidden. Only for the message of
-- Data/ControlNotice.lua [to be tried in game: the client's documentation says the health is always secret].
function Player.HealthPercent()
	local current, why = one("UnitHealth", "player", false)   -- false: what the game knows, not its prediction
	if why then return nil, why end
	local max, whyMax = one("UnitHealthMax", "player")
	if whyMax then return nil, whyMax end
	current, max = plainNumber(current), plainNumber(max)
	if current == nil or max == nil or max <= 0 or max == math.huge or current <= 0 or current > max then return nil, "nil" end
	local percent = math.floor(current * 100 / max + 0.5)
	return percent < 1 and 1 or percent, nil
end

-- The auras of a plate (TA-08): only with CastWatch.AURAS (P16), only on the followed plates. Of the enemy only the
-- kind of its helpful auras (one field of AuraData, which P16 names), never a name or an identifier; of the character
-- only its own debuffs by the identifiers of its `weaken` rows.
local Aura = {}
Compat.Aura = Aura
Aura.stats = { calls = 0 }

local function auraCall(path, a, b)
	Aura.stats.calls = Aura.stats.calls + 1
	return one(path, a, b)
end

-- Whether the client says aura queries will be secret (C_Secrets.ShouldAurasBeSecret): true, false, or nil and why.
function Aura.Secret()
	local value, reason = auraCall("C_Secrets.ShouldAurasBeSecret")
	if reason then return nil, reason end
	return value == true, nil
end

-- One field of an aura table, readable or nil and why (the table and the field may each be secret).
local function field(aura, name)
	if IsSecret(aura) then return nil, "secret" end
	if type(aura) ~= "table" then return nil, "nil" end
	local ok, value = pcall(index, aura, name)
	if not ok then return nil, "error" end
	if IsSecret(value) then return nil, "secret" end
	return value, nil
end

-- The slots of the helpful auras, each read once: the first kind found in `kinds` (the value of the field `name` ->
-- the addon's word), false when every slot was readable and none matched, nil and why when one was not readable.
local function scanSlots(unit, name, kinds, getData, predict, ...)
	local unreadable = nil
	for i = 2, select("#", ...) do   -- the first answer is the continuation token
		local slot = select(i, ...)
		if IsSecret(slot) or type(slot) ~= "number" then
			unreadable = unreadable or "secret"
		else
			local secretSlot = false
			if type(predict) == "function" then
				local ok, yes = pcall(predict, unit, slot)
				secretSlot = ok and yes == true
			end
			if secretSlot then
				unreadable = unreadable or "secret"
			else
				Aura.stats.calls = Aura.stats.calls + 1
				local ok, aura = pcall(getData, unit, slot)
				if not ok then
					unreadable = unreadable or "error"
				else
					local value, why = field(aura, name)
					if why then
						unreadable = unreadable or why
					elseif value ~= nil then
						local word = kinds[value]
						if word then return word, nil end
					end
				end
			end
		end
	end
	if unreadable then return nil, unreadable end
	return false, nil
end

-- GetAuraSlots asked and its answers scanned, with no closure (nothing allocated).
local function scanHelpful(slots, unit, name, kinds, getData, predict)
	return scanSlots(unit, name, kinds, getData, predict, slots(unit, "HELPFUL"))
end

-- The first helpful aura of the unit whose field `name` has a value of `kinds` (value -> word): the word, false when
-- the client read every helpful aura and none is such, nil and why otherwise ("secret" also when the client predicts
-- secret auras).
function Aura.HelpfulKind(unit, name, kinds)
	if not unitArg(unit) then return nil, "no-unit" end
	if type(name) ~= "string" or type(kinds) ~= "table" then return nil, "nil" end
	if Aura.Secret() == true then return nil, "secret" end
	local slots, getData = Resolve("C_UnitAuras.GetAuraSlots"), Resolve("C_UnitAuras.GetAuraDataBySlot")
	if type(slots) ~= "function" or type(getData) ~= "function" then return nil, "missing" end
	Aura.stats.calls = Aura.stats.calls + 1
	local ok, word, why = pcall(scanHelpful, slots, unit, name, kinds, getData,
		Resolve("C_Secrets.ShouldUnitAuraSlotBeSecret"))
	if not ok then return nil, "error" end
	return word, why
end

-- Whether one of the spells `ids` is on the unit as an aura (GetUnitAuraBySpellID): true at the first readable aura,
-- false when every answer was a readable nil, nil and why otherwise.
function Aura.Has(unit, ids)
	if not unitArg(unit) then return nil, "no-unit" end
	if type(ids) ~= "table" then return nil, "nil" end
	if Aura.Secret() == true then return nil, "secret" end
	local unreadable = nil
	for i = 1, #ids do
		local aura, reason = auraCall("C_UnitAuras.GetUnitAuraBySpellID", unit, ids[i])
		if reason then
			unreadable = unreadable or reason
		elseif type(aura) == "table" then
			return true, nil
		end
	end
	if unreadable then return nil, unreadable end
	return false, nil
end

---------------------------------------------------------------------------------------------------------------------
-- An event of one unit, the player's loss of control and the chat (M24.3, SPEC-12 §1.7; ADR 0033)
---------------------------------------------------------------------------------------------------------------------
-- AceEvent delivers an event for every unit; these are wanted for one (the player in a raid of 40). One frame of Compat's
-- own, made at the first use, never shown; one listener per event.
local unitEvents = {}      -- event -> fn
local unitFrame = nil

local function onUnitEvent(_, event, ...)
	local fn = unitEvents[event]
	if fn then fn(...) end
end

local function registerUnitEvent(event, unit)
	if not unitFrame then
		local frame = Resolve("CreateFrame")("Frame")
		frame:SetScript("OnEvent", onUnitEvent)
		unitFrame = frame
	end
	return unitFrame:RegisterUnitEvent(event, unit)
end

-- fn(...) with the arguments of `event` as the game gives them, for `unit` alone: whoever listens checks each of them
-- (ARC-11). A second fn replaces the first; nil removes it and the event. True, or nil and why: "nil" (no event name),
-- "no-unit", "missing" (no frames), "error" (the client does not know the event), "refused" (it answers that it did not
-- register it) [to be tried in game].
function Compat.UnitEvent(event, unit, fn)
	if IsSecret(event) or plainString(event) == nil then return nil, "nil" end
	if fn == nil then
		if unitEvents[event] then
			unitEvents[event] = nil
			pcall(unitFrame.UnregisterEvent, unitFrame, event)
		end
		return true, nil
	end
	if type(fn) ~= "function" then return nil, "nil" end
	if not unitArg(unit) then return nil, "no-unit" end
	if type(Resolve("CreateFrame")) ~= "function" then return nil, "missing" end
	local ok, registered = pcall(registerUnitEvent, event, unit)
	if not ok or (not IsSecret(registered) and registered == false) then
		unitEvents[event] = nil
		if unitFrame then pcall(unitFrame.UnregisterEvent, unitFrame, event) end
		return nil, ok and "refused" or "error"
	end
	unitEvents[event] = fn
	return true, nil
end

-- A loss of control of the player. Used by Data/ControlNotice.lua only.
local Control = {}
Compat.Control = Control

local function controlFields(data) return data.displayType, data.priority, data.locType, data.timeRemaining end

-- `value` into record[key], or nil there and why into record[whyKey]: `why` when the whole record is missing, else "secret"
-- or "nil" (`check` says that it makes no sense).
local function controlField(record, key, whyKey, value, check, why)
	if why == nil then
		if IsSecret(value) then why = "secret" elseif not check(value) then why = "nil" end
	end
	if why ~= nil then value = nil end
	record[key], record[whyKey] = value, why
end

local function isWhole(v) return plainNumber(v) ~= nil and v >= 0 and v < 1e6 and v % 1 == 0 end
local function isTime(v) return plainNumber(v) ~= nil and v >= 0 and v < math.huge end
-- locType is a fixed word of the game in capitals ("STUN"); anything else is no word of it.
local function isWord(v) return type(v) == "string" and #v <= 40 and v:find("^%u[%u%d_]*$") ~= nil end

-- Fills `record` from the loss of control `index` of the player (C_LossOfControl.GetActiveLossOfControlData, nilable):
--   display   how the game shows it: 0 not, 1 a short alert, 2 for the whole time (`displayType`)
--   priority  the game's own order, whose meaning is not documented: only counted
--   kind      the word of the game for its type (`locType`)
--   left      the seconds left (`timeRemaining`, nilable: no duration)
-- Each is nil when it cannot be read, with the reason in displayWhy, priorityWhy, kindWhy, leftWhy: "missing", "error",
-- "secret", "nil" (none, or a value that makes no sense). The other fields (the text shown, the spell, the school) are
-- never looked at. Returns the record. In the client's documentation only display and priority are ever readable
-- [to be tried in game].
function Control.Read(index, record)
	local data, why, ok = nil, nil, nil
	local display, priority, kind, left = nil, nil, nil, nil
	if IsSecret(index) then
		why = "secret"
	elseif not isWhole(index) or index < 1 then
		why = "nil"
	else
		data, why = one("C_LossOfControl.GetActiveLossOfControlData", index)
		if why == nil then
			if type(data) ~= "table" then
				why = "nil"
			else
				ok, display, priority, kind, left = pcall(controlFields, data)
				if not ok then why = "error" end
			end
		end
	end
	controlField(record, "display", "displayWhy", display, isWhole, why)
	controlField(record, "priority", "priorityWhy", priority, isWhole, why)
	controlField(record, "kind", "kindWhy", kind, isWord, why)
	controlField(record, "left", "leftWhy", left, isTime, why)
	return record
end

-- The chat others can read (ADR 0033). SendChatMessage is called here and nowhere else in the addon, and Chat.Send is
-- asked by Data/ControlNotice.lua alone (Tests/test_api_boundary.lua checks both).
local Chat = {}
Compat.Chat = Chat
Chat.CHANNELS = { PARTY = true, RAID = true, SAY = true }   -- every other channel is refused
Chat.MAX_BYTES = 160   -- the game cuts a message at 255: a cut text must never go out

-- Whether the chat is closed to addons now (C_ChatInfo.InChatMessagingLockdown): true, false, or nil and why. Only a
-- readable false lets a message go out (CN-05).
function Chat.Locked() return yesNo("C_ChatInfo.InChatMessagingLockdown") end

-- The client's other answer (AreOutgoingAddonChatMessagesRestricted): only for /atw debug, it decides nothing. On Forever
-- it says true also where the messages go through (SPEC-12 §1.1, row 11).
function Chat.Restricted() return yesNo("C_ChatInfo.AreOutgoingAddonChatMessagesRestricted") end

-- Whether `name`, the function of an ADDON_ACTION_BLOCKED as the game wrote it ("SendChatMessage()"), is the chat's.
function Chat.IsSend(name)
	return not IsSecret(name) and type(name) == "string" and name:find("SendChatMessage", 1, true) ~= nil
end

-- Writes `text` in `channel` for the others to read: true when the client took the call, or nil and why: "channel" (not
-- PARTY, RAID or SAY), "secret", "nil" (no text), "long", "unsafe" (a control character or the `|` of the game's links,
-- colours and textures), "missing", "error". A refused text never reaches the client. That the group reads it is
-- [to be tried in game]; a call the game blocks may raise nothing and fire ADDON_ACTION_BLOCKED instead.
function Chat.Send(text, channel)
	if IsSecret(channel) or type(channel) ~= "string" or not Chat.CHANNELS[channel] then return nil, "channel" end
	if IsSecret(text) then return nil, "secret" end
	if plainString(text) == nil then return nil, "nil" end
	if #text > Chat.MAX_BYTES then return nil, "long" end
	if text:find("[%z\1-\31\127|]") then return nil, "unsafe" end
	local fn = Resolve("C_ChatInfo.SendChatMessage")
	if type(fn) ~= "function" then return nil, "missing" end
	if not pcall(fn, text, channel) then return nil, "error" end
	return true, nil
end

---------------------------------------------------------------------------------------------------------------------
-- The range questions (M21.3, SPEC-11 §2.1, §2.6; RB-01, RB-04, RB-05, RB-10, RB-11; ADR 0031). Used by
-- Data/RangeBands.lua only, and only while the `rangebands` switch is on (RB-09).
---------------------------------------------------------------------------------------------------------------------
-- Each question answers true (in range), false (out of range), or nil and why: only a readable boolean is an answer
-- (RB-11). nil is "no answer", never "out of range": a made-up *out of range* would show a mob farther than known.
-- Nothing here answers a distance or a position (RB-02). Allocation-free, except Range.Spells (cold).
local Range = {}
Compat.Range = Range

-- The interaction distances asked (3 the duel, 4 the follow): the others have no known distance (SPEC-11 §2.3).
Range.INTERACT_INDEX = { [3] = true, [4] = true }

local itemCached = {}      -- item id -> true once the client said it has the item's data (kept for the session)
local itemRequested = {}   -- item id -> true once its data were asked for (RB-10: once)

-- A whole positive number that is not secret, as spell and item identifiers are.
local idArg = spellArg

-- Whether item and interaction questions are refused now: true unless the client says, readably, that there is neither
-- a combat lockdown nor a player in combat (RB-05; in doubt they are refused).
function Range.InCombat()
	if lockdown() ~= false then return true end
	local fighting, reason = one("UnitAffectingCombat", "player")
	return reason ~= nil or fighting ~= false
end

-- The positions of group members (M22.4, SPEC-11 §12.3, GD-01; owner's decision of 2026-12-13, SPEC-09 Q134): the only
-- function of the addon that names UnitPosition. It chooses a band, and nothing of a position leaves it: no coordinate
-- and no distance is returned, kept, put on the Bus or written in /atw debug.

-- Only a plain token of a group member: party1-4 or raid1-40. Never an enemy, a target, a nameplate or "player" (the
-- player's own position is read for the comparison only).
local function isMember(unit)
	if IsSecret(unit) or type(unit) ~= "string" then return false end
	return unit:find("^party[1-4]$") ~= nil or unit:find("^raid[1-3]?%d$") ~= nil or unit == "raid40"
end

-- path(unit) -> x, y, mapID, or nil, nil, nil and why; every value is checked for secrecy before anything else (ARC-11).
local function position(path, unit)
	local fn = Resolve(path)
	if type(fn) ~= "function" then return nil, nil, nil, "missing" end
	local ok, x, y, z, map = pcall(fn, unit)
	if not ok then return nil, nil, nil, "error" end
	if IsSecret(x) or IsSecret(y) or IsSecret(z) or IsSecret(map) then return nil, nil, nil, "secret" end
	x, y, map = plainNumber(x), plainNumber(y), plainNumber(map)
	if not (x and y and map) then return nil, nil, nil, "nil" end
	return x, y, map, nil
end

-- The two steps (in yards, ascending) around the squared distance d2: lo the last step under it (0: none), hi the first
-- one at or beyond it (math.huge: none). The distance itself is never returned.
local function between(steps, d2)
	local lo = 0
	for i = 1, #steps do
		local step = steps[i]
		if d2 <= step * step then return lo, step end
		lo = step
	end
	return lo, math.huge
end

-- Range.Member(unit, steps) -> lo, hi, or nil, nil and why: "no-member" (not a group member: nothing is asked),
-- "instance" (in an instance, or the client cannot say: nothing is asked), "missing", "error", "secret", "nil" (no
-- readable position), "elsewhere" (another map than the player's). The flat distance (positionX and positionY, not the
-- height) between the two positions is compared with `steps` and dies here: only the two steps around it come out.
-- Allocation-free.
function Range.Member(unit, steps)
	if not isMember(unit) then return nil, nil, "no-member" end
	local inside = one("IsInInstance")
	if inside ~= false then return nil, nil, "instance" end
	local x, y, map, why = position("UnitPosition", unit)
	if why then return nil, nil, why end
	local px, py, pmap, pwhy = position("UnitPosition", "player")
	if pwhy then return nil, nil, pwhy end
	if map ~= pmap then return nil, nil, "elsewhere" end
	local dx, dy = x - px, y - py
	local d2 = dx * dx + dy * dy
	if d2 ~= d2 then return nil, nil, "nil" end
	return between(steps, d2)
end

-- A range answer of path(a, b): true, false, or nil and why.
local function rangeFlag(path, a, b)
	local value, reason = one(path, a, b)
	if reason then return nil, reason end
	if type(value) ~= "boolean" then return nil, "nil" end
	return value, nil
end

-- Range.Spell(id, unit): whether `unit` is in range of the spell, in combat too ("no-spell", "no-unit", "missing",
-- "error", "secret", "nil"). The same question as the Out of range of M16 (F8).
Range.Spell = Spell.InRange

-- Range.Item(id, unit): whether `unit` is in range of the item, which the character need not have. Besides the reasons
-- above ("no-item" for a bad identifier): "combat" (refused for EVERY unit, group members too, SPEC-09 Q148) and
-- "no-data" (the client does not say it has the item's data: its answer would mean nothing, RB-10).
-- `checked` (here and in Interact) is true only from RangeBands.Band, which in the same call, before its questions, asked
-- Range.InCombat() (false: nothing can change it before the call ends) and found a plain token: a band asks up to eleven
-- of these, and one check for all costs half (M21.4, SPEC-11 §13.3). Anything else, and the check is made here.
function Range.Item(id, unit, checked)
	if not idArg(id) then return nil, "no-item" end
	if checked ~= true and not unitArg(unit) then return nil, "no-unit" end
	if type(Resolve("C_Item.IsItemInRange")) ~= "function" then return nil, "missing" end
	if checked ~= true and Range.InCombat() then return nil, "combat" end
	if not itemCached[id] then
		if one("C_Item.IsItemDataCachedByID", id) ~= true then return nil, "no-data" end
		itemCached[id] = true
	end
	return rangeFlag("C_Item.IsItemInRange", id, unit)
end

-- Range.Interact(unit, index): whether `unit` is within the interaction distance 3 or 4. "combat" as above (the game
-- may answer an addon with its blocked action popup, RB-05), "no-index" for any other distance.
function Range.Interact(unit, index, checked)
	if IsSecret(index) or not Range.INTERACT_INDEX[index] then return nil, "no-index" end
	if checked ~= true and not unitArg(unit) then return nil, "no-unit" end
	if type(Resolve("CheckInteractDistance")) ~= "function" then return nil, "missing" end
	if checked ~= true and Range.InCombat() then return nil, "combat" end
	return rangeFlag("CheckInteractDistance", unit, index)
end

-- Range.UseItem(id): true when the item exists on this client (its data are asked for, once, when the client does not
-- have them yet), false when it does not, nil and why when the client cannot say.
function Range.UseItem(id)
	if not idArg(id) then return nil, "no-item" end
	local exists, reason = rangeFlag("C_Item.DoesItemExistByID", id)
	if exists ~= true then return exists, reason end
	if not itemCached[id] and not itemRequested[id] then
		if one("C_Item.IsItemDataCachedByID", id) == true then
			itemCached[id] = true
		else
			itemRequested[id] = true
			one("C_Item.RequestLoadItemDataByID", id)
		end
	end
	return true, nil
end

-- The player's own spell bank: Enum.SpellBookSpellBank.Player is interface code the dump does not list [probe P19].
local PLAYER_BANK = 0
local MAX_LINES, MAX_SLOTS = 50, 1000   -- no real book is longer: a wrong number never makes a long loop

-- The third answer of C_SpellBook.GetSpellBookItemType (the spell's identifier), nil for a slot that is no spell of the
-- character: the book also lists spells not learned yet and other things. `wanted`: the client's word for a learned
-- spell, where it names one; then only a slot that readably is one counts (SPEC-11 §2.2, M21.2).
local function slotSpell(slotType, slot, wanted)
	local ok, kind, _, id = pcall(slotType, slot, PLAYER_BANK)
	if not ok or not idArg(id) then return nil end
	if wanted ~= nil and (IsSecret(kind) or kind ~= wanted) then return nil end
	return id
end

-- fn(id) under pcall when it answers a readable value, else nil: the functions of a long loop are looked up once.
local function readableOf(fn, id)
	if type(fn) ~= "function" then return nil end
	local ok, value = pcall(fn, id)
	if ok and not IsSecret(value) then return value end
	return nil
end

-- true, false, or nil for an answer that is not a readable boolean.
local function booleanOf(fn, id)
	local value = readableOf(fn, id)
	if type(value) == "boolean" then return value end
	return nil
end

-- Range.Spells(fn): fn(id, harmful, helpful, min, max, known) for every spell of the character's book with a readable
-- range (harmful, helpful: true, false or nil; min, max in yards, max over 0; known: true when the character has
-- learned it, false when the client does not say so). Returns how many, or nil and why.
function Range.Spells(fn)
	local lineInfo, slotType = Resolve("C_SpellBook.GetSpellBookSkillLineInfo"), Resolve("C_SpellBook.GetSpellBookItemType")
	local spellInfo = Resolve("C_Spell.GetSpellInfo")
	local harmful, helpful = Resolve("C_Spell.IsSpellHarmful"), Resolve("C_Spell.IsSpellHelpful")
	if type(lineInfo) ~= "function" or type(slotType) ~= "function" or type(spellInfo) ~= "function" then
		return nil, "missing"
	end
	local lines, reason = whole("C_SpellBook.GetNumSpellBookSkillLines", nil, nil, 0, MAX_LINES, true)
	if reason then return nil, reason end
	-- interface code the dump does not list [probe P19]: without it the game is asked about each spell
	local wanted = Compat.Readable(Resolve("Enum.SpellBookItemType.Spell"))
	local isKnown = Resolve("C_SpellBook.IsSpellKnown")
	local count = 0
	for line = 1, lines do
		local info = readableOf(lineInfo, line)
		local isTable = type(info) == "table"
		local offset = isTable and plainNumber((field(info, "itemIndexOffset")))
		local slots = isTable and plainNumber((field(info, "numSpellBookItems")))
		if offset and slots and slots <= MAX_SLOTS then
			for slot = offset + 1, offset + slots do
				local id = slotSpell(slotType, slot, wanted)
				local spell = id and readableOf(spellInfo, id)
				local max = type(spell) == "table" and plainNumber((field(spell, "maxRange")))
				if max and max > 0 then
					local min = plainNumber((field(spell, "minRange")))
					if min then
						count = count + 1
						fn(id, booleanOf(harmful, id), booleanOf(helpful, id), min, max,
							wanted ~= nil or booleanOf(isKnown, id) == true)
					end
				end
			end
		end
	end
	return count, nil
end

---------------------------------------------------------------------------------------------------------------------
-- The normalized threat read (SPEC-01 §8.3), used from M2. Allocation-free: it fills the caller's record.
---------------------------------------------------------------------------------------------------------------------
local Threat = {}
Compat.Threat = Threat
Threat.MODES = { values = true, state = true, none = true }
-- How many reads ended in each mode and why the values were missing, for /atw debug (numbers only).
Threat.stats = { values = 0, state = 0, none = 0, secret = 0, ["nil"] = 0, error = 0, missing = 0, ["no-unit"] = 0 }

-- Asks a C_Secrets prediction; true only for a readable true. A missing, failing or secret answer is no prediction.
local function predicts(path, unit, mob)
	local fn = Resolve(path)
	if type(fn) ~= "function" then return false end
	local ok, answer = pcall(fn, unit, mob)
	if not ok or IsSecret(answer) then return false end
	return answer == true
end

local function clear(record)
	record.isTanking, record.situation, record.scaledPercent, record.rawPercent, record.rawThreat =
		nil, nil, nil, nil, nil
	record.leadPercent, record.leadSituation, record.leadReason = nil, nil, nil
end

local function finish(record, mode, reason)
	record.reason = reason
	record.source = mode == "none" and "unknown" or "detected"
	local stats = Threat.stats
	stats[mode] = stats[mode] + 1
	if reason then stats[reason] = (stats[reason] or 0) + 1 end
	return mode, record
end

-- The state only (UnitThreatSituation). `reason` says why the values are missing.
local function readState(unit, mob, record, reason)
	local fn = Resolve("UnitThreatSituation")
	if type(fn) ~= "function" then return finish(record, "none", reason or "missing") end
	local ok, status = pcall(fn, unit, mob)
	if not ok then return finish(record, "none", "error") end
	if IsSecret(status) then return finish(record, "none", "secret") end
	if plainNumber(status) == nil then return finish(record, "none", reason or "nil") end
	record.situation = status
	return finish(record, "state", reason)
end

-- Compat.Threat.Read(unit, mob, record) -> mode ("values", "state" or "none"), record. The record (SPEC-02 §1) gets
-- isTanking, situation, scaledPercent, rawPercent, rawThreat (nil when not known), observedAt, source ("detected", or
-- "unknown" with mode none) and reason (nil, "secret", "nil", "error", "missing", "no-unit"):
--   1. ShouldUnitThreatStateBeSecret(unit, mob) true  -> no call, mode none, reason secret;
--   2. ShouldUnitThreatValuesBeSecret(unit, mob) true -> UnitThreatSituation only, mode state, reason secret;
--   3. else UnitDetailedThreatSituation -> mode values; a value that is secret anyway clears the values and the read
--      goes down to the state (reason secret); a missing or failing function too (reason missing or error).
-- The shape of the arguments (token of the mob, as the dump says) and which prediction can be trusted are
-- [probe P2, P3]: they change here only. Without C_Secrets only the checks of the values remain (ARC-11).
function Threat.Read(unit, mob, record)
	clear(record)
	record.observedAt = Compat.Now()
	if IsSecret(unit) or IsSecret(mob) or type(unit) ~= "string" or type(mob) ~= "string" then
		return finish(record, "none", "no-unit")
	end
	if predicts("C_Secrets.ShouldUnitThreatStateBeSecret", unit, mob) then
		return finish(record, "none", "secret")
	end
	if predicts("C_Secrets.ShouldUnitThreatValuesBeSecret", unit, mob) then
		return readState(unit, mob, record, "secret")
	end
	local fn = Resolve("UnitDetailedThreatSituation")
	if type(fn) ~= "function" then return readState(unit, mob, record, "missing") end
	local ok, tanking, status, scaled, raw, threat = pcall(fn, unit, mob)
	if not ok then return readState(unit, mob, record, "error") end
	if IsSecret(tanking) or IsSecret(status) or IsSecret(scaled) or IsSecret(raw) or IsSecret(threat) then
		if not IsSecret(status) and plainNumber(status) then
			record.situation = status
			return finish(record, "state", "secret")
		end
		return readState(unit, mob, record, "secret")
	end
	status = plainNumber(status)
	if status == nil then return finish(record, "none", "nil") end   -- the unit is not on the mob's threat list
	record.situation = status
	if type(tanking) == "boolean" then record.isTanking = tanking end
	record.scaledPercent, record.rawPercent, record.rawThreat = plainNumber(scaled), plainNumber(raw), plainNumber(threat)
	return finish(record, "values", nil)
end

-- One number of a lead function (UnitThreatPercentageOfLead, UnitThreatLeadSituation): the value or nil, and the
-- reason it is missing ("missing", "error", "secret", "nil").
local function leadValue(path, holder, mob)
	local fn = Resolve(path)
	if type(fn) ~= "function" then return nil, "missing" end
	local ok, value = pcall(fn, holder, mob)
	if not ok then return nil, "error" end
	if IsSecret(value) then return nil, "secret" end
	value = plainNumber(value)
	if value == nil then return nil, "nil" end
	return value, nil
end

-- Compat.Threat.ReadLead(holder, mob, record) -> the record, with leadPercent (UnitThreatPercentageOfLead) and
-- leadSituation (UnitThreatLeadSituation) of the unit that holds the mob, nil when unknown, and leadReason (why the
-- percentage, or failing that the situation, is missing). Called once per scan for the holder only (SPEC-03 §1.6,
-- §2.2); the meaning of the percentage is [probe P2]. Allocation-free; a Read of the same record clears these fields.
-- With the values predicted secret the percentage is not asked; with the state predicted secret neither is.
function Threat.ReadLead(holder, mob, record)
	record.leadPercent, record.leadSituation, record.leadReason = nil, nil, nil
	if IsSecret(holder) or IsSecret(mob) or type(holder) ~= "string" or type(mob) ~= "string" then
		record.leadReason = "no-unit"
		return record
	end
	if predicts("C_Secrets.ShouldUnitThreatStateBeSecret", holder, mob) then
		record.leadReason = "secret"
		return record
	end
	local percentReason
	if predicts("C_Secrets.ShouldUnitThreatValuesBeSecret", holder, mob) then
		percentReason = "secret"
	else
		record.leadPercent, percentReason = leadValue("UnitThreatPercentageOfLead", holder, mob)
	end
	local situationReason
	record.leadSituation, situationReason = leadValue("UnitThreatLeadSituation", holder, mob)
	record.leadReason = percentReason or situationReason
	return record
end

-- A record with every field of SPEC-02 §1 (the pool of M2 makes them; tests and the report use this one).
function Threat.NewRecord()
	return { observedAt = 0, source = "unknown", confidence = "unknown" }
end

---------------------------------------------------------------------------------------------------------------------
-- The buttons that target a mob (M21.8, SPEC-11 §10, CK-01 to CK-08): the addon's only protected frames, used by the
-- module's UI/VigilTarget.lua only
---------------------------------------------------------------------------------------------------------------------
-- A click of the player on such a button runs the game's own macro "/targetexact <name>"; the addon targets nobody by
-- itself. By name and not by nameplate token, because the authors of another addon (Reach, MIT, read on 2026-12-13, no code
-- copied) found that Forever ignores a nameplate targeted from an addon [to be tried in game]. With several mobs of one
-- name the game chooses.
--
-- A protected frame may not change in combat, and it makes protected what it is a child of or anchored to: the buttons are
-- children of UIParent and anchored to it alone, never to a frame of the addon (CK-03). In combat the game hides them
-- (VISIBILITY); the addon does nothing: every function below that writes asks for the lockdown first, and under it, or when
-- the client cannot say, answers false, "combat".
local Secure = {}
Compat.Secure = Secure

Secure.TEMPLATE = "SecureActionButtonTemplate"
Secure.VISIBILITY = "[combat] hide; show"
Secure.COMMAND = "/targetexact "
Secure.NAME_BYTES = 200     -- a macro text has a limit of its own, 255 characters: a longer name is refused, never cut

-- What the target command reads as a unit and not as a name, digits and dashes left out ("party1", "boss2", "raid3-target").
local UNIT_WORDS = {}
for word in ("player pet vehicle target focus mouseover cursor none npc questnpc softenemy softfriend softinteract "
	.. "anyenemy anyfriend anyinteract party partypet raid raidpet boss arena arenapet nameplate"):gmatch("%a+") do
	UNIT_WORDS[word] = true
end

local function isUnitWord(name)
	local word = name:lower():gsub("[%d%-]", "")
	while not UNIT_WORDS[word] do
		local shorter = word:match("^(%a+)target$")
		if not shorter then return false end
		word = shorter
	end
	return true
end

-- The macro that targets the mob called `name`, or nil and why: "secret", "nil" (no text), "unsafe" (a name that could end
-- the line, add an option or a condition, or be read as a unit: CK-06). One line, one command, always.
function Secure.TargetMacro(name)
	if IsSecret(name) then return nil, "secret" end
	if plainString(name) == nil then return nil, "nil" end
	if #name > Secure.NAME_BYTES or name:find("[%z\1-\31\127;%[%]|]") or name:find("^%s") or name:find("%s$")
		or isUnitWord(name) then
		return nil, "unsafe"
	end
	return Secure.COMMAND .. name, nil
end

local function secureChange(change, ...)
	if lockdown() ~= false then return false, "combat" end
	if not pcall(change, ...) then return false, "error" end
	return true, nil
end

local function newButton()
	local button = Resolve("CreateFrame")("Button", nil, Compat.UIParent(), Secure.TEMPLATE)
	button:Hide()
	button:RegisterForClicks("LeftButtonUp")
	button:SetAttribute("useOnKeyDown", false)    -- the click does not wait for the player's key setting
	button:SetAttribute("type", "macro")
	button:SetAttribute("macrotext", "")
	return button
end

-- A hidden button with no target, or nil and why: "combat", "missing" (no template, no drivers).
function Secure.TargetButton()
	if lockdown() ~= false then return nil, "combat" end
	if type(Resolve("RegisterStateDriver")) ~= "function" or type(Resolve("UnregisterStateDriver")) ~= "function"
		or type(Resolve("CreateFrame")) ~= "function" then
		return nil, "missing"
	end
	local ok, button = pcall(newButton)
	if not ok or type(button) ~= "table" then return nil, "missing" end
	return button, nil
end

local function writeMacro(button, macro) button:SetAttribute("macrotext", macro) end

-- The mob the button targets, by name; nil for nobody (an empty macro does nothing). A name that is refused (TargetMacro)
-- empties it too and answers false and why.
function Secure.SetTarget(button, name)
	local macro, reason = nil, nil
	if name ~= nil then macro, reason = Secure.TargetMacro(name) end
	local done, why = secureChange(writeMacro, button, macro or "")
	if not done then return false, why end
	return reason == nil, reason
end

local function place(button, left, top, width, height, scale, level)
	button:SetFrameStrata("MEDIUM")
	button:SetFrameLevel(level)
	button:SetScale(scale)
	button:SetSize(width, height)
	button:SetPoint("TOPLEFT", Compat.UIParent(), "BOTTOMLEFT", left, top)    -- replaces the one before it
end

-- Its place: the top left corner from the bottom left one of UIParent, in the units of `scale` (CK-03).
function Secure.Place(button, left, top, width, height, scale, level)
	return secureChange(place, button, left, top, width, height, scale, level)
end

-- A shown button is driven by the game, which hides it in combat and shows it after; one that is not wanted loses the
-- driver first, or the game would show it again (CK-04).
local function setShown(button, shown)
	if shown then
		Resolve("RegisterStateDriver")(button, "visibility", Secure.VISIBILITY)
	else
		Resolve("UnregisterStateDriver")(button, "visibility")
		button:Hide()
	end
end
function Secure.Show(button, shown) return secureChange(setShown, button, shown == true) end

---------------------------------------------------------------------------------------------------------------------
-- /atw debug lines
---------------------------------------------------------------------------------------------------------------------
local function withDetail(state, detail)
	if detail then return state .. " (" .. detail .. ")" end
	return state
end

function Compat.ApiLines()
	if not Compat.probed then return { "not probed yet" } end
	local lines, counts = {}, { available = 0, missing = 0, restricted = 0, error = 0 }
	for _, entry in ipairs(Compat.APIS) do
		local r = Compat.api[entry.id] or { state = UNKNOWN }
		counts[r.state] = (counts[r.state] or 0) + 1
		local line = entry.id .. ": " .. withDetail(r.state, r.detail)
		if r.value then line = line .. " = " .. r.value end
		if r.path then line = line .. " [" .. r.path .. "]" end
		lines[#lines + 1] = line
	end
	table.insert(lines, 1, ("%d available, %d missing, %d restricted, %d error"):format(counts.available,
		counts.missing, counts.restricted, counts.error))
	return lines
end

function Compat.CapabilityLines()
	local lines = {}
	for _, id in ipairs(Compat.CAPABILITIES) do
		lines[#lines + 1] = id .. ": " .. withDetail(Compat.Capability(id))
	end
	local extra = {}
	for id in pairs(Compat.capabilities) do
		if not id:find("^restricted%.") then
			local known = false
			for _, k in ipairs(Compat.CAPABILITIES) do if k == id then known = true break end end
			if not known then extra[#extra + 1] = id end
		end
	end
	table.sort(extra)
	for _, id in ipairs(extra) do lines[#lines + 1] = id .. ": " .. withDetail(Compat.Capability(id)) end
	local s = Threat.stats
	lines[#lines + 1] = ("threat reads: %d values, %d state, %d none (secret %d, nil %d, error %d, missing %d)"):format(
		s.values, s.state, s.none, s.secret, s["nil"], s.error, s.missing)
	return lines
end

function Compat.RestrictionLines()
	local lines = { "combat lockdown: " .. (Compat.InCombatLockdown() and "yes" or "no") }
	if #Compat.restrictionTypes == 0 then
		lines[#lines + 1] = "restriction types: unknown (Enum.AddOnRestrictionType missing)"
		return lines
	end
	local active = Compat.ActiveRestrictions()
	lines[#lines + 1] = "active: " .. (#active > 0 and table.concat(active, ", ") or "none")
	for _, t in ipairs(Compat.restrictionTypes) do
		lines[#lines + 1] = ("%s (%d): %s"):format(t.name, t.value, withDetail(Compat.Capability("restricted." .. t.name)))
	end
	return lines
end
