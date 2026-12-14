-- Data/Plates.lua (SPEC-10 §2.1, §4.1, §4.2, §6, §12; ADR 0003, 0023; M14.3): the registry of the visible nameplates.
-- Every answer of the mock client (Tests/mock/57_nameplates.lua) gives the kind of SPEC-10 §2.1 or `unknown` with its
-- reason, the classification of §6, the events of §4.2 with their PLATE_* (a token and words, never a name), the
-- sweep at the first consumer, nothing registered or read without one, the `preaggro` consumer without display events,
-- and nothing allocated after the warm-up.

local function P() return Mock.ns.Plates end

-- The Bus events of the registry, each as "EVENT arg1 arg2".
local EVENTS = { "PLATE_ADDED", "PLATE_REMOVED", "PLATE_CHANGED", "PLATE_UPDATE" }
local function record()
	local got = {}
	for _, event in ipairs(EVENTS) do
		Mock.ns.Bus.On(event, function(...)
			local parts = { event }
			for i = 1, select("#", ...) do parts[#parts + 1] = tostring((select(i, ...))) end
			got[#got + 1] = table.concat(parts, " ")
		end)
	end
	return got
end

local function clear(list) for i = #list, 1, -1 do list[i] = nil end end

-- The units of a little world: one of each kind of SPEC-10 §2.1.
local function world(M)
	M.units.Add("orc", { name = "Orc Grunt", hostile = true })
	M.units.Add("boar", { name = "Boar", hostile = true, reaction = 4 })
	M.units.Add("guard", { name = "Guard", isPlayer = false })
	M.units.Add("calm", { name = "Calm Beast", hostile = true, reaction = 5 })
	M.units.Add("rogue", { name = "Rogue", hostile = true })
	M.units.Get("rogue").isPlayer = true
	M.units.Add("wolf", { name = "Pet Wolf", hostile = true, playerControlled = true })
	M.units.Add("totem", { name = "Widget", hostile = true, widgetsOnly = true })
	M.units.Add("chest", { name = "Chest", hostile = true, gameObject = true })
	M.units.Add("taken", { name = "Tapped", hostile = true, tapDenied = true })
end

local function show(token, key, opts) return Mock.plates.Show(token, key, opts) end

-- The registry alone: the plates of UI/Plates.lua (M14.4) take the `plates` consumer at login when the switch is on;
-- these tests turn them off with their setting, so that the consumers are only the test's.
local function alone()
	Mock.ns.Config.db.account.settings.plates = { enabled = false }
	Mock.ns.PlateFrames.Refresh()
	falsy(P().Wanted("plates"))
end

describe("nothing without a consumer (SPEC-10 §4.1, NP-09)", function()
	before_boot(world)

	it("registers no game event and reads nothing while plates come and go", function()
		local got = record()
		show("nameplate1", "orc")
		show("nameplate2", "boar")
		Mock.plates.Hide("nameplate1")
		Mock.Fire("UNIT_FLAGS", "nameplate2")
		for _, event in ipairs(P().BASE_EVENTS) do falsy(P().registered[event], event) end
		for _, event in ipairs(P().DISPLAY_EVENTS) do falsy(P().registered[event], event) end
		eq(P().stats.reads, 0)
		eq(P().Count(), 0)
		isNil(P().Entry("nameplate2"))
		deepEq(got, {})
		falsy(P().running)
		deepEq(Mock.plates.Touches(), {}, "no frame of the game touched")
	end)

	it("refuses the `plates` consumer while the switch is off: no display event", function()
		eq(Mock.ns.Features.On("plates"), false)
		falsy(P().Want("plates", true))
		falsy(P().Wanted("plates"))
		falsy(P().running)
		for _, event in ipairs(P().DISPLAY_EVENTS) do falsy(P().registered[event], event) end
	end)
end)

describe("the consumers and the sweep (SPEC-10 §4.1)", function()
	before_boot(function(M)
		world(M)
		M.features = { plates = true }
	end)

	it("sweeps nameplate1-40 at the first consumer, in token order, and empties the registry at the last", function()
		alone()
		local sweeps = P().stats.sweeps   -- the plates' own sweep at login (M14.4)
		show("nameplate5", "boar")
		show("nameplate2", "orc")
		show("nameplate9", "guard")
		local got = record()
		truthy(P().Want("preaggro", true))
		deepEq(got, { "PLATE_ADDED nameplate2 enemy", "PLATE_ADDED nameplate5 enemy", "PLATE_ADDED nameplate9 friendly" })
		eq(P().stats.sweeps, sweeps + 1)
		eq(P().Count(), 3)
		eq(P().Count("enemy"), 2)
		local order = {}
		P().Each(function(e) order[#order + 1] = e.unit end)
		deepEq(order, { "nameplate2", "nameplate5", "nameplate9" })
		clear(got)
		truthy(P().Want("plates", true), "a second consumer: no second sweep")
		eq(P().stats.sweeps, sweeps + 1)
		deepEq(got, {})
		truthy(P().Want("preaggro", false), "still running for the plates")
		falsy(P().Want("plates", false))
		deepEq(got, { "PLATE_REMOVED nameplate2", "PLATE_REMOVED nameplate5", "PLATE_REMOVED nameplate9" })
		eq(P().Count(), 0)
		for _, event in ipairs(P().BASE_EVENTS) do falsy(P().registered[event], event) end
	end)

	it("registers the base events for `preaggro` and the display events only for `plates`", function()
		alone()
		truthy(P().Want("preaggro", true))
		for _, event in ipairs(P().BASE_EVENTS) do truthy(P().registered[event], event) end
		for _, event in ipairs(P().DISPLAY_EVENTS) do falsy(P().registered[event], event) end
		falsy(P().display)
		truthy(P().Want("plates", true))
		for _, event in ipairs(P().DISPLAY_EVENTS) do truthy(P().registered[event], event) end
		truthy(P().Wanted("plates"))
		truthy(P().Want("plates", false))
		for _, event in ipairs(P().DISPLAY_EVENTS) do falsy(P().registered[event], event) end
		for _, event in ipairs(P().BASE_EVENTS) do truthy(P().registered[event], event) end
		for _, event in ipairs({ "FORBIDDEN_NAME_PLATE_UNIT_ADDED", "FORBIDDEN_NAME_PLATE_UNIT_REMOVED",
			"NAME_PLATE_UNIT_BEHIND_CAMERA_CHANGED", "UNIT_SPELLCAST_START" }) do
			falsy(P().registered[event], event)
		end
	end)

	it("registers the base events for `vigil` (M21.4) without display or cast events, also with Plateswarden switched off", function()
		alone()
		Mock.ns.Features.plates = false
		truthy(P().Want("vigil", true))
		truthy(P().Wanted("vigil"))
		for _, event in ipairs(P().BASE_EVENTS) do truthy(P().registered[event], event) end
		for _, event in ipairs(P().DISPLAY_EVENTS) do falsy(P().registered[event], event) end
		for _, event in ipairs(P().CAST_EVENTS) do falsy(P().registered[event], event) end
		contains(table.concat(P().DebugLines(), "\n"), "consumers vigil")
		falsy(P().Want("vigil", false))
		for _, event in ipairs(P().BASE_EVENTS) do falsy(P().registered[event], event) end
		Mock.ns.Features.plates = true
	end)

	it("adds the plates the events bring once running, and ignores a token that is not a nameplate1-40", function()
		local got = record()
		P().Want("preaggro", true)
		show("nameplate3", "orc")
		deepEq(got, { "PLATE_ADDED nameplate3 enemy" })
		P().OnEvent("NAME_PLATE_UNIT_ADDED", "target")
		P().OnEvent("NAME_PLATE_UNIT_ADDED", "nameplate41")
		P().OnEvent("NAME_PLATE_UNIT_ADDED", Mock.Secret("string"))
		eq(P().stats.ignored, 3)
		eq(#got, 1)
		Mock.plates.Hide("nameplate3")
		deepEq(got, { "PLATE_ADDED nameplate3 enemy", "PLATE_REMOVED nameplate3" })
		isNil(P().Entry("nameplate3"))
	end)

	it("adds nothing for a plate whose unit is already gone", function()
		P().Want("preaggro", true)
		local got = record()
		P().OnEvent("NAME_PLATE_UNIT_ADDED", "nameplate7")   -- no unit behind the token
		deepEq(got, {})
		eq(P().stats.gone, 1)
	end)
end)

describe("the kind of a unit (SPEC-10 §2.1)", function()
	before_boot(world)

	local ROWS = {
		{ "orc", "enemy", "hostile", "hostile" },
		{ "boar", "enemy", "neutral", "neutral" },
		{ "taken", "enemy", "hostile", "tapped" },
		{ "guard", "friendly" },
		{ "calm", "friendly" },
		{ "rogue", "player" },
		{ "wolf", "player" },
		{ "player", "personal" },
		{ "totem", "widgets" },
		{ "chest", "object" },
	}

	it("gives every kind, the reaction and the colour of an enemy", function()
		P().Want("preaggro", true)
		for i, row in ipairs(ROWS) do show("nameplate" .. i, row[1]) end
		for i, row in ipairs(ROWS) do
			local e = P().Entry("nameplate" .. i)
			notNil(e, row[1])
			eq(e.kind, row[2], row[1])
			eq(e.reaction, row[3], row[1] .. " reaction")
			eq(e.colour, row[4], row[1] .. " colour")
			isNil(e.reason, row[1])
		end
		eq(P().Count("enemy"), 3)
		eq(P().Count("friendly"), 2)
		eq(P().Count("player"), 2)
		eq(P().Count(), #ROWS)
	end)

	it("keeps the combat flag of an enemy, and nothing of a name, a GUID or a health", function()
		Mock.units.Get("orc").combat = true
		P().Want("preaggro", true)
		show("nameplate1", "orc")
		show("nameplate2", "boar")
		local e = P().Entry("nameplate1")
		eq(e.combat, true)
		eq(P().Entry("nameplate2").combat, false)
		for key, value in pairs(e) do
			falsy(Mock.ns.Compat.IsSecret(value), key)
			if type(value) == "string" then
				falsy(value:find("Orc", 1, true), key)
				falsy(value:find("Creature", 1, true), key)
			end
		end
		eq(P().Entry("nameplate3"), nil, "a token without a plate has no entry")
	end)

	-- question -> the unit to ask about, and the kind decided before it when it does not stop the questions
	local UNKNOWN = {
		{ "isUnit", 2 }, { "widgetsOnly", 3 }, { "gameObject", 4 }, { "isPlayer", 5 }, { "playerControlled", 5 },
		{ "canAttack", 6 },
	}

	it("makes a unit `unknown` with the reason and the question at any secret, nil or failing answer 2-6", function()
		P().Want("preaggro", true)
		local n = 0
		for _, row in ipairs(UNKNOWN) do
			for _, mode in ipairs({ "secret", "error" }) do
				n = n + 1
				local key = "mob" .. n
				Mock.units.Add(key, { hostile = true })
				Mock.plates.Answer(key, row[1], mode)
				show("nameplate" .. n, key)
				local e = P().Entry("nameplate" .. n)
				eq(e.kind, "unknown", row[1] .. " " .. mode)
				eq(e.reason, mode, row[1] .. " " .. mode)
				eq(e.at, row[2], row[1] .. " " .. mode)
				isNil(e.colour)
				isNil(e.class)
			end
		end
		eq(Mock.ns.Compat.Capability("plates"), "restricted", "secret kind questions on the mobs")
	end)

	it("asks in order: an answer that decides before a secret one decides", function()
		Mock.units.Add("secretTotem", { hostile = true, widgetsOnly = true })
		Mock.plates.Answer("secretTotem", "isPlayer", "secret")
		Mock.plates.Answer("secretTotem", "canAttack", "secret")
		Mock.plates.Answer("player", "widgetsOnly", "secret")
		Mock.units.Add("secretFriend", { isPlayer = false })
		Mock.plates.Answer("secretFriend", "reaction", "secret")
		P().Want("preaggro", true)
		show("nameplate1", "secretTotem")
		show("nameplate2", "player")
		show("nameplate3", "secretFriend")
		eq(P().Entry("nameplate1").kind, "widgets")
		eq(P().Entry("nameplate2").kind, "personal")
		eq(P().Entry("nameplate3").kind, "friendly", "UnitCanAttack false decides before the reaction")
		eq(Mock.ns.Compat.Capability("plates"), "unknown", "no unknown kind, nothing proved")
	end)

	it("leaves only the reaction of an enemy unknown: the colour `unknown`", function()
		P().Want("preaggro", true)
		for i, mode in ipairs({ "secret", "nil", "error" }) do
			local key = "mob" .. i
			Mock.units.Add(key, { hostile = true })
			Mock.plates.Answer(key, "reaction", mode)
			show("nameplate" .. i, key)
			local e = P().Entry("nameplate" .. i)
			eq(e.kind, "enemy", mode)
			eq(e.reaction, "unknown", mode)
			eq(e.colour, "unknown", mode)
		end
	end)

	it("reads `tapped` readable, secret (the widget picks) and failing (the reaction's colour)", function()
		Mock.units.Add("t1", { hostile = true, tapDenied = true })
		Mock.units.Add("t2", { hostile = true, tapDenied = true })
		Mock.units.Add("t3", { hostile = true, reaction = 4, tapDenied = true })
		Mock.units.Add("t4", { hostile = true })
		Mock.plates.Answer("t2", "tapDenied", "secret")
		Mock.plates.Answer("t3", "tapDenied", "error")
		Mock.plates.Answer("t4", "reaction", "secret")
		Mock.plates.Answer("t4", "tapDenied", "secret")
		P().Want("preaggro", true)
		for i = 1, 4 do show("nameplate" .. i, "t" .. i) end
		eq(P().Entry("nameplate1").colour, "tapped")
		eq(P().Entry("nameplate2").colour, "secret-tapped")
		eq(P().Entry("nameplate3").colour, "neutral")
		eq(P().Entry("nameplate4").colour, "secret-tapped")
		eq(P().Entry("nameplate4").reaction, "unknown")
	end)

	it("says `combat` unknown with the reason when the flag is secret", function()
		Mock.units.Add("hidden", { hostile = true })
		Mock.plates.Answer("hidden", "combat", "secret")
		P().Want("preaggro", true)
		show("nameplate1", "hidden")
		local e = P().Entry("nameplate1")
		eq(e.kind, "enemy")
		isNil(e.combat)
		eq(e.combatReason, "secret")
	end)
end)

describe("a missing API of a question (SPEC-10 §2.1)", function()
	before_boot(function(M)
		world(M)
		M.Remove("UnitNameplateShowsWidgetsOnly")
		M.Remove("UnitReaction")
	end)

	it("makes the unit unknown with `missing`, and an enemy without reaction keeps the colour `unknown`", function()
		P().Want("preaggro", true)
		show("nameplate1", "orc")
		local e = P().Entry("nameplate1")
		eq(e.kind, "unknown")
		eq(e.reason, "missing")
		eq(e.at, 3)
		show("nameplate2", "player")
		eq(P().Entry("nameplate2").kind, "personal", "question 2 decides before the missing one")
		eq(Mock.ns.Compat.Capability("plates"), "unknown", "a missing question is not a secret")
		eq(#Mock.errors, 0)
	end)
end)

describe("the classification (SPEC-10 §6)", function()
	before_boot(function(M)
		M.units.Add("worldboss", { hostile = true, classification = "worldboss" })
		M.units.Add("eliteBoss", { hostile = true, classification = "elite", bossMob = true })
		M.units.Add("eliteOnly", { hostile = true, classification = "elite" })
		M.units.Add("secretBoss", { hostile = true, classification = "elite", bossMob = true })
		M.units.Add("rareElite", { hostile = true, classification = "rareelite" })
		M.units.Add("rare", { hostile = true, classification = "rare" })
		M.units.Add("normal", { hostile = true, classification = "normal" })
		M.units.Add("trivial", { hostile = true, classification = "trivial" })
		M.units.Add("minus", { hostile = true, classification = "minus" })
		M.units.Add("newWord", { hostile = true, classification = "legendary" })
		M.units.Add("hiddenClass", { hostile = true, classification = "elite" })
		M.units.Add("noClass", { hostile = true, classification = "elite" })
		M.units.Add("failClass", { hostile = true, classification = "elite" })
		M.plates.Answer("secretBoss", "bossMob", "secret")
		M.plates.Answer("hiddenClass", "classification", "secret")
		M.plates.Answer("noClass", "classification", "nil")
		M.plates.Answer("failClass", "classification", "error")
	end)

	local KEYS = { "worldboss", "eliteBoss", "eliteOnly", "secretBoss", "rareElite", "rare", "normal", "trivial", "minus",
		"newWord", "hiddenClass", "noClass", "failClass" }

	local function classes()
		P().Want("preaggro", true)
		for i, key in ipairs(KEYS) do
			if not Mock.plates.FrameOf("nameplate" .. i) then show("nameplate" .. i, key) end
		end
		local out = {}
		for i, key in ipairs(KEYS) do
			local e = P().Entry("nameplate" .. i)
			out[key] = e.class .. (e.classReason and (" " .. e.classReason) or "")
		end
		return out
	end

	local COMMON = { eliteOnly = "star", secretBoss = "star", rareElite = "crown", rare = "eye", normal = "none",
		trivial = "none", minus = "none", newWord = "none", hiddenClass = "unknown secret", noClass = "unknown no-answer",
		failClass = "unknown error" }
	local function expect(worldboss, eliteBoss)
		local out = { worldboss = worldboss, eliteBoss = eliteBoss }
		for k, v in pairs(COMMON) do out[k] = v end
		return out
	end

	it("in the open world: a skull for a boss, the classification for the rest, nothing guessed", function()
		deepEq(classes(), expect("skull", "skull"))
	end)

	it("in a raid: a dragon for a boss; a boss secret or not saying is decided by the classification", function()
		Mock.instance.Set{ type = "raid" }
		deepEq(classes(), expect("dragon", "dragon"))
	end)

	it("in a dungeon: a skull for a boss", function()
		Mock.instance.Set{ type = "party" }
		deepEq(classes(), expect("skull", "skull"))
	end)

	it("with the instance unknown: a skull, never a dragon", function()
		Mock.instance.Set{ type = "raid" }
		local plain = IsInInstance
		IsInInstance = function() error("instance unknown") end
		local out = classes()
		IsInInstance = plain
		isNil(P().instanceType)
		deepEq(out, expect("skull", "skull"))
	end)

	it("again at PLAYER_ENTERING_WORLD when the instance type changes, and at UNIT_CLASSIFICATION_CHANGED", function()
		classes()
		local got = record()
		Mock.instance.Set{ type = "raid" }
		Mock.Fire("PLAYER_ENTERING_WORLD", false, false)
		deepEq(got, { "PLATE_CHANGED nameplate1 class", "PLATE_CHANGED nameplate2 class" })
		eq(P().Entry("nameplate1").class, "dragon")
		clear(got)
		Mock.units.Get("rare").classification = "rareelite"
		Mock.Fire("UNIT_CLASSIFICATION_CHANGED", "nameplate6")
		Mock.Fire("UNIT_CLASSIFICATION_CHANGED", "nameplate7")   -- nothing changed: no event
		deepEq(got, { "PLATE_CHANGED nameplate6 class" })
		eq(P().Entry("nameplate6").class, "crown")
		eq(P().stats.sweeps, 2, "PLAYER_ENTERING_WORLD sweeps again")
	end)
end)

describe("the events of SPEC-10 §4.2", function()
	before_boot(function(M)
		world(M)
		M.features = { plates = true }
	end)

	it("reads a token added again afresh: an enemy's fields do not stay on the friendly that takes its token", function()
		P().Want("plates", true)
		show("nameplate1", "orc")
		local e = P().Entry("nameplate1")
		eq(e.colour, "hostile")
		Mock.plates.Hide("nameplate1")
		isNil(P().Entry("nameplate1"), "a removed token is not handed out (its old fields stay inside, SPEC-10 §11)")
		collectgarbage("collect")
		show("nameplate1", "guard")
		e = P().Entry("nameplate1")
		eq(e.kind, "friendly")
		isNil(e.reason)
		isNil(e.reaction)
		isNil(e.colour)
		isNil(e.class)
		isNil(e.combat)
		Mock.plates.Hide("nameplate1")
		show("nameplate1", "boar")
		e = P().Entry("nameplate1")
		eq(e.kind, "enemy")
		eq(e.colour, "neutral")
		isNil(e.reason)
		isNil(e.classReason)
	end)

	it("UNIT_FACTION and UNIT_FLAGS ask questions 5-7 again: kind, colour and flags", function()
		P().Want("preaggro", true)
		show("nameplate1", "orc")
		show("nameplate2", "boar")
		show("nameplate3", "totem")
		local got = record()
		Mock.units.Get("orc").reaction = 5            -- an enemy turns friendly (a quest NPC)
		Mock.Fire("UNIT_FACTION", "nameplate1")
		Mock.units.Get("boar").reaction = 2           -- neutral to hostile
		Mock.Fire("UNIT_FACTION", "nameplate2")
		Mock.Fire("UNIT_FACTION", "nameplate3")       -- a widget plate: a faction changes nothing
		Mock.Fire("UNIT_FACTION", "nameplate9")       -- not in the registry
		deepEq(got, { "PLATE_CHANGED nameplate1 kind", "PLATE_CHANGED nameplate2 colour" })
		eq(P().Entry("nameplate1").kind, "friendly")
		isNil(P().Entry("nameplate1").colour)
		eq(P().Entry("nameplate2").colour, "hostile")
		clear(got)
		Mock.units.Get("boar").combat = true
		Mock.Fire("UNIT_FLAGS", "nameplate2")
		Mock.units.Get("orc").reaction = 2
		Mock.Fire("UNIT_FLAGS", "nameplate1")
		deepEq(got, { "PLATE_CHANGED nameplate2 flags", "PLATE_CHANGED nameplate1 kind",
			"PLATE_CHANGED nameplate1 flags" })
		eq(P().Entry("nameplate2").combat, true)
		eq(P().Entry("nameplate1").kind, "enemy")
		eq(P().Entry("nameplate1").class, "none")
	end)

	it("an unknown unit asks every question again when it was unknown before question 5", function()
		Mock.units.Add("shy", { hostile = true })
		Mock.plates.Answer("shy", "gameObject", "secret")
		P().Want("preaggro", true)
		show("nameplate1", "shy")
		eq(P().Entry("nameplate1").kind, "unknown")
		local got = record()
		Mock.plates.Answer("shy", "gameObject", nil)
		Mock.Fire("UNIT_FLAGS", "nameplate1")
		eq(P().Entry("nameplate1").kind, "enemy")
		deepEq(got, { "PLATE_CHANGED nameplate1 kind", "PLATE_CHANGED nameplate1 flags" })
	end)

	it("a unit asked again from question 1 that is gone leaves the registry", function()
		Mock.units.Add("shy", { hostile = true })
		Mock.plates.Answer("shy", "gameObject", "secret")
		P().Want("preaggro", true)
		show("nameplate1", "shy")
		local got = record()
		Mock.world.units.tokens.nameplate1 = nil      -- the token names nobody, without the REMOVED event
		Mock.Fire("UNIT_FLAGS", "nameplate1")
		isNil(P().Entry("nameplate1"))
		deepEq(got, { "PLATE_REMOVED nameplate1" })
	end)

	it("gives the display events as PLATE_UPDATE only with the `plates` consumer", function()
		alone()
		P().Want("preaggro", true)
		show("nameplate1", "orc")
		local got = record()
		Mock.Fire("UNIT_HEALTH", "nameplate1")
		Mock.Fire("RAID_TARGET_UPDATE")
		deepEq(got, {}, "preaggro alone: no display event")
		P().Want("plates", true)
		Mock.Fire("UNIT_HEALTH", "nameplate1")
		Mock.Fire("UNIT_MAXHEALTH", "nameplate1")
		Mock.Fire("UNIT_NAME_UPDATE", "nameplate1")
		Mock.Fire("UNIT_LEVEL", "nameplate1")
		Mock.Fire("UNIT_HEALTH", "nameplate2")        -- not in the registry
		Mock.Fire("UNIT_HEALTH", "target")
		Mock.Fire("RAID_TARGET_UPDATE")
		Mock.units.Target("player", "orc")
		deepEq(got, { "PLATE_UPDATE nameplate1 health", "PLATE_UPDATE nameplate1 health", "PLATE_UPDATE nameplate1 name",
			"PLATE_UPDATE nameplate1 level", "PLATE_UPDATE nil marker", "PLATE_UPDATE nil target" })
	end)

	it("counts NAME_PLATE_CREATED and hands the frame to the view's function, only with `plates`", function()
		alone()
		local frames = {}
		P().frameCreated = function(frame) frames[#frames + 1] = frame end
		P().Want("preaggro", true)
		show("nameplate1", "orc")
		eq(P().stats.created, 0)
		P().Want("plates", true)
		show("nameplate2", "boar")
		eq(P().stats.created, 1)
		eq(#frames, 1)
		truthy(Mock.plates.IsGameFrame(frames[1]))
		deepEq(Mock.plates.Touches(), {}, "the registry touches no frame of the game")
		P().frameCreated = nil
	end)

	it("never puts a name, a GUID or a value on the Bus", function()
		local got = record()
		P().Want("plates", true)
		for i, key in ipairs({ "orc", "boar", "guard", "rogue", "player", "totem", "chest", "taken" }) do
			show("nameplate" .. i, key)
		end
		Mock.Fire("UNIT_HEALTH", "nameplate1")
		Mock.Fire("UNIT_FLAGS", "nameplate2")
		Mock.plates.Hide("nameplate3")
		local WORDS = { enemy = true, friendly = true, player = true, personal = true, widgets = true, object = true,
			unknown = true, kind = true, colour = true, class = true, flags = true, health = true, name = true,
			level = true, marker = true, target = true, ["nil"] = true }
		truthy(#got >= 10)
		for _, line in ipairs(got) do
			local args = line:match("^%S+ (.*)$")
			for word in args:gmatch("%S+") do
				truthy(WORDS[word] or word:match("^nameplate%d+$"), line)
			end
		end
	end)
end)

describe("the cost (SPEC-10 §11)", function()
	before_boot(function(M)
		world(M)
		M.features = { plates = true }
	end)

	it("allocates nothing per event after the warm-up", function()
		P().Want("plates", true)
		P().Want("preaggro", true)
		local keys = { "orc", "boar", "guard", "rogue", "taken", "totem" }
		for i = 1, 40 do
			local key = "m" .. i
			Mock.units.Add(key, { hostile = true, classification = i % 3 == 0 and "elite" or "normal" })
			Mock.world.units.tokens["nameplate" .. i] = i <= 6 and keys[i] or key
		end
		local On = P().OnEvent
		local function round()
			for i = 1, 40 do
				local token = P().TOKEN_LIST[i]
				On("NAME_PLATE_UNIT_ADDED", token)
				On("UNIT_HEALTH", token)
				On("UNIT_FLAGS", token)
				On("UNIT_FACTION", token)
				On("UNIT_CLASSIFICATION_CHANGED", token)
			end
			On("RAID_TARGET_UPDATE")
			On("PLAYER_TARGET_CHANGED")
			for i = 1, 40 do On("NAME_PLATE_UNIT_REMOVED", P().TOKEN_LIST[i]) end
		end
		round()
		round()
		-- A full collection may halve the interpreter's own arrays (its stack), and their growing back inside one measure
		-- is the interpreter's, not the plates': one round after each collection, and the least of three measures, as
		-- test_plate_frame.lua does. An allocation of the registry is in every measure, so the least of them shows it.
		local grown = math.huge
		for _ = 1, 3 do
			collectgarbage("collect")
			collectgarbage("stop")
			round()
			local m0 = collectgarbage("count")
			for _ = 1, 20 do round() end
			grown = math.min(grown, collectgarbage("count") - m0)
			collectgarbage("restart")
		end
		eq(grown, 0, "KB grown by 20 rounds of 40 plates")
		eq(Mock.ns.Bus.errorCount, 0)
	end)
end)

describe("another nameplate addon (SPEC-10 §9)", function()
	before_boot(function(M) M.plates.LoadAddon("Plater") end)

	it("is named by the capability `off` and the debug section; the registry still serves the pre-aggro", function()
		eq(Mock.ns.Compat.Capability("plates"), "off")
		eq(P().stoppedBy, "Plater")
		truthy(P().Want("preaggro", true))
		local lines = table.concat(P().DebugLines(), "\n")
		contains(lines, "Nameplates: off (switch)")
		contains(lines, "stopped by: Plater")
	end)
end)
