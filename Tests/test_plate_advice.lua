-- The advice above a plate's name (M15.5, M15.7; SPEC-10 §15.7; D61, Q82, Q99): ONE ADVICE PER PLATE. Every plate with
-- a WARNING or DANGER badge shows the short form of the rule that wins on its own record (the strip's rules, the
-- priorities and the cooldowns per plate), in the colour of its badge; the plate of the mob the strip speaks about has
-- the strip's tip instead (the `coach` mark alone for a tip without a short form, nothing for A1 or a demo tip); a SAFE
-- plate none, except that mob's under Q99; nothing with the Coach off or `plates.advice` off. Data/PlateThreat.lua says
-- which advice (the slot's `advice` and `tool`), the module's UI/PlateThreat.lua draws it.

local function on(M)
	M.features = { plates = true, platethreat = true, monitor = true, coach = true, alerts = false, recording = false,
		multitarget = false, rolesignals = false }
end
before_boot(on)

local P = "account.settings.plates."

local function PT() return Mock.ns.PlateThreat end
local function CO() return Mock.ns.Coach end
local function Th() return Mock.ns.Theme end
local function L() return Mock.ns.L end
local function frame(token) return Mock.ns.PlateFrames.ForUnit(token) end
local function set(key, value) truthy(Mock.ns.Config:Set(key, value), key) end

-- The advice line drawn on a plate: { mark, word, text, color }, or nil when none is on screen.
local function line(token)
	local f = frame(token)
	local a = f and f.threat and f.threat.advice
	if not (a and a.shown and a.line:IsShown()) then return nil end
	local out = {}
	if a.icon.shown and a.icon.region:IsShown() then
		out.mark = a.icon.name
		out.color = { a.icon.region:GetVertexColor() }
	end
	if a.word and a.word.shown and a.word.region:IsShown() then out.word = a.word.region:GetText() end
	if a.text.shown and a.text.region:IsShown() then
		out.text = a.text.region:GetText()
		out.color = { a.text.region:GetTextColor() }
	end
	return out
end

local TOKENS = { "nameplate1", "nameplate2", "nameplate3" }

-- The plates with an advice on screen, as "nameplate1".
local function withAdvice()
	local out = {}
	for _, token in ipairs(TOKENS) do
		if line(token) then out[#out + 1] = token end
	end
	return table.concat(out, " ")
end

local function colour(token)
	local r, g, b, a = Th().Color(token)
	return { r, g, b, a }
end

local function newPull(def)
	def = def or {}
	return Fight.new{
		player = def.player or { class = "MAGE", role = "DAMAGER", ranged = true },
		party = def.party or {
			{ key = "tank", class = "WARRIOR", role = "TANK", name = "Bram" },
			{ key = "healer", class = "PRIEST", role = "HEALER", name = "Sela" },
		},
		mobs = { { key = "boss", tokens = { "target" }, name = "Gorrak" }, { key = "add", name = "Imp" } },
	}
end

-- The tank holds both mobs, the player at 85 % of the boss (the target, the monitored mob); both plates shown.
local function engage(player, def)
	local pull = newPull(def)
	pull:start():threat("boss", "tank", 1000):threat("boss", "player", player or { raw = 1100, scaled = 85 })
		:threat("add", "tank", 1000):threat("add", "player", 400)
	Mock.plates.Show("nameplate1", "boss")
	Mock.plates.Show("nameplate2", "add")
	return pull
end

-- A tip written by hand, shown as the Coach's current one (nil: none).
local function tell(tip)
	CO().Current = function() return tip end
	Mock.ns.Bus.Emit("COACH_TIP", tip)
end
local function tipFor(message, about, rule)
	return { rule = rule or "D4", message = message, about = about, demo = false }
end
local function keyOf(token) return PT().Of(token).mobKey end

describe("the advice in a fight (SPEC-10 §15.7)", function()
	it("puts the short form on the plate of its mob, and none on the SAFE plate", function()
		engage()
		Mock.Advance(2)
		local tip = CO().Current()
		eq(tip.rule, "D4")
		eq(tip.about, keyOf("nameplate1"))
		eq(withAdvice(), "nameplate1")
		eq(PT().AdviceCount(), 1)
		eq(PT().Of("nameplate1").advice, "COACH_SHORT_WARNING")
		eq(PT().Of("nameplate2").advice, false)
		local a = line("nameplate1")
		eq(a.mark, "coach")
		eq(a.text, "Ease off")
		deepEq(a.color, colour("state-warning"), "the colour of the badge")
		deepEq({ frame("nameplate1").threat.advice.icon.region:GetVertexColor() }, colour("state-warning"))
		eq(frame("nameplate1").threat.badge:GetState(), "warning")
		eq(#Mock.errors, 0)
	end)

	it("changes with the rule and with the colour of the badge, and goes with it", function()
		local pull = engage()
		Mock.Advance(2)
		pull:aggro("boss", "player"):threat("boss", "player", 1500)
		Mock.Advance(1)
		eq(CO().Current().rule, "D1")
		eq(line("nameplate1").text, "You have aggro")
		deepEq(line("nameplate1").color, colour("state-danger"))
		eq(withAdvice(), "nameplate1")
		pull:stop()
		eq(withAdvice(), "")
		eq(PT().AdviceCount(), 0)
		eq(#Mock.errors, 0)
	end)

	it("waits for the mob to have a plate, and never speaks on another mob's plate", function()
		local pull = newPull()
		pull:start():threat("boss", "tank", 1000):threat("boss", "player", { raw = 1100, scaled = 85 })
			:threat("add", "tank", 1000):threat("add", "player", 400)
		Mock.plates.Show("nameplate2", "add")
		Mock.Advance(2)
		eq(CO().Current().rule, "D4")
		eq(withAdvice(), "", "the mob of the tip has no plate and the other plate is SAFE")
		Mock.plates.Show("nameplate3", "boss")
		Mock.Advance(0.1)
		eq(withAdvice(), "nameplate3")
		eq(line("nameplate3").text, "Ease off")
		Mock.plates.Hide("nameplate3")
		eq(withAdvice(), "")
		eq(PT().AdviceCount(), 0)
		Mock.Advance(1)
		eq(withAdvice(), "")
		eq(#Mock.errors, 0)
	end)

	it("goes when the Coach is turned off, and when the setting is", function()
		engage()
		Mock.Advance(2)
		eq(withAdvice(), "nameplate1")
		set("account.settings.coach.enabled", false)
		eq(withAdvice(), "")
		set("account.settings.coach.enabled", true)
		Mock.Advance(1)
		eq(withAdvice(), "nameplate1")
		set(P .. "advice", false)
		eq(withAdvice(), "")
		eq(PT().Of("nameplate1").advice, false)
		eq(frame("nameplate1").threat.badge:IsShown(), true, "the badge stays")
		Mock.Advance(1)
		eq(withAdvice(), "")
		set(P .. "advice", true)
		eq(withAdvice(), "nameplate1")
		eq(#Mock.errors, 0)
	end)

	it("keeps the Coach's tip while the Coach has no mute (SPEC-04 §1.5)", function()
		engage()
		Mock.Advance(2)
		Mock.ns.Bus.Emit("ALERTS_MUTED", true)
		eq(withAdvice(), "nameplate1")
	end)

	it("writes the line again only when the advice changes", function()
		engage()
		Mock.Advance(2)
		local a = frame("nameplate1").threat.advice
		local writes = 0
		local setText = a.text.region.SetText
		a.text.region.SetText = function(self, v)
			writes = writes + 1
			return setText(self, v)
		end
		Mock.Advance(3)
		eq(writes, 0)
		eq(#a.text.copies, 4)
		for _, copy in ipairs(a.text.copies) do eq(copy:GetText(), "Ease off") truthy(copy:IsShown()) end
	end)

	it("sits centred above the name, without the mouse, at most 140 wide", function()
		engage()
		Mock.Advance(2)
		local f = frame("nameplate1")
		local a = f.threat.advice
		local point, rel, relPoint, x, y = a.line:GetPoint(1)
		eq(point, "BOTTOM") truthy(rel == f) eq(relPoint, "TOP") eq(x, 0) eq(y, 15)
		eq(a.line:GetHeight(), 12)
		falsy(a.line:IsMouseEnabled())
		eq(a.line:GetWidth(), 10 + 2 + a.text.region:GetStringWidth())
		tell(tipFor("COACH_TANK_OVERTAKE", keyOf("nameplate1"), "T4"))
		set("account.settings.language", "itIT")   -- the text of this session stays: the width rule is what counts
		truthy(a.line:GetWidth() <= Mock.ns.PlateBadges.ADVICE_MAX, a.line:GetWidth())
		eq(#Mock.errors, 0)
	end)

	it("with words only writes the Coach's word in place of the mark, and back", function()
		engage()
		Mock.Advance(2)
		set("account.settings.marks", "text")
		local a = line("nameplate1")
		isNil(a.mark)
		eq(a.word, L().MARK_COACH)
		eq(a.text, "Ease off")
		set("account.settings.marks", "both")
		a = line("nameplate1")
		eq(a.mark, "coach")
		isNil(a.word)
		eq(#Mock.errors, 0)
	end)

	it("follows the palette and the theme", function()
		engage()
		Mock.Advance(2)
		set("account.settings.palette", "blueyellow")
		deepEq(line("nameplate1").color, colour("state-warning"))
	end)

	it("says which plate in /atw debug, without a name", function()
		engage()
		Mock.Advance(2)
		matches(PT().DebugLine(), "advice: 1 %(D4 1%)$")
		set(P .. "advice", false)
		matches(PT().DebugLine(), "· advice: none$")
	end)
end)

describe("the plate of every rule (SPEC-10 §15.7)", function()
	local function shows(message, token, rule)
		tell(tipFor(message, keyOf(token), rule))
		return line(token)
	end

	it("draws the short form of CoachRules.SHORT for every message of the strip, one plate at a time", function()
		engage()
		Mock.Advance(2)
		local rules = Mock.ns.CoachRules
		local seen = 0
		for _, list in ipairs({ rules.MESSAGES, rules.SIGNAL_MESSAGES }) do
			for _, message in ipairs(list) do
				if message ~= "COACH_INSUFFICIENT" then
					local a = shows(message, "nameplate1")
					notNil(a, message)
					eq(a.mark, "coach", message)
					local short = rules.SHORT[message]
					if short then
						eq(a.text, L()[short], message)
					else
						isNil(a.text, message)
						eq(frame("nameplate1").threat.advice.line:GetWidth(), 10, message)
					end
					eq(withAdvice(), "nameplate1", message)
					seen = seen + 1
				end
			end
		end
		eq(seen, #rules.MESSAGES + #rules.SIGNAL_MESSAGES - 1)
		eq(#Mock.errors, 0)
	end)

	it("puts the signal rules (T8, D6) on the plate of their mob alone, the other plates keeping their own", function()
		engage()
		Mock.Advance(2)
		eq(withAdvice(), "nameplate1")   -- the WARNING plate: its own Ease off
		-- T8 is a prediction: the strip's SAFE mob keeps it (Q99), the WARNING plate keeps its own advice
		shows("COACH_TANK_OVERTAKE_MOB", "nameplate2", "T8")
		eq(withAdvice(), "nameplate1 nameplate2")
		eq(line("nameplate2").text, "May be taken")
		eq(line("nameplate1").text, "Ease off")
		-- D6 on the WARNING plate takes the place of its own advice there, on that plate only
		shows("COACH_SPREAD", "nameplate1", "D6")
		eq(withAdvice(), "nameplate1")
		eq(line("nameplate1").text, "Ease off healing")
		eq(PT().Of("nameplate2").advice, false, "D6 is no prediction: a SAFE mob has none (Q99)")
		shows("COACH_SPREAD", "nameplate2", "D6")
		eq(line("nameplate1").text, "Ease off", "back to its own")
		eq(withAdvice(), "nameplate1")
	end)

	it("adds nothing for A1, for a demo tip, without a tip, or about a mob without a plate: the plate has its own", function()
		engage()
		Mock.Advance(2)
		tell(tipFor("COACH_INSUFFICIENT", false, "A1"))
		eq(withAdvice(), "nameplate1")
		eq(line("nameplate1").text, "Ease off")
		local demo = tipFor("COACH_DANGER", keyOf("nameplate1"))
		demo.demo = true
		tell(demo)
		eq(line("nameplate1").text, "Ease off", "invented values never go on a real plate")
		tell(tipFor("COACH_DANGER", keyOf("nameplate1")))
		eq(line("nameplate1").text, "Stop damage", "the strip's tip on the plate of its mob")
		tell(nil)
		eq(line("nameplate1").text, "Ease off")
		tell(tipFor("COACH_DANGER", "mob:someone-else"))
		eq(line("nameplate1").text, "Ease off")
		eq(withAdvice(), "nameplate1")
	end)

	it("is text-1 on a plate without a badge", function()
		engage()
		Mock.Advance(2)
		local slot = PT().Of("nameplate2")
		local of = PT().Of
		PT().Of = function(unit)
			if unit == "nameplate2" then
				return { state = false, advice = "COACH_SHORT_WARNING", reason = false }
			end
			return of(unit)
		end
		Mock.ns.Bus.Emit("PLATE_THREAT_CHANGED", "nameplate2")
		PT().Of = of
		truthy(slot ~= nil)
		eq(line("nameplate2").text, "Ease off")
		deepEq(line("nameplate2").color, colour("text-1"))
		falsy(frame("nameplate2").threat.badge:IsShown())
		falsy(frame("nameplate2").threat.right:IsShown())
	end)

	it("takes the advice away from a frame given back, and a reused frame keeps none", function()
		engage()
		Mock.Advance(2)
		local f = frame("nameplate1")
		truthy(f.threat.advice.shown)
		Mock.plates.Hide("nameplate1")
		falsy(f.threat.advice.shown)
		falsy(f.threat.advice.line:IsShown())
		eq(#Mock.errors, 0)
	end)

	it("finds the mob of a plate with a secret GUID, recognised by comparison", function()
		Mock.secrets.Set{ identity = function(unit) return unit:find("^nameplate") ~= nil end }
		engage()
		Mock.Advance(2)
		eq(PT().Of("nameplate1").keyed, "compare")
		eq(withAdvice(), "nameplate1")
		eq(#Mock.errors, 0)
	end)

	it("gives the strip's tip to no plate without a key, which still has the advice of its own read", function()
		Mock.secrets.Set{ identity = function(unit) return unit:find("^nameplate") ~= nil end,
			comparison = function(a, b) return a:find("^nameplate") ~= nil and b == "target" end }
		engage()
		Mock.Advance(2)
		eq(PT().Of("nameplate1").keyed, "none")
		eq(PT().Of("nameplate1").source, "own")
		notNil(CO().Current())
		tell(tipFor("COACH_DANGER", "mob:the-target"))
		eq(withAdvice(), "nameplate1")
		eq(line("nameplate1").text, "Ease off", "its own rule, not the strip's tip")
		eq(PT().Of("nameplate1").adviceRule, "D4")
		eq(#Mock.errors, 0)
	end)
end)

describe("a tank safe and alone with its mobs", function()
	it("gets the mark alone for the reassurance T7", function()
		local pull = newPull({ player = { class = "WARRIOR", role = "TANK" }, party = { { key = "rogue", role = "DAMAGER" } } })
		pull:start():threat("boss", "player", 1000):threat("boss", "rogue", { raw = 300, scaled = 40 })
		Mock.plates.Show("nameplate1", "boss")
		Mock.Advance(3)
		eq(CO().Current().rule, "T7")
		local a = line("nameplate1")
		notNil(a)
		eq(a.mark, "coach")
		isNil(a.text)
		eq(PT().Of("nameplate1").advice, true)
		deepEq(a.color, colour("state-ward"))
		eq(#Mock.errors, 0)
	end)
end)

describe("with the threat on the plates off (PT-10)", function()
	before_boot(function(M) M.features = { plates = true, platethreat = false, monitor = true, coach = true } end)

	it("shows no advice", function()
		engage()
		Mock.Advance(3)
		eq(withAdvice(), "")
		eq(Mock.ns.PlateBadges.stats.built, 0)
		eq(#Mock.errors, 0)
	end)
end)

describe("with the coach switch off (ADR 0014)", function()
	before_boot(function(M) M.features = { plates = true, platethreat = true, monitor = true, coach = false } end)

	it("shows the badges and no advice", function()
		engage()
		Mock.Advance(3)
		truthy(frame("nameplate1").threat.badge:IsShown())
		eq(withAdvice(), "")
		eq(#Mock.errors, 0)
	end)
end)

describe("the threat tool after the advice (M16.4, SPEC-04 §9.6, SPEC-10 §15.7)", function()
	before_boot(function(M)
		M.features = { plates = true, platethreat = true, monitor = true, coach = true, alerts = false, recording = false,
			multitarget = false, rolesignals = false, classadvice = true }
	end)

	local FEINT = 25302
	local NAME = "Spell " .. FEINT

	local function rogue()
		local pull = engage(nil, { player = { class = "ROGUE", role = "DAMAGER" } })
		Mock.spells.Learn(FEINT)
		Mock.Fire("SPELLS_CHANGED")
		Mock.Advance(2)
		return pull
	end

	local function advice(token)
		local f = frame(token)
		return f.threat and f.threat.advice
	end

	local function tool(token)
		local a = advice(token)
		if not (a and a.shown) then return nil end
		local out = {}
		if a.toolIcon and a.toolIcon:IsShown() then out.icon = a.toolIcon.image:GetTexture() end
		if a.toolName and a.toolName.shown then out.name = a.toolName.region:GetText() end
		return out
	end

	it("draws the icon, the cooldown and the name after the short form, within 140, on that plate only", function()
		rogue()
		eq(CO().Current().rule, "D4")
		eq(withAdvice(), "nameplate1")
		eq(line("nameplate1").text, "Ease off")
		deepEq(tool("nameplate1"), { icon = 130000 + FEINT % 1000, name = NAME })
		eq(PT().Of("nameplate1").tool, CO().Current().tool.seq)
		eq(PT().Of("nameplate2").tool, false)
		isNil(tool("nameplate2"))
		local a = advice("nameplate1")
		eq(a.toolIcon:GetWidth(), 10)
		truthy((Mock.Look(a.toolIcon.cooldown).fills or 0) >= 1)
		truthy(a.line:GetWidth() <= 140, "width " .. a.line:GetWidth())
		falsy(a.toolIcon:IsMouseEnabled())
		falsy(a.toolIcon.cooldown:IsMouseEnabled())
		eq(#Mock.errors, 0)
	end)

	it("hands the cooldown over again at a check, and loses the tool with the book", function()
		Mock.spells.Answer("cooldown", "values")
		rogue()
		local a = advice("nameplate1")
		eq(Mock.Look(a.toolIcon.cooldown).cooldown, "secret")
		local fills = Mock.Look(a.toolIcon.cooldown).fills
		Mock.Fire("SPELL_UPDATE_COOLDOWN")
		Mock.Advance(1.2)
		truthy(Mock.Look(a.toolIcon.cooldown).fills > fills)
		Mock.spells.Forget(FEINT)
		Mock.Fire("SPELLS_CHANGED")
		Mock.Advance(1.2)
		eq(line("nameplate1").text, "Ease off", "the advice stays")
		deepEq(tool("nameplate1"), {})
		eq(PT().Of("nameplate1").tool, false)
		truthy(a.line:GetWidth() < 100)
		eq(#Mock.errors, 0)
	end)

	it("goes with the advice: setting off, end of the fight", function()
		local pull = rogue()
		set(P .. "advice", false)
		Mock.Advance(1)
		eq(withAdvice(), "")
		set(P .. "advice", true)
		Mock.Advance(1)
		eq(tool("nameplate1").name, NAME)
		pull:stop()
		eq(withAdvice(), "")
		eq(#Mock.errors, 0)
	end)

	it("never goes with the mark alone", function()
		rogue()
		local current = CO().Current()
		local seq = current.tool.seq
		tell({ rule = "T7", message = "COACH_TANK_SAFE", about = keyOf("nameplate1"), demo = false, tool = { seq = seq } })
		eq(line("nameplate1").mark, "coach")
		eq(PT().Of("nameplate1").tool, false)
		deepEq(tool("nameplate1"), {})
		eq(#Mock.errors, 0)
	end)

	it("words only: the name without the icon", function()
		set("account.settings.marks", "text")
		rogue()
		deepEq(tool("nameplate1"), { name = NAME })
		truthy(advice("nameplate1").line:GetWidth() <= 140)
		eq(#Mock.errors, 0)
	end)
end)

---------------------------------------------------------------------------------------------------------------------
-- One advice per plate (M15.7, SPEC-10 §15.7, PT-08, D61)
---------------------------------------------------------------------------------------------------------------------
-- The boss (the target, plate 1), two adds (plates 2 and 3); the tank holds all three.
local function pack(def)
	def = def or {}
	return Fight.new{
		player = def.player or { class = "MAGE", role = "DAMAGER", ranged = true },
		party = def.party or {
			{ key = "tank", class = "WARRIOR", role = "TANK", name = "Bram" },
			{ key = "healer", class = "PRIEST", role = "HEALER", name = "Sela" },
			{ key = "rogue", class = "ROGUE", role = "DAMAGER", name = "Vex" },
		},
		mobs = { { key = "boss", tokens = { "target" }, name = "Gorrak" }, { key = "add", name = "Imp" },
			{ key = "add2", name = "Wisp" } },
	}
end

local function showPlates()
	Mock.plates.Show("nameplate1", "boss")
	Mock.plates.Show("nameplate2", "add")
	Mock.plates.Show("nameplate3", "add2")
end

-- boss 85 % (WARNING), add 95 % (DANGER), add2 40 % (SAFE), all held by the tank.
local function threeMobs(def, a, b, c)
	local pull = pack(def)
	pull:start()
	for _, mob in ipairs({ "boss", "add", "add2" }) do pull:threat(mob, "tank", 1000) end
	pull:threat("boss", "player", a or { raw = 1100, scaled = 85 })
		:threat("add", "player", b or { raw = 1100, scaled = 95 })
		:threat("add2", "player", c or 400)
	showPlates()
	Mock.Advance(2)
	return pull
end

local function texts()
	local out = {}
	for _, token in ipairs(TOKENS) do
		local a = line(token)
		out[#out + 1] = a and (a.text or "mark") or "-"
	end
	return table.concat(out, ",")
end

describe("one advice on every plate in WARNING or DANGER (D61, SPEC-10 §15.7)", function()
	it("shows Stop damage on the DANGER mob and Ease off on the WARNING mob at the same time, whatever the strip says", function()
		threeMobs()
		eq(CO().Current().rule, "D4", "the strip speaks about the target, in WARNING")
		eq(texts(), "Ease off,Stop damage,-")
		eq(withAdvice(), "nameplate1 nameplate2")
		eq(PT().Of("nameplate2").advice, "COACH_SHORT_DANGER")
		eq(PT().Of("nameplate2").adviceRule, "D2")
		eq(PT().AdviceCount(), 2)
		deepEq(line("nameplate2").color, colour("state-danger"), "the colour of its own badge")
		deepEq(line("nameplate1").color, colour("state-warning"))
		eq(frame("nameplate2").threat.badge:GetState(), "danger")
		eq(#Mock.errors, 0)
	end)

	it("keeps the plates' advice when the strip speaks about another mob, or about none", function()
		threeMobs()
		tell(tipFor("COACH_SAFE", keyOf("nameplate3"), "D5"))   -- a reassurance about the SAFE mob
		eq(texts(), "Ease off,Stop damage,mark")
		tell(nil)
		eq(texts(), "Ease off,Stop damage,-")
		tell(tipFor("COACH_TANK_DROP", "mob:nobody", "T9"))
		eq(texts(), "Ease off,Stop damage,-")
	end)

	it("says the healer's words, and Ease off for a WARNING as the strip does", function()
		threeMobs({ player = { class = "PRIEST", role = "HEALER" },
			party = { { key = "tank", class = "WARRIOR", role = "TANK", name = "Bram" } } })
		eq(texts(), "Ease off,Stop healing,-")
	end)

	it("follows the state: a plate that falls to SAFE loses its advice, one that rises gets it", function()
		local pull = threeMobs()
		pull:threat("add", "player", { raw = 400, scaled = 40 })
		pull:threat("add2", "player", { raw = 1100, scaled = 85 })
		Mock.Advance(3)
		eq(texts(), "Ease off,-,Ease off")
		pull:threat("add2", "player", { raw = 1100, scaled = 95 })
		Mock.Advance(1)
		eq(texts(), "Ease off,-,Stop damage")
		eq(#Mock.errors, 0)
	end)

	it("takes the aggro as D1 on the mob the player holds", function()
		local pull = threeMobs()
		pull:aggro("add", "player"):threat("add", "player", 1500)
		Mock.Advance(2)
		eq(PT().Of("nameplate2").state, "DANGER")
		eq(line("nameplate2").text, "You have aggro")
		eq(PT().Of("nameplate2").adviceRule, "D1")
	end)

	it("is told with PLATE_THREAT_CHANGED for the plate that changes only", function()
		local pull = threeMobs()
		local got = {}
		Mock.ns.Bus.On("PLATE_THREAT_CHANGED", function(unit) got[#got + 1] = unit or "all" end)
		Mock.Advance(3)
		deepEq(got, {}, "nothing changed")
		pull:threat("add", "player", { raw = 400, scaled = 40 })
		Mock.Advance(3)
		local only = {}
		for _, unit in ipairs(got) do only[unit] = true end
		deepEq(only, { nameplate2 = true })
	end)
end)

describe("the cooldown and the priority per plate (COA-03, SPEC-04 §2.3)", function()
	it("keeps a rule with a cooldown away from a plate it left, and no other plate", function()
		local pull = threeMobs({}, { raw = 1100, scaled = 85 }, { raw = 1100, scaled = 85 })
		eq(texts(), "Ease off,Ease off,-")
		-- plate 2 falls to SAFE: D4 leaves it (its cooldown starts there only)
		pull:threat("add", "player", { raw = 400, scaled = 40 })
		Mock.Advance(3)
		eq(texts(), "Ease off,-,-")
		-- back in WARNING at once: the state rises, D4 waits for its 8 s on that plate
		pull:threat("add", "player", { raw = 1100, scaled = 85 })
		Mock.Advance(2)
		eq(PT().Of("nameplate2").state, "WARNING")
		eq(texts(), "Ease off,-,-", "D4 waits on the plate it left")
		Mock.Advance(7)
		eq(texts(), "Ease off,Ease off,-", "and comes back after its cooldown")
		eq(#Mock.errors, 0)
	end)

	it("lets a fact without a cooldown interrupt a rule without taking its cooldown away", function()
		local pull = threeMobs({}, nil, { raw = 1100, scaled = 85 })
		eq(line("nameplate2").text, "Ease off")
		pull:threat("add", "player", { raw = 1100, scaled = 95 })
		Mock.Advance(1)
		eq(line("nameplate2").text, "Stop damage")
		pull:threat("add", "player", { raw = 1100, scaled = 85 })
		Mock.Advance(3)
		eq(line("nameplate2").text, "Ease off", "D4 comes back at once from DANGER: it was interrupted, not ended")
	end)

	it("starts again with a new mob on the plate and with a new fight", function()
		local pull = threeMobs({}, nil, { raw = 1100, scaled = 85 })
		pull:threat("add", "player", { raw = 400, scaled = 40 })
		Mock.Advance(3)
		eq(withAdvice(), "nameplate1")
		-- another mob takes the plate: no cooldown of the old one
		Mock.plates.Hide("nameplate2")
		Mock.plates.Show("nameplate2", "add2")
		Mock.Advance(2)
		pull:threat("add2", "player", { raw = 1100, scaled = 85 })
		Mock.Advance(2)
		eq(line("nameplate2").text, "Ease off")
		pull:stop()
		eq(withAdvice(), "")
		pull:start():threat("boss", "tank", 1000):threat("boss", "player", { raw = 1100, scaled = 85 })
		Mock.Advance(2)
		eq(line("nameplate1").text, "Ease off", "a new fight forgets the cooldowns")
	end)
end)

describe("the strip's mob (Q99, SPEC-10 §15.7)", function()
	it("keeps the strip's tip on its plate, a prediction and a reassurance also from SAFE", function()
		threeMobs({}, 400, { raw = 400, scaled = 40 }, 400)
		tell(nil)
		eq(withAdvice(), "", "all SAFE: nothing")
		tell(tipFor("COACH_RISING", keyOf("nameplate1"), "D3"))
		eq(withAdvice(), "nameplate1")
		eq(line("nameplate1").text, "Delay your burst")
		tell(tipFor("COACH_TANK_OVERTAKE", keyOf("nameplate1"), "T4"))
		eq(line("nameplate1").text, "May be overtaken")
		tell(tipFor("COACH_TANK_OVERTAKE_MOB", keyOf("nameplate2"), "T8"))
		eq(withAdvice(), "nameplate2")
		tell(tipFor("COACH_SAFE", keyOf("nameplate1"), "D5"))
		eq(withAdvice(), "nameplate1")
		eq(line("nameplate1").mark, "coach")
		isNil(line("nameplate1").text)
		deepEq(line("nameplate1").color, colour("state-safe"))
	end)

	it("gives a SAFE mob nothing else of the strip: no warning, no signal, no drop", function()
		threeMobs({}, 400, 400, 400)
		for _, case in ipairs({ { "COACH_WARNING", "D4" }, { "COACH_DANGER", "D2" }, { "COACH_SPREAD", "D6" },
			{ "COACH_DROP", "D7" }, { "COACH_TANK_OTHER", "T6" } }) do
			tell(tipFor(case[1], keyOf("nameplate1"), case[2]))
			eq(withAdvice(), "", case[1])
		end
	end)

	it("gives none to an UNKNOWN plate or one without a badge", function()
		threeMobs()
		local function third(_, mob) return mob == "nameplate3" end
		Mock.secrets.Set{ values = third, state = third }
		Mock.Advance(6)
		eq(PT().Of("nameplate3").state, "UNKNOWN")
		tell(tipFor("COACH_RISING", keyOf("nameplate3"), "D3"))
		eq(line("nameplate3"), nil)
	end)
end)

describe("a rule never fires without its data (SPEC-10 §15.7, PT-05)", function()
	it("gives an own read no prediction: D3 needs a trend, which a read of one second never has", function()
		local pull = threeMobs({}, { raw = 700, scaled = 70 }, { raw = 700, scaled = 70 })
		for i = 1, 6 do
			pull:threat("add", "player", { raw = 700 + 60 * i, scaled = 70 + 4 * i })
			Mock.Advance(1)
		end
		eq(PT().Of("nameplate2").source, "own")
		isNil(PT().Of("nameplate2").trend ~= false and "trend" or nil)
		local advice = PT().Of("nameplate2").advice
		truthy(advice == false or advice == "COACH_SHORT_WARNING" or advice == "COACH_SHORT_DANGER", tostring(advice))
		falsy(advice == "COACH_SHORT_RISING")
	end)

	it("keeps the signal rules out of every plate but their mob's", function()
		local rules = Mock.ns.CoachRules
		for _, id in ipairs({ "T8", "T9", "D6", "D7" }) do
			truthy(rules.BY_ID[id].signal, id)
		end
		local state = rules.NewState()
		local out = rules.NewCandidate()
		local c = { role = "dps", me = { present = true, stale = false, state = "WARNING", isHolder = false, isTank = false,
			record = { mode = "values", scaledPercent = 84 } }, holder = nil, others = 1, warning = 80, danger = 90,
			spread = 5, pull = {}, ownDrop = { from = 80, to = 60, kind = "scaled" } }
		c.role = "healer"
		local rule = rules.JudgePlate(c, state, 0, out)
		eq(rule.id, "D4", "D6 and D7 are not asked of a plate")
	end)
end)

describe("a tank's plates (T1, T5; SPEC-10 §15.3, §15.7)", function()
	before_boot(function(M)
		M.features = { plates = true, platethreat = true, monitor = true, coach = true, alerts = false, recording = false,
			multitarget = true, rolesignals = false }
	end)

	local function tankPack()
		local pull = pack{ player = { class = "WARRIOR", role = "TANK" },
			party = { { key = "healer", class = "PRIEST", role = "HEALER", name = "Sela" },
				{ key = "rogue", class = "ROGUE", role = "DAMAGER", name = "Vex" } } }
		pull:start()
		-- the tank holds the boss and the first add with a small margin, the rogue holds the second add
		pull:threat("boss", "player", 1000):threat("boss", "rogue", 100)
		pull:threat("add", "player", 1000):threat("add", "rogue", { raw = 850, scaled = 85 })
		pull:threat("add2", "rogue", 1200):threat("add2", "player", 800)
		showPlates()
		Mock.ns.MobTracker.Want("test", true)
		Mock.Advance(3)
		return pull
	end

	it("shows Take it back on each mob a non-tank holds and Margin shrinking on each mob with a WARNING margin", function()
		tankPack()
		eq(PT().Of("nameplate2").source, "tracker")
		eq(PT().Of("nameplate3").source, "tracker")
		eq(PT().Of("nameplate3").state, "DANGER")
		eq(PT().Of("nameplate3").reason, "lost-aggro")
		eq(line("nameplate3").text, "Take it back")
		eq(PT().Of("nameplate3").adviceRule, "T1")
		eq(PT().Of("nameplate2").state, "WARNING")
		eq(line("nameplate2").text, "Margin shrinking")
		eq(PT().Of("nameplate2").adviceRule, "T5")
		eq(#Mock.errors, 0)
	end)

	it("gives a tank no advice on a SAFE margin but the strip's reassurance mark on its mob, and no damage dealer's words", function()
		tankPack()
		eq(PT().Of("nameplate1").state, "SAFE")
		eq(CO().Current().rule, "T7")
		eq(line("nameplate1").mark, "coach")
		isNil(line("nameplate1").text)
		for _, token in ipairs(TOKENS) do
			local a = line(token)
			if a then falsy(a.text == "Ease off" or a.text == "Stop damage", token) end
		end
		tell(nil)
		eq(line("nameplate1"), nil, "a SAFE plate of its own has none")
	end)
end)

describe("the threat tool on every plate (M16.4, M15.7; SPEC-04 §9.6)", function()
	before_boot(function(M)
		M.features = { plates = true, platethreat = true, monitor = true, coach = true, alerts = false, recording = false,
			multitarget = false, rolesignals = false, classadvice = true }
	end)

	local FEINT = 25302
	local NAME = "Spell " .. FEINT

	local function rogueThree()
		Mock.spells.Learn(FEINT)
		local pull = threeMobs({ player = { class = "ROGUE", role = "DAMAGER" } })
		Mock.Fire("SPELLS_CHANGED")
		Mock.Advance(2)
		return pull
	end

	local function toolOf(token)
		local f = frame(token)
		local a = f and f.threat and f.threat.advice
		if not (a and a.shown) then return nil end
		return a.toolName and a.toolName.shown and a.toolName.region:GetText() or false
	end

	it("draws the same tool, with the game's cooldown, after the advice of each plate that allows one", function()
		rogueThree()
		eq(texts(), "Ease off,Stop damage,-")
		eq(toolOf("nameplate1"), NAME, "the strip's mob: the strip's tool")
		eq(toolOf("nameplate2"), NAME, "the DANGER plate: the tool of its own rule (lower)")
		isNil(toolOf("nameplate3"))
		truthy(PT().Of("nameplate1").tool > 0)
		truthy(PT().Of("nameplate2").tool < 0, "a plate's own tool is a negative number")
		for _, token in ipairs({ "nameplate1", "nameplate2" }) do
			local a = frame(token).threat.advice
			notNil(a.toolIcon, token)
			truthy(a.toolIcon:IsShown(), token)
			truthy((Mock.Look(a.toolIcon.cooldown).fills or 0) >= 1, token .. " has its cooldown")
			truthy(a.line:GetWidth() <= 140, token)
		end
		eq(#Mock.errors, 0)
	end)

	it("loses it with the book, and comes back with it", function()
		rogueThree()
		Mock.spells.Forget(FEINT)
		Mock.Fire("SPELLS_CHANGED")
		Mock.Advance(1.5)
		eq(toolOf("nameplate2"), false)
		eq(PT().Of("nameplate2").tool, false)
		eq(line("nameplate2").text, "Stop damage", "the advice stays")
		Mock.spells.Learn(FEINT)
		Mock.Fire("SPELLS_CHANGED")
		Mock.Advance(1.5)
		eq(toolOf("nameplate2"), NAME)
	end)

	it("does not name a protect on a plate: it needs the unit it goes on, which a plate does not know", function()
		local rules = Mock.ns.CoachRules
		eq(rules.BY_ID.T3.tools[1], "protect")
		eq(rules.BY_ID.T5.tools[1], "protect")
	end)

	it("stops with the advice: the plates' tools are no longer watched", function()
		local pull = rogueThree()
		set(P .. "advice", false)
		Mock.Advance(1)
		eq(withAdvice(), "")
		eq(Mock.ns.AbilityBook.alsoCount, 0)
		set(P .. "advice", true)
		Mock.Advance(1)
		truthy(Mock.ns.AbilityBook.alsoCount >= 1)
		pull:stop()
		eq(Mock.ns.AbilityBook.alsoCount, 0)
	end)
end)

describe("the switches and the settings (PT-10, SPEC-04 §1.5)", function()
	it("takes every plate's advice away with the Coach off or the setting off, and gives them back", function()
		threeMobs()
		eq(withAdvice(), "nameplate1 nameplate2")
		set("account.settings.coach.enabled", false)
		eq(withAdvice(), "")
		eq(PT().AdviceCount(), 0)
		Mock.Advance(2)
		eq(withAdvice(), "")
		set("account.settings.coach.enabled", true)
		Mock.Advance(2)
		eq(withAdvice(), "nameplate1 nameplate2")
		set(P .. "advice", false)
		eq(withAdvice(), "")
		eq(frame("nameplate2").threat.badge:IsShown(), true, "the badges stay")
		set(P .. "advice", true)
		eq(withAdvice(), "nameplate1 nameplate2")
		eq(#Mock.errors, 0)
	end)

	it("shows none while the demo runs (invented values never advise on a real plate), and again when it ends", function()
		-- the demo cannot start in combat and ends when a fight begins: the guard is for a demo that were still running
		threeMobs()
		eq(withAdvice(), "nameplate1 nameplate2")
		local isActive = Mock.ns.Demo.IsActive
		Mock.ns.Demo.IsActive = function() return true end
		Mock.ns.Bus.Emit("DEMO_CHANGED", true)
		eq(withAdvice(), "")
		eq(PT().AdviceCount(), 0)
		Mock.Advance(2)
		eq(withAdvice(), "")
		Mock.ns.Demo.IsActive = isActive
		Mock.ns.Bus.Emit("DEMO_CHANGED", false)
		eq(withAdvice(), "nameplate1 nameplate2")
		eq(#Mock.errors, 0)
	end)

	it("keeps the advice of every plate when /atw mute is on (the Coach has no mute)", function()
		threeMobs()
		Mock.ns.Bus.Emit("ALERTS_MUTED", true)
		eq(withAdvice(), "nameplate1 nameplate2")
	end)

	it("says the plates with an advice in /atw debug, with the rules and no name", function()
		threeMobs()
		matches(PT().DebugLine(), "advice: 2 %(D2 1, D4 1%)$")
	end)
end)

describe("the plate's judgment is the strip's for the same record (M15.7, COA-05)", function()
	-- The strip's rule, then the plate's own judgment with the strip taken away: the same rule and the same short form.
	local function same(rule, setup)
		setup()
		Mock.Advance(3)
		local tip = CO().Current()
		notNil(tip, rule)
		eq(tip.rule, rule)
		local short = Mock.ns.CoachRules.SHORT[tip.message]
		tell(nil)   -- the strip says nothing: what is left on the plate is its own judgment
		local slot = PT().Of("nameplate1")
		eq(slot.adviceRule, rule, "the plate's rule")
		eq(slot.advice, short, "the plate's short form")
	end

	it("gives D4, D2 and D1 to a damage dealer as the strip does", function()
		same("D4", function() engage() end)
	end)

	it("gives D2", function()
		same("D2", function() engage({ raw = 1200, scaled = 95 }) end)
	end)

	it("gives D1", function()
		same("D1", function()
			local pull = engage()
			pull:aggro("boss", "player"):threat("boss", "player", 1500)
		end)
	end)

	it("gives the healer's D2", function()
		same("D2", function() engage({ raw = 1200, scaled = 95 }, { player = { class = "PRIEST", role = "HEALER" } }) end)
	end)

	describe("for a tank", function()
		before_boot(function(M)
			M.features = { plates = true, platethreat = true, monitor = true, coach = true, alerts = false,
				recording = false, multitarget = false, rolesignals = false }
		end)

		local function tankBoss(rogue)
			local pull = Fight.new{ player = { class = "WARRIOR", role = "TANK" },
				party = { { key = "rogue", class = "ROGUE", role = "DAMAGER" } },
				mobs = { { key = "boss", tokens = { "target" } } } }
			pull:start():threat("boss", "player", 1000):threat("boss", "rogue", rogue)
			Mock.plates.Show("nameplate1", "boss")
			return pull
		end

		it("gives T5, T3 and T1 as the strip does", function()
			same("T5", function() tankBoss({ raw = 850, scaled = 85 }) end)
		end)
		it("gives T3", function()
			same("T3", function() tankBoss({ raw = 950, scaled = 95 }) end)
		end)
		it("gives T1 when a non-tank holds the mob", function()
			same("T1", function()
				local pull = tankBoss({ raw = 1300, scaled = 130 })
				pull:aggro("boss", "rogue")
			end)
		end)
	end)
end)

---------------------------------------------------------------------------------------------------------------------
-- The tactical rules on the plates (M17.4, SPEC-04 §10.5-§10.6, D61, TA-01-TA-06, TA-13)
---------------------------------------------------------------------------------------------------------------------
describe("the tactical rules on the plates (M17.4, SPEC-04 §10.5)", function()
	before_boot(function(M)
		M.features = { plates = true, platethreat = true, monitor = true, coach = true, alerts = false, recording = false,
			multitarget = false, rolesignals = false, classadvice = true, tactics = true }
	end)

	local KICK, KIDNEY, THUNDER, DISPEL = 1766, 8643, 6343, 527

	-- A rogue in a pull of a boss (the target, held by the tank) and an add; both plates shown; the rogue knows `ids`.
	local function pull(class, ...)
		local p = Fight.new{
			player = { class = class or "ROGUE", role = "DAMAGER" },
			party = { { key = "tank", class = "WARRIOR", role = "TANK", name = "Bram" },
				{ key = "healer", class = "PRIEST", role = "HEALER", name = "Sela" },
				{ key = "mage", class = "MAGE", role = "DAMAGER", name = "Ilo" } },
			mobs = { { key = "boss", tokens = { "target" }, name = "Gorrak", classification = "elite" },
				{ key = "add", name = "Imp" }, { key = "stray", name = "Lost Imp" } },
		}
		Mock.spells.Learn(...)
		Mock.Fire("SPELLS_CHANGED")
		Mock.Advance(1.1)
		p:start():threat("boss", "tank", 1000):threat("boss", "player", 200)
			:threat("add", "tank", 1000):threat("add", "player", 100)
		Mock.plates.Show("nameplate1", "boss")
		Mock.plates.Show("nameplate2", "add")
		Mock.Advance(2)
		return p
	end

	local function cast(token, key, flag)
		Mock.tactics.Cast(token, key, "cast", { notInterruptible = flag })
		Mock.Advance(0.1)
	end
	local function ruleOf(token) return PT().Of(token).adviceRule end
	-- The plates whose advice is a tactical rule's, as "nameplate1 nameplate2".
	local function withX()
		local out = {}
		for _, token in ipairs(TOKENS) do
			local slot = PT().Of(token)
			if slot and slot.advice and tostring(slot.adviceRule):find("^X") then out[#out + 1] = token end
		end
		return table.concat(out, " ")
	end

	it("X1: Interrupt on the plate of the mob that casts, with the tool and its cooldown, and not on the other", function()
		pull("ROGUE", KICK)
		eq(withX(), "")
		cast("nameplate2", "add", false)
		eq(withX(), "nameplate2")
		eq(ruleOf("nameplate2"), "X1")
		eq(line("nameplate2").text, "Interrupt")
		truthy(PT().Of("nameplate2").tool < 0, "the rule's tool, not the strip's")
		local name, icon, demo, spell = PT().ToolFace(PT().Of("nameplate2"))
		eq(spell, KICK)
		falsy(demo)
		eq(PT().Of("nameplate1").advice, false)
		-- the cast ends: the advice goes at once
		Mock.tactics.EndCast("nameplate2", "add")
		Mock.Advance(0.1)
		eq(withX(), "")
		eq(Mock.ns.CastWatch.shown.X1 >= 1, true)
		eq(#Mock.errors, 0)
	end)

	it("X1 is per plate: two mobs that cast have two advices, a lock that is read true takes it away", function()
		pull("ROGUE", KICK)
		cast("nameplate1", "boss", false)
		cast("nameplate2", "add", false)
		eq(withX(), "nameplate1 nameplate2")
		Mock.tactics.Lock("nameplate2", "add", true)
		Mock.Advance(0.1)
		eq(withX(), "nameplate1", "not interruptible, read: no advice (TA-05)")
		Mock.tactics.Lock("nameplate2", "add", false)
		Mock.Advance(0.1)
		eq(withX(), "nameplate1 nameplate2")
		eq(#Mock.errors, 0)
	end)

	it("X1 with a secret answer still advises (not known whether it can be interrupted), but never says yes", function()
		pull("ROGUE", KICK)
		Mock.plates.Answer("add", "lock", "secret")
		Mock.tactics.Cast("nameplate2", "add", "cast", {})
		Mock.Advance(0.1)
		eq(withX(), "nameplate2")
		eq(Mock.ns.CastWatch.Fact("nameplate2").interruptible, "unknown")
		eq(#Mock.errors, 0)
	end)

	-- The advice line of a plate, and what the game was asked to choose for it: nil while its alpha is the addon's.
	local function alpha(token)
		local l = frame(token).threat.advice.line
		return l:GetAlpha(), Mock.Look(l).alphaFromBoolean
	end
	local function secretCast(token, key, value)
		Mock.plates.Answer(key, "lock", "secret")
		cast(token, key, value)
	end

	for _, value in ipairs({ true, false }) do
		it("X1 with a secret " .. tostring(value) .. ": the game shows the word or hides it, with the flag unread (M18.9)", function()
			Mock.plates.Strict()
			pull("ROGUE", KICK)
			secretCast("nameplate2", "add", value)
			eq(line("nameplate2").text, "Interrupt", "the word of a yes: the game shows it only then")
			local _, handed = alpha("nameplate2")
			notNil(handed)
			truthy(issecretvalue(handed[1]))
			deepEq({ handed[2], handed[3] }, { 0, 1 }, "hidden when it cannot be interrupted")
			eq(#Mock.errors, 0)
		end)
	end

	it("X1 not known: Interrupt? in plain sight, for nil and for an error (M18.9)", function()
		pull("ROGUE", KICK)
		cast("nameplate2", "add", nil)
		eq(ruleOf("nameplate2"), "X1")
		eq(line("nameplate2").text, "Interrupt?")
		eq((alpha("nameplate2")), 1)
		Mock.plates.Answer("add", "lock", "error")
		Mock.tactics.Lock("nameplate2", "add", false)
		Mock.Advance(0.1)
		eq(line("nameplate2").text, "Interrupt?")
		Mock.plates.Answer("add", "lock", nil)
		Mock.tactics.Lock("nameplate2", "add", false)
		Mock.Advance(0.1)
		eq(line("nameplate2").text, "Interrupt", "known during the cast")
		eq(#Mock.errors, 0)
	end)

	it("X1 says Interrupt? when the client takes no secret flag for the line", function()
		pull("ROGUE", KICK)
		cast("nameplate2", "add", false)
		frame("nameplate2").threat.advice.line.SetAlphaFromBoolean = function() error("refused") end
		Mock.plates.Answer("add", "lock", "secret")
		Mock.tactics.Lock("nameplate2", "add", false)
		Mock.Advance(0.1)
		eq(line("nameplate2").text, "Interrupt?")
		eq((alpha("nameplate2")), 1)
	end)

	it("gives the game the flag again at each new cast, and takes the line back for any other advice (M18.9)", function()
		local p = pull("ROGUE", KICK)
		secretCast("nameplate1", "boss", true)
		local l = frame("nameplate1").threat.advice.line
		local first = Mock.Look(l).alphaFromBoolean
		cast("nameplate1", "boss", false)   -- a cast that begins without the end of the one before: the same advice
		truthy(Mock.Look(l).alphaFromBoolean ~= first, "the flag of the new cast")
		l:SetAlpha(0)                        -- what the game did with a secret true
		p:aggro("boss", "player"):threat("boss", "player", 1500)
		Mock.Advance(1)
		eq(ruleOf("nameplate1"), "D1")
		eq((alpha("nameplate1")), 1, "the threat advice is in sight")
		eq(#Mock.errors, 0)
	end)

	it("leaves nothing hidden on a reused plate (M18.9)", function()
		pull("ROGUE", KICK)
		secretCast("nameplate2", "add", true)
		local f = frame("nameplate2")
		f.threat.advice.line:SetAlpha(0)
		Mock.plates.Hide("nameplate2")
		eq(f.threat.advice.line:GetAlpha(), 1)
		Mock.plates.Answer("add", "lock", nil)
		Mock.plates.Show("nameplate5", "add")
		Mock.Advance(1)
		cast("nameplate5", "add", false)
		local a = frame("nameplate5").threat.advice
		eq(a.line:GetAlpha(), 1)
		eq(line("nameplate5").text, "Interrupt")
		eq(#Mock.errors, 0)
	end)

	it("X1 without a readable yes gives way to a threat advice of the plate, and comes back without one (Q165)", function()
		local p = pull("ROGUE", KICK)
		p:threat("boss", "player", { raw = 850, scaled = 85 })
		Mock.Advance(20)   -- the trend of the jump is over (D3)
		eq(ruleOf("nameplate1"), "D4")
		for _, how in ipairs({ "secret", "nil" }) do
			Mock.plates.Answer("boss", "lock", how)
			cast("nameplate1", "boss", false)
			eq(ruleOf("nameplate1"), "D4", how)
			eq(line("nameplate1").text, "Ease off", how)
			eq((alpha("nameplate1")), 1, how)
			Mock.tactics.EndCast("nameplate1", "boss")
			Mock.Advance(0.1)
			eq(ruleOf("nameplate1"), "D4", how .. ": still there after the cast")
		end
		Mock.plates.Answer("boss", "lock", nil)
		cast("nameplate1", "boss", false)
		eq(ruleOf("nameplate1"), "X1", "a readable yes wins as before (Q97)")
		Mock.plates.Answer("boss", "lock", "secret")
		Mock.tactics.Lock("nameplate1", "boss", false)
		Mock.Advance(9)
		eq(ruleOf("nameplate1"), "D4", "hidden during the cast, after the 8 seconds of D4")
		p:threat("boss", "player", { raw = 200, scaled = 20 })
		Mock.Advance(2)
		eq(ruleOf("nameplate1"), "X1", "no threat advice left")
		eq(#Mock.errors, 0)
	end)

	it("never fires without a known tool (TA-01), without a followed mob (TA-03) or without a plate (TA-02)", function()
		pull("ROGUE")                                  -- knows nothing
		cast("nameplate2", "add", false)
		eq(withX(), "")
		Mock.spells.Learn(KICK)
		Mock.Fire("SPELLS_CHANGED")
		Mock.Advance(1.2)
		eq(withX(), "nameplate2", "the tool is known now")
		-- a mob the player is not on the list of is not followed
		Mock.plates.Show("nameplate3", "stray")
		cast("nameplate3", "stray", false)
		eq(PT().Of("nameplate3").advice, false)
		-- a tool on cooldown (readable) is not shown
		Mock.spells.Cooldown(KICK, 10)
		Mock.Fire("SPELL_UPDATE_COOLDOWN")
		Mock.Advance(1.2)
		eq(withX(), "", "readably not ready")
		eq(#Mock.errors, 0)
	end)

	it("a threat advice of a higher urgency wins on its plate (D1 over X1), a lower one loses (D4 under X1)", function()
		local p = pull("ROGUE", KICK)
		p:aggro("boss", "player"):threat("boss", "player", 1500)
		Mock.Advance(1)
		eq(CO().Current().rule, "D1")
		cast("nameplate1", "boss", false)
		eq(ruleOf("nameplate1"), "D1")
		eq(line("nameplate1").text, "You have aggro")
		p:threat("boss", "tank", 2000):aggro("boss", "tank")
		Mock.Advance(2)
		eq(ruleOf("nameplate1") ~= "D1", true)
		eq(#Mock.errors, 0)
	end)

	it("X2: Control it on the mob held by another that is not a tank, never for a tank", function()
		local p = pull("ROGUE", KIDNEY)
		p:threat("boss", "mage", 1500):aggro("boss", "mage")
		Mock.Advance(2)
		eq(ruleOf("nameplate1"), "X2")
		eq(line("nameplate1").text, "Control it")
		eq(CO().Current().rule, "X2")
		eq(CO().Current().about, PT().Of("nameplate1").mobKey)
		local text, why = CO().Text(CO().Current())
		eq(text, "A mob is on Ilo: you can control it")
		eq(why, "Ilo is at the top of its threat list and is not a tank.")
		eq(CO().ToolText(CO().Current()), "You can use Spell " .. KIDNEY .. " on it.")
		eq(#Mock.errors, 0)
	end)

	it("X3: Weaken it on an elite held by a tank, once, and the 30 s cooldown", function()
		pull("WARRIOR", THUNDER)
		eq(ruleOf("nameplate1"), "X3")
		eq(line("nameplate1").text, "Weaken it")
		eq(PT().Of("nameplate2").advice, false, "the add is no elite")
		eq(Mock.ns.CastWatch.shown.X3, 1)
		eq(#Mock.errors, 0)
	end)

	it("X4 waits for the constant: no strip advice without readable auras, one with them (TA-08)", function()
		pull("PRIEST", DISPEL)
		Mock.units.Get("add").auras = { { dispelName = "Magic" } }
		eq(withX(), "")
		local W = Mock.ns.CastWatch
		W.AURAS = true
		-- the watch starts again with the constant (as test_cast_watch.lua does): the setting off, then back
		local st = Mock.ns.Config.db.account.settings
		st.tactics = { enabled = false }
		Mock.ns.Bus.Emit("CONFIG_CHANGED", "account.settings.tactics.enabled")
		st.tactics = nil
		Mock.ns.Bus.Emit("CONFIG_CHANGED", "account.settings.tactics.enabled")
		Mock.Fire("UNIT_AURA", "nameplate2", {})
		Mock.Advance(1.2)
		eq(ruleOf("nameplate2"), "X4")
		eq(line("nameplate2").text, "Remove its buff")
		W.AURAS = false
		eq(#Mock.errors, 0)
	end)
end)

describe("what a tactical rule needs of the mob and the place (TA-09, TA-10, TA-14, M17.4)", function()
	before_boot(function(M)
		M.features = { plates = true, platethreat = true, monitor = true, coach = true, alerts = false, recording = false,
			multitarget = false, rolesignals = false, classadvice = true, tactics = true }
	end)

	local function loose(class, id, over)
		local p = Fight.new{
			player = { class = class, role = "DAMAGER" },
			party = { { key = "tank", class = "WARRIOR", role = "TANK", name = "Bram" },
				{ key = "mage", class = "MAGE", role = "DAMAGER", name = "Ilo" } },
			mobs = { { key = "boss", tokens = { "target" }, name = "Gorrak", creature = over and over.creature } },
		}
		Mock.spells.Learn(id)
		Mock.Fire("SPELLS_CHANGED")
		Mock.Advance(1.1)
		p:start():threat("boss", "tank", 1000):threat("boss", "player", 200):threat("boss", "mage", 1500):aggro("boss", "mage")
		Mock.plates.Show("nameplate1", "boss")
		Mock.Advance(2)
		return p
	end
	local function rule1() return PT().Of("nameplate1").adviceRule end

	it("hides an ability that works on some creature types until the game gives the type numbers (TA-09)", function()
		loose("MAGE", 118, { creature = { name = "Wolf", id = 99 } })
		truthy(rule1() ~= "X2", "the table of types is empty before probe P16")
		eq(Mock.ns.Abilities.CREATURE.beast, nil)
	end)

	it("shows it for a type the table says it works on, never for another or an unreadable type (TA-09)", function()
		Mock.ns.Abilities.CREATURE.beast = 99
		loose("MAGE", 118, { creature = { name = "Wolf", id = 99 } })
		eq(rule1(), "X2")
		Mock.ns.Abilities.CREATURE.beast = nil
	end)

	it("never for a type that is not in the table", function()
		Mock.ns.Abilities.CREATURE.beast = 99
		loose("MAGE", 118, { creature = { name = "Elemental", id = 4 } })
		truthy(rule1() ~= "X2")
		Mock.ns.Abilities.CREATURE.beast = nil
	end)

	it("shows an out-of-doors ability only when the game says the character is out of doors (TA-10)", function()
		loose("DRUID", 339)
		eq(Mock.ns.CastWatch.outdoors, true)
		eq(rule1(), "X2")
		Mock.tactics.outdoors = false
		Mock.Fire("ZONE_CHANGED_INDOORS")
		Mock.Advance(1.2)
		truthy(rule1() ~= "X2", "indoors")
		Mock.tactics.outdoors = "secret"
		Mock.Fire("ZONE_CHANGED_INDOORS")
		Mock.Advance(1.2)
		truthy(rule1() ~= "X2", "not known is not out of doors")
		Mock.tactics.outdoors = true
		Mock.Fire("ZONE_CHANGED_INDOORS")
		Mock.Advance(9)   -- X2 that left waits 8 s before it comes back (COA-03)
		eq(rule1(), "X2")
		eq(#Mock.errors, 0)
	end)

	it("never advises in the demo (TA-14), and not a tactical tip", function()
		local p = loose("DRUID", 339)
		eq(rule1(), "X2")
		p:stop()
		Mock.Advance(1)
		truthy(Mock.ns.Demo.Start())
		Mock.Advance(1)
		falsy(tostring(CO().Current() and CO().Current().rule):find("^X"), "no tactical tip in the demo")
		eq(PT().Of("nameplate1") == nil or PT().Of("nameplate1").advice == false, true, "no advice on a real plate")
		Mock.ns.Demo.Stop()
		eq(#Mock.errors, 0)
	end)
end)

describe("the tactical rules with the switch off (TA-13)", function()
	before_boot(function(M)
		M.features = { plates = true, platethreat = true, monitor = true, coach = true, alerts = false, recording = false,
			multitarget = false, rolesignals = false, classadvice = true, tactics = false }
	end)

	it("show nothing: no listener, no advice for a casting mob", function()
		local p = Fight.new{
			player = { class = "ROGUE", role = "DAMAGER" },
			party = { { key = "tank", class = "WARRIOR", role = "TANK", name = "Bram" } },
			mobs = { { key = "boss", tokens = { "target" }, name = "Gorrak" } },
		}
		Mock.spells.Learn(1766)
		Mock.Fire("SPELLS_CHANGED")
		Mock.Advance(1.1)
		p:start():threat("boss", "tank", 1000):threat("boss", "player", 200)
		Mock.plates.Show("nameplate1", "boss")
		Mock.Advance(2)
		eq(Mock.ns.Bus.ListenerCount("TACTIC_CHANGED"), 0)
		Mock.tactics.Cast("nameplate1", "boss", "cast", { notInterruptible = false })
		Mock.Advance(0.5)
		truthy(not tostring(PT().Of("nameplate1").adviceRule):find("^X"))
		eq(#Mock.errors, 0)
	end)
end)

---------------------------------------------------------------------------------------------------------------------
-- The signs on the plates (M20.2, SPEC-04 §11.3, SPEC-10 §15.7): Y1 and Y3 are judged per plate, also while it is SAFE
---------------------------------------------------------------------------------------------------------------------
describe("the signs Y1 and Y3 on the plates (M20.2)", function()
	before_boot(function(M)
		on(M)
		M.features.coachflee, M.features.coachpet = true, true
	end)

	local function humanoids(boss, add)
		Mock.ns.Abilities.CREATURE.humanoid = 11
		local pull = Fight.new{
			player = { class = "HUNTER", role = "DAMAGER", ranged = true },
			party = { { key = "tank", class = "WARRIOR", role = "TANK", name = "Bram" } },
			mobs = {
				{ key = "boss", tokens = { "target" }, name = "Gorrak", classification = "elite", health = boss or 100,
					maxHealth = 100, creature = { name = "Humanoid", id = 11 } },
				{ key = "add", name = "Imp", health = add or 100, maxHealth = 100, creature = { name = "Humanoid", id = 11 } },
			},
		}
		return pull
	end
	local function engageSigns(pull, me)
		pull:start():threat("boss", "tank", 1000):threat("boss", "player", { raw = 500, scaled = me or 40 })
			:threat("add", "tank", 1000):threat("add", "player", { raw = 300, scaled = 30 })
		Mock.plates.Show("nameplate1", "boss")
		Mock.plates.Show("nameplate2", "add")
	end

	it("Y1: a humanoid with little health says May flee on its own plate, also while the plate is SAFE", function()
		local pull = humanoids(20, 100)
		engageSigns(pull)
		Mock.Advance(2)
		eq(PT().Of("nameplate1").state, "SAFE")
		eq(PT().Of("nameplate1").advice, "COACH_SHORT_FLEE")
		eq(PT().Of("nameplate1").adviceRule, "Y1")
		eq(PT().Of("nameplate2").advice, false, "the add has all its health")
		eq(line("nameplate1").text, "May flee")
		Mock.units.Get("add").health = 10
		Mock.Advance(2)
		eq(PT().Of("nameplate2").advice, "COACH_SHORT_FLEE", "each plate judges its own mob")
		eq(withAdvice(), "nameplate1 nameplate2")
		eq(#Mock.errors, 0)
	end)

	it("Y1 holds its 8 s from the first time the plate shows it, once per mob, and goes with the end of them", function()
		local pull = humanoids(20, 100)
		engageSigns(pull)
		Mock.Advance(2)
		eq(PT().Of("nameplate1").advice, "COACH_SHORT_FLEE")
		Mock.Advance(9)
		ne(PT().Of("nameplate1").advice, "COACH_SHORT_FLEE", "the 8 s are over (the mark of the strip's reassurance stays)")
		Mock.Advance(10)
		ne(PT().Of("nameplate1").advice, "COACH_SHORT_FLEE", "never again for that mob in this fight")
		ne(PT().Of("nameplate1").adviceRule, "Y1")
	end)

	it("a threat rule of the plate wins over Y1, and Y1 is for a mob the Coach follows", function()
		local pull = humanoids(20, 20)
		engageSigns(pull, 85)
		Mock.Advance(2)
		eq(PT().Of("nameplate1").state, "WARNING")
		truthy(PT().Of("nameplate1").adviceRule ~= "Y1", "D3 or D4 of the plate")
		eq(PT().Of("nameplate2").advice, "COACH_SHORT_FLEE", "the SAFE plate of the add")
		eq(#Mock.errors, 0)
	end)

	it("Y3: A mob is on your pet on the plate of the mob the pet holds, from the mob's target", function()
		local pull = humanoids(100, 100)
		Mock.pet.Summon{ key = "wolf" }
		engageSigns(pull)
		pull:threat("add", "wolf", 1500):aggro("add", "wolf")
		Mock.units.Target("add", "wolf")
		Mock.Advance(3)
		eq(PT().Of("nameplate2").advice, "COACH_SHORT_PET")
		eq(PT().Of("nameplate2").adviceRule, "Y3")
		eq(line("nameplate2").text, "On your pet")
		eq(PT().Of("nameplate1").advice, false, "the tank holds the boss")
		Mock.secrets.Set{ comparison = true }
		Mock.Advance(1)
		Mock.secrets.Set{ comparison = false }
		eq(#Mock.errors, 0)
	end)

	it("Y3: without a pet no plate asks about one (the plates' budget, SPEC-10 §15.9)", function()
		local pull = humanoids(100, 100)
		engageSigns(pull)
		Mock.ns.CoachSigns.OnPet = function() return "threat" end   -- would say yes for every mob
		Mock.Advance(3)
		eq(PT().Of("nameplate2").adviceRule, false, "no pet: the plate is not asked")
		Mock.pet.Summon{ key = "wolf" }
		Mock.Advance(3)
		eq(PT().Of("nameplate2").adviceRule, "Y3")
		Mock.ns.CoachSigns.OnPet = function() return false end   -- another one holds the mob now
		Mock.Advance(1)
		eq(PT().Of("nameplate2").adviceRule, false, "the advice leaves the plate, though nothing else of it changed")
		Mock.ns.CoachSigns.OnPet = function() return "threat" end
		Mock.Advance(1)
		eq(PT().Of("nameplate2").adviceRule, "Y3")
		Mock.pet.Dismiss()
		Mock.Advance(3)
		eq(PT().Of("nameplate2").adviceRule, false, "the pet is gone: the advice leaves the plate")
		eq(#Mock.errors, 0)
	end)

	it("Y2 is never on a plate: it does not say which mob", function()
		local pull = humanoids(100, 100)
		Mock.pet.Summon{ key = "wolf" }
		Mock.Advance(20)
		Mock.pet.EnterCombat()
		Mock.Advance(1)
		engageSigns(pull)
		Mock.Advance(2)
		eq(CO().Current() and CO().Current().rule, "Y2")
		eq(withAdvice(), "", "no plate has an advice or the mark of the strip's Y2")
		eq(PT().AdviceCount(), 0)
	end)

	it("the strip does not replace the advice of a plate when its rule is a sign (the plate judges itself)", function()
		local pull = humanoids(20, 100)
		engageSigns(pull)
		Mock.Advance(2)
		eq(CO().Current().rule, "Y1")
		eq(CO().Current().about, keyOf("nameplate1"))
		eq(PT().Of("nameplate1").adviceRule, "Y1", "its own judgment, with the plate's own tool")
		eq(PT().Of("nameplate1").advice, "COACH_SHORT_FLEE")
	end)

	it("asks the signs only with the switches on, and a plate's rules of the strip's alone stay as they were", function()
		local R = Mock.ns.CoachRules
		local state, out = R.NewState(), R.NewCandidate()
		-- a SAFE plate of the reduced contexts: only the signs, and never Y2 (no petPulled on a plate)
		local c = { me = { present = true, stale = false, state = "SAFE", isHolder = false, isTank = false,
			record = { mode = "values", scaledPercent = 30, role = "DAMAGER", unitKey = false } }, role = "dps",
			others = 1, warning = 80, danger = 90, tacOnly = true, flee = false, onPet = false, petPulled = true }
		eq(R.JudgePlate(c, state, 0, out).id, "Y2", "the context decides: a plate never fills petPulled")
		c.flee = true
		eq(R.JudgePlate(c, state, 0.5, out).id, "Y1", "18 over 17")
		c.petPulled = false
		eq(R.JudgePlate(c, state, 1, out).id, "Y1")
		c.flee, c.onPet = false, "threat"
		eq(R.JudgePlate(c, state, 2, out).id, "Y3")
		eq(out.reason, "COACH_WHY_PET_HOLDS")
		c.onPet = "target"
		R.JudgePlate(c, state, 3, out)
		eq(out.reason, "COACH_WHY_PET_TARGET")
		c.onPet = false
		isNil(R.JudgePlate(c, state, 4, out), "SAFE and tacOnly: no reassurance of the threat rules")
	end)
end)

describe("the signs on the plates with the switches off", function()
	it("judge nothing on a SAFE plate and read nothing", function()
		Mock.ns.Abilities.CREATURE.humanoid = 11
		local pull = Fight.new{
			player = { class = "HUNTER", role = "DAMAGER", ranged = true },
			party = { { key = "tank", class = "WARRIOR", role = "TANK" } },
			mobs = { { key = "boss", tokens = { "target" }, health = 5, maxHealth = 100,
				creature = { name = "Humanoid", id = 11 } } },
		}
		pull:start():threat("boss", "tank", 1000):threat("boss", "player", { raw = 500, scaled = 40 })
		Mock.plates.Show("nameplate1", "boss")
		Mock.Advance(3)
		ne(PT().Of("nameplate1").advice, "COACH_SHORT_FLEE")
		ne(PT().Of("nameplate1").adviceRule, "Y1")
		eq(Mock.ns.CoachSigns.stats.below + Mock.ns.CoachSigns.stats.above, 0)
		eq(#Mock.errors, 0)
	end)
end)
