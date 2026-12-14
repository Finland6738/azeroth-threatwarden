-- Direction: whether an enemy near its estimated aggro radius is behind the player's CAMERA (SPEC-11 §11, M22.3, issue
-- #207; ADR 0003, 0031). Threatwarden's own. Lua 5.1, no frame, no OnUpdate, no game event, no name, GUID or saved data.
-- Behind the `direction` switch, which works only with the proximity (Features.Direction). What is shown is Vigilwarden's
-- (UI/BehindHint.lua).
--
-- One side only, and a hypothesis: the game does not let an addon measure where a nameplate is on the screen, so there is
-- no left, right or ahead (§11.1); it answers yes or no to *is this plate behind the camera*
-- (Compat.Plates.BehindCamera), and *it may come from there* is all that can be said. Nothing here measures a plate or asks
-- where anything is (DR-01). No arc is never a promise (DR-04): an answer that is secret, nil, failing or missing gives no
-- arc, and only what was answered *yes* gives one (DR-05).
--
--   Direction.Want(id, on)   a consumer turns the work on or off; with none there is no listener, tick or question
--   Direction.State()        "may", "careful" or nil (no arc)
--   Direction.Of(unit)       true, false, or nil and why, a question of its own (the tooltip of a row); two nils while the
--                            hint does not work
--
-- The work: a tick of RATE steps a second that lives only with a consumer and a row in "may" or "careful" (or an arc still
-- on). It walks Proximity.Rows(), already worst first, and asks until the first yes, whose state is the arc's; at most ASK
-- questions a step. The arc appears, and gets worse, at once; it goes, or gets milder, after CLEAR equal steps (a mob on
-- the edge does not flicker). Only while the proximity reads, never in combat, as a ghost or in the demo (DR-06): it goes
-- at once then.
--
-- The game's event for the camera is not registered: the step reads everything again, so a lost event leaves no false arc.
--
-- Bus: listens PROXIMITY_UPDATED, COMBAT_STARTED, DEMO_CHANGED, only with a consumer. Emits VIGIL_BEHIND_CHANGED(state),
-- only on a change. What the client answers is [probe P20].
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local Direction = {}
ns.Direction, ns.modules.Direction = Direction, Direction

local Compat = ns.Compat
local Unit = Compat.Unit
local type, pairs, next = type, pairs, next

Direction.RATE = 5        -- steps a second
Direction.ASK = 12        -- questions in one step
Direction.CLEAR = 2       -- equal steps before the arc goes or gets milder
Direction.TICK = "direction"
Direction.UNREAD = { "secret", "nil", "error", "missing", "no-unit" }

Direction.consumers = {}  -- id -> true
Direction.stats = { asked = 0, yes = 0, no = 0, unread = 0, secret = 0, ["nil"] = 0, error = 0, missing = 0,
	["no-unit"] = 0 }
local stats = Direction.stats

local RANK = { careful = 1, may = 2 }
local NONE = "none"       -- no arc, as a candidate of the hold

local state = nil         -- what the arc says
local candidate = false   -- the milder state seen at the last steps, false for none
local repeated = 0
local listening = false
local ticking = false

local function switchOn() return ns.Features ~= nil and ns.Features.Direction() end

-- Whether there is something to work on: a consumer, the proximity reading, no ghost, no demo. Every change of these
-- comes with a Bus event.
local function reading()
	if next(Direction.consumers) == nil then return false end
	local Proximity, Demo = ns.Proximity, ns.Demo
	if not Proximity or Proximity.Reason() ~= nil or Proximity.AsGhost() then return false end
	return not (Demo and Demo.IsActive())
end

-- The player's own flag may come before COMBAT_STARTED (as in Data/Proximity.lua). It may also come and go with no
-- event at all: it silences the arc without stopping the tick.
local function fighting() return Unit.AffectingCombat("player") == true end

local function set(value)
	candidate, repeated = false, 0
	if value == state then return end
	state = value
	if ns.Bus then ns.Bus.Emit("VIGIL_BEHIND_CHANGED", state) end
end

