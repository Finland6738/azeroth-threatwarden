-- CoachRules: the rule table of the Threat Coach (SPEC-04 §2.1-§2.2, §2.5; COA-01-COA-05; ADR 0003). Lua 5.1, no game
-- API and no state: Data/Coach.lua fills a context from the rows of Data/ThreatModel.lua and Data/ThreatState.lua and
-- asks the rules of the player's role, in order of priority. Threatwarden's own.
--
-- A rule is { id, name, priority, cooldown (seconds), base (the category it rests on), tools, area, test(c, out) }.
-- `tools` (M16.4, SPEC-04 §9.2) lists the kinds of threat tool that may be added to its message, the first tried first
-- (nil: never a tool); `area` true lets a taunt on every mob around be tried after the single-mob ones (T1 only). The
-- tool never changes whether the rule holds, its priority, its cooldown or its category (CA-05). test returns
-- true when the rule holds and then fills `out` (the candidate tip, reused):
--   out.message, out.reason   locale keys (the reason says on what data the tip rests, never a cause, WR-03)
--   out.otherKey              the unitKey of the `%s` name of the keys, or false
--   out.args, out.nargs       the numbers of the message; out.reasonArgs, out.nreason those of the reason
--   out.category, out.confidence   ADR 0003: detected, calculated, estimated, predicted; high, medium (false for A1)
-- The signs of M20 (SPEC-04 §11, only with the switches `coachflee` and `coachpet`): the rules Y1-Y3 carry `sign` (the
-- name of the switch) instead of `tactic` or `signal`, and read c.flee (Y1: a followed humanoid may flee), c.petPulled (Y2:
-- the pet may have pulled on its own) and c.onPet (Y3: false, "threat" or "target"), which Data/Coach.lua and
-- Data/PlateThreat.lua fill from Data/CoachSigns.lua; a sign that is not readable is false, never guessed (YC-02).
-- Y1 and Y2 are hypotheses about what a mob or the pet does (CoachRules.SIGN_HYPOTHESIS): they say *may* (WR-19), have
-- the priorities 18 and 17 and no confidence. Y3 is a fact on another mob or the pet (priority 50).
-- The context `c`: c.me (the player's row, on the list), c.role ("tank", "healer", "dps"), c.holder (the row holding
-- the mob, nil: Unknown tank), c.second (the fresh `values` row with the highest scaled % after the holder, or nil),
-- c.others (other rows on the list), c.warning, c.danger (the thresholds in use).
-- With the `rolesignals` switch on (M12.3, SPEC-04 §8.5) Data/Coach.lua also fills c.pull (T8: the entry of the other
-- mob the player holds with the shortest time to pull, or nil), c.spread (D6: the number of fresh mobs where the player
-- is at Warning or above without holding the mob), c.ownDrop and c.otherDrop (D7, T9: the recent threat drop of the
-- player's row and of the other row that fell the most recently from the Warning threshold up, or nil; the tables of
-- Data/ThreatDrop.lua, read at once). A rule with a `signal` (the key of settings.signals) is asked only while that
-- signal is on (Coach.SignalOn); a hypothesis (the form `scaled` of D7 and T9) is category "hypothesis" with no
-- confidence and the priority 20: it never takes the place of a fact or a prediction (RS-05).
--
-- Every value a rule needs must be known: a rule whose number is missing does not hold (DAT-02, never invented). The
-- rules read only the rows' states (already cleaned by hysteresis and dwell, MON-10, MON-12) and their known numbers;
-- a prediction (D3, T4) holds only with a trend of medium or high confidence (COA-02, WR-01).
--
-- CoachRules.KEYS gives, for every key a tip can carry, the arguments of its text in order: "s" a unit's name (the
-- otherKey), "d" a whole number, "f" a number with one decimal, "c" the confidence word (CONF_*). Data/Coach.lua formats
-- with it and Tests/test_coach_wording.lua checks every language against it.
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local CoachRules = {}
ns.CoachRules, ns.modules.CoachRules = CoachRules, CoachRules

local type, pairs, floor, ceil = type, pairs, math.floor, math.ceil

CoachRules.RISING = 2   -- points per second beyond which the trend is "rising" (the arrow of the list, ThreatCalc.ARROW)

