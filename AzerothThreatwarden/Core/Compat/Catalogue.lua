-- Compat, the catalogue: the game APIs the addon may name, the probe that looks for each, the capabilities and their
-- lines in /atw debug (SPEC-01 §8.2, §8.4). A part of Core/Compat.lua (ADR 0045).
local ADDON_NAME, ns = ...
local Compat, P = ns.Compat, ns.CompatParts

local _G, type, pcall, pairs, ipairs, tostring = _G, type, pcall, pairs, ipairs, tostring
local AVAILABLE, MISSING, RESTRICTED, ERROR, UNKNOWN, Resolve, IsSecret, cleanText, run, Call, first,
	plainString, plainNumber =
	P.AVAILABLE, P.MISSING, P.RESTRICTED, P.ERROR, P.UNKNOWN, P.Resolve, P.IsSecret, P.cleanText, P.run, P.Call,
	P.first, P.plainString, P.plainNumber

---------------------------------------------------------------------------------------------------------------------
-- The API table (SPEC-01 §8.2)
---------------------------------------------------------------------------------------------------------------------
-- Each entry is { id, paths, ... }: by position, not by name, which weighs less for 130 of them (M18.16).
-- 1 the id, 2 the paths (one string, or a table of alternatives: the first that exists, or every one with all = true), how Probe checks it ("call": called
-- once with `args`, cheap and without side effects; "read": a constant or table of the interface code; not written: only
-- looked up (M25.3, memory)), show = the first value goes into the report (booleans, numbers and fixed client words only),
-- Each entry ends with a comment `-- since <milestone that uses it>, probe <checks of the M0 probe that decide its
-- behaviour>`: comments, not table fields, so they take no memory (M25.2); Tests/test_compat.lua reads them from the file.
Compat.APIS = {
	{ "client.GetBuildInfo", "GetBuildInfo", check = "call" }, -- since M1, probe P1
	{ "client.GetLocale", "GetLocale", check = "call", show = true }, -- since M1, probe P1
	{ "client.ProjectID", { "WOW_PROJECT_ID", "WOW_PROJECT_CAMELOT" }, all = true, check = "read" }, -- since M1, probe P1
	{ "client.RealmName", "GetRealmName" }, -- since M1, probe -
	{ "client.NormalizedRealmName", "GetNormalizedRealmName" }, -- since M18, probe P9
	{ "secret.issecretvalue", "issecretvalue" }, -- since M1, probe P3
	{ "secret.issecrettable", "issecrettable" }, -- since M1, probe P3
	{ "secret.canaccessvalue", "canaccessvalue" }, -- since M1, probe P3
	{ "secret.HasSecretRestrictions", "C_Secrets.HasSecretRestrictions", check = "call", show = true }, -- since M1, probe P1, P3
	{ "secret.ThreatValues", "C_Secrets.ShouldUnitThreatValuesBeSecret" }, -- since M1, probe P3
	{ "secret.ThreatState", "C_Secrets.ShouldUnitThreatStateBeSecret" }, -- since M1, probe P3
	{ "secret.Identity", "C_Secrets.ShouldUnitIdentityBeSecret" }, -- since M2, probe P9
	{ "secret.Comparison", "C_Secrets.ShouldUnitComparisonBeSecret" }, -- since M2, probe P9
	{ "secret.CanCompare", "C_Secrets.CanCompareUnitTokens" }, -- since M7, probe P5, P9
	{ "threat.Detailed", "UnitDetailedThreatSituation" }, -- since M1, probe P2-P5
	{ "threat.Situation", "UnitThreatSituation" }, -- since M1, probe P2, P3
	{ "threat.PercentageOfLead", "UnitThreatPercentageOfLead" }, -- since M1, probe P2
	{ "threat.LeadSituation", "UnitThreatLeadSituation" }, -- since M1, probe P2
	{ "threat.StatusColor", "GetThreatStatusColor" }, -- since M1, probe P2
	{ "threat.WarningEnabled", "IsThreatWarningEnabled", check = "call", show = true }, -- since M1, probe -
	{ "unit.Exists", "UnitExists" }, -- since M2, probe P2
	{ "unit.GUID", "UnitGUID", check = "call", args = { "player" } }, -- since M2, probe P9
	{ "unit.TokenFromGUID", "UnitTokenFromGUID" }, -- since M7, probe P5, P9
	{ "unit.Name", "UnitName" }, -- since M2, probe P9
	{ "unit.NameUnmodified", "UnitNameUnmodified" }, -- since M18, probe P9
	{ "unit.FullName", "UnitFullName" }, -- since M18, probe P9
	{ "name.LinkForm", "C_NameUtil.ReplaceSurnameSeparatorWithLinkSeparator" }, -- since M18, probe P9
	{ "unit.Class", "UnitClass" }, -- since M2, probe -
	{ "unit.Classification", "UnitClassification" }, -- since M2, probe P5
	{ "unit.CanAttack", "UnitCanAttack" }, -- since M2, probe P2
	{ "unit.IsDead", "UnitIsDead" }, -- since M2, probe P7
	{ "unit.IsUnit", "UnitIsUnit" }, -- since M2, probe P9
	{ "unit.AffectingCombat", "UnitAffectingCombat", check = "call", args = { "player" }, show = true }, -- since M1, probe P7
	{ "unit.Role", "UnitGroupRolesAssigned" }, -- since M2, probe P9
	{ "group.InGroup", "IsInGroup", check = "call", show = true }, -- since M2, probe P5
	{ "group.InRaid", "IsInRaid", check = "call", show = true }, -- since M2, probe P5
	{ "group.Size", "GetNumGroupMembers", check = "call", show = true }, -- since M2, probe P5
	{ "group.RaidIndex", "UnitInRaid" }, -- since M2, probe P5
	{ "instance.InInstance", "IsInInstance", check = "call", show = true }, -- since M1, probe P3
	{ "instance.Info", "GetInstanceInfo" }, -- since M4, probe P3
	{ "zone.RealZoneText", "GetRealZoneText" }, -- since M4, probe -
	{ "restriction.InCombatLockdown", { "C_RestrictedActions.InCombatLockdown", "InCombatLockdown" },
		check = "call", show = true }, -- since M1, probe P11
	{ "restriction.IsActive", "C_RestrictedActions.IsAddOnRestrictionActive" }, -- since M1, probe P11
	{ "restriction.Types", "Enum.AddOnRestrictionType", check = "read" }, -- since M1, probe P11
	{ "combatlog.Restricted", "C_CombatLog.IsCombatLogRestricted", check = "call", show = true }, -- since M1, probe P7
	{ "damagemeter.Available", "C_DamageMeter.IsDamageMeterAvailable", check = "call", show = true }, -- since M4, probe P8
	{ "time.GetTime", "GetTime", check = "call" }, -- since M1, probe -
	{ "time.ServerTime", "GetServerTime", check = "call" }, -- since M1, probe P12
	{ "time.Date", "date" }, -- since M4, probe -
	{ "time.After", "C_Timer.After" }, -- since M1, probe P11
	{ "time.NewTicker", "C_Timer.NewTicker" }, -- since M1, probe P11
	{ "time.NewTimer", "C_Timer.NewTimer" }, -- since M1, probe P11
	{ "time.ProfileStop", "debugprofilestop" }, -- since M1, probe P10
	{ "addon.Metadata", "C_AddOns.GetAddOnMetadata", check = "call", args = { ADDON_NAME, "Version" } }, -- since M1, probe -
	{ "addon.Memory", { "UpdateAddOnMemoryUsage", "GetAddOnMemoryUsage" }, all = true }, -- since M1, probe P10
	{ "addon.Framerate", "GetFramerate" }, -- since M1, probe P10
	{ "addon.ErrorHandler", { "geterrorhandler", "seterrorhandler" }, all = true }, -- since M1, probe -
	{ "ui.Reload", { "C_UI.Reload", "ReloadUI" } }, -- since M1, probe -
	{ "ui.CreateFrame", "CreateFrame" }, -- since M1, probe -
	{ "ui.CreateFont", "CreateFont" }, -- since M1, probe -
	-- the game's fonts (M19.2, ADR 0029): interface globals the dump does not list; a font object's SetFont answers
	-- `success` (bool, in the dump), which is how UI/Theme.lua knows that a file loads [probe P18: the files a client has]
	{ "ui.GameFonts", { "STANDARD_TEXT_FONT", "UNIT_NAME_FONT" }, check = "read" }, -- since M19, probe P18
	{ "ui.CreateColor", "CreateColor" }, -- since M1, probe -
	{ "ui.ScreenSize", { "GetPhysicalScreenSize", "GetScreenWidth", "GetScreenHeight" }, all = true }, -- since M1, probe -
	{ "ui.SettingsPanel", { "Settings.RegisterCanvasLayoutCategory", "Settings.RegisterAddOnCategory",
		"Settings.OpenToCategory" }, all = true }, -- since M1, probe game
	{ "ui.SpecialFrames", "UISpecialFrames", check = "read" }, -- since M1, probe game
	{ "ui.SlashCmdList", "SlashCmdList", check = "read" }, -- since M1, probe game
	{ "ui.ClassColor", "C_ClassColor.GetClassColor" }, -- since M2, probe -
	{ "ui.PlaySound", { "PlaySound", "C_Sound.PlaySound" } }, -- since M3, probe -
	{ "ui.CursorPosition", "GetCursorPosition" }, -- since M5, probe game
	{ "ui.FlashClientIcon", "FlashClientIcon" }, -- since M20, probe game
	{ "ui.Modifiers", { "IsShiftKeyDown", "IsControlKeyDown", "IsAltKeyDown" }, all = true }, -- since M5, probe -
	-- the game's party and raid frames (M8.3, SPEC-07 §3.3): interface code the dump does not list by name, looked up
	-- with rawget (raw); "missing" before the game builds them or with the frames of another addon
	{ "frames.Raid", { "CompactPartyFrameMember1", "CompactRaidFrame1", "CompactRaidGroup1Member1" },
		raw = true, check = "read" }, -- since M8, probe P11
	-- the nameplates (M14.3, SPEC-10 §2, §3, §12): the questions of the plate registry (Data/Plates.lua), the parts the
	-- plates hand to their widgets, the frame lookup and the addons that stop the plates. UnitReaction, UnitIsPlayer,
	-- UnitPlayerControlled and UnitIsTapDenied are the pre-aggro's too (M13.3, SPEC-07 §9.8) [probe P13, P14]
	{ "unit.Reaction", "UnitReaction" }, -- since M14, probe P13, P14
	{ "unit.IsPlayer", "UnitIsPlayer" }, -- since M14, probe P13, P14
	{ "unit.PlayerControlled", "UnitPlayerControlled" }, -- since M14, probe P13, P14
	{ "unit.IsTapDenied", "UnitIsTapDenied" }, -- since M14, probe P13, P14
	{ "unit.WidgetsOnly", "UnitNameplateShowsWidgetsOnly" }, -- since M14, probe P14
	{ "unit.IsGameObject", "UnitIsGameObject" }, -- since M14, probe P14
	{ "unit.Level", "UnitLevel" }, -- since M14, probe P14
	{ "unit.IsBossMob", "UnitIsBossMob" }, -- since M14, probe P14
	{ "unit.RaidMarker", "GetRaidTargetIndex" }, -- since M14, probe P14
	{ "unit.Health", { "UnitHealth", "UnitHealthMax" }, all = true }, -- since M14, probe P14
	{ "unit.Cast", { "UnitCastingInfo", "UnitChannelInfo", "UnitCastingDuration", "UnitChannelDuration" },
		all = true }, -- since M14, probe P14
	{ "plates.ForUnit", "C_NamePlate.GetNamePlateForUnit" }, -- since M14, probe P14
	-- whether a unit's casts answer secret (M14.6): only counted for /atw debug (SPEC-10 §2.2)
	{ "secret.SpellCasting", "C_Secrets.ShouldUnitSpellCastingBeSecret" }, -- since M14, probe P14
	-- the guard on the game's unit frame of a plate (M14.4, SPEC-10 §5.2): hooksecurefunc(unitFrame, "SetAlpha")
	{ "plates.Hook", "hooksecurefunc" }, -- since M14, probe P14
	-- the enumerations of the status bar methods (interface code, not in the dump): looked up when a part is filled
	{ "plates.BarEnums", { "Enum.StatusBarInterpolation", "Enum.StatusBarTimerDirection" }, all = true,
		check = "read" }, -- since M14, probe game
	-- whether the game shows the enemy nameplates (SPEC-07 §9.8, SPEC-09 Q58): read only, never written (NP-02)
	{ "plates.EnemyShown", "GetCVarBool" }, -- since M14, probe P13
	{ "addon.IsLoaded", "C_AddOns.IsAddOnLoaded" }, -- since M14, probe -
	-- the wider tank detection (M15.2, SPEC-10 §15.10, SPEC-09 Q83): the raid's main tank (in the dump only among the
	-- globals, no signature) and the game's tank aura, for a unit without an assigned role [to be tried in game]
	{ "unit.MainTank", "GetPartyAssignment" }, -- since M15, probe game
	{ "unit.EffectiveTank", "UnitHasEffectivelyTankAura" }, -- since M15, probe game
	-- class-aware advice (M16.3, SPEC-04 §9.1 F1-F8, SPEC-01 §8.2): the character's class, whether a spell of the
	-- ability table exists and is known, its name and icon, its cooldown (read where readable, else handed to the
	-- game's Cooldown widget unread), usable, in range. Dump: UnitClassBase(unit) -> classFilename, classID (system
	-- Unit); C_Spell.DoesSpellExist, GetSpellName, GetSpellTexture, GetSpellCooldownDuration(id, ignoreGCD) ->
	-- LuaDurationObject (HasSecretValues, IsZero), IsSpellUsable -> isUsable, insufficientPower, IsSpellInRange(id,
	-- unit) -> inRange nilable (system Spell); C_SpellBook.IsSpellKnown(spellID, spellBank = Player) (system
	-- SpellBook), IsPlayerSpell among the globals [probe P15: answers and secrecy]
	{ "unit.ClassBase", "UnitClassBase" }, -- since M16, probe P15
	{ "spell.Exists", "C_Spell.DoesSpellExist" }, -- since M16, probe P15
	{ "spell.Known", { "C_SpellBook.IsSpellKnown", "IsPlayerSpell" } }, -- since M16, probe P15
	{ "spell.NameIcon", { "C_Spell.GetSpellName", "C_Spell.GetSpellTexture" }, all = true }, -- since M16, probe P15
	{ "spell.Cooldown", "C_Spell.GetSpellCooldownDuration" }, -- since M16, probe P15
	{ "spell.Usable", "C_Spell.IsSpellUsable" }, -- since M16, probe P15
	{ "spell.InRange", "C_Spell.IsSpellInRange" }, -- since M16, probe P15
	-- tactical advice (M17.3, SPEC-04 §10.1, §10.8, SPEC-01 §8.2): whether a plate's cast can be interrupted (only
	-- `notInterruptible` of the info answers, bool nilable); a group member in range (UnitInRange(unit) -> inRange,
	-- checkedRange, system Unit: only on the tank, only with CastWatch.TANK_RANGE, never a number); the creature type
	-- (UnitCreatureType(unit) -> name, id: only the id); out of doors (IsOutdoors() -> bool, system PlayerScript); the
	-- auras of a plate (C_UnitAuras.GetAuraSlots(unit, filter, maxSlots, continuationToken) -> outContinuationToken,
	-- slots; GetAuraDataBySlot(unit, slot) -> AuraData nilable; GetUnitAuraBySpellID(unit, spellID) -> AuraData
	-- nilable; AuraData has no fields in the dump) with the predictions C_Secrets.ShouldAurasBeSecret() and
	-- ShouldUnitAuraSlotBeSecret(unit, slot), only with CastWatch.AURAS. UnitDistanceSquared, UnitPosition,
	-- ClosestUnitPosition and GetUnitSpeed are no entries (TA-07, RB-02) [probe P16]
	{ "cast.Interruptible", { "UnitCastingInfo", "UnitChannelInfo" }, all = true }, -- since M17, probe P16
	{ "unit.InRange", "UnitInRange" }, -- since M17, probe P16
	{ "unit.CreatureType", "UnitCreatureType" }, -- since M17, probe P16
	{ "player.Outdoors", "IsOutdoors" }, -- since M17, probe P16
	{ "aura.Read", { "C_UnitAuras.GetAuraSlots", "C_UnitAuras.GetAuraDataBySlot",
		"C_UnitAuras.GetUnitAuraBySpellID", "C_Secrets.ShouldAurasBeSecret", "C_Secrets.ShouldUnitAuraSlotBeSecret" },
		all = true }, -- since M17, probe P16
	-- the Coach's signs (M20.2, SPEC-04 §11.1, SPEC-01 §8.2): whether a mob's health is under a share (UnitHealth and
	-- UnitHealthMax, argument UnitTokenPvPRestrictedForAddOns; never a number comes out), with the prediction
	-- C_Secrets.ShouldUnitHealthMaxBeSecret(unit) (the dump has none for UnitHealth); the pet's mode (GetPetActionInfo,
	-- a global without a signature: the words of its results are an assumption, SPEC-09 Q145) [to be tried in game]
	{ "unit.HealthBelow", { "UnitHealth", "UnitHealthMax" }, all = true }, -- since M20, probe -
	{ "secret.HealthMax", "C_Secrets.ShouldUnitHealthMaxBeSecret" }, -- since M20, probe -
	{ "pet.ActionInfo", "GetPetActionInfo" }, -- since M20, probe -
	-- the distance bands (M21.3, SPEC-11 §2.1, §2.6): yes-or-no range questions, asked by Data/RangeBands.lua only, with
	-- spell.InRange above. C_Item.IsItemInRange(itemInfo, targetToken) -> result nilable, DoesItemExistByID and
	-- IsItemDataCachedByID(itemInfo) -> bool, RequestLoadItemDataByID(itemInfo) (system Item; the global IsItemInRange is
	-- not in the dump and is not looked for); CheckInteractDistance(unit, distIndex) -> bool (system PlayerScript), never
	-- in combat (RB-05); the character's book (system SpellBook) with SpellInfo's minRange and maxRange (system Spell);
	-- UnitRace(unit) -> localizedRaceName, englishRaceName, raceID (system Unit), only for the player [probe P19]
	{ "range.Item", "C_Item.IsItemInRange" }, -- since M21, probe P19
	{ "range.ItemData", { "C_Item.DoesItemExistByID", "C_Item.IsItemDataCachedByID",
		"C_Item.RequestLoadItemDataByID" }, all = true }, -- since M21, probe P19
	{ "range.Interact", "CheckInteractDistance" }, -- since M21, probe P19
	{ "spell.Book", { "C_SpellBook.GetNumSpellBookSkillLines", "C_SpellBook.GetSpellBookSkillLineInfo",
		"C_SpellBook.GetSpellBookItemType", "C_Spell.GetSpellInfo", "C_Spell.IsSpellHarmful", "C_Spell.IsSpellHelpful" },
		all = true }, -- since M21, probe P19
	{ "unit.Race", "UnitRace" }, -- since M21, probe P19
	-- the proximity (M21.4, SPEC-11 §6.3): UnitQuestTrivialLevelRange(unit) -> levelRange (system Unit), only for the player
	{ "player.TrivialRange", "UnitQuestTrivialLevelRange" }, -- since M21, probe game
	-- the proximity panel (M21.5, SPEC-11 §6.7): IsResting() -> bool (system PlayerInfo), a city or an inn
	{ "player.Resting", "IsResting" }, -- since M21, probe game
	-- the plate mark (M21.6, SPEC-11 §7) and the ghost line (M21.7, §9): UnitIsGhost(unit) -> bool (system Unit)
	{ "player.Ghost", "UnitIsGhost" }, -- since M21, probe P19
	-- the rest guard and the stealth note (M21.7, SPEC-11 §8, §6.2): UnitIsAFK(unit) -> bool (system Unit),
	-- IsPlayerMoving() -> bool and IsStealthed() -> bool (system PlayerScript)
	{ "player.AFK", "UnitIsAFK" }, -- since M21, probe game
	{ "player.Moving", "IsPlayerMoving" }, -- since M21, probe game
	{ "player.Stealthed", "IsStealthed" }, -- since M21, probe game
	-- the click on a row of the proximity panel (M21.8, SPEC-11 §10): the two drivers are globals of the dump without a
	-- signature; the template of the button is interface code, not in the dump, and is tried at the first use
	{ "secure.TargetButton", { "RegisterStateDriver", "UnregisterStateDriver" }, all = true }, -- since M21, probe game
	-- the hint of an enemy behind the camera (M22.3, SPEC-11 §11): the one yes-or-no the game gives about where a plate
	-- is, and the game's own option that keeps plates outside the screen (read only; its name is not in the dump)
	{ "plates.BehindCamera", "C_NamePlateManager.IsNamePlateUnitBehindCamera" }, -- since M22, probe P20
	{ "plates.Offscreen", "GetCVarBool" }, -- since M22, probe P20
	-- the distance of group members (M22.4, SPEC-11 §12): UnitPosition(unit) -> positionX, positionY, positionZ, mapID
	-- (system Unit), asked about group members only, by Range.Member alone (GD-01); UnitIsConnected(unit) -> bool
	{ "range.Member", "UnitPosition" }, -- since M22, probe P20
	{ "unit.Connected", "UnitIsConnected" }, -- since M22, probe game
	-- the crowd control announcement (M24.3, SPEC-12 §1; ADR 0033): an event for the player alone (Frame:RegisterUnitEvent,
	-- system SimpleFrameAPI: a method of the frame CreateFrame makes); the record of a loss of control (system LossOfControl:
	-- in the client's own documentation every field is always secret but priority and displayType); the player's health
	-- (always secret there) and whether the player is dead or a ghost; whether the chat is closed to addons and whether outgoing messages are called restricted
	-- (system ChatInfo); SendChatMessage(message, chatType, languageID, target), the one text of the addon others can read.
	-- Only looked up here: nothing is asked before the player turns the announcement on
	{ "event.Unit", "CreateFrame" }, -- since M24, probe game
	{ "control.Data", "C_LossOfControl.GetActiveLossOfControlData" }, -- since M24, probe game
	{ "player.Health", { "UnitHealth", "UnitHealthMax" }, all = true }, -- since M24, probe game
	{ "player.DeadOrGhost", "UnitIsDeadOrGhost" }, -- since M24, probe game
	{ "chat.Locked", "C_ChatInfo.InChatMessagingLockdown" }, -- since M24, probe game
	{ "chat.Restricted", "C_ChatInfo.AreOutgoingAddonChatMessagesRestricted" }, -- since M24, probe game
	{ "chat.Send", "C_ChatInfo.SendChatMessage" }, -- since M24, probe game
	-- the What's new popup (M25.3, SPEC-13 §6.2; ADR 0036): LoadAddOn(name) -> loaded, value (both nilable, system AddOns), for
	-- the news folder alone; InCinematic() -> bool (system Cinematic), IsInCinematicScene and GetUIPanel(key), globals of
	-- the dump without a signature. Its metadata is addon.Metadata above; the functions that change the AddOns list are no entries
	{ "addon.Load", "C_AddOns.LoadAddOn" }, -- since M25, probe game
	{ "ui.Cinematic", { "InCinematic", "IsInCinematicScene" }, all = true }, -- since M25, probe game
	{ "ui.Panels", "GetUIPanel" }, -- since M25, probe game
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
	local paths = type(entry[2]) == "table" and entry[2] or { entry[2] }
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
		Compat.api[entry[1]] = result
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
		if entry[1] == id then return UNKNOWN, "not probed yet" end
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
		local r = Compat.api[entry[1]] or { state = UNKNOWN }
		counts[r.state] = (counts[r.state] or 0) + 1
		local line = entry[1] .. ": " .. withDetail(r.state, r.detail)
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
	local s = Compat.Threat.stats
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

-- For the files of Core/Compat/ that load after this one.
P.showable = showable
