-- Commands: /threatwarden and /atw (SPEC-03 §5, SPEC-09 Q1), through AceConsole. Lua 5.1, no game API.
-- Adapted from Azeroth Accord (the slash commands of Core/Init.lua), same owner, GPL-3.0 (ADR 0012).
--
-- Answers go only to the player's own chat window (AceConsole's Print), never to a channel (ADR 0001), in the active
-- language; the report of `debug` is in English (ADR 0009). A command of a part switched off in Core/Features.lua says
-- when it arrives and does nothing; `help` lists the commands that work.
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local Commands = {}
ns.Commands, ns.modules.Commands = Commands, Commands

local L = ns.L
local ipairs, type, tonumber = ipairs, type, tonumber

Commands.SLASH = { "threatwarden", "atw" }

local function say(text)
	if ns.addon then ns.addon:Print(text) end
end

-- The answer of a command that changes `char.ui`: `done` when it was saved, else why nothing changed.
local function report(ok, done)
	say(L[ok and done or "CMD_READ_ONLY"])
end

-- The answers of /atw mute by what Data/Alerts.lua says happened (SPEC-04 §1.5). "off" cannot come: the command is
-- then answered by the switch.
local MUTE_ANSWERS = {
	["muted-fight"] = "CMD_MUTED_FIGHT", ["muted-next"] = "CMD_MUTED_NEXT", unmuted = "CMD_UNMUTED",
	disabled = "CMD_ALERTS_DISABLED",
}

local function mute()
	local key = MUTE_ANSWERS[ns.Alerts.ToggleMute()]
	if key then say(L[key]) end
end

