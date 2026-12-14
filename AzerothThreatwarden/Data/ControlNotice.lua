-- ControlNotice: one chat message to the group for each crowd control (CC) the player suffers (M24.3, SPEC-12 §1;
-- ADR 0033; SPEC-09 Q154, Q155). Threatwarden's own. Lua 5.1, no frame, nothing saved, nothing on the Bus.
--
-- THE ONLY TEXT OF THE ADDON THAT OTHER PLAYERS CAN READ. It goes out only with the `ccannounce` switch on and the
-- player's own setting on (off by default), through Compat.Chat.Send, which nothing else may call
-- (Tests/test_api_boundary.lua). When in doubt, silence: every "cannot say" of the client below means no message.
--
--   ControlNotice.Compose(kind, health, left)   the text: what could be read, in the order type, health, time; nothing
--                                                stands for what could not (CN-03). Q154: the language of the addon
--   ControlNotice.Channel(inGroup, inRaid, instance, choice)   "PARTY", "RAID" or "SAY", or nil and why: "alone",
--                                                "pvp", "place" (the client does not say where the player is)
--   ControlNotice.Reason()     why it cannot work, for the card: "client" (the game has no chat for addons, no event),
--                              "blocked" (the game refused a message: nothing more until /reload, CN-09), or nil
--   ControlNotice.Listening()  whether the game event is registered now
--
-- One message per crowd control (CN-02). LOSS_OF_CONTROL_ADDED for the player opens a window of JOIN seconds: what comes
-- inside it is the same spell. LOSS_OF_CONTROL_UPDATE is not registered, so an update can repeat nothing. The record and
-- the health are read at once, the message goes out on the next frame (Scheduler.Frame) with the best record of that
-- frame: one whose type is known before one whose type is not, then the first. An effect that is not announced (a short
-- alert, an interrupt) opens no window: it must not hide the stun that comes with it.
--
-- No queue and no second try (CN-06): what cannot go out on that frame is lost, also when the frame comes later than JOIN.
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local ControlNotice = {}
ns.ControlNotice, ns.modules.ControlNotice = ControlNotice, ControlNotice

local Compat = ns.Compat
local Group, Player, Chat, Control = Compat.Group, Compat.Player, Compat.Chat, Compat.Control
local type, pairs, ceil, huge = type, pairs, math.ceil, math.huge

ControlNotice.EVENT = "LOSS_OF_CONTROL_ADDED"
ControlNotice.JOIN = 0.5     -- seconds: the effects of one spell
ControlNotice.MAX = 4        -- messages at most in SPAN seconds (CN-07): a safety catch against the server's own limit
ControlNotice.SPAN = 10
ControlNotice.LEFT_MAX = 60  -- seconds: a longer time left is not written
ControlNotice.SHOWN = 2      -- displayType: the game shows the crowd control for its whole time (Q155)

-- The word of the game (`locType`) -> the word of the message, or false: never announced (SPEC-12 §1.3, the one place of
-- Q155). The words of the game are NOT in the API dump: these are those of the modern client as we remember them, a
-- hypothesis to be checked in the game. A word that is not here counts as a type that cannot be read, never as a
-- similar one.
ControlNotice.KINDS = {
	STUN = "STUN", STUN_MECHANIC = "STUN",
	FEAR = "FEAR", FEAR_MECHANIC = "FEAR",
	CONFUSE = "CONFUSE",
	CHARM = "CHARM", POSSESS = "CHARM",
	ROOT = "ROOT",
	SILENCE = "SILENCE", PACIFYSILENCE = "SILENCE",
	PACIFY = "PACIFY",
	SCHOOL_INTERRUPT = false,   -- an interrupt is not a crowd control
	DISARM = false,
	SNARE = false,
}
local WORDS = {
	STUN = "CC_KIND_STUN", FEAR = "CC_KIND_FEAR", CONFUSE = "CC_KIND_CONFUSE", CHARM = "CC_KIND_CHARM",
	ROOT = "CC_KIND_ROOT", SILENCE = "CC_KIND_SILENCE", PACIFY = "CC_KIND_PACIFY",
}
ControlNotice.WORDS = WORDS

