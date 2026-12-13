-- AlertFlash (the module's part *flash*): the game's icon flashes in the taskbar on a critical alert about the player
-- (M20.6, SPEC-11 §5, issue #209). Lua 5.1. Threatwarden's own.
--
-- It works while the part is on (Vigil.PartOn: the switches `vigilwarden` and `alertflash`, `settings.vigil.enabled` and
-- `.flash`), and only then does it listen to ALERT_RAISED (Data/Alerts.lua): an alert about oneself of the kind `aggro`,
-- `lost` or `danger` (SPEC-09 Q141), never one of the demo and never one muted (the mute covers every channel; the
-- window, visual and sound channels do not count, this is a channel of its own). At most one flash every GAP seconds,
-- whatever the kind: an alert in between is dropped, not queued. Nothing flashes on the screen, and the alert's table is
-- not kept (FL-01-FL-04).
--
-- Flash.Try() is the one place the icon is made to flash, with its one cooldown: the rest guard (UI/RestGuard.lua, RG-05)
-- goes through it too, and like an alert it flashes only while this part works.
local _, mod = ...
local ns = mod and mod.ns
if not ns then return end

local Compat = ns.Compat

local Flash = {}
Flash.GAP = 10          -- seconds between two flashes
Flash.BRIEFLY = false   -- the game's default: by its name, it flashes until the player comes back [to be tried in game]
Flash.KINDS = { aggro = true, lost = true, danger = true }
local EPSILON = 1e-9

local listening = false
local lastAt = -math.huge

Flash.stats = { done = 0, held = 0, failed = 0 }

-- Flashes unless the part is off or the last flash was under GAP seconds ago; true when the icon flashed. Whoever calls
-- it decides whether the alerts are muted.
function Flash.Try()
	if not listening then return false end
	local now = Compat.Now()
	if now - lastAt < Flash.GAP - EPSILON then
		Flash.stats.held = Flash.stats.held + 1
		return false
	end
	if Compat.FlashClient(Flash.BRIEFLY) then
		lastAt = now
		Flash.stats.done = Flash.stats.done + 1
		return true
	end
	Flash.stats.failed = Flash.stats.failed + 1
	return false
end

local function onAlert(alert)
	if alert.subject ~= "self" or not Flash.KINDS[alert.kind] or alert.demo or alert.muted then return end
	Flash.Try()
end

function Flash.Start()
	if listening then return end
	listening = true
	ns.Bus.On("ALERT_RAISED", onAlert)
end

function Flash.Stop()
	if not listening then return end
	listening = false
	ns.Bus.Off("ALERT_RAISED", onAlert)
end

-- Counts only (SPEC-11 §3.7).
function Flash.DebugLines()
	local state = Compat.ApiState("ui.FlashClientIcon") == Compat.MISSING and "missing" or "available"
	local s = Flash.stats
	return { ("flash: ui.FlashClientIcon %s, %d done, %d held by the cooldown, %d failed"):format(state, s.done, s.held,
		s.failed) }
end

mod.flash = Flash
mod.view.AddPart("flash", Flash)
