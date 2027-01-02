-- Thirty minutes of a raid of 40 with 40 enemy nameplates and 12 mobs in the pull (run_tests.py --long, SPEC-07 §2.8,
-- SPEC-01 §5.1, M7.4): mobs that become unreachable and come back, secrets in the middle of the fight, GUIDs that change
-- on the same nameplate, nameplates reshuffled, a player who changes target and focus, with the other mobs shown in the
-- window and alerted about (`alerts.onlyTarget` off, `others` always). It checks that
--   * a tick of the mobs never reads more than the budget (counted at the client, not only in the tracker's own stats);
--   * a tick of the mobs costs at least MARGIN less than a tick of the monitor with 40 units, in Lua VM instructions
--     (the same on every machine), on average (M8.6), and no more than the monitor's worst at the worst;
--   * the memory does not grow;
--   * no listed mob shows numbers older than its staleness limit (DAT-12), or a state it can no longer stand on;
--   * every `mob` alert is about another mob than the monitored one, one that can be read, once per transition and
--     per cooldown.
-- With the `timetopull` switch (M11.4, SPEC-07 §8.10) the same raid runs with 8 and 12 mobs, each pull once with the
-- switch off and once with it on: the plain pull above (fifteen minutes), and twenty minutes with mixed outcomes per mob
-- at the same time (values, *state only*, secret), hitches that leave mobs stale, pins and unpins, mobs forgotten and
-- coming back and a /reload in combat. A row's tooltip is hovered now and then. It checks that
--   * a time to pull is only shown where SPEC-07 §8 allows it, and each of its reasons really happens;
--   * a tick of the mobs costs on average at most ON_LIMIT more than the same tick with the switch off and never more
--     than the monitor's worst; in the plain pull it also stays MARGIN under the monitor's tick with the switch off (in
--     the mixed one the monitor is often on a mob without values and costs less, switch off too); no frame passes FRAME
--     instructions;
--   * no read more than the budget, the hot pass within HOT_SHARE, the rings never more than the ones made with the
--     slots, the memory flat after the warm-up.
-- Everything is a function of the time: no random number, no real clock. These are offline numbers on the mock client:
-- the cost in the game is the probe's P10.

-- Written for the layout without zero-clutter (on from v0.9.0): these tests turn it off; its own groups turn it on.
before_boot(function(M)
	-- with every part of M8 on: the heat of the rows (M8.3, and on the list's since M8.6), the profiles and the
	-- accessibility, with *Words only* below (M8.4). `timetopull` off: the groups of M11.4 turn it on for their second run
	M.features = { zeroclutter = false, monitor = true, alerts = true, coach = false, recording = false, multitarget = true,
		profiles = true, heatmap = true, accessibility = true, timetopull = false }
end)

local sin, floor, max = math.sin, math.floor, math.max

local UNITS = 40          -- 39 raidN and the player
local MOBS = 12           -- the pull (the scenario sets it: 8 or 12)
local PLATES = 40         -- all taken: the pull's and units that are not fighting
local SECONDS = 1800
local STEP = 0.1          -- the world's step; the monitor reads every 2nd (5 Hz), the mobs every 5th (2 Hz)
local WARMUP = 300        -- seconds before the memory is first measured
local EVERY = 300         -- and then every so often
local GROWTH_KB = 64      -- how much the Lua state may grow between the first and the last measure
local TANKS = { 1, 2 }    -- raid1, raid2
-- What an average tick of the mobs costs less than the monitor's at least. SPEC-08 §8 (M8.6) asks 5 %. M28.3: the count
-- leaves the mock client out, and 8.32 % keeps the room of main, where the mock was counted (2027-01-02, 12 mobs, the
-- least room: main 148 829 against 154 877, 6 047 under; now 95 086 against a monitor of 110 306).
local MARGIN = 0.0832
-- What an average tick of the mobs costs more with `timetopull` at most (SPEC-07 §8.10). 8 % until M26.2: there the tick
-- without it got about 3 000 instructions cheaper (Core/Compat.lua) and the switch cost the same 10 146 as before, 8.1 %
-- (7.9 % before). The owner raised it to 8.5 % (2026-12-27).
local ON_LIMIT = 0.085
-- What the old mock client weighed in the share (M28.3): the count leaves the mock out, so the tick without the switch is
-- smaller and the same percentage would allow less work. Measured on main on 2027-01-02, the case with the least room
-- (12 mobs, bar): counting the mock, 125 318 instructions off and 135 462 on, 508 under the limit; the addon alone, 77 492
-- and 84 612. 508 under the limit for the addon alone is 0.085 x (77 492 + 12 249): no case has more room than it had.
local OLD_MOCK = 12249
-- instructions in one frame at most (SPEC-08 §8, ADR 0022). M28.3: 1 000 000; main 236 800 -> now 157 900
local FRAME = 921100
local SETTLE = 5          -- seconds after a /reload whose ticks build widgets and rings: only the frame limit holds

-- The mobs' tokens, each string made once.
local PLATE, TARGET_OF = {}, {}
for k = 1, PLATES do PLATE[k] = "nameplate" .. k end
for i = 1, UNITS - 1 do TARGET_OF[i] = "raid" .. i .. "target" end

local INDEX = Raid.INDEX

-- The world: which mob (1..MOBS, or an idle unit MOBS+1..PLATES) each token names now (false: nothing), the mobs' GUIDs,
-- secrecy, plates. Every table is filled once: changing it allocates nothing but the new GUIDs.
local function newWorld()
	local w = { t = 0, names = {}, guid = {}, plate = {}, mode = {}, away = {}, outcome = "values", serial = 0 }
	for m = 1, PLATES do
		w.guid[m] = "Creature-0-1-0-1-100-" .. m .. "-0"
		w.plate[m] = m
		w.names[PLATE[m]] = m
	end
	for m = 1, MOBS do w.mode[m], w.away[m] = "values", false end
	w.names.target, w.names.boss1, w.names.focus = 1, 1, 2
	for i = 1, UNITS - 1 do w.names[TARGET_OF[i]] = (i % MOBS) + 1 end
	return w
end

-- The holder of mob m at time t: a tank, now and then a damage dealer for a few seconds; mob 7 is sometimes held by a
-- unit outside the group with the tanks off its list (0).
local function holderOf(w, m)
	local t = floor(w.t)
	if m == 7 and t % 90 < 30 then return 0 end
	local period = 23 + m
	if (t + m * 5) % period < 4 then return 9 + (t + m) % 31 end
	return TANKS[(m % 2) + 1]
end

local function onList(w, u, m, holder)
	if u == holder then return true end
	if holder == 0 and (u == 1 or u == 2) then return false end
	if u == 1 or u == 2 or u == 40 then return true end
	return (u + m) % 13 ~= 0
end

-- The scaled % of unit u on mob m: a wave that now and then passes the thresholds.
local function scaledOf(w, u, m)
	local base = 20 + (u * 7 + m * 11) % 72
	local p = base + 8 * sin(w.t / (3 + (u + m) % 9) + u + m)
	if p < 0 then p = 0 elseif p > 99 then p = 99 end
	return p
end

local function install(w)
	local names = w.names
	local origExists, origGUID, origDead, origAttack, origCombat, origName, origClass = UnitExists, UnitGUID, UnitIsDead,
		UnitCanAttack, UnitAffectingCombat, UnitName, UnitClassification
	UnitExists = function(u)
		local m = names[u]
		if m == nil then return origExists(u) end
		return m ~= false
	end
	UnitGUID = function(u)
		local m = names[u]
		if m == nil then return origGUID(u) end
		return m and w.guid[m] or nil
	end
	UnitIsDead = function(u)
		if names[u] == nil then return origDead(u) end
		return false
	end
	UnitCanAttack = function(a, u)
		local m = names[u]
		if m == nil then return origAttack(a, u) end
		return m ~= false
	end
	UnitAffectingCombat = function(u)
		local m = names[u]
		if m == nil then return origCombat(u) end
		return m ~= false and m <= MOBS
	end
	UnitName = function(u)
		local m = names[u]
		if m == nil then return origName(u) end
		return m and "Mob" or nil
	end
	UnitClassification = function(u)
		if names[u] == nil then return origClass(u) end
		return "elite"
	end
	UnitIsUnit = function(a, b)
		local ma, mb = names[a], names[b]
		if ma == nil or mb == nil then return a == b end
		return ma ~= false and ma == mb
	end
	UnitTokenFromGUID = function(guid)
		for m = 1, MOBS do
			if w.guid[m] == guid and not w.away[m] then return PLATE[w.plate[m]] end
		end
		return nil
	end
	local function modeOf(mob)
		local m = names[mob]
		local mode = w.outcome
		if m and m <= MOBS and w.mode[m] ~= "values" and mode ~= "none" then mode = w.mode[m] end
		return mode
	end
	C_Secrets.ShouldUnitThreatStateBeSecret = function(_, mob) return modeOf(mob) == "none" end
	C_Secrets.ShouldUnitThreatValuesBeSecret = function(_, mob) return modeOf(mob) ~= "values" end
	local function lookUp(unit, mobToken)
		local u, m = INDEX[unit], names[mobToken]
		if not u or not m or m > MOBS then return nil end
		local holder = holderOf(w, m)
		if not onList(w, u, m, holder) then return nil end
		return u, m, holder
	end
	UnitDetailedThreatSituation = function(unit, mobToken)
		local u, m, holder = lookUp(unit, mobToken)
		if not u then return nil end
		if u == holder then return true, 3, 100, 100, 100000 end
		local p = scaledOf(w, u, m)
		return false, 0, p, p * 1.1, p * 1100
	end
	UnitThreatSituation = function(unit, mobToken)
		local u, _, holder = lookUp(unit, mobToken)
		if not u then return nil end
		return u == holder and 3 or 0
	end
	UnitThreatPercentageOfLead = function(unit, mobToken)
		local u, _, holder = lookUp(unit, mobToken)
		if u and u == holder then return 130 end
		return nil
	end
	UnitThreatLeadSituation = function(unit, mobToken)
		local u, _, holder = lookUp(unit, mobToken)
		if not u then return nil end
		return u == holder and 0 or 3
	end
end

local function setPlate(w, k, m)
	local old = w.names[PLATE[k]]
	if old == m then return end
	if old then Mock.Fire("NAME_PLATE_UNIT_REMOVED", PLATE[k]) end
	w.names[PLATE[k]] = m
	if m then Mock.Fire("NAME_PLATE_UNIT_ADDED", PLATE[k]) end
end

local function reachable(w, from)
	for j = 0, MOBS - 1 do
		local m = (from + j) % MOBS + 1
		if not w.away[m] then return m end
	end
	return 1
end

-- What happens in second `s`.
local function events(w, s)
	-- the raid changes who it targets
	if s % 3 == 0 then
		for i = 1, UNITS - 1 do
			local m = (i + s / 3) % MOBS + 1
			w.names[TARGET_OF[i]] = reachable(w, m - 1)
		end
		for i = 3, 39, 6 do Mock.Fire("UNIT_TARGET", "raid" .. i) end
	end
	-- two nameplates swap their mobs
	if s % 7 == 0 then
		local a, b = reachable(w, s % MOBS), reachable(w, (s * 5 + 3) % MOBS)
		if a ~= b then
			local ka, kb = w.plate[a], w.plate[b]
			setPlate(w, ka, false)
			setPlate(w, kb, false)
			w.plate[a], w.plate[b] = kb, ka
			setPlate(w, kb, a)
			setPlate(w, ka, b)
		end
	end
	-- a mob out of reach: no nameplate, nobody targets it, no token names it; back 6 or 16 seconds later
	if s % 23 == 0 then
		local m = reachable(w, (s / 23) % MOBS)
		if m ~= 1 then
			w.away[m] = (s % 46 == 0) and s + 16 or s + 6
			setPlate(w, w.plate[m], false)
			for token, named in pairs(w.names) do
				if named == m then w.names[token] = false end
			end
		end
	end
	for m = 1, MOBS do
		if w.away[m] and s >= w.away[m] then
			w.away[m] = false
			setPlate(w, w.plate[m], m)
		end
	end
	-- the threat of one mob turns secret for a while; now and then the whole fight does
	if w.mixed then
		-- the three outcomes side by side, moving on every 20 s (M11.4)
		if s % 20 == 0 then
			for m = 1, MOBS do
				local k = (m + s / 20) % 6
				w.mode[m] = k == 1 and "state" or (k == 3 and "none" or "values")
			end
		end
	else
		if s % 31 == 0 then w.mode[(s / 31) % MOBS + 1] = (s % 62 == 0) and "none" or "state" end
		if s % 31 == 20 then
			for m = 1, MOBS do w.mode[m] = "values" end
		end
	end
	if s % 400 == 200 then w.outcome = "state" elseif s % 400 == 220 then w.outcome = "none"
	elseif s % 400 == 240 then w.outcome = "values" end
	-- a mob dies and another comes on the same nameplate
	if s % 37 == 0 then
		local m = reachable(w, (s / 37 * 5) % MOBS)
		local k = w.plate[m]
		setPlate(w, k, false)
		for token, named in pairs(w.names) do
			if named == m then w.names[token] = false end
		end
		w.serial = w.serial + 1
		w.guid[m] = "Creature-0-1-0-1-100-" .. m .. "-" .. w.serial
		setPlate(w, k, m)
	end
	-- the player's target and focus
	if s % 45 == 0 then
		w.names.target = reachable(w, s / 45)
		Mock.Fire("PLAYER_TARGET_CHANGED")
	elseif not w.names.target then
		w.names.target = reachable(w, 0)
		Mock.Fire("PLAYER_TARGET_CHANGED")
	end
	if s % 60 == 30 then
		w.names.focus = (s % 180 == 30) and false or reachable(w, s / 60 + 3)
		Mock.Fire("PLAYER_FOCUS_CHANGED")
	end
	w.names.boss1 = (not w.away[1]) and 1 or false
	Mock.Fire("UNIT_THREAT_LIST_UPDATE", PLATE[w.plate[reachable(w, s % MOBS)]])
end

local function newRaid()
	local members = {
		{ key = "r1", class = "WARRIOR", role = "TANK" }, { key = "r2", class = "DRUID", role = "TANK" },
	}
	for i = 3, 8 do members[i] = { key = "r" .. i, class = "PRIEST", role = "HEALER" } end
	for i = 9, UNITS - 1 do members[i] = { key = "r" .. i, class = "ROGUE", role = "DAMAGER" } end
	return Fight.new{ player = { class = "MAGE", role = "DAMAGER", ranged = true }, raid = true, party = members,
		mobs = { { key = "boss", tokens = { "target" } } } }
end

-- The setters of the mock widgets the two ticks call, writing into place instead of making a table (as
-- test_monitor_budget.lua): what grows is then the addon's.
local function noop() end
local function quietWidgets()
	Mock.Override("SetVertexColor", Mock.QuietColour("vertexColor"))
	Mock.Override("SetColorTexture", Mock.QuietColour("color"))
	Mock.Override("SetTextColor", Mock.QuietColour("textColor"))
	for _, name in ipairs({ "SetTexCoord", "SetPoint", "ClearAllPoints" }) do Mock.Override(name, noop) end
	-- the mock runs the show and hide scripts of a frame and its children through tables of arguments
	Mock.Override("Show", function(self) Mock.ui.records[self].shown = true end)
	Mock.Override("Hide", function(self) Mock.ui.records[self].shown = false end)
end

local function stats() return { n = 0, total = 0, worst = 0 } end
local function add(s, v)
	s.n, s.total = s.n + 1, s.total + v
	if v > s.worst then s.worst = v end
end
local function mean(s) return s.total / max(s.n, 1) end

-- What the time to pull may show (SPEC-07 §8, TP-01, TP-02, TP-06): checked on every listed mob after every tick.
local function checkPull(MT, entry, now, counts)
	local why = entry.pullReason
	if why then counts.why[why] = (counts.why[why] or 0) + 1 end
	if entry.netTps then
		counts.net = counts.net + 1
		eq(entry.mode, "values", "a net threat only from readable values")
	elseif entry.netReason then
		counts.netWhy[entry.netReason] = (counts.netWhy[entry.netReason] or 0) + 1
	end
	if entry.state == "UNKNOWN" or entry.mode ~= "values" then
		isNil(entry.pullIn, "no time for a mob that cannot be read (" .. tostring(entry.state) .. ")")
		isNil(entry.netTps)
		return
	end
	local t = entry.pullIn
	if not t then return end
	counts.times = counts.times + 1
	if entry.monitored then counts.monitored = counts.monitored + 1 end
	truthy(t == floor(t) and t >= 1 and t <= 10, "a time of 1 to 10 whole seconds: " .. t)
	truthy(entry.pullConfidence == "medium" or entry.pullConfidence == "high", "never with low confidence")
	local unit = entry.pullUnit
	truthy(unit, "a time names its unit")
	if entry.monitored then return end   -- the monitor's own time, its own rules (§8.5)
	if entry.holder then
		truthy(unit.unitKey ~= entry.holder.unitKey, "the holder never pulls from itself")
		truthy(unit.role ~= "TANK", "a designated tank is no candidate")
	end
	truthy(entry.pullSamples >= 5, "readings: " .. entry.pullSamples)
	local limit = max(1, 2 * (entry.interval or 0))
	truthy(now - entry.pullAt <= limit + 1 + 1e-6, "a time as old as " .. (now - entry.pullAt) .. " s")
end

-- The thirty minutes. opts:
--   mobs      the pull (12 by default)           seconds   how long (SECONDS)
--   mixed     the three outcomes side by side    hitch     every 90 s the mobs tick is missed for 3 s (stale mobs)
--   pins      the player pins a mob and releases it         reload    the second of a /reload in combat
--   hover     a row's tooltip is under the mouse 10 s every 120 s (its ticks are measured apart)
--   ttp       the `timetopull` switch is on (the features are the caller's)
-- Returns the costs, the counts of what happened and the memory measured every EVERY s.
local function scenario(opts)
	MOBS = opts.mobs or 12
	local seconds, ttp = opts.seconds or SECONDS, opts.ttp == true
	local ns, Config, MT, Scanner, Focus, TT
	local function modules()
		ns = Mock.ns
		Config, MT, Scanner, Focus, TT = ns.Config, ns.MobTracker, ns.ThreatScanner, ns.FocusList, ns.TargetTracker
	end
	modules()
	truthy(Config:Set("account.settings.monitor.show", "manual"))
	truthy(Config:Set("account.settings.alerts.onlyTarget", false))
	truthy(Config:Set("account.settings.alerts.others", "always"))
	truthy(Config:Set("account.settings.alerts.cooldown", 5))
	truthy(Config:Set("account.settings.mobs.max", MOBS))
	truthy(Config:Set("account.settings.palette", "redgreen"))
	truthy(Config:Set("account.settings.marks", "text"))
	ns.Window:Open()
	truthy(Mock.ns.Config:Set("char.ui.autoHeight", false))   -- a size given by hand
	ns.ThreatList.view:Layout(560, 760)
	local pull = newRaid()
	pull:at(0):start()
	local w = newWorld()
	w.mixed = opts.mixed
	install(w)
	pull:to(0.5)

	local counting, reads = false, 0
	local raised = { total = 0 }
	local lastFor, rememberedAlerts = {}, 0
	-- everything that hangs on the loaded addon: made again after a /reload
	local function attach()
		quietWidgets()
		ns.Scheduler.Stop("threat")
		ns.Scheduler.Stop("mobs")
		truthy(MT.ticking, "the window wants the other mobs")
		eq(MT.TimeToPullOn(), ttp)

		-- reads counted at the client: each Threat.Read and ReadLead asks the prediction of the state once
		local predict = C_Secrets.ShouldUnitThreatStateBeSecret
		C_Secrets.ShouldUnitThreatStateBeSecret = function(unit, mob)
			if counting then reads = reads + 1 end
			return predict(unit, mob)
		end

		-- the alerts about other mobs: checked as they come
		ns.Bus.On("ALERT_RAISED", function(a)
			if a.kind ~= "mob" then return end
			raised.total = raised.total + 1
			raised[a.message] = (raised[a.message] or 0) + 1
			local entry = MT.Get(a.mobKey)
			truthy(entry, "an alert about a mob the tracker knows")
			falsy(entry.monitored, "never about the monitored mob")
			truthy(entry.state ~= "UNKNOWN", "never about an unreadable mob")
			local now = ns.Compat.Now()
			local last = lastFor[a.mobKey]
			truthy(not last or now - last >= 5 - 1e-6, "twice inside the cooldown of a mob")
			if not last then rememberedAlerts = rememberedAlerts + 1 end
			lastFor[a.mobKey] = now
		end)
	end
	attach()

	local seen = { secret = 0, ["no-token"] = 0, pending = 0, stale = 0, DANGER = 0, WARNING = 0, SAFE = 0 }
	local counts = { times = 0, monitored = 0, net = 0, why = {}, netWhy = {}, hotTicks = 0, mostHotReads = 0,
		cells = 0, mixedTicks = 0, pins = 0, unpins = 0, forgotten = 0, back = 0, reloads = 0, rings = 0 }
	local ringSet, ringCount = {}, 0   -- every ring seen since the last (re)load
	local function checkList(now)
		local list, n = MT.List()
		truthy(n <= MOBS, "listed: " .. n)
		local values, state, secret = false, false, false
		for i = 1, n do
			local e = list[i]
			local st = e.state
			if st == "UNKNOWN" then
				if seen[e.reason] then seen[e.reason] = seen[e.reason] + 1 end
				if e.reason == "secret" then secret = true end
			elseif st then
				seen[st] = seen[st] + 1
				if e.mode == "values" then values = true elseif e.mode == "state" then state = true end
				local floorOf = e.monitored and 0.5 or 1
				for _, field in ipairs({ "holder", "top", "selfRec" }) do
					local rec = e[field]
					if rec then
						local limit = max(floorOf, 2 * (rec.interval or 0))
						if rec.mobKey ~= e.key or now - rec.observedAt > limit + 1e-6 then
							T.fail(("a mob shows the %s read %.2f s ago (limit %.2f)"):format(field,
								now - rec.observedAt, limit))
						end
					end
				end
				if not e.monitored then
					-- a state falls to UNKNOWN only after the dwell (1 s, MON-12)
					local limit = max(1, 2 * (e.interval or 0))
					if now - e.observedAt > limit + 1 + 1e-6 then
						T.fail(("a mob read %.2f s ago still says %s"):format(now - e.observedAt, st))
					end
				end
			end
			if ttp then
				checkPull(MT, e, now, counts)
			elseif e.pullIn ~= nil or e.netTps ~= nil or e.hot then
				T.fail("a field of the time to pull with the switch off")
			end
		end
		if values and state and secret then counts.mixedTicks = counts.mixedTicks + 1 end
		if TT.Pinned() then eq(TT.MobKey(), TT.Pinned(), "the pinned mob is the monitored one") end
	end

	-- The rings: only the ones made with the slots, FOLLOW each, never one more once made (SPEC-07 §8.2).
	local function checkRings()
		local function note(rings)
			eq(#rings, MT.FOLLOW)
			for k = 1, #rings do
				if not ringSet[rings[k]] then
					ringSet[rings[k]] = true
					ringCount = ringCount + 1
				end
				eq(#rings[k].t, rings[k].size)
				truthy(rings[k].count <= rings[k].size)
			end
		end
		for _, slot in ipairs(MT.Slots()) do
			if ttp then note(slot.rings) else isNil(slot.rings) end
		end
		if ttp then note(MT.MonitorRings()) else isNil(MT.MonitorRings()) end
		-- the places (one more while no mob is monitored) and the monitored mob
		truthy(ringCount <= MT.FOLLOW * (MOBS + 1), "rings made: " .. ringCount)
		if ringCount > counts.rings then counts.rings = ringCount end
	end

	-- The *Pull in* cells on screen: "~N s" or a dash, only with the switch.
	local function checkCells()
		local focus = ns.ThreatList.view.focus
		if not focus or not Focus.IsOpen() then return end
		for _, row in ipairs(focus.rows) do
			if row:IsShown() and row.key then
				if not ttp then
					isNil(row.pull)
				elseif row.pull and row.pull:IsShown() then
					local text = row.pull:GetText()
					if text ~= ns.L.MON_DASH then
						local t = tonumber(text:match("^~(%d+) s$"))
						truthy(t and t >= 1 and t <= 10, "a cell says " .. text)
						counts.cells = counts.cells + 1
					end
				end
			end
		end
	end

	local monitorCost, mobsCost, listCost, hoverCost = stats(), stats(), stats(), stats()
	local hovered = nil
	local mostFrame = 0
	local function frame(cost) if cost > mostFrame then mostFrame = cost end end
	local mostReads, mobTicks, known, ticks, totalReads, missed = 0, 0, 0, 0, 0, 0
	local memory = {}
	local s, loadedAt = 0, 0
	local gone, pinned = {}, nil   -- mob -> its GUID while forgotten
	local function keyOfMob(m) return "mob:" .. w.guid[m] end
	for step = 1, floor(seconds / STEP) do
		w.t = step * STEP
		if step % 10 == 0 then
			s = step / 10
			if opts.reload == s then
				ticks, totalReads = ticks + MT.stats.ticks, totalReads + MT.stats.reads
				Mock.Reload()
				modules()
				install(w)
				truthy(InCombatLockdown())
				ns.Window:Open()
				ns.ThreatList.view:Layout(560, 760)
				if s % 120 >= 60 then Focus.SetOpen(true) end
				Mock.Advance(0.5, 0.1)
				attach()
				lastFor, rememberedAlerts = {}, 0
				ringSet, ringCount, hovered = {}, 0, nil
				memory, loadedAt = {}, s
				counts.reloads = counts.reloads + 1
			end
			events(w, s)
			if opts.pins then
				if s % 50 == 10 then
					local m = reachable(w, (s - 10) / 50 + 1)
					if TT.Pin(keyOfMob(m)) then counts.pins, pinned = counts.pins + 1, m end
				elseif s % 50 == 35 and TT.Pinned() then
					truthy(TT.Pin(nil))
					counts.unpins = counts.unpins + 1
				end
			end
			-- the mobs forgotten while out of reach, and seen again
			for m = 1, MOBS do
				local known_ = MT.Get(keyOfMob(m)) ~= nil
				if w.away[m] and not known_ and not gone[m] then
					gone[m] = w.guid[m]
					counts.forgotten = counts.forgotten + 1
				elseif gone[m] then
					if gone[m] ~= w.guid[m] then gone[m] = nil
					elseif known_ and not w.away[m] then
						gone[m] = nil
						counts.back = counts.back + 1
					end
				end
			end
			-- the focus list in and out of the window, so that both views are measured
			if s % 120 == 60 then Focus.SetOpen(true) elseif s % 120 == 0 then Focus.SetOpen(false) end
			local first = ns.ThreatList.view.focus.rows[1]
			if opts.hover and s % 120 == 90 and first and first:IsShown() then
				hovered = first
				Mock.RunScript(hovered, "OnEnter")
				eq(ns.Widgets.Tooltip.Owner(), hovered)
				local tip = table.concat(ns.Widgets.Tooltip.Lines(), "\n")
				eq(tip:find("Pull in", 1, true) ~= nil, ttp, "the lines of the time, only with the switch")
			elseif hovered and s % 120 == 100 then
				Mock.RunScript(hovered, "OnLeave")
				hovered = nil
			end
			if s % EVERY == 0 and s - loadedAt >= WARMUP then
				collectgarbage("collect")
				collectgarbage("collect")
				memory[#memory + 1] = collectgarbage("count")
			end
			-- nothing of the harness grows with the fight
			if rememberedAlerts > 64 then
				for key, at in pairs(lastFor) do
					if ns.Compat.Now() - at > 30 then
						lastFor[key] = nil
						rememberedAlerts = rememberedAlerts - 1
					end
				end
			end
		end
		Mock.Advance(STEP, STEP)
		local settled = opts.reload == nil or loadedAt == 0 or w.t - loadedAt >= SETTLE
		if step % 2 == 0 then
			local cost = T.instructions(Scanner.Scan)
			frame(cost)
			if not Focus.IsOpen() and settled then add(monitorCost, cost) end
		end
		-- a hitch: the client misses the mobs tick for 3 s, and the mobs read before it turn stale
		local hitch = opts.hitch and s % 90 >= 45 and s % 90 < 48
		if step % 5 == 0 and hitch then
			missed = missed + 1
		elseif step % 5 == 0 then
			reads, counting = 0, true
			local cost = T.instructions(MT.Tick)
			counting = false
			mobTicks = mobTicks + 1
			frame(cost)
			if settled then add(hovered and hoverCost or (Focus.IsOpen() and listCost or mobsCost), cost) end
			if reads > mostReads then mostReads = reads end
			truthy(reads <= MT.READ_BUDGET, ("a tick read %d times, the budget is %d"):format(reads, MT.READ_BUDGET))
			truthy(MT.stats.lastReads <= MT.READ_BUDGET)
			if MT.count > known then known = MT.count end
			if ttp then
				local hot = MT.stats.hotReads
				if hot > 0 then counts.hotTicks = counts.hotTicks + 1 end
				if hot > counts.mostHotReads then counts.mostHotReads = hot end
				truthy(hot <= MT.HOT_SHARE * MT.READ_BUDGET, "the hot pass read " .. hot)
			end
			checkList(ns.Compat.Now())
			if step % 25 == 0 then
				checkRings()
				checkCells()
			end
		end
		if step % 300 == 0 then
			falsy(ns.Scheduler.IsRunning("mobs"), "the ticks are the test's own")
			eq(#Mock.errors, 0)
			local bad = ns.Bus.errors[1]
			eq(ns.Bus.errorCount, 0, bad and (bad.event .. ": " .. bad.message))
		end
	end
	ticks, totalReads = ticks + MT.stats.ticks, totalReads + MT.stats.reads

	-- the scenario really happened
	truthy(ticks >= (seconds * 2 - missed) - 5, "ticks: " .. ticks)
	eq(mobTicks + missed, seconds * 2)
	eq(Scanner.count, UNITS)
	eq(MT.Reach(), "all")
	for what, count in pairs(seen) do
		if what ~= "stale" or opts.hitch then truthy(count > 0, "never seen: " .. what) end
	end
	truthy(w.serial >= seconds / 45, "GUID changes: " .. w.serial)
	truthy(raised.total >= seconds / 18, "mob alerts: " .. raised.total)
	for _, key in ipairs({ "ALERT_MOB_AGGRO", "ALERT_MOB_CLOSE", "ALERT_MOB_NO_TANK", "ALERT_MOB_SELF" }) do
		truthy((raised[key] or 0) > 0, "never raised: " .. key)
	end
	truthy(known <= 2 * MOBS, "mobs known at once: " .. known)
	eq(#Mock.errors, 0)
	eq(ns.Bus.errorCount, 0)

	return { mobs = MOBS, monitor = monitorCost, bar = mobsCost, list = listCost, hover = hoverCost, frame = mostFrame,
		seen = seen,
		counts = counts, mostReads = mostReads, reads = totalReads / ticks, known = known, alerts = raised.total,
		memory = memory, budget = MT.READ_BUDGET }
end

local function series(memory)
	local out = {}
	for i, kb in ipairs(memory) do out[i] = ("%.0f"):format(kb) end
	return table.concat(out, " ")
end

local function log(r, label)
	T.log(("%smonitor tick (40 units): %.0f instructions on average, at most %.0f"):format(label,
		mean(r.monitor), r.monitor.worst))
	T.log(("%smobs tick with the pull bar: %.0f, at most %.0f; with the list: %.0f, at most %.0f"):format(label,
		mean(r.bar), r.bar.worst, mean(r.list), r.list.worst))
	if r.hover.n > 0 then
		T.log(("%smobs tick with a row's tooltip: %.0f, at most %.0f"):format(label, mean(r.hover), r.hover.worst))
	end
	T.log(("%sreads per tick: at most %d of %d, %.1f on average; mobs known at most %d; %d mob alerts; worst frame %.0f")
		:format(label, r.mostReads, r.budget, r.reads, r.known, r.alerts, r.frame))
	T.log(("%smemory (KB) every %d s after the warm-up: %s"):format(label, EVERY, series(r.memory)))
end

-- A tick of the mobs against a tick of the monitor (SPEC-01 §5.1), the memory and the frames. `margin`: the average
-- must stay MARGIN under the monitor's.
local function checkCosts(r, monitor, margin)
	for _, cost in ipairs({ r.bar, r.list }) do
		if margin then
			truthy(mean(cost) <= mean(monitor) * (1 - MARGIN),
				("a mobs tick costs %.0f instructions, a monitor tick %.0f: less than %.2f %% of margin"):format(mean(cost),
					mean(monitor), MARGIN * 100))
		end
		truthy(cost.worst <= monitor.worst,
			("the worst mobs tick costs %.0f instructions, the worst monitor tick %.0f"):format(cost.worst, monitor.worst))
	end
	truthy(r.frame <= FRAME, ("a frame of %.0f instructions"):format(r.frame))
	local memory = r.memory
	truthy(#memory >= 2, "memory measures: " .. #memory)
	local growth = memory[#memory] - memory[1]
	truthy(growth <= GROWTH_KB, ("the memory grew by %.0f KB"):format(growth))
end

describe("thirty minutes of a raid with 40 nameplates and 12 mobs (SPEC-07 §2.8)", function()
	it("stays inside the read budget and the monitor's cost, keeps its memory and shows nothing stale", function()
		local r = scenario({})
		truthy(r.counts.forgotten > 0)
		log(r, "")
		T.log(("margin on the monitor tick: %.1f %% with the pull bar, %.1f %% with the list; at the worst %.1f %%, %.1f %%")
			:format(100 * (1 - mean(r.bar) / mean(r.monitor)), 100 * (1 - mean(r.list) / mean(r.monitor)),
				100 * (1 - r.bar.worst / r.monitor.worst), 100 * (1 - r.list.worst / r.monitor.worst)))
		-- the cost of a mobs tick against the monitor's (SPEC-01 §5.1)
		truthy(#r.memory >= 5)
		checkCosts(r, r.monitor, true)
	end)
end)

-- The same pull with the switch off, then on (a new client each time): the bound of SPEC-07 §8.10 and what both runs
-- say. Returns the two results.
local function offAndOn(opts)
	local off = scenario(opts)
	T.boot(function(M) M.features.timetopull = true end)
	opts.ttp = true
	local on = scenario(opts)
	local label = ("%d mobs%s"):format(opts.mobs, opts.mixed and ", mixed" or "")

	log(off, label .. ", switch off: ")
	log(on, label .. ", switch on:  ")
	local c = on.counts
	local why = {}
	for _, reason in ipairs({ "insufficient", "low-confidence", "not-rising", "beyond", "has-aggro", "state-only",
		"no-holder", "alone", "secret", "stale", "no-token", "pending" }) do
		why[#why + 1] = reason .. " " .. (c.why[reason] or 0)
	end
	T.log(("%s: %d times (%d of the monitored mob), %d cells with a time, %d net threats; no time: %s"):format(label,
		c.times, c.monitored, c.cells, c.net, table.concat(why, ", ")))
	T.log(("%s: hot pass on %d ticks, at most %d reads; %d rings; %d pins, %d unpins, %d forgotten, %d back, %d tick(s) "
		.. "with the three outcomes at once"):format(label, c.hotTicks, c.mostHotReads, c.rings, c.pins, c.unpins,
		c.forgotten, c.back, c.mixedTicks))
	T.log(("%s: the mobs tick with the switch on costs %+.1f %% with the pull bar, %+.1f %% with the list, %+.1f %% with "
		.. "a tooltip; margin on the monitor tick (switch off) %.1f %%, %.1f %%; the monitor tick costs %+.1f %%"):format(
		label, 100 * (mean(on.bar) / mean(off.bar) - 1), 100 * (mean(on.list) / mean(off.list) - 1),
		100 * (mean(on.hover) / mean(off.hover) - 1), 100 * (1 - mean(on.bar) / mean(off.monitor)),
		100 * (1 - mean(on.list) / mean(off.monitor)), 100 * (mean(on.monitor) / mean(off.monitor) - 1)))

	-- with the switch on the column really worked
	truthy(c.times >= 100, "times: " .. c.times)
	truthy(c.monitored > 0, "the monitored mob's time")
	truthy(c.cells > 0, "cells with a time")
	truthy(c.net >= 100, "net threats: " .. c.net)
	truthy(c.hotTicks > 0, "ticks with a hot mob: " .. c.hotTicks)
	truthy(c.rings >= Mock.ns.MobTracker.FOLLOW * opts.mobs, "rings: " .. c.rings)
	for _, reason in ipairs({ "insufficient", "not-rising", "state-only", "secret" }) do
		truthy((c.why[reason] or 0) > 0, "never without a time because of: " .. reason)
	end

	-- the bound of SPEC-07 §8.10: no read more, and at most ON_LIMIT more work
	eq(on.mostReads <= on.budget, true)
	T.log(("%s: off and on, bar %.0f and %.0f, list %.0f and %.0f instructions"):format(label, mean(off.bar), mean(on.bar),
		mean(off.list), mean(on.list)))
	for _, view in ipairs({ "bar", "list" }) do
		truthy(mean(on[view]) - mean(off[view]) <= ON_LIMIT * (mean(off[view]) + OLD_MOCK),
			("with the switch on a mobs tick (%s) costs %.0f instructions, off %.0f: more than %.1f %%"):format(view,
				mean(on[view]), mean(off[view]), ON_LIMIT * 100))
	end
	truthy(on.hover.n > 0 and on.hover.worst <= FRAME)
	checkCosts(off, off.monitor, not opts.mixed)
	checkCosts(on, off.monitor, not opts.mixed)
	return off, on
end

describe("the time to pull in long pulls (M11.4, SPEC-07 §8.10)", function()
	for _, mobs in ipairs({ 8, 12 }) do
		it(("stays inside its cost beside the monitor with %d mobs"):format(mobs), function()
			offAndOn({ mobs = mobs, seconds = 900, hover = true })
		end)

		it(("holds with %d mobs, mixed outcomes, hitches, pins and a /reload in combat"):format(mobs), function()
			local off, on = offAndOn({ mobs = mobs, seconds = 1200, mixed = true, hitch = true, pins = true, hover = true,
				reload = 450 })
			-- both runs went through the same trials
			for _, r in ipairs({ off, on }) do
				local k = r.counts
				eq(k.reloads, 1)
				truthy(k.pins >= 10 and k.unpins >= 5, ("pins %d, unpins %d"):format(k.pins, k.unpins))
				truthy(k.forgotten >= 5 and k.back >= 5, ("forgotten %d, back %d"):format(k.forgotten, k.back))
				truthy(k.mixedTicks >= 100, "ticks with the three outcomes at once: " .. k.mixedTicks)
				truthy(r.seen.stale > 0)
			end
			truthy((on.counts.why.stale or 0) > 0, "a stale mob has no time")
		end)
	end
end)
