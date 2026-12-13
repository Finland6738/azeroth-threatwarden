-- VigilTarget (the module's part *click*): a click on a row of the proximity panel targets that mob (M21.8, SPEC-11 §10,
-- CK-01-CK-08, issue #213). Lua 5.1. Threatwarden's own.
--
-- One protected button a row, at most Proximity.ROWS, made and written only by Compat.Secure (Core/Compat.lua says what a
-- click runs and why it goes by name). The addon's first protected frames, so they stay apart from everything else: they are
-- children of UIParent, anchored to UIParent with the panel's own numbers (Panel.RowPlace) and never to the panel, which
-- would become protected with all it holds. In combat the game itself hides them; nothing of them is written then, and what
-- changed meanwhile is written at COMBAT_ENDED.
--
-- The panel calls Sync after everything that changes it: a button is there only over a row that can be seen and that has
-- a name the macro can use, and it targets the mob written in that row. It works while the part is on (Vigil.PartOn: the
-- switches `vigilwarden`, `clicktarget`, `rangebands` and `proximity`, `settings.vigil.enabled`, `.click.enabled` and the
-- proximity setting, the part it comes after).
--
-- What a click cannot do is said in the tooltip of the row and on the card: with several mobs of one name the game may pick
-- another one (SPEC-09 Q153). Nothing is automatic: one click of the player, one target.
--
-- Bus: listens COMBAT_ENDED, only while a change refused in combat waits.
local _, mod = ...
local ns = mod and mod.ns
if not ns then return end

local Proximity, Compat, L = ns.Proximity, ns.Compat, ns.L
local Secure, Panel = Compat.Secure, mod.panel

local Target = {}
Target.ABOVE = 5            -- frame levels over its row
local running = false
local waiting = false       -- a change the lockdown refused
local refused = nil         -- why no button can be made on this client
local buttons = {}          -- row -> button: .who (its mob), .on (shown), .left .top .scale .level (its place)
Target.buttons = buttons

Target.stats = { made = 0, written = 0, locked = 0 }
local stats = Target.stats

-- Notes a refusal of the lockdown; returns whether the change was made.
local function done(ok, why)
	if why == "combat" then
		waiting = true
		stats.locked = stats.locked + 1
	end
	return ok
end

local function make(i)
	if refused then return nil end
	local button, why = Secure.TargetButton()
	if not button then
		done(false, why)
		if why ~= "combat" then refused = why end
		return nil
	end
	-- the button has the pointer instead of the row
	button:SetScript("OnEnter", function() Panel.EnterRow(i) end)
	button:SetScript("OnLeave", function() Panel.LeaveRow(i) end)
	buttons[i] = button
	stats.made = stats.made + 1
	return button
end

local function clear(button)
	if button.on and done(Secure.Show(button, false)) then button.on = false end
	if button.who and done(Secure.SetTarget(button, nil)) then button.who = nil end
end

-- The button over row `i`, for the mob called `name`. Returns false when it cannot be right: then it must not be there.
local function cover(button, i, name)
	if button.who ~= name then
		if not done(Secure.SetTarget(button, name)) then return false end
		button.who = name
		stats.written = stats.written + 1
	end
	local left, top, width, height, scale, level = Panel.RowPlace(i)
	if button.left ~= left or button.top ~= top or button.scale ~= scale or button.level ~= level then
		if not done(Secure.Place(button, left, top, width, height, scale, level + Target.ABOVE)) then return false end
		button.left, button.top, button.scale, button.level = left, top, scale, level
	end
	if not button.on then
		if not done(Secure.Show(button, true)) then return false end
		button.on = true
	end
	return true
end

-- Makes the buttons what the panel is now. Nothing is written that did not change.
function Target.Sync()
	local before = waiting
	waiting = false
	local rows = running and Panel.Rows() or 0
	for i = 1, Proximity.ROWS do
		local name = i <= rows and Panel.RowName(i) or nil
		if name and not Secure.TargetMacro(name) then name = nil end
		local button = buttons[i] or (name and make(i))
		if button and not (name and cover(button, i, name)) then clear(button) end
	end
	if waiting ~= before then
		if waiting then ns.Bus.On("COMBAT_ENDED", Target.Sync) else ns.Bus.Off("COMBAT_ENDED", Target.Sync) end
	end
end

-- The last line of a row's tooltip (Panel.TipLines): what a click does, or that there is none; nil with the part off or
-- on a client without such buttons. `name`: the readable name of the row's mob, or nil.
function Target.TipLine(name)
	if not running or refused then return nil end
	return Secure.TargetMacro(name) and L.VIGIL_TIP_CLICK or L.VIGIL_TIP_NO_CLICK
end

function Target.Start()
	if running then return end
	running = true
	Compat.After(0, Target.Sync)   -- never inside the frame that changed the setting (SPEC-11 §13.3)
end

function Target.Stop()
	if not running then return end
	running = false
	Target.Sync()
end

-- Words and counts only (SPEC-11 §3.7).
function Target.DebugLines()
	local on = 0
	for i = 1, Proximity.ROWS do if buttons[i] and buttons[i].on then on = on + 1 end end
	return { ("click to target: %s, %d buttons, %d shown, %d targets written, refused by lockdown %d%s"):format(
		refused and ("not possible (" .. refused .. ")") or "possible", stats.made, on, stats.written, stats.locked,
		waiting and ", waiting for the end of the fight" or "") }
end

mod.target = Target
mod.view.AddPart("click", Target)