CoachRules.KEYS = {
	-- messages
	COACH_TANK_LOST = "s", COACH_TANK_BEHIND = "", COACH_TANK_DANGER = "s", COACH_TANK_DANGER_STATE = "",
	COACH_TANK_OVERTAKE = "sd", COACH_TANK_WARNING = "", COACH_TANK_OTHER = "", COACH_TANK_SAFE = "",
	COACH_AGGRO = "", COACH_AGGRO_HEALER = "", COACH_DANGER = "", COACH_DANGER_HEALER = "", COACH_RISING = "",
	COACH_RISING_HEALER = "", COACH_WARNING = "", COACH_WARNING_HEALER = "", COACH_WARNING_STATE = "", COACH_SAFE = "",
	COACH_SAFE_STATE = "", COACH_INSUFFICIENT = "",
	-- reasons
	COACH_WHY_HOLDER = "s", COACH_WHY_BEHIND = "", COACH_WHY_SECOND = "sdd", COACH_WHY_STATE = "",
	COACH_WHY_TREND_OTHER = "fc", COACH_WHY_SECOND_W = "sdd", COACH_WHY_HOLDER_TANK = "s", COACH_WHY_MARGIN = "dd",
	COACH_WHY_LEAD = "", COACH_WHY_TOP = "", COACH_WHY_P_DANGER = "dd", COACH_WHY_TREND = "ddc",
	COACH_WHY_P_WARNING = "dd", COACH_WHY_P_SAFE = "dc", COACH_WHY_UNKNOWN_TANK = "", COACH_WHY_MARGIN_UNKNOWN = "",
	-- the role signals of M12 (SPEC-04 §8.5, rule `rolesignals`)
	COACH_TANK_OVERTAKE_MOB = "sd", COACH_WHY_TREND_MOB = "fc", COACH_TANK_DROP = "sdd", COACH_TANK_DROP_RAW = "sdd",
	COACH_WHY_DROP_OTHER = "df", COACH_WHY_DROP_OTHER_RAW = "df", COACH_SPREAD = "d", COACH_WHY_SPREAD = "dd",
	COACH_DROP = "dd", COACH_DROP_RAW = "dd", COACH_WHY_DROP = "df", COACH_WHY_DROP_RAW = "df",
	-- the threat tool added to a tip (M16.4, SPEC-04 §9.6): the first `%s` is the name the game gives the ability, the
	-- second of PROTECT the unit; BASIS takes the kind and the category
	COACH_TOOL_DROP = "s", COACH_TOOL_LOWER = "s", COACH_TOOL_TAUNT = "s", COACH_TOOL_PROTECT = "ss",
	COACH_TOOL_BASIS = "ss", COACH_TOOL_READY = "", COACH_TOOL_SEE_ICON = "", COACH_TOOL_OUT_OF_RANGE = "",
	COACH_TOOL_NOT_KNOWN = "", COACH_TOOL_KIND_DROP = "", COACH_TOOL_KIND_LOWER = "", COACH_TOOL_KIND_TAUNT = "",
	COACH_TOOL_KIND_PROTECT = "",
	-- the tactical advice of M17 (SPEC-04 §10.5-§10.6, rules X1-X4, only with the `tactics` switch): the messages, their
	-- reasons, the notes of a tooltip, and the sentences and names of the tactical tools
	COACH_TACTIC_INTERRUPT = "", COACH_TACTIC_MAY_INTERRUPT = "", COACH_TACTIC_CONTROL = "s", COACH_TACTIC_WEAKEN = "", COACH_TACTIC_STRIP = "",
	COACH_WHY_CASTING = "", COACH_WHY_LOOSE = "s", COACH_WHY_ELITE = "", COACH_WHY_AURA = "",
	COACH_TACTIC_IMMUNE_UNKNOWN = "", COACH_TACTIC_INTERRUPTIBLE = "", COACH_TACTIC_INTERRUPTIBLE_UNKNOWN = "",
	COACH_TACTIC_TO_TANK = "", COACH_TACTIC_TANK_FAR = "",
	COACH_TOOL_CONTROL = "s", COACH_TOOL_INTERRUPT = "s", COACH_TOOL_SILENCE = "s", COACH_TOOL_WEAKEN = "s",
	COACH_TOOL_STRIP = "s", COACH_TOOL_KIND_CONTROL = "", COACH_TOOL_KIND_INTERRUPT = "", COACH_TOOL_KIND_SILENCE = "",
	COACH_TOOL_KIND_WEAKEN = "", COACH_TOOL_KIND_STRIP = "", COACH_TOOL_FORM_STUN = "", COACH_TOOL_FORM_INCAP = "",
	COACH_TOOL_FORM_ROOT = "", COACH_TOOL_FORM_SLOW = "",
	-- the signs of M20 (SPEC-04 §11.2, rules Y1-Y3, only with the switches `coachflee` and `coachpet`)
	COACH_MAY_FLEE = "", COACH_PET_PULLED = "", COACH_ON_PET = "", COACH_WHY_FLEE = "", COACH_WHY_PET_PULLED = "",
	COACH_WHY_PET_HOLDS = "", COACH_WHY_PET_TARGET = "", COACH_SHORT_FLEE = "", COACH_SHORT_PET = "",
	-- the reasons of A1 shared with the list (M2.5)
	WHY_SECRET = "", WHY_MISSING = "", WHY_ERROR = "", WHY_NO_UNIT = "", WHY_STALE_SHORT = "", WHY_INSUFFICIENT = "",
	WHY_LOW_CONFIDENCE = "", WHY_STATE_ONLY = "", WHY_UNKNOWN = "",
}

-- The message keys (the strip shows them; WR-06 limits their length) and the predicted ones (WR-01).
CoachRules.MESSAGES = { "COACH_TANK_LOST", "COACH_TANK_BEHIND", "COACH_TANK_DANGER", "COACH_TANK_DANGER_STATE",
	"COACH_TANK_OVERTAKE", "COACH_TANK_WARNING", "COACH_TANK_OTHER", "COACH_TANK_SAFE", "COACH_AGGRO",
	"COACH_AGGRO_HEALER", "COACH_DANGER", "COACH_DANGER_HEALER", "COACH_RISING", "COACH_RISING_HEALER", "COACH_WARNING",
	"COACH_WARNING_HEALER", "COACH_WARNING_STATE", "COACH_SAFE", "COACH_SAFE_STATE", "COACH_INSUFFICIENT" }
CoachRules.PREDICTED = { COACH_TANK_OVERTAKE = true, COACH_RISING = true, COACH_RISING_HEALER = true,
	COACH_WHY_TREND = true }

-- The keys of the role signals of M12 (SPEC-04 §8.5-§8.6): the messages and the reasons, and which are predictions (T8,
-- WR-11) and hypotheses (the form `scaled` of D7 and T9, WR-02, WR-08); the strip and the wording test read them.
CoachRules.SIGNAL_MESSAGES = { "COACH_TANK_OVERTAKE_MOB", "COACH_TANK_DROP", "COACH_TANK_DROP_RAW", "COACH_SPREAD",
	"COACH_DROP", "COACH_DROP_RAW" }