local SWITCH = "ccannounce"
local ENABLED_PATH = "account.settings.announce.enabled"
local CHANNEL_PATH = "account.settings.announce.channel"

local listening = false
local failed = false         -- the client did not register the event
local stopped = nil          -- "blocked" or "error" after a message the game refused, until the next /reload
local sending = false        -- inside Compat.Chat.Send: a blocked action that comes now is ours
local pending = false        -- a message waits for the next frame
local opened = -huge         -- when the window of the last announced crowd control opened
local best, spare = {}, {}   -- the record to announce and the one being read, swapped, never made again
local times, nextTime = {}, 1
for i = 1, ControlNotice.MAX do times[i] = -huge end

ControlNotice.stats = { seen = 0, joined = 0, sent = 0, notShown = 0, unread = 0, demo = 0, alone = 0, dead = 0, pvp = 0,
	place = 0, locked = 0, lockUnknown = 0, limit = 0, late = 0, refused = 0, blocked = 0,
	kindSecret = 0, leftSecret = 0, healthSecret = 0, display = {}, priority = {}, other = {} }
local stats = ControlNotice.stats
local KEPT = 8               -- different values counted at most, in each of the last three

local function switchOn() return ns.Features ~= nil and ns.Features.On(SWITCH) end

local function settingOn() return ns.Config ~= nil and ns.Config:Get(ENABLED_PATH) == true end

local function demoing()
	local Demo = ns.Demo
	return Demo ~= nil and Demo.IsActive ~= nil and Demo.IsActive() == true
end

---------------------------------------------------------------------------------------------------------------------
-- The text and the channel
---------------------------------------------------------------------------------------------------------------------
local function plain(v, kind) return not Compat.IsSecret(v) and type(v) == kind end
local function positive(v) return v == v and v > 0 and v < huge end

-- The text of values that are nil or were already checked (the records of Compat.Control.Read and Player.HealthPercent).
-- At most Chat.MAX_BYTES: the time goes first, then the health, then the type (no shipped language needs it,
-- Tests/test_control_notice.lua).
local function write(kind, health, left)
	local L = ns.L
	local word = WORDS[kind or false]
	local say = word and L.CC_SAY_KIND:format(L[word]) or L.CC_SAY
	local life, text = say, nil
	if health and positive(health) and health <= 100 and health % 1 == 0 then
		life = L.CC_SAY_SEP:format(say, L.CC_SAY_HEALTH:format(health))
	end
	if left and positive(left) and ceil(left) <= ControlNotice.LEFT_MAX then
		text = L.CC_SAY_SEP:format(life, L.CC_SAY_TIME:format(ceil(left)))
	end
	if not text or #text > Chat.MAX_BYTES then text = life end
	if #text > Chat.MAX_BYTES then text = say end
	if #text > Chat.MAX_BYTES then text = L.CC_SAY end
	return text
end

-- kind: a value of KINDS ("STUN"...); health: a whole number, 1 to 100; left: seconds. A nil, a secret or a value that
-- makes no sense is left out.
function ControlNotice.Compose(kind, health, left)
	return write(plain(kind, "string") and kind or nil, plain(health, "number") and health or nil,
		plain(left, "number") and left or nil)
end

-- instance: the word of IsInInstance ("none", "party", "raid", "scenario", "pvp", "arena"), nil when the client does not
-- say. Then nobody knows whether this is a battleground, so nothing goes out. Say outside an instance needs a key press:
-- there, and in any place whose word is not one of INSTANCES, the message goes to the party or raid.
local INSTANCES = { party = true, raid = true, scenario = true }
function ControlNotice.Channel(inGroup, inRaid, instance, choice)
	if inGroup ~= true then return nil, "alone" end
	if Compat.IsSecret(instance) or type(instance) ~= "string" then return nil, "place" end
	if instance == "pvp" or instance == "arena" then return nil, "pvp" end
	if choice == "say" and INSTANCES[instance] then return "SAY", nil end
	return inRaid == true and "RAID" or "PARTY", nil
end

