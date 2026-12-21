-- Module: the first file of the What's new popup, the addon AzerothThreatwarden_News (SPEC-13 §6, ADR 0036). Lua 5.1.
-- Threatwarden's own.
--
-- The game does not load this folder at the login (## LoadOnDemand): the core's Data/WhatsNew.lua does, once, when there is
-- news to show in a quiet moment or when the player asks from *Info*. The core decides whether and when; the folder holds
-- what is shown: the data of the latest versions, their texts, the window.
--
-- It joins the core's private namespace as the other modules do (ADR 0026): AzerothThreatwarden:JoinModule(folder, api),
-- kept in the folder's own private table as `News.ns`; no global, no saved data. The core refuses (nil) while the switch
-- `news` is off, a second join, or a folder written for another version of the interface: the files after this one then do
-- nothing at all.
local MODULE_NAME, News = ...
local API = 1   -- the version of the interface with the core this folder is written for (WhatsNew.MODULE_API)

local core = _G.AzerothThreatwarden
News.ns = type(core) == "table" and type(core.JoinModule) == "function" and core:JoinModule(MODULE_NAME, API) or nil
