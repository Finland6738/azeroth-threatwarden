-- Mock client, part 1: what ties the mock client of azeroth-kit to this addon's tests (M28.3). Threatwarden's own; what
-- lives through Mock.Reload and the helpers of the chat lines come from Azeroth Accord (Tests/mock/00_kit.lua and our old
-- 00_core.lua), same owner, GPL-3.0.
--
-- The harness built the kit's client just before this file, in `Mock` and in the game's globals
-- (AzerothThreatwarden/Libs/AzerothKit/Mock, its facts in docs/client-facts.md there): the Lua of the client, clock,
-- timers, frames, textures, fonts, controls, animations, input. The files of this folder add the parts of the game that
-- this addon needs and the kit does not have, and take the kit's place where our tests ask for more (each says why).
--
-- The addon runs in the plain globals, where a missing name is nil as in the game, not in the kit's strict environment
-- (Mock.env). The tables of the client that the kit makes (C_Timer, Enum, string, ...) and the widgets stay strict;
-- Core/Compat.lua asks under pcall, so what it does without is still nil for it.
--
-- Dump (../WoW-Addons/docs/api.json, build 70170, `globals`): issecure, issecurevariable, hooksecurefunc.
--
-- Every file of this folder is a chunk run with `(Mock, H)`: `H` is the harness (Tests/lib/harness.lua). The "world"
-- (clock, player, units, combat, threat, errors, chat lines) is in Mock.world and lives through Mock.Reload().
local Mock, H = ...
local W = Mock.world

Mock.addonName = H.addonName   -- who a blocked call is blamed on

-- Errors and the lines of print are those of the world.
W.errors = W.errors or {}
Mock.errors = W.errors
W.output = W.output or {}
Mock.output = W.output

-- Runs fn(...) as the client runs the function of an addon: an error is written down, not raised. Returns ok, results.
Mock.safecall = Mock.Run

-- Real (CPU) seconds, for the performance budgets of the tests; the clock of the game is simulated.
function Mock.RealClock() return H.os.clock() end

-- What the client does not have and a test may want (facts E3 and E10 of the kit: no math.randomseed, no debug).
Mock.debug, Mock.Seed = H.debug, H.randomseed

-- Mock.Remove takes a name out of the game. The parts of the kit and of this folder call these three by their global
-- names, so they go on finding them there: the addon, and every other file, finds nothing.
local KIT_READS = { issecretvalue = true, canaccessvalue = true, issecrettable = true }
local remove, kept = Mock.Remove, {}
function Mock.Remove(path)
	if KIT_READS[path] and rawget(_G, path) then
		kept[path] = rawget(_G, path)
		setmetatable(_G, { __index = function(_, key)
			local fn = kept[key]
			local source = fn and H.debug.getinfo(2, "S").source
			if source and (source:find("^@Mock/") or source:find("^@?Tests/mock/")) then return fn end
		end })
	end
	return remove(path)
end

-- The same value, without asking it anything: `rawequal` of the game refuses a secret (fact S9), a test may ask.
Mock.Same = H.rawequal

function Mock.Strip(text)
	return (tostring(text):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("||", "|"))
end

-- The lines printed so far without colour codes, joined by new lines.
function Mock.PlainOutput()
	local lines = {}
	for i, line in ipairs(W.output) do lines[i] = Mock.Strip(line) end
	return table.concat(lines, "\n")
end

-- Every wrapper that hooksecurefunc installs is in Mock.secureHooks: a test can tell a field it changed from a function of
-- the game that the addon replaced.
Mock.secureHooks = setmetatable({}, { __mode = "k" })
local hook = hooksecurefunc
function hooksecurefunc(a, b, c)
	local holder, name = _G, a
	if type(a) == "table" then holder, name = a, b end
	hook(a, b, c)
	Mock.secureHooks[rawget(holder, name)] = true
end

function issecure() return true end
function issecurevariable() return true end

-- The clock ---------------------------------------------------------------------------------------------------------
-- A new client of the kit starts at GetTime() == 1000 on 2026-01-01. Ours goes on from the clock of the world (the
-- harness writes W.now at a logout), and a date moved with Mock.SetServerTime stays moved.
if W.now then Mock.StepClock(W.now - GetTime()) end

local setServerTime = Mock.SetServerTime
function Mock.SetServerTime(epoch)
	W.dateOffset = epoch - GetTime()
	setServerTime(epoch)
end
if W.dateOffset then setServerTime(W.dateOffset + GetTime()) end

