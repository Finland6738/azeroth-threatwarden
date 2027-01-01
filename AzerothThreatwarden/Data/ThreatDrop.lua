-- ThreatDrop: the threat drop seen in the samples (SPEC-04 §8.4, §8.7, §8.9; RS-01, RS-06-RS-08; ADR 0003). Lua 5.1,
-- no game API (the clock through Compat.Now), no frame. Behind the `rolesignals` switch (ADR 0014). Threatwarden's own.
--
-- A drop is a CALCULATED fact of the monitor's readings; what it means is a HYPOTHESIS, unless the raw threat says it
-- (the form `raw`). The scaled percentage is relative to the unit holding the mob (SPEC-03 §1.6): it falls when the
-- unit's own threat falls OR when the holder's rises. So:
--
--   Readings   the rows of Data/ThreatModel.lua on the monitored mob, at THREAT_UPDATED (about 5 Hz). For each row the
--              VALID readings of the last `span` are kept in arrays made with the row (a ring of RING places): a read in
--              `values`, fresh, a finite scaled %, the holder known (ThreatState.tank), the same mob. Never twice the
--              same observedAt. The other mobs' tracker gives no drops (Q53).
--   Who        every row but the holder's, and but a row that held the mob within the last `span`.
--   A drop     at a new reading c of a row, b the reading with the highest % of the last `span` before c, with no
--              interruption: p(b) >= from and p(b) - p(c) >= points; the holder holds the mob for `settle` s (since its
--              AGGRO_CHANGED or COMBAT_STARTED); no other drop of the same row on the same mob within `again` s.
--   Breaks     (the series starts again from c, no drop): a gap (more than `span` between two valid readings, or a
--              stale, state, none, secret or UNKNOWN read between them), a new holder, a new monitored mob, the row
--              leaving the list (MON-05: never a drop), COMBAT_STARTED, COMBAT_ENDED, a roster change, the demo turned
--              on or off, a /reload (CONFIG_LOADED).
--   Raw        with rawThreat of the unit AND of the holder readable at b and c: the unit's raw fell by `share` or more
--              and the holder's did not -> a drop, form `raw` (calculated); the unit's did not -> no drop
--              (`holder-rose`); both fell -> no drop (`both-fell`). Otherwise the form is `scaled` (a hypothesis).
--
-- The drop (one table reused per row, never a name): { unitKey, mobKey, at, from, to, span, kind, raw, demo }, `from`
-- and `to` whole percentages as in the list, `span` the seconds between b and c, `raw` the share of raw threat lost
-- (form `raw` only). On the Bus THREAT_DROP(unitKey, mobKey, kind) (keys only), after the THREAT_UPDATED of the same
-- reading, only in combat (the demo's invented fight included, with `demo = true`) and with the switch on.
-- ThreatDrop.Last(unitKey) gives the last drop of a unit.
--
-- The drops of a report (SPEC-04 §8.7) are in Data/ReportDrops.lua of the folder of the reports (ADR 0043).
--
-- Switch off: no listener, no array, no drop, no debug section; the report gets no drops (RS-08). Allocation-free per
-- update once each row has its arrays (ARC-06, RS-07).
--
-- The player's switch *Role signals* (`settings.features.signals`, M23.4, SPEC-03 §8.5) works like the developer's: ThreatDrop.On()
-- is false while it is off, so nothing is followed, no drop is born and the report and its page leave the drops out; the
-- listeners stay and leave on their first line, and the series that were kept are forgotten. Asked at CONFIG_LOADED and when a
-- setting it needs changes, never at an update.
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local ThreatDrop = {}
ns.ThreatDrop, ns.modules.ThreatDrop = ThreatDrop, ThreatDrop

local type, ipairs, floor, huge = type, ipairs, math.floor, math.huge

-- The constants (SPEC-04 §8.4, SPEC-09 Q53: the one place). points and from in percentage points, span, settle, again
-- and show in seconds, share a proportion of the raw threat.
ThreatDrop.RULES = { points = 25, from = 50, span = 1.0, share = 0.25, settle = 3, again = 3, show = 5 }
ThreatDrop.RING = 16          -- readings kept per row: more than a second of the fastest monitor (10 Hz) and its events
ThreatDrop.REASONS = { "gap", "stale", "holder", "mob", "settle", "again", "holder-rose", "both-fell", "state", "secret" }
ThreatDrop.KINDS = { "raw", "scaled" }
ThreatDrop.SIGNALS = { "T8", "T9", "D6", "D7" }   -- the Coach's rules of M12.3 count here how often they were shown
ThreatDrop.EVENTS = { "THREAT_UPDATED", "AGGRO_CHANGED", "TARGET_CHANGED", "COMBAT_STARTED", "COMBAT_ENDED",
	"GROUP_CHANGED", "DEMO_CHANGED", "CONFIG_LOADED", "CONFIG_CHANGED" }

ThreatDrop.enabled = false
ThreatDrop.counts = { drops = { raw = 0, scaled = 0 }, refused = {} }
for _, why in ipairs(ThreatDrop.REASONS) do ThreatDrop.counts.refused[why] = 0 end
ThreatDrop.shown = {}
for _, id in ipairs(ThreatDrop.SIGNALS) do ThreatDrop.shown[id] = 0 end
ThreatDrop.lastAt = nil       -- Compat.Now() of the last drop emitted
ThreatDrop.updates = 0

local series = {}             -- index of a ThreatModel row -> its series (made with the row, kept)
ThreatDrop.series = series
local curMob = nil            -- the monitored mob of the series
local holderKey, holderSince = nil, nil   -- the holder of the monitored mob and since when it holds it

local EPS = 1e-6

local wanted = true   -- the player's choice, kept: true until it is read
local WATCH

local function inVersion()
	local F = ns.Features
	return F ~= nil and F.On("rolesignals") and F.On("monitor")
end

local function switchOn() return wanted and inVersion() end
ThreatDrop.On = switchOn

---------------------------------------------------------------------------------------------------------------------
-- The series of a row
---------------------------------------------------------------------------------------------------------------------
local function newSeries()
	local s = { n = 0, head = 0, last = nil, peak = -1, unitKey = nil, heldAt = nil, dropAt = nil, dropMob = nil,
		at = {}, p = {}, raw = {}, hraw = {},
		drop = { unitKey = nil, mobKey = nil, at = nil, from = nil, to = nil, span = nil, kind = nil, raw = nil,
			demo = nil } }
	for k = 1, ThreatDrop.RING do s.at[k], s.p[k], s.raw[k], s.hraw[k] = 0, 0, -1, -1 end
	return s
end

-- The series starts again (its readings are forgotten; its last drop stays for ThreatDrop.Last).
local function restart(s)
	s.n, s.head, s.last, s.peak = 0, 0, nil, -1
end

-- A refused reading or a break with a reason: counted when it ended a series.
local function refuse(s, why)
	if s.last ~= nil then
		local refused = ThreatDrop.counts.refused
		refused[why] = (refused[why] or 0) + 1
	end
	restart(s)
end

-- Every series starts again; `why` is counted for each one it ended (nil: a break that is no refusal).
local function restartAll(why)
	for i = 1, #series do
		local s = series[i]
		if why then refuse(s, why) else restart(s) end
	end
end

-- Forgets the last drops too (a new fight, the demo, a reload).
local function forgetDrops()
	for i = 1, #series do
		local s = series[i]
		s.dropAt, s.dropMob, s.heldAt = nil, nil, nil
		s.drop.at = nil
	end
end

-- The emitted drop of series `s`.
local function emitDrop(s, unitKey, mobKey, t, from, to, span, kind, rawShare)
	local d = s.drop
	d.unitKey, d.mobKey, d.at, d.from, d.to, d.span, d.kind = unitKey, mobKey, t, floor(from + 0.5), floor(to + 0.5),
		span, kind
	d.raw = kind == "raw" and rawShare or nil
	d.demo = (ns.Demo and ns.Demo.IsActive and ns.Demo.IsActive()) or nil
	s.dropAt, s.dropMob = t, mobKey
	local drops = ThreatDrop.counts.drops
	drops[kind] = drops[kind] + 1
	ThreatDrop.lastAt = ns.Compat.Now()
	if ns.Bus then ns.Bus.Emit("THREAT_DROP", unitKey, mobKey, kind) end
end

local function count(why)
	local refused = ThreatDrop.counts.refused
	refused[why] = refused[why] + 1
end

-- A new valid reading c (time t, scaled % p, raw threats raw and hraw, -1 when not readable) of series `s`, before it
-- joins the series: whether it makes a drop. Called only when the highest % of the series could make one.
local function consider(s, unitKey, mobKey, t, p, raw, hraw)
	local R = ThreatDrop.RULES
	-- b: the highest % of the last `span` before c
	local RING, span, best, bk = ThreatDrop.RING, R.span + EPS, nil, nil
	local k = s.head
	for _ = 1, s.n do
		if t - s.at[k] > span then break end
		if best == nil or s.p[k] > best then best, bk = s.p[k], k end
		k = k - 1
		if k < 1 then k = RING end
	end
	if best == nil or best < R.from or best - p < R.points then return end
	if holderSince == nil or t - holderSince < R.settle - EPS then return count("settle") end
	if s.dropAt ~= nil and s.dropMob == mobKey and t - s.dropAt < R.again - EPS then return count("again") end
	local rb, hb = s.raw[bk], s.hraw[bk]
	local kind, share = "scaled", nil
	if rb > 0 and hb > 0 and raw >= 0 and hraw >= 0 then
		share = 1 - raw / rb
		if share < R.share - EPS then return count("holder-rose") end
		if 1 - hraw / hb >= R.share - EPS then return count("both-fell") end
		kind = "raw"
	end
	local Scanner = ns.ThreatScanner
	if not (Scanner and Scanner.inCombat == true) then return end   -- only in combat (the demo's scanner is)
	emitDrop(s, unitKey, mobKey, t, best, p, t - s.at[bk], kind, share)
end

---------------------------------------------------------------------------------------------------------------------
-- The update, at THREAT_UPDATED (the common path inline: it runs for every row at every reading, RS-07)
---------------------------------------------------------------------------------------------------------------------
function ThreatDrop.Update()
	if not ThreatDrop.enabled or not switchOn() then return end
	local Model, State = ns.ThreatModel, ns.ThreatState
	if not Model or not State then return end
	ThreatDrop.updates = ThreatDrop.updates + 1
	local rows, n, mobKey = Model.rows, Model.count, Model.mobKey
	if mobKey ~= curMob then
		restartAll("mob")
		curMob = mobKey
	end
	local hrec = State.tank and State.tank.record or nil
	if hrec and hrec.unitKey ~= holderKey then   -- a holder known without its AGGRO_CHANGED heard here
		restartAll(holderKey ~= nil and "holder" or nil)
		holderKey, holderSince = hrec.unitKey, ns.Compat.Now()
	end
	local hraw = -1
	if hrec then
		local v = hrec.rawThreat
		if type(v) == "number" and v > 0 and v < huge then hraw = v end
	end
	local holderKnown = hrec ~= nil and mobKey ~= nil
	local R, RING = ThreatDrop.RULES, ThreatDrop.RING
	local span, from, points = R.span + EPS, R.from, R.points
	for i = 1, n do
		local row = rows[i]
		local rec = row.record
		local s = series[i]
		if not s then
			s = newSeries()
			series[i] = s
		end
		if s.unitKey ~= rec.unitKey then        -- the roster moved this place to another unit
			restart(s)
			s.unitKey, s.heldAt, s.dropAt, s.dropMob = rec.unitKey, nil, nil, nil
			s.drop.at = nil
		end
		-- s.last ~= nil: the series is going on (its ring keeps only the readings from `from` up, the only ones that can
		-- be the b of a drop)
		if not row.present then
			if s.last ~= nil then restart(s) end   -- left the list: never a drop (MON-05, Q53)
		elseif row.isHolder then
			if s.last ~= nil then restart(s) end
			s.heldAt = rec.observedAt
		elseif row.stale then
			if s.last ~= nil then refuse(s, "stale") end
		elseif rec.mode ~= "values" then
			if s.last ~= nil then
				refuse(s, (rec.reason == "secret" and "secret") or (rec.mode == "state" and "state") or "gap")
			end
		elseif rec.mobKey ~= mobKey then
			if s.last ~= nil then refuse(s, "mob") end
		elseif not holderKnown then
			if s.last ~= nil then refuse(s, "holder") end
		else
			local t, p = rec.observedAt, rec.scaledPercent
			local last = s.last
			if t ~= last then
				if type(p) ~= "number" or p == huge or p == -huge then   -- Compat gives no NaN
					if last ~= nil then refuse(s, "gap") end
				elseif s.heldAt ~= nil and t - s.heldAt <= span then
					if last ~= nil then refuse(s, "holder") end   -- held the mob within the last span
				else
					if last ~= nil and t - last > span then refuse(s, "gap") end
					local peak = s.peak
					if peak >= from and peak - p >= points then
						local raw = rec.rawThreat
						if type(raw) ~= "number" or not (raw > 0 and raw < huge) then raw = -1 end
						consider(s, rec.unitKey, mobKey, t, p, raw, hraw)
					end
					s.last = t
					if p >= from then                    -- c joins the ring
						local raw = rec.rawThreat
						if type(raw) ~= "number" or not (raw > 0 and raw < huge) then raw = -1 end
						local k = s.head % RING + 1
						s.head = k
						s.at[k], s.p[k], s.raw[k], s.hraw[k] = t, p, raw, hraw
						if s.n < RING then s.n = s.n + 1 end
						if p > peak then s.peak = p end
					end
				end
			end
		end
	end
	for i = n + 1, #series do
		local s = series[i]
		if s.unitKey ~= nil then
			restart(s)
			s.unitKey, s.heldAt, s.dropAt, s.dropMob = nil, nil, nil, nil
			s.drop.at = nil
		end
	end
end

-- The last drop of `unitKey` (the table of its row, reused: read it, keep nothing), or nil.
function ThreatDrop.Last(unitKey)
	if unitKey == nil then return nil end
	for i = 1, #series do
		local s = series[i]
		if s.unitKey == unitKey and s.drop.at ~= nil then return s.drop end
	end
	return nil
end

-- The drops the Coach shows (SPEC-04 §8.5, M12.3): a drop on `mobKey` of at most `show` seconds before `now`. Both give
-- the table of the row (reused: read it at once, keep nothing) or nil.
-- Recent(unitKey, mobKey, now): the drop of that unit (D7).
function ThreatDrop.Recent(unitKey, mobKey, now)
	if unitKey == nil or mobKey == nil then return nil end
	local show = ThreatDrop.RULES.show + EPS
	for i = 1, #series do
		local s = series[i]
		local d = s.drop
		if s.unitKey == unitKey and d.at ~= nil and d.mobKey == mobKey and now - d.at <= show then return d end
	end
	return nil
end

-- RecentOther(exceptKey, mobKey, now, from): the most recent drop of any unit but `exceptKey` that fell from `from` %
-- or more (T9: from the Warning threshold up).
function ThreatDrop.RecentOther(exceptKey, mobKey, now, from)
	if mobKey == nil then return nil end
	local show, best = ThreatDrop.RULES.show + EPS, nil
	for i = 1, #series do
		local s = series[i]
		local d = s.drop
		if s.unitKey ~= nil and s.unitKey ~= exceptKey and d.at ~= nil and d.mobKey == mobKey and now - d.at <= show
			and d.from >= from and (best == nil or d.at > best.at) then
			best = d
		end
	end
	return best
end

-- The choice of the player, asked again. Off: the series, the last drops and the holder are forgotten; on: they start from the
-- next reading. Returns whether it changed.
function ThreatDrop.Refresh()
	local FT = ns.FeatureToggles
	if not FT then return false end
	local want = not FT.Active() or FT.IsOn("signals")   -- with `featuretoggles` off the Coach does not matter, as in v0.22.0
	if want == wanted then return false end
	wanted = want
	restartAll(nil)
	forgetDrops()
	holderKey, holderSince, curMob = nil, nil, nil
	return true
end

local handlers = {
	THREAT_UPDATED = function() ThreatDrop.Update() end,
	AGGRO_CHANGED = function(mobKey, unitKey)
		if not switchOn() then return end
		-- a new holder (or the first one known on this mob in this fight): the percentages are measured on it now
		restartAll(holderKey ~= nil and "holder" or nil)
		holderKey, holderSince = unitKey, ns.Compat.Now()
	end,
	TARGET_CHANGED = function()
		if switchOn() then restartAll("mob") end
	end,
	COMBAT_STARTED = function()
		if not switchOn() then return end
		restartAll(nil)
		forgetDrops()
		holderSince = ns.Compat.Now()
	end,
	COMBAT_ENDED = function()
		if switchOn() then restartAll(nil) end
	end,
	GROUP_CHANGED = function()
		if switchOn() then restartAll(nil) end
	end,
	DEMO_CHANGED = function()
		restartAll(nil)
		forgetDrops()
		holderKey, holderSince, curMob = nil, nil, nil
	end,
	CONFIG_LOADED = function()
		ThreatDrop.Refresh()
		restartAll(nil)
		forgetDrops()
	end,
	CONFIG_CHANGED = function(path)
		if path == "account.settings.monitor.rate" or path == "account.settings.monitor.maxUnits" then
			if switchOn() then restartAll(nil) end
			return
		end
		local FT = ns.FeatureToggles
		if FT then
			WATCH = WATCH or FT.Paths({ "signals" })
			if WATCH[path] then ThreatDrop.Refresh() end
		end
	end,
}

-- PLAYER_LOGIN (Core/Init.lua). Nothing with the developer's switch off (RS-08): no listener, no array, no section.
function ThreatDrop.Enable()
	if ThreatDrop.enabled or not inVersion() or not ns.Bus then return false end
	ThreatDrop.enabled = true
	ThreatDrop.Refresh()
	for _, event in ipairs(ThreatDrop.EVENTS) do ns.Bus.On(event, handlers[event]) end
	if ns.addon and ns.addon.AddDebugSection then ns.addon:AddDebugSection("Signals", ThreatDrop.DebugLines) end
	return true
end
if ns.OnEnable then ns.OnEnable(ThreatDrop.Enable) end

---------------------------------------------------------------------------------------------------------------------
-- /atw debug, section *Signals* (SPEC-04 §8.9; English, fixed words and numbers; never a name or a GUID)
---------------------------------------------------------------------------------------------------------------------
local function onOff(v) return v and "on" or "off" end

function ThreatDrop.DebugLines()
	local Config, R = ns.Config, ThreatDrop.RULES
	local function key(name) return onOff(Config and Config:Get("account.settings.signals." .. name) == true) end
	local refused = {}
	for _, why in ipairs(ThreatDrop.REASONS) do refused[#refused + 1] = why .. " " .. ThreatDrop.counts.refused[why] end
	local shown = {}
	for _, id in ipairs(ThreatDrop.SIGNALS) do shown[#shown + 1] = id .. " " .. ThreatDrop.shown[id] end
	local drops = ThreatDrop.counts.drops
	local age = ThreatDrop.lastAt and ("%.1f s ago"):format(ns.Compat.Now() - ThreatDrop.lastAt) or "none"
	local rows = 0
	for i = 1, #series do if series[i].unitKey ~= nil then rows = rows + 1 end end
	return {
		"switch: " .. onOff(switchOn()),
		("keys: otherMob %s, spread %s, drop %s"):format(key("otherMob"), key("spread"), key("drop")),
		("rules: points %d, from %d %%, span %.1f s, share %.2f, settle %d s, again %d s, show %d s"):format(R.points,
			R.from, R.span, R.share, R.settle, R.again, R.show),
		("drops: raw %d, scaled %d; last drop: %s"):format(drops.raw, drops.scaled, age),
		"refused: " .. table.concat(refused, ", "),
		"shown: " .. table.concat(shown, ", "),
		("rows followed: %d, updates: %d"):format(rows, ThreatDrop.updates),
	}
end

if ns.addon then ns.addon.ThreatDrop = ThreatDrop end
