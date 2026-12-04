-- The Coach's short advice above a plate's name (M15.5, SPEC-10 §15.7; Q82): at most one plate, the one of the mob the
-- tip speaks about, the short form of what the strip says in the colour of that plate's badge; the `coach` mark alone
-- for a tip without a short form, nothing for A1, a demo tip, a tip at rest, a mob without a plate, the Coach off or
-- `plates.advice` off. Data/PlateThreat.lua says which plate (the slot's `advice`), the module's UI/PlateThreat.lua
-- draws it.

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
	it("puts the short form of the strip's tip on the mob it speaks about, and on no other plate", function()
		engage()
		Mock.Advance(2)
		local tip = CO().Current()
		eq(tip.rule, "D4")
		eq(tip.about, keyOf("nameplate1"))
		eq(withAdvice(), "nameplate1")
		eq(PT().AdviceUnit(), "nameplate1")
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
		isNil(PT().AdviceUnit())
		eq(#Mock.errors, 0)
	end)

	it("waits for the mob to have a plate, and never speaks on another mob's", function()
		local pull = newPull()
		pull:start():threat("boss", "tank", 1000):threat("boss", "player", { raw = 1100, scaled = 85 })
			:threat("add", "tank", 1000):threat("add", "player", 400)
		Mock.plates.Show("nameplate2", "add")
		Mock.Advance(2)
		eq(CO().Current().rule, "D4")
		eq(withAdvice(), "", "the mob of the tip has no plate")
		Mock.plates.Show("nameplate3", "boss")
		Mock.Advance(0.1)
		eq(withAdvice(), "nameplate3")
		eq(line("nameplate3").text, "Ease off")
		Mock.plates.Hide("nameplate3")
		eq(withAdvice(), "")
		isNil(PT().AdviceUnit())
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
		matches(PT().DebugLine(), "· advice: nameplate1 %(D4%)$")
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

	it("moves with the mob the tip speaks about (T8, D6), the other plate losing it", function()
		engage()
		Mock.Advance(2)
		shows("COACH_TANK_OVERTAKE_MOB", "nameplate2", "T8")
		eq(withAdvice(), "nameplate2")
		eq(PT().Of("nameplate1").advice, false)
		eq(line("nameplate2").text, "May be taken")
		shows("COACH_SPREAD", "nameplate1", "D6")
		eq(withAdvice(), "nameplate1")
		eq(line("nameplate1").text, "Ease off healing")
		shows("COACH_SPREAD", "nameplate2", "D6")
		eq(withAdvice(), "nameplate2")
	end)

	it("shows nothing for A1, for a demo tip, without a tip, or about a mob without a plate", function()
		engage()
		Mock.Advance(2)
		tell(tipFor("COACH_INSUFFICIENT", false, "A1"))
		eq(withAdvice(), "")
		local demo = tipFor("COACH_WARNING", keyOf("nameplate1"))
		demo.demo = true
		tell(demo)
		eq(withAdvice(), "", "invented values never go on a real plate")
		tell(tipFor("COACH_WARNING", keyOf("nameplate1")))
		eq(withAdvice(), "nameplate1")
		tell(nil)
		eq(withAdvice(), "")
		tell(tipFor("COACH_WARNING", "mob:someone-else"))
		eq(withAdvice(), "")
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

	it("shows none when the mob's plate has no key", function()
		Mock.secrets.Set{ identity = function(unit) return unit:find("^nameplate") ~= nil end,
			comparison = function(a, b) return a:find("^nameplate") ~= nil and b == "target" end }
		engage()
		Mock.Advance(2)
		eq(PT().Of("nameplate1").keyed, "none")
		notNil(CO().Current())
		eq(withAdvice(), "")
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
		deepEq(a.color, colour("state-safe"))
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
		truthy((a.toolIcon.cooldown._fills or 0) >= 1)
		truthy(a.line:GetWidth() <= 140, "width " .. a.line:GetWidth())
		falsy(a.toolIcon:IsMouseEnabled())
		falsy(a.toolIcon.cooldown:IsMouseEnabled())
		eq(#Mock.errors, 0)
	end)

	it("hands the cooldown over again at a check, and loses the tool with the book", function()
		Mock.spells.Answer("cooldown", "values")
		rogue()
		local a = advice("nameplate1")
		eq(a.toolIcon.cooldown._cooldown, "secret")
		local fills = a.toolIcon.cooldown._fills
		Mock.Fire("SPELL_UPDATE_COOLDOWN")
		Mock.Advance(1.2)
		truthy(a.toolIcon.cooldown._fills > fills)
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
