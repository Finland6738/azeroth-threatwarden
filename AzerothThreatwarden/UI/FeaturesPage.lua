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
-- The keyboard (M23.3b, SPEC-03 §8.7): Tab and Shift+Tab move from the button through the rows (the left column, then the
-- right), Space or Enter uses the one chosen, a ring of `text-1` shows it and the page scrolls to it. Heard only out of
-- combat, with the pointer over the window and with the page shown; every other key, Esc and the movement keys included,
-- goes on to the game; on a client without SetPropagateKeyboardInput nothing is heard. A fight that starts releases it
-- at once. A disabled row is reached too (to read why) and Space there does nothing.
--
-- Bus: listens COMBAT_STARTED and COMBAT_ENDED (the keyboard only). The page is drawn by Settings.RefreshAll.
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
	recording = "FEATURES_RECORDING", mobs = "FEATURES_MOBS", plates = "FEATURES_PLATES", vigil = "FEATURES_VIGIL",
	addon = "FEATURES_ADDON" }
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
	card.rows = card.rows or {}
	card.rows[#card.rows + 1] = entry
	return entry
end

-- A row of a function that is not out yet is not drawn (FT.Shown); a card with no row is not made (M25.6).
local drawn = FT.Shown

local function buildGroup(view, f, group)
	local any = false
	for _, row in ipairs(FT.LIST) do any = any or (row.group == group and drawn(row)) end
	if not any then return nil end
	local card = View.StackCard(f.page.frame)
	View.CardText(card, "H2", "text-1", L[FeaturesPage.TITLES[group]], 0)
	local info = MODULES[group]
	if info then
		f.moduleLine = f.moduleLine or {}
		f.moduleLine[group] = View.CardText(card, "Body", "text-2", "", 8)
	end
	for _, row in ipairs(FT.LIST) do
		if row.group == group and drawn(row) then buildRow(view, f, card, row) end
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

---------------------------------------------------------------------------------------------------------------------
-- The keyboard
---------------------------------------------------------------------------------------------------------------------
local RING_GAP, RING_WIDTH, REVEAL = 2, 2, 8
local instances = {}

local function inCombat()
	if ns.addon and ns.addon.inCombat then return true end
	if Compat.InCombatLockdown() then return true end
	return Compat.Unit.AffectingCombat("player") == true
end

-- Listens (and lets every key through that it does not take) only out of combat, and only where the client can propagate.
local function listening(k, want)
	k.on = false
	if want and k.SetPropagateKeyboardInput and not inCombat() then
		if pcall(k.SetPropagateKeyboardInput, k, true) then k.on = true end
	end
	k:EnableKeyboard(k.on)
end

-- The ring: four edges of `text-1`, 2 points wide and 2 off the row, in the page, so that it scrolls with it.
local function buildRing(page)
	local ring = CreateFrame("Frame", nil, page.frame)
	ring:Hide()
	ring.edges = {}
	for i = 1, 4 do
		local t = ring:CreateTexture(nil, "OVERLAY")
		Theme.Fill(t, "text-1")
		Theme.Crisp(t)
		ring.edges[i] = t
	end
	function ring:Surround(frame)
		local d, w = RING_GAP + RING_WIDTH, Theme.Px(RING_WIDTH, self)
		self:SetFrameLevel((frame:GetFrameLevel() or 1) + 4)
		local top, bottom, left, right = self.edges[1], self.edges[2], self.edges[3], self.edges[4]
		for _, t in ipairs(self.edges) do t:ClearAllPoints() end
		top:SetPoint("TOPLEFT", frame, "TOPLEFT", -d, d)
		top:SetPoint("TOPRIGHT", frame, "TOPRIGHT", d, d)
		top:SetHeight(w)
		bottom:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", -d, -d)
		bottom:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", d, -d)
		bottom:SetHeight(w)
		left:SetPoint("TOPLEFT", frame, "TOPLEFT", -d, d)
		left:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", -d, -d)
		left:SetWidth(w)
		right:SetPoint("TOPRIGHT", frame, "TOPRIGHT", d, d)
		right:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", d, -d)
		right:SetWidth(w)
		self:Show()
	end
	return ring
end

-- The controls in the order of Tab: the button, then the left column from the top, then the right (one column: the
-- cards in order). { frame = what the ring goes round, card, entry }.
local function order(f)
	local list = { { frame = f.all, card = f.intro } }
	local cards = {}
	for _, card in ipairs(f.page.cards) do
		if card.rows and card:IsShown() then cards[#cards + 1] = card end
	end
	table.sort(cards, function(a, b)
		local ax, bx = a.x or 0, b.x or 0
		if ax ~= bx then return ax < bx end
		return (a.y or 0) < (b.y or 0)
	end)
	for _, card in ipairs(cards) do
		for _, entry in ipairs(card.rows) do
			if entry.line:IsShown() then list[#list + 1] = { frame = entry.line, card = card, entry = entry } end
		end
	end
	return list
end

-- The ring goes away and the first click of the button, if it was given, is taken back.
local function release(f)
	local k = f.keys
	if f.all.armed then f.disarm() end
	k.at = nil
	f.ring:Hide()
end

local function focusOn(f, item)
	local k = f.keys
	if f.all.armed and item.frame ~= f.all then f.disarm() end   -- the focus moved away: the first click is cancelled
	k.at = item.frame
	f.ring:Surround(item.frame)
	local page = f.page
	if item.frame == f.all and (-select(5, f.all:GetPoint(1)) or 0) + f.all:GetHeight() + REVEAL <= (page.scroll:GetHeight() or 0) then
		page.scroll:SetVerticalScroll(0)   -- the button is under the title: the top of the page, if it all fits
	else
		page:Reveal(item.card, item.frame, REVEAL)
	end
end

local function move(f, step)
	local list = order(f)
	local at
	for i, item in ipairs(list) do
		if item.frame == f.keys.at then at = i break end
	end
	local nextAt = at and ((at - 1 + step) % #list) + 1 or (step > 0 and 1 or #list)
	focusOn(f, list[nextAt])
end

-- Space or Enter on the chosen control: a switch that can be used turns over, the button asks and then goes; on a row that
-- cannot be used nothing happens.
local function use(f)
	local k = f.keys
	for _, item in ipairs(order(f)) do
		if item.frame == k.at then
			local control = item.entry and item.entry.switch or f.all
			if control:IsEnabled() then control:Click() end
			return
		end
	end
end

local function windowOf(k)
	local ui, top, parent = Compat.UIParent(), k, k:GetParent()
	while parent and parent ~= ui do top, parent = parent, parent:GetParent() end
	return top
end

local function onKeyDown(f, key)
	local k = f.keys
	if not k.on then return end
	if inCombat() then
		listening(k, false)
		release(f)
		return
	end
	local mine = false
	if windowOf(k):IsMouseOver() then
		local ctrl, alt = Compat.ModifierDown("ctrl") == true, Compat.ModifierDown("alt") == true
		local shift = Compat.ModifierDown("shift") == true
		if ctrl or alt then
			mine = false
		elseif key == "TAB" then
			move(f, shift and -1 or 1)
			mine = true
		elseif (key == "SPACE" or key == "ENTER") and k.at and not shift then
			use(f)
			mine = true
		end
	elseif k.at then
		release(f)   -- the pointer is away: the ring goes
	end
	pcall(k.SetPropagateKeyboardInput, k, not mine)
end

local function buildKeys(f, holder)
	local k = CreateFrame("Frame", nil, holder)
	k:SetAllPoints(holder)
	f.keys = k
	f.ring = buildRing(f.page)
	k:SetScript("OnKeyDown", function(_, key) onKeyDown(f, key) end)
	k:SetScript("OnShow", function(self) listening(self, true) end)
	k:SetScript("OnHide", function(self)
		listening(self, false)
		release(f)
	end)
	-- a click takes the focus away from the keys; so does the pointer leaving the page
	local function away() release(f) end
	for _, e in ipairs(f.entries) do e.switch:HookScript("OnMouseDown", away) end
	f.all:HookScript("OnMouseDown", away)
	f.page.scroll:HookScript("OnMouseDown", away)
	f.page.scroll:HookScript("OnLeave", function(self) if not self:IsMouseOver() then release(f) end end)
	instances[#instances + 1] = f
	if k:IsVisible() then listening(k, true) end
end

local function onCombat(started)
	for _, f in ipairs(instances) do
		local k = f.keys
		if started then
			listening(k, false)
			release(f)
		elseif k:IsVisible() then
			listening(k, true)
		end
	end
end

if ns.Bus then
	ns.Bus.On("COMBAT_STARTED", function() onCombat(true) end)
	ns.Bus.On("COMBAT_ENDED", function() onCombat(false) end)
end

function FeaturesPage.Build(holder, view)
	local page = View.Column(holder, { columns = true })
	local f = { page = page, entries = {}, byId = {} }
	view.features = f
	page.cards = { buildIntro(view, f) }
	for _, group in ipairs(FT.GROUPS) do
		f.cards = f.cards or {}
		local card = buildGroup(view, f, group)
		if card then
			f.cards[group] = card
			page.cards[#page.cards + 1] = card
		end
	end
	f.intro = page.cards[1]
	buildKeys(f, holder)
	function page:Refresh() refresh(f) end
	return page
end

if ns.addon then ns.addon.FeaturesPage = FeaturesPage end

View.AddPage("features", { labelKey = "PAGE_FEATURES", order = FeaturesPage.ORDER, build = FeaturesPage.Build,
	when = pageOn })
