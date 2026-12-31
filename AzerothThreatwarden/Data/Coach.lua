-- Coach: the Threat Coach, one tip at a time with its reason, category and confidence (SPEC-04 §2, §4.1, §5;
-- COA-01-COA-05; ADR 0003, 0014). Lua 5.1, no game API but the clock through Compat. Threatwarden's own.
--
-- Evaluated after every THREAT_UPDATED (Coach comes after Data/ThreatState.lua in the TOC, so the states, the tank and
-- the holder of that update are already known; the STATE_CHANGED and AGGRO_CHANGED of an update arrive while the
-- states are still being written, so the Coach does not decide on them), and at COMBAT_ENDED, DEMO_CHANGED and the
-- change of `settings.coach.enabled`. Only while the `coach` switch is on (ADR 0014), the setting is on, in combat
-- (the scanner's own flag) with a monitored mob, with the player on its threat list and someone else on it too
-- (alone with your own mob there is nothing to advise); otherwise no tip.
--
-- The rules of the player's Coach role (Data/CoachRules.lua) are asked in order of priority: the first that holds and
-- is not waiting for its cooldown is the tip. A rule with a cooldown that leaves the strip does not come back before
-- its cooldown (COA-03). When no rule holds, A1 (Not enough data for advice) says why when the data does not allow a
-- tip; when the data is there, there is no tip (the strip stays empty, SPEC-04 §3.1), also while the rule that holds
-- waits for its cooldown. A rule interrupted by a higher fact without a cooldown (aggro, Danger, a tank behind or
-- lost) keeps no cooldown: back from Danger to Warning, the Warning tip comes back at once. Turning the Coach off in
-- the settings forgets the cooldowns. With the same rule the numbers
-- of the text change at most once a second (NUMBERS_EVERY); a change of rule or of key is shown at once.
--
-- COACH_TIP(tip) when the tip changes; COACH_TIP(nil) when there is none any more. `tip` is one reused table (a
-- listener that keeps it copies it):
--   { rule (T1-T9, D1-D7, A1), name, role, message, reason (locale keys), args, nargs, reasonArgs, nreason (numbers of
--     the message and of the reason), otherKey (the unit of the `%s`, or false), category, confidence (false for A1),
--     priority, since, mobKey, about, demo }
-- `about` (M15.5, SPEC-10 §15.7) is the key of the mob the tip speaks about, for the advice above a plate's name: the
-- monitored mob; for T8 the mob of c.pull; for D6 the counted mob with the highest state of the player (on a tie the
-- monitored one, then the order of the Dungeon Focus); false for A1. Only in memory, as mobKey. A change of `about` is
-- a change of the tip: shown at once.
--
-- Threat tools (M16.4, SPEC-04 §9, CA-01-CA-13), only while Data/AbilityBook.lua reads (the `classadvice` switch, the
-- Coach and settings.advice.enabled): after the rule is chosen, tip.tool is one tool of the kinds of the rule (its
-- `tools`), or false: { kind, row, id, ready ("ready", "not-readable"), inRange, demo, seq }. The first known tool
-- that is not readably *not ready* nor unusable and whose name and icon the game gives; each kind has its setting. It
-- is chosen when the tip changes (rule, form, role, mob, the unit of a `protect`) and when the book changes (at most 2
-- calls a candidate, then the name and the icon), never per update; COACH_TIP is emitted also when only the tool
-- changes. `seq` grows when the tool changes (the plates redraw). The name and the icon are kept here in memory only
-- (Coach.ToolFace), never in the tip, on the Bus or saved (CA-08, CA-09). The demo has an invented tool on D4 and
-- calls nothing (CA-07). Off, tip.tool stays false and the Coach is as in v0.15.0 (CA-10).
-- Tactical advice (M17.4, SPEC-04 §10, TA-01-TA-15), only with the `tactics` switch (Features.Tactics: with `classadvice`)
-- and while the cast watch, the book and the threat on the plates read: the rules X1-X4 (Data/CoachRules.lua) are asked in
-- their place of the order of priority, each on the facts of ONE mob that Data/PlateThreat.lua gives (a visible, followed
-- enemy plate; the target first, then the monitored mob, then the highest state, then the order of the tokens): the
-- first mob on which the rule holds is the tip's `about`. A tactical rule needs a known tool (TA-01): `hasTool` asks the
-- tool of the rule for that mob (Coach.PlateTool, made again at most once a second) and the tip is dropped if its tool is
-- gone when it is chosen. `tip.interruptible` ("yes", "unknown" or false) and `tip.serial` (the cast) belong to X1. A plate
-- judges its own tactical rule against its own threat rule (PlateThreat, D61); the strip keeps one tip. Off: nothing is
-- asked or listened to and the Coach is that of v0.16.0 (TA-13).
-- The signs of M20 (M20.2, SPEC-04 §11, YC-01-YC-06), only with the switches `coachflee` (Y1) and `coachpet` (Y2, Y3):
-- the rules Y1-Y3 (a `sign` each, the name of its switch) read c.flee, c.petPulled and c.onPet, which Evaluate fills from
-- Data/CoachSigns.lua once per evaluation. Their contexts are wider than the other rules' (§11.3): the player alone with
-- the monitored mob asks Y1-Y3, no monitored mob (or the player not on its list) asks Y2 and Y3, both without A1 and with
-- the role the player is assigned (`healer`, else `dps`: the words of the signs are the same for every role); out of
-- combat nothing. A sign's text says nothing of a number (YC-01); its `about` is the mob of Y1 (the monitored one) or of
-- Y3 (the first mob it holds on), none for Y2; the rule shown starts its HOLD seconds in CoachSigns (Shown, YC-05), and
-- COACH_SIGN_CHANGED evaluates again. Off, the Coach is that of v1.0.0 (nothing is asked, read or listened to).
-- Never a name, never a secret value: the rows hold none (SPEC-01 §3.3). Coach.Text formats a tip for the strip
-- (M3.4). Allocation-free per update after the warm-up (ARC-06).
--
-- Role signals (M12.3, SPEC-04 §8.5, RS-01-RS-08), only with the `rolesignals` switch on: the rules T8, T9, D6 and D7
-- (a `signal` key each, settings.signals.*, all on by default) are asked too, the role being the Coach's (roleOf), never
-- the profile's. Evaluate fills what they read (T8 and D6 from the entries of Data/MobTracker.lua, T9 and D7 from the drops
-- of Data/ThreatDrop.lua, listened at THREAT_DROP) once per evaluation: no reading of the game, nothing allocated. A
-- hypothesis (the form `scaled` of T9 and D7) has priority 20 and no confidence; it never raises an alert. Switch off,
-- these rules are never asked and the Coach is as in v0.11.0.
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local Coach = {}
ns.Coach, ns.modules.Coach = Coach, Coach

