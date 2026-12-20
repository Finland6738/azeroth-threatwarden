-- PoolWatch: hits of one magic school that follow one another closely, read as a HYPOTHESIS that the player stands in a
-- damaging ground pool (M24.5, SPEC-12 §2; ADR 0003; SPEC-09 Q156). Threatwarden's own. Lua 5.1, no frame, nothing saved.
-- The window is Vigilwarden's (M24.6).
--
-- The game never says what hit the player or where a pool is, and the amount of a hit is always secret. This file knows
-- only the kind and the school of each hit, so it claims nothing else: no spell, no caster, no place to go, and never
-- the DANGER state. No alert is not a guarantee.
--
--   PoolWatch.Want(id, on)   a consumer (the part "alert" of the module) asks for the alert or lets it go; refused with
--                            the switch off (Features.PoolAlert). The game events are registered only while a consumer
--                            asks, the player's setting and Vigilwarden are on, the client has the event and the demo
--                            is not running
--   PoolWatch.Listening()    whether they are registered now
--   PoolWatch.Step()         the tick's function (tests)
--   PoolWatch.Reason()       why it cannot work, for the card: "client" (no event for one unit), or nil
--   PoolWatch.Hit(kind, schoolMask, now)   the calculation, testable alone; true when a new hit was counted. The other
--                            arguments of the game's event never come in here
--   PoolWatch.State()        "up", "calm" or nil; the school word of the alert (nil without one); its hits in a row
--   PoolWatch.Unread()       how many hits in a row could not be read (the card says it from UNREAD on, PW-04)
--
-- What counts (PW-03): the kind "WOUND" with a readable school that has no physical bit. A secret, nil or strange
-- argument is no hit (PW-04). Seven runs, one per school and "mixed" for a mask of several. The alert rises with the
-- HITS-th hit of one run, each at most GAP after the one before (PW-05); two within SAME are one. It ends GAP after its
-- last hit: the next run still alive takes its place, else "calm" for CALM seconds, then nothing (PW-06). A counted hit
-- while calm, or in the last GAP before it, takes the window away: "no new hit" would be false.
--
-- A run without a pause is more likely a poison, a curse or a mob's own periodic spell than a pool, or a warning the
-- player has already had (SPEC-12 §2.3, SPEC-09 Q160): LIMIT seconds after the alert of a run rose, with the hits still
-- coming, the window goes (not "hits stopped": they have not) and that school raises no alert again until a pause longer
-- than GAP in its hits. Another school may still raise it. Nothing else tells the two apart: the game gives no source,
-- and whether the player has moved says nothing (standing in a large pool while running is a pool).
--
-- It always ends: the tick runs under pcall (an error ends the alert, never the tick), is started again when the
-- Scheduler no longer has it, and a timer of its own (WATCH) does the same check, so that no state waits for one
-- timer, one event or one frame to come.
--
-- Bus: emits POOL_ALERT_CHANGED(state, school, hits) on the frame after a change of state or a counted hit of the school
-- shown while up (State() changes at once); `hits` is at most MARKS (State() gives the true count). With nothing:
-- (nil, nil, 0). A reset (death, a change of world, the part off) is told at once. Listens, with a
-- consumer only: CONFIG_CHANGED, DEMO_CHANGED, ENTERING_WORLD. Game events, while listening only: UNIT_COMBAT of the
-- player (Compat.UnitEvent) and PLAYER_DEAD. A tick `pool` of the Scheduler lives only while the window has something
-- to say.
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local PoolWatch = {}
ns.PoolWatch, ns.modules.PoolWatch = PoolWatch, PoolWatch

local Compat = ns.Compat
local Player = Compat.Player
local type, next, pairs, pcall, huge, max, tostring = type, next, pairs, pcall, math.huge, math.max, tostring

PoolWatch.EVENT = "UNIT_COMBAT"
PoolWatch.HITS = 3        -- the hits of one run that raise the alert (Q156)
PoolWatch.GAP = 2.3       -- seconds: the most between two hits of one run (Q156)
PoolWatch.SAME = 0.25     -- seconds: hits this close are one
PoolWatch.CALM = 1.5      -- seconds: "hits stopped", before the window goes
PoolWatch.MARKS = 6       -- the most hits the event of the Bus tells (six segments, then "6+")
PoolWatch.UNREAD = 20     -- hits in a row that could not be read before the card says so (PW-04)
PoolWatch.RATE = 5        -- steps a second while the window has something to say
PoolWatch.LIMIT = 8       -- seconds: an alert whose hits never pause goes away after this long (Q160)
PoolWatch.WATCH = 1       -- seconds: the check of its own timer, while the window has something to say
PoolWatch.TICK = "pool"
-- The runs, in the order of the school bits; "mixed" is a mask with several of them.
PoolWatch.SCHOOLS = { "holy", "fire", "nature", "frost", "shadow", "arcane", "mixed" }

