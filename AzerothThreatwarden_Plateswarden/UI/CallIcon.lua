-- PlateCall: the call icon on a Plateswarden plate (M18.5, SPEC-10 §16.8; ADR 0027). Threatwarden's own. Lua 5.1.
-- It draws what Data/CallIcons.lua (the core, ns.CallIcons) chose for the plate's token and reads nothing of the game.
--
--   * the icon of the glossary, 14 x 14 (times the plate's size), centred on the bar, in a row of its own above
--     everything: above the advice line (UI/PlateThreat.lua) on a plate that shows one, in the advice's place on a plate
--     that does not. Two fixed places, never computed from the width of a text (the name may be secret);
--   * in its colour token `call-<id>`, with the four copies of the halo in `bg` that the other icons of the plate have;
--   * *Words only*: the glossary's word (`CALL_ICON_<ID>`) in `PlateName`, in the same token, in the icon's place, at
--     most WORD_MAX wide;
--   * nothing with `plates.callIcons` off (a missing key is on; M18.6 gives it its control), nothing where the core has
--     no icon for the plate, and nothing at all with the `callicons` switch off (CI-09).
--
-- The widgets are made the first time a plate shows an icon, so a plate that never does has none. A region is written only
-- when what it shows changes. Nothing takes the mouse (NP-06). UI/Plates.lua says when: CALL_ICONS_CHANGED, a change of
-- the plate's threat (the advice line may come or go), a plate taken, a theme, palette or marks change, a plate given
-- back.
local _, mod = ...
local ns = mod and mod.ns   -- the core's private namespace (Module.lua, ADR 0026)
if not ns then return end   -- the core refused the module: nothing of it runs

local PlateCall = {}
ns.PlateCall, ns.modules.PlateCall = PlateCall, PlateCall

local Theme, Assets, Parts, Data = ns.Theme, ns.Assets, ns.PlateParts, ns.PlateThreat
local L = ns.L
local min = math.min

-- The measures of SPEC-10 §16.8. BOTTOM and RAISED are the row's lower edge above the bar's top: the advice's place
-- (SPEC-10 §7.1, y -29 to -15), or the row above it (y -43 to -29).
PlateCall.ICON, PlateCall.WORD_MAX = 14, 60
PlateCall.BOTTOM, PlateCall.RAISED = 15, 29

-- Counters (numbers only).
PlateCall.stats = { built = 0 }

local enabled = true

-- `plates.callIcons` (a missing key is on), read when it may have changed.
function PlateCall.ReadSettings()
	local Config = ns.Config
	enabled = not (Config and Config.db and Config:Get("account.settings.plates.callIcons") == false)
end

-- The glossary's words, by index, made once.
local keys = {}
local function wordKey(index)
	local key = keys[index]
	if not key then
		key = "CALL_ICON_" .. Assets.callIcons[index]:upper()
		keys[index] = key
	end
	return key
end

---------------------------------------------------------------------------------------------------------------------
-- The regions of one of our frames
---------------------------------------------------------------------------------------------------------------------
local function build(f)
	local holder = CreateFrame("Frame", nil, f)
	holder:SetSize(PlateCall.ICON, PlateCall.ICON)
	holder:EnableMouse(false)
	holder:Hide()
	local c = { holder = holder, shown = false, raised = nil, index = false, mode = false }
	f.call = c
	PlateCall.stats.built = PlateCall.stats.built + 1
	return c
end

-- The icon and its halo, made at the first icon drawn.
local function icon(c)
	if c.icon then return c.icon end
	local path = Assets.textures.call_icons.path
	local region = c.holder:CreateTexture(nil, "OVERLAY")
	region:SetTexture(path)
	region:SetSize(PlateCall.ICON, PlateCall.ICON)
	region:SetPoint("CENTER", c.holder, "CENTER", 0, 0)
	local copies = {}
	for i = 1, #Parts.HALO do
		local copy = c.holder:CreateTexture(nil, "ARTWORK")
		copy:SetTexture(path)
		copy:SetSize(PlateCall.ICON, PlateCall.ICON)
		copy:SetPoint("CENTER", region, "CENTER", Parts.HALO[i][1], Parts.HALO[i][2])
		Theme.Tint(copy, "bg")
		copies[i] = copy
	end
	c.icon = { region = region, copies = copies }
	return c.icon
end

-- The glossary's word and its halo, made the first time "words only" needs it.
local function word(c, token)
	if c.word then return c.word end
	local region, copies = Parts.Text(c.holder, "PlateName", token)
	region:SetPoint("CENTER", c.holder, "CENTER", 0, 0)
	c.word = { region = region, copies = copies }
	return c.word
end

-- The icon of `index`, or its word in "words only": written when the icon or the marks change.
local function draw(c, index, mode)
	c.index, c.mode = index, mode
	local token = Theme.CALL_TOKENS[index]
	local words = mode == "text"
	if words then
		local w = word(c, token)
		Theme.Text(w.region, token)
		Parts.SetText(w.region, w.copies, L[wordKey(index)])
		w.region:SetWidth(0)   -- measured as long as it is, then cut at WORD_MAX
		local width = min(w.region:GetStringWidth(), PlateCall.WORD_MAX)
		w.region:SetWidth(width)
		for i = 1, #w.copies do w.copies[i]:SetWidth(width) end
		c.holder:SetWidth(width)
	else
		local i = icon(c)
		local id = Assets.callIcons[index]
		i.region:SetTexCoord(Assets.CallIconCoords(id))
		Theme.Tint(i.region, token)
		for k = 1, #i.copies do i.copies[k]:SetTexCoord(Assets.CallIconCoords(id)) end
		c.holder:SetWidth(PlateCall.ICON)
	end
	if c.icon then Parts.SetShown(c.icon.region, c.icon.copies, not words) end
	if c.word then Parts.SetShown(c.word.region, c.word.copies, words) end
end

---------------------------------------------------------------------------------------------------------------------
-- The view's calls
---------------------------------------------------------------------------------------------------------------------
-- Our frame no longer shows a call icon.
function PlateCall.Clear(f)
	local c = f.call
	if c and c.shown then
		c.shown = false
		c.holder:Hide()
	end
end

-- Draws the icon of f.unit as the core keeps it now (or nothing), in the place the advice line leaves it.
function PlateCall.Update(f)
	local Calls = ns.CallIcons
	if not (Calls and Calls.on) then return end   -- the switch off: nothing is ever made (CI-09)
	local unit = f.unit
	local index = enabled and unit and Calls.Of(unit)
	if not index then
		PlateCall.Clear(f)
		return
	end
	local c = f.call or build(f)
	local slot = Data.Of(unit)
	local raised = slot ~= nil and slot.advice and true or false
	if c.raised ~= raised then
		c.raised = raised
		-- the one point of the row: setting it again moves it
		c.holder:SetPoint("BOTTOM", f, "TOP", 0, raised and PlateCall.RAISED or PlateCall.BOTTOM)
	end
	local mode = Theme.MarksMode()
	if c.index ~= index or c.mode ~= mode then draw(c, index, mode) end
	if not c.shown then
		c.shown = true
		c.holder:Show()
	end
end

if ns.addon then ns.addon.PlateCall = PlateCall end
