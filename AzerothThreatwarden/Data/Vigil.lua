-- Vigil: the core's side of Vigilwarden, the module addon AzerothThreatwarden_Vigilwarden (M20.3, SPEC-11 §3, ADR 0031,
-- ADR 0026). Threatwarden's own. Lua 5.1, no frame, no game API.
--
-- Vigilwarden holds the comforts the player can untick in the game's AddOns list. Its views live in the module; what
-- stays here is how it joins, whether it works, the list of its parts and its section of /atw debug. The settings
-- (`account.settings.vigil.*`, Core/Config.lua), the card (UI/Settings.lua), the command (Core/Commands.lua), the strings,
-- colours and media are the core's too (VW-02).
--
-- The switch `vigilwarden` (Core/Features.lua) is the module's own: ns.MODULE_SWITCH tells Core/Init.lua's JoinModule, which
-- refuses the folder while it is off (ns.moduleState[folder] = "off"). Off, there is no view, no card, no line of /atw help
-- and no debug section; only the saved keys exist, with their defaults (SPEC-11 §3.4).
--
--   Vigil.RegisterView(view)   the module's view (UI/Vigil.lua), once: { Refresh(), Active(), DebugLines() }
--   Vigil.RegisterPoolWindow(window)   the pool alert's window (UI/PoolAlert.lua of the module, M24.6), once, for the card
--                              and /atw reset: { Unlock(), Lock(), Unlocked(), Working(), Forget(), ResetPosition() }
--   Vigil.PoolWindow()         it, or nil
--   Vigil.Module()             "loaded", "missing", "version" or "off"
--   Vigil.On()                 the switch, the view and `settings.vigil.enabled`: the module works
--   Vigil.PARTS                the parts in the order of the card: { id, switch, labelKey, needs, after }. `id` is the
--                              table of the part in `settings.vigil` ("explain", "cursor", "flash", "proximity", "rest", "click", "direction", "group", "pool"), `switch`
--                              its own switch, `labelKey` its name on the card, `needs` the switches without which it is
--                              not there, `after` the part without which it does not work. Each step from M20.4 on adds
--                              its own
--   Vigil.Available()          the parts whose switch is on, in order (a new list)
--   Vigil.PartWanted(part)     the player's setting of that part
--   Vigil.PartOn(id)           that part works: Vigil.On(), its switch and its setting (VW-08)
--
-- No Bus event of its own (SPEC-11 §13.2): the module joins before the login, so whoever needs to know asks Vigil.Module().
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local Vigil = {}
ns.Vigil, ns.modules.Vigil = Vigil, Vigil

local type, ipairs, pcall = type, ipairs, pcall

