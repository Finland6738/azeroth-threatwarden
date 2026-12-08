-- CallIcons: the call icons of the loose mobs (SPEC-10 §16; M18; ADR 0027). Lua 5.1. Threatwarden's own. No frame.
--
-- M18.3 wrote the glossary's order; M18.4 the choice of the icon (below the order). An icon is its id here and its INDEX in
-- ORDER (what travels between the parts of the addon). Everything else is found from the id: the word the group says
-- is the locale key CALL_ICON_<ID IN CAPITALS> of Locales/ (no name is written anywhere else), the shape is the cell
-- <id> of Assets.callIcons (UI/Assets.lua), the colour is the token call-<id> of UI/Theme.lua.
--
-- THE ORDER IS A PACT BETWEEN CLIENTS (SPEC-10 §16.4): two players whose copies of the addon differ in it, or in the
-- number of icons, see different icons on the same mobs. It changes only with a new version, written in the changelog
-- and the manual; no setting changes it. The proposed answer to SPEC-09 Q102.
local ADDON_NAME, ns = ...
ns = ns or {}

local CallIcons = {}
ns.CallIcons = CallIcons
if ns.addon then ns.addon.CallIcons = CallIcons end   -- also reachable from tests

CallIcons.ORDER = { "flame", "wave", "leaf", "bolt", "bell", "key", "feather", "hammer", "tower", "horn", "rose",
	"snow" }

---------------------------------------------------------------------------------------------------------------------
-- The choice (M18.4, SPEC-10 §16.1-§16.7, §16.11, §16.12; CI-01 to CI-11; ADR 0001, 0003, 0027)
---------------------------------------------------------------------------------------------------------------------
-- Every client chooses alone, with no message (CI-01): a pure function of the GUIDs of the loose mobs it knows and of
-- ORDER. A mob is LOOSE (Q100, Q103) when it is engaged (a live enemy plate of Data/PlateThreat.lua with a source, the
-- player in combat), the unit that holds it is known and is not a designated tank, at least one designated tank is
-- among the watched units, and it is not the player's pet (Q108). The player's badge does not count.
--
-- Nothing is read here (CI-08): the mob's key ("mob:" .. GUID, made by PlateThreat at PLATE_ADDED), the holder and its
-- role are PlateThreat's. Per plate, four fields of PlateThreat's reused slot, written only here (§16.12):
--   callValue   the mob's stable value (Value: 0-65520), or false (no identity)
--   callIcon    the index of its icon in ORDER, or false
--   callWhy     why a plate in combat has no icon (REASONS), or false (a tank holds it, not on the list, not read yet)
--   callSince   when the holder of a mob with an icon became unknown (the HOLD), 0 otherwise
-- The key a value was computed for is kept in this file's own array (in memory only, never shown).
--
-- An icon stays while its mob stays loose; it moves only by the collision rule (Q101, Q107: counted `moved`). It goes at
-- once when a tank holds the mob, the plate goes or changes mob, the mob leaves the fight, the designated tanks become
-- zero, at COMBAT_ENDED, or the switch or the settings go off; HOLD seconds after its holder became unknown.
--
-- Bus: CALL_ICONS_CHANGED(unit) when a plate's icon is given, changed or taken back; CALL_ICONS_CHANGED(nil) for all
-- of them. Plate tokens and glossary indexes only (CI-06): never a GUID, a key, a stable value or a name.
local Compat = ns.Compat
local type, byte = type, string.byte

CallIcons.PRIME = 65521   -- part of the pact between clients (§16.3): changing it changes every mob's icon
CallIcons.MIX = 40503     -- the fixed mix of the value (§16.3), same pact
CallIcons.HOLD = 2        -- seconds an icon stays after its holder became unknown (§16.6)
CallIcons.PLATES = 40
-- Why a plate in combat has no icon (§16.7), in the order of /atw debug.
CallIcons.REASONS = { "no-identity", "holder-unknown", "no-tank", "pet", "full", "not-creature", "form" }
local PRIME, MIX = CallIcons.PRIME, CallIcons.MIX

CallIcons.on = false       -- enabled: the switch was on at PLAYER_LOGIN, the listeners are there
CallIcons.dirty = false    -- PlateThreat marked a change: choose again at its next Update
CallIcons.showing = true   -- settings.plates.callIcons or settings.plates.callIconsWindow is on
-- Counters for /atw debug (numbers only, CI-06).
CallIcons.stats = { updates = 0, given = 0, released = 0, moved = 0, emitted = 0 }
local stats = CallIcons.stats

