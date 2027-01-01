-- The module's join with the core (M27.2, ADR 0026, ADR 0043): this folder is an addon of its own that the game loads only when
-- the core asks for it (## LoadOnDemand; Data/ReportsDoor.lua), and works on the core's private namespace, which
-- AzerothThreatwarden:JoinModule gives once and only to the version of the interface it offers (ReportsDoor.MODULE_API). The
-- other files of the folder return at once when `ns` is nil.
local MODULE_NAME, Reports = ...
local API = 1   -- the version of the interface with the core this folder is written for (ReportsDoor.MODULE_API)

local core = _G.AzerothThreatwarden
Reports.ns = type(core) == "table" and type(core.JoinModule) == "function" and core:JoinModule(MODULE_NAME, API) or nil
