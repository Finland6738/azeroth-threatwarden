-- Mock client, part: protected frames (M21.8, SPEC-11 §10). Threatwarden's own.
--
-- Imitates: SecureActionButtonTemplate, RegisterStateDriver / UnregisterStateDriver, SetAttribute / GetAttribute,
-- IsProtected, and what the client refuses in combat lockdown. Dump (build 70170): RegisterStateDriver,
-- UnregisterStateDriver and SecureActionButton_OnClick are in `globals` (no signature); SetAttribute, GetAttribute,
-- RegisterForClicks and IsProtected -> isProtected, isProtectedExplicitly are in SimpleFrameAPI, SimpleButtonAPI and
-- SimpleScriptRegionAPI. The template, the drivers' code and the slash commands of a macro are the client's interface
-- code, not in the dump: their behaviour here is what is known of it, not a check in the game.
--
-- The model:
--   * a frame made with the template is protected; so is every frame that a protected one is a child of or anchored to,
--     and so on up (it stops being so when the child or the anchor goes);
--   * in lockdown the addon may not show, hide, move, size, scale, re-parent or re-level a protected frame, start moving
--     it, write an attribute or a driver. The client does nothing and fires ADDON_ACTION_BLOCKED; here the call is also
--     written in Mock.secure.blocked and is an **error on record, so the test fails** unless it clears the errors;
--   * a visibility driver is the game's own code: it works in lockdown, and is looked at again on every frame, so what
--     the addon did to that frame by hand is undone.
-- No cost for the other frames: the guarded methods are put on a frame only when it becomes protected.
--
--   Mock.secure.Click(button [, "LeftButton" [, "up" or "down"]])   a click of the player: runs the macro, if the button can
--                                         be seen and takes that click; returns the lines run
--   Mock.secure.targets                   the names the player targeted, in order
--   Mock.secure.missing = true            the client has no such template: CreateFrame raises
--   Mock.combat.eventFirst = true         PLAYER_REGEN_DISABLED comes before the lockdown (what the game is expected to
--                                         do); false, the default, is the worse case: the lockdown is already there
local Mock, H = ...

local secure = { blocked = {}, targets = {}, missing = false }
Mock.secure = secure

local Widget = getmetatable(UIParent).__index
local protected = {}      -- the frames made with the template
local drivers = {}        -- frame -> { state = conditions }
local guarded = setmetatable({}, { __mode = "k" })
local asGame = 0

local function game(fn, ...)
	asGame = asGame + 1
	local ok, err = pcall(fn, ...)
	asGame = asGame - 1
	if not ok then error(err, 0) end
end

local function reaches(from, frame, seen)
	if from == frame then return true end
	if not from or seen[from] then return false end
	seen[from] = true
	if reaches(from._parent, frame, seen) then return true end
	for _, point in ipairs(from._points) do
		if reaches(point[2], frame, seen) then return true end
	end
	return false
end

local function isProtected(frame)
	for _, from in ipairs(protected) do
		if reaches(from, frame, {}) then return true end
	end
	return false
end

-- Both values of IsProtected; a plate's frame keeps the flag of 57_nameplates.lua.
function Widget:IsProtected()
	local explicit = rawget(self, "_protected") == true
	return explicit or isProtected(self), explicit
end

