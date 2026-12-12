-- Module: the first file of Vigilwarden, the addon AzerothThreatwarden_Vigilwarden (ADR 0031, SPEC-11 §3). Lua 5.1.
-- Threatwarden's own.
--
-- Vigilwarden holds the comforts that the player can leave out in the game's AddOns list: with it unticked none of them
-- exists (VW-01). As for Plateswarden (ADR 0026) the module is only views: the data, the game calls (Core/Compat.lua), the
-- theme, the textures, the fonts, the strings and the saved settings (`settings.vigil.*`) stay in the core, which works the
-- same without this addon.
--
-- It loads after the core (## Dependencies: AzerothThreatwarden) and works on the core's private namespace. The core's
-- addon object (the project's one global, Core/Init.lua) hands it over once: AzerothThreatwarden:JoinModule(folder, api).
-- This file keeps it in the module's own private table as `mod.ns` for the files after it; no global of the module's own,
-- no saved data of its own. The core refuses (nil) while the switch `vigilwarden` is off, a second join, or a module
-- written for another version of the interface (Data/Vigil.lua's Vigil.MODULE_API): the files after this one then do
-- nothing at all. Once joined, UI/Vigil.lua hands its view to the core (Vigil.RegisterView): that is how the core knows the
-- module is loaded.
local MODULE_NAME, mod = ...
local API = 1   -- the version of the interface with the core this module is written for (Vigil.MODULE_API)

local core = _G.AzerothThreatwarden
mod.ns = type(core) == "table" and type(core.JoinModule) == "function" and core:JoinModule(MODULE_NAME, API) or nil