local PHYSICAL = 1                 -- the bit of the physical school in the mask
local ALL_BITS = 127               -- every school bit: a larger mask is strange
local RUN_OF = { [2] = 1, [4] = 2, [8] = 3, [16] = 4, [32] = 5, [64] = 6 }
local MIXED = 7
local EPS = 0.001                  -- the clock has milliseconds: 2.3 s apart still counts

local SWITCH_PATHS = {             -- CONFIG_CHANGED paths that may turn the listening on or off
	["account.settings"] = true, ["account.settings.vigil"] = true, ["account.settings.vigil.enabled"] = true,
	["account.settings.vigil.pool"] = true, ["account.settings.vigil.pool.enabled"] = true,
}
local SETTING = "account.settings.vigil.pool.enabled"

PoolWatch.consumers = {}           -- id -> true
PoolWatch.stats = { hits = 0, physical = 0, other = 0, unread = 0, alerts = 0, longest = 0, school = nil,
	limited = 0, restarts = 0, errors = 0, longestUp = 0 }
local stats = PoolWatch.stats

-- The seven runs: the hits in a row, the time of the last one and the time it reached HITS. Made once.
local count, last, rose, muted = {}, {}, {}, {}
for i = 1, MIXED do count[i], last[i], rose[i], muted[i] = 0, -huge, 0, false end
local state = nil                  -- "up", "calm" or nil
local shown = 0                    -- the run of the window
local calmAt = 0
local upSince = 0                  -- when the alert on the window rose (it stays through a change of school)
local unreadRun = 0
local listening = false
local ticking = false
local watching = false             -- the timer of its own is set
local waiting = false              -- something visible waits for the next frame
local told = false                 -- the last event of the Bus said "up" or "calm"
local failed = false               -- the client did not register the event
local embedded = false
local busOn = false

local function switchOn() return ns.Features ~= nil and ns.Features.PoolAlert() end

local function settingOn() return ns.Config ~= nil and ns.Config:Get(SETTING) == true end

local function vigilOn() return ns.Vigil ~= nil and ns.Vigil.On() end

local function demoing()
	local Demo = ns.Demo
	return Demo ~= nil and Demo.IsActive ~= nil and Demo.IsActive() == true
end

---------------------------------------------------------------------------------------------------------------------
-- The alert. Inside the combat event only numbers and words change; what is visible (the event of the Bus, the tick)
-- is published on the next frame, so that a hit stays cheap and no window is ever drawn inside the event (§2.3).
---------------------------------------------------------------------------------------------------------------------
local function emit()
	local Bus = ns.Bus
	if not Bus then return end
	if state == nil then
		if not told then return end   -- nobody heard of an alert: nothing to take back
		told = false
		Bus.Emit("POOL_ALERT_CHANGED", nil, nil, 0)
		return
	end
	told = true
	local n = count[shown]
	if n > PoolWatch.MARKS then n = PoolWatch.MARKS end
	Bus.Emit("POOL_ALERT_CHANGED", state, PoolWatch.SCHOOLS[shown], n)
end

local function running() return ns.Scheduler.IsRunning(PoolWatch.TICK) end

local function stopTick()
	if not (ticking or running()) then return end
	ticking = false
	ns.Scheduler.Stop(PoolWatch.TICK)
end

