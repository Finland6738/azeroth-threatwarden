-- BehindHint (the module's part *direction*): one arc below the centre of the screen while an enemy near its estimated
-- aggro radius is behind the CAMERA (M22.3, SPEC-11 §11.4, ui-style §3.14, issue #207). Lua 5.1; one ordinary unprotected
-- frame, no mouse, no animation. Threatwarden's own.
--
-- The data are the core's (Data/Direction.lua: out of combat, the worst state among the proximity rows the game says are
-- behind the camera). The frame says it in two shapes and in words, never by colour alone: a thin open arc for *Careful*,
-- a thick one with a dot for *May pull*, under it *Behind the camera* and the state with *hypothesis*; *Words only* has no
-- arc. The camera turns by itself, so it is never said to be behind the player, and there is no left, right or ahead
-- (DR-02). No arc is not a promise that nothing is there (DR-04): the card says so. It stands on the game world, so it keeps
-- the dark values of the theme's palette in every theme, with a halo under the words as on the nameplates.
--
-- It works while the part is on (Vigil.PartOn: the switches `vigilwarden`, `direction`, `rangebands` and `proximity`,
-- `settings.vigil.enabled`, `.direction.enabled` and the proximity setting, the part it comes after): Direction.Want. The
-- frame is made at the first arc. The tooltip of a row of the panel gets one line from here (TipLine): behind the camera
-- now, or unknown with its reason.
--
-- Bus: listens VIGIL_BEHIND_CHANGED, THEME_CHANGED, DISPLAY_CHANGED, CONFIG_CHANGED; only while the part works.
local _, mod = ...
local ns = mod and mod.ns
if not ns then return end

local L, Theme, Assets, Compat, Direction = ns.L, ns.Theme, ns.Assets, ns.Compat, ns.Direction
local type, ipairs, pairs = type, ipairs, pairs

local Behind = {}
Behind.NAME = "AzerothThreatwardenBehind"
Behind.CONSUMER = "hint"
Behind.WIDTH, Behind.HEIGHT, Behind.ARC, Behind.GAP, Behind.LINE, Behind.LINE2 = 160, 74, 40, 2, 16, 14
Behind.INK = "nebula"       -- the dark values in every theme: it stands on the game world (SPEC-11 §11.4)

local TOKEN = { careful = "near-careful", may = "near-may" }
local WORD = { careful = "VIGIL_STATE_CAREFUL", may = "VIGIL_STATE_MAY" }
local HALO = { { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } }
local Y_PATH = "account.settings.vigil.direction.y"

Behind.stats = { draws = 0 }
local stats = Behind.stats

local running = false
local frame = nil
local drawn = nil              -- the state on screen
local drawnWords = nil         -- whether it was drawn in "words only"

local function height()
	local value = ns.Config and ns.Config:Get(Y_PATH)
	if value == nil then value = ns.Config.VIGIL_DEFAULTS.direction.y end
	return value
end

---------------------------------------------------------------------------------------------------------------------
-- Inks: each runs again when the theme or the palette changes (UI/Theme.lua's registry)
---------------------------------------------------------------------------------------------------------------------
local function inkArc(region) if drawn then region:SetVertexColor(Theme.Color(TOKEN[drawn], Behind.INK)) end end
local function inkState(region) if drawn then region:SetTextColor(Theme.Color(TOKEN[drawn], Behind.INK)) end end
local function inkWords(region) region:SetTextColor(Theme.Color("text-1", Behind.INK)) end
local function inkHalo(region) region:SetTextColor(Theme.Color("bg", Behind.INK)) end

-- A centred line with its halo: four copies in `bg` one point around it, under it. `top` is set by the draw.
local function newLine(parent, font, ink)
	local line = { copies = {} }
	line.fs = Theme.NewText(parent, font, "text-1", "OVERLAY")
	Theme.Call(line.fs, ink)
	for i = 1, #HALO do
		local copy = Theme.NewText(parent, font, "bg", "ARTWORK")
		Theme.Call(copy, inkHalo)
		copy:SetPoint("CENTER", line.fs, "CENTER", HALO[i][1], HALO[i][2])
		line.copies[i] = copy
	end
	return line
end

local function setText(line, text)
	line.fs:SetText(text)
	for i = 1, #line.copies do line.copies[i]:SetText(text) end
end

local function setTop(line, top, size)
	line.fs:ClearAllPoints()
	line.fs:SetPoint("CENTER", frame, "TOP", 0, -(top + size / 2))
end

local function build()
	local parent = Compat.UIParent()
	if not parent then return false end
	local f = CreateFrame("Frame", Behind.NAME, parent)
	f:Hide()
	f:SetFrameStrata("MEDIUM")
	f:SetSize(Behind.WIDTH, Behind.HEIGHT)
	f:EnableMouse(false)
	f.arc = f:CreateTexture(nil, "ARTWORK")
	f.arc:SetTexture(Assets.textures.direction.path)
	f.arc:SetSize(Behind.WIDTH, Behind.ARC)
	f.arc:SetPoint("TOP", f, "TOP", 0, 0)
	Theme.Call(f.arc, inkArc)
	f.words = newLine(f, "Row", inkWords)
	f.state = newLine(f, "Small", inkState)
	setText(f.words, L.VIGIL_BEHIND)
	frame = f
	Behind.frame = f
	return true
end

local function place()
	local y = height()
	if frame.atY == y then return end
	frame.atY = y
	frame:ClearAllPoints()
	frame:SetPoint("TOP", Compat.UIParent(), "CENTER", 0, y)
end

local function hide()
	drawn = nil
	if frame and frame:IsShown() then frame:Hide() end
end

-- Draws the arc of the state the data say, or nothing.
function Behind.Draw()
	local state = running and Direction.State() or nil
	if not state then hide() return end
	if not frame and not build() then return end
	local f = frame
	local words = Theme.MarksMode() == "text"
	if drawn ~= state or drawnWords ~= words then
		drawn, drawnWords = state, words
		stats.draws = stats.draws + 1
		f.arc:SetShown(not words)
		if not words then
			f.arc:SetTexCoord(Assets.BehindCoords(state))
			inkArc(f.arc)
		end
		setText(f.state, L.VIGIL_BEHIND_STATE:format(L[WORD[state]]))
		inkState(f.state.fs)
		-- *Words only*: no arc, the two lines move up by its height
		local top = words and 0 or Behind.ARC + Behind.GAP
		setTop(f.words, top, Behind.LINE)
		setTop(f.state, top + Behind.LINE, Behind.LINE2)
	end
	place()
	if not f:IsShown() then f:Show() end
end

-- The line of a row's tooltip in the panel (SPEC-11 §11.4), or nil: none while the part is off, while the hint does not
-- work, or when the game says the plate is not behind the camera.
function Behind.TipLine(unit)
	if not running or type(unit) ~= "string" then return nil end
	local behind, why = Direction.Of(unit)
	if behind == true then return L.VIGIL_TIP_BEHIND end
	if behind == nil and why then return L.VIGIL_TIP_BEHIND_UNKNOWN:format(mod.panel.WhyWord(why)) end
	return nil
end

local function configChanged(path)
	if path == Y_PATH or path == "account.settings" then Behind.Draw() end
end

local BUS = {
	VIGIL_BEHIND_CHANGED = Behind.Draw, THEME_CHANGED = Behind.Draw, DISPLAY_CHANGED = Behind.Draw,
	CONFIG_CHANGED = configChanged,
}

function Behind.Start()
	if running then return end
	running = true
	for event, fn in pairs(BUS) do ns.Bus.On(event, fn) end
	Direction.Want(Behind.CONSUMER, true)
	Behind.Draw()
end

function Behind.Stop()
	if not running then return end
	running = false
	for event, fn in pairs(BUS) do ns.Bus.Off(event, fn) end
	Direction.Want(Behind.CONSUMER, false)
	hide()
end

-- Words and counts only (SPEC-11 §3.7).
function Behind.DebugLines()
	return { ("behind hint: %s, %d draws"):format(frame and frame:IsShown() and "shown" or "hidden", stats.draws) }
end

mod.behind = Behind
mod.view.AddPart("direction", Behind)