---------------------------------------------------------------------------------------------------------------------
-- The stable value of a mob (§16.3): bytes only, no substring, nothing allocated
---------------------------------------------------------------------------------------------------------------------
local DASH = 45
local CREATURE, VEHICLE = "Creature", "Vehicle"

-- Does the field of `s` starting at `i` hold exactly `word`?
local function fieldIs(s, i, word)
	local w = #word
	for k = 1, w do
		if byte(s, i + k - 1) ~= byte(word, k) then return false end
	end
	return byte(s, i + w) == DASH
end

-- The value of the GUID that starts at byte `i` of `s` (a plain, not secret string), or nil and the reason.
local function valueAt(s, i)
	if not (fieldIs(s, i, CREATURE) or fieldIs(s, i, VEHICLE)) then return nil, "not-creature" end
	local n, dashes, spawn = #s, 0, 0
	for k = i, n do
		if byte(s, k) == DASH then
			dashes = dashes + 1
			if dashes == 6 then spawn = k + 1 end
		end
	end
	if dashes ~= 6 then return nil, "not-creature" end   -- seven fields: <kind>-0-<server>-<instance>-<zone>-<npc>-<spawn>
	local digits = n - spawn + 1
	if digits < 1 or digits > 16 then return nil, "form" end
	local h = 0
	for k = spawn, n do
		local c, d = byte(s, k), nil
		if c >= 48 and c <= 57 then
			d = c - 48
		elseif c >= 65 and c <= 70 then
			d = c - 55
		elseif c >= 97 and c <= 102 then
			d = c - 87
		else
			return nil, "form"
		end
		h = (h * 16 + d) % PRIME   -- never above 2^21: exact with the numbers of Lua 5.1
	end
	return (h * MIX) % PRIME
end

-- CallIcons.Value(guid) -> value (0-65520), or nil and "no-identity", "not-creature" or "form" (§16.3). A secret value
-- is never touched past Compat.IsSecret.
function CallIcons.Value(guid)
	if Compat.IsSecret(guid) or type(guid) ~= "string" then return nil, "no-identity" end
	return valueAt(guid, 1)
end

-- The value of a mob key ("mob:" .. GUID), the same as Value of its GUID; nil and "no-identity" for any other key.
local M_, O_, B_, COLON = 109, 111, 98, 58
function CallIcons.KeyValue(key)
	if Compat.IsSecret(key) or type(key) ~= "string" then return nil, "no-identity" end
	if byte(key, 1) ~= M_ or byte(key, 2) ~= O_ or byte(key, 3) ~= B_ or byte(key, 4) ~= COLON then
		return nil, "no-identity"
	end
	return valueAt(key, 5)
end

-- The preferred icon of a value with n icons in the glossary.
function CallIcons.Prefer(value, n)
	return value % n + 1
end

