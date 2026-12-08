-- Data/CallIcons.lua (SPEC-10 §16.1-§16.7, §16.11, §16.12; CI-01 to CI-11; ADR 0027; M18.4): the loose mobs of the
-- plates and the call icon chosen from each mob's GUID. The stable value against the fixed GUIDs of §16.3; the collision
-- rule of §16.5 (Q101) with every order of five mobs and two simulated clients with different plates; every reason of
-- §16.7 (Q103, Q108); the HOLD and the release at once to a tank, at the end of the combat and with a plate reused; the
-- Bus carries tokens only (CI-06); the switch off as in v0.17.0 (CI-09). The GUIDs are invented (ADR 0013).

local function CI() return Mock.ns.CallIcons end
local function PT() return Mock.ns.PlateThreat end
local function icon(token) return CI().Of(token) end
local function why(token) return PT().slots[tonumber(token:match("%d+"))].callWhy end

-- The glossary's indexes of the examples (Q102 order): 2 Wave, 3 Leaf, 4 Bolt, 9 Tower, 10 Horn, 12 Snow.
local WAVE, LEAF, BOLT, TOWER, HORN, SNOW = 2, 3, 4, 9, 10, 12

-- The mobs of the example of §16.5.
local GUID = {
	a = "Creature-0-4372-0-7-1234-0000A1B2C0",   -- 16645, prefers Wave
	b = "Creature-0-4372-0-7-1235-0000A1B2C5",   -- 22597, prefers Wave
	c = "Creature-0-4372-0-7-1234-0000A1B2C3",   -- 7112, prefers Tower
	d = "Vehicle-0-4372-0-7-2001-00002F00E1",    -- 58736, prefers Tower
	e = "Creature-0-4372-0-7-1234-0000A1B2C4",   -- 47615, prefers Snow
}

local function on(M)
	M.features = { plates = true, platethreat = true, callicons = true, multitarget = false, recording = false }
end

