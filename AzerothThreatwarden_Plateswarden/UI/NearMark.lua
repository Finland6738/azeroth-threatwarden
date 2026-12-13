-- NearMark: the mark of the nearest aggro risk on a Plateswarden plate (M21.6, SPEC-10 §17, SPEC-11 §7; issue #208; ADR
-- 0026, 0031). Threatwarden's own. Lua 5.1. Vigilwarden computes it (Data/Proximity.lua in the core, ns.Proximity),
-- Plateswarden draws it: this file reads nothing of the game, and the mark is only anchored to our frame (no position or
-- size of a plate is ever asked).
--
--   * at most ONE plate, out of combat: the one of Proximity.Marked()'s token, in the place of the threat text (SPEC-10
--     §15.4), which is there only in combat;
--   * a disc of 16 (`plate-disc`) with its centre at x 132, y 5 from the health bar's top left, and in it the shape of the
--     state, 12 x 12: `near-careful` (a ring half filled) or `near-may` (a disc with a point cut out). No number, no
--     distance, no sound, no animation;
--   * in the token of the same name, always in its DARK values: a plate stands on the game world, not on a window;
--   * *Words only*: the state's word (`VIGIL_STATE_CAREFUL`, `VIGIL_STATE_MAY`) in `PlateLevel`, from x 126, at most 92
--     wide, with the halo of the other texts and no disc;
--   * nothing with `plates.vigilMark` off (the default), in combat (hidden at COMBAT_STARTED by itself, whatever the order
--     of the listeners), or on a plate the game draws: no other mob is chosen instead.
--
-- The widgets are made the first time a plate is marked, so a plate that never is has none. UI/Plates.lua says when:
-- VIGIL_MARK_CHANGED (NearMark.Listen, only with the proximity switches), a plate taken or given back, a theme, palette,
-- marks or setting change.
local _, mod = ...
local ns = mod and mod.ns   -- the core's private namespace (Module.lua, ADR 0026)
if not ns then return end   -- the core refused the module: nothing of it runs

local NearMark = {}
ns.NearMark, ns.modules.NearMark = NearMark, NearMark

local Theme, Assets, Parts, Data = ns.Theme, ns.Assets, ns.PlateParts, ns.Proximity
local L = ns.L
local min = math.min