-- The alert shown ends (or is taken over by another school's: then it does not): the longest time up is kept.
local function endUp(now)
	local up = now - upSince
	if up > stats.longestUp then stats.longestUp = up end
end

-- Everything forgotten: death, a change of world, the part off. Told at once: none of these is a combat event.
local function reset()
	if state == "up" then endUp(Compat.Now()) end
	for i = 1, MIXED do count[i], last[i], rose[i], muted[i] = 0, -huge, 0, false end
	unreadRun = 0
	waiting = false
	stopTick()
	state, shown = nil, 0
	emit()
end

local step, safeStep, arm   -- below: the tick's functions

-- The tick of the Scheduler: a step that fails ends the alert and never the tick (the Scheduler would drop it for good,
-- with the state left as it was).
safeStep = function()
	local ok, err = pcall(step)
	if ok then return end
	stats.errors = stats.errors + 1
	if ns.Diagnostics then ns.Diagnostics.Record("pool step failed: " .. tostring(err)) end
	pcall(reset)
end

-- The tick runs while something is shown; started again when the Scheduler has lost it.
local function ensureTick()
	if running() then
		ticking = true
		return
	end
	if ticking then stats.restarts = stats.restarts + 1 end
	ticking = ns.Scheduler.Start(PoolWatch.TICK, PoolWatch.RATE, safeStep)
end

-- The timer of its own: whatever happened to the tick, the alert is settled and the tick started again.
local function watch()
	watching = false
	if state == nil then return end
	ensureTick()
	safeStep()
	arm()
end

arm = function()
	if not watching and state ~= nil then watching = Compat.After(PoolWatch.WATCH, watch) end
end

local function publish()
	if not waiting then return end
	waiting = false
	-- a hit that came with the death: PLAYER_DEAD may have been delivered before it
	if state == "up" and Player.DeadOrGhost() == true then
		reset()
		return
	end
	if state == nil then
		stopTick()
	else
		ensureTick()
		arm()
	end
	emit()
end

-- Something visible changed: told on the next frame, once, whatever changed until then. A timer of its own and not
-- Scheduler.Frame: a warning must not wait behind the slices of a report being built.
local function changed()
	if not waiting then waiting = Compat.After(0, publish) end
end

local function show(i)
	state, shown = "up", i
	stats.alerts = stats.alerts + 1
	stats.school = PoolWatch.SCHOOLS[i]
	changed()
end

-- The end of the alert shown (the run that rose first among those still alive takes its place), or of its calm.
-- `hit`: a counted hit is what found the end. With such a hit, or one of any school in the last GAP, there is no "hits
-- stopped" to show: it would be false. A run that has been up for LIMIT seconds with its hits still coming is muted
-- (it is a periodic damage, not a pool: Q160) until a pause in its hits, and that is an end like the others, with no
-- "hits stopped" either.
local function settle(now, hit)
	if state == "up" then
		local oldest = now - PoolWatch.GAP - EPS
		if count[shown] >= PoolWatch.HITS and last[shown] >= oldest and not muted[shown]
			and now - rose[shown] < PoolWatch.LIMIT - EPS then
			return
		end
		local nextRun, recent = 0, hit
		for i = 1, MIXED do
			if count[i] > 0 and last[i] >= oldest then
				recent = true
				if count[i] >= PoolWatch.HITS and not muted[i] then
					if now - rose[i] >= PoolWatch.LIMIT - EPS then
						muted[i] = true
						stats.limited = stats.limited + 1
					elseif nextRun == 0 or rose[i] < rose[nextRun] then
						nextRun = i
					end
				end
			end
		end
		if nextRun > 0 then
			show(nextRun)
			return
		end
		endUp(now)
		if recent then state, shown = nil, 0 else state, calmAt = "calm", now end
		changed()
	elseif state == "calm" and now - calmAt >= PoolWatch.CALM - EPS then
		state, shown = nil, 0
		changed()
	end
end

step = function()
	if Player.DeadOrGhost() == true then
		reset()
		return
	end
	settle(Compat.Now())
end
PoolWatch.Step = step

---------------------------------------------------------------------------------------------------------------------
-- One hit
---------------------------------------------------------------------------------------------------------------------
local function unread()
	unreadRun = unreadRun + 1
	stats.unread = stats.unread + 1
	return false
end

-- now: seconds of the client's clock, a readable number (Compat.Now).
function PoolWatch.Hit(kind, schoolMask, now)
	stats.hits = stats.hits + 1
	if Compat.IsSecret(kind) or type(kind) ~= "string" or kind == "" then return unread() end
	if kind ~= "WOUND" then
		stats.other = stats.other + 1   -- heals, dodges, misses, resists, immunities: nothing of them counts
		return false
	end
	if Compat.IsSecret(schoolMask) or type(schoolMask) ~= "number"
		or not (schoolMask >= 1 and schoolMask <= ALL_BITS and schoolMask % 1 == 0) then
		return unread()
	end
	unreadRun = 0
	if schoolMask % 2 == PHYSICAL then
		stats.physical = stats.physical + 1
		return false
	end
	if state ~= nil then settle(now, true) end
	local i = RUN_OF[schoolMask] or MIXED
	local n, since = count[i], now - last[i]
	if n > 0 then
		if since <= PoolWatch.SAME + EPS then return false end   -- the same hit
		if since <= PoolWatch.GAP + EPS then
			n = n + 1
		else
			n = 1
			muted[i] = false                    -- a pause: the school may raise the alert again
		end
	else
		n = 1                                   -- (a run never counted is never muted)
	end
	count[i], last[i] = n, now
	if n > stats.longest then stats.longest = n end
	local need = PoolWatch.HITS
	if n == need then rose[i] = now end
	if state == "up" then
		if i == shown then changed() end
	elseif n >= need and not muted[i] then
		upSince = now
		show(i)
	elseif state == "calm" then   -- "no new hit" would be false
		state, shown = nil, 0
		changed()
	end
	return true
end

function PoolWatch.State()
	if state == nil then return nil, nil, 0 end
	return state, PoolWatch.SCHOOLS[shown], count[shown]
end

function PoolWatch.Unread() return unreadRun end

-- UNIT_COMBAT(unitTarget, event, flagText, amount, schoolMask), for the player alone (Compat.UnitEvent). The amount is
-- never looked at, nor is the flag: neither goes anywhere.
local function onCombat(unit, kind, _, _, schoolMask)
	if not listening or Compat.IsSecret(unit) or unit ~= "player" then return end
	PoolWatch.Hit(kind, schoolMask, Compat.Now())
end

local function onDead()
	if listening then reset() end
end

---------------------------------------------------------------------------------------------------------------------
-- On and off
---------------------------------------------------------------------------------------------------------------------
function PoolWatch.Reason()
	if failed or Compat.ApiState("event.Unit") ~= Compat.AVAILABLE then return "client" end
	return nil
end

function PoolWatch.Listening() return listening end

local function wanted()
	return next(PoolWatch.consumers) ~= nil and switchOn() and settingOn() and vigilOn() and not demoing()
		and PoolWatch.Reason() == nil
end

local function update()
	local on = wanted()
	if on == listening then return end
	if on then
		if not Compat.UnitEvent(PoolWatch.EVENT, "player", onCombat) then
			failed = true
			return
		end
		if not embedded then
			local AceEvent = LibStub and LibStub("AceEvent-3.0", true)
			if AceEvent then
				AceEvent:Embed(PoolWatch)
				embedded = true
			end
		end
		if embedded then pcall(PoolWatch.RegisterEvent, PoolWatch, "PLAYER_DEAD", onDead) end
		listening = true
	else
		listening = false
		Compat.UnitEvent(PoolWatch.EVENT, "player", nil)
		if embedded then pcall(PoolWatch.UnregisterEvent, PoolWatch, "PLAYER_DEAD") end
		reset()
	end
end

local function configChanged(path)
	if SWITCH_PATHS[path] then update() end
end

local function worldChanged() reset() end

local BUS = { CONFIG_CHANGED = configChanged, DEMO_CHANGED = update, ENTERING_WORLD = worldChanged }

local function listen(on)
	if on == busOn or not ns.Bus then return end
	busOn = on
	for event, fn in pairs(BUS) do
		if on then ns.Bus.On(event, fn) else ns.Bus.Off(event, fn) end
	end
end

-- Returns whether the consumer is kept. With the switch off nothing is kept, registered or read.
function PoolWatch.Want(id, on)
	if type(id) ~= "string" or Compat.IsSecret(id) then return false end
	if on and not switchOn() then return false end
	PoolWatch.consumers[id] = on and true or nil
	local any = next(PoolWatch.consumers) ~= nil
	listen(any)
	update()
	if not any then reset() end
	return on and true or false
end

---------------------------------------------------------------------------------------------------------------------
-- /atw debug, section *Pool alert*: counts and fixed words, never a name or a value
---------------------------------------------------------------------------------------------------------------------
local function status()
	if listening then return "on" end
	if PoolWatch.Reason() ~= nil then return "off (client)" end
	if not settingOn() then return "off (setting)" end
	if not vigilOn() then return "off (vigilwarden)" end
	if demoing() then return "off (demo)" end
	return "off (no consumer)"
end

-- Numbers and fixed words, never a name, a spell or a value. The second line is what tells the causes of a window that
-- stays apart after the fact: the state, how long it has been up now and at the most, the alerts ended by the limit, the
-- ticks started again, the steps that failed, and how long ago the last counted hit came.
function PoolWatch.DebugLines()
	local now = Compat.Now()
	local lastAt = nil                 -- the time of the last counted hit: the latest of the runs'
	for i = 1, MIXED do
		if last[i] > -huge and (lastAt == nil or last[i] > lastAt) then lastAt = last[i] end
	end
	local ago = lastAt and now and ("%.1f s ago"):format(max(0, now - lastAt)) or "none"
	local up = state == "up" and now and ("%.1f s"):format(max(0, now - upSince)) or "none"
	return {
		("%s · hits %d (physical %d, other kind %d, unread %d) · alerts %d · school %s · longest run %d"):format(status(),
			stats.hits, stats.physical, stats.other, stats.unread, stats.alerts, stats.school or "none", stats.longest),
		("state %s · up now %s · longest up %.1f s · limit %d s, runs cut by it %d · ticks restarted %d · steps failed %d "
			.. "· last counted hit %s"):format(state or "none", up, stats.longestUp, PoolWatch.LIMIT, stats.limited,
			stats.restarts, stats.errors, ago),
	}
end

-- PLAYER_LOGIN. Nothing with the switch off.
function PoolWatch.Enable()
	if not switchOn() then return false end
	if ns.addon and ns.addon.AddDebugSection then ns.addon:AddDebugSection("Pool alert", PoolWatch.DebugLines) end
	update()   -- a consumer that asked while the module was still loading
	return true
end
if ns.OnEnable then ns.OnEnable(PoolWatch.Enable) end

if ns.addon then ns.addon.PoolWatch = PoolWatch end