local type, pairs, ipairs, floor = type, pairs, ipairs, math.floor

Coach.NUMBERS_EVERY = 1   -- seconds between two changes of the numbers of the same rule
local EPSILON = 1e-9
local ENABLED_PATH = "account.settings.coach.enabled"
local SIGNALS_PREFIX = "account.settings.signals."
local ADVICE_PREFIX = "account.settings.advice."
local TACTICS_PREFIX = "account.settings.tactics."
Coach.TOOL_EVERY = 1          -- seconds between two choices of the tool of a tactical rule (the game's answers change)

local Rules, Compat, Config = ns.CoachRules, ns.Compat, ns.Config

local enabled = Config.COACH_DEFAULTS.enabled

local function newTip()
	return { rule = false, name = false, role = false, message = false, reason = false, args = { 0, 0, 0 }, nargs = 0,
		reasonArgs = { 0, 0, 0 }, nreason = 0, otherKey = false, category = false, confidence = false, priority = 0,
		since = 0, mobKey = false, about = false, demo = false, tool = false, interruptible = false, serial = 0 }
end

local tip = newTip()          -- the tip shown (emitted)
local cand = newTip()         -- the candidate of an evaluation
local shown = nil             -- the id of the rule shown, nil: no tip
local numbersAt = 0           -- when the numbers of the shown tip last changed
local leftAt = {}             -- rule id -> when it last left the strip
for id in pairs(Rules.BY_ID) do leftAt[id] = -math.huge end

local ctx = { me = nil, role = "dps", holder = nil, second = nil, others = 0, warning = 0, danger = 0,
	pull = nil, spread = 0, spreadKey = false, ownDrop = nil, otherDrop = nil, tac = nil, tacAbout = false, strip = true,
	tacOnly = false, hasTool = nil, flee = false, onPet = false, petPulled = false, fleeAbout = false, petAbout = false,
	reduced = false, noTank = false }
local signals = {}            -- settings.signals: which role signals may show (the keys of Config.SIGNALS_DEFAULTS)
for key, value in pairs(Config.SIGNALS_DEFAULTS) do signals[key] = value end

Coach.stats = { tips = 0, cleared = 0, evaluations = 0, rules = {} }
for id in pairs(Rules.BY_ID) do Coach.stats.rules[id] = 0 end

-- The tool of the tip (reused; tip.tool is this table or false), and the name and icon the game gave for it.
local tool = { kind = false, row = false, id = false, ready = false, inRange = nil, demo = false, seq = 0, form = false }
local toolName, toolIcon = nil, nil
local aside = nil             -- a tool preferred to the one shown but set aside as not ready or not usable
local kinds = {}              -- settings.advice.<kind>: false only when saved off (CA-06)
local tacticKinds = {}        -- settings.tactics.<key>: false only when saved off (SPEC-04 §10.7)

local function on()
	return ns.Features ~= nil and ns.Features.On("coach")
end

local function emit(event, ...)
	if ns.Bus then ns.Bus.Emit(event, ...) end
end

local function readSettings()
	local value = Config.Get and Config:Get(ENABLED_PATH)
	if type(value) ~= "boolean" then value = Config.COACH_DEFAULTS.enabled end
	enabled = value
	for key, default in pairs(Config.SIGNALS_DEFAULTS) do
		local v = Config.Get and Config:Get(SIGNALS_PREFIX .. key)
		if type(v) ~= "boolean" then v = default end
		signals[key] = v
	end
	for _, kind in ipairs(ns.Abilities and ns.Abilities.KINDS or {}) do
		kinds[kind] = not (Config.Get and Config:Get(ADVICE_PREFIX .. kind) == false)
	end
	for _, key in ipairs({ "interrupt", "control", "weaken", "strip", "toTank" }) do
		tacticKinds[key] = not (Config.Get and Config:Get(TACTICS_PREFIX .. key) == false)
	end
end

function Coach.Enabled() return enabled end

-- Do the tactical rules read now (SPEC-04 §10, TA-13)? The switch with `classadvice`, the cast watch reading (the Coach,
-- the advice and the tactics settings), the book with its tactical rows, and the threat on the plates reading.
function Coach.TacticsOn()
	local W, Book, PT = ns.CastWatch, ns.AbilityBook, ns.PlateThreat
	return W ~= nil and W.active == true and Book ~= nil and Book.tactics == true and PT ~= nil and PT.active == true
end

-- True while the role signals may show: the `rolesignals` switch (SPEC-04 §8.9) and, for a `key` of settings.signals,
-- its setting.
local wantSignals = true    -- the player's switch *Role signals* (M23.4, SPEC-03 §8.5), kept: asked when a setting changes
local SIGNALS_KEY = "account.settings.features.signals"

local function signalsDev()
	return ns.Features ~= nil and ns.Features.On("rolesignals")
end
local function signalsOn() return wantSignals and signalsDev() end

-- Asks the page's switch again. With `featuretoggles` off it does not count and neither does the Coach it needs (v0.22.0).
-- Returns whether it changed.
local function readWanted()
	local FT = ns.FeatureToggles
	if not FT then return false end
	local want = not FT.Active() or FT.IsOn("signals")
	if want == wantSignals then return false end
	wantSignals = want
	return true
end
function Coach.SignalOn(key)
	if not signalsOn() then return false end
	return key == nil or signals[key] == true
end

-- The tip shown now, or nil.
function Coach.Current()
	if shown == nil then return nil end
	return tip
end

---------------------------------------------------------------------------------------------------------------------
-- The context of an evaluation
---------------------------------------------------------------------------------------------------------------------
-- The Coach role of the player's row (SPEC-04 §2.1): the tank rules for a row treated as a tank, the healer's words for
-- the HEALER role, the damage dealer's for every other (DAMAGER, NONE, or a role that cannot be read [probe P9]).
local function roleOf(me)
	if me.isTank then return "tank" end
	if me.record.role == "HEALER" then return "healer" end
	return "dps"
end

local HIGH = { WARNING = 1, DANGER = 2 }   -- the player's states D6 counts, DANGER first

-- T8, T9, D6, D7 (SPEC-04 §8.5): what their rules read, once per evaluation and only with the switch on. T8: the other
-- mob the player holds with the shortest time to pull of at least medium confidence within SIGNAL_WITHIN seconds; D6: how
-- many fresh mobs the player is at Warning or above on without holding them (the monitored mob by its row, the others by
-- their entries); T9 and D7: the recent drop of another row from the Warning threshold up (the tank holding the mob) or
-- of the player's own.
local function fillSignals(now)
	ctx.pull, ctx.spread, ctx.spreadKey, ctx.ownDrop, ctx.otherDrop = nil, 0, false, nil, nil
	if not signalsOn() then return end
	local me, role = ctx.me, ctx.role
	local myKey = me.record.unitKey
	local mobKey = ns.ThreatModel.mobKey
	local Drop = ns.ThreatDrop
	if signals.drop and Drop and Drop.enabled then
		if role == "tank" then
			if me.isHolder then ctx.otherDrop = Drop.RecentOther(myKey, mobKey, now, ctx.warning) end
		else
			ctx.ownDrop = Drop.Recent(myKey, mobKey, now)
		end
	end
	local Tracker, Features = ns.MobTracker, ns.Features
	if not (Tracker and Features.On("multitarget") and Tracker.Enabled()) then return end
	local wantPull = role == "tank" and signals.otherMob and ns.MobRisk.TimeToPullOn()
	local wantSpread = role == "healer" and signals.spread
	if not (wantPull or wantSpread) then return end
	local list, n = Tracker.List()
	local spread, best = 0, nil
	-- D6's mob: the highest state of the player; topEntry nil while it is the monitored one, which wins a tie
	local top, topEntry = 0, nil
	if wantSpread and not me.isHolder and not me.stale and (me.state == "WARNING" or me.state == "DANGER") then
		spread, top = 1, HIGH[me.state]
	end
	local within = Rules.SIGNAL_WITHIN
	for i = 1, n do
		local entry = list[i]
		local state = entry.state
		if not entry.monitored and state and state ~= "UNKNOWN" and entry.mode ~= "none" then
			local mine = entry.selfState
			if wantSpread and (mine == "WARNING" or mine == "DANGER") and entry.holderKey ~= myKey then
				spread = spread + 1
				local rank = HIGH[mine]
				if rank > top or (rank == top and topEntry and ns.MobRisk.Before(entry, topEntry)) then
					top, topEntry = rank, entry
				end
			end
			if wantPull and entry.holderKey == myKey then
				local t = entry.pullIn
				if type(t) == "number" and t <= within and entry.pullUnit and Rules.Trusted(entry.pullConfidence)
					and (best == nil or t < best.pullIn) then
					best = entry
				end
			end
		end
	end
	ctx.pull, ctx.spread = best, spread
	if spread > 0 then
		if topEntry then ctx.spreadKey = topEntry.key or false else ctx.spreadKey = mobKey or false end
	end
end

-- The role of the player's assigned row for the reduced contexts of SPEC-04 §11.3: `healer`, else `dps`.
local function assignedRole()
	local Scanner = ns.ThreatScanner
	local rec = Scanner and Scanner.RecordOf and Scanner.RecordOf("player")
	if rec and rec.role == "HEALER" then return "healer" end
	return "dps"
end

-- What Y1-Y3 read (SPEC-04 §11.3), once per evaluation: Y1 on the monitored mob, Y2, Y3 on the monitored mob and then on
-- the mobs of the tracker and of the plates, the first on which it holds. `monitored`: the monitored mob counts (the
-- player is on its list); false: Y2 and Y3 on the other mobs alone. Returns whether any sign holds now.
local function fillSigns(now, monitored)
	ctx.flee, ctx.onPet, ctx.petPulled, ctx.fleeAbout, ctx.petAbout = false, false, false, false, false
	local Signs = ns.CoachSigns
	if not (Signs and Signs.On()) then return false end
	local monKey = monitored and ns.ThreatModel.mobKey or nil
	local Target = ns.TargetTracker
	local token = Target and Target.mobToken
	if monKey and token and Signs.FleeOn() and Signs.MayFlee(monKey, token, now) then
		ctx.flee, ctx.fleeAbout = true, monKey
	end
	if Signs.PetOn() then
		ctx.petPulled = Signs.PetPulled(now)
		local how, key = false, false
		if monKey and token then
			how = Signs.OnPet(monKey, token, now)
			if how then key = monKey end
		end
		local Tracker = ns.MobTracker
		if not how and Tracker and ns.Features.On("multitarget") and Tracker.Enabled() then
			local list, n = Tracker.List()
			for i = 1, n do
				local entry = list[i]
				if not entry.monitored then
					how = Signs.OnPet(entry.key, nil, now)
					if how then
						key = entry.key
						break
					end
				end
			end
		end
		local PT = ns.PlateThreat
		if not how and PT and PT.active then
			for i = 1, PT.PLATES do
				local slot = PT.slots[i]
				if PT.Followed(slot) then
					how = Signs.OnPet(slot.mobKey, slot.unit, now, slot)
					if how then
						key = slot.mobKey
						break
					end
				end
			end
		end
		ctx.onPet, ctx.petAbout = how, key
	end
	return ctx.flee or ctx.petPulled or ctx.onPet ~= false
end

-- Fills ctx for the rules of the player's role (T1-T9 or D1-D7, with X, Y). Returns "full", "alone" (the player is on the
-- monitored mob's list, nobody else is: only the signs are asked, §11.3), or nil (nobody to advise: no monitored mob, or
-- the player not on its list).
local function fillContext(now)
	local Model, State = ns.ThreatModel, ns.ThreatState
	local me = State.self
	if Model.mobKey == nil or not me or not me.present or not me.record then return nil end
	local holder = State.tank
	local first = holder or me
	local others, second, best = 0, nil, nil
	for i = 1, Model.count do
		local row = Model.rows[i]
		if row ~= me and row.present then others = others + 1 end
		if row ~= first and row.present and not row.stale and row.record.mode == "values" then
			local p = row.record.scaledPercent
			if type(p) == "number" and (best == nil or p > best) then second, best = row, p end
		end
	end
	if others == 0 then return "alone" end
	ctx.me, ctx.role, ctx.holder, ctx.second, ctx.others = me, roleOf(me), holder, second, others
	ctx.noTank = (State.designated or 0) == 0
	ctx.warning, ctx.danger = State.Thresholds()
	ctx.tac, ctx.tacAbout = nil, false
	fillSignals(now)
	return "full"
