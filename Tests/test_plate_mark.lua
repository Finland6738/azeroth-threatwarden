-- The mark of the nearest aggro risk on a nameplate (M21.6, SPEC-10 §17, SPEC-11 §7, §13.4; issue #208; ADR 0026, 0031):
-- at most one mob, the worst one, from Data/Proximity.lua (VIGIL_MARK_CHANGED), the hand that changes only after 1 s or
-- for a worse state; never in combat or as a ghost; drawn by Plateswarden's UI/NearMark.lua only with both modules loaded
-- and on and `plates.vigilMark`; its place, its shape, its dark colours and *Words only*. Invented mobs (ADR 0013).

local PLATES = "AzerothThreatwarden_Plateswarden"
local VIGIL = "AzerothThreatwarden_Vigilwarden"
local ITEMS = { { 8149, 5 }, { 17626, 10 }, { 4559, 15 }, { 10645, 20 }, { 13289, 25 }, { 835, 30 }, { 18904, 35 },
	{ 4945, 40 }, { 221316, 45 } }
-- Distances of a level 60 mob and the state their band gives with the radius corrected to 18 (`on`): the items answer
-- every 5 yards, so only a radius off that step leaves a margin under 5 (careful).
local MAY, MAY_CLOSER, MAY_CLOSEST, CAREFUL, FAR = 17, 12, 3, 23, 33

local function PX() return Mock.ns.Proximity end
local function N() return Mock.ns.NearMark end
local function Th() return Mock.ns.Theme end
local function config() return Mock.ns.Config end
local function set(path, value) truthy(config():Set("account.settings." .. path, value), path) end
local function frame(n) return Mock.ns.PlateFrames.ForUnit("nameplate" .. n) end

local function setup(M)
	M.features = { plates = true, proximity = true, rangebands = true, vigilwarden = true, accessibility = true }
	for _, row in ipairs(ITEMS) do M.ranges.Item(row[1], row[2]) end
	M.instance.Set({ type = "party" })
end

local function mob(n, distance, def)
	def = def or {}
	def.hostile, def.distance = true, distance
	def.name = def.name or ("Grim " .. n)
	def.reaction = def.reaction or 2
	Mock.units.Add("m" .. n, def)
	Mock.plates.Show("nameplate" .. n, "m" .. n)
	return Mock.units.Get("m" .. n)
end

local function move(n, distance) Mock.units.Get("m" .. n).distance = distance end

-- Both settings on, and time for the first steps.
local function on()
	set("vigil.proximity.offset", -2)
	set("vigil.proximity.enabled", true)
	set("plates.vigilMark", true)
	Mock.Advance(1)
end

local function step() Mock.Advance(0.4) end

-- The plates that show the mark, as "n state".
local function marks()
	local out = {}
	for n = 1, 8 do
		local f = frame(n)
		local c = f and f.nearMark
		if c and c.shown and c.holder:IsShown() then out[#out + 1] = n .. " " .. c.state end
	end
	return out
end

local function record()
	local got = {}
	Mock.ns.Bus.On("VIGIL_MARK_CHANGED", function(...)
		eq(select("#", ...), 2)
		local unit, state = ...
		got[#got + 1] = tostring(unit) .. " " .. tostring(state)
	end)
	return got
end

local function same(got, want, message)
	for i = 1, 4 do
		truthy(math.abs((got[i] or 1) - (want[i] or 1)) < 1e-6, (message or "") .. " [" .. i .. "]")
	end
end

local function ink(token) local r, g, b, a = Th().Color(token, "nebula") return { r, g, b, a or 1 } end

local function noErrors()
	eq(Mock.ns.Bus.errorCount, 0)
	eq(#Mock.errors, 0)
end

describe("which mob is marked (SPEC-11 §7)", function()
	before_boot(setup)

	it("at most one plate: the worst state, then the smallest margin; none for Far", function()
		mob(1, FAR)
		on()
		deepEq(marks(), {})
		isNil(PX().Marked())
		mob(2, CAREFUL)
		step()
		deepEq(marks(), { "2 careful" })
		deepEq({ PX().Marked() }, { "nameplate2", "careful" })
		mob(3, MAY)
		step()
		deepEq(marks(), { "3 may" }, "a worse state takes it")
		mob(4, MAY_CLOSER)
		Mock.Advance(1.4)
		deepEq(marks(), { "4 may" }, "the smaller margin, once the other had it long enough")
		noErrors()
	end)

	it("passes between two mobs of the same state only after 1 s, a worse state at once", function()
		mob(1, MAY_CLOSER)
		mob(2, MAY)
		on()
		deepEq(marks(), { "1 may" })
		Mock.Advance(2)
		move(2, MAY_CLOSEST)
		step()
		deepEq(marks(), { "2 may" }, "held long enough: it moves at once")
		move(1, MAY_CLOSEST)
		move(2, MAY)
		Mock.Advance(0.4)
		deepEq(marks(), { "2 may" }, "just taken: it stays")
		Mock.Advance(0.8)
		deepEq(marks(), { "1 may" }, "a second later it passes, without any other change")
		eq(PX().HOLD, 1)
		move(1, CAREFUL)
		move(2, CAREFUL)
		Mock.Advance(2)
		local holder = PX().Marked()
		local other = holder == "nameplate1" and 2 or 1
		move(other, MAY)
		step()
		deepEq(marks(), { other .. " may" }, "a worse state takes it at once")
	end)

	it("says it on the Bus only when it changes, with a token and a state, never a name", function()
		local got = record()
		mob(1, MAY)
		on()
		Mock.Advance(2)
		deepEq(got, { "nameplate1 may" })
		move(1, CAREFUL)
		step()
		move(1, FAR)
		step()
		Mock.Advance(1)
		deepEq(got, { "nameplate1 may", "nameplate1 careful", "nil nil" })
	end)

	it("goes with its plate at once, and the token's next mob does not inherit it", function()
		local got = record()
		mob(1, MAY)
		on()
		Mock.plates.Hide("nameplate1")
		isNil(PX().Marked(), "said at PLATE_REMOVED, not at the next step")
		eq(got[#got], "nil nil")
		Mock.units.Add("new", { hostile = true, distance = FAR, reaction = 2, name = "Grim new" })
		Mock.plates.Show("nameplate1", "new")
		deepEq(marks(), {})
		Mock.Advance(1)
		deepEq(marks(), {})
	end)

	it("is never there in combat: the view hides it by itself at COMBAT_STARTED", function()
		mob(1, MAY)
		on()
		deepEq(marks(), { "1 may" })
		Mock.combat.Enter("m1")
		deepEq(marks(), {})
		isNil(PX().Marked())
		-- even with a mark still said (another order of the listeners), a view in a fight draws none
		local marked = PX().Marked
		PX().Marked = function() return "nameplate1", "may" end
		Mock.ns.Bus.Emit("VIGIL_MARK_CHANGED", "nameplate1", "may")
		deepEq(marks(), {})
		PX().Marked = marked
		Mock.combat.Leave()
		Mock.units.Get("m1").combat = false
		Mock.Advance(1)
		deepEq(marks(), { "1 may" })
		noErrors()
	end)

	it("goes as soon as the player's own combat flag says so, and stays away from a ghost", function()
		mob(1, MAY)
		on()
		Mock.units.Get("player").combat = true   -- before COMBAT_STARTED
		step()
		deepEq(marks(), {})
		Mock.units.Get("player").combat = false
		step()
		deepEq(marks(), { "1 may" })
		Mock.units.Get("player").ghost = true
		step()
		deepEq(marks(), {})
		isNil(PX().Marked())
		Mock.units.Get("player").ghost = false
		step()
		deepEq(marks(), { "1 may" })
	end)

	it("chooses no other mob when the worst has no plate of ours", function()
		mob(2, CAREFUL)
		Mock.units.Add("m1", { hostile = true, distance = MAY, reaction = 2, name = "Grim 1" })
		Mock.plates.Show("nameplate1", "m1", { noUnitFrame = true })
		on()
		eq(PX().Marked(), "nameplate1")
		deepEq(marks(), {})
		noErrors()
	end)
end)

describe("the mark on the plate (SPEC-10 §17.1)", function()
	before_boot(setup)

	it("is a disc of 16 at x 132, y 5 with the state's shape, 12 x 12, and no number", function()
		mob(1, MAY)
		on()
		local f = frame(1)
		local c = f.nearMark
		local point, to, toPoint, x, y = c.holder:GetPoint(1)
		eq(point, "CENTER")
		eq(toPoint, "TOPLEFT")
		truthy(to == f, "anchored to our frame")
		eq(x, 132)
		eq(y, -5)
		eq(c.holder:GetWidth(), 16)
		eq(c.holder:GetHeight(), 16)
		falsy(c.holder:IsMouseEnabled())
		truthy(c.icon.disc:IsShown())
		same({ c.icon.disc:GetVertexColor() }, ink("plate-disc"))
		eq(c.icon.mark:GetWidth(), 12)
		eq(c.icon.mark:GetHeight(), 12)
		deepEq(Mock.Look(c.icon.mark).texCoord, { Mock.ns.Assets.IconCoords("near-may") })
		same({ c.icon.mark:GetVertexColor() }, ink("near-may"))
		isNil(c.word, "no text with the icons")
		move(1, CAREFUL)
		step()
		deepEq(Mock.Look(c.icon.mark).texCoord, { Mock.ns.Assets.IconCoords("near-careful") })
		same({ c.icon.mark:GetVertexColor() }, ink("near-careful"))
		eq(N().stats.built, 1, "made once for a plate")
	end)

	it("keeps the dark values in the light theme and follows the palette", function()
		mob(1, MAY)
		on()
		local mark = frame(1).nearMark.icon.mark
		set("theme", "aurora")
		same({ mark:GetVertexColor() }, ink("near-may"), "aurora")
		local light = { Th().Color("near-may", "aurora") }
		truthy(math.abs(light[1] - ink("near-may")[1]) > 0.1, "the light value is another one")
		local standard = ink("near-may")
		set("palette", "redgreen")
		truthy(math.abs(standard[3] - ink("near-may")[3]) > 0.01 or math.abs(standard[2] - ink("near-may")[2]) > 0.01)
		same({ mark:GetVertexColor() }, ink("near-may"), "redgreen")
		noErrors()
	end)

	it("says the state in words in Words only, from x 126, at most 92 wide, without the disc", function()
		mob(1, MAY)
		on()
		set("marks", "text")
		local f = frame(1)
		local c = f.nearMark
		truthy(c.shown)
		truthy(c.word.region:IsShown())
		eq(c.word.region:GetText(), "May pull")
		falsy(c.icon.disc:IsShown())
		falsy(c.icon.mark:IsShown())
		local point, to, toPoint, x, y = c.word.region:GetPoint(1)
		eq(point, "LEFT")
		eq(toPoint, "TOPLEFT")
		truthy(to == f)
		eq(x, 126)
		eq(y, -5)
		truthy(c.word.region:GetWidth() <= 92)
		same({ c.word.region:GetTextColor() }, ink("near-may"))
		for _, copy in ipairs(c.word.copies) do
			truthy(copy:IsShown())
			eq(copy:GetText(), "May pull")
		end
		move(1, CAREFUL)
		step()
		eq(c.word.region:GetText(), "Careful")
		same({ c.word.region:GetTextColor() }, ink("near-careful"))
		set("theme", "aurora")
		same({ c.word.region:GetTextColor() }, ink("near-careful"), "aurora")
		set("marks", "both")
		truthy(c.icon.mark:IsShown())
		falsy(c.word.region:IsShown())
		for _, copy in ipairs(c.word.copies) do falsy(copy:IsShown()) end
		noErrors()
	end)

	it("costs a change at most 2000 instructions and no byte after the warm-up (SPEC-10 §17.2)", function()
		mob(1, MAY)
		mob(2, CAREFUL)
		on()
		Mock.ns.Scheduler.Stop(PX().TICK)
		local emit = Mock.ns.Bus.Emit
		local function change(n)
			local unit = "nameplate" .. n
			PX().Marked = function() return unit, "may" end
			emit("VIGIL_MARK_CHANGED", unit, "may")
		end
		local one, two = function() return "nameplate1", "may" end, function() return "nameplate2", "may" end
		Mock.QuietWidgets()   -- what is counted is the addon's work and not the mock's
		change(1)
		change(2)
		local function turn()
			PX().Marked = one
			emit("VIGIL_MARK_CHANGED", "nameplate1", "may")
			PX().Marked = two
			emit("VIGIL_MARK_CHANGED", "nameplate2", "may")
		end
		turn()
		local work = T.instructions(function() for _ = 1, 20 do turn() end end) / 40
		T.log(("a change of the plate mark: %.0f instructions (budget 1670)"):format(work))
		-- M28.3, the mock not counted: 2 000; main 560 -> now 230
		truthy(work <= 1670, "instructions: " .. work)
		local grown = math.huge
		for _ = 1, 3 do
			collectgarbage("collect")
			collectgarbage("stop")
			turn()
			local before = collectgarbage("count")
			for _ = 1, 50 do turn() end
			grown = math.min(grown, collectgarbage("count") - before)
			collectgarbage("restart")
		end
		truthy(grown * 1024 / 100 <= 48, "bytes a change: " .. grown * 1024 / 100)
	end)
end)

describe("only with both modules loaded and on (SPEC-11 §7)", function()
	before_boot(setup)

	it("is off by default: the data choose a mob, nothing is drawn or made", function()
		mob(1, MAY)
		set("vigil.proximity.enabled", true)
		Mock.Advance(1)
		eq(config().PLATES_DEFAULTS.vigilMark, false)
		eq(PX().Marked(), "nameplate1")
		deepEq(marks(), {})
		eq(N().stats.built, 0)
	end)

	it("shows and hides at once with its setting", function()
		mob(1, MAY)
		on()
		set("plates.vigilMark", false)
		deepEq(marks(), {})
		set("plates.vigilMark", true)
		deepEq(marks(), { "1 may" }, "the mark the data already had")
	end)

	it("goes with Vigilwarden off, its proximity off, and comes back", function()
		mob(1, MAY)
		on()
		for _, path in ipairs({ "vigil.enabled", "vigil.proximity.enabled" }) do
			set(path, false)
			deepEq(marks(), {}, path)
			isNil(PX().Marked(), path)
			set(path, true)
			Mock.Advance(1)
			deepEq(marks(), { "1 may" }, path)
		end
	end)

	it("goes with Plateswarden off and comes back with the plates", function()
		mob(1, MAY)
		on()
		set("plates.enabled", false)
		isNil(frame(1))
		isNil(N().Owner())
		set("plates.enabled", true)
		deepEq(marks(), { "1 may" })
	end)

	it("draws nothing without the Vigilwarden module", function()
		T.boot(function(M)
			setup(M)
			M.addons = { [VIGIL] = false }
		end)
		mob(1, MAY)
		set("vigil.proximity.enabled", true)
		set("plates.vigilMark", true)
		Mock.Advance(1)
		isNil(PX().Marked())
		deepEq(marks(), {})
		noErrors()
	end)

	it("is nothing without Plateswarden: the data go on", function()
		T.boot(function(M)
			setup(M)
			M.addons = { [PLATES] = false }
		end)
		mob(1, MAY)
		set("vigil.proximity.enabled", true)
		set("plates.vigilMark", true)
		Mock.Advance(1)
		eq(PX().Marked(), "nameplate1")
		isNil(Mock.ns.NearMark)
		noErrors()
	end)

	it("with a proximity switch off nothing listens and nothing is made", function()
		T.boot(function(M)
			setup(M)
			M.features.proximity = false
		end)
		mob(1, MAY)
		set("plates.vigilMark", true)
		Mock.Advance(1)
		eq(Mock.ns.Bus.ListenerCount("VIGIL_MARK_CHANGED"), 0)
		deepEq(marks(), {})
		eq(N().stats.built, 0)
		noErrors()
	end)
end)