-- /atw replay [n] (SPEC-05 §5.5): the latest closed recording, or the n-th of the list of the Reports window (1 = the
-- newest, the one being recorded included).
local function replay(rest)
	local list = ns.Storage.List()
	local chosen
	if rest == "" or rest == nil then
		for _, h in ipairs(list) do
			if not h.open then chosen = h break end
		end
		if not chosen then return say(L[#list > 0 and "CMD_REPLAY_RECORDING" or "CMD_REPLAY_NONE"]) end
	else
		local n = rest:match("^%d+$") and tonumber(rest)
		chosen = n and list[n]
		if not chosen then
			if #list == 0 then return say(L["CMD_REPLAY_NONE"]) end
			return say(L["CMD_REPLAY_UNKNOWN"]:format((rest:gsub("|", "||")), #list))
		end
	end
	ns.Bus.Emit("REPLAY_REQUESTED", chosen.id, nil)
end

-- /atw focus (SPEC-07 §2.6): the Monitor window with the list of the Dungeon Focus open; again, closed.
-- With the mob window on (§2.10) it opens that window, or brings it to the front.
local function mobWindowOn() return ns.MobWindow ~= nil and ns.MobWindow.Separate() end

-- The player turned the Monitor window off in the Features page (M23.4, SPEC-03 §8.5, §8.6): the commands that live in it say so.
local function monitorWindowOff()
	local W = ns.Window
	return W ~= nil and W.MonitorWanted ~= nil and not W.MonitorWanted()
end
local function saidOff()
	say(L["CMD_FEATURE_OFF"]:format(L["FEATURE_MONITOR"]))
end

local function focus()
	local MT, view = ns.MobTracker, ns.ThreatList and ns.ThreatList.view
	if MT and MT.Enabled and not MT.Enabled() then return say(L["CMD_FOCUS_OFF"]) end
	if mobWindowOn() then
		ns.MobWindow.Open()
		return
	end
	if monitorWindowOff() then return saidOff() end   -- the list is in the Monitor tab
	local window = ns.Window
	if view and view.focus and view.focus.open and view:IsVisible() then
		ns.FocusList.SetOpen(false)
		return
	end
	window:Open()
	view = ns.ThreatList and ns.ThreatList.view
	if not view or not view.focus then return end
	if not ns.FocusList.SetOpen(true) then say(L["CMD_FOCUS_NONE"]) end
end

-- /atw profile [tank|healer|dps|auto] (SPEC-07 §4.6): without a word the active profile and where it comes from; a
-- role chooses it by hand (after the fight when in combat); `auto` follows the group role again.
local PROFILE_WORDS = { tank = "tank", healer = "healer", heal = "healer", dps = "damager", damage = "damager",
	damager = "damager" }
local function profileName(id) return L["ROLE_" .. id:upper()] end

local function profile(rest)
	local P = ns.Profiles
	local word = type(rest) == "string" and rest:lower() or ""
	if word == "" then
		local active = P.Active()
		if not active then return say(L["CMD_PROFILE_NONE"]) end
		return say(L["CMD_PROFILE_ACTIVE"]:format(profileName(active), L["PROFILE_FROM_" .. P.Source():upper()]))
	end
	if word == "auto" then
		local ok, why = P.SetAuto(true)
		if not ok then return say(L[why == "read-only" and "CMD_READ_ONLY" or "SET_NOT_SAVED"]) end
		return say(L["CMD_PROFILE_AUTO"])
	end
	local id = PROFILE_WORDS[word]
	if not id then return say(L["CMD_PROFILE_UNKNOWN"]:format((rest:gsub("|", "||")))) end
	local ok, why = P.Switch(id, "manual")
	if ok then return say(L["CMD_PROFILE_SWITCHED"]:format(profileName(id))) end
	if why == "combat" or why == "demo" then return say(L["CMD_PROFILE_PENDING"]:format(profileName(id))) end
	say(L[why == "read-only" and "CMD_READ_ONLY" or "SET_NOT_SAVED"])
end

-- /atw view (SPEC-03 §7.7): as a click on the `eye` button, every part out shown until the end of the fight; with
-- nothing out, the Combat view card of Settings.
local function combatView()
	if ns.Window.ClutterTip() and ns.Clutter.Reveal() then return say(L["CMD_VIEW_SHOWN"]) end
	ns.Settings.ShowCombatView()
end

-- /atw pw [on|off] (SPEC-10 §10): turns Plateswarden on or off (without a word: the other of the two) and says what it
-- is now. The drawn plates are the module AzerothThreatwarden_Plateswarden (ADR 0026): without it the answer says how to
-- enable it and nothing is written. While another nameplate addon stops the plates, a bare /atw pw only says so.
local PLATES_ENABLED = "account.settings.plates.enabled"

local function plateswarden(rest)
	local Plates = ns.Plates
	local module = Plates.Module()
	if module == "missing" then return say(L["CMD_PW_MISSING"]:format(Plates.MODULE_TITLE)) end
	if module == "version" then return say(L["CMD_PW_VERSION"]:format(Plates.MODULE_TITLE)) end
	local word = type(rest) == "string" and rest:lower() or ""
	if word ~= "" and word ~= "on" and word ~= "off" then return say(L["CMD_PW_USAGE"]) end
	if word ~= "" or not Plates.stoppedBy then
		local on
		if word == "" then on = ns.Config:Get(PLATES_ENABLED) == false else on = word == "on" end
		local ok, why = ns.Config:Set(PLATES_ENABLED, on)
		if not ok then return say(L[why == "read-only" and "CMD_READ_ONLY" or "SET_NOT_SAVED"]) end
		if ns.Bus then ns.Bus.Emit("SETTINGS_CHANGED", PLATES_ENABLED) end
	end
	if Plates.view.Active() then return say(L["CMD_PW_ON"]) end
	if Plates.stoppedBy then return say(L["PLATES_STOPPED_BY"]:format(Plates.stoppedBy)) end
	say(L["CMD_PW_OFF"])
end

-- /atw vw [on|off|status] (SPEC-11 §3.3): turns Vigilwarden on or off (without a word: the other of the two) and says what
-- it is now; `status` writes nothing and adds a line per part of it available in this version. It is the module
-- AzerothThreatwarden_Vigilwarden (ADR 0031): without it the answer says how to enable it and nothing is written.
local function vigilwarden(rest)
	local Vigil = ns.Vigil
	local path = Vigil.SETTINGS .. ".enabled"
	local module = Vigil.Module()
	if module == "missing" then return say(L["CMD_VW_MISSING"]:format(Vigil.MODULE_TITLE)) end
	if module == "version" then return say(L["CMD_VW_VERSION"]:format(Vigil.MODULE_TITLE)) end
	local word = type(rest) == "string" and rest:lower() or ""
	if word ~= "" and word ~= "on" and word ~= "off" and word ~= "status" then return say(L["CMD_VW_USAGE"]) end
	if word ~= "status" then
		local on
		if word == "" then on = not Vigil.On() else on = word == "on" end
		local ok, why = ns.Config:Set(path, on)
		if not ok then return say(L[why == "read-only" and "CMD_READ_ONLY" or "SET_NOT_SAVED"]) end
		if ns.Bus then ns.Bus.Emit("SETTINGS_CHANGED", path) end
	end
	say(L[Vigil.On() and "CMD_VW_ON" or "CMD_VW_OFF"])
	if word ~= "status" then return end
	for _, part in ipairs(Vigil.Available()) do
		say(L["CMD_VW_PART"]:format(L[part.labelKey], L[Vigil.PartWanted(part) and "VIGIL_ON" or "VIGIL_OFF"]))
	end
end

-- In the order of `help`. `help`: the key of its line (`helpNow`: another one while it answers a key). `feature` and
-- `version`: a part of a later milestone; without it, the release that turns it on is not decided. `window`: it lives in the
-- Monitor window, so the player's switch of that window answers it as it answers `/atw demo` (M23.4).
Commands.LIST = {
	{ name = "show", help = "HELP_SHOW", run = function() ns.Window:Open() end },
	{ name = "hide", help = "HELP_HIDE", run = function() ns.Window:Close() end },
	{ name = "lock", help = "HELP_LOCK", run = function() report(ns.Window:SetLocked(true), "CMD_LOCKED") end },
	{ name = "unlock", help = "HELP_UNLOCK", run = function() report(ns.Window:SetLocked(false), "CMD_UNLOCKED") end },
	{ name = "reset", help = "HELP_RESET", run = function() report(ns.Window:Reset(), "CMD_RESET") end },
	{ name = "settings", help = "HELP_SETTINGS", run = function() ns.Window:OpenPage("settings") end },
	{ name = "about", help = "HELP_ABOUT", run = function() ns.Window:OpenPage("about") end },
	{ name = "legend", help = "HELP_LEGEND", feature = "legend", run = function() ns.Window:OpenPage("legend") end },
	{ name = "debug", help = "HELP_DEBUG", run = function() ns.Diagnostics.Show() end },
	{ name = "help", help = "HELP_HELP", run = function() Commands.Help() end },
	{ name = "demo", help = "HELP_DEMO", feature = "monitor", version = "v0.2.0", window = true,
		run = function(rest) ns.Demo.Command(rest) end },
	{ name = "mute", help = "HELP_MUTE", feature = "alerts", version = "v0.3.0", run = mute },
	{ name = "reports", help = "HELP_REPORTS", feature = "reports", version = "v0.4.0", toggle = "reports",
		run = function()
			if ns.Reports and ns.Reports.ShowPage then ns.Reports.ShowPage("recordings") end
			if ns.ReportsWindow then ns.ReportsWindow.Open() end
		end },
	{ name = "replay", help = "HELP_REPLAY", feature = "replay", also = "timeline", version = "v0.5.0", toggle = "replay",
		run = replay },
	{ name = "focus", help = "HELP_FOCUS", feature = "multitarget", also = "monitor", version = "v0.7.0", run = focus,
		helpNow = function() return mobWindowOn() and "HELP_FOCUS_WINDOW" or nil end },
	{ name = "profile", help = "HELP_PROFILE", feature = "profiles", version = "v0.8.0", run = profile },
	{ name = "view", help = "HELP_VIEW", feature = "zeroclutter", also = "monitor", version = "v0.9.0", window = true,
		run = combatView },
	{ name = "pw", help = "HELP_PW", feature = "plates", run = plateswarden },
	{ name = "vw", help = "HELP_VW", feature = "vigilwarden", run = vigilwarden },
}

local function featureOn(name) return name == nil or (ns.Features ~= nil and ns.Features.On(name)) end

-- `also`: a second switch the command needs.
local function available(c)
	return c.run ~= nil and featureOn(c.feature) and featureOn(c.also)
end

function Commands.Help()
	say(L["HELP_HEADER"])
	say("/atw - " .. L["HELP_TOGGLE"])
	for _, c in ipairs(Commands.LIST) do
		if available(c) then say("/atw " .. c.name .. " - " .. L[(c.helpNow and c.helpNow()) or c.help]) end
	end
end

-- `input`: what follows /atw. The first word counts, in any case; no word shows or hides the window. The second word
-- is passed to the command (`demo stop`).
function Commands.Run(input)
	local word, rest = "", ""
	if type(input) == "string" then word, rest = input:match("^%s*(%S*)%s*(%S*)") end
	local name = word:lower()
	if name == "" then
		ns.Window:Toggle()
		return
	end
	for _, c in ipairs(Commands.LIST) do
		if c.name == name then
			if available(c) then
				if c.window and monitorWindowOff() then return saidOff() end
				-- a function of the Reports family turned off in the Features page (M23.4b): named, or what it needs
				local off = c.toggle and ns.ReportGates and ns.ReportGates.PlayerOff(c.toggle)
				if off then return say(L["CMD_FEATURE_OFF"]:format(L[ns.FeatureToggles.Get(off).labelKey])) end
				return c.run(rest)
			end
			return say(c.version and L["CMD_LATER"]:format(c.version) or L["CMD_LATER_UNSET"])
		end
	end
	say(L["CMD_UNKNOWN"]:format((word:gsub("|", "||"))))   -- no colour or link codes from what was typed
end

-- ADDON_LOADED (Core/Init.lua).
function Commands.Register()
	if not ns.addon then return end
	for _, slash in ipairs(Commands.SLASH) do ns.addon:RegisterChatCommand(slash, Commands.Run) end
end

-- The key of Bindings.xml (SPEC-04 §1.5, ARC-04): it does and answers as /atw mute, "This arrives in v0.3.0." with the
-- switch off. The names the game shows in its key bindings are needed before ADDON_LOADED, so they follow the language
-- of the client (SPEC-01 §10).
function AzerothThreatwarden_ToggleMute()
	Commands.Run("mute")
end
_G.BINDING_HEADER_AZEROTHTHREATWARDEN = L["ADDON_TITLE"]
_G.BINDING_NAME_AZEROTHTHREATWARDEN_MUTE = L["BINDING_MUTE"]

if ns.addon then ns.addon.Commands = Commands end