-- The CALL_ICONS_CHANGED events, each as its argument (or "all").
local function record()
	local got = {}
	Mock.ns.Bus.On("CALL_ICONS_CHANGED", function(unit, extra)
		got[#got + 1] = unit or "all"
		if extra ~= nil then got.extra = true end
	end)
	return got
end

local function count(list, value)
	local n = 0
	for _, v in ipairs(list) do if v == value then n = n + 1 end end
	return n
end

-- A pull: the boss is the target (the monitored mob, held by the tank, plate 1 unless `noBossPlate`); `adds` are keys of
-- GUID (or { key, guid }). def.party, def.player as Fight.new.
local function newPull(def)
	local mobs = { { key = "boss", tokens = { "target" } } }
	for _, add in ipairs(def.adds or {}) do
		if type(add) == "table" then
			mobs[#mobs + 1] = { key = add[1], guid = add[2] }
		else
			mobs[#mobs + 1] = { key = add, guid = GUID[add] }
		end
	end
	local pull = Fight.new{
		player = def.player or { class = "MAGE", role = "DAMAGER", ranged = true },
		party = def.party or {
			{ key = "tank", role = "TANK" },
			{ key = "healer", class = "PRIEST", role = "HEALER" },
		},
		mobs = mobs,
	}
	pull:start()
	for _, mob in ipairs(pull.mobs) do pull:threat(mob, "tank", 1000):threat(mob, "player", 500) end
	return pull
end

-- The adds on the plates nameplate2.. in the order of `keys` (the boss on nameplate1).
local function show(keys, first)
	Mock.plates.Show("nameplate1", "boss")
	for i, key in ipairs(keys) do Mock.plates.Show("nameplate" .. ((first or 2) + i - 1), type(key) == "table" and key[1] or key) end
end

-- The player takes each mob of `keys` from the tank (the player is not a tank: each is loose).
local function takeAll(pull, keys)
	for _, key in ipairs(keys) do pull:aggro(key, "player") end
	Mock.Advance(1)
end

-- The icon of each add by its key: { a = 2, ... } (plate i + 1 holds keys[i]).
local function iconsByKey(keys, first)
	local got = {}
	for i, key in ipairs(keys) do got[key] = icon("nameplate" .. ((first or 2) + i - 1)) end
	return got
end

describe("the stable value of a mob (SPEC-10 §16.3)", function()
	before_boot(on)

	it("gives the test vectors of §16.3, with the preferred icon of n = 12", function()
		local V, P = CI().Value, CI().Prefer
		local cases = {
			{ "Creature-0-4372-0-7-1234-0000A1B2C3", 7112, TOWER },
			{ "Creature-0-4372-0-7-1234-0000a1b2c3", 7112, TOWER },
			{ "Creature-0-4372-0-7-1234-0000A1B2C4", 47615, SNOW },
			{ "Creature-0-4372-0-7-1235-0000A1B2C5", 22597, WAVE },
			{ "Creature-0-4372-0-7-1234-0000A1B2C0", 16645, WAVE },
			{ "Vehicle-0-4372-0-7-2001-00002F00E1", 58736, TOWER },
			{ "Creature-0-4372-0-7-1234-1", 40503, BOLT },
			{ "Creature-0-4372-0-7-1234-FFFFFFFFFFFFFFFF", 9698, LEAF },
		}
		for _, case in ipairs(cases) do
			local value, reason = V(case[1])
			eq(value, case[2], case[1])
			isNil(reason, case[1])
			eq(P(value, 12), case[3], case[1])
		end
		eq(CI().PRIME, 65521)
		eq(CI().MIX, 40503)
		eq(#CI().ORDER, 12)
	end)

	it("gives no value and the reason for what is not a creature's readable GUID", function()
		local V = CI().Value
		local function reason(guid) local v, w = V(guid) isNil(v) return w end
		eq(reason("Player-4372-0ABC1234"), "not-creature")
		eq(reason("Pet-0-4372-0-7-1234-0000A1B2C3"), "not-creature")
		eq(reason("Creature-0-4372-0-7-1234"), "not-creature", "six fields")
		eq(reason("Creature-0-4372-0-7-1234-0000A1B2C3-9"), "not-creature", "eight fields")
		eq(reason("CreatureX-0-4372-0-7-1234-0000A1B2C3"), "not-creature")
		eq(reason("Creature-0-4372-0-7-1234-0000A1B2G3"), "form", "a G")
		eq(reason("Creature-0-4372-0-7-1234-"), "form", "empty")
		eq(reason("Creature-0-4372-0-7-1234-10000000000000000"), "form", "17 digits")
		eq(reason(nil), "no-identity")
		eq(reason(1234), "no-identity")
		eq(reason(Mock.Secret("string")), "no-identity", "a secret GUID is never touched past IsSecret")
	end)

	it("reads a mob key as its GUID, and nothing else as one", function()
		local K = CI().KeyValue
		eq(K("mob:" .. GUID.c), 7112)
		local v, w = K("unit:" .. GUID.c)
		isNil(v)
		eq(w, "no-identity")
		v, w = K(GUID.c)
		isNil(v)
		eq(w, "no-identity", "a bare GUID is not a key")
	end)

	it("uses only the spawn: two copies of one creature differ, the npc number does not count", function()
		local V = CI().Value
		eq(V("Creature-0-4372-0-7-1234-0000A1B2C3"), V("Creature-0-1-0-1-99-0000A1B2C3"))
		truthy(V("Creature-0-4372-0-7-1234-0000A1B2C3") ~= V("Creature-0-4372-0-7-1234-0000A1B2C4"))
	end)
end)

describe("the collision rule (SPEC-10 §16.5, Q101, Q107)", function()
	before_boot(on)

	local function mob(key) return { value = CI().Value(GUID[key]), key = "mob:" .. GUID[key] } end

	it("gives the example of §16.5: C Tower, A Wave, then B Leaf and D Horn", function()
		local set = { mob("a"), mob("b"), mob("c"), mob("d") }
		local result, second, full = CI().Assign(set, 12)
		eq(result[1], WAVE)
		eq(result[2], LEAF)
		eq(result[3], TOWER)
		eq(result[4], HORN)
		eq(second, 2, "B and D took the first free one after their preferred")
		eq(full, 0)
	end)

	it("gives the second client, who does not see A, B Wave, C Tower, D Horn", function()
		local result = CI().Assign({ mob("b"), mob("c"), mob("d") }, 12)
		eq(result[1], WAVE)
		eq(result[2], TOWER)
		eq(result[3], HORN)
	end)

	it("gives the same icons to the same five mobs in every one of their 120 orders", function()
		local names = { "a", "b", "c", "d", "e" }
		local expected = {}
		local base = {}
		for i, k in ipairs(names) do base[i] = mob(k) end
		local first = CI().Assign(base, 12)
		for i, k in ipairs(names) do expected[k] = first[i] end
		eq(expected.e, SNOW)
		local seen = 0
		local function permute(list, n)
			if n <= 1 then
				local set = {}
				for i, k in ipairs(list) do set[i] = mob(k) end
				local result = CI().Assign(set, 12)
				for i, k in ipairs(list) do eq(result[i], expected[k], table.concat(list, "")) end
				seen = seen + 1
				return
			end
			for i = 1, n do
				list[i], list[n] = list[n], list[i]
				permute(list, n - 1)
				list[i], list[n] = list[n], list[i]
			end
		end
		permute({ "a", "b", "c", "d", "e" }, 5)
		eq(seen, 120)
	end)

	it("breaks a tie of values by the key's bytes, never two mobs with one icon", function()
		local x = { value = 100, key = "mob:Creature-0-1-0-1-5-00B" }
		local y = { value = 100, key = "mob:Creature-0-1-0-1-5-00A" }
		local r1 = CI().Assign({ x, y }, 12)
		local r2 = CI().Assign({ y, x }, 12)
		eq(r1[2], 100 % 12 + 1, "the lower key keeps the preferred")
		eq(r1[1], 100 % 12 + 2)
		eq(r2[1], r1[2])
		eq(r2[2], r1[1])
		truthy(CI().BytesBefore("ab", "abc"))
		falsy(CI().BytesBefore("abc", "ab"))
		falsy(CI().BytesBefore("b", "B"), "bytes, not the locale's collation")
	end)

	it("wraps around the glossary and leaves the mobs past n without an icon (`full`)", function()
		local set = {}
		for i = 1, 4 do set[i] = { value = 2, key = "mob:k" .. i } end   -- all prefer 3 of 3
		local result, second, full = CI().Assign(set, 3)
		eq(result[1], 3)
		eq(result[2], 1, "the first free one after the last is the first")
		eq(result[3], 2)
		eq(result[4], false)
		eq(second, 2)
		eq(full, 1)
	end)

	it("never takes a first-pass icon in the second pass", function()
		-- p prefers 2 (value 1), q prefers 2 too and is later, r prefers 3 (value 2): q must not take 3 from r
		local result = CI().Assign({ { value = 1, key = "p" }, { value = 13, key = "q" }, { value = 2, key = "r" } }, 12)
		eq(result[1], 2)
		eq(result[3], 3)
		eq(result[2], 4)
	end)
end)

describe("the loose mobs of the plates (SPEC-10 §16.2 part 10, §16.6, Q100)", function()
	before_boot(on)

	it("gives each mob a non tank took an icon, the same on every client, in any order of events", function()
		local got = record()
		local keys = { "a", "b", "c", "d" }
		local pull = newPull{ adds = keys }
		show(keys)
		Mock.Advance(1)
		eq(CI().Count(), 0, "the tank holds every mob: no icon")
		falsy(icon("nameplate1"))
		takeAll(pull, { "d", "c", "b", "a" })
		local icons = iconsByKey(keys)
		eq(icons.a, WAVE)
		eq(icons.b, LEAF)
		eq(icons.c, TOWER)
		eq(icons.d, HORN)
		eq(CI().Count(), 4)
		falsy(icon("nameplate1"), "the boss stays with the tank")
		for _, unit in ipairs(got) do truthy(unit == "all" or unit:find("^nameplate%d+$"), tostring(unit)) end
		falsy(got.extra, "a token only: never a key, a value or a name (CI-06)")
	end)

	it("gives the same icons to another client that saw the mobs on other plates and in another order", function()
		local keys = { "d", "b", "a", "c" }
		local pull = newPull{ adds = keys }
		show(keys, 5)
		Mock.Advance(1)
		takeAll(pull, { "a", "b" })
		takeAll(pull, { "c", "d" })
		local icons = iconsByKey(keys, 5)
		eq(icons.a, WAVE)
		eq(icons.b, LEAF)
		eq(icons.c, TOWER)
		eq(icons.d, HORN)
	end)

	it("gives a client without A's plate B Wave (Q101), and moves B when A comes (Q107, counted)", function()
		local keys = { "b", "c", "d" }
		local pull = newPull{ adds = { "a", "b", "c", "d" } }
		show(keys)
		Mock.Advance(1)
		takeAll(pull, { "a", "b", "c", "d" })
		local icons = iconsByKey(keys)
		eq(icons.b, WAVE)
		eq(icons.c, TOWER)
		eq(icons.d, HORN)
		local got = record()
		Mock.plates.Show("nameplate9", "a")
		Mock.Advance(1)
		eq(icon("nameplate9"), WAVE)
		eq(icon("nameplate2"), LEAF, "B moved")
		eq(CI().stats.moved, 1)
		truthy(count(got, "nameplate2") >= 1)
		truthy(count(got, "nameplate9") >= 1)
		truthy(CI().DebugLine():find("collisions 2 · moved 1", 1, true), CI().DebugLine())
	end)

	it("gives the monitored mob an icon when its holder, read by the monitor, is a non tank", function()
		local pull = newPull{ adds = {} }
		show({})
		Mock.Advance(1)
		falsy(icon("nameplate1"))
		pull:threat("boss", "healer", 3000):aggro("boss", "healer")
		Mock.Advance(1)
		eq(PT().slots[1].source, "monitor")
		truthy(icon("nameplate1"), "the healer holds it: loose for everyone (the badge does not count)")
		eq(CI().ForKey(Mock.ns.TargetTracker.mobKey), icon("nameplate1"))
		falsy(CI().ForKey("mob:nothing"))
	end)
end)

describe("the release (SPEC-10 §16.6, CI-05)", function()
	before_boot(on)

	it("takes the icon away at once when a tank takes the mob back", function()
		local keys = { "c" }
		local pull = newPull{ adds = keys }
		show(keys)
		pull:threat("boss", "healer", 3000):aggro("boss", "healer")
		takeAll(pull, keys)
		truthy(icon("nameplate1"))
		eq(icon("nameplate2"), TOWER)
		local got = record()
		pull:taunt("boss", "tank")
		Mock.Advance(0.5)
		falsy(icon("nameplate1"), "no wait for a tank")
		falsy(why("nameplate1"), "a tank holds it: no reason")
		eq(icon("nameplate2"), TOWER, "the other stays")
		eq(count(got, "nameplate1"), 1)
		eq(count(got, "nameplate2"), 0)
	end)

	it("keeps the icon of a mob read by the player alone HOLD seconds after the player lost it (no holder known)", function()
		local keys = { "a" }
		local pull = newPull{ adds = keys }
		show(keys)
		Mock.Advance(1)
		takeAll(pull, keys)
		eq(icon("nameplate2"), WAVE)
		pull:taunt("a", "tank")
		Mock.Advance(1)
		falsy(PT().slots[2].holderKnown, "the own read knows only that the player no longer holds it")
		eq(icon("nameplate2"), WAVE)
		Mock.Advance(1.5)
		falsy(icon("nameplate2"))
		eq(why("nameplate2"), "holder-unknown")
	end)

	it("takes every icon away at the end of the combat, with CALL_ICONS_CHANGED(nil)", function()
		local keys = { "a", "c" }
		local pull = newPull{ adds = keys }
		show(keys)
		Mock.Advance(1)
		takeAll(pull, keys)
		eq(CI().Count(), 2)
		local got = record()
		pull:stop()
		Mock.Advance(0.5)
		eq(count(got, "all"), 1)
		eq(CI().Count(), 0)
		falsy(PT().slots[2].callIcon)
		falsy(PT().slots[3].callIcon)
		eq(CI().DebugLine(), "call icons: idle (not in combat)")
	end)

	it("takes the icon away when its plate goes, and from a plate reused for another mob", function()
		local pull = newPull{ adds = { "a", "c", "e" } }
		show({ "a", "c" })
		Mock.Advance(1)
		takeAll(pull, { "a", "c", "e" })
		eq(icon("nameplate2"), WAVE)
		local got = record()
		Mock.plates.Hide("nameplate2")
		falsy(PT().slots[2].callIcon, "at once")
		eq(count(got, "nameplate2"), 1)
		Mock.plates.Show("nameplate2", "e")   -- the same token, another mob
		Mock.Advance(0.5)
		eq(icon("nameplate2"), SNOW, "the new mob's own icon")
		eq(icon("nameplate3"), TOWER)
	end)

	it("keeps the icon HOLD seconds when the holder becomes unknown, then `holder-unknown`", function()
		local pull = newPull{ adds = { "c" } }
		show({ "c" })
		pull:threat("boss", "healer", 3000):aggro("boss", "healer")
		Mock.Advance(1)
		local boss = icon("nameplate1")
		truthy(boss)
		pull:token("target", "c")   -- the monitor moves to C: the boss's plate reads itself, the healer is not known
		Mock.Advance(1)
		eq(PT().slots[1].source, "own")
		falsy(PT().slots[1].holderKnown)
		eq(icon("nameplate1"), boss, "kept within HOLD")
		Mock.Advance(1.5)
		falsy(icon("nameplate1"), "gone after HOLD")
		eq(why("nameplate1"), "holder-unknown")
	end)
end)

describe("the unknown cases: no icon and a counted reason (SPEC-10 §16.7, Q103, Q108)", function()
	before_boot(on)

	it("no-identity: a secret or nil GUID, or a plate keyed only by comparison", function()
		Mock.secrets.Set{ identity = function(unit) return unit == "nameplate2" end }
		local pull = newPull{ adds = { "a", { "n" }, "c" } }
		Mock.units.Get("n").guid = false   -- UnitGUID answers nil
		show({ "a", "n", "c" })
		Mock.Advance(1)
		takeAll(pull, { "a", "n", "c" })
		falsy(icon("nameplate2"))
		eq(why("nameplate2"), "no-identity", "secret")
		falsy(icon("nameplate3"))
		eq(why("nameplate3"), "no-identity", "nil")
		eq(icon("nameplate4"), TOWER)
		truthy(CI().DebugLine():find("no identity 2", 1, true), CI().DebugLine())
	end)

	it("no-identity for the monitored mob recognised only with UnitIsUnit", function()
		Mock.secrets.Set{ identity = function(unit) return unit:find("^nameplate") ~= nil end }
		local pull = newPull{ adds = {} }
		show({})
		pull:threat("boss", "healer", 3000):aggro("boss", "healer")
		Mock.Advance(1)
		eq(PT().slots[1].keyed, "compare")
		falsy(icon("nameplate1"))
		eq(why("nameplate1"), "no-identity")
	end)

	it("not-creature and form: a readable GUID of another shape", function()
		local pull = newPull{ adds = { { "p", "Player-4372-0ABC1234" }, { "g", "Creature-0-4372-0-7-1234-0000A1B2G3" } } }
		show({ "p", "g" })
		Mock.Advance(1)
		takeAll(pull, { "p", "g" })
		falsy(icon("nameplate2"))
		eq(why("nameplate2"), "not-creature")
		falsy(icon("nameplate3"))
		eq(why("nameplate3"), "form")
	end)

	it("holder-unknown: a mob held by another unit that the player's own read cannot name", function()
		local pull = newPull{ adds = { "a" } }
		show({ "a" })
		pull:threat("a", "healer", 3000):aggro("a", "healer")
		Mock.Advance(1)
		eq(PT().slots[2].source, "own")
		falsy(icon("nameplate2"))
		eq(why("nameplate2"), "holder-unknown")
	end)

	it("no-tank: no designated tank, a known holder that is not the player", function()
		local pull = newPull{ adds = { "a" }, party = { { key = "tank", role = "NONE" },
			{ key = "healer", class = "PRIEST", role = "NONE" } } }
		show({ "a" })
		pull:threat("boss", "healer", 3000):aggro("boss", "healer")
		pull:aggro("a", "player")
		Mock.Advance(1)
		eq(PT().designated, 0)
		falsy(icon("nameplate1"))
		eq(why("nameplate1"), "no-tank")
		falsy(icon("nameplate2"))
		falsy(why("nameplate2"), "the player holding it in a group without roles: not counted")
		eq(CI().Count(), 0)
	end)

	it("pet: a mob held by the player's pet has no icon, not even for its owner (Q108)", function()
		Mock.units.Add("wolf", { name = "Wolf", isPlayer = false })
		Mock.units.SetToken("pet", "wolf")
		local pull = newPull{ adds = {}, player = { class = "HUNTER", role = "DAMAGER", ranged = true } }
		show({})
		pull:threat("boss", "wolf", 3000):aggro("boss", "wolf")
		Mock.Advance(1)
		eq(PT().slots[1].source, "monitor")
		truthy(PT().slots[1].holderPet)
		falsy(icon("nameplate1"))
		eq(why("nameplate1"), "pet")
	end)

	it("full: thirteen loose mobs and twelve icons", function()
		local adds = {}
		for i = 1, 13 do adds[i] = { "m" .. i, ("Creature-0-4372-0-7-1234-%010X"):format(0xA000 + i) } end
		local pull = newPull{ adds = adds }
		show(adds)
		Mock.Advance(1)
		local keys = {}
		for i = 1, 13 do keys[i] = adds[i][1] end
		takeAll(pull, keys)
		eq(CI().Count(), 12)
		local seen, fulls = {}, 0
		for i = 2, 14 do
			local index = icon("nameplate" .. i)
			if index then
				falsy(seen[index], "two loose mobs never share an icon (CI-04)")
				seen[index] = true
			else
				eq(why("nameplate" .. i), "full")
				fulls = fulls + 1
			end
		end
		eq(fulls, 1)
		truthy(CI().DebugLine():find("loose 13 · icons 12", 1, true), CI().DebugLine())
	end)
end)

describe("why there is no icon at all, for the card (SPEC-10 §16.10, M18.6)", function()
	before_boot(on)

	local function noRoles()
		local pull = newPull{ adds = { "a" }, party = { { key = "tank", role = "NONE" },
			{ key = "healer", class = "PRIEST", role = "NONE" } } }
		show({ "a" })
		pull:threat("boss", "healer", 3000):aggro("boss", "healer")
		Mock.Advance(1)
		return pull
	end

	local function changes()
		local n = { 0 }
		Mock.ns.Bus.On("CALL_ICONS_WHY_CHANGED", function() n[1] = n[1] + 1 end)
		return n
	end

	it("no-tank is told once and kept after the fight", function()
		local n = changes()
		local pull = noRoles()
		eq(CI().Why(), "no-tank")
		Mock.Advance(2)
		eq(n[1], 1)
		pull:stop()
		Mock.Advance(1)
		eq(CI().Why(), "no-tank")
		eq(n[1], 1)
	end)

	it("the next fight starts again, without the reason of the one before", function()
		local pull = noRoles()
		pull:stop()
		Mock.Advance(1)
		eq(CI().Why(), "no-tank")
		-- in the next fight the player holds both mobs, which without roles is no reason to count
		pull:start()
		for _, mob in ipairs({ "boss", "a" }) do pull:threat(mob, "player", 500):aggro(mob, "player") end
		Mock.Advance(1)
		falsy(CI().Why())
	end)

	it("no-identity when the game hides the mobs' GUIDs", function()
		Mock.secrets.Set{ identity = function(unit) return unit:find("^nameplate") ~= nil end }
		local pull = newPull{ adds = {} }
		show({})
		pull:threat("boss", "healer", 3000):aggro("boss", "healer")
		Mock.Advance(1)
		eq(CI().Why(), "no-identity")
	end)

	it("nothing to say while a tank holds everything", function()
		newPull{ adds = { "a" } }
		show({ "a" })
		Mock.Advance(1)
		falsy(CI().Why())
	end)

	it("nothing to say with both settings off", function()
		noRoles()
		truthy(Mock.ns.Config:Set("account.settings.plates.callIcons", false))
		eq(CI().Why(), "no-tank", "the window still wants the icons")
		truthy(Mock.ns.Config:Set("account.settings.plates.callIconsWindow", false))
		falsy(CI().Why())
	end)
end)

describe("/atw debug (SPEC-10 §16.11)", function()
	before_boot(on)

	it("has a line in the Nameplates section, with counts and fixed words only", function()
		local keys = { "a", "c" }
		local pull = newPull{ adds = keys }
		show(keys)
		Mock.Advance(1)
		takeAll(pull, keys)
		local line = CI().DebugLine()
		eq(line, "call icons: on · loose 2 · icons 2 · collisions 0 · moved 0 · none: no identity 0, holder unknown 0, "
			.. "no tank 0, pet 0, full 0, not creature 0, form 0")
		local report = Mock.ns.Diagnostics.Report()
		truthy(report:find(line, 1, true))
		falsy(report:find("A1B2C", 1, true), "never a GUID (CI-06)")
	end)

	it("says off (settings) when both settings are off, and gives every icon back", function()
		local keys = { "a" }
		local pull = newPull{ adds = keys }
		show(keys)
		Mock.Advance(1)
		takeAll(pull, keys)
		eq(CI().Count(), 1)
		local got = record()
		-- the keys arrive with M18.6 (SPEC-10 §16.10): absent is on; here they are written as M18.6 will save them
		local plates = Mock.ns.Config.db.account.settings.plates
		local function set(key, value)
			plates[key] = value
			Mock.ns.Bus.Emit("CONFIG_CHANGED", "account.settings.plates." .. key)
		end
		set("callIcons", false)
		eq(CI().Count(), 1, "the window may still show them")
		set("callIconsWindow", false)
		eq(CI().Count(), 0)
		eq(count(got, "all"), 1)
		eq(CI().DebugLine(), "call icons: off (settings)")
		set("callIcons", true)
		Mock.Advance(1)
		eq(CI().Count(), 1, "back at the next pass")
	end)
end)

describe("the switch off (SPEC-10 CI-09)", function()
	before_boot(function(M)
		M.features = { plates = true, platethreat = true, callicons = false, multitarget = false, recording = false }
	end)

	it("is v0.17.0: nothing computed, no icon, no event, the debug line says so", function()
		local got = record()
		local keys = { "a", "c" }
		local pull = newPull{ adds = keys }
		show(keys)
		Mock.Advance(1)
		takeAll(pull, keys)
		falsy(CI().on)
		eq(#got, 0)
		eq(CI().stats.updates, 0)
		falsy(icon("nameplate2"))
		falsy(PT().slots[2].callIcon)
		falsy(PT().slots[2].callWhy)
		falsy(CI().ForKey("mob:" .. GUID.a))
		eq(CI().DebugLine(), "call icons: off (switch)")
	end)
end)
