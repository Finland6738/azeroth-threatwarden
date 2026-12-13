-- RestGuard (the module's part *rest*): while the player is away from the keyboard or stands still, the proximity is
-- stricter (M21.7, SPEC-11 §8, RG-01-RG-05, issue #209). Lua 5.1. Threatwarden's own.
--
-- The decision is the core's (Data/Proximity.lua: who is away or still, and *careful* counted as *may*, never in combat, as
-- a ghost or, unless chosen, in a resting place): this part only arms it (Proximity.SetGuard) and gives what the guard
-- adds, the sound and the flash. It works while the part is on (Vigil.PartOn: the switches `vigilwarden`, `restguard`,
-- `rangebands` and `proximity`, `settings.vigil.enabled`, `.rest.enabled` and the proximity setting, the part it comes
-- after).
--
-- The sound, only with `settings.vigil.proximity.sound` on and never muted: while at least one mob is in *May pull*, one
-- now and one every Proximity.REST.sound seconds, on a tick of its own (1 a second) that lives only then; the panel does
-- not ring for a mob entering *May pull* meanwhile. The flash, only with the player's flash on (part *flash*) and not
-- muted: once when a mob enters *May pull* with the guard on, or the guard turns on with a mob already there, through
-- Flash.Try, whose cooldown is shared with the alerts (RG-05).
--
-- Bus: listens PROXIMITY_UPDATED, COMBAT_STARTED, PLATE_REMOVED, only while the part works.
local _, mod = ...
local ns = mod and mod.ns
if not ns then return end

local Proximity, Alerts, Compat = ns.Proximity, ns.Alerts, ns.Compat
local pairs = pairs

local Rest = {}
Rest.TICK = "vigil.rest"
Rest.RATE = 1          -- ticks a second
local EPSILON = 1e-9

local running = false
local ticking = false
local lastRing = -math.huge
local entered = {}     -- unit -> the update in which it was last seen in May pull with the guard on
local update = 0       -- the updates counted while the guard is on

Rest.stats = { sounds = 0, flashes = 0 }
local stats = Rest.stats

local function soundOn()
	local value = ns.Config and ns.Config:Get("account.settings.vigil.proximity.sound")
	return value == true and not Alerts.IsMuted()
end

local function stopTick()
	if not ticking then return end
	ticking = false
	ns.Scheduler.Stop(Rest.TICK)
end

local function quiet()
	stopTick()
	for unit in pairs(entered) do entered[unit] = nil end
end

-- Whether some mob is in May pull with the guard on now; also whether one of them entered it since the last update.
local function mobs()
	local rows, count = Proximity.Rows()
	update = update + 1
	local any, fresh = false, false
	for k = 1, count do
		local row = rows[k]
		if row.state == "may" then
			any = true
			if entered[row.unit] ~= update - 1 then fresh = true end
			entered[row.unit] = update
		end
	end
	return any, fresh
end

local function ring()
	if not soundOn() then return end
	local now = Compat.Now()
	if now - lastRing < Proximity.REST.sound - EPSILON then return end
	if mod.panel and mod.panel.Chime() then
		lastRing = now
		stats.sounds = stats.sounds + 1
	end
end

local function tick()
	if not (running and Proximity.Guard()) then
		stopTick()
		return
	end
	ring()
end

local function updated()
	if not Proximity.Guard() then
		quiet()
		return
	end
	local any, fresh = mobs()
	if fresh and not Alerts.IsMuted() and mod.flash and mod.flash.Try() then stats.flashes = stats.flashes + 1 end
	if not any then
		stopTick()
		return
	end
	if not ticking then
		ticking = true
		ns.Scheduler.Start(Rest.TICK, Rest.RATE, tick)
	end
	ring()
end

local function plateRemoved(unit)
	entered[unit] = nil   -- the token may serve another mob
end

local BUS = { PROXIMITY_UPDATED = updated, COMBAT_STARTED = quiet, PLATE_REMOVED = plateRemoved }

function Rest.Start()
	if running then return end
	running = true
	for event, fn in pairs(BUS) do ns.Bus.On(event, fn) end
	Proximity.SetGuard(true)
end

function Rest.Stop()
	if not running then return end
	running = false
	for event, fn in pairs(BUS) do ns.Bus.Off(event, fn) end
	Proximity.SetGuard(false)
	quiet()
end

-- Words and counts only (SPEC-11 §3.7).
function Rest.DebugLines()
	return { ("rest guard: %s, %d sounds, %d flashes%s"):format(Proximity.Guard() and "on" or "off", stats.sounds,
		stats.flashes, ticking and ", ringing" or "") }
end

mod.rest = Rest
mod.view.AddPart("rest", Rest)
