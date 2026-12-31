-- LegendPage: the door of the in-game legend (M18.15, SPEC-03 §4.12). Lua 5.1. Threatwarden's own.
--
-- The legend (every colour, icon, mark and symbol the player can see) is in a folder of its own,
-- AzerothThreatwarden_Legend, that the game does not load at the login (## LoadOnDemand): this file adds its page to the
-- Settings window and loads the folder the first time the page is shown. At the login the legend costs this file only
-- (the memory limit of Tests/long/test_memory.lua).
--
--   LegendPage.RegisterView(build)   the folder's builder, once: build(holder, view) -> page
--   LegendPage.Build(holder, view)   the page: the folder's, or one card that says why it is not there
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local LegendPage = {}
ns.LegendPage, ns.modules.LegendPage = LegendPage, LegendPage

local L, Compat, Features, Pages = ns.L, ns.Compat, ns.Features, ns.Settings

LegendPage.MODULE = "AzerothThreatwarden_Legend"
LegendPage.MODULE_TITLE = "Azeroth Threatwarden: Legend"
LegendPage.MODULE_API = 1   -- the version of the interface with the folder (Module.lua's API)
LegendPage.SWITCH = "legend"
LegendPage.ORDER = 17       -- after Features, before Info

if ns.MODULES then ns.MODULES[LegendPage.MODULE] = LegendPage.MODULE_API end
if ns.MODULE_SWITCH then ns.MODULE_SWITCH[LegendPage.MODULE] = LegendPage.SWITCH end

local builder

function LegendPage.RegisterView(build)
	if builder ~= nil or type(build) ~= "function" then return false end
	builder = build
	return true
end

-- The client's word of LoadAddOn or "version" -> the key of the sentence; anything else: LEGEND_FAILED.
local WHY = { MISSING = "NEWS_WHY_MISSING", DISABLED = "NEWS_WHY_DISABLED", version = "CMD_VW_VERSION" }

function LegendPage.Build(holder, view)
	local why
	if not builder then
		local _, word = Compat.LoadAddon(LegendPage.MODULE)
		why = ns.moduleState[LegendPage.MODULE] == "version" and "version" or word
	end
	if builder then return builder(holder, view) end
	local page = Pages.Column(holder, { columns = true })
	local card = Pages.StackCard(page.frame)
	Pages.CardText(card, "Body", "text-2", L[WHY[why or ""] or "LEGEND_FAILED"]:format(LegendPage.MODULE_TITLE), 0)
	page.cards = { card }
	return page
end

Pages.AddPage("legend", { labelKey = "PAGE_LEGEND", order = LegendPage.ORDER, build = LegendPage.Build,
	when = function() return Features.On(LegendPage.SWITCH) end })
if ns.addon then ns.addon.LegendPage = LegendPage end