CoachRules.SIGNAL_REASONS = { "COACH_WHY_TREND_MOB", "COACH_WHY_DROP_OTHER", "COACH_WHY_DROP_OTHER_RAW",
	"COACH_WHY_SPREAD", "COACH_WHY_DROP", "COACH_WHY_DROP_RAW" }
CoachRules.SIGNAL_PREDICTED = { COACH_TANK_OVERTAKE_MOB = true, COACH_WHY_TREND_MOB = true }
CoachRules.SIGNAL_HYPOTHESIS = { COACH_TANK_DROP = true, COACH_WHY_DROP_OTHER = true, COACH_DROP = true,
	COACH_WHY_DROP = true, COACH_SHORT_DROP = true }
CoachRules.SIGNAL_WITHIN = 10   -- seconds: T8 holds for a mob whose time to pull is at most this (as T4)

-- The keys of the signs of M20 (SPEC-04 §11.2, §11.5): the messages and the reasons, and which are hypotheses (Y1 and Y2:
-- they say *may*, WR-19, WR-20, an exception to WR-02 and WR-08); the strip and the wording test read them. Y3 is a fact.
CoachRules.SIGN_MESSAGES = { "COACH_MAY_FLEE", "COACH_PET_PULLED", "COACH_ON_PET" }
CoachRules.SIGN_REASONS = { "COACH_WHY_FLEE", "COACH_WHY_PET_PULLED", "COACH_WHY_PET_HOLDS", "COACH_WHY_PET_TARGET" }
CoachRules.SIGN_HYPOTHESIS = { COACH_MAY_FLEE = true, COACH_WHY_FLEE = true, COACH_SHORT_FLEE = true,
	COACH_PET_PULLED = true, COACH_WHY_PET_PULLED = true }

-- The short form of each message for the advice above a plate's name (M15.5, SPEC-10 §15.7): at most three words, no
-- number, no name, no ability; false: no short form (the reassurances T7 and D5, T9 which speaks of another unit's
-- threat, and A1). The one place of this table; every message of MESSAGES and SIGNAL_MESSAGES has an entry.
CoachRules.SHORT = {
	COACH_TANK_LOST = "COACH_SHORT_TANK_LOST", COACH_TANK_BEHIND = "COACH_SHORT_TANK_BEHIND",
	COACH_TANK_DANGER = "COACH_SHORT_TANK_DANGER", COACH_TANK_DANGER_STATE = "COACH_SHORT_TANK_DANGER",
	COACH_TANK_OVERTAKE = "COACH_SHORT_TANK_OVERTAKE", COACH_TANK_WARNING = "COACH_SHORT_TANK_WARNING",
	COACH_TANK_OTHER = "COACH_SHORT_TANK_OTHER", COACH_TANK_SAFE = false,
	COACH_TANK_OVERTAKE_MOB = "COACH_SHORT_TANK_OVERTAKE_MOB", COACH_TANK_DROP = false, COACH_TANK_DROP_RAW = false,
	COACH_AGGRO = "COACH_SHORT_AGGRO", COACH_AGGRO_HEALER = "COACH_SHORT_AGGRO_HEALER",
	COACH_DANGER = "COACH_SHORT_DANGER", COACH_DANGER_HEALER = "COACH_SHORT_DANGER_HEALER",
	COACH_RISING = "COACH_SHORT_RISING", COACH_RISING_HEALER = "COACH_SHORT_RISING_HEALER",
	COACH_WARNING = "COACH_SHORT_WARNING", COACH_WARNING_HEALER = "COACH_SHORT_WARNING",
	COACH_WARNING_STATE = "COACH_SHORT_WARNING_STATE", COACH_SAFE = false, COACH_SAFE_STATE = false,
	COACH_SPREAD = "COACH_SHORT_SPREAD", COACH_DROP = "COACH_SHORT_DROP", COACH_DROP_RAW = "COACH_SHORT_DROP_RAW",
	COACH_INSUFFICIENT = false,
	-- M20 (SPEC-04 §11.2): Y1 and Y3 have one; Y2 has none (it does not say which mob)
	COACH_MAY_FLEE = "COACH_SHORT_FLEE", COACH_ON_PET = "COACH_SHORT_PET", COACH_PET_PULLED = false,
}
CoachRules.TACTIC_SHORT = { COACH_TACTIC_INTERRUPT = "COACH_SHORT_INTERRUPT",
	COACH_TACTIC_MAY_INTERRUPT = "COACH_SHORT_MAY_INTERRUPT", COACH_TACTIC_CONTROL = "COACH_SHORT_CONTROL",
	COACH_TACTIC_WEAKEN = "COACH_SHORT_WEAKEN", COACH_TACTIC_STRIP = "COACH_SHORT_STRIP" }
for message, short in pairs(CoachRules.TACTIC_SHORT) do
	CoachRules.SHORT[message] = short
end
for _, short in pairs(CoachRules.SHORT) do
	if short then CoachRules.KEYS[short] = "" end   -- a short form has no argument
end

-- The keys of a threat tool (SPEC-04 §9.6): the sentence and the name of each kind. The one place of these tables.
CoachRules.TOOL_SENTENCES = { drop = "COACH_TOOL_DROP", lower = "COACH_TOOL_LOWER", taunt = "COACH_TOOL_TAUNT",
	protect = "COACH_TOOL_PROTECT", control = "COACH_TOOL_CONTROL", interrupt = "COACH_TOOL_INTERRUPT",
	silence = "COACH_TOOL_SILENCE", weaken = "COACH_TOOL_WEAKEN", strip = "COACH_TOOL_STRIP" }