-- The folder and the title in the AddOns list are the owner's to confirm (SPEC-09 Q127): they change here, in the module's
-- folder and .toc, and nowhere else in the code.
Vigil.MODULE = "AzerothThreatwarden_Vigilwarden"
Vigil.MODULE_TITLE = "Azeroth Threatwarden: Vigilwarden"
Vigil.MODULE_API = 4      -- the version of the interface between the core and the module (Module.lua's API), one more at each
                          -- release that changes what the module uses (M21: 2, M22: 3, M24: 4)
Vigil.SWITCH = "vigilwarden"
Vigil.SETTINGS = "account.settings.vigil"
Vigil.PARTS = {
	{ id = "explain", switch = "explain", labelKey = "VIGIL_EXPLAIN" },   -- M20.4: UI/SettingsWhy.lua of the module
	{ id = "cursor", switch = "cursorthreat", labelKey = "VIGIL_CURSOR" },   -- M20.5: UI/CursorThreat.lua
	{ id = "flash", switch = "alertflash", labelKey = "VIGIL_FLASH" },   -- M20.6: UI/AlertFlash.lua
	{ id = "proximity", switch = "proximity", labelKey = "VIGIL_NEAR",   -- M21.5: UI/VigilPanel.lua
		needs = { "rangebands" } },
	{ id = "rest", switch = "restguard", labelKey = "VIGIL_REST",   -- M21.7: UI/RestGuard.lua
		needs = { "rangebands", "proximity" }, after = "proximity" },
	{ id = "click", switch = "clicktarget", labelKey = "VIGIL_CLICK",   -- M21.8: UI/VigilTarget.lua
		needs = { "rangebands", "proximity" }, after = "proximity" },
	{ id = "direction", switch = "direction", labelKey = "VIGIL_DIRECTION",   -- M22.3: UI/BehindHint.lua
		needs = { "rangebands", "proximity" }, after = "proximity" },
	{ id = "group", switch = "groupdistance", labelKey = "VIGIL_GROUP",   -- M22.4: UI/GroupRange.lua
		needs = { "rangebands" } },
	{ id = "pool", switch = "poolalert", labelKey = "VIGIL_POOL" },   -- M24.6: UI/PoolAlert.lua (data: Data/PoolWatch.lua)
}
Vigil.view = nil          -- the module's view once registered
if ns.MODULES then ns.MODULES[Vigil.MODULE] = Vigil.MODULE_API end
if ns.MODULE_SWITCH then ns.MODULE_SWITCH[Vigil.MODULE] = Vigil.SWITCH end

local function switchOn(name) return ns.Features ~= nil and ns.Features.On(name) end

-- A part is there only with its own switch and the switches it `needs`.
local function partThere(part)
	if not switchOn(part.switch) then return false end
	for _, name in ipairs(part.needs or {}) do
		if not switchOn(name) then return false end
	end
	return true
end

-- A setting of `settings.vigil`, its default when there is none.
local function wanted(path, default)
	local value = ns.Config and ns.Config:Get(Vigil.SETTINGS .. "." .. path)
	if value == nil then value = default end
	return value == true
end

-- Returns whether the view was taken: one only, a table with Refresh and Active.
function Vigil.RegisterView(view)
	if Vigil.view ~= nil or type(view) ~= "table" then return false end
	if type(view.Refresh) ~= "function" or type(view.Active) ~= "function" then return false end
	Vigil.view = view
	return true
end

-- Returns whether the window was taken: one only, a table with Unlock and Lock.
function Vigil.RegisterPoolWindow(window)
	if Vigil.poolWindow ~= nil or type(window) ~= "table" then return false end
	if type(window.Unlock) ~= "function" or type(window.Lock) ~= "function" then return false end
	Vigil.poolWindow = window
	return true
end

function Vigil.PoolWindow() return Vigil.poolWindow end

-- "off" (the switch), "loaded" (its view registered), "version" (written for another version of the interface: refused by
-- Core/Init.lua) or "missing" (unticked in the AddOns list, not installed, or failed to load).
function Vigil.Module()
	if not switchOn(Vigil.SWITCH) then return "off" end
	if Vigil.view ~= nil then return "loaded" end
	if ns.moduleState and ns.moduleState[Vigil.MODULE] == "version" then return "version" end
	return "missing"
end

function Vigil.On()
	return Vigil.Module() == "loaded" and wanted("enabled", ns.Config.VIGIL_DEFAULTS.enabled)
end

function Vigil.Available()
	local list = {}
	if not switchOn(Vigil.SWITCH) then return list end
	for _, part in ipairs(Vigil.PARTS) do
		if partThere(part) then list[#list + 1] = part end
	end
	return list
end

function Vigil.PartWanted(part)
	local defaults = ns.Config.VIGIL_DEFAULTS[part.id]
	return wanted(part.id .. ".enabled", defaults ~= nil and defaults.enabled or false)
end

function Vigil.PartOn(id)
	for _, part in ipairs(Vigil.PARTS) do
		if part.id == id then
			-- `after`: a part that works only while another one does (M21.7, M21.8)
			return Vigil.On() and partThere(part) and Vigil.PartWanted(part)
				and (part.after == nil or Vigil.PartOn(part.after))
		end
	end
	return false
end

---------------------------------------------------------------------------------------------------------------------
-- /atw debug, section *Vigilwarden* (SPEC-11 §3.7), only with the switch on: fixed words, never a name
---------------------------------------------------------------------------------------------------------------------
function Vigil.DebugLines()
	local module = Vigil.Module()
	local state = Vigil.On() and "on" or (module == "loaded" and "off (setting)" or "off (module " .. module .. ")")
	local lines = { ("Vigilwarden: %s · module %s · interface %d"):format(state, module, Vigil.MODULE_API) }
	local parts = Vigil.Available()
	if #parts == 0 then lines[2] = "parts: none in this version" end
	for _, part in ipairs(parts) do
		lines[#lines + 1] = ("part %s: %s"):format(part.id, Vigil.PartOn(part.id) and "on"
			or (Vigil.PartWanted(part) and "off" or "off (setting)"))
	end
	local view = Vigil.view
	if view and type(view.DebugLines) == "function" then
		local ok, more = pcall(view.DebugLines)
		if ok and type(more) == "table" then
			for i = 1, #more do lines[#lines + 1] = more[i] end
		end
	end
	return lines
end

-- PLAYER_LOGIN. Nothing with the switch off.
function Vigil.Enable()
	if not switchOn(Vigil.SWITCH) then return false end
	if ns.addon and ns.addon.AddDebugSection then ns.addon:AddDebugSection("Vigilwarden", Vigil.DebugLines) end
	return true
end
if ns.OnEnable then ns.OnEnable(Vigil.Enable) end

if ns.addon then ns.addon.Vigil = Vigil end
