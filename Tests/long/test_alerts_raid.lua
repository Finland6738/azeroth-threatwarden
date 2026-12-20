-- The long scenario of the alerts (run_tests.py --long, SPEC-04 §6 M3.2): 30 minutes in a raid of 40 with
-- `others = always` and the sound on, the window closed so that the alerts themselves ask for the readings. The player
-- crosses both thresholds, damage dealers pull the mob, the tanks swap and die. Throughout: no error, the alerts of
-- every minute within the limits of §1.3 (a cooldown per kind and unit, one alert about others and one sound every 3 s),
-- and the memory flat. The simulated raid is Tests/lib/raid.lua; its numbers are assumptions until the M0 probe.

before_boot(function(M) M.features = { monitor = true, alerts = true, recording = false } end)

local MINUTE = 60
local MINUTES = 30
local RATE = 5
local COOLDOWN = 8
local GAP = 3
local MEMORY_KB = 256        -- how much the Lua state may grow after the first checkpoint

local function memoryKB()
	collectgarbage("collect")
	collectgarbage("collect")
	return collectgarbage("count")
end

describe("a raid of 40 with alerts about everybody", function()
	it("keeps the alerts of every minute within their limits for 30 minutes, without growing", function()
		local ns = Mock.ns
		local P = "account.settings.alerts."
		truthy(ns.Config:Set("account.settings.monitor.show", "manual"))
		truthy(ns.Config:Set(P .. "others", "always"))
		truthy(ns.Config:Set(P .. "sound", true))
		local raid = Raid.new()
		raid.wave[40] = { base = 82, amplitude = 17, period = 13 }    -- the player, across Warning and Danger
		for u = 9, 20 do raid.wave[u] = { base = 80 + u % 7, amplitude = 18, period = 5 + u % 11 } end
		ns.Window:Close()
		-- the alerts of the running minute, and what may never happen
		local minute, kinds = { total = 0, other = 0, own = 0 }, {}
		local last, lastOther, lastSound = {}, -math.huge, -math.huge
		local total, sounds = 0, 0
		ns.Bus.On("ALERT_RAISED", function(a)
			total = total + 1
			minute.total = minute.total + 1
			kinds[a.kind] = (kinds[a.kind] or 0) + 1
			if a.kind == "other" then
				minute.other = minute.other + 1
				truthy(a.at - lastOther >= GAP - 1e-6, "others after " .. (a.at - lastOther))
				lastOther = a.at
			else
				minute.own = minute.own + 1
			end
			local key = a.kind .. " " .. a.unitKey
			truthy(not last[key] or a.at - last[key] >= COOLDOWN - 1e-6, "cooldown: " .. key)
			last[key] = a.at
			if a.sound then
				sounds = sounds + 1
				truthy(a.severity >= 2, "no sound for a Warning")
				truthy(a.at - lastSound >= GAP - 1e-6, "sounds after " .. (a.at - lastSound))
				lastSound = a.at
			end
		end)
		raid:advance(1)
		truthy(ns.ThreatScanner.active, "the alerts want the readings with the window closed")

		local dt, first, firstCooled = 1 / RATE, nil, nil
		for second = 0, MINUTES * MINUTE - 1 do
			-- a tank dies every 4 minutes for half a minute
			local phase = second % 240
			if phase == 100 then raid:kill(1) elseif phase == 130 then raid:revive(1) end
			for _ = 1, RATE do raid:advance(dt) end
			if second % MINUTE == MINUTE - 1 then
				eq(#Mock.errors, 0)
				eq(ns.Bus.errorCount, 0, ns.Bus.errors[1] and ns.Bus.errors[1].message)
				-- others: one every 3 s; the player and the pet: five kinds of its own, one per cooldown each
				truthy(minute.other <= MINUTE / GAP + 1, "others in a minute: " .. minute.other)
				truthy(minute.own <= 5 * (math.floor(MINUTE / COOLDOWN) + 1), "own in a minute: " .. minute.own)
				minute.total, minute.other, minute.own = 0, 0, 0
			end
			if second % (10 * MINUTE) == 10 * MINUTE - 1 then
				local kb = memoryKB()
				if not first then
					first, firstCooled = kb, ns.Alerts.stats.cooled
				else
					truthy(kb - first < MEMORY_KB, ("memory grew from %.0f to %.0f KB"):format(first, kb))
				end
			end
		end

		truthy(total > 100, "alerts: " .. total)
		truthy((kinds.other or 0) > 100, "others: " .. tostring(kinds.other))
		truthy((kinds.warning or 0) > 20, "warnings: " .. tostring(kinds.warning))
		truthy((kinds.danger or 0) > 20, "dangers: " .. tostring(kinds.danger))
		truthy(sounds > 100, "sounds: " .. sounds)
		eq(#Mock.sound.calls, sounds)
		truthy(ns.Alerts.stats.cooled > firstCooled, "the cooldown held some back")
		truthy(ns.Alerts.stats.dropped > 0, "the gap between others dropped some")
		T.log(("%d alerts (%d others, %d sounds), %d in cooldown, %d dropped, %.0f -> %.0f KB"):format(total,
			kinds.other or 0, sounds, ns.Alerts.stats.cooled, ns.Alerts.stats.dropped, first, memoryKB()))
		-- the fight ends: nothing is read any more, the mute is off
		ns.Alerts.ToggleMute()
		raid.pull:stop()
		local reads = ns.ThreatScanner.reads
		Mock.Advance(30)
		eq(ns.ThreatScanner.reads, reads)
		falsy(ns.Alerts.IsMuted())
	end)
end)

-- The same raid with the role signals on (M12.3, SPEC-04 §8.5, RS-03, RS-07): 10 minutes in which the player's percentage
-- swings by more than 25 points from above 50 % every few seconds, so that drops are seen and D7 is shown. Throughout: no
-- error, no alert of a kind the alerts did not have, a hypothesis only as D7 or T9 with its priority 20 and never an
-- alert, and the memory flat.
describe("a raid of 40 with the role signals on", function()
	before_boot(function(M)
		M.features = { monitor = true, alerts = true, coach = true, recording = false, rolesignals = true }
	end)

	it("shows the drops of the player without an alert and without growing", function()
		local ns = Mock.ns
		truthy(ns.Config:Set("account.settings.monitor.show", "manual"))
		truthy(ns.Config:Set("account.settings.alerts.others", "always"))
		truthy(ns.Config:Set("account.settings.alerts.sound", true))   -- the alerts ask for the readings with the window closed
		local raid = Raid.new()
		raid.wave[40] = { base = 62, amplitude = 36, period = 7 }       -- the player: falls by more than 25 points in a second
		for u = 9, 14 do raid.wave[u] = { base = 70, amplitude = 25, period = 5 + u % 5 } end
		ns.Window:Close()
		local KINDS = { warning = true, danger = true, aggro = true, margin = true, lost = true, pet = true, other = true,
			mob = true }
		local alerts, rules, hypotheses = 0, {}, 0
		ns.Bus.On("ALERT_RAISED", function(a)
			alerts = alerts + 1
			truthy(KINDS[a.kind], "an alert kind: " .. tostring(a.kind))
			truthy(a.category ~= "hypothesis", a.kind)
		end)
		ns.Bus.On("COACH_TIP", function(t)
			if not t then return end
			rules[t.rule] = (rules[t.rule] or 0) + 1
			if t.category == "hypothesis" then
				hypotheses = hypotheses + 1
				truthy(t.rule == "D7" or t.rule == "T9", t.rule)
				eq(t.priority, 20)
				eq(t.confidence, false)
			end
		end)
		raid:advance(1)
		local dt, first = 1 / RATE, nil
		for second = 0, 10 * MINUTE - 1 do
			for _ = 1, RATE do raid:advance(dt) end
			if second % MINUTE == MINUTE - 1 then
				eq(#Mock.errors, 0)
				eq(ns.Bus.errorCount, 0, ns.Bus.errors[1] and ns.Bus.errors[1].message)
			end
			if second % (5 * MINUTE) == 5 * MINUTE - 1 then
				local kb = memoryKB()
				if not first then first = kb else truthy(kb - first < MEMORY_KB, ("memory grew from %.0f to %.0f KB"):format(first, kb)) end
			end
		end
		local drops = ns.ThreatDrop.counts.drops
		truthy(drops.raw + drops.scaled > 10, "drops: " .. (drops.raw + drops.scaled))
		truthy((rules.D7 or 0) > 0, "D7 was shown")
		truthy(hypotheses + (rules.D7 or 0) > 0)
		truthy(alerts > 0, "alerts still come")
		eq(ns.ThreatDrop.shown.D7, rules.D7 or 0)
		T.log(("%d drops (raw %d, scaled %d), D7 %d, T9 %d, %d alerts"):format(drops.raw + drops.scaled, drops.raw,
			drops.scaled, rules.D7 or 0, rules.T9 or 0, alerts))
	end)
end)

-- The same raid with class-aware advice on (M16.4, SPEC-04 §9.8): a rogue who knows its tools, 10 minutes with the
-- spell events firing every second. Throughout: no error, tools shown, no spell call between two changes of the tip
-- but the checks the events ask for (at most one set a second), and the memory flat.
describe("a raid of 40 with class-aware advice on", function()
	before_boot(function(M)
		M.features = { monitor = true, alerts = true, coach = true, recording = false, classadvice = true }
		M.player.class = "ROGUE"
	end)

	it("shows the tools of the tips without growing and within the calls", function()
		local ns = Mock.ns
		truthy(ns.Config:Set("account.settings.monitor.show", "manual"))
		truthy(ns.Config:Set("account.settings.alerts.sound", true))
		local raid = Raid.new()
		Mock.player.class = "ROGUE"
		Mock.spells.Learn(25302, 1857)
		Mock.Fire("SPELLS_CHANGED")
		raid.wave[40] = { base = 82, amplitude = 17, period = 13 }
		ns.Window:Close()
		local withTool, changes, rules = 0, 0, {}
		ns.Bus.On("COACH_TIP", function(t)
			if not t then return end
			changes = changes + 1
			if t.tool then
				withTool = withTool + 1
				rules[t.rule] = t.tool.kind
			end
		end)
		raid:advance(2)
		local dt, first = 1 / RATE, nil
		local calls = ns.Compat.Spell.stats.calls
		for second = 0, 10 * MINUTE - 1 do
			Mock.spells.Cooldown(25302, second % 20 < 5 and 3 or 0)
			Mock.Fire("SPELL_UPDATE_COOLDOWN")
			for _ = 1, RATE do raid:advance(dt) end
			if second % MINUTE == MINUTE - 1 then
				eq(#Mock.errors, 0)
				eq(ns.Bus.errorCount, 0, ns.Bus.errors[1] and ns.Bus.errors[1].message)
			end
			if second % (5 * MINUTE) == 5 * MINUTE - 1 then
				local kb = memoryKB()
				if not first then first = kb else truthy(kb - first < MEMORY_KB, ("memory grew from %.0f to %.0f KB"):format(first, kb)) end
			end
		end
		local used = ns.Compat.Spell.stats.calls - calls
		truthy(withTool > 20, "tips with a tool: " .. withTool)
		truthy(rules.D2 == "lower" or rules.D4 == "lower", "a lowering tool")
		-- at most 8 for a change of the tip or of the tool, and 4 for the checks of each second's event
		truthy(used <= 9 * changes + 8 * 10 * MINUTE, ("spell calls %d for %d changes"):format(used, changes))
		truthy(used < 12 * 10 * MINUTE, "calls a second: " .. used / (10 * MINUTE))
		T.log(("%d tips, %d with a tool, %.1f spell calls a second"):format(changes, withTool, used / (10 * MINUTE)))
	end)
end)

-- The same raid with the tactical advice on (M17.4, SPEC-04 §10.8): a rogue who knows its interrupt, four adds on their
-- plates, ten casts a second begun and ended on them for 5 minutes. Throughout: no error, X1 shown, no more than a
-- few spell calls a second (the tool of a tactical rule is chosen at most once a second), the memory flat.
describe("a raid of 40 with the tactical advice on", function()
	before_boot(function(M)
		M.features = { monitor = true, alerts = true, coach = true, recording = false, classadvice = true, tactics = true,
			plates = true, platethreat = true }
		M.player.class = "ROGUE"
	end)

	it("shows Interrupt on the casting mobs without growing and within the calls", function()
		local ns = Mock.ns
		truthy(ns.Config:Set("account.settings.monitor.show", "manual"))
		local raid = Raid.new{ adds = 4 }
		Mock.player.class = "ROGUE"
		Mock.spells.Learn(1766)
		Mock.Fire("SPELLS_CHANGED")
		raid.wave[40] = { base = 40, amplitude = 5, period = 13 }
		ns.Window:Close()
		Mock.plates.Show("nameplate5", "boss")   -- the monitored mob has a plate: the one that is followed
		local x1, plates = 0, 0
		ns.Bus.On("COACH_TIP", function(t)
			if t and t.rule == "X1" then x1 = x1 + 1 end
		end)
		raid:advance(2)
		local calls = ns.Compat.Spell.stats.calls
		local first = nil
		local dt, seconds = 1 / RATE, 5 * MINUTE
		for second = 0, seconds - 1 do
			for n = 1, 10 do
				local token = "nameplate" .. (n % 4 + 1)
				local key = "add" .. (n % 4 + 1)
				Mock.tactics.Cast(token, key, "cast", { notInterruptible = false })
				Mock.tactics.EndCast(token, key)
			end
			Mock.tactics.Cast("nameplate5", "boss", "cast", { notInterruptible = false })
			for _ = 1, RATE do raid:advance(dt) end
			for i = 1, 5 do
				local slot = ns.PlateThreat.Of("nameplate" .. i)
				if slot and tostring(slot.adviceRule):find("^X") then plates = plates + 1 end
			end
			Mock.tactics.EndCast("nameplate5", "boss")
			if second % MINUTE == MINUTE - 1 then
				eq(#Mock.errors, 0)
				eq(ns.Bus.errorCount, 0, ns.Bus.errors[1] and ns.Bus.errors[1].message)
			end
			if second % (2 * MINUTE) == 2 * MINUTE - 1 then
				local kb = memoryKB()
				if not first then first = kb else truthy(kb - first < MEMORY_KB, ("memory grew from %.0f to %.0f KB"):format(first, kb)) end
			end
		end
		local used = ns.Compat.Spell.stats.calls - calls
		truthy(x1 > 0, "X1 was shown: " .. x1)
		truthy(plates > 0, "a plate had a tactical advice")
		-- a new tip every second (the tool chosen: at most 8 calls) and the tool of the rule asked again each second (at
		-- most 8): the bound is 16 a second, the measure about 13 (name, icon, usable, cooldown of three candidates)
		truthy(used < 16 * seconds, "spell calls a second: " .. used / seconds)
		T.log(("%d X1 tips, %d plate advices, %.1f spell calls a second"):format(x1, plates, used / seconds))
	end)
end)

-- The same raid with the Coach's signs on (M20.2, SPEC-04 §11.7): five humanoids whose health swings from 5 % to 100 %,
-- a pet, a mob that has the pet as its target. 5 minutes, a new fight every 30 s (the signs forget what they showed).
-- Throughout: no error, the reads of the health at most 8 mobs every half second, the comparisons of Y3 within the same
-- bound, Y1 shown again in each fight (by the strip or by a plate: the first that shows it starts its seconds, YC-05), only as a hypothesis of its own priority, and the memory flat. The tick of the monitor reads no more than without the signs: the signs read
-- on the Coach's evaluation, never in the scanner.
describe("a raid of 40 with the Coach's signs on", function()
	before_boot(function(M)
		M.features = { monitor = true, alerts = true, coach = true, recording = false, plates = true, platethreat = true,
			coachflee = true, coachpet = true }
	end)

	it("reads within its bounds, shows Y1 in every fight and does not grow", function()
		local ns = Mock.ns
		ns.Abilities.CREATURE.humanoid = 11
		truthy(ns.Config:Set("account.settings.monitor.show", "manual"))
		local raid = Raid.new{ adds = 4 }
		Mock.pet.Summon{ key = "wolf" }
		local keys = { "boss", "add1", "add2", "add3", "add4" }
		for _, key in ipairs(keys) do
			local e = Mock.units.Get(key)
			e.creature, e.maxHealth, e.health, e.classification = { name = "Humanoid", id = 11 }, 100, 100, "elite"
		end
		Mock.units.Target("add1", "wolf")
		Mock.plates.Show("nameplate5", "boss")
		ns.Window:Close()
		local reads, plain = 0, ns.Compat.Unit.HealthBelow
		ns.Compat.Unit.HealthBelow = function(...) reads = reads + 1 return plain(...) end
		local rules, hypotheses = {}, 0
		ns.Bus.On("COACH_TIP", function(t)
			if not t then return end
			rules[t.rule] = (rules[t.rule] or 0) + 1
			if t.category == "hypothesis" and (t.rule == "Y1" or t.rule == "Y2") then
				hypotheses = hypotheses + 1
				eq(t.confidence, false)
			end
			if t.rule == "Y1" then eq(t.priority, 18) end
			if t.rule == "Y3" then eq(t.priority, 50) end
		end)
		local fled, shownIn, show = false, 0, ns.CoachSigns.Shown
		ns.CoachSigns.Shown = function(id, ...)
			if id == "Y1" then fled = true end
			return show(id, ...)
		end
		raid:advance(2)
		local first = nil
		local dt, seconds = 1 / RATE, 5 * MINUTE
		for second = 0, seconds - 1 do
			if second % 12 == 0 then   -- the health swings, and the fight starts again every 2 minutes (the signs forget)
				for i, key in ipairs(keys) do Mock.units.Get(key).health = 5 + (second * 13 + i * 29) % 95 end
			end
			for _ = 1, RATE do raid:advance(dt) end
			if second % 30 == 29 then
				if fled then shownIn = shownIn + 1 end
				fled = false
				ns.CoachSigns.Reset()
			end   -- a new fight: Y1 and Y3 stand again for each mob
			if second % MINUTE == MINUTE - 1 then
				eq(#Mock.errors, 0)
				eq(ns.Bus.errorCount, 0, ns.Bus.errors[1] and ns.Bus.errors[1].message)
			end
			if second % (2 * MINUTE) == 2 * MINUTE - 1 then
				local kb = memoryKB()
				if not first then first = kb else truthy(kb - first < MEMORY_KB, ("memory grew from %.0f to %.0f KB"):format(first, kb)) end
			end
		end
		ns.Compat.Unit.HealthBelow = plain
		-- 8 mobs read in each half second at most: 16 a second; the mobs here are 5, each once per half second at most
		truthy(reads <= 16 * seconds, "health reads a second: " .. reads / seconds)
		truthy(ns.CoachSigns.stats.compares <= 16 * seconds, "comparisons a second: " .. ns.CoachSigns.stats.compares / seconds)
		eq(shownIn, seconds / 30, "fights in which Y1 was shown")
		truthy((rules.Y1 or 0) >= 1, "Y1 on the strip: " .. (rules.Y1 or 0))
		T.log(("%d health reads (%.1f a second), %d comparisons, Y1 %d, Y2 %d, Y3 %d"):format(reads, reads / seconds,
			ns.CoachSigns.stats.compares, rules.Y1 or 0, rules.Y2 or 0, rules.Y3 or 0))
	end)
end)