-- The measures of SPEC-10 §17.1, from the top left corner of the health bar (y grows upwards, as SetPoint's).
NearMark.DISC, NearMark.ICON = 16, 12
NearMark.X, NearMark.Y = 132, -5
NearMark.WORD_X, NearMark.WORD_MAX = 126, 92
NearMark.INK = "nebula"   -- the theme whose values every plate uses: the dark ones (SPEC-10 §7.2)
NearMark.TOKENS = { careful = "near-careful", may = "near-may" }   -- also the names of the shapes in the icon sheet
NearMark.WORDS = { careful = "VIGIL_STATE_CAREFUL", may = "VIGIL_STATE_MAY" }

-- Counters (numbers only).
NearMark.stats = { built = 0 }

local enabled = false    -- `plates.vigilMark`
local fighting = false   -- between COMBAT_STARTED and COMBAT_ENDED
local owner = nil        -- our frame that shows the mark now
local listening = false

-- `plates.vigilMark` (off unless it is true), read when it may have changed.
function NearMark.ReadSettings()
	local Config = ns.Config
	enabled = Config ~= nil and Config.db ~= nil and Config:Get("account.settings.plates.vigilMark") == true
end

---------------------------------------------------------------------------------------------------------------------
-- The regions of one of our frames
---------------------------------------------------------------------------------------------------------------------
local function build(f)
	local holder = CreateFrame("Frame", nil, f)
	holder:SetSize(NearMark.DISC, NearMark.DISC)
	holder:SetPoint("CENTER", f, "TOPLEFT", NearMark.X, NearMark.Y)
	holder:EnableMouse(false)
	holder:Hide()
	local c = { holder = holder, shown = false, state = false, mode = false }
	f.nearMark = c
	NearMark.stats.built = NearMark.stats.built + 1
	return c
end

-- The colour of the state on screen: the registry of UI/Theme.lua runs these again at a palette change.
local function inker(c)
	return function(region) region:SetVertexColor(Theme.Color(NearMark.TOKENS[c.state], NearMark.INK)) end,
		function(region) region:SetTextColor(Theme.Color(NearMark.TOKENS[c.state], NearMark.INK)) end
end

-- The disc and the shape, made at the first mark drawn with an icon.
local function icon(c)
	if c.icon then return c.icon end
	local disc = c.holder:CreateTexture(nil, "ARTWORK")
	disc:SetTexture(Assets.textures.circle.path)
	Theme.Tint(disc, "plate-disc")
	disc:SetSize(NearMark.DISC, NearMark.DISC)
	disc:SetPoint("CENTER", c.holder, "CENTER", 0, 0)
	local mark = c.holder:CreateTexture(nil, "OVERLAY")
	mark:SetTexture(Assets.textures.icons.path)
	mark:SetSize(NearMark.ICON, NearMark.ICON)
	mark:SetPoint("CENTER", c.holder, "CENTER", 0, 0)
	c.icon = { disc = disc, mark = mark, paint = (inker(c)) }
	Theme.Call(mark, c.icon.paint)
	return c.icon
end

-- The state's word and its halo, made the first time "words only" needs it. Anchored to our frame: it starts at its own x.
local function word(c, f)
	if c.word then return c.word end
	local region, copies = Parts.Text(c.holder, "PlateLevel", "text-1")
	region:SetPoint("LEFT", f, "TOPLEFT", NearMark.WORD_X, NearMark.Y)
	local _, paint = inker(c)
	c.word = { region = region, copies = copies, paint = paint }
	Theme.Call(region, paint)
	return c.word
end

-- The shape of `state`, or its word in "words only": written when the state or the marks change.
local function draw(c, f, state, mode)
	c.state, c.mode = state, mode
	local words = mode == "text"
	if words then
		local w = word(c, f)
		w.paint(w.region)
		Parts.SetText(w.region, w.copies, L[NearMark.WORDS[state]])
		w.region:SetWidth(0)   -- measured as long as it is, then cut at WORD_MAX
		local width = min(w.region:GetStringWidth(), NearMark.WORD_MAX)
		w.region:SetWidth(width)
		for i = 1, #w.copies do w.copies[i]:SetWidth(width) end
	else
		local i = icon(c)
		i.mark:SetTexCoord(Assets.IconCoords(NearMark.TOKENS[state]))
		i.paint(i.mark)
	end
	if c.icon then
		c.icon.disc:SetShown(not words)
		c.icon.mark:SetShown(not words)
	end
	if c.word then Parts.SetShown(c.word.region, c.word.copies, words) end
end

---------------------------------------------------------------------------------------------------------------------
-- The view's calls
---------------------------------------------------------------------------------------------------------------------
-- Our frame that shows the mark, or nil.
function NearMark.Owner() return owner end

-- Our frame no longer shows the mark.
function NearMark.Clear(f)
	local c = f.nearMark
	if c and c.shown then
		c.shown = false
		c.holder:Hide()
	end
	if owner == f then owner = nil end
end

-- Draws the mark on f when the core's mark is its unit's (and takes it from the frame that had it), else nothing.
function NearMark.Update(f)
	local unit, state
	if enabled and not fighting and listening then unit, state = Data.Marked() end
	if not state or f.unit ~= unit then
		NearMark.Clear(f)
		return
	end
	if owner and owner ~= f then NearMark.Clear(owner) end
	local c = f.nearMark or build(f)
	local mode = Theme.MarksMode()
	if c.state ~= state or c.mode ~= mode then draw(c, f, state, mode) end
	owner = f
	if not c.shown then
		c.shown = true
		c.holder:Show()
	end
end

-- Listens to the core's mark and to the fights: fn(unit) after each VIGIL_MARK_CHANGED. Once; the view calls it only with
-- the proximity switches on, so with them off nothing listens and nothing is ever made.
function NearMark.Listen(fn)
	if listening or not (ns.Bus and Data) then return end
	listening = true
	ns.Bus.On("VIGIL_MARK_CHANGED", fn)
	ns.Bus.On("COMBAT_STARTED", function()
		fighting = true   -- the mark goes by itself, without waiting for the data (SPEC-10 NM-01)
		if owner then NearMark.Clear(owner) end
	end)
	ns.Bus.On("COMBAT_ENDED", function() fighting = false end)
end

if ns.addon then ns.addon.NearMark = NearMark end
