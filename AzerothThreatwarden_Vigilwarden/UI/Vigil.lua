-- Vigil (the module's view): turns the parts of Vigilwarden on and off with their settings (M20.3, SPEC-11 §3.2). Lua 5.1.
-- Threatwarden's own.
--
-- The files after this one add their part at load: mod.view.AddPart(id, { Start(), Stop(), DebugLines() }), with the id of
-- Data/Vigil.lua's Vigil.PARTS. A part is made working (Start) only while the core says so (Vigil.PartOn: the switch of the
-- module, its own switch, `settings.vigil.enabled` and its own setting), and Stop undoes it: it unregisters its events, hides
-- its frames and reads nothing (VW-08). Neither is called twice in a row. UI/SettingsWhy.lua is the first (M20.4).
--
-- Bus: listens CONFIG_LOADED and CONFIG_CHANGED (the paths of `settings.vigil`, and the whole settings), only with the
-- module joined.
local _, mod = ...
local ns = mod and mod.ns   -- the core's private namespace (Module.lua)
if not ns then return end   -- the core refused the module: nothing of it runs

local Vigil = ns.Vigil
local Scanner = ns.ThreatScanner   -- the real one: demo mode puts an invented one in ns.ThreatScanner (Core/Demo.lua)
local type, ipairs = type, ipairs

local View = {}
local parts = {}            -- { id, part, running } in the order they were added
local enabled = false       -- PLAYER_LOGIN has come

function View.Active() return enabled and Vigil.On() end

-- Returns whether the part was taken: an id once, with Start and Stop.
function View.AddPart(id, part)
	if type(id) ~= "string" or type(part) ~= "table" then return false end
	if type(part.Start) ~= "function" or type(part.Stop) ~= "function" then return false end
	for _, entry in ipairs(parts) do if entry.id == id then return false end end
	parts[#parts + 1] = { id = id, part = part, running = false }
	return true
end

-- Reads the switches and the settings again: starts and stops the parts that changed. Returns whether the module works.
function View.Refresh()
	local moved = false
	for _, entry in ipairs(parts) do
		local want = enabled and Vigil.PartOn(entry.id)
		if want ~= entry.running then
			entry.running, moved = want, true
			if want then entry.part.Start() else entry.part.Stop() end
		end
	end
	-- The label near the cursor keeps the scanner's shared readings only while it works (M23.5, SPEC-03 §8.5, FT-10); the
	-- scanner does not listen to `vigil.enabled`, so they are asked again when a part starts or stops.
	if moved and Scanner then Scanner.SyncReaders() end
	return View.Active()
end

-- The lines of the parts for the *Vigilwarden* section of /atw debug (Data/Vigil.lua): counts and fixed words only.
function View.DebugLines()
	local lines = {}
	for _, entry in ipairs(parts) do
		local more = entry.part.DebugLines and entry.part.DebugLines()
		for _, line in ipairs(type(more) == "table" and more or {}) do lines[#lines + 1] = line end
	end
	return lines
end

if not Vigil.RegisterView(View) then return end   -- another view is there already: this one stays out
mod.view = View

ns.OnEnable(function()
	enabled = true
	View.Refresh()
end)
ns.Bus.On("CONFIG_LOADED", View.Refresh)
-- A batch of changes (Reset settings) starts and stops the parts once, at its last one (SPEC-11 §13.3).
local stale = false
ns.Bus.On("CONFIG_CHANGED", function(path)
	if type(path) == "string" and (path == "account.settings" or path:sub(1, #Vigil.SETTINGS) == Vigil.SETTINGS) then
		stale = true
	end
	if stale and not (ns.Config and ns.Config.more) then
		stale = false
		View.Refresh()
	end
end)
