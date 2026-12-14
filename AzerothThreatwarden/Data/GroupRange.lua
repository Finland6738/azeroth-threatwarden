-- GroupRange: the distance band of each group member, or unknown, for the labels Vigilwarden lays over the game's party
-- and raid frames (SPEC-11 §12, M22.4, issue #217; ADR 0021, 0031; SPEC-09 Q134, Q150). Threatwarden's own. Lua 5.1, no
-- frame, no game event, no name, GUID or saved data. Behind the `groupdistance` switch (Features.GroupDistance). What is
-- shown is Vigilwarden's (UI/GroupRange.lua).
--
--   GroupRange.Want(id, on)   a consumer turns the work on or off; with none there is no listener, tick or question
--   GroupRange.Of(unit)       lo, hi (numbers, see RangeBands.Band), or nil, nil and why: a reason of Reason(), "none"
--                             (not a member read here: not in the group, or the player), "offline", "no-spells",
--                             "combat", "pending" (not read yet), "stale", or "secret", "missing", "no-answer"
--   GroupRange.Reason()       "off" (switch, no consumer or the demo), "solo", "role", "no-spells", or nil while it reads
--   GroupRange.SetFrames(state), GroupRange.Frames()   what the view found of the game's frames, for the card
--
-- Who: party1-4 or raid1-40, never the player; a member who is disconnected has no band, a dead one does (whoever
-- resurrects has to know). The role: healers and tanks, and a damage dealer only with *Also as damage dealer*; a role the
-- game does not tell is shown it, since whoever turned it on wants it.
--
-- The work: a tick of RATE steps a second in and out of combat while in a group, MEMBERS of them a step in turn (a raid of
-- 40 in 2.5 s). Each band is RangeBands.Band(token, true): the position first in the open world, else the range questions
-- (in combat the helpful spells alone). A band older than STALE seconds is unknown. At COMBAT_STARTED, COMBAT_ENDED and
-- at a roster change every band is dropped and read again. A character with no helpful spell has nothing to show in combat
-- inside an instance (GD-03): the reason is "no-spells", never the band from before the fight.
--
-- Bus: listens GROUP_CHANGED, ENTERING_WORLD, COMBAT_STARTED, COMBAT_ENDED, DEMO_CHANGED, CONFIG_CHANGED, only with a
-- consumer. Emits GROUP_RANGE_UPDATED(reason), at most once a step and only when a band or the reason changed.
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local GroupRange = {}
ns.GroupRange, ns.modules.GroupRange = GroupRange, GroupRange

local Compat = ns.Compat
local Unit, Group = Compat.Unit, Compat.Group
local type, pairs, next, tostring = type, pairs, next, tostring

GroupRange.RATE = 2       -- steps a second
GroupRange.MEMBERS = 8    -- members read in one step
GroupRange.STALE = 4      -- seconds: a band older than this is unknown
GroupRange.TICK = "grouprange"

local DPS_PATH = "account.settings.vigil.group.dps"

GroupRange.consumers = {}   -- id -> true
GroupRange.stats = { steps = 0, asked = 0, offline = 0 }
local stats = GroupRange.stats

local reason = "off"
local frames = nil          -- the state of the game's frames the view last read
local tokens, count = {}, 0 -- the members in order, without the player
local listed = {}           -- token -> true
local records = {}          -- token -> { lo, hi, why, at }, made when first read
local cursor = 0
local rosterDirty = true
local changed = false
local listening, ticking = false, false
local PARTY, RAID

local function switchOn() return ns.Features ~= nil and ns.Features.GroupDistance() end

local function alsoDps()
	local value = ns.Config and ns.Config:Get(DPS_PATH)
	if value == nil then value = ns.Config.VIGIL_DEFAULTS.group.dps end
	return value == true
end

local function demoing()
	local Demo = ns.Demo
	return Demo ~= nil and Demo.IsActive ~= nil and Demo.IsActive() == true
end

-- A character with no helpful spell reads nothing in combat where the position does not answer: inside an instance, or
-- where the client does not say.
local function noSpells()
	local Bands = ns.RangeBands
	return Bands.Fighting() and Bands.FriendSpells() == false and Compat.InstanceType() ~= "none"
end

-- Why nothing is read now, or nil.
local function blocked()
	if next(GroupRange.consumers) == nil or not switchOn() or demoing() then return "off" end
	if Group.InGroup() ~= true then return "solo" end
	if Unit.Role("player") == "DAMAGER" and not alsoDps() then return "role" end
	if noSpells() then return "no-spells" end
	return nil
end

local function set(record, lo, hi, why)
	if record.lo == lo and record.hi == hi and record.why == why then return end
	record.lo, record.hi, record.why = lo, hi, why
	changed = true
end

-- Every band is dropped: it will be read again.
local function forget()
	for i = 1, count do
		local record = records[tokens[i]]
		if record then
			set(record, nil, nil, "pending")
			record.at = nil
		end
	end
	cursor = 0
end

local function publish(why)
	if why == reason and not changed then return end
	reason, changed = why, false
	if ns.Bus then ns.Bus.Emit("GROUP_RANGE_UPDATED", why) end
end

local function add(token)
	count = count + 1
	tokens[count], listed[token] = token, true
	if not records[token] then records[token] = { why = "pending" } end
end

local function roster()
	if not PARTY then
		PARTY, RAID = {}, {}
		for i = 1, 4 do PARTY[i] = "party" .. i end
		for i = 1, 40 do RAID[i] = "raid" .. i end
	end
	rosterDirty, changed = false, true
	for i = 1, count do listed[tokens[i]], tokens[i] = nil, nil end
	count = 0
	local size = Group.Size()
	if Group.InRaid() then
		local me = Group.RaidIndex()
		if size > 40 then size = 40 end
		for i = 1, size do
			if i ~= me and not (me == nil and Unit.IsUnit(RAID[i], "player") == true) then add(RAID[i]) end
		end
	else
		for i = 1, (size > 5 and 5 or size) - 1 do add(PARTY[i]) end
	end
	forget()
end

local function stop()
	if not ticking then return end
	ticking = false
	ns.Scheduler.Stop(GroupRange.TICK)
end

local function read(token, now)
	local record = records[token]
	if Unit.Connected(token) == false then
		stats.offline = stats.offline + 1
		set(record, nil, nil, "offline")
	else
		stats.asked = stats.asked + 1
		local lo, hi, why = ns.RangeBands.Band(token, true)
		if why == "combat" and ns.RangeBands.FriendSpells() == false then why = "no-spells" end
		set(record, lo, hi, why)
	end
	record.at = now
end

function GroupRange.Step()
	local why = blocked()
	if why then
		if why == "off" or why == "solo" then stop() end
		if reason ~= why then forget() end
		publish(why)
		return false
	end
	if rosterDirty then roster() end
	stats.steps = stats.steps + 1
	local now = Compat.Now()
	local asked = count < GroupRange.MEMBERS and count or GroupRange.MEMBERS
	for _ = 1, asked do
		cursor = cursor % count + 1
		read(tokens[cursor], now)
	end
	for i = 1, count do
		local record = records[tokens[i]]
		if record.at and now - record.at > GroupRange.STALE then set(record, nil, nil, "stale") end
	end
	publish(nil)
	return true
end

-- A setting, the roster or the fight changed. It marks and starts: the next step reads, never this frame.
local function update()
	local why = blocked()
	if why == "off" or why == "solo" then
		stop()
		forget()
		publish(why)
		return
	end
	if not ticking then
		ticking = true
		ns.Scheduler.Start(GroupRange.TICK, GroupRange.RATE, GroupRange.Step)
	end
	-- the bands start again from nothing after "role" and "no-spells", and nothing is shown until the step reads them
	if why then
		forget()
		publish(why)
	end
end

local function regroup()
	rosterDirty = true
	forget()
	publish(reason)
	update()
end

local function fight()
	forget()
	publish(reason)
	update()
end

local function configChanged(path)
	if path == DPS_PATH or path == "account.settings" then update() end
end

local BUS = {
	GROUP_CHANGED = regroup, ENTERING_WORLD = regroup, COMBAT_STARTED = fight, COMBAT_ENDED = fight,
	DEMO_CHANGED = update, CONFIG_CHANGED = configChanged,
}

local function listen(on)
	if on == listening or not ns.Bus then return end
	listening = on
	for event, fn in pairs(BUS) do
		if on then ns.Bus.On(event, fn) else ns.Bus.Off(event, fn) end
	end
end

-- Returns whether it listens. With a switch off nothing is kept, registered or asked.
function GroupRange.Want(id, on)
	if type(id) ~= "string" or Compat.IsSecret(id) then return false end
	if on and not switchOn() then return false end
	GroupRange.consumers[id] = on and true or nil
	if next(GroupRange.consumers) == nil then
		listen(false)
		stop()
		forget()
		publish("off")
		return false
	end
	listen(true)
	rosterDirty = true
	update()
	return true
end

function GroupRange.Reason() return reason end

function GroupRange.Of(unit)
	if reason then return nil, nil, reason end
	if type(unit) ~= "string" or Compat.IsSecret(unit) or not listed[unit] then return nil, nil, "none" end
	local record = records[unit]
	return record.lo, record.hi, record.why
end

function GroupRange.SetFrames(state) frames = state end
function GroupRange.Frames() return frames end

---------------------------------------------------------------------------------------------------------------------
-- /atw debug, section *Group range*: counts and fixed words, never a token, a coordinate or a distance
---------------------------------------------------------------------------------------------------------------------
function GroupRange.DebugLines()
	local bands, unknown, reasons, seen = 0, 0, {}, {}
	for i = 1, count do
		local record = records[tokens[i]]
		if record.lo then
			bands = bands + 1
		else
			unknown = unknown + 1
			local word = tostring(record.why)
			if not seen[word] then
				reasons[#reasons + 1], seen[word] = word, 0
			end
			seen[word] = seen[word] + 1
		end
	end
	for i, word in ipairs(reasons) do reasons[i] = word .. " " .. seen[word] end
	local spell, item, interact = ns.RangeBands.FriendCounts()
	local p = ns.RangeBands.stats.position
	local refused, why = 0, {}
	for _, word in ipairs({ "instance", "elsewhere", "secret", "nil", "error", "missing" }) do
		if p[word] > 0 then
			refused = refused + p[word]
			why[#why + 1] = word .. " " .. p[word]
		end
	end
	local f = Compat.RaidFrames.memberStats
	return {
		("Group range: %s · %s · members %d · bands %d · unknown %d%s"):format(
			next(GroupRange.consumers) and "on" or "off", reason or "reading", count, bands, unknown,
			#reasons > 0 and " (" .. table.concat(reasons, ", ") .. ")" or ""),
		("questions spell %d, item %d, interact %d · position %d, refused %d%s"):format(spell, item, interact, p.read,
			refused, #why > 0 and " (" .. table.concat(why, ", ") .. ")" or ""),
		("frames party %d, raid %d, group %d, member %d; shown %d; failed reads %d · %s"):format(f.party, f.raid,
			f.group, f.member or 0, f.visible, f.failed, tostring(frames or "not read")),
		("steps %d · members read %d · offline %d"):format(stats.steps, stats.asked, stats.offline),
	}
end

-- PLAYER_LOGIN. Nothing with a switch off.
function GroupRange.Enable()
	if not switchOn() then return false end
	if ns.addon and ns.addon.AddDebugSection then ns.addon:AddDebugSection("Group range", GroupRange.DebugLines) end
	return true
end
if ns.OnEnable then ns.OnEnable(GroupRange.Enable) end

if ns.addon then ns.addon.GroupRange = GroupRange end