CoachRules.TOOL_KINDS = { drop = "COACH_TOOL_KIND_DROP", lower = "COACH_TOOL_KIND_LOWER",
	taunt = "COACH_TOOL_KIND_TAUNT", protect = "COACH_TOOL_KIND_PROTECT", control = "COACH_TOOL_KIND_CONTROL",
	interrupt = "COACH_TOOL_KIND_INTERRUPT", silence = "COACH_TOOL_KIND_SILENCE", weaken = "COACH_TOOL_KIND_WEAKEN",
	strip = "COACH_TOOL_KIND_STRIP" }
-- The name of each form of a `control` tool (SPEC-04 §10.3), for the tooltip.
CoachRules.TOOL_FORMS = { stun = "COACH_TOOL_FORM_STUN", incap = "COACH_TOOL_FORM_INCAP", root = "COACH_TOOL_FORM_ROOT",
	slow = "COACH_TOOL_FORM_SLOW" }

-- The tactical rules of M17 (SPEC-04 §10.5): the messages and the reasons (the strip shows them, the wording test reads
-- them), the notes a tooltip adds, their short forms, and the setting of settings.tactics.* each tool kind answers to
-- (a rule may name its own).
CoachRules.TACTIC_MESSAGES = { "COACH_TACTIC_INTERRUPT", "COACH_TACTIC_MAY_INTERRUPT", "COACH_TACTIC_CONTROL", "COACH_TACTIC_WEAKEN",
	"COACH_TACTIC_STRIP" }
CoachRules.TACTIC_REASONS = { "COACH_WHY_CASTING", "COACH_WHY_LOOSE", "COACH_WHY_ELITE", "COACH_WHY_AURA" }
CoachRules.TACTIC_NOTES = { "COACH_TACTIC_IMMUNE_UNKNOWN", "COACH_TACTIC_INTERRUPTIBLE",
	"COACH_TACTIC_INTERRUPTIBLE_UNKNOWN", "COACH_TACTIC_TO_TANK", "COACH_TACTIC_TANK_FAR" }
CoachRules.TACTIC_SETTING = { control = "control", interrupt = "interrupt", silence = "interrupt", weaken = "weaken",
	strip = "strip" }

-- The reason of an unknown row, a trend or a margin (Data/ThreatModel.lua, Data/ThreatState.lua) as a key of A1.
CoachRules.WHY = {
	secret = "WHY_SECRET", missing = "WHY_MISSING", error = "WHY_ERROR", ["no-unit"] = "WHY_NO_UNIT",
	stale = "WHY_STALE_SHORT", insufficient = "WHY_INSUFFICIENT", ["low-confidence"] = "WHY_LOW_CONFIDENCE",
	["state-only"] = "WHY_STATE_ONLY", ["margin-unknown"] = "COACH_WHY_MARGIN_UNKNOWN",
}

local function trusted(confidence) return ns.ThreatCalc.Trusted(confidence) end
CoachRules.Trusted = trusted

local function whole(v) return floor(v + 0.5) end

-- The scaled % of a fresh `values` row, whole, or nil.
local function percent(row)
	if not row or not row.present or row.stale or row.record.mode ~= "values" then return nil end
	local p = row.record.scaledPercent
	if type(p) ~= "number" then return nil end
	return whole(p)
end

local function fresh(row)
	return row.present and not row.stale and row.record.mode == "values"
end

local function set(out, message, reason, otherKey, category, confidence)
	out.message, out.reason, out.otherKey = message, reason, otherKey or false
	out.category, out.confidence = category, confidence
	out.nargs, out.nreason = 0, 0
	out.interruptible, out.serial = false, 0
	return true
end

local function arg(out, v)
	out.nargs = out.nargs + 1
	out.args[out.nargs] = v
end

local function rarg(out, v)
	out.nreason = out.nreason + 1
	out.reasonArgs[out.nreason] = v
end

local function keyOf(row) return row and row.record and row.record.unitKey or false end

-- The tank's numbers form: its margin is known and the second is a fresh `values` row (SPEC-04 §2.5: with the second
-- in `state`, the state form).
local function numbersForm(c)
	local me = c.me
	return me.stateReason == nil and type(me.margin) == "number" and percent(c.second) ~= nil
end

-- A state of the holding tank read from the game's lead (SPEC-03 §2.3): every holder state that is not plain numbers,
-- not "alone" and not "margin-unknown".
local function leadForm(c)
	local why = c.me.stateReason
	return why == nil or why == "state-only" or why == "margin"
end

local function healer(c, plain, forHealer)
	return c.role == "healer" and forHealer or plain
end

-- A threat drop (Data/ThreatDrop.lua) as a tip: the form `raw` is calculated (its own raw threat fell), the form
-- `scaled` is a hypothesis (SPEC-04 §8.4-§8.5); a hypothesis has no confidence. `own`: the player's drop (D7) or
-- another unit's (T9).
local function dropTip(out, d, own)
	local scaled = d.kind ~= "raw"
	local message, reason
	if own then
		message, reason = scaled and "COACH_DROP" or "COACH_DROP_RAW", scaled and "COACH_WHY_DROP" or "COACH_WHY_DROP_RAW"
	else
		message = scaled and "COACH_TANK_DROP" or "COACH_TANK_DROP_RAW"
		reason = scaled and "COACH_WHY_DROP_OTHER" or "COACH_WHY_DROP_OTHER_RAW"
	end
	set(out, message, reason, not own and d.unitKey or false, scaled and "hypothesis" or "calculated", false)
	arg(out, d.from)
	arg(out, d.to)
	if scaled then
		rarg(out, d.from - d.to)
	else
		rarg(out, whole((d.raw or 0) * 100))
	end
	rarg(out, floor((d.span or 0) * 10 + 0.5) / 10)
	return true
end