end

---------------------------------------------------------------------------------------------------------------------
-- Choosing the tip
---------------------------------------------------------------------------------------------------------------------
local function eligible(rule, now)
	if rule.id == shown or rule.cooldown <= 0 then return true end
	return now - leftAt[rule.id] >= rule.cooldown - EPSILON
end

-- The first rule that holds and is not waiting for its cooldown; A1 only when no rule holds at all (a rule that holds
-- but waits means the data is there: no tip, SPEC-04 §2.3).
-- A tactical rule (X1-X4, SPEC-04 §10.5): the first mob, in the order of PlateThreat.TacticOrder (the target, the monitored
-- mob, the highest state, the order of the tokens), on which it holds. ctx.tacAbout is that mob's key.
local function testTactic(rule)
	local PT = ns.PlateThreat
	local order, n = PT.TacticOrder()
	for i = 1, n do
		local slot = order[i]
		local tac = PT.TacticOf(slot)
		if tac then
			-- X3 stays while it is shown, by the strip or by that mob's plate
			tac.weakenShown = tac.weakenShown or (shown == "X3" and tip.about == slot.mobKey)
			ctx.tac = tac
			if rule.test(ctx, cand) then
				ctx.tacAbout = slot.mobKey
				ctx.tac = nil
				return true
			end
		end
	end
	ctx.tac = nil
	return false
