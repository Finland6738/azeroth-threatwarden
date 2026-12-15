-- FeaturesPage: the *Features* page of the Settings window, one on/off switch for each function the player sees (M23.3,
-- SPEC-03 §8.6 and §8.7, ADR 0034). Lua 5.1; no game API is named here (ARC-02). Threatwarden's own.
--
-- A page between *Settings* and *Info* (Settings.AddPage, order 15), only while the developer's switch `featuretoggles` is
-- on, built the first time it is opened: a first card across the page (what turning off means, where the choices are kept,
-- the button) and one card per group of Data/FeatureToggles.lua, in two columns where there is room. A row is the name of
-- a function, its switch and one line under it: what it does, or, where the switch cannot be used, why (the first cause of
-- FeatureToggles.Why, written in the row also without Vigilwarden). A function that cannot be used shows its switch
-- dimmed and, for the version that does not have it, off whatever is saved; the other causes keep the saved choice, which
-- comes back by itself when the cause ends.
--
-- It writes only with FeatureToggles.Set and reads Wanted, Why and IsOn: the switch of a function that has a card of its
-- own writes the same key, so the two cannot disagree and a change shows in both at once (every draw goes through
-- Settings.RefreshAll, from the change of the key). The button asks twice, turns on every function but the optional ones
-- one a frame (FeatureToggles.TurnOnStandard) and never the crowd control announcement, which other players read.
--
--   FeaturesPage.Reason(id)   the sentence of why `id` cannot be used, or nil (also read by Vigilwarden's tooltips)
--   FeaturesPage.Build(holder, view)   the page; view.features = { page, entries, all, disarm }
--
-- Bus: none of its own. The page is drawn by Settings.RefreshAll.
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local FeaturesPage = {}
ns.FeaturesPage, ns.modules.FeaturesPage = FeaturesPage, FeaturesPage

local L, Widgets, Theme, Compat, View = ns.L, ns.Widgets, ns.Theme, ns.Compat, ns.Settings
local FT = ns.FeatureToggles
local ipairs, type = ipairs, type

FeaturesPage.ORDER = 15      -- between Settings (10) and Info (20)
-- The title of each card (the group ids are those of FeatureToggles.GROUPS). The announcement's has its own card's name.
FeaturesPage.TITLES = { monitor = "FEATURES_MONITOR", coach = "FEATURES_COACH", announce = "SET_ANNOUNCE",
	recording = "FEATURES_RECORDING", mobs = "FEATURES_MOBS", plates = "FEATURES_PLATES", vigil = "FEATURES_VIGIL" }
-- The module of a card, and the sentence the Settings card of that module says when it is not loaded.
local MODULES = {
	plates = { module = function() return ns.Plates end, missing = "CMD_PW_MISSING", version = "CMD_PW_VERSION" },
	vigil = { module = function() return ns.Vigil end, missing = "CMD_VW_MISSING", version = "CMD_VW_VERSION" },
}

local function profilesOn() return ns.Profiles ~= nil and ns.Profiles.Enabled() end

-- Only with the switch `featuretoggles`.
local function pageOn() return ns.Features ~= nil and ns.Features.On(FT.SWITCH) end

---------------------------------------------------------------------------------------------------------------------
-- Why a switch cannot be used, as the sentence of the row (SPEC-03 §8.6)
---------------------------------------------------------------------------------------------------------------------
local function sentence(key, what)
	if key == "WHY_OFF_FIRST" then return L[key]:format(L[FT.Get(what).labelKey]) end
	if key == "WHY_OFF_MODULE" then return L[key]:format(what) end
	return L[key]
end

function FeaturesPage.Reason(id)
	local key, what = FT.Why(id)
	if not key then return nil end
	return sentence(key, what)
end

---------------------------------------------------------------------------------------------------------------------
-- The page
---------------------------------------------------------------------------------------------------------------------
-- A switch was moved: written through FeatureToggles.Set. A refusal puts the page back to what is stored and says so on
-- the card (a write that worked is drawn by the change of the key).
local function write(view, card, row, on)
	if view.refreshing then return end
	local ok, why = FT.Set(row.id, on)
	if ok then
		View.Say(card, "")
		if ns.Bus then ns.Bus.Emit("SETTINGS_CHANGED", row.path) end
	else
		View.Say(card, View.NotSaved(why), "warn")
		view:Refresh()
	end
end

local function buildRow(view, f, card, row)
	local entry = { id = row.id, row = row, card = card }
	entry.switch = Widgets.Switch(card, { onChange = function(on) write(view, card, row, on) end })
	entry.line = card:Add(View.ControlRow(card, L[row.labelKey], entry.switch), 8, { stretch = true })
	entry.note = View.CardText(card, "Small", "text-3", "", 2)
	View.Disables("feat_" .. row.id, entry.switch, entry.line)
	f.entries[#f.entries + 1] = entry
	f.byId[row.id] = entry
	return entry
end

local function buildGroup(view, f, group)
	local card = View.StackCard(f.page.frame)
	View.CardText(card, "H2", "text-1", L[FeaturesPage.TITLES[group]], 0)
	local info = MODULES[group]
	if info then
		f.moduleLine = f.moduleLine or {}
		f.moduleLine[group] = View.CardText(card, "Body", "text-2", "", 8)
	end
	for _, row in ipairs(FT.LIST) do
		if row.group == group then buildRow(view, f, card, row) end
	end
	View.StatusLine(card)
	card.group = group
	return card
end

-- The first card: the title, what turning off means, where the choices are kept (only with the profiles), the button that
-- asks twice and what it does not do.
local function buildIntro(view, f)
	local card = View.StackCard(f.page.frame)
	card.span = true
	View.CardText(card, "H2", "text-1", L["PAGE_FEATURES"], 0)
	View.CardText(card, "Body", "text-2", L["FEATURES_INTRO"], 8)
	f.profileLine = View.CardText(card, "Small", "text-3", "", 4)
	local armed = 0
	local function disarm()
		armed = armed + 1
		f.all.armed = false
		f.all:SetLabel(L["FEATURES_ALL"])
	end
	f.disarm = disarm
	f.all = Widgets.Button(card, { text = L["FEATURES_ALL"], style = "secondary", onClick = function()
		if not f.all.armed then
			disarm()
			f.all.armed = true
			f.all:SetLabel(L["FEATURES_ALL_CONFIRM"])
			local mine = armed
			Compat.After(View.CONFIRM_SECONDS, function() if mine == armed then disarm() end end)
			return
		end
		disarm()
		local ok, why = FT.TurnOnStandard(function() View.RefreshAll() end)
		if ok then View.Say(card, "") else View.Say(card, View.NotSaved(why), "warn") end
		view:Refresh()   -- the button is off while it goes on
	end })
	card:Add(f.all, 12)
	View.CardText(card, "Small", "text-3", L["FEATURES_ALL_NOTE"], 8)
	-- the button is off for as long as it goes on (about half a second): too short to explain, so no line (a rule with no
	-- reason, UI/SettingsWhy.lua of Vigilwarden)
	View.Disables("featuresAll", f.all)
	View.StatusLine(card)
	return card
end

local function refreshEntry(f, e)
	local row = e.row
	local key, what = FT.Why(row.id)
	-- what the version does not have shows off, whatever is saved; the other causes keep the saved choice, dimmed
	e.switch:SetOn(key ~= "WHY_OFF_VERSION" and FT.Wanted(row.id), true)
	if e.usable == nil or e.usable ~= (key == nil) then
		e.usable = key == nil
		e.switch:SetEnabled(e.usable)
		e.line.label:SetAlpha(e.usable and 1 or 0.45)
	end
	local text
	if key then
		text = sentence(key, what)
	elseif row.optional then
		text = L["FEATURE_OPTIONAL"]:format(L[row.noteKey])
	else
		text = L[row.noteKey]
	end
	if e.text ~= text then
		e.text = text
		e.note:SetText(text)
	end
	if e.reasoned ~= (key ~= nil) then
		e.reasoned = key ~= nil
		Theme.Text(e.note, e.reasoned and "text-2" or "text-3")
	end
end

local function refresh(f)
	for _, e in ipairs(f.entries) do refreshEntry(f, e) end
	for group, line in pairs(f.moduleLine or {}) do
		local info = MODULES[group]
		local module = info.module()
		local state = module and module.Module()
		local shown = state ~= "loaded"
		line:SetShown(shown)
		if shown then
			line:SetText(L[state == "version" and info.version or info.missing]:format(module.MODULE_TITLE))
		end
	end
	if f.profileLine then
		local on = profilesOn()
		f.profileLine:SetShown(on)
		if on then
			local P = ns.Profiles
			f.profileLine:SetText(L["FEATURES_PROFILE"]:format(View.ProfileName(P.Active() or P.DEFAULT)))
		end
	end
	f.all:SetEnabled(not FT.Running())
	for _, card in ipairs(f.page.cards) do
		if card.status then card.status:SetShown((card.status:GetText() or "") ~= "") end
	end
end

function FeaturesPage.Build(holder, view)
	local page = View.Column(holder, { columns = true })
	local f = { page = page, entries = {}, byId = {} }
	view.features = f
	page.cards = { buildIntro(view, f) }
	for _, group in ipairs(FT.GROUPS) do
		f.cards = f.cards or {}
		local card = buildGroup(view, f, group)
		f.cards[group] = card
		page.cards[#page.cards + 1] = card
	end
	function page:Refresh() refresh(f) end
	return page
end

if ns.addon then ns.addon.FeaturesPage = FeaturesPage end

View.AddPage("features", { labelKey = "PAGE_FEATURES", order = FeaturesPage.ORDER, build = FeaturesPage.Build,
	when = pageOn })