---------------------------------------------------------------------------------------------------------------------
-- The tactical rules (X1-X4, SPEC-04 §10.5, M17.4): only with the `tactics` switch. They read `c.tac`, the facts of ONE
-- visible, followed mob (TA-02, TA-03), which Data/PlateThreat.lua fills from its plate, the cast watch and the monitor:
--   followed    the mob is the monitored one, a mob of the tracker, or the player is on its threat list
--   casting     "cast", "channel" or false; serial the number of the cast; interruptible "yes", "no" or "unknown" (TA-05)
--   loose       the unitKey of the unit that holds the mob when it is another unit that is not a tank, else false (X2)
--   heldByTank, elite, monitored    X3: a tank holds it, the plate says an elite or a boss, it is the monitored mob
--   weaken      "on", "off" or "unknown": one of the character's own `weaken` debuffs on it (only with CastWatch.AURAS)
--   weakenDone, weakenShown         X3 without readable auras: it was shown already on this mob in this fight; it is
--               shown now
--   strippable  "magic", "enrage", false or "unknown": a helpful aura a `strip` tool removes (only with CastWatch.AURAS)
--   creature    the readable creature type id or false (TA-09)
-- `c.hasTool(rule, tac)` says whether the character knows a tool of the rule's kinds that may be shown for that mob
-- (TA-01: without one a tactical rule does not hold, the Coach never advises a generic action). `c.strip` is true for
-- the strip's context (X3 only on the monitored mob). A tactical rule has no signal and no alert (TA-14).
---------------------------------------------------------------------------------------------------------------------
local function tactic(c)
	local t = c.tac
	if t and t.followed and c.hasTool then return t end
	return nil
end

local X1, X2, X3, X4

X1 = { id = "X1", name = "interrupt", priority = 75, cooldown = 0, base = "detected", tactic = true, needsTool = true,
	tools = { "interrupt", "silence", "control" }, forms = { control = { "stun" } }, setting = "interrupt",
	test = function(c, out)
		local t = tactic(c)
		if not t or not t.casting or t.interruptible == "no" or not c.hasTool(X1, t) then return false end
		local yes = t.interruptible == "yes"   -- only a readable yes says "you can" (M18.9)
		set(out, yes and "COACH_TACTIC_INTERRUPT" or "COACH_TACTIC_MAY_INTERRUPT", "COACH_WHY_CASTING", false, "detected", "high")
		out.interruptible, out.serial = yes and "yes" or "unknown", t.serial or 0
		return true
	end }

X2 = { id = "X2", name = "control", priority = 74, cooldown = 8, base = "detected", tactic = true, needsTool = true,
	tools = { "control" }, setting = "control",
	test = function(c, out)
		local t = tactic(c)
		if not t or c.role == "tank" or not t.loose or not c.hasTool(X2, t) then return false end
		return set(out, "COACH_TACTIC_CONTROL", "COACH_WHY_LOOSE", t.loose, "detected", "high")
	end }

X3 = { id = "X3", name = "weaken", priority = 15, cooldown = 30, base = "detected", tactic = true, needsTool = true,
	tools = { "weaken" }, setting = "weaken",
	test = function(c, out)
		local t = tactic(c)
		if not t or not t.elite or not t.heldByTank or t.weaken == "on" then return false end
		if c.strip and not t.monitored then return false end   -- the strip's X3 speaks of the monitored mob
		-- the own debuff cannot be read: at most once per mob and fight (Q95); it stays while it is shown
		if t.weaken == "unknown" and t.weakenDone and not t.weakenShown then return false end
		if not c.hasTool(X3, t) then return false end
		return set(out, "COACH_TACTIC_WEAKEN", "COACH_WHY_ELITE", false, "detected", "high")
	end }

X4 = { id = "X4", name = "strip", priority = 25, cooldown = 8, base = "detected", tactic = true, needsTool = true,
	tools = { "strip" }, setting = "strip", byRemoves = true,
	test = function(c, out)
		local t = tactic(c)
		if not t or (t.strippable ~= "magic" and t.strippable ~= "enrage") or not c.hasTool(X4, t) then return false end
		return set(out, "COACH_TACTIC_STRIP", "COACH_WHY_AURA", false, "detected", "high")
	end }

CoachRules.X1, CoachRules.X2, CoachRules.X3, CoachRules.X4 = X1, X2, X3, X4
CoachRules.TACTIC_IDS = { "X1", "X2", "X3", "X4" }

---------------------------------------------------------------------------------------------------------------------
-- The signs (Y1-Y3, SPEC-04 §11.2, M20.2): hypotheses and a fact about a humanoid, the pet and what it holds. They read
-- only c.flee, c.petPulled and c.onPet, so they are also asked in the reduced contexts of §11.3 (no A1 there) and, per
-- plate, with c.tacOnly. No number in their lines (YC-01), no alert, no sound, no state (YC-03).
---------------------------------------------------------------------------------------------------------------------
local Y1, Y2, Y3

Y1 = { id = "Y1", name = "flee", priority = 18, cooldown = 0, base = "hypothesis", sign = "coachflee",
	tools = { "control" }, forms = { control = { "stun", "root", "slow" } }, setting = "control",
	test = function(c, out)
		if c.flee ~= true then return false end
		return set(out, "COACH_MAY_FLEE", "COACH_WHY_FLEE", false, "hypothesis", false)
	end }

Y2 = { id = "Y2", name = "pet-pulled", priority = 17, cooldown = 0, base = "hypothesis", sign = "coachpet",
	test = function(c, out)
		if c.petPulled ~= true then return false end
		return set(out, "COACH_PET_PULLED", "COACH_WHY_PET_PULLED", false, "hypothesis", false)
	end }

