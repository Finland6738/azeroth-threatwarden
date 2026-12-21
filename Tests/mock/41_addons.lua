-- Mock client, part 6b: the addon manager and what is on the player's screen. Threatwarden's own (M25.3, SPEC-13 §6.2).
--
-- Imitates: C_AddOns.GetAddOnMetadata and LoadAddOn, the functions that change the AddOns list (they only count: the addon
-- never calls them), InCinematic, IsInCinematicScene, GetUIPanel. IsAddOnLoaded is in 57_nameplates.lua.
-- Dump (../WoW-Addons/docs/api.json, build 70170): systems AddOns (GetAddOnMetadata(name, variable) -> value; LoadAddOn(name)
-- -> loaded, value, both nilable) and Cinematic (InCinematic() -> inCinematic); IsInCinematicScene and GetUIPanel are globals
-- without a signature. The reasons of LoadAddOn ("DISABLED", "MISSING"...) are not in the dump: the words of the retail client,
-- to be tried in the game, like what it answers for the metadata of a folder that is not there (nil here).
--
-- What a setup or a test can say (kept through Mock.Reload):
--   Mock.addons = { [folder] = false }      unticked in the AddOns list (Tests/lib/harness.lua); read when LoadAddOn is called
--   Mock.toc = { [folder] = { field = "text" or false } }   a field of its TOC in place of the real one; false: not there.
--                                           Mock.toc[folder] = false: the folder is not installed
--   Mock.world.loadAnswer   "error" LoadAddOn fails; "silent" it loads and answers nothing; "refused" it does nothing and
--                           answers nothing; "secret" it loads and hides both answers; another word: that reason
--   Mock.screen = { cinematic, scene, panels = { center = frame } }   true, false, "secret" or "error"
-- Mock.addonCalls[function name] counts the calls, Mock.addonCalls.loaded lists the folders LoadAddOn was asked for.
local Mock, H = ...
local W = Mock.world

Mock.addonCalls = { loaded = {} }
local calls = Mock.addonCalls
local function count(name) calls[name] = (calls[name] or 0) + 1 end

local function changed(name)
	if Mock.toc then W.toc = Mock.toc end
	return W.toc and W.toc[name]
end

local function moduleOf(name)
	for _, module in ipairs(H.modules) do if module.name == name then return module end end
	return nil
end

C_AddOns = {}

-- The fields come from the TOC files the harness parsed, of the folders that are not loaded too; any other addon has none.
function C_AddOns.GetAddOnMetadata(name, field)
	if type(name) ~= "string" or type(field) ~= "string" then error("Usage: C_AddOns.GetAddOnMetadata(name, variable)", 2) end
	count("GetAddOnMetadata")
	local over = changed(name)
	if over == false then return nil end
	if over and over[field] ~= nil then return over[field] or nil end
	if name == H.addonName then return H.tocFields[field] end
	local module = moduleOf(name)
	return module and module.tocFields[field] or nil
end

function C_AddOns.LoadAddOn(name)
	if type(name) ~= "string" then error("Usage: C_AddOns.LoadAddOn(name)", 2) end
	count("LoadAddOn")
	calls.loaded[#calls.loaded + 1] = name
	local answer = W.loadAnswer
	if answer == "error" then error("LoadAddOn: the mock client fails", 2) end
	if answer == "refused" then return nil end
	if H.loadedAddons[name] then return true end
	local module = moduleOf(name)
	if not module or changed(name) == false then return false, "MISSING" end
	if W.addons and W.addons[name] == false then return false, "DISABLED" end
	if not module.onDemand then return false, "NOT_DEMAND_LOADED" end
	if answer and answer ~= "silent" and answer ~= "secret" then return false, answer end
	H.loadModule(module, true)
	if answer == "silent" then return nil end
	if answer == "secret" then return Mock.Secret("boolean"), Mock.Secret("string") end
	return true
end

for _, name in ipairs({ "EnableAddOn", "DisableAddOn", "EnableAllAddOns", "DisableAllAddOns", "SaveAddOns", "ResetAddOns" }) do
	C_AddOns[name] = function() count(name) end
end

-- What is on the screen ---------------------------------------------------------------------------------------------
W.screen = W.screen or { cinematic = false, scene = false, panels = {} }
Mock.screen = W.screen

local function answer(value, name)
	if value == "error" then error(name .. ": the mock client fails", 3) end
	if value == "secret" then return Mock.Secret("boolean") end
	return value
end
function InCinematic() return answer(Mock.screen.cinematic, "InCinematic") end
function IsInCinematicScene() return answer(Mock.screen.scene, "IsInCinematicScene") end
-- The window of the game in one of its places ("left", "center", "right", "doublewide", "fullscreen"), nil when it is empty.
function GetUIPanel(key) return answer(Mock.screen.panels[key], "GetUIPanel") end
