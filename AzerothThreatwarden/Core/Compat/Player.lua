-- Compat, the player's own facts: range of the group, pet, auras, unit events, loss of control, chat (SPEC-04 §10,
-- SPEC-12 §1.7, ADR 0033). A part of Core/Compat.lua (ADR 0045).
local _, ns = ...
local Compat, P = ns.Compat, ns.CompatParts

local type, pcall, select = type, pcall, select
local index, Resolve, IsSecret, plainString, plainNumber, Unit, unitArg, one, whole, answerAt =
	P.index, P.Resolve, P.IsSecret, P.plainString, P.plainNumber, P.Unit, P.unitArg, P.one, P.whole, P.answerAt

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

-- For the files of Core/Compat/ that load after this one.
P.field = field