-- The work clock, asked for by a test (`before_boot(function(M) M.WorkClock() end)`), kept through /reload: debugprofilestop
-- also counts the work done, 200 000 instructions as T.instructions counts them for 1 ms, so that a build in slices
-- (AzerothLib-Jobs-1.0) is cut by its work, in the same places at every run. It reads the count of Tests/lib/harness.lua
-- and adds nothing to it. The time of the mock stays in it, so that it also rises between two frames with no work (a
-- clock that stands is not believed).
local function workClock()
	H.countWork()
	debugprofilestop = function() return Mock.Now() / 1000 + H.work() / 200000 end
end

function Mock.WorkClock()
	W.workClock = true
	workClock()
end

if W.workClock then workClock() end

-- Events ------------------------------------------------------------------------------------------------------------
-- When Python found the dump, the harness gives the events of the client of Forever: those and no other, as the game
-- ("Attempt to register unknown event"). Without the dump any name is taken. The kit knows only those of the interfaces
-- it serves.
local ui = Mock.ui
local validEvents = H.validEvents
Mock.validEvents = validEvents
local fire = Mock.Fire

if validEvents then
	for name in pairs(validEvents) do Mock.KnowEvent(name) end
	function Mock.Fire(event, ...)
		if not validEvents[event] then
			error('Mock.Fire: "' .. tostring(event) .. '" is not an event of the Forever client (dump)', 2)
		end
		return fire(event, ...)
	end
else
	function Mock.Fire(event, ...)
		Mock.KnowEvent(event)
		return fire(event, ...)
	end
end

for _, method in ipairs({ "RegisterEvent", "RegisterUnitEvent" }) do
	local register = ui.Frame.methods[method]
	ui.Frame.methods[method] = function(self, event, ...)
		if type(event) == "string" then
			if not validEvents then
				Mock.KnowEvent(event)
			elseif not validEvents[event] then
				error("Frame:" .. method .. '(): Attempt to register unknown event "' .. event .. '"', 2)
			end
		end
		return register(self, event, ...)
	end
end

-- A frame registered for all events hears each one fired, as in the client; one it registered by name too, once.
local all = setmetatable({}, { __mode = "k" })   -- frame -> the order it registered in
local registered, fireNamed = 0, Mock.Fire
function ui.Frame.methods.RegisterAllEvents(self)
	ui.rec(self, "RegisterAllEvents")
	registered = registered + 1
	all[self] = all[self] or registered
end
local unregisterAll, isRegistered = ui.Frame.methods.UnregisterAllEvents, ui.Frame.methods.IsEventRegistered
function ui.Frame.methods.UnregisterAllEvents(self)
	unregisterAll(self)
	all[self] = nil
end
function ui.Frame.methods.IsEventRegistered(self, event) return all[self] ~= nil or isRegistered(self, event) end
function Mock.Fire(event, ...)
	fireNamed(event, ...)
	if not next(all) then return end
	local heard = {}
	for frame in pairs(all) do
		if ui.records[frame].events[event] == nil then heard[#heard + 1] = frame end
	end
	table.sort(heard, function(a, b) return all[a] < all[b] end)
	for _, frame in ipairs(heard) do ui.run(frame, "OnEvent", event, ...) end
end

-- A timer that is over lets its callback go, as in the client. The kit keeps a record of every handle it made, weak by the
-- handle, but each record holds its own handle, so in Lua 5.1 none ever goes, nor what its callback captured: a long
-- scenario grows with every fight (asked of the kit, M28).
do
	local function upvalue(fn, wanted)
		local i = 1
		while true do
			local name, value = H.debug.getupvalue(fn, i)
			if name == wanted then return value end
			assert(name, "the kit's timers have changed: no upvalue " .. wanted)
			i = i + 1
		end
	end
	local records = upvalue(upvalue(C_Timer.NewTimer, "handle"), "timerOf")
	local pending = {}
	for _, name in ipairs({ "NewTimer", "NewTicker" }) do
		local make = C_Timer[name]
		C_Timer[name] = function(...)
			local handle = make(...)
			pending[#pending + 1] = records[handle]
			return handle
		end
	end
	Mock.OnFrame(function()   -- after the kit's, which ran those that were due
		for i = #pending, 1, -1 do
			local timer = pending[i]
			if timer.done or timer.cancelled then
				timer.callback = nil
				table.remove(pending, i)
			end
		end
	end)
end
