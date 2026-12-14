-- Mock client, part: the loss of control of the player and the chat others read (M24.3, SPEC-12 §1). Threatwarden's own.
--
-- Imitates: C_LossOfControl.GetActiveLossOfControlData and GetActiveLossOfControlDataCount, the events
-- LOSS_OF_CONTROL_ADDED(unitTarget, effectIndex) and LOSS_OF_CONTROL_UPDATE(unitTarget); C_ChatInfo.SendChatMessage (and the
-- global SendChatMessage, the same function), InChatMessagingLockdown, AreOutgoingAddonChatMessagesRestricted.
-- Dump (../WoW-Addons/docs/api.json, build 70170): systems LossOfControl (the record's fields: locType, spellID, displayText,
-- iconTexture, startTime, timeRemaining, duration, lockoutSchool, priority, displayType, auraInstanceID) and ChatInfo;
-- SendChatMessage is also among the globals. What is secret is not in the dump: the client's own documentation (build
-- 71346) says every field is, always, but priority and displayType; so the default here. The words of locType are the
-- modern client's as we remember them [to be tried in game].
--
--   Mock.control.Add{ displayType = 2, priority = 3 }            a new loss of control, as the documented client gives it
--   Mock.control.Add{ readable = true, locType = "STUN", timeRemaining = 4 }   as if the game let addons read it
--      any field may be "secret", "nil" or a value; quiet = true: no event; unit = "party1": the event of another unit
--   Mock.control.Update(), Mock.control.Clear()
--   Mock.control.answer = "nil" | "secret" | "error"              the whole record instead (nil: as above)
--   Mock.control.read[name]                                       how many times each field was read
--   Mock.chat.sent = { { text, channel, language, target } }      what others would have read, kept through a /reload
--   Mock.chat.locked = true | false | "secret" | "nil" | "number" | "error"     InChatMessagingLockdown
--   Mock.chat.outgoing = the same for the other flag (true by default: what the owner saw on Forever)
--   Mock.chat.refuse = "blocked" | "forbidden" | "error" | function(text, channel)   the next calls do not go out
--   Mock.chat.calls                                               calls that reached the client, refused or not
--   Mock.chat.expected = true                                     this test may write in chat: without it the harness fails
--                                                                 every test that leaves a call behind (Tests/lib/harness.lua)
local Mock, H = ...
local W = Mock.world

W.chat = W.chat or { sent = {}, calls = 0, locked = false, outgoing = true, expected = false, name = "SendChatMessage()" }
local chat = W.chat
Mock.chat = chat
Mock.control = { read = {} }
local control = Mock.control

local function scripted(value, name)
	if value == "secret" then return Mock.Secret("boolean") end
	if value == "nil" then return nil end
	if value == "number" then return 1 end
	if value == "error" then error(name .. ": mock error", 3) end
	return value
end

-- The loss of control ---------------------------------------------------------------------------------------------
local active = {}
local KIND = { locType = "string", spellID = "number", displayText = "string", iconTexture = "number", startTime = "number",
	timeRemaining = "number", duration = "number", lockoutSchool = "number", priority = "number", displayType = "number",
	auraInstanceID = "number" }
local PLAIN = { priority = true, displayType = true }

-- The record: each read of a field is counted; one the client hides comes out as a secret.
local function record(def)
	return setmetatable({}, { __index = function(_, name)
		if not KIND[name] then return nil end
		control.read[name] = (control.read[name] or 0) + 1
		local v = def[name]
		if v == "secret" or (v == nil and not def.readable and not PLAIN[name]) then return Mock.Secret(KIND[name]) end
		if v == "nil" then return nil end
		return v
	end })
end

function control.Add(def)
	def = def or {}
	if def.displayType == nil then def.displayType = 2 end
	if def.priority == nil then def.priority = 1 end
	active[#active + 1] = record(def)
	if not def.quiet then Mock.Fire("LOSS_OF_CONTROL_ADDED", def.unit or "player", #active) end
	return #active
end

function control.Update() Mock.Fire("LOSS_OF_CONTROL_UPDATE", "player") end

function control.Clear()
	for i = #active, 1, -1 do active[i] = nil end
	control.Update()
end

C_LossOfControl = {}

function C_LossOfControl.GetActiveLossOfControlData(index)
	if issecretvalue(index) then error("GetActiveLossOfControlData: a secret value is not an index", 2) end
	if type(index) ~= "number" then error("Usage: GetActiveLossOfControlData(index)", 2) end
	control.read.record = (control.read.record or 0) + 1
	if control.answer == "error" then error("GetActiveLossOfControlData: mock error", 2) end
	if control.answer == "secret" then return Mock.Secret("table") end
	if control.answer == "nil" then return nil end
	if control.answer ~= nil then return control.answer end
	return active[index]
end

function C_LossOfControl.GetActiveLossOfControlDataCount() return #active end

-- The chat ----------------------------------------------------------------------------------------------------------
-- The chat types of the modern client: the mock takes them all, so that a test sees a wrong one go out.
local TYPES = {}
for word in ("SAY EMOTE YELL PARTY RAID GUILD OFFICER RAID_WARNING INSTANCE_CHAT WHISPER CHANNEL"):gmatch("%S+") do
	TYPES[word] = true
end

C_ChatInfo = C_ChatInfo or {}

function C_ChatInfo.SendChatMessage(text, channel, language, target)
	chat.calls = chat.calls + 1
	if issecretvalue(text) or issecretvalue(channel) then error("SendChatMessage: secret value refused", 2) end
	if type(text) ~= "string" then error("Usage: SendChatMessage(message [, chatType])", 2) end
	if not TYPES[channel or "SAY"] then error("SendChatMessage: unknown chat type " .. tostring(channel), 2) end
	local refuse = chat.refuse
	if refuse == "error" then error("SendChatMessage: mock error", 2) end
	if refuse == "blocked" or refuse == "forbidden" then
		Mock.Fire(refuse == "blocked" and "ADDON_ACTION_BLOCKED" or "ADDON_ACTION_FORBIDDEN", H.addonName, chat.name)
		return
	end
	if type(refuse) == "function" and refuse(text, channel) then return end
	chat.sent[#chat.sent + 1] = { text = text:sub(1, 255), channel = channel or "SAY", language = language, target = target }
end

function SendChatMessage(...) return C_ChatInfo.SendChatMessage(...) end

function C_ChatInfo.InChatMessagingLockdown() return scripted(chat.locked, "InChatMessagingLockdown") end
function C_ChatInfo.AreOutgoingAddonChatMessagesRestricted()
	return scripted(chat.outgoing, "AreOutgoingAddonChatMessagesRestricted")
end