-- Takes the state found by a step: a worse one at once, a milder one (or none) after CLEAR steps that say the same.
local function settle(found)
	local new, old = RANK[found] or 0, RANK[state] or 0
	if new >= old then
		candidate, repeated = false, 0
		if new > old then set(found) end
		return
	end
	local word = found or NONE
	if candidate ~= word then candidate, repeated = word, 0 end
	repeated = repeated + 1
	if repeated >= Direction.CLEAR then set(found) end
end

local function ask(unit)
	local behind, why = Compat.Plates.BehindCamera(unit)
	stats.asked = stats.asked + 1
	if behind == true then
		stats.yes = stats.yes + 1
	elseif behind == false then
		stats.no = stats.no + 1
	else
		stats.unread = stats.unread + 1
		if stats[why] then stats[why] = stats[why] + 1 end
	end
	return behind, why
end

local function stop()
	if not ticking then return end
	ticking = false
	ns.Scheduler.Stop(Direction.TICK)
end

-- Whether some row is in "may" or "careful": the first of the rows is the worst.
local function near()
	local rows, count = ns.Proximity.Rows()
	return count > 0 and RANK[rows[1].state] ~= nil
end

function Direction.Step()
	if not reading() then
		stop()
		set(nil)
		return false
	end
	if fighting() then
		set(nil)
		return true
	end
	local rows, count = ns.Proximity.Rows()
	local found = nil
	local last = count < Direction.ASK and count or Direction.ASK
	for k = 1, last do
		local row = rows[k]
		if not RANK[row.state] then break end
		if ask(row.unit) == true then
			found = row.state
			break
		end
	end
	settle(found)
	if state == nil and not near() then stop() end
	return true
end

-- The rows or the reason changed: the arc goes at once when nothing can be read; the tick starts with a near row.
local function update()
	if not reading() then
		stop()
		set(nil)
	elseif not ticking and near() then
		ticking = true
		ns.Scheduler.Start(Direction.TICK, Direction.RATE, Direction.Step)
	end
end

local function halt()
	stop()
	set(nil)
end

local BUS = { PROXIMITY_UPDATED = update, COMBAT_STARTED = halt, DEMO_CHANGED = update }

local function listen(on)
	if on == listening or not ns.Bus then return end
	listening = on
	for event, fn in pairs(BUS) do
		if on then ns.Bus.On(event, fn) else ns.Bus.Off(event, fn) end
	end
end

-- Returns whether it listens. With a switch off nothing is kept, registered or asked.
function Direction.Want(id, on)
	if type(id) ~= "string" or Compat.IsSecret(id) then return false end
	if on and not switchOn() then return false end
	Direction.consumers[id] = on and true or nil
	if next(Direction.consumers) == nil then
		listen(false)
		halt()
		return false
	end
	listen(true)
	update()
	return true
end

function Direction.State() return state end

function Direction.Of(unit)
	if not reading() or fighting() then return nil, nil end
	return ask(unit)
end

---------------------------------------------------------------------------------------------------------------------
-- /atw debug, section *Direction*: counts and fixed words, never a token
---------------------------------------------------------------------------------------------------------------------
function Direction.DebugLines()
	local reasons = {}
	for _, word in ipairs(Direction.UNREAD) do
		if stats[word] > 0 then reasons[#reasons + 1] = word .. " " .. stats[word] end
	end
	local offscreen = Compat.Plates.Offscreen()
	return {
		("Direction: %s · behind %s · asked %d · yes %d · no %d · unread %d%s · offscreen plates %s"):format(
			next(Direction.consumers) and "on" or "off", state or "no arc", stats.asked, stats.yes, stats.no, stats.unread,
			#reasons > 0 and " (" .. table.concat(reasons, ", ") .. ")" or "",
			offscreen == true and "on" or (offscreen == false and "off" or "unknown")),
	}
end

-- PLAYER_LOGIN. Nothing with a switch off.
function Direction.Enable()
	if not switchOn() then return false end
	if ns.addon and ns.addon.AddDebugSection then ns.addon:AddDebugSection("Direction", Direction.DebugLines) end
	return true
end
if ns.OnEnable then ns.OnEnable(Direction.Enable) end

if ns.addon then ns.addon.Direction = Direction end