end

local function pick(now)
	local list = Rules.For(ctx.role)
	local waiting = false
	local tactics = Coach.TacticsOn()
	for i = 1, #list do
		local rule = list[i]
		if rule.sign then
			if rule.test(ctx, cand) then
				if eligible(rule, now) then return rule end
				waiting = true
			end
		elseif ctx.reduced then
			-- the reduced contexts of SPEC-04 §11.3 ask only the signs
		elseif rule.tactic then
			if tactics and testTactic(rule) then
				if eligible(rule, now) then return rule end
				waiting = true
			end
		elseif (not rule.signal or Coach.SignalOn(rule.signal)) and rule.test(ctx, cand) then
			if eligible(rule, now) then return rule end
			waiting = true
		end
	end
	if not waiting and not ctx.reduced and Rules.A1.test(ctx, cand) then return Rules.A1 end
	return nil
end


local function sameNumbers(a, b)
	if a.nargs ~= b.nargs or a.nreason ~= b.nreason or a.otherKey ~= b.otherKey or a.confidence ~= b.confidence then
		return false
	end
	for i = 1, a.nargs do if a.args[i] ~= b.args[i] then return false end end
	for i = 1, a.nreason do if a.reasonArgs[i] ~= b.reasonArgs[i] then return false end end
	return true
end

local function copyCandidate()
	tip.message, tip.reason, tip.otherKey = cand.message, cand.reason, cand.otherKey
	tip.category, tip.confidence = cand.category, cand.confidence
	tip.nargs, tip.nreason = cand.nargs, cand.nreason
	tip.interruptible, tip.serial = cand.interruptible, cand.serial
	for i = 1, 3 do
		tip.args[i] = i <= cand.nargs and cand.args[i] or 0
		tip.reasonArgs[i] = i <= cand.nreason and cand.reasonArgs[i] or 0
	end
end

---------------------------------------------------------------------------------------------------------------------
-- The threat tool of the tip (SPEC-04 §9.2, §9.5)
---------------------------------------------------------------------------------------------------------------------
-- May the tool be shown by what the game says of it now? CA-02, CA-03: only a readable *not ready* or *not usable*
-- sets it aside.
local function available(Book, t)
	return Book.Check(t) ~= "not-ready" and t.usable ~= false
end

