-- Module: the first file of the in-game legend, the addon AzerothThreatwarden_Legend (M18.15, SPEC-03 §4.12). Lua 5.1.
-- Threatwarden's own, as AzerothThreatwarden_News/Module.lua.
--
-- The game does not load this folder at the login (## LoadOnDemand): the core's UI/LegendPage.lua does, when the page
-- *Legend* of the Settings window is first opened.
--
-- It joins the core's private namespace as the other modules do (ADR 0026): AzerothThreatwarden:JoinModule(folder, api),
-- kept in the folder's own private table as `Legend.ns`; no global, no saved data. The core refuses (nil) while the switch
-- `legend` is off, a second join, or a folder written for another version of the interface: the files after this one then
-- do nothing at all.
local MODULE_NAME, Legend = ...
local API = 1   -- the version of the interface with the core this folder is written for (LegendPage.MODULE_API)

local core = _G.AzerothThreatwarden
Legend.ns = type(core) == "table" and type(core.JoinModule) == "function" and core:JoinModule(MODULE_NAME, API) or nil
