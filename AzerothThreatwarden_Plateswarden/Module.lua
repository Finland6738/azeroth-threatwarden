-- Module: the first file of Plateswarden, the addon AzerothThreatwarden_Plateswarden (ADR 0026, SPEC-10 §4.5). Lua 5.1.
-- Threatwarden's own.
--
-- The drawn plates of M14.4-M14.6 (UI/PlateParts.lua, UI/Plates.lua) live in this addon so that the player can untick
-- them in the game's AddOns list and keep the game's nameplates. The plate registry (Data/Plates.lua), the nameplate
-- functions of Core/Compat.lua, the theme, the textures, the fonts, the strings and the saved settings
-- (`settings.plates.*`) stay in the core, which works the same without this addon.
--
-- It loads after the core (## Dependencies: AzerothThreatwarden) and works on the core's private namespace. The core's
-- addon object (the project's one global, Core/Init.lua) hands it over once: AzerothThreatwarden:JoinModule(folder,
-- api). This file keeps it in the module's own private table as `mod.ns` for the files after it; no global of the
-- module's own, no saved data of its own. The core refuses (nil) a folder it does not know, a second join, or a module
-- written for another version of the interface (Data/Plates.lua's Plates.MODULE_API, kept by the core as "version"):
-- the files after this one then do nothing at all, and /atw pw says why.
-- Once joined, UI/Plates.lua hands its view to the registry (Plates.RegisterView): that is how the core knows the module
-- is loaded. With the `plates` switch off (Core/Features.lua) the view makes no frame and registers nothing (NP-09).
local MODULE_NAME, mod = ...
local API = 1   -- the version of the interface with the core this module is written for (Plates.MODULE_API)

local core = _G.AzerothThreatwarden
mod.ns = type(core) == "table" and type(core.JoinModule) == "function" and core:JoinModule(MODULE_NAME, API) or nil