local function refuse(what)
	secure.blocked[#secure.blocked + 1] = what
	Mock.Fire("ADDON_ACTION_BLOCKED", H.addonName, what)
	CallErrorHandler("blocked in combat: " .. what)
end

local guard
local function guardAll(frame)
	if not frame or guarded[frame] then return end
	guard(frame)
	guardAll(frame._parent)
	for _, point in ipairs(frame._points) do guardAll(point[2]) end
end

local GUARDED = { "Show", "Hide", "SetShown", "SetPoint", "ClearAllPoints", "SetAllPoints", "SetSize", "SetWidth", "SetHeight",
	"SetScale", "SetParent", "SetFrameLevel", "SetFrameStrata", "SetAttribute", "RegisterForClicks", "StartMoving", "EnableMouse" }
function guard(frame)
	guarded[frame] = true
	for _, name in ipairs(GUARDED) do
		rawset(frame, name, function(self, ...)
			if asGame == 0 and InCombatLockdown() and isProtected(self) then
				refuse((self:GetName() or "a frame") .. ":" .. name .. "()")
				return
			end
			Widget[name](self, ...)
			if name == "SetPoint" or name == "SetAllPoints" or name == "SetParent" then
				-- what it now stands on is protected too
				for _, point in ipairs(self._points) do guardAll(point[2]) end
				guardAll(self._parent)
			end
		end)
	end
end

function Widget:SetAttribute(name, value)
	if type(name) ~= "string" then error("SetAttribute: bad argument #1 (string expected)", 2) end
	if issecretvalue(value) then error("SetAttribute: a secret value", 2) end
	local attributes = rawget(self, "_attributes")
	if not attributes then
		attributes = {}
		self._attributes = attributes
	end
	attributes[name] = value
end
function Widget:GetAttribute(name)
	local attributes = rawget(self, "_attributes")
	return attributes and attributes[name]
end
function Widget:RegisterForClicks(...) self._clicks = { ... } end

local create = CreateFrame
function CreateFrame(objectType, name, parent, template)
	if template == "SecureActionButtonTemplate" then
		if secure.missing then error("CreateFrame(): Couldn't find inherited node: " .. template, 2) end
		if InCombatLockdown() then refuse("CreateFrame(" .. template .. ")") end
	end
	local frame = create(objectType, name, parent, template)
	if template == "SecureActionButtonTemplate" then
		frame._protected = true
		protected[#protected + 1] = frame
		guardAll(frame)
	end
	return frame
end

-- "[combat] hide; show": the action of the first part whose conditions hold. Only what the tests need.
local CONDITIONS = { combat = function() return InCombatLockdown() end, nocombat = function() return not InCombatLockdown() end }
local function parse(text)
	for part in (text .. ";"):gmatch("([^;]*);") do
		local conditions, action = part:match("^%s*%[(.-)%]%s*(.-)%s*$")
		if not conditions then return part:match("^%s*(.-)%s*$") end
		local holds = true
		for word in conditions:gmatch("[^,%s]+") do
			local condition = CONDITIONS[word]
			if not condition then error("76_secure.lua: no condition [" .. word .. "]: add it", 0) end
			holds = holds and condition()
		end
		if holds then return action end
	end
	return nil
end

function secure.Resolve()
	for frame, states in pairs(drivers) do
		local answer = states.visibility and parse(states.visibility)
		if answer == "show" or answer == "hide" then game(answer == "show" and frame.Show or frame.Hide, frame) end
	end
end

local function driver(what, frame, state, conditions)
	if InCombatLockdown() then
		refuse(what)
		return
	end
	drivers[frame] = drivers[frame] or {}
	drivers[frame][state] = conditions
	if next(drivers[frame]) == nil then drivers[frame] = nil end
	secure.Resolve()
end
function RegisterStateDriver(frame, state, conditions) driver("RegisterStateDriver()", frame, state, conditions) end
function UnregisterStateDriver(frame, state) driver("UnregisterStateDriver()", frame, state, nil) end

local runOnUpdate = Mock.RunOnUpdate
function Mock.RunOnUpdate(dt)
	runOnUpdate(dt)
	if next(drivers) then secure.Resolve() end
end

local enter, leave = Mock.combat.Enter, Mock.combat.Leave
Mock.combat.eventFirst = false
function Mock.combat.Enter(...)
	local real, realToo = InCombatLockdown, C_RestrictedActions.InCombatLockdown
	if Mock.combat.eventFirst then
		InCombatLockdown = function() return false end
		C_RestrictedActions.InCombatLockdown = InCombatLockdown
	end
	enter(...)
	InCombatLockdown, C_RestrictedActions.InCombatLockdown = real, realToo
	secure.Resolve()
end
function Mock.combat.Leave()
	leave()
	secure.Resolve()
end

-- The macro commands the mock knows: "/targetexact Name". A nameplate token does nothing, as the authors of Reach say
-- of Forever (their word, not a check of ours).
local function runLine(line)
	local command, rest = line:match("^(/%S+)%s*(.*)$")
	if command ~= "/targetexact" then error("76_secure.lua: unknown macro line: " .. line, 0) end
	local name = parse(rest)
	if name and name ~= "" and not name:find("^nameplate%d+$") then secure.targets[#secure.targets + 1] = name end
end

function secure.Click(button, mouse, when)
	mouse, when = mouse or "LeftButton", when or "up"
	if not button:IsVisible() or not button:IsEnabled() then return {} end
	local takes = false
	for _, click in ipairs(button._clicks or {}) do
		if click:lower() == (mouse .. when):lower() then takes = true end
	end
	if not takes or button:GetAttribute("useOnKeyDown") ~= (when == "down") then return {} end
	local lines = {}
	if button:GetAttribute("type") == "macro" then
		for line in (button:GetAttribute("macrotext") or ""):gmatch("[^\r\n]+") do
			lines[#lines + 1] = line
			runLine(line)
		end
	end
	return lines
end
