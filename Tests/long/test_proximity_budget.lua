-- What the proximity may cost (run_tests.py --long, SPEC-11 §13.3, M21.4): one step with 40 hostile plates (8 of them
-- read: the seven questions, a band with its 12 questions, the levels, the kind) costs at most 110 000 instructions, half a
-- tick of the monitor (Tests/long/test_monitor_budget.lua), and allocates nothing after the warm-up (48 bytes, the smallest
-- of three measures), both with nothing changing and with every row read changing. The first step (the registry's sweep)
-- and the first band (the rebuild of the questions, up to 300 000) are not steps of that kind: they are measured apart,
-- against the frame. As for the monitor (SPEC-01 §5.1) the game functions are constant answers, so what is measured is the
-- addon: the mock's own search of a unit and its log are not its cost. Offline numbers: the cost in the game is P10's.

-- M28.3: the count leaves the mock client out, so each limit was lowered to keep the room above the measured value
-- that it had on main, where the mock was counted (2027-01-02: old limit; main -> now, of the measure with the least
-- room).
-- BUDGET: 110 000; 88 170 -> 52 838. FRAME: 1 000 000; 376 900 -> 157 300.
local BUDGET = { instructions = 74600, bytes = 48 }
local FRAME = 780400
local STEPS = 50

local function PX() return Mock.ns.Proximity end

before_boot(function(M)
	-- without the player's switches: the bands are asked for here with the panel's setting off
	M.features = { proximity = true, rangebands = true, vigilwarden = true, featuretoggles = false }
	M.instance.Set({ type = "party" })
	for _, row in ipairs({ { 8149, 5 }, { 17626, 10 }, { 4559, 15 }, { 10645, 20 }, { 13289, 25 }, { 835, 30 }, { 18904, 35 },
		{ 4945, 40 }, { 221316, 45 } }) do M.ranges.Item(row[1], row[2]) end
	M.ranges.Learn(101, { max = 50 })   -- the twelfth question
	for i = 1, 40 do M.units.Add("m" .. i, { hostile = true, distance = 300 }) end
	M.ranges.quiet = true
end)

-- The game's functions as constant answers: hostile mobs of level 60 (`high`: 100 and elite), beyond every range.
local high = false
local function constant()
	local function yes() return true end
	local function no() return false end
	UnitExists, UnitCanAttack = yes, yes
	for _, name in ipairs({ "UnitIsPlayer", "UnitPlayerControlled", "UnitIsDead", "UnitIsTapDenied", "UnitAffectingCombat",
		"UnitIsBossMob", "CheckInteractDistance" }) do _G[name] = no end
	UnitReaction = function() return 2 end
	UnitClassification = function() return high and "elite" or "normal" end
	UnitLevel = function(unit) return high and unit ~= "player" and 100 or 60 end
	UnitQuestTrivialLevelRange = function() return 8 end
	C_Item.IsItemInRange, C_Spell.IsSpellInRange = no, no
end

local function step()
	Mock.StepClock(0.2)
	PX().Step()
end

-- 40 plates on screen, the consumer there, the tick stopped: the test steps by itself.
local function forty()
	for i = 1, 40 do Mock.plates.Show("nameplate" .. i, "m" .. i) end
	truthy(PX().Want("panel", true))
	Mock.ns.Scheduler.Stop(PX().TICK)
end

local function grownBy(work)
	local grown = math.huge
	for _ = 1, 3 do
		collectgarbage("collect")
		collectgarbage("stop")
		work()
		local before = collectgarbage("count")
		for _ = 1, STEPS do work() end
		grown = math.min(grown, collectgarbage("count") - before)
		collectgarbage("restart")
	end
	return grown * 1024 / STEPS
end

describe("one step with 40 hostile plates (SPEC-11 §13.3)", function()
	it("the first two steps, the sweep and the rebuild, stay inside a frame", function()
		for i = 1, 200 do Mock.ranges.Learn(1000 + i, { max = 5 * (i % 9) }) end
		forty()
		local sweep = T.instructions(step)
		eq(PX().stats.reads, 0)
		local ids = {}   -- the mock's own walk over the book is not the addon's cost (Tests/test_range_bands.lua)
		for i = 1, 200 do ids[i] = 1000 + i end
		C_SpellBook.GetNumSpellBookSkillLines = function() return 1 end
		C_SpellBook.GetSpellBookSkillLineInfo = function() return { itemIndexOffset = 0, numSpellBookItems = 200 } end
		C_SpellBook.GetSpellBookItemType = function(slot) return 1, ids[slot], ids[slot] end
		local first = T.instructions(step)
		eq(PX().stats.bands, 8)
		T.log(("the step that opens the registry: %.0f instructions; the first bands with the rebuild: %.0f"):format(sweep, first))
		truthy(sweep <= FRAME, "sweep: " .. sweep)
		truthy(first <= FRAME, "first: " .. first)
	end)

	it("costs at most half a tick of the monitor and allocates nothing after the warm-up", function()
		forty()
		step()
		constant()
		for _ = 1, 12 do step() end
		eq(#Mock.ns.RangeBands.questions, 12)
		eq(select(2, PX().Rows()), 40)
		local bands = PX().stats.bands
		local work = T.instructions(function() for _ = 1, STEPS do step() end end) / STEPS
		eq((PX().stats.bands - bands) / STEPS, 8)
		T.log(("a step, nothing changing: %.0f instructions (budget %d)"):format(work, BUDGET.instructions))
		truthy(work <= BUDGET.instructions, "instructions: " .. work)
		local grown = grownBy(step)
		T.log(("a step, nothing changing: %.1f bytes allocated (budget %d)"):format(grown, BUDGET.bytes))
		truthy(grown <= BUDGET.bytes, "bytes: " .. grown)
	end)

	it("the same with every row read changing its state and its place", function()
		forty()
		step()
		constant()
		local n = 0
		local function storm()   -- a turn is 5 steps: each turn every mob passes from far to careful, or back
			high = math.floor(n / 5) % 2 == 0
			n = n + 1
			step()
		end
		for _ = 1, 20 do storm() end
		local emitted = PX().stats.emitted
		local work = T.instructions(function() for _ = 1, STEPS do storm() end end) / STEPS
		eq(PX().stats.emitted - emitted, STEPS, "an update a step")
		T.log(("a step, every row read changing: %.0f instructions (budget %d)"):format(work, BUDGET.instructions))
		truthy(work <= BUDGET.instructions, "instructions: " .. work)
		local grown = grownBy(storm)
		T.log(("a step, every row read changing: %.1f bytes allocated (budget %d)"):format(grown, BUDGET.bytes))
		truthy(grown <= BUDGET.bytes, "bytes: " .. grown)
	end)
end)

-- The rest guard (M21.7): armed, standing still for 10 s, so that the turns change every row between Far and May pull.
describe("one step with the rest guard on (SPEC-11 §8, §13.3)", function()
	it("costs no more than the step's limit and allocates nothing", function()
		forty()
		step()
		constant()
		IsPlayerMoving = function() return false end
		UnitIsAFK = function() return false end
		IsStealthed = function() return false end
		PX().SetGuard(true)
		local n = 0
		local function storm()
			high = math.floor(n / 5) % 2 == 0
			n = n + 1
			step()
		end
		for _ = 1, 70 do storm() end
		eq(PX().Guard(), true)
		local work = T.instructions(function() for _ = 1, STEPS do storm() end end) / STEPS
		T.log(("a step with the guard on, every row changing: %.0f instructions (budget %d)"):format(work, BUDGET.instructions))
		truthy(work <= BUDGET.instructions, "instructions: " .. work)
		local grown = grownBy(storm)
		T.log(("a step with the guard on: %.1f bytes allocated (budget %d)"):format(grown, BUDGET.bytes))
		truthy(grown <= BUDGET.bytes, "bytes: " .. grown)
	end)
end)

-- The panel's draw (M21.5): five rows changed, at most 60 000 instructions a step (SPEC-11 §13.3). Measured with the
-- module's part on: the panel draws on each PROXIMITY_UPDATED, inside the step.
describe("the draw of the panel with every row changing (SPEC-11 §13.3)", function()
	it("costs at most 60 000 instructions a draw", function()
		truthy(Mock.ns.Config:Set("account.settings.vigil.proximity.enabled", true))
		for i = 1, 40 do Mock.plates.Show("nameplate" .. i, "m" .. i) end
		Mock.ns.Scheduler.Stop(PX().TICK)
		step()
		constant()
		for _ = 1, 12 do step() end
		local panel = Mock.moduleNs["AzerothThreatwarden_Vigilwarden"].panel
		truthy(panel.frame:IsShown())
		local rows = PX().Rows()
		local n = 0
		local function change()
			n = n + 1
			for k = 1, 5 do
				local row = rows[k]
				row.state = n % 2 == 0 and "far" or "careful"
				row.lo, row.hi, row.radius = 20 + n % 7, 25 + n % 7, 20 + n % 5
				row.level = 60 + n % 3
			end
			panel.Redraw()
		end
		for _ = 1, 4 do change() end
		local work = T.instructions(function() for _ = 1, STEPS do change() end end) / STEPS
		T.log(("the panel, five rows changed: %.0f instructions a draw (budget 56600)"):format(work))
		truthy(work <= 56600, "instructions: " .. work)   -- M28.3: 60 000; 9 870 -> 6 490
	end)
end)

-- The buttons over the rows (M21.8, SPEC-11 §10): the same draw with five of them, with nothing of theirs to write (what
-- every draw pays) and with every row naming another mob (five macros written again).
describe("the draw of the panel with the buttons of the click (SPEC-11 §13.3)", function()
	before_boot(function(M) M.features.clicktarget = true end)

	it("stays inside the same 60 000 instructions, also with every macro written again", function()
		forty()
		step()
		constant()
		truthy(Mock.ns.Config:Set("account.settings.vigil.proximity.enabled", true))
		Mock.ns.Scheduler.Stop(PX().TICK)
		for _ = 1, 20 do step() end
		local module = Mock.moduleNs["AzerothThreatwarden_Vigilwarden"]
		local panel, target = module.panel, module.target
		truthy(panel.frame:IsShown())
		target.Sync()
		eq(target.stats.made, 5)
		local round = 0
		UnitName = function(unit) return "Mob " .. unit .. " " .. round end
		panel.Redraw()
		local idle = T.instructions(function() for _ = 1, STEPS do panel.Redraw() end end) / STEPS
		local written = target.stats.written
		local work = T.instructions(function()
			for _ = 1, STEPS do
				round = round + 1
				panel.Redraw()
			end
		end) / STEPS
		eq(target.stats.written, written + 5 * STEPS)
		T.log(("the panel with five buttons: %.0f instructions a draw, %.0f with every name changing (budget 55600)"):format(
			idle, work))
		truthy(work <= 55600, "instructions: " .. work)   -- M28.3: 60 000; 10 332 -> 5 936
		eq(#Mock.errors, 0)
	end)
end)