---------------------------------------------------------------------------------------------------------------------
-- The collision rule (§16.5, Q101): a total order, then two passes
---------------------------------------------------------------------------------------------------------------------
-- Is string a before string b byte by byte (never `<` on strings: it follows the locale's collation)?
local function bytesBefore(a, b)
	local na, nb = #a, #b
	local n = na < nb and na or nb
	for k = 1, n do
		local x, y = byte(a, k), byte(b, k)
		if x ~= y then return x < y end
	end
	return na < nb
end
CallIcons.BytesBefore = bytesBefore

local function earlier(vals, keys, a, b)
	local va, vb = vals[a], vals[b]
	if va ~= vb then return va < vb end
	return bytesBefore(keys[a], keys[b])
end

-- The mobs 1..c (vals[j], keys[j]) get out[j] = an index of 1..n or false. `ord` and `taken` are scratch arrays.
-- Returns how many took an icon in the second pass (the collisions) and how many have none (`full`).
local function assignInto(c, vals, keys, out, ord, taken, n)
	for j = 1, c do   -- insertion sort: by value, then by the key's bytes
		local k = j - 1
		while k >= 1 and earlier(vals, keys, j, ord[k]) do
			ord[k + 1] = ord[k]
			k = k - 1
		end
		ord[k + 1] = j
		out[j] = false
	end
	for x = 1, n do taken[x] = false end
	for r = 1, c do   -- first pass: the preferred icon if it is free
		local j = ord[r]
		local p = vals[j] % n + 1
		if not taken[p] then
			taken[p], out[j] = true, p
		end
	end
	local second, full = 0, 0
	for r = 1, c do   -- second pass: the first free one after the preferred, in the glossary's order, cyclically
		local j = ord[r]
		if not out[j] then
			local p = vals[j] % n + 1
			for step = 1, n - 1 do
				local q = (p - 1 + step) % n + 1
				if not taken[q] then
					taken[q], out[j] = true, q
					second = second + 1
					break
				end
			end
			if not out[j] then full = full + 1 end
		end
	end
	return second, full
end

-- CallIcons.Assign(set, n) -> result, collisions, full. Pure: `set` is a list of { value = v, key = "mob:..." }; result[j]
-- is the index of set[j]'s icon in 1..n, or false. The same set gives the same icons in any order (§16.5).
function CallIcons.Assign(set, n)
	local vals, keys, out, ord, taken = {}, {}, {}, {}, {}
	for j = 1, #set do vals[j], keys[j] = set[j].value, set[j].key end
	local second, full = assignInto(#set, vals, keys, out, ord, taken, n)
	return out, second, full
end

---------------------------------------------------------------------------------------------------------------------
-- The loose mobs of the plates, kept up to date by PlateThreat's signal
---------------------------------------------------------------------------------------------------------------------
-- The reused arrays of the choice (made once at PLAYER_LOGIN: nothing is allocated afterwards, ARC-06).
local vals, keys, who, out, ord, taken, prev, keyOf, idWhy = {}, {}, {}, {}, {}, {}, {}, {}, {}
local loose, given, collisions, holding = 0, 0, 0, 0
local NO_KEY = 0   -- keyOf[i] before any key: never equal to a key, nor to `false` (a plate without one)

-- Why there is no icon at all, for the *Plateswarden* card (§16.10): "no-tank", "no-identity" or false. It is kept
-- after the fight, so that the card still says it when the player opens it then; the next fight starts again. Memory
-- only. `past`: the fight it was noted in is over.
local noted, past = false, false

local function note(why)
	if why == noted then return end
	noted = why
	if ns.Bus then ns.Bus.Emit("CALL_ICONS_WHY_CHANGED") end
end

function CallIcons.Why() return noted end

local function emit(unit)
	stats.emitted = stats.emitted + 1
	if ns.Bus then ns.Bus.Emit("CALL_ICONS_CHANGED", unit) end
end

local function makeArrays()
	if vals[1] ~= nil then return end
	for i = 1, CallIcons.PLATES do
		vals[i], keys[i], who[i], out[i], ord[i], prev[i], keyOf[i], idWhy[i] = 0, "", 0, false, 0, false, NO_KEY, false
	end
	for x = 1, #CallIcons.ORDER do taken[x] = false end
end

-- Every icon given back at once (COMBAT_ENDED, the threat on the plates stopping, the switch or the settings off):
-- CALL_ICONS_CHANGED(nil) when there was one.
function CallIcons.ReleaseAll()
	local PT = ns.PlateThreat
	local slots = PT and PT.slots
	local had = false
	for i = 1, CallIcons.PLATES do
		local slot = slots and slots[i]
		if slot then
			if slot.callIcon ~= false then
				had = true
				stats.released = stats.released + 1
			end
			slot.callValue, slot.callIcon, slot.callWhy, slot.callSince = false, false, false, 0
		end
		keyOf[i], idWhy[i] = NO_KEY, false
	end
	loose, given, collisions, holding = 0, 0, 0, 0
	CallIcons.dirty = true   -- the next Update chooses from scratch
	if had then emit(nil) end
end

-- One plate's icon given back at once (its plate went or is no longer an enemy, CI-05), without choosing again: the
-- others may move at the next pass or tick of PlateThreat (marked dirty), so that a plate event costs one plate.
function CallIcons.Release(slot)
	if not CallIcons.on or not slot then return end
	CallIcons.dirty = true
	if slot.callIcon ~= false then
		slot.callIcon, slot.callWhy, slot.callSince = false, false, 0
		given = given - 1
		stats.released = stats.released + 1
		emit(slot.unit)
	end
end

-- Chooses again when PlateThreat marked a change or an icon is in its HOLD; at most once per pass or tick of
-- PlateThreat (it calls this at the end of each). Tells each plate whose icon changed.
function CallIcons.Update(now)
	if not CallIcons.on or (not CallIcons.dirty and holding == 0) then return end
	local PT = ns.PlateThreat
	if not (PT and PT.active and CallIcons.showing) then
		CallIcons.ReleaseAll()
		return
	end
	CallIcons.dirty = false
	stats.updates = stats.updates + 1
	now = now or Compat.Now()
	local slots, tanks = PT.slots, PT.designated or 0
	local c = 0
	holding = 0
	local noTank, noIdentity = false, false
	for i = 1, CallIcons.PLATES do
		local slot = slots[i]
		local had = slot.callIcon
		prev[i] = had
		local why, inSet = false, false
		if slot.live and slot.source ~= "none" then
			local fresh = keyOf[i] ~= slot.mobKey
			if fresh then   -- a new mob on the plate: its value, once (§16.3), and no HOLD for the old one
				keyOf[i] = slot.mobKey
				local v, w
				if slot.keyed == "guid" then
					v, w = CallIcons.KeyValue(slot.mobKey)
				else   -- no key, or recognised only with UnitIsUnit (§15.2 point 2): no identity
					v, w = nil, "no-identity"
				end
				slot.callValue, idWhy[i] = v or false, w or false
				slot.callSince = 0
			end
			if slot.holderKnown then
				slot.callSince = 0
				if tanks == 0 then
					-- no designated tank: the holder already counts as the tank; counted only where the mob would be
					-- loose with a tank (a known holder that is not the player, §16.7)
					if not slot.holds then why = "no-tank" end
				elseif slot.holderTank then
					why = false   -- a tank holds it: no icon, no reason
				elseif slot.holderPet then
					why = "pet"   -- Q108
				elseif slot.callValue == false then
					why = idWhy[i]
				else
					inSet = true
				end
			elseif had ~= false and not fresh and slot.callValue ~= false then
				-- the holder became unknown: the icon stays HOLD seconds (§16.6)
				if slot.callSince == 0 then slot.callSince = now end
				if now - slot.callSince < CallIcons.HOLD - 1e-9 then
					inSet = true
					holding = holding + 1
				else
					slot.callSince = 0
					why = "holder-unknown"
				end
			elseif slot.state ~= false then
				why = "holder-unknown"   -- engaged, on the mob's list, but who holds it is not known here
			end
		else
			keyOf[i], idWhy[i] = NO_KEY, false
			slot.callValue, slot.callSince = false, 0
		end
		if inSet then
			c = c + 1
			vals[c], keys[c], who[c] = slot.callValue, slot.mobKey, i
			slot.callWhy = false
		else
			slot.callIcon, slot.callWhy = false, why
			if why == "no-tank" then
				noTank = true
			elseif why == "no-identity" then
				noIdentity = true
			end
		end
	end
	local full
	collisions, full = assignInto(c, vals, keys, out, ord, taken, #CallIcons.ORDER)
	loose, given = c, c - full
	local reason = noted
	if past then reason, past = false, false end
	if given > 0 then
		reason = false
	elseif noTank then
		reason = "no-tank"
	elseif noIdentity then
		reason = "no-identity"
	elseif tanks > 0 and reason == "no-tank" then
		reason = false   -- a tank is known now
	end
	note(reason)
	for j = 1, c do
		local slot = slots[who[j]]
		slot.callIcon = out[j]
		if out[j] == false then slot.callWhy = "full" end
	end
	for i = 1, CallIcons.PLATES do   -- told after every plate is written: a listener sees the whole choice
		local slot = slots[i]
		local old, new = prev[i], slot.callIcon
		if old ~= new then
			if new == false then
				stats.released = stats.released + 1
			elseif old == false then
				stats.given = stats.given + 1
			else
				stats.moved = stats.moved + 1   -- Q107: the collision rule moved it
			end
			emit(slot.unit)
		end
	end
end

---------------------------------------------------------------------------------------------------------------------
-- Reading it (the views of M18.5)
---------------------------------------------------------------------------------------------------------------------
-- The icon of a plate token: its index in ORDER, or false.
function CallIcons.Of(unit)
	if not CallIcons.on or type(unit) ~= "string" then return false end
	local PT = ns.PlateThreat
	local slot = PT and PT.Of(unit)
	return slot and slot.callIcon or false
end

-- The icon of the mob of a key (the Dungeon Focus, the monitor's header), when its plate has one: an index or false.
function CallIcons.ForKey(mobKey)
	if not CallIcons.on or not mobKey or given == 0 then return false end
	local slots = ns.PlateThreat.slots
	for i = 1, CallIcons.PLATES do
		local slot = slots[i]
		if slot.live and slot.callIcon ~= false and slot.mobKey == mobKey then return slot.callIcon end
	end
	return false
end

-- How many plates have an icon now.
function CallIcons.Count() return given end

---------------------------------------------------------------------------------------------------------------------
-- The settings, the Bus, PLAYER_LOGIN
---------------------------------------------------------------------------------------------------------------------
-- settings.plates.callIcons and settings.plates.callIconsWindow (§16.10): absent is on.
local function readSettings()
	local Config = ns.Config
	local onPlates, inWindow = nil, nil
	if Config and Config.db then
		onPlates = Config:Get("account.settings.plates.callIcons")
		inWindow = Config:Get("account.settings.plates.callIconsWindow")
	end
	CallIcons.showing = onPlates ~= false or inWindow ~= false
end

local bus = {
	COMBAT_ENDED = function()
		past = true
		CallIcons.ReleaseAll()   -- all at once: CALL_ICONS_CHANGED(nil) when there was one
	end,
	PLATE_REMOVED = function(unit)
		if type(unit) == "string" then CallIcons.Release(ns.PlateThreat.SlotOf(unit)) end
	end,
	CONFIG_CHANGED = function(path)
		if type(path) ~= "string" then return end
		if path == "account.settings" or path:find("^account%.settings%.plates") then
			local was = CallIcons.showing
			readSettings()
			if was ~= CallIcons.showing then
				if CallIcons.showing then
					CallIcons.dirty = true
					CallIcons.Update()
				else
					CallIcons.ReleaseAll()   -- nothing consumes them: every icon back (§16.10)
					note(false)
				end
			end
		end
	end,
}
CallIcons.BUS_EVENTS = { "COMBAT_ENDED", "PLATE_REMOVED", "CONFIG_CHANGED" }

-- A Bus event handed to its listener (the measures of the tests).
function CallIcons.Handle(event, ...)
	local fn = bus[event]
	if fn then fn(...) end
end

-- The views of M18.5 listen through here, so that with the switch off nothing listens (CI-09): `fn` is added to
-- CALL_ICONS_CHANGED now when the choice is on, else at Enable, before the first choice (a login in combat).
local waiting = {}
function CallIcons.Listen(fn)
	if CallIcons.on then
		ns.Bus.On("CALL_ICONS_CHANGED", fn)
	else
		waiting[#waiting + 1] = fn
	end
end

-- PLAYER_LOGIN (Core/Init.lua), after PlateThreat. Nothing with the switch off (CI-09): no listener, no array.
function CallIcons.Enable()
	local Features, PT = ns.Features, ns.PlateThreat
	if CallIcons.on or not (Features and Features.CallIcons and Features.CallIcons()) or not ns.Bus or not PT
		or not PT.enabled then
		return false
	end
	makeArrays()
	readSettings()
	CallIcons.on, CallIcons.dirty = true, true
	for _, event in ipairs(CallIcons.BUS_EVENTS) do ns.Bus.On(event, bus[event]) end
	for i = 1, #waiting do
		ns.Bus.On("CALL_ICONS_CHANGED", waiting[i])
		waiting[i] = nil
	end
	CallIcons.Update()   -- a login in combat: PlateThreat already reads
	return true
end
if ns.OnEnable then ns.OnEnable(CallIcons.Enable) end

---------------------------------------------------------------------------------------------------------------------
-- /atw debug, a line of the section *Nameplates* (§16.11): counts and fixed words only (CI-06)
---------------------------------------------------------------------------------------------------------------------
local WORDS = { ["no-identity"] = "no identity", ["holder-unknown"] = "holder unknown", ["no-tank"] = "no tank",
	pet = "pet", full = "full", ["not-creature"] = "not creature", form = "form" }

function CallIcons.DebugLine()
	local Features, PT = ns.Features, ns.PlateThreat
	if not CallIcons.on or not (Features and Features.CallIcons and Features.CallIcons()) then
		return "call icons: off (switch)"
	end
	if not PT.active then
		if PT.Gate() == "not in combat" then return "call icons: idle (not in combat)" end
		return "call icons: off (plate threat off)"
	end
	if not CallIcons.showing then return "call icons: off (settings)" end
	local counts = {}
	for _, why in ipairs(CallIcons.REASONS) do counts[why] = 0 end
	for i = 1, CallIcons.PLATES do
		local why = PT.slots[i].callWhy
		if why and counts[why] then counts[why] = counts[why] + 1 end
	end
	local parts = {}
	for k, why in ipairs(CallIcons.REASONS) do parts[k] = WORDS[why] .. " " .. counts[why] end
	return ("call icons: on · loose %d · icons %d · collisions %d · moved %d · none: %s"):format(loose, given,
		collisions, stats.moved, table.concat(parts, ", "))
end
