-- Adapted from Azeroth Accord (Tests/mock/60_client.lua), same owner, GPL-3.0 (ADR 0012).
-- Mock client, part 4: the player, the client build, the chat frame and the slash commands (the addon manager is
-- 41_addons.lua).
--
-- Imitates: GetBuildInfo, GetLocale, WOW_PROJECT_ID / WOW_PROJECT_CAMELOT, IsLoggedIn, GetRealmName,
-- GetNormalizedRealmName, C_NameUtil.ReplaceSurnameSeparatorWithLinkSeparator, UpdateAddOnMemoryUsage,
-- GetAddOnMemoryUsage, GetFramerate, DEFAULT_CHAT_FRAME, SlashCmdList, hash_SlashCmdList. ReloadUI, C_UI.Reload and
-- Settings are the kit's (its domains "client" and "screens").
-- Dump (../WoW-Addons/docs/api.json; meta: version 1.60.1, build 70170, interface 16001): systems Build, Locale,
-- PlayerScript, ConnectionScript, PerformanceScript, Client. GetBuildInfo has six returns there, the kit's four. WOW_PROJECT_ID
-- and WOW_PROJECT_CAMELOT are not in the dump and their value is P1 of the probe: the addon uses the constants, never a
-- number. DEFAULT_CHAT_FRAME, SlashCmdList and hash_SlashCmdList are the client's interface code.
--
-- Mock.player (kept across Mock.Reload): name, realm, guid, class ("WARRIOR"), level, role, ranged, locale, loggedIn,
-- addonMemory (KB; false: the client has no figure). Mock.player is also the unit "player" (50_units.lua).
-- A setup imitating another client assigns the globals: WOW_PROJECT_ID = 1, or WOW_PROJECT_ID = nil and
-- Mock.client.interface = 120000.
local Mock = ...
local W = Mock.world

Mock.Use("client", "screens")
-- The pages added to the window of options, { name =, frame =, category = }.
Mock.settingsCategories = Mock.categories

W.player = W.player or {
	key = "player", name = "Testchar", realm = "Test Realm", guid = "Player-1-0000A001", isPlayer = true,
	class = "WARRIOR", level = 60, role = "NONE", locale = "enUS", loggedIn = false,
}
local player = W.player
Mock.player = player

W.client = W.client or { version = "1.60.1", build = "70170", date = "Oct  1 2026", interface = 16001 }
Mock.client = W.client

WOW_PROJECT_MAINLINE, WOW_PROJECT_CLASSIC = 1, 2
WOW_PROJECT_CAMELOT = 99
WOW_PROJECT_ID = WOW_PROJECT_CAMELOT

function GetLocale() return player.locale end
function GetRealmName() return player.realm end
-- The realm without spaces and dashes, as the client writes it after a name.
function GetNormalizedRealmName() return player.realm and (player.realm:gsub("[%s%-]", "")) end
-- Surnames (WoW Forever): the surname's separator written as the one of the links. Which character separates a surname is
-- not known: a test sets Mock.player.surnameSeparator, without it the name comes back as it is.
C_NameUtil = {}
function C_NameUtil.ReplaceSurnameSeparatorWithLinkSeparator(fullName)
	local separator = player.surnameSeparator
	if not separator then return fullName end
	local from, to = fullName:find(separator, 1, true)
	if not from then return fullName end
	return fullName:sub(1, from - 1) .. "-" .. fullName:sub(to + 1)
end
-- buildVersion, buildNumber, buildDate, interfaceVersion, localizedVersion, buildInfo
function GetBuildInfo()
	local c = Mock.client
	return c.version, c.build, c.date, c.interface, c.version, "Release"
end
function IsLoggedIn() return player.loggedIn end
function GetFramerate() return 60 end

-- The memory the game attributes to an addon (KB): 2048.25 by default.
function UpdateAddOnMemoryUsage() end
function GetAddOnMemoryUsage()
	if player.addonMemory == false then return nil end
	return player.addonMemory or 2048.25
end

-- The chat frame and the slash commands -------------------------------------------------------------------------------
DEFAULT_CHAT_FRAME = CreateFrame("ScrollingMessageFrame", "ChatFrame1", UIParent)
ChatFrame1 = DEFAULT_CHAT_FRAME

-- SlashCmdList and SLASH_<NAME><n> globals, as AceConsole registers them.
SlashCmdList = {}
hash_SlashCmdList = {}

-- Types a command in the chat box: Mock.Slash("/atw help"). The handler gets the rest of the line and the chat frame.
-- Returns true when a handler ran.
function Mock.Slash(line)
	local command, rest = line:match("^(/%S+)%s*(.*)$")
	if not command then
		error("Mock.Slash: expected a line starting with '/', got " .. tostring(line), 2)
	end
	command = command:lower()
	for key, handler in pairs(SlashCmdList) do
		local i = 1
		while true do
			local alias = rawget(_G, "SLASH_" .. key .. i)
			if not alias then break end
			if alias:lower() == command then
				Mock.safecall(handler, rest, DEFAULT_CHAT_FRAME)
				return true
			end
			i = i + 1
		end
	end
	return false
end

-- Every PLAYER_ENTERING_WORLD of this world, as { isInitialLogin, isReloadingUi }, for the harness's own tests.
W.entries = W.entries or {}
local watcher = CreateFrame("Frame")
watcher:RegisterEvent("PLAYER_ENTERING_WORLD")
watcher:SetScript("OnEvent", function(_, _, initial, reload)
	W.entries[#W.entries + 1] = { initial, reload }
end)
