-- RangeBands: the distance band to a unit, built only from the game's yes-or-no range answers (SPEC-11 §1.1, §2, issue
-- #206; ADR 0031). Threatwarden's own. Lua 5.1, no frame, no tick, nothing saved. Behind the `rangebands` switch.
--
-- The band is DETECTED: the game says whether the unit is in range of a spell, of an item or of an interaction, and
-- each answer bounds the distance. It is never an exact distance or a position (RB-02), and never becomes a number: no
-- midpoint, no *about*. Only `true` and `false` are answers; nil, a secret, an error or a missing function is no answer,
-- never *out of range* (RB-04, RB-11). Without a single answer that bounds it the band is unknown.
--
--   RangeBands.Band(unit [, friend]) -> lo, hi, why
--       lo, hi   numbers: the unit is beyond `lo` yards (0: no lower bound) and not beyond `hi` (math.huge: no upper
--                bound); or nil, nil and why: "off" (switch), "combat" (only questions refused in combat were left),
--                "secret", "missing" (the client has none of the questions), "no-answer"
--       RangeBands.last = { spell, item, interact }: how many answers of each kind bounded this band (one table, reused)
--       friend   the unit is a group member (M22.4, SPEC-11 §12.3): the position first (Compat.Range.Member, which chooses
--                between RangeBands.STEPS in the open world: that band is CALCULATED and counted in stats.position, not in
--                `last`), else the friendly questions (helpful spells, FRIEND_ITEMS, the same interactions). The two sources
--                never mix in one band
--   RangeBands.FriendSpells()  whether the character has a helpful spell with a range (nil while it cannot be known)
--   RangeBands.FriendCounts() -> spell, item, interact   the friendly questions kept
--   RangeBands.Text(lo, hi)  the band as a text in the player's language ("11–20 yd", "> 45 yd", "< 5 yd", or
--                *distance unknown* for nil). It allocates: for a view, never in a loop.
--   RangeBands.Narrow(lo, hi, range, min, answer) -> lo, hi   one more answer, pure
--
-- The questions (§2.2) are the harmful spells of the character's book, the items of ITEMS and the interactions 3 and 4,
-- one per range, from the nearest; two sources less than MIN_GAP yards apart are one question (spell, then item, then
-- interaction) and the others wait in `reserve`, asked only when the one before does not bound the band. A band makes at
-- most ASK calls. They are rebuilt out of combat at the first band asked after PLAYER_ENTERING_WORLD, SPELLS_CHANGED or
-- PLAYER_TALENT_UPDATE, which only mark them; RANGE_BOOK_CHANGED() says when they differ from before.
--
-- With the Features page (the switch `featuretoggles`, M23.5, SPEC-03 §8.5, FT-10) the bands work only while the
-- proximity (`near`) or the group distance (`group`) does, Vigilwarden off included: with neither, no event is
-- registered, Band answers "off", FriendSpells nil, and nothing is asked. It starts again with the first of the two, its
-- questions built again. Without the page, as before: the switch alone. Bus: listens CONFIG_LOADED and CONFIG_CHANGED.
--
-- In combat no item and no interaction question reaches the game, about any unit (RB-05, SPEC-09 Q148): Compat refuses
-- them. No name and no GUID is read, kept, put on the Bus or in /atw debug (RB-08).
--
-- Facts taken from another project: the range in yards of the items of ITEMS and of the interactions of INTERACT comes
-- from LibRangeCheck-3.0 (https://github.com/WeakAuras/LibRangeCheck-3.0, minor version 39, read on 2026-12-12), MIT
-- License, Copyright (c) 2023 The WoWUIDev Community. Only these numbers are used, none of its code
-- (docs/third-party.md). None was tried on WoW Forever yet [probe P19, P20].
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local RangeBands = {}
ns.RangeBands, ns.modules.RangeBands = RangeBands, RangeBands

local Compat = ns.Compat
local Range = Compat.Range
local type, ipairs, pairs, pcall, tostring = type, ipairs, pairs, pcall, tostring
local floor, ceil, abs, huge = math.floor, math.ceil, math.abs, math.huge

RangeBands.MIN_GAP = 2   -- yards: two sources closer than this are the same question
RangeBands.ASK = 12      -- questions kept, and calls to the game one band may make (reserves included)
-- The steps of a band from the positions of a group member (yards): the ranges of FRIEND_ITEMS, so a band has the same
-- shape whatever its source.
RangeBands.STEPS = { 5, 10, 15, 20, 25, 30, 35, 40, 45 }
RangeBands.EVENTS = { "PLAYER_ENTERING_WORLD", "SPELLS_CHANGED", "PLAYER_TALENT_UPDATE" }

-- { yards, item ids in the order they are tried }: the first that exists on this client is asked (§2.3).
RangeBands.ITEMS = {
	{ 5, 8149, 15826, 17117 },
	{ 10, 17626, 17689, 9606 },
	{ 15, 4559 },
	{ 20, 10645, 4388, 1191 },
	{ 25, 13289 },
	{ 30, 835, 1434, 7734 },
	{ 35, 18904 },
	{ 40, 4945 },
	{ 45, 221316 },
}

-- The same for a friend (SPEC-11 §12.3): the same source, licence and cautions (`FriendItems`, read on 2026-12-13).
RangeBands.FRIEND_ITEMS = {
	{ 5, 8149, 15826, 17117 },
	{ 10, 17626, 17689, 21267 },
	{ 15, 1251, 2581, 3530 },
	{ 20, 17757, 21519, 12450 },
	{ 25, 13289 },
	{ 30, 954, 955, 1180 },
	{ 35, 18904 },
	{ 40, 1713, 5205, 18640 },
	{ 45, 221316 },
}

-- Race (the fixed English name) -> interaction index -> yards; any other race, or an unreadable one, uses `other`.
RangeBands.INTERACT = {
	other = { [3] = 8, [4] = 28 },
	Tauren = { [3] = 6, [4] = 25 },
	Scourge = { [3] = 7, [4] = 27 },
}

-- The questions, from the nearest: { range, min, source = "spell"|"item"|"interact", id, reserve = question or false }.
RangeBands.questions = {}
RangeBands.friendly = {}   -- the questions about a friend, built only when a friend's band is asked (M22.4)
RangeBands.last = { spell = 0, item = 0, interact = 0 }
RangeBands.enabled = false
RangeBands.working = false   -- enabled and, with the Features page, needed by `near` or `group`
RangeBands.registered = {}   -- game event -> true while registered

local SOURCES = { "spell", "item", "interact" }
local KINDS = { "yes", "no", "nil", "secret", "error", "missing", "combat", "no-data" }
-- Counts for /atw debug (numbers only): the answers per source, the bands, the rebuilds, and of the positions of group
-- members the ones read and the ones refused with their reason.
RangeBands.stats = { bands = 0, unknown = 0, events = 0, rebuilds = 0, changes = 0, answers = {},
	position = { read = 0, instance = 0, elsewhere = 0, secret = 0, ["nil"] = 0, error = 0, missing = 0 } }
local stats, last, questions = RangeBands.stats, RangeBands.last, RangeBands.questions
for _, source in ipairs(SOURCES) do
	stats.answers[source] = {}
	for _, kind in ipairs(KINDS) do stats.answers[source][kind] = 0 end
end

local dirty = true           -- the questions are to be built again
local friendlyDirty = true   -- the friendly ones too
local bookReason = nil       -- why the spell book could not be read at the last rebuild

local function on() return ns.Features ~= nil and ns.Features.On("rangebands") end
RangeBands.On = on

---------------------------------------------------------------------------------------------------------------------
-- The questions (§2.2, §2.3)
---------------------------------------------------------------------------------------------------------------------
local function question(range, min, source, id)
	return { range = range, min = min, source = source, id = id, reserve = false }
end

-- The spells by longest range, one for each: a spell the character knows first, then one without a shortest range
-- (RB-06), then the first of the book. The probe's P19 chooses the same way. `helping`: the helpful ones, for friends.
local byMax, worthOf = {}, {}
local helping = false
local function takeSpell(id, harmful, helpful, min, max, known)
	local suits = harmful
	if helping then suits = helpful end
	if suits ~= true or max <= 0 or max == huge or min < 0 or min >= max then return end
	local found, worth = byMax[max], (known and 2 or 0) + (min == 0 and 1 or 0)
	if found == nil then
		byMax[max], worthOf[max] = question(max, min, "spell", id), worth
	elseif worth > worthOf[max] then
		found.min, found.id, worthOf[max] = min, id, worth
	end
end

local function byRange(a, b) return a.range < b.range end

-- Adds a candidate: a question of its own, or the last reserve of the closest one less than MIN_GAP yards away.
local function add(list, candidate)
	local closest, gap = nil, RangeBands.MIN_GAP
	for i = 1, #list do
		local d = abs(list[i].range - candidate.range)
		if d < gap then closest, gap = list[i], d end
	end
	if not closest then
		list[#list + 1] = candidate
		return
	end
	while closest.reserve do closest = closest.reserve end
	closest.reserve = candidate
end

-- Takes out of the sorted `list` the question of `source` with the closest neighbour. False when there is none.
local function dropCrowded(list, source)
	local at, gap = nil, huge
	for i = 1, #list do
		if list[i].source == source then
			local d = huge
			if list[i - 1] then d = list[i].range - list[i - 1].range end
			if list[i + 1] then d = math.min(d, list[i + 1].range - list[i].range) end
			if at == nil or d < gap then at, gap = i, d end
		end
	end
	if not at then return false end
	table.remove(list, at)
	return true
end

local function collect(friend)
	local list, spells = {}, {}
	for max in pairs(byMax) do byMax[max] = nil end
	helping = friend
	local _, why = Range.Spells(takeSpell)
	helping = false
	if not friend then bookReason = why end
	for _, q in pairs(byMax) do spells[#spells + 1] = q end
	table.sort(spells, byRange)
	for _, q in ipairs(spells) do add(list, q) end
	for _, row in ipairs(friend and RangeBands.FRIEND_ITEMS or RangeBands.ITEMS) do
		for i = 2, #row do
			if Range.UseItem(row[i]) == true then
				add(list, question(row[1], 0, "item", row[i]))
				break
			end
		end
	end
	local race = Compat.Unit.Race("player")
	local yards = race and RangeBands.INTERACT[race] or RangeBands.INTERACT.other
	for index = 3, 4 do add(list, question(yards[index], 0, "interact", index)) end
	table.sort(list, byRange)
	for _, source in ipairs({ "interact", "item", "spell" }) do
		while #list > RangeBands.ASK do
			if not dropCrowded(list, source) then break end
		end
	end
	return list
end

local function same(a, b)
	while a and b do
		if a.range ~= b.range or a.min ~= b.min or a.source ~= b.source or a.id ~= b.id then return false end
		a, b = a.reserve, b.reserve
	end
	return not a and not b
end

local function store(kept, list)
	for i = 1, #list do kept[i] = list[i] end
	for i = #kept, #list + 1, -1 do kept[i] = nil end
end

-- Builds the questions again (cold: it allocates). Never in combat, when the ones before stay. Returns whether they
-- changed, and then says so on the Bus.
function RangeBands.Rebuild()
	if not on() or Range.InCombat() then return false end
	dirty = false
	stats.rebuilds = stats.rebuilds + 1
	local list = collect(false)
	local changed = #list ~= #questions
	for i = 1, #list do
		if changed then break end
		changed = not same(list[i], questions[i])
	end
	if not changed then return false end
	store(questions, list)
	stats.changes = stats.changes + 1
	if ns.Bus then ns.Bus.Emit("RANGE_BOOK_CHANGED") end
	return true
end

-- The friendly questions, the same way. Nobody but the group bands reads them, so nothing is said on the Bus.
local function rebuildFriendly()
	if not on() or Range.InCombat() then return end
	friendlyDirty = false
	stats.rebuilds = stats.rebuilds + 1
	store(RangeBands.friendly, collect(true))
end

local function friendlyQuestions()
	if friendlyDirty and RangeBands.working then rebuildFriendly() end
	return RangeBands.friendly
end

function RangeBands.FriendSpells()
	if not RangeBands.working then return nil end   -- stopped: nothing is read and nothing can be said
	for _, q in ipairs(friendlyQuestions()) do
		while q do
			if q.source == "spell" then return true end
			q = q.reserve
		end
	end
	if friendlyDirty then return nil end   -- never built: the fight came before the first band
	return false
end

function RangeBands.FriendCounts()
	local spell, item, interact = 0, 0, 0
	for _, q in ipairs(RangeBands.friendly) do
		if q.source == "spell" then spell = spell + 1
		elseif q.source == "item" then item = item + 1
		else interact = interact + 1 end
	end
	return spell, item, interact
end

-- Whether the player is in combat for the questions (RB-05): in doubt, yes.
RangeBands.Fighting = Range.InCombat

---------------------------------------------------------------------------------------------------------------------
-- The band (§2.4)
---------------------------------------------------------------------------------------------------------------------
-- One more answer about `range` (with a shortest range `min`, 0 for none): true bounds the band to min..range, false
-- puts it beyond `range` only without a shortest range (RB-06), anything else says nothing. Bounds that cross are
-- swapped (RB-07: ranges are measured edge to edge, and the size of a mob moves them); an answer that would leave an
-- empty band is not used. Pure: the same answers give the same band in any order, as long as they do not contradict.
function RangeBands.Narrow(lo, hi, range, min, answer)
	local newLo, newHi = lo, hi
	if answer == true then
		if range < newHi then newHi = range end
		if min > newLo then newLo = min end
	elseif answer == false and min <= 0 then
		if range > newLo then newLo = range end
	end
	if newLo == newHi then return lo, hi end
	if newLo > newHi then return newHi, newLo end
	return newLo, newHi
end
local Narrow = RangeBands.Narrow

local function ask(q, unit, checked)
	if q.source == "spell" then return Range.Spell(q.id, unit) end
	if q.source == "item" then return Range.Item(q.id, unit, checked) end
	return Range.Interact(unit, q.id, checked)
end

-- The capability `ranges` (SPEC-01 §8.4): a band read on a hostile proves it, only secret answers restrict it (only
-- from unknown). UnitCanAttack is asked until it is proved, then never again.
local function capability(read, secret, unit)
	local state = Compat.Capability("ranges")
	if read then
		if state ~= "available" and Compat.Unit.CanAttack("player", unit) == true then
			Compat:SetCapability("ranges", "available", nil)
		end
	elseif secret and state == "unknown" then
		Compat:SetCapability("ranges", "restricted", "secret answers")
	end
end

function RangeBands.Band(unit, friend)
	last.spell, last.item, last.interact = 0, 0, 0
	if not on() or not RangeBands.working then return nil, nil, "off" end
	local list = questions
	if friend then
		list = friendlyQuestions()
	elseif dirty then
		RangeBands.Rebuild()
	end
	stats.bands = stats.bands + 1
	local exists, whyNot = Compat.Unit.Exists(unit)
	if exists == false or whyNot == "no-unit" then   -- the interaction answers `false` about nobody too: that is no band
		stats.unknown = stats.unknown + 1
		return nil, nil, "no-answer"
	end
	local limit = RangeBands.ASK
	if friend then
		local lo, hi, why = Range.Member(unit, RangeBands.STEPS)
		local position = stats.position
		if lo then
			position.read = position.read + 1
			return lo, hi, nil
		end
		if position[why] then position[why] = position[why] + 1 end
		-- the two position questions count towards the calls of one band
		if why ~= "instance" and why ~= "no-member" and why ~= "missing" then limit = limit - 2 end
	end
	local lo, hi = 0, huge
	local calls, bounded, inRange = 0, 0, false
	local secret, refused, missing, other = 0, 0, 0, 0
	local checked = not Range.InCombat()   -- once for the whole band: nothing changes it before this call ends (RB-05)
	for i = 1, #list do
		local q = list[i]
		while q and calls < limit do
			local answer, why = ask(q, unit, checked)
			local kind = why or (answer and "yes" or "no")
			local counts = stats.answers[q.source]
			if counts[kind] then counts[kind] = counts[kind] + 1 end
			if why == "combat" then refused = refused + 1
			elseif why == "missing" then missing = missing + 1
			elseif why == "no-data" then other = other + 1
			else
				calls = calls + 1
				if why == "secret" then secret = secret + 1 else other = other + 1 end
			end
			if answer == true or (answer == false and q.min <= 0) then
				lo, hi = Narrow(lo, hi, q.range, q.min, answer)
				last[q.source] = last[q.source] + 1
				bounded = bounded + 1
				inRange = answer
				break
			end
			q = q.reserve
		end
		if inRange or calls >= limit then break end
	end
	-- the capability `ranges` is proved and restricted by the answers about hostile units only
	if not friend then capability(bounded > 0, secret > 0 and calls == secret, unit) end
	if bounded > 0 then return lo, hi, nil end
	stats.unknown = stats.unknown + 1
	if secret > 0 then return nil, nil, "secret" end
	if other == 0 and (refused > 0 or (#list == 0 and Range.InCombat())) then return nil, nil, "combat" end
	if other == 0 and missing > 0 then return nil, nil, "missing" end
	return nil, nil, "no-answer"
end

-- The band in words (RB-03, the table of §2.4). `lo` is out, so "beyond 10, within 20" is written 11–20; a bound that is
-- not a whole number is rounded away from the band, never into it.
function RangeBands.Text(lo, hi)
	local L = ns.L
	if type(lo) ~= "number" or type(hi) ~= "number" or (lo <= 0 and hi == huge) then return L.VIGIL_BAND_UNKNOWN end
	local unit = L.UNIT_DISTANCE
	lo = floor(lo)
	if hi == huge then return L.RANGE_ABOVE:format(lo, unit) end
	hi = ceil(hi)
	if lo <= 0 then return L.RANGE_BELOW:format(hi, unit) end
	if lo + 1 < hi then lo = lo + 1 end
	return L.RANGE_BETWEEN:format(lo, hi, unit)
end

---------------------------------------------------------------------------------------------------------------------
-- The events: they only mark the questions (§2.2)
---------------------------------------------------------------------------------------------------------------------
local function onEvent()
	stats.events = stats.events + 1
	dirty, friendlyDirty = true, true
end
RangeBands.OnEvent = onEvent

-- The functions that need the bands (SPEC-03 §8.5), and their answer kept (FeatureToggles.Follow, made at PLAYER_LOGIN;
-- FeatureToggles loads after this file).
RangeBands.USERS = { "near", "group" }
local follow = nil

local function setEvents(working)
	if working and not RangeBands.RegisterEvent then
		local AceEvent = LibStub and LibStub("AceEvent-3.0", true)
		if not AceEvent then return end
		AceEvent:Embed(RangeBands)
	end
	for _, event in ipairs(RangeBands.EVENTS) do
		if working and not RangeBands.registered[event] then
			if pcall(RangeBands.RegisterEvent, RangeBands, event, onEvent) then RangeBands.registered[event] = true end
		elseif not working and RangeBands.registered[event] then
			pcall(RangeBands.UnregisterEvent, RangeBands, event)
			RangeBands.registered[event] = nil
		end
	end
end

-- Starts or stops to match what the player has on (never in a tick). Returns whether the bands work.
function RangeBands.Refresh()
	if not RangeBands.enabled then return false end
	local working = true
	local FT = ns.FeatureToggles
	if FT and FT.Active() then
		follow = follow or FT.Follow(RangeBands.USERS)
		follow:Read()
		working = follow.on
	end
	if working ~= RangeBands.working then
		RangeBands.working = working
		-- what changed while nothing was heard: the questions are built again at the first band
		if working then dirty, friendlyDirty = true, true end
		setEvents(working)
	end
	return working
end

-- PLAYER_LOGIN (Core/Init.lua). Nothing with the switch off (RB-09): no event, no question, no section.
function RangeBands.Enable()
	if RangeBands.enabled or not on() then return false end
	RangeBands.enabled = true
	RangeBands.Refresh()
	if ns.addon and ns.addon.AddDebugSection then ns.addon:AddDebugSection("Range bands", RangeBands.DebugLines) end
	return true
end
if ns.OnEnable then ns.OnEnable(RangeBands.Enable) end

-- Listened from the start, before the views of the settings: they ask FriendSpells when they draw.
if ns.Bus then
	ns.Bus.On("CONFIG_LOADED", function() RangeBands.Refresh() end)
	ns.Bus.On("CONFIG_CHANGED", function(path)
		if follow and follow:Concerns(path) then RangeBands.Refresh() end
	end)
end

---------------------------------------------------------------------------------------------------------------------
-- /atw debug, section *Range bands*: the questions, the band of the target, the answers per source; never a name
---------------------------------------------------------------------------------------------------------------------
local function describe(q)
	local text = ("%g %s %s"):format(q.range, q.source, tostring(q.id))
	if q.min > 0 then text = text .. (" (from %g)"):format(q.min) end
	if q.reserve then text = text .. " [then " .. describe(q.reserve) .. "]" end
	return text
end

local function bandLine(lo, hi, why)
	if not lo then return "unknown (" .. tostring(why) .. ")" end
	local counts = (" · answers used: spell %d, item %d, interact %d"):format(last.spell, last.item, last.interact)
	if hi == huge then return ("beyond %g yd"):format(lo) .. counts end
	return ("beyond %g, within %g yd"):format(lo, hi) .. counts
end

function RangeBands.DebugLines()
	local target = "none"
	if Compat.Unit.Exists("target") == true then target = bandLine(RangeBands.Band("target")) end
	local n, ranges = { spell = 0, item = 0, interact = 0 }, {}
	for i, q in ipairs(questions) do
		n[q.source] = n[q.source] + 1
		ranges[i] = describe(q)
	end
	local lines = {
		("Range bands: switch %s · capability %s · combat questions %s"):format(on() and (RangeBands.working and "on"
			or "on, stopped (neither proximity nor group distance)") or "off",
			(Compat.Capability("ranges")), Range.InCombat() and "refused" or "allowed"),
		("questions: spell %d, item %d, interact %d%s%s"):format(n.spell, n.item, n.interact,
			bookReason and (" · spell book " .. bookReason) or "", dirty and " · to be built again" or ""),
		"ranges (yd): " .. (#ranges > 0 and table.concat(ranges, ", ") or "none"),
		"target: " .. target,
	}
	for _, source in ipairs(SOURCES) do
		local parts = {}
		for i, kind in ipairs(KINDS) do parts[i] = kind .. " " .. stats.answers[source][kind] end
		lines[#lines + 1] = source .. " answers: " .. table.concat(parts, ", ")
	end
	lines[#lines + 1] = ("bands %d (unknown %d) · events %d · rebuilds %d · changes %d"):format(stats.bands, stats.unknown,
		stats.events, stats.rebuilds, stats.changes)
	return lines
end

if ns.addon then ns.addon.RangeBands = RangeBands end