---------------------------------------------------------------------------------------------------------------------
-- One message
---------------------------------------------------------------------------------------------------------------------
local function tally(counts, key)
	if counts[key] == nil then
		local n = 0
		for _ in pairs(counts) do n = n + 1 end
		if n >= KEPT then return end
	end
	counts[key] = (counts[key] or 0) + 1
end

local update   -- below: registers or lets go of the event

local function stop(why)
	if stopped then return end
	stopped = why
	stats.blocked = stats.blocked + 1
	update()
end

-- Whether the message may go out now: its channel, or nil and the count it goes into.
local function permitted(now)
	if demoing() then return nil, "demo" end
	if now - opened > ControlNotice.JOIN then return nil, "late" end
	if Player.DeadOrGhost() ~= false then return nil, "dead" end
	local channel, why = ControlNotice.Channel(Group.InGroup(), Group.InRaid(), Compat.InstanceType(),
		ns.Config:Get(CHANNEL_PATH))
	if not channel then return nil, why end
	if now - times[nextTime] < ControlNotice.SPAN then return nil, "limit" end
	local locked = Chat.Locked()
	if locked ~= false then return nil, locked and "locked" or "lockUnknown" end
	return channel, nil
end

local function flush()
	if not pending then return end
	pending = false
	if not (listening and switchOn() and settingOn()) then return end
	local now = Compat.Now()
	local channel, why = permitted(now)
	if not channel then
		stats[why] = stats[why] + 1
		return
	end
	local text = write(best.word, best.health, best.left)
	times[nextTime] = now
	nextTime = nextTime % ControlNotice.MAX + 1
	sending = true
	local sent, refused = Chat.Send(text, channel)
	sending = false
	if stopped then return end   -- the game blocked it during the call
	if sent then
		stats.sent = stats.sent + 1
	elseif refused == "error" then
		stop("error")
	else
		stats.refused = stats.refused + 1
	end
end

-- Whether a crowd control is announced, and its word: the table when the type can be read and is in it, else how the game
-- shows it (Q155).
local function announced(record)
	local word = nil
	if record.kind ~= nil then word = ControlNotice.KINDS[record.kind] end
	if word ~= nil then return word ~= false, word or nil end
	return record.display == ControlNotice.SHOWN, nil
end

local function count(record)
	if record.kindWhy == "secret" then stats.kindSecret = stats.kindSecret + 1 end
	if record.leftWhy == "secret" then stats.leftSecret = stats.leftSecret + 1 end
	if record.healthWhy == "secret" then stats.healthSecret = stats.healthSecret + 1 end
	if record.display ~= nil then tally(stats.display, record.display) end
	if record.priority ~= nil then tally(stats.priority, record.priority) end
	if record.kind ~= nil and ControlNotice.KINDS[record.kind] == nil then tally(stats.other, record.kind) end
end

-- LOSS_OF_CONTROL_ADDED(unitTarget, effectIndex), for the player alone (Compat.UnitEvent).
local function onAdded(unit, index)
	if not listening or Compat.IsSecret(unit) or unit ~= "player" then return end
	stats.seen = stats.seen + 1
	if demoing() then
		stats.demo = stats.demo + 1
		return
	end
	local record = Control.Read(index, spare)
	record.health, record.healthWhy = Player.HealthPercent()
	count(record)
	local now = Compat.Now()
	local joined = pending or now - opened <= ControlNotice.JOIN
	local yes, word = announced(record)
	record.word = word
	if joined then
		stats.joined = stats.joined + 1
		if pending and yes and word and not best.word then best, spare = record, best end
		return
	end
	if not yes then
		if record.display == nil and record.kind == nil then
			stats.unread = stats.unread + 1
		else
			stats.notShown = stats.notShown + 1
		end
		return
	end
	opened = now
	best, spare = record, best
	pending = true
	if not ns.Scheduler.Frame(flush) then
		pending = false
		stats.late = stats.late + 1
	end
end

---------------------------------------------------------------------------------------------------------------------
-- On and off
---------------------------------------------------------------------------------------------------------------------
local NEEDS = { "event.Unit", "control.Data", "player.DeadOrGhost", "chat.Locked", "chat.Send" }