Y3 = { id = "Y3", name = "pet-held", priority = 50, cooldown = 0, base = "detected", sign = "coachpet",
	test = function(c, out)
		local how = c.onPet
		if how ~= "threat" and how ~= "target" then return false end
		return set(out, "COACH_ON_PET", how == "threat" and "COACH_WHY_PET_HOLDS" or "COACH_WHY_PET_TARGET", false,
			"detected", "high")
	end }

CoachRules.Y1, CoachRules.Y2, CoachRules.Y3 = Y1, Y2, Y3
CoachRules.SIGN_IDS = { "Y1", "Y2", "Y3" }

---------------------------------------------------------------------------------------------------------------------
-- The tank (T1-T9)
---------------------------------------------------------------------------------------------------------------------
CoachRules.TANK = {
	{ id = "T1", name = "tank-lost", priority = 100, cooldown = 0, base = "detected",
		tools = { "taunt" }, area = true,
		test = function(c, out)
			local me = c.me
			if me.state ~= "DANGER" or me.stateReason ~= "lost-aggro" or not c.holder then return false end
			return set(out, "COACH_TANK_LOST", "COACH_WHY_HOLDER", keyOf(c.holder), "detected", "high")
		end },
	{ id = "T2", name = "tank-behind", priority = 90, cooldown = 0, base = "detected",
		tools = { "taunt" },
		test = function(c, out)
			local me = c.me
			if not me.isHolder or me.state ~= "DANGER" or me.stateReason ~= "behind" then return false end
			return set(out, "COACH_TANK_BEHIND", "COACH_WHY_BEHIND", false, "detected", "high")
		end },
	{ id = "T3", name = "tank-danger", priority = 80, cooldown = 0, base = "calculated",
		tools = { "protect" },
		test = function(c, out)
			local me = c.me
			if not me.isHolder or me.state ~= "DANGER" or not leadForm(c) then return false end
			if numbersForm(c) then
				set(out, "COACH_TANK_DANGER", "COACH_WHY_SECOND", keyOf(c.second), "calculated", "high")
				rarg(out, percent(c.second))
				rarg(out, c.danger)
				return true
			end
			return set(out, "COACH_TANK_DANGER_STATE", "COACH_WHY_STATE", false, "detected", "high")
		end },
	X1,
	{ id = "T4", name = "tank-overtake", priority = 70, cooldown = 8, base = "predicted",
		test = function(c, out)
			local me, second = c.me, c.second
			if not me.isHolder or not fresh(me) or (me.state ~= "SAFE" and me.state ~= "WARNING") then return false end
			if not second or not fresh(second) then return false end
			local t, trend = second.overtakeIn, second.trend
			if type(t) ~= "number" or type(trend) ~= "number" or trend <= 0 or not trusted(second.trendConfidence) then
				return false
			end
			set(out, "COACH_TANK_OVERTAKE", "COACH_WHY_TREND_OTHER", keyOf(second), "predicted", second.trendConfidence)
			arg(out, ceil(t - 1e-9))
			rarg(out, floor(trend * 10 + 0.5) / 10)
			return true
		end },
	{ id = "T5", name = "tank-warning", priority = 60, cooldown = 8, base = "calculated",
		tools = { "protect" },
		test = function(c, out)
			local me = c.me
			if not me.isHolder or me.state ~= "WARNING" or not leadForm(c) then return false end
			if numbersForm(c) then
				set(out, "COACH_TANK_WARNING", "COACH_WHY_SECOND_W", keyOf(c.second), "calculated", "high")
				rarg(out, percent(c.second))
				rarg(out, c.warning)
				return true
			end
			return set(out, "COACH_TANK_WARNING", "COACH_WHY_STATE", false, "detected", "high")
		end },
	{ id = "T8", name = "tank-overtake-mob", priority = 55, cooldown = 8, base = "predicted", signal = "otherMob",
		test = function(c, out)
			local entry = c.pull
			if not entry then return false end
			local t, trend = entry.pullIn, entry.pullTrend
			local unit = entry.pullUnit
			if type(t) ~= "number" or type(trend) ~= "number" or trend <= 0 or not trusted(entry.pullConfidence)
				or not unit then
				return false
			end
			set(out, "COACH_TANK_OVERTAKE_MOB", "COACH_WHY_TREND_MOB", unit.unitKey, "predicted", entry.pullConfidence)
			arg(out, ceil(t - 1e-9))
			rarg(out, floor(trend * 10 + 0.5) / 10)
			return true
		end },
	Y3,
	{ id = "T6", name = "tank-other", priority = 30, cooldown = 8, base = "detected",
		test = function(c, out)
			local me, holder = c.me, c.holder
			if me.record.role ~= "TANK" or me.isHolder or not holder or holder == me or not holder.isTank then
				return false
			end
			return set(out, "COACH_TANK_OTHER", "COACH_WHY_HOLDER_TANK", keyOf(holder), "detected", "high")
		end },
	X4,
	{ id = "T9", name = "tank-drop", priority = 20, cooldown = 8, base = "hypothesis", signal = "drop",
		test = function(c, out)
			local d = c.otherDrop
			if not d or not c.me.isHolder then return false end
			return dropTip(out, d, false)
		end },
	Y1,
	Y2,
	X3,
	{ id = "T7", name = "tank-safe", priority = 10, cooldown = 15, base = "calculated",
		test = function(c, out)
			local me = c.me
			if not me.isHolder or me.state ~= "SAFE" or c.others < 1 or not leadForm(c) then return false end
			if numbersForm(c) then
				set(out, "COACH_TANK_SAFE", "COACH_WHY_MARGIN", false, "calculated", "high")
				rarg(out, percent(c.second))
				rarg(out, whole(me.margin))
				return true
			end
			return set(out, "COACH_TANK_SAFE", "COACH_WHY_LEAD", false, "detected", "high")
		end },
}

