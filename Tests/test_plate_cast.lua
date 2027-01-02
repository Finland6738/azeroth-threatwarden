-- The cast bar of a Plateswarden plate (SPEC-10 §2.2, §3, §4.1, §4.2, §7.1; ADR 0024; M14.6): Data/Plates.lua's cast
-- events and PLATE_CAST_*, UI/PlateParts.lua's bar. Casts, channels, delays, interrupts, failures, a unit removed or a
-- frame reused while casting leave no bar behind; the four looks (M18.9): chosen when readable, by the game when secret
-- (Q70), not known otherwise; a secret duration, name or flag is never compared (the mock's secret values fail the test); no
-- OnUpdate; with `plates.cast` off no cast event is registered; PLATE_CAST_* carry a token and fixed words only.

local function V() return Mock.ns.PlateFrames end
local function R() return Mock.ns.Plates end
local function Th() return Mock.ns.Theme end
local function Parts() return Mock.ns.PlateParts end

local function world(M)
	M.units.Add("orc", { name = "Orc Grunt", hostile = true })
	M.units.Add("boar", { name = "Boar", hostile = true, reaction = 4 })
	M.units.Add("wolf", { name = "Wolf", hostile = true })
	M.units.Add("guard", { name = "Guard", isPlayer = false })
end

local function on(M)
	world(M)
	M.features = { plates = true }
end

local function show(token, key, opts) return Mock.plates.Show(token, key, opts) end
local function entity(key) return Mock.units.Get(key) end
local function partsOf(token) return V().ForUnit(token).parts end
local function fire(event, token) Mock.Fire(event, token, "Cast-3-0-0-0-0-0", 1234, nil) end

local function setting(key, value)
	local db = Mock.ns.Config.db.account.settings
	db.plates = db.plates or {}
	db.plates[key] = value
	Mock.ns.Bus.Emit("CONFIG_CHANGED", "account.settings.plates." .. key)
end

-- The unit begins a cast of `kind` (the mock's answers) and the client says so.
local function begin(token, key, kind, fields)
	local cast = { kind = kind or "cast" }
	for k, v in pairs(fields or {}) do cast[k] = v end
	entity(key).cast = cast
	fire(kind == "channel" and "UNIT_SPELLCAST_CHANNEL_START" or "UNIT_SPELLCAST_START", token)
end

local function finish(token, key, event)
	entity(key).cast = nil
	fire(event, token)
end

-- The PLATE_CAST_* of the registry, each as "EVENT arg1 arg2 ...".
local function record()
	local got = {}
	for _, event in ipairs({ "PLATE_CAST_STARTED", "PLATE_CAST_ENDED" }) do
		Mock.ns.Bus.On(event, function(...)
			local parts = { event }
			for i = 1, select("#", ...) do parts[#parts + 1] = tostring((select(i, ...))) end
			got[#got + 1] = table.concat(parts, " ")
		end)
	end
	return got
end

local function isColour(region, token)
	local r, g, b = region:GetVertexColor()
	local er, eg, eb = Th().Color(token)
	near(r, er, 1e-6, token); near(g, eg, 1e-6, token); near(b, eb, 1e-6, token)
end

local function shownBar(p)
	return p.cast and p.cast:IsShown() and p.castShown == true
end

-- What the bar says when the addon chose it: the colour of the fill and of the square, and the one symbol that shows.
local function look(p, token, symbol)
	isColour(p.castFill, token)
	isColour(p.square, token)
	local locked = symbol == "lock"
	eq(p.lock:GetAlpha(), locked and 1 or 0, "the lock")
	eq(p.sign:GetAlpha(), locked and 0 or 1, "the other symbol")
	if not locked then deepEq({ p.sign:GetTexCoord() }, { Mock.ns.Assets.IconCoords(symbol) }, symbol) end
end

local function noBar(p, note)
	falsy(p.cast and p.cast:IsShown(), note or "no cast bar")   -- made at the first cast of the plate
	falsy(p.castShown, note or "no cast bar")
end

describe("a cast (SPEC-10 §2.2, §7.1)", function()
	before_boot(on)

	it("shows the spell's name, halo and icon, and a bar the game fills as it grows", function()
		show("nameplate1", "orc")
		local p = partsOf("nameplate1")
		noBar(p, "nothing before the cast")
		begin("nameplate1", "orc", "cast", { name = "Shadow Bolt", texture = 136197, notInterruptible = false })
		truthy(shownBar(p))
		eq(p.spell:GetText(), "Shadow Bolt")
		for _, copy in ipairs(p.spellHalo) do eq(copy:GetText(), "Shadow Bolt", "the halo holds the name") end
		eq(p.spellIcon:GetTexture(), 136197)
		local timer = Mock.Look(p.castBar).timer
		notNil(timer, "the duration object went to SetTimerDuration")
		eq(timer[1].duration, "cast")
		eq(timer[2], Enum.StatusBarInterpolation.Immediate)
		eq(timer[3], Enum.StatusBarTimerDirection.ElapsedTime, "a cast grows")
		truthy(p.castBar:IsShown())
		isColour(p.castFill, "plate-cast")
		look(p, "plate-cast", "hand")
	end)

	it("lies under the target's line, as wide as the bar, and takes no mouse (NP-06)", function()
		show("nameplate1", "orc")
		begin("nameplate1", "orc")
		local f = V().ForUnit("nameplate1")
		local p = f.parts
		eq(p.cast:GetHeight(), Parts().CAST_HEIGHT)
		local point, rel, relPoint, x, y = p.cast:GetPoint(1)
		eq(point, "TOPLEFT"); eq(rel, f); eq(relPoint, "BOTTOMLEFT"); eq(x, 0); eq(y, -Parts().CAST_GAP)
		point, rel, relPoint, x, y = p.cast:GetPoint(2)   -- as wide as the bar (the frame)
		eq(point, "TOPRIGHT"); eq(rel, f); eq(relPoint, "BOTTOMRIGHT"); eq(x, 0); eq(y, -Parts().CAST_GAP)
		eq(Parts().CAST_GAP + Parts().CAST_HEIGHT + 10, 29, "y 14-29 of SPEC-10 §7.1")
		eq(p.spellIcon:GetWidth(), 15); eq(p.spellIcon:GetHeight(), 15)
		eq(p.square:GetWidth(), 15); eq(p.square:GetHeight(), 15)
		for _, symbol in ipairs({ p.lock, p.sign }) do eq(symbol:GetWidth(), 12); eq(symbol:GetHeight(), 12) end
		eq(p.spell:GetWidth(), 120 - 2 * (15 + 2), "the name lies between the icon and the square")
		for _, w in ipairs({ p.cast, p.castBar }) do falsy(w:IsMouseEnabled(), "no mouse") end
	end)

	it("hides the bar at UNIT_SPELLCAST_STOP and says why on the Bus", function()
		local got = record()
		show("nameplate1", "orc")
		begin("nameplate1", "orc")
		finish("nameplate1", "orc", "UNIT_SPELLCAST_STOP")
		noBar(partsOf("nameplate1"))
		deepEq(got, { "PLATE_CAST_STARTED nameplate1 cast", "PLATE_CAST_ENDED nameplate1 cast stop" })
		falsy(R().Entry("nameplate1").cast)
	end)

	it("ends at UNIT_SPELLCAST_INTERRUPTED and a later STOP adds nothing", function()
		local got = record()
		show("nameplate1", "orc")
		begin("nameplate1", "orc")
		finish("nameplate1", "orc", "UNIT_SPELLCAST_INTERRUPTED")
		fire("UNIT_SPELLCAST_STOP", "nameplate1")
		noBar(partsOf("nameplate1"))
		deepEq(got, { "PLATE_CAST_STARTED nameplate1 cast", "PLATE_CAST_ENDED nameplate1 cast interrupted" })
	end)

	it("ends at UNIT_SPELLCAST_FAILED", function()
		local got = record()
		show("nameplate1", "orc")
		begin("nameplate1", "orc")
		finish("nameplate1", "orc", "UNIT_SPELLCAST_FAILED")
		noBar(partsOf("nameplate1"))
		eq(got[2], "PLATE_CAST_ENDED nameplate1 cast failed")
		eq(R().castEnds.failed, 1)
		eq(R().stats.removed, 0, "the plates removed are counted apart")
	end)

	it("hands the new duration over at UNIT_SPELLCAST_DELAYED", function()
		show("nameplate1", "orc")
		begin("nameplate1", "orc")
		local p = partsOf("nameplate1")
		Mock.Forget(p.castBar, "timer")
		fire("UNIT_SPELLCAST_DELAYED", "nameplate1")
		notNil(Mock.Look(p.castBar).timer, "the duration again")
		truthy(shownBar(p))
		eq(R().stats.castUpdates, 1)
	end)

	it("ignores a STOP, a DELAYED or a FAILED without a cast going", function()
		local got = record()
		show("nameplate1", "orc")
		for _, event in ipairs({ "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_DELAYED", "UNIT_SPELLCAST_FAILED",
			"UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_CHANNEL_STOP", "UNIT_SPELLCAST_CHANNEL_UPDATE",
			"UNIT_SPELLCAST_INTERRUPTIBLE", "UNIT_SPELLCAST_NOT_INTERRUPTIBLE" }) do
			fire(event, "nameplate1")
		end
		deepEq(got, {})
		noBar(partsOf("nameplate1"))
		eq(Mock.ns.Bus.errorCount, 0)
	end)

	it("replaces a cast that began without a STOP of the one before", function()
		local got = record()
		show("nameplate1", "orc")
		begin("nameplate1", "orc", "cast", { name = "First" })
		begin("nameplate1", "orc", "cast", { name = "Second" })
		eq(partsOf("nameplate1").spell:GetText(), "Second")
		deepEq(got, { "PLATE_CAST_STARTED nameplate1 cast", "PLATE_CAST_ENDED nameplate1 cast stop",
			"PLATE_CAST_STARTED nameplate1 cast" })
	end)
end)

describe("a channel", function()
	before_boot(on)

	it("shows a bar that shrinks, refilled at CHANNEL_UPDATE, gone at CHANNEL_STOP", function()
		local got = record()
		show("nameplate2", "boar")
		begin("nameplate2", "boar", "channel", { name = "Drain" })
		local p = partsOf("nameplate2")
		truthy(shownBar(p))
		eq(p.spell:GetText(), "Drain")
		eq(Mock.Look(p.castBar).timer[1].duration, "channel")
		eq(Mock.Look(p.castBar).timer[3], Enum.StatusBarTimerDirection.RemainingTime, "a channel shrinks")
		Mock.Forget(p.castBar, "timer")
		fire("UNIT_SPELLCAST_CHANNEL_UPDATE", "nameplate2")
		notNil(Mock.Look(p.castBar).timer)
		fire("UNIT_SPELLCAST_STOP", "nameplate2")   -- the STOP of a cast does not end a channel
		truthy(shownBar(p))
		finish("nameplate2", "boar", "UNIT_SPELLCAST_CHANNEL_STOP")
		noBar(p)
		deepEq(got, { "PLATE_CAST_STARTED nameplate2 channel", "PLATE_CAST_ENDED nameplate2 channel stop" })
	end)

	it("ends at UNIT_SPELLCAST_INTERRUPTED too", function()
		local got = record()
		show("nameplate2", "boar")
		begin("nameplate2", "boar", "channel")
		finish("nameplate2", "boar", "UNIT_SPELLCAST_INTERRUPTED")
		noBar(partsOf("nameplate2"))
		eq(got[2], "PLATE_CAST_ENDED nameplate2 channel interrupted")
	end)
end)

describe("a plate that goes or comes while casting (SPEC-10 §4.2, §4.3)", function()
	before_boot(on)

	it("leaves no bar on a frame given back to the pool and reused by a unit that casts nothing", function()
		local got = record()
		local plate = show("nameplate1", "orc")
		begin("nameplate1", "orc")
		local f = V().ForUnit("nameplate1")
		Mock.plates.Hide("nameplate1")   -- the unit goes while casting
		noBar(f.parts, "the bar went with the unit")
		deepEq(got, { "PLATE_CAST_STARTED nameplate1 cast", "PLATE_CAST_ENDED nameplate1 cast removed" })
		eq(R().castEnds.removed, 1)
		eq(R().stats.removed, 1, "one plate removed, counted apart from the cast")
		local again = show("nameplate5", "wolf")
		eq(again, plate, "the game's pool gave the same frame")
		eq(V().ForUnit("nameplate5"), f, "and ours with it")
		noBar(f.parts, "no bar of the old unit")
	end)

	it("shows the cast of a unit that appears while casting, after its PLATE_ADDED", function()
		local got = {}
		for _, event in ipairs({ "PLATE_ADDED", "PLATE_CAST_STARTED" }) do
			Mock.ns.Bus.On(event, function(unit, kind) got[#got + 1] = event .. " " .. unit .. " " .. kind end)
		end
		entity("wolf").cast = { kind = "channel", name = "Howl" }
		show("nameplate3", "wolf")
		local p = partsOf("nameplate3")
		truthy(shownBar(p))
		eq(p.spell:GetText(), "Howl")
		deepEq(got, { "PLATE_ADDED nameplate3 enemy", "PLATE_CAST_STARTED nameplate3 channel" })
		eq(Parts().stats.casts, 1, "filled once")
	end)

	it("moves a reused frame from a casting unit to another one's cast", function()
		show("nameplate1", "orc")
		begin("nameplate1", "orc", "cast", { name = "Old" })
		local f = V().ForUnit("nameplate1")
		Mock.plates.Hide("nameplate1")
		entity("wolf").cast = { kind = "cast", name = "New" }
		show("nameplate4", "wolf")
		eq(V().ForUnit("nameplate4"), f)
		eq(f.parts.spell:GetText(), "New")
		truthy(shownBar(f.parts))
	end)

	it("hides the bar when the caster becomes friendly, with the reason `removed`", function()
		local got = record()
		show("nameplate1", "orc")
		begin("nameplate1", "orc")
		local f = V().ForUnit("nameplate1")
		entity("orc").reaction = 5
		Mock.Fire("UNIT_FACTION", "nameplate1")
		noBar(f.parts)
		eq(got[#got], "PLATE_CAST_ENDED nameplate1 cast removed")
	end)

	it("takes no cast of a friendly unit", function()
		local got = record()
		show("nameplate6", "guard")
		begin("nameplate6", "guard")
		deepEq(got, {})
		isNil(V().ForUnit("nameplate6"))
	end)

	it("gives the bars up when the plates turn off and shows the casts again when they turn on", function()
		show("nameplate1", "orc")
		begin("nameplate1", "orc")
		local f = V().ForUnit("nameplate1")
		setting("enabled", false)
		noBar(f.parts)
		for _, event in ipairs(R().CAST_EVENTS) do falsy(R().registered[event], event) end
		setting("enabled", true)
		truthy(shownBar(V().ForUnit("nameplate1").parts), "the cast still going")
	end)
end)

describe("can the cast be interrupted: the look of the bar (SPEC-10 §7.1, Q70, M18.9)", function()
	before_boot(on)

	it("is grey with a lock for a readable true", function()
		show("nameplate1", "orc")
		begin("nameplate1", "orc", "cast", { notInterruptible = true })
		local p = partsOf("nameplate1")
		look(p, "plate-cast-locked", "lock")
		isColour(p.lock, "plate-disc")
		isColour(p.sign, "plate-disc")
	end)

	it("is blue with a hand for a readable false", function()
		show("nameplate1", "orc")
		begin("nameplate1", "orc", "cast", { notInterruptible = false })
		look(partsOf("nameplate1"), "plate-cast", "hand")
	end)

	it("is violet with a question mark for nil and for an error: neither a guessed lock nor a promise", function()
		show("nameplate1", "orc")
		begin("nameplate1", "orc", "channel", { notInterruptible = nil })
		truthy(shownBar(partsOf("nameplate1")))
		look(partsOf("nameplate1"), "plate-cast-unknown", "question")
		show("nameplate2", "wolf")
		begin("nameplate2", "wolf", "cast", { notInterruptible = false })
		Mock.plates.Answer("wolf", "lock", "error")
		fire("UNIT_SPELLCAST_INTERRUPTIBLE", "nameplate2")
		look(partsOf("nameplate2"), "plate-cast-unknown", "question")
	end)

	it("follows UNIT_SPELLCAST_NOT_INTERRUPTIBLE and UNIT_SPELLCAST_INTERRUPTIBLE during the cast", function()
		show("nameplate1", "orc")
		begin("nameplate1", "orc", "cast", { notInterruptible = false })
		local p = partsOf("nameplate1")
		entity("orc").cast.notInterruptible = true
		fire("UNIT_SPELLCAST_NOT_INTERRUPTIBLE", "nameplate1")
		look(p, "plate-cast-locked", "lock")
		entity("orc").cast.notInterruptible = false
		fire("UNIT_SPELLCAST_INTERRUPTIBLE", "nameplate1")
		look(p, "plate-cast", "hand")
	end)

	for _, value in ipairs({ true, false }) do
		it("hands a secret " .. tostring(value) .. " to the game for the two colours and the two symbols, unread", function()
			Mock.plates.Strict()
			Mock.plates.Answer("orc", "lock", "secret")
			show("nameplate1", "orc")
			begin("nameplate1", "orc", "cast", { notInterruptible = value })
			local p = partsOf("nameplate1")
			truthy(shownBar(p))
			for region, want in pairs({ [p.lock] = { 1, 0 }, [p.sign] = { 0, 1 } }) do
				local alpha = Mock.Look(region).alphaFromBoolean
				notNil(alpha)
				truthy(issecretvalue(alpha[1]), "the secret flag itself")
				deepEq({ alpha[2], alpha[3] }, want)
			end
			local lr, lg, lb = Th().Color("plate-cast-locked")
			local nr, ng, nb = Th().Color("plate-cast")
			for _, region in ipairs({ p.castFill, p.square }) do
				local colour = Mock.Look(region).vertexFromBoolean
				notNil(colour)
				truthy(issecretvalue(colour[1]))
				near(colour[2].r, lr, 1e-6); near(colour[2].g, lg, 1e-6); near(colour[2].b, lb, 1e-6)
				near(colour[3].r, nr, 1e-6); near(colour[3].g, ng, 1e-6); near(colour[3].b, nb, 1e-6)
			end
			deepEq({ p.sign:GetTexCoord() }, { Mock.ns.Assets.IconCoords("hand") }, "never the question mark: the game knows")
			eq(Mock.plates.handed.SetAlphaFromBoolean, 2)
			eq(Mock.plates.handed.SetVertexColorFromBoolean, 2)
			eq(Mock.ns.Bus.errorCount, 0)
		end)
	end

	it("is not known when the client takes no secret flag: never half a look", function()
		Mock.plates.Answer("orc", "lock", "secret")
		show("nameplate1", "orc")
		begin("nameplate1", "orc", "cast", { notInterruptible = false })
		local p = partsOf("nameplate1")
		p.sign.SetAlphaFromBoolean = function() error("refused") end
		fire("UNIT_SPELLCAST_INTERRUPTIBLE", "nameplate1")
		look(p, "plate-cast-unknown", "question")
	end)

	it("goes back to a readable look on the next cast", function()
		Mock.plates.Answer("orc", "lock", "secret")
		show("nameplate1", "orc")
		begin("nameplate1", "orc", "cast", { notInterruptible = false })
		finish("nameplate1", "orc", "UNIT_SPELLCAST_STOP")
		Mock.plates.Answer("orc", "lock", nil)
		begin("nameplate1", "orc", "cast", { notInterruptible = true })
		look(partsOf("nameplate1"), "plate-cast-locked", "lock")
		entity("orc").cast.notInterruptible = false
		fire("UNIT_SPELLCAST_INTERRUPTIBLE", "nameplate1")
		look(partsOf("nameplate1"), "plate-cast", "hand")
	end)

	it("keeps its measures and the edges of the timer at 50, 100 and 200 % (SPEC-10 §10)", function()
		show("nameplate1", "orc")
		begin("nameplate1", "orc", "cast", { notInterruptible = false })
		local f = V().ForUnit("nameplate1")
		local p = f.parts
		for _, scale in ipairs({ 0.5, 1, 2 }) do
			setting("scale", scale)
			eq(f:GetScale(), scale)
			eq(p.cast:GetHeight(), 15)
			local _, _, _, left, top = p.castBar:GetPoint(1)
			local _, _, _, right, bottom = p.castBar:GetPoint(2)
			eq(left, 15, "after the spell's icon")
			near(right, -15 - p.hair, 1e-9, "before the square")
			near(top, -p.hair, 1e-9); near(bottom, p.hair, 1e-9)
			look(p, "plate-cast", "hand")
		end
	end)
end)

-- The tools of X1 (Data/AbilityBook.lua): one ready, all on cooldown, none known, not readable.
describe("the stopwatch: every tool that stops a cast is on cooldown (M18.9)", function()
	local KICK, KIDNEY = 1766, 8643
	local function tools(M)
		world(M)
		M.features = { plates = true, coach = true, monitor = true, classadvice = true, tactics = true }
		M.player.class = "ROGUE"
	end
	before_boot(tools)

	local function learn(...)
		Mock.spells.Learn(...)
		Mock.Fire("SPELLS_CHANGED")
		Mock.Advance(1.1)
	end
	local function cooldown(id, seconds)
		Mock.spells.Cooldown(id, seconds)
		Mock.Fire("SPELL_UPDATE_COOLDOWN")
	end
	local function cast(value)
		show("nameplate1", "orc")
		begin("nameplate1", "orc", "cast", { notInterruptible = value })
		return partsOf("nameplate1")
	end
	local function asked() return Mock.spells.calls.GetSpellCooldownDuration or 0 end

	it("shows when the only tool is on cooldown, and the hand at once when it is back, with no event", function()
		learn(KICK)
		cooldown(KICK, 3)
		local p = cast(false)
		look(p, "plate-cast-cooling", "stopwatch")
		Mock.Advance(2.8)
		look(p, "plate-cast-cooling", "stopwatch")
		Mock.Advance(0.4)
		look(p, "plate-cast", "hand")
	end)

	it("comes and goes with the events during the cast, without waiting for the second of the advice", function()
		learn(KICK)
		local p = cast(false)
		look(p, "plate-cast", "hand")
		cooldown(KICK, 10)
		look(p, "plate-cast-cooling", "stopwatch")
		cooldown(KICK, 0)
		look(p, "plate-cast", "hand")
	end)

	it("is a hand while another tool is ready: the stun with the interrupt on cooldown", function()
		learn(KICK, KIDNEY)
		cooldown(KICK, 10)
		local p = cast(false)
		look(p, "plate-cast", "hand")
		cooldown(KIDNEY, 4)
		look(p, "plate-cast-cooling", "stopwatch")
		Mock.Advance(4.2)
		look(p, "plate-cast", "hand")
	end)

	it("is a hand without a known tool, and when the cooldown is not readable", function()
		look(cast(false), "plate-cast", "hand")
		learn(KICK)
		cooldown(KICK, 10)
		look(partsOf("nameplate1"), "plate-cast-cooling", "stopwatch")
		for _, mode in ipairs({ "secret", "values", "zero-secret", "nil", "error" }) do
			Mock.spells.Answer("cooldown", mode)
			Mock.Fire("SPELL_UPDATE_COOLDOWN")
			look(partsOf("nameplate1"), "plate-cast", "hand")
		end
		eq(Mock.ns.Bus.errorCount, 0)
	end)

	it("asks again every second when only the time left is hidden", function()
		learn(KICK)
		Mock.spells.Answer("cooldown", "left-secret")
		cooldown(KICK, 2.5)
		local p = cast(false)
		look(p, "plate-cast-cooling", "stopwatch")
		Mock.Advance(3.1)
		look(p, "plate-cast", "hand")
	end)

	it("changes neither the lock nor a cast nobody knows about", function()
		learn(KICK)
		cooldown(KICK, 10)
		look(cast(true), "plate-cast-locked", "lock")
		entity("orc").cast.notInterruptible = nil
		fire("UNIT_SPELLCAST_INTERRUPTIBLE", "nameplate1")
		look(partsOf("nameplate1"), "plate-cast-unknown", "question")
	end)

	it("gives the game the stopwatch and its colour when the flag is secret", function()
		learn(KICK)
		cooldown(KICK, 2)
		Mock.plates.Answer("orc", "lock", "secret")
		local p = cast(false)
		local r, g, b = Th().Color("plate-cast-cooling")
		local other = Mock.Look(p.castFill).vertexFromBoolean[3]
		near(other.r, r, 1e-6); near(other.g, g, 1e-6); near(other.b, b, 1e-6)
		deepEq({ p.sign:GetTexCoord() }, { Mock.ns.Assets.IconCoords("stopwatch") })
		Mock.Advance(2.2)
		r, g, b = Th().Color("plate-cast")
		other = Mock.Look(p.castFill).vertexFromBoolean[3]
		near(other.r, r, 1e-6); near(other.g, g, 1e-6); near(other.b, b, 1e-6)
		deepEq({ p.sign:GetTexCoord() }, { Mock.ns.Assets.IconCoords("hand") })
	end)

	it("asks the client nothing at the events while no cast bar is on screen, and little with forty", function()
		learn(KICK, KIDNEY)
		cooldown(KICK, 10)
		local before = asked()
		for _ = 1, 20 do Mock.Fire("SPELL_UPDATE_COOLDOWN") end
		eq(asked(), before)
		for i = 1, 40 do
			Mock.units.Add("m" .. i, { name = "Mob " .. i, hostile = true })
			show("nameplate" .. i, "m" .. i)
			begin("nameplate" .. i, "m" .. i, "cast", { notInterruptible = false })
		end
		truthy(asked() - before <= 6, "one answer for every plate: " .. (asked() - before))
		before = asked()
		Mock.Fire("SPELL_UPDATE_COOLDOWN")
		truthy(asked() - before <= 6, "an event: " .. (asked() - before))
		for i = 1, 40 do finish("nameplate" .. i, "m" .. i, "UNIT_SPELLCAST_STOP") end
		before = asked()
		Mock.Fire("SPELL_UPDATE_COOLDOWN")
		eq(asked(), before, "no bar left, nothing asked")
	end)

	it("is a hand with the tactical advice off by its setting, and the stopwatch again when it is on", function()
		learn(KICK)
		cooldown(KICK, 30)
		local p = cast(false)
		look(p, "plate-cast-cooling", "stopwatch")
		Mock.ns.Config:Set("account.settings.tactics.enabled", false)
		look(p, "plate-cast", "hand")
		Mock.ns.Config:Set("account.settings.tactics.enabled", true)
		look(p, "plate-cast-cooling", "stopwatch")
	end)
end)

describe("the stopwatch with the switches off (M18.9)", function()
	for _, off in ipairs({ "tactics", "classadvice", "coach" }) do
		describe("`" .. off .. "`", function()
			before_boot(function(M)
				world(M)
				M.features = { plates = true, coach = true, monitor = true, classadvice = true, tactics = true }
				M.features[off] = false
				M.player.class = "ROGUE"
			end)
			it("is always a hand, and asks the client nothing", function()
				Mock.spells.Learn(1766)
				Mock.spells.Cooldown(1766, 30)
				Mock.Fire("SPELLS_CHANGED")
				Mock.Advance(1.1)
				local before = Mock.spells.calls.GetSpellCooldownDuration or 0
				show("nameplate1", "orc")
				begin("nameplate1", "orc", "cast", { notInterruptible = false })
				look(partsOf("nameplate1"), "plate-cast", "hand")
				eq(Mock.spells.calls.GetSpellCooldownDuration or 0, before)
			end)
		end)
	end
end)

describe("secret and missing answers of a cast (NP-04, NP-05, ADR 0024)", function()
	before_boot(on)

	it("hands a secret duration to the bar, never compared", function()
		Mock.plates.Strict()
		Mock.plates.Answer("orc", "duration", "secret")
		show("nameplate1", "orc")
		begin("nameplate1", "orc")
		local p = partsOf("nameplate1")
		truthy(shownBar(p))
		truthy(issecretvalue(Mock.Look(p.castBar).timer[1]))
		eq(Mock.plates.handed.SetTimerDuration, 1)
		truthy(p.castBar:IsShown())
		eq(Mock.ns.Bus.errorCount, 0)
	end)

	it("hands a secret name and icon over, and shows the bar: a secret answer is a cast", function()
		Mock.plates.Strict()
		Mock.plates.Answer("orc", "castInfo", "secret")
		Mock.plates.Answer("wolf", "channelInfo", "secret")
		entity("wolf").cast = { kind = "channel", notInterruptible = false }
		show("nameplate1", "orc")
		show("nameplate3", "wolf")   -- appears while channelling: found by a secret answer
		begin("nameplate1", "orc", "cast", { notInterruptible = true })
		for _, token in ipairs({ "nameplate1", "nameplate3" }) do
			local p = partsOf(token)
			truthy(shownBar(p), token)
			truthy(issecretvalue(p.spell:GetText()), token)
			for _, copy in ipairs(p.spellHalo) do truthy(issecretvalue(copy:GetText())) end
			truthy(issecretvalue(p.spellIcon:GetTexture()))
			truthy(p.lock:IsShown(), "a secret flag: the game's choice")
		end
		truthy(Mock.plates.handed.SetText >= 10)
		local lines = table.concat(R().DebugLines(), "\n")
		truthy(lines:find("casting 2 (answers secret 2)", 1, true), lines)
		eq(Mock.ns.Bus.errorCount, 0)
	end)

	it("shows the name on a bar without its fill when the duration fails", function()
		Mock.plates.Answer("orc", "duration", "error")
		show("nameplate1", "orc")
		begin("nameplate1", "orc", "cast", { name = "Frost Nova" })
		local p = partsOf("nameplate1")
		truthy(shownBar(p))
		falsy(p.castBar:IsShown(), "no fill")
		eq(p.spell:GetText(), "Frost Nova")
		eq(Parts().stats.untimed, 1)
		Mock.plates.Answer("orc", "duration", nil)
		finish("nameplate1", "orc", "UNIT_SPELLCAST_STOP")
		begin("nameplate1", "orc")
		truthy(p.castBar:IsShown(), "the fill again with a duration")
	end)

	it("shows no bar when the spell has no answer", function()
		show("nameplate1", "orc")
		fire("UNIT_SPELLCAST_START", "nameplate1")   -- the mock answers nil: no cast to show
		noBar(partsOf("nameplate1"))
		for _, mode in ipairs({ "nil", "error" }) do
			Mock.plates.Answer("orc", "castInfo", mode)
			begin("nameplate1", "orc")
			noBar(partsOf("nameplate1"), mode)
			finish("nameplate1", "orc", "UNIT_SPELLCAST_STOP")
		end
		eq(Parts().stats.castHidden, 3)
	end)

	it("shows no bar when the client has no cast functions", function()
		Mock.Remove("UnitCastingInfo")
		show("nameplate1", "orc")
		begin("nameplate1", "orc")
		noBar(partsOf("nameplate1"))
		eq(Mock.ns.Bus.errorCount, 0)
	end)
end)

describe("no OnUpdate (NP-15)", function()
	before_boot(on)

	it("sets no OnUpdate on any frame of the plates: the game animates the bar", function()
		show("nameplate1", "orc")
		begin("nameplate1", "orc")
		local f = V().ForUnit("nameplate1")
		local p = f.parts
		for _, w in ipairs({ f, p.bar, p.over, p.cast, p.castBar }) do isNil(w:GetScript("OnUpdate")) end
		local list = {}
		local function walk(w)
			list[#list + 1] = w
			for _, child in ipairs(Mock.Parts(w)) do walk(child) end
		end
		walk(f)
		for _, w in ipairs(list) do isNil(Mock.Script(w, "OnUpdate")) end
		truthy(#list >= 5)
	end)
end)

describe("the setting `plates.cast` (SPEC-10 §10)", function()
	before_boot(on)

	it("registers the cast events with the plates on and the key missing (on)", function()
		truthy(V().Active())
		for _, event in ipairs(R().CAST_EVENTS) do truthy(R().registered[event], event) end
		truthy(R().casts)
	end)

	it("off: no cast event registered, the bars going ended, nothing read; on again: the casts going shown", function()
		local got = record()
		show("nameplate1", "orc")
		begin("nameplate1", "orc")
		local p = partsOf("nameplate1")
		setting("cast", false)
		for _, event in ipairs(R().CAST_EVENTS) do
			falsy(R().registered[event], event)
			eq(Mock.Listeners(event), 0, event)
		end
		noBar(p)
		eq(got[#got], "PLATE_CAST_ENDED nameplate1 cast removed")
		local reads = R().stats.reads
		show("nameplate3", "wolf")
		entity("wolf").cast = { kind = "cast" }
		fire("UNIT_SPELLCAST_START", "nameplate3")
		noBar(partsOf("nameplate3"))
		eq(R().stats.reads - reads, 12, "only the questions of the new plate, no cast read")
		setting("cast", true)
		truthy(shownBar(p), "the cast still going")
		truthy(shownBar(partsOf("nameplate3")))
	end)
end)

describe("with the switch off or the pre-aggro alone (NP-09)", function()
	before_boot(world)

	it("registers no cast event", function()
		falsy(V().Active())
		R().Want("preaggro", true)
		show("nameplate1", "orc")
		begin("nameplate1", "orc")
		for _, event in ipairs(R().CAST_EVENTS) do falsy(R().registered[event], event) end
		falsy(R().Entry("nameplate1").cast)
		falsy(R().Want("plates", true) and R().casts, "the switch refuses the plates")
		R().Want("preaggro", false)
	end)
end)

describe("the Bus and /atw debug (NP-12)", function()
	before_boot(on)

	it("carry a token and fixed words, never a spell's name, id or icon", function()
		local args = {}
		for _, event in ipairs({ "PLATE_CAST_STARTED", "PLATE_CAST_ENDED", "PLATE_UPDATE" }) do
			Mock.ns.Bus.On(event, function(...)
				local n = select("#", ...)
				args[#args + 1] = { event = event, n = n, ... }
			end)
		end
		show("nameplate1", "orc")
		begin("nameplate1", "orc", "cast", { name = "Secret Plans", texture = 999, spellID = 4242 })
		fire("UNIT_SPELLCAST_DELAYED", "nameplate1")
		fire("UNIT_SPELLCAST_NOT_INTERRUPTIBLE", "nameplate1")
		finish("nameplate1", "orc", "UNIT_SPELLCAST_INTERRUPTED")
		local kinds = { cast = true, channel = true }
		local ends = {}
		for _, why in ipairs(R().CAST_ENDS) do ends[why] = true end
		local seen = { PLATE_CAST_STARTED = 0, PLATE_CAST_ENDED = 0, PLATE_UPDATE = 0 }
		for _, a in ipairs(args) do
			seen[a.event] = seen[a.event] + 1
			eq(a[1], "nameplate1")
			if a.event == "PLATE_CAST_STARTED" then
				eq(a.n, 2); truthy(kinds[a[2]])
			elseif a.event == "PLATE_CAST_ENDED" then
				eq(a.n, 3); truthy(kinds[a[2]]); truthy(ends[a[3]])
			else
				eq(a.n, 2); truthy(a[2] == "cast" or a[2] == "lock" or a[2] == "health", tostring(a[2]))
			end
		end
		deepEq(seen, { PLATE_CAST_STARTED = 1, PLATE_CAST_ENDED = 1, PLATE_UPDATE = 2 })
		local lines = table.concat(R().DebugLines(), "\n")
		falsy(lines:find("Secret Plans", 1, true))
		falsy(lines:find("4242", 1, true))
		truthy(lines:find("casts: on · casting 0 (answers secret 0) · started 1, ended 1 (stop 0, interrupted 1, "
			.. "failed 0, removed 0), updates 2", 1, true), lines)
	end)
end)

-- The disc across the left edge reaches 4 points under the bar, as far as the cast bar starts: it is over every bar, the
-- target's line, the contour and the hatch, whatever is shown, and the texts are over it. Drawn in the order of the
-- client: the frame's level first (a frame over another draws all its regions over the other's), then the layer, then
-- the sublevel; two regions at the same level of different frames have no order, so they must differ.
describe("the disc over the bars (SPEC-10 §7.1)", function()
	before_boot(on)

	local LAYERS = { BACKGROUND = 1, BORDER = 2, ARTWORK = 3, OVERLAY = 4, HIGHLIGHT = 5 }
	local function rank(region)
		local parent = region:GetParent()
		return { parent:GetFrameLevel(), LAYERS[region:GetDrawLayer() or "ARTWORK"], select(2, region:GetDrawLayer()) or 0 }
	end
	local function over(a, b, note)
		local x, y = rank(a), rank(b)
		for i = 1, 3 do
			if x[i] ~= y[i] then
				truthy(x[i] > y[i], note .. ": " .. table.concat(x, ".") .. " is not over " .. table.concat(y, "."))
				return
			end
		end
		fail(note .. ": the same rank " .. table.concat(x, "."))
	end
	local function frameOver(a, b, note)
		truthy(a:GetFrameLevel() > b:GetFrameLevel(), note .. ": " .. a:GetFrameLevel() .. " is not over " .. b:GetFrameLevel())
	end

	it("is over the target's line, the contour, the hatch, the health and the cast bar, all shown together", function()
		local plate = show("nameplate1", "orc")
		Mock.units.Target("player", "orc")
		begin("nameplate1", "orc", "cast", { name = "Shadow Bolt", texture = 136197, notInterruptible = true })
		local p = partsOf("nameplate1")
		-- the line, the cast bar and its lock are really there; the contour and the hatch are shown for the test
		truthy(p.target:IsShown()); truthy(p.cast:IsShown()); eq(p.lock:GetAlpha(), 1)
		for _, region in ipairs({ p.ring, p.disc, p.icon }) do
			for _, t in ipairs(p.contour) do over(region, t, "the contour") end
			over(region, p.target, "the target's line")
			over(region, p.hatch, "the hatch")
			over(region, p.back, "the back of the bar")
			over(region, p.castBack, "the back of the cast bar")
			over(region, p.spellIcon, "the spell's icon")
			for _, t in ipairs({ p.square, p.lock, p.sign }) do over(region, t, "the square and its symbols") end
			frameOver(region:GetParent(), p.bar, "the health bar")
			frameOver(region:GetParent(), p.cast, "the cast bar")
			frameOver(region:GetParent(), p.castBar, "the cast bar's timer")
			frameOver(region:GetParent(), p.spellIcon:GetParent(), "the cast bar's icon and name")
		end
		over(p.disc, p.ring, "the disc over its ring")
		over(p.icon, p.disc, "the icon over the disc")
		-- the texts are over the disc and the ring (the disc's own icon is over them: they never share a place)
		for _, text in ipairs({ p.name, p.level, p.marker }) do
			over(text, p.ring, "the texts"); over(text, p.disc, "the texts")
		end
	end)

	it("reaches no further under the bar than the cast bar starts, and stays clear of the badge", function()
		local Parts = Parts()
		-- the bar is 10 high and the disc 18 across its middle: 4 points under it, where the cast bar starts
		eq(Parts.DISC / 2 - 10 / 2, Parts.CAST_GAP, "the disc's lowest point is the cast bar's top")
		-- the badge's right edge, from the bar's left edge, is past the ring's
		truthy(Parts.SLOTS.badge.right + Parts.DISC / 2 <= -2, "two points between the badge and the ring")
	end)
end)