local function clientHasIt()
	for i = 1, #NEEDS do
		if Compat.ApiState(NEEDS[i]) ~= Compat.AVAILABLE then return false end
	end
	return not failed
end

function ControlNotice.Reason()
	if stopped then return "blocked" end
	if not clientHasIt() then return "client" end
	return nil
end

function ControlNotice.Listening() return listening end

-- A blocked or forbidden action (Core/Diagnostics.lua, Diag.ClaimActions): true when it is the message of this file.
-- `ours` nil: the client hides whose it is; `name` nil: it hides which function. In doubt the announcement stops, but
-- only what is surely its own is kept from the other listeners.
local function blocked(ours, name)
	if ours == false then return false end
	local chat = Chat.IsSend(name)
	local unnamed = ours == true and (name == nil or name:find("UNKNOWN", 1, true) ~= nil)
	if sending or chat or (unnamed and listening and stats.sent > 0) then stop("blocked") end
	return sending or chat
end

update = function()
	local on = switchOn() and settingOn() and ControlNotice.Reason() == nil
	if on == listening then return end
	if on then
		if not Compat.UnitEvent(ControlNotice.EVENT, "player", onAdded) then
			failed = true
			return
		end
	else
		Compat.UnitEvent(ControlNotice.EVENT, "player", nil)
		pending = false
	end
	listening = on
	if ns.Diagnostics then ns.Diagnostics.WatchActions(on, "announce") end
end

local function configChanged(path)
	if path == ENABLED_PATH or path == "account.settings" then update() end
end

---------------------------------------------------------------------------------------------------------------------
-- /atw debug, section *CC announcement*: counts and fixed words, never a text, a spell or a name (CN-10)
---------------------------------------------------------------------------------------------------------------------
local function counted(counts)
	local keys, out = {}, {}
	for key in pairs(counts) do keys[#keys + 1] = key end
	table.sort(keys)
	for i, key in ipairs(keys) do out[i] = ("%s: %d"):format(key, counts[key]) end
	return #out > 0 and table.concat(out, ", ") or "none"
end

local function answer(value, why)
	if value == nil then return "unknown (" .. (why or "nil") .. ")" end
	return value and "true" or "false"
end

function ControlNotice.DebugLines()
	local s = stats
	local state = listening and "on" or "off"
	if stopped then state = "off (" .. stopped .. " until /reload)"
	elseif not clientHasIt() then state = "off (client)"
	elseif not listening then state = "off (setting)" end
	return {
		("%s · %s · seen %d · joined %d · sent %d · not shown %d · not readable %d"):format(state,
			ns.Config:Get(CHANNEL_PATH) == "say" and "say" or "group", s.seen, s.joined, s.sent, s.notShown, s.unread),
		("silent: alone %d · dead %d · battleground or arena %d · place unknown %d · demo %d · locked %d · lock unknown %d · "
			.. "over the limit %d · late %d · refused %d · blocked %d"):format(s.alone, s.dead, s.pvp, s.place, s.demo, s.locked,
			s.lockUnknown, s.limit, s.late, s.refused, s.blocked),
		("type secret %d · time secret %d · health secret %d · display %s · priority %s · types not in the table %s"):format(
			s.kindSecret, s.leftSecret, s.healthSecret, counted(s.display), counted(s.priority), counted(s.other)),
		("chat locked %s · outgoing flag %s"):format(answer(Chat.Locked()), answer(Chat.Restricted())),
	}
end

-- PLAYER_LOGIN. Nothing with the switch off.
function ControlNotice.Enable()
	if not switchOn() then return false end
	if ns.Bus then ns.Bus.On("CONFIG_CHANGED", configChanged) end
	if ns.Diagnostics then ns.Diagnostics.ClaimActions(blocked) end
	if ns.addon and ns.addon.AddDebugSection then ns.addon:AddDebugSection("CC announcement", ControlNotice.DebugLines) end
	update()
	return true
end
if ns.OnEnable then ns.OnEnable(ControlNotice.Enable) end

if ns.addon then ns.addon.ControlNotice = ControlNotice end