---------------------------------------------------------------------------------------------------------------------
-- The damage dealer and the healer (D1-D5): the healer has its own words for D1-D4. At WARNING (D4) both are told to
-- ease off (fewer casts, lower ranks), at DANGER (D2) to stop damage or healing for a moment (SPEC-09 Q7, the owner's
-- decision of 2026-11-26); the state-only forms say only what is known, without numbers.
---------------------------------------------------------------------------------------------------------------------
CoachRules.OTHER = {
	{ id = "D1", name = "aggro", priority = 100, cooldown = 0, base = "detected",
		tools = { "drop", "lower", "control" },
		test = function(c, out)
			local me = c.me
			-- with no tank at all there is nobody to give it back to: the badge says DANGER, no line (M18.14)
			if c.noTank or me.state ~= "DANGER" or me.stateReason ~= "aggro" then return false end
			return set(out, healer(c, "COACH_AGGRO", "COACH_AGGRO_HEALER"), "COACH_WHY_TOP", false, "detected", "high")
		end },
	{ id = "D2", name = "danger", priority = 90, cooldown = 0, base = "detected",
		tools = { "lower" },
		test = function(c, out)
			local me = c.me
			local p = percent(me)
			if me.isHolder or me.state ~= "DANGER" or me.stateReason ~= nil or not p then return false end
			set(out, healer(c, "COACH_DANGER", "COACH_DANGER_HEALER"), "COACH_WHY_P_DANGER", false, "detected", "high")
			rarg(out, p)
			rarg(out, c.danger)
			return true
		end },
	{ id = "D3", name = "rising", priority = 80, cooldown = 8, base = "predicted",
		test = function(c, out)
			local me = c.me
			local trend = me.trend
			if me.isHolder or not fresh(me) or type(trend) ~= "number" or trend <= 0
				or not trusted(me.trendConfidence) then
				return false
			end
			-- the predicted Warning of the list (ThreatState) speaks first; else the time to the overtake, when rising
			local reach, t
			if me.stateReason == "predicted" and type(me.predictedIn) == "number" then
				reach, t = c.danger, me.predictedIn
			elseif trend > CoachRules.RISING and type(me.overtakeIn) == "number" then
				reach, t = 100, me.overtakeIn
			else
				return false
			end
			set(out, healer(c, "COACH_RISING", "COACH_RISING_HEALER"), "COACH_WHY_TREND", false, "predicted",
				me.trendConfidence)
			rarg(out, reach)
			rarg(out, ceil(t - 1e-9))
			return true
		end },
	X1,
	X2,
	{ id = "D6", name = "spread", priority = 65, cooldown = 8, base = "calculated", signal = "spread",
		tools = { "lower" },
		test = function(c, out)
			local n = c.spread
			if c.role ~= "healer" or type(n) ~= "number" or n < 2 then return false end
			set(out, "COACH_SPREAD", "COACH_WHY_SPREAD", false, "calculated", "high")
			arg(out, n)
			rarg(out, n)
			rarg(out, c.warning)
			return true
		end },
	{ id = "D4", name = "warning", priority = 60, cooldown = 8, base = "detected",
		tools = { "lower" },
		test = function(c, out)
			local me = c.me
			if me.state ~= "WARNING" then return false end
			if me.stateReason == "state-only" then
				return set(out, "COACH_WARNING_STATE", "COACH_WHY_STATE", false, "detected", "high")
			end
			local p = percent(me)
			if me.stateReason ~= nil or not p then return false end
			set(out, healer(c, "COACH_WARNING", "COACH_WARNING_HEALER"), "COACH_WHY_P_WARNING", false, "detected",
				"high")
			rarg(out, p)
			rarg(out, c.warning)
			return true
		end },
	Y3,
	X4,
	{ id = "D7", name = "drop", priority = 20, cooldown = 8, base = "hypothesis", signal = "drop",
		test = function(c, out)
			local d = c.ownDrop
			if not d then return false end
			return dropTip(out, d, true)
		end },
	Y1,
	Y2,
	X3,
	{ id = "D5", name = "safe", priority = 10, cooldown = 15, base = "estimated",
		test = function(c, out)
			local me = c.me
			if me.state ~= "SAFE" or not c.holder then return false end
			if me.stateReason == "state-only" then
				return set(out, "COACH_SAFE_STATE", "COACH_WHY_STATE", false, "detected", "high")
			end
			local p, trend = percent(me), me.trend
			if me.stateReason ~= nil or not p or type(trend) ~= "number" or trend > CoachRules.RISING
				or not trusted(me.trendConfidence) then
				return false
			end
			set(out, "COACH_SAFE", "COACH_WHY_P_SAFE", false, "estimated", me.trendConfidence)
			rarg(out, p)
			return true
		end },
}

---------------------------------------------------------------------------------------------------------------------
-- A1: not enough data for advice
---------------------------------------------------------------------------------------------------------------------
-- The reason key of A1 when the data does not allow a tip, or nil when the data is there (then no rule holding means
-- there is nothing to say now, or the rule that holds waits for its cooldown: no tip, not "not enough data").
function CoachRules.Insufficient(c)
	local me = c.me
	local rec = me.record
	if me.stale or rec.mode == "none" or me.state == "UNKNOWN" or me.state == nil then
		return CoachRules.WHY[me.stateReason or me.reason or "missing"] or "WHY_UNKNOWN"
	end
	if not c.holder then return "COACH_WHY_UNKNOWN_TANK" end
	if c.role == "tank" then
		if me.isHolder and me.stateReason == "margin-unknown" then return "COACH_WHY_MARGIN_UNKNOWN" end
		return nil
	end
	if rec.mode == "values" and not me.isHolder then
		if me.trend == nil then return CoachRules.WHY[me.trendReason or "insufficient"] or "WHY_INSUFFICIENT" end
		if not trusted(me.trendConfidence) then return "WHY_LOW_CONFIDENCE" end
	end
	return nil