-- May the tool kind of a rule be shown by the settings (CA-06; for a tactical kind SPEC-04 §10.7: the rule's own key of
-- settings.tactics, else the kind's)?
local function kindOn(rule, kind)
	if ns.Abilities.IsTactic(kind) then
		return tacticKinds[rule.setting or Rules.TACTIC_SETTING[kind]] ~= false
	end
	return kinds[kind] ~= false
end

-- The first tool of `list` (a pass of the single-mob tools or of the taunts on every mob around) that may be shown, with
-- the name and the icon the game gives; else the first one set aside. A tactical tool must fit the mob (TA-09 creature,
-- TA-10 out of doors) and a `strip` tool remove the kind of buff the mob has. Returns tool, name, icon, aside.
local function scan(Book, list, pass, tactical, creature, removes, outdoors, aside)
	local Spell = Compat.Spell
	for i = 1, #list do
		local t = list[i]
		if (tactical or t.area == (pass == 2)) and (not tactical or (Book.Fits(t, creature or nil, outdoors)
			and (not removes or t.removes == removes))) then
			if available(Book, t) then
				local name = Spell.Name(t.id)               -- CA-08: without a name or an icon, no tool
				local icon = name and Spell.Icon(t.id)
				if icon then return t, name, icon, aside end
			else
				aside = aside or t
			end
		end
	end
	return nil, nil, nil, aside
end

-- The first tool of the rule's kinds that may be shown, or nil; then the first one set aside (checked again with the
-- shown one, so that it comes back when it is ready or usable again, CA-13). A `protect` needs the unit it goes on (CA-12); a taunt on every mob
-- around only for a rule with `area`, after the single-mob ones. M17.4: a tactical kind is on by settings.tactics, a
-- `control` tool is tried by form (the rule's `forms`, else stun, incap, root, slow), and `creature` (the readable id of
-- the mob's type, or false) and `removes` (the kind of buff the mob has) say which tools fit it.
local function candidate(Book, rule, unit, creature, removes)
	local aside = nil
	local wanted = rule.tools
	local outdoors = ns.CastWatch and ns.CastWatch.outdoors
	for k = 1, #wanted do
		local kind = wanted[k]
		if kindOn(rule, kind) and (kind ~= "protect" or unit) then
			local tactical = ns.Abilities.IsTactic(kind)
			local t, name, icon
			if kind == "control" then
				local forms = rule.forms and rule.forms.control or ns.Abilities.FORMS
				for f = 1, #forms do
					t, name, icon, aside = scan(Book, Book.For("control", forms[f]), 1, true, creature, nil, outdoors, aside)
					if t then return t, name, icon, aside end
				end
			else
				local list = Book.For(kind)
				for pass = 1, rule.area and 2 or 1 do
					t, name, icon, aside = scan(Book, list, pass, tactical, creature, rule.byRemoves and removes or nil,
						outdoors, aside)
					if t then return t, name, icon, aside end
				end
			end
		end
	end
	return nil, nil, nil, aside
end

local function setTool(kind, row, id, ready, demo, name, icon, form)
	local changed = not tip.tool or tool.kind ~= kind or tool.row ~= row or tool.id ~= id or tool.ready ~= ready
		or tool.demo ~= demo or toolName ~= name or toolIcon ~= icon
	if not changed then return false end
	tool.kind, tool.row, tool.id, tool.ready, tool.demo, tool.inRange = kind, row, id, ready, demo, nil
	tool.form = form or false
	tool.seq = tool.seq + 1
	toolName, toolIcon = name, icon
	tip.tool = tool
	return true
end

local function dropTool()
	aside = nil
	local had = tip.tool ~= false
	tip.tool = false
	toolName, toolIcon = nil, nil
	return had
end

local entryOf   -- the choice shared by the plates of a rule (below)

-- Chooses the tool of the tip shown (CA-05: after the rule). Returns whether it changed.
local function chooseTool()
	local Book = ns.AbilityBook
	if not Book or not Book.active then return dropTool() end   -- CA-10: no call, no tool
	local rule = shown and Rules.BY_ID[shown]
	if not rule or not rule.tools then
		Book.Watch(nil)
		return dropTool()
	end
	if tip.demo then                                           -- CA-07: invented, on D4 only, nothing asked
		Book.Watch(nil)
		if rule.id == "D4" and kinds.lower ~= false then
			return setTool("lower", false, false, false, true, nil, nil)
		end
		return dropTool()
	end
	local creature, removes = false, nil
	if rule.tactic or rule.tools[#rule.tools] == "control" then creature, removes = Coach.VariantOf(tip.about) end
	local t, name, icon, first
	if rule.needsTool then
		-- a tactical rule: the choice that said it has a tool (TA-01), made at most once a second, not again at each cast
		Coach.PlateTool(rule, creature, removes)
		local e = entryOf(rule, creature, removes)
		t, name, icon, first = e.t or nil, e.name, e.icon, e.aside or nil
	else
		t, name, icon, first = candidate(Book, rule, tip.otherKey, creature, removes)
	end
	Book.Watch(t or first, true)   -- the shown one; with none shown, the first set aside
	if not t then return dropTool() end
	aside = first
	local isNew = not tip.tool or tool.row ~= t.row
	local changed = setTool(t.kind, t.row, t.id, t.ready, false, name, icon, t.form)
	if isNew and Book.shown[t.kind] then Book.shown[t.kind] = Book.shown[t.kind] + 1 end
	return changed
end

-- The name and the icon of the tip's tool as the game gave them, or nil; the third value is true for the invented tool
-- of the demo (no icon of the game: the views draw the addon's own).
function Coach.ToolFace()
	if shown == nil or not tip.tool then return nil end
	if tool.demo then return ns.L.DEMO_TOOL, nil, true end
	return toolName, toolIcon, false
end

---------------------------------------------------------------------------------------------------------------------
-- The threat tool of a plate's advice (M15.7, SPEC-04 §9.6, SPEC-10 §15.7)
---------------------------------------------------------------------------------------------------------------------
-- Each plate with an advice has the tool its own rule allows, chosen as the strip's (the same candidates, kinds,
-- settings and checks) but made once per rule and shared by every plate of that rule: the same tool may stand on
-- several plates, with the game's cooldown drawn by each. A `protect` needs the unit it goes on (CA-12), which a plate
-- does not know, so the plates of T3 and T5 have none. The choice is made again when the book, a tool's readiness or a
-- setting of the tools changes (Coach.PlateToolsChanged) and is looked at only when a plate asks. The tools the plates
-- use, or would use but are set aside, are watched with the book's readiness events (AbilityBook.WatchAlso, CA-13).
-- A plate's tool is the negative of the entry's `seq`, so that it is never the strip's (positive `tool.seq`).
local plateTools = {}             -- rule id -> variant -> { seq, t, name, icon, epoch, aside, at, outdoors, creature, removes }
local plateList, plateCount = {}, 0   -- every entry made (they are kept for good: a warm-up allocation)
local plateSeq, plateEpoch = 0, 0
local toolsEpoch = 0              -- as plateEpoch, but only for a change of the tools (never when the last advice goes)
local alsoList, alsoCount = {}, 0
for id, rule in pairs(Rules.BY_ID) do
	if rule.tools then plateTools[id] = {} end
end

-- What a mob adds to the choice of its rule's tool: its creature type id (false: unknown) and, for a `strip` tool, the
-- kind of buff it has (nil: none known). They are the variant of the entry: a plate of another creature may have another tool.
function Coach.VariantOf(key)
	local PT = ns.PlateThreat
	local tac = key and PT and PT.TacticForKey and PT.TacticForKey(key)
	if not tac then return false, nil end
	local removes = (tac.strippable == "magic" or tac.strippable == "enrage") and tac.strippable or nil
	return tac.creature or false, removes
end

local function syncAlso(Book)
	alsoCount = 0
	for n = 1, plateCount do
		local e = plateList[n]
		local t = e.t or e.aside
		if t and e.epoch == plateEpoch then
			local seen = false
			for i = 1, alsoCount do if alsoList[i] == t then seen = true end end
			if not seen then
				alsoCount = alsoCount + 1
				alsoList[alsoCount] = t
			end
		end
	end
	for i = alsoCount + 1, #alsoList do alsoList[i] = nil end
	Book.WatchAlso(alsoList, alsoCount)
end

function entryOf(rule, creature, removes)
	local by = plateTools[rule.id]
	local variant = rule.byRemoves and (removes or 0) or (creature or 0)
	local e = by[variant]
	if not e then
		e = { seq = 0, t = false, name = false, icon = false, epoch = -1, tools = -1, aside = false, at = -math.huge, outdoors = "unset",
			creature = creature or false, removes = removes }
		by[variant] = e
		plateCount = plateCount + 1
		plateList[plateCount] = e
	end
	return e
end

-- The tool of a rule's plates: a negative number that changes with the tool, its name or its icon, or false (none:
-- the book does not read, the rule has no kind, nothing known and ready, no name or icon from the game). A tactical
-- rule asks it also as its test of TA-01 (is there a tool?), so its answer is made again at most once a second, and when
-- the place the character stands (out of doors) changes; `creature` and `removes` are the mob's (Coach.VariantOf).
function Coach.PlateTool(rule, creature, removes)
	local Book = ns.AbilityBook
	if not rule or not rule.tools or not Book or not Book.active then return false end
	local e = entryOf(rule, creature, removes)
	local tactical = rule.needsTool
	local outdoors = ns.CastWatch and ns.CastWatch.outdoors
	local now = tactical and Compat.Now() or 0
	-- a tactical advice comes and goes with each cast: its choice outlives the last advice of the plates, for its second
	local again
	if tactical then again = e.tools ~= toolsEpoch or now - e.at >= Coach.TOOL_EVERY or e.outdoors ~= outdoors
	else again = e.epoch ~= plateEpoch end
	if again then
		e.epoch, e.tools, e.at, e.outdoors = plateEpoch, toolsEpoch, now, outdoors
		local t, name, icon, first = candidate(Book, rule, false, creature, removes)
		e.aside = first or false
		if t then
			if e.t ~= t or e.name ~= name or e.icon ~= icon then
				plateSeq = plateSeq + 1
				e.seq = plateSeq
			end
			e.t, e.name, e.icon = t, name, icon
		elseif e.t then
			plateSeq = plateSeq + 1
			e.seq = plateSeq
			e.t, e.name, e.icon = false, false, false
		end
		syncAlso(Book)
	end
	return e.t and -e.seq or false
end

-- Does the character know a tool for a tactical rule on this mob (TA-01)? `tac` is the mob's tactical context.
function Coach.HasTool(rule, tac)
	local removes = rule.byRemoves and (tac.strippable == "magic" or tac.strippable == "enrage") and tac.strippable or nil
	return Coach.PlateTool(rule, tac.creature or false, removes) ~= false
end
ctx.hasTool = Coach.HasTool

-- The name and the icon the game gave for a plate's tool (the negative number of Coach.PlateTool), and the identifier
-- of its spell for the cooldown; nil when it is no longer the tool of any rule.
function Coach.PlateToolFace(seq)
	if type(seq) ~= "number" or seq >= 0 then return nil end
	for n = 1, plateCount do
		local e = plateList[n]
		if e.t and e.seq == -seq then return e.name, e.icon, false, e.t.id end
	end
	return nil
end

-- The book, a readiness or a setting of the tools changed: the plates' tools are chosen again when asked.
function Coach.PlateToolsChanged() plateEpoch, toolsEpoch = plateEpoch + 1, toolsEpoch + 1 end

-- The plates advise no more: nothing of the plates' tools is watched.
function Coach.PlateToolsStop()
	plateEpoch = plateEpoch + 1
	alsoCount = 0
	for i = #alsoList, 1, -1 do alsoList[i] = nil end
	if ns.AbilityBook and ns.AbilityBook.WatchAlso then ns.AbilityBook.WatchAlso(alsoList, 0) end
end

-- F8, asked only for the tool shown and only when a tooltip says it (CA-11): false when the client says the unit the
-- tool goes on (the monitored mob, or the unit of a `protect`) is out of range, true when in range, nil otherwise (no
-- target, a taunt on every mob around, the demo, not readable).
function Coach.ToolRange()
	local t = tip.tool
	local Book = ns.AbilityBook
	if shown == nil or not t or t.demo or not Book or not Book.active then return nil end
	local entry = nil
	local list = Book.For(t.kind)
	for i = 1, #list do
		if list[i].row == t.row then entry = list[i] end
	end
	local token = nil
	if entry and ns.Abilities.IsTactic(entry.kind) then   -- on the mob of the tip's plate (M17.4); none for an area tool
		local PT = ns.PlateThreat
		local slot = PT and tip.about and PT.SlotOfKey and PT.SlotOfKey(tip.about)
		if slot and not entry.area then token = slot.unit end
	elseif entry and entry.target == "mob" and not entry.area then
		token = ns.TargetTracker and ns.TargetTracker.mobToken
	elseif entry and entry.target == "ally" and tip.otherKey then
		local Model = ns.ThreatModel
		for i = 1, Model.count do
			local rec = Model.rows[i].record
			if rec and rec.unitKey == tip.otherKey then token = Model.rows[i].unitToken end
		end
	end
	t.inRange = nil
	if token then t.inRange = (Compat.Spell.InRange(t.id, token)) end
	return t.inRange
end

-- No tip any more: the rule shown leaves the strip (its cooldown starts) and COACH_TIP(nil) says so once.
local function clear(now)
	if shown == nil then return end
	leftAt[shown] = now or Compat.Now()
	shown = nil
	dropTool()
	if ns.AbilityBook and ns.AbilityBook.watched then ns.AbilityBook.Watch(nil) end
	Coach.stats.cleared = Coach.stats.cleared + 1
	emit("COACH_TIP", nil)
end

-- The mob a rule's tip speaks about (SPEC-10 §15.7).
local function aboutOf(rule, mobKey)
	local id = rule.id
	if id == "A1" then return false end
	if rule.tactic then return ctx.tacAbout or false end
	if id == "Y1" then return ctx.fleeAbout end
	if id == "Y2" then return false end
	if id == "Y3" then return ctx.petAbout end
	if id == "T8" then return ctx.pull and ctx.pull.key or false end
	if id == "D6" then return ctx.spreadKey end
	return mobKey or false
end

local function show(rule, now)
	local mobKey = ns.ThreatModel.mobKey or false
	local about = aboutOf(rule, mobKey)
	if rule.sign then   -- the HOLD seconds of a sign start when it is first shown (YC-05)
		ns.CoachSigns.Shown(rule.id, about, now)
	end
	local demo = ns.Demo ~= nil and ns.Demo.IsActive() or false
	if rule.id ~= shown then
		-- a rule interrupted by a fact of higher priority without a cooldown (aggro, Danger, a tank behind or lost) did
		-- not end: it keeps no cooldown
		if shown ~= nil and not (rule.priority > tip.priority and rule.cooldown <= 0) then leftAt[shown] = now end
		shown = rule.id
		copyCandidate()
		tip.rule, tip.name, tip.priority, tip.since = rule.id, rule.name, rule.priority, now
		tip.role, tip.mobKey, tip.about, tip.demo = ctx.role, mobKey, about, demo
		numbersAt = now
		chooseTool()
		Coach.stats.rules[rule.id] = Coach.stats.rules[rule.id] + 1
		if rule.tactic then
			local shownCount = ns.CastWatch and ns.CastWatch.shown
			if shownCount then shownCount[rule.id] = (shownCount[rule.id] or 0) + 1 end
			if rule.id == "X3" and ns.PlateThreat and ns.PlateThreat.MarkWeakened then ns.PlateThreat.MarkWeakened(about) end
		end
		if rule.signal and ns.ThreatDrop then
			local shownCount = ns.ThreatDrop.shown
			shownCount[rule.id] = (shownCount[rule.id] or 0) + 1
		end
	elseif cand.message ~= tip.message or cand.reason ~= tip.reason or ctx.role ~= tip.role or mobKey ~= tip.mobKey
		or about ~= tip.about or cand.interruptible ~= tip.interruptible or cand.serial ~= tip.serial then
		copyCandidate()       -- another form, role, mob or cast of the same rule: at once
		tip.role, tip.mobKey, tip.about, tip.demo = ctx.role, mobKey, about, demo
		numbersAt = now
		chooseTool()
	elseif sameNumbers(cand, tip) or now - numbersAt < Coach.NUMBERS_EVERY - EPSILON then
		return                -- nothing new, or the numbers changed less than a second ago (the text does not tremble)
	else
		local unit = tip.otherKey
		copyCandidate()
		numbersAt = now
		if tip.otherKey ~= unit and rule.tools then chooseTool() end   -- a `protect` follows the second (CA-12)
	end
	if rule.needsTool and not tip.tool then   -- TA-01: a tactical rule without its tool is no tip (it left in the second)
		clear(now)
		return
	end
	Coach.stats.tips = Coach.stats.tips + 1
	emit("COACH_TIP", tip)
end

-- Everything starts again: no tip and no cooldown (the demo, the Coach turned off in the settings).
local function restart()
	clear(Compat.Now())
	for id in pairs(leftAt) do leftAt[id] = -math.huge end
end

-- One evaluation (SPEC-04 §2.3): at most a few comparisons per rule, nothing allocated.
function Coach.Evaluate()
	if not on() then return nil end
	local now = Compat.Now()
	local Scanner, Model = ns.ThreatScanner, ns.ThreatModel
	if not enabled then
		restart()
		return nil
	end
	if not (Scanner and Scanner.inCombat == true) or not Model or not ns.ThreatState then
		clear(now)
		return nil
	end
	local mode = fillContext(now)
	ctx.reduced = mode ~= "full"
	if ctx.reduced then   -- SPEC-04 §11.3: only the signs, with the assigned role and no A1
		ctx.role = assignedRole()
		if not fillSigns(now, mode == "alone") then
			clear(now)
			return nil
		end
	else
		fillSigns(now, true)
	end
	Coach.stats.evaluations = Coach.stats.evaluations + 1
	local rule = pick(now)
	if not rule then
		clear(now)
		return nil
	end
	show(rule, now)
	return tip
end

---------------------------------------------------------------------------------------------------------------------
-- The text of a tip (UI/CoachStrip.lua, M3.4)
---------------------------------------------------------------------------------------------------------------------
local function defaultName(unitKey)
	local Model = ns.ThreatModel
	for i = 1, Model.count do
		local rec = Model.rows[i].record
		if rec and rec.unitKey == unitKey then return rec.unitName end
	end
	return nil
end

local function format(L, key, t, numbers, count, name)
	local spec, values, n = Rules.KEYS[key] or "", {}, 0
	for i = 1, #spec do
		local kind = spec:sub(i, i)
		if kind == "s" then
			values[i] = name
		elseif kind == "c" then
			values[i] = L["CONF_" .. tostring(t.confidence):upper()] or L.WHY_UNKNOWN
		else
			n = n + 1
			values[i] = n <= count and numbers[n] or 0
		end
	end
	return L[key]:format(unpack(values, 1, #spec))
end

-- The message and the reason of a tip in the active language. nameOf(unitKey) gives the name of the `%s` (default:
-- the name the scanner read for that row; "Unknown" when there is none).
function Coach.Text(t, nameOf)
	if not t or not t.message then return nil end
	local L = ns.L
	local name = t.otherKey and (nameOf or defaultName)(t.otherKey) or nil
	if type(name) ~= "string" or name == "" then name = L.WHY_UNKNOWN end
	return format(L, t.message, t, t.args, t.nargs, name), format(L, t.reason, t, t.reasonArgs, t.nreason, name)
end

-- The keys of the notes a tooltip adds to the tip (SPEC-04 §10.6): a tactical rule says whether its cast can be
-- interrupted (X1) and that whether the mob can be affected is not known (TA-04); D1 of a damage dealer or a healer, with
-- `tactics` and settings.tactics.toTank, says that moving towards the tank can help, and, only with the game's own
-- answer (CastWatch.TANK_RANGE, a readable out of range), that the tank is out of range (Q96). Never a distance. The
-- list is reused: read it at once.
local notes = {}
function Coach.TacticNotes(t)
	for i = #notes, 1, -1 do notes[i] = nil end
	if not t or shown == nil or not t.rule then return notes end
	local rule = Rules.BY_ID[t.rule]
	if rule and rule.tactic then
		if rule.id == "X1" then
			notes[#notes + 1] = t.interruptible == "yes" and "COACH_TACTIC_INTERRUPTIBLE" or "COACH_TACTIC_INTERRUPTIBLE_UNKNOWN"
		end
		notes[#notes + 1] = "COACH_TACTIC_IMMUNE_UNKNOWN"
	elseif t.rule == "Y1" then   -- the control tool of Y1 (SPEC-04 §11.2, TA-04): whether the mob is affected is not known
		if t.tool then notes[#notes + 1] = "COACH_TACTIC_IMMUNE_UNKNOWN" end
	elseif t.rule == "D1" and t.role ~= "tank" and not t.demo and ns.Features ~= nil and ns.Features.Tactics ~= nil
		and ns.Features.Tactics() and tacticKinds.toTank ~= false and Config.Get and Config:Get("account.settings.tactics.enabled") ~= false then
		notes[#notes + 1] = "COACH_TACTIC_TO_TANK"
		-- a known tank: a designated tank other than the player (never a guess)
		local Model, State = ns.ThreatModel, ns.ThreatState
		if ns.CastWatch and ns.CastWatch.TANK_RANGE and Model and State then
			for i = 1, Model.count do
				local row = Model.rows[i]
				if row ~= State.self and row.present and row.isTank and row.unitToken
					and ns.CastWatch.TankFar(row.unitToken) then
					notes[#notes + 1] = "COACH_TACTIC_TANK_FAR"
					break
				end
			end
		end
	end
	return notes
end

-- The sentence of the tip's tool in the active language (SPEC-04 §9.6), or nil without a tool. nameOf as in Coach.Text.
function Coach.ToolText(t, nameOf)
	if not t or not t.tool then return nil end
	local name = Coach.ToolFace()
	local key = Rules.TOOL_SENTENCES[t.tool.kind]
	if not name or not key then return nil end
	local L = ns.L
	if t.tool.kind ~= "protect" then return L[key]:format(name) end
	local unit = t.otherKey and (nameOf or defaultName)(t.otherKey) or nil
	if type(unit) ~= "string" or unit == "" then unit = L.WHY_UNKNOWN end
	return L[key]:format(name, unit)
end

---------------------------------------------------------------------------------------------------------------------
-- The end of a fight, the demo, the settings, /atw debug
---------------------------------------------------------------------------------------------------------------------
-- Lines for the "Alerts and Coach" section of /atw debug (Data/Alerts.lua): never a name.
function Coach.DebugLines()
	local stats = Coach.stats
	local counts = {}
	local withSignals = signalsOn()
	local withTactics = ns.Features ~= nil and ns.Features.Tactics ~= nil and ns.Features.Tactics()
	local listed = {}
	for _, list in ipairs({ Rules.TANK, Rules.OTHER, { Rules.A1 } }) do
		for _, rule in ipairs(list) do
			if (withSignals or not rule.signal) and (withTactics or not rule.tactic) and not listed[rule.id]
				and (not rule.sign or (ns.Features ~= nil and ns.Features.On(rule.sign))) then
				listed[rule.id] = true
				counts[#counts + 1] = rule.id .. " " .. stats.rules[rule.id]
			end
		end
	end
	local lines = {
		("coach: enabled %s, tip %s, %d tip(s), %d cleared, %d evaluation(s)"):format(enabled and "yes" or "no",
			shown and (shown .. " " .. tip.name .. " (" .. tostring(tip.role) .. ")") or "none", stats.tips,
			stats.cleared, stats.evaluations),
		"coach rules shown: " .. table.concat(counts, ", "),
	}
	local Signs = ns.CoachSigns
	if Signs and Signs.On() then lines[#lines + 1] = Signs.DebugLine() end
	return lines
end

if ns.Bus then
	local Bus = ns.Bus
	Bus.On("THREAT_UPDATED", function() Coach.Evaluate() end)
	Bus.On("COMBAT_ENDED", function()
		if on() then clear(Compat.Now()) end
	end)
	Bus.On("DEMO_CHANGED", function()
		if on() then restart() end
	end)
	-- a sign was born or ended that no THREAT_UPDATED brings (the pet's pull, the end of a rule's HOLD seconds, SPEC-04 §11.7)
	Bus.On("COACH_SIGN_CHANGED", function() Coach.Evaluate() end)
	Bus.On("CONFIG_LOADED", function()
		readSettings()
		readWanted()
	end)
	Bus.On("CONFIG_CHANGED", function(path)
		if path == SIGNALS_KEY then   -- the switch of the Features page: the tips of the signals come and go at once
			if readWanted() and on() then Coach.Evaluate() end
			return
		end
		if type(path) == "string" and path:sub(1, #ADVICE_PREFIX) == ADVICE_PREFIX then
			readSettings()
			Coach.RefreshTool()   -- `advice.enabled` is the book's (ABILITY_BOOK_CHANGED); the kinds are ours
			return
		end
		if type(path) == "string" and path:sub(1, #TACTICS_PREFIX) == TACTICS_PREFIX then
			readSettings()        -- a kind of tactical tool may be on or off now (`enabled` is the book's and the watch's)
			Coach.RefreshTool()
			if on() then Coach.Evaluate() end
			return
		end
		if path ~= ENABLED_PATH and not (type(path) == "string" and path:sub(1, #SIGNALS_PREFIX) == SIGNALS_PREFIX) then
			return
		end
		readSettings()
		if path == ENABLED_PATH then readWanted() end   -- `signals` needs the Coach
		if on() then Coach.Evaluate() end
	end)
end

-- PLAYER_LOGIN (Core/Init.lua): with the `rolesignals` switch off the Coach listens to nothing more than in v0.11.0
-- (RS-08). A drop of the monitor's readings (Data/ThreatDrop.lua): D7 and T9 may hold now.
-- The book or a setting of the tools changed: the tool of the tip shown is chosen again; COACH_TIP when it changed.
function Coach.RefreshTool()
	plateEpoch = plateEpoch + 1   -- the tools of the tactical rules' tests are chosen again too (M17.4)
	if not on() or shown == nil or not chooseTool() then return false end
	emit("COACH_TIP", tip)
	return true
end

-- The book checked the shown tool again: the preferred one set aside is asked too (at most 2 calls, at most once a
-- second, as the book's check), and takes its place back when it may be shown (CA-13).
local function checkAside()
	local Book = ns.AbilityBook
	if aside and shown and Book.active and available(Book, aside) then Coach.RefreshTool() end
end

-- With the `classadvice` switch off the Coach does not listen to the book (CA-10).
function Coach.EnableTools()
	if Coach.listeningTools or not ns.Bus or not (ns.AbilityBook and ns.AbilityBook.On()) then return false end
	Coach.listeningTools = true
	ns.Bus.On("ABILITY_BOOK_CHANGED", function() Coach.RefreshTool() end)
	ns.Bus.On("ABILITY_TOOL_CHECKED", checkAside)
	return true
end
if ns.OnEnable then ns.OnEnable(Coach.EnableTools) end

-- With the `tactics` switch off the Coach listens to no tactical fact (TA-13).
function Coach.EnableTactics()
	if Coach.listeningTactics or not ns.Bus or not (ns.Features and ns.Features.Tactics and ns.Features.Tactics()) then
		return false
	end
	Coach.listeningTactics = true
	ns.Bus.On("TACTIC_CHANGED", function()   -- a cast began or ended, a lock changed: X1 may hold or not now
		if on() then Coach.Evaluate() end
	end)
	return true
end
if ns.OnEnable then ns.OnEnable(Coach.EnableTactics) end

function Coach.Enable()
	if Coach.listening or not ns.Bus or not signalsDev() then return false end
	readWanted()
	Coach.listening = true
	ns.Bus.On("THREAT_DROP", function()
		if on() then Coach.Evaluate() end
	end)
	return true
end
if ns.OnEnable then ns.OnEnable(Coach.Enable) end

if ns.addon then ns.addon.Coach = Coach end
