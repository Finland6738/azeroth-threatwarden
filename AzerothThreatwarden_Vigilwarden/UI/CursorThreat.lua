-- CursorThreat (the module's part *cursor*): a small label near the pointer with the player's threat on the enemy under
-- it, in combat only (M20.5, SPEC-11 §4, issue #214). Lua 5.1. Threatwarden's own.
--
-- The data are the core's (Data/MouseThreat.lua: which reading, at most one read of its own every 0.2 s); this file draws
-- them in the threat list's forms: the percentage (*detected*), the state word alone (*detected, state only*) or UNKNOWN
-- with its reason; nothing when the player is not on the mob's list. It works while the part is on (Vigil.PartOn: the
-- switches `vigilwarden` and `cursorthreat`, `settings.vigil.enabled` and `.cursor.enabled`): at COMBAT_STARTED it
-- listens to the mouseover, and only with an enemy under the pointer the tick "vigil.cursor" runs; OnUpdate (the place
-- only) only while the label shows; no frame before the first use. Out of combat: no event, tick, OnUpdate or read.
-- The label never takes the mouse (CT-03) and nothing of the mob goes on the Bus, in the debug or in the saved data.
local _, mod = ...
local ns = mod and mod.ns
if not ns then return end

local L, Theme, Assets, Compat, Mouse = ns.L, ns.Theme, ns.Assets, ns.Compat, ns.MouseThreat
local type, floor, max, min = type, math.floor, math.max, math.min

local Cursor = {}
Cursor.TICK, Cursor.RATE = "vigil.cursor", 5
-- The layout in points at the font size 13; the whole label is scaled by size / 13 (SPEC-11 §4.4).
Cursor.BASE_SIZE = 13
local PAD_X, PAD_Y, ICON, GAP, LINE1, LINE2 = 6, 4, 13, 4, 16, 13
local HEIGHT, MIN_WIDTH, MAX_WIDTH = 38, 52, 180
local STATE_ID = { SAFE = "safe", WARNING = "warning", DANGER = "danger", UNKNOWN = "unknown" }
local WHY = { secret = "WHY_SECRET", stale = "WHY_STALE_SHORT", missing = "WHY_MISSING", error = "WHY_ERROR",
	["no-unit"] = "WHY_NO_UNIT" }

local frame = nil                       -- made at the first label
local fighting = false
local offX, offY, size, opacity = 16, -16, 12, 90
local lastX, lastY = nil, nil
-- What is drawn now: the text is written again only when it changes.
local drawn = { mode = false, percent = false, state = false, reason = false, marks = false, ward = false }

local function setting(key)
	local value = ns.Config and ns.Config:Get("account.settings.vigil.cursor." .. key)
	if value == nil then value = ns.Config.VIGIL_DEFAULTS.cursor[key] end
	return value
end

---------------------------------------------------------------------------------------------------------------------
-- The place (CT-03, SPEC-11 §4.4)
---------------------------------------------------------------------------------------------------------------------
-- The top left corner at (offX, offY) from the pointer, in points: the pointer is in screen pixels, divided by the
-- effective scale of UIParent; the label's own scale is taken out, so the offset does not grow with the font.
local function place()
	local x, y = Compat.CursorPosition()
	local parent = Compat.UIParent()
	if not x or not parent then return false end
	local scale = parent:GetEffectiveScale()
	if type(scale) ~= "number" or scale <= 0 then return false end
	local own = frame:GetScale()
	local px, py = (x / scale + offX) / own, (y / scale + offY) / own
	if px ~= lastX or py ~= lastY then
		lastX, lastY = px, py
		frame:ClearAllPoints()
		frame:SetPoint("TOPLEFT", parent, "BOTTOMLEFT", px, py)
	end
	return true
end

local function hide()
	if not frame or not frame:IsShown() then return end
	frame:Hide()
	frame:SetScript("OnUpdate", nil)
end

local function onUpdate()
	if not place() then hide() end
end

local function show()
	if frame:IsShown() then return end
	frame:Show()
	frame:SetScript("OnUpdate", onUpdate)
end

local function applySettings()
	offX, offY = setting("x"), setting("y")
	size, opacity = setting("size"), setting("opacity")
	if not frame then return end
	frame:SetScale(size / Cursor.BASE_SIZE)
	frame:SetAlpha(opacity / 100)
	lastX, lastY = nil, nil
	if frame:IsShown() and not place() then hide() end
end

---------------------------------------------------------------------------------------------------------------------
-- The label
---------------------------------------------------------------------------------------------------------------------
local function build()
	local parent = Compat.UIParent()
	if not parent then return false end
	local f = CreateFrame("Frame", nil, parent)
	f:SetFrameStrata("TOOLTIP")
	f:EnableMouse(false)
	f:SetClampedToScreen(true)
	f:SetSize(MIN_WIDTH, HEIGHT)
	f:Hide()
	Theme.Panel(f, { radius = 8, fill = "bg", border = "border" })
	f.icon = f:CreateTexture(nil, "ARTWORK")
	f.icon:SetTexture(Assets.textures.icons.path)
	f.icon:SetSize(ICON, ICON)
	f.icon:SetPoint("LEFT", f, "TOPLEFT", PAD_X, -(PAD_Y + LINE1 / 2))
	f.word = Theme.NewText(f, "BodyMedium", "text-1")
	f.number = Theme.NewText(f, "Mono", "text-1")
	f.note = Theme.NewText(f, "Small", "text-2")
	f.note:SetJustifyH("LEFT")
	f.note:SetWordWrap(false)
	f.note:SetHeight(LINE2)
	frame = f
	Cursor.frame = f
	drawn.mode = false
	applySettings()
	return true
end

local function paint(record)
	local marks = Theme.MarksMode()
	local mode, percent, state, reason = record.mode, record.percent, record.state, record.reason
	local ward = record.ward
	if drawn.mode == mode and drawn.percent == percent and drawn.state == state and drawn.reason == reason
		and drawn.marks == marks and drawn.ward == ward then
		return
	end
	drawn.mode, drawn.percent, drawn.state, drawn.reason, drawn.marks = mode, percent, state, reason, marks
	drawn.ward = ward
	local def = Theme.State(ward and "ward" or STATE_ID[state])
	local f = frame
	local icon = marks ~= "text"                  -- *Words only*: the state word takes the place of the mark
	local textX = PAD_X
	if icon then
		f.icon:SetTexCoord(Assets.IconCoords(def.icon))
		Theme.Tint(f.icon, def.token)
		textX = PAD_X + ICON + GAP
	end
	f.icon:SetShown(icon)

	local values = mode == "values"
	local word = (not values or not icon) and L[def.labelKey] or ""
	f.word:SetText(word)
	Theme.Text(f.word, def.token)
	f.number:SetText(values and L["SET_PERCENT"]:format(percent) or "")
	local note
	if values then
		note = L["CAT_DETECTED"]
	elseif mode == "state" then
		note = L["VIGIL_CURSOR_STATE"]
	else
		note = L[WHY[reason] or "WHY_MISSING"]
	end
	f.note:SetWidth(0)
	f.note:SetText(note)

	local wordWidth = word ~= "" and f.word:GetStringWidth() or 0
	local numberWidth = values and f.number:GetStringWidth() or 0
	local first = wordWidth + numberWidth + ((wordWidth > 0 and numberWidth > 0) and GAP or 0)
	local second = f.note:GetStringWidth()
	local width = max(MIN_WIDTH, min(MAX_WIDTH, floor(textX + max(first, second) + PAD_X + 0.5)))
	if second > width - textX - PAD_X then f.note:SetWidth(width - textX - PAD_X) end
	f:SetWidth(width)
	f.word:ClearAllPoints()
	f.word:SetPoint("LEFT", f, "TOPLEFT", textX, -(PAD_Y + LINE1 / 2))
	f.number:ClearAllPoints()
	f.number:SetPoint("LEFT", f, "TOPLEFT", textX + (wordWidth > 0 and wordWidth + GAP or 0), -(PAD_Y + LINE1 / 2))
	f.note:ClearAllPoints()
	f.note:SetPoint("TOPLEFT", f, "TOPLEFT", textX, -(PAD_Y + LINE1 + 1))
end

local function draw()
	local record = Mouse.Read()
	if not record then hide() return end
	if not frame and not build() then return end
	paint(record)
	if place() then show() else hide() end
end

---------------------------------------------------------------------------------------------------------------------
-- The life of the part
---------------------------------------------------------------------------------------------------------------------
local function stopTick()
	ns.Scheduler.Stop(Cursor.TICK)
	hide()
end

local function tick()
	if not fighting or not Mouse.Enemy() then stopTick() return end
	draw()
end

-- The mouseover changed: with an enemy the label and the tick, else neither.
local function look()
	Mouse.Changed()
	if not Mouse.Enemy() then stopTick() return end
	draw()
	if not ns.Scheduler.IsRunning(Cursor.TICK) then
		ns.Scheduler.Start(Cursor.TICK, Cursor.RATE, tick, { combat = true })
	end
end

local function enter()
	fighting = true
	Mouse.Listen(look)
	look()
end

local function leave()
	fighting = false
	Mouse.Listen(nil)
	stopTick()
	Mouse.Reset()
end

local function configChanged(path)
	if path == "account.settings" or (type(path) == "string" and path:find("^account%.settings%.vigil%.cursor%.")) then
		applySettings()
	end
end

local listening = false
function Cursor.Start()
	if listening then return end
	listening = true
	applySettings()
	ns.Bus.On("COMBAT_STARTED", enter)
	ns.Bus.On("COMBAT_ENDED", leave)
	ns.Bus.On("CONFIG_CHANGED", configChanged)
	if ns.addon and ns.addon.inCombat then enter() end
end

function Cursor.Stop()
	if not listening then return end
	listening = false
	ns.Bus.Off("COMBAT_STARTED", enter)
	ns.Bus.Off("COMBAT_ENDED", leave)
	ns.Bus.Off("CONFIG_CHANGED", configChanged)
	leave()
end

-- Words and counts only (SPEC-11 §3.7): never a name, a GUID or a value of a mob.
function Cursor.DebugLines()
	local s = Mouse.stats
	return { ("cursor: label %s, last source %s, own reads %d (leads %d), unknown: secret %d, stale %d, missing %d, "
		.. "error %d, no unit %d"):format(frame and frame:IsShown() and "shown" or "hidden", s.lastSource or "none",
		s.reads, s.leads, s.secret, s.stale, s.missing, s.error, s["no-unit"]) }
end

mod.cursor = Cursor
mod.view.AddPart("cursor", Cursor)