end

CoachRules.A1 = { id = "A1", name = "insufficient", priority = 0, cooldown = 0, base = false,
	test = function(c, out)
		local why = CoachRules.Insufficient(c)
		if not why then return false end
		return set(out, "COACH_INSUFFICIENT", why, false, false, false)
	end }

CoachRules.BY_ID = { A1 = CoachRules.A1 }
for _, list in ipairs({ CoachRules.TANK, CoachRules.OTHER }) do
	for _, rule in ipairs(list) do CoachRules.BY_ID[rule.id] = rule end
end

-- The rules of a Coach role, in order of priority (A1 is asked last, by Data/Coach.lua).
function CoachRules.For(role)
	return role == "tank" and CoachRules.TANK or CoachRules.OTHER
end

---------------------------------------------------------------------------------------------------------------------
-- One advice per plate (M15.7, SPEC-10 §15.7, SPEC-04 §2.3, D61)
---------------------------------------------------------------------------------------------------------------------
-- The judgment of one plate: the same rules as the strip's (the tables above, tested with a context made from the
-- plate's own record by Data/PlateThreat.lua), asked in order of priority for the Coach role of the plate. No rule of a
-- `signal` (T8, T9, D6, D7: they speak of recorded drops or of several mobs together, not of one plate's record), no A1
-- (a plate with nothing to say says nothing). A rule whose data the plate's source lacks does not hold (every rule
-- already requires what it reads: D3 and T4 a trend and a time, T1 a known holder). COA-03 per plate: `state` is the
-- plate's own { rule = the id shown or false, left = rule id -> when it left the plate, waiting = a rule held at the last
-- judgment but waited for its cooldown }; a rule with a cooldown that
-- leaves the plate does not come back before it, and a rule interrupted by a higher fact without a cooldown keeps none.
-- M17.4 (SPEC-04 §10.5): the tactical rules X1-X4 are asked in the same order with the threat rules, on the plate's own
-- tactical context (`c.tac`); `c.tacOnly` (a plate that shows no WARNING or DANGER) asks only them; `weakened` says
-- that X3 was shown on this mob in this fight. M18.9 (Q165): an X1 whose answer is not a readable yes gives way to a
-- threat rule with words that holds and does not wait, and comes back when there is none. Nothing is allocated. Returns the rule shown (its candidate tip is in `out`, as `test` leaves it) or nil.
CoachRules.PLATE_EPSILON = 1e-9

function CoachRules.NewState()
	local left = {}
	for id in pairs(CoachRules.BY_ID) do left[id] = -math.huge end
	return { rule = false, left = left, waiting = false, weakened = false }
end

-- A candidate tip table to hand to JudgePlate (reused by the caller).
function CoachRules.NewCandidate()
	return { message = false, reason = false, otherKey = false, category = false, confidence = false,
		args = { 0, 0, 0 }, nargs = 0, reasonArgs = { 0, 0, 0 }, nreason = 0, interruptible = false, serial = 0 }
end

-- The plate has no advice now (not WARNING or DANGER, the Coach off, ...): the rule shown leaves it.
function CoachRules.PlateIdle(state, now)
	state.waiting = false
	local shown = state.rule
	if shown then
		state.left[shown] = now
		state.rule = false
	end
end

function CoachRules.JudgePlate(c, state, now, out)
	local list = CoachRules.For(c.role)
	local picked, unsure = nil, false
	local shown, left = state.rule, state.left
	state.waiting = false
	for i = 1, #list do
		local rule = list[i]
		local own = rule.tactic or rule.sign
		if not rule.signal and not (own and unsure) and (own or not c.tacOnly) and rule.test(c, out) then
			if rule.id == shown or rule.cooldown <= 0 or now - left[rule.id] >= rule.cooldown - CoachRules.PLATE_EPSILON then
				if rule == X1 and out.interruptible ~= "yes" and not c.tacOnly then
					unsure = true
				elseif not unsure or CoachRules.SHORT[out.message] then
					picked = rule
					break
				end
			else
				state.waiting = true   -- it holds but waits for its cooldown: judged again at the next pass
			end
		end
	end
	if unsure and not picked then
		picked = X1
		X1.test(c, out)   -- the rules asked after it may have written on the candidate
	end
	if not picked then
		if shown then   -- the rule shown leaves the plate (its cooldown starts); `waiting` stays as the loop set it
			left[shown] = now
			state.rule = false
		end
		return nil
	end
	if picked.id ~= shown then
		-- a rule interrupted by a fact of higher priority without a cooldown did not end: it keeps no cooldown
		if shown and not (picked.priority > CoachRules.BY_ID[shown].priority and picked.cooldown <= 0) then
			left[shown] = now
		end
		state.rule = picked.id
	end
	if picked.id == "X3" then state.weakened = true end   -- once per mob and fight without readable auras (Q95)
	return picked
end

-- May the strip's tip (message, rule) stay on the plate of its mob while that plate is SAFE (Q99)? The predictions
-- D3, T4 and T8 do; the reassurances without a short form (T7, D5, T9: the `coach` mark alone) do; nothing else.
function CoachRules.SafeAdvice(message)
	if CoachRules.PREDICTED[message] or CoachRules.SIGNAL_PREDICTED[message] then return true end
	return CoachRules.SHORT[message] == false and message ~= "COACH_INSUFFICIENT"
end

if ns.addon then ns.addon.CoachRules = CoachRules end
